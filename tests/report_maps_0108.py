"""Compara as duas séries arquivadas em docs/0108_dados/amostras.json.gz."""
import gzip
import json
from math import ceil
from pathlib import Path
from statistics import median, mean
import sys

source = Path(__file__).resolve().parents[1] / "docs/0108_dados/amostras.json.gz"
with gzip.open(sys.argv[1] if len(sys.argv) > 1 else source, "rt") as f:
    data = json.load(f)


def number(v):
    if v == int(v):
        return str(int(v))
    return f"{v:.3f}".replace(".", ",")


def row(name, fn):
    a, b = [fn(data[key]) for key in ("ref", "new")]
    print(f"| {name} | {number(a)} | {number(b)} | {number(b-a)} |")


def route(s, label, field="rss", scale=1e6):
    return median(next(p[field] for p in r["POINT"] if p["label"] == label)
                  for r in s["route"]) / scale


def trips(s):
    return [p for r in s["repeat"] for p in r["POINT"] if "trip_us" in p]


def frames(s, city):
    return [ms for entry in s["city" if city else "walk"]
            for ms in (entry["CITY"][0]["frames_ms"] if city else entry["frames"])]


def percentile(values, q):
    return sorted(values)[ceil(q * len(values)) - 1]


print("| Métrica | 0.10.7 | 0.10.8 | Δ |\n|---|---:|---:|---:|")
for label, text in [
    ("open", "Abertura"), ("temperate_forest", "Floresta comum"), ("dense_forest", "Floresta densa"),
    ("snow", "Neve"), ("mountains", "Montanha"), ("pink_blossom_grove", "Cerejeiras"),
    ("golden_deep_water", "Rio Dourado"), ("cave_small", "Gruta pequena"),
    ("cave_medium", "Gruta média"), ("cave_large", "Gruta grande"), ("overworld", "Primeira volta")]:
    row(text + " · RSS MB", lambda s: route(s, label))
row("RSS MB após 50 viagens", lambda s: median(r["POINT"][-1]["rss"] for r in s["repeat"])/1e6)
row("Maior RSS MB nas 150 viagens", lambda s: max(p["peak"] for p in trips(s))/1e6)
row("Maior VmHWM MB das repetições", lambda s: max(r["peak"] for r in s["repeat"])/1e6)
row("Estática MB na abertura", lambda s: route(s, "open", "static"))
row("Estática MB na gruta pequena", lambda s: route(s, "cave_small", "static"))
for k, text in [("nodes", "Nós"), ("objects", "Objetos"), ("resources", "Recursos"), ("orphans", "Órfãos"),
                ("resident", "MapSource"), ("open_ms", "Tempo de abertura ms")]:
    row(text if k == "open_ms" else text + " na abertura", lambda s: route(s, "open", k, 1))
for enter, text in [(True, "Entrada"), (False, "Saída")]:
    row(text + " ms", lambda s: median(p["trip_us"] for p in trips(s) if (p["id"] != "overworld") == enter)/1000)
for k in ("request_us", "commit_us", "nav_ms"):
    row(k.split("_")[0] + " ms", lambda s: median(p[k] for p in trips(s))/(1 if k=="nav_ms" else 1000))
row("Gerações durante 150 viagens", lambda s: sum(p["writes"] for p in trips(s)))
for i in range(3):
    row(data["ref"]["route"][0]["QUERY"][i][0] + " × 50 mil ms",
        lambda s: median(r["QUERY"][i][1] for r in s["route"])/1000)
for k in ("build_us", "unload_us"):
    row("Chunks da rota, " + k.split("_")[0] + " ms", lambda s: median(r["POINT"][-1][k] for r in s["route"])/1000)
for section, test, moment in [("far", "ROUTE", "far"), ("city", "CITY", "after")]:
    for metric in ("rss","static","logical","views","nodes","objects","orphans"):
        row(section+" · "+metric, lambda s: median(r[test][0][moment][metric] for r in s[section]))
for city in (False, True):
    for label, fn in [("média ms",mean),("mediana ms",median),("P95 ms",lambda a:percentile(a,.95)),
                      ("P99 ms",lambda a:percentile(a,.99)),("máximo ms",max),("quadros",len),
                      (">16,67 ms",lambda a:sum(v>16.67 for v in a)),(">33,33 ms",lambda a:sum(v>33.33 for v in a))]:
        row(("Cidade" if city else "Passeio")+" · "+label, lambda s: fn(frames(s,city)))
for i, label in [(0,"Antes do F3"),(1,"F3 ativo"),(2,"Fechado"),(4,"Segundo fechamento")]:
    for j, metric in [(1,"RSS"),(3,"texturas")]:
        row(f"{label} · {metric} MB", lambda s: median(r[i][j] for r in s["min"])/1e6)
