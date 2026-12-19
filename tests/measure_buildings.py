"""Executar no clone importado a medir. Lê cópias de bp_setup, jamais altera as originais."""
import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import time

parser = argparse.ArgumentParser()
parser.add_argument("fixtures", type=Path, help="f0/data, f1/data, ... com a pasta XDG completa")
parser.add_argument("output", type=Path)
parser.add_argument("houses", nargs="+", type=int)
args = parser.parse_args()
out = args.output.resolve()
out.mkdir(parents=True)


def measure(count, run):
    folder = out / f"{count}-{run}"
    shutil.copytree(args.fixtures / f"f{count}" / "data", folder / "data")
    env = os.environ.copy()
    for key in ("data", "config", "cache"):
        env[f"XDG_{key.upper()}_HOME"] = str(folder / key)
    target = folder / "measure.json"
    command = [env.get("GODOT", "godot"), "--headless", "--script",
               "res://tools/world_authoring/benchmark_persistencia.gd",
               "--", "--test-saves", "--phase=bp_measure", "--out=" + str(target)]
    with (folder / "log").open("w") as log:
        proc = subprocess.Popen(command, env=env, stdout=log, stderr=subprocess.STDOUT)
        peak = 0
        while proc.poll() is None:
            try:
                status = Path(f"/proc/{proc.pid}/status").read_text()
                peak = max(peak, int(status.split("VmHWM:")[1].split()[0]))
            except (IndexError, FileNotFoundError, ProcessLookupError):
                pass
            time.sleep(.05)
    data = json.loads(target.read_text())
    if proc.returncode or data["pieces"] != count * 30 or "ERROR:" in (folder / "log").read_text():
        raise RuntimeError(folder)
    data["peak_mb"] = peak * .001024 if peak else None
    sandbox = next((folder / "data").rglob("test_sandbox"))
    data["files_bytes"] = sum(p.stat().st_size for p in sandbox.rglob("*") if p.is_file())
    (folder / "stats.json").write_text(json.dumps(data))
    print(folder.name, data["rss_mb"], data["nodes"], flush=True)


for houses in args.houses:
    for i in range(5 if houses <= 200 else 3 if houses == 400 else 1):
        measure(houses, i)
