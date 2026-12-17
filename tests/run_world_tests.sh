#!/usr/bin/env bash
# Roda os testes automáticos do mundo 0.9.0, 0.10.0 e 0.10.1 (sem janela). Cada fase é um processo novo do Godot,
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
# 0.10.0 (tests/world_tests_010.gd)
run010() {
	echo "=================== fase 0.10.0: $* ==================="
	"$GODOT" --headless --path . --script res://tests/world_tests_010.gd -- --test-saves "$@" 2>&1 \
		| grep -E "^\[TESTE\]|^    |SCRIPT ERROR|ERROR:|^   at:|Parse Error|WARNING: .*([Mm]undo|world)"
	local code=${PIPESTATUS[0]}
	echo "fase $1 terminou com código $code"
	total=$((total + code))
}
run --phase=clean
run010 --phase=map010
run010 --phase=habitat
run010 --phase=durability
run010 --phase=durability_b
run --phase=clean
run010 --phase=plane010
run010 --phase=caves010
run010 --phase=caves010_b
run --phase=clean
run010 --phase=records
run010 --phase=records_b
run --phase=clean
run010 --phase=persist010
run010 --phase=persist010_b
run --phase=clean
run010 --phase=play010
# save REAL da 0.9.0 (tests/fixtures/save_090) aberto pela 0.10.0
run --phase=clean --fixture=090
run --phase=restart
run010 --phase=compat090
# 0.10.1 (tests/world_tests_0101.gd)
run0101() {
	echo "=================== fase 0.10.1: $* ==================="
	"$GODOT" --headless --path . --script res://tests/world_tests_0101.gd -- --test-saves "$@" 2>&1 \
		| grep -E "^\[TESTE\]|^    |SCRIPT ERROR|ERROR:|^   at:|Parse Error|WARNING: .*([Mm]undo|world)"
	local code=${PIPESTATUS[0]}
	echo "fase $1 terminou com código $code"
	total=$((total + code))
}
run --phase=clean
run0101 --phase=states0101
run0101 --phase=states0101_b
run0101 --phase=water0101
run0101 --phase=shore0101
run --phase=clean
run0101 --phase=swim0101
run0101 --phase=swim0101_b
# save REAL da 0.10.0 (tests/fixtures/save_0100) aberto pela 0.10.1
run --phase=clean --fixture=0100
run0101 --phase=compat0100
run0101 --phase=persist010_b
# natação própria (animações exportadas da Oficina de personagens; tests/world_tests_swim.gd)
runswim() {
	echo "=================== fase natação própria: $* ==================="
	"$GODOT" --headless --path . --script res://tests/world_tests_swim.gd -- --test-saves "$@" 2>&1 \
		| grep -E "^\[TESTE\]|^    |SCRIPT ERROR|ERROR:|^   at:|Parse Error|WARNING: .*([Mm]undo|world)"
	local code=${PIPESTATUS[0]}
	echo "fase $1 terminou com código $code"
	total=$((total + code))
}
run --phase=clean
runswim --phase=swimanim
# save REAL da 0.10.1 (tests/fixtures/save_0101, gravado nadando) aberto com as animações novas
run --phase=clean --fixture=0101
runswim --phase=compat0101
run0101 --phase=swim0101_b
echo "==================================================="
echo "TOTAL DE FALHAS: $total"
exit $total
