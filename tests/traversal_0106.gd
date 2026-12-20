extends "res://tests/world_tests_0104.gd"
## Entrada pelo joystick, física a 60 Hz. O mapa determina o corredor aquático.
func _run() -> void:
	await start_game()
	var longest := 0
	var from := Vector2i.ZERO
	for y in range(525,626):
		var run := 0
		for x in range(45,196):
			if world.water_depth_at(Vector2i(x,y))>0:
				run += 1
				if run>longest:
					longest = run
					from = Vector2i(x-run+1,y)
			else:
				run = 0
	print("CORRIDOR ",from," ",longest)
	var pos := Vector2(from*32)+Vector2(48,16)
	player.teleport_to(pos)
	await go_to(pos)
	await frames(25)
	var chunks := {}
	var gaps := 0
	var peak := 0
	var stop := mini(longest-3,44)*32
	player.set_touch_vector(Vector2.RIGHT)
	for i in 1500:
		await physics_frame
		chunks[cm().chunk_of_pos(player.global_position)] = true
		for c in cm().chunks_in_px(world.call("_view_rect")):
			if not cm().is_loaded(c):
				gaps += 1
		peak = maxi(peak,cm().pending_count())
		if player.global_position.x-pos.x>=stop:
			break
	player.set_touch_vector(Vector2.ZERO)
	print("CROSS ",pos," ",player.global_position," ",chunks.keys()," gaps=",gaps," pending_peak=",peak)
	check("cruzou duas fronteiras pelo joystick",chunks.size()>=3)
	check("todos os chunks visíveis prontos durante travessia",gaps==0)
	await finish()
