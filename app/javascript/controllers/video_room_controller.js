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
    currentUserId: Number
  }

  async connect() {
    this.consumer = createConsumer()
    this.pendingCandidates = []
    this.connectionStatus = "connecting"

    await this.setupLocalMedia()
    this.createPeerConnection()
    this.connectChannel()
    this.updateStatus("Aguardando a entrada do outro participante...")
  }

  disconnect() {
    this.subscription?.unsubscribe()
    this.peerConnection?.close()
    this.localStream?.getTracks().forEach((track) => track.stop())
  }

  async setupLocalMedia() {
    try {
      this.localStream = await navigator.mediaDevices.getUserMedia({ video: true, audio: true })
      this.localVideoTarget.srcObject = this.localStream
      this.localVideoTarget.muted = true
    } catch (error) {
      this.updateStatus("Nao foi possivel acessar camera e microfone.")
    }
  }

  createPeerConnection() {
    if (this.peerConnection) return

    this.peerConnection = new RTCPeerConnection({
      iceServers: [
        { urls: "stun:stun.l.google.com:19302" }
      ]
    })

    this.localStream?.getTracks().forEach((track) => {
      this.peerConnection.addTrack(track, this.localStream)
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

      this.remoteVideoTarget.srcObject = stream
      this.remoteVideoTarget.classList.remove("hidden")
      this.remotePlaceholderTarget.classList.add("hidden")
      this.updateStatus("Consulta em andamento")
    }

    this.peerConnection.onconnectionstatechange = () => {
      const state = this.peerConnection.connectionState

      if (state === "disconnected" || state === "failed" || state === "closed") {
        this.remoteVideoTarget.srcObject = null
        this.remoteVideoTarget.classList.add("hidden")
        this.remotePlaceholderTarget.classList.remove("hidden")
      }
    }
  }

  connectChannel() {
    this.subscription = this.consumer.subscriptions.create(
      { channel: "VideoRoomChannel", appointment_id: this.appointmentIdValue },
      {
        received: (data) => this.handleSignal(data)
      }
    )
  }

  async handleSignal(data) {
    if (!data || data.sender_id === this.currentUserIdValue) return

    switch (data.type) {
      case "participant_joined":
        this.updateStatus("Outro participante entrou. Conectando...")
        await this.createOffer()
        break
      case "offer":
        await this.acceptOffer(data.offer)
        break
      case "answer":
        await this.acceptAnswer(data.answer)
        break
      case "ice_candidate":
        await this.acceptCandidate(data.candidate)
        break
      case "participant_left":
        this.updateStatus("O outro participante saiu da sala.")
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

    const offer = await this.peerConnection.createOffer()
    await this.peerConnection.setLocalDescription(offer)

    this.subscription?.send({
      type: "offer",
      offer: this.peerConnection.localDescription
    })
  }

  async acceptOffer(offer) {
    if (!this.peerConnection) return

    await this.peerConnection.setRemoteDescription(new RTCSessionDescription(offer))
    await this.flushPendingCandidates()
    const answer = await this.peerConnection.createAnswer()
    await this.peerConnection.setLocalDescription(answer)

    this.subscription?.send({
      type: "answer",
      answer: this.peerConnection.localDescription
    })
  }

  async acceptAnswer(answer) {
    if (!this.peerConnection) return

    await this.peerConnection.setRemoteDescription(new RTCSessionDescription(answer))
    await this.flushPendingCandidates()
    this.updateStatus("Consulta em andamento")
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
}
