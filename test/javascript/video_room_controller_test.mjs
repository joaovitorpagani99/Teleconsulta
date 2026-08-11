import assert from "node:assert/strict"
import { readFileSync } from "node:fs"
import test from "node:test"
import vm from "node:vm"

const controllerPath = new URL("../../app/javascript/controllers/video_room_controller.js", import.meta.url)
const source = readFileSync(controllerPath, "utf8")
  .replace(/^import .*$/gm, "")
  .replace("export default class extends Controller", "globalThis.VideoRoomController = class extends Controller")

globalThis.Controller = class {}
globalThis.createConsumer = () => ({})
vm.runInThisContext(source, { filename: controllerPath.pathname })

const VideoRoomController = globalThis.VideoRoomController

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

test("cria RTCPeerConnection com TURN recebido e candidatos antecipados", () => {
  let receivedConfiguration
  const originalPeerConnection = globalThis.RTCPeerConnection

  globalThis.RTCPeerConnection = class {
    constructor(configuration) {
      receivedConfiguration = configuration
    }

    addTrack() {}
    addTransceiver() {}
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
