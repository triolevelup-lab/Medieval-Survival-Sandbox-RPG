extends "res://tests/world_tests_0104.gd"
## 0.10.7: testes das pendências 1, 2 e 3 (equipe/PENDENCIAS.md). Cada fase é um processo novo do Godot e usa só a
## pasta de teste (user://test_sandbox/, com -- --test-saves). Rodam pelo tests/run_world_tests.sh.
##
## Pendência 1, save antigo (sem índice de gerações) com um arquivo danificado. Cada caso parte do save REAL da 0.10.2
## (antes: world_tests.gd --phase=clean --fixture=0102), estraga só a pasta de teste e abre o jogo de verdade.
##   leg_player       personagem cortado ao meio, .tmp bom e .bak cortado: abre pelo .tmp e guarda de lado o principal
##                    e o .bak estragados (a próxima gravação não escreve por cima deles)
##   leg_world        mundo sem principal (a 0.10.4 parou entre as duas trocas de nome), .tmp mais novo e .bak
##                    antigo: abre pelo .tmp
##   leg_regions      região cortada com .tmp cortado e .bak bom, e região sem principal com .tmp: abre pelas cópias
##   leg_reopen       outro processo: abre pelo índice, sem recuperar nada de novo; o que foi guardado de lado continua
##   leg_bad_copy     mundo cortado e .bak de outro mundo: trava sem mudar arquivo nenhum. Depois de pôr a cópia certa
##                    na pasta, TENTAR DE NOVO (pendência 2) reabre a partida
##   leg_future_copy  mundo cortado e .bak de uma versão mais nova: trava sem mudar nada; TENTAR DE NOVO confere de
##                    novo e continua travado
##   leg_bad_orphan   personagem sem principal e só um .tmp cortado: trava sem mudar nada; SAIR DO JOGO fecha
##   leg_after_quit   outro processo, sem abrir o jogo: nenhum arquivo mudou depois do SAIR DO JOGO
## Pendência 2, saída na tela: conferida nos casos que travam (painel, toque com o jogo pausado, os dois botões).
##   block_midgame    jogo novo (antes: --phase=clean): uma região sem nenhuma fonte boa trava a partida no meio do
##                    jogo; o painel aparece; TENTAR DE NOVO abre pela última geração verificada
## Pendência 3, porta no intervalo de gravação (save da 0.10.2, que tem uma porta pronta):
##   door_interval    o toque não grava na hora; o intervalo grava; fechar o jogo logo depois do toque também grava
##   door_reopen      outro processo: a porta voltou como ficou
## Estes testes rodam no motor (Godot 4.3, Linux, sem janela). NÃO substituem o teste num aparelho Android.

const GenScript = preload("res://scripts/systems/save_generation.gd")
const EXPECT_0107 := "user://test_sandbox/expect_0107.json"
const P_BASE := "user://test_sandbox/save_game"
const W_BASE := "user://test_sandbox/world_save"
const R_CUT := "user://test_sandbox/world/demo_world/overworld/r_-4_20"
const R_CUT_KEY := "overworld/r_-4_20"
const R_CUT_ID := "overworld:t_-128_649"
const R_GONE := "user://test_sandbox/world/demo_world/cave_small/r_25_0"
const R_GONE_KEY := "cave_small/r_25_0"
const R_GONE_ID := "cave_small:r_816_28"
const BENCH_ID := "workbench_1797537760_9878"
const MSG_INVALID := "Save antigo inválido ou de outro mundo. Originais preservados."
const MSG_FUTURE_COPY := "Uma cópia do save pertence a uma versão mais nova."
const MSG_INCOMPLETE := "Save antigo incompleto. Preserve a pasta para recuperação."


func _run() -> void:
	match phase:
		"leg_player":
			await _leg_player()
		"leg_world":
			await _leg_world()
		"leg_regions":
			await _leg_regions()
		"leg_reopen":
			await _leg_reopen()
		"leg_bad_copy", "leg_future_copy", "leg_bad_orphan":
			await _leg_blocked()
		"leg_after_quit":
			_leg_after_quit()
		"block_midgame":
			await _block_midgame()
		"door_interval":
			await _door_interval()
		"door_reopen":
			await _door_reopen()
		_:
			await super._run()
			return
	await finish()


# ---------------------------------------------------------------- utilidades

func _put(user_path: String, bytes: PackedByteArray) -> void:
	var f := FileAccess.open(user_path, FileAccess.WRITE)
	f.store_buffer(bytes)
	f.close()


## Gravação cortada ao meio: o jeito mais comum de um arquivo estragar quando o jogo morre escrevendo.
func _cut(bytes: PackedByteArray) -> PackedByteArray:
	return bytes.slice(0, bytes.size() / 2)


func _json_bytes(data: Dictionary) -> PackedByteArray:
	return JSON.stringify(data, "\t").to_utf8_buffer()


func _sha(bytes: PackedByteArray) -> String:
	return GenScript.digest(bytes)


## SHA-256 de todos os arquivos da pasta de teste (com subpastas), sem o arquivo de expectativas destes testes.
func _tree_hashes(dir: String = SANDBOX) -> Dictionary:
	var out := {}
	if not DirAccess.dir_exists_absolute(dir):
		return out
	for f in DirAccess.get_files_at(dir):
		if dir + f != EXPECT_0107:
			out[dir + f] = FileAccess.get_sha256(dir + f)
	for d in DirAccess.get_directories_at(dir):
		out.merge(_tree_hashes(dir + d + "/"))
	return out


## Arquivos guardados de lado (<nome>_invalido_<hex>.json) ao lado de `base` (caminho sem extensão).
func _aside(base: String) -> Array:
	var out := []
	for f in _invalid_copies(base.get_base_dir() + "/", base.get_file() + "_invalido_"):
		out.append(base.get_base_dir() + "/" + f)
	return out


## {arquivo guardado de lado: SHA-256} ao lado de `base`.
func _aside_shas(base: String) -> Dictionary:
	var out := {}
	for f in _aside(base):
		out[str(f)] = FileAccess.get_sha256(str(f))
	return out


## true se os arquivos guardados de lado têm exatamente estes conteúdos (em qualquer ordem).
func _same_shas(aside: Dictionary, contents: Array) -> bool:
	var want := []
	for c in contents:
		want.append(_sha(c))
	var got: Array = aside.values()
	want.sort()
	got.sort()
	return got == want


## Corpo do índice de gerações n (0 ou 1), lido do disco ({} se não existe ou não confere).
func _index(n: int) -> Dictionary:
	var g = GenScript.new("demo_world")
	return g._decode(g._slot(n))


## Abre o jogo como start_game, sem esperar: os arquivos são conferidos logo depois da abertura, antes de qualquer
## gravação com intervalo. A cena principal vira a cena atual, como no jogo (TENTAR DE NOVO a recarrega).
func _open_game() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	world = main.get_node("World")
	player = world.call("get_player")


## Depois de TENTAR DE NOVO: a cena nova entra na árvore no quadro seguinte.
func _after_reload() -> void:
	await frames(3)
	main = current_scene
	world = main.get_node("World") if main != null else null
	player = world.call("get_player") if world != null else null


func _feed_has(part: String) -> bool:
	var feed: Node = main.get_node("HUD").get("loot_feed")
	for line in feed.get_children():
		if line is Label and (line as Label).text.contains(part):
			return true
	return false


## Toque completo (encostar e soltar) no centro de um botão do painel, pelo mesmo caminho dos toques de verdade.
func _tap(panel: Node, button: Control) -> void:
	for pressed in [true, false]:
		var t := InputEventScreenTouch.new()
		t.index = 0
		t.position = button.get_global_rect().get_center()
		t.pressed = pressed
		panel.call("_input", t)


func _check_session_ok(label: String) -> void:
	var s = game.session
	check("%s: abriu sem travar" % label, s != null and s.blocked == "" and not paused, s.blocked if s != null else "sem sessão")


func _check_saves_after(label: String) -> void:
	save_all()
	check("%s: grava normalmente por cima da recuperação" % label, game.session.blocked == "" and int(game.session.current.get("seq", 0)) >= 1,
			"seq %s" % str(game.session.current.get("seq")))


# ---------------------------------------------------------------- pendência 1: recupera pela cópia

func _leg_player() -> void:
	var original := _dict_file(P_BASE + ".json")
	check("personagem: save da 0.10.2, sem índice, na pasta de teste", not original.is_empty()
			and not FileAccess.file_exists(SANDBOX + "generations/index0"))
	var good := original.duplicate(true)
	good["xp"] = 37   # marca da cópia boa: o jogo tem que abrir com ela
	var good_bytes := _json_bytes(good)
	var broken := _cut(_bytes(P_BASE + ".json"))
	var bak_broken := _cut(good_bytes)   # bytes diferentes do principal cortado: dá para saber qual é qual
	_put(P_BASE + ".json", broken)       # principal cortado ao meio
	_put(P_BASE + ".tmp", good_bytes)    # temporário completo: serve
	_put(P_BASE + ".bak", bak_broken)    # cópia anterior também cortada: não serve
	_open_game()
	_check_session_ok("personagem")
	var s = game.session
	var aside := _aside_shas(P_BASE)
	check("personagem: o principal e o .bak estragados foram guardados de lado, com os mesmos bytes",
			aside.size() == 2 and _same_shas(aside, [broken, bak_broken]), str(aside))
	check("personagem: o .tmp assumiu o lugar do principal", _bytes(P_BASE + ".json") == good_bytes)
	check("personagem: o .tmp continua onde estava e o .bak estragado saiu do caminho da próxima gravação",
			_bytes(P_BASE + ".tmp") == good_bytes and not FileAccess.file_exists(P_BASE + ".bak"))
	var first := _index(0)
	check("personagem: a geração inicial confirma a cópia (SHA-256)", int(first.get("seq", -1)) == 0
			and str(first.get("operation", "")) == "legacy"
			and str((first.get("files", {}) as Dictionary).get("save_game.json", "")) == _sha(good_bytes), str(first))
	check("personagem: recuperação registrada na sessão", str(s.recovered.get("save_game.json", "")).ends_with("save_game.tmp")
			and str(s.recovered.get("legacy", "")) == "save_game.tmp", str(s.recovered))
	await frames(10)
	check("personagem: o jogo usa a cópia (XP 37)", int(game.progression.xp) == 37, str(game.progression.xp))
	check("personagem: aviso na tela", _feed_has("cópia de segurança"))
	_check_saves_after("personagem")
	check("personagem: depois de gravar, o que foi guardado de lado continua igual", _aside_shas(P_BASE) == aside)
	write_json(EXPECT_0107, {"case": "player", "xp": 37, "aside": aside})


func _leg_world() -> void:
	var old_bytes := _bytes(W_BASE + ".json")
	var newer := _dict_file(W_BASE + ".json")
	var structures: Dictionary = newer.get("structures", {})
	check("mundo: save da 0.10.2 com 34 estruturas e a bancada %s" % BENCH_ID, structures.size() == 34 and structures.has(BENCH_ID))
	structures.erase(BENCH_ID)   # a gravação mais nova (o .tmp) já não tem essa bancada
	var newer_bytes := _json_bytes(newer)
	# A 0.10.4 parou entre as duas trocas de nome: o principal virou .bak e o .tmp completo ainda não tinha assumido.
	check("mundo: preparar a gravação interrompida", DirAccess.rename_absolute(W_BASE + ".json", W_BASE + ".bak") == OK)
	_put(W_BASE + ".tmp", newer_bytes)
	_open_game()
	_check_session_ok("mundo")
	var s = game.session
	check("mundo: o .tmp (a gravação mais nova) assumiu o lugar do principal", _bytes(W_BASE + ".json") == newer_bytes)
	check("mundo: nada guardado de lado (não havia principal)", _aside(W_BASE).is_empty())
	check("mundo: o .tmp e o .bak continuam onde estavam", _bytes(W_BASE + ".tmp") == newer_bytes and _bytes(W_BASE + ".bak") == old_bytes)
	check("mundo: a geração inicial confirma o .tmp (SHA-256)",
			str((_index(0).get("files", {}) as Dictionary).get("world_save.json", "")) == _sha(newer_bytes))
	check("mundo: recuperação registrada na sessão", str(s.recovered.get("world_save.json", "")).ends_with("world_save.tmp")
			and str(s.recovered.get("legacy", "")) == "world_save.tmp", str(s.recovered))
	await frames(10)
	check("mundo: o jogo usa o .tmp (33 estruturas, sem a bancada)", int(ws().call("structure_count")) == 33
			and not bool(ws().call("has_structure", BENCH_ID)), str(ws().call("structure_count")))
	check("mundo: avisos na tela", _feed_has("cópia de segurança") and str(ws().get("recovered_from")) != "")
	_check_saves_after("mundo")
	write_json(EXPECT_0107, {"case": "world", "structures": 33, "absent": BENCH_ID})


func _leg_regions() -> void:
	var cut_good := _bytes(R_CUT + ".json")
	var gone_old := _bytes(R_GONE + ".json")
	var gone_new := _dict_file(R_GONE + ".json")
	var rock: Dictionary = (gone_new.get("nodes", {}) as Dictionary).get(R_GONE_ID, {})
	check("regiões: save da 0.10.2 com a pedra %s intacta" % R_GONE_ID, int(rock.get("hp", 0)) > 0 and not bool(rock.get("exhausted", true)))
	# o .tmp da região sem principal tem a pedra já esgotada (a gravação mais nova)
	rock["hp"] = 0
	rock["exhausted"] = true
	rock["exhausted_at"] = 1797537999
	rock["visual"] = "exhausted"
	var gone_new_bytes := _json_bytes(gone_new)
	var cut := _cut(cut_good)
	var tmp_cut := _cut(cut_good).slice(0, cut.size() - 7)   # outro corte, para os dois terem bytes diferentes
	_put(R_CUT + ".json", cut)
	_put(R_CUT + ".tmp", tmp_cut)   # temporário cortado: é tentado primeiro e não serve
	_put(R_CUT + ".bak", cut_good)
	check("regiões: preparar a região sem principal", DirAccess.rename_absolute(R_GONE + ".json", R_GONE + ".bak") == OK)
	_put(R_GONE + ".tmp", gone_new_bytes)
	_open_game()
	_check_session_ok("regiões")
	var aside := _aside_shas(R_CUT)
	check("regiões: a região cortada e o .tmp cortado foram guardados de lado e o .bak assumiu", aside.size() == 2
			and _same_shas(aside, [cut, tmp_cut]) and _bytes(R_CUT + ".json") == cut_good
			and not FileAccess.file_exists(R_CUT + ".tmp"), str(aside))
	check("regiões: a região sem principal abriu pelo .tmp", _bytes(R_GONE + ".json") == gone_new_bytes and _aside(R_GONE).is_empty()
			and _bytes(R_GONE + ".bak") == gone_old)
	var files: Dictionary = _index(0).get("files", {})
	check("regiões: a geração inicial confirma as duas cópias (SHA-256)", str(files.get(R_CUT_KEY, "")) == _sha(cut_good)
			and str(files.get(R_GONE_KEY, "")) == _sha(gone_new_bytes))
	await frames(10)
	var tree_rec: Dictionary = (ws().call("region_records", R_CUT_KEY) as Dictionary).get(R_CUT_ID, {})
	var rock_rec: Dictionary = (ws().call("region_records", R_GONE_KEY) as Dictionary).get(R_GONE_ID, {})
	check("regiões: a árvore esgotada veio do .bak", bool(tree_rec.get("exhausted", false)) and int(tree_rec.get("hp", -1)) == 0, str(tree_rec))
	check("regiões: a pedra esgotada veio do .tmp", bool(rock_rec.get("exhausted", false)) and int(rock_rec.get("hp", -1)) == 0, str(rock_rec))
	check("regiões: cada região recuperada avisa uma vez", int(ws().get("stats").get("regions_recovered", 0)) == 2
			and _feed_has("cópia de segurança"), str(ws().get("stats").get("regions_recovered", 0)))
	_check_saves_after("regiões")
	check("regiões: depois de gravar, o que foi guardado de lado continua igual", _aside_shas(R_CUT) == aside)
	write_json(EXPECT_0107, {"case": "regions", "aside": aside})


func _leg_reopen() -> void:
	var e := _dict_file(EXPECT_0107)
	check("reabrir: há um caso recuperado no processo anterior", not e.is_empty(), str(e))
	_open_game()
	_check_session_ok("reabrir")
	check("reabrir: abriu pelo índice, sem recuperar nada de novo", game.session.recovered.is_empty(), str(game.session.recovered))
	var aside: Dictionary = e.get("aside", {})
	for f in aside:
		check("reabrir: o arquivo guardado de lado continua lá (%s)" % str(f).get_file(),
				FileAccess.file_exists(str(f)) and FileAccess.get_sha256(str(f)) == str(aside[f]))
	await frames(10)
	match str(e.get("case", "")):
		"player":
			check("reabrir: personagem com a XP da cópia", int(game.progression.xp) == int(e.get("xp", -1)), str(game.progression.xp))
		"world":
			check("reabrir: mundo como o .tmp", int(ws().call("structure_count")) == int(e.get("structures", -1))
					and not bool(ws().call("has_structure", str(e.get("absent", "")))))
		"regions":
			var tree_rec: Dictionary = (ws().call("region_records", R_CUT_KEY) as Dictionary).get(R_CUT_ID, {})
			var rock_rec: Dictionary = (ws().call("region_records", R_GONE_KEY) as Dictionary).get(R_GONE_ID, {})
			check("reabrir: as duas regiões como as cópias", bool(tree_rec.get("exhausted", false)) and bool(rock_rec.get("exhausted", false)))


# ---------------------------------------------------------------- pendência 1 (trava) e pendência 2 (saída na tela)

func _leg_blocked() -> void:
	var expected := ""
	var fix := Callable()
	match phase:
		"leg_bad_copy":
			var good_bytes := _bytes(W_BASE + ".json")
			var other := _dict_file(W_BASE + ".json")
			other["world_id"] = "outro_mundo"
			_put(W_BASE + ".bak", _json_bytes(other))
			_put(W_BASE + ".json", _cut(good_bytes))
			expected = MSG_INVALID
			fix = func() -> void: _put(W_BASE + ".bak", good_bytes)   # a cópia certa volta para a pasta
		"leg_future_copy":
			var future := _dict_file(W_BASE + ".json")
			future["version"] = 99
			_put(W_BASE + ".bak", _json_bytes(future))
			_put(W_BASE + ".json", _cut(_bytes(W_BASE + ".json")))
			expected = MSG_FUTURE_COPY
		"leg_bad_orphan":
			check("%s: preparar o personagem sem principal" % phase, DirAccess.rename_absolute(P_BASE + ".json", P_BASE + ".tmp") == OK)
			_put(P_BASE + ".tmp", _cut(_bytes(P_BASE + ".tmp")))
			expected = MSG_INCOMPLETE
	var before := _tree_hashes()
	write_json(EXPECT_0107, {"case": phase, "hashes": before})
	_open_game()
	await frames(5)
	var s = game.session
	check("%s: trava com a mensagem de sempre" % phase, s != null and s.blocked == expected and paused, s.blocked if s != null else "")
	check("%s: nenhum arquivo mudou" % phase, _tree_hashes() == before)
	check("%s: nenhum índice foi criado" % phase, not FileAccess.file_exists(SANDBOX + "generations/index0"))
	check("%s: o aviso no canto continua" % phase, _feed_has(expected))
	var panel: Control = _check_panel(expected)
	if panel == null:
		return
	match phase:
		"leg_bad_copy":
			fix.call()
			_tap(panel, panel.get("retry_button"))
			await _after_reload()
			_check_session_ok("%s: TENTAR DE NOVO depois de pôr a cópia certa" % phase)
			check("%s: reabriu pela cópia .bak" % phase, str(game.session.recovered.get("world_save.json", "")).ends_with("world_save.bak"),
					str(game.session.recovered))
			check("%s: o principal cortado foi guardado de lado" % phase, _aside(W_BASE).size() == 1)
			check("%s: sem painel na partida reaberta" % phase, main.get_node("HUD").get("save_blocked_panel") == null)
			await frames(10)
			_check_saves_after(phase)
		"leg_future_copy":
			_tap(panel, panel.get("retry_button"))
			await _after_reload()
			check("%s: TENTAR DE NOVO confere de novo e continua travado" % phase, game.session.blocked == expected and paused,
					game.session.blocked)
			var again: Control = main.get_node("HUD").get("save_blocked_panel")
			check("%s: o painel volta" % phase, again != null and again.visible)
			check("%s: nenhum arquivo mudou depois de tentar de novo" % phase, _tree_hashes() == before)
		"leg_bad_orphan":
			var asked := [false]
			panel.connect("quit_requested", func() -> void: asked[0] = true)
			_tap(panel, panel.get("quit_button"))
			check("%s: SAIR DO JOGO pede para fechar o jogo" % phase, asked[0])
			check("%s: nenhum arquivo mudou ao sair" % phase, _tree_hashes() == before)
			# o processo fecha neste quadro; leg_after_quit confere a pasta depois


## Painel PARTIDA PROTEGIDA: na tela, por cima de tudo, com o motivo e os dois botões, recebendo toques pausado.
func _check_panel(expected: String) -> Control:
	var panel: Control = main.get_node("HUD").get("save_blocked_panel")
	check("%s: painel PARTIDA PROTEGIDA na tela com o motivo" % phase, panel != null and panel.visible
			and str(panel.get("reason_label").text) == expected)
	if panel == null:
		return null
	check("%s: o painel fica por cima de tudo" % phase, panel.get_index() == panel.get_parent().get_child_count() - 1)
	check("%s: o painel recebe toques com o jogo pausado" % phase, paused and panel.can_process()
			and panel.process_mode == Node.PROCESS_MODE_ALWAYS)
	var screen: Rect2 = panel.get_viewport_rect()
	var retry: Control = panel.get("retry_button")
	var quit_button: Control = panel.get("quit_button")
	check("%s: botões TENTAR DE NOVO e SAIR DO JOGO inteiros na tela" % phase, retry != null and quit_button != null
			and retry.get_global_rect().has_area() and quit_button.get_global_rect().has_area()
			and screen.encloses(retry.get_global_rect()) and screen.encloses(quit_button.get_global_rect()),
			"%s %s em %s" % [str(retry.get_global_rect()), str(quit_button.get_global_rect()), str(screen)])
	# Sem janela, a tela virtual fica 640 x 640. No jogo (paisagem, aspect "expand") ela tem pelo menos 640 x 360:
	# a moldura centralizada precisa caber nesse tamanho, com os botões dentro dela.
	var design := Vector2(float(ProjectSettings.get_setting("display/window/size/viewport_width")),
			float(ProjectSettings.get_setting("display/window/size/viewport_height")))
	var frame: Control = panel.get("frame")
	check("%s: a moldura cabe na tela do jogo (%dx%d) com os botões dentro" % [phase, int(design.x), int(design.y)], frame != null
			and frame.size.x <= design.x and frame.size.y <= design.y and frame.get_global_rect().encloses(retry.get_global_rect())
			and frame.get_global_rect().encloses(quit_button.get_global_rect()), str(frame.get_global_rect()) if frame != null else "")
	return panel


func _leg_after_quit() -> void:
	var e := _dict_file(EXPECT_0107)
	check("depois de sair: há uma foto da pasta do processo anterior", str(e.get("case", "")) == "leg_bad_orphan", str(e.get("case")))
	var before: Dictionary = e.get("hashes", {})
	check("depois de sair: nenhum arquivo mudou (SAIR DO JOGO não grava nada)", not before.is_empty() and _tree_hashes() == before)


## Trava no meio do jogo, como a fase broken da 0.10.6: a região confirmada perde todas as fontes (principal, .bak e
## réplica). Ler a região trava e pausa. TENTAR DE NOVO reabre: a geração mais nova não confere e a abertura volta para
## a anterior, verificada; a região estragada é guardada de lado.
func _block_midgame() -> void:
	_open_game()
	await frames(10)
	_check_session_ok("no meio do jogo")
	var w := ws()
	world.set_process(false)
	cm().unload_all()
	await frames(3)
	var key := "overworld/r_7_19"
	var id := "overworld:t_239_609"
	(w.call("region_records", key) as Dictionary)[id] = {"resource_id": "oak_tree", "hp": 1, "exhausted": false}
	(w.get("_region_dirty") as Dictionary)[key] = true
	check("no meio do jogo: região confirmada", bool(w.call("save_now")))
	w.call("release_regions_except", {}, 0)
	await frames(2)
	check("no meio do jogo: região fora da RAM", not (w.get("_regions") as Dictionary).has(key))
	var s = game.session
	var file: String = s.path(key)
	check("no meio do jogo: só a pasta de teste", file.begins_with(SANDBOX) and str(s.meta).begins_with(SANDBOX))
	if failures:
		return
	for f in [file, file.get_basename() + ".bak", str(s.meta) + str(s.current.files[key]) + ".data"]:
		write_json(f, {})   # nenhuma fonte boa da região
	var before := _tree_hashes()
	var pos := Vector2(239 * 32 + 16, 609 * 32 + 28)
	cm().call("load_area_now", Rect2(pos, Vector2(1, 1)), pos)
	await frames(3)
	check("no meio do jogo: trava e pausa", paused and str(s.blocked) != "", str(s.blocked))
	check("no meio do jogo: nenhum arquivo mudou", _tree_hashes() == before)
	var panel: Control = _check_panel(str(s.blocked))
	if panel == null:
		return
	_tap(panel, panel.get("retry_button"))
	await _after_reload()
	_check_session_ok("no meio do jogo: TENTAR DE NOVO")
	check("no meio do jogo: abriu pela última geração verificada", game.session.recovered.has("index"), str(game.session.recovered))
	check("no meio do jogo: a região estragada foi guardada de lado", _aside(file.get_basename()).size() == 1, str(_aside(file.get_basename())))
	check("no meio do jogo: aviso na tela", _feed_has("última cópia íntegra"))
	await frames(10)
	_check_saves_after("no meio do jogo")


# ---------------------------------------------------------------- pendência 3: porta no intervalo de gravação

func _door_sid(b: Node) -> String:
	var pieces: Dictionary = b.get("pieces")
	for sid in pieces:
		var n: Node = pieces[sid]
		if str(n.get("data").get("piece_id")) == "wood_door_plank":
			return str(sid)
	return ""


func _door_state_on_disk(sid: String) -> String:
	var rec: Dictionary = (_dict_file(W_BASE + ".json").get("structures", {}) as Dictionary).get(sid, {})
	return str(rec.get("door_state", "closed"))


func _door_interval() -> void:
	_open_game()
	await frames(10)
	_check_session_ok("porta")
	var b: Node = world.call("get_building")
	var sid := _door_sid(b)
	var door: Node = (b.get("pieces") as Dictionary).get(sid, null)
	check("porta: a casa da 0.10.2 tem uma porta pronta", door != null and int(door.get("state")) == 2, sid)
	if door == null:
		return
	save_all()
	await frames(2)
	var s = game.session
	var seq0: int = int(s.current.seq)
	var commits0: int = int(ws().get("stats").get("commits", 0))
	var file0 := _bytes(W_BASE + ".json")
	var was_open: bool = bool(door.get("is_open"))
	var t0 := Time.get_ticks_usec()
	var r: Dictionary = b.call("toggle_open", sid)
	var tap_us := Time.get_ticks_usec() - t0
	check("porta: o toque abre/fecha", bool(r.get("ok", false)) and bool(door.get("is_open")) != was_open, str(r))
	check("porta: o toque não grava o mundo na hora (fica pendente)", int(s.current.seq) == seq0
			and int(ws().get("stats").get("commits", 0)) == commits0 and bool(ws().call("is_dirty")) and _bytes(W_BASE + ".json") == file0,
			"toque em %d us (Linux, sem janela)" % tap_us)
	var saved: bool = await wait_until(func(): return not bool(ws().call("is_dirty")), 3.0)
	var first_state := "closed" if was_open else "open"
	check("porta: o intervalo de gravação grava a porta numa geração nova", saved and int(s.current.seq) == seq0 + 1
			and _door_state_on_disk(sid) == first_state, "%s no arquivo" % _door_state_on_disk(sid))
	# toque e, ANTES do intervalo, o jogo fecha: a gravação de saída leva a porta junto
	var seq1: int = int(s.current.seq)
	var r2: Dictionary = b.call("toggle_open", sid)
	check("porta: segundo toque responde e fica pendente", bool(r2.get("ok", false)) and bool(ws().call("is_dirty")) and int(s.current.seq) == seq1)
	root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	var final_state := "open" if bool(door.get("is_open")) else "closed"
	check("porta: fechar o jogo antes do intervalo grava a porta", not bool(ws().call("is_dirty")) and int(s.current.seq) > seq1
			and _door_state_on_disk(sid) == final_state, "%s no arquivo" % _door_state_on_disk(sid))
	write_json(EXPECT_0107, {"case": "door", "door": sid, "state": final_state})


func _door_reopen() -> void:
	var e := _dict_file(EXPECT_0107)
	check("porta (reabrir): há uma porta do processo anterior", str(e.get("case", "")) == "door", str(e))
	_open_game()
	await frames(10)
	_check_session_ok("porta (reabrir)")
	var b: Node = world.call("get_building")
	var n: Node = (b.get("pieces") as Dictionary).get(str(e.get("door", "")), null)
	var state := "" if n == null else ("open" if bool(n.get("is_open")) else "closed")
	check("porta (reabrir): a porta voltou como ficou", n != null and state == str(e.get("state", "?")), "%s x %s" % [state, str(e.get("state"))])
