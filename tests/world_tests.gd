extends SceneTree
## Testes automáticos do mundo 0.8.0. Rodam DENTRO do motor (Godot 4.3, sem janela) e usam a pasta de saves de
## teste (user://test_sandbox/): o save de verdade nunca é tocado.
##
## Uso (normalmente pelo tests/run_world_tests.sh, que roda as fases em ordem, cada uma num processo novo):
##   godot --headless --path . --script res://tests/world_tests.gd -- --test-saves --phase=<fase>
## Fases:
##   clean     apaga user://test_sandbox/ (com --fixture=071 copia o save REAL da 0.7.1 de tests/fixtures/save_071)
##   fresh     jogo novo: chunks, árvores/rochas (dano parcial e total), recompensa única, água, construção,
##             cavernas (entrar, minerar, sair, voltar), grava e termina DENTRO de uma caverna
##   restart   reabre o jogo e confere tudo o que a fase fresh deixou (persistência depois de fechar o jogo)
##   migrate   abre um save da 0.7.1 (fase clean com --fixture=071) e confere a migração
##   migrate2  reabre de novo: nada duplicado, nada perdido, cópia de segurança intacta
##   rooms_setup / rooms_check  duas casas prontas (piso, paredes, telhado) MUITO longe uma da outra no mundo novo;
##             ao reabrir, o telhado da casa onde o jogador entra fica transparente e o da outra não
## Cada verificação imprime "[TESTE] OK ..." ou "[TESTE] FALHOU ..."; o código de saída é o número de falhas.

const HarvestRules = preload("res://scripts/harvesting/harvest_rules.gd")
const WorldLink = preload("res://scripts/world/world_link.gd")
const EXPECT_PATH := "user://test_sandbox/expect_080.json"
const TILE := 32

var game: Node
var main: Node
var world: Node
var player: Node2D
var phase: String = ""
var fixture: String = ""
var failures: int = 0
var passes: int = 0
var _done: bool = false


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--phase="):
			phase = a.substr(8)
		elif a.begins_with("--fixture="):
			fixture = a.substr(10)
	if not OS.get_cmdline_user_args().has("--test-saves"):
		push_error("Os testes precisam de -- --test-saves (para não tocar no save de verdade).")
		quit(99)
		return
	game = root.get_node("Game")
	_run.call_deferred()


func _process(_delta: float) -> bool:
	return _done


# ---------------------------------------------------------------- utilidades

func check(name: String, cond: bool, detail: String = "") -> bool:
	if cond:
		passes += 1
		print("[TESTE] OK      %s %s" % [name, detail])
	else:
		failures += 1
		print("[TESTE] FALHOU  %s %s" % [name, detail])
	return cond


func frames(n: int) -> void:
	for i in n:
		await process_frame


func seconds(t: float) -> void:
	await create_timer(t).timeout


func wait_until(cond: Callable, timeout_s: float) -> bool:
	var start: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < int(timeout_s * 1000.0):
		if bool(cond.call()):
			return true
		await process_frame
	return bool(cond.call())


func start_game() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	world = main.get_node("World")
	player = world.call("get_player")
	await frames(10)


func finish() -> void:
	print("[TESTE] FASE %s: %d ok, %d falhas" % [phase, passes, failures])
	_done = true
	quit(failures)


func cm() -> Node:
	return world.call("get_chunk_manager")


func ws() -> Node:
	return world.call("get_world_state")


## Move o jogador e espera os chunks em volta ficarem prontos.
func go_to(pos: Vector2) -> bool:
	player.global_position = pos
	player.velocity = Vector2.ZERO
	return await wait_until(func(): return bool(cm().call("is_pos_loaded", pos)) and int(cm().call("pending_count")) == 0, 15.0)


func node_by_id(id: String) -> Node:
	for n in get_nodes_in_group("resource_nodes"):
		if str(n.get("node_id")) == id and not n.is_queued_for_deletion():
			return n
	return null


func link_by_marker(marker_id: String) -> Node:
	for n in get_nodes_in_group("world_links"):
		if n.get("marker") != null and str(n.get("marker").marker_id) == marker_id and not n.is_queued_for_deletion():
			return n
	return null


func nearest_generated(pos: Vector2, category: int, max_hp: int = -1) -> Node:
	var best: Node = null
	var best_d: float = INF
	for n in get_nodes_in_group("resource_nodes"):
		if not n.has_meta("chunk_object") or n.is_queued_for_deletion() or bool(n.call("is_exhausted")):
			continue
		var d: Resource = n.get("data")
		if int(d.get("category")) != category or (max_hp > 0 and int(d.get("max_hp")) != max_hp):
			continue
		var dist: float = n.global_position.distance_to(pos)
		if dist < best_d:
			best_d = dist
			best = n
	return best


func inv_index(item_id: String) -> int:
	for i in game.inventory.get_slot_count():
		var s: Variant = game.inventory.get_slot(i)
		if s != null and str(s["id"]) == item_id:
			return i
	return -1


func equip_tool(item_id: String) -> void:
	if str(game.equipment.get_equipped_id("tool")) == item_id:
		return
	var idx: int = inv_index(item_id)
	if idx >= 0:
		game.equip_item(idx)


## Um golpe pelo coletor de verdade (mesmas regras do botão COLETAR). Retorna o resultado da verificação.
func harvest_hit(node: Node) -> int:
	player.global_position = node.global_position + Vector2(0, 18)
	await frames(2)
	var h: Node = player.get("harvester")
	h.call("set_interaction_target", node)
	var r: int = int(h.call("try_harvest"))
	await seconds(0.85)
	return r


func harvest_until_exhausted(node: Node, max_hits: int) -> int:
	var hits: int = 0
	while hits < max_hits and is_instance_valid(node) and not bool(node.call("is_exhausted")):
		var r: int = await harvest_hit(node)
		if r != HarvestRules.Check.OK:
			print("    golpe recusado: ", r)
			return hits
		hits += 1
	return hits


func travel(link_id: String, target_map: String) -> bool:
	var link: Node = link_by_marker(link_id)
	if link == null:
		print("    passagem não encontrada: ", link_id)
		return false
	player.global_position = link.global_position + Vector2(0, 20)
	await frames(2)
	var reason: String = str(world.call("travel_through", link))
	if reason != "":
		print("    viagem recusada: ", reason)
		return false
	return await wait_until(func(): return world.call("current_map_id") == target_map and not bool(world.call("is_traveling")), 10.0)


func marker_pos(map_id: String, marker_id: String) -> Vector2:
	var src: RefCounted = world.call("get_map_source", map_id)
	var m: Resource = src.call("find_marker", marker_id)
	var t: Vector2i = src.call("marker_world_tile", m)
	return Vector2(t.x * TILE + 16, t.y * TILE + 28)


func read_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var v: Variant = JSON.parse_string(f.get_as_text())
	return v if v is Dictionary else {}


func write_json(path: String, data: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(data, "\t"))
	f.close()


func save_all() -> void:
	world.call("_save_player_location", true)
	game.save_now()
	ws().call("save_now")


# ---------------------------------------------------------------- fases

func _run() -> void:
	match phase:
		"clean":
			_clean()
			_done = true
			quit(0)
		"fresh":
			await _phase_fresh()
		"restart":
			await _phase_restart()
		"migrate":
			await _phase_migrate(false)
		"migrate2":
			await _phase_migrate(true)
		"rooms_setup":
			await _phase_rooms(false)
		"rooms_check":
			await _phase_rooms(true)
		_:
			push_error("Fase desconhecida: '%s'" % phase)
			_done = true
			quit(98)


func _clean() -> void:
	var root_dir := "user://test_sandbox/"
	_remove_tree(root_dir)
	DirAccess.make_dir_recursive_absolute(root_dir)
	if fixture != "":
		var src := "res://tests/fixtures/save_%s/" % fixture
		for f in ["save_game.json", "world_save.json"]:
			var data := FileAccess.get_file_as_string(src + f)
			var out := FileAccess.open(root_dir + f, FileAccess.WRITE)
			out.store_string(data)
			out.close()
		print("[TESTE] save da %s copiado para a pasta de teste" % fixture)
	print("[TESTE] pasta de teste limpa: ", ProjectSettings.globalize_path(root_dir))


func _remove_tree(path: String) -> void:
	if not path.begins_with("user://test_sandbox"):
		return   # segurança: nunca apaga fora da pasta de teste
	var dir := DirAccess.open(path)
	if dir == null:
		return
	for f in dir.get_files():
		dir.remove(f)
	for d in dir.get_directories():
		_remove_tree(path.path_join(d) + "/")
		dir.remove(d)


func _phase_fresh() -> void:
	await start_game()
	var expect: Dictionary = {}
	# ---- carregamento inicial
	check("mundo: mapa inicial é a superfície", world.call("current_map_id") == "overworld")
	check("mundo: jogador novo começa no ponto antigo (400, 600)", player.global_position.distance_to(Vector2(400, 600)) < 1.0, str(player.global_position))
	check("mundo: chunks carregados em volta do jogador", int(cm().stats["loaded"]) >= 4, str(cm().stats["loaded"]))
	var legacy_trees: int = 0
	for n in get_nodes_in_group("resource_nodes"):
		if str(n.get("node_id")).begins_with("oak_map_"):
			legacy_trees += 1
	check("mapa antigo: 85 árvores convertidas presentes", legacy_trees == 85, str(legacy_trees))
	for id in ["oak_01", "oak_02", "oak_03", "oak_04", "stone_01", "stone_02", "stone_03"]:
		if node_by_id(id) == null:
			check("mapa antigo: recurso %s presente" % id, false)
	check("mapa antigo: tiles do chão intactos", (world.get("ground") as TileMapLayer).get_used_cells().size() == 1120)
	# ---- determinismo: o mesmo chunk gera os mesmos objetos depois de descarregar
	var probe := Vector2(-600, 600)
	await go_to(probe)
	var probe_chunk: Vector2i = cm().call("chunk_of_pos", probe)
	var ids_before: Array = _ids_in_chunk(probe_chunk)
	await go_to(Vector2(3400, 900))
	check("chunks: chunk distante foi descarregado", not bool(cm().call("is_loaded", probe_chunk)))
	check("chunks: limite de chunks carregados respeitado", int(cm().stats["loaded"]) <= int(world.config.max_loaded_chunks))
	await go_to(probe)
	var ids_after: Array = _ids_in_chunk(probe_chunk)
	check("chunks: mesmos objetos e IDs ao recarregar", ids_before == ids_after and not ids_before.is_empty(), "%d objetos" % ids_before.size())
	# ---- árvore: dano parcial sobrevive ao descarregar
	await go_to(Vector2(-300, 600))
	equip_tool("basic_axe")
	var tree: Node = nearest_generated(player.global_position, 0, 3)
	check("árvores: árvore gerada encontrada", tree != null)
	if tree == null:
		await finish()
		return
	var tree_id: String = str(tree.get("node_id"))
	var tree_pos: Vector2 = tree.global_position
	var r1: int = await harvest_hit(tree)
	check("árvores: golpe com machado aceito", r1 == HarvestRules.Check.OK, "resultado %d" % r1)
	check("árvores: vida 3 -> 2", int(tree.get("hp")) == 2, str(tree.get("hp")))
	await go_to(Vector2(3400, 900))
	check("árvores: nó saiu da memória ao descarregar", node_by_id(tree_id) == null)
	var key: String = str(ws().call("storage_key_for", "overworld", tree_pos))
	var rec: Dictionary = ws().call("get_region_record", key, tree_id)
	check("árvores: registro guardado na região %s" % key, int(rec.get("hp", -1)) == 2, str(rec))
	await go_to(tree_pos + Vector2(0, 18))
	tree = node_by_id(tree_id)
	check("árvores: dano parcial restaurado ao recarregar", tree != null and int(tree.get("hp")) == 2)
	# ---- corte completo, recompensa uma vez só
	var wood_before: int = game.inventory.get_count("wood")
	var loot: Resource = tree.call("get_reward_table")
	var expected_wood: int = int(loot.entries[0].min_amount)
	await harvest_until_exhausted(tree, 4)
	check("árvores: árvore esgotada (toco)", bool(tree.call("is_exhausted")))
	check("árvores: madeira entregue uma vez (+%d)" % expected_wood, game.inventory.get_count("wood") == wood_before + expected_wood,
			"%d -> %d" % [wood_before, game.inventory.get_count("wood")])
	var again: int = await harvest_hit(tree)
	check("árvores: toco não pode ser coletado de novo", again == HarvestRules.Check.EXHAUSTED and game.inventory.get_count("wood") == wood_before + expected_wood)
	await go_to(Vector2(3400, 900))
	await go_to(tree_pos + Vector2(0, 18))
	tree = node_by_id(tree_id)
	check("árvores: continua toco depois de descarregar/recarregar", tree != null and bool(tree.call("is_exhausted")))
	check("árvores: sem recompensa extra ao recarregar", game.inventory.get_count("wood") == wood_before + expected_wood)
	expect["cut_tree"] = {"id": tree_id, "key": key, "x": tree_pos.x, "y": tree_pos.y}
	# segunda árvore só com 1 golpe (para conferir depois de fechar o jogo)
	var tree2: Node = nearest_generated(Vector2(-300, 900), 0, 3)
	await harvest_hit(tree2)
	expect["damaged_tree"] = {"id": str(tree2.get("node_id")), "hp": int(tree2.get("hp")), "x": tree2.global_position.x, "y": tree2.global_position.y,
			"key": str(ws().call("storage_key_for", "overworld", tree2.global_position))}
	check("árvores: segunda árvore com dano parcial", int(tree2.get("hp")) == 2)
	# ---- rocha com picareta
	equip_tool("basic_pickaxe")
	var rock: Node = nearest_generated(Vector2(-300, 600), 1)
	check("rochas: rocha gerada encontrada", rock != null)
	if rock != null:
		var rock_id: String = str(rock.get("node_id"))
		var stone_before: int = game.inventory.get_count("stone")
		var stone_gain: int = int((rock.call("get_reward_table") as Resource).entries[0].min_amount)
		await harvest_until_exhausted(rock, 6)
		check("rochas: rocha minerada até esgotar", bool(rock.call("is_exhausted")))
		check("rochas: pedra entregue uma vez (+%d)" % stone_gain, game.inventory.get_count("stone") == stone_before + stone_gain)
		expect["rock"] = {"id": rock_id, "x": rock.global_position.x, "y": rock.global_position.y,
				"key": str(ws().call("storage_key_for", "overworld", rock.global_position))}
		equip_tool("basic_axe")
		var wrong: int = await harvest_hit(nearest_generated(Vector2(-300, 600), 1))
		check("rochas: machado não serve para rocha", wrong == HarvestRules.Check.WRONG_TOOL, str(wrong))
	# ---- água: funda bloqueia, rasa não
	await _water_tests()
	# ---- construção fora do mapa antigo
	await _building_tests(expect)
	# ---- cavernas
	await _cave_tests(expect)
	# ---- sistemas antigos continuam funcionando
	await _regression_smoke()
	# ---- grava e termina DENTRO da caverna média
	await go_to(marker_pos("overworld", "cave_medium_entrance") + Vector2(0, 30))
	check("cavernas: entrar na caverna média", await travel("cave_medium_entrance", "cave_medium"))
	player.global_position += Vector2(0, -32)
	await frames(5)
	save_all()
	expect["player"] = {"map": "cave_medium", "x": player.global_position.x, "y": player.global_position.y}
	expect["inventory"] = {"wood": game.inventory.get_count("wood"), "stone": game.inventory.get_count("stone"),
			"workbench": game.inventory.get_count("workbench")}
	write_json(EXPECT_PATH, expect)
	var master: Dictionary = read_json("user://test_sandbox/world_save.json")
	check("save: arquivo do mundo na versão 3", int(master.get("version", 0)) == 3, str(master.get("version")))
	check("save: posição e mapa do jogador gravados", str(master.get("player", {}).get("map_id", "")) == "cave_medium")
	check("save: regiões gravadas em arquivos separados", DirAccess.dir_exists_absolute("user://test_sandbox/world/demo_world/overworld"))
	await finish()


func _ids_in_chunk(chunk: Vector2i) -> Array:
	var out: Array = []
	for n in get_nodes_in_group("resource_nodes"):
		if n.has_meta("chunk_object") and not n.is_queued_for_deletion() and cm().call("chunk_of_pos", n.global_position) == chunk:
			out.append(str(n.get("node_id")))
	out.sort()
	return out


func _water_tests() -> void:
	var src: RefCounted = world.call("get_map_source", "overworld")
	var lake_tile: Vector2i = src.call("marker_world_tile", src.call("find_marker", "lago_oeste"))
	# acha a margem: anda para o leste até sair da água
	var shore: Vector2i = lake_tile
	while src.call("terrain_water_depth", src.call("terrain_at", shore)) > 0:
		shore.x += 1
	var deep: Vector2i = shore
	while src.call("terrain_water_depth", src.call("terrain_at", deep)) < 2:
		deep.x -= 1
	var shallow: Vector2i = shore - Vector2i(1, 0)
	await go_to(Vector2(shore.x * TILE + 16, shore.y * TILE + 16))
	var space: PhysicsDirectSpaceState2D = player.get_world_2d().direct_space_state
	var q := PhysicsPointQueryParameters2D.new()
	q.position = Vector2(deep.x * TILE + 16, deep.y * TILE + 16)
	var hits: Array = space.intersect_point(q)
	var water_body: bool = false
	for h in hits:
		if (h["collider"] as Node).is_in_group("terrain_collision"):
			water_body = true
	check("água: água funda tem colisão", water_body, "tile %s" % deep)
	if src.call("terrain_water_depth", src.call("terrain_at", shallow)) == 1:
		q.position = Vector2(shallow.x * TILE + 16, shallow.y * TILE + 16)
		var blocked_shallow: bool = false
		for h in space.intersect_point(q):
			if (h["collider"] as Node).is_in_group("terrain_collision"):
				blocked_shallow = true
		check("água: água rasa é atravessável", not blocked_shallow)
	# empurra o jogador para dentro do lago por 1,5 s
	player.global_position = Vector2(shore.x * TILE + 24, shore.y * TILE + 20)
	await frames(3)
	var start_x: float = player.global_position.x
	player.call("set_touch_vector", Vector2(-1, 0))
	var entered_deep: bool = false
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 1500:
		await process_frame
		var pt := Vector2i(floori(player.global_position.x / TILE), floori((player.global_position.y - 2) / TILE))
		if src.call("terrain_water_depth", src.call("terrain_at", pt)) == 2:
			entered_deep = true
	player.call("set_touch_vector", Vector2.ZERO)
	check("água: o jogador andou até a beira (o teste de movimento é real)", start_x - player.global_position.x > 16.0, "%.0f px" % (start_x - player.global_position.x))
	check("água: o jogador não entra na água funda", not entered_deep, "parou em %s" % player.global_position)


func _building_tests(expect: Dictionary) -> void:
	var src: RefCounted = world.call("get_map_source", "overworld")
	check("construção: grama fora do mapa antigo é área de construção", bool(world.call("is_build_area_cell", Vector2i(-10, 18))) or bool(world.call("is_build_area_cell", Vector2i(-12, 20))))
	var lake_tile: Vector2i = src.call("marker_world_tile", src.call("find_marker", "lago_oeste"))
	check("construção: água não é área de construção", not bool(world.call("is_build_area_cell", lake_tile)))
	# bancada de trabalho num lugar livre fora do mapa antigo
	game.inventory.add_item("workbench", 1)
	var base := Vector2(-420, 760)
	await go_to(base)
	var placed: Dictionary = {}
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			player.global_position = base + Vector2(dx * 64, dy * 64)
			await frames(1)
			var target: Vector2 = player.global_position + Vector2(64, 0)
			var res: Dictionary = world.call("place_structure", "workbench", target)
			if bool(res["ok"]):
				placed = {"pos": target}
				break
		if not placed.is_empty():
			break
	check("construção: bancada colocada fora do mapa antigo", not placed.is_empty())
	var wb_id: String = ""
	for s in get_nodes_in_group("structures"):
		if str(s.get("item_id")) == "workbench":
			wb_id = str(s.get("structure_id"))
	expect["workbench"] = wb_id
	check("construção: bancada registrada no mundo", wb_id != "" and bool(ws().call("has_structure", wb_id)))
	# piso de pedra (fica em construção, como na 0.7.1)
	var b: Node = world.call("get_building")
	var data: Resource = game.building_pieces.get_piece("stone_floor_bricks")
	for k in data.material_costs.keys():
		game.inventory.add_item(str(k), int(data.material_costs[k]))
	var pc := Vector2i(floori(player.global_position.x / TILE), floori(player.global_position.y / TILE))
	var sid: String = ""
	for d in [Vector2i(0, 2), Vector2i(2, 2), Vector2i(-2, 2), Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, -3)]:
		var r: Dictionary = b.call("place_piece", "stone_floor_bricks", pc + d, 0, false)
		if bool(r["ok"]):
			sid = str(r["sid"])
			break
	check("construção: piso colocado no mundo novo", sid != "")
	expect["floor_sid"] = sid
	# detecção de cômodos com construções longe uma da outra (antes desligava os telhados)
	var rd: RefCounted = b.get("rooms")
	check("construção: detector de cômodos roda sem erro", rd != null)


func _cave_tests(expect: Dictionary) -> void:
	var entrance: Vector2 = marker_pos("overworld", "cave_small_entrance")
	await go_to(entrance + Vector2(0, 30))
	check("cavernas: entrada da gruta aparece no mapa", link_by_marker("cave_small_entrance") != null)
	var before: Vector2 = player.global_position
	check("cavernas: entrar na gruta", await travel("cave_small_entrance", "cave_small"))
	var cave_src: RefCounted = world.call("get_map_source", "cave_small")
	var tile := Vector2i(floori(player.global_position.x / TILE), floori(player.global_position.y / TILE))
	check("cavernas: jogador dentro da caverna, em chão livre", bool(cave_src.call("contains_tile", tile)) and not bool(cave_src.call("is_tile_blocked", tile)), str(tile))
	var legacy_tree: Node = node_by_id("oak_01")
	check("cavernas: mapa da superfície desligado", legacy_tree != null and legacy_tree.process_mode == Node.PROCESS_MODE_DISABLED)
	var slimes_active: int = 0
	for e in get_nodes_in_group("enemies"):
		if e.process_mode != Node.PROCESS_MODE_DISABLED:
			slimes_active += 1
	check("cavernas: sem inimigos ativos", slimes_active == 0)
	check("cavernas: não é possível construir na caverna", not bool(world.call("building_allowed_here")))
	equip_tool("basic_pickaxe")
	var rock: Node = nearest_generated(player.global_position, 1)
	if rock == null:
		rock = nearest_generated(player.global_position, 2)
	check("cavernas: rocha na caverna", rock != null)
	var rock_id: String = ""
	if rock != null:
		rock_id = str(rock.get("node_id"))
		var rock_pos: Vector2 = rock.global_position
		await harvest_until_exhausted(rock, 6)
		check("cavernas: rocha minerada", bool(rock.call("is_exhausted")))
		expect["cave_rock"] = {"id": rock_id, "key": str(ws().call("storage_key_for", "cave_small", rock_pos)), "x": rock_pos.x, "y": rock_pos.y}
		await go_to(marker_pos("cave_small", "exit") + Vector2(0, -20))
	check("cavernas: sair da gruta", await travel("exit", "overworld"))
	check("cavernas: voltou para onde entrou", player.global_position.distance_to(before) < 40.0, "%s vs %s" % [player.global_position, before])
	check("cavernas: entrar de novo", await travel("cave_small_entrance", "cave_small"))
	if rock_id != "":
		await go_to(Vector2(expect["cave_rock"]["x"], expect["cave_rock"]["y"]) + Vector2(0, 18))
		var again: Node = node_by_id(rock_id)
		check("cavernas: rocha continua minerada ao voltar", again != null and bool(again.call("is_exhausted")))
		await go_to(marker_pos("cave_small", "exit") + Vector2(0, -20))
	check("cavernas: sair de novo", await travel("exit", "overworld"))


func _regression_smoke() -> void:
	# sistemas da 0.7.1 que a 0.8.0 não deveria afetar
	var planks_before: int = game.inventory.get_count("wood_plank")
	game.inventory.add_item("wood", 4)
	var r: Dictionary = game.craft_recipe("wood_planks", 0)
	check("regressão: fabricação (tábuas)", bool(r.get("ok", false)) and game.inventory.get_count("wood_plank") > planks_before, str(r))
	var idx: int = inv_index("simple_sword")
	if idx >= 0:
		check("regressão: equipar espada", bool(game.equip_item(idx)) and str(game.equipment.get_equipped_id("weapon")) == "simple_sword")
		check("regressão: desequipar espada", bool(game.unequip_item("weapon")))
	check("regressão: martelo de construção existe", game.items.has_item("construction_hammer"))
	check("regressão: inventário remove itens", game.inventory.remove_item("wood", 1))


func _phase_restart() -> void:
	await start_game()
	var expect: Dictionary = read_json(EXPECT_PATH)
	check("reabrir: dados da fase anterior encontrados", not expect.is_empty())
	if expect.is_empty():
		await finish()
		return
	var p: Dictionary = expect["player"]
	check("reabrir: jogador volta para dentro da caverna", world.call("current_map_id") == str(p["map"]), str(world.call("current_map_id")))
	check("reabrir: posição salva restaurada", player.global_position.distance_to(Vector2(p["x"], p["y"])) < 40.0, "%s vs (%s, %s)" % [player.global_position, p["x"], p["y"]])
	var inv: Dictionary = expect["inventory"]
	check("reabrir: madeira igual (sem duplicar nem perder)", game.inventory.get_count("wood") == int(inv["wood"]),
			"%d vs %d" % [game.inventory.get_count("wood"), int(inv["wood"])])
	check("reabrir: pedra igual", game.inventory.get_count("stone") == int(inv["stone"]))
	# registros nas regiões (sem precisar carregar os chunks)
	var ct: Dictionary = expect["cut_tree"]
	var rec: Dictionary = ws().call("get_region_record", ct["key"], ct["id"])
	check("reabrir: árvore cortada gravada como esgotada", bool(rec.get("exhausted", false)), str(rec))
	var dt: Dictionary = expect["damaged_tree"]
	rec = ws().call("get_region_record", dt["key"], dt["id"])
	check("reabrir: árvore com dano parcial gravada", int(rec.get("hp", -1)) == int(dt["hp"]), str(rec))
	# sair da caverna e conferir os objetos de verdade
	await go_to(marker_pos("cave_medium", "exit") + Vector2(0, -20))
	check("reabrir: sair da caverna média", await travel("exit", "overworld"))
	await go_to(Vector2(ct["x"], ct["y"]) + Vector2(0, 18))
	var n: Node = node_by_id(ct["id"])
	check("reabrir: toco no lugar da árvore cortada", n != null and bool(n.call("is_exhausted")))
	await go_to(Vector2(dt["x"], dt["y"]) + Vector2(0, 18))
	n = node_by_id(dt["id"])
	check("reabrir: árvore com dano parcial restaurada", n != null and int(n.get("hp")) == int(dt["hp"]))
	if expect.has("rock"):
		var rk: Dictionary = expect["rock"]
		await go_to(Vector2(rk["x"], rk["y"]) + Vector2(0, 18))
		n = node_by_id(rk["id"])
		check("reabrir: rocha continua minerada", n != null and bool(n.call("is_exhausted")))
	var wb: String = str(expect.get("workbench", ""))
	var wb_node: Node = null
	for s in get_nodes_in_group("structures"):
		if str(s.get("structure_id")) == wb:
			wb_node = s
	check("reabrir: bancada restaurada no mundo novo", wb != "" and wb_node != null)
	var b: Node = world.call("get_building")
	check("reabrir: piso restaurado no mundo novo", str(expect.get("floor_sid", "")) != "" and (b.get("pieces") as Dictionary).has(str(expect["floor_sid"])))
	if expect.has("cave_rock"):
		var cr: Dictionary = expect["cave_rock"]
		await go_to(marker_pos("overworld", "cave_small_entrance") + Vector2(0, 30))
		check("reabrir: entrar na gruta", await travel("cave_small_entrance", "cave_small"))
		await go_to(Vector2(cr["x"], cr["y"]) + Vector2(0, 18))
		n = node_by_id(cr["id"])
		check("reabrir: rocha da caverna continua minerada", n != null and bool(n.call("is_exhausted")))
	await finish()


func _phase_migrate(second_run: bool) -> void:
	await start_game()
	var label: String = "migração (2ª abertura)" if second_run else "migração"
	if not second_run:
		check("%s: save 0.7.1 lido (versão 2)" % label, int(ws().get("loaded_version")) == 2, str(ws().get("loaded_version")))
		check("%s: cópia de segurança da 0.7.1 criada" % label, FileAccess.file_exists("user://test_sandbox/world_save_v2_pre080_backup.json"))
	var backup: Dictionary = read_json("user://test_sandbox/world_save_v2_pre080_backup.json")
	check("%s: cópia de segurança intacta (versão 2)" % label, int(backup.get("version", 0)) == 2 and (backup.get("nodes", {}) as Dictionary).size() == 3)
	check("%s: jogador no ponto inicial antigo" % label, player.global_position.distance_to(Vector2(400, 600)) < 1.0, str(player.global_position))
	var t: Node = node_by_id("oak_map_02_01")
	check("%s: árvore cortada na 0.7.1 continua toco" % label, t != null and bool(t.call("is_exhausted")))
	t = node_by_id("oak_02")
	check("%s: carvalho com dano na 0.7.1 mantém a vida" % label, t != null and int(t.get("hp")) == 2)
	t = node_by_id("stone_01")
	check("%s: depósito esgotado na 0.7.1 continua esgotado" % label, t != null and bool(t.call("is_exhausted")))
	var benches: int = 0
	for s in get_nodes_in_group("structures"):
		if str(s.get("structure_id")) == "workbench_1797020180_4406":
			benches += 1
	check("%s: bancada da 0.7.1 restaurada (uma só)" % label, benches == 1, str(benches))
	var b: Node = world.call("get_building")
	check("%s: piso da 0.7.1 restaurado" % label, (b.get("pieces") as Dictionary).has("bp_1797020180_7452"))
	check("%s: inventário preservado (3 madeira, 7 pedra)" % label, game.inventory.get_count("wood") == 3 and game.inventory.get_count("stone") == 7,
			"%d / %d" % [game.inventory.get_count("wood"), game.inventory.get_count("stone")])
	check("%s: itens iniciais preservados" % label, game.inventory.get_count("basic_axe") == 1 and game.inventory.get_count("basic_pickaxe") == 1)
	save_all()
	var master: Dictionary = read_json("user://test_sandbox/world_save.json")
	check("%s: arquivo do mundo agora na versão 3" % label, int(master.get("version", 0)) == 3)
	check("%s: 3 registros antigos preservados" % label, (master.get("nodes", {}) as Dictionary).size() == 3, str((master.get("nodes", {}) as Dictionary).keys()))
	check("%s: 2 estruturas (sem duplicar)" % label, (master.get("structures", {}) as Dictionary).size() == 2)
	check("%s: world_id mantido" % label, str(master.get("world_id", "")) == "demo_world")
	var character: Dictionary = read_json("user://test_sandbox/save_game.json")
	check("%s: save do personagem continua versão 2" % label, int(character.get("version", 0)) == 2)
	await finish()


# ---------------------------------------------------------------- telhados (casas longe uma da outra)

## Casa A perto do início; casa B a mais de 160 células. Antes da 0.8.0 o detector de cômodos desistia quando a
## área de TODAS as paredes do mundo passava de 160 células: as casas deixavam de ser cômodos (room_id 0 no save) e
## um telhado só ficava transparente se estivesse logo acima do jogador. A casa C tem telhado só na fileira de cima:
## com o jogador na fileira de baixo, só o reconhecimento do cômodo deixa esse telhado transparente.
const HOUSE_A := Vector2i(-20, 20)
const HOUSE_B := Vector2i(160, 20)
const HOUSE_C := Vector2i(-40, 20)


func _house_records(origin: Vector2i, tag: String, roof_rows: int = 3) -> Dictionary:
	var out: Dictionary = {}
	# (o lambda captura variáveis locais por valor: o número da peça vem do tamanho do dicionário)
	var add := func(piece_id: String, cell: Vector2i, rot: int) -> void:
		var data: Resource = game.building_pieces.get_piece(piece_id)
		var sid: String = "bp_test_%s_%d" % [tag, out.size()]
		out[sid] = {"type": "building_piece", "structure_id": sid, "piece_id": piece_id, "cell_x": cell.x, "cell_y": cell.y,
				"rotation": rot, "mirror": false, "variant": 0, "room_id": 0, "placed_at": 1,
				"construction_state": "COMPLETED", "construction_progress": int(data.get("construction_hits_required")),
				"construction_hits_required": int(data.get("construction_hits_required")),
				"material_type": "wood", "x": cell.x * TILE + 16, "y": cell.y * TILE + 16}
	for j in 3:
		for i in 3:
			add.call("wood_floor_planks", origin + Vector2i(i, j), 0)
			if j < roof_rows:
				add.call("wood_roof_shingles", origin + Vector2i(i, j), 0)
	for i in 3:
		add.call("wood_wall_log", origin + Vector2i(i, 0), 2)      # norte
		add.call("wood_wall_log", origin + Vector2i(i, 2), 0)      # sul
		add.call("wood_wall_log", origin + Vector2i(0, i), 1)      # oeste
		add.call("wood_wall_log", origin + Vector2i(2, i), 3)      # leste
	return out


func _roofs_faded(b: Node, origin: Vector2i) -> int:
	var count := 0
	var grid: RefCounted = b.get("grid")
	for j in 3:
		for i in 3:
			var sid: String = str(grid.call("get_roof", origin + Vector2i(i, j)))
			var piece: Node = (b.get("pieces") as Dictionary).get(sid, null)
			if piece != null and bool(piece.get("faded")):
				count += 1
	return count


func _stand_in_cell(cell: Vector2i) -> void:
	await go_to(Vector2(cell.x * TILE + 16, cell.y * TILE + 20))
	for i in 6:
		await physics_frame


func _phase_rooms(check_phase: bool) -> void:
	await start_game()
	var b: Node = world.call("get_building")
	if not check_phase:
		var recs: Dictionary = _house_records(HOUSE_A, "a")
		recs.merge(_house_records(HOUSE_B, "b"))
		recs.merge(_house_records(HOUSE_C, "c", 1))
		for sid in recs:
			ws().call("add_structure", sid, recs[sid])
		check("telhados: casas de teste gravadas (%d peças)" % recs.size(), bool(ws().call("save_now")))
		await finish()
		return
	var pieces: Dictionary = b.get("pieces")
	var test_pieces := 0
	for sid in pieces:
		if str(sid).begins_with("bp_test_"):
			test_pieces += 1
	check("telhados: as 3 casas voltaram do save (84 peças)", test_pieces == 84, str(test_pieces))
	var rooms: RefCounted = b.get("rooms")
	await _stand_in_cell(HOUSE_A + Vector2i(1, 1))
	var ra: int = int(rooms.call("room_at", HOUSE_A + Vector2i(1, 1)))
	var rb: int = int(rooms.call("room_at", HOUSE_B + Vector2i(1, 1)))
	check("telhados: as duas casas viraram cômodos (mesmo a %d células de distância)" % (HOUSE_B.x - HOUSE_A.x), ra != 0 and rb != 0 and ra != rb, "%d / %d" % [ra, rb])
	check("telhados: dentro da casa A o telhado A fica transparente", _roofs_faded(b, HOUSE_A) == 9, str(_roofs_faded(b, HOUSE_A)))
	check("telhados: o telhado B continua normal", _roofs_faded(b, HOUSE_B) == 0)
	await _stand_in_cell(HOUSE_A + Vector2i(1, 12))
	check("telhados: longe da casa A o telhado volta ao normal", _roofs_faded(b, HOUSE_A) == 0, str(_roofs_faded(b, HOUSE_A)))
	await _stand_in_cell(HOUSE_B + Vector2i(1, 1))
	check("telhados: dentro da casa B o telhado B fica transparente", _roofs_faded(b, HOUSE_B) == 9, str(_roofs_faded(b, HOUSE_B)))
	check("telhados: o telhado A continua normal", _roofs_faded(b, HOUSE_A) == 0)
	await _stand_in_cell(HOUSE_C + Vector2i(1, 2))
	check("telhados: casa C (telhado só em cima), jogador embaixo: o telhado do cômodo fica transparente", _roofs_faded(b, HOUSE_C) == 3, str(_roofs_faded(b, HOUSE_C)))
	await finish()
