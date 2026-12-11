extends PanelContainer
## Janela do inventário: grade 5x4, detalhes do item, equipar/desequipar, dividir pilha e agrupar.
## 0.6: grade pessoal de criação 2x2 (CraftingPanel) e botão COLOCAR para itens colocáveis (bancada).
## Esta interface apenas consulta e comanda os sistemas reais em Game; nenhum dado de item fica aqui.

## Pedido para entrar no modo de posicionamento de um item colocável (o HUD repassa para a cena principal).
signal place_requested(item_id: String)
## 0.6.1: o botão do livro (ao lado de CRIAÇÃO 2x2) foi tocado.
signal book_requested

const ItemData = preload("res://scripts/data/item_data.gd")
const SLOT_SCENE: PackedScene = preload("res://scenes/ui/inventory_slot.tscn")
const EMPTY_WEAPON: Texture2D = preload("res://assets/ui/icon_weapon_empty.png")
const EMPTY_ARMOR: Texture2D = preload("res://assets/ui/icon_armor_empty.png")
const EMPTY_TOOL: Texture2D = preload("res://assets/ui/icon_tool_empty.png")
const InventoryView = preload("res://scripts/ui/inventory_view.gd")

@onready var grid: GridContainer = $Layout/Body/Grid
@onready var name_label: Label = $Layout/Body/Info/NameLabel
@onready var type_label: Label = $Layout/Body/Info/TypeLabel
@onready var desc_label: Label = $Layout/Body/Info/DescLabel
@onready var bonus_label: Label = $Layout/Body/Info/BonusLabel
@onready var equip_button: Control = $Layout/Body/Info/EquipButton
@onready var equip_text: Label = $Layout/Body/Info/EquipButton/Label
@onready var split_button: Control = $Layout/Body/Info/SplitButton
@onready var close_button: Control = $Layout/Header/CloseButton
@onready var weapon_slot: Control = $Layout/Footer/WeaponSlot
@onready var armor_slot: Control = $Layout/Footer/ArmorSlot
@onready var tool_slot: Control = $Layout/Footer/ToolSlot
@onready var pending_label: Label = $Layout/Footer/PendingLabel
@onready var organize_button: Control = $Layout/Footer/OrganizeButton
@onready var craft_panel: VBoxContainer = $Layout/Body/Craft
@onready var place_button: Control = $Layout/Body/Info/PlaceButton

var _slot_nodes: Array = []
var _selected_index: int = -1      # slot do inventário selecionado
var _selected_equip: String = ""
## 0.6.1: escondida enquanto o Livro de Receitas está aberto por cima (a grade 2x2 continua montada).
var _suspended: bool = false   # "weapon", "armor" ou "tool" quando um equipamento ativo está selecionado


func setup(ui: Node) -> void:
	grid.columns = Game.config.inventory_columns
	for i in Game.config.inventory_slots:
		var slot: Control = SLOT_SCENE.instantiate()
		grid.add_child(slot)
		_slot_nodes.append(slot)
	weapon_slot.empty_icon = EMPTY_WEAPON
	armor_slot.empty_icon = EMPTY_ARMOR
	tool_slot.empty_icon = EMPTY_TOOL
	ui.register(self)
	for i in _slot_nodes.size():
		var index: int = i
		ui.register(_slot_nodes[i], func() -> void: _on_slot_pressed(index))
	ui.register(weapon_slot, func() -> void: _on_equipped_pressed("weapon"))
	ui.register(armor_slot, func() -> void: _on_equipped_pressed("armor"))
	ui.register(tool_slot, func() -> void: _on_equipped_pressed("tool"))
	ui.register(close_button, close)
	ui.register(equip_button, _on_equip_pressed)
	ui.register(split_button, _on_split_pressed)
	ui.register(organize_button, _on_organize_pressed)
	ui.register(place_button, _on_place_pressed)
	craft_panel.setup(ui, 2, 2, "CRIAÇÃO 2x2", _selected_item_id)
	craft_panel.grid_changed.connect(refresh)
	craft_panel.book_pressed.connect(func() -> void: book_requested.emit())
	Game.inventory.changed.connect(refresh)
	Game.equipment.changed.connect(func(_slot_name: String) -> void: refresh())
	refresh()


func open() -> void:
	visible = true
	refresh()


## Ao fechar, a grade 2x2 é esvaziada: os materiais nunca saíram do inventário, então nada se perde.
func close() -> void:
	visible = false
	_suspended = false
	if craft_panel.grid != null:
		craft_panel.clear()


func is_open() -> bool:
	return visible or _suspended


## 0.6.1: esconde a janela SEM esvaziar a grade (o livro abre no lugar dela).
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


func refresh() -> void:
	if _slot_nodes.is_empty():
		return
	if _selected_index >= 0 and Game.inventory.get_slot(_selected_index) == null:
		_selected_index = -1
	if _selected_equip != "" and Game.equipment.get_equipped_id(_selected_equip) == "":
		_selected_equip = ""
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
		node.set_selected(_selected_equip == "" and i == _selected_index)
	_refresh_equipped_slot(weapon_slot, "weapon")
	_refresh_equipped_slot(armor_slot, "armor")
	_refresh_equipped_slot(tool_slot, "tool")
	_refresh_info()
	var pending_total: int = Game.inventory.get_pending_total()
	pending_label.text = ""
	if pending_total > 0:
		pending_label.text = "Pendentes: %d" % pending_total


func _refresh_equipped_slot(node: Control, slot_name: String) -> void:
	var def: ItemData = Game.equipment.get_equipped_def(slot_name)
	if def == null:
		node.show_empty()
	else:
		node.show_item(def, 1)
	node.set_selected(_selected_equip == slot_name)


func _refresh_info() -> void:
	var def: ItemData = null
	var count: int = 0
	var equipped_selected: bool = _selected_equip != ""
	if equipped_selected:
		def = Game.equipment.get_equipped_def(_selected_equip)
		count = 1
	elif _selected_index >= 0:
		var data: Variant = Game.inventory.get_slot(_selected_index)
		if data != null:
			def = Game.items.get_item(str(data["id"]))
			count = int(data["count"])
	if def == null:
		name_label.text = "Selecione um item"
		type_label.text = ""
		desc_label.text = "Toque em um item para ver os detalhes."
		bonus_label.text = ""
		equip_button.visible = false
		split_button.visible = false
		place_button.visible = false
		return
	name_label.text = def.display_name
	var type_text: String = def.get_type_label()
	if equipped_selected:
		type_text += " (equipada)"
	elif def.stackable:
		type_text += " - Qtd: %d" % count
	type_label.text = type_text
	desc_label.text = def.description
	var lines: PackedStringArray = def.get_bonus_lines()
	if not equipped_selected:
		var reserved: int = craft_panel.reserved(def.item_id)
		if reserved > 0:
			lines.append("Na grade: %d" % reserved)
	bonus_label.text = "\n".join(lines)
	equip_button.visible = def.is_equipment()
	equip_text.text = "DESEQUIPAR" if equipped_selected else "EQUIPAR"
	split_button.visible = (not equipped_selected) and def.stackable and count >= 2 and Game.inventory.find_empty_slot() >= 0
	# COLOCAR só aparece para itens colocáveis (nunca para armas, armaduras, ferramentas ou materiais).
	place_button.visible = (not equipped_selected) and def.is_placeable()


## Tocar no slot escolhe o item; tocar de novo no mesmo slot desmarca (0.6: aí tocar na grade 2x2 retira materiais).
func _on_slot_pressed(index: int) -> void:
	var was_selected: bool = _selected_equip == "" and index == _selected_index
	_selected_equip = ""
	_selected_index = index if Game.inventory.get_slot(index) != null and not was_selected else -1
	refresh()


func _on_equipped_pressed(slot_name: String) -> void:
	if Game.equipment.get_equipped_id(slot_name) == "":
		_selected_equip = ""
	else:
		_selected_equip = slot_name
	refresh()


func _on_equip_pressed() -> void:
	if _selected_equip != "":
		if Game.unequip_item(_selected_equip):
			_selected_equip = ""
	elif _selected_index >= 0:
		if Game.equip_item(_selected_index):
			_selected_index = -1
	refresh()


func _on_split_pressed() -> void:
	var data: Variant = Game.inventory.get_slot(_selected_index)
	if data == null:
		return
	Game.inventory.split_stack(_selected_index, int(data["count"]) >> 1)
	refresh()


## ID do item do slot selecionado ("" = nenhum). A grade de criação usa isto para saber o que colocar.
func _selected_item_id() -> String:
	if _selected_equip != "" or _selected_index < 0:
		return ""
	var data: Variant = Game.inventory.get_slot(_selected_index)
	if data == null:
		return ""
	return str(data["id"])


func _on_place_pressed() -> void:
	var item_id: String = _selected_item_id()
	if item_id == "":
		return
	var def: ItemData = Game.items.get_item(item_id)
	if def == null or not def.is_placeable():
		return
	place_requested.emit(item_id)


func _on_organize_pressed() -> void:
	_selected_index = -1
	_selected_equip = ""
	Game.inventory.consolidate()
	refresh()
