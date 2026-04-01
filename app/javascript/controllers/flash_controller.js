import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["toast"]
  static values = { timeout: { type: Number, default: 5000 } }

  connect() {
    this.toastTargets.forEach((el) => {
      const timer = window.setTimeout(() => this.dismissElement(el), this.timeoutValue)
      el.dataset.flashTimer = String(timer)
    })
  }

  dismiss(event) {
    event?.preventDefault?.()
    const toast = event?.currentTarget?.closest("[data-flash-target='toast']")
    if (toast) this.dismissElement(toast)
  }

  dismissElement(el) {
    const timer = el.dataset.flashTimer
    if (timer) window.clearTimeout(Number(timer))

    el.style.transition = "opacity 200ms ease, transform 200ms ease"
    el.style.opacity = "0"
    el.style.transform = "translateY(-4px)"

    window.setTimeout(() => {
      el.remove()
      if (!this.hasToastTarget) this.element.remove()
    }, 220)
  }
}

