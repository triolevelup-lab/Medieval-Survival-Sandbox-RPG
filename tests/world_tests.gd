extends SceneTree
## Testes automáticos do mundo 0.9.0. Rodam DENTRO do motor (Godot 4.3, sem janela) e usam a pasta de saves de
## teste (user://test_sandbox/): o save de verdade nunca é tocado. NÃO substituem o teste num aparelho Android.
##
## Uso (normalmente pelo tests/run_world_tests.sh, que roda as fases em ordem, cada uma num processo novo):
##   godot --headless --path . --script res://tests/world_tests.gd -- --test-saves --phase=<fase>
## Fases:
##   clean        apaga user://test_sandbox/ (com --fixture=071 ou --fixture=080 copia o save REAL daquela versão,
##                de tests/fixtures/save_<versão>, gerado pelo código daquela versão)
##   fresh        jogo novo: A (nada do mapa antigo), B (mundo 1024 x 1024 da 0.9.0; 1280 x 1024 com a expansão da
##                0.10.0), C (local do acidente e avião), D (as suas árvores e pedras), E (cortar, minerar,
##                descarregar, cavernas); termina DENTRO de uma caverna
##   restart      reabre o jogo e confere tudo o que a fase fresh deixou (E: persistência depois de fechar o jogo)
##   migrate071   F: abre o save da 0.7.1 e confere a migração para o mundo novo
##   migrate071b  F: reabre: a migração não se repete, nada duplicado, nada perdido
##   migrate080   F: abre o save da 0.8.0 (jogador dentro da caverna) e confere a migração
##   migrate080b  F: reabre: a migração não se repete; o que foi feito no mundo novo continua
##   rooms_setup / rooms_check  F: casas prontas MUITO longe uma da outra no mundo novo; ao reabrir, o telhado da casa
##                onde o jogador entra fica transparente e o da outra não
## Cada verificação imprime "[TESTE] OK ..." ou "[TESTE] FALHOU ..."; o código de saída é o número de falhas.

const HarvestRules = preload("res://scripts/harvesting/harvest_rules.gd")
const WorldLink = preload("res://scripts/world/world_link.gd")
const EXPECT_PATH := "user://test_sandbox/expect_090.json"
const SANDBOX := "user://test_sandbox/"
const PRE090 := "user://test_sandbox/world/demo_world/_pre090/"
const TILE := 32
const USER_SPECIES_DIR := "res://data/world/species/user/"
## Espécies antigas (carvalhos originais, as 4 árvores provisórias da 0.8.0 e as rochas da 0.8.0): continuam nos biomas.
const OLD_SPECIES := ["oak_tree", "pine_tree", "snowy_pine_tree", "dry_tree", "tropical_tree", "small_rock", "boulder", "mossy_rock", "stone_deposit"]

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


func src() -> RefCounted:
	return world.call("get_map_source", "overworld")


## Onde o jogador nasce (pés no tile do marcador SPAWN do mapa novo).
func spawn_feet() -> Vector2:
	return world.call("_cell_to_feet", src().call("spawn_tile_world"))


## Move o jogador e espera os chunks em volta ficarem prontos.
func go_to(pos: Vector2) -> bool:
	player.global_position = pos
	player.velocity = Vector2.ZERO
	return await wait_until(func(): return bool(cm().call("is_pos_loaded", pos)) and int(cm().call("pending_count")) == 0, 15.0)


## Acessa a área do registro antes de inspecionar seu nó (não muda o personagem nem o save).
func visit_structure(sid: String) -> void:
	var rec: Dictionary = ws().structure_record(sid)
	if rec.is_empty():
		return
	var pos := Vector2(rec.x,rec.y)
	cm().load_area_now(world._view_rect_at(pos),pos)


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


func is_user_species(d: Resource) -> bool:
	return d != null and d.resource_path.begins_with(USER_SPECIES_DIR)


## Recurso gerado mais perto de `pos`. `user`: 1 = só as suas espécies, 0 = só as antigas, -1 = qualquer uma.
func nearest_generated(pos: Vector2, category: int, max_hp: int = -1, user: int = -1, min_hp: int = -1) -> Node:
	var best: Node = null
	var best_d: float = INF
	for n in get_nodes_in_group("resource_nodes"):
		if not n.has_meta("chunk_object") or n.is_queued_for_deletion() or bool(n.call("is_exhausted")) or not bool(n.call("is_pristine")):
			continue
		var d: Resource = n.get("data")
		if int(d.get("category")) != category or (max_hp > 0 and int(d.get("max_hp")) != max_hp):
			continue
		if min_hp > 0 and int(d.get("max_hp")) < min_hp:
			continue
		if user >= 0 and is_user_species(d) != (user == 1):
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


## Texto ordenado "id x quantidade" de um dicionário de contagens (compara sem depender da ordem nem de int/float).
func counts_key(d: Dictionary) -> String:
	var parts: Array = []
	for k in d.keys():
		parts.append("%s x%d" % [str(k), int(d[k])])
	parts.sort()
	return ", ".join(parts)


## Itens do personagem (inventário + equipados) {id: quantidade}: nada some quando o jogador troca de ferramenta.
func owned_counts() -> Dictionary:
	var out: Dictionary = inventory_counts()
	for slot in ["weapon", "armor", "tool"]:
		var id: String = str(game.equipment.get_equipped_id(slot))
		if id != "":
			out[id] = int(out.get(id, 0)) + 1
	return out


func saved_owned_counts(save_game: Dictionary) -> Dictionary:
	var out: Dictionary = saved_inventory_counts(save_game)
	var eq: Dictionary = save_game.get("equipment", {})
	for slot in eq.keys():
		var id: String = str(eq[slot])
		if id != "":
			out[id] = int(out.get(id, 0)) + 1
	return out


## Contagem de cada item do inventário {id: quantidade} (para comparar com o save antigo).
func inventory_counts() -> Dictionary:
	var out: Dictionary = {}
	for i in game.inventory.get_slot_count():
		var s: Variant = game.inventory.get_slot(i)
		if s != null:
			out[str(s["id"])] = int(out.get(str(s["id"]), 0)) + int(s["count"])
	return out


func saved_inventory_counts(save_game: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for s in save_game.get("inventory", []):
		if s is Dictionary:
			out[str(s["id"])] = int(out.get(str(s["id"]), 0)) + int(s["count"])
	return out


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
	var s: RefCounted = world.call("get_map_source", map_id)
	var m: Resource = s.call("find_marker", marker_id)
	var t: Vector2i = s.call("marker_world_tile", m)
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


func texture_of(node: Node) -> Texture2D:
	var spr: Sprite2D = node.get("_visual")
	return spr.texture if spr != null else null


## Arquivos .json de uma pasta do user:// (sem subpastas).
func json_files(dir_path: String) -> PackedStringArray:
	var out := PackedStringArray()
	if not DirAccess.dir_exists_absolute(dir_path):
		return out
	for f in DirAccess.get_files_at(dir_path):
		if f.ends_with(".json"):
			out.append(f)
	return out


## Anda com o "joystick" por `t` segundos. Retorna quanto o jogador andou.
func walk(dir: Vector2, t: float) -> float:
	var start: Vector2 = player.global_position
	player.call("set_touch_vector", dir)
	await seconds(t)
	player.call("set_touch_vector", Vector2.ZERO)
	await frames(2)
	return player.global_position.distance_to(start)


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
		"migrate071":
			await _phase_migrate071(false)
		"migrate071b":
			await _phase_migrate071(true)
		"migrate080":
			await _phase_migrate080(false)
		"migrate080b":
			await _phase_migrate080(true)
		"rooms_setup":
			await _phase_rooms(false)
		"rooms_check":
			await _phase_rooms(true)
		_:
			push_error("Fase desconhecida: '%s'" % phase)
			_done = true
			quit(98)


func _clean() -> void:
	_remove_tree(SANDBOX)
	DirAccess.make_dir_recursive_absolute(SANDBOX)
	if fixture != "":
		var copied: int = _copy_tree("res://tests/fixtures/save_%s/" % fixture, SANDBOX)
		print("[TESTE] save da %s copiado para a pasta de teste (%d arquivos)" % [fixture, copied])
	print("[TESTE] pasta de teste limpa: ", ProjectSettings.globalize_path(SANDBOX))


func _copy_tree(from_dir: String, to_dir: String) -> int:
	var count: int = 0
	DirAccess.make_dir_recursive_absolute(to_dir)
	for f in DirAccess.get_files_at(from_dir):
		if not f.ends_with(".json"):
			continue   # LEIA-ME e afins ficam de fora
		var out := FileAccess.open(to_dir + f, FileAccess.WRITE)
		out.store_string(FileAccess.get_file_as_string(from_dir + f))
		out.close()
		count += 1
	for d in DirAccess.get_directories_at(from_dir):
		count += _copy_tree(from_dir + d + "/", to_dir + d + "/")
	return count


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


# ---------------------------------------------------------------- fase fresh (A, B, C, D, E)

func _phase_fresh() -> void:
	await start_game()
	var expect: Dictionary = {}
	await _test_a_no_old_map()
	_test_b_world()
	await _test_c_crash_site(expect)
	await _test_d_user_sprites()
	await _test_e_persistence(expect)
	await _building_tests(expect)
	await _cave_tests(expect)
	await _regression_smoke()
	# ---- grava e termina DENTRO da caverna média
	await go_to(marker_pos("overworld", "cave_medium_entrance") + Vector2(0, 30))
	check("E cavernas: entrar na caverna média", await travel("cave_medium_entrance", "cave_medium"))
	player.global_position += Vector2(0, -32)
	await frames(5)
	save_all()
	expect["player"] = {"map": "cave_medium", "x": player.global_position.x, "y": player.global_position.y}
	expect["inventory"] = inventory_counts()
	write_json(EXPECT_PATH, expect)
	var master: Dictionary = read_json(SANDBOX + "world_save.json")
	check("save: arquivo do mundo na versão 4", int(master.get("version", 0)) == 4, str(master.get("version")))
	check("save: jogo novo não passa pela migração", not master.has("migrations") and not DirAccess.dir_exists_absolute(PRE090))
	check("save: posição e mapa do jogador gravados", str(master.get("player", {}).get("map_id", "")) == "cave_medium")
	check("save: world_id continua demo_world", str(master.get("world_id", "")) == "demo_world")
	await finish()


## A: nenhum nó, camada, colisão, região, bioma ou código do mapa de teste da 0.7.1.
func _test_a_no_old_map() -> void:
	for p in ["res://scripts/map_data.gd", "res://scripts/world/map_trees.gd", "res://scripts/world/tree_placements.gd",
			"res://data/world/biomes/starting_valley.tres"]:
		check("A: arquivo do mapa antigo removido do projeto: %s" % p.get_file(), not FileAccess.file_exists(p))
	for layer_name in ["Ground", "Objects", "Canopy"]:
		check("A: camada %s do mapa antigo não existe" % layer_name, world.get_node_or_null(layer_name) == null)
	var scene_text: String = FileAccess.get_file_as_string("res://scenes/world.tscn")
	check("A: a cena do mundo não tem camadas de tiles nem recursos fixos", not scene_text.contains("TileMapLayer")
			and not scene_text.contains("Oak_0") and not scene_text.contains("Stone_0") and not scene_text.contains("medieval_tileset"))
	# camadas de tiles que existem: só as dos chunks (terreno novo)
	var stray_layers: Array = []
	for n in world.find_children("*", "TileMapLayer", true, false):
		if not terrain_root_has(n):
			stray_layers.append(str(n.get_path()))
	check("A: nenhuma camada de tiles fora dos chunks do terreno", stray_layers.is_empty(), str(stray_layers))
	await go_to(spawn_feet())
	var legacy: Array = []
	for n in get_nodes_in_group("resource_nodes"):
		var id: String = str(n.get("node_id"))
		if id.begins_with("oak_map_") or id in ["oak_01", "oak_02", "oak_03", "oak_04", "stone_01", "stone_02", "stone_03"]:
			legacy.append(id)
		elif not n.has_meta("chunk_object"):
			legacy.append(id + " (fora dos chunks)")
	check("A: nenhum recurso do mapa antigo (só os gerados pelos chunks)", legacy.is_empty(), str(legacy))
	var ids: Array = []
	for b in world.config.biomes:
		ids.append(str(b.get("biome_id")))
	check("A: bioma starting_valley fora da configuração", not ids.has("starting_valley"), str(ids))
	var s: RefCounted = src()
	var def: Resource = s.get("def")
	check("A: o mapa não tem mais legacy_rect", not ("legacy_rect" in def))
	var old_names: Array = []
	for r in def.get("regions"):
		if str(r.get("display_name")).to_lower().contains("vale inicial") or str(r.get("region_id")) == "vale_inicial":
			old_names.append(str(r.get("region_id")))
	for m in s.call("markers"):
		if str(m.get("marker_id")).contains("vale_inicial"):
			old_names.append(str(m.get("marker_id")))
	check("A: nenhuma região ou marcador 'Vale Inicial'", old_names.is_empty(), str(old_names))
	# o código do mundo não consulta mais o mapa antigo
	var refs: Array = []
	for p in ["res://scripts/world.gd", "res://scripts/world/map_source.gd", "res://scripts/world/object_scatter.gd",
			"res://scripts/world/terrain_painter.gd", "res://scripts/world/chunk_manager.gd", "res://scripts/world/world_navigation.gd",
			"res://scripts/world/debug/world_debug_overlay.gd", "res://scripts/building/building_system.gd"]:
		var text: String = FileAccess.get_file_as_string(p)
		for token in ["MapData", "legacy_tiles", "legacy_rect", "extra_solid", "is_legacy_tile", "map_trees", "tree_placements"]:
			if text.contains(token):
				refs.append("%s: %s" % [p.get_file(), token])
	check("A: nenhuma referência ao mapa antigo no código do mundo", refs.is_empty(), str(refs))
	# colisões: nada sólido além do avião, das rochas/árvores e da borda do mundo perto do início
	var region: Variant = s.call("region_at", s.call("spawn_tile_world"))
	check("A: a região do início é o Local do Acidente", region != null and str(region.get("display_name")) == "Local do Acidente",
			str(region.get("display_name")) if region != null else "nenhuma")


func terrain_root_has(n: Node) -> bool:
	var t: Node = world.get("terrain_root")
	return t != null and t.is_ancestor_of(n)


## B: tamanho, biomas, água, cavernas e lugares espalhados.
func _test_b_world() -> void:
	var s: RefCounted = src()
	var b: Rect2i = s.get("bounds_tiles")
	# 0.10.0: a superfície da 0.9.0 (1024 x 1024 tiles, de (0, 128)) continua inteira; a expansão pedida acrescentou
	# 256 colunas a oeste (x -256 a -1), então o mapa agora tem 1280 x 1024
	check("B: superfície da 0.9.0 (1024 x 1024 tiles) inteira no mapa, mais a expansão a oeste da 0.10.0",
			b.encloses(Rect2i(0, 128, 1024, 1024)) and b.size == Vector2i(1280, 1024), str(b))
	check("B: cavernas no mesmo lugar (as regiões salvas delas continuam valendo)",
			(world.call("get_map_source", "cave_small") as RefCounted).get("bounds_tiles").position == Vector2i(800, 0)
			and (world.call("get_map_source", "cave_medium") as RefCounted).get("bounds_tiles").position == Vector2i(896, 0)
			and (world.call("get_map_source", "cave_large") as RefCounted).get("bounds_tiles").position == Vector2i(992, 0))
	# amostra a cada 8 tiles (16 384 pontos)
	var biome_count: Dictionary = {}
	var water: int = 0
	var samples: int = 0
	for y in range(b.position.y, b.end.y, 8):
		for x in range(b.position.x, b.end.x, 8):
			var t := Vector2i(x, y)
			var bd: Resource = s.call("biome_def", s.call("biome_at", t))
			var bid: String = str(bd.get("biome_id")) if bd != null else "?"
			biome_count[bid] = int(biome_count.get(bid, 0)) + 1
			if int(s.call("terrain_water_depth", s.call("terrain_at", t))) > 0:
				water += 1
			samples += 1
	var missing: Array = []
	for bd in world.config.biomes:
		var bid: String = str(bd.get("biome_id"))
		if bid != "cave" and int(biome_count.get(bid, 0)) < samples / 400:
			missing.append(bid)
	check("B: todos os biomas da superfície aparecem no mapa", missing.is_empty(), "faltam %s | %s" % [missing, biome_count])
	var wf: float = float(water) / float(samples)
	check("B: água no mapa (rio, afluentes, lagos e mar): entre 3%% e 35%%", wf > 0.03 and wf < 0.35, "%.1f%%" % (wf * 100.0))
	var lakes: int = 0
	var fords: int = 0
	var pois: Array = []
	for m in s.call("markers"):
		var mid: String = str(m.get("marker_id"))
		if mid.begins_with("lago_") or mid == "oasis":
			lakes += 1
		if mid.begins_with("vau_"):
			fords += 1
		if int(m.get("kind")) == 0 and not mid.begins_with("vau_"):
			pois.append(s.call("marker_world_tile", m))
	check("B: 6 lagos ou mais", lakes >= 6, str(lakes))
	check("B: vaus para atravessar os rios", fords >= 5, str(fords))
	var entrances: int = 0
	for id in ["cave_small_entrance", "cave_medium_entrance", "cave_large_entrance"]:
		if s.call("find_marker", id) != null:
			entrances += 1
	check("B: 3 entradas de caverna no mapa novo", entrances == 3)
	# lugares importantes espalhados: pelo menos um em cada quarto do mapa, e não amontoados no centro
	var quads: Dictionary = {}
	var center := Vector2(b.get_center())
	var near_center: int = 0
	for t in pois:
		quads[Vector2i(int(t.x >= center.x), int(t.y >= center.y))] = true
		if Vector2(t).distance_to(center) < 200.0:
			near_center += 1
	check("B: lugares importantes nos 4 quartos do mapa", quads.size() == 4, "%d lugares" % pois.size())
	check("B: lugares importantes não concentrados no centro", near_center <= pois.size() / 3, "%d de %d perto do centro" % [near_center, pois.size()])
	check("B: regiões com nome (10 ou mais)", (s.get("def").get("regions") as Array).size() >= 10)


## C: início no local do acidente, perto do avião, andável, colisões do avião, sem estrada/pista.
func _test_c_crash_site(expect: Dictionary) -> void:
	var s: RefCounted = src()
	check("C: mapa inicial é a superfície", world.call("current_map_id") == "overworld")
	check("C: jogador novo nasce no ponto inicial do local do acidente", player.global_position.distance_to(spawn_feet()) < 1.0,
			"%s vs %s" % [player.global_position, spawn_feet()])
	var spawn_tile: Vector2i = s.call("spawn_tile_world")
	check("C: o tile do início está livre (fora do avião e de colisões)", not bool(s.call("is_tile_blocked", spawn_tile)) and not (s.get("landmark_blocked") as Dictionary).has(spawn_tile))
	var plane_m: Resource = s.call("find_marker", "crashed_plane")
	check("C: marcador do avião existe", plane_m != null)
	if plane_m == null:
		return
	var lm: Resource = plane_m.get("landmark")
	var vr: Rect2 = lm.call("visual_rect")
	check("C: avião com pelo menos 18 x 10 tiles", vr.size.x >= 18 * TILE and vr.size.y >= 10 * TILE, "%.0f x %.0f tiles" % [vr.size.x / TILE, vr.size.y / TILE])
	# 0.10.0: o avião é montado com as peças da folha do dono do projeto (não é mais provisório)
	check("C: arte do avião definitiva (as suas peças, placeholder = false)", not bool(lm.get("placeholder")))
	var origin := Vector2(s.call("marker_world_tile", plane_m) * TILE)
	var plane_rect := Rect2(origin + vr.position, vr.size)
	var d: float = sqrt(plane_rect.grow(0).get_center().distance_squared_to(player.global_position))
	check("C: o início fica perto do avião (até 12 tiles do centro)", d < 12.0 * TILE, "%.1f tiles" % (d / TILE))
	var parts: Array = world.call("get_landmark_parts")
	check("C: partes do avião montadas", parts.size() >= 5, str(parts.size()))
	# colisão: um ponto no meio de cada retângulo sólido bate num corpo do avião
	var space: PhysicsDirectSpaceState2D = player.get_world_2d().direct_space_state
	var solid_ok: int = 0
	var solids: Array = lm.call("solid_rects")
	for r in solids:
		var q := PhysicsPointQueryParameters2D.new()
		q.position = origin + (r as Rect2).get_center()
		q.collision_mask = 1
		for h in space.intersect_point(q):
			var col: Node = h["collider"]
			if col.get_parent() != null and parts.has(col.get_parent()):
				solid_ok += 1
				break
	check("C: todos os retângulos sólidos do avião têm colisão", solid_ok == solids.size() and solids.size() > 0, "%d/%d" % [solid_ok, solids.size()])
	var blocked_cells: int = (s.get("landmark_blocked") as Dictionary).size()
	check("C: a navegação dos inimigos desvia do avião", blocked_cells > 20, "%d células" % blocked_cells)
	# sem estrada/pista perto do avião
	var path_index: int = int((s.get("terrain_index") as Dictionary).get("path", -1))
	var roads: int = 0
	var st: Vector2i = s.call("marker_world_tile", plane_m)
	for y in range(st.y - 40, st.y + 52):
		for x in range(st.x - 40, st.x + 62):
			if int(s.call("terrain_at", Vector2i(x, y))) == path_index:
				roads += 1
	check("C: nenhuma estrada ou pista perto do avião", roads == 0, str(roads))
	# andar de verdade: o jogador sai do lugar nas 4 direções
	var moved: int = 0
	for dir in [Vector2.LEFT, Vector2.DOWN, Vector2.RIGHT, Vector2.UP]:
		player.global_position = spawn_feet()
		await frames(3)
		if await walk(dir, 0.5) > 16.0:
			moved += 1
	check("C: o jogador anda a partir do início (4 direções)", moved == 4, "%d/4" % moved)
	# empurrar contra a fuselagem: não entra
	var fus: Rect2 = Rect2(origin + (solids[0] as Rect2).position, (solids[0] as Rect2).size)
	player.global_position = Vector2(fus.get_center().x, fus.end.y + 26)
	await frames(3)
	player.call("set_touch_vector", Vector2.UP)
	var entered: bool = false
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 1200:
		await process_frame
		if fus.grow(-4).has_point(player.global_position):
			entered = true
	player.call("set_touch_vector", Vector2.ZERO)
	check("C: o jogador não atravessa o avião", not entered, str(player.global_position))
	# caminho a pé do início até a beira da clareira
	var path: PackedVector2Array = world.call("find_path", spawn_feet(), spawn_feet() + Vector2(0, 8 * TILE))
	check("C: há caminho a pé saindo do início", path.size() > 1, "%d pontos" % path.size())
	# o início é gravado
	player.global_position = spawn_feet()
	await frames(3)
	save_all()
	var master: Dictionary = read_json(SANDBOX + "world_save.json")
	var pl: Dictionary = master.get("player", {})
	check("C: o ponto inicial (renascer) é gravado no save", str(pl.get("map_id", "")) == "overworld"
			and Vector2(float(pl.get("spawn_x", 0)), float(pl.get("spawn_y", 0))).distance_to(spawn_feet()) < 1.0, str(pl))
	expect["spawn"] = {"x": spawn_feet().x, "y": spawn_feet().y}


## D: as suas espécies nos biomas (junto das antigas), recortes sem redimensionar e com os pixels originais.
func _test_d_user_sprites() -> void:
	var meta: Dictionary = read_json("res://assets/world/user_sprites.json")
	var species: Array = meta.get("species", [])
	check("D: espécies recortadas das suas imagens", species.size() >= 80, str(species.size()))
	var user_files: Array = []
	for f in DirAccess.get_files_at(USER_SPECIES_DIR):
		if f.ends_with(".tres"):
			user_files.append(f)
	check("D: recursos de jogo das suas espécies", user_files.size() >= species.size(), "%d arquivos" % user_files.size())
	# biomas: as suas espécies foram ACRESCENTADAS; as antigas continuam
	var old_found: Dictionary = {}
	var tree_biomes_without_user: Array = []
	for bd in world.config.biomes:
		var has_user_tree := false
		for sp in bd.get("tree_species") + bd.get("rock_species"):
			if sp == null:
				continue
			if is_user_species(sp):
				if (bd.get("tree_species") as Array).has(sp):
					has_user_tree = true
			else:
				old_found[str(sp.get("resource_id"))] = true
		if str(bd.get("biome_id")) != "cave" and not (bd.get("tree_species") as Array).is_empty() and not has_user_tree:
			tree_biomes_without_user.append(str(bd.get("biome_id")))
	var old_missing: Array = []
	for id in OLD_SPECIES:
		if not old_found.has(id):
			old_missing.append(id)
	check("D: árvores e rochas antigas continuam nos biomas (sem 'replaces')", old_missing.is_empty(), "faltam %s" % [old_missing])
	check("D: todo bioma com árvores tem as suas espécies", tree_biomes_without_user.is_empty(), str(tree_biomes_without_user))
	var cave_bd: Resource = null
	for bd in world.config.biomes:
		if str(bd.get("biome_id")) == "cave":
			cave_bd = bd
	var cave_user: int = 0
	for sp in cave_bd.get("rock_species"):
		if is_user_species(sp):
			cave_user += 1
	check("D: o bioma das cavernas não mudou (as rochas salvas nas cavernas continuam valendo)", cave_user == 0)
	# no mundo: em volta do início aparecem as suas e as antigas, misturadas
	await go_to(spawn_feet())
	await go_to(spawn_feet() + Vector2(0, 30 * TILE))
	var user_trees := 0
	var old_trees := 0
	var kinds: Dictionary = {}
	for n in get_nodes_in_group("resource_nodes"):
		if not n.has_meta("chunk_object"):
			continue
		var d: Resource = n.get("data")
		if int(d.get("category")) != 0:
			continue
		if is_user_species(d):
			user_trees += 1
			kinds[d.resource_path] = true
		else:
			old_trees += 1
	check("D: perto do início há árvores suas e antigas misturadas", user_trees > 10 and old_trees > 0 and kinds.size() >= 4,
			"%d suas (%d espécies), %d antigas" % [user_trees, kinds.size(), old_trees])
	# tamanho: cada recorte tem o tamanho do desenho na sua imagem (só o carvalho ancestral foi reduzido a 1/4)
	var size_bad: Array = []
	var states_bad: Array = []
	for sp in species:
		var res: Resource = load(USER_SPECIES_DIR + str(sp["id"]) + ".tres") if str(sp["kind"]) == "tree" else load(USER_SPECIES_DIR + str(sp["id"]) + "_grande.tres")
		if res == null:
			size_bad.append(str(sp["id"]) + " (sem recurso)")
			continue
		var tex: Texture2D = res.get("texture_healthy") if str(sp["kind"]) == "tree" else (res.get("stage_textures") as Array)[0]
		var at := tex as AtlasTexture
		var first: Dictionary = sp["states"]["healthy"] if str(sp["kind"]) == "tree" else sp["stages"][0]
		var sr: Array = first["source_rect"]
		if at == null or at.region.size != Vector2(sr[2], sr[3]):
			size_bad.append(str(sp["id"]))
		if str(sp["kind"]) == "tree":
			if (res.get("stage_textures") as Array).size() != 3 or res.get("falling_texture") == null or res.get("texture_exhausted") == null:
				states_bad.append(str(sp["id"]))
		elif (res.get("stage_textures") as Array).size() != 4 or (res.get("stage_footprints") as Array).size() != 4:
			states_bad.append(str(sp["id"]))
	check("D: recortes no tamanho original do desenho (sem ampliar nem reduzir)", size_bad.is_empty(), str(size_bad))
	check("D: árvores com 5 estados e rochas com 5 tamanhos de quebra", states_bad.is_empty(), str(states_bad))
	# pixels: cada pixel visível do recorte é o pixel da sua imagem original (PNG: idêntico; JPG: decodificador)
	var sheets: Dictionary = {}
	for sh in meta.get("sheets", []):
		sheets[str(sh["file"])] = sh
	var worst: Dictionary = {}
	var checked: int = 0
	var cache: Dictionary = {}
	for sp in species:
		var file: String = str(sp["source"])
		if file == "1000057163.png":
			continue   # reduzido a 1/4 (média de 4 x 4 px), documentado
		var src_path: String = ("res://assets/world/user_trees/source/" if str(sp["kind"]) == "tree" else "res://assets/world/user_stone/source/") + file
		if not cache.has(src_path):
			cache[src_path] = Image.load_from_file(ProjectSettings.globalize_path(src_path))
		var atlas_path: String = str(sp["sheet"])
		if not cache.has(atlas_path):
			cache[atlas_path] = Image.load_from_file(ProjectSettings.globalize_path(atlas_path))
		var orig: Image = cache[src_path]
		var atl: Image = cache[atlas_path]
		var first: Dictionary = sp["states"]["healthy"] if str(sp["kind"]) == "tree" else sp["stages"][0]
		var r: Array = first["rect"]
		var sr: Array = first["source_rect"]
		var maxd: int = 0
		for y in range(0, int(r[3]), 2):
			for x in range(0, int(r[2]), 2):
				var a: Color = atl.get_pixel(int(r[0]) + x, int(r[1]) + y)
				if a.a8 < 255:
					continue
				var o: Color = orig.get_pixel(int(sr[0]) + x, int(sr[1]) + y)
				maxd = maxi(maxd, maxi(absi(a.r8 - o.r8), maxi(absi(a.g8 - o.g8), absi(a.b8 - o.b8))))
				checked += 1
		worst[file] = maxi(int(worst.get(file, 0)), maxd)
	var png_ok := true
	for f in worst.keys():
		if str(f).ends_with(".png") and int(worst[f]) != 0:
			png_ok = false
	check("D: pixels dos recortes = pixels das suas imagens PNG (diferença 0)", png_ok and checked > 10000, "%d px conferidos | maior diferença por arquivo: %s" % [checked, worst])
	check("D: pixels do recorte do JPG = pixels do JPG (diferença só do decodificador, até 8)", int(worst.get("1000054936.jpg", 99)) <= 8, str(worst.get("1000054936.jpg")))


## E: cortar uma árvore sua e minerar uma pedra sua, descarregar e recarregar.
func _test_e_persistence(expect: Dictionary) -> void:
	var far := spawn_feet() + Vector2(120 * TILE, 0)
	await go_to(spawn_feet() + Vector2(0, 30 * TILE))
	var area: Vector2 = player.global_position
	var probe_chunk: Vector2i = cm().call("chunk_of_pos", area)
	var ids_before: Array = _ids_in_chunk(probe_chunk)
	await go_to(far)
	check("E chunks: chunk distante foi descarregado", not bool(cm().call("is_loaded", probe_chunk)))
	check("E chunks: limite de chunks carregados respeitado", int(cm().stats["loaded"]) <= int(world.config.max_loaded_chunks))
	await go_to(area)
	var ids_after: Array = _ids_in_chunk(probe_chunk)
	check("E chunks: mesmos objetos e IDs ao recarregar", ids_before == ids_after and not ids_before.is_empty(), "%d objetos" % ids_before.size())
	# ---- árvore sua (vida 5): 2 golpes mudam o desenho; o estado volta igual depois de descarregar
	equip_tool("basic_axe")
	var tree: Node = nearest_generated(area, 0, 5, 1)
	check("E árvores: uma árvore sua (vida 5) perto", tree != null)
	if tree == null:
		return
	var tree_id: String = str(tree.get("node_id"))
	var tree_pos: Vector2 = tree.global_position
	var healthy_tex: Texture2D = texture_of(tree)
	check("E árvores: golpe 1 com machado aceito", await harvest_hit(tree) == HarvestRules.Check.OK)
	check("E árvores: golpe 2 com machado aceito", await harvest_hit(tree) == HarvestRules.Check.OK)
	var damaged_tex: Texture2D = texture_of(tree)
	check("E árvores: vida 5 -> 3 e desenho de árvore danificada", int(tree.get("hp")) == 3 and damaged_tex != healthy_tex
			and damaged_tex == (tree.get("data").get("stage_textures") as Array)[1])
	await go_to(far)
	check("E árvores: nó saiu da memória ao descarregar", node_by_id(tree_id) == null)
	var key: String = str(ws().call("storage_key_for", "overworld", tree_pos))
	var rec: Dictionary = ws().call("get_region_record", key, tree_id)
	check("E árvores: registro guardado na região %s" % key, int(rec.get("hp", -1)) == 3, str(rec))
	await go_to(tree_pos + Vector2(0, 18))
	tree = node_by_id(tree_id)
	check("E árvores: dano e desenho restaurados ao recarregar", tree != null and int(tree.get("hp")) == 3 and texture_of(tree) == damaged_tex)
	var wood_before: int = game.inventory.get_count("wood")
	var expected_wood: int = int((tree.call("get_reward_table") as Resource).entries[0].min_amount)
	await harvest_hit(tree)
	check("E árvores: mais um golpe -> árvore sem folhas (3º desenho)", texture_of(tree) == (tree.get("data").get("stage_textures") as Array)[2])
	await harvest_until_exhausted(tree, 4)
	check("E árvores: árvore caída vira toco (o seu desenho do toco)", bool(tree.call("is_exhausted")))
	await seconds(1.6)
	check("E árvores: toco desenhado com a sua imagem", texture_of(tree) == tree.get("data").get("texture_exhausted"))
	check("E árvores: madeira entregue uma vez (+%d)" % expected_wood, game.inventory.get_count("wood") == wood_before + expected_wood,
			"%d -> %d" % [wood_before, game.inventory.get_count("wood")])
	check("E árvores: toco sem colisão", (tree.call("get_blocking_rect") as Rect2).size == Vector2.ZERO)
	check("E árvores: toco não pode ser coletado de novo", await harvest_hit(tree) == HarvestRules.Check.EXHAUSTED)
	await go_to(far)
	await go_to(tree_pos + Vector2(0, 18))
	tree = node_by_id(tree_id)
	check("E árvores: continua toco depois de descarregar/recarregar", tree != null and bool(tree.call("is_exhausted")))
	check("E árvores: sem recompensa extra ao recarregar", game.inventory.get_count("wood") == wood_before + expected_wood)
	expect["cut_tree"] = {"id": tree_id, "key": key, "x": tree_pos.x, "y": tree_pos.y}
	# segunda árvore sua só com 1 golpe (para conferir depois de fechar o jogo)
	var tree2: Node = nearest_generated(area, 0, -1, 1)
	if tree2 != null:
		await harvest_hit(tree2)
		expect["damaged_tree"] = {"id": str(tree2.get("node_id")), "hp": int(tree2.get("hp")), "x": tree2.global_position.x, "y": tree2.global_position.y,
				"key": str(ws().call("storage_key_for", "overworld", tree2.global_position))}
	check("E árvores: segunda árvore sua com dano parcial", tree2 != null and int(tree2.get("hp")) == int(tree2.get("data").get("max_hp")) - 1)
	# ---- pedra sua: cada golpe diminui a pedra e a colisão
	equip_tool("basic_pickaxe")
	var rock_center: Vector2 = marker_pos("overworld", "planalto_rochoso")
	await go_to(rock_center)
	var rock: Node = nearest_generated(rock_center, 1, -1, 1, 4)
	if rock == null:
		for dx in [-40, 40]:
			await go_to(rock_center + Vector2(dx * TILE, 0))
			rock = nearest_generated(player.global_position, 1, -1, 1, 4)
			if rock != null:
				break
	check("E rochas: uma pedra sua (grande ou média) encontrada", rock != null)
	if rock == null:
		return
	var rock_id: String = str(rock.get("node_id"))
	var rock_pos: Vector2 = rock.global_position
	var fp0: Rect2 = rock.call("get_footprint_rect")
	var tex0: Texture2D = texture_of(rock)
	check("E rochas: golpe com picareta aceito", await harvest_hit(rock) == HarvestRules.Check.OK)
	await harvest_hit(rock)
	var fp1: Rect2 = rock.call("get_footprint_rect")
	var tex1: Texture2D = texture_of(rock)
	check("E rochas: a pedra diminuiu (desenho e colisão menores)", tex1 != tex0 and fp1.size.x < fp0.size.x and fp1.size.y <= fp0.size.y,
			"%s -> %s" % [fp0.size, fp1.size])
	var block_rect: Rect2 = rock.call("get_blocking_rect")
	check("E rochas: a colisão acompanha o tamanho atual", block_rect.size == fp1.size, "%s / %s" % [block_rect.size, fp1.size])
	var hp_mid: int = int(rock.get("hp"))
	await go_to(far)
	await go_to(rock_pos + Vector2(0, 18))
	rock = node_by_id(rock_id)
	check("E rochas: vida, desenho e colisão restaurados ao recarregar", rock != null and int(rock.get("hp")) == hp_mid
			and texture_of(rock) == tex1 and (rock.call("get_footprint_rect") as Rect2) == fp1)
	var stone_before: int = game.inventory.get_count("stone")
	var stone_gain: int = int((rock.call("get_reward_table") as Resource).entries[0].min_amount)
	await harvest_until_exhausted(rock, 8)
	check("E rochas: pedra minerada até virar pedrinhas", bool(rock.call("is_exhausted")))
	check("E rochas: pedra entregue uma vez (+%d)" % stone_gain, game.inventory.get_count("stone") == stone_before + stone_gain)
	check("E rochas: pedrinhas sem colisão", (rock.call("get_blocking_rect") as Rect2).size == Vector2.ZERO)
	expect["rock"] = {"id": rock_id, "x": rock_pos.x, "y": rock_pos.y, "key": str(ws().call("storage_key_for", "overworld", rock_pos))}
	equip_tool("basic_axe")
	var other: Node = nearest_generated(player.global_position, 1)
	if other != null:
		check("E rochas: machado não serve para pedra", await harvest_hit(other) == HarvestRules.Check.WRONG_TOOL)


func _ids_in_chunk(chunk: Vector2i) -> Array:
	var out: Array = []
	for n in get_nodes_in_group("resource_nodes"):
		if n.has_meta("chunk_object") and not n.is_queued_for_deletion() and cm().call("chunk_of_pos", n.global_position) == chunk:
			out.append(str(n.get("node_id")))
	out.sort()
	return out


func _building_tests(expect: Dictionary) -> void:
	var s: RefCounted = src()
	var plane_m: Resource = s.call("find_marker", "crashed_plane")
	var plane_cell: Vector2i = (s.get("landmark_blocked") as Dictionary).keys()[0]
	check("construção: não se constrói em cima do avião", not bool(world.call("is_build_area_cell", plane_cell)))
	var lake_tile: Vector2i = s.call("marker_world_tile", s.call("find_marker", "lago_da_clareira"))
	check("construção: água não é área de construção", not bool(world.call("is_build_area_cell", lake_tile)))
	game.inventory.add_item("workbench", 1)
	var base: Vector2 = spawn_feet() + Vector2(-6 * TILE, 4 * TILE)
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
	check("construção: bancada colocada na clareira do acidente", not placed.is_empty())
	var wb_id: String = ""
	for st in get_nodes_in_group("structures"):
		if str(st.get("item_id")) == "workbench":
			wb_id = str(st.get("structure_id"))
	expect["workbench"] = wb_id
	check("construção: bancada registrada no mundo", wb_id != "" and bool(ws().call("has_structure", wb_id)))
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
	# F: martelo de construção (termina o piso) e uma porta (pronta, abre e fecha; a colisão acompanha)
	if inv_index("construction_hammer") < 0 and str(game.equipment.get_equipped_id("tool")) != "construction_hammer":
		game.inventory.add_item("construction_hammer", 1)
	equip_tool("construction_hammer")
	check("F martelo: martelo de construção equipado", str(game.equipment.get_equipped_id("tool")) == "construction_hammer")
	if sid != "":
		check("F martelo: o piso fica pronto a marteladas", await _hammer_until_done(b, sid))
	var door_data: Resource = game.building_pieces.get_piece("wood_door_plank")
	for k in door_data.material_costs.keys():
		game.inventory.add_item(str(k), int(door_data.material_costs[k]))
	var door_sid: String = ""
	for d in [Vector2i(0, 4), Vector2i(3, 3), Vector2i(-3, 3), Vector2i(4, -2), Vector2i(-4, -2)]:
		var r2: Dictionary = b.call("place_piece", "wood_door_plank", pc + d, 0, false)
		if bool(r2["ok"]):
			door_sid = str(r2["sid"])
			break
	check("F portas: porta colocada", door_sid != "")
	if door_sid != "":
		var door: Node2D = (b.get("pieces") as Dictionary)[door_sid]
		check("F portas: a porta fica pronta a marteladas", await _hammer_until_done(b, door_sid))
		player.global_position = door.global_position + Vector2(0, 48)
		await physics_frame
		check("F portas: porta fechada bloqueia (colisão ligada)", _door_collision_on(door))
		var r_open: Dictionary = b.call("toggle_open", door_sid)
		await physics_frame
		await physics_frame
		check("F portas: abrir", bool(r_open.get("ok", false)) and bool(door.get("is_open")), str(r_open))
		check("F portas: porta aberta deixa passar (colisão desligada)", not _door_collision_on(door))
		var r_close: Dictionary = b.call("toggle_open", door_sid)
		await physics_frame
		await physics_frame
		check("F portas: fechar", bool(r_close.get("ok", false)) and not bool(door.get("is_open")) and _door_collision_on(door), str(r_close))
		b.call("toggle_open", door_sid)   # fica aberta: a fase restart confere que voltou aberta
		expect["door_sid"] = door_sid
	equip_tool("basic_axe")


## Marteladas de verdade (as mesmas regras do jogo) até a peça ficar pronta.
func _hammer_until_done(b: Node, sid: String) -> bool:
	var node: Node2D = (b.get("pieces") as Dictionary).get(sid, null)
	if node == null:
		return false
	var wp: Vector2 = b.call("work_point", node)
	for off in [Vector2(0, 30), Vector2(30, 0), Vector2(-30, 0), Vector2(0, -30), Vector2(0, 44), Vector2(44, 0)]:
		player.global_position = wp + off
		await frames(1)
		if bool((b.call("can_work_on_piece", sid, player.global_position, int(b.call("equipped_tool_type"))) as Dictionary)["ok"]):
			break
	for i in 16:
		var r: Dictionary = b.call("apply_work_to_piece", sid)
		if bool(r.get("completed", false)):
			return true
		if not bool(r.get("ok", false)):
			print("    martelada recusada: ", r)
			return false
		await frames(2)
	return int(node.get("state")) == 2


func _door_collision_on(door: Node2D) -> bool:
	var body: Node = door.get("_body")
	if body == null:
		return false
	for c in body.get_children():
		if c is CollisionShape2D and not (c as CollisionShape2D).disabled:
			return true
	return false


func _cave_tests(expect: Dictionary) -> void:
	var entrance: Vector2 = marker_pos("overworld", "cave_small_entrance")
	await go_to(entrance + Vector2(0, 30))
	check("E cavernas: entrada nova da gruta aparece no mapa", link_by_marker("cave_small_entrance") != null)
	var before: Vector2 = player.global_position
	check("E cavernas: entrar na gruta", await travel("cave_small_entrance", "cave_small"))
	var cave_src: RefCounted = world.call("get_map_source", "cave_small")
	var tile := Vector2i(floori(player.global_position.x / TILE), floori(player.global_position.y / TILE))
	check("E cavernas: jogador dentro da caverna, em chão livre", bool(cave_src.call("contains_tile", tile)) and not bool(cave_src.call("is_tile_blocked", tile)), str(tile))
	var active_surface: int = 0
	for p in world.call("get_landmark_parts"):
		active_surface += 1
	check("E cavernas: o avião da superfície foi desmontado", active_surface == 0, str(active_surface))
	check("E cavernas: não é possível construir na caverna", not bool(world.call("building_allowed_here")))
	equip_tool("basic_pickaxe")
	var rock: Node = nearest_generated(player.global_position, 1)
	if rock == null:
		rock = nearest_generated(player.global_position, 2)
	check("E cavernas: rocha na caverna", rock != null)
	var rock_id: String = ""
	if rock != null:
		rock_id = str(rock.get("node_id"))
		var rock_pos: Vector2 = rock.global_position
		await harvest_until_exhausted(rock, 6)
		check("E cavernas: rocha minerada", bool(rock.call("is_exhausted")))
		expect["cave_rock"] = {"id": rock_id, "key": str(ws().call("storage_key_for", "cave_small", rock_pos)), "x": rock_pos.x, "y": rock_pos.y}
		await go_to(marker_pos("cave_small", "exit") + Vector2(0, -20))
	check("E cavernas: sair da gruta", await travel("exit", "overworld"))
	check("E cavernas: voltou para a entrada nova", player.global_position.distance_to(before) < 40.0, "%s vs %s" % [player.global_position, before])
	check("E cavernas: o avião voltou a ser montado na superfície", (world.call("get_landmark_parts") as Array).size() >= 5)
	check("E cavernas: entrar de novo", await travel("cave_small_entrance", "cave_small"))
	if rock_id != "":
		await go_to(Vector2(expect["cave_rock"]["x"], expect["cave_rock"]["y"]) + Vector2(0, 18))
		var again: Node = node_by_id(rock_id)
		check("E cavernas: rocha continua minerada ao voltar", again != null and bool(again.call("is_exhausted")))
		await go_to(marker_pos("cave_small", "exit") + Vector2(0, -20))
	check("E cavernas: sair de novo", await travel("exit", "overworld"))


func _regression_smoke() -> void:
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
	var slimes: int = get_nodes_in_group("enemies").size()
	check("regressão: slimes nos marcadores do mapa novo", slimes == 4, str(slimes))


# ---------------------------------------------------------------- fase restart (E: depois de fechar o jogo)

func _phase_restart() -> void:
	await start_game()
	var expect: Dictionary = read_json(EXPECT_PATH)
	check("reabrir: dados da fase anterior encontrados", not expect.is_empty())
	if expect.is_empty():
		await finish()
		return
	check("reabrir: save da 0.9.0 não passa pela migração de novo", int(ws().get("loaded_version")) == 4 and (ws().get("last_migration") as Dictionary).is_empty())
	var p: Dictionary = expect["player"]
	check("reabrir: jogador volta para dentro da caverna", world.call("current_map_id") == str(p["map"]), str(world.call("current_map_id")))
	check("reabrir: posição salva restaurada", player.global_position.distance_to(Vector2(p["x"], p["y"])) < 40.0, "%s vs (%s, %s)" % [player.global_position, p["x"], p["y"]])
	var inv: Dictionary = expect["inventory"]
	check("reabrir: inventário igual (sem duplicar nem perder)", counts_key(inventory_counts()) == counts_key(inv), "%s | %s" % [counts_key(inventory_counts()), counts_key(inv)])
	var ct: Dictionary = expect["cut_tree"]
	var rec: Dictionary = ws().call("get_region_record", ct["key"], ct["id"])
	check("reabrir: árvore cortada gravada como esgotada", bool(rec.get("exhausted", false)), str(rec))
	await go_to(marker_pos("cave_medium", "exit") + Vector2(0, -20))
	check("reabrir: sair da caverna média", await travel("exit", "overworld"))
	await go_to(Vector2(ct["x"], ct["y"]) + Vector2(0, 18))
	var n: Node = node_by_id(ct["id"])
	check("reabrir: toco no lugar da árvore cortada", n != null and bool(n.call("is_exhausted")))
	if expect.has("damaged_tree"):
		var dt: Dictionary = expect["damaged_tree"]
		await go_to(Vector2(dt["x"], dt["y"]) + Vector2(0, 18))
		n = node_by_id(dt["id"])
		check("reabrir: árvore com dano parcial restaurada", n != null and int(n.get("hp")) == int(dt["hp"]))
	if expect.has("rock"):
		var rk: Dictionary = expect["rock"]
		await go_to(Vector2(rk["x"], rk["y"]) + Vector2(0, 18))
		n = node_by_id(rk["id"])
		check("reabrir: pedra sua continua minerada (pedrinhas)", n != null and bool(n.call("is_exhausted")))
	var wb: String = str(expect.get("workbench", ""))
	visit_structure(wb)
	var wb_node: Node = null
	for st in get_nodes_in_group("structures"):
		if str(st.get("structure_id")) == wb:
			wb_node = st
	check("reabrir: bancada restaurada", wb != "" and wb_node != null)
	var b: Node = world.call("get_building")
	visit_structure(expect.get("floor_sid",""))
	check("reabrir: piso restaurado", str(expect.get("floor_sid", "")) != "" and (b.get("pieces") as Dictionary).has(str(expect["floor_sid"])))
	var fl: Node = (b.get("pieces") as Dictionary).get(str(expect.get("floor_sid", "")), null)
	check("reabrir: piso continua pronto (marteladas gravadas)", fl != null and int(fl.get("state")) == 2)
	visit_structure(expect.get("door_sid",""))
	var door: Node = (b.get("pieces") as Dictionary).get(str(expect.get("door_sid", "")), null)
	check("reabrir: porta pronta e aberta como foi deixada", door != null and int(door.get("state")) == 2 and bool(door.get("is_open")))
	if expect.has("cave_rock"):
		var cr: Dictionary = expect["cave_rock"]
		await go_to(marker_pos("overworld", "cave_small_entrance") + Vector2(0, 30))
		check("reabrir: entrar na gruta", await travel("cave_small_entrance", "cave_small"))
		await go_to(Vector2(cr["x"], cr["y"]) + Vector2(0, 18))
		n = node_by_id(cr["id"])
		check("reabrir: rocha da caverna continua minerada", n != null and bool(n.call("is_exhausted")))
	await finish()


# ---------------------------------------------------------------- F: migração dos saves antigos

## Conferências comuns à primeira abertura de um save antigo (0.7.1 ou 0.8.0).
func _check_first_migration(label: String, from_version: int, fixture_dir: String) -> Dictionary:
	var original_world: Dictionary = read_json(fixture_dir + "world_save.json")
	var original_char: Dictionary = read_json(fixture_dir + "save_game.json")
	check("%s: save lido (versão %d)" % [label, from_version], int(ws().get("loaded_version")) == from_version, str(ws().get("loaded_version")))
	var backup_path: String = SANDBOX + "world_save_v%d_pre090_backup.json" % from_version
	check("%s: cópia de segurança feita antes da migração" % label, read_json(backup_path) == original_world)
	var mig: Dictionary = ws().get("last_migration")
	check("%s: migração feita nesta abertura" % label, not mig.is_empty() and int(mig.get("from_version", 0)) == from_version, str(mig))
	var archive: Dictionary = read_json(PRE090 + "archived_world.json")
	check("%s: registros do mapa antigo arquivados (%d)" % [label, (original_world.get("nodes", {}) as Dictionary).size()],
			archive.get("nodes", {}) == original_world.get("nodes", {}))
	check("%s: construções do mapa antigo arquivadas (%d)" % [label, (original_world.get("structures", {}) as Dictionary).size()],
			archive.get("structures", {}) == original_world.get("structures", {}))
	var master: Dictionary = read_json(SANDBOX + "world_save.json")
	check("%s: arquivo do mundo já gravado na versão 4" % label, int(master.get("version", 0)) == 4, str(master.get("version")))
	check("%s: nada do mapa antigo no carregamento" % label, (master.get("nodes", {}) as Dictionary).is_empty() and (master.get("structures", {}) as Dictionary).is_empty())
	check("%s: world_id mantido" % label, str(master.get("world_id", "")) == "demo_world")
	check("%s: migração registrada no arquivo" % label, int((master.get("migrations", {}) as Dictionary).get("pre090", {}).get("from_version", 0)) == from_version)
	check("%s: jogador levado ao local do acidente" % label, world.call("current_map_id") == "overworld" and player.global_position.distance_to(spawn_feet()) < 1.0,
			"%s em %s" % [player.global_position, world.call("current_map_id")])
	check("%s: aviso de mundo novo para o jogador" % label, str(world.call("get_migration_notice")) != "")
	var legacy: Array = []
	for n in get_nodes_in_group("resource_nodes"):
		if not n.has_meta("chunk_object"):
			legacy.append(str(n.get("node_id")))
	check("%s: nenhum recurso antigo no mundo" % label, legacy.is_empty(), str(legacy))
	check("%s: nenhuma construção antiga no mundo novo" % label, get_nodes_in_group("structures").is_empty()
			and ((world.call("get_building") as Node).get("pieces") as Dictionary).is_empty() and world.get_building().stream.entries.is_empty())
	# personagem intacto
	check("%s: inventário preservado" % label, counts_key(inventory_counts()) == counts_key(saved_inventory_counts(original_char)),
			"%s | %s" % [counts_key(inventory_counts()), counts_key(saved_inventory_counts(original_char))])
	check("%s: nível e XP preservados (nível %d, %d XP)" % [label, int(original_char.get("level", 0)), int(original_char.get("xp", 0))],
			int(game.progression.level) == int(original_char.get("level", -1)) and int(game.progression.xp) == int(original_char.get("xp", -1)))
	var eq: Dictionary = original_char.get("equipment", {})
	check("%s: equipamentos preservados %s" % [label, eq], str(game.equipment.get_equipped_id("weapon")) == str(eq.get("weapon", ""))
			and str(game.equipment.get_equipped_id("armor")) == str(eq.get("armor", "")) and str(game.equipment.get_equipped_id("tool")) == str(eq.get("tool", "")))
	check("%s: vida preservada (%d)" % [label, int(original_char.get("hp", -1))], int(game.get("current_health")) == int(original_char.get("hp", -1)), str(game.get("current_health")))
	return original_char


func _check_second_open(label: String, from_version: int, fixture_dir: String) -> void:
	var original_world: Dictionary = read_json(fixture_dir + "world_save.json")
	var original_char: Dictionary = read_json(fixture_dir + "save_game.json")
	var expect: Dictionary = read_json(EXPECT_PATH)
	check("%s: abre como versão 4, sem migrar de novo" % label, int(ws().get("loaded_version")) == 4 and (ws().get("last_migration") as Dictionary).is_empty())
	check("%s: sem aviso de mundo novo" % label, str(world.call("get_migration_notice")) == "")
	check("%s: cópia de segurança intacta" % label, read_json(SANDBOX + "world_save_v%d_pre090_backup.json" % from_version) == original_world)
	check("%s: um só arquivo do mundo antigo (nada duplicado)" % label, json_files(PRE090) == PackedStringArray(["archived_world.json"]), str(json_files(PRE090)))
	var master: Dictionary = read_json(SANDBOX + "world_save.json")
	check("%s: registro da migração inalterado" % label, int((master.get("migrations", {}) as Dictionary).get("pre090", {}).get("at", -1)) == int(expect.get("migrated_at", -2)))
	var p: Dictionary = expect.get("player", {})
	check("%s: jogador onde parou (não volta ao avião)" % label, player.global_position.distance_to(Vector2(float(p.get("x", 0)), float(p.get("y", 0)))) < 40.0,
			"%s vs %s" % [player.global_position, p])
	check("%s: itens do personagem iguais aos do save antigo (inventário + equipados)" % label, counts_key(owned_counts()) == counts_key(saved_owned_counts(original_char)),
			"%s | %s" % [counts_key(owned_counts()), counts_key(saved_owned_counts(original_char))])
	check("%s: nível e XP iguais" % label, int(game.progression.level) == int(original_char.get("level", -1)) and int(game.progression.xp) == int(original_char.get("xp", -1)))


func _phase_migrate071(second_run: bool) -> void:
	await start_game()
	var fx := "res://tests/fixtures/save_071/"
	if not second_run:
		var label := "F 0.7.1"
		_check_first_migration(label, 2, fx)
		check("%s: sem pasta de regiões antiga para arquivar (a 0.7.1 não tinha)" % label, not DirAccess.dir_exists_absolute(PRE090 + "overworld"))
		var character_before: Dictionary = read_json(SANDBOX + "save_game.json")
		check("%s: save do personagem não foi mexido pela migração" % label, character_before == read_json(fx + "save_game.json"))
		# o jogador anda um pouco e o jogo grava: na próxima abertura ele deve estar aqui
		await walk(Vector2.LEFT, 0.6)
		save_all()
		var master: Dictionary = read_json(SANDBOX + "world_save.json")
		write_json(EXPECT_PATH, {"player": {"x": player.global_position.x, "y": player.global_position.y},
				"migrated_at": int(master.get("migrations", {}).get("pre090", {}).get("at", -1))})
		check("%s: save do personagem continua no mesmo formato (versão %d)" % [label, int(character_before.get("version", 0))],
				int(read_json(SANDBOX + "save_game.json").get("version", -1)) == int(character_before.get("version", 0)))
	else:
		_check_second_open("F 0.7.1 (2ª abertura)", 2, fx)
	await finish()


func _phase_migrate080(second_run: bool) -> void:
	await start_game()
	var fx := "res://tests/fixtures/save_080/"
	var cave_file := SANDBOX + "world/demo_world/cave_small/r_25_0.json"
	if not second_run:
		var label := "F 0.8.0"
		_check_first_migration(label, 3, fx)
		var original_world: Dictionary = read_json(fx + "world_save.json")
		var archive: Dictionary = read_json(PRE090 + "archived_world.json")
		check("%s: posição antiga (dentro da caverna média) arquivada" % label, archive.get("player", {}) == original_world.get("player", {}))
		check("%s: regiões da superfície da 0.8.0 arquivadas inteiras" % label,
				read_json(PRE090 + "overworld/r_-1_0.json") == read_json(fx + "world/demo_world/overworld/r_-1_0.json")
				and json_files(SANDBOX + "world/demo_world/overworld").is_empty())
		check("%s: regiões das cavernas mantidas no lugar" % label, read_json(cave_file) == read_json(fx + "world/demo_world/cave_small/r_25_0.json"))
		# o que foi minerado na caverna na 0.8.0 continua minerado
		await go_to(marker_pos("overworld", "cave_small_entrance") + Vector2(0, 30))
		check("%s: entrar na gruta pela entrada nova" % label, await travel("cave_small_entrance", "cave_small"))
		await go_to(Vector2(816 * TILE + 16, 28 * TILE + 28) + Vector2(0, 18))
		var n: Node = node_by_id("cave_small:r_816_28")
		check("%s: rocha minerada na caverna na 0.8.0 continua minerada" % label, n != null and bool(n.call("is_exhausted")))
		await go_to(marker_pos("cave_small", "exit") + Vector2(0, -20))
		check("%s: sair da gruta" % label, await travel("exit", "overworld"))
		# uma árvore do mundo novo com 1 golpe (região nova da superfície, que NÃO pode ser arquivada depois)
		equip_tool("basic_axe")
		await go_to(spawn_feet() + Vector2(0, 20 * TILE))
		var t: Node = nearest_generated(player.global_position, 0)
		var tree_info: Dictionary = {}
		if t != null:
			await harvest_hit(t)
			tree_info = {"id": str(t.get("node_id")), "hp": int(t.get("hp")), "x": t.global_position.x, "y": t.global_position.y}
		check("%s: dano numa árvore do mundo novo" % label, t != null and int(t.get("hp")) < int(t.get("data").get("max_hp")))
		save_all()
		var master: Dictionary = read_json(SANDBOX + "world_save.json")
		write_json(EXPECT_PATH, {"player": {"x": player.global_position.x, "y": player.global_position.y}, "tree": tree_info,
				"migrated_at": int(master.get("migrations", {}).get("pre090", {}).get("at", -1))})
	else:
		var label := "F 0.8.0 (2ª abertura)"
		_check_second_open(label, 3, fx)
		var expect: Dictionary = read_json(EXPECT_PATH)
		check("%s: uma só pasta arquivada da superfície" % label, DirAccess.get_directories_at(PRE090) == PackedStringArray(["overworld"]), str(DirAccess.get_directories_at(PRE090)))
		check("%s: regiões novas da superfície continuam no lugar" % label, not json_files(SANDBOX + "world/demo_world/overworld").is_empty())
		check("%s: regiões das cavernas continuam" % label, read_json(cave_file) == read_json(fx + "world/demo_world/cave_small/r_25_0.json"))
		var ti: Dictionary = expect.get("tree", {})
		if not ti.is_empty():
			await go_to(Vector2(float(ti["x"]), float(ti["y"])) + Vector2(0, 18))
			var n: Node = node_by_id(str(ti["id"]))
			check("%s: dano feito no mundo novo continua" % label, n != null and int(n.get("hp")) == int(ti["hp"]))
	await finish()


# ---------------------------------------------------------------- telhados (casas longe uma da outra, mundo novo)

## Casa A e casa C na clareira do acidente; casa B no Coração da Floresta, a mais de 160 células. Antes da 0.8.0 o
## detector de cômodos desistia quando a área de TODAS as paredes do mundo passava de 160 células. A casa C tem
## telhado só na fileira de cima: com o jogador na fileira de baixo, só o reconhecimento do cômodo deixa esse
## telhado transparente. Os lugares são procurados na hora (área de construção livre de 5 x 5).
const ROOMS_PATH := "user://test_sandbox/rooms_090.json"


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


## Canto de uma área 5 x 5 de construção livre perto de `near` (a casa 3 x 3 fica no meio dela).
func _house_spot(near: Vector2i, avoid: Array) -> Vector2i:
	for r in range(0, 30):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var o := near + Vector2i(dx, dy)
				var ok := true
				for a in avoid:
					if Rect2i(o - Vector2i(2, 2), Vector2i(9, 9)).has_point(a):
						ok = false
				for j in range(-1, 4):
					for i in range(-1, 4):
						if ok and not bool(world.call("is_build_area_cell", o + Vector2i(i, j))):
							ok = false
				if ok:
					return o
	return Vector2i(-99999, -99999)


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
		var st: Vector2i = src().call("spawn_tile_world")
		var a: Vector2i = _house_spot(st + Vector2i(-12, 5), [st])
		var c: Vector2i = _house_spot(st + Vector2i(8, 5), [st, a])
		var far: Vector2i = src().call("marker_world_tile", src().call("find_marker", "coracao_da_floresta"))
		var bb: Vector2i = _house_spot(far + Vector2i(4, 4), [])
		var found: bool = a.x > -9999 and bb.x > -9999 and c.x > -9999
		check("telhados: lugares livres para as 3 casas no mundo novo", found, "A %s, B %s, C %s" % [a, bb, c])
		check("telhados: casa B a mais de 160 células da casa A", absi(bb.x - a.x) + absi(bb.y - a.y) > 160, str(absi(bb.x - a.x) + absi(bb.y - a.y)))
		var recs: Dictionary = _house_records(a, "a")
		recs.merge(_house_records(bb, "b"))
		recs.merge(_house_records(c, "c", 1))
		for sid in recs:
			ws().call("add_structure", sid, recs[sid])
		write_json(ROOMS_PATH, {"a": [a.x, a.y], "b": [bb.x, bb.y], "c": [c.x, c.y]})
		check("telhados: casas de teste gravadas (%d peças)" % recs.size(), bool(ws().call("save_now")))
		await finish()
		return
	var spots: Dictionary = read_json(ROOMS_PATH)
	var house_a := Vector2i(int(spots["a"][0]), int(spots["a"][1]))
	var house_b := Vector2i(int(spots["b"][0]), int(spots["b"][1]))
	var house_c := Vector2i(int(spots["c"][0]), int(spots["c"][1]))
	var pieces: Dictionary = b.stream.entries
	var test_pieces := 0
	for sid in pieces:
		if str(sid).begins_with("bp_test_"):
			test_pieces += 1
	check("telhados: as 3 casas voltaram do save (84 peças)", test_pieces == 84, str(test_pieces))
	var rooms: RefCounted = b.get("rooms")
	await _stand_in_cell(house_a + Vector2i(1, 1))
	var ra: int = int(rooms.call("room_at", house_a + Vector2i(1, 1)))
	var rb: int = int(rooms.call("room_at", house_b + Vector2i(1, 1)))
	check("telhados: as duas casas viraram cômodos (mesmo longe uma da outra)", ra != 0 and rb != 0 and ra != rb, "%d / %d" % [ra, rb])
	check("telhados: dentro da casa A o telhado A fica transparente", _roofs_faded(b, house_a) == 9, str(_roofs_faded(b, house_a)))
	check("telhados: o telhado B continua normal", _roofs_faded(b, house_b) == 0)
	await _stand_in_cell(house_a + Vector2i(1, 12))
	check("telhados: longe da casa A o telhado volta ao normal", _roofs_faded(b, house_a) == 0, str(_roofs_faded(b, house_a)))
	await _stand_in_cell(house_b + Vector2i(1, 1))
	check("telhados: dentro da casa B o telhado B fica transparente", _roofs_faded(b, house_b) == 9, str(_roofs_faded(b, house_b)))
	check("telhados: o telhado A continua normal", _roofs_faded(b, house_a) == 0)
	await _stand_in_cell(house_c + Vector2i(1, 2))
	check("telhados: casa C (telhado só em cima), jogador embaixo: o telhado do cômodo fica transparente", _roofs_faded(b, house_c) == 3, str(_roofs_faded(b, house_c)))
	await finish()
