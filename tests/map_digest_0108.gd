extends "res://tests/world_tests_010.gd"
## Resumo canônico da geografia e planos originais. O executor compara com a versão de referência.
func _run() -> void:
	await start_game()
	# Exercita o retorno da superfície antes da comparação.
	for id in ["cave_large","overworld"]:
		var map: RefCounted = world.get_map_source(id)
		world._enter_map(id,world._cell_to_feet(map.spawn_tile_world()))
		await frames(3)
	for id in world._sources:
		var s: RefCounted = world.get_map_source(id)
		var box: Rect2i = s.bounds_tiles
		var meta := [id,box,s.def.world_offset,s.def.origin_pixel,s.def.map_seed,s.spawn_tile_world(),s.def.allows_building,s.def.ambient_color]
		for m in s.markers():
			meta.append([m.marker_id,m.kind,s.marker_world_tile(m),m.target_map_id,m.target_marker_id,m.clear_radius_tiles])
		for reg in s.def.regions:
			meta.append([reg.region_id,reg.rect])
		var hash_tiles := HashingContext.new()
		hash_tiles.start(HashingContext.HASH_SHA256)
		hash_tiles.update(var_to_bytes(meta))
		var row := PackedByteArray()
		row.resize((box.size.x+2)*12)
		var valid := true
		for y in range(box.position.y-1,box.end.y+1):
			var k := 0
			for x in range(box.position.x-1,box.end.x+1):
				var p := Vector2i(x,y)
				var t: int = s.terrain_at(p)
				valid = valid and t==s.terrain_at_pixel_fast(x-box.position.x,y-box.position.y)
				row[k] = t
				row[k+1] = s.biome_at(p)
				row[k+2] = roundi(s.density_at(p)*255.0)
				row[k+3] = int(s.terrain_blocks(t))
				row[k+4] = s.terrain_water_depth(t)
				row[k+5] = int(s.terrain_buildable(t))
				row[k+6] = int(s.is_tile_blocked(p))
				row[k+7] = int(s.is_tile_swimmable(p))
				row.encode_s32(k+8,s.terrain_priority(t))
				k += 12
			hash_tiles.update(row)
		check("consultas diretas e por pixel "+id,valid)
		var plan := _plan_digest(s,_chunk_area(box))
		plan.tiles = box.get_area()
		plan.map = id
		plan.cells = hash_tiles.finish().hex_encode()
		print("GEOGRAPHY ",JSON.stringify(plan))
	await finish()
