extends "res://tests/world_tests_0104.gd"
## Exclusivo do executor com --test-saves. Cada fase roda em processo independente.
const Gen = preload("res://scripts/systems/save_generation.gd")
const TREE := "overworld:t_239_609"
const REGION := "overworld/r_7_19"
const FAR := "overworld/r_90_90"


func _run() -> void:
	match phase:
		"build", "tree":
			await start_game()
			await go_to(spawn_feet())
			if phase == "build":
				await _floor_case()
			else:
				await _tree_case()
		"open", "blocked", "recover":
			var s := Gen.new(fixture)
			if phase == "recover":
				s.stop_at = "recovery"
			var ok := s.open()
			check("abertura " + fixture, ok if phase == "open" else not ok and s.blocked != "", s.blocked)
			print("OPEN ", s.recovery_usec, " us ", s.recovered, " seq=", s.current.get("seq",-1))
		"worlds":
			for id in ["A", "B", "A", "B"]:
				_world_case(id)
		"late":
			_late_case()
		"reject":
			await start_game()
			check("partida bloqueada e HUD notificado", paused and game.session.blocked != "" and main.get_node("HUD").get("loot_feed").get_child_count() > 0)
		_:
			check("fase desconhecida", false)
	await finish()


func _pressure(offset: int) -> void:
	if not OS.has_environment("STREAMING_PRESSURE"):
		return
	var before: int = ws().stats.evictions
	for i in 64:
		ws().region_records("overworld/r_%d_98" % (i + offset))
	ws().release_regions_except({})
	check("descarte sob pressão", ws().stats.evictions > before and ws().loaded_region_count() <= 48)


func _arm(path: String) -> void:
	_pressure(0)
	if fixture.begins_with("kill-"):
		game.session.stop_at = fixture.trim_prefix("kill-")
	elif fixture == "bak_dir":
		var bak := path.get_basename() + ".bak"
		if FileAccess.file_exists(bak):
			check("guardar backup de teste", DirAccess.rename_absolute(bak, bak+".test") == OK)
		check("impedir rename real", DirAccess.make_dir_recursive_absolute(bak) == OK)
	elif fixture == "permission":
		check("temporário somente leitura", Gen.write_verified(path, "{}".to_utf8_buffer()) and FileAccess.set_unix_permissions(path, 292) == OK)
	elif fixture in ["region", "player"]:
		check("bloquear temporário", DirAccess.make_dir_recursive_absolute(_abs(path)) == OK)
	else:
		game.session.fault = fixture


func _floor_case() -> void:
	var b: Node = world.call("get_building")
	var st: Vector2i = src().call("spawn_tile_world")
	var cell := Vector2i(-99999, 0)
	for r in range(3, 12):
		for dx in range(-r, r + 1):
			var c := st + Vector2i(dx, r)
			if cell.x == -99999 and b.call("can_place", "wood_floor_planks", c, 0, false).ok:
				cell = c
	player.global_position = Vector2(cell * TILE) + Vector2(16, 70)
	await frames(1)
	game.inventory.add_item("wood_plank", 2)
	ws().set("_master_dirty", true)
	save_all()
	check("antes 0 pisos e 2 tábuas", b.pieces.is_empty() and owned_counts().get("wood_plank") == 2)
	var tmp := SANDBOX+"save_game.tmp"
	if fixture == "region":
		ws().call("region_records", FAR)
		ws().get("_region_dirty")[FAR] = true
		tmp = game.session.path(FAR).get_basename()+".tmp"
	_arm(tmp)
	var result: Dictionary = b.call("place_piece", "wood_floor_planks", cell, 0, false)
	_pressure(100)
	var ok := fixture == "normal"
	check("retorno " + fixture, result.ok == ok, str(result))
	check("memória piso/tábuas", b.pieces.size() == int(ok) and owned_counts().get("wood_plank",0) == (0 if ok else 2), str(owned_counts()))


func _tree_case() -> void:
	equip_tool("basic_axe")
	var tree: Node = node_by_id(TREE)
	check("antes HP3 sem madeira", tree != null and tree.hp == 3 and not owned_counts().has("wood"))
	if tree == null:
		return
	# Isola a transação do golpe final. A definição carregada só muda neste processo.
	game.equipment.get_equipped_def("tool").tool_power = 3
	player.global_position = tree.global_position + Vector2(0,18)
	await frames(2)
	save_all()
	_arm(game.session.path(REGION).get_basename()+".tmp")
	check("golpe aceito", await harvest_hit(tree) == HarvestRules.Check.OK)
	_pressure(100)
	var ok := fixture == "normal"
	check("memória árvore/madeira", tree.hp == (0 if ok else 3) and owned_counts().get("wood",0) == (3 if ok else 0), str(owned_counts()))


func _world_case(id: String) -> void:
	check("selecionar " + id, game.select_world(id))
	var w := WorldStateScript.new()
	root.add_child(w)
	w.setup(id, {}, game.session)
	var n := 1 if id == "A" else 2
	var records := w.region_records(REGION)
	if fixture == "seed" and w.structure_count() == 0:
		game.inventory.add_item("wood", n)
		w.add_structure(id, {"type":"building_piece","piece_id":"wood_floor_planks","x":16,"y":16,"cell_x":n,"cell_y":0})
		records[TREE] = {"resource_id":"oak_tree","hp":n,"exhausted":false}
		w.get("_region_dirty")[REGION] = true
		check("gravar " + id, w.commit_action("test"))
		w.set_map_value("overworld", "check", n)
		check("regravar " + id, w.commit_action("test"))
	check("isolamento P/W/R " + id, w.structure_count() == 1 and w.has_structure(id) and owned_counts().get("wood",0) == n and records.get(TREE,{}).get("hp") == n and w.get_map_data("overworld").get("check") == n)
	game.session.fault = "commit"
	w.set_map_value("overworld", "check", 99)
	check("rejeita alteração " + id, not w.commit_action("test"))
	game.session.fault = ""
	w.free()


func _late_case() -> void:
	check("selecionar mundo", game.select_world("demo_world"))
	var w := WorldStateScript.new()
	root.add_child(w)
	w.setup("demo_world", {}, game.session)
	w.region_records(FAR)
	w.get("_region_dirty")[FAR] = true
	check("gravar região distante", w.save_now())
	w.get("_regions").erase(FAR)
	var messages := []
	game.notice.connect(func(msg, _kind): messages.append(msg))
	write_json(game.session.path(FAR), {"version":1,"world_id":"other","key":REGION,"nodes":{"id":{"hp":99}}})
	check("região estrangeira recusada", w.region_records(FAR).is_empty() and game.session.blocked == "")
	check("aviso tardio", messages.has("Região recuperada de uma cópia verificada."), str(messages))
	w.free()
