#!/usr/bin/env bash
# Roda os testes automáticos do mundo 0.9.0, 0.10.0, 0.10.1, 0.10.3, 0.10.4 e 0.10.7 (sem janela; as fases renderizadas usam xvfb-run). Cada fase é um processo novo do Godot,
# então "fechar e reabrir o jogo" é de verdade. Usa só a pasta de teste user://test_sandbox/.
# Os testes da 0.10.5 e da 0.10.6 têm executores próprios: tests/run_integrity_0105.py e tests/run_streaming_0106.py.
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
# 0.10.3: folhas do personagem compactadas em atlas (tests/world_tests_atlas.gd)
runatlas() {
	echo "=================== fase atlas 0.10.3: $* ==================="
	"$GODOT" --headless --path . --script res://tests/world_tests_atlas.gd -- --test-saves "$@" 2>&1 \
		| grep -E "^\[TESTE\]|^    |SCRIPT ERROR|ERROR:|^   at:|Parse Error|WARNING: .*([Mm]undo|world)"
	local code=${PIPESTATUS[0]}
	echo "fase $1 terminou com código $code"
	total=$((total + code))
}
run --phase=clean
runatlas --phase=atlas_optimization
# save REAL da 0.10.2 (tests/fixtures/save_0102) aberto com os atlas
run --phase=clean --fixture=0102
runatlas --phase=atlas_optimization_g
run010 --phase=persist010_b
# 0.10.4: persistência do mundo e dos chunks (tests/world_tests_0104.gd)
run0104() {
	echo "=================== fase persistência 0.10.4: $* ==================="
	"$GODOT" --headless --path . --script res://tests/world_tests_0104.gd -- --test-saves "$@" 2>&1 \
		| grep -E "^\[TESTE\]|^    |^      |SCRIPT ERROR|ERROR:|^   at:|Parse Error|WARNING: .*([Mm]undo|world|Game)"
	local code=${PIPESTATUS[0]}
	echo "fase $1 terminou com código $code"
	total=$((total + code))
}
run --phase=clean
run0104 --phase=persist0104
run0104 --phase=persist0104_b
run0104 --phase=recover0104_break
run0104 --phase=recover0104
run0104 --phase=recover0104_tmp_break
run0104 --phase=recover0104_tmp
run --phase=clean
run0104 --phase=goback0104
run --phase=clean
run0104 --phase=savefail0104
run --phase=clean
run0104 --phase=format0104
run --phase=clean
run0104 --phase=worlds0104
# 0.10.7: save antigo recuperado pela cópia, saída na tela quando o save trava e porta no intervalo de gravação
# (tests/world_tests_0107.gd). Nas fases em que o save trava, as linhas "ERROR:" com o motivo são esperadas: o jogo
# registra o bloqueio. O que conta é o código da fase.
run0107() {
	echo "=================== fase 0.10.7: $* ==================="
	"$GODOT" --headless --path . --script res://tests/world_tests_0107.gd -- --test-saves "$@" 2>&1 \
		| grep -E "^\[TESTE\]|^    |^      |SCRIPT ERROR|ERROR:|^   at:|Parse Error|WARNING: .*([Mm]undo|world|Game|[Ss]ave)"
	local code=${PIPESTATUS[0]}
	echo "fase $1 terminou com código $code"
	total=$((total + code))
}
run --phase=clean --fixture=0102
run0107 --phase=leg_player
run0107 --phase=leg_reopen
run --phase=clean --fixture=0102
run0107 --phase=leg_world
run0107 --phase=leg_reopen
run --phase=clean --fixture=0102
run0107 --phase=leg_regions
run0107 --phase=leg_reopen
run --phase=clean --fixture=0102
run0107 --phase=leg_bad_copy
run --phase=clean --fixture=0102
run0107 --phase=leg_future_copy
run --phase=clean --fixture=0102
run0107 --phase=leg_bad_orphan
run0107 --phase=leg_after_quit
run --phase=clean
run0107 --phase=block_midgame
run --phase=clean --fixture=0102
run0107 --phase=door_interval
run0107 --phase=door_reopen
# fases RENDERIZADAS (precisam de janela): comparação da tela atlas x 0.10.2 e o shader da natação com os atlas.
# Só rodam com xvfb-run instalado; sem ele o resumo avisa que NÃO rodaram (não contam como aprovadas).
renderizado() {
	echo "=================== fase renderizada: $* ==================="
	xvfb-run -a -s "-screen 0 1280x720x24" "$GODOT" --rendering-driver opengl3 --audio-driver Dummy --path . "$@" 2>&1 \
		| grep -E "^\[TESTE\]|^\[INFO\]|^\[Shader\]|SCRIPT ERROR|ERROR:|^   at:|Parse Error"
	local code=${PIPESTATUS[0]}
	echo "fase renderizada terminou com código $code"
	total=$((total + code))
}
if command -v xvfb-run >/dev/null 2>&1; then
	run --phase=clean
	renderizado --script res://tests/world_tests_atlas.gd -- --test-saves --phase=atlas_optimization_f
	run --phase=clean
	renderizado --script res://tools/world_authoring/check_swim_shader_render.gd
else
	echo "AVISO: xvfb-run não encontrado: atlas_optimization_f e check_swim_shader_render NÃO rodaram"
fi
echo "==================================================="
echo "TOTAL DE FALHAS: $total"
exit $total
