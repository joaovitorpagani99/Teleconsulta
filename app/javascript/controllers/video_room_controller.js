import { Controller } from "@hotwired/stimulus"
import { createConsumer } from "@rails/actioncable"

const CHUNK_INTERVAL_MS = 250
const VIDEO_BITS_PER_SECOND = 350_000
const MIME_TYPE_CANDIDATES = [
  "video/webm;codecs=vp8,opus",
  "video/webm;codecs=vp9,opus",
  "video/webm"
]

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
    appointmentId: Number
  }

  async connect() {
    this.clientId = window.crypto?.randomUUID?.() || `client-${Date.now()}-${Math.random().toString(16).slice(2)}`
    this.consumer = createConsumer()
    this.channelConnected = false
    this.remoteVideoReceived = false
    this.appendQueue = []
    this.chunkSeq = 0
    this.mediaWarning = null
    this.mimeType = this.pickMimeType()

    if (!this.mimeType) {
      this.mediaWarning = "Este navegador nao suporta o formato de video usado na chamada."
    }

    await this.setupLocalMedia()
    this.initRemoteMediaSource()
    this.connectChannel()
    this.updateStatus("Aguardando a entrada do outro participante...")
  }

  disconnect() {
    this.mediaRecorder?.stop()
    this.subscription?.unsubscribe()
    this.localStream?.getTracks().forEach((track) => track.stop())
    if (this.remoteVideoTarget.src) URL.revokeObjectURL(this.remoteVideoTarget.src)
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

  connectChannel() {
    this.subscription = this.consumer.subscriptions.create(
      { channel: "VideoRoomChannel", appointment_id: this.appointmentIdValue, client_id: this.clientId },
      {
        connected: () => {
          this.channelConnected = true
          this.updateStatus("Conectado a sala. Aguardando a outra pessoa...")

          this.subscription?.send({ type: "ready" })
          this.startLocalRecorder()
        },
        disconnected: () => this.updateStatus("Conexao com a sala interrompida. Tentando reconectar..."),
        rejected: () => this.updateStatus("Acesso negado a sala de video."),
        received: (data) => this.handleSignal(data)
      }
    )
  }

  handleSignal(data) {
    if (!data || data.client_id === this.clientId) return

    switch (data.type) {
      case "participant_joined":
      case "ready":
        this.handlePeerReady()
        break
      case "media_chunk":
        this.receiveMediaChunk(data)
        break
      case "participant_left":
        this.updateStatus("O outro participante saiu da sala.")
        this.resetRemoteVideo()
        break
      default:
        break
    }
  }

  handlePeerReady() {
    this.updateStatus("Outro participante entrou. Recebendo video...")

    // O outro lado acabou de (re)conectar, entao o buffer dele esta zerado.
    // Reinicia nossa gravacao pra garantir que o primeiro chunk que ele
    // recebe tenha um keyframe novo — sem isso o video nunca decodifica
    // (o audio continua tocando porque nao depende de keyframe da mesma forma).
    this.restartLocalRecorder()
  }

  restartLocalRecorder() {
    if (this.mediaRecorder) {
      this.mediaRecorder.stop()
      this.mediaRecorder = null
    }

    this.startLocalRecorder()
  }

  startLocalRecorder() {
    if (!this.mimeType || !this.localStream || this.mediaRecorder) return

    this.mediaRecorder = new MediaRecorder(this.localStream, {
      mimeType: this.mimeType,
      videoBitsPerSecond: VIDEO_BITS_PER_SECOND
    })

    this.mediaRecorder.ondataavailable = (event) => {
      if (event.data.size === 0) return
      this.sendChunk(event.data)
    }

    this.mediaRecorder.start(CHUNK_INTERVAL_MS)
  }

  async sendChunk(blob) {
    const buffer = await blob.arrayBuffer()
    this.chunkSeq += 1

    this.subscription?.send({
      type: "media_chunk",
      seq: this.chunkSeq,
      data: this.arrayBufferToBase64(buffer)
    })
  }

  receiveMediaChunk(data) {
    if (!data.data) return

    // Enfileira mesmo se o sourceBuffer ainda nao estiver pronto — o primeiro
    // chunk carrega o cabecalho do WebM e nao pode ser descartado, senao o
    // restante do stream fica sem como ser decodificado.
    this.appendQueue.push(this.base64ToArrayBuffer(data.data))
    this.pumpAppendQueue()
  }

  pumpAppendQueue() {
    if (!this.sourceBuffer || this.sourceBuffer.updating) return
    if (!this.mediaSource || this.mediaSource.readyState !== "open") return
    if (this.appendQueue.length === 0) return

    const chunk = this.appendQueue.shift()

    try {
      this.sourceBuffer.appendBuffer(chunk)
    } catch (error) {
      this.logMediaError(error)
    }
  }

  initRemoteMediaSource() {
    if (!this.mimeType) return

    const mediaSource = new MediaSource()
    this.mediaSource = mediaSource
    this.sourceBuffer = null
    this.remoteVideoTarget.src = URL.createObjectURL(mediaSource)
    this.remoteVideoTarget.onerror = () => this.logMediaError(this.remoteVideoTarget.error)
    mediaSource.addEventListener("error", (event) => this.logMediaError(event))

    mediaSource.addEventListener("sourceopen", () => {
      if (this.mediaSource !== mediaSource) return // superado por um reset mais novo

      try {
        const sourceBuffer = mediaSource.addSourceBuffer(this.mimeType)
        this.sourceBuffer = sourceBuffer
        sourceBuffer.addEventListener("error", (event) => this.logMediaError(event))

        // Drena o que ja tiver se acumulado na fila enquanto o SourceBuffer
        // ainda nao existia.
        this.pumpAppendQueue()

        sourceBuffer.addEventListener("updateend", () => {
          if (this.sourceBuffer !== sourceBuffer) return // buffer trocado por um reset mais novo

          if (!this.remoteVideoReceived) {
            this.remoteVideoReceived = true
            this.remoteVideoTarget.classList.remove("hidden")
            this.remotePlaceholderTarget.classList.add("hidden")
            this.remoteVideoTarget.play().catch(() => {})
            this.updateStatus("Consulta em andamento")
          }
          this.pumpAppendQueue()
        })
      } catch (error) {
        this.logMediaError(error)
      }
    }, { once: true })
  }

  resetRemoteVideo() {
    this.remoteVideoReceived = false
    this.appendQueue = []
    this.remoteVideoTarget.classList.add("hidden")
    this.remotePlaceholderTarget.classList.remove("hidden")

    if (this.remoteVideoTarget.src) URL.revokeObjectURL(this.remoteVideoTarget.src)
    this.remoteVideoTarget.removeAttribute("src")

    this.initRemoteMediaSource()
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
    this.mediaRecorder?.stop()
    this.localStream?.getTracks().forEach((track) => track.stop())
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

  preferredVideoConstraints() {
    return {
      width: { ideal: 640, max: 1280 },
      height: { ideal: 360, max: 720 },
      frameRate: { ideal: 15, max: 24 }
    }
  }

  pickMimeType() {
    return MIME_TYPE_CANDIDATES.find((type) =>
      window.MediaRecorder?.isTypeSupported?.(type) && window.MediaSource?.isTypeSupported?.(type)
    ) || null
  }

  arrayBufferToBase64(buffer) {
    let binary = ""
    const bytes = new Uint8Array(buffer)
    const chunkSize = 0x8000

    for (let i = 0; i < bytes.length; i += chunkSize) {
      binary += String.fromCharCode.apply(null, bytes.subarray(i, i + chunkSize))
    }

    return window.btoa(binary)
  }

  base64ToArrayBuffer(base64) {
    const binary = window.atob(base64)
    const bytes = new Uint8Array(binary.length)

    for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i)

    return bytes.buffer
  }

  logMediaError(error) {
    console.error("[video-room] media error", error)
  }

  hasLocalVideoTrack() {
    return (this.localStream?.getVideoTracks() || []).some((track) => track.readyState === "live")
  }

  hasLocalAudioTrack() {
    return (this.localStream?.getAudioTracks() || []).some((track) => track.readyState === "live")
  }
}
