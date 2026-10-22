import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input"]

  connect() {
    this.inputTarget.focus()
  }

  // Enter envia; Shift+Enter quebra a linha. isComposing evita enviar no meio
  // de um acento ou de um teclado de composicao (IME).
  submitOnEnter(event) {
    if (event.key !== "Enter" || event.shiftKey || event.isComposing) return

    event.preventDefault()
    this.element.requestSubmit()
  }

  resetAfterSend(event) {
    if (!event.detail.success) return

    this.element.reset()
    // reset() nao dispara "input": avisa o textarea-autogrow para encolher.
    this.inputTarget.dispatchEvent(new Event("input"))
    this.inputTarget.focus()
  }
}
