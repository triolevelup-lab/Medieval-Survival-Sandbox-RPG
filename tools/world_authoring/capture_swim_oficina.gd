extends SceneTree
## Natação própria (animações exportadas da Oficina de personagens): fotos do jogo RODANDO (com janela), o jogador
## levado pelo joystick (set_touch_vector), igual ao toque na tela. Para a documentação e para conferir o visual.
##
##   xvfb-run -a godot --rendering-driver opengl3 --path . --script res://tools/world_authoring/capture_swim_oficina.gd \
##       -- --test-saves --out=/pasta --name=lago [--mode=margem|aberta] [--lane=113,568,0,1] [--near=x,y]
##          [--terrain=deep_water] [--equip=padded_tunic,simple_sword] [--zoom=2.0]
##   --mode=margem  anda da margem (--lane=x,y,dx,dy) para a água funda: terra, entrando, nadando nas 4 direções,
##                  boiando, troca de direção, saindo e terra de novo, mais uma foto aberta (zoom 1)
##   --mode=aberta  aparece em água funda aberta do terreno --terrain perto de --near: em terra ao lado (se houver),
##                  nadando para baixo e para a direita, boiando, mais uma foto aberta
##   --equip        itens equipados antes das fotos (o resto é tirado); vazio = nada equipado
## Ao lado de cada PNG vai um .json com estado, animação, quadro, equipamentos e onde o jogador está na imagem.
## É o jogo no PC (Linux, OpenGL, xvfb); não substitui o teste num aparelho Android.

var _done := false
var _out := ""
var _name := ""
var _shot := 0
var _main: Node
var _world: Node
var _game: Node
var _player: CharacterBody2D
var _spr: AnimatedSprite2D
var _cam: Camera2D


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


## Foto: congela o movimento e a animação no quadro atual, salva a tela e um .json com o que está acontecendo.
func _save(label: String, zoom: float = -1.0) -> void:
	var old_zoom: Vector2 = _cam.zoom
	if zoom > 0.0:
		_cam.zoom = Vector2(zoom, zoom)
		_cam.reset_smoothing()
	_player.set_physics_process(false)
	_spr.pause()
	_cam.reset_smoothing()
	for i in 3:
		await process_frame
	var img: Image = root.get_viewport().get_texture().get_image()
	_shot += 1
	var base: String = "%s/%s_%02d_%s" % [_out, _name, _shot, label]
	img.save_png(base + ".png")
	var at: Vector2 = root.get_final_transform() * _player.get_global_transform_with_canvas().origin
	var armor: AnimatedSprite2D = _spr.get_node("ArmorLayer")
	var info := {
		"arquivo": base.get_file() + ".png", "estado": _player.call("get_swim_state_name"),
		"submerso": snappedf(float(_player.call("get_submerge")), 0.01), "animacao": String(_spr.animation), "quadro": _spr.frame,
		"pes_na_imagem": [roundi(at.x), roundi(at.y)], "zoom": _cam.zoom.x, "imagem": [img.get_width(), img.get_height()],
		"armadura": str(_game.equipment.get_equipped_id("armor")), "arma": str(_game.equipment.get_equipped_id("weapon")),
		"ferramenta": str(_game.equipment.get_equipped_id("tool")),
		"camada_armadura": {"visivel": armor.visible, "animacao": String(armor.animation), "quadro": armor.frame},
		"arma_visivel": (_spr.get_node("WeaponLayer") as CanvasItem).visible,
		"afundar_local": float((_spr.material as ShaderMaterial).get_shader_parameter("sink_local")),
		"linha_da_agua_local": float((_spr.material as ShaderMaterial).get_shader_parameter("water_line")),
		"tile_dos_pes": str(_player.call("feet_tile")),
	}
	var f := FileAccess.open(base + ".json", FileAccess.WRITE)
	f.store_string(JSON.stringify(info, " "))
	f.close()
	print("[Captura] %s.png %s submerso=%.2f %s quadro %d armadura=%s (%s)" % [base, info["estado"], info["submerso"], info["animacao"],
			info["quadro"], info["armadura"], "visível" if armor.visible else "escondida"])
	_spr.play()
	_player.set_physics_process(true)
	if zoom > 0.0:
		_cam.zoom = old_zoom
		_cam.reset_smoothing()
		for i in 3:
			await process_frame


## Segura o joystick em `dir` até `cond` ficar verdadeiro (ou `max_s`).
func _drive_until(dir: Vector2, cond: Callable, max_s: float) -> bool:
	_player.call("set_touch_vector", dir)
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(max_s * 1000.0):
		await physics_frame
		if bool(cond.call()):
			return true
	return false


## Segura `dir` por `secs` e, se pedido, espera o quadro `frame` da braçada (foto sempre no mesmo ponto do ciclo).
## Na espera o movimento fica parado (a animação continua tocando normalmente): assim o jogador não atravessa um rio
## estreito só para esperar o quadro. A foto mostra o quadro exatamente como o jogo desenha nadando.
func _hold(dir: Vector2, secs: float, frame: int = -1) -> void:
	await _drive_until(dir, func(): return false, secs)
	if frame >= 0:
		_player.set_physics_process(false)
		var t0: int = Time.get_ticks_msec()
		while _spr.frame != frame and Time.get_ticks_msec() - t0 < 1500:
			await process_frame
		_player.set_physics_process(true)


func _equip(list: PackedStringArray) -> void:
	for slot in ["armor", "weapon", "tool"]:
		if str(_game.equipment.get_equipped_id(slot)) != "":
			_game.unequip_item(slot)
	for id in list:
		if id == "":
			continue
		var idx: int = _inv_index(id)
		if idx < 0:
			_game.inventory.add_item(id, 1)
			idx = _inv_index(id)
		if idx < 0 or not bool(_game.equip_item(idx)):
			push_error("não deu para equipar %s" % id)


func _inv_index(item_id: String) -> int:
	for i in _game.inventory.get_slot_count():
		var s: Variant = _game.inventory.get_slot(i)
		if s != null and str(s["id"]) == item_id:
			return i
	return -1


func _go(pos: Vector2) -> void:
	_player.call("teleport_to", pos)
	(_world.get("chunks") as Object).call("load_area_now", Rect2(pos - Vector2(900, 600), Vector2(1800, 1200)), pos)
	_cam.reset_smoothing()
	for i in 30:
		await process_frame


func _run() -> void:
	get_root().get_tree().create_timer(300.0).timeout.connect(func(): quit(98))
	_out = _arg("out", "user://capturas")
	DirAccess.make_dir_recursive_absolute(_out)
	_name = _arg("name", "natacao")
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	for i in 10:
		await process_frame
	_world = _main.get_node("World")
	_game = root.get_node("Game")
	_player = _world.get("player")
	_spr = _player.get_node("Sprite")
	_cam = root.get_viewport().get_camera_2d()
	var zoom: float = float(_arg("zoom", "2.0"))
	_cam.zoom = Vector2(zoom, zoom)
	_equip(_arg("equip", "").split(",", false))
	await process_frame
	if _arg("mode", "margem") == "aberta":
		await _open_water()
	else:
		await _shore()
	_done = true
	quit(0)


# ---------------------------------------------------------------- margem: entrar, nadar, boiar, trocar, sair

func _shore() -> void:
	var lane: PackedStringArray = _arg("lane", "113,568,0,1").split(",")
	var start := Vector2i(int(lane[0]), int(lane[1]))
	var d := Vector2i(int(lane[2]), int(lane[3]))
	await _go(_world.call("_cell_to_feet", start))
	var src: Object = _world.get("current_map")
	var deep := start
	while _depth(src, deep) != 2 and (deep - start).length() < 8:
		deep += d
	var p := _player
	var dv := Vector2(d)
	# 1) em terra, chegando na margem
	await _drive_until(dv, func(): return p.call("feet_tile") == deep - d and _frac(p, d) > 0.6, 6.0)
	_player.call("set_touch_vector", Vector2.ZERO)
	for i in 6:
		await physics_frame
	await _save("terra")
	# 2) entrando (a água começa a subir) e 3) parcialmente submerso
	await _drive_until(dv, func(): return int(p.get("swim_state")) == 1 and float(p.call("get_submerge")) >= 0.3, 6.0)
	await _save("entrando")
	await _drive_until(dv, func(): return int(p.get("swim_state")) == 1 and float(p.call("get_submerge")) >= 0.7, 6.0)
	await _save("parcialmente_submerso")
	# 4) nadando para dentro (para baixo na faixa padrão), longe da margem
	await _drive_until(dv, func(): return int(p.get("swim_state")) == 2 and _along(p.call("feet_tile"), deep + d * 2, d) >= 0, 6.0)
	await _hold(dv, 0.2, 3)
	await _save("nadando_" + _dir_name(dv))
	# 5-7) as outras direções (para longe da margem primeiro; cada uma volta o que andou)
	for dd in [-dv, Vector2(d.y, d.x), Vector2(-d.y, -d.x)]:
		await _hold(dd, 0.35, 3)
		await _save("nadando_" + _dir_name(dd))
		await _hold(-dd, 0.35)
	# 8) boiando (solto)
	_player.call("set_touch_vector", Vector2.ZERO)
	for i in 40:
		await physics_frame
	await _save("boiando")
	# 9) troca de direção sem soltar: esquerda -> cima (a braçada continua do mesmo quadro)
	await _hold(Vector2.LEFT, 0.3, 4)
	await _save("troca_antes_esquerda")
	_player.call("set_touch_vector", Vector2.UP)
	await physics_frame
	await physics_frame
	await _save("troca_depois_cima")
	await _hold(Vector2.RIGHT, 0.3)
	_player.call("set_touch_vector", Vector2.ZERO)
	# 12) foto aberta do lago (zoom 1), boiando
	for i in 20:
		await physics_frame
	await _save("aberta", 1.0)
	# 10) saindo e 11) terra de novo
	await _drive_until(-dv, func(): return int(p.get("swim_state")) == 3 and float(p.call("get_submerge")) <= 0.6, 8.0)
	await _save("saindo")
	await _drive_until(-dv, func(): return int(p.get("swim_state")) == 0, 8.0)
	for i in 14:
		await physics_frame
	_player.call("set_touch_vector", Vector2.ZERO)
	for i in 4:
		await physics_frame
	await _save("terra_de_novo")


# ---------------------------------------------------------------- água aberta (rio dourado, equipamentos)

func _open_water() -> void:
	var src: Object = _world.get("current_map")
	var nr: PackedStringArray = _arg("near", "120,576").split(",")
	var center := Vector2i(int(nr[0]), int(nr[1]))
	var want: int = int((src.get("terrain_index") as Dictionary).get(_arg("terrain", "deep_water"), -9))
	var spot := Vector2i(999999, 0)
	for half in [2, 1]:
		spot = _find_open(src, center, half, 200, want)
		if spot.x != 999999:
			break
	if spot.x == 999999:
		push_error("sem água funda aberta de %s perto de %s" % [_arg("terrain", ""), center])
		quit(97)
		return
	print("[Captura] água aberta em %s" % spot)
	# em terra antes (arma e ferramenta aparecem; armadura também), se houver chão livre perto
	var land: Vector2i = _find_land(src, spot, 30)
	if land.x != 999999:
		await _go(_world.call("_cell_to_feet", land))
		await _hold(Vector2.DOWN, 0.3)
		_player.call("set_touch_vector", Vector2.ZERO)
		for i in 4:
			await physics_frame
		await _save("terra")
	await _go(_world.call("_cell_to_feet", spot))
	await _hold(Vector2.DOWN, 0.4, 3)
	await _save("nadando_baixo")
	await _hold(Vector2.RIGHT, 0.4, 3)
	await _save("nadando_direita")
	await _hold(Vector2.UP, 0.4, 3)
	await _save("nadando_cima")
	_player.call("set_touch_vector", Vector2.ZERO)
	for i in 40:
		await physics_frame
	await _save("boiando")
	await _save("aberta", 1.0)


func _find_open(src: Object, center: Vector2i, half: int, max_r: int, want: int) -> Vector2i:
	for r in range(0, max_r + 1):
		for y in range(center.y - r, center.y + r + 1):
			var step: int = 1 if absi(y - center.y) == r else maxi(2 * r, 1)
			var x: int = center.x - r
			while x <= center.x + r:
				var c := Vector2i(x, y)
				if int(src.call("terrain_at", c)) == want:
					var ok := true
					for dy in range(-half, half + 1):
						for dx in range(-half, half + 1):
							ok = ok and _depth(src, c + Vector2i(dx, dy)) == 2
					if ok:
						return c
				x += step
	return Vector2i(999999, 0)


func _find_land(src: Object, center: Vector2i, max_r: int) -> Vector2i:
	for r in range(1, max_r + 1):
		for y in range(center.y - r, center.y + r + 1):
			for x in range(center.x - r, center.x + r + 1):
				var c := Vector2i(x, y)
				if _depth(src, c) != 0 or bool(src.call("is_tile_blocked", c)):
					continue
				var ok := true
				for dy in range(-1, 3):
					for dx in range(-1, 2):
						ok = ok and _depth(src, c + Vector2i(dx, dy)) == 0 and not bool(src.call("is_tile_blocked", c + Vector2i(dx, dy)))
				if ok:
					return c
	return Vector2i(999999, 0)


func _dir_name(v: Vector2) -> String:
	if absf(v.x) > absf(v.y):
		return "direita" if v.x > 0.0 else "esquerda"
	return "baixo" if v.y > 0.0 else "cima"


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
