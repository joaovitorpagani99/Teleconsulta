import assert from "node:assert/strict"
import test from "node:test"
import { loadController } from "./support/controller_harness.mjs"

let onMutation
const ChatThreadController = loadController("chat_thread_controller.js", {
  requestAnimationFrame: (callback) => callback(),
  MutationObserver: class {
    constructor(callback) { onMutation = callback }
    observe() {}
    disconnect() {}
  }
})

test("mensagem nova rola ate o fim so se a pessoa estava acompanhando o fim", () => {
  const cases = {
    "perto do fim": { scrollTop: 560, rolou: true },
    "lendo o historico": { scrollTop: 100, rolou: false }
  }

  for (const [label, { scrollTop, rolou }] of Object.entries(cases)) {
    const controller = new ChatThreadController()
    controller.element = { scrollHeight: 1000, clientHeight: 400, scrollTop: 0 }
    controller.connect()

    controller.element.scrollTop = scrollTop
    controller.trackPosition()
    controller.element.scrollHeight = 1200
    onMutation()

    assert.equal(controller.element.scrollTop === 1200, rolou, label)
  }
})
