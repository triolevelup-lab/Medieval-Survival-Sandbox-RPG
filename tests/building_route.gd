extends "res://tools/world_authoring/benchmark_persistencia.gd"
## Mesmo instrumento para a base e a versão com streaming. Rodar em cópia de bp_setup.
var times := []
var last := 0


func _tick() -> void:
	var now := Time.get_ticks_usec()
	times.append((now - last) / 1000.0)
	last = now


func sample() -> Dictionary:
	var b: Node = world.get_building()
	var result := {
		"nodes": get_node_count(),
		"objects": Performance.get_monitor(Performance.OBJECT_COUNT),
		"orphans": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		"rss": _rss_kib() * 0.001024,
		"static": OS.get_static_memory_usage() / 1e6,
		"views": get_nodes_in_group("building_pieces").size(),
		"posts": b.autotiler._posts.size(),
		"bodies": 0,
		"seq": game.session.current.seq,
		"logical": ws().structure_count()
	}
	for p in get_nodes_in_group("building_pieces"):
		result.bodies += int(p.has_node("Body"))
	if b.has_method("stream_info"):
		result.stream = b.stream_info()
	return result


func _run() -> void:
	if phase != "route":
		await super._run()
		return
	await start_game()
	await frames(30)
	var spots: Array = read_json(SPOTS_PATH).spots
	var result := {"far": sample(), "stops": []}
	last = Time.get_ticks_usec()
	process_frame.connect(_tick)
	for i in [0, 1, 2, 3, 4, 0, -1]:
		var pos := spawn_feet() if i < 0 else Vector2(spots[i][0] * 32 + 48, spots[i][1] * 32 + 48)
		var t := Time.get_ticks_usec()
		check("destino %d" % i, await go_to(pos))
		await frames(6)
		var elapsed := (Time.get_ticks_usec() - t) / 1000.0
		process_frame.disconnect(_tick)
		var stop := sample()
		stop.elapsed_ms = elapsed
		result.stops.append(stop)
		if i >= 0:
			var count := 0
			for sid in world.get_building().pieces:
				count += int(sid.begins_with("bp_test_h%d_" % (i + 1)))
			check("casa montada", count == 30, str(count))
		last = Time.get_ticks_usec()
		process_frame.connect(_tick)
	process_frame.disconnect(_tick)
	result.frames_ms = times
	print("ROUTE ", JSON.stringify(result))
	await finish()
