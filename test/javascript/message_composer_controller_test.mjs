import assert from "node:assert/strict"
import test from "node:test"
import { loadController } from "./support/controller_harness.mjs"

const MessageComposerController = loadController("message_composer_controller.js")

function buildController() {
  const controller = new MessageComposerController()
  const calls = []
  controller.element = { requestSubmit: () => calls.push("submit"), reset: () => calls.push("reset") }
  controller.inputTarget = { focus: () => calls.push("focus"), dispatchEvent: (event) => calls.push(`event:${event.type}`) }
  return { controller, calls }
}

test("Enter envia; Shift+Enter, composicao de acento e outras teclas nao", () => {
  const cases = {
    "Enter": { event: { key: "Enter" }, submits: true },
    "Shift+Enter": { event: { key: "Enter", shiftKey: true }, submits: false },
    "Enter compondo acento": { event: { key: "Enter", isComposing: true }, submits: false },
    "outra tecla": { event: { key: "a" }, submits: false }
  }

  for (const [label, { event, submits }] of Object.entries(cases)) {
    const { controller, calls } = buildController()
    let prevented = false

    controller.submitOnEnter({ ...event, preventDefault: () => { prevented = true } })

    assert.equal(calls.includes("submit"), submits, label)
    assert.equal(prevented, submits, `${label}: so impede a quebra de linha quando envia`)
  }
})

test("limpa, encolhe e foca o campo so quando o envio deu certo", () => {
  const cases = {
    sucesso: { success: true, expected: [ "reset", "event:input", "focus" ] },
    falha: { success: false, expected: [] }
  }

  for (const [label, { success, expected }] of Object.entries(cases)) {
    const { controller, calls } = buildController()

    controller.resetAfterSend({ detail: { success } })

    assert.deepEqual(calls, expected, label)
  }
})
