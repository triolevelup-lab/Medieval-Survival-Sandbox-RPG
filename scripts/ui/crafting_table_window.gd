extends Control
## Janela da bancada de trabalho (0.6): grade 3x3 com seta, resultado e situação em cima e, embaixo dela,
## o inventário (20 slots, 5 colunas). Os textos ficam ao lado das grades para tudo caber na tela deitada
## de 640x360 sem encolher os slots (38 px, bons para o dedo).
## É modal: o fundo escurecido bloqueia toques no mundo, joystick, ataque e coleta enquanto está aberta.
## A janela só pede; a criação real é feita por Game.craft_from_grid (tudo ou nada).

signal closed
## 0.6.1: o botão do livro (ao lado de CRIAÇÃO 3x3) foi tocado.
signal book_requested

const ItemData = preload("res://scripts/data/item_data.gd")
const InventoryView = preload("res://scripts/ui/inventory_view.gd")
const SLOT_SCENE: PackedScene = preload("res://scenes/ui/inventory_slot.tscn")
## Largura da coluna de textos ao lado das grades.
const SIDE_WIDTH := 150

@onready var dim: Control = $Dim
@onready var panel: Control = $Panel
@onready var close_button: Control = $Panel/Layout/Header/CloseButton
@onready var craft_panel: VBoxContainer = $Panel/Layout/Craft
@onready var grid: GridContainer = $Panel/Layout/InvRow/Grid
@onready var selected_label: Label = $Panel/Layout/InvRow/InvInfo/SelectedLabel

var _slot_nodes: Array = []
var _selected_index: int = -1
var _bench: Node = null
## 0.6.1: escondida enquanto o Livro de Receitas está aberto por cima (a grade 3x3 continua montada).
var _suspended: bool = false


func setup(ui: Node) -> void:
	grid.columns = Game.config.inventory_columns
	for i in Game.config.inventory_slots:
		var slot: Control = SLOT_SCENE.instantiate()
		grid.add_child(slot)
		_slot_nodes.append(slot)
	# Ordem importa: o fundo (registrado primeiro) só bloqueia; o painel e os slots ficam por cima.
	ui.register(dim)
	ui.register(panel)
	for i in _slot_nodes.size():
		var index: int = i
		ui.register(_slot_nodes[i], func() -> void: _on_slot_pressed(index))
	ui.register(close_button, close)
	craft_panel.setup(ui, 3, 3, "CRIAÇÃO 3x3", _selected_item_id, SIDE_WIDTH)
	craft_panel.grid_changed.connect(refresh)
	craft_panel.book_pressed.connect(func() -> void: book_requested.emit())
	Game.inventory.changed.connect(refresh)
	refresh()


func open(bench: Node) -> void:
	_bench = bench
	_selected_index = -1
	visible = true
	refresh()


## Fecha e esvazia a grade (os materiais nunca saíram do inventário: nada se perde).
func close() -> void:
	if not visible and not _suspended:
		return
	visible = false
	_suspended = false
	craft_panel.clear()
	_bench = null
	closed.emit()


func is_open() -> bool:
	return visible or _suspended


## 0.6.1: esconde a janela SEM esvaziar a grade nem destravar o personagem (o livro abre no lugar dela).
func suspend() -> void:
	if visible:
		_suspended = true
		visible = false


## 0.6.1: volta a mostrar a janela depois que o livro fecha.
func resume() -> void:
	if _suspended:
		_suspended = false
		visible = true
		refresh()


func get_reservations() -> Dictionary:
	return craft_panel.get_reservations()


func get_bench() -> Node:
	return _bench


func refresh() -> void:
	if _slot_nodes.is_empty():
		return
	if _selected_index >= 0 and Game.inventory.get_slot(_selected_index) == null:
		_selected_index = -1
	var shown: Array = InventoryView.free_counts(Game.inventory, craft_panel)
	for i in _slot_nodes.size():
		var node: Control = _slot_nodes[i]
		var data: Variant = Game.inventory.get_slot(i)
		var def: ItemData = null
		if data != null:
			def = Game.items.get_item(str(data["id"]))
		if def == null:
			node.show_empty()
		else:
			var free: int = int(shown[i])
			node.show_item(def, free, free < int(data["count"]) and free == 0)
		node.set_selected(i == _selected_index)
	var id: String = _selected_item_id()
	if id == "":
		selected_label.text = "Toque num item para escolher."
	else:
		selected_label.text = "%s (livre: %d)" % [Game.items.get_display_name(id), craft_panel.free_count(id)]


## Tocar no slot escolhe o item; tocar de novo no mesmo slot desmarca (aí tocar na grade retira materiais).
func _on_slot_pressed(index: int) -> void:
	if index == _selected_index or Game.inventory.get_slot(index) == null:
		_selected_index = -1
	else:
		_selected_index = index
	refresh()


func _selected_item_id() -> String:
	if _selected_index < 0:
		return ""
	var data: Variant = Game.inventory.get_slot(_selected_index)
	if data == null:
		return ""
	return str(data["id"])
