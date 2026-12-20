extends "res://tests/map_route_0108.gd"
## Reutiliza o controle de toque do jogo e o minimapa real do F3.
func _run() -> void:
	await start_game()
	await frames(24)
	if phase in ["debug","toggle"]:
		var overlay: Node = world.debug_overlay
		var stages_list := []
		var states := [false,true,false,true,false]
		if phase=="toggle":
			for i in 18:
				states.append_array([true,false])
		for active in states:
			overlay.set_enabled(active)
			await frames(4 if phase=="toggle" else 12)
			await RenderingServer.frame_post_draw
			var tex: Texture2D = overlay._minimap.texture
			stages_list.append([active,rss(),OS.get_static_memory_usage(),Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED),tex!=null])
			if active:
				check("minimapa completo",tex!=null and tex.get_size()==Vector2(1280,1024))
		print("MINIMAP ",JSON.stringify(stages_list))
	else:
		var initial: Vector2 = player.global_position
		var visited := {}
		var pending := 0
		var moved := 0.0
		var build: int = cm().stats.build_us
		last = Time.get_ticks_usec()
		process_frame.connect(_tick)
		for dir in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
			player.set_touch_vector(dir)
			for i in 80:
				await physics_frame
				visited[cm().chunk_of_pos(player.global_position)] = true
				moved = maxf(moved,initial.distance_to(player.global_position))
				pending = maxi(pending,cm().pending_count())
		player.set_touch_vector(Vector2.ZERO)
		process_frame.disconnect(_tick)
		print("WALK ",JSON.stringify({"frames":times,"chunks":visited.size(),"pending":pending,"build_us":cm().stats.build_us-build}))
		check("movimento real",not times.is_empty() and moved>32.0)
	await finish()
