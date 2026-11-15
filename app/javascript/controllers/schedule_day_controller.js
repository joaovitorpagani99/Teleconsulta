import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["active", "fields", "startsAt", "endsAt", "lunchStartsAt", "lunchEndsAt", "slotDuration", "breakDuration", "preview"]
  static values = { closedLabel: String, emptyLabel: String }

  connect() {
    this.refresh()
  }

  refresh() {
    const active = this.activeTarget.checked
    this.fieldsTarget.classList.toggle("opacity-40", !active)

    if (!active) {
      this.previewTarget.textContent = this.closedLabelValue
      return
    }

    const slots = this.slots()
    this.previewTarget.textContent = slots.length > 0 ? slots.join(" · ") : this.emptyLabelValue
  }

  slots() {
    const startsAt = toMinutes(this.startsAtTarget.value)
    const endsAt = toMinutes(this.endsAtTarget.value)
    const lunchStartsAt = toMinutes(this.lunchStartsAtTarget.value)
    const lunchEndsAt = toMinutes(this.lunchEndsAtTarget.value)
    const slot = Number(this.slotDurationTarget.value)
    const pause = Number(this.breakDurationTarget.value) || 0

    if (startsAt === null || endsAt === null || !(slot > 0)) return []

    const hasLunch = lunchStartsAt !== null && lunchEndsAt !== null
    const morning = slotsInWindow(startsAt, hasLunch ? lunchStartsAt : endsAt, slot, pause)
    const afternoon = hasLunch ? slotsInWindow(lunchEndsAt, endsAt, slot, pause) : []

    return morning.concat(afternoon).map(toClock)
  }
}

function toMinutes(value) {
  if (!value) return null

  const [hours, minutes] = value.split(":").map(Number)
  return (hours * 60) + minutes
}

function toClock(totalMinutes) {
  const hours = String(Math.floor(totalMinutes / 60)).padStart(2, "0")
  const minutes = String(totalMinutes % 60).padStart(2, "0")
  return `${hours}:${minutes}`
}

function slotsInWindow(from, to, slot, pause) {
  const starts = []

  for (let current = from; current + slot <= to; current += slot + pause) {
    starts.push(current)
  }

  return starts
}
