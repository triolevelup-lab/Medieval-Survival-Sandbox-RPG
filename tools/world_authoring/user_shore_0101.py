#!/usr/bin/env python3
"""0.10.1 etapa 5: margens floridas do rio dourado com a folha enviada pelo dono do projeto.

Entrada (nunca alterada): assets/world/user_water/source/1000057186.png (dez peças em duas fileiras: um quadrado de
água dourada com flores rosas em um ou dois lados).

Saída:
  assets/world/user_water/pink_grass_golden_shore.png  tiles da margem (grama rosa por cima da água dourada)
  assets/world/user_water/golden_shore.json           manifesto (as 10 peças, a função de cada uma, as faixas)
  assets/world/user_water/previews/margem_*.png        prévias (peças separadas, tiles, uma margem montada)
  data/world/terrains/pink_grass.tres                  só ganha shore_texture / shore_next_to / shore_variants

Como entra no sistema de bordas que já existe (grade dupla da 0.8.0, nada de um segundo sistema):
  a célula de borda da grama rosa cuja parte de baixo é água dourada usa o tile "margem" da mesma máscara em vez
  do tile de borda comum. O tile margem é o MESMO tile de borda da grama rosa com as flores da folha por cima, em
  cima da linha que separa a grama da água. A água continua sendo a camada de baixo (Base), animada como em
  qualquer outro lugar do rio; as flores ficam paradas, por cima dela.

Método (nenhuma cor nova, nenhum filtro, nenhum desenho inventado):
  1. fundo branco retirado pela ligação com a borda da imagem (o mesmo procedimento da árvore rosa);
  2. cada peça: pixels de flor = rosados/vinho (azul >= verde - 8); o resto é a água desenhada da folha, que NÃO
     é usada (a água da margem é a água animada do jogo, por baixo);
  3. redução 1/5 por medoide, a mesma escala da água (as flores ficam com ~10-12 px, a peça com ~64 px = 2 tiles);
  4. faixas: peça 1 (e 9, variação) = flores em cima da água (N), peça 2 = embaixo (S), 3 = à esquerda (O),
     4 = à direita (L). Cada faixa tem 64 px de comprimento e a célula usa o pedaço da sua posição (gx mod 2 nas
     faixas deitadas, gy mod 2 nas de pé): duas células vizinhas mostram pixels vizinhos da mesma faixa, então
     as flores continuam de uma célula para a outra (e de um chunk para o outro) sem corte e sem repetir;
  5. cantos: o desenho do canto da peça certa (5 = em cima + esquerda, 6 = em cima + direita, 7 = esquerda +
     embaixo, 8 = direita + embaixo; 10 = variação dos cantos da direita), posto com o encontro das duas
     faixas no meio do tile, e emendado em cada braço com o pedaço da faixa reta da posição (o mesmo da célula
     vizinha) por um corte de custo mínimo entre 4 e 15 px do encontro (o corte evita atravessar uma flor pela
     metade). O quadrante oposto aos dois braços fica com o desenho do canto; o resto, com o braço mais perto. Os
     cantos "para dentro" (água em 3 dos 4 cantos) não têm peça própria: usam o desenho do canto com o mesmo
     formato. Os custos das emendas ficam no manifesto (corner_seam_costs);
  6. a variação (peça 1 ou 9 na faixa de cima, peça 8 ou 10 nos cantos da direita) é sorteada de forma fixa
     por bloco de 2 células (gx >> 1, gy): dentro do bloco a faixa é a mesma, então nada se corta.

Formato da imagem (TerrainDefinition.shore_texture, shore_variants = 2):
  linha = variação * 4 + posição (py * 2 + px), coluna = máscara (1-14). Sem animação (as flores não mexem).

Uso: python3 tools/world_authoring/user_shore_0101.py
"""
import hashlib
import json
import os
import re
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pixel_tools as px  # noqa: E402
from user_states_0101 import clean_white  # noqa: E402  (mesmo procedimento de fundo da árvore rosa)

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = "assets/world/user_water/"
SRC = OUT + "source/1000057186.png"
GRASS_TRES = "data/world/terrains/pink_grass.tres"
TEX_NAME = "pink_grass_golden_shore.png"
T = 32
K = 5                 # a mesma redução da água (user_water_0101.py)
BAND = 2 * T          # comprimento de cada faixa = 2 células
VARIANTS = 2
PARTNERS = ["golden_shallow_water", "golden_deep_water"]

# as dez peças, na ordem da folha (esquerda para a direita, fileira de cima e depois a de baixo)
PIECES = [
    ("N", "flores em cima da água (margem norte)"),
    ("S", "flores embaixo da água (margem sul)"),
    ("O", "flores à esquerda da água (margem oeste)"),
    ("L", "flores à direita da água (margem leste)"),
    ("NO", "canto: em cima + esquerda"),
    ("NE", "canto: em cima + direita"),
    ("SO", "canto: esquerda + embaixo"),
    ("SE", "canto: direita + embaixo"),
    ("N2", "variação da margem norte (cacho mais baixo no meio)"),
    ("LE2", "variação dos cantos da direita (direita inteira, dobrando em cima e embaixo)"),
]
# formato do canto (direção das duas meias-faixas que saem do encontro) -> (peça, canto do quadrado) por variação
CORNERS = {
    ("right", "down"): [(5, "tl"), (5, "tl")],
    ("left", "down"): [(6, "tr"), (10, "tr")],
    ("right", "up"): [(7, "bl"), (7, "bl")],
    ("left", "up"): [(8, "br"), (10, "br")],
}


def _rel(p):
    return os.path.join(ROOT, p)


def _sha256(path):
    with open(path, "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()


def _runs(v, thr, minlen):
    out, x, n = [], 0, len(v)
    while x < n:
        if v[x] > thr:
            x1 = x
            while x1 < n and v[x1] > thr:
                x1 += 1
            if x1 - x >= minlen:
                out.append((x, x1))
            x = x1
        else:
            x += 1
    return out


def piece_boxes(alpha):
    op = alpha > 0
    boxes = []
    for r0, r1 in _runs(op.mean(1), 0.05, 50):
        for c0, c1 in _runs(op[r0:r1].mean(0), 0.05, 50):
            rr = np.nonzero(op[r0:r1, c0:c1].any(1))[0]
            boxes.append((c0, r0 + int(rr.min()), c1, r0 + int(rr.max()) + 1))
    if len(boxes) != 10:
        raise SystemExit("esperava 10 peças, achei %d" % len(boxes))
    return boxes


def flower_layers(rgba, box):
    x0, y0, x1, y1 = box
    sub = rgba[y0:y1, x0:x1].copy()
    rgb = sub[..., :3].astype(np.int64)
    flower = (sub[..., 3] > 0) & (rgb[..., 2] >= rgb[..., 1] - 8)
    water = (sub[..., 3] > 0) & ~flower
    h, w = (y1 - y0) // K * K, (x1 - x0) // K * K
    fl = sub.copy()
    fl[..., 3] = np.where(flower, 255, 0)
    red = px.reduce_medoid(fl[:h, :w], K)[0]
    return red, int(flower.sum()), int(water.sum())


def _centerline(layer, axis, sel):
    """Linha média das flores de um lado da peça (axis 0 = linha y média, 1 = coluna x média), em `sel`."""
    m = (layer[..., 3] > 0) & sel
    ys, xs = np.nonzero(m)
    return float(ys.mean() if axis == 0 else xs.mean())


def bands(layers):
    """Faixas de 64 px, já na posição da célula (linha da margem no meio do tile, em 16)."""
    out = {}
    for key, idx, side in (("N", 1, "top"), ("N2", 9, "top"), ("S", 2, "bottom"), ("O", 3, "left"), ("L", 4, "right")):
        lay = layers[idx - 1]
        h, w = lay.shape[:2]
        yy, xx = np.mgrid[0:h, 0:w]
        sel = {"top": yy < 0.45 * h, "bottom": yy >= 0.55 * h, "left": xx < 0.45 * w, "right": xx >= 0.55 * w}[side]
        m = (lay[..., 3] > 0) & sel
        if side in ("top", "bottom"):
            c = _centerline(lay, 0, sel)
            band = np.zeros((T, BAND, 4), np.uint8)
            for y, x in zip(*np.nonzero(m)):
                ty = int(round(y - c)) + T // 2
                if x < BAND and 0 <= ty < T:
                    band[ty, x] = lay[y, x]
            lost = int(sum(1 for y, x in zip(*np.nonzero(m)) if x >= BAND or not 0 <= int(round(y - c)) + T // 2 < T))
        else:
            c = _centerline(lay, 1, sel)
            band = np.zeros((BAND, T, 4), np.uint8)
            # peça com 65 linhas: tira a linha da ponta que tem menos flor
            off = 0
            if h > BAND:
                off = 0 if m[0].sum() <= m[h - 1].sum() else h - BAND
            for y, x in zip(*np.nonzero(m)):
                tx = int(round(x - c)) + T // 2
                if 0 <= y - off < BAND and 0 <= tx < T:
                    band[y - off, tx] = lay[y, x]
            lost = int(sum(1 for y, x in zip(*np.nonzero(m)) if not (0 <= y - off < BAND and 0 <= int(round(x - c)) + T // 2 < T)))
        out[key] = {"img": band, "piece": idx, "centerline": round(c, 2), "lost_px": lost}
    return out


def corner_tile(layers, idx, corner):
    """O desenho do canto da peça num tile 32 x 32, com o encontro das duas faixas em (16, 16)."""
    lay = layers[idx - 1]
    h, w = lay.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    top, left = corner[0] == "t", corner[1] == "l"
    # linha média da faixa deitada (longe do canto) e coluna média da faixa de pé
    hsel = (yy < 0.45 * h if top else yy >= 0.55 * h) & (xx >= 0.5 * w if left else xx < 0.5 * w)
    vsel = (xx < 0.45 * w if left else xx >= 0.55 * w) & (yy >= 0.5 * h if top else yy < 0.5 * h)
    cy = int(round(_centerline(lay, 0, hsel)))
    cx = int(round(_centerline(lay, 1, vsel)))
    tile = np.zeros((T, T, 4), np.uint8)
    ys, xs = np.nonzero(lay[..., 3] > 0)
    ty, tx = ys - cy + T // 2, xs - cx + T // 2
    ok = (ty >= 0) & (ty < T) & (tx >= 0) & (tx < T)
    tile[ty[ok], tx[ok]] = lay[ys[ok], xs[ok]]
    return tile, {"piece": idx, "corner": corner, "corner_px": [cx, cy]}


def _cost(a, b):
    """Diferença entre dois desenhos de flores: cor (ao quadrado) onde os dois têm flor, e um custo alto onde só um
    deles tem (o corte não pode deixar meia flor sumir no ar)."""
    oa, ob = a[..., 3] > 0, b[..., 3] > 0
    d = a[..., :3].astype(np.int64) - b[..., :3].astype(np.int64)
    c = (d * d).sum(-1)
    c[oa != ob] = 3 * 255 * 255
    c[~oa & ~ob] = 0
    return c


def seam_merge(corner, band_seg, side):
    """Junta o desenho do canto (perto do encontro) com a faixa reta (na ponta do braço, igual à célula vizinha)
    por um corte de custo mínimo atravessando a faixa entre 4 e 15 px do encontro. side: right/left/down/up."""
    a, b = corner, band_seg
    if side in ("up", "down"):
        a, b = a.transpose(1, 0, 2), b.transpose(1, 0, 2)
    flip = side in ("left", "up")
    if flip:
        a, b = a[:, ::-1], b[:, ::-1]
    lo, hi = T // 2 + 4, T - 1        # colunas onde o corte pode passar (a última é sempre da faixa)
    path, cost = px.seam_vertical(_cost(a[:, lo:hi], b[:, lo:hi]))
    out = np.zeros_like(a)
    for y in range(T):
        cut = lo + int(path[y])
        out[y, T // 2:cut] = a[y, T // 2:cut]
        out[y, cut:] = b[y, cut:]
    if flip:
        out = out[:, ::-1]
    if side in ("up", "down"):
        out = out.transpose(1, 0, 2)
    return np.ascontiguousarray(out), float(cost)


def arms(mask):
    """Meias-faixas da célula: (lado, faixa). Bits da máscara: NO=1, NE=2, SO=4, SE=8 (cantos que são grama)."""
    g = [bool(mask & 1), bool(mask & 2), bool(mask & 4), bool(mask & 8)]
    out = []
    if g[0] != g[2]:
        out.append(("left", "N" if g[0] else "S"))
    if g[1] != g[3]:
        out.append(("right", "N" if g[1] else "S"))
    if g[0] != g[1]:
        out.append(("up", "O" if g[0] else "L"))
    if g[2] != g[3]:
        out.append(("down", "O" if g[2] else "L"))
    return out


def corner_shape(mask, arm_list):
    """Formato do canto (h, v) quando a célula tem uma meia-faixa deitada e uma de pé; None nas retas e diagonais."""
    sides = [sd for sd, _b in arm_list]
    if len(sides) != 2 or set(sides) in ({"left", "right"}, {"up", "down"}):
        return None
    return ("left" if "left" in sides else "right", "up" if "up" in sides else "down")


def _over(dst, src):
    m = src[..., 3] > 0
    dst[m] = src[m]


def _segment(band_imgs, key, side, pos, v):
    if key == "N" and v == 1:
        key = "N2"
    b = band_imgs[key]
    if side in ("left", "right"):
        return b[:, (pos % 2) * T:(pos % 2 + 1) * T]
    return b[(pos // 2) * T:(pos // 2 + 1) * T]


def _half(img, side):
    out = np.zeros_like(img)
    sl = {"left": (slice(None), slice(0, T // 2)), "right": (slice(None), slice(T // 2, T)),
          "up": (slice(0, T // 2), slice(None)), "down": (slice(T // 2, T), slice(None))}[side]
    out[sl] = img[sl]
    return out


def shore_tile(grass_edge, band_imgs, corners, mask, pos, v):
    """Tile margem: o tile de borda da grama rosa + as flores. Retas: o pedaço da faixa da posição. Cantos: o
    desenho do canto da peça, emendado (corte mínimo) com o pedaço da faixa na ponta de cada braço, que é
    exatamente o da célula vizinha (a margem continua sem corte). Diagonais
    (dois cantos de grama opostos; não existem no mapa da 0.10.0): só as quatro meias-faixas."""
    tile = grass_edge.copy()
    al = arms(mask)
    shape = corner_shape(mask, al)
    cost = 0.0
    if shape is None:
        for side, key in al:
            _over(tile, _half(_segment(band_imgs, key, side, pos, v), side))
        return tile, cost
    c = corners[shape][v]
    merged = {}
    for side, key in al:
        merged[side], sc = seam_merge(c, _segment(band_imgs, key, side, pos, v), side)
        cost += sc
    # cada pixel tem um dono: o quadrante oposto aos braços é do canto (a curva das flores), o resto é do braço
    # mais perto (a diagonal que divide os dois braços fica no meio do desenho do canto, igual nos dois)
    hx = 1 if shape[0] == "right" else -1
    vy = 1 if shape[1] == "down" else -1
    yy, xx = np.mgrid[0:T, 0:T]
    dx, dy = (xx - (T - 1) / 2.0) * hx, (yy - (T - 1) / 2.0) * vy
    own_c = (dx < 0) & (dy < 0)
    own_h = ~own_c & (dx >= dy)
    flowers = np.where(own_c[..., None], c, np.where(own_h[..., None], merged[shape[0]], merged[shape[1]]))
    _over(tile, flowers)
    return tile, cost


def update_grass_tres():
    path = _rel(GRASS_TRES)
    text = open(path, encoding="utf-8").read()
    for key in ("shore_texture", "shore_next_to", "shore_variants"):
        text = re.sub(r"\n%s = .*" % key, "", text)
    text = re.sub(r'\n\[ext_resource type="Texture2D" path="res://%s%s" id="tex_shore"\]' % (OUT, TEX_NAME), "", text)
    text = text.replace('[ext_resource type="Texture2D" path="res://assets/world/user_biomes/pink_blossom/terrain/pink_grass.png" id="tex_1"]',
                        '[ext_resource type="Texture2D" path="res://assets/world/user_biomes/pink_blossom/terrain/pink_grass.png" id="tex_1"]\n'
                        '[ext_resource type="Texture2D" path="res://%s%s" id="tex_shore"]' % (OUT, TEX_NAME))
    n_ext = len(re.findall(r"\[ext_resource ", text))
    text = re.sub(r"load_steps=\d+", "load_steps=%d" % (n_ext + 1), text)
    text = text.rstrip("\n") + '\nshore_texture = ExtResource("tex_shore")\nshore_next_to = PackedStringArray(%s)\nshore_variants = %d\n' % (
        ", ".join('"%s"' % p for p in PARTNERS), VARIANTS)
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)


def grass_edges():
    a = np.asarray(Image.open(_rel("assets/world/user_biomes/pink_blossom/terrain/pink_grass.png")).convert("RGBA"))
    return [a[0:T, m * T:(m + 1) * T].copy() for m in range(16)]


def previews(layers, atlas, boxes, src_rgba):
    d = _rel(OUT + "previews/")
    os.makedirs(d, exist_ok=True)
    # 1. as dez peças: recorte original (fundo tirado) e só as flores reduzidas
    cells = []
    for i, box in enumerate(boxes):
        x0, y0, x1, y1 = box
        orig = Image.fromarray(src_rgba[y0:y1, x0:x1]).resize(((x1 - x0) // 5 * 2, (y1 - y0) // 5 * 2), Image.NEAREST)
        lay = Image.fromarray(layers[i]).resize((layers[i].shape[1] * 2, layers[i].shape[0] * 2), Image.NEAREST)
        cells.append((orig, lay))
    W = sum(max(o.width, l.width) + 8 for o, l in cells)
    H = max(o.height for o, _ in cells) + max(l.height for _, l in cells) + 12
    img = Image.new("RGBA", (W, H), (70, 110, 70, 255))
    x = 4
    for o, l in cells:
        img.alpha_composite(o, (x, 4))
        img.alpha_composite(l, (x, o.height + 8))
        x += max(o.width, l.width) + 8
    img.save(os.path.join(d, "margem_10_pecas.png"))
    # 2. os tiles (máscara x posição, variação 0 e 1) por cima da água dourada rasa (1º quadro), escala 2
    water = np.asarray(Image.open(_rel(OUT + "golden_shallow_water.png")).convert("RGBA"))
    wfull = [water[p * T:(p + 1) * T, 15 * T:16 * T] for p in range(4)]
    big = np.zeros((atlas.shape[0], 15 * T, 4), np.uint8)
    for r in range(atlas.shape[0] // T):
        for m in range(1, 15):
            cell = wfull[r % 4].copy()
            _over(cell, atlas[r * T:(r + 1) * T, m * T:(m + 1) * T])
            big[r * T:(r + 1) * T, (m - 1) * T:m * T] = cell
    Image.fromarray(big).resize((big.shape[1] * 2, big.shape[0] * 2), Image.NEAREST).save(os.path.join(d, "margem_tiles_sobre_agua_2x.png"))


def main():
    src = _rel(SRC)
    rgba, notes = clean_white(src)
    boxes = piece_boxes(rgba[..., 3])
    layers, pinfo = [], []
    for i, box in enumerate(boxes):
        lay, nf, nw = flower_layers(rgba, box)
        layers.append(lay)
        pinfo.append({"piece": i + 1, "role": PIECES[i][0], "description": PIECES[i][1], "box_px": list(map(int, box)),
                      "flower_px": nf, "sheet_water_px_not_used": nw, "reduced_size": [int(lay.shape[1]), int(lay.shape[0])],
                      })
    band = bands(layers)
    corners, cinfo = {}, {}
    for shape, refs in CORNERS.items():
        corners[shape] = []
        for idx, corner in refs:
            tile, info = corner_tile(layers, idx, corner)
            corners[shape].append(tile)
            cinfo.setdefault("%s+%s" % shape, []).append(info)
    edges = grass_edges()
    band_imgs = {k: v["img"] for k, v in band.items()}
    atlas = np.zeros((VARIANTS * 4 * T, 16 * T, 4), np.uint8)
    seam_costs = {}
    for v in range(VARIANTS):
        for pos in range(4):
            for m in range(1, 15):
                y = (v * 4 + pos) * T
                tile, sc = shore_tile(edges[m], band_imgs, corners, m, pos, v)
                atlas[y:y + T, m * T:(m + 1) * T] = tile
                if sc:
                    seam_costs["m%d_p%d_v%d" % (m, pos, v)] = round(sc)
    Image.fromarray(atlas).save(_rel(OUT + TEX_NAME), optimize=True)
    update_grass_tres()
    man = {"source": "source/1000057186.png", "source_sha256": _sha256(src),
           "source_size": list(Image.open(src).size), "background": notes,
           "method": __doc__.split("Método")[1].split("Formato")[0].strip(),
           "scale": "1/%d por medoide (a mesma da água)" % K, "band_length_px": BAND, "variants": VARIANTS,
           "partners": PARTNERS, "pieces": pinfo,
           "bands": {k: {"piece": v["piece"], "centerline_px": v["centerline"], "pixels_outside_band": v["lost_px"]} for k, v in band.items()},
           "corners": cinfo, "corner_seam_costs": seam_costs,
           "mask_map": {str(m): {"arms": arms(m), "corner": ("%s+%s" % corner_shape(m, arms(m))) if corner_shape(m, arms(m)) else None}
                        for m in range(1, 15)},
           "file": TEX_NAME, "atlas_size": [int(atlas.shape[1]), int(atlas.shape[0])],
           "vram_bytes_rgba8": int(atlas.shape[0] * atlas.shape[1] * 4)}
    with open(_rel(OUT + "golden_shore.json"), "w", encoding="utf-8") as f:
        json.dump(man, f, ensure_ascii=False, indent=1)
    previews(layers, atlas, boxes, rgba)
    print("margem: %s %dx%d; faixas %s" % (TEX_NAME, atlas.shape[1], atlas.shape[0],
          {k: (v["centerline"], v["lost_px"]) for k, v in band.items()}))
    print("cantos:", {k: [c["corner_px"] for c in v] for k, v in cinfo.items()})


if __name__ == "__main__":
    main()
