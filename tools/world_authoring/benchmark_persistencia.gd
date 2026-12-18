extends "res://tests/world_tests.gd"
## 0.10.4: medição do custo das CONSTRUÇÕES DO JOGADOR espalhadas pelo mapa (persistência e memória).
## Usa as mesmas utilidades e a mesma pasta de teste (user://test_sandbox/) dos testes; o save de verdade nunca é tocado.
##
##   godot --headless --path . --script res://tests/world_tests.gd -- --test-saves --phase=clean
##   godot --headless --path . --script res://tools/world_authoring/benchmark_persistencia.gd -- --test-saves --phase=bp_setup --houses=50
##   godot --headless --path . --script res://tools/world_authoring/benchmark_persistencia.gd -- --test-saves --phase=bp_measure [--out=arquivo.json]
##
## bp_setup   abre o jogo novo e grava N casas de 3 x 3 (9 pisos, 9 telhados, 12 paredes = 30 peças cada) em lugares
##            livres LONGE do ponto inicial (mais de 60 tiles), espalhados pelo mapa; grava e sai.
## bp_measure abre o jogo de novo (processo novo) e mede: tempo de abertura, peças, nós, memória, tamanho do arquivo
##            principal (ao abrir e depois de gravar), tempo de gravação do arquivo principal (o que acontece a cada
##            martelada ou peça colocada: uma peça muda e o mundo é gravado), a gravação "fria" (tudo convertido de
##            novo, como a 1ª depois de abrir), a gravação do save do personagem, tempo de ligar/desligar os nós
##            globais, custo de "nada nasce embaixo de construção" por chunk e de tocar numa peça. Os números são
##            DESTA máquina (não de um celular). Memória em MB decimal (1 MB = 1.000.000 bytes).

const ObjectScatter = preload("res://scripts/world/object_scatter.gd")
const SavePaths = preload("res://scripts/systems/save_paths.gd")
const SPOTS_PATH := "user://test_sandbox/bench_bp_spots.json"

var houses: int = 0
var out_path: String = ""


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--houses="):
			houses = int(a.substr(9))
		elif a.begins_with("--out="):
			out_path = a.substr(6)
	match phase:
		"bp_setup":
			await _setup()
		"bp_measure":
			await _measure()
		_:
			await super._run()


func _setup() -> void:
	await start_game()
	await go_to(spawn_feet())
	var st: Vector2i = src().call("spawn_tile_world")
	var b: Rect2i = src().get("bounds_tiles")
	var cands: Array = []
	for y in range(b.position.y + 8, b.end.y - 8, 14):
		for x in range(b.position.x + 8, b.end.x - 8, 14):
			if absi(x - st.x) + absi(y - st.y) > 60:
				cands.append(Vector2i(x, y))
	var rng := RandomNumberGenerator.new()
	rng.seed = 104
	for i in range(cands.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var t: Variant = cands[i]
		cands[i] = cands[j]
		cands[j] = t
	var spots: Array = []
	var recs: Dictionary = {}
	for o in cands:
		if spots.size() >= houses:
			break
		var ok := true
		for jj in range(-1, 4):
			for ii in range(-1, 4):
				if ok and not bool(world.call("is_build_area_cell", Vector2i(o) + Vector2i(ii, jj))):
					ok = false
		if not ok:
			continue
		spots.append([o.x, o.y])
		recs.merge(_house_records(o, "h%d" % spots.size()))
	for sid in recs:
		ws().call("add_structure", sid, recs[sid])
	write_json(SPOTS_PATH, {"spots": spots})
	check("bench: %d casas (%d peças) gravadas longe do início" % [spots.size(), recs.size()], spots.size() == houses and bool(ws().call("save_now")))
	await finish()


func _rss_kib() -> int:
	var out: Array = []
	OS.execute("cat", ["/proc/%d/status" % OS.get_process_id()], out)
	for line in str(out[0] if out.size() > 0 else "").split("\n"):
		if line.begins_with("VmRSS:"):
			return int(line.split(":")[1].strip_edges().split(" ")[0])
	return -1


func _measure() -> void:
	var rss0: int = _rss_kib()
	var t0: int = Time.get_ticks_usec()
	await start_game()
	await go_to(spawn_feet())
	var open_ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
	await frames(30)
	var bsys: Node = world.call("get_building")
	var pieces: int = (bsys.get("pieces") as Dictionary).size()
	var res: Dictionary = {"pieces": pieces, "open_ms": open_ms}
	res["nodes"] = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	res["objects"] = int(Performance.get_monitor(Performance.OBJECT_COUNT))
	res["rss_mb"] = float(_rss_kib()) * 1024.0 / 1000000.0
	res["rss_before_mb"] = float(rss0) * 1024.0 / 1000000.0
	res["static_mb"] = float(OS.get_static_memory_usage()) / 1000000.0
	res["chunks_loaded"] = (cm().call("loaded_chunks") as Array).size()
	res["globals"] = int(cm().call("global_count"))
	res["active_globals"] = int(cm().call("active_global_count"))
	var master: String = SavePaths.resolve("user://world_save.json")
	res["master_bytes_open"] = FileAccess.get_file_as_bytes(master).size()
	# gravação do arquivo principal (o mesmo trabalho de colocar/martelar/demolir uma peça): a cada vez UMA peça
	# muda (add_structure com o registro dela, como a martelada faz) e o mundo é gravado
	var ts: Array = []
	var recs: Dictionary = ws().call("get_structures")
	var sids: Array = recs.keys()
	for i in 10:
		if sids.is_empty():
			ws().set("_master_dirty", true)
		else:
			var sid: String = str(sids[(i * 37) % sids.size()])
			ws().call("add_structure", sid, recs[sid])
		var s0: int = Time.get_ticks_usec()
		ws().call("save_now")
		ts.append(float(Time.get_ticks_usec() - s0) / 1000.0)
	res["master_save_ms"] = _avg(ts)
	res["master_save_max_ms"] = _max(ts)
	res["master_save_first_ms"] = float(ts[0])
	res["master_save_rest_ms"] = _avg(ts.slice(1))   # 2ª a 10ª gravação
	# memória do texto guardado das estruturas (0.10.4): memória estática com o texto guardado e depois de soltá-lo
	res["static_after_saves_mb"] = float(OS.get_static_memory_usage()) / 1000000.0
	# gravação "fria": sem nenhum texto guardado (0.10.4), o custo de converter tudo (a 1ª gravação depois de abrir)
	ws().set("_structure_json", {})
	res["static_cache_freed_mb"] = float(OS.get_static_memory_usage()) / 1000000.0
	res["structure_text_mb"] = float(res["static_after_saves_mb"]) - float(res["static_cache_freed_mb"])
	ws().set("_master_dirty", true)
	var c0s: int = Time.get_ticks_usec()
	ws().call("save_now")
	res["master_save_cold_ms"] = float(Time.get_ticks_usec() - c0s) / 1000.0
	res["master_bytes"] = FileAccess.get_file_as_bytes(master).size()
	res["player_save_ms"] = _time_player_save()
	# espaço em disco de TODOS os arquivos do save (principal, regiões, personagem e as cópias .bak que existirem)
	var sizes: Dictionary = {"json": 0, "bak": 0}
	_sum_sizes(SavePaths.resolve("user://"), sizes)
	res["save_json_bytes"] = int(sizes["json"])
	res["save_bak_bytes"] = int(sizes["bak"])
	# ligar/desligar os nós globais (roda a cada chunk montado ou descarregado)
	ts.clear()
	for i in 30:
		var g0: int = Time.get_ticks_usec()
		cm().call("refresh_globals")
		ts.append(float(Time.get_ticks_usec() - g0) / 1000.0)
	res["refresh_globals_ms"] = _avg(ts)
	# "nada nasce embaixo de construção": custo por chunk planejado (perto do início)
	ts.clear()
	var c0: Vector2i = cm().call("chunk_of_pos", spawn_feet())
	var tables: Dictionary = ObjectScatter.make_tables(src())
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var c := c0 + Vector2i(dx, dy)
			var n: int = int(cm().get("chunk_tiles"))
			var origin: Vector2i = c * n
			var block: PackedByteArray = src().call("terrain_block", origin - Vector2i(1, 1), Vector2i(n + 2, n + 2))
			var plan: Dictionary = ObjectScatter.plan(src(), origin, n, block, tables)
			var objs: Array = (plan["objects"] as Array).duplicate()
			var d0: int = Time.get_ticks_usec()
			cm().call("_drop_under_buildings", c, objs)
			ts.append(float(Time.get_ticks_usec() - d0) / 1000.0)
	res["drop_under_buildings_ms"] = _avg(ts)
	# tocar numa peça (piece_at), 200 toques perto do jogador
	ts.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 200:
		var p: Vector2 = spawn_feet() + Vector2(rng.randf_range(-200, 200), rng.randf_range(-120, 120))
		var q0: int = Time.get_ticks_usec()
		bsys.call("piece_at", p)
		ts.append(float(Time.get_ticks_usec() - q0) / 1000.0)
	res["piece_at_ms"] = _avg(ts)
	print("[BenchBP] " + JSON.stringify(res))
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(res, "\t"))
	await finish()


## Soma os tamanhos dos arquivos .json e .bak do save (sem as expectativas dos testes e sem cópias de arquivos
## inválidos ou de versões antigas).
func _sum_sizes(dir: String, sizes: Dictionary) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.begins_with("expect") or f.begins_with("bench_") or f.contains("_invalido_") or f.contains("backup"):
			continue
		var kind: String = "json" if f.ends_with(".json") else ("bak" if f.ends_with(".bak") else "")
		if kind != "":
			sizes[kind] = int(sizes[kind]) + FileAccess.get_file_as_bytes(dir + f).size()
	for d in DirAccess.get_directories_at(dir):
		_sum_sizes(dir + d + "/", sizes)


## Gravação do save do personagem (feita junto com colocar/demolir uma peça).
func _time_player_save() -> float:
	var ts: Array = []
	for i in 10:
		var p0: int = Time.get_ticks_usec()
		Engine.get_main_loop().root.get_node("Game").call("save_now")
		ts.append(float(Time.get_ticks_usec() - p0) / 1000.0)
	return _avg(ts)


func _avg(a: Array) -> float:
	var s := 0.0
	for v in a:
		s += float(v)
	return s / maxf(1.0, float(a.size()))


func _max(a: Array) -> float:
	var m := 0.0
	for v in a:
		m = maxf(m, float(v))
	return m
