"""Executa a casa de quatro chunks com saves isolados e interrupções reais em Linux."""
import json
import os
from pathlib import Path
import re
import shutil
import signal
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
out = Path(sys.argv[1]).resolve()
out.mkdir(parents=True)


def run(folder, phase, kill=False):
    env = os.environ.copy()
    for key in ("data", "config", "cache"):
        env[f"XDG_{key.upper()}_HOME"] = str(folder / key)
    test = "building_scene" if phase == "populate" else "building_lifecycle"
    args = [env.get("GODOT", "godot"), "--headless", "--path", str(ROOT),
            "--script", f"res://tests/{test}.gd", "--", "--test-saves", "--phase=" + phase]
    result = subprocess.run(args, env=env, text=True, stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT, timeout=120)
    log = result.stdout
    (folder / (phase + ".log")).write_text(log)
    print(folder.name, result.returncode, log.splitlines()[-1], flush=True)
    if "ERROR:" in log or "FALHOU" in log:
        raise RuntimeError(folder)
    if kill:
        target = {"travel": "published", "move": "published", "demolish": "commit"}.get(phase, phase)
        if result.returncode != -signal.SIGKILL or not re.search(r"^STOP "+target+r"$", log, re.M):
            raise RuntimeError(phase)
    elif result.returncode or not re.search(r"FASE "+phase+r": [1-9]\d* ok, 0 falhas", log):
        raise RuntimeError(phase)


def snapshot(folder):
    base = next((folder / "data").rglob("test_sandbox"))
    world = json.loads((base / "world_save.json").read_text())
    player = json.loads((base / "save_game.json").read_text())
    return world["structures"], world["player"]["map_id"], player["inventory"], player["equipment"]


run(out, "populate")
expected = snapshot(out)
for name in ("cycle", "operations", "interaction", "before_drop", "after_drop", "bench", "partial_load",
             "move", "demolish", "travel"):
    child = out / name
    shutil.copytree(out / "data", child / "data")
    kill = name not in ("cycle", "operations", "interaction")
    run(child, name, kill)
    if name == "operations":
        run(child, "demolished")
    if kill:
        for attempt in range(2):
            run(child, "verify")
            (child / "verify.log").rename(child / f"verify{attempt}.log")
            if snapshot(child) != expected:
                raise RuntimeError("Estado divergente após " + name)
print("PASS")
