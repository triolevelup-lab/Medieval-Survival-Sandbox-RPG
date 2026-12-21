extends "res://tests/wildlife_tests.gd"
## Rodar num XDG novo com --fixed-fps 60 -- --test-saves --phase=mobile.
## Com OpenGL e FAUNA_OUT apontando para uma pasta externa, guarda as capturas.
const RESOLUTIONS := [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2400, 1080)]
var controls
var hud
var horse
var attacks := 0
var screen := ""
var safe: Rect2
var output := OS.get_environment("FAUNA_OUT")


func _run() -> void:
	await start_game()
	sim = world.wildlife
	if not check("simulação inicializada", sim != null):
		await finish()
		return
	inv = game.inventory
	hud = main.hud
	controls = main.fauna_actions
	hud.attack_pressed.connect(func(): attacks += 1)
	await frames(24)
	for item in ["wooden_club", "padded_tunic"]:
		inv.add_item(item, 1)
		check("equipa " + item, game.equip_item(inv_index(item)))
	inv.add_item("rope", 1)
	var origin := player.global_position
	for size in RESOLUTIONS:
		screen = "%dx%d" % [size.x, size.y]
		root.size = size
		await frames(4)
		# Recortes assimétricos de aparelho, em pixels da tela. Não simulam o sistema Android.
		var full := root.get_visible_rect()
		safe = full.grow_individual(-24, -5, -16, -8)
		controls.fit_hud(root.get_screen_transform() * safe)
		await frames(3)
		print("TELA ", screen, " janela ", root.size, " viewport ", full, " seguro ", safe)
		check("dimensão da janela " + screen, root.size == size)
		check("área protegida", hud.get_node("Root").get_global_rect().is_equal_approx(safe))
		player.global_position = origin
		if not _place_horse(origin):
			break
		await frames(4)
		await _capture_by_touch()
		if failures > 0:
			break
		await _ride_by_touch()
		if failures > 0:
			break
		sim.despawn(horse)
		await frames(3)
	await finish()


func _place_horse(origin: Vector2) -> bool:
	for radius in range(0, 250, 24):
		for i in 12:
			var point := origin + Vector2.RIGHT.rotated(i * TAU / 12) * radius
			if not sim.viable(point, 52) or not sim.create("mobile_" + screen, "horse", point):
				continue
			horse = sim.live["mobile_" + screen]
			# Só preparamos uma clareira e a vida antes do golpe decisivo.
			horse.row.hp = ceili(horse.max_health * .5) + 1
			horse.rethink = 180.0
			horse.facing = Vector2.LEFT
			horse.pose()
			player.global_position = point - Vector2(38, 0)
			return check("cavalo em terreno livre", true)
	return check("cavalo em terreno livre", false)


func _finger(point: Vector2, down: bool, index := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = root.get_final_transform() * point
	e.pressed = down
	root.push_input(e)


func _drag(point: Vector2, index := 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = root.get_final_transform() * point
	root.push_input(e)


func _tap(point: Vector2, index := 0) -> void:
	_finger(point, true, index)
	await frames(1)
	_finger(point, false, index)
	await frames(2)


func _select() -> void:
	var center: Vector2 = horse.global_position + horse.origin + horse.region.size * .25
	await _tap(root.get_canvas_transform() * center)
	check("seleção no cenário", player.target == horse and horse.selected)


func _expect(verb: String, slot := 0) -> bool:
	if not check("prioridade " + verb, controls.panel.visible and controls.actions.find(verb) == slot, str(controls.actions)):
		return false
	var button: Button = controls.buttons[slot]
	var rect := button.get_global_rect()
	var touch = hud.touch
	var fits: bool = button.is_visible_in_tree() and safe.encloses(rect)
	for other in controls.buttons:
		if other != button and other.is_visible_in_tree() and rect.intersects(other.get_global_rect()):
			fits = false
	for other in [touch.joy_base, touch.attack_button, hud.inventory_button, hud.character_button]:
		var hit: Rect2 = other.get_global_rect()
		fits = fits and safe.encloses(hit) and not rect.intersects(hit)
		var center := hit.get_center()
		var scale: float = touch.ATTACK_HIT_SCALE if other == touch.attack_button else touch.JOYSTICK_HIT_SCALE
		if other == touch.joy_base or other == touch.attack_button:
			fits = fits and center.distance_to(center.clamp(rect.position, rect.end)) > hit.size.x * .5 * scale
	var pixels := root.get_final_transform() * rect
	return check("área livre " + verb, fits and hud.ui_touch.is_over_ui(rect.get_center()), str(pixels))


func _press_action(verb: String, slot := 0, index := 0) -> void:
	if _expect(verb, slot):
		var before := attacks
		await _tap(controls.buttons[slot].get_global_rect().get_center(), index)
		check(verb + " sem ataque", before == attacks)


func _shot(label: String) -> void:
	if DisplayServer.get_name() == "headless" or output.is_empty():
		return
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	check("captura " + label, img.get_size() == root.size and img.save_png(output.path_join(screen + "_" + label + ".png")) == OK)


func _wait_physics(done: Callable, max_seconds: float) -> bool:
	# O relógio da simulação e os eventos de física continuam durante a espera.
	# Evita desenhar milhares de quadros idênticos em renderização por software.
	var rendering := RenderingServer.is_render_loop_enabled()
	RenderingServer.set_render_loop_enabled(false)
	for i in ceili(max_seconds * Engine.physics_ticks_per_second):
		if done.call():
			break
		await physics_frame
	RenderingServer.set_render_loop_enabled(rendering)
	await frames(3)
	return done.call()


func _capture_by_touch() -> void:
	await _select()
	var before := attacks
	await _tap(hud.touch.attack_button.get_global_rect().get_center())
	if not check("porrete pelo ataque", attacks == before + 1 and horse.row.ko > 0):
		return
	await _shot("amarrar")
	await _press_action("AMARRAR")
	check("uma corda consumida", sim.lead == horse.uid and inv.get_count("rope") == 0)
	check("aguarda acordar", not controls.actions.has("ACALMAR") and await _wait_physics(func(): return horse.row.ko <= 0 and horse.mode != "recover", 33))
	await _shot("acalmar")
	for i in 3:
		await _press_action("ACALMAR")
		check("confiança %d" % (i + 1), horse.row.trust == i + 1)
		if i < 2:
			await _press_action("ACALMAR")
			check("toque no intervalo não conta", horse.row.trust == i + 1)
			check("espera de cinco segundos", await _wait_physics(func(): return horse.row.calm <= 0, 6))
	await _shot("desamarrar")
	await _press_action("DESAMARRAR")
	check("solto com corda de volta", sim.lead == "" and horse.row.tie == "" and inv.get_count("rope") == 1)


func _transition(label: String) -> void:
	check(label + " iniciada", player.has_node("RiderTransition"))
	for i in 3:
		await seconds(.10)
		await _shot("%s_%d" % [label, i])
	await seconds(.22)
	check(label + " concluída", not player.has_node("RiderTransition"))


func _turns() -> void:
	var joy: Vector2 = hud.touch.joy_base.get_global_rect().get_center()
	_finger(joy, true)
	for i in 8:
		var facing := Vector2.DOWN.rotated(-i * TAU / 8)
		_drag(joy + facing * hud.touch.KNOB_TRAVEL * .5)
		for j in 10:
			await physics_frame
		check("giro montado %d" % i, horse.facing.dot(facing) > .98, str(horse.facing))
		if screen == "1280x720":
			await _shot("giro_%d" % i)
	_finger(joy, false)
	await seconds(.17)


func _ride_by_touch() -> void:
	await _select()
	if not _expect("MONTAR"):
		return
	var mount_button: Vector2 = controls.buttons[0].get_global_rect().get_center()
	_finger(mount_button, true)
	await _tap(root.get_visible_rect().get_center() + Vector2(-85, 80), 1)
	_finger(mount_button, false)
	check("troca de alvo cancela toque", sim.mount == "" and player.target == null)
	await _select()
	await _tap(hud.inventory_button.get_global_rect().get_center())
	check("janela suspende ações", hud.any_window_open() and not controls.panel.visible)
	await _tap(hud.inventory_button.get_global_rect().get_center())
	await _shot("montar")
	await _press_action("SELA", 1)
	check("sela ausente é opcional", not horse.row.saddle and sim.mount == "")
	await _press_action("MONTAR")
	if not check("montado sem equipamento", sim.mount == horse.uid and not horse.row.saddle and not horse.row.reins):
		return
	await _transition("subida")
	await _shot("sem_arreios")
	await _press_action("DESMONTAR")
	await _transition("descida")
	check("desmontou", sim.mount == "" and player.sprite.visible)
	await _select()
	for pair in [["horse_saddle", "SELA", 1], ["horse_reins", "RÉDEAS", 2]]:
		inv.add_item(pair[0], 1)
		await _press_action(pair[1], pair[2])
		check("equipou " + pair[1], inv.get_count(pair[0]) == 0 and sim.mount == "", str([player.global_position.distance_to(horse.global_position), horse.mode]))
	await _press_action("MONTAR")
	await seconds(.55)
	check("montado com armadura e arreios", horse.row.mounted and horse.row.saddle and horse.row.reins and player.sprite.get_node("ArmorLayer").visible)
	await _shot("desmontar")
	await _turns()
	var start: Vector2 = horse.global_position
	var joy: Vector2 = hud.touch.joy_base.get_global_rect().get_center()
	_finger(joy, true)
	for pair in [["walk", .5], ["trot", .83], ["gallop", 1.0]]:
		var delta: Vector2 = Vector2(1, 1).normalized() * hud.touch.KNOB_TRAVEL * pair[1]
		_drag(joy + delta)
		for i in 10:
			await physics_frame
		check("joystick " + pair[0], horse.mode == pair[0] and horse.facing.x > .5 and horse.facing.y > .5, str([horse.mode, horse.facing]))
		await _shot(pair[0])
	check("deslocamento diagonal", horse.global_position.x > start.x and horse.global_position.y > start.y and player.global_position == horse.global_position)
	await _press_action("DESMONTAR", 0, 1)
	_finger(joy, false)
	await seconds(.55)
	check("dois dedos e saída segura", sim.mount == "" and not horse.row.mounted and player.sprite.visible and hud.touch._vector == Vector2.ZERO)
	await _select()
	await _press_action("SELA", 1)
	await _press_action("RÉDEAS", 2)
	check("retirada dos dois arreios", not horse.row.saddle and not horse.row.reins and inv.get_count("horse_saddle") == 1 and inv.get_count("horse_reins") == 1)
	inv.remove_item("horse_saddle", 1)
	inv.remove_item("horse_reins", 1)
