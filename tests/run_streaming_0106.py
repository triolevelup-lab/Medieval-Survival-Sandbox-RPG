"""Godot 4.3. Cada processo recebe um XDG próprio. Não reutiliza diretórios existentes."""
import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess

HERE = Path(__file__).resolve().parent
parser = argparse.ArgumentParser()
parser.add_argument("output", type=Path)
parser.add_argument("--project", type=Path, default=HERE.parent)
parser.add_argument("--repeat", type=int, default=3)
parser.add_argument("--houses", type=Path, help="pasta com bench104-{20,200}/data feitos por bp_setup")
parser.add_argument("--suite", action="store_true")
args = parser.parse_args()
out = args.output.resolve()
out.mkdir(parents=True)
project = args.project.resolve()
print(subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=project, text=True))


def run(folder, phase, script, *extra):
    folder.mkdir(exist_ok=True)
    env = dict(os.environ)
    for key in ("data", "config", "cache"):
        env[f"XDG_{key.upper()}_HOME"] = str(folder / key)
    cmd = [env.get("GODOT", "godot"), "--headless", "--path", str(project),
           "--script", str(script), "--", "--test-saves", "--phase=" + phase, *extra]
    log = folder / (phase + ".log")
    with log.open("w") as f:
        r = subprocess.run(cmd, env=env, stdout=f, stderr=subprocess.STDOUT, timeout=360)
    text = log.read_text()
    print(log, text.splitlines()[-1], flush=True)
    if r.returncode or "SCRIPT ERROR" in text or "0 falhas" not in text or (phase != "bp_measure" and ": 0 ok," in text):
        raise RuntimeError(log)


if args.suite:
    test = HERE / "region_cache_0106.gd"
    for phase in ("cache", "chunks", "broken", "pending"):
        run(out / phase, phase, test)
    run(out / "house", "persist0104", "res://tests/world_tests_0104.gd")
    for phase in ("tour", "return"):
        run(out / "house", phase, test)
else:
    for i in range(args.repeat):
        run(out / str(i), "stream", HERE / "streaming_0106.gd")
    if args.houses:
        for n in (20, 200):
            for i in range(args.repeat):
                folder = out / f"h{n}-{i}"
                shutil.copytree(args.houses / f"bench104-{n}/data", folder / "data")
                dest = folder / "measure.json"
                run(folder, "bp_measure", "res://tools/world_authoring/benchmark_persistencia.gd",
                    "--out=" + str(dest))
                result = json.loads(dest.read_text())
                assert result["pieces"] == n * 30
                root = next((folder / "data").rglob("test_sandbox"))
                result["sandbox_bytes"] = sum(p.stat().st_size for p in root.rglob("*") if p.is_file())
                dest.write_text(json.dumps(result, indent=2))
