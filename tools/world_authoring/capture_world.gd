extends SceneTree
## 0.10.0: tira fotos da tela do jogo em lugares do mapa (para conferir a arte no motor e para a documentação).
##
##   xvfb-run -a godot --rendering-driver opengl3 --path . --script res://tools/world_authoring/capture_world.gd \
##       -- --test-saves --out=/pasta --at=-120,470 --at=-40,256 [--zoom=1.0] [--hide-ui]
##   --at=cave_small:820,27  foto em outro mapa (tile global dele: tile do mapa + world_offset).
##
## Precisa de janela (com xvfb-run serve uma tela virtual); sem janela (--headless) não há imagem. Abre o jogo de
## verdade com a pasta de saves de TESTE (o save do jogador nunca é tocado), leva o jogador até cada tile pedido
## (coordenada global do mapa da superfície), espera os chunks em volta ficarem prontos e grava a tela em PNG.
## É uma foto do jogo rodando no PC (Linux); não substitui o teste num aparelho Android.

var _done := false


func _initialize() -> void:
	if not OS.get_cmdline_user_args().has("--test-saves"):
		push_error("Use -- --test-saves (abre o jogo e não deve mexer no save de verdade).")
		quit(99)
		return
	_run.call_deferred()


func _process(_d: float) -> bool:
	return _done


func _arg(name: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % name):
			return a.substr(name.length() + 3)
	return fallback


func _run() -> void:
	get_root().get_tree().create_timer(240.0).timeout.connect(func(): quit(98))
	var out_dir: String = _arg("out", "user://capturas")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var shots: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at="):
			var spec: String = a.substr(5)
			var map_id: String = "overworld"
			if spec.contains(":"):
				map_id = spec.get_slice(":", 0)
				spec = spec.get_slice(":", 1)
			var p: PackedStringArray = spec.split(",")
			shots.append([map_id, Vector2i(int(p[0]), int(p[1]))])
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	var world: Node = main.get_node("World")
	var player: Node2D = world.get("player")
	var cm: Object = world.get("chunks")
	var zoom: float = float(_arg("zoom", "1.0"))
	if OS.get_cmdline_user_args().has("--hide-ui"):
		for n in main.find_children("*", "CanvasLayer", true, false):
			(n as CanvasLayer).visible = false
	for s in shots:
		var tile: Vector2i = s[1]
		var pos: Vector2 = world.call("_cell_to_feet", tile)
		if str(world.call("current_map_id")) != str(s[0]):
			world.call("_enter_map", str(s[0]), pos)
			for i in 5:
				await process_frame
		player.global_position = pos
		player.set("velocity", Vector2.ZERO)
		var cam: Camera2D = root.get_viewport().get_camera_2d()
		if cam != null:
			cam.zoom = Vector2(zoom, zoom)
			cam.reset_smoothing()
		var view := Rect2(pos - Vector2(700, 400) / zoom, Vector2(1400, 800) / zoom)
		cm.call("load_area_now", view, pos)
		for i in 30:
			await process_frame
		var img: Image = root.get_viewport().get_texture().get_image()
		var path: String = "%s/%s_%d_%d.png" % [out_dir, "tile" if s[0] == "overworld" else str(s[0]), tile.x, tile.y]
		img.save_png(path)
		print("[Captura] ", path, " ", img.get_size())
	_done = true
	quit(0)
