extends VBoxContainer
## Painel de criação reaproveitado pelas duas janelas: grade (2x2 no inventário, 3x3 na bancada),
## seta, slot de resultado, texto de situação e botão LIMPAR. Montado por código em setup().
##
## Como usar (toque ou mouse): selecione um item no inventário e toque numa célula para colocar 1 unidade.
## Tocar de novo na célula com o mesmo item selecionado retira. Sem item selecionado, tocar numa célula
## cheia também retira. Tocar numa célula com outro item selecionado troca o material.
## Tocar no resultado cria o item (uma vez por toque).
##
## Os materiais continuam no inventário enquanto estão na grade (cada célula só reserva 1 unidade):
## nada se perde ao fechar a janela. A criação real acontece em Game.craft_from_grid (tudo ou nada).

signal grid_changed
signal crafted
## 0.6.1: o pequeno botão do Livro de Receitas (ao lado do título da criação) foi tocado.
signal book_pressed

const ItemData = preload("res://scripts/data/item_data.gd")
const CraftingGrid = preload("res://scripts/crafting/crafting_grid.gd")
const CraftingSystem = preload("res://scripts/crafting/crafting_system.gd")
const SLOT_SCENE: PackedScene = preload("res://scenes/ui/inventory_slot.tscn")
const ARROW: Texture2D = preload("res://assets/ui/craft_arrow.png")
const BUTTON: Texture2D = preload("res://assets/ui/btn_action.png")
const BOOK: Texture2D = preload("res://assets/ui/recipe_book.png")

const COLOR_TITLE := Color(0.96, 0.85, 0.54, 1)
const COLOR_TEXT := Color(0.96, 0.93, 0.84, 1)
const COLOR_OK := Color(0.62, 0.9, 0.55, 1)
const COLOR_BAD := Color(1.0, 0.7, 0.45, 1)
const COLOR_SHADOW := Color(0.13, 0.1, 0.17, 1)

var grid: CraftingGrid
## Função sem argumentos que devolve o ID do item selecionado no inventário ("" = nada selecionado).
var selection_provider: Callable = Callable()
## Avisos curtos (ex.: "Sem unidades livres"): função (texto, tipo). Padrão: Game.notice.
var notify: Callable = Callable()

var _cells: Array = []
var _result_slot: Control
var _title: Label
var _status: Label
var _clear_button: Control
var _book_button: Control
var _last_preview: Dictionary = {}


## `side_width` > 0: título, situação e LIMPAR ficam numa coluna à DIREITA do resultado, com essa largura
## (usado na bancada, para a grade 3x3 e o inventário caberem um embaixo do outro na tela de 360 px de altura).
## `side_width` = 0: ficam embaixo da grade (inventário).
func setup(ui: Node, width: int, height: int, title: String, provider: Callable, side_width: int = 0) -> void:
	selection_provider = provider
	grid = CraftingGrid.new()
	grid.setup(width, height)
	add_theme_constant_override("separation", 3)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 4)
	var info_box: Container = self
	_title = _make_label(title, COLOR_TITLE)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# 0.6.1: linha do título com o botão do livro (24x24) logo ao lado.
	var title_row := HBoxContainer.new()
	title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_row.add_theme_constant_override("separation", 4)
	title_row.add_child(_title)
	_book_button = TextureRect.new()
	_book_button.texture = BOOK
	_book_button.custom_minimum_size = Vector2(24, 24)
	_book_button.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_book_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book_button.tooltip_text = "Livro de Receitas"
	title_row.add_child(_book_button)
	if side_width > 0:
		add_child(row)
	else:
		add_child(title_row)
		add_child(row)

	var cell_grid := GridContainer.new()
	cell_grid.columns = width
	cell_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell_grid.add_theme_constant_override("h_separation", 2)
	cell_grid.add_theme_constant_override("v_separation", 2)
	row.add_child(cell_grid)
	for i in width * height:
		var cell: Control = SLOT_SCENE.instantiate()
		cell_grid.add_child(cell)
		_cells.append(cell)

	var arrow := TextureRect.new()
	arrow.texture = ARROW
	arrow.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	arrow.custom_minimum_size = Vector2(24, 38)
	arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(arrow)

	_result_slot = SLOT_SCENE.instantiate()
	_result_slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_result_slot)

	if side_width > 0:
		var side := VBoxContainer.new()
		side.mouse_filter = Control.MOUSE_FILTER_IGNORE
		side.custom_minimum_size = Vector2(side_width, 0)
		side.add_theme_constant_override("separation", 4)
		side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(side)
		side.add_child(title_row)
		info_box = side

	_status = _make_label("", COLOR_TEXT)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(0, 22)
	info_box.add_child(_status)

	_clear_button = _make_button("LIMPAR", Vector2(70, 24))
	info_box.add_child(_clear_button)

	for i in _cells.size():
		var index: int = i
		ui.register(_cells[i], func() -> void: _on_cell_pressed(index))
	ui.register(_result_slot, _on_result_pressed)
	ui.register(_clear_button, clear)
	ui.register(_book_button, func() -> void: book_pressed.emit())
	grid.changed.connect(_on_grid_changed)
	Game.inventory.changed.connect(_on_inventory_changed)
	refresh()


## Esvazia a grade (os materiais nunca saíram do inventário).
func clear() -> void:
	grid.clear()


## Reservas da grade (para o Livro de Receitas não usar o que está na grade): {"wood_plank": 2}.
func get_reservations() -> Dictionary:
	if grid == null:
		return {}
	var recipe = Game.crafting.recipes.find_match(grid.to_ids(), grid.width, grid.height)
	return grid.get_requirements() if recipe == null else recipe.get_requirements()


## Quantas unidades do item a grade reserva (o inventário mostra o restante como "livre").
func reserved(item_id: String) -> int:
	return int(get_reservations().get(item_id, 0))


func free_count(item_id: String) -> int:
	return Game.inventory.get_count(item_id) - reserved(item_id)


func refresh() -> void:
	if grid == null:
		return
	var recipe = Game.crafting.recipes.find_match(grid.to_ids(), grid.width, grid.height)
	for i in _cells.size():
		var node: Control = _cells[i]
		var id: String = grid.get_cell(i)
		var def: ItemData = null
		if id != "":
			def = Game.items.get_item(id)
		if def == null:
			node.show_empty()
		else:
			node.show_item(def, int(recipe.units.get(id, 1)) if recipe != null else 1)
		node.set_selected(false)
	_last_preview = Game.crafting.preview(grid)
	var status: int = int(_last_preview["status"])
	var out_id: String = str(_last_preview["output_id"])
	var out_def: ItemData = null
	if out_id != "":
		out_def = Game.items.get_item(out_id)
	if out_def == null:
		_result_slot.show_empty()
		_result_slot.set_selected(false)
	else:
		_result_slot.show_item(out_def, int(_last_preview["amount"]), status != CraftingSystem.Status.OK)
		_result_slot.set_selected(status == CraftingSystem.Status.OK)
	match status:
		CraftingSystem.Status.OK:
			_set_status("%s x%d - toque para criar" % [out_def.display_name, int(_last_preview["amount"])], COLOR_OK)
		CraftingSystem.Status.EMPTY:
			_set_status("Escolha um item e toque na grade.", COLOR_TEXT)
		_:
			_set_status(CraftingSystem.message(status), COLOR_BAD)
	# O botão fica sempre no lugar (a janela não "pula"); apagado e sem ação quando a grade está vazia.
	var empty: bool = grid.is_empty()
	_clear_button.set_meta("disabled", empty)
	_clear_button.modulate = Color(1, 1, 1, 0.45 if empty else 1.0)


func _set_status(text: String, color: Color) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", color)


func _on_cell_pressed(index: int) -> void:
	var current: String = grid.get_cell(index)
	var selected: String = ""
	if selection_provider.is_valid():
		selected = str(selection_provider.call())
	if selected == "":
		if current != "":
			grid.clear_cell(index)
		return
	if current == selected:
		grid.clear_cell(index)   # tocar de novo com o mesmo item retira
		return
	if free_count(selected) <= 0:
		_notify("Sem unidades livres de %s." % Game.items.get_display_name(selected), "warning")
		return
	grid.set_cell(index, selected)


func _on_result_pressed() -> void:
	var status: int = int(Game.crafting.preview(grid)["status"])
	if status == CraftingSystem.Status.EMPTY:
		return
	if Game.craft_from_grid(grid):
		crafted.emit()
	refresh()


func _on_grid_changed() -> void:
	refresh()
	grid_changed.emit()


## O inventário mudou (criação, coleta, equipar...): a grade nunca pode reservar mais do que existe.
## As células sem material suficiente são esvaziadas (os itens continuam no inventário).
func _on_inventory_changed() -> void:
	var changed_any: bool = false
	var req: Dictionary = grid.get_requirements()
	for id in req.keys():
		var extra: int = int(req[id]) - Game.inventory.get_count(str(id))
		var i: int = grid.size() - 1
		while extra > 0 and i >= 0:
			if grid.get_cell(i) == str(id):
				grid.cells[i] = ""
				extra -= 1
				changed_any = true
			i -= 1
	if changed_any:
		grid.changed.emit()
	else:
		refresh()


func _notify(text: String, kind: String) -> void:
	if notify.is_valid():
		notify.call(text, kind)
	else:
		Game.notice.emit(text, kind)


func _make_label(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", COLOR_SHADOW)
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	return label


func _make_button(text: String, min_size: Vector2) -> Control:
	var button := NinePatchRect.new()
	button.texture = BUTTON
	button.patch_margin_left = 6
	button.patch_margin_top = 6
	button.patch_margin_right = 6
	button.patch_margin_bottom = 6
	button.custom_minimum_size = min_size
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := _make_label(text, COLOR_TITLE)
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	button.add_child(label)
	return button
