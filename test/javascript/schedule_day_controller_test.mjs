import assert from "node:assert/strict"
import test from "node:test"
import { fakeElement, loadController } from "./support/controller_harness.mjs"

const ScheduleDayController = loadController("schedule_day_controller.js")

function dayController(values) {
  const controller = new ScheduleDayController()
  controller.activeTarget = { checked: values.active ?? true }
  controller.fieldsTarget = fakeElement()
  controller.startsAtTarget = { value: values.startsAt }
  controller.endsAtTarget = { value: values.endsAt }
  controller.lunchStartsAtTarget = { value: values.lunchStartsAt ?? "" }
  controller.lunchEndsAtTarget = { value: values.lunchEndsAt ?? "" }
  controller.slotDurationTarget = { value: values.slot }
  controller.breakDurationTarget = { value: values.pause ?? "0" }
  controller.previewTarget = { textContent: "" }
  controller.closedLabelValue = "Sem atendimento neste dia."
  controller.emptyLabelValue = "Nenhum horario"
  return controller
}

test("lista os horarios respeitando sessao, intervalo e almoco", () => {
  const controller = dayController({ startsAt: "08:00", endsAt: "14:00", lunchStartsAt: "11:00", lunchEndsAt: "12:00", slot: "50", pause: "10" })

  controller.refresh()

  assert.equal(controller.previewTarget.textContent, "08:00 · 09:00 · 10:00 · 12:00 · 13:00")
})

test("sem almoco os horarios seguem ate o fim do expediente", () => {
  const controller = dayController({ startsAt: "13:00", endsAt: "16:00", slot: "60" })

  controller.refresh()

  assert.equal(controller.previewTarget.textContent, "13:00 · 14:00 · 15:00")
})

test("dia desmarcado mostra que nao ha atendimento e apaga os campos", () => {
  const controller = dayController({ active: false, startsAt: "08:00", endsAt: "18:00", slot: "60" })

  controller.refresh()

  assert.equal(controller.previewTarget.textContent, "Sem atendimento neste dia.")
  assert.ok(controller.fieldsTarget.classList.contains("opacity-40"))
})

test("avisa quando nenhuma sessao cabe no expediente", () => {
  const controller = dayController({ startsAt: "08:00", endsAt: "08:30", slot: "50" })

  controller.refresh()

  assert.equal(controller.previewTarget.textContent, "Nenhum horario")
})
