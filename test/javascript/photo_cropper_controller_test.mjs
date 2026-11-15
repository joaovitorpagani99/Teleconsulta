import assert from "node:assert/strict"
import test from "node:test"
import { loadController } from "./support/controller_harness.mjs"

const PhotoCropperController = loadController("photo_cropper_controller.js")

function cropper({ width, height, zoom = 1, offsetX = 0, offsetY = 0 }) {
  const controller = new PhotoCropperController()
  controller.stageTarget = { clientWidth: 200 }
  controller.imageTarget = { naturalWidth: width, naturalHeight: height, style: {} }
  controller.zoom = zoom
  controller.offsetX = offsetX
  controller.offsetY = offsetY
  return controller
}

test("sem mexer, recorta o quadrado do centro da foto", () => {
  const area = cropper({ width: 800, height: 400 }).cropArea()

  assert.deepEqual({ x: area.x, y: area.y, size: area.size }, { x: 200, y: 0, size: 400 })
})

test("arrastar a foto para a direita mostra a parte da esquerda", () => {
  const area = cropper({ width: 800, height: 400, offsetX: 50 }).cropArea()

  assert.equal(area.x, 100)
})

test("nao deixa arrastar alem da borda da foto", () => {
  const area = cropper({ width: 800, height: 400, offsetX: 999, offsetY: 999 }).cropArea()

  assert.equal(area.offsetX, 100)
  assert.equal(area.offsetY, 0)
  assert.equal(area.x, 0)
})

test("zoom aproxima e recorta um pedaco menor", () => {
  const area = cropper({ width: 400, height: 400, zoom: 2 }).cropArea()

  assert.equal(area.size, 200)
  assert.equal(area.x, 100)
})
