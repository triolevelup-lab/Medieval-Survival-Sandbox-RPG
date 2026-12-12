#!/usr/bin/env python3
"""Gera as imagens PROVISÓRIAS (placeholders) da atualização 0.8.0.

IMPORTANTE: nada aqui é arte definitiva. Tudo é derivado da arte que já existe no projeto
(assets/tilesets/medieval_tileset.png e assets/resources/*.png) por recoloração ou recorte com máscara,
só para que o mundo novo possa ser testado enquanto os sprites definitivos não chegam.
Todas as imagens vão para assets/world/placeholder/ e os .tres que as usam têm placeholder = true.
A lista do que precisa ser trocado está em docs/080_ASSETS_PENDENTES.md.

Formato dos atlas de terreno (o mesmo que a arte definitiva deve seguir, ou o .tres aponta outro lugar):
  - células de 32x32 px, 16 colunas (512 px de largura);
  - linha 0: bordas "CORNER16" (grade dupla). Coluna = máscara dos cantos ocupados pelo terreno:
        NO=1, NE=2, SO=4, SE=8  (coluna 15 = tile cheio; coluna 0 fica vazia);
  - linha 1: variações do tile cheio (colunas 0..n-1) - só nos terrenos sem arte cheia original;
  - terrenos animados (água): cada quadro ocupa 2 linhas; o quadro f começa na linha 2*f.

Uso:  python3 tools/world_authoring/generate_placeholders.py
Determinístico: rodar de novo gera exatamente as mesmas imagens.
"""
import colorsys
import os

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
TILESET = os.path.join(ROOT, "assets", "tilesets", "medieval_tileset.png")
RES = os.path.join(ROOT, "assets", "resources")
OUT = os.path.join(ROOT, "assets", "world", "placeholder")
T = 32


def load(path):
    return np.array(Image.open(path).convert("RGBA"))


def save(arr, *parts):
    path = os.path.join(OUT, *parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    Image.fromarray(arr.astype(np.uint8), "RGBA").save(path, optimize=True)
    return path


def tile(ts, cx, cy):
    return ts[cy * T:(cy + 1) * T, cx * T:(cx + 1) * T].copy()


# ------------------------------------------------------------------ cores

def recolor(img, fn, only=None):
    """Aplica fn(h, s, v) -> (h, s, v) a cada cor (paleta preservada: cada cor única vira outra cor única).
    only(h, s, v) -> bool limita quais cores mudam."""
    out = img.copy()
    rgb = out[:, :, :3].reshape(-1, 3)
    alpha = out[:, :, 3].reshape(-1)
    cache = {}
    for i in range(rgb.shape[0]):
        if alpha[i] == 0:
            continue
        key = tuple(int(c) for c in rgb[i])
        if key not in cache:
            h, s, v = colorsys.rgb_to_hsv(key[0] / 255.0, key[1] / 255.0, key[2] / 255.0)
            if only is None or only(h, s, v):
                h2, s2, v2 = fn(h, s, v)
                r, g, b = colorsys.hsv_to_rgb(h2 % 1.0, min(max(s2, 0.0), 1.0), min(max(v2, 0.0), 1.0))
                cache[key] = (round(r * 255), round(g * 255), round(b * 255))
            else:
                cache[key] = key
        rgb[i] = cache[key]
    out[:, :, :3] = rgb.reshape(out.shape[0], out.shape[1], 3)
    return out


def is_green(h, s, v):
    return 0.17 <= h <= 0.50 and s > 0.15


# ------------------------------------------------------------------ ruído periódico (bordas contínuas entre tiles)

def periodic_noise(seed, period=T, octaves=((4, 1.0), (8, 0.5))):
    rng = np.random.RandomState(seed)
    total = np.zeros((period, period))
    norm = 0.0
    for cells, amp in octaves:
        grid = rng.rand(cells, cells)
        ys, xs = np.mgrid[0:period, 0:period]
        fx = (xs + 0.5) / period * cells
        fy = (ys + 0.5) / period * cells
        x0 = np.floor(fx).astype(int)
        y0 = np.floor(fy).astype(int)
        tx = fx - x0
        ty = fy - y0
        tx = tx * tx * (3 - 2 * tx)
        ty = ty * ty * (3 - 2 * ty)
        x1 = (x0 + 1) % cells
        y1 = (y0 + 1) % cells
        x0 %= cells
        y0 %= cells
        a = grid[y0, x0] * (1 - tx) + grid[y0, x1] * tx
        b = grid[y1, x0] * (1 - tx) + grid[y1, x1] * tx
        total += (a * (1 - ty) + b * ty) * amp
        norm += amp
    return total / norm - 0.5   # -0.5 .. 0.5


NOISE = periodic_noise(80)


def corner_field(mask):
    """Campo bilinear dos 4 cantos (NO=1, NE=2, SO=4, SE=8) + ruído periódico."""
    nw = 1.0 if mask & 1 else 0.0
    ne = 1.0 if mask & 2 else 0.0
    sw = 1.0 if mask & 4 else 0.0
    se = 1.0 if mask & 8 else 0.0
    ys, xs = np.mgrid[0:T, 0:T]
    u = (xs + 0.5) / T
    v = (ys + 0.5) / T
    f = nw * (1 - u) * (1 - v) + ne * u * (1 - v) + sw * (1 - u) * v + se * u * v
    return f + NOISE * 0.30


def edge_tile(full, mask, rim=0.80, rim_width=0.07):
    """Tile de borda: pixels do tile cheio onde o terreno ocupa o canto; contorno 1 px mais escuro (rim)."""
    f = corner_field(mask)
    inside = f > 0.5
    out = np.zeros_like(full)
    out[inside] = full[inside]
    edge = inside & (f < 0.5 + rim_width)
    out[edge, :3] = np.clip(out[edge, :3].astype(float) * rim, 0, 255).astype(np.uint8)
    return out


def edge_row(full, **kw):
    row = np.zeros((T, T * 16, 4), np.uint8)
    for m in range(1, 16):
        row[:, m * T:(m + 1) * T] = edge_tile(full, m, **kw) if m != 15 else full
    return row


def write_terrain(name, fulls, rim=0.80, rim_width=0.07, include_full=True):
    """fulls = lista de tiles cheios (o primeiro é a base das bordas)."""
    rows = 2 if include_full else 1
    atlas = np.zeros((T * rows, T * 16, 4), np.uint8)
    atlas[0:T] = edge_row(fulls[0], rim=rim, rim_width=rim_width)
    if include_full:
        for i, ftile in enumerate(fulls[:16]):
            atlas[T:2 * T, i * T:(i + 1) * T] = ftile
    return save(atlas, "terrain", name + ".png")


# ------------------------------------------------------------------ água animada

def water_frames(base, dark, light, seed, frames=4, highlight_count=7):
    """Quadros de água 32x32 periódicos (tileáveis). Os reflexos andam 8 px por quadro (laço perfeito em 4)."""
    rng = np.random.RandomState(seed)
    n = periodic_noise(seed + 1, octaves=((2, 1.0), (4, 0.6)))
    tiles = []
    streaks = [(rng.randint(0, T), rng.randint(0, T), rng.randint(3, 6)) for _ in range(highlight_count)]
    for f in range(frames):
        t = np.zeros((T, T, 4), np.uint8)
        t[:, :, 3] = 255
        t[:, :, :3] = base
        t[n < -0.12, :3] = dark
        for (sx, sy, ln) in streaks:
            y = (sy + (1 if f in (1, 2) else 0)) % T
            for k in range(ln):
                x = (sx + f * 8 + k) % T
                t[y, x, :3] = light
        tiles.append(t)
    return tiles


def write_water(name, base, dark, light, seed, rim, frames=4):
    tiles = water_frames(base, dark, light, seed, frames)
    tiles_b = water_frames(base, dark, light, seed + 7, frames)
    atlas = np.zeros((T * 2 * frames, T * 16, 4), np.uint8)
    for f in range(frames):
        atlas[2 * f * T:(2 * f + 1) * T] = edge_row(tiles[f], rim=rim, rim_width=0.06)
        atlas[(2 * f + 1) * T:(2 * f + 2) * T, 0:T] = tiles[f]
        atlas[(2 * f + 1) * T:(2 * f + 2) * T, T:2 * T] = tiles_b[f]
    return save(atlas, "terrain", name + ".png")


# ------------------------------------------------------------------ terrenos

def speckle(t, seed, color, count):
    rng = np.random.RandomState(seed)
    out = t.copy()
    for _ in range(count):
        x, y = rng.randint(0, T), rng.randint(0, T)
        out[y, x, :3] = color
    return out


def terrains(ts):
    written = []
    grass = [tile(ts, i, 0) for i in range(4)]
    sand = [tile(ts, 4, 0), tile(ts, 5, 0)]
    dirt = tile(ts, 0, 1)
    # Terrenos com arte cheia ORIGINAL: aqui só as bordas são geradas (o tile cheio vem do tileset).
    written.append(write_terrain("grass_edges", grass, include_full=False))
    written.append(write_terrain("sand_edges", sand, rim=0.86, include_full=False))
    written.append(write_terrain("dirt_edges", [dirt], rim=0.82, include_full=False))
    # Terrenos inteiramente provisórios (recolorações).
    dark = [recolor(g, lambda h, s, v: (h + 0.03, s * 1.08, v * 0.70)) for g in grass]
    written.append(write_terrain("dark_grass", dark))
    dry = [recolor(dirt, lambda h, s, v: (h + 0.025, s * 0.78, min(1.0, v * 1.22))),
           recolor(np.ascontiguousarray(dirt[:, ::-1]), lambda h, s, v: (h + 0.025, s * 0.78, min(1.0, v * 1.22)))]
    written.append(write_terrain("dry_dirt", dry, rim=0.84))
    stone = [speckle(recolor(dirt, lambda h, s, v: (0.60, s * 0.10, min(1.0, v * 1.05))), 3, (96, 96, 102), 10),
             speckle(recolor(np.ascontiguousarray(dirt[::-1, :]), lambda h, s, v: (0.60, s * 0.10, min(1.0, v * 1.05))), 4, (96, 96, 102), 10)]
    written.append(write_terrain("stone_ground", stone, rim=0.78))
    snow = [recolor(s_, lambda h, s, v: (0.58, s * 0.18, min(1.0, 0.86 + (v - 0.75) * 0.6))) for s_ in sand]
    written.append(write_terrain("snow", snow, rim=0.90))
    rock = [speckle(recolor(dirt, lambda h, s, v: (0.07, s * 0.25, v * 0.55)), 5, (150, 140, 132), 14)]
    written.append(write_terrain("rock_wall", rock, rim=0.65))
    cave_floor = [recolor(dirt, lambda h, s, v: (0.06, s * 0.55, v * 0.62)),
                  recolor(np.ascontiguousarray(dirt[:, ::-1]), lambda h, s, v: (0.06, s * 0.55, v * 0.62))]
    written.append(write_terrain("cave_floor", cave_floor, rim=0.82))
    cave_wall = [speckle(recolor(dirt, lambda h, s, v: (0.05, s * 0.35, v * 0.30)), 6, (70, 60, 56), 12)]
    written.append(write_terrain("cave_wall", cave_wall, rim=0.60))
    written.append(write_water("deep_water", (29, 79, 145), (22, 62, 120), (96, 150, 210), 11, rim=1.0))
    written.append(write_water("shallow_water", (63, 134, 198), (52, 116, 178), (150, 200, 235), 21, rim=1.12))
    return written


# ------------------------------------------------------------------ árvores provisórias (recolorações)

def tree_placeholders():
    written = []
    specs = {
        # espécie: (imagem base, função de cor, filtro)
        "pine": ("oak_map_a", lambda h, s, v: (h + 0.07, s * 0.85, v * 0.82), is_green),
        "dry_tree": ("oak_tree", lambda h, s, v: (0.14, s * 0.75, v * 0.95), is_green),
        "tropical_tree": ("oak_map_b", lambda h, s, v: (h + 0.04, min(1.0, s * 1.25), min(1.0, v * 1.05)), is_green),
    }
    for species, (base, fn, only) in specs.items():
        for state in ("healthy", "damaged", "stump"):
            img = load(os.path.join(RES, "%s_%s.png" % (base, state)))
            written.append(save(recolor(img, fn, only), "trees", "%s_%s.png" % (species, state)))

    # Pinheiro nevado: pinheiro provisório com os tons mais claros da copa trocados por neve.
    def snowy(h, s, v):
        if v > 0.62:
            return (0.58, 0.10, 0.97)
        return (h + 0.07, s * 0.70, v * 0.80)

    for state in ("healthy", "damaged", "stump"):
        img = load(os.path.join(RES, "oak_map_a_%s.png" % state))
        written.append(save(recolor(img, snowy, is_green), "trees", "snowy_pine_%s.png" % state))
    return written


# ------------------------------------------------------------------ entrada / saída de caverna (provisórias)

def cave_markers(ts):
    written = []
    rock_big = tile(ts, 9, 2)
    rock_small = tile(ts, 8, 2)
    # Entrada: 3 pedras grandes lado a lado (arco) com uma abertura escura no meio. 96x56 px.
    w, h = 96, 56
    img = np.zeros((h, w, 4), np.uint8)

    def paste(dst, src, x, y):
        sh, sw = src.shape[:2]
        region = dst[y:y + sh, x:x + sw]
        a = src[:, :, 3:4].astype(float) / 255.0
        region[:, :, :3] = (src[:, :, :3] * a + region[:, :, :3] * (1 - a)).astype(np.uint8)
        region[:, :, 3] = np.maximum(region[:, :, 3], src[:, :, 3])

    dark = recolor(rock_big, lambda hh, s, v: (hh, s, v * 0.75))
    paste(img, dark, 0, 18)
    paste(img, dark, 64, 18)
    paste(img, dark, 16, 2)
    paste(img, dark, 48, 2)
    paste(img, rock_big, 32, 0)
    ys, xs = np.mgrid[0:h, 0:w]
    hole = ((xs - 48) / 17.0) ** 2 + ((ys - 50) / 22.0) ** 2 < 1.0
    hole &= ys < 54
    img[hole] = (18, 12, 16, 255)
    rim = (((xs - 48) / 19.0) ** 2 + ((ys - 50) / 24.0) ** 2 < 1.0) & ~hole & (ys < 54)
    img[rim, :3] = (img[rim, :3].astype(float) * 0.55).astype(np.uint8)
    img[rim, 3] = 255
    written.append(save(img, "caves", "cave_entrance.png"))
    # Saída (dentro da caverna): feixe de luz no chão cercado de pedrinhas. 64x48 px.
    w2, h2 = 64, 48
    out = np.zeros((h2, w2, 4), np.uint8)
    ys2, xs2 = np.mgrid[0:h2, 0:w2]
    beam = (np.abs(xs2 - 32) < 10 + ys2 * 0.25)
    out[beam] = (255, 236, 170, 70)
    spot = ((xs2 - 32) / 20.0) ** 2 + ((ys2 - 38) / 8.0) ** 2 < 1.0
    out[spot] = (255, 240, 190, 120)
    for x in (0, 32):
        paste(out, rock_small, x, 16)
    written.append(save(out, "caves", "cave_exit.png"))
    return written


def main():
    ts = load(TILESET)
    files = terrains(ts) + tree_placeholders() + cave_markers(ts)
    for f in files:
        print("gerado:", os.path.relpath(f, ROOT))


if __name__ == "__main__":
    main()
