"""Linux, Godot 4.3. GODOT=/caminho/godot python3 tests/run_integrity_0105.py
Usa apenas diretórios temporários novos. Cada SIGKILL precisa encerrar o processo.
"""
import hashlib
import json
import os
from pathlib import Path
import shutil
import signal
import subprocess
import tempfile

PROJECT = Path(__file__).resolve().parents[1]
P, W, R = "save_game.json", "world_save.json", "world/demo_world/overworld/r_7_19.json"
TREE = "overworld:t_239_609"
ID = "demo_world"


def require(ok, msg):
    if not ok:
        raise AssertionError(msg)


def run(home, phase, fixture=ID, kill=False):
    env = dict(os.environ)
    for name in ("data", "cache", "config"):
        env["XDG_" + name.upper() + "_HOME"] = str(home / name)
    script = "operations_0105" if phase in ("schema","actions","again") else "save_integrity_0105"
    cmd = [env.get("GODOT", "godot"), "--headless", "--path", str(PROJECT),
           "--script", f"res://tests/{script}.gd", "--", "--test-saves",
           "--phase=" + phase, "--fixture=" + fixture]
    r = subprocess.run(cmd, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                       text=True, timeout=90)
    expected = -signal.SIGKILL if kill else 0
    print(home.name, phase, fixture, "exit", r.returncode,
          *[s for s in r.stdout.splitlines() if s.startswith(("[TESTE]", "OPEN ", "STOP "))], flush=True)
    require(r.returncode == expected and "SCRIPT ERROR" not in r.stdout and
            (kill or " ok, 0 falhas" in r.stdout), r.stdout)
    return next((home / "data").glob("godot/app_userdata/*/test_sandbox"))


def read(path):
    return json.loads(path.read_bytes())


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def verify(home, action, after):
    hashes = []
    for i in range(3):
        base = run(home, "open")
        items = read(base / P)["inventory"]
        world = read(base / W)
        key = "wood_plank" if action == "build" else "wood"
        count = sum(slot["count"] for slot in items if slot and slot["id"] == key)
        if action == "build":
            pieces = list(world["structures"].values())
            require(all(d["piece_id"] == "wood_floor_planks" for d in pieces), pieces)
            pair = (len(pieces), count)
            want = (1, 0) if after else (0, 2)
        else:
            rec = read(base / R)["nodes"].get(TREE, {}) if (base / R).exists() else {}
            pair = (rec.get("hp", 3), count)
            require(rec.get("exhausted", False) == after, rec)
            want = (0, 3) if after else (3, 0)
        hashes.append(tuple(sha(base / k) if (base / k).exists() else None for k in (P, W, R)))
        require(pair == want and hashes[0] == hashes[i], (home, action, pair, want, hashes))
        print("PASS", home.name, i+1, action, "obtido", pair, "esperado", want, flush=True)


def matrix(tmp):
    cuts = "before intent partial staged validate verified rename published commit committed cleanup".split()
    for action in ("build", "tree"):
        for point in cuts:
            home = tmp / (action + "-kill-" + point)
            run(home, action, "kill-" + point, True)
            verify(home, action, point in ("committed", "cleanup"))
        faults = ["region", "short", "rename", "commit", "open", "validate", "normal"]
        if action == "build":
            faults.extend(["player", "bak_dir", "permission"])
        for point in faults:
            home = tmp / (action + "-" + point)
            run(home, action, point)
            verify(home, action, point == "normal")


def corruptions(tmp):
    for name, action, file, field, value in [
        ("truncado", "build", W, "", b"{"),
        ("vazio", "build", W, "", b""),
        ("sem_estruturas", "build", W, "structures", None),
        ("colecao", "build", W, "structures", []),
        ("inventario", "build", P, "inventory", {}),
        ("outro_mundo", "tree", R, "world_id", "B"),
        ("outra_chave", "tree", R, "key", "cave_small/r_0_0"),
        ("outro_id", "tree", R, "nodes", {"outro:t_1_2": {}}),
        ("futuro", "build", W, "version", 5),
        ("futuro_regiao", "tree", R, "version", 2),
        ("futuro_personagem", "build", P, "version", 3),
        ("sem_candidato", "build", W, "", b"{"),
        ("anterior", "build", W, "", b"{"),
        ("recuperacao", "build", W, "", b"{"),
    ]:
        home = tmp / name
        shutil.copytree(tmp / (action + "-normal"), home)
        base = next((home / "data").rglob("test_sandbox"))
        path = base / file
        original = sha(path)
        if field:
            d = read(path)
            if value is None:
                d.pop(field)
            else:
                d[field] = value
            value = json.dumps(d).encode()
        path.write_bytes(value)
        if name in ("sem_candidato", "anterior"):
            (base / "generations" / (original + ".data")).write_bytes(b"{")
        if name == "sem_candidato":
            for replica in (base / "generations").glob("*.data"):
                replica.write_bytes(b"")
            path.with_suffix(".bak").write_bytes(b"{}")
        if name == "truncado":
            path.with_suffix(".bak").write_bytes(b'{"version":4}')
        if name.startswith("futuro") or name == "sem_candidato":
            def snapshot():
                return {p: sha(p) for p in base.rglob("*") if p.is_file()}
            before = snapshot()
            run(home, "blocked")
            run(home, "reject")
            require(snapshot() == before, "candidatos alterados")
            print("PASS preservação", name)
        else:
            if name == "recuperacao":
                run(home, "recover", kill=True)
            verify(home, action, name != "anterior")
            require(any(p.read_bytes() == value for p in path.parent.glob(path.stem + "_invalido_*")),
                    "original divergente ausente")


def other(tmp):
    home = tmp / "AB"
    base = run(home, "worlds", "seed")
    for world in ("A", "B"):
        path = base / "worlds" / hashlib.sha256(world.encode()).hexdigest() / W
        path.write_bytes(b"{")
        run(home, "worlds", "check")
        require(read(path)["world_id"] == world, world)
    run(tmp / "late", "late")


if __name__ == "__main__":
    with tempfile.TemporaryDirectory(prefix="rpg105-") as work:
        root = Path(work)
        for phase in ("schema","actions","again"):
            run(root / ("schema" if phase == "schema" else "actions"), phase)
        other(root)
        matrix(root)
        corruptions(root)
        print("PASS integridade 0.10.5")
