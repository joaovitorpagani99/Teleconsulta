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
    this.clientId = window.crypto?.randomUUID?.() || `client-${Date.now()}-${Math.random().toString(16).slice(2)}`
    this.consumer = createConsumer()
    this.pendingCandidates = []
    this.makingOffer = false
    this.ignoreOffer = false
    this.isSettingRemoteAnswerPending = false
    this.channelConnected = false
    this.pendingOfferRequest = false
    this.signalQueue = Promise.resolve()
    this.remoteVideoReceived = false
    this.reofferTimeout = null
    this.mediaWarning = null

    await this.setupLocalMedia()
    this.createPeerConnection()
    this.connectChannel()
    this.updateStatus("Aguardando a entrada do outro participante...")
  }

  disconnect() {
    this.clearReofferTimeout()
    this.subscription?.unsubscribe()
    this.peerConnection?.close()
    this.localStream?.getTracks().forEach((track) => track.stop())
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

  createPeerConnection() {
    if (this.peerConnection) return

    this.peerConnection = new RTCPeerConnection({
      iceServers: this.iceServers()
    })

    const localTracks = this.localStream?.getTracks() || []
    localTracks.forEach((track) => {
      if (track.readyState === "ended") return

      const sender = this.peerConnection.addTrack(track, this.localStream)
      this.tuneSender(sender, track)
    })

    if (!this.hasLocalVideoTrack()) {
      this.peerConnection.addTransceiver("video", { direction: "recvonly" })
    }

    if (!this.hasLocalAudioTrack()) {
      this.peerConnection.addTransceiver("audio", { direction: "recvonly" })
    }

    this.peerConnection.onnegotiationneeded = () => {
      this.enqueueCreateOffer()
    }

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

      if (this.remoteVideoTarget.srcObject !== stream) {
        this.remoteVideoTarget.srcObject = stream
      }

      if (event.track?.kind !== "video") {
        this.updateStatus("Conexao estabelecida, aguardando video do outro participante...")
        return
      }

      this.remoteVideoReceived = true
      this.remoteVideoTarget.classList.remove("hidden")
      this.remotePlaceholderTarget.classList.add("hidden")
      this.remoteVideoTarget.play().catch(() => {})
      this.updateStatus("Consulta em andamento")
    }

    this.peerConnection.onconnectionstatechange = () => {
      const state = this.peerConnection.connectionState

      if (state === "disconnected" || state === "failed" || state === "closed") {
        this.resetRemoteVideo()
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
      { channel: "VideoRoomChannel", appointment_id: this.appointmentIdValue, client_id: this.clientId },
      {
        connected: () => {
          this.channelConnected = true
          this.updateStatus("Conectado a sala. Aguardando a outra pessoa...")

          this.subscription?.send({ type: "ready" })

          if (this.pendingOfferRequest) {
            this.pendingOfferRequest = false
            this.enqueueCreateOffer()
          }

          // Safety net: if presence events are missed, still try to start signaling.
          setTimeout(() => this.requestOffer(), 700)
        },
        disconnected: () => this.updateStatus("Conexao com a sala interrompida. Tentando reconectar..."),
        rejected: () => this.updateStatus("Acesso negado a sala de video."),
        received: (data) => {
          this.enqueueSignalTask(() => this.handleSignal(data))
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
    if (!data || data.client_id === this.clientId) return

    switch (data.type) {
      case "participant_joined":
      case "ready":
        this.handlePeerReady()
        break
      case "offer":
        await this.acceptOffer(data.offer, data.sender_id, data.client_id)
        break
      case "answer":
        await this.acceptAnswer(data.answer)
        break
      case "ice_candidate":
        await this.acceptCandidate(data.candidate)
        break
      case "participant_left":
        this.updateStatus("O outro participante saiu da sala.")
        this.resetRemoteVideo()
        break
      default:
        break
    }
  }

  async createOffer() {
    if (!this.peerConnection) return
    if (!this.channelConnected) {
      this.pendingOfferRequest = true
      return
    }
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

  async acceptOffer(offer, senderId, senderClientId) {
    if (!this.peerConnection) return

    const isPolitePeer = this.politeFor(senderId, senderClientId)
    const readyForOffer = !this.makingOffer &&
      (this.peerConnection.signalingState === "stable" || this.isSettingRemoteAnswerPending)
    const offerCollision = !readyForOffer

    this.ignoreOffer = !isPolitePeer && offerCollision
    if (this.ignoreOffer) return

    const remoteOffer = new RTCSessionDescription(offer)

    try {
      if (offerCollision && this.peerConnection.signalingState === "have-local-offer") {
        await this.peerConnection.setLocalDescription({ type: "rollback" })
      }

      await this.peerConnection.setRemoteDescription(remoteOffer)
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

      this.isSettingRemoteAnswerPending = true
      await this.peerConnection.setRemoteDescription(new RTCSessionDescription(answer))
      this.isSettingRemoteAnswerPending = false
      await this.flushPendingCandidates()
      this.updateStatus("Consulta em andamento")
    } catch (error) {
      this.isSettingRemoteAnswerPending = false
      this.logSignalError(error)
    }
  }

  async acceptCandidate(candidate) {
    if (!this.peerConnection) return
    if (!candidate) return
    if (this.ignoreOffer) return

    if (!this.peerConnection.remoteDescription) {
      this.pendingCandidates.push(candidate)
      return
    }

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
      this.statusTarget.textContent = this.mediaWarning ? `${message} ${this.mediaWarning}` : message
    }
  }

  async flushPendingCandidates() {
    if (!this.peerConnection?.remoteDescription) return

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

  preferredVideoConstraints() {
    return {
      width: { ideal: 640, max: 1280 },
      height: { ideal: 360, max: 720 },
      frameRate: { ideal: 15, max: 24 }
    }
  }

  politeFor(remoteUserId, remoteClientId) {
    const remoteId = Number(remoteUserId)
    if (Number.isNaN(remoteId)) return true

    if (this.currentUserIdValue !== remoteId) {
      return this.currentUserIdValue > remoteId
    }

    return String(this.clientId) > String(remoteClientId)
  }

  logSignalError(error) {
    if (error?.name === "InvalidStateError") {
      console.warn("[video-room] state mismatch during signaling", error?.message)
      return
    }
    console.error("[video-room] signaling error", error)
  }

  handlePeerReady() {
    this.updateStatus("Outro participante entrou. Conectando...")
    this.requestOffer()
  }

  resetRemoteVideo() {
    this.remoteVideoReceived = false
    this.remoteVideoTarget.srcObject = null
    this.remoteVideoTarget.classList.add("hidden")
    this.remotePlaceholderTarget.classList.remove("hidden")
  }

  clearReofferTimeout() {
    if (this.reofferTimeout) clearTimeout(this.reofferTimeout)
  }

  scheduleReofferIfNoVideo() {
    this.clearReofferTimeout()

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

    this.enqueueCreateOffer()
  }

  requestOffer() {
    if (!this.channelConnected) {
      this.pendingOfferRequest = true
      return
    }

    this.enqueueCreateOffer()
  }

  enqueueCreateOffer() {
    this.enqueueSignalTask(() => this.createOffer())
  }

  enqueueSignalTask(task) {
    this.signalQueue = this.signalQueue
      .then(() => task())
      .catch((error) => this.logSignalError(error))

    return this.signalQueue
  }

  hasLocalVideoTrack() {
    return (this.localStream?.getVideoTracks() || []).some((track) => track.readyState === "live")
  }

  hasLocalAudioTrack() {
    return (this.localStream?.getAudioTracks() || []).some((track) => track.readyState === "live")
  }
}
