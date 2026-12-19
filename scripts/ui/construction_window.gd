extends Control
## Janela da Bancada de Construção (0.7). Só construção: categorias (pisos, paredes, portas, janelas, telhados,
## pilares e vigas, cercas e muros), filtro por material, catálogo com ícone, nome, material e custo, painel de
## detalhes com a prévia e o botão CONSTRUIR (entra no modo de posicionamento) e o botão EDITAR (modo de edição).
## As peças sem material suficiente continuam visíveis, mas apagadas, com o que falta escrito nos detalhes.
## A janela é modal e só pede: quem constrói é o BuildingSystem.

signal closed
signal build_requested(piece_id: String)
signal edit_requested

const BuildPieceData = preload("res://scripts/data/build_piece_data.gd")
const PANEL: Texture2D = preload("res://assets/ui/panel_frame.png")
const BUTTON: Texture2D = preload("res://assets/ui/btn_action.png")

const COLOR_TITLE := Color(0.96, 0.85, 0.54, 1)
const COLOR_TEXT := Color(0.96, 0.93, 0.84, 1)
const COLOR_SUB := Color(0.72, 0.68, 0.78, 1)
const COLOR_OK := Color(0.62, 0.9, 0.55, 1)
const COLOR_BAD := Color(1.0, 0.7, 0.45, 1)
const COLOR_SHADOW := Color(0.13, 0.1, 0.17, 1)
const TAB_ON := Color(1.25, 1.18, 0.82, 1)
const CATEGORIES := [0, 1, 2, 3, 4, 5, 6]
const MATERIALS := [["", "TODOS"], ["wood", "MADEIRA"], ["stone", "PEDRA"]]
const FOOTER_ITEMS := ["wood_plank", "stick", "stone", "wood"]
const DRAG_THRESHOLD := 6.0
const WHEEL_STEP := 30.0

@onready var dim: Control = $Dim
@onready var panel: Control = $Panel
@onready var close_button: Control = $Panel/Layout/Header/CloseButton
@onready var edit_slot: Control = $Panel/Layout/Header/EditSlot
@onready var categories_box: VBoxContainer = $Panel/Layout/Body/Categories
@onready var material_tabs: HBoxContainer = $Panel/Layout/Body/Middle/MaterialTabs
@onready var list_frame: Control = $Panel/Layout/Body/Middle/ListFrame
@onready var list: GridContainer = $Panel/Layout/Body/Middle/ListFrame/List
@onready var scroll_bar: ColorRect = $Panel/Layout/Body/Middle/ListFrame/ScrollBar
@onready var details: VBoxContainer = $Panel/Layout/Body/Details
@onready var footer: HBoxContainer = $Panel/Layout/Footer

var _ui: Node
var _bench: Node = null
var _category: int = 0
var _material: String = ""
var _selected: String = ""
var _cat_buttons: Array = []
var _mat_buttons: Array = []
var _cards: Array = []          # {"root", "icon", "name", "costs": [{"icon","label"}], "button"}
var _footer_labels: Dictionary = {}
var _scroll: float = 0.0
var _drag_index: int = -1
var _drag_moved: float = 0.0
var _dragging: bool = false

var _d_preview: TextureRect
var _d_name: Label
var _d_kind: Label
var _d_desc: Label
var _d_costs: Label
var _d_info: Label
var _d_missing: Label
var _d_build: Control


func setup(ui: Node) -> void:
	_ui = ui
	ui.register(dim)
	ui.register(panel)
	ui.register(close_button, close)
	var edit_button: Control = _make_button("EDITAR", Vector2(96, 28))
	edit_slot.add_child(edit_button)
	ui.register(edit_button, _on_edit_pressed)
	for cat in CATEGORIES:
		var b: Control = _make_button(str(BuildPieceData.CATEGORY_NAMES[cat]), Vector2(104, 30))
		categories_box.add_child(b)
		_cat_buttons.append(b)
		var c: int = cat
		ui.register(b, func() -> void: _select_category(c))
	for m in MATERIALS:
		var mb: Control = _make_button(str(m[1]), Vector2(74, 26))
		material_tabs.add_child(mb)
		_mat_buttons.append(mb)
		var key: String = str(m[0])
		ui.register(mb, func() -> void: _select_material(key))
	_build_details(ui)
	var ft := _make_label("MATERIAIS:", COLOR_TITLE)
	footer.add_child(ft)
	for id in FOOTER_ITEMS:
		var def = Game.items.get_item(id)
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(16, 16)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_SCALE
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if def != null:
			icon.texture = def.icon
		footer.add_child(icon)
		var lbl := _make_label("0", COLOR_TEXT)
		footer.add_child(lbl)
		_footer_labels[id] = lbl
	ui.touch_pressed.connect(_on_touch_pressed)
	ui.touch_released.connect(_on_touch_released)
	Game.inventory.changed.connect(_on_inventory_changed)


func get_bench() -> Node:
	return _bench


func open(bench: Node) -> void:
	_bench = bench
	visible = true
	_scroll = 0.0
	_refresh_all()


func close() -> void:
	if not visible:
		return
	visible = false
	_bench = null
	_drag_index = -1
	closed.emit()


func is_open() -> bool:
	return visible


# ---------------------------------------------------------------- lista

func _select_category(cat: int) -> void:
	_category = cat
	_scroll = 0.0
	_selected = ""
	_refresh_all()


func _select_material(mat: String) -> void:
	_material = mat
	_scroll = 0.0
	_selected = ""
	_refresh_all()


func _refresh_all() -> void:
	for i in _cat_buttons.size():
		var b: Control = _cat_buttons[i]
		b.modulate = TAB_ON if CATEGORIES[i] == _category else Color.WHITE
	for i in _mat_buttons.size():
		var mb: Control = _mat_buttons[i]
		mb.modulate = TAB_ON if str(MATERIALS[i][0]) == _material else Color.WHITE
	var pieces: Array = Game.building_pieces.get_by_category(_category, _material)
	if _selected == "" and not pieces.is_empty():
		_selected = pieces[0].piece_id
	while _cards.size() < pieces.size():
		_cards.append(_make_card())
	for i in _cards.size():
		var card: Dictionary = _cards[i]
		var root: Control = card["root"]
		if i < pieces.size():
			_fill_card(card, pieces[i])
			root.visible = true
		else:
			root.visible = false
	_refresh_details()
	_refresh_footer()
	_apply_scroll.call_deferred()


func _fill_card(card: Dictionary, piece: BuildPieceData) -> void:
	var icon: TextureRect = card["icon"]
	icon.texture = piece.icon
	var name_label: Label = card["name"]
	name_label.text = piece.display_name
	var costs: Array = card["costs"]
	var ids: Array = piece.material_costs.keys()
	for k in costs.size():
		var pair: Dictionary = costs[k]
		var ci: TextureRect = pair["icon"]
		var cl: Label = pair["label"]
		if k < ids.size():
			var def = Game.items.get_item(str(ids[k]))
			ci.texture = def.icon if def != null else null
			cl.text = "x%d" % int(piece.material_costs[ids[k]])
			ci.visible = true
			cl.visible = true
		else:
			ci.visible = false
			cl.visible = false
	var root: Control = card["root"]
	root.set_meta("piece_id", piece.piece_id)
	var missing: bool = not _missing(piece.piece_id).is_empty()
	var tint: Color = Color(1, 1, 1, 0.5) if missing else Color.WHITE
	if piece.piece_id == _selected:
		tint = Color(TAB_ON.r, TAB_ON.g, TAB_ON.b, tint.a)
	root.modulate = tint


func _on_card_pressed(root: Control) -> void:
	if _dragging:
		return
	_selected = str(root.get_meta("piece_id", ""))
	_refresh_all()


func _missing(piece_id: String) -> Dictionary:
	var data: BuildPieceData = Game.building_pieces.get_piece(piece_id)
	var missing: Dictionary = {}
	if data == null:
		return missing
	for id in data.material_costs.keys():
		var lack: int = int(data.material_costs[id]) - Game.inventory.get_count(str(id))
		if lack > 0:
			missing[id] = lack
	return missing


func _on_inventory_changed() -> void:
	if visible:
		_refresh_all()


# ---------------------------------------------------------------- detalhes

func _build_details(ui: Node) -> void:
	_d_preview = TextureRect.new()
	_d_preview.custom_minimum_size = Vector2(170, 60)
	_d_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_d_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_d_preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_d_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	details.add_child(_d_preview)
	_d_name = _wrap_label(COLOR_TITLE)
	_d_kind = _wrap_label(COLOR_SUB)
	_d_desc = _wrap_label(COLOR_TEXT)
	_d_costs = _wrap_label(COLOR_TEXT)
	_d_info = _wrap_label(COLOR_SUB)
	_d_missing = _wrap_label(COLOR_BAD)
	for l in [_d_name, _d_kind, _d_desc, _d_costs, _d_info, _d_missing]:
		details.add_child(l)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	details.add_child(spacer)
	_d_build = _make_button("CONSTRUIR", Vector2(170, 28))
	details.add_child(_d_build)
	ui.register(_d_build, _on_build_pressed)


func _refresh_details() -> void:
	var data: BuildPieceData = Game.building_pieces.get_piece(_selected)
	if data == null:
		_d_preview.texture = null
		_d_name.text = "Nenhuma peça"
		_d_kind.text = ""
		_d_desc.text = ""
		_d_costs.text = ""
		_d_info.text = ""
		_d_missing.text = ""
		_d_build.visible = false
		return
	_d_build.visible = true
	_d_preview.texture = data.preview_texture
	_d_name.text = data.display_name
	_d_kind.text = "%s - %s" % [data.material_label(), data.subcategory]
	_d_desc.text = data.description
	var lines := PackedStringArray()
	for id in data.material_costs.keys():
		lines.append("%d %s (tem %d)" % [int(data.material_costs[id]), Game.items.get_display_name(str(id)), Game.inventory.get_count(str(id))])
	_d_costs.text = "\n".join(lines)
	var info := PackedStringArray()
	if data.is_edge():
		info.append("Gira: 4 lados da célula")
	elif data.rotation_steps > 1:
		info.append("Gira: 2 direções")
	else:
		info.append("Não gira")
	if data.can_mirror:
		info.append("espelha")
	if data.is_openable():
		info.append("abre e fecha")
	info.append("%d marteladas" % data.construction_hits_required)   # 0.7.1: termina com o Martelo de Construção
	_d_info.text = ", ".join(info)
	var missing: Dictionary = _missing(data.piece_id)
	if missing.is_empty():
		_d_missing.text = ""
		_d_build.set_meta("disabled", false)
		_d_build.modulate = Color.WHITE
	else:
		var parts := PackedStringArray()
		for id in missing.keys():
			parts.append("%d %s" % [int(missing[id]), Game.items.get_display_name(str(id))])
		_d_missing.text = "Faltam " + ", ".join(parts) + "."
		_d_build.set_meta("disabled", true)
		_d_build.modulate = Color(1, 1, 1, 0.45)


func _refresh_footer() -> void:
	for id in _footer_labels.keys():
		var l: Label = _footer_labels[id]
		l.text = str(Game.inventory.get_count(str(id)))


func _on_build_pressed() -> void:
	if _selected == "" or not _missing(_selected).is_empty():
		return
	var id: String = _selected
	close()
	build_requested.emit(id)


func _on_edit_pressed() -> void:
	close()
	edit_requested.emit()


# ---------------------------------------------------------------- rolagem da lista

func _content_height() -> float:
	return list.get_combined_minimum_size().y


func _apply_scroll() -> void:
	var view: float = list_frame.size.y
	var content: float = _content_height()
	_scroll = clampf(_scroll, 0.0, maxf(0.0, content - view))
	list.position = Vector2(0, -roundf(_scroll))
	scroll_bar.visible = content > view + 0.5
	if scroll_bar.visible:
		var bar_h: float = maxf(16.0, view * view / content)
		var y: float = (view - bar_h) * (_scroll / maxf(1.0, content - view))
		scroll_bar.position = Vector2(list_frame.size.x - 3.0, roundf(y))
		scroll_bar.size = Vector2(3, roundf(bar_h))


func _on_touch_pressed(index: int, pos: Vector2) -> void:
	if visible and list_frame.get_global_rect().has_point(pos):
		_drag_index = index
		_drag_moved = 0.0
		_dragging = false


func _on_touch_released(index: int) -> void:
	if index == _drag_index:
		_drag_index = -1
		_dragging = false


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var drag := event as InputEventScreenDrag
	if drag != null and drag.index == _drag_index:
		_drag_moved += absf(drag.relative.y)
		if not _dragging and _drag_moved >= DRAG_THRESHOLD:
			_dragging = true
			_ui.cancel(drag.index)
		if _dragging:
			_scroll -= drag.relative.y
			_apply_scroll()
		get_viewport().set_input_as_handled()
		return
	var wheel := event as InputEventMouseButton
	if wheel != null and wheel.pressed and list_frame.get_global_rect().has_point(wheel.position):
		if wheel.button_index == MOUSE_BUTTON_WHEEL_UP:
			_scroll -= WHEEL_STEP
			_apply_scroll()
		elif wheel.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_scroll += WHEEL_STEP
			_apply_scroll()


# ---------------------------------------------------------------- peças da interface

func _make_card() -> Dictionary:
	var root := PanelContainer.new()
	root.custom_minimum_size = Vector2(148, 46)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxTexture.new()
	style.texture = PANEL
	style.texture_margin_left = 8.0
	style.texture_margin_top = 8.0
	style.texture_margin_right = 8.0
	style.texture_margin_bottom = 8.0
	style.content_margin_left = 5.0
	style.content_margin_top = 4.0
	style.content_margin_right = 5.0
	style.content_margin_bottom = 4.0
	root.add_theme_stylebox_override("panel", style)
	list.add_child(root)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 4)
	root.add_child(row)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(32, 32)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_theme_constant_override("separation", 1)
	row.add_child(text)
	var name_label := _make_label("", COLOR_TITLE)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.custom_minimum_size = Vector2(100, 0)
	text.add_child(name_label)
	var cost_row := HBoxContainer.new()
	cost_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cost_row.add_theme_constant_override("separation", 2)
	text.add_child(cost_row)
	var costs: Array = []
	for k in 3:
		var ci := TextureRect.new()
		ci.custom_minimum_size = Vector2(12, 12)
		ci.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ci.stretch_mode = TextureRect.STRETCH_SCALE
		ci.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cost_row.add_child(ci)
		var cl := _make_label("", COLOR_TEXT)
		cost_row.add_child(cl)
		costs.append({"icon": ci, "label": cl})
	_ui.register(root, func() -> void: _on_card_pressed(root), list_frame)
	return {"root": root, "icon": icon, "name": name_label, "costs": costs}


func _make_label(text_value: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", COLOR_SHADOW)
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	return label


func _wrap_label(color: Color) -> Label:
	var l := _make_label("", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(170, 0)
	return l


func _make_button(text_value: String, min_size: Vector2) -> Control:
	var button := NinePatchRect.new()
	button.texture = BUTTON
	button.patch_margin_left = 6
	button.patch_margin_top = 6
	button.patch_margin_right = 6
	button.patch_margin_bottom = 6
	button.custom_minimum_size = min_size
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var caption := _make_label(text_value, COLOR_TITLE)
	caption.set_anchors_preset(Control.PRESET_FULL_RECT)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	button.add_child(caption)
	return button
