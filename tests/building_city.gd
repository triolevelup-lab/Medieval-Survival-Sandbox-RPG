extends "res://tests/building_route.gd"
## Ruas com 200 casas de 30 peças. A primeira está em uma fronteira dupla.
const CORNER := Vector2i(239, 607)


func _run() -> void:
	await start_game()
	if phase == "city_setup":
		var valid := true
		for y in range(-5, 5):
			for x in range(-10, 10):
				var records := _house_records(CORNER + Vector2i(x, y) * 5, "city%d_%d" % [x, y])
				for sid in records:
					valid = ws().add_structure(sid, records[sid]) and valid
		check("cidade", valid and ws().structure_count() == 6000 and ws().save_now())
	else:
		var b: Node = world.get_building()
		var inside := Vector2(CORNER * 32) + Vector2(48, 48)
		player.teleport_to(inside)
		await go_to(inside)
		await frames(150)
		check("centro montado", b.pieces.has("bp_test_city0_0_0") and b.pieces.bp_test_city0_0_1.faded)
		var before := sample()
		last = Time.get_ticks_usec()
		process_frame.connect(_tick)
		var visited: Dictionary = {}
		var blocked := true
		for j in 6:
			player.set_touch_vector(Vector2.RIGHT if j % 2 == 0 else Vector2.LEFT)
			for i in 70:
				await physics_frame
				visited[cm().chunk_of_pos(player.global_position)] = true
				blocked = blocked and absf(player.global_position.x - inside.x) < 48.0
		player.set_touch_vector(Vector2.ZERO)
		process_frame.disconnect(_tick)
		check(
			"joystick cruza a fronteira, paredes seguram o personagem",
			visited.size() >= 2 and blocked,
			str([player.global_position, visited])
		)
		var after := sample()
		check("sem instância duplicada", after.views == b.pieces.size() and after.logical == 6000)
		print("CITY ", JSON.stringify({"before": before, "after": after, "frames_ms": times}))
	await finish()
