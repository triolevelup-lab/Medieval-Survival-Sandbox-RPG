#!/usr/bin/env python3
"""Gera as imagens dos mapas (superfície + 3 cavernas) e os arquivos .tres dos mapas.

0.9.0 (Complete World Redesign): a superfície foi planejada DO ZERO, com 1024 x 1024 tiles. Não existe mais nada do
mapa de teste da 0.7.1 (nem área reservada, nem estradas a partir dele, nem o Vale Inicial). O jogador começa no
LOCAL DO ACIDENTE: um avião caído no meio da floresta do oeste (marcador LANDMARK + marcador SPAWN).

O mundo é PLANEJADO, não aleatório: a posição de cada bioma, lago, rio, vau, caverna, clareira e lugar está escrita
abaixo (PLANO). O ruído só deixa as bordas naturais. O resultado é determinístico (mesma saída a cada execução).

As cavernas NÃO mudaram por dentro (mesmo tamanho, semente e posição no espaço do jogo): o progresso salvo nelas
continua valendo. Só as entradas mudaram de lugar na superfície.

Coordenadas: 1 pixel das imagens = 1 tile. Na superfície, tile global = pixel + WORLD_OFFSET (0, 128): a faixa
y < 128 do espaço do jogo fica para as cavernas (x 800-1088, y 0-72), que já estavam lá.

Depois de gerar, as imagens podem ser editadas à mão (use exatamente as cores da paleta). ATENÇÃO: rodar este
script de novo SOBRESCREVE as imagens e os .tres dos mapas. 0.10.0: a superfície foi expandida para o oeste por
expand_world_010.py; este script se recusa a escrever por cima (veja --force-090).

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
    "cave": (92, 74, 58),
    "mountains": (122, 112, 104),
    "rocky_highlands": (150, 140, 120),
    "colorful_grove": (186, 104, 200),
}
T_IDS = list(TERRAIN.keys())
B_IDS = list(BIOME.keys())


def tid(name):
    return T_IDS.index(name)


def bid(name):
    return B_IDS.index(name)


# ------------------------------------------------------------------ PLANO da superfície (pixels = tiles locais)
SIZE = 1024
WORLD_OFFSET = (0, 128)
SEED = 9090

# Centros dos biomas: (bioma, x, y, peso). Peso maior = região maior. As bordas são deformadas pelo ruído.
BIOME_CENTERS = [
    # norte gelado
    ("cold", 170, 80, 1.25), ("cold", 470, 60, 1.35), ("cold", 790, 80, 1.2),
    # montanhas do norte e a cordilheira do leste (norte -> sul)
    ("mountains", 360, 175, 0.9), ("mountains", 640, 185, 1.0), ("mountains", 905, 250, 1.0),
    ("mountains", 880, 420, 1.0), ("mountains", 905, 600, 0.95), ("mountains", 860, 760, 0.8),
    # pinheirais abaixo do frio
    ("pine_forest", 120, 250, 1.15), ("pine_forest", 300, 285, 1.0), ("pine_forest", 520, 300, 1.05),
    ("pine_forest", 745, 260, 0.9),
    # planalto rochoso entre as planícies e a cordilheira
    ("rocky_highlands", 715, 380, 0.85), ("rocky_highlands", 560, 175, 0.55),
    # grande floresta temperada do oeste, com miolo de floresta muito densa (o avião caiu nela)
    ("temperate_forest", 95, 430, 1.0), ("temperate_forest", 165, 590, 1.0), ("temperate_forest", 360, 395, 0.85),
    ("temperate_forest", 330, 650, 0.95), ("temperate_forest", 610, 640, 0.75),
    ("dense_forest", 240, 470, 1.0), ("dense_forest", 80, 560, 0.7), ("dense_forest", 425, 560, 0.8),
    # planícies do centro
    ("plains", 470, 420, 1.1), ("plains", 560, 520, 1.0), ("plains", 690, 500, 0.85), ("plains", 470, 730, 0.95),
    # bosque colorido (árvores de copa colorida): destino de exploração longe do início
    ("colorful_grove", 625, 715, 0.42),
    # região seca do sudeste
    ("dry", 760, 830, 1.25), ("dry", 925, 905, 0.95), ("dry", 610, 880, 0.85),
    # litoral tropical do sudoeste
    ("tropical_forest", 150, 830, 1.15), ("tropical_forest", 330, 905, 1.0), ("tropical_forest", 60, 720, 0.75),
]

# Lagos: (id, nome, x, y, raio x, raio y)
LAKES = [
    ("lago_do_norte", "Lago do Norte", 600, 235, 16, 10),
    ("lago_azul", "Lago Azul", 318, 300, 13, 9),
    ("lago_da_clareira", "Lago da Clareira", 330, 545, 10, 7),
    ("lago_grande", "Lago Grande", 655, 565, 24, 15),
    ("lago_congelado", "Lago Congelado", 205, 120, 12, 8),
    ("oasis", "Oásis", 800, 865, 8, 6),
]
# Rios: lista de pontos (pixel). Fundo no meio (2-3 tiles), raso dos lados.
RIVERS = [
    ("rio_grande", [(600, 246), (575, 300), (548, 360), (522, 425), (538, 500), (515, 575), (493, 650), (470, 730),
                    (440, 815), (412, 900), (398, 1000), (395, 1023)]),
    ("rio_do_bosque", [(306, 307), (275, 352), (225, 392), (165, 430), (105, 452), (40, 470), (0, 476)]),
    ("rio_da_cordilheira", [(842, 470), (790, 480), (735, 500), (680, 560)]),
    ("rio_do_lago", [(632, 565), (585, 545), (538, 512)]),
]
# Vaus: trechos rasos onde dá para atravessar a pé: (id, x, y)
FORDS = [
    ("vau_norte", 575, 300), ("vau_do_meio", 530, 465), ("vau_do_sul", 492, 655), ("vau_da_costa", 438, 822),
    ("vau_do_bosque", 228, 390), ("vau_oeste", 106, 452), ("vau_da_cordilheira", 760, 489), ("vau_do_lago", 585, 545),
]

# Local do acidente (o avião). O marcador LANDMARK fica no canto de cima/esquerda da área do avião.
CRASH_ORIGIN = (239, 461)          # tile local
CRASH_SIZE = (22, 12)              # área do avião em tiles (704 x 384 px)
CRASH_SPAWN = (247, 473)           # onde o jogador nasce: na clareira, ao sul do avião, fora de qualquer colisão
CRASH_CLEARING = (250, 468, 21, 15)   # centro e raios da clareira aberta pela queda
CRASH_FURROW = [(318, 447), (292, 455), (268, 462)]   # rastro de terra revirada (o avião veio do leste)

# Cavernas: os mapas por dentro NÃO mudam (mesmo tamanho, semente e deslocamento); só a entrada na superfície.
CAVES = [
    {"id": "cave_small", "name": "Gruta do Bosque", "entrance": (322, 409), "rock": "rock_wall",
     "size": (40, 32), "offset": (800, 0), "seed": 101, "ambient": (0.62, 0.58, 0.66)},
    {"id": "cave_medium", "name": "Caverna da Montanha", "entrance": (842, 402), "rock": "rock_wall",
     "size": (64, 48), "offset": (896, 0), "seed": 202, "ambient": (0.55, 0.52, 0.62)},
    {"id": "cave_large", "name": "Cavernas Profundas", "entrance": (412, 168), "rock": "rock_wall",
     "size": (96, 72), "offset": (992, 0), "seed": 303, "ambient": (0.48, 0.46, 0.58)},
]

# Onde os slimes nascem (0.7: 4 slimes). Na floresta, longe o bastante do avião para o começo ser calmo.
ENEMY_SPAWNS = [(292, 508), (196, 438), (300, 424), (186, 520)]

# Lugares (pontos de interesse): (id, nome, tipo, (x, y))
POIS = [
    ("local_do_acidente", "Local do Acidente", "crash", (250, 468)),
    ("coracao_da_floresta", "Coração da Floresta", "forest", (425, 560)),
    ("clareira_antiga", "Clareira Antiga", "clearing", (118, 560)),
    ("mirante_da_cordilheira", "Mirante da Cordilheira", "lookout", (868, 590)),
    ("pico_gelado", "Pico Gelado", "lookout", (480, 52)),
    ("planalto_rochoso", "Planalto Rochoso", "rocks", (712, 372)),
    ("bosque_colorido", "Bosque Colorido", "forest", (625, 715)),
    ("praia_do_sul", "Praia do Sul", "beach", (300, 978)),
    ("desfiladeiro_seco", "Desfiladeiro Seco", "rocks", (905, 885)),
]
# Clareiras naturais com nome (além das espalhadas pelo ruído): (x, y, raio)
NAMED_CLEARINGS = [(118, 560, 9), (425, 560, 6), (625, 715, 5), (160, 300, 7), (380, 690, 8)]

# Regiões com nome (aparecem no painel de depuração). A primeira que contém o tile vence.
REGIONS = [
    ("local_do_acidente", "Local do Acidente", 222, 446, 282, 492),
    ("terras_geladas", "Terras Geladas", 0, 0, 1024, 150),
    ("montanhas_do_norte", "Montanhas do Norte", 300, 140, 700, 230),
    ("cordilheira_leste", "Cordilheira do Leste", 820, 150, 1024, 800),
    ("pinheiral", "Pinheiral do Norte", 0, 150, 820, 340),
    ("planalto_rochoso", "Planalto Rochoso", 640, 330, 820, 440),
    ("bosque_colorido", "Bosque Colorido", 585, 680, 665, 750),
    ("floresta_do_oeste", "Floresta do Oeste", 0, 340, 400, 700),
    ("planicies_centrais", "Planícies Centrais", 400, 340, 820, 680),
    ("costa_tropical", "Costa Tropical", 0, 700, 380, 1024),
    ("terras_secas", "Terras Secas", 560, 760, 1024, 1024),
    ("vale_do_rio", "Vale do Rio", 380, 680, 560, 1024),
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

def ellipse_field(xs, ys, cx, cy, rx, ry):
    return ((xs - cx) / float(rx)) ** 2 + ((ys - cy) / float(ry)) ** 2


def build_overworld():
    shape = (SIZE, SIZE)
    ys, xs = np.mgrid[0:SIZE, 0:SIZE]
    n_coast = fbm(shape, SEED + 1, ((5, 1.0), (10, 0.5), (20, 0.25), (40, 0.12)))
    n_warp_x = fbm(shape, SEED + 2, ((10, 1.0), (20, 0.5), (40, 0.25), (80, 0.12)))
    n_warp_y = fbm(shape, SEED + 3, ((10, 1.0), (20, 0.5), (40, 0.25), (80, 0.12)))
    n_detail = fbm(shape, SEED + 4, ((40, 1.0), (80, 0.5), (160, 0.25)))
    n_ridge = fbm(shape, SEED + 5, ((26, 1.0), (52, 0.6), (104, 0.3)))
    n_dens = fbm(shape, SEED + 6, ((20, 1.0), (40, 0.6), (80, 0.3)))
    nd = n_detail

    # continente: "quadrado arredondado" com litoral ruidoso (o mar cerca tudo; fora da imagem também é mar)
    dx = np.abs(xs - SIZE / 2) / (SIZE * 0.485)
    dy = np.abs(ys - SIZE / 2) / (SIZE * 0.485)
    d = (dx ** 5 + dy ** 5) ** 0.2
    land = d + (n_coast - 0.5) * 0.24 < 1.0

    # biomas por centros planejados, com bordas deformadas pelo ruído
    wx = xs + (n_warp_x - 0.5) * 150
    wy = ys + (n_warp_y - 0.5) * 150
    best = np.full(shape, 1e9)
    biome = np.zeros(shape, dtype=np.int32)
    for name, bx, by, weight in BIOME_CENTERS:
        dist = np.hypot(wx - bx, wy - by) / weight
        closer = dist < best
        best[closer] = dist[closer]
        biome[closer] = bid(name)
    b = biome

    # terreno por bioma ("altura" da linha de neve varia com o ruído, para não virar uma linha reta)
    ter = np.full(shape, tid("grass"), dtype=np.int32)
    snow_line = ys + (n_warp_x - 0.5) * 110 + (nd - 0.5) * 40

    def put(mask, name):
        ter[mask] = tid(name)

    put((b == bid("temperate_forest")) & (nd > 0.58), "dark_grass")
    put(b == bid("dense_forest"), "dark_grass")
    put((b == bid("dense_forest")) & (nd < 0.32), "grass")
    put(b == bid("colorful_grove"), "dark_grass")
    put((b == bid("colorful_grove")) & (nd < 0.42), "grass")
    put(b == bid("pine_forest"), "dark_grass")
    put((b == bid("pine_forest")) & (nd < 0.30), "grass")
    put((b == bid("pine_forest")) & (snow_line < 250) & (nd > 0.56), "snow")
    put(b == bid("cold"), "snow")
    put((b == bid("cold")) & (nd > 0.68), "stone_ground")
    put(b == bid("mountains"), "stone_ground")
    put((b == bid("mountains")) & (nd < 0.30) & (snow_line >= 250), "grass")
    put((b == bid("mountains")) & (nd < 0.34) & (snow_line < 250), "snow")
    put((b == bid("mountains")) & (n_ridge > 0.62), "rock_wall")
    put(b == bid("rocky_highlands"), "stone_ground")
    put((b == bid("rocky_highlands")) & (nd < 0.40), "grass")
    put((b == bid("rocky_highlands")) & (nd > 0.72), "dirt")
    put((b == bid("rocky_highlands")) & (n_ridge > 0.70), "rock_wall")
    put(b == bid("dry"), "dry_dirt")
    put((b == bid("dry")) & (nd > 0.64), "sand")
    put((b == bid("dry")) & (nd < 0.26), "dirt")
    put((b == bid("dry")) & (n_ridge > 0.66), "stone_ground")
    put((b == bid("dry")) & (n_ridge > 0.75), "rock_wall")
    put((b == bid("plains")) & (nd > 0.74), "dirt")
    put((b == bid("tropical_forest")) & (nd > 0.55), "dark_grass")

    # mar, praias e água rasa
    sea = ~land
    dist_sea = distance_to(sea, 8)
    beach_w = np.where((b == bid("tropical_forest")) | (b == bid("dry")), 6, 3)
    put(land & (dist_sea <= beach_w) & (ter != tid("rock_wall")), "sand")
    put(land & (dist_sea <= beach_w) & (b == bid("cold")), "snow")
    put(land & (dist_sea <= 2) & (ter == tid("rock_wall")), "stone_ground")
    dist_land = distance_to(land, 4)
    ter[sea] = tid("deep_water")
    ter[sea & (dist_land <= 3)] = tid("shallow_water")

    # lagos
    for lid, _, lx, ly, rx, ry in LAKES:
        lake_noise = (nd - 0.5) * 0.5
        inner = ellipse_field(xs, ys, lx, ly, rx, ry) + lake_noise < 1.0
        outer = ellipse_field(xs, ys, lx, ly, rx + 2.5, ry + 2.5) + lake_noise < 1.0
        ter[outer & land] = tid("shallow_water")
        ter[inner & land] = tid("deep_water")
        shore = dilate(outer, 1) & ~outer & land & (ter != tid("rock_wall"))
        if lid in ("lago_grande", "oasis"):
            ter[shore] = tid("sand")
        elif lid == "lago_congelado":
            ter[shore] = tid("snow")

    # rios (fundo no meio, raso dos lados); o rio grande é mais largo
    for i, (rid, pts) in enumerate(RIVERS):
        deep_r, shallow_r = (2.0, 3.8) if rid == "rio_grande" else (1.3, 3.0)
        path = polyline_points(pts, wiggle_seed=SEED + 30 + i, wiggle=7.0)
        for (px, py) in path:
            stamp_disk(ter, px, py, shallow_r, tid("shallow_water"), only=lambda v: v != tid("deep_water"))
        for (px, py) in path:
            stamp_disk(ter, px, py, deep_r, tid("deep_water"))
    for _, fx, fy in FORDS:
        stamp_disk(ter, fx, fy, 4.2, tid("shallow_water"), only=lambda v: v == tid("deep_water"))

    # cavernas: um morro de pedra atrás de cada entrada (a entrada fica no pé do morro, virada para o sul)
    for cave in CAVES:
        ex, ey = cave["entrance"]
        rock = ellipse_field(xs, ys, ex, ey - 5, 8.5, 5.5) + (nd - 0.5) * 0.6 < 1.0
        ter[rock] = tid(cave["rock"])
        for y in range(ey - 1, ey + 4):
            for x in range(ex - 3, ex + 4):
                if ter[y, x] in (tid("rock_wall"), tid("deep_water"), tid("shallow_water")):
                    ter[y, x] = tid("stone_ground") if b[y, x] in (bid("mountains"), bid("cold"), bid("rocky_highlands")) else tid("dirt")
        ter[ey - 1, ex] = tid(cave["rock"])

    # ---- local do acidente: clareira aberta pela queda, terra revirada e chão queimado sob o avião
    ccx, ccy, crx, cry = CRASH_CLEARING
    clear_r = ellipse_field(xs, ys, ccx, ccy, crx, cry) + (nd - 0.5) * 0.35
    in_clear = clear_r < 1.0
    ter[in_clear] = np.where(nd[in_clear] > 0.63, tid("dirt"), tid("grass"))
    ox, oy = CRASH_ORIGIN
    pw, ph = CRASH_SIZE
    scorch = ellipse_field(xs, ys, ox + pw / 2, oy + ph / 2 + 1, pw / 2 + 1, ph / 2 + 1) + (nd - 0.5) * 0.6 < 1.0
    ter[scorch] = np.where(nd[scorch] > 0.47, tid("dry_dirt"), tid("dirt"))
    furrow = np.zeros(shape, bool)
    for (px, py) in polyline_points(CRASH_FURROW, wiggle_seed=SEED + 70, wiggle=1.0):
        stamp_disk(ter, px, py, 2.2, tid("dirt"))
        for yy in range(int(py) - 3, int(py) + 4):
            for xx in range(int(px) - 3, int(px) + 4):
                furrow[yy, xx] = True
    sx, sy = CRASH_SPAWN
    ter[sy - 2:sy + 3, sx - 3:sx + 4] = tid("grass")

    # ---- densidade da vegetação (0 = nada nasce)
    dens = 0.30 + n_dens * 0.95
    dens[b == bid("dense_forest")] *= 1.15
    dens[b == bid("plains")] *= 0.8
    water_mask = (ter == tid("deep_water")) | (ter == tid("shallow_water"))
    dens[distance_to(water_mask, 2) <= 1] *= 0.4
    # clareiras naturais nas florestas (espalhadas) + as clareiras com nome
    rng = np.random.RandomState(SEED + 40)
    forest = (b == bid("temperate_forest")) | (b == bid("dense_forest")) | (b == bid("pine_forest")) | \
             (b == bid("tropical_forest")) | (b == bid("colorful_grove"))
    clearings = list(NAMED_CLEARINGS)
    for _ in range(220):
        x, y = int(rng.randint(20, SIZE - 20)), int(rng.randint(20, SIZE - 20))
        if forest[y, x] and math.hypot(x - ccx, y - ccy) > 45:
            clearings.append((x, y, 3 + rng.rand() * 7))
    for (x, y, r) in clearings:
        x0, x1, y0, y1 = max(0, int(x - r * 1.6)), min(SIZE, int(x + r * 1.6) + 1), max(0, int(y - r * 1.6)), min(SIZE, int(y + r * 1.6) + 1)
        rr = np.hypot(xs[y0:y1, x0:x1] - x, ys[y0:y1, x0:x1] - y) / r + (nd[y0:y1, x0:x1] - 0.5) * 0.5
        dens[y0:y1, x0:x1] *= np.clip((rr - 0.7) / 0.6, 0.0, 1.0)
    # em volta da clareira do acidente a floresta fica MAIS fechada; dentro, nada nasce
    ring = (clear_r >= 1.05) & (clear_r < 2.4)
    dens[ring] = np.minimum(1.0, dens[ring] * 1.35 + 0.1)
    dens *= np.clip((clear_r - 0.85) / 0.5, 0.0, 1.0)
    dens = np.clip(dens, 1.0 / 255.0, 1.0)   # 0 fica reservado para "nada nasce aqui"
    dens[in_clear | scorch | furrow] = 0.0
    dens[oy - 1:oy + ph + 1, ox - 1:ox + pw + 1] = 0.0
    dens[sy - 3:sy + 4, sx - 4:sx + 5] = 0.0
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


def write_map_tres(path, fields, markers, regions, images, extra_ext=()):
    lines = []
    ext = [('Script', 'res://scripts/world/data/map_definition.gd', '1_map'),
           ('Script', 'res://scripts/world/data/world_marker.gd', '2_marker'),
           ('Script', 'res://scripts/world/data/world_region.gd', '3_region')]
    for key, img_path in images.items():
        ext.append(('Image', img_path, 'img_' + key))
    ext.extend(extra_ext)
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


def marker(mid, name, kind, tile, target_map="", target_marker="", poi="", clear=2, landmark=None):
    m = {"marker_id": gd_str(mid), "display_name": gd_str(name), "kind": str(kind),
         "tile": "Vector2i(%d, %d)" % tile, "target_map_id": gd_str(target_map),
         "target_marker_id": gd_str(target_marker), "poi_type": gd_str(poi), "clear_radius_tiles": str(clear)}
    if landmark:
        m["landmark"] = 'ExtResource("%s")' % landmark
    return m


KIND_POI, KIND_ENTRANCE, KIND_EXIT, KIND_SPAWN, KIND_ENEMY, KIND_LANDMARK = 0, 1, 2, 3, 4, 5
PLANE_TRES = "res://data/world/landmarks/crashed_plane.tres"


def write_all(ter, biome, dens, caves):
    ow_dir = os.path.join(MAPS_DIR, "overworld")
    write_png(to_rgb(ter, T_IDS, TERRAIN), os.path.join(ow_dir, "terrain.png"))
    write_png(to_rgb(biome, B_IDS, BIOME), os.path.join(ow_dir, "biome.png"))
    write_png((dens * 255).astype(np.uint8), os.path.join(ow_dir, "density.png"), "L")
    markers = [marker("spawn", "Local do Acidente", KIND_SPAWN, CRASH_SPAWN, clear=0),
               marker("crashed_plane", "Avião caído", KIND_LANDMARK, CRASH_ORIGIN, poi="crash", clear=0,
                      landmark="lm_plane")]
    for cave in caves:
        markers.append(marker(cave["id"] + "_entrance", cave["name"], KIND_ENTRANCE, cave["entrance"],
                              cave["id"], "exit", "cave", 3))
    for pid, name, kind, pos in POIS:
        markers.append(marker(pid, name, KIND_POI, pos, poi=kind, clear=0))
    for lid, name, lx, ly, _, _ in LAKES:
        markers.append(marker(lid, name, KIND_POI, (lx, ly), poi="lake", clear=0))
    for fid, fx, fy in FORDS:
        markers.append(marker(fid, "Vau", KIND_POI, (fx, fy), poi="ford", clear=2))
    for i, pos in enumerate(ENEMY_SPAWNS):
        markers.append(marker("slime_%d" % (i + 1), "Slime", KIND_ENEMY, pos, clear=0))
    regions = []
    for i, (rid, name, x0, y0, x1, y1) in enumerate(REGIONS):
        rng = np.random.RandomState(i + 7)
        col = "Color(%.2f, %.2f, %.2f, 0.25)" % tuple(0.3 + rng.rand(3) * 0.6)
        regions.append({"region_id": gd_str(rid), "display_name": gd_str(name),
                        "rect": "Rect2i(%d, %d, %d, %d)" % (x0, y0, x1 - x0, y1 - y0), "debug_color": col})
    write_map_tres(os.path.join(MAPS_DIR, "overworld.tres"), {
        "map_id": gd_str("overworld"), "display_name": gd_str("Terras de Valdora"), "kind": "0",
        "origin_pixel": "Vector2i(0, 0)", "world_offset": "Vector2i(%d, %d)" % WORLD_OFFSET, "map_seed": str(SEED),
        "default_biome_id": gd_str("temperate_forest"), "default_terrain_id": gd_str("grass"),
        "outside_terrain_id": gd_str("deep_water"), "ambient_color": "Color(1, 1, 1, 1)",
        "allows_building": "true", "spawn_tile": "Vector2i(%d, %d)" % CRASH_SPAWN,
    }, markers, regions, {
        "terrain_image": "res://data/world/maps/overworld/terrain.png",
        "biome_image": "res://data/world/maps/overworld/biome.png",
        "density_image": "res://data/world/maps/overworld/density.png",
    }, extra_ext=[("Resource", PLANE_TRES, "lm_plane")])
    for cave in caves:
        cdir = os.path.join(MAPS_DIR, cave["id"])
        write_png(to_rgb(cave["terrain"], T_IDS, TERRAIN), os.path.join(cdir, "terrain.png"))
        ex, ey = cave["exit"]
        cmarkers = [marker("exit", "Saída", KIND_EXIT, (ex, ey), "overworld", cave["id"] + "_entrance", "cave", 3)]
        amb = "Color(%.2f, %.2f, %.2f, 1)" % cave["ambient"]
        write_map_tres(os.path.join(MAPS_DIR, cave["id"] + ".tres"), {
            "map_id": gd_str(cave["id"]), "display_name": gd_str(cave["name"]), "kind": "1",
            "origin_pixel": "Vector2i(0, 0)", "world_offset": "Vector2i(%d, %d)" % cave["offset"],
            "map_seed": str(cave["seed"]), "default_biome_id": gd_str("cave"),
            "default_terrain_id": gd_str("cave_wall"), "outside_terrain_id": gd_str("cave_wall"),
            "ambient_color": amb, "allows_building": "false",
            "spawn_tile": "Vector2i(%d, %d)" % (ex, ey - 1),
        }, cmarkers, [], {"terrain_image": "res://data/world/maps/%s/terrain.png" % cave["id"]})


def preview(ter, biome, caves, path, scale=1):
    ow = to_rgb(ter, T_IDS, TERRAIN).astype(float)
    bi = to_rgb(biome, B_IDS, BIOME).astype(float)
    mix = (ow * 0.8 + bi * 0.2).astype(np.uint8)
    ox, oy = CRASH_ORIGIN
    pw, ph = CRASH_SIZE
    mix[oy:oy + ph, ox:ox + pw] = (255, 60, 40)
    sx, sy = CRASH_SPAWN
    mix[sy - 1:sy + 2, sx - 1:sx + 2] = (255, 255, 0)
    for cave in caves:
        ex, ey = cave["entrance"]
        mix[ey - 2:ey + 3, ex - 2:ex + 3] = (255, 0, 255)
    for (x, y) in ENEMY_SPAWNS:
        mix[y - 1:y + 2, x - 1:x + 2] = (255, 128, 0)
    img = Image.fromarray(mix)
    if scale != 1:
        img = img.resize((SIZE * scale, SIZE * scale), Image.NEAREST)
    x = img.width + 10
    canvas = Image.new("RGB", (x + 200, max(img.height, 420)), (40, 40, 40))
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
    ap.add_argument("--force-090", action="store_true", help="sobrescreve mesmo com o mapa expandido (0.10.0)")
    args = ap.parse_args()
    if not args.only_preview:
        # 0.10.0: a superfície foi EXPANDIDA para o oeste (tools/world_authoring/expand_world_010.py). Gerar de novo
        # aqui apagaria a expansão (as imagens voltariam a 1024 x 1024 e origin_pixel a (0, 0)).
        cur = Image.open(os.path.join(MAPS_DIR, "overworld", "terrain.png"))
        if cur.width != SIZE and not args.force_090:
            raise SystemExit("o mapa foi expandido na 0.10.0 (%dx%d): este gerador escreveria o mapa da 0.9.0 por cima. "
                             "Use --only-preview, ou --force-090 e depois rode expand_world_010.py." % cur.size)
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
    print("superfície %dx%d tiles (tile global = pixel + %s)" % (SIZE, SIZE, WORLD_OFFSET))
    print("tiles por terreno:", counts)
    print("tiles por bioma:", {name: int((biome == i).sum()) for i, name in enumerate(B_IDS)})
    for c in caves:
        print("caverna %s %s, saída em %s" % (c["id"], c["size"], c["exit"]))


if __name__ == "__main__":
    main()
