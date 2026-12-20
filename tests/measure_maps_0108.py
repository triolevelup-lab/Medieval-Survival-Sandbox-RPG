"""Mede em série duas raízes já importadas, uma por chamada. Saída fora do projeto."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import time

fixtures, out = map(lambda x: Path(x).resolve(), sys.argv[1:])
out.mkdir(parents=True)
for name, script, phase, count in [
    ("route", "map_route_0108", "route", 5),
    ("repeat", "map_route_0108", "repeat", 3),
    ("city", "building_city", "city", 3),
    ("far", "building_route", "route", 3),
]:
    for i in range(count):
        folder = out / f"{name}{i}"
        folder.mkdir()
        if name in ("far", "city"):
            shutil.copytree(fixtures / name / "data", folder / "data")
        env = os.environ.copy()
        for key in ("data", "config", "cache"):
            env[f"XDG_{key.upper()}_HOME"] = str(folder / key)
        cmd = [env.get("GODOT", "godot"), "--headless", "--max-fps", "60" if name == "city" else "0",
               "--script", f"res://tests/{script}.gd", "--", "--test-saves", f"--phase={phase}"]
        peak = 0
        log = folder / "log"
        with log.open("w") as f:
            proc = subprocess.Popen(cmd, stdout=f, stderr=subprocess.STDOUT, env=env)
            while proc.poll() is None:
                try:
                    status = Path(f"/proc/{proc.pid}/status").read_text()
                    peak = max(peak, int(status.split("VmHWM:")[1].split()[0]) * 1024)
                except (IndexError, FileNotFoundError, ProcessLookupError):
                    pass
                time.sleep(.025)
        lines = log.read_text()
        if proc.returncode or "ERROR:" in lines or "0 falhas" not in lines or "FALHOU" in lines:
            raise RuntimeError(log)
        result = {"peak":peak}
        for tag in ("POINT","QUERY","CITY","ROUTE"):
            result[tag] = [json.loads(line.split(" ",1)[1]) for line in lines.splitlines()
                           if line.startswith(tag+" ")]
        (folder / "sample.json").write_text(json.dumps(result))
        print(folder.name, peak, flush=True)
