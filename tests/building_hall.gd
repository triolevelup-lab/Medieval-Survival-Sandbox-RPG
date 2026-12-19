extends "res://tests/world_tests.gd"
## Um único conjunto de paredes com 24 cômodos de três células de largura.
const CORNER := Vector2i(239, 607)
const ROOMS := 24


func _setup_hall() -> void:
	var added := true
	for room in ROOMS:
		var records := _house_records(CORNER + Vector2i(3 * room, 0), "room%d" % room)
		for sid in records:
			var rec: Dictionary = records[sid]
			if room > 0 and rec.rotation == 1:
				continue  # aresta de oeste já registrada pelo vizinho
			if rec.rotation == 3 and rec.cell_y == CORNER.y + 1:
				rec.piece_id = "wood_door_plank"
				rec.door_state = "open" if room % 2 else "closed"
			added = ws().add_structure(sid, rec) and added
	check("651 registros sem arestas duplicadas", added and ws().structure_count() == 651 and ws().save_now())


func _walk_hall() -> void:
	world.set_process(false)
	player.set_physics_process(false)
	var b: Node = world.get_building()
	b.stream.clear_views()
	var original: Dictionary = ws().get_structures()
	var ids: Dictionary = {}
	var high := 0
	for i in 2 * ROOMS:
		var room := i if i < ROOMS else 2 * ROOMS - 1 - i
		var cell := CORNER + Vector2i(room * 3 + 1, 1)
		var pos := Vector2(cell * 32) + Vector2(16, 16)
		player.global_position = pos
		var rect: Rect2 = world._view_rect_at(pos)
		b.stream.update(rect, pos, 1500)
		for frame in 150:
			await frames(1)
			if b.stream.info().queued == 0 and b.stream.info().releasing == 0:
				break
			b.stream.update(rect, pos, 1500)
		var rid: int = b.room_id_at(cell)
		var roof: String = b.grid.get_roof(cell)
		var door: String = "bp_test_room%d_25" % room
		ids[rid] = true
		high = maxi(high, b.pieces.size())
		check(
			"cômodo %d" % room,
			(
				rid != 0
				and b.pieces.has(roof)
				and b.pieces[roof].faded
				and b.pieces.has(door)
				and b.pieces[door].is_open == (room % 2 == 1)
				and b.pieces[door]._body.get_child(0).disabled == (room % 2 == 1)
			)
		)
		var connected := true
		for sid in b.pieces:
			var piece: Node = b.pieces[sid]
			if piece.data.is_roof():
				connected = (
					connected and piece.faded and ((piece.mask & 2) != 0 or piece.cell.x == CORNER.x + 3 * ROOMS - 1)
				)
		check("máscaras até a borda do recorte", connected)
	check(
		"24 cômodos, residência parcial", ids.size() == ROOMS and high < 651 and b.stream.stats.unloads > 0, str(high)
	)
	b.stream.clear_views()
	await frames(3)
	check(
		"descarregada sem destruir a planta",
		b.autotiler._posts.is_empty() and b.grid.floors.size() == 216 and ws().get_structures() == original
	)


func _run() -> void:
	await start_game()
	if phase == "hall_setup":
		_setup_hall()
	else:
		await _walk_hall()
	await finish()
