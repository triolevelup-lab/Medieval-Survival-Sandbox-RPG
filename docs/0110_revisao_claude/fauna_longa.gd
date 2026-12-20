extends "res://tests/world_tests.gd"
## Medição longa da revisão da 0.11.0 (Claude). Guardado em docs/0110_revisao_claude/, que a Godot ignora:
## para rodar, copie para tests/ de uma cópia da branch da fauna (ou da 0.10.8, para comparar).
## Conta quantas gerações o jogo grava sozinho, quantas vezes o arquivo mestre é reescrito e quanto ele cresce,
## com o jogador parado no início ou andando em quadrado. Na 0.10.8 (sem fauna) mede só a parte do mundo.
## Uso: godot --headless --fixed-fps 60 --path <clone> --script res://tests/fauna_longa.gd -- --test-saves
##      --phase=parado|passeio --fixture=<minutos de jogo>

var deaths_player := 0


func _run() -> void:
	await start_game()
	var sim = world.get("wildlife")
	await frames(20)
	player.died.connect(func() -> void: deaths_player += 1)
	var minutes := maxi(1, int(fixture))
	var walk := phase == "passeio"
	var st: Dictionary = ws().stats
	var c0 := int(st.get("commits", 0))
	var m0 := int(st.get("master_writes", 0))
	var u0 := int(st.get("commit_us", 0))
	var wall0 := Time.get_ticks_msec()
	var dirs := [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]
	var leg := 0
	var leg_time := 0.0
	var spawn: Vector2 = player.global_position
	print("INICIO ", JSON.stringify({"fase": phase, "minutos": minutes, "fauna": sim != null,
		"master_bytes": ws().master_bytes().size()}))
	for minute in minutes:
		for f in 3600:
			if walk:
				leg_time += 1.0 / 60.0
				if leg_time >= 30.0:
					leg_time = 0.0
					leg = (leg + 1) % 4
				player.set_touch_vector(dirs[leg])
			await physics_frame
		st = ws().stats
		var row := {"minuto": minute + 1, "commits": int(st.get("commits", 0)) - c0,
			"master_writes": int(st.get("master_writes", 0)) - m0,
			"commit_ms_total": (int(st.get("commit_us", 0)) - u0) / 1000.0,
			"master_bytes": ws().master_bytes().size(), "mortes_jogador": deaths_player,
			"dist_inicio": snappedf(player.global_position.distance_to(spawn), 1.0),
			"relogio_s": (Time.get_ticks_msec() - wall0) / 1000.0}
		if sim != null:
			var dead := 0
			var grass := 0
			var born := 0
			var alive := 0
			for uid in sim.records:
				var r: Dictionary = sim.records[uid]
				if r.get("type") == "grass":
					grass += 1
				elif r.hp <= 0:
					dead += 1
				else:
					alive += 1
				if str(uid).begins_with("born_"):
					born += 1
			row.merge({"vivos_perto": sim.live.size(), "registros": sim.records.size(), "registros_mortos": dead,
				"registros_vivos": alive, "capim": grass, "nascidos": born})
		print("MINUTO ", JSON.stringify(row))
	player.set_touch_vector(Vector2.ZERO)
	check("mediu", true)
	await finish()
