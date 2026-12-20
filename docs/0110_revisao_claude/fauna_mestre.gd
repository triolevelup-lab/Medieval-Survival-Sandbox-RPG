extends "res://tests/world_tests.gd"
## Revisão da 0.11.0 (Claude). Guardado em docs/0110_revisao_claude/, que a Godot ignora: para rodar,
## copie para tests/ de uma cópia da branch da fauna. Custo de reescrever o arquivo mestre quando ele guarda N
## registros de fauna. O ensaio far3000 do Codex mede a mediana de 5 gravações, mas só a primeira leva o mestre
## (as outras só gravam o personagem). Aqui o mestre fica sujo antes de CADA gravação.
## Uso: godot --headless --fixed-fps 60 --path <clone> --script res://tests/fauna_mestre.gd -- --test-saves
##      --phase=mestre --fixture=<N registros>   (na 0.10.8 só existe N=0)


func _run() -> void:
	await start_game()
	var sim = world.get("wildlife")
	await frames(20)
	var n := int(fixture)
	if sim != null:
		sim.set_physics_process(false)
		for a in sim.live.values():
			sim.despawn(a)
		sim.pending.clear()
		await frames(4)
		var base: Vector2 = player.global_position
		for i in n:
			var id := "far" + str(i)
			var pos := base + Vector2(2400 + 32 * (i % 50), 32 * floori(i / 50.0))
			var row := {"type": "sheep", "young": false, "hp": 10, "x": pos.x, "y": pos.y,
				"parent": "", "tie": "", "anchor": "", "ax": 0, "ay": 0, "ko": 0, "trust": 0, "calm": 0,
				"mounted": false, "saddle": false, "reins": false}
			sim.records[id] = row
			sim._index(id, row)
			ws().wildlife_update(sim.map, id, row)
	ws().commit_action("preparo")
	var mestre := []
	var so_personagem := []
	for k in 9:
		# mestre sujo: na 0.11.0 por um registro que se moveu; na 0.10.8 pela mesma marcação interna
		if sim != null and n > 0:
			var r: Dictionary = sim.records["far0"].duplicate()
			r.x += 1.0
			sim.records["far0"] = r
			ws().wildlife_update(sim.map, "far0", r)
		else:
			ws().set("_master_dirty", true)
		var t := Time.get_ticks_usec()
		var ok: bool = ws().commit_action("mestre")
		mestre.append((Time.get_ticks_usec() - t) / 1000.0)
		t = Time.get_ticks_usec()
		var ok2: bool = ws().commit_action("personagem")
		so_personagem.append((Time.get_ticks_usec() - t) / 1000.0)
		check("gravou", ok and ok2)
	mestre.sort()
	so_personagem.sort()
	print("MESTRE ", JSON.stringify({"registros": n, "master_bytes": ws().master_bytes().size(),
		"mestre_ms_mediana": mestre[4], "mestre_ms_min": mestre[0], "mestre_ms_max": mestre[8],
		"personagem_ms_mediana": so_personagem[4], "rss_mb": _rss()}))
	await finish()


func _rss() -> float:
	var f := FileAccess.open("/proc/self/status", FileAccess.READ)
	while f and not f.eof_reached():
		var line := f.get_line()
		if line.begins_with("VmRSS:"):
			return float(line.split(":", false)[1].strip_edges().split(" ")[0]) * 1024.0 / 1e6
	return -1.0
