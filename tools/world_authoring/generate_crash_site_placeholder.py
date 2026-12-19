#!/usr/bin/env python3
"""0.9.0: arte PROVISÓRIA do avião caído (local do acidente) + os dados do lugar (LandmarkDefinition).

Isto NÃO é a arte final: é um desenho simples, no tamanho e na proporção certos, para montar a região, a colisão e
a ordenação por Y enquanto a arte definitiva não chega. Cada parte tem um PNG próprio em
assets/world/placeholder/landmarks/crashed_plane/. Para pôr a arte final, substitua o PNG da parte no MESMO caminho
(se o tamanho mudar, ajuste sprite_offset em data/world/landmarks/crashed_plane.tres). A colisão está nos dados,
não na imagem.

Coordenadas em pixels relativas à ORIGEM do lugar = canto de cima/esquerda do tile do marcador "crashed_plane"
(área de 22 x 12 tiles = 704 x 384 px). O nariz aponta para o oeste: o avião veio do leste arrastando o chão.

Uso: python3 tools/world_authoring/generate_crash_site_placeholder.py
"""
import os

import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_DIR = os.path.join(ROOT, "assets", "world", "placeholder", "landmarks", "crashed_plane")
TRES = os.path.join(ROOT, "data", "world", "landmarks", "crashed_plane.tres")

OUTLINE = (34, 30, 36, 255)
WHITE = (226, 228, 230, 255)
WHITE_HI = (244, 246, 247, 255)
WHITE_SH = (176, 180, 188, 255)
BELLY = (130, 134, 144, 255)
STRIPE = (44, 78, 140, 255)
STRIPE_RED = (170, 52, 44, 255)
WINDOW = (40, 58, 86, 255)
METAL = (168, 172, 178, 255)
METAL_HI = (196, 200, 205, 255)
METAL_SH = (122, 126, 134, 255)
DARK = (58, 56, 60, 255)
SOOT = (40, 36, 34, 255)
TORN = (92, 86, 84, 255)


def outline(img):
    """Contorno de 1 px por fora do desenho (como a arte do jogo)."""
    a = np.array(img)
    m = a[:, :, 3] > 0
    grown = m.copy()
    grown[1:, :] |= m[:-1, :]
    grown[:-1, :] |= m[1:, :]
    grown[:, 1:] |= m[:, :-1]
    grown[:, :-1] |= m[:, 1:]
    ring = grown & ~m
    a[ring] = OUTLINE
    return Image.fromarray(a)


def soot(img, spots, seed):
    """Manchas de fuligem (só onde já há desenho)."""
    rng = np.random.RandomState(seed)
    a = np.array(img)
    h, w = a.shape[:2]
    ys, xs = np.mgrid[0:h, 0:w]
    for (cx, cy, r) in spots:
        d = np.hypot(xs - cx, (ys - cy) * 1.6) + rng.rand(h, w) * r * 0.18
        m = (d < r) & (a[:, :, 3] > 0)
        a[m, :3] = (a[m, :3] * 0.45 + np.array(SOOT[:3]) * 0.55).astype(np.uint8)
    return Image.fromarray(a)


def new(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def jagged(x, y0, y1, seed, amp=7, step=5):
    """Pontos de uma borda rasgada vertical em x (de y0 a y1)."""
    rng = np.random.RandomState(seed)
    pts = []
    y = y0
    while y < y1:
        pts.append((x + int(rng.randint(-amp, amp + 1)), y))
        y += step
    pts.append((x, y1))
    return pts


def fuselage(w, x0, x1, top, bottom, nose_left, tail_right, seed, break_left=False, break_right=False, windows=True):
    """Corpo do avião (cilindro visto de cima/de lado), retângulo arredondado com faixas de luz e sombra."""
    img = new(w, bottom + 4)
    d = ImageDraw.Draw(img)
    pts = []
    if nose_left:
        pts += [(x0 + 34, top), (x0 + 12, top + 10), (x0, top + (bottom - top) // 2 + 4), (x0 + 10, bottom - 8),
                (x0 + 30, bottom)]
    elif break_left:
        pts += jagged(x0, top, bottom, seed + 1)
    else:
        pts += [(x0, top), (x0, bottom)]
    if tail_right:
        pts += [(x1 - 70, bottom - 4), (x1, bottom - 22), (x1, bottom - 40), (x1 - 60, top + 20)]
    elif break_right:
        pts += [(x1, bottom)] + list(reversed(jagged(x1, top, bottom, seed + 2)))
    else:
        pts += [(x1, bottom), (x1, top)]
    d.polygon(pts, fill=WHITE)
    a = np.array(img)
    body = a[:, :, 3] > 0
    ys = np.arange(a.shape[0])[:, None] * np.ones((1, a.shape[1]), int)
    h = bottom - top
    a[body & (ys < top + h * 0.22)] = WHITE_HI
    a[body & (ys >= top + h * 0.66)] = WHITE_SH
    a[body & (ys >= top + h * 0.84)] = BELLY
    a[body & (ys >= top + h * 0.55) & (ys < top + h * 0.62)] = STRIPE
    img = Image.fromarray(a)
    d = ImageDraw.Draw(img)
    if windows:
        wy = int(top + h * 0.30)
        x = x0 + (70 if nose_left else 16)
        end = x1 - (110 if tail_right else 16)
        while x < end:
            d.rounded_rectangle((x, wy, x + 6, wy + 8), radius=2, fill=WINDOW)
            x += 14
    if nose_left:
        d.polygon([(x0 + 16, top + 14), (x0 + 40, top + 10), (x0 + 44, top + 24), (x0 + 12, top + 26)], fill=WINDOW)
    return img


def build_parts():
    parts = {}

    # asa do lado de lá (norte): presa à fuselagem, deitada no chão atrás dela
    wing = new(260, 200)
    d = ImageDraw.Draw(wing)
    d.polygon([(10, 190), (120, 190), (230, 22), (188, 10)], fill=METAL)
    d.polygon([(30, 182), (112, 182), (200, 40), (186, 34)], fill=METAL_HI)
    d.line([(60, 186), (205, 22)], fill=METAL_SH, width=2)
    d.polygon([(118, 120), (150, 118), (154, 132), (120, 136)], fill=METAL_SH)     # flap solto
    d.rounded_rectangle((128, 84, 176, 104), radius=8, fill=METAL_SH)              # motor preso à asa
    d.ellipse((126, 84, 140, 104), fill=DARK)
    wing = soot(outline(wing), [(160, 96, 22)], 11)
    parts["wing_far"] = {"img": wing, "pos": (0, 0), "offset": (210, 0), "flat": True,
                         "solid": [(240, 110, 120, 60), (330, 36, 80, 74)], "fade": False}

    # fuselagem dianteira (nariz + cabine), quebrada no meio
    front = fuselage(310, 6, 300, 0, 86, True, False, 21, break_right=True)
    front = soot(outline(front), [(286, 46, 26), (70, 70, 12)], 22)
    parts["fuselage_front"] = {"img": front, "pos": (180, 250), "offset": (-156, -86), "flat": False,
                               "solid": [(-150, -36, 292, 36)], "fade": True}

    # fuselagem traseira com a cauda (deslocada pela quebra)
    rear_w, rear_top = 320, 96
    rear = new(rear_w, 196)
    body = fuselage(rear_w, 4, 300, rear_top, rear_top + 82, False, True, 31, break_left=True, windows=True)
    rear.alpha_composite(body)
    d = ImageDraw.Draw(rear)
    d.polygon([(210, rear_top + 12), (246, 8), (290, 8), (296, rear_top + 20)], fill=WHITE)          # leme
    d.polygon([(222, rear_top + 6), (250, 24), (288, 24), (290, rear_top + 4)], fill=WHITE_HI)
    d.polygon([(248, 30), (284, 30), (286, 52), (240, 52)], fill=STRIPE_RED)
    d.polygon([(238, rear_top + 12), (262, rear_top - 30), (300, rear_top - 26), (290, rear_top + 14)], fill=METAL)
    d.polygon([(236, rear_top + 70), (268, rear_top + 104), (306, rear_top + 100), (288, rear_top + 66)], fill=METAL)
    rear = soot(outline(rear), [(14, rear_top + 40, 26)], 32)
    parts["fuselage_rear"] = {"img": rear, "pos": (500, 262), "offset": (-150, -186), "flat": False,
                              "solid": [(-146, -40, 290, 40)], "fade": True}

    # asa do lado de cá (sul): arrancada, caída no chão, com a ponta rasgada
    nw = new(240, 100)
    d = ImageDraw.Draw(nw)
    d.polygon([(6, 82), (40, 90), (230, 32)] + jagged(214, 4, 34, 41, amp=6, step=6)[::-1] + [(180, 4), (14, 60)],
              fill=METAL)
    d.polygon([(24, 76), (190, 28), (186, 14), (22, 64)], fill=METAL_HI)
    d.line([(30, 84), (214, 30)], fill=METAL_SH, width=2)
    nw = soot(outline(nw), [(206, 22, 20)], 42)
    parts["wing_near"] = {"img": nw, "pos": (0, 0), "offset": (96, 268), "flat": True,
                          "solid": [(104, 318, 110, 34), (190, 286, 116, 44)], "fade": False}

    # motor solto (cilindro deitado)
    eng = new(96, 52)
    d = ImageDraw.Draw(eng)
    d.rounded_rectangle((4, 6, 92, 46), radius=18, fill=METAL)
    d.rectangle((14, 8, 86, 16), fill=METAL_HI)
    d.rectangle((14, 36, 86, 44), fill=METAL_SH)
    d.ellipse((2, 6, 22, 46), fill=DARK)
    d.ellipse((7, 14, 17, 38), fill=(24, 22, 26, 255))
    eng = soot(outline(eng), [(70, 26, 16)], 51)
    parts["engine"] = {"img": eng, "pos": (412, 352), "offset": (-48, -50), "flat": False,
                       "solid": [(-44, -24, 88, 24)], "fade": False}

    # destroços espalhados: placas de metal no chão e uma mala (sem colisão, só a mala bloqueia)
    rng = np.random.RandomState(61)
    deb = new(704, 384)
    d = ImageDraw.Draw(deb)
    for (cx, cy, s) in [(470, 300, 16), (536, 330, 12), (640, 300, 14), (120, 230, 10), (330, 360, 11),
                        (590, 352, 9), (210, 372, 8), (680, 250, 10)]:
        pts = [(cx + int(rng.randint(-s, s)), cy + int(rng.randint(-s // 2, s // 2))) for _ in range(5)]
        d.polygon(pts, fill=METAL if rng.rand() > 0.4 else WHITE_SH)
    deb = soot(outline(deb), [(470, 300, 18)], 62)
    parts["debris"] = {"img": deb, "pos": (0, 0), "offset": (0, 0), "flat": True, "solid": [], "fade": False}

    bag = new(30, 24)
    d = ImageDraw.Draw(bag)
    d.rectangle((2, 6, 27, 22), fill=(120, 74, 44, 255))
    d.rectangle((2, 6, 27, 9), fill=(150, 96, 58, 255))
    d.rectangle((11, 2, 18, 6), outline=(70, 44, 28, 255))
    bag = outline(bag)
    parts["suitcase"] = {"img": bag, "pos": (566, 304), "offset": (-15, -23), "flat": False,
                         "solid": [(-13, -8, 26, 8)], "fade": False}
    return parts


def write(parts):
    os.makedirs(OUT_DIR, exist_ok=True)
    os.makedirs(os.path.dirname(TRES), exist_ok=True)
    order = ["wing_far", "wing_near", "debris", "fuselage_front", "fuselage_rear", "engine", "suitcase"]
    ext = ['[ext_resource type="Script" path="res://scripts/world/data/landmark_definition.gd" id="1_def"]',
           '[ext_resource type="Script" path="res://scripts/world/data/landmark_part.gd" id="2_part"]']
    subs = []
    for i, key in enumerate(order):
        p = parts[key]
        path = os.path.join(OUT_DIR, key + ".png")
        p["img"].save(path, optimize=True)
        rel = "res://" + os.path.relpath(path, ROOT).replace(os.sep, "/")
        ext.append('[ext_resource type="Texture2D" path="%s" id="tex_%d"]' % (rel, i))
        rects = ", ".join("Rect2(%d, %d, %d, %d)" % r for r in p["solid"])
        subs.append("\n".join([
            '[sub_resource type="Resource" id="part_%d"]' % i,
            'script = ExtResource("2_part")',
            'part_id = "%s"' % key,
            'texture = ExtResource("tex_%d")' % i,
            "position = Vector2(%d, %d)" % p["pos"],
            "sprite_offset = Vector2(%d, %d)" % p["offset"],
            "flat = %s" % ("true" if p["flat"] else "false"),
            "solid_rects = Array[Rect2]([%s])" % rects,
            "fade_when_behind = %s" % ("true" if p["fade"] else "false"),
        ]))
    lines = ['[gd_resource type="Resource" load_steps=%d format=3]' % (len(ext) + len(subs) + 1), ""]
    lines += ext + [""]
    for s in subs:
        lines += [s, ""]
    lines += ["[resource]", 'script = ExtResource("1_def")', 'landmark_id = "crashed_plane"',
              'display_name = "Avião caído"', "placeholder = true",
              "parts = Array[Resource]([%s])" % ", ".join('SubResource("part_%d")' % i for i in range(len(order)))]
    with open(TRES, "w") as f:
        f.write("\n".join(lines) + "\n")
    # prévia montada (para os documentos): partes no chão primeiro, depois as que ordenam por Y
    prev = Image.new("RGBA", (760, 420), (74, 120, 60, 255))
    for key in order:
        p = parts[key]
        prev.alpha_composite(p["img"], (p["pos"][0] + p["offset"][0] + 20, p["pos"][1] + p["offset"][1] + 20))
    prev.save(os.path.join(ROOT, "docs", "090_capturas", "aviao_provisorio_preview.png"))
    print("partes:", ", ".join("%s %dx%d" % (k, parts[k]["img"].width, parts[k]["img"].height) for k in order))
    print("dados:", TRES)


if __name__ == "__main__":
    write(build_parts())
