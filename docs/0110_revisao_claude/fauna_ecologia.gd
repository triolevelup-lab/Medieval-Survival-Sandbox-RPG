extends "res://tests/world_tests.gd"
## Revisão da 0.11.0 (Claude). Guardado em docs/0110_revisao_claude/, que a Godot ignora: para rodar,
## copie para tests/ de uma cópia da branch da fauna. O jogador fica parado numa floresta (sem morrer: a vida é
## reposta a cada quadro) e o jogo corre <fixture> minutos. Mostra como a população perto dele muda: mortes por
## predadores, nascimentos e quantos animais vivos restam. Animal morto nunca volta a nascer no mesmo lugar.
## Uso: godot --headless --fixed-fps 60 --path <clone> --script res://tests/fauna_ecologia.gd -- --test-saves
##      --phase=<floresta|planicie> --fixture=<minutos>


func _run() -> void:
	await start_game()
	var sim = world.wildlife
	await frames(20)
	var src = world.get_map_source("overworld")
	var want: Array = ["dense_forest", "temperate_forest"] if phase == "floresta" else ["plains"]
	var spot := Vector2i.ZERO
	var rng := RandomNumberGenerator.new()
	rng.seed = 110
	for i in 20000:
		var t: Vector2i = src.bounds_tiles.position + Vector2i(rng.randi_range(0, src.bounds_tiles.size.x - 1), rng.randi_range(0, src.bounds_tiles.size.y - 1))
		if sim.biome_at(src, t) in want and t.distance_to(sim._ancestor) > 60 and t.distance_to(src.spawn_tile_world()) > 60 \
				and src.blocked_rects(Rect2i(t - Vector2i(2, 2), Vector2i(5, 5))).is_empty():
			spot = t
			break
	if not check("achou o lugar", spot != Vector2i.ZERO):
		await finish()
		return
	world._enter_map("overworld", Vector2(spot) * 32 + Vector2(16, 16))
	await frames(30)
	var c0 := int(ws().stats.get("commits", 0))
	var minutes := maxi(10, int(fixture))
	print("LUGAR ", spot, " bioma ", sim.biome_at(src, spot))
	for m in minutes:
		for f in 3600:
			player.health = player.max_health
			await physics_frame
		if (m + 1) % 10 == 0:
			var kinds := {}
			var animals := 0
			var monsters := 0
			for a in sim.live.values():
				if a.is_dead:
					continue
				if a.profile.category == "monster":
					monsters += 1
				else:
					animals += 1
				kinds[a.row.type] = int(kinds.get(a.row.type, 0)) + 1
			var dead := 0
			var born := 0
			for uid in sim.records:
				var r: Dictionary = sim.records[uid]
				if r.get("type") != "grass" and r.hp <= 0:
					dead += 1
				if str(uid).begins_with("born_"):
					born += 1
			print("ECO ", JSON.stringify({"minuto": m + 1, "animais_vivos": animals, "monstros_vivos": monsters,
				"mortos_registrados": dead, "nascidos": born, "registros": sim.records.size(),
				"commits": int(ws().stats.get("commits", 0)) - c0, "master_bytes": ws().master_bytes().size(),
				"especies": kinds}))
	check("mediu", true)
	await finish()
