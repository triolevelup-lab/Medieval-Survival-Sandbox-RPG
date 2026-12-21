"""Simulação contínua da fauna. Dados e saves ficam fora da raiz do jogo."""
import argparse
import json
import os
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
CASES = "ABCDEFGHI"


def run(out, group, phase, script, hz, minutes):
    env = os.environ.copy()
    env["ECO_HZ"] = str(hz)
    for key in ("DATA", "CONFIG", "CACHE"):
        path = out / "users" / group / key.lower()
        path.mkdir(parents=True, exist_ok=True)
        env[f"XDG_{key}_HOME"] = str(path)
    command = [env.get("GODOT", "godot"), "--headless", "--fixed-fps", str(hz),
               "--path", str(ROOT), "--script", f"res://tests/{script}.gd", "--",
               "--test-saves", f"--phase={phase}", f"--fixture={minutes}"]
    log = out / (phase + ".log")
    with log.open("x", encoding="utf-8") as stream:
        result = subprocess.run(command, stdout=stream, stderr=subprocess.STDOUT,
                                env=env, timeout=1800)
    text = log.read_text(encoding="utf-8")
    end = f"[TESTE] FASE {phase}:"
    if result.returncode or "ERROR:" in text or "FALHOU" in text or end not in text:
        raise RuntimeError(f"Confira {log}\n{text[-1000:]}")
    print(next(line for line in text.splitlines() if line.startswith(end)), flush=True)
    return text.splitlines()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, help="pasta nova fora do projeto")
    parser.add_argument("--hz", type=int, choices=[10, 30, 60], default=10)
    parser.add_argument("--minutes", type=int, choices=[1, 10, 30, 60], default=60)
    parser.add_argument("--cases", nargs="+", choices=list(CASES), default=list(CASES))
    parser.add_argument("--contracts", action="store_true", help="apenas testes de regras e reabertura")
    opts = parser.parse_args()
    out = opts.directory.resolve()
    if ROOT == out or ROOT in out.parents:
        parser.error("Use uma pasta nova fora do projeto.")
    out.mkdir(parents=True, exist_ok=False)
    if opts.contracts:
        for phase in ("guards", "vacant", "replace", "settled"):
            group = "guards" if phase == "guards" else "persistence"
            run(out, group, phase, "wildlife_ecology_contract", 60, 1)
        return
    records = []
    for phase in opts.cases:
        lines = run(out, phase, phase, "wildlife_ecology", opts.hz, opts.minutes)
        samples = [json.loads(s[4:]) for s in lines if s.startswith("ECO ")]
        expected = sorted({m for m in (10, 30, opts.minutes) if m <= opts.minutes})
        if [s["minutes"] for s in samples] != expected:
            raise RuntimeError(f"Faltam amostras de {phase}")
        seed = next(json.loads(s[5:]) for s in lines if s.startswith("SEED "))
        records.append({"setup": seed, "samples": samples})
        (out / "eco.json").write_text(json.dumps(records, ensure_ascii=False, indent=2)
                                      + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
