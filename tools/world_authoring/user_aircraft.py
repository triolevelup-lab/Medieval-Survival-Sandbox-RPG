#!/usr/bin/env python3
"""0.10.0: prepara a folha "Destroços de Avião em Pixel Art" (1000057173.png) ENVIADA PELO DONO DO PROJETO e monta
com ela o avião caído do local do acidente (data/world/landmarks/crashed_plane.tres).

Entrada (original, nunca alterado): assets/world/user_aircraft/source/1000057173.png
Saída:
  - assets/world/user_aircraft/parts/<peça>.png  cada componente da folha recortado com OS MESMOS pixels (sem
    redimensionar, sem filtro, sem cor nova), só os pixels dele;
  - assets/world/user_aircraft/aircraft.json      retângulo de origem de cada peça na folha, tamanho, tipo e onde o
    jogo usa (ou por que não usa);
  - assets/world/user_aircraft/previews/          as peças com nome, a montagem (com e sem a colisão desenhada);
  - data/world/landmarks/crashed_plane.tres       o lugar montado com as peças (LAYOUT abaixo), placeholder = false.

Como a folha foi analisada (docs/010_AUDITORIA_E_PLANO.md):
  - sem grade fixa: cada peça é achada pela transparência (componentes ligados de 8 vizinhos);
  - canal alfa: o fundo é transparente; em volta das peças há uma franja vermelha/amarela de alfa 1-31 (sobra da
    remoção do fundo) e uma borda de alfa intermediário. Transparência binária (alfa >= 128, a mesma regra das
    folhas da 0.9.0): a franja some e as cores dos pixels que ficam NÃO mudam. A ferramenta conta os pixels de borda
    ainda avermelhados de cada peça (só o fio vermelho tem, e é o desenho dele);
  - escala nativa: nada é reduzido nem ampliado. Nas peças separadas a fuselagem tem ~115 px de diâmetro, 2,4 vezes
    a altura do jogador (48 px), a proporção de um avião de passageiros de verdade;
  - a ilustração completa (canto de cima/esquerda da folha) é só REFERÊNCIA da composição: não vai para o jogo
    (pedido 8.4: nada da imagem inteira por baixo das peças), e as duas pedrinhas soltas dentro dela vão junto.
Montagem: vista de cima 3/4 como o resto do jogo. O rastro de terra do local do acidente vai para nordeste (o avião
veio de lá): a parte da frente (nariz + cabine aberta, com os assentos à mostra) parou embaixo à esquerda, a
traseira com a cauda quebrou e ficou para trás, em cima à direita, deixando uma passagem entre as duas; as asas
soltas no chão, os motores, assentos, caixas e destroços em volta, e o solo de impacto marcando o rastro.
Partes "de pé" ordenam por Y pelo ponto de apoio (base do desenho) e têm colisão só na faixa da base (o pé), do
formato do desenho; partes deitadas (solo, asas, placas, pedrinhas) vão para a camada do chão, na ordem draw_order.

Uso: python3 tools/world_authoring/user_aircraft.py
"""
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pixel_tools as px  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_DIR = os.path.join(ROOT, "assets", "world", "user_aircraft")
SRC = os.path.join(OUT_DIR, "source", "1000057173.png")
PARTS_RES = "res://assets/world/user_aircraft/parts/"
LANDMARK = os.path.join(ROOT, "data", "world", "landmarks", "crashed_plane.tres")
TILE = 32
# ponto de nascimento da 0.9.0 em relação à origem do avião (marcador crashed_plane (239, 461), início (247, 473)):
# o tile (8, 12) e os pés do jogador nele (world.gd: _cell_to_feet)
SPAWN_TILE_PX = (8 * TILE, 12 * TILE)
SPAWN_FEET = (8 * TILE + 16, 12 * TILE + 24)

# Ilustração completa (referência) e as peças da folha: nome -> ponto no meio do retângulo (pixels da folha).
REFERENCE_POINT = (356, 220)
PIECES = {
    # fuselagem (vista de lado, nariz para a esquerda)
    "fuselagem_nariz": (821, 121), "fuselagem_meio_aberta": (1070, 117), "fuselagem_meio_musgo": (1308, 119),
    "fuselagem_meio_furos": (812, 317), "fuselagem_cabine_aberta": (1070, 318), "fuselagem_traseira_musgo": (1319, 314),
    # asas, aletas e cauda
    "asa_esquerda": (157, 534), "asa_pedaco": (355, 526), "asa_direita": (563, 539), "aleta_a": (735, 502),
    "aleta_b": (933, 503), "deriva_solta": (1070, 545), "cauda": (1300, 531), "painel_a": (781, 589),
    "painel_b": (894, 593),
    # motores
    "motor_inteiro": (104, 695), "motor_danificado": (282, 693), "motor_aberto": (458, 692),
    "motor_destrocado": (626, 692), "motor_lasca": (574, 728),
    # interior
    "assento_simples": (748, 704), "assento_duplo": (859, 706), "assento_triplo": (997, 708),
    "assento_tombado": (1118, 710), "piso_madeira": (1212, 707), "piso_com_assento": (1309, 705), "caixote": (1387, 709),
    # destroços
    "painel_dobrado_a": (63, 814), "painel_dobrado_b": (164, 816), "casco_janela": (254, 813), "casco_curvo": (348, 811),
    "painel_asa": (444, 810), "vigas_madeira": (523, 815), "entulho_a": (602, 816), "viga_torta": (685, 811),
    "moldura_janela": (757, 814), "painel_quebrado": (838, 813), "cabo_escuro": (925, 806), "cabo_vermelho": (925, 825),
    "pedra_a": (988, 818), "pedra_b": (1060, 819), "pedra_grande": (1144, 816), "pedra_dupla": (1228, 822),
    "pedra_c": (1296, 821), "pedrinhas_a": (1352, 818), "pedrinhas_b": (1405, 810),
    "placa_a": (79, 886), "placa_b": (178, 886), "placa_c": (280, 887), "placa_triangulo": (354, 887),
    "placa_d": (440, 885), "placa_e": (526, 888), "lasca_a": (596, 880), "lasca_b": (663, 885),
    "lascas_cruzadas": (741, 886), "pedrinhas_c": (817, 888), "entulho_b": (902, 886), "pedrinha_d": (993, 886),
    "pedrinha_e": (1054, 884), "pedra_d": (1110, 887), "entulho_c": (1192, 886), "tufo_capim": (1286, 888),
    "pedrinha_f": (1347, 884), "pedrinha_g": (1377, 869), "pedrinha_h": (1385, 888),
    # solo de impacto
    "solo_impacto_grande": (264, 1000), "solo_impacto_medio": (623, 995), "solo_impacto_a": (891, 1003),
    "solo_impacto_b": (1133, 1001), "solo_impacto_pequeno": (1322, 1003),
}

# Peças que ficam fora da montagem, com o motivo (vão para o manifesto e para docs/010_ASSETS_PENDENTES.md).
UNUSED = {
    "fuselagem_meio_aberta": "trecho alternativo da fuselagem: com nariz + cabine aberta + traseira + cauda o avião já "
                             "tem ~30 tiles; um trecho a mais passaria do tamanho da clareira do local do acidente",
    "fuselagem_meio_musgo": "trecho alternativo da fuselagem (mesmo motivo)",
    "fuselagem_meio_furos": "trecho alternativo da fuselagem (mesmo motivo)",
    "deriva_solta": "deriva sozinha: a peça 'cauda' já tem a deriva e os estabilizadores; duas derivas no mesmo "
                    "avião ficariam erradas",
}

# Montagem: (peça, x, y, modo, opções). x, y = canto de cima/esquerda do desenho em relação à origem do avião (canto
# de cima/esquerda do tile do marcador). modo "chao" = deitada na camada do chão (desenhada abaixo de tudo, na ordem
# desta lista); "pe" = de pé, ordena por Y pela base. Opções: "foot" = fração da altura usada como pé (colisão),
# "solid" = False (sem colisão) ou lista de retângulos (x, y, w, h) nos pixels do desenho, "fade" = fica
# transparente com o jogador atrás, "id" = nome da parte quando a mesma peça é usada mais de uma vez.
LAYOUT = [
    # solo de impacto ao longo do rastro (de nordeste para sudoeste)
    ("solo_impacto_pequeno", 980, -30, "chao", {}),
    ("solo_impacto_b", 812, 20, "chao", {}),
    ("solo_impacto_a", 610, 96, "chao", {}),
    ("solo_impacto_medio", 296, 172, "chao", {}),
    ("solo_impacto_grande", -200, 236, "chao", {}),
    # asas soltas no chão: a de trás atrás da parte da frente, a da frente na frente da traseira
    ("asa_esquerda", -86, 10, "chao", {"solid": "wing"}),
    ("asa_direita", 410, 290, "chao", {"solid": "wing"}),
    # rastro: aletas, placas, entulho e pedras arrancados no caminho
    ("aleta_a", 880, 96, "chao", {}),
    ("placa_c", 1046, 40, "chao", {}),
    ("lascas_cruzadas", 1090, -6, "chao", {"id": "lascas_cruzadas_rastro"}),
    ("entulho_b", 920, 40, "chao", {}),
    ("pedra_dupla", 1010, -24, "chao", {}),
    ("pedrinha_f", 872, 8, "chao", {}),
    ("pedrinha_h", 1130, 26, "chao", {}),
    ("painel_dobrado_b", 960, 128, "chao", {}),
    ("placa_e", 760, 70, "chao", {}),
    ("pedra_b", 700, 64, "chao", {}),
    ("pedrinhas_b", 600, 70, "chao", {}),
    # quebra da fuselagem: destroços entre a parte da frente e a traseira
    ("vigas_madeira", 470, 160, "chao", {}),
    ("viga_torta", 316, 120, "chao", {}),
    ("placa_b", 520, 214, "chao", {}),
    ("lascas_cruzadas", 300, 300, "chao", {}),
    ("pedrinha_g", 356, 168, "chao", {}),
    ("pedrinha_e", 450, 110, "chao", {}),
    ("lasca_b", 300, 250, "chao", {}),
    ("tufo_capim", 560, 150, "chao", {"id": "tufo_capim_b"}),
    # em volta da asa da frente e do motor caído
    ("painel_b", 700, 280, "chao", {}),
    ("painel_asa", 650, 446, "chao", {}),
    ("cabo_escuro", 560, 386, "chao", {}),
    ("cabo_vermelho", 590, 412, "chao", {}),
    ("pedrinhas_c", 740, 400, "chao", {}),
    ("placa_triangulo", 400, 452, "chao", {}),
    ("moldura_janela", 360, 380, "chao", {}),
    # impacto do nariz: o chão revirado na frente e embaixo da parte da frente
    ("aleta_b", -262, 130, "chao", {}),
    ("entulho_a", -230, 214, "chao", {}),
    ("pedra_a", -246, 280, "chao", {}),
    ("painel_dobrado_a", -270, 340, "chao", {}),
    ("tufo_capim", -70, 206, "chao", {}),
    ("pedrinhas_a", -150, 380, "chao", {}),
    ("placa_a", -150, 420, "chao", {}),
    ("motor_lasca", -60, 446, "chao", {}),
    ("painel_quebrado", 20, 440, "chao", {}),
    ("pedra_c", 120, 400, "chao", {}),
    ("lasca_a", 90, 448, "chao", {}),
    ("pedrinha_d", 40, 500, "chao", {}),
    ("painel_a", 190, 474, "chao", {}),
    ("entulho_c", 180, 530, "chao", {}),
    ("placa_d", 150, 90, "chao", {}),
    ("pedra_d", 560, 470, "chao", {}),
    # fuselagem quebrada (de pé): a traseira e a cauda (presa por trás da ponta da traseira) em cima à direita
    ("motor_inteiro", -24, 80, "pe", {"fade": True, "foot": 0.42}),
    ("fuselagem_nariz", -150, 172, "pe", {"fade": True, "foot": 0.36}),
    ("fuselagem_cabine_aberta", 64, 142, "pe", {"fade": True, "foot": 0.30}),
    ("cauda", 526, 34, "pe", {"fade": True, "foot": 0.24}),
    ("fuselagem_traseira_musgo", 378, 70, "pe", {"fade": True, "foot": 0.36}),
    # motores soltos
    ("motor_danificado", 476, 378, "pe", {"fade": True, "foot": 0.42}),
    ("motor_aberto", 810, 150, "pe", {"fade": True, "foot": 0.42}),
    ("motor_destrocado", -280, 230, "pe", {"foot": 0.35}),
    # interior jogado para fora pela cabine aberta e pela quebra
    ("assento_triplo", 170, 30, "pe", {"foot": 0.30}),
    ("assento_duplo", -40, 370, "pe", {"foot": 0.32}),
    ("assento_simples", 140, 420, "pe", {"foot": 0.30}),
    ("assento_tombado", 316, 426, "pe", {"foot": 0.45}),
    # carga da traseira
    ("piso_madeira", 730, 290, "pe", {"foot": 0.55}),
    ("caixote", 850, 300, "pe", {"foot": 0.55}),
    ("piso_com_assento", 780, 380, "pe", {"foot": 0.55}),
    # pedaços de pé
    ("asa_pedaco", 1010, 110, "pe", {"foot": 0.22}),
    ("casco_janela", 470, -10, "pe", {"foot": 0.35}),
    ("casco_curvo", 300, 40, "pe", {"foot": 0.35}),
    ("pedra_grande", -230, 420, "pe", {"foot": 0.45}),
]


# ------------------------------------------------------------------ recorte

def load_sheet():
    return px.binarize(np.array(Image.open(SRC).convert("RGBA")))


def _label_near(lab, pt, r=14):
    x, y = pt
    best, bd = -1, 1e9
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            yy, xx = y + dy, x + dx
            if 0 <= yy < lab.shape[0] and 0 <= xx < lab.shape[1] and lab[yy, xx] >= 0 and dx * dx + dy * dy < bd:
                best, bd = int(lab[yy, xx]), dx * dx + dy * dy
    return best


def find_pieces(sheet):
    """{nome: {"labels", "rect", "n"}}, a referência e os pontinhos soltos, e a imagem de rótulos."""
    comps, lab = px.components8(sheet[..., 3] > 0)
    info = {k: (n, rect) for n, rect, k in comps}
    ref_label = _label_near(lab, REFERENCE_POINT)
    rx, ry, rw, rh = info[ref_label][1]
    reference = {"labels": [ref_label], "n": info[ref_label][0]}
    pieces = {}
    for name, pt in PIECES.items():
        k = _label_near(lab, pt)
        if k < 0 or k == ref_label:
            raise SystemExit("peça '%s' não encontrada perto de %s" % (name, pt))
        if any(k in p["labels"] for p in pieces.values()):
            raise SystemExit("peça '%s' repetida (mesmo componente de outra)" % name)
        pieces[name] = {"labels": [k], "n": info[k][0]}
    used = {k for p in pieces.values() for k in p["labels"]} | {ref_label}
    loose = []
    for k, (n, (x, y, w, h)) in info.items():
        if k in used:
            continue
        # dentro do retângulo da ilustração completa (com 12 px de folga): faz parte da referência
        if x >= rx - 12 and y >= ry - 12 and x + w <= rx + rw + 12 and y + h <= ry + rh + 12:
            reference["labels"].append(k)
            reference["n"] += n
            continue
        # pontinho solto perto de uma peça (até 16 px): entra nela
        best, bd = None, 1e9
        for name, p in pieces.items():
            px0, py0, pw, ph = _rect(info, p["labels"])
            d = max(0, px0 - (x + w), x - (px0 + pw)) + max(0, py0 - (y + h), y - (py0 + ph))
            if d < bd:
                best, bd = name, d
        if bd <= 16:
            pieces[best]["labels"].append(k)
            pieces[best]["n"] += n
        else:
            loose.append({"rect": [x, y, w, h], "pixels": n})
    for p in pieces.values():
        p["rect"] = _rect(info, p["labels"])
    reference["rect"] = _rect(info, reference["labels"])
    return pieces, reference, loose, lab


def _rect(info, labels):
    rs = [info[k][1] for k in labels]
    x0 = min(r[0] for r in rs)
    y0 = min(r[1] for r in rs)
    x1 = max(r[0] + r[2] for r in rs)
    y1 = max(r[1] + r[3] for r in rs)
    return [x0, y0, x1 - x0, y1 - y0]


def cut(sheet, lab, piece):
    x, y, w, h = piece["rect"]
    crop = sheet[y:y + h, x:x + w].copy()
    mine = np.isin(lab[y:y + h, x:x + w], piece["labels"])
    crop[~mine] = 0
    return crop


def reddish_border(img):
    """Pixels opacos na borda da peça que ainda parecem a franja vermelha (R alto, G e B baixos)."""
    op = img[..., 3] > 0
    pad = np.pad(op, 1)
    border = op & ~(pad[:-2, 1:-1] & pad[2:, 1:-1] & pad[1:-1, :-2] & pad[1:-1, 2:])
    r, g, b = (img[..., i].astype(int) for i in range(3))
    return int((border & (r > 170) & (g < 90) & (b < 90)).sum())


# ------------------------------------------------------------------ montagem

def foot_rects(img, foot):
    """Colisão de uma parte de pé: a faixa de baixo (fração `foot` da altura do desenho), nas colunas em que o desenho
    ocupa ao menos metade da faixa; uma caixa por trecho contínuo de colunas (segue o formato), 3 px para dentro."""
    op = img[..., 3] > 0
    rows = np.nonzero(op.any(1))[0]
    top, bottom = int(rows[0]), int(rows[-1]) + 1
    band = max(6, int(round((bottom - top) * foot)))
    y0 = bottom - band
    cover = op[y0:bottom].sum(0) >= band * 0.5
    out = []
    x = 0
    w = op.shape[1]
    while x < w:
        if not cover[x]:
            x += 1
            continue
        x0 = x
        while x < w and cover[x]:
            x += 1
        if x - x0 >= 12:
            out.append((x0 + 3, y0 + 2, x - x0 - 6, band - 2))
    return out


def wing_rects(img):
    """Colisão de uma asa deitada: 3 faixas horizontais, cada uma nas colunas em que a asa ocupa 60% da faixa (segue o
    formato de triângulo da asa), 4 px para dentro. As pontas finas e a beirada ficam livres."""
    op = img[..., 3] > 0
    rows = np.nonzero(op.any(1))[0]
    top, bottom = int(rows[0]), int(rows[-1]) + 1
    h = bottom - top
    out = []
    for i in range(3):
        y0 = top + int(h * (0.12 + i * 0.26))
        y1 = top + int(h * (0.12 + (i + 1) * 0.26))
        cover = op[y0:y1].sum(0) >= (y1 - y0) * 0.6
        cols = np.nonzero(cover)[0]
        if len(cols) >= 16:
            out.append((int(cols[0]) + 4, y0, int(cols[-1]) - int(cols[0]) - 8, y1 - y0))
    return out


def base_point(img):
    """Ponto de apoio de uma parte de pé: meio das colunas ocupadas nas 4 linhas de baixo, logo abaixo do desenho."""
    op = img[..., 3] > 0
    rows = np.nonzero(op.any(1))[0]
    bottom = int(rows[-1]) + 1
    cols = np.nonzero(op[max(0, bottom - 4):bottom].any(0))[0]
    return (int(cols[0]) + int(cols[-1]) + 1) // 2, bottom


def build_layout(images):
    parts = []
    order = 0
    for name, x, y, mode, opt in LAYOUT:
        img = images[name]
        pid = opt.get("id", name)
        if mode == "chao":
            solid = []
            if opt.get("solid") == "wing":
                solid = wing_rects(img)
            elif isinstance(opt.get("solid"), list):
                solid = opt["solid"]
            parts.append({"id": pid, "piece": name, "flat": True, "position": (x, y), "offset": (0, 0),
                          "solid": solid, "fade": False, "order": order, "img": img})
            order += 1
        else:
            ax, ay = base_point(img)
            solid = [] if opt.get("solid") is False else (opt["solid"] if isinstance(opt.get("solid"), list)
                                                         else foot_rects(img, opt.get("foot", 0.35)))
            parts.append({"id": pid, "piece": name, "flat": False, "position": (x + ax, y + ay), "offset": (-ax, -ay),
                          "solid": [(sx - ax, sy - ay, sw, sh) for sx, sy, sw, sh in solid],
                          "fade": bool(opt.get("fade", False)), "order": 0, "img": img})
    return parts


def solid_world(p):
    bx, by = p["position"]
    if p["flat"]:
        return [(bx + sx, by + sy, sw, sh) for sx, sy, sw, sh in p["solid"]]
    return [(bx + sx, by + sy, sw, sh) for sx, sy, sw, sh in p["solid"]]


def check_layout(parts):
    problems = []
    st = (SPAWN_TILE_PX[0], SPAWN_TILE_PX[1], TILE, TILE)
    feet = SPAWN_FEET
    for p in parts:
        for r in solid_world(p):
            # o tile do início e uma folga de 40 px em volta dos pés ficam livres
            if r[0] < feet[0] + 40 and r[0] + r[2] > feet[0] - 40 and r[1] < feet[1] + 40 and r[1] + r[3] > feet[1] - 40:
                problems.append("%s encosta no início %s" % (p["id"], r))
            if r[0] < st[0] + st[2] and r[0] + r[2] > st[0] and r[1] < st[1] + st[3] and r[1] + r[3] > st[1]:
                problems.append("%s cobre o tile do início" % p["id"])
    return problems


def render(parts, overlay, pad=96):
    boxes = []
    for p in parts:
        h, w = p["img"].shape[:2]
        x0 = p["position"][0] + p["offset"][0]
        y0 = p["position"][1] + p["offset"][1]
        boxes.append((x0, y0, x0 + w, y0 + h))
    bx0 = min(b[0] for b in boxes) - pad
    by0 = min(b[1] for b in boxes) - pad
    bx1 = max(b[2] for b in boxes) + pad
    by1 = max(b[3] for b in boxes) + pad
    canvas = Image.new("RGBA", (bx1 - bx0, by1 - by0), (142, 104, 70, 255))
    d = ImageDraw.Draw(canvas)
    for gx in range((bx0 // TILE) * TILE, bx1, TILE):
        d.line([(gx - bx0, 0), (gx - bx0, by1 - by0)], fill=(132, 96, 64, 255))
    for gy in range((by0 // TILE) * TILE, by1, TILE):
        d.line([(0, gy - by0), (bx1 - bx0, gy - by0)], fill=(132, 96, 64, 255))
    flats = sorted([p for p in parts if p["flat"]], key=lambda p: p["order"])
    ups = sorted([p for p in parts if not p["flat"]], key=lambda p: p["position"][1])
    # jogador no início (retângulo de 16 x 46 acima dos pés), ordenado por Y junto com as partes de pé
    player = {"player": True, "position": SPAWN_FEET}
    seq = flats + sorted(ups + [player], key=lambda p: p["position"][1])
    for p in seq:
        if p.get("player"):
            fx, fy = SPAWN_FEET
            d.rectangle([fx - 8 - bx0, fy - 46 - by0, fx + 8 - bx0, fy - by0], fill=(40, 90, 200, 255))
            continue
        x0 = p["position"][0] + p["offset"][0] - bx0
        y0 = p["position"][1] + p["offset"][1] - by0
        canvas.alpha_composite(Image.fromarray(p["img"]), (x0, y0))
    if overlay:
        ov = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
        od = ImageDraw.Draw(ov)
        for p in parts:
            for r in solid_world(p):
                od.rectangle([r[0] - bx0, r[1] - by0, r[0] + r[2] - bx0 - 1, r[1] + r[3] - by0 - 1],
                             fill=(255, 0, 0, 70), outline=(255, 0, 0, 255))
            if not p["flat"]:
                ax, ay = p["position"]
                od.ellipse([ax - 3 - bx0, ay - 3 - by0, ax + 3 - bx0, ay + 3 - by0], fill=(255, 255, 0, 255))
        od.rectangle([SPAWN_TILE_PX[0] - bx0, SPAWN_TILE_PX[1] - by0, SPAWN_TILE_PX[0] + TILE - 1 - bx0,
                      SPAWN_TILE_PX[1] + TILE - 1 - by0], outline=(0, 255, 255, 255))
        od.rectangle([-bx0, -by0, TILE - 1 - bx0, TILE - 1 - by0], outline=(255, 255, 255, 255))
        canvas.alpha_composite(ov)
    return canvas, (bx0, by0)


# ------------------------------------------------------------------ escrita

def _num(v):
    v = float(v)
    return str(int(v)) if v == int(v) else ("%.3f" % v).rstrip("0").rstrip(".")


def landmark_tres(parts):
    textures = []
    for p in parts:
        if p["piece"] not in textures:
            textures.append(p["piece"])
    lines = ['[gd_resource type="Resource" load_steps=%d format=3]' % (len(textures) + len(parts) + 3), "",
             '[ext_resource type="Script" path="res://scripts/world/data/landmark_definition.gd" id="1_def"]',
             '[ext_resource type="Script" path="res://scripts/world/data/landmark_part.gd" id="2_part"]']
    for i, t in enumerate(textures):
        lines.append('[ext_resource type="Texture2D" path="%s%s.png" id="tex_%d"]' % (PARTS_RES, t, i))
    lines.append("")
    for i, p in enumerate(parts):
        rects = ", ".join("Rect2(%s, %s, %s, %s)" % tuple(_num(v) for v in r) for r in p["solid"])
        lines += ['[sub_resource type="Resource" id="part_%d"]' % i, 'script = ExtResource("2_part")',
                  'part_id = "%s"' % p["id"], 'texture = ExtResource("tex_%d")' % textures.index(p["piece"]),
                  "position = Vector2(%s, %s)" % tuple(_num(v) for v in p["position"]),
                  "sprite_offset = Vector2(%s, %s)" % tuple(_num(v) for v in p["offset"]),
                  "flat = %s" % ("true" if p["flat"] else "false"),
                  "solid_rects = Array[Rect2]([%s])" % rects,
                  "fade_when_behind = %s" % ("true" if p["fade"] else "false"),
                  "draw_order = %d" % p["order"], ""]
    lines += ["[resource]", 'script = ExtResource("1_def")', 'landmark_id = "crashed_plane"',
              'display_name = "Avião caído"', "placeholder = false",
              "parts = Array[Resource]([%s])" % ", ".join('SubResource("part_%d")' % i for i in range(len(parts))), ""]
    return "\n".join(lines)


def contact_sheet(images, pieces, used):
    names = list(PIECES)
    cols, cell_w = 6, 260
    rows = []
    row, rw = [], 0
    for n in names:
        row.append(n)
        if len(row) == cols:
            rows.append(row)
            row = []
    if row:
        rows.append(row)
    heights = [max(images[n].shape[0] for n in r) + 34 for r in rows]
    sheet = Image.new("RGBA", (cols * cell_w, sum(heights) + 10), (48, 48, 48, 255))
    d = ImageDraw.Draw(sheet)
    y = 6
    for r, h in zip(rows, heights):
        for i, n in enumerate(r):
            img = images[n]
            x = i * cell_w + 6
            sheet.alpha_composite(Image.fromarray(img), (x, y + 18))
            col = (255, 255, 120, 255) if n in used else (190, 190, 190, 255)
            d.text((x, y + 2), "%s %dx%d%s" % (n, img.shape[1], img.shape[0], "" if n in used else " (sem uso)"), fill=col)
        y += h
    return sheet


def main():
    sheet = load_sheet()
    pieces, reference, loose, lab = find_pieces(sheet)
    images = {name: cut(sheet, lab, p) for name, p in pieces.items()}
    parts_dir = os.path.join(OUT_DIR, "parts")
    prev_dir = os.path.join(OUT_DIR, "previews")
    os.makedirs(parts_dir, exist_ok=True)
    os.makedirs(prev_dir, exist_ok=True)
    open(os.path.join(prev_dir, ".gdignore"), "w").close()
    halo = {}
    for name, img in images.items():
        Image.fromarray(img).save(os.path.join(parts_dir, name + ".png"), optimize=True)
        halo[name] = reddish_border(img)
    print("%d peças achadas na folha; referência %s (%d px, %d componentes); %d pontinhos soltos fora de peças" % (
        len(pieces), reference["rect"], reference["n"], len(reference["labels"]), len(loose)))
    red = {k: v for k, v in halo.items() if v}
    print("pixels de borda avermelhados por peça (franja que sobrou):", red if red else "nenhum")
    layout_names = {name for name, *_ in LAYOUT}
    missing = [n for n in PIECES if n not in layout_names and n not in UNUSED]
    if missing:
        raise SystemExit("peças sem lugar na montagem e sem motivo em UNUSED: %s" % missing)
    parts = build_layout(images)
    problems = check_layout(parts)
    for pr in problems:
        print("  PROBLEMA:", pr)
    with open(LANDMARK, "w", encoding="utf-8") as f:
        f.write(landmark_tres(parts))
    img, origin = render(parts, True)
    img.save(os.path.join(prev_dir, "montagem_colisao.png"))
    render(parts, False)[0].save(os.path.join(prev_dir, "montagem.png"))
    contact_sheet(images, pieces, layout_names).save(os.path.join(prev_dir, "pecas.png"))
    uses = {}
    for p in parts:
        uses.setdefault(p["piece"], []).append("crashed_plane: parte '%s' (%s%s)" % (
            p["id"], "deitada" if p["flat"] else "de pé", ", com colisão" if p["solid"] else ""))
    manifest = {
        "source": "assets/world/user_aircraft/source/1000057173.png",
        "source_name": "Destroços de Avião em Pixel Art(1).png",
        "rules": "transparência binária (alfa >= 128), pixels copiados sem redimensionar, sem filtro, sem cor nova",
        "reference": {"rect": reference["rect"], "pixels": reference["n"],
                      "use": "só referência da composição (pedido 8.4); não vai para o jogo"},
        "loose_pixels_ignored": loose,
        "pieces": {},
    }
    for name, p in pieces.items():
        manifest["pieces"][name] = {
            "file": "parts/%s.png" % name, "source_rect": p["rect"], "size": [int(images[name].shape[1]),
                                                                              int(images[name].shape[0])],
            "pixels": p["n"], "components": len(p["labels"]), "reddish_border_px": halo[name],
            "used_by": uses.get(name, []), "unused_reason": UNUSED.get(name, ""),
        }
    with open(os.path.join(OUT_DIR, "aircraft.json"), "w", encoding="utf-8") as f:
        json.dump(manifest, f, ensure_ascii=False, indent=1)
    flat = sum(1 for p in parts if p["flat"])
    solids = sum(len(p["solid"]) for p in parts)
    xs = [p["position"][0] + p["offset"][0] for p in parts]
    ys = [p["position"][1] + p["offset"][1] for p in parts]
    xe = [p["position"][0] + p["offset"][0] + p["img"].shape[1] for p in parts]
    ye = [p["position"][1] + p["offset"][1] + p["img"].shape[0] for p in parts]
    print("montagem: %d partes (%d deitadas, %d de pé), %d retângulos de colisão, %d peças usadas de %d; "
          "área %d..%d x %d..%d px (%.1f x %.1f tiles)" % (
              len(parts), flat, len(parts) - flat, solids, len(layout_names), len(PIECES), min(xs), max(xe), min(ys),
              max(ye), (max(xe) - min(xs)) / TILE, (max(ye) - min(ys)) / TILE))
    if problems:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
