import { Controller } from "@hotwired/stimulus"
import { createConsumer } from "@rails/actioncable"

const CHUNK_INTERVAL_MS = 250
const VIDEO_BITS_PER_SECOND = 350_000
const RECORDER_RESTART_DEBOUNCE_MS = 1000
const MAX_LIVE_DELAY_SECONDS = 1.5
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
    this.clientId = this.randomId("client")
    this.consumer = createConsumer()
    this.channelConnected = false
    this.remoteVideoReceived = false
    this.remoteStreamId = null
    this.lastRecorderRestartAt = 0
    this.appendQueue = []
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
    this.releaseRemoteMediaSource()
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
        this.handlePeerLeft()
        break
      default:
        break
    }
  }

  handlePeerReady() {
    this.updateStatus("Outro participante entrou. Recebendo video...")

    // O peer acabou de (re)conectar e o pipeline dele nao tem nosso cabecalho
    // WebM nem um keyframe. Reiniciar a gravacao produz um stream novo, que
    // ele adota pelo stream_id.
    this.restartLocalRecorder()
  }

  handlePeerLeft() {
    this.updateStatus("O outro participante saiu da sala.")

    // Nao derruba o pipeline: um participant_left costuma ser so um soluco de
    // rede, e o peer volta continuando o MESMO stream. Recriar o MediaSource
    // aqui descartaria a timeline valida a toa — a troca so acontece quando
    // chega um stream_id diferente.
    this.remoteVideoReceived = false
    this.remoteVideoTarget.classList.add("hidden")
    this.remotePlaceholderTarget.classList.remove("hidden")
  }

  startLocalRecorder() {
    if (!this.mimeType || !this.localStream || this.mediaRecorder) return

    // stream_id e seq ficam no closure: o stop() do restart ainda dispara um
    // ondataavailable com a cauda do stream antigo, que precisa ir rotulada
    // como tal e nao como o inicio do novo.
    const streamId = this.randomId("stream")
    let seq = 0

    this.lastRecorderRestartAt = Date.now()

    const recorder = new MediaRecorder(this.localStream, {
      mimeType: this.mimeType,
      videoBitsPerSecond: VIDEO_BITS_PER_SECOND
    })
    this.mediaRecorder = recorder

    recorder.onerror = (event) => this.logMediaError(event.error || event)
    recorder.ondataavailable = (event) => {
      if (event.data.size === 0) return

      seq += 1
      this.sendChunk(event.data, streamId, seq)
    }

    recorder.start(CHUNK_INTERVAL_MS)
  }

  restartLocalRecorder() {
    if (Date.now() - this.lastRecorderRestartAt < RECORDER_RESTART_DEBOUNCE_MS) return

    if (this.mediaRecorder) {
      this.mediaRecorder.stop()
      this.mediaRecorder = null
    }

    this.startLocalRecorder()
  }

  sendChunk(blob, streamId, seq) {
    // Serializa os envios: sem isso, dois blob.arrayBuffer() em voo podem
    // resolver fora de ordem e o peer recebe cluster antes do cabecalho.
    this.sendQueue = (this.sendQueue || Promise.resolve())
      .then(async () => {
        const buffer = await blob.arrayBuffer()

        this.subscription?.send({
          type: "media_chunk",
          stream_id: streamId,
          seq: seq,
          data: this.arrayBufferToBase64(buffer)
        })
      })
      .catch((error) => this.logMediaError(error))
  }

  receiveMediaChunk(data) {
    if (!data.data) return

    if (data.stream_id !== this.remoteStreamId) {
      // So da pra entrar num stream pelo primeiro chunk — e ele que carrega o
      // cabecalho WebM e o keyframe inicial. Chunk do meio de um stream ainda
      // nao adotado nao decodifica; descarta e espera o proximo restart do peer.
      if (data.seq !== 1) return

      this.remoteStreamId = data.stream_id
      this.initRemoteMediaSource()
    }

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

    this.releaseRemoteMediaSource()

    this.appendQueue = []
    this.sourceBuffer = null

    const mediaSource = new MediaSource()
    this.mediaSource = mediaSource
    this.remoteVideoTarget.src = URL.createObjectURL(mediaSource)
    this.remoteVideoTarget.onerror = () => this.logMediaError(this.remoteVideoTarget.error)

    mediaSource.addEventListener("sourceopen", () => {
      if (this.mediaSource !== mediaSource) return // superado por um stream mais novo

      try {
        const sourceBuffer = mediaSource.addSourceBuffer(this.mimeType)
        this.sourceBuffer = sourceBuffer

        sourceBuffer.addEventListener("error", (event) => this.logMediaError(event))
        sourceBuffer.addEventListener("updateend", () => {
          if (this.sourceBuffer !== sourceBuffer) return // buffer trocado por um stream mais novo

          if (!this.remoteVideoReceived) {
            this.remoteVideoReceived = true
            this.remoteVideoTarget.classList.remove("hidden")
            this.remotePlaceholderTarget.classList.add("hidden")
            this.remoteVideoTarget.play().catch(() => {})
            this.updateStatus("Consulta em andamento")
          }

          this.trimLiveDelay()
          this.pumpAppendQueue()
        })

        // Drena o que chegou enquanto o SourceBuffer ainda nao existia.
        this.pumpAppendQueue()
      } catch (error) {
        this.logMediaError(error)
      }
    }, { once: true })
  }

  releaseRemoteMediaSource() {
    if (!this.remoteVideoTarget.src) return

    URL.revokeObjectURL(this.remoteVideoTarget.src)
    this.remoteVideoTarget.removeAttribute("src")
  }

  trimLiveDelay() {
    const video = this.remoteVideoTarget
    const buffered = video.buffered

    if (buffered.length === 0) return

    // O buffer so cresce: sem isso a chamada vai atrasando indefinidamente em
    // relacao ao que o outro lado esta falando agora.
    const liveEdge = buffered.end(buffered.length - 1)
    if (liveEdge - video.currentTime <= MAX_LIVE_DELAY_SECONDS) return

    video.currentTime = Math.max(0, liveEdge - 0.1)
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

  randomId(prefix) {
    return window.crypto?.randomUUID?.() || `${prefix}-${Date.now()}-${Math.random().toString(16).slice(2)}`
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
