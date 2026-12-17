#!/usr/bin/env python3
"""0.10.1: águas azul e dourada animadas (4 quadros) com as imagens enviadas pelo dono do projeto.

Entrada (nunca alterada), assets/world/user_water/source/:
  1000057188.png  água azul      -> shallow_water         (cor média (15,131,202), a mais perto da rasa provisória)
  1000057187.png  água azul (2ª) -> deep_water            (cor média (3,58,106), a mais perto da funda provisória)
  1000057184.png  água dourada   -> golden_shallow_water  (cor média (238,160,7))
  1000057185.png  água dourada 2 -> golden_deep_water     (cor média (152,77,3))
  (1000057186.png, bordas floridas: etapa 5, tools/world_authoring/user_water_0101.py --borders)

Saída: assets/world/user_water/<terreno>.png (+ manifesto user_water.json e previews/), e os 4 .tres de terreno com
os MESMOS ids, cores no mapa, prioridades, profundidade e bloqueio (só as imagens e o formato mudam).

Método (nenhuma cor nova, nenhum filtro):
  1. cada folha tem 4 quadros lado a lado; o miolo de cada quadro (sem os "calombos" da borda) é achado pela
     cobertura das linhas e colunas; os centros dos 4 quadros são ajustados numa reta (espaçamento regular) e o
     MESMO retângulo em volta de cada centro é recortado (quadros registrados: as linhas não tremem de lugar);
  2. o recorte é reduzido a 1/5 por medoide (cada pixel novo é um pixel real da imagem). 1/5 porque a rede de
     linhas da arte (medida por autocorrelação: vetores ~(166,-74) e ~(152,72) px na imagem recebida) se repete a
     cada ~318 px na horizontal; reduzida a 1/5, ~64 px = 2 tiles. Assim as linhas quase se encontram sozinhas na
     emenda. Com 1/3 a rede ficava com ~106 px, longe de qualquer múltiplo de 32, e as emendas apareciam;
  3. os quadros enviados NÃO se repetem sozinhos (as bordas opostas não combinam, medido): cada quadro vira um
     bloco de 64 x 64 px (2 x 2 tiles) que se repete, com um corte de custo mínimo em cada sentido (como
     pixel_tools.wrap_both); o corte é de cada quadro (os 4 desenhos são bem diferentes entre si); a sobra do
     corte e o lugar do bloco no recorte são os mesmos nos 4 quadros, escolhidos pelo menor custo somado.
     Limite conhecido: a rede da arte se repete a cada ~29 px na vertical (64 não é múltiplo), então a emenda
     horizontal sempre corta algumas linhas com 2-6 px de desvio; e o fundo escuro tem um degradê de 1-3 níveis
     que às vezes aparece como um degrau suave na emenda. Testado e descartado (docs/0101_ASSETS.md): corte
     ponderado pelo gradiente (cria "ganchos" de luz), variações sorteadas do miolo (quebra a rede), bloco de
     64 x 32 (deforma as células);
  4. cada tile do mapa usa a peça da sua posição (gx mod 2, gy mod 2): a superfície continua entre tiles e chunks,
     e todos os tiles trocam de quadro juntos (animação do TileSet do Godot, sem script por tile);
  5. bordas da grade dupla (raso sobre fundo, raso dourado sobre fundo dourado e sobre a estrada rosa): a MESMA
     peça de posição recortada pela forma de borda da 0.10.0 (generate_placeholders.corner_field), sem o contorno
     escuro das provisórias (que seria cor nova).

Formato da imagem (TerrainDefinition.pattern_size = 2):
  com bordas (pattern_edges): por quadro um bloco de 16 x 4 tiles; linha = posição p (py * 2 + px),
    coluna = máscara (1-14), coluna 15 = tile cheio da posição. Quadros empilhados: frame_offset (0, 4).
  sem bordas (as duas águas fundas: no mapa elas nunca ficam POR CIMA de um terreno de prioridade menor, conferido
    por needed_edges() a cada execução): por quadro 2 x 2 tiles, frame_offset (0, 2).

Uso: python3 tools/world_authoring/user_water_0101.py
"""
import hashlib
import json
import os
import re
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pixel_tools as px  # noqa: E402
import generate_placeholders as gp  # noqa: E402  (só a forma das bordas: corner_field)

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = "assets/world/user_water/"
SRC = OUT + "source/"
T = 32
P = 2               # lado do bloco sem emenda, em tiles (2 x 2 tiles = 64 px: com a redução 1/5 a rede de linhas da arte
                    # se repete a cada ~64 px na horizontal e ~58 px na vertical, então as linhas quase se encontram sozinhas)
K = 5               # redução 1/5 por medoide (escolhida pelo período da rede de linhas; ver docs/0101_ASSETS.md)
OVERLAPS = (12, 16, 24)  # sobras testadas para o corte mínimo (px já reduzidos; a maior cabe inteira no recorte)
FPS = 3.0           # velocidade central (o pedido usa 3 quadros por segundo como referência)

WATERS = [
    # terreno, imagem, tem bordas?
    ("shallow_water", "1000057188.png", True),
    ("deep_water", "1000057187.png", False),
    ("golden_shallow_water", "1000057184.png", True),
    ("golden_deep_water", "1000057185.png", False),
]


def _rel(p):
    return os.path.join(ROOT, p)


def _sha256(path):
    with open(path, "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()


def load_rgba(path):
    a = np.asarray(Image.open(path).convert("RGBA")).copy()
    if a[..., 3].min() < 255:
        op = a[..., 3] >= 128
    else:
        op = a[..., :3].max(-1) > 24          # fundo preto
    return a, op


def frame_boxes(op):
    """Miolo de cada um dos 4 quadros: colunas/linhas com >= 90 % de pixels de água (os calombos ficam de fora)."""
    h, w = op.shape
    colcov = op.mean(0)
    cols = colcov > 0.5
    runs, x = [], 0
    while x < w:
        if cols[x]:
            x1 = x
            while x1 < w and cols[x1]:
                x1 += 1
            if x1 - x > 200:
                runs.append((x, x1))
            x = x1
        else:
            x += 1
    if len(runs) != 4:
        raise SystemExit("esperava 4 quadros, achei %d" % len(runs))
    boxes = []
    for x0, x1 in runs:
        sub = op[:, x0:x1]
        rows = np.nonzero(sub.mean(1) > 0.8)[0]
        cc = np.nonzero(sub[rows.min():rows.max() + 1].mean(0) > 0.9)[0]
        cx0, cx1 = x0 + int(cc.min()), x0 + int(cc.max()) + 1
        rr = np.nonzero(op[:, cx0:cx1].mean(1) > 0.9)[0]
        boxes.append((cx0, int(rr.min()), cx1, int(rr.max()) + 1))
    return boxes


def registered_centers(boxes):
    """Centros ajustados numa reta (x) e na média (y): os quadros foram desenhados com espaçamento regular."""
    cx = np.array([(b[0] + b[2]) / 2.0 for b in boxes])
    cy = np.array([(b[1] + b[3]) / 2.0 for b in boxes])
    f = np.arange(4)
    d, a = np.polyfit(f, cx, 1)
    fitted = a + d * f
    return [(float(fitted[i]), float(cy.mean())) for i in range(4)], float(d), [float(v) for v in cx - fitted]


BIG = 10 ** 12


def _sq(a, b):
    d = a[..., :3].astype(np.int64) - b[..., :3].astype(np.int64)
    return (d * d).sum(-1)


def _seam_join(t, alt, size, ov):
    """t = as colunas do bloco (linhas x size), alt = as `ov` colunas que vêm logo ANTES dele na imagem. Corte de
    custo mínimo (diferença ao quadrado) nas últimas `ov` colunas: à direita do corte, os pixels passam a ser os de
    alt, então a última coluna emenda com a primeira. O corte nunca usa pixel de fundo (entalhes da borda do quadro)."""
    over = t[:, size - ov:]
    cost = _sq(over, alt)
    a_ok = np.flip(np.cumprod(np.flip(alt[..., 3] > 0, 1), 1), 1).astype(bool)
    t_ok = np.cumprod(over[..., 3] > 0, 1).astype(bool)
    t_ok = np.concatenate([np.ones((t.shape[0], 1), bool), t_ok[:, :-1]], 1) & (t[:, :size - ov, 3] > 0).all(1)[:, None]
    cost[~(a_ok & t_ok)] = BIG
    path, c = px.seam_vertical(cost)
    out = t.copy()
    for y in range(t.shape[0]):
        out[y, size - ov + path[y]:] = alt[y, path[y]:]
    return out, float(c)


def wrap_frame(region, x0, y0, size, ovx, ovy):
    """Bloco size x size que se repete sem emenda nos dois sentidos (a mesma ideia de pixel_tools.wrap_both, com
    sobras diferentes na horizontal e na vertical e sem usar pixels de fundo)."""
    tall = region[y0 - ovy:y0 + size]
    t, c1 = _seam_join(tall[:, x0:x0 + size], tall[:, x0 - ovx:x0], size, ovx)
    body = np.ascontiguousarray(t[ovy:].transpose(1, 0, 2))
    alt = np.ascontiguousarray(t[:ovy].transpose(1, 0, 2))
    o, c2 = _seam_join(body, alt, size, ovy)
    return np.ascontiguousarray(o.transpose(1, 0, 2)), c1 + c2


def water_blocks(tid, fname):
    src = _rel(SRC + fname)
    a, op = load_rgba(src)
    a[..., 3] = 255
    boxes = frame_boxes(op)
    centers, spacing, residual = registered_centers(boxes)
    # o mesmo retângulo (o menor miolo) em volta do centro registrado de cada quadro; os pixels de fundo dos
    # entalhes da borda ficam transparentes e o corte nunca passa por eles
    a[..., 3] = np.where(op, 255, 0)
    cw = min(b[2] - b[0] for b in boxes) // K * K
    ch = min(b[3] - b[1] for b in boxes) // K * K
    origins = []
    for (cx, cy), b in zip(centers, boxes):
        origins.append([min(max(int(round(cx - cw / 2.0)), b[0]), b[2] - cw), min(max(int(round(cy - ch / 2.0)), b[1]), b[3] - ch)])
    regions = [px.reduce_medoid(a[y0:y0 + ch, x0:x0 + cw], K)[0] for x0, y0 in origins]
    rh, rw = regions[0].shape[:2]
    size = P * T
    best = None
    # busca: sobra do corte (cada sentido) e lugar do bloco no recorte; fica o menor custo somado dos 4 quadros
    for ovx in sorted({min(v, rw - size) for v in OVERLAPS}):
        for ovy in sorted({min(v, rh - size) for v in OVERLAPS}):
            for oy in range(ovy, rh - size + 1):
                for ox in range(ovx, rw - size + 1):
                    res = [wrap_frame(r, ox, oy, size, ovx, ovy) for r in regions]
                    if any((b[..., 3] == 0).any() for b, _ in res):
                        continue
                    cost = sum(c for _, c in res)
                    if best is None or cost < best[0]:
                        best = (cost, ox, oy, ovx, ovy, res)
    if best is None:
        raise SystemExit("%s: nenhum recorte sem fundo" % fname)
    cost, ox, oy, ovx, ovy, res = best
    blocks = [b for b, _ in res]
    info = {"source": "source/" + fname, "source_sha256": _sha256(src), "source_size": [int(a.shape[1]), int(a.shape[0])],
            "frame_inner_boxes": [list(map(int, b)) for b in boxes], "frame_spacing_px": round(spacing, 2),
            "center_residuals_px": [round(v, 2) for v in residual],
            "crop_size_px": [cw, ch], "crop_origins": origins,
            "reduced_size": [rw, rh], "block_origin_in_reduced": [ox, oy], "overlap_px": [ovx, ovy],
            "seam_cost_per_frame": [round(c) for _, c in res], "seam_cost": round(cost, 1)}
    return blocks, info


def piece(block, p):
    pxi, pyi = p % P, p // P
    return block[pyi * T:(pyi + 1) * T, pxi * T:(pxi + 1) * T]


def edge_tile(full, mask):
    inside = gp.corner_field(mask) > 0.5
    out = np.zeros_like(full)
    out[inside] = full[inside]
    return out


def build_atlas(blocks, edges):
    if edges:
        n = P * P
        atlas = np.zeros((n * T * 4, 16 * T, 4), np.uint8)
        for f, blk in enumerate(blocks):
            for p in range(P * P):
                full = piece(blk, p)
                y = (f * n + p) * T
                for m in range(1, 15):
                    atlas[y:y + T, m * T:(m + 1) * T] = edge_tile(full, m)
                atlas[y:y + T, 15 * T:16 * T] = full
        full_tiles = [(15, p) for p in range(P * P)]
        offset = (0, n)
    else:
        atlas = np.zeros((P * T * 4, P * T, 4), np.uint8)
        for f, blk in enumerate(blocks):
            atlas[f * P * T:(f + 1) * P * T] = blk
        full_tiles = [(p % P, p // P) for p in range(P * P)]
        offset = (0, P)
    return atlas, full_tiles, offset


def needed_edges():
    """Terrenos de água que o pintor da grade dupla precisa desenhar como BORDA (por cima de outro terreno de
    prioridade menor) em algum quadradinho 2 x 2 do mapa, contando a volta de fora (outside_terrain_id)."""
    ids, prio = {}, {}
    for fn in os.listdir(_rel("data/world/terrains")):
        if not fn.endswith(".tres"):
            continue
        t = open(_rel("data/world/terrains/" + fn), encoding="utf-8").read()
        m = re.search(r"map_color = Color\(([^)]*)\)", t)
        v = [int(round(float(x) * 255)) for x in m.group(1).split(",")[:3]]
        ids[fn[:-5]] = (v[0] << 16) | (v[1] << 8) | v[2]
        prio[fn[:-5]] = int(re.search(r"priority = (-?\d+)", t).group(1))
    mp = open(_rel("data/world/maps/overworld.tres"), encoding="utf-8").read()
    outside = re.search(r'outside_terrain_id = "([^"]*)"', mp).group(1)
    a = np.asarray(Image.open(_rel("data/world/maps/overworld/terrain.png")).convert("RGB")).astype(np.int64)
    k = (a[..., 0] << 16) | (a[..., 1] << 8) | a[..., 2]
    k = np.pad(k, 1, constant_values=ids[outside])
    win = [k[:-1, :-1], k[:-1, 1:], k[1:, :-1], k[1:, 1:]]
    out = {}
    for tid, _f, _e in WATERS:
        code = ids[tid]
        has = (win[0] == code) | (win[1] == code) | (win[2] == code) | (win[3] == code)
        under = {}
        for n, c in ids.items():
            if prio[n] < prio[tid]:
                cnt = int((has & ((win[0] == c) | (win[1] == c) | (win[2] == c) | (win[3] == c))).sum())
                if cnt:
                    under[n] = cnt
        out[tid] = under
    return out


def update_tres(tid, png_rel, full_tiles, offset, edges):
    path = _rel("data/world/terrains/%s.tres" % tid)
    text = open(path, encoding="utf-8").read()
    text = re.sub(r'path="res://[^"]*\.png" id="tex_1"', 'path="res://%s" id="tex_1"' % png_rel, text)
    tiles = ", ".join("Vector2i(%d, %d)" % c for c in full_tiles)
    text = re.sub(r"full_tiles = .*", "full_tiles = Array[Vector2i]([%s])" % tiles, text)
    text = re.sub(r"frame_offset = .*", "frame_offset = Vector2i(%d, %d)" % offset, text)
    text = re.sub(r"animation_fps = .*", "animation_fps = %s" % FPS, text)
    text = re.sub(r"full_placeholder = .*", "full_placeholder = false", text)
    # a forma da transição raso/fundo é gerada (não veio desenho próprio dela): continua marcada como provisória
    text = re.sub(r"edge_placeholder = .*", "edge_placeholder = %s" % ("true" if edges else "false"), text)
    for key in ("pattern_size", "pattern_edges"):
        text = re.sub(r"\n%s = .*" % key, "", text)
    if not edges:
        # sem bordas: nenhuma linha de borda na imagem
        text = re.sub(r"edge_texture = .*\n", "", text)
    text = text.rstrip("\n") + "\npattern_size = %d\npattern_edges = %s\n" % (P, "true" if edges else "false")
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)


def previews(all_blocks):
    d = _rel(OUT + "previews/")
    os.makedirs(d, exist_ok=True)
    if not os.path.exists(os.path.join(d, ".gdignore")):
        open(os.path.join(d, ".gdignore"), "w").close()
    # cada água: os 4 quadros, cada um repetido 2 x 2 (a emenda tem que sumir), em escala 2
    for tid, blocks in all_blocks.items():
        rows = []
        for blk in blocks:
            rows.append(np.tile(blk, (2, 2, 1)))
        img = np.concatenate([np.pad(r, ((4, 4), (4, 4), (0, 0))) for r in rows], axis=1)
        Image.fromarray(img).resize((img.shape[1] * 2, img.shape[0] * 2), Image.NEAREST).save(
            os.path.join(d, "%s_4quadros_2x2_2x.png" % tid))
        # a sequência animada (PNG animado: as cores ficam exatas, um GIF reduziria a paleta): 6 x 4 tiles do jogo,
        # escala 2, na velocidade central
        seq = [Image.fromarray(np.tile(blk, (2, 3, 1))).resize((6 * T * 2, 4 * T * 2), Image.NEAREST) for blk in blocks]
        seq[0].save(os.path.join(d, "%s_sequencia_animada.png" % tid), save_all=True, append_images=seq[1:],
                    duration=int(round(1000.0 / FPS)), loop=0)


def main():
    man = {"method": __doc__.split("Método")[1].split("Formato")[0].strip(), "pattern_size_tiles": P, "scale": "1/%d por medoide" % K,
           "overlaps_tried_px": list(OVERLAPS), "animation_fps": FPS, "waters": {}}
    all_blocks = {}
    need = needed_edges()
    man["edges_needed_on_map"] = need
    for tid, _f, edges in WATERS:
        if need[tid] and not edges:
            raise SystemExit("%s precisa de bordas no mapa (por cima de %s)" % (tid, need[tid]))
    for tid, fname, edges in WATERS:
        blocks, info = water_blocks(tid, fname)
        all_blocks[tid] = blocks
        atlas, full_tiles, offset = build_atlas(blocks, edges)
        png_rel = OUT + tid + ".png"
        Image.fromarray(atlas).save(_rel(png_rel), optimize=True)
        update_tres(tid, png_rel, full_tiles, offset, edges)
        cols = np.concatenate([b.reshape(-1, 4) for b in blocks])[:, :3]
        info.update({"file": tid + ".png", "atlas_size": [int(atlas.shape[1]), int(atlas.shape[0])],
                     "vram_bytes_rgba8": int(atlas.shape[0] * atlas.shape[1] * 4), "edges": edges,
                     "frame_offset": list(offset), "mean_rgb": [int(v) for v in cols.mean(0).round()],
                     "distinct_colors": int(len(np.unique(cols, axis=0)))})
        man["waters"][tid] = info
        print("%-22s %s -> %s, %dx%d, corte %.0f, resíduos dos centros %s" % (
            tid, fname, png_rel, atlas.shape[1], atlas.shape[0], info["seam_cost"], info["center_residuals_px"]))
    with open(_rel(OUT + "user_water.json"), "w", encoding="utf-8") as f:
        json.dump(man, f, ensure_ascii=False, indent=1)
    previews(all_blocks)


if __name__ == "__main__":
    main()
