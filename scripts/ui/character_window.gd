extends PanelContainer
## Janela do personagem: mostra os valores REAIS do jogo (jogador, progressão e equipamentos).
## Não existe ficha paralela: tudo é consultado nos sistemas no momento de exibir.

const ItemData = preload("res://scripts/data/item_data.gd")
const EMPTY_WEAPON: Texture2D = preload("res://assets/ui/icon_weapon_empty.png")
const EMPTY_ARMOR: Texture2D = preload("res://assets/ui/icon_armor_empty.png")
const EMPTY_TOOL: Texture2D = preload("res://assets/ui/icon_tool_empty.png")

@onready var weapon_slot: Control = $Layout/Body/EquipColumn/WeaponRow/WeaponSlot
@onready var armor_slot: Control = $Layout/Body/EquipColumn/ArmorRow/ArmorSlot
@onready var tool_slot: Control = $Layout/Body/EquipColumn/ToolRow/ToolSlot
@onready var weapon_name: Label = $Layout/Body/EquipColumn/WeaponRow/WeaponText/WeaponName
@onready var armor_name: Label = $Layout/Body/EquipColumn/ArmorRow/ArmorText/ArmorName
@onready var tool_name: Label = $Layout/Body/EquipColumn/ToolRow/ToolText/ToolName
@onready var sel_bonus: Label = $Layout/Body/EquipColumn/SelBonus
@onready var unequip_button: Control = $Layout/Body/EquipColumn/UnequipButton
@onready var close_button: Control = $Layout/Header/CloseButton
@onready var level_label: Label = $Layout/Body/StatsColumn/LevelLabel
@onready var xp_label: Label = $Layout/Body/StatsColumn/XpLabel
@onready var hp_label: Label = $Layout/Body/StatsColumn/HpLabel
@onready var strength_label: Label = $Layout/Body/StatsColumn/StrengthLabel
@onready var base_damage_label: Label = $Layout/Body/StatsColumn/BaseDamageLabel
@onready var strength_bonus_label: Label = $Layout/Body/StatsColumn/StrengthBonusLabel
@onready var equip_bonus_label: Label = $Layout/Body/StatsColumn/EquipBonusLabel
@onready var final_damage_label: Label = $Layout/Body/StatsColumn/FinalDamageLabel

var _player: Node
var _selected: String = ""


func setup(ui: Node, player: Node) -> void:
	_player = player
	weapon_slot.empty_icon = EMPTY_WEAPON
	armor_slot.empty_icon = EMPTY_ARMOR
	tool_slot.empty_icon = EMPTY_TOOL
	ui.register(self)
	ui.register(weapon_slot, func() -> void: _select("weapon"))
	ui.register(armor_slot, func() -> void: _select("armor"))
	ui.register(tool_slot, func() -> void: _select("tool"))
	ui.register(unequip_button, _on_unequip_pressed)
	ui.register(close_button, close)
	Game.progression.xp_changed.connect(func(_l: int, _x: int, _r: int) -> void: refresh())
	Game.progression.leveled_up.connect(func(_n: int, _g: int) -> void: refresh())
	Game.equipment.changed.connect(func(_s: String) -> void: refresh())
	player.health_changed.connect(func(_c: int, _m: int) -> void: refresh())
	refresh()


func open() -> void:
	visible = true
	refresh()


func close() -> void:
	visible = false


func is_open() -> bool:
	return visible


func _select(slot_name: String) -> void:
	if Game.equipment.get_equipped_id(slot_name) == "":
		_selected = ""
	else:
		_selected = slot_name
	refresh()


func _on_unequip_pressed() -> void:
	if _selected != "" and Game.unequip_item(_selected):
		_selected = ""
	refresh()


func refresh() -> void:
	if not visible or _player == null:
		return
	if _selected != "" and Game.equipment.get_equipped_id(_selected) == "":
		_selected = ""
	var weapon: ItemData = Game.equipment.get_equipped_def("weapon")
	var armor: ItemData = Game.equipment.get_equipped_def("armor")
	var equipped_tool: ItemData = Game.equipment.get_equipped_def("tool")
	_show_equipped(weapon_slot, weapon_name, weapon, "weapon")
	_show_equipped(armor_slot, armor_name, armor, "armor")
	_show_equipped(tool_slot, tool_name, equipped_tool, "tool")
	# atributos reais
	level_label.text = "Nível: %d" % Game.progression.level
	xp_label.text = "XP: %d/%d" % [Game.progression.xp, Game.progression.required_xp()]
	var hp_text: String = "Vida: %d/%d" % [int(_player.health), int(_player.max_health)]
	var hp_bonus: int = Game.equipment.get_bonus(ItemData.STAT_MAX_HEALTH)
	if hp_bonus > 0:
		hp_text += " (+%d)" % hp_bonus
	hp_label.text = hp_text
	# dano: o jogador entrega o mesmo cálculo usado no ataque (Game.get_damage_breakdown)
	var damage: Dictionary = Game.get_damage_breakdown(int(_player.damage_min), int(_player.damage_max))
	var strength: int = int(damage["strength"])
	var base_min: int = int(damage["base_min"])
	var base_max: int = int(damage["base_max"])
	var strength_bonus: int = int(damage["strength_bonus"])
	var equipment_bonus: int = int(damage["equipment_bonus"])
	strength_label.text = "Força: +%d" % strength
	base_damage_label.text = "Dano base: %d-%d" % [base_min, base_max]
	strength_bonus_label.text = "Bônus de Força: +%d" % strength_bonus
	equip_bonus_label.text = "Bônus de equipamento: +%d" % equipment_bonus
	var final_range: Vector2i = _player.get_damage_range()
	final_damage_label.text = "Dano final: %d-%d" % [final_range.x, final_range.y]
	# item selecionado
	var selected_def: ItemData = null
	if _selected != "":
		selected_def = Game.equipment.get_equipped_def(_selected)
	if selected_def == null:
		sel_bonus.text = "Toque em um equipamento para ver os bônus."
	else:
		sel_bonus.text = "\n".join(selected_def.get_bonus_lines())
	unequip_button.visible = selected_def != null


func _show_equipped(slot_node: Control, name_node: Label, def: ItemData, slot_name: String) -> void:
	if def == null:
		slot_node.show_empty()
		name_node.text = "-"
	else:
		slot_node.show_item(def, 1)
		name_node.text = def.display_name
	slot_node.set_selected(_selected == slot_name)
