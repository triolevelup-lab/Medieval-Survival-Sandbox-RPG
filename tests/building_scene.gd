extends "res://tests/world_tests.gd"
## O mesmo mundo artificial nas duas versões. A casa ocupa quatro chunks.
const ORIGIN := Vector2i(239, 607)
const HERE := Vector2(7696, 19472)


func _setup_scene() -> void:
	var records := _house_records(ORIGIN, "wood")
	var stone := _house_records(ORIGIN + Vector2i(6, 0), "stone")
	for rec in stone.values():
		rec.material_type = "stone"
		rec.piece_id = {
			"wood_wall_log": "stone_wall_blocks",
			"wood_roof_shingles": "stone_roof_tiles",
			"wood_floor_planks": "stone_floor_bricks"
		}[rec.piece_id]
	records.merge(stone)
	for tag in ["wood", "stone"]:
		for i in [18, 19, 20, 21]:
			var rec: Dictionary = records["bp_test_%s_%d" % [tag, i]]
			if i < 20:
				rec.piece_id = "wood_door_plank" if tag == "wood" else "stone_door_arch"
				rec.door_state = "open" if i == 19 else "closed"
				rec.mirror = i == 19
			else:
				rec.piece_id = "wood_window_lattice" if tag == "wood" else "stone_window_square"
				rec.window_state = "open" if i == 21 else "closed"
	for id in ["wood_pillar", "wood_beam", "wood_wall_log", "wood_wall_timber"]:
		var rec: Dictionary = records.bp_test_wood_18.duplicate()
		rec.structure_id = id
		rec.piece_id = id
		rec.erase("door_state")
		rec.cell_y += 5
		rec.cell_x += int(id == "wood_wall_log") + 2 * int(id == "wood_wall_timber")
		rec.y = rec.cell_y * 32
		rec.x = rec.cell_x * 32
		rec.rotation = 2
		if id == "wood_wall_log":
			rec.construction_state = "UNDER_CONSTRUCTION"
			rec.construction_progress = 1
			rec.construction_hits_required = 3
		records[id] = rec
	for id in ["construction_bench", "workbench"]:
		records[id] = {
			"type": id, "item_id": id, "x": HERE.x + 100, "y": HERE.y + 72 * int(id == "workbench"), "placed_at": 1
		}
	for sid in records:
		check("registro " + sid, ws().add_structure(sid, records[sid]))
	check("partida de referência", ws().commit_action("fixture"))


func _render() -> void:
	world.set_process(false)
	player.set_physics_process(false)
	main.get_node("HUD").hide()
	for i in cm().tiles.tileset.get_source_count():
		var set_tiles: TileSet = cm().tiles.tileset
		var atlas := set_tiles.get_source(set_tiles.get_source_id(i)) as TileSetAtlasSource
		for j in atlas.get_tiles_count():
			var tile := atlas.get_tile_id(j)
			if atlas.get_tile_animation_frames_count(tile) > 1:
				atlas.set_tile_animation_speed(tile, 0.000001)
	for offset in [Vector2(80, 110), Vector2.ZERO, Vector2(192, 0), Vector2(80, 110)]:
		world.call("_enter_map", "overworld", HERE + offset)
		player.hide()
		for enemy in get_nodes_in_group("enemies"):
			enemy.hide()
		for sprite in root.find_children("*", "AnimatedSprite2D", true, false):
			sprite.pause()
			if not sprite.get_parent().is_in_group("building_pieces"):
				sprite.frame = 0
		await seconds(0.5)
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var hash_ctx := HashingContext.new()
		hash_ctx.start(HashingContext.HASH_SHA256)
		hash_ctx.update(image.get_data())
		print("PIXELS ", offset, " ", image.get_size(), " ", hash_ctx.finish().hex_encode())
		check(
			"cenas completas",
			(
				get_nodes_in_group("building_pieces").size() == 64
				and get_nodes_in_group("structures").size() == 2
				and not image.is_empty()
			)
		)
		image.save_png(SANDBOX + "scene%d.png" % passes)


func _run() -> void:
	await start_game()
	if phase == "populate":
		_setup_scene()
	elif phase == "render":
		await _render()
	await finish()
