extends Node
## A ação principal fica sempre no mesmo lugar, à esquerda da área sensível de ataque.
## O despachante do HUD é o único a consumir os toques, inclusive os de dois dedos.
const WIDTH := 136
const PRIMARY_HEIGHT := 46
const GAP := 6
const GEAR := {"SELA": "saddle", "RÉDEAS": "reins"}

var main
var sim
var panel: Control
var patch := ""
var post: Node
var buttons := []
var actions := []
var chosen := ""
var _fingers := {}
var _enemy_icon: Texture2D


func setup(scene) -> void:
	main = scene
	sim = main.world.wildlife
	sim.world.chunks.chunk_unloaded.connect(_chunk_gone)
	_enemy_icon = main.hud.target_panel.get_node("Icon").texture
	sim.world.player.target_changed.connect(_target_icon)
	panel = Control.new()
	panel.name = "WildlifeActions"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.hud.get_node("Root").add_child(panel)
	panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	panel.offset_left = -120 - WIDTH
	panel.offset_right = -120
	panel.offset_top = -36 - PRIMARY_HEIGHT
	panel.offset_bottom = -36
	for i in 3:
		var b := Button.new()
		b.name = "Primary" if i == 0 else "Extra%d" % i
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.focus_mode = Control.FOCUS_NONE
		var style := StyleBoxFlat.new()
		style.bg_color = Color("593526") if i == 0 else Color("302537")
		style.border_color = Color("f2c06f") if i == 0 else Color("a97a52")
		style.set_border_width_all(2)
		style.set_corner_radius_all(3)
		style.anti_aliasing = false
		style.shadow_color = Color("23192b")
		style.shadow_offset = Vector2(0, 2)
		style.shadow_size = 1
		b.add_theme_stylebox_override("normal", style)
		b.add_theme_color_override("font_color", Color("ffe49d") if i == 0 else Color("fff5d8"))
		panel.add_child(b)
		main.hud.ui_touch.register(b, act.bind(i))
		buttons.append(b)
	buttons[0].size = Vector2(WIDTH, PRIMARY_HEIGHT)
	panel.hide()
	main.hud.ui_touch.touch_pressed.connect(_pressed)
	main.hud.ui_touch.touch_released.connect(_released)
	if OS.has_feature("mobile"):
		get_viewport().size_changed.connect(_screen_changed)
		_screen_changed()


func _screen_changed() -> void:
	# A área do aparelho vem em pixels físicos. O HUD inteiro usa coordenadas lógicas.
	fit_hud(Rect2(DisplayServer.get_display_safe_area()))


func fit_hud(safe_screen: Rect2) -> void:
	var vp := get_viewport()
	var full := vp.get_visible_rect()
	var safe := full.intersection(vp.get_screen_transform().affine_inverse() * safe_screen)
	if not safe.has_area():
		safe = full
	var hud_root: Control = main.hud.get_node("Root")
	hud_root.offset_left = ceilf(safe.position.x)
	hud_root.offset_top = ceilf(safe.position.y)
	hud_root.offset_right = floorf(safe.end.x - full.end.x)
	hud_root.offset_bottom = floorf(safe.end.y - full.end.y)


func _target_icon(a) -> void:
	var icon: TextureRect = main.hud.target_panel.get_node("Icon")
	if is_instance_valid(a) and a.has_method("protected") and a.page != null:
		var portrait := AtlasTexture.new()
		portrait.atlas = a.page
		portrait.region = a.region
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture = portrait
	else:
		icon.texture = _enemy_icon
		icon.expand_mode = TextureRect.EXPAND_KEEP_SIZE
		icon.stretch_mode = TextureRect.STRETCH_SCALE


func _pressed(index: int, point: Vector2) -> void:
	for b in buttons:
		if b.is_visible_in_tree() and b.get_global_rect().has_point(point):
			_fingers[index] = [b, b.text, b.get_meta("disabled", false)]
			break


func _released(index: int) -> void:
	if _fingers.has(index):
		# UiTouch emite este sinal antes de chamar a ação. Se o alvo mudou
		# com o dedo abaixado, cancelar antes que outro verbo ocupe o botão.
		_refresh()
		if _fingers.has(index):
			var original: Array = _fingers[index]
			if original[0].text != original[1] or original[2]:
				main.hud.ui_touch.cancel(index)
			_fingers.erase(index)


func _cancel_touches() -> void:
	for finger in _fingers:
		main.hud.ui_touch.cancel(finger)
	_fingers.clear()


func _chunk_gone(_chunk: Vector2i) -> void:
	if not sim.grass.has(patch):
		patch = ""
	if not is_instance_valid(post) or post.is_queued_for_deletion():
		post = null


func select(point: Vector2) -> bool:
	_cancel_touches()
	patch = ""
	post = null
	if sim.mount != "":
		return true
	var best
	var distance := INF
	for a in sim.live.values():
		if a.is_dead or a.held_by != "" or not a.is_visible_in_tree():
			continue
		var area := Rect2(a.global_position + a.origin, a.region.size * .5)
		var d := point.distance_to(area.get_center())
		var feet := point.distance_to(a.global_position)
		if (d < 15 or feet < a.radius + 5 or area.grow(5).has_point(point)) and d < distance:
			distance = d
			best = a
	if best == null and sim.live.has(sim.lead):
		var tree = main.world.resource_node_at(point)
		var piece = main.building.piece_at(point, false, false)
		if tree != null and tree.get_required_tool() == 1:
			post = tree
		elif piece != null and piece.state == 2 and piece.data.piece_id in ["wood_fence", "wood_fence_reinforced"]:
			post = piece
		if post != null:
			best = sim.live[sim.lead]
	if best == null:
		return false
	_select_target(best)
	return true


func select_grass(point: Vector2) -> bool:
	for key in sim.grass:
		if not sim.records.has(key) and point.distance_to(sim.grass[key].global_position - Vector2(0, 9)) < 14:
			patch = key
			_select_target(null)
			return true
	return false


func _select_target(target) -> void:
	main._select_construction("")
	sim.world.player.harvester.clear_interaction_target()
	sim.world.player.set_target(target)
	_refresh()


func _process(_delta: float) -> void:
	_refresh()


func _refresh() -> void:
	var hud = main.hud
	var p = main.world.player
	var list := []
	var key := ""
	var a = p.target
	var blocked: bool = p.dead or p.input_locked or main.world.is_traveling() or hud.any_window_open() \
			or hud.is_building_ui_active() or hud.placement_bar.visible or hud.is_modal_open()
	if not blocked:
		if sim.mount != "":
			key = sim.mount
			list = ["DESMONTAR"]
		elif sim.lead != "" and (not sim.live.has(sim.lead) or p.is_in_water()):
			key = sim.lead
			list = ["SOLTAR"]
		elif hud.build_action_button.visible or hud.harvest_button.visible:
			pass
		elif sim.grass.has(patch) and not sim.records.has(patch):
			key = patch
			list = ["COLETAR"]
		elif is_instance_valid(a) and a.has_method("protected") and not a.is_dead and a.held_by == "":
			key = a.uid
			var adult_horse: bool = a.profile.mountable and not a.row.young
			if a.row.tie != "":
				if is_instance_valid(post) and not post.is_queued_for_deletion() and a.row.tie == "player":
					list.append("PRENDER AQUI")
				if adult_horse and a.row.ko <= 0 and a.row.trust < 3:
					list.append("ACALMAR")
				list.append("DESAMARRAR" if a.row.tie != "player" or a.row.trust >= 3 else "SOLTAR")
			elif a.row.ko > 0 and a.profile.capturable:
				list = ["AMARRAR"]
			elif adult_horse and a.row.trust == 3:
				list = ["MONTAR", "SELA", "RÉDEAS"]
	if chosen != key or actions != list:
		_cancel_touches()
		chosen = key
		actions = list
		panel.visible = not actions.is_empty()
		for i in buttons.size():
			var b: Button = buttons[i]
			b.visible = i < actions.size()
			if not b.visible:
				continue
			b.text = actions[i]
			if i > 0:
				var width: float = WIDTH if actions.size() == 2 else (WIDTH - GAP) * .5
				b.position = Vector2((i - 1) * (width + GAP), -44)
				b.size = Vector2(width, 38)
	for i in actions.size():
		var verb: String = actions[i]
		var button: Button = buttons[i]
		var waiting: bool = verb == "ACALMAR" and a.row.calm > 0
		button.set_meta("disabled", waiting)
		button.self_modulate.a = .78 if waiting else 1.0
		if verb == "ACALMAR":
			button.text = "ACALMAR %ds" % ceili(a.row.calm) if waiting else "ACALMAR %d/3" % a.row.trust
		elif GEAR.has(verb):
			button.text = ("- " if a.row[GEAR[verb]] else "+ ") + verb


func act(i: int) -> void:
	if not panel.visible or i >= actions.size() or buttons[i].get_meta("disabled", false):
		return
	var verb: String = actions[i]
	if verb == "COLETAR":
		if sim.collect(patch):
			patch = ""
	elif verb == "SOLTAR" and chosen == sim.lead and not sim.live.has(chosen):
		sim.release_missing()
	elif sim.live.has(chosen):
		var a = sim.live[chosen]
		if verb == "MONTAR" and sim.lead != "":
			sim.game.notice.emit("Solte ou prenda o animal que está conduzindo.", "warning")
		elif GEAR.has(verb) and not a.row[GEAR[verb]] and sim.game.inventory.get_count("horse_" + GEAR[verb]) == 0:
			sim.game.notice.emit("Falta esse item. Você pode montar sem sela ou rédeas.", "info")
		elif sim.interact(a, verb, post):
			if verb in ["SOLTAR", "DESAMARRAR", "PRENDER AQUI"]:
				post = null
			a.queue_redraw()
	_refresh()
