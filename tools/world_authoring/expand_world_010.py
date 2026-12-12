#!/usr/bin/env python3
"""0.10.0: expande a superfície (overworld) 256 tiles para o OESTE, sem refazer o mapa.

O mapa da 0.9.0 continua exatamente como era: as imagens passam de 1024 x 1024 para 1280 x 1024 e os pixels antigos
são copiados, sem nenhuma mudança, para x = 256..1279 (o teste A confere pixel a pixel pelo hash gravado em
data/world/maps/overworld/expansion_010.json). origin_pixel passa de (0, 0) para (256, 0): todo tile antigo continua
com a MESMA coordenada local e global (marcadores, regiões, IDs de objetos, saves). A faixa nova tem x local de -256
a -1 (o x global é igual: world_offset = (0, 128)).

O que tem na faixa nova (planejado, não aleatório; o ruído só deixa as bordas naturais; mesma saída a cada execução):
  - um ISTMO que continua a única terra que encosta na borda oeste antiga (y 215-297: neve e grama escura do
    Pinheiral) e leva a uma terra nova de ~230 x 640 tiles;
  - o BOSQUE DAS CEREJEIRAS (bioma pink_blossom_grove, terreno pink_grass), ~200 x 420 tiles, cercado por floresta
    temperada; ao norte, pinheiral com neve (continuação do Pinheiral do Norte); ao sul, um trecho tropical (mesma
    latitude da Costa Tropical);
  - ESTRADAS de terra rosa (pink_dirt_path, 2-3 tiles): estrada principal norte-sul, estrada leste-oeste com
    cruzamento, laço a leste, dois ramais que terminam em clareiras; todas saem do bosque (entradas);
  - o RIO DOURADO (golden_deep_water no meio, golden_shallow_water nas margens): nasce numa lagoa no norte do bosque,
    faz curvas, muda de largura e desemboca no mar ao sul. Atravessa a pé só nos VAUS (água rasa), que ficam onde as
    estradas cruzam o rio.
Regras de vizinhança garantidas (e conferidas no fim; o teste D confere de novo no jogo):
  - a água dourada só encosta em água azul rasa (na foz); nunca em água azul funda;
  - a água dourada funda nunca encosta em água azul nem na estrada;
  - a estrada rosa só encosta em água dourada rasa (vaus); nunca em água azul.

Uso: python3 tools/world_authoring/expand_world_010.py [--preview caminho.png]
Pode rodar de novo: ele lê a área antiga das imagens atuais (1024 ou já 1280 de largura), confere que ela não mudou
(hash) e escreve tudo outra vez, igual.
"""
import argparse
import hashlib
import json
import math
import os
import re
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import generate_world as gw  # noqa: E402  (ruído, distâncias e carimbos do gerador da 0.9.0)

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
MAP_DIR = os.path.join(ROOT, "data", "world", "maps", "overworld")
MAP_TRES = os.path.join(ROOT, "data", "world", "maps", "overworld.tres")
MANIFEST = os.path.join(MAP_DIR, "expansion_010.json")

OLD_W, H = 1024, 1024
ADD = 256                       # colunas novas a oeste
W = OLD_W + ADD
SEED = 9090                     # semente do mapa (a mesma); os ruídos novos usam SEED + 1000 + n

TERRAIN = dict(gw.TERRAIN)
TERRAIN.update({
    "pink_grass": (239, 113, 181),
    "pink_dirt_path": (150, 92, 62),
    "golden_deep_water": (184, 134, 11),
    "golden_shallow_water": (232, 190, 60),
})
BIOME = dict(gw.BIOME)
BIOME["pink_blossom_grove"] = (255, 160, 205)
T_IDS = list(TERRAIN)
B_IDS = list(BIOME)


def tid(n):
    return T_IDS.index(n)


def bid(n):
    return B_IDS.index(n)


# ------------------------------------------------------------------ PLANO da faixa nova (tiles LOCAIS: x de -256 a -1)
# terra nova: "retângulo arredondado" com litoral ruidoso
LAND_CENTER = (-128, 470)
LAND_RADII = (104, 320)
# istmo: na borda antiga (x = -1) a terra é exatamente a das linhas 215-297; ele se alarga até x = -56
BRIDGE_ROWS = (215, 297)
BRIDGE_LEN = 56
# Bosque das Cerejeiras: retângulo arredondado (as bordas são deformadas pelo ruído)
GROVE_CENTER = (-127, 522)
GROVE_RADII = (98, 212)
# lagoa onde o rio nasce: (x, y, raio x, raio y)
SPRING = (-161, 334, 8, 6)
# Rio Dourado: pontos de controle (nascente -> foz); a largura cresce da nascente para a foz
RIVER = [(-161, 338), (-178, 400), (-144, 468), (-184, 545), (-148, 622), (-174, 690), (-152, 752), (-158, 830)]
# estradas rosa: (id, raio do carimbo, pontos). Raio 1,15 ~ 2 tiles de largura; 1,6 ~ 3 tiles
ROADS = [
    ("estrada_principal", 1.6, [(-46, 296), (-66, 345), (-78, 410), (-84, 470), (-74, 555), (-88, 640), (-80, 700),
                                (-84, 752)]),
    ("estrada_leste_oeste", 1.4, [(-222, 474), (-196, 474), (-144, 470), (-116, 466), (-84, 470), (-51, 482),
                                  (-22, 489)]),
    ("laco_leste", 1.15, [(-80, 410), (-46, 420), (-36, 450), (-51, 482)]),
    ("ramal_da_clareira", 1.15, [(-76, 600), (-116, 606), (-150, 618), (-186, 628), (-204, 634)]),
    ("ramal_da_nascente", 1.15, [(-196, 474), (-204, 430), (-196, 392), (-172, 368), (-160, 360)]),
    ("ramal_do_sul", 1.15, [(-80, 700), (-120, 708), (-168, 716), (-208, 712)]),
]
# clareiras de terra rosa: (x, y, raio) - a praça do cruzamento e o fim dos ramais
PLAZAS = [(-84, 470, 3.2), (-206, 634, 4.0), (-158, 358, 3.0), (-210, 712, 3.0)]
# nome do vau de cada estrada (onde ela cruza o rio; uma segunda travessia da mesma estrada ganha "_2")
FORD_NAMES = {"ramal_da_nascente": "vau_dourado_da_nascente", "estrada_leste_oeste": "vau_dourado_do_meio",
              "ramal_da_clareira": "vau_dourado_da_clareira", "ramal_do_sul": "vau_dourado_do_sul",
              "estrada_principal": "vau_dourado_da_estrada", "laco_leste": "vau_dourado_do_laco"}
# regiões com nome (na ordem: a primeira que contém o tile vence; as antigas vêm antes e não encostam)
REGIONS = [
    ("bosque_das_cerejeiras", "Bosque das Cerejeiras", -227, 310, -27, 734),
    ("terras_do_oeste", "Terras do Oeste", -256, 0, 0, 1024),
]
POIS = [
    ("nascente_dourada", "Nascente Dourada", "lake", (-161, 334)),
    ("bosque_das_cerejeiras", "Bosque das Cerejeiras", "forest", (-127, 522)),
    ("istmo_do_oeste", "Istmo do Oeste", "lookout", (-20, 256)),
]


def px(x):
    """x local -> coluna da imagem nova."""
    return x + ADD


# ------------------------------------------------------------------ leitura do mapa antigo

def load_old():
    imgs = {}
    for name, mode in (("terrain", "RGB"), ("biome", "RGB"), ("density", "L")):
        a = np.array(Image.open(os.path.join(MAP_DIR, name + ".png")).convert(mode))
        if a.shape[1] == W:
            a = a[:, ADD:]
        if a.shape[:2] != (H, OLD_W):
            raise SystemExit("%s.png com tamanho inesperado %s" % (name, a.shape))
        imgs[name] = np.ascontiguousarray(a)
    return imgs


def old_hashes(imgs):
    return {k: hashlib.sha256(v.tobytes()).hexdigest() for k, v in imgs.items()}


def decode(rgb, palette, ids):
    out = np.full(rgb.shape[:2], -1, np.int32)
    for i, name in enumerate(ids):
        out[np.all(rgb == np.array(palette[name], np.uint8), axis=-1)] = i
    if (out < 0).any():
        bad = rgb[out < 0][0]
        raise SystemExit("cor fora da paleta no mapa antigo: %s" % (tuple(bad),))
    return out


# ------------------------------------------------------------------ construção

def build(old):
    o_ter = decode(old["terrain"], TERRAIN, T_IDS)
    o_bio = decode(old["biome"], BIOME, B_IDS)
    ter = np.full((H, W), tid("deep_water"), np.int32)
    bio = np.zeros((H, W), np.int32)
    dens = np.zeros((H, W), np.float64)
    ter[:, ADD:] = o_ter
    bio[:, ADD:] = o_bio
    dens[:, ADD:] = old["density"] / 255.0

    # ruídos (calculados num quadrado para não esticar; usa-se a faixa da esquerda)
    sq = (H, H)
    n_coast = gw.fbm(sq, SEED + 1001, ((5, 1.0), (10, 0.5), (20, 0.25), (40, 0.12)))[:, :ADD]
    n_warp = gw.fbm(sq, SEED + 1002, ((10, 1.0), (20, 0.5), (40, 0.25), (80, 0.12)))[:, :ADD]
    n_warp2 = gw.fbm(sq, SEED + 1003, ((10, 1.0), (20, 0.5), (40, 0.25), (80, 0.12)))[:, :ADD]
    nd = gw.fbm(sq, SEED + 1004, ((40, 1.0), (80, 0.5), (160, 0.25)))[:, :ADD]
    n_dens = gw.fbm(sq, SEED + 1006, ((20, 1.0), (40, 0.6), (80, 0.3)))[:, :ADD]
    n_width = gw.fbm(sq, SEED + 1007, ((8, 1.0), (16, 0.5)))[:, :ADD]
    n_lobe_x = gw.fbm(sq, SEED + 1008, ((5, 1.0), (10, 0.5), (20, 0.25)))[:, :ADD]
    n_lobe_y = gw.fbm(sq, SEED + 1009, ((5, 1.0), (10, 0.5), (20, 0.25)))[:, :ADD]
    ys, xs = np.mgrid[0:H, 0:ADD]
    lx = xs - ADD                                  # x local (-256..-1)

    # ---- terra nova
    cx, cy = LAND_CENTER
    rx, ry = LAND_RADII
    # litoral: forma deformada por dois ruídos (cabos e enseadas grandes) + o ruído de costa da 0.9.0
    cxw = lx + (n_lobe_x - 0.5) * 56 + (n_warp - 0.5) * 18
    cyw = ys + (n_lobe_y - 0.5) * 90
    d = ((np.abs(cxw - cx) / rx) ** 2.6 + (np.abs(cyw - cy) / ry) ** 2.6) ** (1 / 2.6)
    d = d + (n_coast - 0.5) * 0.30
    d = d + np.clip((lx + 12) / 8.0, 0, None) ** 2           # nunca chega perto da borda antiga (fora do istmo)
    d = d + np.clip((-244 - lx) / 10.0, 0, None) ** 2        # nem da borda oeste da imagem
    land_main = d < 1.0
    # istmo: em x = -1 a terra é exatamente a das linhas da borda antiga; alarga-se para oeste
    # (curva suave: o litoral sai da borda antiga quase reto e só depois abre, então as baías dos dois lados do istmo
    # ficam arredondadas, sem ponta)
    t = np.clip((-1 - lx) / float(BRIDGE_LEN), 0.0, 1.0)
    ts = t * t * (3 - 2 * t)
    top = BRIDGE_ROWS[0] - ts * 30 + (n_warp - 0.5) * 16 * ts
    bottom = BRIDGE_ROWS[1] + ts * 26 + (n_warp2 - 0.5) * 16 * ts
    bridge = (lx >= -BRIDGE_LEN - 8) & (ys >= np.round(top)) & (ys <= np.round(bottom))
    land_new = land_main | bridge

    land = np.zeros((H, W), bool)
    land[:, :ADD] = land_new
    water_old = (o_ter == tid("deep_water")) | (o_ter == tid("shallow_water"))
    land[:, ADD:] = ~water_old
    # o "fora da imagem" é mar: as distâncias são calculadas com uma moldura de mar
    pad = 8
    land_p = np.pad(land, pad, constant_values=False)
    sea_p = ~land_p
    dist_sea = gw.distance_to(sea_p, 8)[pad:-pad, pad:-pad][:, :ADD]
    dist_land = gw.distance_to(land_p, 4)[pad:-pad, pad:-pad][:, :ADD]

    # ---- biomas da faixa nova
    b = np.zeros((H, ADD), np.int32)
    b[:] = o_bio[:, :1]                               # mar: o bioma da coluna antiga na mesma linha
    gcx, gcy = GROVE_CENTER
    grx, gry = GROVE_RADII
    # borda do bosque: duas deformações (lobos grandes + recortes menores), para não ficar um retângulo
    wx = lx + (n_lobe_x - 0.5) * 70 + (n_warp - 0.5) * 22 + (nd - 0.5) * 14
    wy = ys + (n_lobe_y - 0.5) * 70 + (n_warp2 - 0.5) * 22 + (nd - 0.5) * 14
    gd = ((np.abs(wx - gcx) / grx) ** 3 + (np.abs(wy - gcy) / gry) ** 3) ** (1.0 / 3.0)
    grove = land_new & (gd < 1.0)
    snow_line = ys + (n_warp - 0.5) * 60 + (nd - 0.5) * 30
    # limites entre os biomas de fora do bosque: ondulados (ruído de lobos + recortes), nunca uma linha reta
    by = ys + (n_lobe_x - 0.5) * 60 + (nd - 0.5) * 24
    north = land_new & ~grove & (by < 302)
    b[land_new] = bid("temperate_forest")
    b[north] = bid("pine_forest")
    b[land_new & ~grove & (by < 178)] = bid("cold")
    b[land_new & ~grove & (by > 752)] = bid("tropical_forest")
    b[grove] = bid("pink_blossom_grove")

    # ---- terreno da faixa nova
    tn = np.full((H, ADD), tid("deep_water"), np.int32)

    def put(mask, name):
        tn[mask & land_new] = tid(name)

    put(b == bid("temperate_forest"), "grass")
    put((b == bid("temperate_forest")) & (nd > 0.58), "dark_grass")
    put(b == bid("pine_forest"), "dark_grass")
    put((b == bid("pine_forest")) & (nd < 0.30), "grass")
    # neve em manchas, como no Pinheiral antigo; perto da borda antiga ela fecha (lá as linhas 218-271 são neve)
    seam = np.clip((lx + 40) / 40.0, 0.0, 1.0)
    put((b == bid("pine_forest")) & (snow_line < 268) & (nd > 0.52 - seam * 0.7), "snow")
    put(b == bid("cold"), "snow")
    put((b == bid("cold")) & (nd > 0.68), "stone_ground")
    put(b == bid("tropical_forest"), "grass")
    put((b == bid("tropical_forest")) & (nd > 0.55), "dark_grass")
    put(grove, "pink_grass")
    # praias (frio: neve) e mar
    beach_w = np.where(b == bid("tropical_forest"), 5, 3)
    beach = land_new & (dist_sea <= beach_w)
    tn[beach] = tid("sand")
    tn[beach & (b == bid("cold"))] = tid("snow")
    tn[~land_new] = tid("deep_water")
    tn[~land_new & (dist_land <= 3)] = tid("shallow_water")

    blue = (tn == tid("deep_water")) | (tn == tid("shallow_water"))

    # ---- estradas (só em terra)
    road = np.zeros((H, ADD), bool)
    road_paths = {}
    for rid, r, pts in ROADS:
        path = gw.polyline_points([(px(x), y) for x, y in pts], wiggle_seed=SEED + 1100 + len(road_paths), wiggle=2.5)
        road_paths[rid] = path
        for (qx, qy) in path:
            _disk(road, qx, qy, r)
    for (x, y, r) in PLAZAS:
        _disk(road, px(x), y, r)
    road &= land_new & ~_grow(blue, 1)            # nunca encosta na água azul
    tn[road] = tid("pink_dirt_path")

    # ---- Rio Dourado: lagoa da nascente + rio de largura variável (não entra no mar azul)
    river_deep = np.zeros((H, ADD), bool)
    river_all = np.zeros((H, ADD), bool)
    sx, sy, srx, sry = SPRING
    pond_n = (nd - 0.5) * 0.4
    river_all |= gw.ellipse_field(xs, ys, px(sx), sy, srx + 2.2, sry + 2.2) + pond_n < 1.0
    river_deep |= gw.ellipse_field(xs, ys, px(sx), sy, srx, sry) + pond_n < 1.0
    rpath = gw.polyline_points([(px(x), y) for x, y in RIVER], wiggle_seed=SEED + 1200, wiggle=7.0)
    n = len(rpath)
    for i, (qx, qy) in enumerate(rpath):
        f = i / float(n - 1)
        yi, xi = int(min(H - 1, max(0, qy))), int(min(ADD - 1, max(0, qx)))
        wobble = (n_width[yi, xi] - 0.5) * 1.6
        deep_r = max(0.0, 0.7 + 1.5 * f + wobble)        # estreito na nascente, largo perto da foz
        shallow_r = deep_r + 1.7 + 0.3 * math.sin(f * 21.0)
        _disk(river_all, qx, qy, shallow_r)
        if deep_r > 0.45:
            _disk(river_deep, qx, qy, deep_r)
    river_all &= ~blue
    river_deep &= river_all
    # vaus: onde uma estrada cruza o rio, o rio fica raso (raio 4,2, como os vaus da 0.9.0)
    fords = []
    for rid, _r, _pts in ROADS:
        on = [river_all[int(qy), int(qx)] if 0 <= int(qx) < ADD and 0 <= int(qy) < H else False
              for (qx, qy) in road_paths[rid]]
        i = 0
        path = road_paths[rid]
        while i < len(on):
            if on[i]:
                j = i
                while j < len(on) and on[j]:
                    j += 1
                seg = path[i:j]
                fx = sum(p[0] for p in seg) / len(seg)
                fy = sum(p[1] for p in seg) / len(seg)
                # a mesma travessia pode sair e voltar ao rio (curvas): junta as que ficam a menos de 10 tiles
                near = [k for k, f in enumerate(fords) if f[2] == rid and math.hypot(f[0] - fx, f[1] - fy) < 10]
                if near:
                    k = near[0]
                    fords[k] = ((fords[k][0] + fx) / 2, (fords[k][1] + fy) / 2, rid)
                else:
                    fords.append((fx, fy, rid))
                i = j
            else:
                i += 1
    ford_mask = np.zeros((H, ADD), bool)
    for fx, fy, _rid in fords:
        _disk(ford_mask, fx, fy, 4.2)
    river_deep &= ~ford_mask
    # a água funda fica longe da estrada (2 tiles) e da água azul (2 tiles): ali o rio é raso
    river_deep &= ~_grow(road & ~river_all, 2)
    river_deep &= ~_grow(blue, 2)
    tn[river_all] = tid("golden_shallow_water")
    tn[river_deep] = tid("golden_deep_water")

    # ---- densidade da vegetação (0 = nada nasce)
    dn = 0.30 + n_dens * 0.95
    dn[grove] = (0.45 + n_dens * 0.75)[grove]
    water_new = blue | river_all
    dn[gw.distance_to(water_new, 2) <= 1] *= 0.4
    rng = np.random.RandomState(SEED + 1300)
    forest = land_new & ((b == bid("temperate_forest")) | (b == bid("pine_forest")) | (b == bid("tropical_forest")) |
                         (b == bid("pink_blossom_grove")))
    clearings = []
    for _ in range(60):
        x, y = int(rng.randint(8, ADD - 8)), int(rng.randint(140, 800))
        if forest[y, x]:
            clearings.append((x, y, 3 + rng.rand() * 6))
    for (x, y, r) in clearings:
        x0, x1, y0, y1 = max(0, int(x - r * 1.6)), min(ADD, int(x + r * 1.6) + 1), max(0, int(y - r * 1.6)), \
            min(H, int(y + r * 1.6) + 1)
        rr = np.hypot(xs[y0:y1, x0:x1] - x, ys[y0:y1, x0:x1] - y) / r + (nd[y0:y1, x0:x1] - 0.5) * 0.5
        dn[y0:y1, x0:x1] *= np.clip((rr - 0.7) / 0.6, 0.0, 1.0)
    dn = np.clip(dn, 1.0 / 255.0, 1.0)
    dn[~land_new] = 0.30 + 0.0                       # mar: como no mapa antigo, o valor não importa (nada nasce)
    dn[road | river_all] = 0.0

    ter[:, :ADD] = tn
    bio[:, :ADD] = b
    dens[:, :ADD] = dn
    info = {"fords": fords, "grove": grove, "land_new": land_new, "road": road, "river_all": river_all,
            "river_deep": river_deep, "clearings": clearings}
    return ter, bio, dens, info


def _disk(mask, cx, cy, r):
    h, w = mask.shape
    x0, x1 = max(0, int(cx - r - 1)), min(w, int(cx + r + 2))
    y0, y1 = max(0, int(cy - r - 1)), min(h, int(cy + r + 2))
    if x0 >= x1 or y0 >= y1:
        return
    yy, xx = np.mgrid[y0:y1, x0:x1]
    mask[y0:y1, x0:x1] |= (xx + 0.5 - cx) ** 2 + (yy + 0.5 - cy) ** 2 <= r * r


def _grow(mask, steps):
    """Dilatação de 8 vizinhos (distância de Chebyshev)."""
    out = mask.copy()
    for _ in range(steps):
        g = out.copy()
        g[1:, :] |= out[:-1, :]
        g[:-1, :] |= out[1:, :]
        g[:, 1:] |= out[:, :-1]
        g[:, :-1] |= out[:, 1:]
        g[1:, 1:] |= out[:-1, :-1]
        g[1:, :-1] |= out[:-1, 1:]
        g[:-1, 1:] |= out[1:, :-1]
        g[:-1, :-1] |= out[1:, 1:]
        out = g
    return out


# ------------------------------------------------------------------ conferência

def neighbours_of(mask):
    """Tiles (8 vizinhos) encostados em `mask`, fora dela."""
    return _grow(mask, 1) & ~mask


def check(ter, old):
    problems = []
    gs, gd_ = ter == tid("golden_shallow_water"), ter == tid("golden_deep_water")
    golden = gs | gd_
    bs, bd = ter == tid("shallow_water"), ter == tid("deep_water")
    road = ter == tid("pink_dirt_path")
    if (neighbours_of(golden) & bd).any():
        problems.append("água dourada encosta em água azul funda")
    if (neighbours_of(gd_) & (bs | bd)).any():
        problems.append("água dourada funda encosta em água azul")
    if (neighbours_of(gd_) & road).any():
        problems.append("água dourada funda encosta na estrada")
    if (neighbours_of(road) & (bs | bd)).any():
        problems.append("estrada rosa encosta em água azul")
    mouth = neighbours_of(golden) & bs
    if not mouth.any():
        problems.append("o rio dourado não chega ao mar (sem foz)")
    # área antiga intacta (pixel a pixel)
    if not np.array_equal(to_rgb(ter[:, ADD:], TERRAIN, T_IDS), old["terrain"]):
        problems.append("a área antiga mudou")
    return problems


def to_rgb(arr, palette, ids):
    pal = np.array([palette[n] for n in ids], np.uint8)
    return pal[arr]


# ------------------------------------------------------------------ escrita

def write_images(ter, bio, dens):
    Image.fromarray(to_rgb(ter, TERRAIN, T_IDS)).save(os.path.join(MAP_DIR, "terrain.png"), optimize=True)
    Image.fromarray(to_rgb(bio, BIOME, B_IDS)).save(os.path.join(MAP_DIR, "biome.png"), optimize=True)
    Image.fromarray(np.round(dens * 255).astype(np.uint8), "L").save(os.path.join(MAP_DIR, "density.png"),
                                                                    optimize=True)


def gd_str(s):
    return '"%s"' % s.replace("\\", "\\\\").replace('"', '\\"')


def _marker_lines(sid, mid, name, kind, tile, poi, clear):
    return ['[sub_resource type="Resource" id="%s"]' % sid, 'script = ExtResource("2_marker")',
            "marker_id = %s" % gd_str(mid), "display_name = %s" % gd_str(name), "kind = %d" % kind,
            "tile = Vector2i(%d, %d)" % tile, 'target_map_id = ""', 'target_marker_id = ""',
            "poi_type = %s" % gd_str(poi), "clear_radius_tiles = %d" % clear, ""]


def write_tres(fords):
    """overworld.tres: origin_pixel (256, 0) e os marcadores/regiões NOVOS acrescentados no fim (ids m10_*/r10_*).
    Nada do que já existia é tocado (os sub-recursos antigos ficam como estão, na mesma ordem)."""
    text = open(MAP_TRES, encoding="utf-8").read()
    # tira o que uma execução anterior desta ferramenta acrescentou (pode rodar de novo)
    # (o último bloco vem colado no [resource], sem linha em branco depois: a linha em branco é opcional)
    text = re.sub(r'\[sub_resource type="Resource" id="[mr]10_[^"]*"\]\n(?:[^\[\n].*\n)*\n?', "", text)
    text = re.sub(r', SubResource\("[mr]10_[^"]*"\)', "", text)
    text = text.replace("origin_pixel = Vector2i(0, 0)", "origin_pixel = Vector2i(%d, 0)" % ADD)
    new_sub, m_ids, r_ids = [], [], []
    marks = []
    for pid, name, poi, (x, y) in POIS:
        marks.append((pid, name, 0, (x, y), poi, 0))
    used = {}
    for fx, fy, rid in sorted(fords, key=lambda f: f[1]):
        used[rid] = used.get(rid, 0) + 1
        mid = FORD_NAMES[rid] + ("" if used[rid] == 1 else "_%d" % used[rid])
        marks.append((mid, "Vau do Rio Dourado", 0, (int(round(fx)) - ADD, int(round(fy))), "ford", 2))
    for k, m in enumerate(marks):
        sid = "m10_%d" % k
        m_ids.append(sid)
        new_sub += _marker_lines(sid, *m)
    for k, (rid, name, x0, y0, x1, y1) in enumerate(REGIONS):
        sid = "r10_%d" % k
        r_ids.append(sid)
        rng = np.random.RandomState(k + 70)
        col = "Color(%.2f, %.2f, %.2f, 0.25)" % tuple(0.3 + rng.rand(3) * 0.6)
        new_sub += ['[sub_resource type="Resource" id="%s"]' % sid, 'script = ExtResource("3_region")',
                    "region_id = %s" % gd_str(rid), "display_name = %s" % gd_str(name),
                    "rect = Rect2i(%d, %d, %d, %d)" % (x0, y0, x1 - x0, y1 - y0), "debug_color = %s" % col, ""]
    text = text.replace("[resource]\n", "\n".join(new_sub) + "\n[resource]\n", 1)
    text = re.sub(r"^(markers = Array\[Resource\]\(\[.*)\]\)$",
                  lambda mm: mm.group(1) + "".join(', SubResource("%s")' % s for s in m_ids) + "])", text, flags=re.M)
    text = re.sub(r"^(regions = Array\[Resource\]\(\[.*)\]\)$",
                  lambda mm: mm.group(1) + "".join(', SubResource("%s")' % s for s in r_ids) + "])", text, flags=re.M)
    n = text.count("[ext_resource ") + text.count("[sub_resource ") + 1
    text = re.sub(r"load_steps=\d+", "load_steps=%d" % n, text, count=1)
    with open(MAP_TRES, "w", encoding="utf-8") as f:
        f.write(text)
    return marks


def preview(ter, bio, info, path, scale=1):
    rgb = to_rgb(ter, TERRAIN, T_IDS).astype(float)
    brgb = to_rgb(bio, BIOME, B_IDS).astype(float)
    mix = (rgb * 0.85 + brgb * 0.15).astype(np.uint8)
    mix[:, ADD - 1] = (mix[:, ADD - 1] * 0.6).astype(np.uint8)      # linha da borda antiga (só na prévia)
    for fx, fy, _ in info["fords"]:
        y, x = int(fy), int(fx)
        mix[y - 2:y + 3, x - 2:x + 3] = (255, 0, 255)
    img = Image.fromarray(mix[:, :ADD + 200])
    if scale != 1:
        img = img.resize((img.width * scale, img.height * scale), Image.NEAREST)
    img.save(path)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--preview", default="")
    args = ap.parse_args()
    old = load_old()
    hashes = old_hashes(old)
    if os.path.exists(MANIFEST):
        saved = json.load(open(MANIFEST, encoding="utf-8"))["old_area_sha256"]
        if saved != hashes:
            raise SystemExit("a área antiga das imagens mudou desde a expansão (hash diferente): nada foi escrito")
    ter, bio, dens, info = build(old)
    problems = check(ter, old)
    if problems:
        raise SystemExit("expansão com problema(s): " + "; ".join(problems))
    if args.preview:
        preview(ter, bio, info, args.preview, 2)
        print("prévia:", args.preview)
    write_images(ter, bio, dens)
    marks = write_tres(info["fords"])
    tn = ter[:, :ADD]
    counts = {n: int((tn == i).sum()) for i, n in enumerate(T_IDS) if (tn == i).any()}
    bl = bio[:, :ADD][info["land_new"]]
    bcounts = {n: int((bl == i).sum()) for i, n in enumerate(B_IDS) if (bl == i).any()}
    gy, gx = np.nonzero(info["grove"])
    grove_box = [int(gx.min()) - ADD, int(gy.min()), int(gx.max() - gx.min() + 1), int(gy.max() - gy.min() + 1)]
    man = {
        "version": "0.10.0",
        "added_columns_west": ADD,
        "image_size": [W, H],
        "origin_pixel": [ADD, 0],
        "old_area_pixel_rect": [ADD, 0, OLD_W, H],
        "old_area_sha256": hashes,
        "old_area_changed_tiles": [],
        "new_strip_local_rect": [-ADD, 0, ADD, H],
        "grove_bbox_local": grove_box,
        "grove_tiles": int(info["grove"].sum()),
        "new_land_tiles": int(info["land_new"].sum()),
        "terrain_tiles_new_strip": counts,
        "biome_tiles_new_land": bcounts,
        "fords_local": [[int(round(fx)) - ADD, int(round(fy)), rid] for fx, fy, rid in sorted(info["fords"],
                                                                                            key=lambda f: f[1])],
        "markers_added": [m[0] for m in marks],
        "regions_added": [r[0] for r in REGIONS],
    }
    with open(MANIFEST, "w", encoding="utf-8") as f:
        json.dump(man, f, ensure_ascii=False, indent=1)
    print("imagens %dx%d; área antiga idêntica (hash); bosque %s (%d tiles); %d vaus" %
          (W, H, grove_box, man["grove_tiles"], len(info["fords"])))
    print("terrenos na faixa nova:", counts)
    print("biomas na terra nova:", bcounts)
    for f in man["fords_local"]:
        print("  vau", f)


if __name__ == "__main__":
    main()
