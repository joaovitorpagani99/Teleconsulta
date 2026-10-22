import { readFileSync } from "node:fs"
import vm from "node:vm"

// Carrega um controller Stimulus de app/javascript/controllers sem navegador:
// tira os imports e expoe a classe. Cada arquivo de teste roda em processo
// proprio no `node --test`, entao os globais nao vazam entre arquivos.
export function loadController(fileName, globals = {}) {
  const path = new URL(`../../../app/javascript/controllers/${fileName}`, import.meta.url)
  const source = readFileSync(path, "utf8")
    .replace(/^import .*$/gm, "")
    .replace("export default class extends Controller", "globalThis.LoadedController = class extends Controller")

  globalThis.Controller = class {}
  Object.assign(globalThis, globals)
  vm.runInThisContext(source, { filename: path.pathname })

  return globalThis.LoadedController
}

// Elemento minimo: so o que os controllers usam (classes e atributos).
export function fakeElement(properties = {}) {
  const classes = new Set()
  const attributes = {}

  return {
    classList: {
      add: (...names) => names.forEach((name) => classes.add(name)),
      remove: (...names) => names.forEach((name) => classes.delete(name)),
      toggle: (name, force) => {
        const enabled = force ?? !classes.has(name)
        enabled ? classes.add(name) : classes.delete(name)
        return enabled
      },
      contains: (name) => classes.has(name)
    },
    setAttribute: (name, value) => { attributes[name] = String(value) },
    getAttribute: (name) => attributes[name],
    ...properties
  }
}
