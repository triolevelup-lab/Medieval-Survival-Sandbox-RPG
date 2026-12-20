extends RefCounted
## Catálogo das peças de construção: carrega todos os .tres da pasta PIECE_DIR, confere cada um e
## responde consultas por ID, categoria e subcategoria. Peça inválida fica de fora com aviso no Output.

const BuildPieceData = preload("res://scripts/data/build_piece_data.gd")
const ItemDatabase = preload("res://scripts/systems/item_database.gd")
const PIECE_DIR := "res://data/building_pieces"

var _pieces: Dictionary = {}
var _order: Array = []
var errors: PackedStringArray = PackedStringArray()


func load_all(items: ItemDatabase, dir: String = PIECE_DIR) -> void:
	_pieces.clear()
	_order.clear()
	errors.clear()
	var names: Array = []
	for file_name in DirAccess.get_files_at(dir):
		var clean: String = file_name.trim_suffix(".remap")
		if clean.ends_with(".tres") or clean.ends_with(".res"):
			names.append(clean)
	names.sort()
	for clean in names:
		var piece: BuildPieceData = load(dir + "/" + str(clean)) as BuildPieceData
		if piece == null:
			_error("arquivo de peça inválido: " + str(clean))
			continue
		var problems: PackedStringArray = validate(piece, items)
		if not problems.is_empty():
			for p in problems:
				_error("'%s': %s" % [piece.piece_id, p])
			continue
		_pieces[piece.piece_id] = piece
		_order.append(piece.piece_id)
	print("[Construção 0.7] Peças carregadas: %d (%d com problema)" % [_pieces.size(), errors.size()])


func validate(piece: BuildPieceData, items: ItemDatabase) -> PackedStringArray:
	var p := PackedStringArray()
	if piece.piece_id == "":
		p.append("piece_id vazio")
		return p
	if _pieces.has(piece.piece_id):
		p.append("piece_id repetido")
	if piece.material_costs.is_empty():
		p.append("sem custo de material")
	for id in piece.material_costs.keys():
		if items != null and not items.has_item(str(id)):
			p.append("material inexistente: " + str(id))
		if int(piece.material_costs[id]) <= 0:
			p.append("custo inválido para " + str(id))
	if piece.is_cell() and piece.tile_atlas == null:
		p.append("peça de célula sem tile_atlas")
	if not piece.is_cell() and piece.sprite_frames == null:
		p.append("peça sem sprite_frames")
	if piece.rotation_steps < 1 or piece.rotation_steps > 4:
		p.append("rotation_steps deve ser 1, 2 ou 4")
	return p


func _error(text: String) -> void:
	errors.append(text)
	push_warning("Construção: " + text)


func has_piece(piece_id: String) -> bool:
	return _pieces.has(piece_id)


func get_piece(piece_id: String) -> BuildPieceData:
	return _pieces.get(piece_id, null)


func count() -> int:
	return _pieces.size()


func all_ids() -> Array:
	return _order.duplicate()


## Peças habilitadas de uma categoria (BuildPieceData.Category), opcionalmente de um material ("wood"/"stone").
func get_by_category(category: int, material: String = "") -> Array:
	var list: Array = []
	for id in _order:
		var piece: BuildPieceData = _pieces[id]
		if not piece.enabled or piece.category != category:
			continue
		if material != "" and piece.material_type != material:
			continue
		list.append(piece)
	return list


func get_cost(piece_id: String) -> Dictionary:
	var piece: BuildPieceData = get_piece(piece_id)
	if piece == null:
		return {}
	return piece.material_costs.duplicate()
