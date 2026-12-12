#!/usr/bin/env python3
"""0.10.1: estados da árvore rosa (5) e estágios da pedra rosa (5) enviados pelo dono do projeto.

Entrada (nunca alterada):
  assets/world/user_tree_states/source/1000057182.png  árvore, 5 estados, RGB com fundo branco
  assets/world/user_rock_states/source/1000057183.png  pedra, 5 estágios, RGBA com fundo transparente

Saída (pastas separadas dos originais):
  assets/world/user_tree_states/arvore_rosa_frondosa.png (+ .json manifesto, previews/)
  assets/world/user_rock_states/rocha_rosa_macica.png    (+ .json manifesto, previews/)
  data/world/species/user/arvore_rosa_frondosa.tres e rocha_rosa_macica.tres (espécies novas)

Regras (iguais às da 0.9.0 e 0.10.0): nenhuma cor nova, nenhum filtro, transparência binária.
  - fundo: retirado por LIGAÇÃO COM A BORDA (inundação a partir da borda externa, tolerância FLOOD_TOL sobre a cor do
    fundo medida na borda), não por comparação simples de cor. Na árvore há também buracos de fundo fechados entre os
    galhos (sem ligação com a borda): só saem os grupos de fundo QUASE PURO (tolerância HOLE_TOL) com pelo menos
    HOLE_MIN pixels, crescidos depois até a tolerância da borda (a franja do buraco); os brilhos da copa ficam;
  - alfa binário (>= 128 opaco);
  - redução por medoide (pixel_tools.reduce_medoid): cada pixel novo é um pixel real do bloco;
  - os 5 desenhos de cada objeto são alinhados pelo MESMO ponto (a base do tronco / da pedra), com AtlasTexture de
    margem, para a troca de estado não pular.

Uso: python3 tools/world_authoring/user_states_0101.py
"""
import hashlib
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pixel_tools as px  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SPECIES_DIR = "data/world/species/user/"

FLOOD_TOL = 40      # tolerância da inundação a partir da borda (maior diferença de canal)
HOLE_TOL = 12       # buraco fechado: fundo quase puro
HOLE_MIN = 24       # ... com pelo menos esta área (pixels da imagem recebida)
MIN_PART = 6        # grupos menores que isto (pixels já reduzidos) são sujeira e saem

TREE = {
    "id": "arvore_rosa_frondosa",
    "name": "Árvore Rosa Frondosa",
    "kind": "tree",
    "src": "assets/world/user_tree_states/source/1000057182.png",
    "out_dir": "assets/world/user_tree_states/",
    "k": 3,
    # caixas dos 5 estados na imagem recebida (x0, x1): cada grupo de pixels vai para o estado cuja faixa contém o
    # centro dele (as pétalas soltas também)
    "bands": [(0, 470), (470, 898), (898, 1290), (1290, 1860), (1860, 2216)],
    "states": ["intacta", "primeiro_corte", "muito_danificada", "caida", "toco"],
    "max_hp": 8, "size_class": 3, "loot": "wood_8", "material": "Árvore rosa",
    "footprint_half": 14,   # metade da largura do tronco no chão (px do jogo)
}

ROCK = {
    "id": "rocha_rosa_macica",
    "name": "Rocha Rosa Maciça",
    "kind": "rock",
    "src": "assets/world/user_rock_states/source/1000057183.png",
    "out_dir": "assets/world/user_rock_states/",
    "k": 6,
    "bands": [(0, 466), (466, 884), (884, 1304), (1304, 1724), (1724, 2172)],
    "states": ["intacta", "rachada", "quebrada", "muito_quebrada", "restos"],
    "max_hp": 4, "size_class": 1, "loot": "stone_2", "material": "Pedra",
}


def _rel(path):
    return os.path.join(ROOT, path)


def _sha256(path):
    with open(path, "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()


def _num(v):
    v = float(v)
    return str(int(v)) if v == int(v) else ("%.6f" % v).rstrip("0").rstrip(".")


def _rect(r):
    return "Rect2(%s)" % ", ".join(_num(v) for v in r)


def _border(mask_shape):
    seed = np.zeros(mask_shape, bool)
    seed[0, :] = seed[-1, :] = seed[:, 0] = seed[:, -1] = True
    return seed


def clean_white(path):
    """RGB com fundo claro -> RGBA com o fundo retirado (borda + buracos fechados). Devolve também as contagens."""
    rgb = np.asarray(Image.open(path).convert("RGB")).astype(np.int64)
    h, w = rgb.shape[:2]
    edge = np.concatenate([rgb[0], rgb[-1], rgb[:, 0], rgb[:, -1]])
    vals, counts = np.unique(edge.reshape(-1, 3), axis=0, return_counts=True)
    bg = vals[counts.argmax()]
    diff = np.abs(rgb - bg).max(-1)
    outer = px.flood(_border((h, w)) & (diff <= FLOOD_TOL), diff <= FLOOD_TOL)
    near = (diff <= HOLE_TOL) & ~outer
    comps, lab = px.components8(near)
    core = np.zeros((h, w), bool)
    holes = []
    for n, r, k in comps:
        if n >= HOLE_MIN:
            core |= lab == k
            holes.append({"pixels": int(n), "rect": list(r)})
    hole = px.flood(core, (diff <= FLOOD_TOL) & ~outer)
    out = np.zeros((h, w, 4), np.uint8)
    out[..., :3] = rgb.astype(np.uint8)
    out[..., 3] = 255
    out[outer | hole] = 0
    notes = {"background_rgb": [int(v) for v in bg], "flood_tolerance": FLOOD_TOL,
             "outer_background_px": int(outer.sum()), "enclosed_holes_removed": len(holes),
             "enclosed_hole_px": int(hole.sum()), "hole_rule": "fundo quase puro (tol %d) com >= %d px, crescido até "
                                                               "a tolerância %d" % (HOLE_TOL, HOLE_MIN, FLOOD_TOL),
             "largest_holes": sorted(holes, key=lambda o: -o["pixels"])[:6]}
    return out, notes


def clean_alpha(path):
    a = np.asarray(Image.open(path).convert("RGBA")).copy()
    levels = int(len(np.unique(a[..., 3])))
    a = px.binarize(a)
    # o fundo já é transparente: só os grupos ligados à borda contariam como fundo, e não há nenhum opaco lá
    notes = {"alpha_levels_received": levels, "alpha_rule": "binária (>= 128 opaco)",
             "opaque_on_border_px": int((a[..., 3] > 0)[_border(a.shape[:2])].sum())}
    return a, notes


def split_states(red, cfg):
    """Grupos de pixels (8 vizinhos) da imagem reduzida -> estado pela faixa (x) que contém o centro do grupo."""
    k = cfg["k"]
    op = red[..., 3] > 0
    comps, lab = px.components8(op)
    bands = [(x0 / k, x1 / k) for x0, x1 in cfg["bands"]]
    masks = [np.zeros(op.shape, bool) for _ in bands]
    dropped = 0
    for n, (x, y, w, h), key in comps:
        if n < MIN_PART:
            dropped += n
            continue
        cx = x + w / 2.0
        i = next((j for j, (b0, b1) in enumerate(bands) if b0 <= cx < b1), None)
        if i is None:
            i = int(np.argmin([min(abs(cx - b0), abs(cx - b1)) for b0, b1 in bands]))
        masks[i] |= lab == key
    crops = []
    for m in masks:
        ys, xs = np.nonzero(m)
        x0, x1, y0, y1 = int(xs.min()), int(xs.max()) + 1, int(ys.min()), int(ys.max()) + 1
        c = red[y0:y1, x0:x1].copy()
        c[~m[y0:y1, x0:x1]] = 0
        crops.append((c, [x0, y0, x1 - x0, y1 - y0]))
    return crops, dropped


def _brown(img):
    r, g, b = (img[..., i].astype(int) for i in range(3))
    return (img[..., 3] > 0) & (r > b + 10) & (g > b - 5) & (r - b < 140) & (b < g + 8)


def _pink(img):
    r, g, b = (img[..., i].astype(int) for i in range(3))
    return (img[..., 3] > 0) & (b > g + 12) & (r > g + 40)


def _ground_y(op):
    rows = np.nonzero(op.sum(axis=1) >= 3)[0]
    return int(rows.max())


def tree_anchor(img, fallen=False):
    """Ponto do chão: x = mediana do tronco (marrom) nas linhas de baixo; y = a linha do chão menos 2 px.
    Na caída, só o toco que ficou de pé (as 40 % de colunas da esquerda) conta."""
    op = img[..., 3] > 0
    br = _brown(img)
    if fallen:
        cut = int(img.shape[1] * 0.4)
        br[:, cut:] = False
    gy = _ground_y(op)
    rows = np.nonzero(br.any(axis=1))[0]
    by = int(rows.max())
    band = br[max(0, by - 12):by + 1]
    ys, xs = np.nonzero(band)
    return [int(np.median(xs)), gy - 2]


def rock_anchor(img):
    op = img[..., 3] > 0
    gy = _ground_y(op)
    ys, xs = np.nonzero(op[max(0, gy - 6):gy + 1])
    return [int((xs.min() + xs.max() + 1) // 2), gy - 2]


def rock_body(img):
    """A pedra (cinza arroxeado) sem os tufos rosa da base."""
    r, g = img[..., 0].astype(int), img[..., 1].astype(int)
    return (img[..., 3] > 0) & (r - g < 100) & ~_pink(img)


def pack_row(crops, pad=2):
    w = sum(c.shape[1] for c in crops) + pad * (len(crops) + 1)
    h = max(c.shape[0] for c in crops) + 2 * pad
    atlas = np.zeros((h, w, 4), np.uint8)
    pos, x = [], pad
    for c in crops:
        atlas[pad:pad + c.shape[0], x:x + c.shape[1]] = c
        pos.append((x, pad))
        x += c.shape[1] + pad
    return atlas, pos


def frame(crops, anchors):
    """Moldura comum: todos os desenhos com o ponto de apoio no mesmo lugar."""
    left = max(a[0] for a in anchors)
    top = max(a[1] for a in anchors)
    right = max(c.shape[1] - a[0] for c, a in zip(crops, anchors))
    bottom = max(c.shape[0] - a[1] for c, a in zip(crops, anchors))
    return left, top, left + right, top + bottom


def _top_colors(img, mask, n):
    cols = img[mask][:, :3]
    if cols.size == 0:
        return []
    vals, counts = np.unique(cols, axis=0, return_counts=True)
    return [tuple(int(c) for c in vals[i]) for i in np.argsort(-counts)[:n]]


def build(cfg):
    src = _rel(cfg["src"])
    if cfg["kind"] == "tree":
        clean, notes = clean_white(src)
    else:
        clean, notes = clean_alpha(src)
    red, _idx = px.reduce_medoid(clean, cfg["k"])
    red = px.binarize(red)
    parts, dropped = split_states(red, cfg)
    crops = [p[0] for p in parts]
    if cfg["kind"] == "tree":
        anchors = [tree_anchor(c, fallen=(i == 3)) for i, c in enumerate(crops)]
    else:
        anchors = [rock_anchor(c) for c in crops]
    left, top, fw, fh = frame(crops, anchors)
    atlas, pos = pack_row(crops)
    out_png = cfg["out_dir"] + cfg["id"] + ".png"
    os.makedirs(_rel(cfg["out_dir"]), exist_ok=True)
    Image.fromarray(atlas).save(_rel(out_png), optimize=True)
    states = []
    for i, (c, a, (x, y)) in enumerate(zip(crops, anchors, pos)):
        h, w = c.shape[:2]
        ml, mt = left - a[0], top - a[1]
        st = {"name": cfg["states"][i], "region": [x, y, w, h], "margin": [ml, mt, fw - w, fh - h],
              "anchor_in_crop": a, "size": [w, h], "reduced_rect": parts[i][1],
              "source_rect": [parts[i][1][0] * cfg["k"], parts[i][1][1] * cfg["k"], w * cfg["k"], h * cfg["k"]]}
        # retângulos relativos ao ponto de apoio (origem do nó)
        op = c[..., 3] > 0
        ys, xs = np.nonzero(op)
        st["select"] = [int(xs.min()) - a[0], int(ys.min()) - a[1], int(xs.max() - xs.min() + 1),
                        int(ys.max() - ys.min() + 1)]
        if cfg["kind"] == "rock":
            # chão = colunas com pedra de verdade (>= 3 px) nas 40 % de baixo; pedrinhas soltas não contam. Cada
            # estágio fica dentro do anterior: a colisão só encolhe (pedido: "a colisão diminui a cada estágio")
            body = rock_body(c)
            low = body.copy()
            low[: int(h * 0.6)] = False
            lx = np.nonzero(low.sum(0) >= 3)[0]
            if lx.size == 0:
                lx = np.nonzero(body.any(0))[0]
            fy = max(6, int(round(h * 0.4)))
            fp = [int(lx.min()) - a[0], -fy + 3, int(lx.max() - lx.min() + 1), fy]
            if states and "footprint" in states[-1]:
                pv = states[-1]["footprint"]
                x0, x1 = max(fp[0], pv[0]), min(fp[0] + fp[2], pv[0] + pv[2])
                y0, y1 = max(fp[1], pv[1]), min(fp[1] + fp[3], pv[1] + pv[3])
                if (x1 - x0, y1 - y0) == (pv[2], pv[3]):      # igual ao anterior: tira 1 px de cada lado
                    x0, x1 = x0 + 1, x1 - 1
                fp = [x0, y0, x1 - x0, y1 - y0]
            st["footprint"] = fp
        states.append(st)
    chips = []
    if cfg["kind"] == "tree":
        chips = _top_colors(crops[0], _brown(crops[0]), 2) + _top_colors(crops[0], _pink(crops[0]), 2)
        half = cfg["footprint_half"]
        footprint = [-half, -7, 2 * half, 8]
    else:
        chips = _top_colors(crops[0], rock_body(crops[0]), 3)
        footprint = states[0]["footprint"]
    man = {
        "id": cfg["id"], "name": cfg["name"], "kind": cfg["kind"],
        "source": os.path.relpath(src, _rel(cfg["out_dir"])).replace(os.sep, "/"),
        "source_sha256": _sha256(src),
        "source_size": list(Image.open(src).size),
        "scale": "1/%d por medoide (cada pixel novo é um pixel da imagem recebida; nenhuma cor nova; sem filtro)"
                 % cfg["k"],
        "alpha": "binária (>= 128 opaco)",
        "background": notes,
        "dropped_small_px": int(dropped),
        "atlas": out_png, "atlas_size": [int(atlas.shape[1]), int(atlas.shape[0])],
        "frame": {"size": [fw, fh], "origin": [left, top],
                  "sprite_offset": [-left, -top]},
        "states": states,
        "footprint": footprint,
        "chip_colors": [list(c) for c in chips],
        "game": {"max_hp": cfg["max_hp"], "size_class": cfg["size_class"], "loot": cfg["loot"]},
    }
    with open(_rel(cfg["out_dir"] + cfg["id"] + ".json"), "w", encoding="utf-8") as f:
        json.dump(man, f, ensure_ascii=False, indent=1)
    previews(cfg, crops, anchors, man)
    return man


def previews(cfg, crops, anchors, man):
    d = _rel(cfg["out_dir"] + "previews/")
    os.makedirs(d, exist_ok=True)
    gi = os.path.join(d, ".gdignore")
    if not os.path.exists(gi):
        open(gi, "w").close()
    fw, fh = man["frame"]["size"]
    left, top = man["frame"]["origin"]
    scale = 3 if cfg["kind"] == "tree" else 5
    pad = 6
    W = (fw + pad) * len(crops) + pad
    img = Image.new("RGBA", (W, fh + 2 * pad), (86, 120, 70, 255))
    dr = ImageDraw.Draw(img)
    for i, (c, st) in enumerate(zip(crops, man["states"])):
        ox = pad + i * (fw + pad)
        ml, mt = st["margin"][0], st["margin"][1]
        img.alpha_composite(Image.fromarray(c), (ox + ml, pad + mt))
        ax, ay = ox + left, pad + top
        if "footprint" in st and i < 4:
            fx, fy, fw2, fh2 = st["footprint"]
            dr.rectangle((ax + fx, ay + fy, ax + fx + fw2 - 1, ay + fy + fh2 - 1), outline=(255, 230, 40, 255))
        elif cfg["kind"] == "tree" and i < 3:
            fx, fy, fw2, fh2 = man["footprint"]
            dr.rectangle((ax + fx, ay + fy, ax + fx + fw2 - 1, ay + fy + fh2 - 1), outline=(255, 230, 40, 255))
        dr.line((ax - 3, ay, ax + 3, ay), fill=(255, 0, 0, 255))
        dr.line((ax, ay - 3, ax, ay + 3), fill=(255, 0, 0, 255))
    img = img.resize((img.width * scale, img.height * scale), Image.NEAREST)
    img.save(os.path.join(d, "estados_%dx.png" % scale))
    # lado a lado com o personagem para conferir a escala (quadro parado do player01, mesma escala do jogo)
    pl = _player_frame()
    if pl is not None:
        c0 = crops[0]
        h = max(c0.shape[0], pl.shape[0]) + 8
        cmp_img = Image.new("RGBA", (c0.shape[1] + pl.shape[1] + 24, h), (86, 120, 70, 255))
        cmp_img.alpha_composite(Image.fromarray(c0), (4, h - 4 - c0.shape[0]))
        cmp_img.alpha_composite(Image.fromarray(pl), (c0.shape[1] + 16, h - 4 - pl.shape[0]))
        cmp_img.resize((cmp_img.width * 3, cmp_img.height * 3), Image.NEAREST).save(
            os.path.join(d, "escala_com_personagem_3x.png"))


def _player_frame():
    """O personagem aparece na escala 0,5 da folha dele (176 x 152 por quadro): 1º quadro parado, reduzido a 1/2."""
    path = _rel("assets/characters/player01/base/character_base_idle_4dir_176x152.png")
    if not os.path.exists(path):
        return None
    a = np.asarray(Image.open(path).convert("RGBA"))[0:152, 0:176]
    rows = np.nonzero((a[..., 3] > 0).any(1))[0]
    cols = np.nonzero((a[..., 3] > 0).any(0))[0]
    sub = np.ascontiguousarray(a[rows.min():rows.max() + 1, cols.min():cols.max() + 1])
    return px.half_medoid(sub)


def species_tres(man):
    cfg = TREE if man["kind"] == "tree" else ROCK
    tree = man["kind"] == "tree"
    res_png = "res://" + man["atlas"]
    ext = ['[ext_resource type="Script" path="res://scripts/data/resource_node_data.gd" id="1_script"]',
           '[ext_resource type="Texture2D" path="%s" id="2_tex"]' % res_png,
           '[ext_resource type="Resource" path="res://data/world/loot/%s.tres" id="3_loot"]' % cfg["loot"]]
    sub = []
    for i, st in enumerate(man["states"]):
        sub += ['[sub_resource type="AtlasTexture" id="AtlasTexture_s%d"]' % i,
                'atlas = ExtResource("2_tex")',
                "region = %s" % _rect(st["region"]),
                "margin = %s" % _rect(st["margin"]),
                "filter_clip = true", ""]
    ox, oy = man["frame"]["sprite_offset"]
    chips = ", ".join("%s, %s, %s, 1" % tuple(_num(round(c / 255.0, 6)) for c in col) for col in man["chip_colors"])
    if tree:
        live = [0, 1, 2]
        stage_tex = ", ".join('SubResource("AtlasTexture_s%d")' % i for i in live)
        footprints = "Array[Rect2]([])"
        selects = "Array[Rect2]([%s])" % ", ".join(_rect(man["states"][i]["select"]) for i in live)
        falling = 'falling_texture = SubResource("AtlasTexture_s3")'
        exhausted = 'SubResource("AtlasTexture_s4")'
    else:
        live = [0, 1, 2, 3]
        stage_tex = ", ".join('SubResource("AtlasTexture_s%d")' % i for i in live)
        footprints = "Array[Rect2]([%s])" % ", ".join(_rect(man["states"][i]["footprint"]) for i in live)
        selects = "Array[Rect2]([%s])" % ", ".join(_rect(man["states"][i]["select"]) for i in live)
        falling = None
        exhausted = 'SubResource("AtlasTexture_s4")'
    body = [
        'script = ExtResource("1_script")',
        'resource_id = "%s"' % cfg["id"],
        'display_name = "%s"' % cfg["name"],
        "max_hp = %d" % cfg["max_hp"],
        "damaged_below_fraction = 0.67",
        "required_tool = %d" % (1 if tree else 2),
        "min_tool_power = 1",
        'reward_table = ExtResource("3_loot")',
        'texture_healthy = SubResource("AtlasTexture_s0")',
        'texture_damaged = SubResource("AtlasTexture_s%d")' % (2 if tree else 3),
        "texture_exhausted = %s" % exhausted,
        "sprite_offset = Vector2(%s, %s)" % (_num(ox), _num(oy)),
        "exhaust_effect = %d" % (1 if tree else 2),
        "chip_colors = PackedColorArray(%s)" % chips,
        'hit_fx = "%s"' % ("chop" if tree else "spark"),
        "exhausted_collision_size = Vector2(0, 0)",
        "select_rect = %s" % _rect(man["states"][0]["select"]),
        "footprint_rect = %s" % _rect(man["footprint"]),
        "category = %d" % (0 if tree else 1),
        "size_class = %d" % cfg["size_class"],
        'material_label = "%s"' % cfg["material"],
        "canopy_fade = true",
        "placeholder = false",
        "stage_textures = Array[Texture2D]([%s])" % stage_tex,
        "stage_footprints = %s" % footprints,
        "stage_select_rects = %s" % selects,
    ]
    if falling:
        body.append(falling)
        # 0.10.1: a queda desta espécie é uma dissolução curta entre os desenhos enviados (sem girar a imagem)
        body.append("fall_blend_seconds = 0.22")
    body += ["respawn_enabled = false", "respawn_seconds = 300.0"]
    steps = len(ext) + len(man["states"]) + 1
    return "\n".join(['[gd_resource type="Resource" load_steps=%d format=3]' % steps, ""] + ext + [""] + sub +
                     ["[resource]"] + body) + "\n"


def _write_text(path, text):
    full = _rel(path)
    old = open(full, encoding="utf-8").read() if os.path.exists(full) else None
    if old != text:
        with open(full, "w", encoding="utf-8") as f:
            f.write(text)


def main():
    import habitats
    for cfg in (TREE, ROCK):
        man = build(cfg)
        path = SPECIES_DIR + cfg["id"] + ".tres"
        _write_text(path, species_tres(man))
        rows = habitats.EXTRA_TREES if cfg["kind"] == "tree" else habitats.EXTRA_ROCKS
        if cfg["id"] in rows:
            habitats.write_species(path, rows[cfg["id"]][2], rows[cfg["id"]][1])
        print("%s: %d estados, moldura %s, atlas %s, origem %s; fundo: %s" % (
            cfg["id"], len(man["states"]), man["frame"]["size"], man["atlas_size"], man["frame"]["origin"],
            {k: v for k, v in man["background"].items() if k != "largest_holes"}))
        for st in man["states"]:
            print("   %-16s %3dx%-3d select %s%s" % (st["name"], st["size"][0], st["size"][1], st["select"],
                                                    ("  chão %s" % st["footprint"]) if "footprint" in st else ""))


if __name__ == "__main__":
    main()
