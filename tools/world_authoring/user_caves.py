#!/usr/bin/env python3
"""0.10.0: prepara a folha "Entradas e saídas de cavernas" (1000057174.png) ENVIADA PELO DONO DO PROJETO e liga as
imagens às passagens das três cavernas (entradas na superfície e saídas dentro das cavernas).

Entrada (original, nunca alterado): assets/world/user_caves/source/1000057174.png
Saída:
  - assets/world/user_caves/parts/<nome>.png    as 4 ilustrações da folha, reduzidas a 1/3 (ver abaixo);
  - assets/world/user_caves/caves.json          retângulo de origem de cada uma na folha, redução, ponto da
    passagem, colisão, área de toque e onde o jogo usa;
  - assets/world/user_caves/previews/           cada ilustração com a colisão, a área de toque e os tiles desenhados;
  - data/world/caves/<visual>.tres              a aparência de cada passagem (LinkVisual, scripts/world/data/
    link_visual.gd), ligada aos marcadores (campo link_visual) em data/world/maps/*.tres.

A folha (docs/010_AUDITORIA_E_PLANO.md):
  - 4 ilustrações, achadas pela transparência (componentes de 8 vizinhos, sem grade fixa): em cima a boca de ROCHA
    (escura = vista de fora, iluminada = vista de dentro, com a luz do dia lá fora), embaixo a boca de RAÍZES
    (escura e iluminada). Transparência binária (alfa >= 128): sem franja, as cores dos pixels que ficam não mudam.
  - Tamanho: cada ilustração tem ~710 x 507 px. No jogo (tiles de 32 px, jogador de 48 px de altura, tela do
    jogo com ~20 x 11 tiles) isso daria uma entrada de 22 x 16 tiles, maior que a tela inteira. A folha é uma
    ilustração reamostrada (sem grade de pixel inteira), então a redução é necessária: 1/3, a única que deixa a boca
    da caverna (~120 px de vão → ~40 px) um pouco mais larga que o jogador e a entrada com ~7 x 5 tiles.
  - Redução sem filtro de suavização e sem cor nova (pixel_tools.reduce_medoid): cada pixel novo é UM dos pixels
    do bloco 3 x 3 da folha (o mais perto da média do bloco), opaco se o bloco for metade ou mais opaco.
Uso no jogo (pedido 9): caverna da floresta (Gruta do Bosque) = raízes; cavernas das montanhas (Caverna da Montanha,
na cordilheira leste, e Cavernas Profundas, nas montanhas do norte) = rocha. Entrada (superfície) = versão escura;
saída (dentro da caverna) = versão iluminada. Nada das cavernas muda (tamanho, coordenadas, ids, layout, recursos):
só a aparência das passagens.

Coordenadas: o "ponto da passagem" é onde o jogador fica para usar (o meio do tile do marcador, 4 px acima da borda
de baixo; chunk_manager._spawn_object). ANCHOR = esse ponto na imagem reduzida (o meio do chão da boca). Os
retângulos são em pixels relativos a ele. A colisão fica nos pés das rochas/raízes dos lados e, na entrada, no
fundo escuro da boca (para não atravessar a montanha); o tile do marcador e o tile de chegada ficam livres.

Uso: python3 tools/world_authoring/user_caves.py
"""
import json
import os
import re
import shutil
import sys

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pixel_tools as px  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_DIR = os.path.join(ROOT, "assets", "world", "user_caves")
SRC = os.path.join(OUT_DIR, "source", "1000057174.png")
PARTS_RES = "res://assets/world/user_caves/parts/"
VIS_DIR = os.path.join(ROOT, "data", "world", "caves")
VIS_RES = "res://data/world/caves/"
MAPS_DIR = os.path.join(ROOT, "data", "world", "maps")
TILE = 32
K = 3

# nome -> ponto dentro da ilustração (pixels da folha) para achar o componente
SHEET = {
    "rocha_escura": (360, 260),
    "rocha_iluminada": (1080, 260),
    "raizes_escura": (370, 790),
    "raizes_iluminada": (1090, 790),
}

# Aparências das passagens. Retângulos (x, y, w, h) em pixels relativos ao ponto da passagem.
# entrada (versão escura, superfície): o jogador chega por baixo (sul) e fica na frente da boca; a imagem ordena pelo
# próprio ponto (sort 0); colisão nos pés das rochas/raízes dos lados e no fundo escuro da boca.
# saída (versão iluminada, dentro da caverna, na parede de baixo): o jogador chega pelo norte, no tile acima do
# marcador (pés 36 px acima do ponto), então o ponto fica no fim do caminho de terra da imagem e os pés do jogador
# caem no começo do caminho, na boca iluminada; sem colisão no fundo (é por onde se chega); a imagem ordena pelo
# alto da abertura (o jogador na boca aparece na frente do arco; mais ao norte, atrás, e o arco fica transparente).
VISUALS = {
    "caverna_rocha_entrada": {
        "image": "rocha_escura", "anchor": (120, 142), "sort": (0, 0),
        "solid": [(-110, -30, 82, 36), (26, -30, 84, 38), (-28, -42, 54, 20)], "select": (-30, -80, 60, 84),
    },
    "caverna_rocha_saida": {
        "image": "rocha_iluminada", "anchor": (124, 166), "sort": (0, -92),
        "solid": [(-112, -46, 84, 40), (26, -52, 82, 48)], "select": (-30, -94, 60, 98),
    },
    "caverna_raizes_entrada": {
        "image": "raizes_escura", "anchor": (115, 136), "sort": (0, 0),
        "solid": [(-103, -32, 76, 36), (31, -32, 80, 40), (-27, -44, 54, 22)], "select": (-30, -86, 60, 90),
    },
    "caverna_raizes_saida": {
        "image": "raizes_iluminada", "anchor": (118, 160), "sort": (0, -100),
        "solid": [(-100, -40, 76, 36), (27, -44, 77, 38)], "select": (-34, -100, 68, 104),
    },
}

# marcador -> aparência. (arquivo do mapa, marker_id)
USES = [
    ("overworld", "cave_small_entrance", "caverna_raizes_entrada", "Gruta do Bosque (floresta): entrada"),
    ("overworld", "cave_medium_entrance", "caverna_rocha_entrada", "Caverna da Montanha (cordilheira leste): entrada"),
    ("overworld", "cave_large_entrance", "caverna_rocha_entrada", "Cavernas Profundas (montanhas do norte): entrada"),
    ("cave_small", "exit", "caverna_raizes_saida", "Gruta do Bosque: saída (dentro)"),
    ("cave_medium", "exit", "caverna_rocha_saida", "Caverna da Montanha: saída (dentro)"),
    ("cave_large", "exit", "caverna_rocha_saida", "Cavernas Profundas: saída (dentro)"),
]


def load_sheet():
    return px.binarize(np.array(Image.open(SRC).convert("RGBA")))


def cut_all(sheet):
    comps, lab = px.components8(sheet[..., 3] > 0)
    out = {}
    for name, (x, y) in SHEET.items():
        k = int(lab[y, x])
        if k < 0:
            raise SystemExit("ilustração '%s' não encontrada em %s" % (name, (x, y)))
        n, (rx, ry, rw, rh), _ = comps[k]
        crop = sheet[ry:ry + rh, rx:rx + rw].copy()
        crop[lab[ry:ry + rh, rx:rx + rw] != k] = 0
        # completa até múltiplo de 3 (à direita/embaixo, transparente) para não perder a última coluna/linha
        ph, pw = -(-rh // K) * K, -(-rw // K) * K
        pad = np.zeros((ph, pw, 4), np.uint8)
        pad[:rh, :rw] = crop
        small, _ = px.reduce_medoid(pad, K)
        out[name] = {"rect": [rx, ry, rw, rh], "pixels": n, "img": small}
    if len(comps) != len(SHEET):
        raise SystemExit("a folha tem %d componentes, esperado %d" % (len(comps), len(SHEET)))
    return out


def tiles_blocked(solid):
    """Tiles (relativos ao tile do marcador) cobertos ao menos 8 px nas duas direções (map_source)."""
    out = set()
    for x, y, w, h in solid:
        ax0, ay0 = 16 + x, 28 + y
        ax1, ay1 = ax0 + w, ay0 + h
        for ty in range(ay0 // TILE - 1, ay1 // TILE + 2):
            for tx in range(ax0 // TILE - 1, ax1 // TILE + 2):
                ix = min(ax1, tx * TILE + TILE) - max(ax0, tx * TILE)
                iy = min(ay1, ty * TILE + TILE) - max(ay0, ty * TILE)
                if ix >= 8 and iy >= 8:
                    out.add((tx, ty))
    return out


def check(name, v, img):
    problems = []
    blocked = tiles_blocked(v["solid"])
    arrival = (0, 1) if v["sort"] == (0, 0) else (0, -1)
    for t in [(0, 0), arrival]:
        if t in blocked:
            problems.append("%s: tile %s (marcador/chegada) coberto pela colisão" % (name, t))
    ax, ay = v["anchor"]
    h, w = img.shape[:2]
    for x, y, rw, rh in v["solid"]:
        if ax + x < 0 or ay + y < 0 or ax + x + rw > w or ay + y + rh > h + 8:
            problems.append("%s: colisão %s fora da imagem" % (name, (x, y, rw, rh)))
    return problems, blocked


def preview(name, v, img, scale=3):
    ax, ay = v["anchor"]
    h, w = img.shape[:2]
    pad = 40
    W, H = w + pad * 2, h + pad * 2
    bg = Image.new("RGBA", (W, H), (60, 80, 52, 255))
    d = ImageDraw.Draw(bg)
    ox, oy = pad + ax, pad + ay  # ponto da passagem no preview
    tx0 = ox - 16 - TILE * ((ox - 16) // TILE + 1)
    ty0 = oy - 28 - TILE * ((oy - 28) // TILE + 1)
    blocked, _ = None, None
    _, blocked = check(name, v, img)
    for (bx, by) in blocked:
        x0, y0 = ox - 16 + bx * TILE, oy - 28 + by * TILE
        d.rectangle([x0, y0, x0 + TILE - 1, y0 + TILE - 1], fill=(150, 60, 60, 255))
    for gx in range(tx0, W, TILE):
        d.line([gx, 0, gx, H], fill=(80, 100, 70, 255))
    for gy in range(ty0, H, TILE):
        d.line([0, gy, W, gy], fill=(80, 100, 70, 255))
    bg.alpha_composite(Image.fromarray(img), (pad, pad))
    for x, y, rw, rh in v["solid"]:
        d.rectangle([ox + x, oy + y, ox + x + rw - 1, oy + y + rh - 1], outline=(255, 40, 40, 255))
    x, y, rw, rh = v["select"]
    d.rectangle([ox + x, oy + y, ox + x + rw - 1, oy + y + rh - 1], outline=(255, 230, 40, 255))
    sx, sy = v["sort"]
    d.line([ox - 30, oy + sy, ox + 30, oy + sy], fill=(80, 200, 255, 255))
    d.ellipse([ox - 2, oy - 2, ox + 2, oy + 2], fill=(255, 255, 255, 255))
    return bg.resize((W * scale, H * scale), Image.NEAREST)


def _num(v):
    return ("%d" % v) if float(v).is_integer() else ("%g" % v)


def visual_tres(vid, v, img):
    ax, ay = v["anchor"]
    rects = ", ".join("Rect2(%s, %s, %s, %s)" % tuple(_num(c) for c in r) for r in v["solid"])
    return "\n".join([
        '[gd_resource type="Resource" load_steps=3 format=3]',
        "",
        '[ext_resource type="Script" path="res://scripts/world/data/link_visual.gd" id="1_vis"]',
        '[ext_resource type="Texture2D" path="%s%s.png" id="2_tex"]' % (PARTS_RES, v["image"]),
        "",
        "[resource]",
        'script = ExtResource("1_vis")',
        'visual_id = "%s"' % vid,
        'texture = ExtResource("2_tex")',
        "sprite_offset = Vector2(%s, %s)" % (_num(-ax), _num(-ay)),
        "sort_offset = Vector2(%s, %s)" % tuple(_num(c) for c in v["sort"]),
        "solid_rects = Array[Rect2]([%s])" % rects,
        "select_rect = Rect2(%s, %s, %s, %s)" % tuple(_num(c) for c in v["select"]),
        "fade_when_behind = true",
        "placeholder = false",
        "",
    ])


def link_marker(map_name, marker_id, vid):
    """Põe `link_visual = ExtResource(...)` no marcador do mapa (idempotente); recalcula load_steps."""
    path = os.path.join(MAPS_DIR, map_name + ".tres")
    text = open(path, encoding="utf-8").read()
    ext_id = "vis_" + vid
    line = '[ext_resource type="Resource" path="%s%s.tres" id="%s"]' % (VIS_RES, vid, ext_id)
    if line not in text:
        last = list(re.finditer(r"^\[ext_resource [^\n]*\]$", text, re.M))[-1]
        text = text[:last.end()] + "\n" + line + text[last.end():]
    blocks = re.split(r"(?=^\[sub_resource )", text, flags=re.M)
    found = 0
    for i, b in enumerate(blocks):
        if not b.startswith("[sub_resource ") or not re.search(r'^marker_id = "%s"$' % re.escape(marker_id), b, re.M):
            continue
        found += 1
        b = re.sub(r"^link_visual = [^\n]*\n", "", b, flags=re.M)
        b = re.sub(r"^(clear_radius_tiles = [^\n]*)$", r'link_visual = ExtResource("%s")\n\1' % ext_id, b, count=1,
                   flags=re.M)
        if 'link_visual = ExtResource("%s")' % ext_id not in b:
            raise SystemExit("%s: marcador %s sem clear_radius_tiles" % (map_name, marker_id))
        blocks[i] = b
    if found != 1:
        raise SystemExit("%s: marcador %s achado %d vezes" % (map_name, marker_id, found))
    text = "".join(blocks)
    # ext_resource que nenhum marcador usa mais (trocou de aparência): sai
    for m in re.finditer(r'^\[ext_resource type="Resource" path="%s[^"]+" id="([^"]+)"\]\n' % re.escape(VIS_RES), text,
                         re.M):
        if 'ExtResource("%s")' % m.group(1) not in text:
            text = text.replace(m.group(0), "")
    n = text.count("[ext_resource ") + text.count("[sub_resource ") + 1
    text = re.sub(r"load_steps=\d+", "load_steps=%d" % n, text, count=1)
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)


def main():
    sheet = load_sheet()
    images = cut_all(sheet)
    parts_dir = os.path.join(OUT_DIR, "parts")
    prev_dir = os.path.join(OUT_DIR, "previews")
    os.makedirs(parts_dir, exist_ok=True)
    os.makedirs(prev_dir, exist_ok=True)
    os.makedirs(VIS_DIR, exist_ok=True)
    open(os.path.join(prev_dir, ".gdignore"), "w").close()
    for name, p in images.items():
        Image.fromarray(p["img"]).save(os.path.join(parts_dir, name + ".png"), optimize=True)
    problems = []
    for vid, v in VISUALS.items():
        img = images[v["image"]]["img"]
        pr, blocked = check(vid, v, img)
        problems += pr
        v["blocked_tiles"] = sorted(blocked)
        preview(vid, v, img).save(os.path.join(prev_dir, vid + ".png"))
        with open(os.path.join(VIS_DIR, vid + ".tres"), "w", encoding="utf-8") as f:
            f.write(visual_tres(vid, v, img))
    for pr in problems:
        print("  PROBLEMA:", pr)
    if problems:
        raise SystemExit(1)
    for map_name, marker_id, vid, _ in USES:
        link_marker(map_name, marker_id, vid)
    manifest = {
        "source": "assets/world/user_caves/source/1000057174.png",
        "source_name": "Entradas e saídas de cavernas (1000057174)",
        "rules": "transparência binária (alfa >= 128); redução 1/3 sem filtro: cada pixel novo é um dos pixels do "
                 "bloco 3x3 da folha (pixel_tools.reduce_medoid); sem cor nova",
        "reduction": K,
        "images": {},
        "visuals": {},
    }
    for name, p in images.items():
        manifest["images"][name] = {
            "file": "parts/%s.png" % name, "source_rect": p["rect"], "pixels": p["pixels"],
            "size": [int(p["img"].shape[1]), int(p["img"].shape[0])],
            "used_by": [vid for vid, v in VISUALS.items() if v["image"] == name],
        }
    for vid, v in VISUALS.items():
        manifest["visuals"][vid] = {
            "resource": "data/world/caves/%s.tres" % vid, "image": v["image"], "anchor": list(v["anchor"]),
            "sort_offset": list(v["sort"]), "solid_rects": [list(r) for r in v["solid"]],
            "select_rect": list(v["select"]), "blocked_tiles_from_marker": [list(t) for t in v["blocked_tiles"]],
            "used_by": ["%s: marcador '%s' (%s)" % (m, mid, why) for m, mid, vv, why in USES if vv == vid],
        }
    with open(os.path.join(OUT_DIR, "caves.json"), "w", encoding="utf-8") as f:
        json.dump(manifest, f, ensure_ascii=False, indent=1)
    for name, p in images.items():
        print("%-17s folha %s -> %dx%d" % (name, p["rect"], p["img"].shape[1], p["img"].shape[0]))
    for vid, v in VISUALS.items():
        print("%-23s tiles bloqueados (rel. ao marcador): %s" % (vid, v["blocked_tiles"]))


if __name__ == "__main__":
    main()
