import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = {
    hideAfter: { type: Number, default: 2200 }
  }

  connect() {
    this.timeout = window.setTimeout(() => {
      this.element.remove()
    }, this.hideAfterValue)
  }

  disconnect() {
    if (this.timeout) window.clearTimeout(this.timeout)
  }
}
