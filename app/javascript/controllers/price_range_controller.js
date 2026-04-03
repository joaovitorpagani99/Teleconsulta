import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["min", "max", "minOutput", "maxOutput", "rangeFill"]

  connect() {
    this.sync()
  }

  syncMin() {
    if (this.minValue > this.maxValue) {
      this.maxTarget.value = this.minValue
    }

    this.sync()
  }

  syncMax() {
    if (this.maxValue < this.minValue) {
      this.minTarget.value = this.maxValue
    }

    this.sync()
  }

  sync() {
    this.minOutputTarget.textContent = this.formatCurrency(this.minValue)
    this.maxOutputTarget.textContent = this.formatCurrency(this.maxValue)
    this.rangeFillTarget.style.left = `${this.startPercentage}%`
    this.rangeFillTarget.style.right = `${100 - this.endPercentage}%`
  }

  get minValue() {
    return Number(this.minTarget.value)
  }

  get maxValue() {
    return Number(this.maxTarget.value)
  }

  get startPercentage() {
    return this.percentageFor(this.minValue)
  }

  get endPercentage() {
    return this.percentageFor(this.maxValue)
  }

  percentageFor(value) {
    const min = Number(this.minTarget.min)
    const max = Number(this.maxTarget.max)

    if (max <= min) return 0

    return ((value - min) / (max - min)) * 100
  }

  formatCurrency(value) {
    return new Intl.NumberFormat("pt-BR", {
      style: "currency",
      currency: "BRL",
      minimumFractionDigits: 0
    }).format(value / 100)
  }
}
