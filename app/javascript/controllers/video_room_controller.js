import { Controller } from "@hotwired/stimulus"
import { createConsumer } from "@rails/actioncable"

export default class extends Controller {
  static targets = [
    "localVideo",
    "remoteVideo",
    "remotePlaceholder",
    "status",
    "micButton",
    "cameraButton"
  ]

  static values = {
    appointmentId: Number,
    currentUserId: Number,
    turnUrl: String,
    turnUsername: String,
    turnCredential: String
  }

  async connect() {
    this.consumer = createConsumer()
    this.pendingCandidates = []
    this.connectionStatus = "connecting"
    this.makingOffer = false
    this.ignoreOffer = false
    this.signalQueue = Promise.resolve()
    this.remoteVideoReceived = false
    this.reofferTimeout = null

    await this.setupLocalMedia()
    this.createPeerConnection()
    this.connectChannel()
    this.updateStatus("Aguardando a entrada do outro participante...")
  }

  disconnect() {
    if (this.reofferTimeout) clearTimeout(this.reofferTimeout)
    this.subscription?.unsubscribe()
    this.peerConnection?.close()
    this.localStream?.getTracks().forEach((track) => track.stop())
  }

  async setupLocalMedia() {
    try {
      this.localStream = await navigator.mediaDevices.getUserMedia({
        video: {
          width: { ideal: 640, max: 1280 },
          height: { ideal: 360, max: 720 },
          frameRate: { ideal: 15, max: 24 }
        },
        audio: {
          echoCancellation: true,
          noiseSuppression: true,
          autoGainControl: true
        }
      })
      this.localVideoTarget.srcObject = this.localStream
      this.localVideoTarget.muted = true
      this.localVideoTarget.play().catch(() => {})
    } catch (error) {
      this.updateStatus("Nao foi possivel acessar camera e microfone.")
    }
  }

  createPeerConnection() {
    if (this.peerConnection) return

    this.peerConnection = new RTCPeerConnection({
      iceServers: this.iceServers()
    })

    this.localStream?.getTracks().forEach((track) => {
      const sender = this.peerConnection.addTrack(track, this.localStream)
      this.tuneSender(sender, track)
    })

    this.peerConnection.onicecandidate = (event) => {
      if (!event.candidate) return

      this.subscription?.send({
        type: "ice_candidate",
        candidate: event.candidate.toJSON()
      })
    }

    this.peerConnection.ontrack = (event) => {
      const [stream] = event.streams
      if (!stream) return

      if (event.track?.kind !== "video") {
        this.updateStatus("Conexao estabelecida, aguardando video do outro participante...")
        return
      }

      this.remoteVideoReceived = true
      this.remoteVideoTarget.srcObject = stream
      this.remoteVideoTarget.classList.remove("hidden")
      this.remotePlaceholderTarget.classList.add("hidden")
      this.remoteVideoTarget.play().catch(() => {})
      this.updateStatus("Consulta em andamento")
    }

    this.peerConnection.onconnectionstatechange = () => {
      const state = this.peerConnection.connectionState

      if (state === "disconnected" || state === "failed" || state === "closed") {
        this.remoteVideoReceived = false
        this.remoteVideoTarget.srcObject = null
        this.remoteVideoTarget.classList.add("hidden")
        this.remotePlaceholderTarget.classList.remove("hidden")
      }

      if (state === "connecting") this.updateStatus("Conectando chamada...")
      if (state === "connected" || state === "completed") {
        this.updateStatus("Consulta em andamento")
        this.scheduleReofferIfNoVideo()
      }
      if (state === "failed") this.updateStatus("Falha na conexao de video. Tente recarregar a pagina.")
      if (state === "disconnected") this.updateStatus("Conexao perdida. Aguardando reconexao...")
      if (state === "closed") this.updateStatus("Conexao encerrada.")
    }

    this.peerConnection.oniceconnectionstatechange = () => {
      const state = this.peerConnection.iceConnectionState
      if (state !== "failed" && state !== "disconnected") return

      this.retryConnection()
    }
  }

  connectChannel() {
    this.subscription = this.consumer.subscriptions.create(
      { channel: "VideoRoomChannel", appointment_id: this.appointmentIdValue },
      {
        connected: () => this.updateStatus("Conectado a sala. Aguardando a outra pessoa..."),
        disconnected: () => this.updateStatus("Conexao com a sala interrompida. Tentando reconectar..."),
        rejected: () => this.updateStatus("Acesso negado a sala de video."),
        received: (data) => {
          this.signalQueue = this.signalQueue
            .then(() => this.handleSignal(data))
            .catch((error) => this.logSignalError(error))
        }
      }
    )
  }

  iceServers() {
    const servers = [{ urls: "stun:stun.l.google.com:19302" }]

    if (this.turnUrlValue) {
      const turnServer = { urls: this.turnUrlValue }
      if (this.turnUsernameValue) turnServer.username = this.turnUsernameValue
      if (this.turnCredentialValue) turnServer.credential = this.turnCredentialValue
      servers.push(turnServer)
    }

    return servers
  }

  async handleSignal(data) {
    if (!data || data.sender_id === this.currentUserIdValue) return

    switch (data.type) {
      case "participant_joined":
        this.updateStatus("Outro participante entrou. Conectando...")
        await this.createOffer()
        break
      case "offer":
        await this.acceptOffer(data.offer, data.sender_id)
        break
      case "answer":
        await this.acceptAnswer(data.answer)
        break
      case "ice_candidate":
        await this.acceptCandidate(data.candidate)
        break
      case "participant_left":
        this.updateStatus("O outro participante saiu da sala.")
        this.remoteVideoReceived = false
        this.remoteVideoTarget.srcObject = null
        this.remoteVideoTarget.classList.add("hidden")
        this.remotePlaceholderTarget.classList.remove("hidden")
        break
      default:
        break
    }
  }

  async createOffer() {
    if (!this.peerConnection) return
    if (this.peerConnection.connectionState === "connected") return
    if (this.makingOffer) return
    if (this.peerConnection.signalingState !== "stable") return

    this.makingOffer = true

    try {
      const offer = await this.peerConnection.createOffer()
      await this.peerConnection.setLocalDescription(offer)

      this.subscription?.send({
        type: "offer",
        offer: this.peerConnection.localDescription
      })
    } catch (error) {
      this.logSignalError(error)
    } finally {
      this.makingOffer = false
    }
  }

  async acceptOffer(offer, senderId) {
    if (!this.peerConnection) return

    const isPolitePeer = this.politeFor(senderId)
    const offerCollision = this.makingOffer || this.peerConnection.signalingState !== "stable"

    this.ignoreOffer = !isPolitePeer && offerCollision
    if (this.ignoreOffer) return

    const remoteOffer = new RTCSessionDescription(offer)

    try {
      if (offerCollision) {
        await Promise.all([
          this.peerConnection.setLocalDescription({ type: "rollback" }),
          this.peerConnection.setRemoteDescription(remoteOffer)
        ])
      } else {
        await this.peerConnection.setRemoteDescription(remoteOffer)
      }

      await this.flushPendingCandidates()
      if (this.peerConnection.signalingState !== "have-remote-offer") return

      const answer = await this.peerConnection.createAnswer()
      await this.peerConnection.setLocalDescription(answer)

      this.subscription?.send({
        type: "answer",
        answer: this.peerConnection.localDescription
      })
    } catch (error) {
      this.logSignalError(error)
    }
  }

  async acceptAnswer(answer) {
    if (!this.peerConnection) return

    try {
      if (this.peerConnection.signalingState !== "have-local-offer") return

      await this.peerConnection.setRemoteDescription(new RTCSessionDescription(answer))
      await this.flushPendingCandidates()
      this.updateStatus("Consulta em andamento")
    } catch (error) {
      this.logSignalError(error)
    }
  }

  async acceptCandidate(candidate) {
    if (!this.peerConnection) return

    try {
      await this.peerConnection.addIceCandidate(new RTCIceCandidate(candidate))
    } catch (error) {
      this.pendingCandidates.push(candidate)
    }
  }

  toggleMicrophone() {
    this.localStream?.getAudioTracks().forEach((track) => {
      track.enabled = !track.enabled
      this.updateToggleState(this.micButtonTarget, track.enabled)
    })
  }

  toggleCamera() {
    this.localStream?.getVideoTracks().forEach((track) => {
      track.enabled = !track.enabled
      this.updateToggleState(this.cameraButtonTarget, track.enabled)
    })
  }

  leave() {
    this.localStream?.getTracks().forEach((track) => track.stop())
    this.peerConnection?.close()
    window.location = this.element.dataset.videoRoomLeaveUrl
  }

  updateToggleState(button, enabled) {
    button.setAttribute("aria-pressed", String(enabled))
    button.classList.toggle("bg-white", enabled)
    button.classList.toggle("text-[#16364A]", enabled)
    button.classList.toggle("bg-[#3C3124]/80", !enabled)
    button.classList.toggle("text-white", !enabled)
  }

  updateStatus(message) {
    if (this.hasStatusTarget) {
      this.statusTarget.textContent = message
    }
  }

  async flushPendingCandidates() {
    const candidates = [...this.pendingCandidates]
    this.pendingCandidates = []

    for (const candidate of candidates) {
      try {
        await this.peerConnection.addIceCandidate(new RTCIceCandidate(candidate))
      } catch (error) {
        this.pendingCandidates.push(candidate)
      }
    }
  }

  tuneSender(sender, track) {
    if (!sender || track.kind !== "video") return

    const parameters = sender.getParameters()
    if (!parameters.encodings || parameters.encodings.length === 0) {
      parameters.encodings = [{}]
    }

    parameters.encodings[0].maxBitrate = 350_000
    sender.setParameters(parameters).catch(() => {})
  }

  politeFor(remoteUserId) {
    const remoteId = Number(remoteUserId)
    if (Number.isNaN(remoteId)) return true

    return this.currentUserIdValue > remoteId
  }

  logSignalError(error) {
    if (error?.name === "InvalidStateError") return
    console.error("[video-room] signaling error", error)
  }

  scheduleReofferIfNoVideo() {
    if (this.reofferTimeout) clearTimeout(this.reofferTimeout)

    this.reofferTimeout = setTimeout(() => {
      if (!this.peerConnection) return
      if (this.remoteVideoReceived) return
      if (this.peerConnection.connectionState !== "connected") return

      this.updateStatus("Sincronizando video...")
      this.retryConnection()
    }, 2500)
  }

  retryConnection() {
    if (!this.peerConnection) return

    try {
      this.peerConnection.restartIce()
    } catch (_error) {
      return
    }

    this.signalQueue = this.signalQueue
      .then(() => this.createOffer())
      .catch((error) => this.logSignalError(error))
  }
}
