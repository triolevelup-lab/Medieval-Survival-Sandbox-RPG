#!/usr/bin/env python3
"""0.9.0: prepara as folhas de árvores e pedras ENVIADAS PELO DONO DO PROJETO para o jogo.

Entrada (originais, nunca alterados): assets/world/user_trees/source/* e assets/world/user_stone/source/*
Saída:
  - um atlas por folha em assets/world/user_trees/ e assets/world/user_stone/: cada desenho copiado com OS MESMOS
    pixels (sem redimensionar, sem filtro, sem mudar cor), só os pixels dele, 2 px de folga entre desenhos;
  - assets/world/user_sprites.json: retângulo de cada desenho no atlas, a base (ponto que toca o chão), o
    retângulo de onde veio na folha original e a espécie. O Godot lê este arquivo em
    tools/world_authoring/build_user_species.gd.

Limpeza (decidida em docs/090_AUDITORIA_E_PLANO.md, seção 3):
  1. transparência binária: alfa >= 128 vira opaco e o resto transparente (tira o halo e a névoa; as cores dos pixels
     que ficam NÃO mudam);
  2. 1000057164.png não tem transparência: o quadriculado do fundo é tirado a partir das bordas e nos buracos entre
     galhos (áreas fechadas de cinza-claro neutro, que é a cor do quadriculado);
  3. 1000054936.jpg não tem transparência: o fundo e a sombra dele são tirados a partir das bordas (o contorno escuro
     das pedras segura) e pontinhos soltos da compressão JPG (< 12 px) somem;
  4. 1000057163.png (árvore com ~650 px de altura) é reduzida a 1/4 (média de 4x4 pixels). É a única redução.
Recorte: as folhas não têm grade exata.
  - árvores e 1000054936.jpg: cada desenho pelas colunas vazias entre eles; onde dois se encostam, o corte segue um
    caminho de cima a baixo que contorna os desenhos (passa pelo transparente e pelo contorno escuro);
  - 1000057167/68.png: os 5 estágios de cada pedra se encostam; o corte escolhe os 4 caminhos mais baratos em que os
    estágios diminuem num ritmo regular (conferido grupo a grupo nas prévias).

Uso: python3 tools/world_authoring/user_sprites.py [--preview-dir pasta]
"""
import argparse
import json
import os

import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
TREE_DIR = os.path.join(ROOT, "assets", "world", "user_trees")
STONE_DIR = os.path.join(ROOT, "assets", "world", "user_stone")
MANIFEST = os.path.join(ROOT, "assets", "world", "user_sprites.json")
SLICER_DIR = os.path.join(ROOT, "tools", "world_authoring", "user_sheets")
SPECIES_DIR = "res://data/world/species/user/"

TREE_STATES = ["healthy", "damaged", "bare", "fallen", "stump"]
F, T, D, P, C, PL, DR, M, RH, CG = ("temperate_forest", "tropical_forest", "dense_forest", "pine_forest", "cold",
                                     "plains", "dry", "mountains", "rocky_highlands", "colorful_grove")

# (id, nome, material da madeira, {bioma: peso})
SHEETS = [
    {"file": "1000057165.png", "kind": "tree", "out": "arvores_16_especies.png", "rows": 4, "groups": 4, "size": "large",
     "species": [
        ("carvalho_verde", "Carvalho Verde", "Carvalho", {F: 3, D: 3, PL: 1}),
        ("betula_outono", "Bétula de Outono", "Bétula", {F: 2, P: 1}),
        ("pinheiro_alto", "Pinheiro Alto", "Pinho", {P: 3, M: 1, C: 0.6}),
        ("cerejeira", "Cerejeira", "Cerejeira", {CG: 2, F: 0.4, PL: 0.3}),
        ("arvore_retorcida", "Árvore Retorcida", "Madeira Velha", {DR: 2, RH: 1, D: 0.5}),
        ("coqueiro", "Coqueiro", "Coqueiro", {T: 3}),
        ("bordo_vermelho", "Bordo Vermelho", "Bordo", {F: 1, CG: 1, P: 0.5}),
        ("laranjeira", "Laranjeira", "Laranjeira", {PL: 1, T: 0.6, F: 0.3}),
        ("baoba", "Baobá", "Baobá", {DR: 1.5, PL: 0.5}),
        ("salgueiro", "Salgueiro", "Salgueiro", {F: 0.8, PL: 0.4, D: 0.4}),
        ("glicinia", "Glicínia", "Glicínia", {CG: 2}),
        ("cipreste", "Cipreste", "Cipreste", {P: 1, M: 1, RH: 0.6}),
        ("arvore_da_selva", "Árvore da Selva", "Madeira da Selva", {T: 3, D: 1}),
        ("pinheiro_nevado_alto", "Pinheiro Nevado Alto", "Pinho", {C: 3, P: 0.6}),
        ("acacia", "Acácia", "Acácia", {DR: 2, PL: 0.8}),
        ("arvore_turquesa", "Árvore Turquesa", "Madeira Rara", {CG: 1.5}),
    ]},
    {"file": "1000057166.png", "kind": "tree", "out": "arvores_24_especies.png", "rows": 6, "groups": 4, "size": "medium",
     "species": [
        ("carvalho", "Carvalho", "Carvalho", {F: 2, D: 2, PL: 0.6}),
        ("betula_dourada", "Bétula Dourada", "Bétula", {F: 1, P: 0.6}),
        ("cerejeira_pequena", "Cerejeira Pequena", "Cerejeira", {CG: 1, PL: 0.3}),
        ("abeto", "Abeto", "Pinho", {P: 3, M: 1, C: 0.8}),
        ("betula", "Bétula", "Bétula", {F: 2, P: 1}),
        ("bordo_vermelho_pequeno", "Bordo Vermelho Pequeno", "Bordo", {F: 0.8, CG: 1}),
        ("glicinia_lilas", "Glicínia Lilás", "Glicínia", {CG: 1.5}),
        ("laranjeira_pequena", "Laranjeira Pequena", "Laranjeira", {PL: 0.6, T: 0.4}),
        ("palmeira", "Palmeira", "Coqueiro", {T: 2}),
        ("baoba_pequeno", "Baobá Pequeno", "Baobá", {DR: 1}),
        ("salgueiro_pequeno", "Salgueiro Pequeno", "Salgueiro", {F: 0.5, PL: 0.3}),
        ("oliveira", "Oliveira", "Oliveira", {DR: 1.5, RH: 1, PL: 0.3}),
        ("pinheiro_nevado", "Pinheiro Nevado", "Pinho", {C: 3, M: 0.6}),
        ("arvore_de_gelo", "Árvore de Gelo", "Madeira Rara", {C: 0.8, CG: 0.6}),
        ("glicinia_escura", "Glicínia Escura", "Glicínia", {CG: 1}),
        ("carvalho_outono", "Carvalho de Outono", "Carvalho", {F: 1, P: 0.5}),
        ("arvore_azul", "Árvore Azul", "Madeira Rara", {CG: 1}),
        ("arvore_roxa", "Árvore Roxa", "Madeira Rara", {CG: 1}),
        ("arvore_carmesim", "Árvore Carmesim", "Madeira Rara", {CG: 1, D: 0.3}),
        ("salgueiro_claro", "Salgueiro Claro", "Salgueiro", {T: 0.6, F: 0.4}),
        ("macieira_florida", "Macieira Florida", "Macieira", {PL: 0.8, CG: 0.6}),
        ("carvalho_oliva", "Carvalho Oliva", "Carvalho", {D: 1.5, F: 1, T: 0.5}),
        ("ipe_amarelo", "Ipê Amarelo", "Ipê", {PL: 0.6, T: 0.6, CG: 0.6}),
        ("arvore_da_selva_pequena", "Árvore da Selva Pequena", "Madeira da Selva", {T: 2, D: 1}),
    ]},
    {"file": "1000057164.png", "kind": "tree", "out": "arvores_4_especies.png", "rows": 4, "groups": 1, "bg": "checker",
     "size": "giant",
     "species": [
        ("carvalho_grande", "Carvalho Grande", "Carvalho", {F: 0.8, D: 1.2}),
        ("betula_outono_grande", "Bétula de Outono Grande", "Bétula", {F: 0.5, P: 0.3}),
        ("abeto_grande", "Abeto Grande", "Pinho", {P: 1, M: 0.5}),
        ("salgueiro_grande", "Salgueiro Grande", "Salgueiro", {F: 0.3, PL: 0.4}),
    ]},
    {"file": "1000057163.png", "kind": "tree", "out": "carvalho_ancestral.png", "rows": 1, "groups": 1, "scale": 4,
     "size": "giant",
     "species": [("carvalho_ancestral", "Carvalho Ancestral", "Carvalho", {D: 0.6, F: 0.3})]},
    {"file": "1000054936.jpg", "kind": "rock", "out": "rochas_8_tipos.png", "rows": 4, "groups": 2, "bg": "flat",
     "species": [
        ("calcario", "Pedra Calcária", {DR: 1, PL: 0.5, RH: 0.5}),
        ("quartzo", "Quartzo Branco", {C: 2, M: 1}),
        ("rocha_vermelha", "Rocha Vermelha", {DR: 2}),
        ("arenito", "Arenito", {DR: 2, T: 0.3}),
        ("rocha_nevada", "Rocha Nevada", {C: 3, M: 1}),
        ("rocha_marrom", "Rocha Marrom", {DR: 1, PL: 0.6, RH: 0.6}),
        ("rocha_musgosa_clara", "Rocha Musgosa Clara", {F: 1, D: 1.5, T: 1}),
        ("rocha_vulcanica", "Rocha Vulcânica", {M: 0.6, RH: 0.3}),
    ]},
    {"file": "1000057167.png", "kind": "rock", "out": "rochas_cinzentas_a.png", "rows": 4, "groups": 4, "touching": True,
     "species": [
        ("rocha_musgosa_alta", "Rocha Musgosa Alta", {F: 1, D: 1}),
        ("rocha_pontiaguda", "Rocha Pontiaguda", {M: 1, RH: 1}),
        ("rocha_em_blocos", "Rocha em Blocos", {RH: 1, M: 1}),
        ("rocha_redonda_musgosa", "Rocha Redonda Musgosa", {F: 1, P: 1}),
        ("rocha_em_camadas", "Rocha em Camadas", {RH: 1, M: 1}),
        ("rocha_agulha", "Rocha Agulha", {M: 1, RH: 1}),
        ("rocha_redonda", "Rocha Redonda", {PL: 1, P: 1}),
        ("rocha_em_colunas", "Rocha em Colunas", {RH: 1}),
        ("rocha_achatada", "Rocha Achatada", {PL: 1, F: 1}),
        ("rocha_blocos_musgo", "Rocha de Blocos com Musgo", {D: 1, F: 1}),
        ("rocha_arredondada", "Rocha Arredondada", {P: 1, PL: 1}),
        ("rocha_rachada", "Rocha Rachada", {M: 1}),
        ("rocha_quadrada", "Rocha Quadrada", {RH: 1, M: 1}),
        ("rocha_musgosa_redonda", "Rocha Musgosa Redonda", {D: 1, T: 1}),
        ("rocha_placas_musgo", "Rocha de Placas com Musgo", {F: 1, RH: 1}),
        ("rocha_achatada_rachada", "Rocha Achatada Rachada", {PL: 1, DR: 1}),
    ]},
    {"file": "1000057168.png", "kind": "rock", "out": "rochas_cinzentas_b.png", "rows": 4, "groups": 4, "touching": True,
     "species": [
        ("pedra_musgosa_alta", "Pedra Musgosa Alta", {F: 1, D: 1, T: 0.6}),
        ("pedra_pontiaguda", "Pedra Pontiaguda", {M: 1, P: 1}),
        ("pedra_placas_musgo", "Pedra de Placas com Musgo", {F: 1, D: 1}),
        ("pedra_empilhada", "Pedra Empilhada", {RH: 1, PL: 1}),
        ("pedra_musgosa", "Pedra Musgosa", {D: 1, T: 1}),
        ("pedra_agulha", "Pedra Agulha", {M: 1, RH: 1}),
        ("pedra_redonda", "Pedra Redonda", {PL: 1, F: 1}),
        ("pedra_lajes", "Pedra em Lajes", {RH: 1, PL: 1}),
        ("pedra_em_blocos", "Pedra em Blocos", {M: 1, RH: 1}),
        ("pedra_achatada", "Pedra Achatada", {PL: 1, F: 1}),
        ("pedra_musgosa_redonda", "Pedra Musgosa Redonda", {D: 1, F: 1, T: 0.6}),
        ("pedra_em_colunas", "Pedra em Colunas", {RH: 1, M: 1}),
        ("pedra_arredondada", "Pedra Arredondada", {P: 1, PL: 1}),
        ("pedra_placas", "Pedra em Placas", {RH: 1, DR: 1}),
        ("pedra_pontiaguda_baixa", "Pedra Pontiaguda Baixa", {M: 1, P: 1}),
        ("pedra_musgosa_baixa", "Pedra Musgosa Baixa", {F: 1, T: 1}),
    ]},
]


# ------------------------------------------------------------------ limpeza

def dilate4(m):
    g = m.copy()
    g[1:, :] |= m[:-1, :]
    g[:-1, :] |= m[1:, :]
    g[:, 1:] |= m[:, :-1]
    g[:, :-1] |= m[:, 1:]
    return g


def flood_from_border(cand):
    """Pixels de `cand` ligados à borda da imagem (4 vizinhos)."""
    reach = np.zeros_like(cand)
    reach[0, :] = cand[0, :]
    reach[-1, :] = cand[-1, :]
    reach[:, 0] |= cand[:, 0]
    reach[:, -1] |= cand[:, -1]
    while True:
        nxt = dilate4(reach) & cand
        if nxt.sum() == reach.sum():
            return reach
        reach = nxt


def components(mask):
    """Grupos ligados (4 vizinhos) de pixels True; cada um como (ys, xs)."""
    from collections import deque
    h, w = mask.shape
    seen = np.zeros_like(mask)
    out = []
    for y, x in zip(*np.nonzero(mask)):
        if seen[y, x]:
            continue
        seen[y, x] = True
        q = deque([(y, x)])
        ys, xs = [], []
        while q:
            cy, cx = q.popleft()
            ys.append(cy)
            xs.append(cx)
            for ny, nx in ((cy + 1, cx), (cy - 1, cx), (cy, cx + 1), (cy, cx - 1)):
                if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and not seen[ny, nx]:
                    seen[ny, nx] = True
                    q.append((ny, nx))
        out.append((np.array(ys), np.array(xs)))
    return out


def clean(src_path, sheet):
    im = Image.open(src_path)
    rgba = np.array(im.convert("RGBA")).astype(np.int32)
    rgb = rgba[:, :, :3]
    notes = []
    if sheet.get("bg") == "checker":
        mx, mn = rgb.max(axis=2), rgb.min(axis=2)
        cand = (mx - mn <= 14) & (mn >= 196)
        bg = flood_from_border(cand)
        # quadriculado que aparece por buracos entre galhos/folhas: áreas fechadas de pixels cinza-claros NEUTROS
        # (o quadriculado é 249/254 com R=G=B; a casca da bétula é clara mas puxa para o quente: B 4-7 pontos menor)
        strict = (mx - mn <= 3) & (mn >= 245) & ~bg
        inner = np.zeros_like(strict)
        for comp in components(strict):
            if len(comp[0]) >= 10:
                inner[comp] = True
        for _ in range(2):
            inner = dilate4(inner) & cand
        alpha = np.where(bg | inner, 0, 255)
        notes.append("quadriculado do fundo retirado (%d px pelas bordas, %d px em buracos)" % (int(bg.sum()), int(inner.sum())))
    elif sheet.get("bg") == "flat":
        corners = np.array([rgb[2, 2], rgb[2, -3], rgb[-3, 2], rgb[-3, -3]])
        bgc = np.median(corners, axis=0)
        dist = np.abs(rgb - bgc).sum(axis=2)
        # a sombra é o próprio fundo escurecido (mesma cor, R:G:B igual ao fundo; medido: diferença <= 0,048);
        # pedra cinza/lilás desvia bem mais (mediana >= 0,09). O contorno escuro das pedras segura a inundação.
        ratio = rgb / np.maximum(bgc, 1)
        shadow = (ratio.max(axis=2) - ratio.min(axis=2) < 0.05) & (ratio.mean(axis=2) > 0.55) & (ratio.mean(axis=2) < 1.05)
        cand = (dist < 30) | shadow
        bg = flood_from_border(cand)
        alpha = np.where(bg, 0, 255)
        specks = 0
        for comp in components(alpha > 0):     # pontinhos soltos da compressão JPG
            if len(comp[0]) < 12:
                alpha[comp] = 0
                specks += len(comp[0])
        notes.append("fundo %s e sombra retirados (%d px; %d px de pontinhos do JPG)" % (
            tuple(int(v) for v in bgc), int(bg.sum()), specks))
    else:
        alpha = np.where(rgba[:, :, 3] >= 128, 255, 0)
        notes.append("transparência binária (alfa >= 128)")
    scale = sheet.get("scale", 1)
    if scale > 1:
        h, w = alpha.shape
        h2, w2 = h // scale, w // scale
        a = (rgba[:, :, 3][:h2 * scale, :w2 * scale].reshape(h2, scale, w2, scale)).astype(float) / 255.0
        c = rgb[:h2 * scale, :w2 * scale].reshape(h2, scale, w2, scale, 3).astype(float)
        wsum = a.sum(axis=(1, 3))
        col = (c * a[..., None]).sum(axis=(1, 3)) / np.maximum(wsum, 1e-6)[..., None]
        rgb = np.clip(np.round(col), 0, 255).astype(np.int32)
        alpha = np.where(wsum / (scale * scale) >= 0.5, 255, 0)
        notes.append("reduzida a 1/%d (média de %dx%d px)" % (scale, scale, scale))
    out = np.zeros(alpha.shape + (4,), np.uint8)
    out[:, :, :3] = np.where(alpha[..., None] > 0, rgb, 0).astype(np.uint8)
    out[:, :, 3] = alpha.astype(np.uint8)
    return out, notes


# ------------------------------------------------------------------ recorte

def cut_bands(op, n, axis):
    """Divide em `n` faixas pelas linhas (axis=1) ou colunas (axis=0) mais vazias perto das divisões esperadas."""
    proj = op.sum(axis=axis)
    size = proj.shape[0]
    cuts = [0]
    for k in range(1, n):
        exp = int(size * k / n)
        win = max(4, size // (n * 3))
        lo, hi = max(1, exp - win), min(size - 1, exp + win)
        seg = proj[lo:hi]
        best = seg.min()
        idx = np.nonzero(seg == best)[0]
        cuts.append(lo + int(idx[np.argmin(np.abs(idx + lo - exp))]))
    cuts.append(size)
    return cuts


def segments(op_band, expected):
    """Desenhos de uma faixa: runs de colunas com pixels, ajustados para `expected` desenhos."""
    col = op_band.sum(axis=0)
    filled = col > 0
    segs = []
    x = 0
    w = col.shape[0]
    while x < w:
        if not filled[x]:
            x += 1
            continue
        x2 = x
        while x2 < w and filled[x2]:
            x2 += 1
        segs.append([x, x2, int(col[x:x2].sum())])
        x = x2
    if not segs:
        return []
    # pedaços soltos (folhas caindo, lascas; < 1% do maior desenho; a menor pedrinha real tem 3,3%) e, se ainda
    # sobrar, o menor pedaço: vão para o vizinho mais perto
    big = max(s[2] for s in segs)
    while len(segs) > 1 and (len(segs) > expected or min(s[2] for s in segs) < big * 0.01):
        i = int(np.argmin([s[2] for s in segs]))
        gl = segs[i][0] - segs[i - 1][1] if i > 0 else 1e9
        gr = segs[i + 1][0] - segs[i][1] if i + 1 < len(segs) else 1e9
        j = i - 1 if gl <= gr else i + 1
        a, b = segs[min(i, j)], segs[max(i, j)]
        segs[min(i, j)] = [a[0], b[1], a[2] + b[2]]
        segs.pop(max(i, j))
    while len(segs) < expected:       # separa o mais largo na coluna mais vazia perto do meio
        i = int(np.argmax([s[1] - s[0] for s in segs]))
        a0, a1, _ = segs[i]
        lo, hi = a0 + (a1 - a0) // 4, a1 - (a1 - a0) // 4
        cut = lo + int(np.argmin(col[lo:hi]))
        segs[i:i + 1] = [[a0, cut, int(col[a0:cut].sum())], [cut, a1, int(col[cut:a1].sum())]]
    return segs


def comps8(mask):
    """Grupos ligados (8 vizinhos) de pixels True; cada um como (ys, xs)."""
    from collections import deque
    h, w = mask.shape
    seen = np.zeros_like(mask)
    out = []
    for y, x in zip(*np.nonzero(mask)):
        if seen[y, x]:
            continue
        seen[y, x] = True
        q = deque([(y, x)])
        ys, xs = [], []
        while q:
            cy, cx = q.popleft()
            ys.append(cy)
            xs.append(cx)
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    ny, nx = cy + dy, cx + dx
                    if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and not seen[ny, nx]:
                        seen[ny, nx] = True
                        q.append((ny, nx))
        out.append((np.array(ys), np.array(xs)))
    return out


# --- caminho de corte ("costura"): de cima a baixo, 1 px de desvio por linha, passando pelo transparente e pelo
# contorno escuro e atravessando o mínimo de desenho. Usado onde dois desenhos se encostam.

def seam_table(op, lum):
    h, w = op.shape
    cost = np.where(~op, 0.0, np.where(lum < 25, 1.0, np.where(lum < 50, 6.0, 20.0)))
    m = cost.copy()
    back = np.zeros((h, w), np.int8)
    for y in range(1, h):
        prev = m[y - 1]
        left = np.concatenate([[np.inf], prev[:-1]])
        right = np.concatenate([prev[1:], [np.inf]])
        stack = np.stack([left, prev, right])
        k = stack.argmin(0)
        m[y] = cost[y] + stack[k, np.arange(w)]
        back[y] = k - 1
    return m, back


def seam_path(back, x):
    h = back.shape[0]
    xs = np.zeros(h, int)
    xs[-1] = x
    for y in range(h - 1, 0, -1):
        xs[y - 1] = xs[y] + back[y, xs[y]]
    return xs


def seam_candidates(op, cost_last):
    w = op.shape[1]
    s = cost_last
    cand = [x for x in range(1, w - 1) if s[x] <= s[x - 1] and s[x] <= s[x + 1] and op[:, max(0, x - 3):x + 4].any()]
    out, run = [], []                   # platôs (o caminho escorrega pela base arredondada): o meio de cada um
    for x in cand:
        if run and (x != run[-1] + 1 or s[x] != s[run[-1]]):
            out.append(run[len(run) // 2])
            run = []
        run.append(x)
    if run:
        out.append(run[len(run) // 2])
    return [x for x in out if 3 < x < w - 3]


def split_stages(op, lum, k):
    """Separa um grupo de pedra em `k` estágios que se encostam (folhas 1000057167/68).
    Escolhe os k-1 caminhos de corte mais baratos com estas regras, conferidas nas folhas:
      - os estágios diminuem da esquerda para a direita, num ritmo regular (juntar dois estágios ou cortar uma
        pedrinha sozinha quebra o ritmo);
      - os 3 primeiros estágios são UM desenho cada (um bloco com >= metade dos pixels)."""
    import itertools
    h, w = op.shape
    m, back = seam_table(op, lum)
    s = m[-1]
    cand = seam_candidates(op, s)
    cand = sorted(sorted(cand, key=lambda x: s[x])[:30])
    paths = {x: seam_path(back, x) for x in cand}
    comps = [c for c in comps8(op) if len(c[0]) >= 8]
    tab = np.zeros((len(cand) + 2, len(comps)), int)
    for j, (ys, xs) in enumerate(comps):
        tab[-1, j] = len(ys)
        for i, x in enumerate(cand):
            tab[i + 1, j] = int((xs <= paths[x][ys]).sum())
    idx = {x: i + 1 for i, x in enumerate(cand)}
    best = None
    for combo in itertools.combinations(cand, k - 1):
        if any(b - a < 8 for a, b in zip(combo, combo[1:])):
            continue
        rows = [0] + [idx[c] for c in combo] + [len(cand) + 1]
        per = [tab[rows[i + 1]] - tab[rows[i]] for i in range(k)]
        areas = [int(p.sum()) for p in per]
        if min(areas) <= 0:
            continue
        viol = sum(1 for a, b in zip(areas, areas[1:]) if b > a * 1.05)
        viol += sum(1 for i in range(k - 2) if per[i].max() < 0.5 * areas[i])
        lr = np.log(np.array(areas[1:], float) / np.array(areas[:-1], float))
        cost = float(sum(s[c] for c in combo)) + 400 * viol + 300 * float(((lr - lr.mean()) ** 2).sum())
        if best is None or cost < best[0]:
            best = (cost, combo, viol)
    if best is None:
        return None, None
    lab = np.zeros((h, w), int)
    xx = np.arange(w)[None, :]
    for c in best[1]:
        lab += (xx > paths[c][:, None])
    return lab, best


def refine_cut(op, lum, cut, window=8):
    """Corte entre dois desenhos que se encostam numa coluna: troca a reta por um caminho que contorna os desenhos.
    Devolve o x de cada linha (pixels com x <= caminho ficam à esquerda)."""
    h, w = op.shape
    m, back = seam_table(op, lum)
    lo, hi = max(1, cut - window), min(w - 1, cut + window)
    x = lo + int(np.argmin(m[-1][lo:hi]))
    return seam_path(back, x)


def label_band(op, lum, segs, sheet):
    """Rótulo (índice do desenho) de cada pixel de uma faixa."""
    h, w = op.shape
    lab = np.full((h, w), -1, int)
    xx = np.arange(w)[None, :]
    for i, sg in enumerate(segs):
        lab[:, sg[0]:sg[1]] = i
    for i in range(len(segs) - 1):
        a, b = segs[i], segs[i + 1]
        if a[1] != b[0]:
            continue                    # há coluna vazia entre os dois: o corte reto já é exato
        x0, x1 = a[0], b[1]
        path = refine_cut(op[:, x0:x1], lum[:, x0:x1], a[1] - x0) + x0
        region = (xx >= x0) & (xx < x1)
        lab[region & (xx <= path[:, None])] = i
        lab[region & (xx > path[:, None])] = i + 1
    return lab


def base_point(mask):
    """Ponto do chão: linha mais baixa com >= 3 pixels; x = mediana dos pixels das 10 linhas de baixo."""
    h, w = mask.shape
    rows = np.nonzero(mask.sum(axis=1) >= 3)[0]
    by = int(rows.max()) if rows.size else h - 1
    ys, xs = np.nonzero(mask[max(0, by - 10):by + 1, :])
    bx = int(np.median(xs)) if xs.size else w // 2
    return [bx, by - 1]


def root_end(mask):
    """Base da árvore caída: a ponta da raiz, um pouco para dentro do tronco."""
    h, w = mask.shape
    rows = np.nonzero(mask.sum(axis=1) >= 3)[0]
    by = int(rows.max()) if rows.size else h - 1
    low = mask[max(0, by - h // 3):by + 1]
    cols = np.nonzero(low.sum(axis=0) >= 3)[0]
    bx = int(cols.min()) if cols.size else 0
    return [min(w - 1, bx + max(6, w // 10)), by - 1]


def pack(sprites, max_w=2048, pad=2):
    """Prateleiras: cada desenho vai para o atlas com os MESMOS pixels (só os dele), 2 px de folga entre eles."""
    order = sorted(range(len(sprites)), key=lambda i: -sprites[i].shape[0])
    pos = [None] * len(sprites)
    x = y = shelf_h = 0
    width = 0
    for i in order:
        h, w = sprites[i].shape[:2]
        if x + pad + w + pad > max_w:
            x, y, shelf_h = 0, y + shelf_h + pad, 0
        pos[i] = (x + pad, y + pad)
        x += w + pad
        shelf_h = max(shelf_h, h)
        width = max(width, x + pad)
    height = y + shelf_h + 2 * pad
    atlas = np.zeros((height, width, 4), np.uint8)
    for i, (px, py) in enumerate(pos):
        h, w = sprites[i].shape[:2]
        atlas[py:py + h, px:px + w] = sprites[i]
    return atlas, pos


def process(sheet, preview_dir):
    src_dir = TREE_DIR if sheet["kind"] == "tree" else STONE_DIR
    img, notes = clean(os.path.join(src_dir, "source", sheet["file"]), sheet)
    op = img[:, :, 3] > 0
    lum = (img[:, :, 0].astype(int) * 299 + img[:, :, 1].astype(int) * 587 + img[:, :, 2].astype(int) * 114) // 1000
    rows, groups, per = sheet["rows"], sheet["groups"], 5
    warnings = []
    pieces = []                         # (índice da espécie, estágio, imagem recortada, retângulo na folha limpa)
    row_cuts = cut_bands(op, rows, axis=1)
    for r in range(rows):
        y0, y1 = row_cuts[r], row_cuts[r + 1]
        band, lband = op[y0:y1], lum[y0:y1]
        if sheet.get("touching"):
            group_cuts = cut_bands(band, groups, axis=0)
            lab = np.full(band.shape, -1, int)
            for g in range(groups):
                gx0, gx1 = group_cuts[g], group_cuts[g + 1]
                ys = np.nonzero(band[:, gx0:gx1].any(axis=1))[0]
                gy0, gy1 = int(ys.min()), int(ys.max()) + 1
                sub_lab, best = split_stages(band[gy0:gy1, gx0:gx1], lband[gy0:gy1, gx0:gx1], per)
                if sub_lab is None:
                    warnings.append("linha %d grupo %d: estágios não separados" % (r, g))
                    continue
                if best[2]:
                    warnings.append("linha %d grupo %d: separação fora das regras (%d)" % (r, g, best[2]))
                lab[gy0:gy1, gx0:gx1] = sub_lab + g * per
        else:
            segs = segments(band, groups * per)
            if len(segs) != groups * per:
                warnings.append("linha %d: %d desenhos (esperado %d)" % (r, len(segs), groups * per))
                continue
            lab = label_band(band, lband, segs, sheet)
        for i in range(groups * per):
            m = band & (lab == i)
            if not m.any():
                warnings.append("linha %d desenho %d vazio" % (r, i))
                continue
            ys, xs = np.nonzero(m)
            bx0, bx1, by0, by1 = int(xs.min()), int(xs.max()) + 1, int(ys.min()), int(ys.max()) + 1
            crop = img[y0 + by0:y0 + by1, bx0:bx1].copy()
            crop[~m[by0:by1, bx0:bx1]] = 0
            pieces.append((r * groups + i // per, i % per, crop, [bx0, y0 + by0, bx1 - bx0, by1 - by0]))
    atlas, pos = pack([p[2] for p in pieces])
    out_path = os.path.join(src_dir, sheet["out"])
    Image.fromarray(atlas).save(out_path, optimize=True)
    res = "res://" + os.path.relpath(out_path, ROOT).replace(os.sep, "/")
    entries = sheet["species"]
    by_species = {}
    for (si, st, crop, src_rect), (px, py) in zip(pieces, pos):
        if si < len(entries):
            by_species.setdefault(si, {})[st] = (crop, src_rect, px, py)
    species_out = []
    for si in sorted(by_species):
        e = entries[si]
        parts = by_species[si]
        if len(parts) != per:
            warnings.append("%s: %d estágios" % (e[0], len(parts)))
            continue
        items = []
        for st in range(per):
            crop, src_rect, px, py = parts[st]
            b = base_point(crop[:, :, 3] > 0)
            items.append({"rect": [px, py, crop.shape[1], crop.shape[0]], "base": [px + b[0], py + b[1]],
                          "source_rect": src_rect})
        sp = {"id": e[0], "name": e[1], "sheet": res, "source": sheet["file"], "kind": sheet["kind"]}
        if sheet["kind"] == "tree":
            sp["material"], sp["biomes"] = e[2], e[3]
            # todas as árvores caídas das folhas tombam para a direita com a raiz à esquerda: a base da queda é a
            # ponta da raiz (comparar com o toco por forma ou por cor dava posições erradas: tronco deitado engana)
            rel = root_end(parts[3][0][:, :, 3] > 0)
            items[3]["base"] = [parts[3][2] + rel[0], parts[3][3] + rel[1]]
            sp["states"] = {name: it for name, it in zip(TREE_STATES, items)}
        else:
            sp["biomes"] = e[2]
            sp["stages"] = items
        species_out.append(sp)
    if preview_dir:
        cols = [(255, 60, 60), (60, 200, 255), (255, 230, 40), (80, 255, 80), (255, 80, 255)]
        prev = Image.new("RGBA", (atlas.shape[1], atlas.shape[0]), (70, 110, 60, 255))
        prev.alpha_composite(Image.fromarray(atlas))
        d = ImageDraw.Draw(prev)
        for sp in species_out:
            items = list(sp["states"].values()) if "states" in sp else sp["stages"]
            for n, it in enumerate(items):
                x, y, w, h = it["rect"]
                d.rectangle((x - 1, y - 1, x + w, y + h), outline=cols[n] + (255,))
                bx, by = it["base"]
                d.line((bx - 4, by, bx + 4, by), fill=(255, 0, 0, 255))
                d.line((bx, by - 4, bx, by + 4), fill=(255, 0, 0, 255))
        prev.save(os.path.join(preview_dir, "atlas_" + os.path.splitext(sheet["file"])[0] + ".png"))
    return {"file": sheet["file"], "clean": res, "size": [int(atlas.shape[1]), int(atlas.shape[0])], "notes": notes,
            "warnings": warnings}, species_out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--preview-dir", default="")
    args = ap.parse_args()
    if args.preview_dir:
        os.makedirs(args.preview_dir, exist_ok=True)
    sheets, species = [], []
    for sheet in SHEETS:
        info, sp = process(sheet, args.preview_dir)
        sheets.append(info)
        species += sp
        print("%s -> %s %s: %d espécies; %s %s" % (info["file"], info["clean"], info["size"], len(sp),
                                                   "; ".join(info["notes"]), " ".join("AVISO: " + w for w in info["warnings"])))
    ids = [sp["id"] for sp in species]
    dup = sorted(set(i for i in ids if ids.count(i) > 1))
    if dup:
        raise SystemExit("ids repetidos: %s" % dup)
    with open(MANIFEST, "w", encoding="utf-8") as f:
        json.dump({"version": 1, "sheets": sheets, "species": species}, f, ensure_ascii=False, indent=1)
    print("manifesto:", MANIFEST, "-", len(species), "espécies")
    write_slicer_manifests(sheets, species)


def write_slicer_manifests(sheets, species):
    """Um manifesto do recortador (tools/world_authoring/tree_sheet_slicer.gd, "layout": "regions") por folha."""
    os.makedirs(SLICER_DIR, exist_ok=True)
    by_sheet = {s["file"]: s for s in SHEETS}
    for info in sheets:
        cfg = by_sheet[info["file"]]
        out = {"sheet": info["clean"], "layout": "regions", "kind": cfg["kind"], "output_dir": SPECIES_DIR,
               "preview": "user://recorte_%s.png" % os.path.splitext(info["file"])[0], "species": []}
        for sp in species:
            if sp["source"] != info["file"]:
                continue
            if cfg["kind"] == "tree":
                e = {"id": sp["id"], "name": sp["name"], "material": sp["material"], "size": cfg["size"],
                     "biomes": sp["biomes"]}
                for st, it in sp["states"].items():
                    e[st] = {"rect": it["rect"]}
                    if st == "fallen":
                        e[st]["base"] = it["base"]    # a ponta da raiz (o resto: base pelo tronco, no Godot)
            else:
                e = {"id": sp["id"], "name": sp["name"], "biomes": sp["biomes"],
                     "variants": ["grande", "media", "pequena"],
                     "stages": [{"rect": it["rect"], "base": it["base"]} for it in sp["stages"]]}
            out["species"].append(e)
        path = os.path.join(SLICER_DIR, os.path.splitext(info["file"])[0] + ".json")
        with open(path, "w", encoding="utf-8") as f:
            json.dump(out, f, ensure_ascii=False, indent=1)
        print("recortador:", os.path.relpath(path, ROOT), "-", len(out["species"]), "entradas")


if __name__ == "__main__":
    main()
