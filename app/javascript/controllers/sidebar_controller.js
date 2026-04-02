import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["label", "toggleIcon", "collapsedFooter"]
  static values = { collapsed: Boolean }

  connect() {
    this.render()
  }

  toggle() {
    this.collapsedValue = !this.collapsedValue
    this.render()
  }

  render() {
    this.element.classList.toggle("w-72", !this.collapsedValue)
    this.element.classList.toggle("w-20", this.collapsedValue)

    this.labelTargets.forEach((element) => {
      element.classList.toggle("hidden", this.collapsedValue)
      element.classList.toggle("block", !this.collapsedValue)
    })

    if (this.hasCollapsedFooterTarget) {
      this.collapsedFooterTarget.classList.toggle("hidden", !this.collapsedValue)
      this.collapsedFooterTarget.classList.toggle("flex", this.collapsedValue)
    }

    if (this.hasToggleIconTarget) {
      this.toggleIconTarget.textContent = this.collapsedValue ? "→" : "←"
    }
  }
}