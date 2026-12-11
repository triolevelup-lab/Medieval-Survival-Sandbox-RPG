extends Control
## Janela do Livro de Receitas (0.6.1). Mostra SÓ as receitas que dá para fabricar agora na estação
## (inventário 2x2 ou bancada 3x3), cada uma com o ícone do resultado, nome, quantidade, ingredientes
## (ícone + quantidade) e o botão CRIAR. A lista se refaz sozinha quando o inventário muda.
##
## Esta janela só monta a lista e repassa os toques: quem consulta e fabrica é o RecipeBookController,
## que pede ao sistema de criação (Game.crafting). É modal: o fundo escurecido bloqueia o mundo.
## Rolagem: arrastar o dedo na lista (ou a roda do mouse no computador).

signal closed

const ItemData = preload("res://scripts/data/item_data.gd")
const RecipeBookController = preload("res://scripts/crafting/recipe_book_controller.gd")
const SLOT_SCENE: PackedScene = preload("res://scenes/ui/inventory_slot.tscn")
const PANEL: Texture2D = preload("res://assets/ui/panel_frame.png")
const BUTTON: Texture2D = preload("res://assets/ui/btn_action.png")

const COLOR_TITLE := Color(0.96, 0.85, 0.54, 1)
const COLOR_TEXT := Color(0.96, 0.93, 0.84, 1)
const COLOR_SUB := Color(0.72, 0.68, 0.78, 1)
const COLOR_OK := Color(0.62, 0.9, 0.55, 1)
const COLOR_BAD := Color(1.0, 0.7, 0.45, 1)
const COLOR_SHADOW := Color(0.13, 0.1, 0.17, 1)
## Ingredientes diferentes que um cartão consegue mostrar (as receitas da 0.6 usam no máximo 2).
const MAX_INGREDIENTS := 4
## Distância (px) que o dedo precisa andar para virar rolagem (e não mais um toque em CRIAR).
const DRAG_THRESHOLD := 6.0
const WHEEL_STEP := 26.0

@onready var dim: Control = $Dim
@onready var panel: Control = $Panel
@onready var station_label: Label = $Panel/Layout/Header/StationLabel
@onready var close_button: Control = $Panel/Layout/Header/CloseButton
@onready var list_frame: Control = $Panel/Layout/ListFrame
@onready var list: VBoxContainer = $Panel/Layout/ListFrame/List
@onready var scroll_bar: ColorRect = $Panel/Layout/ListFrame/ScrollBar
@onready var empty_label: Label = $Panel/Layout/ListFrame/EmptyLabel
@onready var message_label: Label = $Panel/Layout/MessageLabel

var controller: RecipeBookController
var _ui: Node
var _cards: Array = []          # cartões reaproveitados: {"root", "slot", "name", "ings": [{"icon", "label"}], "button"}
var _scroll: float = 0.0
var _drag_index: int = -1
var _drag_moved: float = 0.0
var _dragging: bool = false
var _message_tween: Tween


func setup(ui: Node) -> void:
	_ui = ui
	controller = RecipeBookController.new()
	controller.changed.connect(_on_controller_changed)
	ui.register(dim)
	ui.register(panel)
	ui.register(close_button, close)
	ui.touch_pressed.connect(_on_touch_pressed)
	ui.touch_released.connect(_on_touch_released)


## Abre o livro de uma estação. `reserved_provider` devolve as unidades presas na grade manual.
func open(station_type: int, reserved_provider: Callable) -> void:
	controller.setup(station_type, reserved_provider)
	station_label.text = "- " + controller.station_label()
	_scroll = 0.0
	_set_message("", COLOR_TEXT)
	visible = true
	rebuild()


func close() -> void:
	if not visible:
		return
	visible = false
	_drag_index = -1
	closed.emit()


func is_open() -> bool:
	return visible


## Refaz a lista com o que dá para fabricar agora (os cartões são reaproveitados).
func rebuild() -> void:
	var entries: Array = controller.get_entries()
	while _cards.size() < entries.size():
		_cards.append(_make_card())
	for i in _cards.size():
		var card: Dictionary = _cards[i]
		var root: Control = card["root"]
		if i < entries.size():
			_fill_card(card, entries[i])
			root.visible = true
		else:
			root.visible = false
	empty_label.visible = entries.is_empty()
	_apply_scroll.call_deferred()


func _fill_card(card: Dictionary, entry: Dictionary) -> void:
	var out_id: String = str(entry["output_id"])
	var amount: int = int(entry["amount"])
	var def: ItemData = Game.items.get_item(out_id)
	var slot: Control = card["slot"]
	if def != null:
		slot.show_item(def, amount)
	else:
		slot.show_empty()
	var name_label: Label = card["name"]
	name_label.text = "%s  x%d" % [str(entry["name"]), amount]
	var ings: Array = card["ings"]
	var ingredients: Array = entry["ingredients"]
	for k in ings.size():
		var pair: Dictionary = ings[k]
		var icon: TextureRect = pair["icon"]
		var label: Label = pair["label"]
		if k < ingredients.size():
			var ing: Dictionary = ingredients[k]
			var ing_def: ItemData = Game.items.get_item(str(ing["id"]))
			icon.texture = null
			if ing_def != null:
				icon.texture = ing_def.icon
			label.text = "x%d %s" % [int(ing["amount"]), Game.items.get_display_name(str(ing["id"]))]
			icon.visible = true
			label.visible = true
		else:
			icon.visible = false
			label.visible = false
	var button: Control = card["button"]
	button.set_meta("recipe_id", str(entry["recipe_id"]))


func _on_create_pressed(button: Control) -> void:
	var recipe_id: String = str(button.get_meta("recipe_id", ""))
	if recipe_id == "" or _dragging:
		return
	var result: Dictionary = controller.craft(recipe_id)
	_set_message(str(result.get("message", "")), COLOR_OK if bool(result.get("ok", false)) else COLOR_BAD)
	rebuild()


func _on_controller_changed() -> void:
	if visible:
		rebuild()


# ---------------------------------------------------------------- rolagem

func _content_height() -> float:
	var h: float = 0.0
	var count: int = 0
	for card in _cards:
		var root: Control = card["root"]
		if root.visible:
			h += root.get_combined_minimum_size().y
			count += 1
	if count > 1:
		h += float(count - 1) * float(list.get_theme_constant("separation"))
	return h


func _max_scroll() -> float:
	return maxf(0.0, _content_height() - list_frame.size.y)


func _apply_scroll() -> void:
	_scroll = clampf(_scroll, 0.0, _max_scroll())
	list.position = Vector2(0, -roundf(_scroll))
	var content: float = _content_height()
	var view: float = list_frame.size.y
	scroll_bar.visible = content > view + 0.5
	if scroll_bar.visible:
		var bar_h: float = maxf(16.0, view * view / content)
		var y: float = (view - bar_h) * (_scroll / maxf(1.0, content - view))
		scroll_bar.position = Vector2(list_frame.size.x - 4.0, roundf(y))
		scroll_bar.size = Vector2(3, roundf(bar_h))


func _on_touch_pressed(index: int, pos: Vector2) -> void:
	if not visible:
		return
	if list_frame.get_global_rect().has_point(pos):
		_drag_index = index
		_drag_moved = 0.0
		_dragging = false


func _on_touch_released(index: int) -> void:
	if index == _drag_index:
		_drag_index = -1
		# o toque que terminou uma rolagem não aperta CRIAR (ui_touch já foi cancelado)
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


# ---------------------------------------------------------------- montagem dos cartões

func _make_card() -> Dictionary:
	var root := PanelContainer.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.custom_minimum_size = Vector2(372, 0)
	var style := StyleBoxTexture.new()
	style.texture = PANEL
	style.texture_margin_left = 8.0
	style.texture_margin_top = 8.0
	style.texture_margin_right = 8.0
	style.texture_margin_bottom = 8.0
	style.content_margin_left = 6.0
	style.content_margin_top = 5.0
	style.content_margin_right = 6.0
	style.content_margin_bottom = 5.0
	root.add_theme_stylebox_override("panel", style)
	list.add_child(root)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	root.add_child(row)

	var slot: Control = SLOT_SCENE.instantiate()
	slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slot)

	var text := VBoxContainer.new()
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.add_theme_constant_override("separation", 3)
	row.add_child(text)

	var name_label := _make_label("", COLOR_TITLE)
	text.add_child(name_label)

	var ing_row := HBoxContainer.new()
	ing_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ing_row.add_theme_constant_override("separation", 3)
	text.add_child(ing_row)
	var ings: Array = []
	for k in MAX_INGREDIENTS:
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(16, 16)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_SCALE
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ing_row.add_child(icon)
		var label := _make_label("", COLOR_TEXT)
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ing_row.add_child(label)
		ings.append({"icon": icon, "label": label})

	var button := NinePatchRect.new()
	button.texture = BUTTON
	button.patch_margin_left = 6
	button.patch_margin_top = 6
	button.patch_margin_right = 6
	button.patch_margin_bottom = 6
	button.custom_minimum_size = Vector2(72, 30)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var caption := _make_label("CRIAR", COLOR_TITLE)
	caption.set_anchors_preset(Control.PRESET_FULL_RECT)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	button.add_child(caption)
	row.add_child(button)
	# O botão só vale na parte visível da lista (clip = ListFrame).
	_ui.register(button, func() -> void: _on_create_pressed(button), list_frame)

	return {"root": root, "slot": slot, "name": name_label, "ings": ings, "button": button}


func _make_label(text_value: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", COLOR_SHADOW)
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	return label


## Mensagem no rodapé do livro (os avisos do canto da tela ficam por baixo do fundo escuro).
func _set_message(text_value: String, color: Color) -> void:
	message_label.text = text_value
	message_label.add_theme_color_override("font_color", color)
	if text_value == "":
		return
	if _message_tween != null and _message_tween.is_valid():
		_message_tween.kill()
	message_label.modulate = Color(1.6, 1.6, 1.3, 1)
	_message_tween = create_tween()
	_message_tween.tween_property(message_label, "modulate", Color.WHITE, 0.4)
