extends RefCounted
## Catálogo de itens: carrega todos os arquivos .tres de res://data/items/ e permite buscar por ID.
## Para criar um item novo basta adicionar um .tres nessa pasta (nenhum código precisa mudar).

const ItemData = preload("res://scripts/data/item_data.gd")
const ITEM_DIR := "res://data/items"

var _items: Dictionary = {}


func load_all() -> void:
	_items.clear()
	var files: PackedStringArray = DirAccess.get_files_at(ITEM_DIR)
	if files.is_empty():
		push_error("ItemDatabase: nenhuma definição de item encontrada em " + ITEM_DIR)
		return
	for file_name in files:
		# Em jogos exportados, os recursos aparecem com o sufixo ".remap".
		var clean: String = file_name.trim_suffix(".remap")
		if not clean.ends_with(".tres") and not clean.ends_with(".res"):
			continue
		var res: Resource = load(ITEM_DIR + "/" + clean)
		var item := res as ItemData
		if item == null or item.item_id == "":
			push_warning("ItemDatabase: arquivo de item inválido: " + clean)
			continue
		if _items.has(item.item_id):
			push_warning("ItemDatabase: ID de item repetido: " + item.item_id)
			continue
		_items[item.item_id] = item


func has_item(item_id: String) -> bool:
	return _items.has(item_id)


## Retorna a definição do item, ou null se o ID não existir.
func get_item(item_id: String) -> ItemData:
	return _items.get(item_id, null)


func get_display_name(item_id: String) -> String:
	var item: ItemData = get_item(item_id)
	if item == null:
		return item_id
	return item.display_name


func get_all_ids() -> Array:
	return _items.keys()


## Item colocável que cria a estrutura deste tipo (ex.: "workbench"), ou null se o tipo não existir.
func get_placeable(structure_type: String) -> ItemData:
	if structure_type == "":
		return null
	for id in _items.keys():
		var item: ItemData = _items[id]
		if item.is_placeable() and item.placeable_type == structure_type:
			return item
	return null
