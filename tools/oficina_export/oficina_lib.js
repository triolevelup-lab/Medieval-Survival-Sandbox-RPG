// Motor do exportador: abre a CÓPIA DE TRABALHO da Oficina de personagens num Chromium sem janela e chama o
// renderizador da própria oficina (CharacterRenderer2). Nada de desenho próprio: os pixels vêm da oficina.
// Requer Node + Playwright (Chromium). Ver LEIA-ME.md.
const { chromium } = require('playwright');
const fs = require('fs');

// Protagonista player01: parâmetros da oficina v1 (assets/characters/player01/metadata/RELATORIO.md).
// O tronco foi afinado (ombros, peito, cintura, quadril, barriga) porque o motor v2 desenha o tronco mais largo
// com os mesmos números; assim a silhueta fica igual à do player01 em terra. Cabeça, altura e membros: iguais.
const P01 = {
  p: { age: 18, sex: 'm', height: 1.75, headSize: 1, shoulderW: 1.04, chestW: 1.0, waistW: 0.86, hipW: 0.9, armLen: 1, legLen: 1,
       torsoVol: 1.03, belly: 0.8, armVol: 1.1, legVol: 1.08, neckW: 1.03, spineCurve: 0.02, neckFwd: 0.03, shoulderSlope: 0.08,
       lean: 0.01, kneeFlex: 0.02, armFwd: 0.04 },
  // cabelo castanho-escuro do player01 (#4b3527, tom principal da paleta castanho_escuro), olhos verdes, pele média
  look: { skin: 'media', hair: '#4b3527', hairStyle: 'short', tunic: 'linho', eyes: 'verde' },
  // camiseta cinza-clara de manga curta, calça azul-escura, jaqueta bege amarrada na cintura (faixa), tênis claros
  outfit: 'top shirt cdd0d6 91949e; sleeves short cdd0d6 91949e; legs pants 46629a 283f68; feet shoes e6e8ee b9bcc4; waist sash d2b17d 96764b',
};
// Paletas das armaduras do jogo (as mesmas 5 cores das folhas de terra).
const ARMOR_RAMPS = {
  acolchoada: ['#ecca94', '#c4935f', '#b08151', '#83603a', '#523a22'],      // = A_ARMOR da oficina
  madeira: ['#f0bd78', '#c98c52', '#b57a45', '#80532d', '#4f311a'],         // Peitoral de Madeira (0.6.0)
};
// Linhas da folha no jogo: down = S, up = N, left = W DESENHADA (sem espelho), right = E.
const DIRS_4 = [['down', 0], ['up', 4], ['left', 6], ['right', 2]];

async function open(htmlPath) {
  const browser = await chromium.launch();
  const page = await browser.newPage();
  const errs = [];
  page.on('pageerror', e => errs.push(e.message));
  await page.goto('file://' + htmlPath, { waitUntil: 'load', timeout: 120000 });
  if (!(await page.evaluate(() => !!window.__oficina))) throw new Error('cópia de trabalho sem a extensão de exportação: ' + errs.join(' | '));
  await page.evaluate(() => {
    const O = window.__oficina;
    // quadro do player01: 176 x 152, origem (88, 128), 57,23 px/m (o 96 x 128 da oficina com margem)
    const ppu = (128 - 6) * 0.76 / 1.62;
    O.FRAMES.p01 = { w: 176, h: 152, label: 'player01 176 x 152' };
    O._fsCache.p01 = { key: 'p01', w: 176, h: 152, ppu, ox: 88, oy: 128 };
    O.ARMOR0 = O.A_ARMOR.map(c => c.slice());
    O.setup = (cfg) => {
      const m = O.models[0];
      m.p = { ...m.preset.p, ...cfg.p };
      m.look = { ...m.preset.look, ...cfg.look };
      m.outfit = cfg.outfit ? O.buildOutfit(cfg.outfit) : null;
      m.touch();
      // mesma luz, contorno e limpeza do player01 em terra; sem sombra (o jogo tem a própria), sem arma e ferramenta
      Object.assign(O.S, { mode: 'final', lightAng: -37, elev: 35, outline: 'selout', inner: 'soft', cleanup: true, shadow: false,
        armor: !!cfg.armor, weapon: 'off', tool: 'off' });
      O.S.dirMode[6] = 'manual';   // oeste desenhado direto (luz e mão certas), como as folhas de terra
      const ramp = cfg.armorRamp || null;
      O.A_ARMOR.forEach((c, i) => { const h = ramp ? ramp[i] : null; const v = h ? [parseInt(h.slice(1, 3), 16), parseInt(h.slice(3, 5), 16), parseInt(h.slice(5, 7), 16)] : O.ARMOR0[i]; c[0] = v[0]; c[1] = v[1]; c[2] = v[2]; });
      O.S.ver++; O.renderer.clear();
      return m;
    };
    // Um quadro. o = {layer ('comp' | 2), water (false | 'clip')}. Sem efeitos (respingos) e sem água desenhada.
    O.frame = (anim, f, dir, o) => {
      const def = O.ANIMS[anim], fx = def.fx;
      def.fx = null;
      try {
        return O.renderer.render(O.models[0], anim, f, dir, { frameKey: 'p01', base: true, layer: o.layer ?? 'comp',
          water: o.water ?? false, shadow: false, mode: 'final' });
      } finally { def.fx = fx; }
    };
    // Quadro LIMPO + marca de submersão no alfa, calculada pela própria oficina: o mesmo quadro renderizado no modo
    // de água 'clip' (plano da água em 3D com o z-buffer) diz quais pixels estão abaixo da superfície.
    // alfa 254 = abaixo da superfície; 253 = linha de contato com a superfície; 255 = acima da água. Cor intacta.
    O.frameMasked = (anim, f, dir, o) => {
      const clean = O.frame(anim, f, dir, { layer: o.layer, water: false });
      const lvl = O.waterLevel(O.ANIMS[anim], O.models[0].dims.H);
      const out = new Uint8ClampedArray(clean.img.data);
      const st = { under: 0, line: 0, above: 0, partial: 0 };
      if (lvl != null && o.mask !== false) {
        const comp = (o.layer ?? 'comp') === 'comp';
        const ref = O.frame(anim, f, dir, { layer: 'comp', water: 'clip' }).img.data;
        const refClean = comp ? clean.img.data : O.frame(anim, f, dir, { layer: 'comp', water: false }).img.data;
        for (let i = 0; i < out.length; i += 4) {
          if (!out[i + 3]) continue;
          if (out[i + 3] < 255) { st.partial++; continue; }
          if (!refClean[i + 3]) { st.above++; continue; }
          if (ref[i + 3] < 255) { out[i + 3] = 254; st.under++; }
          else if (ref[i] === 214 && ref[i + 1] === 240 && ref[i + 2] === 255 && !(refClean[i] === 214 && refClean[i + 1] === 240 && refClean[i + 2] === 255)) { out[i + 3] = 253; st.line++; }
          else st.above++;
        }
      } else for (let i = 3; i < out.length; i += 4) if (out[i]) { if (out[i] < 255) st.partial++; else st.above++; }
      const b = clean.bones;   // 4 = cabeça, 5 = topo da cabeça (pixels do quadro)
      return { data: out, fs: clean.fs, st, level: lvl, head: [Math.round(b[8]), Math.round(b[9])], headTop: [Math.round(b[10]), Math.round(b[11])] };
    };
    // Folha (linhas = direções, colunas = quadros) em bytes RGBA crus: sem canvas, que pré-multiplica o alfa.
    O.sheetMasked = (anim, dirs, o) => {
      const def = O.ANIMS[anim], cols = def.frames;
      let buf = null, fsz = null, lvl = null, W = 0; const st = { under: 0, line: 0, above: 0, partial: 0 }, heads = [];
      dirs.forEach((dir, r) => { const hr = []; for (let c = 0; c < cols; c++) {
        const res = O.frameMasked(anim, c, dir, o); lvl = res.level;
        for (const k in st) st[k] += res.st[k];
        if (!buf) { fsz = res.fs; W = fsz.w * cols; buf = new Uint8Array(W * fsz.h * dirs.length * 4); }
        for (let y = 0; y < fsz.h; y++) buf.set(res.data.subarray(y * fsz.w * 4, (y + 1) * fsz.w * 4), ((r * fsz.h + y) * W + c * fsz.w) * 4);
        hr.push([res.head, res.headTop]);
      } heads.push(hr); });
      // linha da água no quadro: centro do plano da água projetado (como a oficina calcula em water())
      let waterY = null;
      if (lvl != null) { O.renderer.cam.setup(0, O.S.elev); waterY = fsz.oy - O.renderer.cam.V[4] * lvl * fsz.ppu; }
      let bin = ''; for (let i = 0; i < buf.length; i += 0x8000) bin += String.fromCharCode.apply(null, buf.subarray(i, i + 0x8000));
      return { rgba: btoa(bin), w: W, h: fsz.h * dirs.length, fw: fsz.w, fh: fsz.h, ox: fsz.ox, oy: fsz.oy, ppu: fsz.ppu,
               cols, rows: dirs.length, fps: def.fps, once: !!def.once, frames: def.frames, level: lvl, waterY, st, heads,
               label: def.label || def.name, cat: def.cat };
    };
  });
  return { browser, page, errs };
}

function saveRaw(r, base) {
  fs.writeFileSync(base + '.rgba', Buffer.from(r.rgba, 'base64'));
  const m = { ...r }; delete m.rgba;
  fs.writeFileSync(base + '.json', JSON.stringify(m));
}

module.exports = { open, saveRaw, P01, ARMOR_RAMPS, DIRS_4 };
