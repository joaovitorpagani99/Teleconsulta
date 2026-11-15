import { Controller } from "@hotwired/stimulus"

const OUTPUT_SIZE = 512

export default class extends Controller {
  static targets = ["input", "editor", "stage", "image", "zoom"]

  load() {
    const file = this.inputTarget.files[0]
    if (!file || file === this.croppedFile || !file.type.startsWith("image/")) return

    this.source = file
    this.zoom = 1
    this.offsetX = 0
    this.offsetY = 0
    this.zoomTarget.value = "1"

    this.imageTarget.onload = () => {
      this.editorTarget.classList.remove("hidden")
      this.editorTarget.classList.add("flex")
      this.render()
      this.crop()
    }
    if (this.imageTarget.src) URL.revokeObjectURL(this.imageTarget.src)
    this.imageTarget.src = URL.createObjectURL(file)
  }

  zoomTo() {
    this.zoom = Number(this.zoomTarget.value)
    this.render()
  }

  startDrag(event) {
    if (!this.source) return

    this.dragging = { x: event.clientX, y: event.clientY, offsetX: this.offsetX, offsetY: this.offsetY }
    this.stageTarget.setPointerCapture?.(event.pointerId)
  }

  drag(event) {
    if (!this.dragging) return

    this.offsetX = this.dragging.offsetX + event.clientX - this.dragging.x
    this.offsetY = this.dragging.offsetY + event.clientY - this.dragging.y
    this.render()
  }

  endDrag() {
    if (!this.dragging) return

    this.dragging = null
    this.crop()
  }

  render() {
    const area = this.cropArea()
    this.offsetX = area.offsetX
    this.offsetY = area.offsetY

    this.imageTarget.style.width = `${this.imageTarget.naturalWidth * area.scale}px`
    this.imageTarget.style.height = `${this.imageTarget.naturalHeight * area.scale}px`
    this.imageTarget.style.transform = `translate(calc(-50% + ${area.offsetX}px), calc(-50% + ${area.offsetY}px))`
  }

  cropArea() {
    const stage = this.stageTarget.clientWidth
    const { naturalWidth, naturalHeight } = this.imageTarget
    const scale = Math.max(stage / naturalWidth, stage / naturalHeight) * this.zoom
    const maxX = ((naturalWidth * scale) - stage) / 2
    const maxY = ((naturalHeight * scale) - stage) / 2
    const offsetX = Math.min(Math.max(this.offsetX, -maxX), maxX)
    const offsetY = Math.min(Math.max(this.offsetY, -maxY), maxY)

    return {
      scale,
      offsetX,
      offsetY,
      x: (maxX - offsetX) / scale,
      y: (maxY - offsetY) / scale,
      size: stage / scale
    }
  }

  crop() {
    if (!this.source) return

    const area = this.cropArea()
    const canvas = document.createElement("canvas")
    canvas.width = OUTPUT_SIZE
    canvas.height = OUTPUT_SIZE

    const context = canvas.getContext("2d")
    context.fillStyle = "#ffffff"
    context.fillRect(0, 0, OUTPUT_SIZE, OUTPUT_SIZE)
    context.drawImage(this.imageTarget, area.x, area.y, area.size, area.size, 0, 0, OUTPUT_SIZE, OUTPUT_SIZE)

    canvas.toBlob((blob) => {
      if (!blob) return

      const name = `${this.source.name.replace(/\.[^.]+$/, "")}.jpg`
      this.croppedFile = new File([blob], name, { type: "image/jpeg" })
      const transfer = new DataTransfer()
      transfer.items.add(this.croppedFile)
      this.inputTarget.files = transfer.files
    }, "image/jpeg", 0.9)
  }
}
