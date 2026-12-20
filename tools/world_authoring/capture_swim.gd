extends SceneTree
## 0.10.1: fotos da natação dentro do jogo (entrando, nadando, parado na água, saindo), para conferir o visual e para
## a documentação. O jogador é levado pelo joystick (set_touch_vector), igual ao toque na tela.
##
##   xvfb-run -a godot --rendering-driver opengl3 --path . --script res://tools/world_authoring/capture_swim.gd \
##       -- --test-saves --out=/pasta --lane=113,568,0,1 [--name=lago_norte] [--zoom=2.0] [--hide-ui]
##   --lane=x,y,dx,dy  tile de chão seco onde começa e direção do movimento até a água funda (uma faixa reta).
##
## Precisa de janela (xvfb-run); abre o jogo com a pasta de saves de TESTE. É uma foto do jogo no PC (Linux); não
## substitui o teste num aparelho Android.

var _done := false
var _out := ""
var _name := ""
var _player: Node2D
var _shot := 0


func _initialize() -> void:
	if not OS.get_cmdline_user_args().has("--test-saves"):
		push_error("Use -- --test-saves (abre o jogo e não deve mexer no save de verdade).")
		quit(99)
		return
	_run.call_deferred()


func _process(_d: float) -> bool:
	return _done


func _arg(arg_name: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % arg_name):
			return a.substr(arg_name.length() + 3)
	return fallback


func _save(label: String) -> void:
	await process_frame
	await process_frame
	var img: Image = root.get_viewport().get_texture().get_image()
	_shot += 1
	var path: String = "%s/%s_%02d_%s.png" % [_out, _name, _shot, label]
	img.save_png(path)
	print("[Captura] %s estado=%s submerso=%.2f anim=%s" % [path, _player.call("get_swim_state_name"),
			float(_player.call("get_submerge")), String((_player.get_node("Sprite") as AnimatedSprite2D).animation)])


## Segura o joystick em `dir` até `cond` ficar verdadeiro (ou `max_s`).
func _drive_until(dir: Vector2, cond: Callable, max_s: float) -> bool:
	_player.call("set_touch_vector", dir)
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(max_s * 1000.0):
		await physics_frame
		if bool(cond.call()):
			return true
	return false


func _run() -> void:
	get_root().get_tree().create_timer(240.0).timeout.connect(func(): quit(98))
	_out = _arg("out", "user://capturas")
	DirAccess.make_dir_recursive_absolute(_out)
	var lane: PackedStringArray = _arg("lane", "113,568,0,1").split(",")
	var start := Vector2i(int(lane[0]), int(lane[1]))
	var d := Vector2i(int(lane[2]), int(lane[3]))
	_name = _arg("name", "natacao")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	var world: Node = main.get_node("World")
	_player = world.get("player")
	var cm: Object = world.get("chunks")
	if _arg("near", "") != "":
		# --near=x,y: procura a faixa (2 tiles secos, até 3 rasos, 3 fundos) mais perto, na direção de --lane
		var nr: PackedStringArray = _arg("near", "").split(",")
		var found: Vector2i = _find_lane(world.get("current_map"), Vector2i(int(nr[0]), int(nr[1])), d, 40)
		if found.x == 999999:
			push_error("Nenhuma faixa perto de %s na direção %s." % [_arg("near", ""), d])
			quit(97)
			return
		start = found
		print("[Captura] faixa em %s direção %s" % [start, d])
	if OS.get_cmdline_user_args().has("--hide-ui"):
		for n in main.find_children("*", "CanvasLayer", true, false):
			(n as CanvasLayer).visible = false
	var zoom: float = float(_arg("zoom", "2.0"))
	var pos: Vector2 = world.call("_cell_to_feet", start)
	_player.call("teleport_to", pos)
	var cam: Camera2D = root.get_viewport().get_camera_2d()
	if cam != null:
		cam.zoom = Vector2(zoom, zoom)
		cam.reset_smoothing()
	cm.call("load_area_now", Rect2(pos - Vector2(900, 600), Vector2(1800, 1200)), pos)
	for i in 30:
		await process_frame
	var src: Object = world.get("current_map")
	var deep := start
	while int(src.call("terrain_water_depth", int(src.call("terrain_at", deep)))) != 2 and (deep - start).length() < 8:
		deep += d
	var p := _player
	# 1) chegando na margem (os pés ainda fora da água funda)
	await _drive_until(Vector2(d), func(): return p.call("feet_tile") == deep - d and _along(p.call("feet_tile"), deep - d, d) >= 0 and _frac(p, d) > 0.6, 6.0)
	_player.call("set_touch_vector", Vector2.ZERO)
	await _save("1_margem")
	# 2-3) entrando: o corpo desce e a água sobe pelas pernas
	await _drive_until(Vector2(d), func(): return int(p.get("swim_state")) == 1 and float(p.call("get_submerge")) >= 0.3, 6.0)
	_player.call("set_touch_vector", Vector2.ZERO)
	_player.set_physics_process(false)
	await _save("2_entrando")
	_player.set_physics_process(true)
	await _drive_until(Vector2(d), func(): return int(p.get("swim_state")) == 1 and float(p.call("get_submerge")) >= 0.7, 6.0)
	_player.set_physics_process(false)
	_player.call("set_touch_vector", Vector2.ZERO)
	await _save("3_entrando")
	_player.set_physics_process(true)
	# 4) nadando (braçada)
	await _drive_until(Vector2(d), func(): return int(p.get("swim_state")) == 2 and _along(p.call("feet_tile"), deep + d, d) >= 0, 6.0)
	for i in 12:
		await physics_frame
	await _save("4_nadando")
	# 5) parado na água (repouso, boiando)
	_player.call("set_touch_vector", Vector2.ZERO)
	for i in 40:
		await physics_frame
	await _save("5_parado")
	# 6) nadando de lado
	var side := Vector2(d.y, d.x)
	await _drive_until(side, func(): return false, 0.35)
	await _save("6_nadando_lado")
	await _drive_until(-side, func(): return false, 0.35)
	# 7-8) saindo: o corpo sobe aos poucos
	await _drive_until(Vector2(-d), func(): return int(p.get("swim_state")) == 3 and float(p.call("get_submerge")) <= 0.7, 8.0)
	_player.set_physics_process(false)
	_player.call("set_touch_vector", Vector2.ZERO)
	await _save("7_saindo")
	_player.set_physics_process(true)
	await _drive_until(Vector2(-d), func(): return int(p.get("swim_state")) == 3 and float(p.call("get_submerge")) <= 0.3, 8.0)
	_player.set_physics_process(false)
	_player.call("set_touch_vector", Vector2.ZERO)
	await _save("8_saindo")
	_player.set_physics_process(true)
	# 9) em terra de novo
	await _drive_until(Vector2(-d), func(): return int(p.get("swim_state")) == 0, 8.0)
	for i in 10:
		await physics_frame
	_player.call("set_touch_vector", Vector2.ZERO)
	await _save("9_terra")
	_done = true
	quit(0)


func _along(t: Vector2i, ref: Vector2i, d: Vector2i) -> int:
	return (t.x - ref.x) * d.x + (t.y - ref.y) * d.y


## Quanto os pés já andaram dentro do tile atual na direção d (0..1).
func _frac(p: Node2D, d: Vector2i) -> float:
	var f: Vector2 = (p.global_position / 32.0) - (p.global_position / 32.0).floor()
	var v: float = f.x if d.x != 0 else f.y
	return v if (d.x + d.y) > 0 else 1.0 - v


func _depth(src: Object, t: Vector2i) -> int:
	if not bool(src.call("contains_tile", t)):
		return -1
	return int(src.call("terrain_water_depth", int(src.call("terrain_at", t))))


func _find_lane(src: Object, center: Vector2i, d: Vector2i, radius: int) -> Vector2i:
	var best := Vector2i(999999, 0)
	var best_d: float = 1e9
	var perp := Vector2i(d.y, d.x)
	for y in range(center.y - radius, center.y + radius + 1):
		for x in range(center.x - radius, center.x + radius + 1):
			var st := Vector2i(x, y)
			if _depth(src, st) != 0 or _depth(src, st + d) != 0:
				continue
			var k: int = 2
			while k < 5 and _depth(src, st + d * k) == 1:
				k += 1
			var ok: bool = true
			for j in 3:
				ok = ok and _depth(src, st + d * (k + j)) == 2
			for i in k + 3:
				for e in [-1, 0, 1]:
					var t: Vector2i = st + d * i + perp * e
					ok = ok and (_depth(src, t) == 2 or not bool(src.call("is_tile_blocked", t)))
			var dist: float = Vector2(st - center).length()
			if ok and dist < best_d:
				best_d = dist
				best = st
	return best
