extends RefCounted
## Equipamentos ativos (arma, armadura e ferramenta). Guarda apenas os IDs; os bônus vêm das definições dos itens.

signal changed(slot_name: String)

enum Result { OK, INVALID, NOT_EQUIPMENT, EMPTY, INVENTORY_FULL }

const ItemDatabase = preload("res://scripts/systems/item_database.gd")
const Inventory = preload("res://scripts/systems/inventory.gd")
const ItemData = preload("res://scripts/data/item_data.gd")

const SLOT_WEAPON := "weapon"
const SLOT_ARMOR := "armor"
const SLOT_TOOL := "tool"
const SLOT_NAMES := ["weapon", "armor", "tool"]

var equipped: Dictionary = {"weapon": "", "armor": "", "tool": ""}

var _db: ItemDatabase
var _inventory: Inventory


func setup(db: ItemDatabase, inventory: Inventory) -> void:
	_db = db
	_inventory = inventory


func reset() -> void:
	equipped = {"weapon": "", "armor": "", "tool": ""}


## Nome do slot de equipamento (weapon/armor/tool) que a definição usa, ou "" se não for equipamento.
func slot_name_for(def: ItemData) -> String:
	match def.equip_slot:
		ItemData.EquipSlot.WEAPON:
			return SLOT_WEAPON
		ItemData.EquipSlot.ARMOR:
			return SLOT_ARMOR
		ItemData.EquipSlot.TOOL:
			return SLOT_TOOL
	return ""


func get_equipped_id(slot_name: String) -> String:
	return str(equipped.get(slot_name, ""))


func get_equipped_def(slot_name: String) -> ItemData:
	var id: String = get_equipped_id(slot_name)
	if id == "":
		return null
	return _db.get_item(id)


## Soma do bônus de um atributo em todos os equipamentos ativos.
func get_bonus(stat: String) -> int:
	var total: int = 0
	for slot_name in SLOT_NAMES:
		var def: ItemData = get_equipped_def(slot_name)
		if def != null:
			total += def.get_bonus(stat)
	return total


## Equipa o item que está no slot do inventário. Se já houver algo equipado,
## o item antigo vai para o mesmo slot do inventário (nada se perde).
func equip_from_inventory(inventory_index: int) -> Result:
	var slot: Variant = _inventory.get_slot(inventory_index)
	if slot == null:
		return Result.INVALID
	var new_id: String = str(slot["id"])
	var def: ItemData = _db.get_item(new_id)
	if def == null or not def.is_equipment():
		return Result.NOT_EQUIPMENT
	var slot_name: String = slot_name_for(def)
	var old_id: String = get_equipped_id(slot_name)
	if old_id != "":
		_inventory.replace_slot(inventory_index, old_id, 1)
	else:
		_inventory.remove_from_slot(inventory_index, 1)
	equipped[slot_name] = new_id
	changed.emit(slot_name)
	return Result.OK


## Desequipa e devolve o item ao inventário. Falha (sem perder nada) se não houver slot livre.
func unequip(slot_name: String) -> Result:
	var id: String = get_equipped_id(slot_name)
	if id == "":
		return Result.EMPTY
	if _inventory.add_item(id, 1) > 0:
		return Result.INVENTORY_FULL
	equipped[slot_name] = ""
	changed.emit(slot_name)
	return Result.OK


## Restaura os equipamentos do save. Retorna os IDs que não puderam ser equipados
## (inexistentes ou no slot errado) para que o chamador os guarde no inventário.
func restore(weapon_id: String, armor_id: String, tool_id: String = "") -> Array:
	reset()
	var rejected: Array = []
	var wanted := {SLOT_WEAPON: weapon_id, SLOT_ARMOR: armor_id, SLOT_TOOL: tool_id}
	for slot_name in wanted.keys():
		var id: String = str(wanted[slot_name])
		if id == "":
			continue
		var def: ItemData = _db.get_item(id)
		if def != null and slot_name_for(def) == slot_name:
			equipped[slot_name] = id
		else:
			rejected.append(id)
	for slot_name in SLOT_NAMES:
		changed.emit(slot_name)
	return rejected
