extends Node
## 0.8.0: sobreposição de depuração do mundo. Desligada por padrão (world_config.tres: debug_overlay_on_start).
## Liga/desliga: F3 no computador; toque com 3 dedos ao mesmo tempo no celular.
## Mostra: grade de chunks (verde = carregado, amarelo = montando) com as coordenadas, coordenadas global/local do
## jogador, região, bioma, terreno, chunks carregados, objetos, entradas de caverna, janela da navegação,
## desempenho (FPS, memória, nós, tempo de montagem) e um minimapa do mapa atual.
## Não muda nada no jogo e não grava nada.

const MapSource = preload("res://scripts/world/map_source.gd")
const WorldMarker = preload("res://scripts/world/data/world_marker.gd")
const TILE := 32

var world: Node2D
var enabled: bool = false
var _layer: CanvasLayer
var _panel: PanelContainer
var _label: Label
var _minimap: TextureRect
var _minimap_dot: ColorRect
var _minimap_map: String = ""
var _drawer: Node2D
var _timer: float = 0.0
var _touches: Dictionary = {}
var _gesture_used: bool = false


func setup(the_world: Node2D, start_enabled: bool) -> void:
	world = the_world
	_layer = CanvasLayer.new()
	_layer.layer = 60
	add_child(_layer)
	_panel = PanelContainer.new()
	_panel.position = Vector2(4, 56)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.62)
	sb.set_content_margin_all(3)
	_panel.add_theme_stylebox_override("panel", sb)
	_layer.add_child(_panel)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 8)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_label)
	_minimap = TextureRect.new()
	_minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap.stretch_mode = TextureRect.STRETCH_SCALE
	_minimap.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_minimap.size = Vector2(96, 96)
	_minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_minimap.position = Vector2(-100, 56)
	_minimap.modulate = Color(1, 1, 1, 0.85)
	_layer.add_child(_minimap)
	_minimap_dot = ColorRect.new()
	_minimap_dot.color = Color(1, 0, 0, 1)
	_minimap_dot.size = Vector2(3, 3)
	_minimap_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap.add_child(_minimap_dot)
	_drawer = Node2D.new()
	_drawer.name = "DebugDraw"
	_drawer.z_index = 200
	_drawer.draw.connect(_on_draw)
	world.add_child(_drawer)
	set_enabled(start_enabled)


func set_enabled(value: bool) -> void:
	enabled = value
	_layer.visible = value
	_drawer.visible = value
	set_process(value)
	if value:
		_refresh()
	else:
		# TextureRect invisível ainda retém a cópia integral enviada ao renderizador.
		_minimap.texture = null
		_minimap_map = ""


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_F3:
		set_enabled(not enabled)
		return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			_touches[t.index] = true
			if _touches.size() >= 3 and not _gesture_used:
				_gesture_used = true
				set_enabled(not enabled)
		else:
			_touches.erase(t.index)
			if _touches.is_empty():
				_gesture_used = false


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 0.25
	_refresh()


func _refresh() -> void:
	if world == null or world.get("current_map") == null:
		return
	var src: MapSource = world.get("current_map")
	var cm: Node = world.call("get_chunk_manager")
	var player: Node2D = world.call("get_player")
	var p: Vector2 = player.global_position
	var tile := Vector2i(floori(p.x / TILE), floori(p.y / TILE))
	var local: Vector2i = src.local_of(tile)
	var chunk: Vector2i = cm.call("chunk_of_pos", p)
	var t_index: int = src.terrain_at(tile)
	var tdef: Resource = src.terrain_def(t_index)
	var bdef: Resource = src.biome_def(src.biome_at(tile))
	var region: Resource = src.region_at(tile)
	var ws: Node = world.call("get_world_state")
	var st: Dictionary = cm.get("stats")
	var nav: RefCounted = world.get("navigation")
	var lines: PackedStringArray = []
	lines.append("MUNDO %s  [F3 / 3 dedos]" % str(ProjectSettings.get_setting("application/config/version", "?")))
	var bytes := Performance.get_monitor(Performance.MEMORY_STATIC)
	lines.append("FPS %d | Godot estática %s | nós %d | draw calls %d" % [
		Engine.get_frames_per_second(), "%.1f MB" % (bytes / 1e6) if bytes > 0 else "N/D",
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
	if world.wildlife != null:
		lines.append(world.wildlife.diagnostics())
	var maps: Dictionary = world.map_metrics()
	lines.append("Mapa: %s (%s) | %d residentes | %.2f MB pixels" % [
		src.map_id, src.def.display_name, maps.maps, maps.pixel_bytes / 1e6])
	lines.append("Dados %.2f ms | viagens %d | última %s" % [
		maps.setup_us / 1000.0, maps.travels,
		"%.1f ms" % (maps.last_trip_us / 1000.0) if maps.has("last_trip_us") else "N/D"])
	lines.append("Pos %d, %d px | tile global %d, %d | local %d, %d" % [int(p.x), int(p.y), tile.x, tile.y, local.x, local.y])
	lines.append("Chunk %d, %d | gravação: %s" % [chunk.x, chunk.y, str(ws.call("storage_key_for", src.map_id, p)) if ws != null else "?"])
	lines.append("Região: %s | bioma: %s" % [region.get("display_name") if region != null else "?", bdef.get("display_name") if bdef != null else "?"])
	lines.append("Terreno: %s%s" % [tdef.get("display_name") if tdef != null else "?", " (arte provisória)" if tdef != null and bool(tdef.call("is_placeholder")) else ""])
	lines.append("Chunks: %d carregados, %d montando | objetos %d | globais ativos %d/%d" % [
		int(st["loaded"]), int(st["queued"]), int(st["objects"]), int(cm.call("active_global_count")), int(cm.call("global_count"))])
	lines.append("Montagem: última %.2f ms | maior %.2f ms | passo maior %.2f ms" % [float(st["last_build_ms"]), float(st["max_build_ms"]), float(st["max_step_ms"])])
	if nav != null:
		lines.append("Navegação: %d células | refeita em %.2f ms" % [int(nav.call("cell_count")), float(nav.get("last_rebuild_ms"))])
	if ws != null:
		var ss: Dictionary = ws.get("stats")
		var info: Dictionary = ws.call("cache_info")
		lines.append("Regiões: %d pendentes, %d protegidas, %d livres" % [info.dirty, info.protected, info.eligible])
		lines.append("Cache: %d acertos, %d consultas fora, %d descartes" % [ss.hits, ss.region_loads, ss.evictions])
		lines.append("Save: %d recursos registrados | %d regiões em memória | gravações %d reg. / %d princ." % [
			int(ws.call("registered_count")), int(ws.call("loaded_region_count")), int(ss.get("region_writes", 0)), int(ss.get("master_writes", 0))])
	var near_link: String = ""
	for m in src.markers():
		var mk: WorldMarker = m
		if mk.is_link():
			var mt: Vector2i = src.marker_world_tile(mk)
			near_link += "\n  %s: %s, leva para %s (tile %d, %d)" % [mk.marker_id, mk.display_name, mk.target_map_id, mt.x, mt.y]
	if near_link != "":
		lines.append("Passagens:" + near_link)
	_label.text = _font_safe("\n".join(lines))
	_update_minimap(src, p)
	_drawer.queue_redraw()


func _update_minimap(src: MapSource, p: Vector2) -> void:
	if _minimap_map != src.map_id:
		_minimap_map = src.map_id
		var img: Resource = src.def.terrain_image
		var image: Image = img as Image if img is Image else (img as Texture2D).get_image() if img is Texture2D else null
		_minimap.texture = ImageTexture.create_from_image(image) if image != null else null
	var b: Rect2 = src.bounds_px()
	var rel: Vector2 = (p - b.position) / b.size
	_minimap_dot.position = rel * _minimap.size - Vector2(1, 1)


func _on_draw() -> void:
	if world == null or world.get("current_map") == null:
		return
	var src: MapSource = world.get("current_map")
	var cm: Node = world.call("get_chunk_manager")
	var font: Font = ThemeDB.fallback_font
	var loaded: Array = cm.call("loaded_chunks")
	var all_keys: Array = cm.get("_chunks").keys()
	for c in all_keys:
		var r: Rect2 = cm.call("chunk_rect_px", c)
		var col := Color(0.2, 1, 0.3, 0.8) if loaded.has(c) else Color(1, 0.9, 0.2, 0.8)
		_drawer.draw_rect(r, col, false, 1.0)
		_drawer.draw_string(font, r.position + Vector2(4, 12), "%d,%d" % [c.x, c.y], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)
	var nav: RefCounted = world.get("navigation")
	if nav != null:
		_drawer.draw_rect(nav.call("window_px"), Color(0.3, 0.6, 1, 0.6), false, 2.0)
	for m in src.markers():
		var mk: WorldMarker = m
		var t: Vector2i = src.marker_world_tile(mk)
		var col2 := Color(1, 0.2, 1, 0.9) if mk.is_link() else Color(0.2, 0.9, 1, 0.9)
		_drawer.draw_rect(Rect2(Vector2(t * TILE), Vector2(TILE, TILE)), col2, false, 2.0)
		_drawer.draw_string(font, Vector2(t * TILE) + Vector2(0, -3), mk.marker_id, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, col2)
	var player: Node2D = world.call("get_player")
	var pt := Vector2i(floori(player.global_position.x / TILE), floori(player.global_position.y / TILE))
	_drawer.draw_rect(Rect2(Vector2(pt * TILE), Vector2(TILE, TILE)), Color(1, 1, 1, 0.7), false, 1.0)


## A fonte pixel do jogo (assets/ui/pixel_font.fnt) não tem _ [ ] | · → < > = # *: sem isto eles viram quadradinhos.
## No painel, "_" aparece como "-" (ex.: cave-small-entrance = cave_small_entrance nos dados).
static func _font_safe(text: String) -> String:
	return text.replace(" | ", "  -  ").replace("|", "-").replace("_", "-").replace("[", "(").replace("]", ")") \
			.replace(" · ", "  -  ").replace("·", "-").replace(" → ", " para ").replace("→", "para").replace("=", ":") \
			.replace("<", "(").replace(">", ")").replace("#", "n.").replace("*", "x")
