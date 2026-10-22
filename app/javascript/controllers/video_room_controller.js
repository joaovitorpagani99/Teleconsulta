import { Controller } from "@hotwired/stimulus"
import { createConsumer } from "@rails/actioncable"

// STUN segue como fallback local. Em producao, o Rails entrega credenciais TURN
// temporarias para que redes com NAT/firewall restritivo ainda consigam conectar.
const FALLBACK_ICE_SERVERS = [
  { urls: "stun:stun.l.google.com:19302" },
  { urls: "stun:stun1.l.google.com:19302" }
]
const CONNECTION_TIMEOUT_MS = 8000
// Mesmo limite do maxlength do campo do chat em _room.html.erb.
const MAX_CHAT_BODY_LENGTH = 1000
const DISCONNECTION_GRACE_MS = 3000

export default class extends Controller {
  // client_ids que sairam ou foram substituidos: sinal atrasado deles nao pode
  // virar "novo peer" depois que ja trocamos para outro dispositivo.
  departedClientIds = new Set()

  static targets = [
    "stage",
    "localVideo",
    "localVideoOff",
    "remoteVideo",
    "remotePlaceholder",
    "unmuteButton",
    "status",
    "callTimer",
    "micButton",
    "cameraButton",
    "chatMessages",
    "chatEmpty",
    "chatInput",
    "replacedNotice"
  ]

  // 65000 ms -> "01:05"; passando de uma hora -> "1:01:05".
  static formatDuration(milliseconds) {
    const totalSeconds = Math.max(0, Math.floor(milliseconds / 1000))
    const hours = Math.floor(totalSeconds / 3600)
    const minutes = String(Math.floor((totalSeconds % 3600) / 60)).padStart(2, "0")
    const seconds = String(totalSeconds % 60).padStart(2, "0")

    return hours > 0 ? `${hours}:${minutes}:${seconds}` : `${minutes}:${seconds}`
  }

  static values = {
    appointmentId: Number,
    currentUserId: Number,
    iceServersUrl: String
  }

  async connect() {
    this.disconnected = false
    this.clientId = window.crypto?.randomUUID?.() || `client-${Date.now()}-${Math.random().toString(16).slice(2)}`
    this.consumer = createConsumer()

    // Estado da "perfect negotiation" (padrao W3C).
    this.makingOffer = false
    this.ignoreOffer = false
    this.isSettingRemoteAnswerPending = false

    this.pendingCandidates = []
    this.signalQueue = Promise.resolve()
    this.mediaWarning = null
    this.connectivityWarning = null
    this.iceServers = FALLBACK_ICE_SERVERS
    this.channelConnected = false
    this.localSetupComplete = false
    this.peerClientId = null
    this.pendingPeerReady = null
    this.recoveryAttempts = 0

    this.connectChannel()
    this.startDiagnostics()
    this.updateStatus("Aguardando a entrada do outro participante...")

    await Promise.all([this.setupLocalMedia(), this.loadIceServers()])
    if (this.disconnected) return

    this.disableUnavailableControls()

    this.localSetupComplete = true
    if (this.pendingPeerReady) {
      const pendingPeerReady = this.pendingPeerReady
      this.pendingPeerReady = null
      this.handlePeerReady(pendingPeerReady)
    }
    this.announceReady()
  }

  disconnect() {
    this.disconnected = true
    this.stopDiagnostics()
    this.stopCallTimer()
    this.clearConnectionTimeout()
    this.iceServersAbortController?.abort()
    this.subscription?.unsubscribe()
    this.consumer?.disconnect()
    this.closePeerConnection()
    this.localStream?.getTracks().forEach((track) => track.stop())
  }

  // Ligado com ?debug=1 na URL da sala. Diz, sem chute, em qual ponta o video
  // para: se sai (framesEncoded), se chega (framesDecoded) e se e desenhado
  // (videoWidth do elemento).
  startDiagnostics() {
    if (!new URLSearchParams(window.location.search).has("debug")) return
    if (this.diagnosticsTimer) return

    this.diagnosticsTimer = setInterval(async () => {
      const peerConnection = this.peerConnection
      if (!peerConnection) return console.log("[video-room] sem RTCPeerConnection ainda")

      const snapshot = {
        connection: peerConnection.connectionState,
        ice: peerConnection.iceConnectionState,
        signaling: peerConnection.signalingState,
        localVideoTracks: (this.localStream?.getVideoTracks() || []).map((t) => `${t.readyState}/enabled=${t.enabled}/muted=${t.muted}`),
        remoteVideoTracks: (this.remoteStream?.getVideoTracks() || []).map((t) => `${t.readyState}/enabled=${t.enabled}/muted=${t.muted}`),
        elemento: `${this.remoteVideoTarget.videoWidth}x${this.remoteVideoTarget.videoHeight} paused=${this.remoteVideoTarget.paused}`
      }

      const stats = await peerConnection.getStats()
      stats.forEach((report) => {
        if (report.type === "candidate-pair" && report.state === "succeeded" && report.nominated) {
          const localCandidate = stats.get(report.localCandidateId)
          const remoteCandidate = stats.get(report.remoteCandidateId)
          const rtt = Number.isFinite(report.currentRoundTripTime) ? Math.round(report.currentRoundTripTime * 1000) : "?"
          const bitrate = Number.isFinite(report.availableOutgoingBitrate) ? Math.round(report.availableOutgoingBitrate / 1000) : "?"

          snapshot.rede = `local=${localCandidate?.candidateType || "?"} remota=${remoteCandidate?.candidateType || "?"} protocolo=${localCandidate?.protocol || "?"} rtt=${rtt}ms disponivel=${bitrate}kbps`
        }

        if (report.kind !== "video") return

        if (report.type === "outbound-rtp") {
          snapshot.enviando = `bytes=${report.bytesSent} frames=${report.framesEncoded} ${report.frameWidth}x${report.frameHeight}`
        }
        if (report.type === "inbound-rtp") {
          snapshot.recebendo = `bytes=${report.bytesReceived} decodificados=${report.framesDecoded} descartados=${report.framesDropped} perdidos=${report.packetsLost} jitter=${report.jitter} ${report.frameWidth}x${report.frameHeight}`
        }
      })

      console.log("[video-room] diag", snapshot)
    }, 3000)
  }

  stopDiagnostics() {
    if (!this.diagnosticsTimer) return

    clearInterval(this.diagnosticsTimer)
    this.diagnosticsTimer = null
  }

  async setupLocalMedia() {
    const mediaProfiles = [
      {
        video: this.preferredVideoConstraints(),
        audio: {
          echoCancellation: true,
          noiseSuppression: true,
          autoGainControl: true
        }
      },
      {
        video: true,
        audio: {
          echoCancellation: true,
          noiseSuppression: true,
          autoGainControl: true
        }
      },
      {
        video: this.preferredVideoConstraints(),
        audio: false
      },
      {
        video: true,
        audio: false
      },
      {
        video: false,
        audio: {
          echoCancellation: true,
          noiseSuppression: true,
          autoGainControl: true
        }
      }
    ]

    let lastError = null

    try {
      for (const constraints of mediaProfiles) {
        try {
          this.localStream = await navigator.mediaDevices.getUserMedia(constraints)
          break
        } catch (error) {
          lastError = error
          if (["NotAllowedError", "SecurityError"].includes(error?.name)) break
        }
      }

      if (!this.localStream) throw lastError

      this.localVideoTarget.srcObject = this.localStream
      this.localVideoTarget.muted = true
      this.localVideoTarget.play().catch(() => {})

      if (!this.hasLocalVideoTrack() && this.hasLocalAudioTrack()) {
        this.mediaWarning = "Camera indisponivel. A chamada seguira apenas com audio local."
      } else if (this.hasLocalVideoTrack() && !this.hasLocalAudioTrack()) {
        this.mediaWarning = "Microfone indisponivel. A chamada seguira apenas com video local."
      }
    } catch (error) {
      this.mediaWarning = "Nao foi possivel acessar camera e microfone. Libere as permissoes e recarregue a pagina."
      console.error("[video-room] getUserMedia failed", error?.name, error)
    }
  }

  async loadIceServers() {
    if (!this.hasIceServersUrlValue) {
      this.connectivityWarning = "Conectividade limitada em redes restritas."
      return
    }

    this.iceServersAbortController = new AbortController()

    try {
      const response = await fetch(this.iceServersUrlValue, {
        credentials: "same-origin",
        method: "POST",
        headers: {
          Accept: "application/json",
          "X-CSRF-Token": document.querySelector('meta[name="csrf-token"]')?.content || ""
        },
        signal: this.iceServersAbortController.signal
      })
      if (!response.ok) throw new Error(`ICE servers HTTP ${response.status}`)

      const data = await response.json()
      if (!Array.isArray(data.ice_servers) || data.ice_servers.length === 0) {
        throw new Error("ICE servers ausentes")
      }

      this.iceServers = data.ice_servers
      if (!data.turn_available) this.connectivityWarning = "Conectividade limitada em redes restritas."
    } catch (error) {
      if (error?.name === "AbortError") return

      this.iceServers = FALLBACK_ICE_SERVERS
      this.connectivityWarning = "Conectividade limitada em redes restritas."
      console.warn("[video-room] ICE servers fallback", error?.name)
    }
  }

  connectChannel() {
    this.subscription = this.consumer.subscriptions.create(
      { channel: "VideoRoomChannel", appointment_id: this.appointmentIdValue, client_id: this.clientId },
      {
        connected: () => {
          this.channelConnected = true
          this.updateStatus("Conectado a sala. Aguardando a outra pessoa...")
          this.announceReady()
        },
        disconnected: () => {
          this.channelConnected = false
          this.updateStatus("Conexao com a sala interrompida. Tentando reconectar...")
        },
        rejected: () => this.updateStatus("Acesso negado a sala de video."),
        received: (data) => this.enqueueSignalTask(() => this.handleSignal(data))
      }
    )
  }

  handleSignal(data) {
    if (!data || data.client_id === this.clientId) return

    // A mesma pessoa entrou na consulta por outro dispositivo/aba: so um
    // dispositivo por pessoa fica na sala, e o mais recente vence.
    const fromMyself = Number(data.sender_id) === this.currentUserIdValue
    if (fromMyself && data.type === "participant_joined") return this.leaveReplacedByAnotherDevice()
    if (fromMyself) return
    if (data.target_client_id && String(data.target_client_id) !== this.clientId) return

    const remoteClientId = String(data.client_id || "")
    // Reconexao do mesmo dispositivo volta a valer; qualquer outro sinal de
    // quem ja saiu e resto em transito e e descartado.
    if (data.type === "participant_joined") this.departedClientIds.delete(remoteClientId)
    if (this.departedClientIds.has(remoteClientId)) return
    if (this.peerClientId && remoteClientId && remoteClientId !== this.peerClientId && data.type !== "participant_joined") return

    switch (data.type) {
      case "participant_joined":
        // Outro dispositivo da mesma pessoa do outro lado: troca de peer na hora,
        // sem esperar o dispositivo antigo cair (ele pode so ter perdido a rede).
        if (this.peerClientId && remoteClientId !== this.peerClientId) this.forgetPeer()

        this.updateStatus("Outro participante entrou. Preparando a chamada...")
        this.announceReady()
        return
      case "ready":
        if (!this.localSetupComplete) {
          this.pendingPeerReady = data
          return
        }
        return this.handlePeerReady(data)
      case "offer":
      case "answer":
        if (!this.selectPeer(remoteClientId)) return
        return this.acceptDescription(data.description, data.sender_id, data.client_id)
      case "ice_candidate":
        if (!this.selectPeer(remoteClientId)) return
        return this.acceptCandidate(data.candidate)
      case "participant_left":
        this.updateStatus("O outro participante saiu da sala.")
        this.forgetPeer()
        this.announceReady()
        return
      default:
        return
    }
  }

  forgetPeer() {
    if (this.peerClientId) this.departedClientIds.add(this.peerClientId)
    this.stopCallTimer()
    this.peerClientId = null
    this.pendingPeerReady = null
    this.recoveryAttempts = 0
    this.closePeerConnection()
  }

  // disconnect() solta camera/microfone e sai do canal; o servidor avisa a
  // outra ponta com participant_left deste dispositivo.
  leaveReplacedByAnotherDevice() {
    this.replaced = true
    this.disconnect()
    this.updateStatus("Voce entrou nesta consulta em outro dispositivo.")
    if (this.hasChatInputTarget) this.chatInputTarget.disabled = true
    if (this.hasReplacedNoticeTarget) {
      this.replacedNoticeTarget.classList.remove("hidden")
      this.replacedNoticeTarget.classList.add("flex")
    }
  }

  announceReady() {
    if (!this.channelConnected || !this.localSetupComplete) return

    this.send({ type: "ready" })
  }

  selectPeer(remoteClientId) {
    if (!remoteClientId) return false
    if (this.peerClientId && this.peerClientId !== remoteClientId) return false

    this.peerClientId = remoteClientId
    return true
  }

  handlePeerReady(data) {
    if (!this.selectPeer(String(data.client_id || ""))) return

    this.updateStatus("Outro participante entrou. Conectando...")

    const isNew = !this.peerConnection
    const peerConnection = this.ensurePeerConnection()
    if (isNew) {
      this.recoveryAttempts = 0
      this.connectionStartedAt = performance.now()
    }

    // Reconexao de cabo com ICE ja morto: renegocia em vez de esperar.
    if (!isNew && ["failed", "disconnected"].includes(peerConnection.connectionState)) {
      this.recoverConnection()
    }

    this.armConnectionTimeout()
  }

  // O peer so entra em cena quando ambos terminaram a preparacao local. Isso
  // evita uma oferta perdida na sala vazia e ainda permite buscar TURN/camera
  // em paralelo com a conexao do Action Cable.
  ensurePeerConnection() {
    if (this.peerConnection) return this.peerConnection

    const peerConnection = new RTCPeerConnection({
      iceServers: this.iceServers,
      iceCandidatePoolSize: 2
    })
    this.peerConnection = peerConnection

    peerConnection.onnegotiationneeded = async () => {
      if (!this.peerClientId) return

      try {
        this.makingOffer = true
        await peerConnection.setLocalDescription()
        this.send({ type: "offer", description: peerConnection.localDescription })
      } catch (error) {
        this.logSignalError(error)
      } finally {
        this.makingOffer = false
      }
    }

    // Chat da consulta: canal de dados do proprio WebRTC, ponto a ponto e
    // cifrado. Nao passa pelo Rails nem pelo Solid Cable, entao nada e gravado
    // em lugar nenhum. negotiated + id fixo: as duas pontas criam o mesmo
    // canal sem precisar de troca extra de sinalizacao.
    const chatChannel = peerConnection.createDataChannel("chat", { negotiated: true, id: 0 })
    chatChannel.onopen = () => this.setChatAvailable(true)
    chatChannel.onclose = () => { if (this.chatChannel === chatChannel) this.setChatAvailable(false) }
    chatChannel.onmessage = (event) => this.receiveChatMessage(event.data)
    this.chatChannel = chatChannel

    peerConnection.onicecandidate = (event) => {
      if (!event.candidate) return

      this.send({ type: "ice_candidate", candidate: event.candidate.toJSON() })
    }

    peerConnection.ontrack = (event) => {
      // Monta o stream remoto na mao em vez de confiar em event.streams: ele
      // vem vazio em algumas negociacoes, e a versao anterior desistia ali —
      // faixa chegava e o video nunca aparecia.
      if (!this.remoteStream) this.remoteStream = new MediaStream()

      this.remoteStream.addTrack(event.track)

      // Reatribuir srcObject a cada faixa nova, e nao so na primeira: o
      // elemento <video> nao passa a desenhar uma faixa de video que entrou no
      // MediaStream DEPOIS da atribuicao. Como ontrack dispara separado para
      // audio e video (e audio costuma vir primeiro), atribuir so uma vez
      // deixa o audio tocando e o video preto para sempre.
      this.remoteVideoTarget.srcObject = this.remoteStream

      if (event.track.kind === "video") this.revealRemoteVideo()
    }

    peerConnection.onconnectionstatechange = () => {
      if (this.peerConnection !== peerConnection) return

      switch (peerConnection.connectionState) {
        case "connecting":
          return this.updateStatus("Conectando chamada...")
        case "connected": {
          this.clearConnectionTimeout()
          this.recoveryAttempts = 0
          const elapsed = this.connectionStartedAt ? Math.round(performance.now() - this.connectionStartedAt) : null
          if (elapsed) console.log("[video-room] connected", { elapsedMs: elapsed })
          this.startCallTimer()
          return this.updateStatus("Consulta em andamento")
        }
        case "disconnected":
          this.updateStatus("Conexao perdida. Aguardando reconexao...")
          return this.armConnectionTimeout(DISCONNECTION_GRACE_MS)
        case "failed":
          this.updateStatus("Falha na conexao de video. Tentando novamente...")
          return this.recoverConnection()
        case "closed":
          return this.updateStatus("Conexao encerrada.")
        default:
          return
      }
    }

    const localTracks = this.localStream?.getTracks() || []
    localTracks.forEach((track) => {
      if (track.kind === "video" && "contentHint" in track) track.contentHint = "motion"
      peerConnection.addTrack(track, this.localStream)
    })

    // Sem camera/microfone local ainda queremos receber o do outro lado.
    if (!this.hasLocalVideoTrack()) peerConnection.addTransceiver("video", { direction: "recvonly" })
    if (!this.hasLocalAudioTrack()) peerConnection.addTransceiver("audio", { direction: "recvonly" })

    return peerConnection
  }

  async acceptDescription(description, senderId, senderClientId) {
    if (!description) return

    const peerConnection = this.ensurePeerConnection()
    const polite = this.politeFor(senderId, senderClientId)

    const readyForOffer = !this.makingOffer &&
      (peerConnection.signalingState === "stable" || this.isSettingRemoteAnswerPending)
    const offerCollision = description.type === "offer" && !readyForOffer

    this.ignoreOffer = !polite && offerCollision
    if (this.ignoreOffer) return

    try {
      this.isSettingRemoteAnswerPending = description.type === "answer"
      await peerConnection.setRemoteDescription(description)
      this.isSettingRemoteAnswerPending = false

      await this.flushPendingCandidates()

      if (description.type === "offer") {
        await peerConnection.setLocalDescription()
        this.send({ type: "answer", description: peerConnection.localDescription })
      }
    } catch (error) {
      this.isSettingRemoteAnswerPending = false
      this.logSignalError(error)
    }
  }

  async acceptCandidate(candidate) {
    if (!candidate) return
    if (!this.peerConnection?.remoteDescription) {
      this.pendingCandidates.push(candidate)
      return
    }

    try {
      await this.peerConnection.addIceCandidate(candidate)
    } catch (error) {
      // ignoreOffer suprime o ERRO de um candidato orfao da oferta descartada,
      // e so isso — o candidato sempre e oferecido ao ICE. Descarta-lo, como a
      // versao anterior fazia, matava a negociacao apos uma unica colisao.
      if (!this.ignoreOffer) this.logSignalError(error)
    }
  }

  async flushPendingCandidates() {
    if (!this.peerConnection?.remoteDescription) return

    const candidates = this.pendingCandidates
    this.pendingCandidates = []

    for (const candidate of candidates) {
      try {
        await this.peerConnection.addIceCandidate(candidate)
      } catch (error) {
        if (!this.ignoreOffer) this.logSignalError(error)
      }
    }
  }

  // Desempate deterministico e oposto nas duas pontas: decide quem cede numa
  // colisao de ofertas.
  politeFor(remoteUserId, remoteClientId) {
    const remoteId = Number(remoteUserId)
    if (Number.isNaN(remoteId)) return true

    if (this.currentUserIdValue !== remoteId) return this.currentUserIdValue > remoteId

    return String(this.clientId) > String(remoteClientId)
  }

  revealRemoteVideo() {
    this.remoteVideoTarget.classList.remove("hidden")
    this.remotePlaceholderTarget.classList.add("hidden")
    this.playRemoteVideo()
    this.updateStatus("Consulta em andamento")
  }

  // Sem um clique na pagina (ex.: sala aberta por link direto ou recarregada)
  // o navegador bloqueia video COM som e o play() falha: a imagem ficava preta.
  // Tocamos mudo para a imagem aparecer e pedimos um clique para o som.
  playRemoteVideo() {
    this.remoteVideoTarget.play().catch((error) => {
      if (error?.name !== "NotAllowedError") return

      this.remoteVideoTarget.muted = true
      this.remoteVideoTarget.play().catch(() => {})
      if (this.hasUnmuteButtonTarget) this.unmuteButtonTarget.classList.remove("hidden")
    })
  }

  enableRemoteAudio() {
    this.remoteVideoTarget.muted = false
    this.remoteVideoTarget.play().catch(() => {})
    this.unmuteButtonTarget.classList.add("hidden")
  }

  resetRemoteVideo() {
    this.remoteStream = null
    this.remoteVideoTarget.srcObject = null
    this.remoteVideoTarget.muted = false
    this.remoteVideoTarget.classList.add("hidden")
    this.remotePlaceholderTarget.classList.remove("hidden")
    if (this.hasUnmuteButtonTarget) this.unmuteButtonTarget.classList.add("hidden")
  }

  startCallTimer() {
    if (this.callTimer || !this.hasCallTimerTarget) return

    const startedAt = Date.now()
    const tick = () => {
      this.callTimerTarget.textContent = this.constructor.formatDuration(Date.now() - startedAt)
    }

    tick()
    this.callTimer = setInterval(tick, 1000)
    this.callTimerTarget.classList.remove("hidden")
  }

  stopCallTimer() {
    if (!this.callTimer) return

    clearInterval(this.callTimer)
    this.callTimer = null
    if (this.hasCallTimerTarget) this.callTimerTarget.classList.add("hidden")
  }

  armConnectionTimeout(delay = CONNECTION_TIMEOUT_MS) {
    this.clearConnectionTimeout()
    if (!this.peerConnection || !this.peerClientId) return

    this.connectionTimeout = setTimeout(() => {
      if (this.peerConnection?.connectionState === "connected") return

      this.recoverConnection()
    }, delay)
  }

  clearConnectionTimeout() {
    if (!this.connectionTimeout) return

    clearTimeout(this.connectionTimeout)
    this.connectionTimeout = null
  }

  recoverConnection() {
    if (this.recoveringConnection || !this.peerConnection || !this.peerClientId) return

    this.recoveringConnection = true

    try {
      if (this.recoveryAttempts === 0 && this.peerConnection.signalingState !== "closed") {
        this.recoveryAttempts += 1
        this.updateStatus("Reconectando a chamada...")
        this.peerConnection.restartIce()
        this.armConnectionTimeout()
        return
      }

      if (this.recoveryAttempts === 1) {
        this.recoveryAttempts += 1
        this.updateStatus("Refazendo a conexao de video...")
        this.closePeerConnection()
        this.connectionStartedAt = performance.now()
        this.ensurePeerConnection()
        this.armConnectionTimeout()
        return
      }

      this.clearConnectionTimeout()
      this.updateStatus("Nao foi possivel conectar o video. Verifique a rede ou tente entrar novamente.")
    } catch (error) {
      this.logSignalError(error)
      this.armConnectionTimeout()
    } finally {
      this.recoveringConnection = false
    }
  }

  closePeerConnection() {
    this.clearConnectionTimeout()

    const peerConnection = this.peerConnection
    this.peerConnection = null
    this.chatChannel = null
    this.setChatAvailable(false)
    peerConnection?.close()

    this.makingOffer = false
    this.ignoreOffer = false
    this.isSettingRemoteAnswerPending = false
    this.pendingCandidates = []
    this.resetRemoteVideo()
  }

  toggleMicrophone() {
    const tracks = this.localStream?.getAudioTracks() || []
    if (tracks.length === 0) return

    const enabled = !tracks[0].enabled
    tracks.forEach((track) => { track.enabled = enabled })
    this.updateToggleState(this.micButtonTarget, enabled, enabled ? "Desligar microfone" : "Ligar microfone")
  }

  toggleCamera() {
    const tracks = this.localStream?.getVideoTracks() || []
    if (tracks.length === 0) return

    const enabled = !tracks[0].enabled
    tracks.forEach((track) => { track.enabled = enabled })
    this.updateToggleState(this.cameraButtonTarget, enabled, enabled ? "Desligar camera" : "Ligar camera")
    this.showLocalVideoOff(!enabled)
  }

  toggleFullscreen() {
    if (document.fullscreenElement) return document.exitFullscreen()

    this.stageTarget.requestFullscreen?.()
  }

  leave() {
    if (!window.confirm("Deseja sair da consulta?")) return

    this.disconnect()
    window.location = this.element.dataset.videoRoomLeaveUrl
  }

  sendChat(event) {
    event.preventDefault()

    const body = this.chatInputTarget.value.trim()
    if (!body) return
    if (this.chatChannel?.readyState !== "open") return

    this.chatChannel.send(body)
    this.appendChatMessage(body, true)
    this.chatInputTarget.value = ""
  }

  receiveChatMessage(data) {
    const body = String(data)
    if (!body.trim() || body.length > MAX_CHAT_BODY_LENGTH) return

    this.appendChatMessage(body, false)
  }

  // O chat so funciona com a chamada conectada (ele vai pelo WebRTC).
  setChatAvailable(available) {
    if (!this.hasChatInputTarget || this.replaced) return

    this.chatInputTarget.disabled = !available
    this.chatInputTarget.placeholder = available ? "Escreva uma mensagem" : "O chat abre quando a chamada conectar"
  }

  appendChatMessage(body, outbound) {
    if (!body || !this.hasChatMessagesTarget) return
    if (this.hasChatEmptyTarget) this.chatEmptyTarget.remove()

    const bubble = document.createElement("p")
    bubble.className = outbound
      ? "ml-auto max-w-[85%] whitespace-pre-line break-words rounded-2xl rounded-br-md bg-[#4F7DF3] px-3 py-2 text-sm text-white"
      : "mr-auto max-w-[85%] whitespace-pre-line break-words rounded-2xl rounded-bl-md bg-slate-100 px-3 py-2 text-sm text-slate-700"
    // textContent, nunca innerHTML: o texto vem do outro participante.
    bubble.textContent = body

    this.chatMessagesTarget.append(bubble)
    this.chatMessagesTarget.scrollTop = this.chatMessagesTarget.scrollHeight
  }

  send(payload) {
    if (!this.subscription) return

    const signal = { ...payload }
    if (payload.type !== "ready" && this.peerClientId) signal.target_client_id = this.peerClientId
    this.subscription.send(signal)
  }

  enqueueSignalTask(task) {
    this.signalQueue = this.signalQueue
      .then(() => task())
      .catch((error) => this.logSignalError(error))

    return this.signalQueue
  }

  // Sem a faixa (camera/microfone negados ou ausentes) o botao nao tem o que
  // alternar: fica desabilitado e diz o motivo, em vez de nao fazer nada.
  disableUnavailableControls() {
    if (!this.hasLocalAudioTrack()) this.disableControl(this.micButtonTarget, "Microfone indisponivel")
    if (!this.hasLocalVideoTrack()) {
      this.disableControl(this.cameraButtonTarget, "Camera indisponivel")
      this.showLocalVideoOff(true)
    }
  }

  disableControl(button, label) {
    button.disabled = true
    button.setAttribute("aria-label", label)
    button.title = label
    button.classList.add("cursor-not-allowed", "opacity-50")
  }

  showLocalVideoOff(visible) {
    this.localVideoOffTarget.classList.toggle("hidden", !visible)
    this.localVideoOffTarget.classList.toggle("grid", visible)
  }

  updateToggleState(button, enabled, label) {
    button.setAttribute("aria-pressed", String(enabled))
    button.setAttribute("aria-label", label)
    button.title = label
    button.classList.toggle("bg-white", enabled)
    button.classList.toggle("text-[#16364A]", enabled)
    button.classList.toggle("bg-[#3C3124]/80", !enabled)
    button.classList.toggle("text-white", !enabled)
  }

  updateStatus(message) {
    if (this.hasStatusTarget) {
      const warnings = [this.mediaWarning, this.connectivityWarning].filter(Boolean)
      this.statusTarget.textContent = warnings.length > 0 ? `${message} ${warnings.join(" ")}` : message
    }
  }

  preferredVideoConstraints() {
    return {
      width: { ideal: 640, max: 1280 },
      height: { ideal: 360, max: 720 },
      frameRate: { ideal: 15, max: 24 }
    }
  }

  logSignalError(error) {
    if (error?.name === "InvalidStateError") {
      console.warn("[video-room] state mismatch during signaling", error?.message)
      return
    }

    console.error("[video-room] signaling error", error)
  }

  hasLocalVideoTrack() {
    return (this.localStream?.getVideoTracks() || []).some((track) => track.readyState === "live")
  }

  hasLocalAudioTrack() {
    return (this.localStream?.getAudioTracks() || []).some((track) => track.readyState === "live")
  }
}
