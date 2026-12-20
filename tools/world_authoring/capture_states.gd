extends SceneTree
## 0.10.1: fotos DENTRO DO JOGO dos estados de um recurso (árvore: intacta, danificada, muito danificada, caída no chão,
## toco; pedra: intacta e cada estágio até os restos) e de quadros seguidos de um lugar (água animada).
##
##   xvfb-run -a godot --rendering-driver opengl3 --path . --script res://tools/world_authoring/capture_states.gd \
##       -- --test-saves --out=/pasta --species=arvore_rosa_frondosa [--offset=-56,40] [--zoom=1.0] [--hide-ui]
##   ... -- --test-saves --out=/pasta --frames-at=120,576 --frames=4 --interval=0.333 [--zoom=1.0]
##
## A janela tem 1280 x 720 e o jogo desenha em 640 x 360 ampliado 2x: --zoom=1.0 é o que se vê jogando.
## Estados: acha a planta mais perto do Bosque das Cerejeiras no plano do mundo (o mesmo do jogo), leva o jogador até
## o lado dela (--offset, em px do mundo a partir da base do objeto; a câmera segue o jogador) e dá golpes com take_hit (a mesma função que o coletor chama no impacto), com o poder 1, fotografando cada vez que
## o desenho muda; depois do último golpe, fotografa a árvore caída no chão e o toco. Usa a pasta de saves de TESTE.
## É uma foto do jogo no PC (Linux); não substitui o teste num aparelho Android.

const ObjectScatter = preload("res://scripts/world/object_scatter.gd")

var _done := false
var _out := ""
var _shot := 0
var _prefix := ""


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
	var path: String = "%s/%s_%02d_%s.png" % [_out, _prefix, _shot, label]
	img.save_png(path)
	print("[Captura] ", path)


func _wait_loaded(world: Node, pos: Vector2) -> void:
	var cm: Object = world.get("chunks")
	cm.call("load_area_now", Rect2(pos - Vector2(900, 600), Vector2(1800, 1200)), pos)
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 20000:
		await process_frame
		if bool(cm.call("is_pos_loaded", pos)) and int(cm.call("pending_count")) == 0:
			break
	for i in 20:
		await process_frame


## Objeto planejado da espécie mais perto de `center` (procura chunk por chunk em anéis).
func _find_planned(src: Object, n: int, center: Vector2i, species: String) -> Dictionary:
	var tables: Dictionary = ObjectScatter.make_tables(src)
	var c0 := Vector2i(floori(center.x / float(n)), floori(center.y / float(n)))
	for r in range(0, 30):
		var best: Dictionary = {}
		for cy in range(c0.y - r, c0.y + r + 1):
			for cx in range(c0.x - r, c0.x + r + 1):
				if maxi(absi(cx - c0.x), absi(cy - c0.y)) != r:
					continue
				var origin := Vector2i(cx, cy) * n
				var block: PackedByteArray = src.call("terrain_block", origin - Vector2i.ONE, Vector2i(n + 2, n + 2))
				for o in ObjectScatter.plan(src, origin, n, block, tables)["objects"]:
					var od: Dictionary = o
					if str((od["species"] as Resource).get("resource_id")) == species:
						if best.is_empty() or (od["pos"] as Vector2).distance_to(Vector2(center * 32)) < (best["pos"] as Vector2).distance_to(Vector2(center * 32)):
							best = od
		if not best.is_empty():
			return best
	return {}


func _run() -> void:
	get_root().get_tree().create_timer(240.0).timeout.connect(func(): quit(98))
	_out = _arg("out", "user://capturas")
	DirAccess.make_dir_recursive_absolute(_out)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	var world: Node = main.get_node("World")
	var player: Node2D = world.get("player")
	if OS.get_cmdline_user_args().has("--hide-ui"):
		for n in main.find_children("*", "CanvasLayer", true, false):
			(n as CanvasLayer).visible = false
	var cam: Camera2D = root.get_viewport().get_camera_2d()
	var zoom: float = float(_arg("zoom", "1.0"))
	if cam != null:
		cam.zoom = Vector2(zoom, zoom)
	if _arg("frames-at", "") != "":
		# quadros seguidos do mesmo lugar (água animada)
		var p: PackedStringArray = _arg("frames-at", "").split(",")
		var tile := Vector2i(int(p[0]), int(p[1]))
		_prefix = "quadros_%d_%d" % [tile.x, tile.y]
		var pos: Vector2 = world.call("_cell_to_feet", tile)
		player.call("teleport_to", pos)
		if cam != null:
			cam.reset_smoothing()
		await _wait_loaded(world, pos)
		var count: int = int(_arg("frames", "4"))
		var interval: float = float(_arg("interval", "0.333"))
		for i in count:
			await _save("t%dms" % int(i * interval * 1000.0))
			await create_timer(interval).timeout
		_done = true
		quit(0)
		return
	var species: String = _arg("species", "arvore_rosa_frondosa")
	_prefix = species
	var src: Object = world.get("current_map")
	var gm: Resource = src.call("find_marker", "bosque_das_cerejeiras")
	var center: Vector2i = src.call("marker_world_tile", gm) if gm != null else Vector2i(-127, 650)
	var od: Dictionary = _find_planned(src, int(world.get("config").get("chunk_tiles")), center, species)
	if od.is_empty():
		push_error("Nenhuma %s no plano perto do bosque." % species)
		quit(97)
		return
	var target: Vector2 = od["pos"]
	var off: PackedStringArray = _arg("offset", "-56,40").split(",")
	player.call("teleport_to", target + Vector2(float(off[0]), float(off[1])))
	if cam != null:
		cam.reset_smoothing()
	await _wait_loaded(world, target)
	var node: Node = null
	for n in get_nodes_in_group("resource_nodes"):
		if str(n.get("node_id")) == str(od["id"]):
			node = n
	if node == null:
		push_error("Objeto %s não montado." % str(od["id"]))
		quit(96)
		return
	print("[Captura] %s em %s (vida %d)" % [od["id"], target, int(node.get("hp"))])
	var vis: Sprite2D = node.get("_visual")
	await _save("hp%d_intacta" % int(node.get("hp")))
	var last_tex: Texture2D = vis.texture
	var guard := 0
	while not bool(node.call("is_exhausted")) and guard < 30:
		guard += 1
		var exhausted: bool = bool(node.call("take_hit", 1, player.global_position))
		if exhausted:
			if node.get("data").get("falling_texture") != null:
				await create_timer(0.55).timeout
				await _save("caida_no_chao")
				await create_timer(1.6).timeout
				await _save("toco")
			else:
				await create_timer(0.8).timeout
				await _save("restos")
			break
		await create_timer(0.45).timeout
		if vis.texture != last_tex:
			last_tex = vis.texture
			await _save("hp%d" % int(node.get("hp")))
	_done = true
	quit(0)
