"""Confere os .tres e PNG da Godot sem rodar o gerador. Requer Python 3.10+ e Pillow.

python3 tools/oficina_export/fauna/auditar_ciclos.py --json /tmp/ciclos.json
Use --folhas /tmp/provas --direcao 1 para tiras de inspeção com o pivô fixo.
Código 1 sinaliza defeito de exportação ou sequência congelada. Os demais
avisos são candidatos à inspeção em jogo, sem implicar aprovação de arte.
"""
import argparse
import json
import math
import sys
from collections import Counter
from hashlib import sha256
from itertools import combinations
from pathlib import Path
from statistics import median

from PIL import Image, ImageChops, ImageDraw

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
ASSETS = ROOT / "assets/wildlife"
LOOPS = {"idle", "alert", "eat", "rest", "walk", "run", "trot", "gallop"}
DIR = ("S", "SE", "E", "NE", "N", "NO", "O", "SO")
# Somente pares em que o fim de um gesto e o início do próximo são conhecidos.
TRANSITIONS = (("down", "recover"), ("recover", "idle"), ("hurt", "idle"),
               ("attack", "idle"), ("grab", "idle"))


def require(test, message):
    if not test:
        raise ValueError(message)


def read_tres(path):
    fields = dict(line.split(" = ", 1) for line in path.read_text().splitlines() if " = " in line)
    for key in ("frames", "pages", "sockets"):
        value = fields[key]
        prefix = "PackedInt32Array(" if key == "frames" else "PackedStringArray("
        require(value.startswith(prefix) and value.endswith(")"), key)
        fields[key] = json.loads("[" + value[len(prefix):-1] + "]")
    return (fields["pages"], json.loads(fields["animations"]), fields["sockets"],
            int(fields["stride"]), fields["frames"])


def difference(a, b, sockets):
    # Todas as medidas em pixels do atlas. Alfa binário. Alinha pelo pivô,
    # mesmo quando a embalagem escolhe recortes ou páginas diferentes.
    (ax, ay), (bx, by) = a["xy"], b["xy"]
    left, top = max(ax, bx), max(ay, by)
    right = min(ax + a["image"].width, bx + b["image"].width)
    bottom = min(ay + a["image"].height, by + b["image"].height)
    common = 0
    if left < right and top < bottom:
        m = a["alpha"].crop((left-ax, top-ay, right-ax, bottom-ay))
        n = b["alpha"].crop((left-bx, top-by, right-bx, bottom-by))
        common = ImageChops.multiply(m, n).histogram()[255]
    change = 1 - common / (a["area"] + b["area"] - common)
    jump = math.dist(a["center"], b["center"])
    delta = {k: math.dist(a["points"][k], b["points"][k]) for k in sockets}
    return change, jump, delta


def changes(seq, loop, sockets, height, counters):
    steps = []
    for i in range(len(seq) if loop else len(seq) - 1):
        j = (i + 1) % len(seq)
        a, b = seq[i], seq[j]
        change, jump, delta = difference(a, b, sockets)
        counters["passos"] += 1
        counters["repeticoes_consecutivas"] += a["key"] == b["key"]
        steps.append((i, j, change, jump, delta))

    # Mudança brusca em relação ao próprio gesto. A queda e o ataque podem
    # variar naturalmente. Preservar quadro/direção para revisão humana.
    typical = median(step[2] for step in steps)
    normal = median(step[3] for step in steps)
    socket_step = {k: median(step[4][k] for step in steps) for k in sockets}
    alerts = []
    for i, j, change, jump, delta in steps:
        jumps = [k for k in sockets if delta[k] > max(4, .16*height, 3*socket_step[k])]
        if change > max(.55, typical * 2) or jump > max(4, .13*height, 3*normal) or jumps:
            alerts.append({"de": i, "para": j, "alfa": round(change, 3),
                           "centro": round(jump, 2), "encaixes": {k: round(delta[k], 2) for k in jumps}})
            counters["saltos_a_revisar"] += 1
            counters["saltos_na_volta"] += j == 0
    return alerts


def sheet(out, name, direction, clips):
    poses = [f for seq in clips.values() for f in seq]
    left = min(f["xy"][0] for f in poses)
    top = min(f["xy"][1] for f in poses)
    w = max(f["xy"][0] + f["image"].width for f in poses) - left + 6
    h = max(f["xy"][1] + f["image"].height for f in poses) - top + 6
    result = Image.new("RGB", (124 + w * max(map(len, clips.values())), h * len(clips)), "#606b63")
    draw = ImageDraw.Draw(result)
    for row, ((clip, fps), seq) in enumerate(clips.items()):
        y = h * row
        draw.text((3, y+2), f"{clip} {DIR[direction]} {fps} fps", fill="white")
        for i, f in enumerate(seq):
            dx, dy = f["xy"]
            result.paste(f["image"], (127+w*i+dx-left, y+3+dy-top), f["alpha"])
        draw.line((0, y, result.width, y), fill="#444940")
    result.save(out / f"{name}_{DIR[direction]}.png")


def audit(model, spec, young, totals, problems, args):
    name = model["name"]
    path = ASSETS / (name + ".tres")
    paths, animations, sockets, stride, frames = read_tres(path)
    require(sockets == [k for k in spec["required_sockets"] if k != "ground"], "encaixes")
    require(stride == 7 + 3 * len(sockets) and len(frames) == stride * model["frames"], "stride/quadros")
    require(all(type(x) is int and -(2**31) <= x < 2**31 for x in frames), "valor fora de int32")
    states = [k for k in spec["animation_set"] if not (young and k in ("gallop", "attack", "trot"))]
    require(list(animations) == states and animations == model["animations"], "movimentos")
    require(paths == ["res://" + p["path"] for p in model["pages"]], "páginas")
    revision = sha256(path.read_bytes())
    pages, used = [], []
    for i, entry in enumerate(model["pages"]):
        file = ASSETS / f"{name}_{i}.png"
        require(entry["path"] == file.relative_to(ROOT).as_posix(), "nome da página")
        revision.update(file.read_bytes())
        with Image.open(file) as pic:
            require(pic.mode == "RGBA" and pic.size == (entry["width"], entry["height"]), file.name)
            histogram = pic.getchannel("A").histogram()
            require(histogram[0] and histogram[255] and not sum(histogram[1:255]), f"alfa {file.name}")
            pages.append(pic.copy())
            used.append(Image.new("L", pic.size))
    totals["paginas"] += len(pages)
    sockets_out = Counter()
    crops, signatures, strips, jumps, repeats = {}, {}, {}, [], []
    edges, transitions = {}, []
    ox, oy, width, height = model["logical"]
    offset = 0
    for state, (start, length, fps, impact) in animations.items():
        require(start == offset and length > 1 and 0 < fps <= 60, f"índices/tempo {state}")
        require((0 <= impact < length if state in ("attack", "grab") else impact == -1), f"impacto {state}")
        signatures[state] = []
        for d in range(8):
            seq = []
            for n in range(length):
                at = offset * stride
                page, x, y, w, h, dx, dy = frames[at:at+7]
                key = (page, x, y, w, h)
                label = f"{state} {DIR[d]} {n}"
                require(0 <= page < len(pages), f"página {label}")
                pic = pages[page]
                require(min(x,y,w,h) > 0 and x+w < pic.width and y+h < pic.height, f"recorte {label}")
                require(0 <= ox+dx <= width-w and 0 <= oy+dy <= height-h, f"pivô {label}")
                if key not in crops:
                    box = (x, y, x+w, y+h)
                    padded = (x-1, y-1, x+w+1, y+h+1)
                    require(not used[page].crop(padded).getbbox(), f"sobreposição {label}")
                    used[page].paste(255, box)
                    img = pic.crop(box)
                    alpha = img.getchannel("A")
                    require(alpha.getbbox() == (0, 0, w, h), f"recorte vazio/solto {label}")
                    digest = (w, h, sha256(img.tobytes()).digest())
                    crops[key] = (img, alpha, alpha.histogram()[255], digest)
                img, alpha, area, digest = crops[key]
                points = {}
                for i, socket in enumerate(sockets):
                    k = at + 7 + 3*i
                    u, v = frames[k:k+2]
                    points[socket] = (u, v)
                    px, py = u-dx, v-dy
                    require(-w <= px < 2*w and -h <= py < 2*h, f"{socket} distante {label}")
                    if not alpha.crop((px-2, py-2, px+3, py+3)).getbbox():
                        sockets_out[socket] += 1
                totals["encaixes"] += len(points)
                seq.append(dict(xy=(dx, dy), center=(dx+w/2, dy+h/2), image=img,
                                alpha=alpha, area=area, key=(digest, dx, dy), points=points))
                offset += 1
            signature = tuple(f["key"] for f in seq)
            signatures[state].append(signature)
            if len(set(signature)) == 1:
                problems.append(f"{name} {state} {DIR[d]} imóvel")
            edges[state, d] = (seq[0], seq[-1])
            if d == args.direcao:
                strips[state, fps] = seq
            loop = state in LOOPS
            totals["voltas"] += loop
            alerts = changes(seq, loop, sockets, median(f["image"].height for f in seq), totals)
            if alerts:
                jumps.append({"movimento": state, "direcao": DIR[d], "passos": alerts})
            totals["sequencias"] += 1
        require(len(set(signatures[state])) == 8, f"direções idênticas {state}")
    require(offset == model["frames"], "total de quadros")
    require(len(crops) == len(set(item[-1] for item in crops.values())) == model["unique"], "deduplicação")
    for page, mask in zip(pages, used):
        require(not ImageChops.subtract(page.getchannel("A"), mask).getbbox(), "pixels fora dos recortes")
    for a, b in combinations(states, 2):
        if signatures[a] == signatures[b]:
            repeats.append([a, b])
    for src, dest in TRANSITIONS:
        if src not in states or dest not in states:
            continue
        for d in range(8):
            a, b = edges[src, d][-1], edges[dest, d][0]
            change, jump, delta = difference(a, b, sockets)
            limit = max(5, .20 * b["image"].height)
            totals["transicoes"] += 1
            if change > .72 or jump > limit or any(v > limit for v in delta.values()):
                totals["transicoes_a_revisar"] += 1
                transitions.append(dict(de=src, para=dest, direcao=DIR[d], alfa=round(change, 3),
                                        centro=round(jump, 2), encaixes={k: round(v, 2)
                                                                      for k, v in delta.items() if v > limit}))
    totals.update(modelos=1, movimentos=len(states), quadros=offset, imagens=len(crops),
                  movimentos_iguais=len(repeats), encaixes_sem_alfa_proximo=sum(sockets_out.values()))
    if args.folhas:
        sheet(args.folhas, name, args.direcao, strips)
    return dict(modelo=name, familia=spec["rig_family"], revisao_sha256=revision.hexdigest(),
                quadros=offset, imagens=len(crops), movimentos_iguais=repeats,
                encaixes_sem_alfa_proximo=sockets_out, saltos=jumps, transicoes=transitions)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--json", type=Path, help="relatório detalhado por modelo")
    parser.add_argument("--folhas", type=Path, help="pasta nova para as tiras por modelo")
    parser.add_argument("--direcao", type=int, choices=range(8), default=1, help="0 a 7, " + " ".join(DIR))
    args = parser.parse_args()
    if args.folhas:
        args.folhas.mkdir(parents=True, exist_ok=False)
    catalog = json.loads((ROOT / "data/wildlife/species.json").read_text())
    atlas = json.loads((HERE / "atlas.json").read_text())
    models = {m["name"]: m for m in atlas}
    expected = {key + ("_young" if young else ""): (s, young)
                for key, s in catalog.items() for young in (False, True) if not young or s["category"] == "animal"}
    errors, results, totals = [], [], Counter()
    if len(atlas) != len(models) or models.keys() != expected.keys() or len(expected) != 90:
        errors.append("Catálogo inconsistente com os 90 modelos da 0.11.0")
    for name, (spec, young) in expected.items():
        try:
            results.append(audit(models[name], spec, young, totals, errors, args))
        except (ValueError, KeyError, IndexError, OSError, TypeError) as e:
            errors.append(f"{name} {e}")
    if totals["movimentos"] != 785 or totals["quadros"] != 44_544:
        errors.append("Total de movimentos ou quadros incompatível com a versão 0.11.0")
    report = dict(totais=totals, erros=errors, modelos=results)
    if args.json:
        args.json.write_text(json.dumps(report, indent=2, ensure_ascii=False) + "\n")
    print(json.dumps(dict(totais=totals, erros=errors), ensure_ascii=False, indent=2))
    return int(bool(errors))


if __name__ == "__main__":
    sys.exit(main())
