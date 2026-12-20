#!/usr/bin/env python3
"""0.10.0: prepara a folha "Conjunto de Tiles de Estrada em Grama Rosa" (1000057175.png) ENVIADA PELO DONO DO
PROJETO para o Bosque das Cerejeiras (pink_blossom_grove).

Entrada (original, nunca alterado): assets/world/user_biomes/pink_blossom/source/1000057175.png
Saída (assets/world/user_biomes/pink_blossom/):
  - pink_grass.png       terreno pink_grass: linha 0 = bordas da grade dupla (máscaras 1-14), linha 1 = tiles cheios
  - pink_dirt_path.png   terreno pink_dirt_path: tiles cheios da terra da estrada
  - pink_decor.png       decoração (tufos, flores, pedrinhas, arbusto) em células de 32 px
  - pink_objects.png     árvores e rochas (cada desenho inteiro, 2 px de folga)
  - pink_blossom.json    de onde veio cada coisa na folha original (retângulo), onde está no atlas, base, tamanho
  - previews (com --preview-dir)

Como a folha foi analisada (docs/010_AUDITORIA_E_PLANO.md, seção 2):
  - sem grade fixa: cada peça é achada pela transparência (componentes ligados);
  - transparência binária (alfa >= 128): as franjas coloridas da folha têm alfa 1-2 e somem;
  - redução a 1/2 por medoide (cada pixel novo é um pixel da folha, nenhuma cor nova): as peças de estrada têm
    ~215 px; em 1/2 a estrada fica com ~2 tiles e a árvore grande com ~180 x 190 px (como as gigantes da 0.9.0);
  - rosa x terra pela cor: na terra o azul é menor que o verde; no rosa (e no contorno vinho dele), não.
Terreno (grade dupla da 0.9.0, sem outro sistema de autotile): a grama rosa tem prioridade alta e as bordas dela são
desenhadas por cima do que estiver embaixo. A borda de cada máscara sai de uma janela de 32 x 32 de uma peça de
estrada: os pixels rosa perto da terra ficam como estão; o lado rosa longe da terra é completado com o tile cheio
(mesmo alinhamento, então emenda com ele); a terra vira transparente. As faixas das bordas do tile onde a borda
atravessa vêm sempre das 4 bordas retas (mesma regra para todos os tiles), costuradas por corte mínimo: assim
qualquer tile encaixa no vizinho.

Uso: python3 tools/world_authoring/user_pink_blossom.py [--preview-dir pasta]
"""
import argparse
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pixel_tools as px  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_DIR = os.path.join(ROOT, "assets", "world", "user_biomes", "pink_blossom")
SRC = os.path.join(OUT_DIR, "source", "1000057175.png")
T = 32

# Peças da folha, pelo centro aproximado do retângulo (em pixels da folha original). A ferramenta confere que cada
# peça foi achada perto deste ponto; nomes usados nas previews e no manifesto.
#   grama: grama rosa inteira; reta_h/reta_v: estrada reta; curva_*: borda rosa em L com canto arredondado;
#   cruz: cruzamento; t: entroncamento; tufos: peça com tufos nos cantos.
PIECES = {
    "grama_a": (126, 127), "canto_no": (368, 126), "reta_h_a": (598, 126), "curva_no_tufo": (807, 126),
    "reta_h_b": (1010, 127), "curva_ne_tufo": (1207, 127),
    "arvore_rosa_grande": (1485, 201),
    "grama_b": (126, 344), "borda_o_tufos": (368, 345), "curva_no_larga": (598, 343), "reta_v_a": (807, 345),
    "reta_h_c": (1011, 344), "curva_se_tufo": (1208, 346),
    "arvore_rosa_pequena": (1600, 345),
    "arbusto_rosa": (1374, 452), "tufo_a": (1468, 452), "rocha_rosa_dupla": (1581, 487), "tufo_b": (1531, 419),
    "reta_h_d": (123, 556), "reta_v_b": (360, 572), "cruz_a": (627, 571), "cruz_b": (917, 573), "curva_larga": (1168, 573),
    "flores_caule": (1348, 615), "flores_maco": (1359, 532), "tufo_c": (1449, 532),
    "pedrinha_a": (1477, 601), "pedrinha_b": (1432, 618), "pedrinha_c": (1469, 655), "rocha_rosa_florida": (1583, 625),
    "curva_so_larga": (134, 811), "curva_se_larga": (382, 810), "t_baixo_a": (650, 808), "t_baixo_b": (911, 809),
    "tufos_cantos": (1162, 803), "canto_no_reto": (1365, 803), "moldura_a": (1553, 761), "moldura_b": (1553, 880),
}


def load_sheet():
    a = np.array(Image.open(SRC).convert("RGBA"))
    return px.binarize(a)


def find_pieces(sheet):
    """Componentes da folha (8 vizinhos). Pontinhos soltos (< 40 px) entram na peça cujo retângulo os contém."""
    comps, lab = px.components8(sheet[..., 3] > 0)
    big = [c for c in comps if c[0] >= 40]
    small = [c for c in comps if c[0] < 40]
    groups = []
    for n, rect, k in big:
        groups.append({"rects": [rect], "labels": [k], "n": n})
    for n, rect, k in small:
        cx, cy = rect[0] + rect[2] / 2, rect[1] + rect[3] / 2
        host = None
        for g in groups:
            x, y, w, h = g["rects"][0]
            if x - 4 <= cx <= x + w + 4 and y - 4 <= cy <= y + h + 4:
                host = g
                break
        if host is None:
            # o maço de flores tem 3 partes separadas: junta com a peça grande mais perto (até 30 px)
            best, bd = None, 1e9
            for g in groups:
                x, y, w, h = g["rects"][0]
                d = max(0, x - cx, cx - x - w) + max(0, y - cy, cy - y - h)
                if d < bd:
                    best, bd = g, d
            host = best if bd <= 30 else None
        if host is None:
            groups.append({"rects": [rect], "labels": [k], "n": n})
        else:
            host["rects"].append(rect)
            host["labels"].append(k)
            host["n"] += n
    pieces = {}
    for name, (cx, cy) in PIECES.items():
        best, bd = None, 1e9
        for g in groups:
            x, y, w, h = g["rects"][0]
            d = abs(x + w / 2 - cx) + abs(y + h / 2 - cy)
            if d < bd:
                best, bd = g, d
        if bd > 40:
            raise SystemExit("peça '%s' não encontrada perto de %s" % (name, (cx, cy)))
        if any(best is q for q in pieces.values()):
            raise SystemExit("peça '%s' repetida" % name)
        pieces[name] = best
    used = set(id(p) for p in pieces.values())
    left = [g for g in groups if id(g) not in used]
    # partes soltas a até 12 px de uma peça (as 3 flores do maço) entram nela; nada é descartado
    for g in left:
        x, y, w, h = g["rects"][0]
        best, bd = None, 1e9
        for name, p in pieces.items():
            px0, py0, pw, ph = piece_rect(p)
            d = max(0, px0 - (x + w), x - (px0 + pw)) + max(0, py0 - (y + h), y - (py0 + ph))
            if d < bd:
                best, bd = name, d
        if bd > 12:
            raise SystemExit("parte da folha sem dono: %s (%d px)" % (g["rects"][0], g["n"]))
        pieces[best]["rects"] += g["rects"]
        pieces[best]["labels"] += g["labels"]
        pieces[best]["n"] += g["n"]
    return pieces, lab


def piece_rect(g):
    x0 = min(r[0] for r in g["rects"])
    y0 = min(r[1] for r in g["rects"])
    x1 = max(r[0] + r[2] for r in g["rects"])
    y1 = max(r[1] + r[3] for r in g["rects"])
    return [x0, y0, x1 - x0, y1 - y0]


def cut_piece(sheet, lab, g):
    """Recorte da peça na folha (só os pixels dela; o resto transparente) e o retângulo de origem."""
    x, y, w, h = piece_rect(g)
    crop = sheet[y:y + h, x:x + w].copy()
    m = np.isin(lab[y:y + h, x:x + w], g["labels"])
    crop[~m] = 0
    return crop, [x, y, w, h]


def half_piece(crop, rect):
    """1/2 por medoide alinhado à folha (a paridade do recorte segue a da folha)."""
    x, y = rect[0], rect[1]
    pad = np.zeros((crop.shape[0] + 2, crop.shape[1] + 2, 4), np.uint8)
    ox, oy = x % 2, y % 2
    pad[oy:oy + crop.shape[0], ox:ox + crop.shape[1]] = crop
    hh = px.half_medoid(pad)
    ys, xs = np.nonzero(hh[..., 3])
    return hh[ys.min():ys.max() + 1, xs.min():xs.max() + 1].copy()


def classify(img):
    op = img[..., 3] > 0
    g = img[..., 1].astype(int)
    b = img[..., 2].astype(int)
    pink = op & (b >= g)
    dirt = op & (b < g)
    return pink, dirt


def preview_pieces(halves, path):
    """Todas as peças em 1/2, lado a lado, com o nome (conferência visual)."""
    pad, cols = 8, 7
    cells = list(halves.items())
    cw = max(h.shape[1] for _, h in cells) + pad
    ch = max(h.shape[0] for _, h in cells) + pad + 10
    rows = (len(cells) + cols - 1) // cols
    img = Image.new("RGBA", (cw * cols, ch * rows), (40, 40, 48, 255))
    d = ImageDraw.Draw(img)
    for i, (name, h) in enumerate(cells):
        x, y = (i % cols) * cw + 4, (i // cols) * ch + 4
        img.alpha_composite(Image.fromarray(h), (x, y + 10))
        d.text((x, y), name, fill=(255, 255, 255, 255))
    img.save(path)


# ------------------------------------------------------------------ tiles cheios

def flower_mask(img):
    """Pixels de flor (claros, quase brancos) dentro da grama."""
    r, g, b = (img[..., i].astype(int) for i in range(3))
    return (img[..., 3] > 0) & (g > 150) & (b > 150)


def best_wrap(region, ov, avoid=None, margin=6, size=T):
    """Janela que emenda consigo mesma com o menor custo de costura (e sem pixels de `avoid`)."""
    h, w = region.shape[:2]
    best = None
    for y0 in range(ov + margin, h - size - margin + 1):
        for x0 in range(ov + margin, w - size - margin + 1):
            if avoid is not None and avoid[y0 - ov:y0 + size, x0 - ov:x0 + size].any():
                continue
            if (region[y0 - ov:y0 + size, x0 - ov:x0 + size, 3] == 0).any():
                continue
            t, cost = px.wrap_both(region, x0, y0, size, ov)
            if best is None or cost < best[0]:
                best = (cost, t, (x0, y0))
    return best


def full_tiles(halves, ov=8):
    """Tile cheio da grama rosa (emenda consigo mesmo) + variantes com o miolo trocado (bordas iguais à base, então
    qualquer variante encaixa em qualquer vizinha): miolos sem flor e miolos com um maço de flores da folha."""
    srcs = [("grama_a", halves["grama_a"]), ("grama_b", halves["grama_b"])]
    cands = []
    for name, img in srcs:
        b = best_wrap(img, ov, flower_mask(img))
        if b is not None:
            cands.append((b[0], b[1], name, b[2]))
    cands.sort(key=lambda c: c[0])
    base = cands[0][1]
    info = [{"kind": "base", "source": cands[0][2], "window": list(cands[0][3]), "seam_cost": round(cands[0][0])}]
    tiles = [base]
    # variantes: miolos de outras janelas (sem flor e com um maço de flores inteiro), longe umas das outras e da
    # janela da base; a costura com a base passa pelo caminho mais parecido (corte mínimo)
    margin, ov2 = 3, 4
    inner_lo, inner_hi = margin + ov2, T - margin - ov2
    donors = []
    for name, img in srcs:
        fm = flower_mask(img)
        h, w = img.shape[:2]
        for y0 in range(4, h - T - 4 + 1):
            for x0 in range(4, w - T - 4 + 1):
                win = img[y0:y0 + T, x0:x0 + T]
                if (win[..., 3] == 0).any():
                    continue
                f = fm[y0:y0 + T, x0:x0 + T]
                has_flower = bool(f.any())
                if has_flower:
                    ys, xs = np.nonzero(f)
                    if ys.min() < inner_lo or xs.min() < inner_lo or ys.max() >= inner_hi or xs.max() >= inner_hi:
                        continue
                d = px.pix_diff(win, base)
                ring = np.ones((T, T), bool)
                ring[margin + ov2:-(margin + ov2), margin + ov2:-(margin + ov2)] = False
                donors.append((float(d[ring].mean()), has_flower, name, (x0, y0), win))
    donors.sort(key=lambda c: c[0])
    taken = [(cands[0][2], cands[0][3])]
    picked = {False: [], True: []}
    want = {False: 4, True: 3}
    for cost, has_flower, name, xy, win in donors:
        if len(picked[has_flower]) >= want[has_flower]:
            continue
        if any(n == name and abs(xy[0] - q[0]) < 20 and abs(xy[1] - q[1]) < 20 for n, q in taken):
            continue
        taken.append((name, xy))
        picked[has_flower].append((cost, has_flower, name, xy, win))
    for cost, has_flower, name, xy, win in picked[False] + picked[True]:
        tiles.append(px.patch_inside(base, win, margin, ov2))
        info.append({"kind": "flores" if has_flower else "miolo", "source": name, "window": list(xy)})
    return tiles, info


def preview_grid(tiles, path, cols=10, rows=7, seed=3, scale=3):
    rng = np.random.default_rng(seed)
    img = np.zeros((rows * T, cols * T, 4), np.uint8)
    for y in range(rows):
        for x in range(cols):
            img[y * T:(y + 1) * T, x * T:(x + 1) * T] = tiles[int(rng.integers(len(tiles)))]
    Image.fromarray(img).resize((cols * T * scale, rows * T * scale), Image.NEAREST).save(path)


# ------------------------------------------------------------------ terra da estrada (pink_dirt_path)

def dirt_tiles(halves, ov=6):
    """Tiles cheios da terra das peças de estrada (emendam consigo mesmos) + variantes de miolo."""
    names = ["cruz_a", "cruz_b", "reta_h_a", "reta_h_b", "reta_h_c", "reta_h_d", "reta_v_a", "reta_v_b", "tufos_cantos",
             "canto_no", "t_baixo_a", "t_baixo_b"]
    best = None
    for name in names:
        img = halves[name]
        pink, dirt = classify(img)
        b = best_wrap(img, ov, avoid=~dirt, margin=0)
        if b is not None and (best is None or b[0] < best[0]):
            best = (b[0], b[1], name, b[2])
    if best is None:
        raise SystemExit("nenhuma janela de terra de 32 px nas peças")
    base = best[1]
    info = [{"kind": "base", "source": best[2], "window": list(best[3]), "seam_cost": round(best[0])}]
    tiles = [base]
    donors = []
    for name in names:
        img = halves[name]
        pink, dirt = classify(img)
        h, w = img.shape[:2]
        for y0 in range(0, h - T + 1):
            for x0 in range(0, w - T + 1):
                if not dirt[y0:y0 + T, x0:x0 + T].all():
                    continue
                win = img[y0:y0 + T, x0:x0 + T]
                d = px.pix_diff(win, base)
                ring = np.ones((T, T), bool)
                ring[7:-7, 7:-7] = False
                donors.append((float(d[ring].mean()), name, (x0, y0), win))
    donors.sort(key=lambda c: c[0])
    taken = [(best[2], best[3])]
    for cost, name, xy, win in donors:
        if len(tiles) >= 5:
            break
        if any(n == name and abs(xy[0] - q[0]) < 20 and abs(xy[1] - q[1]) < 20 for n, q in taken):
            continue
        taken.append((name, xy))
        tiles.append(px.patch_inside(base, win, 3, 4))
        info.append({"kind": "miolo", "source": name, "window": list(xy)})
    return tiles, info


# ------------------------------------------------------------------ bordas da grama rosa (grade dupla, máscaras 1-14)

NO, NE, SO, SE = 1, 2, 4, 8
KEEP_DIST = 13         # pixels rosa da peça a até esta distância da terra ficam; mais longe vira o tile cheio
SHADOW = 3             # sombra do felpudo na terra (pixels escuros logo abaixo do rosa) que fica no tile
SHADOW_DARKER = 12     # "escuro" = esta quantidade abaixo da luminância mediana da terra da janela
STRIP = 7              # largura das faixas de borda copiadas das bordas retas


def ideal(mask):
    yy, xx = np.mgrid[0:T, 0:T]
    q = np.where(yy < 16, np.where(xx < 16, NO, NE), np.where(xx < 16, SO, SE))
    return (q & mask) > 0


def tile_form(win, full, mask):
    """Janela da peça -> tile: rosa perto da terra fica, lado rosa longe da terra = tile cheio, terra = transparente,
    menos a sombra escura que o felpudo faz na terra logo embaixo dele (até SHADOW px), que fica.
    Pedaços de terra soltos fora do lado terra da máscara (sobras de outra estrada da peça) viram grama: senão
    furariam o rosa e mostrariam a camada de baixo."""
    pink, dirt = classify(win)
    dirt_side = px.flood(dirt, ~pink)
    want_dirt = ~ideal(mask)
    comps, lab = px.components8(dirt_side)
    for _, _, k in comps:
        comp = lab == k
        if (comp & want_dirt).sum() < 0.5 * comp.sum() or comp.sum() < 24:
            dirt_side &= ~comp
    pink &= ~dirt_side
    dirt &= dirt_side
    pink_side = ~dirt_side
    dist = px.chebyshev_distance(dirt_side) if dirt_side.any() else np.full(pink.shape, 10 ** 6)
    out = full.copy()
    keep = pink & (dist <= KEEP_DIST)
    out[keep] = win[keep]
    out[dirt_side] = 0
    if SHADOW > 0 and dirt.any():
        lum = win[..., :3].astype(int) @ np.array([299, 587, 114]) // 1000
        dark_limit = np.median(lum[dirt]) - SHADOW_DARKER
        near_pink = px.chebyshev_distance(pink_side) <= SHADOW
        shadow = dirt & near_pink & (lum < dark_limit)
        # a sombra fica embaixo do felpudo: só pixels com rosa acima (até SHADOW px)
        above = np.zeros_like(pink_side)
        for k in range(1, SHADOW + 1):
            above[k:] |= pink_side[:-k]
        shadow &= above
        out[shadow] = win[shadow]
    return out, pink_side


def window_score(win, mask, tol=3):
    """Quanto a janela foge do desenho ideal da máscara (lado rosa nos quadrantes da máscara, linha rosa/terra
    atravessando as bordas do tile perto do meio)."""
    pink, dirt = classify(win)
    if not dirt.any():
        return 1e9
    side = ~px.flood(dirt, ~pink)
    want = ideal(mask)
    yy, xx = np.mgrid[0:T, 0:T]
    near = np.zeros((T, T), bool)
    if (mask & NO > 0) != (mask & NE > 0) or (mask & SO > 0) != (mask & SE > 0):
        near |= np.abs(xx - 15.5) < tol + 0.5
    if (mask & NO > 0) != (mask & SO > 0) or (mask & NE > 0) != (mask & SE > 0):
        near |= np.abs(yy - 15.5) < tol + 0.5
    bad = float(((side != want) & ~near).sum())
    # nas bordas atravessadas, a troca rosa/terra precisa estar perto do meio (onde as faixas retas trocam)
    for edge in crossed_edges(mask):
        line = {"n": side[0, :], "s": side[-1, :], "o": side[:, 0], "l": side[:, -1]}[edge]
        flips = np.nonzero(line[1:] != line[:-1])[0]
        if len(flips) != 1:
            bad += 40
        else:
            bad += 4 * max(0, abs(int(flips[0]) + 0.5 - 15.5) - 3)
    return bad


def straight_tile(halves, full, mask, names, ov=8):
    """Borda reta (3, 12, 5 ou 10): faixa da peça que emenda consigo mesma no sentido da borda (corte mínimo)."""
    vertical = mask in (5, 10)
    best = None
    for name in names:
        img = halves[name]
        if vertical:
            img = img.transpose(1, 0, 2)
        m = {5: 3, 10: 12}.get(mask, mask)          # transposto: borda vertical vira horizontal
        h, w = img.shape[:2]
        for y0 in range(0, h - T + 1):
            for x0 in range(ov, w - T + 1):
                win = img[y0:y0 + T, x0:x0 + T]
                if (win[..., 3] == 0).all():
                    continue
                sc = window_score(win, m)
                if sc > 6:
                    continue
                strip, cost = px.wrap_horizontal(img[y0:y0 + T], x0, T, ov)
                tot = sc * 200 + cost
                if best is None or tot < best[0]:
                    best = (tot, strip, name, (x0, y0), vertical)
    if best is None:
        raise SystemExit("borda %d: nenhuma janela" % mask)
    strip = best[1]
    if best[4]:
        strip = strip.transpose(1, 0, 2)
    tile, _ = tile_form(strip, full, mask)
    return tile, {"mask": mask, "source": best[2], "window": list(best[3]), "transposed": best[4]}


def merge_strip(tile, strip_tile, edge):
    """Troca a faixa da borda `edge` (n, s, o, l) de `tile` pela de `strip_tile` com um corte mínimo paralelo à borda."""
    a, b = tile, strip_tile
    if edge in ("n", "s"):
        a, b = a.transpose(1, 0, 2), b.transpose(1, 0, 2)
    # agora a borda é vertical: o (esquerda, colunas 0..) ou l (direita)
    left = edge in ("o", "n")
    if not left:
        a, b = a[:, ::-1], b[:, ::-1]
    cost = px.pix_diff(a[:, :STRIP + 4], b[:, :STRIP + 4]) + 400 * (a[:, :STRIP + 4, 3] != b[:, :STRIP + 4, 3])
    cost[:, :2] += 10 ** 6          # as 2 primeiras colunas são sempre da faixa
    path, _ = px.seam_vertical(cost[:, :STRIP + 4])
    out = a.copy()
    for y in range(T):
        out[y, :path[y]] = b[y, :path[y]]
    if not left:
        out = out[:, ::-1]
    if edge in ("n", "s"):
        out = out.transpose(1, 0, 2)
    return np.ascontiguousarray(out)


def crossed_edges(mask):
    """Bordas do tile atravessadas pela linha rosa/terra -> qual borda reta dá a faixa."""
    out = {}
    nw, ne, sw, se = (mask & NO) > 0, (mask & NE) > 0, (mask & SO) > 0, (mask & SE) > 0
    if nw != ne:
        out["n"] = 5 if nw else 10
    if sw != se:
        out["s"] = 5 if sw else 10
    if nw != sw:
        out["o"] = 3 if nw else 12
    if ne != se:
        out["l"] = 3 if ne else 12
    return out


def pink_edges(mask):
    nw, ne, sw, se = (mask & NO) > 0, (mask & NE) > 0, (mask & SO) > 0, (mask & SE) > 0
    return [e for e, ok in (("n", nw and ne), ("s", sw and se), ("o", nw and sw), ("l", ne and se)) if ok]


def corner_tile(halves, full, straights, mask, names):
    best = None
    for name in names:
        img = halves[name]
        h, w = img.shape[:2]
        for y0 in range(0, h - T + 1):
            for x0 in range(0, w - T + 1):
                win = img[y0:y0 + T, x0:x0 + T]
                if (win[..., 3] == 0).sum() > T * T * 0.6:
                    continue
                sc = window_score(win, mask)
                if best is None or sc < best[0]:
                    best = (sc, win.copy(), name, (x0, y0))
    tile, _ = tile_form(best[1], full, mask)
    for edge, smask in crossed_edges(mask).items():
        tile = merge_strip(tile, straights[smask], edge)
    # bordas inteiras de rosa encostam em tiles cheios: faixa do tile cheio com corte mínimo (emenda sem degrau e
    # some com tufos cortados pela janela)
    for edge in pink_edges(mask):
        tile = merge_strip(tile, full, edge)
    return tile, {"mask": mask, "source": best[2], "window": list(best[3]), "score": best[0]}


def edge_tiles(halves, full):
    """As 14 bordas (índice = máscara; 0 e 15 não existem na grade dupla)."""
    h_names = ["reta_h_a", "reta_h_b", "reta_h_c", "reta_h_d"]
    v_names = ["reta_v_a", "reta_v_b"]
    straights, info = {}, []
    straights[3], i3 = straight_tile(halves, full, 3, h_names)
    straights[12], i12 = straight_tile(halves, full, 12, h_names)
    straights[5], i5 = straight_tile(halves, full, 5, v_names)
    straights[10], i10 = straight_tile(halves, full, 10, v_names)
    info += [i3, i12, i5, i10]
    road = [n for n in halves if n.startswith(("canto", "curva", "cruz", "t_", "tufos", "borda", "reta", "moldura"))]
    tiles = {3: straights[3], 12: straights[12], 5: straights[5], 10: straights[10]}
    for m in (1, 2, 4, 8, 7, 11, 13, 14):
        tiles[m], im = corner_tile(halves, full, straights, m, road)
        info.append(im)
    for m, (a, b) in {6: (2, 4), 9: (1, 8)}.items():
        t = tiles[a].copy()
        o = tiles[b][..., 3] > 0
        t[o] = tiles[b][o]
        tiles[m] = t
        info.append({"mask": m, "composed_of": [a, b]})
    return tiles, info


# ------------------------------------------------------------------ prévia: mapa de teste com a grade dupla do jogo

def compose(cells, full, dirt, edges, seed=1):
    """cells: matriz de bool (True = grama rosa). Monta como o jogo: célula desenhada entre 4 tiles, terra embaixo,
    borda rosa da máscara por cima."""
    h, w = cells.shape
    rng = np.random.default_rng(seed)
    out = np.zeros(((h - 1) * T, (w - 1) * T, 4), np.uint8)
    for j in range(h - 1):
        for i in range(w - 1):
            m = cells[j, i] * NO + cells[j, i + 1] * NE + cells[j + 1, i] * SO + cells[j + 1, i + 1] * SE
            y, x = j * T, i * T
            if m == 15:
                out[y:y + T, x:x + T] = full[int(rng.integers(len(full)))]
                continue
            out[y:y + T, x:x + T] = dirt[int(rng.integers(len(dirt)))]
            if m:
                o = edges[m][..., 3] > 0
                out[y:y + T, x:x + T][o] = edges[m][o]
    return out


def sample_layout():
    c = np.ones((16, 22), bool)
    c[7:9, 0:22] = False          # estrada horizontal (2 tiles de largura)
    c[0:16, 10:12] = False        # estrada vertical -> cruzamento
    c[2:4, 14:22] = False         # ramal
    c[2:8, 14:16] = False         # curva até a horizontal
    c[11:13, 3:8] = False         # trecho curto
    c[13, 15] = False             # buraco de 1 tile
    c[12:14, 17:19] = False       # clareira 2x2
    return c


# ------------------------------------------------------------------ saída

RES = "res://assets/world/user_biomes/pink_blossom/"
# peso de cada tipo de tile cheio (a lista full_tiles do terreno repete a coordenada; o jogo sorteia por posição)
FULL_WEIGHTS = {"base": 10, "miolo": 3, "flores": 1}
# decoração: peça, célula no atlas, tamanho em células (peças maiores que 32 px usam um tile de várias células, sem
# reduzir o desenho), peso no bioma
DECOR = [
    ("tufo_a", (0, 0), (1, 1), 3.0),
    ("tufo_b", (1, 0), (1, 1), 3.0),
    ("flores_maco", (2, 0), (1, 1), 2.0),
    ("pedrinha_a", (3, 0), (1, 1), 1.0),
    ("pedrinha_b", (4, 0), (1, 1), 1.5),
    ("pedrinha_c", (5, 0), (1, 1), 1.5),
    ("tufo_c", (6, 0), (2, 1), 2.0),
    ("flores_caule", (0, 1), (2, 2), 1.0),
    ("arbusto_rosa", (2, 1), (2, 2), 0.8),
]
DECOR_GRID = (8, 3)
DECOR_BOTTOM = 2   # folga embaixo do desenho: a base fica a 30 px do topo da célula (objetos ficam a 28)

# árvores e rochas: ponto de apoio (x, y) no desenho em 1/2 = posição do nó no jogo (medido: centro do tronco na
# altura das raízes; rochas: meio da base). Os números são conferidos pela ferramenta (pixel opaco perto do ponto).
OBJECTS = {
    "arvore_rosa_grande": {
        "kind": "tree", "name": "Árvore Rosa Grande", "origin": (64, 185), "size_class": 3, "max_hp": 8,
        "loot": "wood_8", "footprint": (-16, -7, 32, 8),
        # toco: o da cerejeira da folha de árvores do usuário (mesma família; a folha rosa não tem toco)
        "stump": {"atlas": "res://assets/world/user_trees/arvores_16_especies.png", "region": (1563, 402, 65, 37),
                  "center_x": 31.5},
    },
    "arvore_rosa_pequena": {
        "kind": "tree", "name": "Árvore Rosa Pequena", "origin": (30, 52), "size_class": 0, "max_hp": 2,
        "loot": "wood_2", "footprint": (-8, -6, 16, 7),
        # toco: a base do próprio tronco (os tocos das outras folhas têm 62+ px, maiores que esta árvore)
        "stump": {"own_rows": (40, 57), "own_cols": (18, 45)},
    },
    "rocha_rosa_dupla": {"kind": "rock", "name": "Rocha Rosa Dupla", "max_hp": 4, "loot": "stone_2",
                         "size_class": 1, "pebble": "pedrinha_c"},
    "rocha_rosa_florida": {"kind": "rock", "name": "Rocha Rosa Florida", "max_hp": 4, "loot": "stone_2",
                           "size_class": 1, "pebble": "pedrinha_a"},
}

TERRAIN_COLORS = {"pink_grass": (239, 113, 181), "pink_dirt_path": (150, 92, 62)}


def _num(v):
    v = float(v)
    return str(int(v)) if v == int(v) else ("%.6f" % v).rstrip("0").rstrip(".")


def _color(rgb, a=1.0):
    return "Color(%s, %s, %s, %s)" % tuple(_num(round(c / 255.0, 6)) for c in list(rgb) + [a * 255])


def _rect(r):
    return "Rect2(%s)" % ", ".join(_num(v) for v in r)


def _save(arr, rel):
    path = os.path.join(OUT_DIR, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    Image.fromarray(np.ascontiguousarray(arr)).save(path, optimize=True)
    return path


def write_terrain_pngs(full, full_info, dirt, edges):
    grass = np.zeros((2 * T, 16 * T, 4), np.uint8)
    for m, t in edges.items():
        grass[0:T, m * T:(m + 1) * T] = t
    for i, t in enumerate(full):
        grass[T:2 * T, i * T:(i + 1) * T] = t
    _save(grass, "terrain/pink_grass.png")
    path = np.zeros((T, len(dirt) * T, 4), np.uint8)
    for i, t in enumerate(dirt):
        path[:, i * T:(i + 1) * T] = t
    _save(path, "terrain/pink_dirt_path.png")
    coords = []
    for i, inf in enumerate(full_info):
        coords += [(i, 1)] * FULL_WEIGHTS[inf["kind"]]
    return coords


def write_decor_atlas(halves):
    atlas = np.zeros((DECOR_GRID[1] * T, DECOR_GRID[0] * T, 4), np.uint8)
    taken = np.zeros((DECOR_GRID[1], DECOR_GRID[0]), bool)
    layout = []
    for name, (cx, cy), (cw, ch), weight in DECOR:
        img = halves[name]
        h, w = img.shape[:2]
        bw, bh = cw * T, ch * T
        if w > bw or h + DECOR_BOTTOM > bh:
            raise SystemExit("decoração '%s' (%dx%d) não cabe em %dx%d células" % (name, w, h, cw, ch))
        if taken[cy:cy + ch, cx:cx + cw].any():
            raise SystemExit("decoração '%s': células ocupadas" % name)
        taken[cy:cy + ch, cx:cx + cw] = True
        x0 = cx * T + (bw - w) // 2
        y0 = cy * T + bh - DECOR_BOTTOM - h
        atlas[y0:y0 + h, x0:x0 + w] = img
        layout.append({"piece": name, "cell": [cx, cy], "cells": [cw, ch], "weight": weight,
                       "pixel_rect": [int(x0), int(y0), int(w), int(h)]})
    _save(atlas, "decor/pink_decor.png")
    return layout


def _top_colors(img, mask, k):
    cols = img[..., :3][mask]
    if len(cols) == 0:
        return []
    keys, counts = np.unique(cols, axis=0, return_counts=True)
    return [tuple(int(v) for v in keys[i]) for i in np.argsort(-counts)[:k]]


def object_specs(halves, decor_layout):
    """Por objeto: imagem, ponto de apoio, retângulos e o desenho do estado esgotado (toco / pedrinhas)."""
    specs = {}
    for name, o in OBJECTS.items():
        img = halves[name]
        h, w = img.shape[:2]
        op = img[..., 3] > 0
        spec = {"name": name, "w": w, "h": h, "def": o}
        if o["kind"] == "tree":
            ox, oy = o["origin"]
            near = op[max(0, oy - 3):oy + 4, max(0, ox - 3):ox + 4]
            if not near.any():
                raise SystemExit("%s: ponto de apoio %s fora do desenho" % (name, (ox, oy)))
            pink, brown = classify(img)
            spec["chips"] = _top_colors(img, brown, 2) + _top_colors(img, pink, 2)
            st = o["stump"]
            if "atlas" in st:
                rx, ry, rw, rh = st["region"]
                # toco centrado no tronco, com a base na linha das raízes (oy + 1)
                left = int(round(ox - st["center_x"]))
                top = oy + 1 - rh
                left = max(0, min(w - rw, left))
                spec["stump"] = {"atlas": st["atlas"], "region": [rx, ry, rw, rh],
                                 "margin": [left, top, w - rw, h - rh]}
            else:
                y0, y1 = st["own_rows"]
                x0, x1 = st["own_cols"]
                spec["stump"] = {"atlas": "self", "region": [x0, y0, x1 - x0, y1 - y0],
                                 "margin": [x0, y0, w - (x1 - x0), h - (y1 - y0)]}
        else:
            r, g = img[..., 0].astype(int), img[..., 1].astype(int)
            rock = op & (r - g < 100)            # pedra (cinza arroxeado); o rosa saturado é a grama na base
            ys, xs = np.nonzero(op)
            ox, oy = int((xs.min() + xs.max() + 1) // 2), h - 3
            o = dict(o, origin=(ox, oy))
            spec["def"] = o
            low = rock.copy()
            low[: int(h * 0.6)] = False
            lx = np.nonzero(low.any(0))[0]
            fy = int(round(h * 0.4))
            spec["footprint"] = (int(lx.min() - ox), -fy + 3, int(lx.max() - lx.min() + 1), fy)
            spec["chips"] = _top_colors(img, rock, 3)
            peb = next(d for d in decor_layout if d["piece"] == o["pebble"])
            px0, py0, pw, ph = peb["pixel_rect"]
            left = max(0, min(w - pw, ox - pw // 2))
            top = h - ph
            spec["stump"] = {"atlas": RES + "decor/pink_decor.png", "region": [px0, py0, pw, ph],
                             "margin": [left, top, w - pw, h - ph]}
        spec["origin"] = spec["def"]["origin"]
        specs[name] = spec
    return specs


def species_tres(spec):
    o = spec["def"]
    name = spec["name"]
    w, h = spec["w"], spec["h"]
    ox, oy = spec["origin"]
    tex = RES + "objects/%s.png" % name
    tree = o["kind"] == "tree"
    ext = ['[ext_resource type="Script" path="res://scripts/data/resource_node_data.gd" id="1_script"]',
           '[ext_resource type="Texture2D" path="%s" id="2_tex"]' % tex,
           '[ext_resource type="Resource" path="res://data/world/loot/%s.tres" id="3_loot"]' % o["loot"]]
    st = spec["stump"]
    if st["atlas"] == "self":
        stump_atlas = 'ExtResource("2_tex")'
    else:
        ext.append('[ext_resource type="Texture2D" path="%s" id="4_stump"]' % st["atlas"])
        stump_atlas = 'ExtResource("4_stump")'
    sub = ['[sub_resource type="AtlasTexture" id="AtlasTexture_stump"]',
           "atlas = %s" % stump_atlas,
           "region = %s" % _rect(st["region"]),
           "margin = %s" % _rect(st["margin"]),
           "filter_clip = true"]
    offset = (-ox, -oy)
    select = (-ox, -oy, w, h)
    footprint = o["footprint"] if tree else spec["footprint"]
    chips = ", ".join("%s, %s, %s, 1" % tuple(_num(round(c / 255.0, 6)) for c in col) for col in spec["chips"])
    body = [
        'script = ExtResource("1_script")',
        'resource_id = "%s"' % name,
        'display_name = "%s"' % o["name"],
        "max_hp = %d" % o["max_hp"],
        "damaged_below_fraction = 0.67",
        "required_tool = %d" % (1 if tree else 2),
        "min_tool_power = 1",
        'reward_table = ExtResource("3_loot")',
        'texture_healthy = ExtResource("2_tex")',
        'texture_damaged = ExtResource("2_tex")',
        'texture_exhausted = SubResource("AtlasTexture_stump")',
        "sprite_offset = Vector2(%s, %s)" % offset,
        "exhaust_effect = %d" % (1 if tree else 2),
        "chip_colors = PackedColorArray(%s)" % chips,
        'hit_fx = "%s"' % ("chop" if tree else "spark"),
        "exhausted_collision_size = Vector2(0, 0)",
        "select_rect = %s" % _rect(select),
        "footprint_rect = %s" % _rect(footprint),
        "category = %d" % (0 if tree else 1),
        "size_class = %d" % o["size_class"],
        'material_label = "%s"' % ("Árvore rosa" if tree else "Pedra"),
        "canopy_fade = true",
        "placeholder = false",
        "respawn_enabled = false",
        "respawn_seconds = 300.0",
    ]
    steps = len(ext) + len(sub[:1]) + 1
    return "\n".join(['[gd_resource type="Resource" load_steps=%d format=3]' % steps, ""] + ext + [""] + sub +
                     ["", "[resource]"] + body) + "\n"


def terrain_tres(tid, display, priority, full_coords, edges, is_road):
    lines = ['[gd_resource type="Resource" load_steps=3 format=3]', "",
             '[ext_resource type="Script" path="res://scripts/world/data/terrain_definition.gd" id="1_def"]',
             '[ext_resource type="Texture2D" path="%sterrain/%s.png" id="tex_1"]' % (RES, tid), "",
             "[resource]",
             'script = ExtResource("1_def")',
             'terrain_id = "%s"' % tid,
             'display_name = "%s"' % display,
             "map_color = %s" % _color(TERRAIN_COLORS[tid]),
             "priority = %d" % priority,
             "mode = 0",
             'base_terrain_id = ""',
             'full_texture = ExtResource("tex_1")',
             "full_tiles = Array[Vector2i]([%s])" % ", ".join("Vector2i(%d, %d)" % c for c in full_coords)]
    if edges:
        lines += ['edge_texture = ExtResource("tex_1")', "edge_origin = Vector2i(0, 0)"]
    lines += ["animation_frames = 1", "frame_offset = Vector2i(0, 2)", "animation_fps = 3.0",
              "blocks_movement = false", "water_depth = 0", "allows_building = true",
              "is_road = %s" % ("true" if is_road else "false"),
              "full_placeholder = false", "edge_placeholder = false"]
    return "\n".join(lines) + "\n"


def _write_text(path, text):
    full = os.path.join(ROOT, path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    old = open(full, encoding="utf-8").read() if os.path.exists(full) else None
    if old != text:
        with open(full, "w", encoding="utf-8") as f:
            f.write(text)


def _sha256(path):
    import hashlib
    with open(path, "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--preview-dir", default=os.path.join(OUT_DIR, "previews"))
    args = ap.parse_args()
    os.makedirs(args.preview_dir, exist_ok=True)
    sheet = load_sheet()
    pieces, lab = find_pieces(sheet)
    halves, sources = {}, {}
    for name, g in pieces.items():
        crop, rect = cut_piece(sheet, lab, g)
        sources[name] = rect
        halves[name] = half_piece(crop, rect)
    print("%d peças achadas na folha (%d pixels opacos)" % (len(pieces), int((sheet[..., 3] > 0).sum())))
    full, full_info = full_tiles(halves)
    dirt, dirt_info = dirt_tiles(halves)
    edges, edge_info = edge_tiles(halves, full[0])
    full_coords = write_terrain_pngs(full, full_info, dirt, edges)
    decor_layout = write_decor_atlas(halves)
    specs = object_specs(halves, decor_layout)
    for name in OBJECTS:
        _save(halves[name], "objects/%s.png" % name)
    # dados do jogo
    _write_text("data/world/terrains/pink_grass.tres",
                terrain_tres("pink_grass", "Grama rosa", 13, full_coords, True, False))
    _write_text("data/world/terrains/pink_dirt_path.tres",
                terrain_tres("pink_dirt_path", "Estrada de terra rosa", -3, [(i, 0) for i in range(len(dirt))],
                             False, True))
    import habitats
    for name, spec in specs.items():
        path = habitats.USER_DIR + name + ".tres"
        _write_text(path, species_tres(spec))
        if spec["def"]["kind"] == "tree":
            terr, biomes = habitats.EXTRA_TREES[name][1], habitats.EXTRA_TREES[name][2]
        else:
            terr, biomes = habitats.EXTRA_ROCKS[name][1], habitats.EXTRA_ROCKS[name][2]
        habitats.write_species(path, biomes, terr)
    # manifesto
    uses = {}
    for inf in full_info:
        uses.setdefault(inf["source"], []).append("pink_grass (tile cheio %s)" % inf["kind"])
    for inf in dirt_info:
        uses.setdefault(inf["source"], []).append("pink_dirt_path (tile cheio)")
    for inf in edge_info:
        if "source" in inf:
            uses.setdefault(inf["source"], []).append("pink_grass (borda máscara %d)" % inf["mask"])
    for d in decor_layout:
        uses.setdefault(d["piece"], []).append("decoração do bioma")
    for name, spec in specs.items():
        uses.setdefault(name, []).append("espécie %s" % name)
    man = {
        "source": "source/1000057175.png",
        "source_sha256": _sha256(SRC),
        "source_size": [int(sheet.shape[1]), int(sheet.shape[0])],
        "scale": "1/2 por medoide (cada pixel novo é um pixel da folha; nenhuma cor nova; sem suavização)",
        "alpha": "binária (alfa >= 128 opaco)",
        "pieces": {n: {"source_rect": sources[n], "half_size": [int(halves[n].shape[1]), int(halves[n].shape[0])],
                       "used_by": uses.get(n, [])} for n in PIECES},
        "terrain": {
            "pink_grass": {"file": "terrain/pink_grass.png", "edges_row": 0, "full_row": 1,
                           "full_tiles": full_info, "full_weights": FULL_WEIGHTS, "edges": edge_info},
            "pink_dirt_path": {"file": "terrain/pink_dirt_path.png", "full_tiles": dirt_info},
        },
        "decor": {"file": "decor/pink_decor.png", "cell": T, "items": decor_layout},
        "objects": {n: {"file": "objects/%s.png" % n, "size": [s["w"], s["h"]], "origin": list(s["origin"]),
                        "exhausted": s["stump"]} for n, s in specs.items()},
    }
    with open(os.path.join(OUT_DIR, "pink_blossom.json"), "w", encoding="utf-8") as f:
        json.dump(man, f, ensure_ascii=False, indent=1)
    # prévias
    preview_pieces(halves, os.path.join(args.preview_dir, "pecas_1_2.png"))
    img = compose(sample_layout(), full, dirt, edges)
    Image.fromarray(img).resize((img.shape[1] * 2, img.shape[0] * 2), Image.NEAREST).save(
        os.path.join(args.preview_dir, "mapa_teste_2x.png"))
    preview_grid(full, os.path.join(args.preview_dir, "grama_cheia_3x.png"))
    preview_grid(dirt, os.path.join(args.preview_dir, "terra_3x.png"))
    unused = [n for n in PIECES if not uses.get(n)]
    print("tiles: %d cheios de grama, %d de terra, %d bordas; %d decorações; %d objetos" %
          (len(full), len(dirt), len(edges), len(decor_layout), len(specs)))
    print("peças sem uso no jogo: %s" % (", ".join(unused) if unused else "nenhuma"))


if __name__ == "__main__":
    main()
