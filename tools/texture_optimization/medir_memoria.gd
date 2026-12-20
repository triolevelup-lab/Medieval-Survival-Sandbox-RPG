extends SceneTree
## 0.10.3: medição REAL de memória das texturas do personagem (corpo, armaduras, armas e ferramentas), com tela.
## Precisa de janela (no Linux da nuvem: xvfb-run com renderização por software). Rode a fase `clean` antes.
##
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path . \
##       --script res://tools/texture_optimization/medir_memoria.gd -- --test-saves [--out=/caminho/medidas.json]
##
## Funciona igual na 0.10.2 (folhas inteiras) e na 0.10.3 (atlas): a lista de texturas do personagem é lida dos
## SpriteFrames que o jogo de fato carregou (Sprite do jogador + visual_frames de todos os itens).
##
## O que é medido em cada cenário (mesma ordem e mesmos lugares nas duas versões):
##   textura  = RenderingServer RENDERING_INFO_TEXTURE_MEM_USED (memória de textura que o motor reservou)
##   vídeo    = RENDERING_INFO_VIDEO_MEM_USED (texturas + buffers)
##   estática = OS.get_static_memory_usage() (memória do motor na RAM)
##   RSS      = VmRSS de /proc/<pid>/status (RAM real do processo; com renderização por software, a "memória de vídeo"
##              também mora na RAM e entra aqui)
## No fim (depois das medições, para não mexer nos números), cada textura do personagem é lida de volta e contada:
## tamanho, formato, bytes, pixels transparentes. Os números de um PC NÃO valem para um celular Android.

var _done := false
var _main: Node
var _world: Node
var _game: Node
var _player: Node2D
var _cam: Camera2D
var _rows: Array = []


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


func _rss_kib() -> int:
	var out: Array = []
	OS.execute("cat", ["/proc/%d/status" % OS.get_process_id()], out)
	for line in str(out[0] if out.size() > 0 else "").split("\n"):
		if line.begins_with("VmRSS:"):
			return int(line.substr(6).strip_edges().split(" ")[0])
	return -1


func _sample(label: String, render_frames: int = 90) -> void:
	for i in render_frames:
		await process_frame
	var row := {
		"cenario": label,
		"textura_bytes": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED),
		"video_bytes": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED),
		"buffers_bytes": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED),
		"estatica_bytes": OS.get_static_memory_usage(),
		"rss_kib": _rss_kib(),
	}
	if _player != null:
		var spr: AnimatedSprite2D = _player.get_node("Sprite")
		row["animacao"] = str(spr.animation)
		row["natacao"] = str(_player.call("get_swim_state_name")) if _player.has_method("get_swim_state_name") else "-"
		row["equipado"] = "%s / %s / %s" % [_game.equipment.get_equipped_id("armor"), _game.equipment.get_equipped_id("weapon"),
				_game.equipment.get_equipped_id("tool")]
	_rows.append(row)
	print("[Memória] %-34s | textura %7.2f MiB | vídeo %7.2f MiB | buffers %6.2f MiB | estática %7.2f MiB | RSS %7.1f MiB | %s | %s | %s"
			% [label, float(row["textura_bytes"]) / 1048576.0, float(row["video_bytes"]) / 1048576.0,
			float(row["buffers_bytes"]) / 1048576.0, float(row["estatica_bytes"]) / 1048576.0, float(row["rss_kib"]) / 1024.0,
			row.get("animacao", "-"), row.get("natacao", "-"), row.get("equipado", "-")])


func _go_cell(cell: Vector2i) -> void:
	var pos: Vector2 = _world.call("_cell_to_feet", cell)
	_player.call("teleport_to", pos)
	(_world.get("chunks") as Object).call("load_area_now", Rect2(pos - Vector2(900, 600), Vector2(1800, 1200)), pos)
	_cam.reset_smoothing()
	for i in 30:
		await process_frame


func _drive(dir: Vector2, secs: float) -> void:
	_player.call("set_touch_vector", dir)
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(secs * 1000.0):
		await physics_frame
	_player.call("set_touch_vector", Vector2.ZERO)


## Nada indo e voltando (direita/esquerda, 1/3 s cada) por 1,5 s: fica na água estreita do rio e desenha todas as
## direções laterais; termina ainda com o joystick apertado (nadando).
func _swim_in_place() -> void:
	for k in 4:
		_player.call("set_touch_vector", Vector2.RIGHT if k % 2 == 0 else Vector2.LEFT)
		var t0: int = Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 330:
			await process_frame
	_player.call("set_touch_vector", Vector2.RIGHT)
	for i in 10:
		await process_frame


func _inv_index(item_id: String) -> int:
	for i in _game.inventory.get_slot_count():
		var s: Variant = _game.inventory.get_slot(i)
		if s != null and str(s["id"]) == item_id:
			return i
	return -1


func _equip(list: Array) -> void:
	for slot in ["armor", "weapon", "tool"]:
		if str(_game.equipment.get_equipped_id(slot)) != "":
			_game.unequip_item(slot)
	for id in list:
		var idx: int = _inv_index(id)
		if idx < 0:
			_game.inventory.add_item(id, 1)
			idx = _inv_index(id)
		if idx < 0 or not bool(_game.equip_item(idx)):
			push_error("não deu para equipar %s" % id)


func _depth(src: Object, t: Vector2i) -> int:
	if not bool(src.call("contains_tile", t)):
		return -1
	return int(src.call("terrain_water_depth", int(src.call("terrain_at", t))))


## Primeira célula de água funda do terreno pedido com um quadrado (2*half+1) de água funda em volta, perto de `center`.
func _find_open(center: Vector2i, terrain: String, half: int = 2, max_r: int = 200) -> Vector2i:
	var src: Object = _world.get("current_map")
	var want: int = int((src.get("terrain_index") as Dictionary).get(terrain, -9))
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


## Texturas (sem repetir) usadas pelos SpriteFrames do personagem e quadros que apontam para elas.
func _player_textures() -> Dictionary:
	var frames_list: Array = []
	frames_list.append((_player.get_node("Sprite") as AnimatedSprite2D).sprite_frames)
	for id in _game.items.get_all_ids():
		var it: Resource = _game.items.get_item(id)
		var vf: Variant = it.get("visual_frames")
		if vf is SpriteFrames and not frames_list.has(vf):
			frames_list.append(vf)
	var tex := {}
	var n_frames := 0
	var spriteframes: Array = []
	for sf in frames_list:
		spriteframes.append(str((sf as SpriteFrames).resource_path))
		for anim in (sf as SpriteFrames).get_animation_names():
			for f in (sf as SpriteFrames).get_frame_count(anim):
				var t: Texture2D = (sf as SpriteFrames).get_frame_texture(anim, f)
				n_frames += 1
				var base: Texture2D = (t as AtlasTexture).atlas if t is AtlasTexture else t
				tex[str(base.resource_path)] = base
	var shadow: Node = _player.find_child("GroundShadow", true, false)
	if shadow != null and shadow.get("texture") is Texture2D:
		var st: Texture2D = shadow.get("texture")
		tex[str(st.resource_path)] = st
	return {"texturas": tex, "quadros": n_frames, "spriteframes": spriteframes}


func _texture_report() -> Dictionary:
	var info: Dictionary = _player_textures()
	var list: Array = []
	var total_bytes := 0
	var total_px := 0
	var total_clear := 0
	var paths: Array = (info["texturas"] as Dictionary).keys()
	paths.sort()
	for p in paths:
		var t: Texture2D = info["texturas"][p]
		var img: Image = t.get_image()
		var bytes: int = img.get_data().size()
		var clear := 0
		var w: int = img.get_width()
		var h: int = img.get_height()
		if img.get_format() == Image.FORMAT_RGBA8:
			var data: PackedByteArray = img.get_data()
			var i := 3
			while i < data.size():
				if data[i] == 0:
					clear += 1
				i += 4
		list.append({"caminho": p, "largura": w, "altura": h, "formato": img.get_format(), "bytes": bytes,
				"pixels": w * h, "pixels_transparentes": clear})
		total_bytes += bytes
		total_px += w * h
		total_clear += clear
	print("[Memória] texturas do personagem: %d (SpriteFrames: %d, quadros: %d), %.2f MiB lidas de volta, pixels %d, transparentes %d (%.1f%%)"
			% [list.size(), (info["spriteframes"] as Array).size(), info["quadros"], float(total_bytes) / 1048576.0, total_px,
			total_clear, 100.0 * float(total_clear) / maxf(1.0, float(total_px))])
	return {"texturas": list, "quadros": info["quadros"], "spriteframes": info["spriteframes"], "bytes_total": total_bytes,
			"pixels_total": total_px, "pixels_transparentes": total_clear}


func _run() -> void:
	get_root().get_tree().create_timer(600.0).timeout.connect(func(): quit(98))
	print("[Memória] %s, Godot %s, %s, versão do jogo %s" % [OS.get_name(), Engine.get_version_info()["string"],
			RenderingServer.get_video_adapter_name(), str(ProjectSettings.get_setting("application/config/version", "?"))])
	await _sample("abertura: itens carregados, sem mundo", 20)
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	for i in 10:
		await process_frame
	_world = _main.get_node("World")
	_game = root.get_node("Game")
	_player = _world.get("player")
	_cam = root.get_viewport().get_camera_2d()
	await _go_cell(Vector2i(113, 560))
	await _sample("início do jogo (equipamento inicial)")
	_equip([])
	await _sample("sem equipamento")
	_equip(["padded_tunic"])
	await _sample("túnica acolchoada")
	_equip(["wooden_chestplate"])
	await _sample("peitoral de madeira")
	_equip(["padded_tunic", "simple_sword", "basic_axe"])
	await _drive(Vector2.DOWN, 0.6)
	_equip(["wooden_chestplate", "wooden_sword", "basic_pickaxe"])
	await _drive(Vector2.UP, 0.6)
	_equip(["padded_tunic", "simple_sword", "construction_hammer"])
	await _drive(Vector2.LEFT, 0.6)
	await _sample("armas e ferramentas (todas usadas)")
	# entrando na água pela margem do lago azul (mesma faixa das capturas da 0.10.2): anda até o estado mudar
	await _go_cell(Vector2i(113, 568))
	_player.call("set_touch_vector", Vector2.DOWN)
	var t0: int = Time.get_ticks_msec()
	while str(_player.call("get_swim_state_name")) == "NORMAL" and Time.get_ticks_msec() - t0 < 4000:
		await physics_frame
	await _sample("entrando na água (lago azul)", 4)
	_player.call("set_touch_vector", Vector2.ZERO)
	var lake: Vector2i = _find_open(Vector2i(120, 576), "deep_water")
	if lake.x != 999999:
		await _go_cell(lake)
		await _swim_in_place()
		await _sample("nadando (lago azul)", 1)
		_player.call("set_touch_vector", Vector2.ZERO)
		await _sample("boiando (lago azul)")
	else:
		push_error("sem água funda no lago azul")
	var gold: Vector2i = _find_open(Vector2i(-161, 466), "golden_deep_water", 1)
	if gold.x != 999999:
		await _go_cell(gold)
		await _swim_in_place()
		await _sample("nadando (rio dourado)", 1)
		_player.call("set_touch_vector", Vector2.ZERO)
		await _sample("boiando (rio dourado)")
	else:
		push_error("sem água funda no rio dourado")
	var tex: Dictionary = _texture_report()
	var out: String = _arg("out", "")
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(JSON.stringify({"versao": str(ProjectSettings.get_setting("application/config/version", "?")),
				"adaptador": RenderingServer.get_video_adapter_name(), "cenarios": _rows, "personagem": tex}, "  "))
		f.close()
		print("[Memória] resultados em %s" % out)
	_done = true
	quit(0)
