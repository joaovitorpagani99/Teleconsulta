import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["input"]

  connect() {
    this.inputTarget.focus()
  }

  submitOnEnter(event) {
    if (event.key !== "Enter" || event.shiftKey || event.isComposing) return

    event.preventDefault()
    this.element.requestSubmit()
  }

  resetAfterSend(event) {
    if (!event.detail.success) return

    this.element.reset()
    this.inputTarget.dispatchEvent(new Event("input"))
    this.inputTarget.focus()
  }
}
