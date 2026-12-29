#!/usr/bin/env bash
# Uso: GODOT=/caminho/Godot_4.3 bash tests/medir_bruma.sh /base/importada /saida/nova
set -euo pipefail
cd "$(dirname "$0")/.."
engine="${GODOT:-godot}"
base=$(realpath "$1")
out=$(realpath -m "$2")
mkdir "$out"
here=$PWD
for display in headless rendered; do
    for round in 1 2 3; do
        cases=(legacy original title list small giant)
        if [[ "$round" == 2 ]]; then cases=(giant small list title original legacy); fi
        for scene in "${cases[@]}"; do
            work=$here
            if [[ "$scene" == legacy ]]; then work=$base; fi
            trial="$out/$display-$scene-$round"
            export XDG_DATA_HOME="$trial/data" XDG_CACHE_HOME="$trial/cache" XDG_CONFIG_HOME="$trial/config"
            mkdir -p "$XDG_DATA_HOME" "$XDG_CACHE_HOME" "$XDG_CONFIG_HOME"
            cmd=("$engine" --headless)
            if [[ "$display" == rendered ]]; then
                cmd=(xvfb-run -a -s "-screen 0 1280x720x24" "$engine" --rendering-driver opengl3 --audio-driver Dummy)
            fi
            "${cmd[@]}" --path "$work" --fixed-fps 60 --script "$here/tests/bruma_ram.gd" -- --test-saves --menu "$scene" >"$trial.log" 2>&1
            if grep -qE '^(SCRIPT )?ERROR:' "$trial.log"; then echo "Falha em $trial.log"; exit 1; fi
            grep '^VESPERA ' "$trial.log" | cut -c9- >>"$out/raw.jsonl"
        done
    done
done
