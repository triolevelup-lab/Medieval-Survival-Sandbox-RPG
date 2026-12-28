extends SceneTree
## Ensaio isolado. Defina AVATAR_OUT como diretório de saída e rode com tela.
const Avatar = preload("res://bruma/avatar.gd")
var out := OS.get_environment("AVATAR_OUT")
var figures: Array[Node2D] = []
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _place(look: Dictionary, feet: Vector2, zoom: float, angle: float, walk := 0.0, phase := 0.0) -> void:
	var avatar := Avatar.new()
	avatar.position = feet
	avatar.scale = Vector2.ONE * zoom
	look.classic = 0
	avatar.setup(look)
	avatar.angle = angle
	avatar.motion = walk
	avatar.stride = phase
	root.add_child(avatar)
	figures.append(avatar)

func _capture(label: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image.save_png(out.path_join(label + ".png")) != OK:
		failures += 1
	for item in figures:
		item.queue_free()
	figures.clear()

func _run() -> void:
	if out.is_empty() or DisplayServer.get_name() == "headless":
		printerr("Use uma tela e defina AVATAR_OUT para as provas de avatar.")
		quit(1)
		return
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1440, 960)
	var bg := ColorRect.new()
	bg.color = Color("829b91")
	bg.size = Vector2(1440, 960)
	root.add_child(bg)
	for row in 3:
		for i in 8:
			var data := Avatar.defaults()
			if row == 1:
				data.merge({"body":1,"hair":3,"hair_color":4,"glasses":3,"top":17,"top_color":2,"bottom":14,"bottom_color":3}, true)
			_place(data, Vector2(90 + 180 * i, 313 + 320 * row), 4 if row < 2 else 1, i * PI / 4.0)
	await _capture("giro")
	for part in ["top", "bottom"]:
		for i in 20:
			var data := Avatar.defaults()
			data[part] = i
			data.top_color = 1
			data.bottom_color = 2
			data.hair = 2
			if part == "bottom":
				data.top = 1
			_place(data, Vector2(72 + 144 * (i % 10), 455 + 470 * floori(i / 10.0)), 5, 0.0)
		await _capture(part)
	for i in Avatar.HAIR.size():
		for j in 2:
			var data := Avatar.defaults()
			data.hair = i
			data.hair_color = i % Avatar.HAIR_COLORS.size()
			data.body = i % 2
			data.glasses = i % Avatar.GLASSES.size()
			data.skin = i % Avatar.SKINS.size()
			data.height = 115 if i % 2 else 85
			data.weight = 75 if i % 2 else 135
			_place(data, Vector2(60 + 120 * i, 450 + 470 * j), 4, 0.4 if not j else 2.6)
	await _capture("penteados")
	for i in 8:
		for j in 3:
			_place(Avatar.defaults(), Vector2(90 + 180 * i, 313 + 320 * j), 4, j * PI / 4.0, 1.0, i * PI / 4.0)
	await _capture("marcha")
	var actor := Avatar.new()
	for i in 60:
		actor.tick(1.0 / 60, Vector2.RIGHT * 120)
	if absf(actor.angle - PI / 2.0) > 0.01 or actor.motion < 0.99:
		failures += 1
	for i in 60:
		actor.tick(1.0 / 60, Vector2.ZERO)
	if actor.motion > 0.01 or absf(actor.angle - PI / 2.0) > 0.01:
		failures += 1
	for i in 60:
		actor.tick(1.0 / 60, Vector2.ZERO, true)
	if absf(actor.angle - PI / 2.0) < 0.5:
		failures += 1
	actor.free()
	print("Avatar. 112 poses, orientação, repouso e giro. Falhas ", failures)
	quit(1 if failures else 0)
