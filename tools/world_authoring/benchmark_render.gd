extends SceneTree
## 0.10.1: medição COM TELA (precisa de janela; no Linux da nuvem, xvfb-run com renderização por software) do custo de
## desenhar o mundo parado e andando, perto da água (animação das águas e das margens) e nadando. Serve para
## comparar versões no MESMO computador; os números de um PC (ainda mais com renderização por software) NÃO valem para
## um celular Android.
##
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path . \
##       --script res://tools/world_authoring/benchmark_render.gd -- --test-saves [--seconds=8]
##
## Cenas (tiles globais): início (local do acidente), margem do lago azul (120, 576), rio dourado (-161, 466), margens
## floridas (-152, 612), andando na margem do rio dourado (-170, 543) e, se a versão tiver natação, nadando no lago (33, 576).
## Para cada cena: quadros, tempo médio por quadro, p95, pior quadro, FPS, tempo de processo (scripts), chamadas de
## desenho, nós, objetos do mundo e memória (estática e de vídeo).

var _done := false
var _seconds := 8.0
var _main: Node
var _world: Node
var _player: Node2D


func _initialize() -> void:
	if not OS.get_cmdline_user_args().has("--test-saves"):
		push_error("Use -- --test-saves (abre o jogo e não deve mexer no save de verdade).")
		quit(99)
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seconds="):
			_seconds = float(a.substr(10))
	_run.call_deferred()


func _process(_d: float) -> bool:
	return _done


func _feet(t: Vector2i) -> Vector2:
	return Vector2(t.x * 32 + 16, t.y * 32 + 24)


func _wait_loaded(pos: Vector2) -> void:
	var cm: Object = _world.get("chunks")
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 20000:
		await process_frame
		if bool(cm.call("is_pos_loaded", pos)) and int(cm.call("pending_count")) == 0:
			break
	for i in 30:
		await process_frame


func _place(t: Vector2i) -> void:
	var pos: Vector2 = _feet(t)
	if _player.has_method("teleport_to"):
		_player.call("teleport_to", pos)
	else:
		_player.global_position = pos
	var cam: Camera2D = root.get_viewport().get_camera_2d()
	if cam != null:
		cam.reset_smoothing()
	await _wait_loaded(pos)


## Mede `_seconds` segundos. `moves`: lista de [direção, segundos] do joystick (repete); vazia = parado.
func _measure(label: String, moves: Array) -> void:
	var times: PackedFloat64Array = []
	var proc_sum := 0.0
	var draw_sum := 0.0
	var n := 0
	var t_start: int = Time.get_ticks_usec()
	var last: int = t_start
	var mi := 0
	var move_until: int = t_start
	while Time.get_ticks_usec() - t_start < int(_seconds * 1000000.0):
		if not moves.is_empty() and Time.get_ticks_usec() >= move_until:
			var m: Array = moves[mi % moves.size()]
			_player.call("set_touch_vector", m[0])
			move_until = Time.get_ticks_usec() + int(float(m[1]) * 1000000.0)
			mi += 1
		await process_frame
		var now: int = Time.get_ticks_usec()
		times.append(float(now - last) / 1000.0)
		last = now
		proc_sum += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		draw_sum += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		n += 1
	_player.call("set_touch_vector", Vector2.ZERO)
	var sorted := times.duplicate()
	sorted.sort()
	var total := 0.0
	for v in times:
		total += v
	var avg: float = total / maxf(1.0, float(times.size()))
	var p95: float = sorted[int(sorted.size() * 0.95)] if sorted.size() > 0 else 0.0
	var worst: float = sorted[sorted.size() - 1] if sorted.size() > 0 else 0.0
	var objs: int = get_nodes_in_group("resource_nodes").size()
	var swim: String = str(_player.call("get_swim_state_name")) if _player.has_method("get_swim_state_name") else "-"
	print("[Render] %-26s | quadros %4d | média %6.2f ms (%5.1f FPS) | p95 %6.2f | pior %6.2f | processo %5.2f ms | desenhos %6.1f | nós %5d | objetos %4d | memória %6.1f MB | vídeo %6.1f MB | natação %s"
			% [label, times.size(), avg, 1000.0 / maxf(avg, 0.001), p95, worst, proc_sum / maxf(1.0, float(n)), draw_sum / maxf(1.0, float(n)),
			int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), objs, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, swim])


func _run() -> void:
	get_root().get_tree().create_timer(600.0).timeout.connect(func(): quit(98))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	print("[Render] %s, %s, %d núcleos, Godot %s, %s" % [OS.get_name(), OS.get_processor_name(), OS.get_processor_count(),
			Engine.get_version_info()["string"], RenderingServer.get_video_adapter_name()])
	print("[Render] versão do jogo: %s" % str(ProjectSettings.get_setting("application/config/version", "?")))
	var t0: int = Time.get_ticks_msec()
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	_world = _main.get_node("World")
	_player = _world.get("player")
	await _wait_loaded(_player.global_position)
	print("[Render] abertura com tela até a área pronta: %d ms" % (Time.get_ticks_msec() - t0))
	await _measure("início (parado)", [])
	await _place(Vector2i(120, 568))
	await _measure("lago azul (parado)", [])
	await _place(Vector2i(-166, 466))
	await _measure("rio dourado (parado)", [])
	await _place(Vector2i(-152, 612))
	await _measure("margens floridas (parado)", [])
	await _place(Vector2i(-170, 543))
	await _measure("andando junto ao rio", [[Vector2.DOWN, 1.5], [Vector2.UP, 1.5]])
	if _player.has_method("get_swim_state_name"):
		await _place(Vector2i(33, 576))
		await _measure("nadando no lago", [[Vector2.RIGHT, 1.0], [Vector2.DOWN, 1.0], [Vector2.LEFT, 1.0], [Vector2.UP, 1.0]])
		await _measure("parado na água", [])
	_done = true
	quit(0)
