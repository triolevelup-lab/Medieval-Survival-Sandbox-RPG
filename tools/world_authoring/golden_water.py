#!/usr/bin/env python3
"""0.10.0: água dourada do Rio Dourado = a água azul da 0.9.0 com a paleta trocada, em ARQUIVOS NOVOS.

Lê (nunca altera):  assets/world/placeholder/terrain/deep_water.png e shallow_water.png
Escreve:            assets/world/placeholder/terrain/golden_deep_water.png e golden_shallow_water.png
                    data/world/terrains/golden_deep_water.tres e golden_shallow_water.tres

Mesma arquitetura da água azul: mesmo desenho, mesmas bordas da grade dupla (máscaras 1-14), mesmos 4 quadros de
animação (frame_offset (0, 2)), mesma profundidade (funda bloqueia, rasa dá para atravessar). Só a cor muda: cada cor
da imagem azul vira a mesma cor com o matiz dourado (saturação e brilho iguais), então o desenho e a animação ficam
pixel a pixel iguais. A água azul continua provisória (placeholder); a dourada também.

Uso: python3 tools/world_authoring/golden_water.py
"""
import colorsys
import os

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
TER_DIR = os.path.join(ROOT, "assets", "world", "placeholder", "terrain")
GOLD_HUE = 0.125          # ~45 graus
WATERS = [
    # azul, dourada, nome, prioridade, cor no mapa, bloqueia, profundidade
    ("deep_water", "golden_deep_water", "Água dourada funda", -2, (184, 134, 11), True, 2),
    ("shallow_water", "golden_shallow_water", "Água dourada rasa", -1, (232, 190, 60), False, 1),
]


def golden(rgb):
    h, s, v = colorsys.rgb_to_hsv(*(c / 255.0 for c in rgb))
    r, g, b = colorsys.hsv_to_rgb(GOLD_HUE, s, v)
    return tuple(int(round(c * 255)) for c in (r, g, b))


def recolor(src, dst):
    a = np.array(Image.open(src).convert("RGBA"))
    out = a.copy()
    cols = np.unique(a[..., :3].reshape(-1, 3), axis=0)
    table = {}
    for c in cols:
        key = tuple(int(v) for v in c)
        table[key] = golden(key)
        m = np.all(a[..., :3] == c, axis=-1)
        out[m, :3] = table[key]
    Image.fromarray(out).save(dst, optimize=True)
    return table


def _num(v):
    v = float(v)
    return str(int(v)) if v == int(v) else ("%.6f" % v).rstrip("0").rstrip(".")


def write_tres(blue, gold, name, prio, color, blocks, depth):
    src = os.path.join(ROOT, "data", "world", "terrains", blue + ".tres")
    text = open(src, encoding="utf-8").read()
    full = [l for l in text.split("\n") if l.startswith("full_tiles = ")][0]
    col = "Color(%s, 1)" % ", ".join(_num(round(c / 255.0, 6)) for c in color)
    lines = ['[gd_resource type="Resource" load_steps=3 format=3]', "",
             '[ext_resource type="Script" path="res://scripts/world/data/terrain_definition.gd" id="1_def"]',
             '[ext_resource type="Texture2D" path="res://assets/world/placeholder/terrain/%s.png" id="tex_1"]' % gold, "",
             "[resource]", 'script = ExtResource("1_def")', 'terrain_id = "%s"' % gold, 'display_name = "%s"' % name,
             "map_color = %s" % col, "priority = %d" % prio, "mode = 0", 'base_terrain_id = ""',
             'full_texture = ExtResource("tex_1")', full, 'edge_texture = ExtResource("tex_1")',
             "edge_origin = Vector2i(0, 0)", "animation_frames = 4", "frame_offset = Vector2i(0, 2)",
             "animation_fps = 3.0", "blocks_movement = %s" % ("true" if blocks else "false"),
             "water_depth = %d" % depth, "allows_building = false", "is_road = false",
             "full_placeholder = true", "edge_placeholder = true"]
    dst = os.path.join(ROOT, "data", "world", "terrains", gold + ".tres")
    with open(dst, "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")


def main():
    for blue, gold, name, prio, color, blocks, depth in WATERS:
        table = recolor(os.path.join(TER_DIR, blue + ".png"), os.path.join(TER_DIR, gold + ".png"))
        write_tres(blue, gold, name, prio, color, blocks, depth)
        print("%s -> %s: %s" % (blue, gold, ", ".join("%s->%s" % (k, v) for k, v in table.items())))


if __name__ == "__main__":
    main()
