#!/usr/bin/env bash
# Roda os testes automáticos do mundo 0.9.0 (sem janela). Cada fase é um processo novo do Godot,
# então "fechar e reabrir o jogo" é de verdade. Usa só a pasta de teste user://test_sandbox/.
# Estes testes rodam no motor (Godot 4.3, Linux, sem janela): NÃO substituem o teste num aparelho Android.
# Uso: GODOT=/caminho/do/godot tests/run_world_tests.sh
set -u
GODOT="${GODOT:-godot}"
cd "$(dirname "$0")/.."
total=0
run() {
	echo "=================== fase: $* ==================="
	"$GODOT" --headless --path . --script res://tests/world_tests.gd -- --test-saves "$@" 2>&1 \
		| grep -E "^\[TESTE\]|SCRIPT ERROR|ERROR:|^   at:|Parse Error|WARNING: .*([Mm]undo|world)"
	local code=${PIPESTATUS[0]}
	echo "fase $1 terminou com código $code"
	total=$((total + code))
}
run --phase=clean
run --phase=fresh
run --phase=restart
run --phase=clean --fixture=071
run --phase=migrate071
run --phase=migrate071b
run --phase=clean --fixture=080
run --phase=migrate080
run --phase=migrate080b
run --phase=clean
run --phase=rooms_setup
run --phase=rooms_check
echo "==================================================="
echo "TOTAL DE FALHAS: $total"
exit $total
