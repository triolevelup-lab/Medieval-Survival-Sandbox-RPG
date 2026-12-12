#!/usr/bin/env python3
"""0.10.0: matriz de habitat de TODAS as árvores e pedras do mundo (um lugar só).

Cada espécie diz em quais biomas pode nascer (com o peso em cada um) e em quais terrenos. O jogo filtra as espécies
pelo bioma E pelo terreno do tile antes de sortear (scripts/world/object_scatter.gd); sem espécie válida, nada nasce.

Esta ferramenta escreve a matriz nos dados do jogo, para os dois lados nunca discordarem:
  - em cada espécie (.tres): allowed_biome_ids, allowed_terrain_ids, habitat_weight;
  - em cada bioma (.tres): tree_species/tree_weights/tree_terrains e rock_species/rock_weights/rock_terrains;
  - nos manifestos das folhas do usuário (assets/world/user_sprites.json e tools/world_authoring/user_sheets/*.json):
    o campo "biomes", que o recortador usa (tools/world_authoring/tree_sheet_slicer.gd).
O resto de cada arquivo (imagens, colisão, resistência, decoração do bioma, densidades) não é tocado.

Uso: python3 tools/world_authoring/habitats.py [--check]
  --check: só confere se os arquivos já estão de acordo com a matriz (código de saída 1 se não estiverem).

Regras (pedido da 0.10.0; justificativa em docs/010_AUDITORIA_E_PLANO.md, seção 3):
  - pinheiros verdes só no pinheiral, formando floresta própria; coníferas nevadas só em neve;
  - árvores de outono só no Bosque Colorido (o único bioma coerente que existe; nenhum bioma novo inventado);
  - cerejeiras e macieira florida no Bosque das Cerejeiras; glicínias no Bosque Colorido e, pouco, no das Cerejeiras;
  - tropicais só na floresta tropical; secas no seco e nas terras altas;
  - pedras grandes (variante _grande) só em ambiente rochoso (montanha, terras altas; frio para as nevadas, seco para
    as desérticas; floresta densa para as musgosas); musgosas em florestas; nevadas no frio; desérticas no seco.
"""
import argparse
import json
import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BIOME_DIR = os.path.join(ROOT, "data", "world", "biomes")
USER_DIR = "data/world/species/user/"

TF, TR, DF, PF, CO, PL, DR, MO, RH, CG, PB, CV = (
    "temperate_forest", "tropical_forest", "dense_forest", "pine_forest", "cold", "plains", "dry", "mountains",
    "rocky_highlands", "colorful_grove", "pink_blossom_grove", "cave")
ALL_BIOMES = [TF, TR, DF, PF, CO, PL, DR, MO, RH, CG, PB, CV]

G, DG, SN, ST, DI, DD, SA, RO, CF, PG = ("grass", "dark_grass", "snow", "stone_ground", "dirt", "dry_dirt", "sand",
                                         "rock_wall", "cave_floor", "pink_grass")

# ------------------------------------------------------------------ árvores: id -> (arquivo, terrenos, {bioma: peso})
GREEN = [G, DG]
TREES = {
    # temperadas verdes
    "oak_tree":            ("data/resources/oak_tree.tres", GREEN, {TF: 3, DF: 2, PL: 2}),
    "oak_tree_map_a":      ("data/resources/oak_tree_map_a.tres", GREEN, {TF: 2, DF: 3}),
    "oak_tree_map_b":      ("data/resources/oak_tree_map_b.tres", GREEN, {TF: 1, PL: 2}),
    "carvalho_verde":      (None, GREEN, {TF: 3, DF: 3, PL: 1}),
    "carvalho":            (None, GREEN, {TF: 2, DF: 2, PL: 0.6}),
    "carvalho_grande":     (None, GREEN, {TF: 0.8, DF: 1.2}),
    "carvalho_ancestral":  (None, GREEN, {DF: 0.6, TF: 0.3}),
    "betula":              (None, GREEN, {TF: 2}),
    "carvalho_oliva":      (None, GREEN, {DF: 1.5, TF: 1}),
    # salgueiros
    "salgueiro":           (None, GREEN, {TF: 0.8, PL: 0.4, DF: 0.4}),
    "salgueiro_pequeno":   (None, GREEN, {TF: 0.5, PL: 0.3}),
    "salgueiro_claro":     (None, GREEN, {TF: 0.4, PL: 0.3}),
    "salgueiro_grande":    (None, GREEN, {TF: 0.3, PL: 0.4}),
    # pomar
    "laranjeira":          (None, [G], {PL: 1, TR: 0.6}),
    "laranjeira_pequena":  (None, [G], {PL: 0.6, TR: 0.4}),
    # outono: só no Bosque Colorido
    "betula_outono":       (None, GREEN, {CG: 1}),
    "betula_outono_grande": (None, GREEN, {CG: 0.4}),
    "betula_dourada":      (None, GREEN, {CG: 1}),
    "carvalho_outono":     (None, GREEN, {CG: 1}),
    "bordo_vermelho":      (None, GREEN, {CG: 1}),
    "bordo_vermelho_pequeno": (None, GREEN, {CG: 1}),
    # pinheiros verdes: só no pinheiral
    "pine_tree":           ("data/world/species/pine.tres", GREEN, {PF: 4}),
    "pinheiro_alto":       (None, GREEN, {PF: 3}),
    # abetos: pinheiral e montanha (nunca em neve)
    "abeto":               (None, [G, DG, ST], {PF: 3, MO: 1}),
    "abeto_grande":        (None, [G, DG, ST], {PF: 1, MO: 0.5}),
    "cipreste":            (None, [G, ST], {MO: 1, RH: 0.6}),
    # coníferas nevadas: só em neve
    "snowy_pine_tree":     ("data/world/species/snowy_pine.tres", [SN], {CO: 3, PF: 1}),
    "pinheiro_nevado":     (None, [SN], {CO: 3, PF: 1, MO: 0.6}),
    "pinheiro_nevado_alto": (None, [SN], {CO: 3, PF: 0.6, MO: 0.4}),
    "arvore_de_gelo":      (None, [SN], {CO: 0.8}),
    # coloridas: Bosque Colorido (independente do bosque rosa)
    "arvore_azul":         (None, GREEN, {CG: 1}),
    "arvore_turquesa":     (None, GREEN, {CG: 1.5}),
    "arvore_roxa":         (None, GREEN, {CG: 1}),
    "arvore_carmesim":     (None, GREEN, {CG: 1}),
    "glicinia_escura":     (None, GREEN, {CG: 1}),
    "glicinia":            (None, [G, DG, PG], {CG: 2, PB: 0.4}),
    "glicinia_lilas":      (None, [G, DG, PG], {CG: 1.5, PB: 0.4}),
    "ipe_amarelo":         (None, [G, DG, DD], {CG: 0.6, DR: 0.5}),
    # floridas: Bosque das Cerejeiras (macieira também no pomar das planícies)
    "cerejeira":           (None, [PG], {PB: 2}),
    "cerejeira_pequena":   (None, [PG], {PB: 1.5}),
    "macieira_florida":    (None, [PG, G], {PB: 1, PL: 0.5}),
    # tropicais: só na floresta tropical
    "tropical_tree":       ("data/world/species/tropical_tree.tres", GREEN, {TR: 4}),
    "coqueiro":            (None, [G, DG, SA], {TR: 3}),
    "palmeira":            (None, [G, SA], {TR: 2}),
    "arvore_da_selva":     (None, GREEN, {TR: 3}),
    "arvore_da_selva_pequena": (None, GREEN, {TR: 2}),
    # secas
    "dry_tree":            ("data/world/species/dry_tree.tres", [DD, SA, ST, G], {DR: 3, RH: 1}),
    "baoba":               (None, [DD, G], {DR: 1.5}),
    "baoba_pequeno":       (None, [DD, G], {DR: 1}),
    "acacia":              (None, [DD, G], {DR: 2}),
    "oliveira":            (None, [DD, ST, G], {DR: 1.5, RH: 1}),
    "arvore_retorcida":    (None, [DD, ST, G], {DR: 2, RH: 1}),
}

# ------------------------------------------------------------------ pedras
# famílias: terrenos e biomas onde a variante _grande pode nascer
FAMILIES = {
    "mossy":    ([G, DG], [DF]),
    "grey":     ([ST, G, DG, DI], [MO, RH]),
    "desert":   ([DD, SA, ST, DI], [DR, RH]),
    "snowy":    ([SN, ST], [CO, MO]),
    "volcanic": ([ST], [MO, RH]),
}
VARIANTS = [("grande", 0.25), ("media", 0.5), ("pequena", 1.0)]
ROCKS = {
    # folha de 8 tipos (1000054936.jpg)
    "calcario":               ("desert", {DR: 1, RH: 0.5}),
    "quartzo":                ("snowy", {CO: 2, MO: 1}),
    "rocha_vermelha":         ("desert", {DR: 2}),
    "arenito":                ("desert", {DR: 2}),
    "rocha_nevada":           ("snowy", {CO: 3, MO: 1}),
    "rocha_marrom":           ("desert", {DR: 1, RH: 0.6}),
    "rocha_musgosa_clara":    ("mossy", {TF: 1, DF: 1.5, TR: 1}),
    "rocha_vulcanica":        ("volcanic", {MO: 0.6, RH: 0.3}),
    # folha cinzenta A (1000057167.png)
    "rocha_musgosa_alta":     ("mossy", {TF: 1, DF: 1}),
    "rocha_pontiaguda":       ("grey", {MO: 1, RH: 1}),
    "rocha_em_blocos":        ("mossy", {DF: 1, TF: 0.6, PF: 0.6}),
    "rocha_redonda_musgosa":  ("mossy", {TF: 1, PF: 1}),
    "rocha_em_camadas":       ("grey", {RH: 1, MO: 1}),
    "rocha_agulha":           ("grey", {MO: 1, RH: 1}),
    "rocha_redonda":          ("grey", {PL: 1, PF: 1}),
    "rocha_em_colunas":       ("grey", {RH: 1}),
    "rocha_achatada":         ("grey", {PL: 1, RH: 0.6}),
    "rocha_blocos_musgo":     ("mossy", {DF: 1, TF: 1}),
    "rocha_arredondada":      ("grey", {PF: 1, PL: 1}),
    "rocha_rachada":          ("grey", {MO: 1}),
    "rocha_quadrada":         ("grey", {RH: 1, MO: 1}),
    "rocha_musgosa_redonda":  ("mossy", {DF: 1, TR: 1}),
    "rocha_placas_musgo":     ("mossy", {TF: 1, CG: 0.6}),
    "rocha_achatada_rachada": ("grey", {PL: 1, RH: 1}),
    # folha cinzenta B, com grama (1000057168.png)
    "pedra_musgosa_alta":     ("mossy", {TF: 1, DF: 1, TR: 0.6}),
    "pedra_pontiaguda":       ("grey", {MO: 1, PF: 1}),
    "pedra_placas_musgo":     ("mossy", {TF: 1, DF: 1}),
    "pedra_empilhada":        ("grey", {RH: 1, PL: 1}),
    "pedra_musgosa":          ("mossy", {DF: 1, TR: 1}),
    "pedra_agulha":           ("grey", {MO: 1, RH: 1}),
    "pedra_redonda":          ("grey", {PL: 1, RH: 0.6}),
    "pedra_lajes":            ("grey", {RH: 1, PL: 1}),
    "pedra_em_blocos":        ("grey", {MO: 1, RH: 1}),
    "pedra_achatada":         ("grey", {PL: 1, RH: 0.6}),
    "pedra_musgosa_redonda":  ("mossy", {DF: 1, TF: 1, TR: 0.6}),
    "pedra_em_colunas":       ("grey", {RH: 1, MO: 1}),
    "pedra_arredondada":      ("grey", {PF: 1, PL: 1}),
    "pedra_placas":           ("mossy", {TF: 0.6, CG: 0.6, PF: 0.6}),
    "pedra_pontiaguda_baixa": ("grey", {MO: 1, PF: 1}),
    "pedra_musgosa_baixa":    ("mossy", {TF: 1, TR: 1, CG: 0.6}),
}
# pedras antigas (0.8.0; as das cavernas não mudam): id -> (arquivo, terrenos, {bioma: peso})
OLD_ROCKS = {
    "small_rock":    ("data/world/species/small_rock.tres", [G, DG, ST, DI, DD, SA, SN, CF],
                      {CV: 2, PL: 2, MO: 2, RH: 2, DR: 2, CO: 1, PF: 1, TF: 1, TR: 1, CG: 1}),
    "boulder":       ("data/world/species/boulder.tres", [ST, G, DG, DI, DD, SA, SN, CF],
                      {CV: 2, MO: 2, RH: 2, CO: 2, DR: 2, PF: 2, PL: 1}),
    "mossy_rock":    ("data/world/species/mossy_rock.tres", [G, DG],
                      {DF: 3, TF: 2, TR: 2, CG: 1, PL: 1}),
    "stone_deposit": ("data/resources/stone_deposit.tres", [G, DG, ST, DI, DD, SA, SN, CF],
                      {CV: 3, MO: 3, RH: 2, CO: 1, DR: 1, PF: 1, TF: 1, DF: 1}),
}
# terrenos que existem em cada bioma (medido no mapa, docs/010_AUDITORIA_E_PLANO.md 3.1): a lista de terrenos do
# bioma é a união dos terrenos das espécies dele, limitada a estes
BIOME_TERRAINS = {
    TF: [G, DG, DI], TR: [G, DG, SA], DF: [G, DG], PF: [G, DG, SN, ST], CO: [SN, ST], PL: [G, DI],
    DR: [DD, SA, ST, G, DI], MO: [ST, SN, G, DG, DI], RH: [ST, G, DI], CG: [G, DG, DI], PB: [PG],
}
# biomas cujas listas não são reescritas
KEEP_BIOMES = [CV]
# espécies novas da 0.10.0: desenhos da folha rosa do usuário (tools/world_authoring/user_pink_blossom.py)
EXTRA_TREES = {
    "arvore_rosa_grande":  (None, [PG], {PB: 0.6}),     # gigante
    "arvore_rosa_pequena": (None, [PG], {PB: 2}),       # pequena
    # 0.10.1: árvore rosa de 5 estados enviada à parte (tools/world_authoring/user_states_0101.py)
    "arvore_rosa_frondosa": (None, [PG], {PB: 0.6}),    # gigante
}
# pedras de um desenho só (sem variantes grande/média/pequena): id -> (arquivo ou None, terrenos, {bioma: peso})
EXTRA_ROCKS = {
    "rocha_rosa_dupla":  (None, [PG], {PB: 1}),
    "rocha_rosa_florida": (None, [PG], {PB: 1}),
    # 0.10.1: pedra rosa de 5 estágios (tools/world_authoring/user_states_0101.py)
    "rocha_rosa_macica": (None, [PG], {PB: 1}),
}


def tree_rows():
    """[(espécie, arquivo res, terrenos, {bioma: peso})] de todas as árvores."""
    out = []
    for sid, (path, terr, biomes) in list(TREES.items()) + list(EXTRA_TREES.items()):
        out.append((sid, path or USER_DIR + sid + ".tres", list(terr), dict(biomes)))
    return out


def rock_rows():
    out = []
    for sid, (path, terr, biomes) in OLD_ROCKS.items():
        out.append((sid, path, list(terr), dict(biomes)))
    for sid, (path, terr, biomes) in EXTRA_ROCKS.items():
        out.append((sid, path or USER_DIR + sid + ".tres", list(terr), dict(biomes)))
    for sid, (fam, biomes) in ROCKS.items():
        terr, big_ok = FAMILIES[fam]
        for vname, vw in VARIANTS:
            vb = {}
            for b, w in biomes.items():
                if vname == "grande" and b not in big_ok:
                    continue
                vb[b] = round(w * vw, 4)
            out.append(("%s_%s" % (sid, vname), USER_DIR + "%s_%s.tres" % (sid, vname), list(terr), vb))
    return out


def tree_biomes(sid):
    """{bioma: peso} de uma árvore (usado por user_sprites.py nos manifestos)."""
    if sid in TREES:
        return dict(TREES[sid][2])
    return dict(EXTRA_TREES[sid][2])


def rock_biomes(sid):
    """{bioma: peso} de um tipo de pedra (peso da variante pequena; média x0,5, grande x0,25 onde permitido)."""
    if sid in ROCKS:
        return dict(ROCKS[sid][1])
    return dict(EXTRA_ROCKS[sid][2])


# ------------------------------------------------------------------ escrita dos .tres

def _fmt_num(v):
    v = float(v)
    if v == int(v):
        return str(int(v))
    return ("%.4f" % v).rstrip("0").rstrip(".")


def _psa(items):
    return "PackedStringArray(%s)" % ", ".join('"%s"' % i for i in items)


def _set_field(body, key, value):
    """Troca (ou acrescenta no fim) a linha `key = ...` do bloco [resource]."""
    pat = re.compile(r"^%s = .*$" % re.escape(key), re.M)
    line = "%s = %s" % (key, value)
    if pat.search(body):
        return pat.sub(lambda _m: line, body, count=1)
    if not body.endswith("\n"):
        body += "\n"
    return body + line + "\n"


def write_species(path, biomes, terrains, weight=1.0, check=False):
    full = os.path.join(ROOT, path)
    with open(full, encoding="utf-8") as f:
        text = f.read()
    head, sep, body = text.partition("[resource]\n")
    if not sep:
        raise SystemExit("sem [resource]: " + path)
    body = _set_field(body, "allowed_biome_ids", _psa(b for b in ALL_BIOMES if b in biomes))
    body = _set_field(body, "allowed_terrain_ids", _psa(terrains))
    body = _set_field(body, "habitat_weight", _fmt_num(weight))
    new = head + sep + body
    if new != text:
        if check:
            return False
        with open(full, "w", encoding="utf-8") as f:
            f.write(new)
    return True


def write_biome(biome_id, trees, rocks, check=False):
    """trees/rocks: [(arquivo res, peso, terrenos)] na ordem da matriz."""
    full = os.path.join(BIOME_DIR, biome_id + ".tres")
    with open(full, encoding="utf-8") as f:
        text = f.read()
    lines = text.split("\n")
    ext = [l for l in lines if l.startswith("[ext_resource ")]
    keep_ext = [l for l in ext if 'type="Resource"' not in l]          # o script (e o que não for espécie)
    res_start = lines.index("[resource]")
    body = [l for l in lines[res_start + 1:]
            if not re.match(r"^(tree|rock)_(species|weights|terrains) = ", l)]
    sp_ext, tree_ids, rock_ids = [], [], []
    seen = {}
    for kind, rows, ids in (("t", trees, tree_ids), ("r", rocks, rock_ids)):
        for i, (path, _w, _t) in enumerate(rows):
            if path not in seen:
                rid = "%s%d" % (kind, i + 1)
                seen[path] = rid
                sp_ext.append('[ext_resource type="Resource" path="res://%s" id="%s"]' % (path, rid))
            ids.append(seen[path])

    def terr_union(rows, order):
        u = []
        for _p, _w, terr in rows:
            for t in terr:
                if t not in u and t in BIOME_TERRAINS.get(biome_id, terr):
                    u.append(t)
        return [t for t in order if t in u] + [t for t in u if t not in order]
    order = [G, DG, PG, SN, ST, DI, DD, SA, CF]
    new_fields = [
        "tree_species = Array[Resource]([%s])" % ", ".join('ExtResource("%s")' % i for i in tree_ids),
        "tree_weights = PackedFloat32Array(%s)" % ", ".join(_fmt_num(w) for _p, w, _t in trees),
        "tree_terrains = %s" % _psa(terr_union(trees, order)),
        "rock_species = Array[Resource]([%s])" % ", ".join('ExtResource("%s")' % i for i in rock_ids),
        "rock_weights = PackedFloat32Array(%s)" % ", ".join(_fmt_num(w) for _p, w, _t in rocks),
        "rock_terrains = %s" % _psa(terr_union(rocks, order)),
    ]
    # os campos novos entram logo depois de debug_color (mesma ordem do editor)
    out_body = []
    for l in body:
        out_body.append(l)
        if l.startswith("debug_color = "):
            out_body += new_fields
    if not any(l.startswith("debug_color = ") for l in body):
        out_body = new_fields + out_body
    n_steps = len(keep_ext) + len(sp_ext) + 1
    header = '[gd_resource type="Resource" load_steps=%d format=3]' % n_steps
    new = "\n".join([header, ""] + keep_ext + sp_ext + ["", "[resource]"] + out_body)
    if new != text:
        if check:
            return False
        with open(full, "w", encoding="utf-8") as f:
            f.write(new)
    return True


def write_catalog(rows, check=False):
    """species_catalog do world_config.tres: todas as espécies da matriz (o mundo monta por aqui um registro salvo de
    uma espécie que o mapa não gera mais naquele lugar)."""
    full = os.path.join(ROOT, "data", "world", "world_config.tres")
    with open(full, encoding="utf-8") as f:
        text = f.read()
    lines = text.split("\n")
    lines = [l for l in lines if not re.match(r'^\[ext_resource .* id="sc\d+"\]$', l)
             and not l.startswith("species_catalog = ")]
    res_i = lines.index("[resource]")
    # as linhas de ext_resource ficam juntas antes da linha em branco que precede [resource]
    last_ext = max(i for i, l in enumerate(lines) if l.startswith("[ext_resource "))
    paths = []
    for _sid, path, _t, _b in rows:
        if path not in paths:
            paths.append(path)
    ext = ['[ext_resource type="Resource" path="res://%s" id="sc%d"]' % (p_, i + 1) for i, p_ in enumerate(paths)]
    lines = lines[:last_ext + 1] + ext + lines[last_ext + 1:]
    res_i = lines.index("[resource]")
    field = "species_catalog = Array[Resource]([%s])" % ", ".join('ExtResource("sc%d")' % (i + 1) for i in range(len(paths)))
    # depois da linha "biomes = ..."
    bi = next(i for i in range(res_i, len(lines)) if lines[i].startswith("biomes = "))
    lines.insert(bi + 1, field)
    n_ext = sum(1 for l in lines if l.startswith("[ext_resource ")) + sum(1 for l in lines if l.startswith("[sub_resource "))
    lines[0] = re.sub(r"load_steps=\d+", "load_steps=%d" % (n_ext + 1), lines[0])
    new = "\n".join(lines)
    if new != text:
        if check:
            return False
        with open(full, "w", encoding="utf-8") as f:
            f.write(new)
    return True


def update_manifests(check=False):
    """O campo "biomes" dos manifestos das folhas do usuário segue a matriz (o recortador o usa)."""
    ok = True
    man = os.path.join(ROOT, "assets", "world", "user_sprites.json")
    paths = [man] + [os.path.join(ROOT, "tools", "world_authoring", "user_sheets", f)
                     for f in sorted(os.listdir(os.path.join(ROOT, "tools", "world_authoring", "user_sheets")))
                     if f.endswith(".json")]
    for p in paths:
        with open(p, encoding="utf-8") as f:
            raw = f.read()
        data = json.loads(raw)
        changed = False
        for sp in data.get("species", []):
            sid = sp.get("id")
            want = None
            if sid in TREES or sid in EXTRA_TREES:
                want = tree_biomes(sid)
            elif sid in ROCKS or sid in EXTRA_ROCKS:
                want = rock_biomes(sid)
            if want is not None and sp.get("biomes") != want:
                sp["biomes"] = want
                changed = True
        if changed:
            if check:
                ok = False
                continue
            with open(p, "w", encoding="utf-8") as f:
                json.dump(data, f, ensure_ascii=False, indent=1)
    return ok


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    args = ap.parse_args()
    ok = True
    trows, rrows = tree_rows(), rock_rows()
    for sid, path, terr, biomes in trows + rrows:
        if not os.path.exists(os.path.join(ROOT, path)):
            raise SystemExit("espécie sem arquivo: %s (%s)" % (sid, path))
        # sem bioma nenhum (ex.: variante _grande de uma família sem bioma rochoso na lista): lista vazia quer dizer
        # "sem restrição", então o peso 0 é que diz que ela não nasce em lugar nenhum (um registro salvo dela ainda
        # volta pelo species_catalog)
        ok &= write_species(path, biomes, terr, 1.0 if biomes else 0.0, args.check)
    # a caverna não muda (as rochas dela, na mesma ordem e com os mesmos pesos, são o progresso salvo lá dentro):
    # só as espécies dela recebem o habitat "cave" / "cave_floor"
    biome_ids = sorted(f[:-5] for f in os.listdir(BIOME_DIR) if f.endswith(".tres") and f[:-5] not in KEEP_BIOMES)
    for b in biome_ids:
        trees = [(path, biomes[b], terr) for _sid, path, terr, biomes in trows if b in biomes]
        rocks = [(path, biomes[b], terr) for _sid, path, terr, biomes in rrows if b in biomes]
        ok &= write_biome(b, trees, rocks, args.check)
        if not args.check:
            print("%-18s %2d árvores, %3d pedras" % (b, len(trees), len(rocks)))
    ok &= write_catalog(trows + rrows, args.check)
    ok &= update_manifests(args.check)
    if args.check:
        print("habitats de acordo com a matriz" if ok else "habitats DIFERENTES da matriz: rode sem --check")
        sys.exit(0 if ok else 1)
    print("matriz aplicada: %d árvores, %d pedras (variantes)" % (len(trows), len(rrows)))


if __name__ == "__main__":
    main()
