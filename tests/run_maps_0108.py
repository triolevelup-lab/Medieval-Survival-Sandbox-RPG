"""Bateria de abertura e viagens, em diretórios XDG novos. Veja docs/0108_TESTES.md."""
import argparse
import os
from pathlib import Path
import shutil
import subprocess

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("out", type=Path, help="diretório novo fora do repositório")
parser.add_argument("--base", type=Path, help="clone de teste da 0.10.7 com map_safety_0108.gd")
args = parser.parse_args()
root = Path(__file__).resolve().parents[1]
base = args.base.resolve() if args.base else root
out = args.out.resolve()
if root in out.parents or base in out.parents:
    parser.error("Escolha uma pasta externa")
out.mkdir(parents=True)
failed = []


def run(folder, phase, fixture="", project=root, script="map_safety_0108"):
    env = os.environ.copy()
    for key in ("data", "config", "cache"):
        env[f"XDG_{key.upper()}_HOME"] = str(folder / key)
    log = out / f"{phase}_{fixture}.log"
    cmd = [env.get("GODOT", "godot"), "--headless", "--path", str(project),
           "--script", f"res://tests/{script}.gd", "--", "--test-saves",
           "--phase=" + phase, "--fixture=" + fixture]
    with log.open("w") as f:
        proc = subprocess.run(cmd, env=env, stdout=f, stderr=subprocess.STDOUT, timeout=80)
    lines = log.read_text()
    print(log.name, *(s for s in lines.splitlines() if "[TESTE] FASE" in s), flush=True)
    errors = [s for s in lines.splitlines() if "ERROR:" in s and not
              (phase == "reject" and "Partida preservada." in s)]
    if errors or proc.returncode or "0 falhas" not in lines or "FALHOU" in lines:
        failed.append(log.name)


def fresh(name, source):
    dest = out / name
    shutil.copytree(source / "data", dest / "data")
    return dest


seed = out / "seed"
run(seed, "persist0104", project=base, script="world_tests_0104")
for name in ("missing", "empty", "biome", "size", "outside", "duplicate", "definition", "overlap"):
    run(fresh(name, seed), "reject", name)
for mode in ("bad_link", "release"):
    run(fresh(mode, seed), mode)
for cave in ("cave_small", "cave_medium", "cave_large"):
    inside = fresh(cave, seed)
    run(inside, "entry", cave, base)
    if cave == "cave_small":
        run(fresh("saved_map", inside), "reject", "saved_map")
    run(inside, "return_map", cave)
if failed:
    raise SystemExit("Falhas em " + ", ".join(failed))
