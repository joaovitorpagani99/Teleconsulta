import assert from "node:assert/strict"
import test from "node:test"
import { fakeElement, loadController } from "./support/controller_harness.mjs"

const VideoRoomController = loadController("video_room_controller.js", { createConsumer: () => ({}) })

test("direciona ofertas e candidatos somente ao peer selecionado", () => {
  const controller = new VideoRoomController()
  const sent = []
  controller.subscription = { send: (signal) => sent.push(signal) }
  controller.peerClientId = "peer-profissional"

  controller.send({ type: "offer", description: { type: "offer", sdp: "v=0" } })
  controller.send({ type: "ready" })

  assert.equal(sent[0].target_client_id, "peer-profissional")
  assert.equal("target_client_id" in sent[1], false)
})

test("ignora sinais de outra aba do mesmo usuario e de outro destino", () => {
  const controller = new VideoRoomController()
  let handled = 0
  controller.clientId = "client-local"
  controller.currentUserIdValue = 10
  controller.localSetupComplete = true
  controller.handlePeerReady = () => { handled += 1 }

  controller.handleSignal({ type: "ready", client_id: "outra-aba", sender_id: 10 })
  controller.handleSignal({
    type: "ready",
    client_id: "peer-remoto",
    sender_id: 20,
    target_client_id: "outro-destino"
  })

  assert.equal(handled, 0)
})

test("espera camera e ICE antes de negociar com peer pronto", () => {
  const controller = new VideoRoomController()
  controller.clientId = "client-local"
  controller.currentUserIdValue = 10
  controller.localSetupComplete = false

  const signal = { type: "ready", client_id: "peer-remoto", sender_id: 20 }
  controller.handleSignal(signal)

  assert.equal(controller.pendingPeerReady, signal)
  assert.equal(controller.peerClientId, undefined)
})

test("cria RTCPeerConnection com TURN recebido, candidatos antecipados e o canal do chat", () => {
  let receivedConfiguration
  let dataChannel
  const originalPeerConnection = globalThis.RTCPeerConnection

  globalThis.RTCPeerConnection = class {
    constructor(configuration) {
      receivedConfiguration = configuration
    }

    addTrack() {}
    addTransceiver() {}
    createDataChannel(label, options) {
      dataChannel = { label, options }
      return dataChannel
    }
  }

  try {
    const controller = new VideoRoomController()
    controller.peerClientId = "peer-remoto"
    controller.iceServers = [ {
      urls: "turns:turn.example.com:443",
      username: "temporary",
      credential: "temporary-secret"
    } ]
    controller.localStream = {
      getTracks: () => [],
      getVideoTracks: () => [],
      getAudioTracks: () => []
    }

    controller.ensurePeerConnection()

    assert.equal(receivedConfiguration.iceCandidatePoolSize, 2)
    assert.equal(receivedConfiguration.iceServers[0].urls, "turns:turn.example.com:443")
    assert.deepEqual(dataChannel, { label: "chat", options: { negotiated: true, id: 0 }, onopen: dataChannel.onopen, onclose: dataChannel.onclose, onmessage: dataChannel.onmessage })
    assert.equal(controller.chatChannel, dataChannel, "o chat vai pelo WebRTC, nao pelo Action Cable")
  } finally {
    globalThis.RTCPeerConnection = originalPeerConnection
  }
})

test("busca credenciais ICE por POST protegido por CSRF", async () => {
  const originalDocument = globalThis.document
  const originalFetch = globalThis.fetch
  let requestOptions

  globalThis.document = { querySelector: () => ({ content: "csrf-token" }) }
  globalThis.fetch = async (_url, options) => {
    requestOptions = options
    return {
      ok: true,
      json: async () => ({
        ice_servers: [ { urls: "turns:turn.example.com:443" } ],
        turn_available: true
      })
    }
  }

  try {
    const controller = new VideoRoomController()
    controller.hasIceServersUrlValue = true
    controller.iceServersUrlValue = "/video/ice-servers"

    await controller.loadIceServers()

    assert.equal(requestOptions.method, "POST")
    assert.equal(requestOptions.headers["X-CSRF-Token"], "csrf-token")
    assert.equal(controller.iceServers[0].urls, "turns:turn.example.com:443")
    assert.equal(controller.connectivityWarning, undefined)
  } finally {
    globalThis.document = originalDocument
    globalThis.fetch = originalFetch
  }
})

test("formata a duracao da chamada", () => {
  const cases = {
    0: "00:00",
    65_000: "01:05",
    3_665_000: "1:01:05",
    [-500]: "00:00"
  }

  for (const [milliseconds, expected] of Object.entries(cases)) {
    assert.equal(VideoRoomController.formatDuration(Number(milliseconds)), expected, `${milliseconds}ms`)
  }
})

test("sai da sala quando a mesma pessoa entra por outro dispositivo", () => {
  const controller = new VideoRoomController()
  let replaced = 0
  controller.clientId = "celular"
  controller.currentUserIdValue = 10
  controller.leaveReplacedByAnotherDevice = () => { replaced += 1 }

  controller.handleSignal({ type: "participant_joined", client_id: "notebook", sender_id: 10 })
  controller.handleSignal({ type: "participant_joined", client_id: "celular", sender_id: 10 })

  assert.equal(replaced, 1, "reconexao do proprio dispositivo (mesmo client_id) nao derruba a chamada")
})

test("troca para o novo dispositivo do outro participante sem esperar o antigo cair", () => {
  const controller = new VideoRoomController()
  const calls = []
  controller.clientId = "client-local"
  controller.currentUserIdValue = 10
  controller.peerClientId = "peer-celular"
  controller.updateStatus = () => {}
  controller.forgetPeer = () => { calls.push("forgetPeer"); controller.peerClientId = null }
  controller.announceReady = () => calls.push("announceReady")

  controller.handleSignal({ type: "participant_joined", client_id: "peer-notebook", sender_id: 20 })
  controller.peerClientId = "peer-notebook"
  controller.handleSignal({ type: "participant_left", client_id: "peer-celular", sender_id: 20 })

  assert.deepEqual(calls, [ "forgetPeer", "announceReady" ], "participant_left atrasado do aparelho antigo e ignorado")
  assert.equal(controller.peerClientId, "peer-notebook")
})

test("chat da chamada escreve o texto com textContent, nunca como HTML", () => {
  const controller = new VideoRoomController()
  const appended = []
  let emptyRemoved = false
  const originalDocument = globalThis.document
  globalThis.document = { createElement: () => fakeElement() }

  try {
    controller.hasChatMessagesTarget = true
    controller.chatMessagesTarget = { append: (node) => appended.push(node), scrollHeight: 500, scrollTop: 0 }
    controller.hasChatEmptyTarget = true
    controller.chatEmptyTarget = { remove: () => { emptyRemoved = true } }

    controller.appendChatMessage("<img src=x onerror=alert(1)>", false)

    assert.equal(appended[0].textContent, "<img src=x onerror=alert(1)>")
    assert.equal(appended[0].innerHTML, undefined, "innerHTML nunca e usado")
    assert.equal(emptyRemoved, true, "estado vazio sai na primeira mensagem")
    assert.equal(controller.chatMessagesTarget.scrollTop, 500, "rola ate a mensagem nova")
  } finally {
    globalThis.document = originalDocument
  }
})

test("envia chat pelo data channel so quando ele esta aberto e limpa o campo", () => {
  const cases = {
    aberto: { readyState: "open", sent: [ "Oi" ], bubbles: 1, inputAfter: "" },
    conectando: { readyState: "connecting", sent: [], bubbles: 0, inputAfter: "  Oi  " }
  }

  for (const [label, { readyState, sent, bubbles, inputAfter }] of Object.entries(cases)) {
    const controller = new VideoRoomController()
    const channelMessages = []
    const appended = []
    controller.chatChannel = { readyState, send: (body) => channelMessages.push(body) }
    controller.send = () => assert.fail("chat nao pode passar pelo Action Cable")
    controller.chatInputTarget = { value: "  Oi  " }
    controller.appendChatMessage = (body) => appended.push(body)

    controller.sendChat({ preventDefault() {} })

    assert.deepEqual(channelMessages, sent, label)
    assert.equal(appended.length, bubbles, label)
    assert.equal(controller.chatInputTarget.value, inputAfter, label)
  }
})

test("mensagem recebida pelo data channel so aparece se tiver texto e respeitar o limite", () => {
  const cases = {
    "texto normal": { data: "Consegue me ouvir?", shown: true },
    "so espacos": { data: "   ", shown: false },
    "acima do limite": { data: "x".repeat(1001), shown: false }
  }

  for (const [label, { data, shown }] of Object.entries(cases)) {
    const controller = new VideoRoomController()
    const appended = []
    controller.appendChatMessage = (body, outbound) => appended.push({ body, outbound })

    controller.receiveChatMessage(data)

    assert.deepEqual(appended, shown ? [ { body: data, outbound: false } ] : [], label)
  }
})
test("autoplay bloqueado toca o video mudo e pede um clique para o som", async () => {
  const cases = {
    NotAllowedError: { muted: true, unmuteVisible: true },
    AbortError: { muted: false, unmuteVisible: false }
  }

  for (const [errorName, expected] of Object.entries(cases)) {
    const controller = new VideoRoomController()
    let attempts = 0
    controller.remoteVideoTarget = {
      muted: false,
      play: () => (attempts++ === 0 ? Promise.reject(Object.assign(new Error(), { name: errorName })) : Promise.resolve())
    }
    controller.hasUnmuteButtonTarget = true
    controller.unmuteButtonTarget = fakeElement()
    controller.unmuteButtonTarget.classList.add("hidden")

    controller.playRemoteVideo()
    await new Promise((resolve) => setTimeout(resolve, 0))

    assert.equal(controller.remoteVideoTarget.muted, expected.muted, errorName)
    assert.equal(!controller.unmuteButtonTarget.classList.contains("hidden"), expected.unmuteVisible, errorName)
  }
})

test("alterna microfone e camera dizendo o proximo estado no botao (e avisa camera desligada)", () => {
  const cases = [
    { action: "toggleMicrophone", button: "micButtonTarget", tracks: "getAudioTracks", off: "Ligar microfone", on: "Desligar microfone", previewNotice: false },
    { action: "toggleCamera", button: "cameraButtonTarget", tracks: "getVideoTracks", off: "Ligar camera", on: "Desligar camera", previewNotice: true }
  ]

  for (const { action, button, tracks, off, on, previewNotice } of cases) {
    const controller = new VideoRoomController()
    const track = { enabled: true }
    controller.localStream = { getAudioTracks: () => [], getVideoTracks: () => [], [tracks]: () => [ track ] }
    controller[button] = fakeElement()
    controller.localVideoOffTarget = fakeElement()
    controller.localVideoOffTarget.classList.add("hidden")

    controller[action]()
    assert.equal(track.enabled, false, action)
    assert.equal(!controller.localVideoOffTarget.classList.contains("hidden"), previewNotice, `${action}: aviso "camera desligada"`)
    assert.equal(controller[button].getAttribute("aria-label"), off, action)
    assert.equal(controller[button].getAttribute("aria-pressed"), "false", action)

    controller[action]()
    assert.equal(track.enabled, true, action)
    assert.equal(controller[button].getAttribute("aria-label"), on, action)
  }
})

test("sem camera e microfone os botoes ficam desabilitados com o motivo", () => {
  const controller = new VideoRoomController()
  controller.localStream = { getAudioTracks: () => [], getVideoTracks: () => [] }
  controller.micButtonTarget = fakeElement()
  controller.cameraButtonTarget = fakeElement()
  controller.localVideoOffTarget = fakeElement()

  controller.disableUnavailableControls()

  assert.equal(controller.micButtonTarget.disabled, true)
  assert.equal(controller.micButtonTarget.getAttribute("aria-label"), "Microfone indisponivel")
  assert.equal(controller.cameraButtonTarget.disabled, true)
  assert.equal(controller.cameraButtonTarget.getAttribute("aria-label"), "Camera indisponivel")
})

test("dispositivo substituido sai da sala e mostra o aviso", () => {
  const controller = new VideoRoomController()
  let disconnected = false
  controller.disconnect = () => { disconnected = true }
  controller.updateStatus = () => {}
  controller.hasChatInputTarget = true
  controller.chatInputTarget = { disabled: false }
  controller.hasReplacedNoticeTarget = true
  controller.replacedNoticeTarget = fakeElement()
  controller.replacedNoticeTarget.classList.add("hidden")

  controller.leaveReplacedByAnotherDevice()

  assert.equal(disconnected, true, "solta camera, microfone e canal")
  assert.equal(controller.chatInputTarget.disabled, true)
  assert.equal(controller.replacedNoticeTarget.classList.contains("hidden"), false)
})

test("sinal atrasado do aparelho antigo nao rouba a chamada do aparelho novo", () => {
  const controller = new VideoRoomController()
  const selected = []
  controller.clientId = "client-profissional"
  controller.currentUserIdValue = 20
  controller.localSetupComplete = true
  controller.peerClientId = "paciente-celular"
  controller.updateStatus = () => {}
  controller.announceReady = () => {}
  controller.closePeerConnection = () => {}
  controller.acceptCandidate = () => selected.push(`candidato:${controller.peerClientId}`)
  controller.handlePeerReady = (data) => { controller.selectPeer(String(data.client_id)); selected.push(`ready:${controller.peerClientId}`) }

  controller.handleSignal({ type: "participant_joined", client_id: "paciente-notebook", sender_id: 10 })
  controller.handleSignal({ type: "ice_candidate", candidate: {}, client_id: "paciente-celular", sender_id: 10 })
  controller.handleSignal({ type: "ready", client_id: "paciente-celular", sender_id: 10 })
  controller.handleSignal({ type: "ready", client_id: "paciente-notebook", sender_id: 10 })

  assert.deepEqual(selected, [ "ready:paciente-notebook" ])
  assert.equal(controller.peerClientId, "paciente-notebook")
})

test("dispositivo que caiu e voltou com o mesmo client_id volta a ser aceito", () => {
  const controller = new VideoRoomController()
  const readies = []
  controller.clientId = "client-profissional"
  controller.currentUserIdValue = 20
  controller.localSetupComplete = true
  controller.peerClientId = "paciente-celular"
  controller.updateStatus = () => {}
  controller.announceReady = () => {}
  controller.closePeerConnection = () => {}
  controller.handlePeerReady = (data) => readies.push(data.client_id)

  controller.handleSignal({ type: "participant_left", client_id: "paciente-celular", sender_id: 10 })
  controller.handleSignal({ type: "participant_joined", client_id: "paciente-celular", sender_id: 10 })
  controller.handleSignal({ type: "ready", client_id: "paciente-celular", sender_id: 10 })

  assert.deepEqual(readies, [ "paciente-celular" ])
})
