extends "res://tests/streaming_0106.gd"
## Dez minutos de relógio, deslocamento por teletransporte. Não é um teste de FPS.
func _run() -> void:
	await start_game()
	var bounds: Rect2i = src().bounds_tiles
	started = Time.get_ticks_usec()
	cm().chunk_loaded.connect(_arrived)
	var visits := 0
	var ok := true
	var duration := 600 if fixture.is_empty() else maxi(1,int(fixture))
	while Time.get_ticks_usec()-started < duration*1000000:
		var i := visits % 125
		var tile := bounds.position+Vector2i(32+64*(i%20),32+64*floori(i/20.0))
		var arrived := await go_to(world.call("_cell_to_feet",tile))
		await frames(3)
		visits += 1
		var info: Dictionary = ws().cache_info()
		ok = ok and arrived and not info.blocked and info.resident<=48 and ws()._recency.size()==info.resident and _duplicate_ids()==0
		if visits%10==0:
			_sample("stop%d"%visits)
		await seconds(1.3)
	_sample("end")
	check("ciclo longo com limite e IDs únicos",ok and ws().stats.evictions>0,str(visits))
	await finish()
