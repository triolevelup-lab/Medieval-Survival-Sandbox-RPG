"""Godot 4.3. Cada suite recebe sua própria raiz XDG nova e não compartilha saves."""
import argparse
import json
import os
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser()
parser.add_argument("dir", type=Path)
parser.add_argument("--journey",action="store_true")
parser.add_argument("--shutdown",action="store_true")
parser.add_argument("--extended", action="store_true", help="recuperação, cordas e dez minutos simulados de curral")
parser.add_argument("--mobile", action="store_true", help="precisa de tela com ao menos 2400 x 1080")
parser.add_argument("--stage",action="store_true",help="90 modelos na Godot, 24 fps")
parser.add_argument("--gallery", action="store_true")
parser.add_argument("--perf", type=int, default=0, help="rodadas de medição completas")
parser.add_argument("--render", action="store_true")
opts=parser.parse_args()
out=opts.dir.resolve()
out.mkdir(parents=True,exist_ok=False)
results=[]

def run(group, phase, script="tests/wildlife_tests.gd", *extra):
    env=os.environ.copy()
    env.update({"XDG_"+key.upper()+"_HOME":str(out/group/key) for key in ("data","config","cache")})
    env["FAUNA_OUT"]=str(out)
    driver=["--rendering-driver","opengl3","--audio-driver","Dummy"] if phase=="gallery" or opts.render else ["--headless"]
    p=subprocess.run([env.get("GODOT","godot"),*driver,"--fixed-fps","24" if opts.stage else "60","--path",str(ROOT),
                      "--script","res://"+script,"--","--test-saves","--phase="+phase,*extra],
                     capture_output=True,text=True,env=env,timeout=1200 if phase=="farm" else 150)
    text=p.stdout+p.stderr
    (out/(group+"-"+phase+".log")).write_text(text)
    print(group,phase,p.returncode,[line for line in text.splitlines() if "FASE " in line],flush=True)
    if phase=="stop":
        if p.returncode!=-9 or "STOP "+group.split("-")[-1] not in text or "FALHOU" in text or "ERROR:" in text:
            raise RuntimeError(text[-1400:])
        return
    if p.returncode or "ERROR:" in text or ("FASE " not in text and phase!="bp_setup"):
        raise RuntimeError(text[-1400:])
    for line in text.splitlines():
        if line.startswith("FAUNA_RESULT "):
            results.append(json.loads(line.split(" ",1)[1]))
            (out/"metrics.json").write_text(json.dumps(results,indent=2)+"\n")

if opts.extended:
    for phase in ("prepare","reopen","synthetic"):
        run("isolated" if phase=="synthetic" else "recovery",phase,"tests/wildlife_recovery.gd")
    for phase in ("limit","refund","cache","bench"):
        run(phase,phase,"tests/wildlife_tether.gd")
    for phase in ("farm","return"):
        run("herd",phase,"tests/wildlife_farm.gd","--fixture=600")
elif opts.mobile:
    opts.render=True
    run("mobile","mobile","tests/wildlife_mobile.gd")
elif opts.journey:
    run("farm","persist0104","tests/world_tests_0104.gd")
    run("farm","extend","tests/building_journey.gd")
    for phase in ("fence","tour","return"):
        run("farm",phase,"tests/wildlife_journey.gd")
elif opts.shutdown:
    for op in ["giant","post","tie","untie","kill","trust","gear","mount","move"]:
        for cut in ["published","committed"]:
            group=op+"-"+cut
            for phase in ["stop","verify"]:
                run(group,phase,"tests/wildlife_shutdown.gd","--fixture="+group)
elif opts.stage:
    opts.render=True
    run("stage","all","tests/wildlife_stage.gd")
elif opts.gallery:
    opts.render=True
    for shot in ["gallery","trees","pen"]:
        run("shots_"+shot,shot,"tests/wildlife_field.gd")
elif opts.perf:
    for i in range(opts.perf):
        for phase in ["natural","0","10","25","50","100","far100","far500","far1000","far3000","far6000","forest","cave","combat","flock","ties","gallop","houses"]:
            group=phase+"_"+str(i)
            if phase=="houses":
                run(group,"bp_setup","tools/world_authoring/benchmark_persistencia.gd","--houses=200")
            run(group,phase,"tests/wildlife_perf.gd")
else:
    for phase in ("prepare","reopen","final"):
        run("life",phase)
    run("food","hunt")
    run("recipes","recipes")
    for phase in ("giant","trees","caves","migration","family"):
        run(phase,phase,"tests/wildlife_field.gd")
    for phase in ("pen","pen_back"):
        run("pens",phase,"tests/wildlife_field.gd")
