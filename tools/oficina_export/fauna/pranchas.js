'use strict'
// node tools/oficina_export/fauna/pranchas.js <pasta externa nova> [id_do_modelo ...]
// Cada linha traz as oito direções, desde a frente, virando para a direita.
// No rodapé, player01 e três amostras de cada linha a 0,5×, na escala do mundo.
const fs = require('node:fs')
const path = require('node:path')
const crypto = require('node:crypto')
const { PNG } = require('pngjs')
const catalog = require('./WILDLIFE_ASSET_MANIFEST.json')
const atlas = require('./atlas.json')

function playerFrame() {
  const file = '../../texture_sources/player01_original/assets/characters/player01/base/character_base_idle_4dir_176x152.png'
  const image = PNG.sync.read(fs.readFileSync(path.resolve(__dirname, file)))
  const frame = new PNG({ width: 34, height: 98 })
  PNG.bitblt(image, frame, 71, 34, frame.width, frame.height, 0, 0)
  return { ...frame, pixels: new Uint32Array(frame.data.buffer, frame.data.byteOffset, frame.width * frame.height) }
}

function sheet(rig, species, model, player) {
  const young = model.name.endsWith('_young')
  const scale = rig.units(species, young)
  const clips = model.animations
  const actions = ['idle', clips.gallop ? 'gallop' : 'walk', clips.grab ? 'grab' : clips.attack ? 'attack' : 'eat']
  const samples = actions.map((action, row) => {
    const [, count, fps, hit] = clips[action]
    const index = row === 0 ? 0 : row === 1 ? Math.floor(count / 4) : hit >= 0 ? hit : Math.floor(count / 2)
    return { action, index, count, fps }
  })
  const rows = samples.map(({action, index, count}) => Array.from({ length: 8 }, (_, dir) =>
    rig.frame(species, young, action, dir, index, count, scale)))
  const frames = rows.flat()
  const w = Math.max(...frames.map(f => f.width))
  const h = Math.max(...frames.map(f => f.height))
  const zoom = Math.max(1, Math.min(10, Math.floor(146 / w), Math.floor(128 / h)))
  const cell = w * zoom + 6, row = h * zoom + 6
  const foot = Math.ceil(w / 2) + 6
  const width = Math.max(cell * 8, 94 + foot * 9)
  const height = row * 3 + Math.max(80, Math.ceil(h / 2) + 6)
  const out = new PNG({ width, height })
  const pixels = new Uint32Array(out.data.buffer, out.data.byteOffset, width * height)
  function draw(f, cx, bottom, z) {
    const left = Math.floor(cx - f.width * z / 2)
    const top = bottom - Math.ceil(f.height * z)
    for (let j = 0; j < f.height * z; j++) for (let i = 0; i < f.width * z; i++) {
      const color = f.pixels[Math.floor(j / z) * f.width + Math.floor(i / z)]
      if (color >>> 24) pixels[(top + j) * width + left + i] = color
    }
  }
  pixels.fill(0xff8eaa85)
  const start = Math.floor((width - foot * 9 - 94) / 2)
  draw(player, start + 47, height - 3, 0.5)
  for (const [r, poses] of rows.entries()) {
    pixels.fill(r === 1 ? 0xffc5d5d8 : 0xffcfdfec, r * row * width, (r + 1) * row * width)
    for (const [d, pose] of poses.entries()) draw(pose, width / 2 + (d - 3.5) * cell, row * (r + 1) - 3, zoom)
    for (const [k, dir] of [0, 7, 6].entries()) draw(poses[dir], start + 94 + foot * (3 * r + k + 0.5), height - 3, 0.5)
  }
  return { image: out, zoom, samples }
}

function generate(output, ids, source = path.join(__dirname, 'rig.js')) {
  if (!output) throw Error('Indique uma pasta externa nova para as pranchas.')
  const rig = require(source)
  const sha256 = crypto.createHash('sha256').update(fs.readFileSync(source)).digest('hex')
  const selected = atlas.filter(m => !ids.length || ids.includes(m.name))
  const missing = ids.filter(id => !selected.some(m => m.name === id))
  if (missing.length) throw Error('Modelo desconhecido ' + missing.join(', '))
  const player = playerFrame()
  const records = []
  fs.mkdirSync(output)
  for (const model of selected) {
    const species = catalog.find(s => s.models.some(m => m.id === model.name))
    const { image, zoom, samples } = sheet(rig, species, model, player)
    fs.writeFileSync(path.join(output, model.name + '.png'), PNG.sync.write(image))
    records.push({ id: model.name, zoom, samples })
  }
  fs.writeFileSync(path.join(output, 'provas.json'), JSON.stringify({ sha256, records }, null, 2) + '\n')
}

if (require.main === module) generate(process.argv[2], process.argv.slice(3))
module.exports = { generate }
