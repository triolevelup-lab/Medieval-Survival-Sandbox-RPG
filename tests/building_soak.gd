extends "res://tests/building_route.gd"


## Em uma cópia de bp_setup, --fixture=600 para dez minutos de relógio.
func _run() -> void:
	await start_game()
	var spots: Array = read_json(SPOTS_PATH).spots
	var b: Node = world.get_building()
	var n := 0
	var start := Time.get_ticks_msec()
	var valid := true
	var peak := 0
	var last_sample := 0
	while Time.get_ticks_msec() - start < maxi(1, int(fixture)) * 1000:
		var k := (n / 2) % spots.size()
		var far := n % 2 == 1
		var pos := spawn_feet() if far else Vector2(spots[k][0] * 32 + 48, spots[k][1] * 32 + 48)
		var arrived := await go_to(pos)
		await seconds(0.8)
		var count: int = b.pieces.size()
		peak = maxi(peak, count)
		valid = (
			valid
			and arrived
			and count == get_nodes_in_group("building_pieces").size()
			and ws().structure_count() == spots.size() * 30
		)
		valid = valid and ws().loaded_region_count() <= 48 and game.session.blocked.is_empty()
		valid = (
			valid and (count == 0 and b.autotiler._posts.is_empty() if far else b.pieces.has("bp_test_h%d_0" % (k + 1)))
		)
		n += 1
		if n == 2 or (far and Time.get_ticks_msec() - last_sample >= 10000):
			last_sample = Time.get_ticks_msec()
			print("SOAK ", n, " ", last_sample - start, " ", ws().loaded_region_count(), " ", JSON.stringify(sample()))
		if not valid:
			break
	check("residência, registros e cache", valid and n >= 2, str([n, peak, Time.get_ticks_msec() - start]))
	await finish()
