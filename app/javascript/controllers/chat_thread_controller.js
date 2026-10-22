import { Controller } from "@hotwired/stimulus"

// Distancia (px) do fim da conversa em que ainda consideramos que a pessoa
// esta acompanhando as mensagens novas.
const STICK_THRESHOLD = 80

export default class extends Controller {
  connect() {
    this.stickToBottom = true
    this.scrollToBottom()

    // Mensagem nova chega pelo refresh com morph: o elemento continua o mesmo,
    // so ganha filhos. So rola se a pessoa nao subiu para ler o historico.
    this.observer = new MutationObserver(() => {
      if (this.stickToBottom) this.scrollToBottom()
    })
    this.observer.observe(this.element, { childList: true, subtree: true })
  }

  disconnect() {
    this.observer?.disconnect()
  }

  trackPosition() {
    const distanceFromBottom = this.element.scrollHeight - this.element.scrollTop - this.element.clientHeight
    this.stickToBottom = distanceFromBottom < STICK_THRESHOLD
  }

  scrollToBottom() {
    requestAnimationFrame(() => {
      this.element.scrollTop = this.element.scrollHeight
    })
  }
}
