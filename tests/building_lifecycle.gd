extends "res://tests/building_scene.gd"
## Fases isoladas executadas por run_building_stream.py. A mesma casa volta em processos diferentes.
const WIP := "wood_wall_log"
const DOOR := "bp_test_wood_18"
const FLOOR_ID := "bp_test_wood_0"
var b: Node
var view: Rect2


func _run() -> void:
	await start_game()
	world.set_process(false)
	player.set_physics_process(false)
	b = world.get_building()
	world._enter_map("overworld", HERE)
	view = world._view_rect_at(HERE)
	await frames(4)
	if phase == "demolished":
		var saved := read_json(SANDBOX + "refund.json")
		check(
			"sem reconstrução após reinício",
			(
				ws().structure_count() == 65
				and not ws().has_structure(FLOOR_ID)
				and not b.stream.entries.has(FLOOR_ID)
				and not b.pieces.has(FLOOR_ID)
			)
		)
		check(
			"sem devolução repetida",
			int(saved.pending) == game.inventory.get_pending_total() and saved.items == counts_key(owned_counts())
		)
		await finish()
		return
	if not check(
		"64 peças e duas bancadas", b.pieces.size() == 64 and b.stream.benches.size() == 2, str(b.stream_info())
	):
		await finish()
		return
	check("estabiliza gravações da entrada", game.save_now() and ws().save_now())
	match phase:
		"interaction":
			await _interaction()
		"cycle":
			await _cycle()
		"operations":
			await _operations()
		"verify":
			_verify()
		_:
			await _interrupt()
	await finish()


func _verify() -> void:
	check("registro e índice", ws().structure_count() == 66 and b.stream.entries.size() == 66)
	check("uma cena por ID", b.pieces.size() == get_nodes_in_group("building_pieces").size())
	var exact := true
	for sid in b.pieces:
		var n: Node = b.pieces[sid]
		var rec: Dictionary = ws().structure_record(sid)
		var e = b.stream.entries[sid]
		exact = (
			exact
			and n.structure_id == sid
			and n.cell == Vector2i(rec.cell_x, rec.cell_y)
			and n.rotation_step == e.rotation_step
			and n.rotation_step == posmod(int(rec.rotation), 4 if n.data.is_edge() else maxi(1, n.data.rotation_steps))
		)
		exact = (
			exact
			and n.get_blocking_rect() == e.get_blocking_rect()
			and n.get_footprint_rect() == e.foot
			and n.global_position == e.pos
		)
	check("IDs, geometria da física e da navegação", exact)
	check("porta fechada", not b.pieces[DOOR].is_open and not b.pieces[DOOR]._body.get_child(0).disabled)
	var opened: Node = b.pieces.bp_test_wood_19
	check("porta aberta", opened.is_open and opened._body.get_child(0).disabled)
	check("janelas", not b.pieces.bp_test_wood_20.is_open and b.pieces.bp_test_wood_21.is_open)
	check(
		"andaime sem bloqueio", b.pieces[WIP].construction_progress == 1 and b.pieces[WIP]._body.get_child(0).disabled
	)
	check("telhado interno", b.pieces.bp_test_wood_1.faded and not b.pieces.bp_test_stone_1.faded)
	check("grade", b.grid.get_floor(ORIGIN) == FLOOR_ID and b.grid.get_roof(ORIGIN) == "bp_test_wood_1")


func _cycle() -> void:
	var original: Dictionary = ws().get_structures()
	var items := owned_counts()
	var seq: int = game.session.current.seq
	var loads: int = b.stream.stats.loads
	var unloads: int = b.stream.stats.unloads
	var masks := {}
	for sid in b.pieces:
		masks[sid] = b.pieces[sid].mask
	for i in 120:
		var p := Vector2(7680 + (-3 if i % 2 else 3), 19456)
		b.stream.update(world._view_rect_at(p), p, 1500)
	check("120 cruzamentos sem remontagem", loads == b.stream.stats.loads and b.stream.stats.unloads == unloads)
	var exterior := HERE + Vector2(80, 110)
	player.global_position = exterior
	await frames(3)
	check("telhado volta ao sair", not b.pieces.bp_test_wood_1.faded)
	for id in ["workbench", "construction_bench"]:
		var bench: Node = b.stream.benches[id]
		player.global_position = bench.global_position + Vector2(0, 28)
		main._interact_with_structure(bench, player)
		var ui: Node = main.hud.crafting_table_window if id == "workbench" else main.hud.construction_window
		check("abre " + id, ui.is_open() and ui.get_bench() == bench)
		b.stream.clear_views()
		check("fecha " + id, not ui.is_open() and ui.get_bench() == null)
		b.stream.update(view, HERE, INF)
	player.global_position = HERE
	main._select_construction(WIP)
	for i in 20:
		var ref: WeakRef = weakref(b.pieces[DOOR])
		var table: WeakRef = weakref(b.stream.benches.workbench)
		cm().unload_all()
		await frames(3)
		check(
			"destruição efetiva %d" % i,
			(
				ref.get_ref() == null
				and table.get_ref() == null
				and main.selected_building_structure_id == ""
				and b.autotiler._posts.is_empty()
				and get_nodes_in_group("building_pieces").is_empty()
			)
		)
		check(
			"apoio e colisão lógica sem cenas",
			(
				b._roof_supported(ORIGIN, {})
				and b._is_room_boundary(DOOR)
				and b.stream.blockers(view).has(b.stream.entries[DOOR].foot)
				and b.grid.get_floor(ORIGIN) == FLOOR_ID
			)
		)
		cm().load_area_now(view, HERE)
		await frames(3)
		check(
			"recomposição %d" % i,
			b.pieces.size() == 64 and masks.keys().all(func(id): return masks[id] == b.pieces[id].mask)
		)
	_verify()
	b.stream.clear_views()
	b.stream.update(view, HERE, 1)
	var queue: int = b.stream.info().queued
	var far := HERE + Vector2(4096, 0)
	b.stream.update(world._view_rect_at(far), far, INF)
	check("fila obsoleta cancelada", queue > 0 and b.stream.stats.cancelled == queue and b.pieces.is_empty())
	b.stream.update(view, HERE, INF)
	check(
		"sem transação, alteração ou custo",
		game.session.current.seq == seq and original == ws().get_structures() and owned_counts() == items
	)
	print("STREAM ", JSON.stringify(b.stream_info()))


func _destination() -> Vector2i:
	for x in range(240, 246):
		for y in range(602, 615):
			var c := Vector2i(x, y)
			player.global_position = Vector2(c * 32) + Vector2(0, 48)
			if b.can_place("wood_floor_planks", c, 1, true, FLOOR_ID).ok:
				return c
	return Vector2i.ZERO


func _hammer() -> void:
	game.inventory.add_item("construction_hammer", 1)
	equip_tool("construction_hammer")
	player.global_position = b.pieces[WIP].global_position + Vector2(0, 24)


func _operations() -> void:
	_refuse_build("wood_floor_planks", false)
	_refuse_build("wood_wall_log", false)
	_refuse_build("wood_door_plank", true)
	game.session.fault = "commit"
	for opening in [true, false]:
		player.global_position = HERE
		check("toque na porta", b.toggle_open(DOOR).ok)
		check("falha mantém pendência", not ws().save_now() and ws()._master_dirty)
		b.stream.clear_views()
		b.stream.update(view, HERE, INF)
		await frames(2)
		check(
			"porta pendente e física",
			b.pieces[DOOR].is_open == opening and b.pieces[DOOR]._body.get_child(0).disabled == opening
		)
		if opening:
			player.global_position = b.stream.entries[DOOR].foot.get_center()
			check("passagem ocupada", not b.toggle_open(DOOR).ok)
	game.session.fault = ""
	check("nova tentativa", ws().save_now())
	_hammer()
	check("martelo em curso", main.worker.try_work(WIP).ok and main.worker.is_busy())
	b.stream.clear_views()
	b.stream.update(view, HERE, INF)
	main.worker._on_impact()
	check("impacto antigo ignorado", not main.worker.is_busy() and b.pieces[WIP].construction_progress == 1)
	for i in [1, 2]:
		var before: Dictionary = ws().structure_record(WIP)
		game.session.fault = "commit"
		var denied: Dictionary = b.apply_work_to_piece(WIP)
		check(
			"reversão da martelada %d" % i,
			(
				not denied.ok
				and "desfeita" in denied.reason
				and b.pieces[WIP].construction_progress == i
				and b.stream.entries[WIP].state == 1
				and ws().structure_record(WIP) == before
			),
			str(denied)
		)
		game.session.fault = ""
		check("martelada confirmada", b.apply_work_to_piece(WIP).ok)
		b.stream.clear_views()
		b.stream.update(view, HERE, INF)
		await frames(2)
	check("parede concluída", b.stream.entries[WIP].state == 2 and not b.pieces[WIP]._body.get_child(0).disabled)
	var c := _destination()
	check("destino em outro chunk", c != Vector2i.ZERO)
	var record: Dictionary = ws().structure_record(FLOOR_ID)
	record.legacy_field = "preservar"
	ws().add_structure(FLOOR_ID, record)
	game.session.fault = "commit"
	var denied: Dictionary = b.move_piece(FLOOR_ID, c, 1, true)
	check(
		"movimento recusado",
		(
			not denied.ok
			and "voltou" in denied.reason
			and ws().structure_record(FLOOR_ID) == record
			and b.grid.get_floor(c) == ""
			and b.stream.entries[FLOOR_ID].cell == ORIGIN
		),
		str(denied)
	)
	game.session.fault = ""
	check("mudança de chunk", b.move_piece(FLOOR_ID, c, 1, true).ok)
	b.stream.clear_views()
	b.stream.update(view, HERE, INF)
	check(
		"nova posição única",
		b.grid.get_floor(c) == FLOOR_ID and b.grid.get_floor(ORIGIN) == "" and b.pieces[FLOOR_ID].cell == c
	)
	game.inventory.add_item("wood_plank", 99999)
	var pending: int = game.inventory.get_pending_total()
	game.session.fault = "commit"
	denied = b.demolish(FLOOR_ID)
	check(
		"demolição desfeita",
		(
			not denied.ok
			and "Nada foi demolido" in denied.reason
			and game.inventory.get_pending_total() == pending
			and b.grid.get_floor(c) == FLOOR_ID
			and ws().has_structure(FLOOR_ID)
		)
	)
	game.session.fault = ""
	check("demolição confirmada", b.demolish(FLOOR_ID).ok)
	b.stream.clear_views()
	b.stream.update(view, HERE, INF)
	check(
		"uma devolução com inventário cheio",
		(
			not b.demolish(FLOOR_ID).ok
			and game.inventory.get_pending_total() == pending + 1
			and not ws().has_structure(FLOOR_ID)
			and not b.stream.entries.has(FLOOR_ID)
			and b.grid.get_floor(c) == ""
		)
	)
	write_json(
		SANDBOX + "refund.json", {"pending": game.inventory.get_pending_total(), "items": counts_key(owned_counts())}
	)


func _interrupt() -> void:
	game.session.stop_at = phase
	match phase:
		"before_drop":
			game.session._point(phase)
		"after_drop":
			b.stream.clear_views()
			await frames(3)
			if b.pieces.is_empty():
				game.session._point(phase)
		"partial_load":
			b.stream.clear_views()
			b.stream.update(view, HERE, 1)
			if b.stream.info().queued > 0:
				game.session._point(phase)
		"bench":
			var table: Node = b.stream.benches.workbench
			player.global_position = table.global_position + Vector2(0, 24)
			main._interact_with_structure(table, player)
			if main.hud.crafting_table_window.is_open():
				game.session._point(phase)
		"move":
			game.session.stop_at = "published"
			b.move_piece(FLOOR_ID, _destination(), 1, true)
		"demolish":
			game.session.stop_at = "commit"
			b.demolish(FLOOR_ID)
		"travel":
			world.set_process(true)
			var entry := "cave_small_entrance"
			await go_to(marker_pos("overworld", entry) + Vector2(0, 30))
			game.session.stop_at = "published"
			world.travel_through(link_by_marker(entry))
			await seconds(4.0)
	check("interrupção esperada", false)


func _refuse_build(id: String, replace: bool) -> void:
	for y in range(606, 616):
		for x in range(237, 247):
			var cell := Vector2i(x, y)
			for rot in 4:
				player.global_position = Vector2(cell * 32) + Vector2(16, 72)
				var test: Dictionary = b.can_place(id, cell, rot, false)
				if not test.ok or (test.replaces != "") != replace:
					continue
				var missing: Dictionary = b.missing_materials(id)
				for key in missing:
					game.inventory.add_item(key, missing[key])
				var original: Dictionary = ws().get_structures()
				var items := owned_counts()
				var n: int = b.stream.entries.size()
				var slot = b._slot_for(game.building_pieces.get_piece(id), cell, rot)
				game.session.fault = "commit"
				var denied: Dictionary = b.place_piece(id, cell, rot, false)
				game.session.fault = ""
				check(
					"recusada " + id,
					(
						not denied.ok
						and "Nada foi gasto" in denied.reason
						and original == ws().get_structures()
						and items == owned_counts()
					),
					str(denied)
				)
				check(
					"índice revertido " + id,
					(
						n == b.stream.entries.size()
						and b._occupant(game.building_pieces.get_piece(id), slot) == test.replaces
					)
				)
				return
	check("nenhum candidato " + id, false)


func _interaction() -> void:
	b.stream.clear_views()
	await frames(3)
	world.refresh_navigation()
	var point: Vector2 = b.stream.entries[DOOR].foot.get_center()
	var nav_cell: Vector2i = world._world_to_nav(point)
	check("porta sem cena ainda bloqueia A*", world._nav.is_point_solid(nav_cell))
	b.stream.update(view, HERE, INF)
	await frames(3)
	check("abrir libera A*", b.toggle_open(DOOR).ok and not world._nav.is_point_solid(nav_cell))
	var enemy: Node = get_nodes_in_group("enemies")[0]
	var old: Vector2 = enemy.global_position
	enemy.global_position = point
	check("slime impede fechamento", not b.toggle_open(DOOR).ok)
	enemy.global_position = old
	check("fechar repõe bloqueio", b.toggle_open(DOOR).ok and world._nav.is_point_solid(nav_cell))
	var table: Node = b.stream.benches.workbench
	player.global_position = table.global_position + Vector2(0, 22)
	game.inventory.add_item("wood_plank", 10)
	main._interact_with_structure(table, player)
	main.hud.open_recipe_book("table")
	await frames(2)
	var sticks: int = game.inventory.get_count("stick")
	var result: Dictionary = main.hud.recipe_book_window.controller.craft("sticks")
	check("livro da bancada reconstruída", result.ok and game.inventory.get_count("stick") == sticks + 4)
	player.global_position = HERE
	await frames(3)
	check(
		"afastamento fecha livro e grade",
		not main.hud.recipe_book_window.is_open() and not main.hud.is_crafting_table_open() and not player.input_locked
	)
	var bench: Node = b.stream.benches.construction_bench
	player.global_position = bench.global_position + Vector2(0, 22)
	main._interact_with_structure(bench, player)
	await frames(2)
	check(
		"catálogo da bancada reconstruída",
		main.hud.construction_window.is_open() and main.hud.construction_window.list.get_child_count() > 0
	)
	main.hud.close_all_windows()
