// Exporta da Oficina de personagens SÓ as animações de natação usadas pelo jogo, para o player01, em 4 direções.
// Uso: node exportar_natacao.js <copia_de_trabalho.html> <pasta_de_saida_crua>
// Saída: <nome>.rgba (bytes crus) + <nome>.json (medidas, fps, nível da água, cabeça por quadro). Depois:
//        python3 -I montar_folhas.py <pasta_de_saida_crua> <raiz_do_projeto>
const { open, saveRaw, P01, ARMOR_RAMPS, DIRS_4 } = require('./oficina_lib');

// animação da oficina -> nome no jogo (prefixo das animações <nome>_<direção>), se leva a marca de submersão e quantos
// pixels o corpo sobe dentro do quadro. O quadro é o mesmo de terra (176 x 152, âncora (88, 128)); na braçada e no
// boiar as pernas ficam penduradas embaixo d'água e passariam da borda de baixo (medido: até y 156 e 161), então o
// corpo é desenhado 12 px mais alto e o jogo afunda 12 px a mais (o afundamento sai do manifesto). Nada é cortado.
const ANCORA_Y = 128;
const ANIMS = [
  { oficina: 'swim_crawl', jogo: 'swim', mask: true, subir: 12 },          // nadando (crawl)
  { oficina: 'swim_tread', jogo: 'swim_idle', mask: true, subir: 12 },     // parado na água funda (pernada de sustentação)
  { oficina: 'swim_wade_deep', jogo: 'swim_wade', mask: false, subir: 0 }, // entrar e sair (água no peito); linha gradual do shader
];
// camadas: corpo (sem armadura) e as duas armaduras do jogo (só a armadura, recortada onde o corpo fica na frente)
const LAYERS = [
  { id: 'corpo', cfg: { armor: false }, layer: 'comp' },
  { id: 'acolchoada', cfg: { armor: true, armorRamp: ARMOR_RAMPS.acolchoada }, layer: 2 },
  { id: 'madeira', cfg: { armor: true, armorRamp: ARMOR_RAMPS.madeira }, layer: 2 },
];

(async () => {
  const [html, out] = process.argv.slice(2);
  if (!html || !out) { console.error('uso: node exportar_natacao.js <copia_de_trabalho.html> <pasta_de_saida>'); process.exit(2); }
  require('fs').mkdirSync(out, { recursive: true });
  const { browser, page, errs } = await open(html);
  for (const L of LAYERS) for (const A of ANIMS) {
    const r = await page.evaluate(([cfg, a, layer, mask, dirs, oy]) => {
      const O = window.__oficina; O.setup(cfg);
      const base = O._fsCache.p01;
      O._fsCache.p01 = { ...base, oy };   // corpo mais alto no mesmo quadro
      try { return O.sheetMasked(a, dirs, { layer, mask }); } finally { O._fsCache.p01 = base; }
    }, [{ ...P01, ...L.cfg }, A.oficina, L.layer, A.mask, DIRS_4.map(d => d[1]), ANCORA_Y - A.subir]);
    Object.assign(r, { oficina: A.oficina, jogo: A.jogo, camada: L.id, linhas: DIRS_4.map(d => d[0]), mask: A.mask,
      ancora_y: ANCORA_Y, subir: A.subir });
    saveRaw(r, `${out}/${L.id}__${A.jogo}`);
    console.log(L.id.padEnd(10), A.oficina.padEnd(15), `${r.w}x${r.h}`, `quadro ${r.fw}x${r.fh}`, `âncora (${r.ox}, ${r.ancora_y}) corpo +${r.subir}`,
      `${r.frames} quadros ${r.fps} fps`, r.once ? 'uma vez' : 'repete', 'agua_y', r.waterY && r.waterY.toFixed(1), JSON.stringify(r.st));
  }
  const info = await page.evaluate(() => { const O = window.__oficina; return { modelos: O.models.length, animacoes: Object.keys(O.ANIMS).length,
    natacao: Object.keys(O.ANIMS).filter(k => O.ANIMS[k].cat === 'swim').length, elev: O.S.elev, luz: O.S.lightAng }; });
  require('fs').writeFileSync(`${out}/oficina_info.json`, JSON.stringify({ ...info, parametros: P01, armaduras: ARMOR_RAMPS }, null, 1));
  console.log('oficina:', JSON.stringify(info));
  if (errs.length) { console.error('ERROS NA PÁGINA', errs); process.exitCode = 1; }
  await browser.close();
})();
