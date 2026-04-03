import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["overlay", "panel"]
  static values = { side: String }

  connect() {
    this.handleKeydown = this.handleKeydown.bind(this)
    this.close()
  }

  disconnect() {
    this.disablePageLock()
    document.removeEventListener("keydown", this.handleKeydown)
  }

  open(event) {
    event?.preventDefault()
    this.overlayTarget.classList.remove("pointer-events-none", "opacity-0")
    this.overlayTarget.classList.add("pointer-events-auto", "opacity-100")
    this.panelTarget.classList.remove(this.closedTransformClass)
    this.panelTarget.classList.add("translate-x-0")
    this.panelTarget.setAttribute("aria-hidden", "false")
    this.enablePageLock()
    document.addEventListener("keydown", this.handleKeydown)
  }

  close(event) {
    event?.preventDefault()
    this.overlayTarget.classList.remove("pointer-events-auto", "opacity-100")
    this.overlayTarget.classList.add("pointer-events-none", "opacity-0")
    this.panelTarget.classList.remove("translate-x-0")
    this.panelTarget.classList.add(this.closedTransformClass)
    this.panelTarget.setAttribute("aria-hidden", "true")
    this.disablePageLock()
    document.removeEventListener("keydown", this.handleKeydown)
  }

  closeOnSuccess(event) {
    if (event.detail.success) {
      this.close()
    }
  }

  handleKeydown(event) {
    if (event.key === "Escape") {
      this.close()
    }
  }

  enablePageLock() {
    document.body.classList.add("overflow-hidden")
  }

  disablePageLock() {
    document.body.classList.remove("overflow-hidden")
  }

  get closedTransformClass() {
    return this.sideValue === "left" ? "-translate-x-full" : "translate-x-full"
  }
}
