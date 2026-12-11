#!/usr/bin/env python3
"""Gera as imagens INICIAIS dos mapas da 0.8.0 (superfície + 3 cavernas) e os arquivos .tres dos mapas.

O mundo é PLANEJADO, não aleatório: a posição de cada bioma, lago, rio, estrada, caverna e ponto de interesse
está escrita abaixo (PLAN). O ruído só deixa as bordas naturais. O resultado é determinístico.

Depois de gerar, as imagens podem ser editadas à mão em qualquer editor de imagem (1 pixel = 1 tile; use
exatamente as cores da paleta). ATENÇÃO: rodar este script de novo SOBRESCREVE as imagens e os .tres dos mapas.
Use --only-preview para só gerar a prévia (em /tmp ou no caminho de --preview).

Mudar as imagens depois de lançado muda onde as árvores e pedras geradas aparecem. O que o jogador já cortou
continua gravado (pelo ID), mas uma árvore cujo lugar deixou de existir simplesmente não aparece mais.

Uso:  python3 tools/world_authoring/generate_world.py [--preview caminho.png] [--only-preview]
"""
import argparse
import math
import os

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
MAPS_DIR = os.path.join(ROOT, "data", "world", "maps")

# ------------------------------------------------------------------ paletas (iguais aos .tres)
TERRAIN = {
    "deep_water": (29, 79, 145),
    "shallow_water": (63, 134, 198),
    "sand": (227, 207, 143),
    "dry_dirt": (176, 138, 90),
    "dirt": (138, 90, 51),
    "stone_ground": (140, 140, 140),
    "grass": (90, 160, 70),
    "dark_grass": (47, 107, 47),
    "snow": (238, 243, 247),
    "path": (192, 138, 74),
    "rock_wall": (90, 82, 80),
    "cave_floor": (74, 64, 56),
    "cave_wall": (32, 26, 24),
}
BIOME = {
    "plains": (200, 224, 122),
    "temperate_forest": (76, 154, 60),
    "dense_forest": (31, 90, 36),
    "tropical_forest": (47, 163, 107),
    "pine_forest": (61, 107, 90),
    "cold": (221, 232, 240),
    "dry": (208, 160, 96),
    "starting_valley": (154, 205, 50),
    "cave": (92, 74, 58),
    "mountains": (122, 112, 104),
}
T_IDS = list(TERRAIN.keys())
B_IDS = list(BIOME.keys())


def tid(name):
    return T_IDS.index(name)


def bid(name):
    return B_IDS.index(name)


# ------------------------------------------------------------------ plano da superfície
SIZE = 384
LEGACY = (40, 28)                 # mapa da 0.7.1 (tiles)
ORIGIN = (172, 178)               # pixel da imagem onde fica o tile (0,0) do mapa antigo
SEED = 8080

# Centros de bioma (pixel da imagem). Peso maior = o bioma "puxa" mais área.
BIOME_CENTERS = [
    ("plains", 250, 236, 1.00), ("plains", 168, 258, 1.00), ("plains", 236, 160, 0.85),
    ("temperate_forest", 104, 186, 1.05), ("temperate_forest", 132, 126, 1.00), ("temperate_forest", 214, 112, 0.80),
    ("dense_forest", 262, 92, 1.05), ("dense_forest", 214, 60, 0.70),
    ("pine_forest", 150, 62, 1.00), ("pine_forest", 78, 98, 1.00),
    ("cold", 186, 14, 1.10), ("cold", 70, 30, 1.00), ("cold", 300, 22, 0.90),
    ("mountains", 326, 92, 1.10), ("mountains", 344, 172, 1.00),
    ("dry", 74, 296, 1.10), ("dry", 126, 336, 1.00),
    ("tropical_forest", 300, 312, 1.10), ("tropical_forest", 240, 344, 0.95),
]

# Lagos: (id, cx, cy, raio x, raio y)
LAKES = [("lago_oeste", 84, 204, 13, 10), ("lago_sul", 214, 290, 11, 8), ("lago_montanha", 318, 122, 12, 9)]

# Rios: lista de pontos (pixel). Largura: fundo 2 px no meio, raso dos lados.
RIVERS = [
    [(318, 131), (306, 160), (290, 192), (284, 222), (292, 252), (306, 282), (318, 318), (330, 352), (338, 384)],
    [(71, 207), (52, 214), (34, 222), (14, 230), (0, 236)],
]
# Vaus (trechos rasos onde dá para atravessar o rio a pé): (id, x, y)
FORDS = [("vau_leste", 285, 214), ("vau_sul", 306, 283), ("vau_oeste", 50, 215)]

# Estradas (2 tiles de largura, mesmo formato da estrada do mapa antigo).
LY = ORIGIN[1] + 15   # linha da estrada do mapa antigo
ROADS = [
    [(ORIGIN[0] + LEGACY[0], LY), (236, LY), (262, 204), (285, 214), (300, 200), (318, 182), (330, 170)],
    [(ORIGIN[0] - 1, LY), (150, LY), (132, 182), (118, 164), (112, 152)],
    [(150, LY), (140, 226), (118, 262), (100, 292)],
]

# Cavernas: entrada na superfície (pixel) e o mapa de destino.
CAVES = [
    {"id": "cave_small", "name": "Gruta do Bosque", "entrance": (112, 150), "rock": "rock_wall",
     "size": (40, 32), "offset": (800, 0), "seed": 101, "ambient": (0.62, 0.58, 0.66)},
    {"id": "cave_medium", "name": "Caverna da Montanha", "entrance": (334, 166), "rock": "rock_wall",
     "size": (64, 48), "offset": (896, 0), "seed": 202, "ambient": (0.55, 0.52, 0.62)},
    {"id": "cave_large", "name": "Cavernas Profundas", "entrance": (100, 300), "rock": "rock_wall",
     "size": (96, 72), "offset": (992, 0), "seed": 303, "ambient": (0.48, 0.46, 0.58)},
]

POIS = [
    ("lago_oeste", "Lago do Oeste", "lake", (84, 204)),
    ("lago_sul", "Lago do Sul", "lake", (214, 290)),
    ("lago_montanha", "Lago da Montanha", "lake", (318, 122)),
    ("mirante_norte", "Mirante do Norte", "lookout", (186, 40)),
    ("praia_tropical", "Praia Tropical", "beach", (292, 352)),
    ("clareira_seca", "Clareira Seca", "clearing", (70, 320)),
    ("bosque_denso", "Coração da Floresta", "forest", (262, 92)),
]

REGIONS = [
    # (id, nome, x0, y0, x1, y1) em pixels da imagem (convertidos para tiles locais no .tres)
    ("vale_inicial", "Vale Inicial", ORIGIN[0] - 24, ORIGIN[1] - 22, ORIGIN[0] + LEGACY[0] + 24, ORIGIN[1] + LEGACY[1] + 22),
    ("terras_geladas", "Terras Geladas", 0, 0, 384, 46),
    ("pinheiral", "Pinheiral do Norte", 40, 46, 200, 100),
    ("floresta_densa", "Floresta Densa", 200, 46, 296, 140),
    ("montanhas", "Montanhas do Leste", 296, 46, 384, 220),
    ("bosque_oeste", "Bosque do Oeste", 0, 100, 150, 250),
    ("terras_secas", "Terras Secas", 0, 250, 170, 384),
    ("costa_tropical", "Costa Tropical", 230, 270, 384, 384),
    ("planicies", "Planícies", 150, 140, 384, 384),
]


# ------------------------------------------------------------------ ruído

def value_noise(shape, cells, rng):
    h, w = shape
    grid = rng.rand(cells + 2, cells + 2)
    ys, xs = np.mgrid[0:h, 0:w]
    fx = xs / w * cells
    fy = ys / h * cells
    x0 = np.floor(fx).astype(int)
    y0 = np.floor(fy).astype(int)
    tx = fx - x0
    ty = fy - y0
    tx = tx * tx * (3 - 2 * tx)
    ty = ty * ty * (3 - 2 * ty)
    a = grid[y0, x0] * (1 - tx) + grid[y0, x0 + 1] * tx
    b = grid[y0 + 1, x0] * (1 - tx) + grid[y0 + 1, x0 + 1] * tx
    return a * (1 - ty) + b * ty


def fbm(shape, seed, octaves=((6, 1.0), (12, 0.5), (24, 0.25), (48, 0.12))):
    rng = np.random.RandomState(seed)
    total = np.zeros(shape)
    norm = 0.0
    for cells, amp in octaves:
        total += value_noise(shape, cells, rng) * amp
        norm += amp
    return total / norm


def dilate(mask, steps):
    out = mask.copy()
    for _ in range(steps):
        grown = out.copy()
        grown[1:, :] |= out[:-1, :]
        grown[:-1, :] |= out[1:, :]
        grown[:, 1:] |= out[:, :-1]
        grown[:, :-1] |= out[:, 1:]
        out = grown
    return out


def distance_to(mask, max_steps):
    """Distância (em passos de 4 vizinhos) até o pixel mais próximo de `mask`, limitada a max_steps."""
    dist = np.full(mask.shape, max_steps + 1, dtype=np.int32)
    cur = mask.copy()
    dist[cur] = 0
    for d in range(1, max_steps + 1):
        nxt = dilate(cur, 1)
        dist[nxt & ~cur] = d
        cur = nxt
    return dist


def stamp_disk(arr, cx, cy, r, value, only=None):
    h, w = arr.shape
    x0, x1 = max(0, int(cx - r - 1)), min(w, int(cx + r + 2))
    y0, y1 = max(0, int(cy - r - 1)), min(h, int(cy + r + 2))
    for y in range(y0, y1):
        for x in range(x0, x1):
            if (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 <= r * r:
                if only is None or only(arr[y, x]):
                    arr[y, x] = value


def polyline_points(points, wiggle_seed=None, wiggle=0.0, step=0.5):
    rng = np.random.RandomState(wiggle_seed or 0)
    out = []
    for (ax, ay), (bx, by) in zip(points[:-1], points[1:]):
        length = math.hypot(bx - ax, by - ay)
        n = max(1, int(length / step))
        nx, ny = (-(by - ay) / length, (bx - ax) / length) if length > 0 else (0, 0)
        phase = rng.rand() * 6.28
        for i in range(n):
            t = i / n
            off = math.sin(t * math.pi) * math.sin(t * 6.28 * 1.5 + phase) * wiggle
            out.append((ax + (bx - ax) * t + nx * off, ay + (by - ay) * t + ny * off))
    out.append(points[-1])
    return out


# ------------------------------------------------------------------ superfície

def build_overworld():
    shape = (SIZE, SIZE)
    ys, xs = np.mgrid[0:SIZE, 0:SIZE]
    n_coast = fbm(shape, SEED + 1)
    n_warp_x = fbm(shape, SEED + 2)
    n_warp_y = fbm(shape, SEED + 3)
    n_detail = fbm(shape, SEED + 4, ((16, 1.0), (32, 0.5), (64, 0.25)))
    n_ridge = fbm(shape, SEED + 5, ((10, 1.0), (20, 0.6), (40, 0.3)))
    density = fbm(shape, SEED + 6, ((8, 1.0), (16, 0.6), (32, 0.3)))

    # ilha: raio com borda ruidosa
    cx = cy = SIZE / 2
    d = np.hypot(xs - cx, ys - cy) / (SIZE * 0.47)
    land = d + (n_coast - 0.5) * 0.34 < 1.0

    # biomas por centros planejados, com bordas deformadas pelo ruído
    wx = xs + (n_warp_x - 0.5) * 70
    wy = ys + (n_warp_y - 0.5) * 70
    best = np.full(shape, 1e9)
    biome = np.zeros(shape, dtype=np.int32)
    for name, bx, by, weight in BIOME_CENTERS:
        dist = np.hypot(wx - bx, wy - by) / weight
        closer = dist < best
        best[closer] = dist[closer]
        biome[closer] = bid(name)
    # vale inicial em volta do mapa antigo
    lx0, ly0 = ORIGIN
    lcx, lcy = lx0 + LEGACY[0] / 2, ly0 + LEGACY[1] / 2
    valley = (((xs - lcx) / 40.0) ** 2 + ((ys - lcy) / 34.0) ** 2 + (n_warp_x - 0.5) * 0.5) < 1.0
    biome[valley] = bid("starting_valley")

    # terreno por bioma
    ter = np.full(shape, tid("grass"), dtype=np.int32)
    b = biome
    nd = n_detail

    def put(mask, name):
        ter[mask] = tid(name)

    put((b == bid("temperate_forest")) & (nd > 0.58), "dark_grass")
    put(b == bid("dense_forest"), "dark_grass")
    put((b == bid("dense_forest")) & (nd < 0.34), "grass")
    put(b == bid("pine_forest"), "dark_grass")
    put((b == bid("pine_forest")) & (nd < 0.30), "grass")
    put((b == bid("pine_forest")) & (ys < 70) & (nd > 0.55), "snow")
    put(b == bid("cold"), "snow")
    put((b == bid("cold")) & (nd > 0.66), "stone_ground")
    put(b == bid("mountains"), "stone_ground")
    put((b == bid("mountains")) & (nd < 0.30), "grass")
    put((b == bid("mountains")) & (n_ridge > 0.60), "rock_wall")
    put(b == bid("dry"), "dry_dirt")
    put((b == bid("dry")) & (nd > 0.64), "sand")
    put((b == bid("dry")) & (nd < 0.28), "grass")
    put((b == bid("plains")) & (nd > 0.74), "dirt")
    put((b == bid("tropical_forest")) & (nd > 0.55), "dark_grass")

    # mar, praias e água rasa
    sea = ~land
    dist_sea = distance_to(sea, 8)
    beach_w = np.where((b == bid("tropical_forest")) | (b == bid("dry")), 5, 3)
    put(land & (dist_sea <= beach_w) & (ter != tid("rock_wall")), "sand")
    put(land & (dist_sea <= beach_w) & (b == bid("cold")), "snow")
    dist_land = distance_to(land, 4)
    ter[sea] = tid("deep_water")
    ter[sea & (dist_land <= 3)] = tid("shallow_water")

    # lagos
    for lid, lx, ly, rx, ry in LAKES:
        lake_noise = (n_detail - 0.5) * 0.5
        inner = ((xs - lx) / rx) ** 2 + ((ys - ly) / ry) ** 2 + lake_noise < 1.0
        outer = ((xs - lx) / (rx + 2.5)) ** 2 + ((ys - ly) / (ry + 2.5)) ** 2 + lake_noise < 1.0
        ter[outer & land] = tid("shallow_water")
        ter[inner & land] = tid("deep_water")
        shore = dilate(outer, 1) & ~outer & land & (ter != tid("rock_wall"))
        ter[shore & (b != bid("cold"))] = tid("sand") if lid == "lago_sul" else ter[shore & (b != bid("cold"))]

    # rios
    for i, pts in enumerate(RIVERS):
        path = polyline_points(pts, wiggle_seed=SEED + 30 + i, wiggle=4.0)
        for (px, py) in path:
            stamp_disk(ter, px, py, 2.6, tid("shallow_water"), only=lambda v: v != tid("deep_water"))
        for (px, py) in path:
            stamp_disk(ter, px, py, 1.2, tid("deep_water"))
    for _, fx, fy in FORDS:
        stamp_disk(ter, fx, fy, 3.2, tid("shallow_water"), only=lambda v: v == tid("deep_water"))

    # estradas (não passam por água: nos vaus a estrada é interrompida pela água rasa).
    # A arte da estrada (a do mapa antigo) tem bordas de GRAMA: só serve sobre grama. Fora da grama (pedra,
    # paredão, areia, neve...) a estrada vira TRILHA de terra (terreno "dirt", com transição certa para qualquer chão).
    road = np.zeros(shape, bool)
    grassy = (tid("grass"), tid("dark_grass"), tid("path"))
    for i, pts in enumerate(ROADS):
        path = polyline_points(pts, wiggle_seed=SEED + 50 + i, wiggle=1.5)
        for (px, py) in path:
            for ox in (0, 1):
                for oy in (0, 1):
                    x, y = int(px) + ox, int(py) + oy
                    if 0 <= x < SIZE and 0 <= y < SIZE and ter[y, x] not in (tid("deep_water"), tid("shallow_water")):
                        ter[y, x] = tid("path") if ter[y, x] in grassy else tid("dirt")
                        road[y, x] = True

    # cavernas: um morro de pedra atrás de cada entrada (a entrada fica no pé do morro, virada para o sul)
    for cave in CAVES:
        ex, ey = cave["entrance"]
        rock = np.zeros(shape, bool)
        rock |= (((xs - ex) / 6.5) ** 2 + ((ys - (ey - 4)) / 4.5) ** 2 + (n_detail - 0.5) * 0.6) < 1.0
        ter[rock & ~road] = tid(cave["rock"])
        for y in range(ey - 1, ey + 3):
            for x in range(ex - 2, ex + 3):
                if ter[y, x] in (tid("rock_wall"), tid("deep_water"), tid("shallow_water")):
                    ter[y, x] = tid("stone_ground") if b[y, x] in (bid("mountains"), bid("cold")) else tid("dirt")
        ter[ey - 1, ex] = tid(cave["rock"])

    # mapa antigo: tudo grama (o mapa antigo é desenhado por cima) + 2 tiles de folga em volta
    ter[ly0 - 2:ly0 + LEGACY[1] + 2, lx0 - 2:lx0 + LEGACY[0] + 2] = np.where(
        ter[ly0 - 2:ly0 + LEGACY[1] + 2, lx0 - 2:lx0 + LEGACY[0] + 2] == tid("path"), tid("path"), tid("grass"))
    ter[ly0:ly0 + LEGACY[1], lx0:lx0 + LEGACY[0]] = tid("grass")

    # densidade de vegetação: clareiras em volta das estradas, da água e dos marcadores
    dens = 0.35 + density * 0.9
    road_mask = road | (ter == tid("path"))
    water_mask = (ter == tid("deep_water")) | (ter == tid("shallow_water"))
    dens[distance_to(road_mask, 3) <= 2] *= 0.15
    dens[distance_to(water_mask, 2) <= 1] *= 0.4
    dens = np.clip(dens, 1.0 / 255.0, 1.0)   # 0 fica reservado para "nada nasce aqui"
    # densidade 0 = nenhum objeto (árvore ou rocha): a estrada/trilha e 1 tile em volta (a trilha de terra não é
    # reconhecida como estrada pelo terreno, então é a densidade que a mantém livre)
    dens[distance_to(road_mask, 2) <= 1] = 0.0

    return ter, biome, dens


# ------------------------------------------------------------------ cavernas

def build_cave(cave):
    w, h = cave["size"]
    rng = np.random.RandomState(cave["seed"])
    ys, xs = np.mgrid[0:h, 0:w]
    noise = fbm((h, w), cave["seed"], ((4, 1.0), (8, 0.6), (16, 0.3)))
    floor = np.zeros((h, w), bool)
    # câmaras planejadas (posições relativas ao tamanho), a primeira é a da saída (embaixo, no meio)
    if cave["id"] == "cave_small":
        rooms = [(0.5, 0.72, 0.30, 0.20), (0.32, 0.38, 0.20, 0.17), (0.68, 0.34, 0.14, 0.13)]
    elif cave["id"] == "cave_medium":
        rooms = [(0.5, 0.80, 0.18, 0.13), (0.26, 0.50, 0.17, 0.16), (0.70, 0.46, 0.18, 0.18), (0.45, 0.20, 0.20, 0.13)]
    else:
        rooms = [(0.5, 0.86, 0.14, 0.09), (0.22, 0.66, 0.15, 0.13), (0.55, 0.55, 0.16, 0.14),
                 (0.82, 0.62, 0.11, 0.15), (0.30, 0.26, 0.18, 0.14), (0.72, 0.22, 0.17, 0.13)]
    centers = []
    for (rx, ry, sx, sy) in rooms:
        cx, cy = rx * w, ry * h
        centers.append((cx, cy))
        floor |= ((xs - cx) / (sx * w)) ** 2 + ((ys - cy) / (sy * h)) ** 2 + (noise - 0.5) * 0.9 < 1.0
    # túneis ligando as câmaras em sequência (e a última com a segunda, para formar um anel nas grandes)
    links = [(i, i + 1) for i in range(len(centers) - 1)]
    if len(centers) > 4:
        links.append((1, len(centers) - 2))
    for a, bb in links:
        pts = polyline_points([centers[a], centers[bb]], wiggle_seed=cave["seed"] + a, wiggle=3.0)
        for (px, py) in pts:
            r = 1.6 + rng.rand() * 0.8
            for y in range(max(1, int(py - r - 1)), min(h - 1, int(py + r + 2))):
                for x in range(max(1, int(px - r - 1)), min(w - 1, int(px + r + 2))):
                    if (x + 0.5 - px) ** 2 + (y + 0.5 - py) ** 2 <= r * r:
                        floor[y, x] = True
    floor[:2, :] = floor[-2:, :] = False
    floor[:, :2] = floor[:, -2:] = False
    ter = np.where(floor, tid("cave_floor"), tid("cave_wall")).astype(np.int32)
    # poça subterrânea na caverna grande
    if cave["id"] == "cave_large":
        px, py = centers[4]
        pool = ((xs - px) / 6.0) ** 2 + ((ys - py) / 4.0) ** 2 + (noise - 0.5) * 0.5 < 1.0
        pool_out = ((xs - px) / 8.0) ** 2 + ((ys - py) / 5.5) ** 2 + (noise - 0.5) * 0.5 < 1.0
        ter[pool_out & floor] = tid("shallow_water")
        ter[pool & floor] = tid("deep_water")
    # saída: no chão da primeira câmara, mais para baixo
    ex, ey = int(centers[0][0]), int(centers[0][1])
    while ey + 1 < h - 3 and floor[ey + 1, ex] and floor[ey + 2, ex]:
        ey += 1
    for y in range(ey - 2, ey + 2):
        for x in range(ex - 2, ex + 3):
            ter[y, x] = tid("cave_floor")
    # só o que é alcançável a partir da saída continua chão
    reach = np.zeros((h, w), bool)
    stack = [(ex, ey)]
    walkable = (ter == tid("cave_floor")) | (ter == tid("shallow_water"))
    while stack:
        x, y = stack.pop()
        if x < 0 or y < 0 or x >= w or y >= h or reach[y, x] or not walkable[y, x]:
            continue
        reach[y, x] = True
        stack.extend([(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)])
    ter[walkable & ~reach] = tid("cave_wall")
    return ter, (ex, ey)


# ------------------------------------------------------------------ escrita

def to_rgb(arr, palette_ids, palette):
    img = np.zeros(arr.shape + (3,), np.uint8)
    for i, name in enumerate(palette_ids):
        img[arr == i] = palette[name]
    return img


def write_png(arr_rgb, path, mode="RGB"):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    Image.fromarray(arr_rgb, mode).save(path, optimize=True)
    # importa como Image (não como textura): o jogo lê os pixels; funciona também no APK exportado.
    with open(path + ".import", "w") as f:
        f.write('[remap]\n\nimporter="image"\ntype="Image"\nuid="uid://%s"\npath="res://.godot/imported/%s-%s.image"\n\n'
                % (_uid(path), os.path.basename(path), _md5(path)))
        f.write('[deps]\n\nsource_file="res://%s"\ndest_files=["res://.godot/imported/%s-%s.image"]\n\n[params]\n\n'
                % (os.path.relpath(path, ROOT).replace(os.sep, "/"), os.path.basename(path), _md5(path)))


def _md5(path):
    import hashlib
    return hashlib.md5(("res://" + os.path.relpath(path, ROOT).replace(os.sep, "/")).encode()).hexdigest()


def _uid(path):
    # UID estável derivado do caminho (regerar não cria UIDs novos). O texto segue o formato do Godot
    # (base 34: a-y e 0-8), senão o Godot reescreve o .import ao importar.
    # A primeira versão usava 35 símbolos; o número é lido como o Godot lia aquele texto, para manter os
    # mesmos UIDs que já estão no repositório.
    import hashlib
    legacy_alphabet = "abcdefghijklmnopqrstuvwxy0123456789"
    n = int(hashlib.sha1(("uid:" + os.path.relpath(path, ROOT)).encode()).hexdigest()[:15], 16)
    legacy = ""
    while n:
        legacy = legacy_alphabet[n % len(legacy_alphabet)] + legacy
        n //= len(legacy_alphabet)
    uid = 0
    for ch in legacy:   # como o Godot (ResourceUID::text_to_id) interpreta o texto
        uid = uid * 34 + (ord(ch) - 97 if ch.isalpha() else ord(ch) - 48 + 25)
    uid &= 0x7FFFFFFFFFFFFFFF
    s = ""
    while True:         # ResourceUID::id_to_text
        c = uid % 34
        s = (chr(97 + c) if c < 25 else chr(48 + c - 25)) + s
        uid //= 34
        if uid == 0:
            return s


def gd_str(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def write_map_tres(path, fields, markers, regions, images):
    lines = []
    ext = [('Script', 'res://scripts/world/data/map_definition.gd', '1_map'),
           ('Script', 'res://scripts/world/data/world_marker.gd', '2_marker'),
           ('Script', 'res://scripts/world/data/world_region.gd', '3_region')]
    for key, img_path in images.items():
        ext.append(('Image', img_path, 'img_' + key))
    load_steps = len(ext) + len(markers) + len(regions) + 1
    lines.append('[gd_resource type="Resource" load_steps=%d format=3]\n' % load_steps)
    for typ, p, i in ext:
        lines.append('[ext_resource type="%s" path="%s" id="%s"]' % (typ, p, i))
    lines.append("")
    m_ids = []
    for i, m in enumerate(markers):
        sid = "m_%d" % i
        m_ids.append(sid)
        lines.append('[sub_resource type="Resource" id="%s"]' % sid)
        lines.append('script = ExtResource("2_marker")')
        for k, v in m.items():
            lines.append("%s = %s" % (k, v))
        lines.append("")
    r_ids = []
    for i, r in enumerate(regions):
        sid = "r_%d" % i
        r_ids.append(sid)
        lines.append('[sub_resource type="Resource" id="%s"]' % sid)
        lines.append('script = ExtResource("3_region")')
        for k, v in r.items():
            lines.append("%s = %s" % (k, v))
        lines.append("")
    lines.append("[resource]")
    lines.append('script = ExtResource("1_map")')
    for k, v in fields.items():
        lines.append("%s = %s" % (k, v))
    for key in images:
        lines.append('%s = ExtResource("img_%s")' % (key, key))
    lines.append("markers = Array[Resource]([%s])" % ", ".join('SubResource("%s")' % s for s in m_ids))
    lines.append("regions = Array[Resource]([%s])" % ", ".join('SubResource("%s")' % s for s in r_ids))
    with open(path, "w") as f:
        f.write("\n".join(lines) + "\n")


def marker(mid, name, kind, tile, target_map="", target_marker="", poi="", clear=2):
    return {"marker_id": gd_str(mid), "display_name": gd_str(name), "kind": str(kind),
            "tile": "Vector2i(%d, %d)" % tile, "target_map_id": gd_str(target_map),
            "target_marker_id": gd_str(target_marker), "poi_type": gd_str(poi), "clear_radius_tiles": str(clear)}


KIND_POI, KIND_ENTRANCE, KIND_EXIT, KIND_SPAWN = 0, 1, 2, 3


def write_all(ter, biome, dens, caves):
    ow_dir = os.path.join(MAPS_DIR, "overworld")
    write_png(to_rgb(ter, T_IDS, TERRAIN), os.path.join(ow_dir, "terrain.png"))
    write_png(to_rgb(biome, B_IDS, BIOME), os.path.join(ow_dir, "biome.png"))
    write_png((dens * 255).astype(np.uint8), os.path.join(ow_dir, "density.png"), "L")
    ox, oy = ORIGIN
    markers = [marker("spawn", "Início", KIND_SPAWN, (12, 18), clear=0)]
    for cave in caves:
        ex, ey = cave["entrance"]
        markers.append(marker(cave["id"] + "_entrance", cave["name"], KIND_ENTRANCE, (ex - ox, ey - oy),
                              cave["id"], "exit", "cave", 3))
    for pid, name, kind, (px, py) in POIS:
        markers.append(marker(pid, name, KIND_POI, (px - ox, py - oy), poi=kind, clear=0))
    for fid, fx, fy in FORDS:
        markers.append(marker(fid, "Vau", KIND_POI, (fx - ox, fy - oy), poi="ford", clear=2))
    regions = []
    colors = ["Color(1, 0.9, 0.4, 0.25)", "Color(0.85, 0.95, 1, 0.25)", "Color(0.3, 0.6, 0.5, 0.25)",
              "Color(0.1, 0.4, 0.1, 0.25)", "Color(0.6, 0.55, 0.5, 0.25)", "Color(0.3, 0.7, 0.3, 0.25)",
              "Color(0.85, 0.65, 0.35, 0.25)", "Color(0.2, 0.75, 0.55, 0.25)", "Color(0.8, 0.9, 0.5, 0.25)"]
    for (rid, name, x0, y0, x1, y1), col in zip(REGIONS, colors):
        regions.append({"region_id": gd_str(rid), "display_name": gd_str(name),
                        "rect": "Rect2i(%d, %d, %d, %d)" % (x0 - ox, y0 - oy, x1 - x0, y1 - y0), "debug_color": col})
    write_map_tres(os.path.join(MAPS_DIR, "overworld.tres"), {
        "map_id": gd_str("overworld"), "display_name": gd_str("Terras de Valdora"), "kind": "0",
        "origin_pixel": "Vector2i(%d, %d)" % ORIGIN, "world_offset": "Vector2i(0, 0)", "map_seed": str(SEED),
        "default_biome_id": gd_str("temperate_forest"), "default_terrain_id": gd_str("grass"),
        "outside_terrain_id": gd_str("deep_water"), "ambient_color": "Color(1, 1, 1, 1)",
        "allows_building": "true", "legacy_rect": "Rect2i(0, 0, %d, %d)" % LEGACY, "spawn_tile": "Vector2i(12, 18)",
    }, markers, regions, {
        "terrain_image": "res://data/world/maps/overworld/terrain.png",
        "biome_image": "res://data/world/maps/overworld/biome.png",
        "density_image": "res://data/world/maps/overworld/density.png",
    })
    for cave in caves:
        cdir = os.path.join(MAPS_DIR, cave["id"])
        write_png(to_rgb(cave["terrain"], T_IDS, TERRAIN), os.path.join(cdir, "terrain.png"))
        ex, ey = cave["exit"]
        ent_x, ent_y = cave["entrance"]
        cmarkers = [marker("exit", "Saída", KIND_EXIT, (ex, ey), "overworld", cave["id"] + "_entrance", "cave", 3)]
        amb = "Color(%.2f, %.2f, %.2f, 1)" % cave["ambient"]
        write_map_tres(os.path.join(MAPS_DIR, cave["id"] + ".tres"), {
            "map_id": gd_str(cave["id"]), "display_name": gd_str(cave["name"]), "kind": "1",
            "origin_pixel": "Vector2i(0, 0)", "world_offset": "Vector2i(%d, %d)" % cave["offset"],
            "map_seed": str(cave["seed"]), "default_biome_id": gd_str("cave"),
            "default_terrain_id": gd_str("cave_wall"), "outside_terrain_id": gd_str("cave_wall"),
            "ambient_color": amb, "allows_building": "false", "legacy_rect": "Rect2i(0, 0, 0, 0)",
            "spawn_tile": "Vector2i(%d, %d)" % (ex, ey - 1),
        }, cmarkers, [], {"terrain_image": "res://data/world/maps/%s/terrain.png" % cave["id"]})


def preview(ter, biome, caves, path):
    ow = to_rgb(ter, T_IDS, TERRAIN).astype(float)
    bi = to_rgb(biome, B_IDS, BIOME).astype(float)
    mix = (ow * 0.8 + bi * 0.2).astype(np.uint8)
    ox, oy = ORIGIN
    mix[oy:oy + LEGACY[1], ox] = mix[oy:oy + LEGACY[1], ox + LEGACY[0] - 1] = (255, 0, 0)
    mix[oy, ox:ox + LEGACY[0]] = mix[oy + LEGACY[1] - 1, ox:ox + LEGACY[0]] = (255, 0, 0)
    for cave in caves:
        ex, ey = cave["entrance"]
        mix[ey - 1:ey + 2, ex - 1:ex + 2] = (255, 0, 255)
    img = Image.fromarray(mix).resize((SIZE * 2, SIZE * 2), Image.NEAREST)
    x = SIZE * 2 + 10
    canvas = Image.new("RGB", (x + 200, SIZE * 2), (40, 40, 40))
    canvas.paste(img, (0, 0))
    y = 0
    for cave in caves:
        c = Image.fromarray(to_rgb(cave["terrain"], T_IDS, TERRAIN))
        ex, ey = cave["exit"]
        c.putpixel((ex, ey), (255, 0, 255))
        c = c.resize((c.width * 2, c.height * 2), Image.NEAREST)
        canvas.paste(c, (x, y))
        y += c.height + 8
    canvas.save(path)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--preview", default="/tmp/world_preview.png")
    ap.add_argument("--only-preview", action="store_true")
    args = ap.parse_args()
    ter, biome, dens = build_overworld()
    caves = []
    for cave in CAVES:
        c = dict(cave)
        c["terrain"], c["exit"] = build_cave(cave)
        caves.append(c)
    preview(ter, biome, caves, args.preview)
    print("prévia:", args.preview)
    if args.only_preview:
        return
    write_all(ter, biome, dens, caves)
    counts = {name: int((ter == i).sum()) for i, name in enumerate(T_IDS)}
    print("superfície %dx%d tiles; origem do mapa antigo no pixel %s" % (SIZE, SIZE, ORIGIN))
    print("tiles por terreno:", counts)
    for c in caves:
        print("caverna %s %s, saída em %s" % (c["id"], c["size"], c["exit"]))


if __name__ == "__main__":
    main()
