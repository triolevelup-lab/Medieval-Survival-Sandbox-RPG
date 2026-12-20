extends "res://tools/world_authoring/benchmark_persistencia.gd"


## Somente Linux. Mede um minuto de mudanças de interesse sem deslocar o jogador.
## Use uma cópia nova do bp_setup de 200 casas com --test-saves.
func _wchar() -> int:
	var f := FileAccess.open("/proc/self/io", FileAccess.READ)
	if f == null:
		return -1
	for line in f.get_buffer(512).get_string_from_utf8().split("\n"):
		if line.begins_with("wchar:"):
			return int(line.split(":")[1].strip_edges())
	return -1


func _run() -> void:
	await start_game()
	var spots: Array = read_json(SPOTS_PATH).get("spots", [])
	if not check("partida de 200 casas", spots.size() == 200 and ws().structure_count() == 6000):
		await finish()
		return
	world.set_process(false)
	player.set_physics_process(false)
	var b: Node = world.get_building()
	var stream = b.stream
	await seconds(1.0)
	check("sem salvamentos anteriores pendentes", game.save_now() and ws().save_now())
	var start_seq: int = game.session.current.seq
	var visits := 0
	var valid := true
	var t := Time.get_ticks_msec()
	var before := _wchar()
	while Time.get_ticks_msec() - t < 60000:
		var i := visits % spots.size()
		var pos := Vector2(spots[i][0] * 32 + 48, spots[i][1] * 32 + 48)
		stream.update(world._view_rect_at(pos), pos, INF)
		await frames(3)
		valid = valid and b.pieces.has("bp_test_h%d_0" % (i + 1))
		stream.update(world._view_rect_at(spawn_feet()), spawn_feet(), INF)
		await seconds(0.35)
		valid = valid and b.pieces.is_empty()
		visits += 1
	var after := _wchar()
	var elapsed := Time.get_ticks_msec() - t
	var generations: int = game.session.current.seq - start_seq
	check("somente trocas de cenas", valid and visits > 0 and generations == 0 and not ws().is_dirty())
	var sid: String = ws().structure_ids()[0]
	var record: Dictionary = ws().structure_record(sid)
	# Controle positivo separado da janela de leitura. O mesmo registro força serialização.
	check("controle de escrita", ws().add_structure(sid, record))
	var original := _wchar()
	var start_us := Time.get_ticks_usec()
	var ok: bool = ws().save_now()
	var total := Time.get_ticks_usec() - start_us
	var final_count := _wchar()
	check(
		"uma confirmação do mundo",
		ok and game.session.current.seq == start_seq + 1 and game.session.current.operation == "world"
	)
	check("contador disponível e sensível à gravação", before >= 0 and after >= before and final_count > original)
	print(
		"IO ",
		JSON.stringify(
			{
				"visits": visits,
				"elapsed_ms": elapsed,
				"stream_commits": generations,
				"stream_wchar": after - before,
				"control_wchar": final_count - original,
				"control_us": total,
				"commit_us": game.session.commit_usec,
				"operation": game.session.current.operation,
				"loads": stream.stats.loads,
				"unloads": stream.stats.unloads
			}
		)
	)
	await finish()
