#!/usr/bin/env bash
# Godot 4.3 no Linux, projeto já importado. Preserva as saídas em diretório novo.
set -eu
cd "$(dirname "$0")/.."
godot="${GODOT:-godot}"
out="$(mktemp -d "${TMPDIR:-/tmp}/vespera.XXXXXXXX")"
echo "Testes, perfis e imagens em $out"
export VESPERA_OUT="$out/fotos"
mkdir -p "$VESPERA_OUT"

run_case() (
    local user="$1" script="$2" view="$3" log="$out/$1-$2-${4:-novo}.log"
    shift 3
    export XDG_DATA_HOME="$out/$user/data" XDG_CACHE_HOME="$out/$user/cache" XDG_CONFIG_HOME="$out/$user/config"
    mkdir -p "$XDG_DATA_HOME" "$XDG_CACHE_HOME" "$XDG_CONFIG_HOME"
    local cmd=("$godot" --headless --max-fps 100)
    if [[ "$view" == window ]]; then
        cmd=(xvfb-run -a -s "-screen 0 1280x720x24" "$godot" --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60)
    fi
    if ! timeout 180 "${cmd[@]}" --path . -s "$PWD/tests/$script.gd" -- --test-saves --menu "$@" > "$log" 2>&1 ||
        grep -qE '^(SCRIPT )?ERROR:|^FALHA' "$log"; then
        cat "$log"
        exit 1
    fi
    tail -1 "$log"
)
run_case itens bruma_materiais window
run_case armas bruma_armas window
unset VESPERA_OUT
run_case itens bruma_materiais headless --again
run_case magias bruma_magias window
run_case viagem bruma_fluxo window
run_case viagem bruma_fluxo headless --again
run_case retorno bruma_retorno window
run_case grutas bruma_grutas headless
run_case catalogo bruma_catalogo window
for scene in bruma_lan_materiais bruma_lan; do
    run_case "host-$scene" "$scene" headless --host &
    pid=$!
    sleep 1
    guest=0
    run_case "cliente-$scene" "$scene" headless || guest=$?
    wait "$pid"
    if ((guest)); then exit "$guest"; fi
done
