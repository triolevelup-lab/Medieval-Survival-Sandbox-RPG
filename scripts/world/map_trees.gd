extends RefCounted
## Atualização 0.5.1 (Harvestable World Integration): as árvores que eram só desenho no mapa (tiles das
## camadas Objects e Canopy) viram recursos coletáveis (ResourceNodes), reaproveitando a MESMA cena e o MESMO
## script do carvalho do 0.5. Não existe um segundo sistema de coleta.
##
## Este arquivo concentra a LÓGICA: conferir, remover só os tiles das árvores convertidas, criar os nós e
## validar o resultado. Os DADOS ficam em outros lugares:
##   - tree_placements.gd ................. lista fixa (TREE_PLACEMENTS): ID, coordenada de origem, variante, tipo
##   - data/resources/oak_tree_map_a|b.tres  texturas (Saudável / Danificada / Toco) e valores de jogo
##
## Nada é sorteado e nenhum pixel é lido durante o jogo: cada árvore é reconhecida pela COORDENADA DE ATLAS
## dos seus quatro tiles. Se os tiles não estiverem onde a lista diz, a árvore NÃO é convertida e o motivo
## (coordenada, camada, atlas, motivo) vai para o log, sem mexer no mapa.

const MapData = preload("res://scripts/map_data.gd")
const Placements = preload("res://scripts/world/tree_placements.gd")

## Cena de cada tipo de recurso. Hoje só o carvalho (a mesma cena dos quatro carvalhos de world.tscn).
const NODE_SCENES: Dictionary = {
	"oak_tree": preload("res://scenes/resource_nodes/oak_tree.tscn"),
}

## Dados de cada variante visual (texturas Saudável / Danificada / Toco). O resto é idêntico ao carvalho do 0.5:
## Resource ID oak_tree, 3 de vida, Machado Simples (poder 1), 3 Madeira, cai como "Tombar", sem renascimento.
const VARIANT_DATA: Dictionary = {
	"A": preload("res://data/resources/oak_tree_map_a.tres"),
	"B": preload("res://data/resources/oak_tree_map_b.tres"),
}

## Tiles (coordenadas de atlas) de cada variante. Tronco na camada Objects; copa na camada Canopy, UMA LINHA ACIMA.
const VARIANT_TILES: Dictionary = {
	"A": {"obj_l": Vector2i(2, 2), "obj_r": Vector2i(3, 2), "can_l": Vector2i(0, 2), "can_r": Vector2i(1, 2)},
	"B": {"obj_l": Vector2i(6, 2), "obj_r": Vector2i(7, 2), "can_l": Vector2i(4, 2), "can_r": Vector2i(5, 2)},
}
## Todos os atlas de tronco / copa de árvore (para achar sobras depois da conversão).
const TRUNK_ATLAS: Array = [Vector2i(2, 2), Vector2i(3, 2), Vector2i(6, 2), Vector2i(7, 2)]
const CANOPY_ATLAS: Array = [Vector2i(0, 2), Vector2i(1, 2), Vector2i(4, 2), Vector2i(5, 2)]

## A origem do nó é a BASE DO TRONCO: meio das duas células do tronco (x) e 30 px abaixo do topo delas (y).
const ORIGIN_DY := 30


# ---------------------------------------------------------------- convenções (ID, posição, tiles)

## ID estável derivado da coordenada de origem: célula do tronco esquerdo, 2 dígitos cada (oak_map_02_01).
static func make_id(cell: Vector2i) -> String:
	return "oak_map_%02d_%02d" % [cell.x, cell.y]


## Posição de mundo (base do tronco) de uma árvore cuja origem é `cell`.
static func origin_for(cell: Vector2i) -> Vector2:
	return Vector2((cell.x + 1) * MapData.TILE_SIZE, cell.y * MapData.TILE_SIZE + ORIGIN_DY)


## Chaves dos 4 tiles de uma árvore (usadas para detectar duas árvores disputando o mesmo tile).
static func tile_keys(cell: Vector2i) -> PackedStringArray:
	return PackedStringArray([
		"Objects:%d:%d" % [cell.x, cell.y],
		"Objects:%d:%d" % [cell.x + 1, cell.y],
		"Canopy:%d:%d" % [cell.x, cell.y - 1],
		"Canopy:%d:%d" % [cell.x + 1, cell.y - 1],
	])


# ---------------------------------------------------------------- 1) conferir (nada é alterado aqui)

## Confere cada entrada de TREE_PLACEMENTS contra o mapa e decide o que pode ser convertido.
## `taken_ids`: IDs já usados por recursos que existem na cena (oak_01.., stone_01..) -> {id: nome do nó}.
## Retorna {"accepted": [entradas válidas], "rejected": [recusas]}. Cada recusa tem:
## id, tree_cell, cell (tile com problema), layer, atlas (o que foi encontrado) e reason.
static func plan(objects: TileMapLayer, canopy: TileMapLayer, taken_ids: Dictionary) -> Dictionary:
	var accepted: Array = []
	var rejected: Array = []
	var ids: Dictionary = taken_ids.duplicate()
	var claimed: Dictionary = {}
	for entry in Placements.TREE_PLACEMENTS:
		var p: Dictionary = entry
		var problem: Dictionary = _entry_problem(p, objects, canopy, ids, claimed)
		if not problem.is_empty():
			rejected.append(problem)
			continue
		var id: String = str(p["id"])
		var cell: Vector2i = p["cell"]
		ids[id] = "TREE_PLACEMENTS"
		for key in tile_keys(cell):
			claimed[key] = id
		accepted.append(p)
	return {"accepted": accepted, "rejected": rejected}


static func _entry_problem(p: Dictionary, objects: TileMapLayer, canopy: TileMapLayer, ids: Dictionary, claimed: Dictionary) -> Dictionary:
	var id: String = str(p.get("id", ""))
	var raw_cell: Variant = p.get("cell", null)
	if typeof(raw_cell) != TYPE_VECTOR2I:
		return _problem(id, Vector2i(-1, -1), Vector2i(-1, -1), "dados", Vector2i(-1, -1), "a entrada não tem 'cell' (Vector2i)")
	var cell: Vector2i = raw_cell
	if id == "":
		return _problem(id, cell, cell, "dados", Vector2i(-1, -1), "entrada sem 'id'")
	if ids.has(id):
		return _problem(id, cell, cell, "dados", Vector2i(-1, -1), "ID repetido (já usado por '%s'): esta árvore NÃO foi convertida e não herda o estado de outra" % str(ids[id]))
	var variant: String = str(p.get("variant", ""))
	if not VARIANT_TILES.has(variant) or not VARIANT_DATA.has(variant):
		return _problem(id, cell, cell, "dados", Vector2i(-1, -1), "variante desconhecida '%s' (use A ou B)" % variant)
	var type_id: String = str(p.get("type", ""))
	if not NODE_SCENES.has(type_id):
		return _problem(id, cell, cell, "dados", Vector2i(-1, -1), "tipo de recurso desconhecido '%s'" % type_id)
	var variant_res: Resource = VARIANT_DATA[variant]
	if str(variant_res.get("resource_id")) != type_id:
		return _problem(id, cell, cell, "dados", Vector2i(-1, -1), "os dados da variante %s são do recurso '%s', não de '%s'" % [variant, str(variant_res.get("resource_id")), type_id])
	for key in tile_keys(cell):
		if claimed.has(key):
			return _problem(id, cell, cell, key.get_slice(":", 0), Vector2i(-1, -1), "tile já usado pela árvore '%s' (sobreposição)" % str(claimed[key]))
	var tiles: Dictionary = VARIANT_TILES[variant]
	var found: Dictionary = _tile_problem(objects, "Objects", cell, tiles["obj_l"], id, cell)
	if found.is_empty():
		found = _tile_problem(objects, "Objects", cell + Vector2i(1, 0), tiles["obj_r"], id, cell)
	if found.is_empty():
		found = _tile_problem(canopy, "Canopy", cell + Vector2i(0, -1), tiles["can_l"], id, cell)
	if found.is_empty():
		found = _tile_problem(canopy, "Canopy", cell + Vector2i(1, -1), tiles["can_r"], id, cell)
	return found


static func _tile_problem(layer: TileMapLayer, layer_name: String, tile_cell: Vector2i, expected: Vector2i, id: String, tree_cell: Vector2i) -> Dictionary:
	if layer.get_cell_source_id(tile_cell) != MapData.SOURCE_ID:
		return _problem(id, tree_cell, tile_cell, layer_name, Vector2i(-1, -1), "não há tile nessa célula (esperado o atlas %s)" % str(expected))
	var atlas: Vector2i = layer.get_cell_atlas_coords(tile_cell)
	if atlas != expected:
		return _problem(id, tree_cell, tile_cell, layer_name, atlas, "atlas diferente do esperado %s" % str(expected))
	return {}


static func _problem(id: String, tree_cell: Vector2i, tile_cell: Vector2i, layer_name: String, atlas: Vector2i, reason: String) -> Dictionary:
	return {"id": id, "tree_cell": tree_cell, "cell": tile_cell, "layer": layer_name, "atlas": atlas, "reason": reason}


# ---------------------------------------------------------------- 2) remover tiles  /  3-4) criar nós com ID

## Remove SÓ os quatro tiles de UMA árvore convertida (as camadas continuam com tudo o mais: arbustos, pedras...).
static func erase_tiles(objects: TileMapLayer, canopy: TileMapLayer, cell: Vector2i) -> void:
	objects.erase_cell(cell)
	objects.erase_cell(cell + Vector2i(1, 0))
	canopy.erase_cell(cell + Vector2i(0, -1))
	canopy.erase_cell(cell + Vector2i(1, -1))


## Cria o nó de UMA árvore (ainda fora da cena): mesma cena do carvalho, dados da variante, node_id fixo, posição
## da base do tronco. `data` e `node_id` precisam estar prontos ANTES de o nó entrar na cena (o _ready lê os dados).
static func create_node(p: Dictionary) -> Node2D:
	var cell: Vector2i = p["cell"]
	var scene: PackedScene = NODE_SCENES[str(p["type"])]
	var node: Node2D = scene.instantiate() as Node2D
	node.name = str(p["id"])
	node.position = origin_for(cell)
	node.set("data", VARIANT_DATA[str(p["variant"])])
	node.set("node_id", str(p["id"]))
	node.set("reach_bonus", float(p.get("reach", 0)))
	node.set("bar_dy", float(p.get("bar_dy", 9)))
	node.set("marker_on_top", true)
	return node


# ---------------------------------------------------------------- validação do mapa (relatório para o log)

## Tiles de árvore que continuam desenhados depois da conversão (esperado: nenhum).
static func leftover_tiles(objects: TileMapLayer, canopy: TileMapLayer) -> Array:
	var out: Array = []
	for obj_cell in objects.get_used_cells():
		var obj_atlas: Vector2i = objects.get_cell_atlas_coords(obj_cell)
		if TRUNK_ATLAS.has(obj_atlas):
			out.append(_problem("", Vector2i(-1, -1), obj_cell, "Objects", obj_atlas, "tile de tronco de árvore ainda desenhado no mapa (a árvore não foi convertida ou não consta em TREE_PLACEMENTS)"))
	for can_cell in canopy.get_used_cells():
		var can_atlas: Vector2i = canopy.get_cell_atlas_coords(can_cell)
		if CANOPY_ATLAS.has(can_atlas):
			out.append(_problem("", Vector2i(-1, -1), can_cell, "Canopy", can_atlas, "tile de copa de árvore ainda desenhado no mapa (a árvore não foi convertida ou não consta em TREE_PLACEMENTS)"))
	return out


## Confere o resultado da conversão. `accepted` e `created` andam juntos (mesma ordem). `existing` = recursos
## que já estavam na cena antes (oak_01.., stone_01..). Retorna {"ok", "lines", "converted", "total", ...}.
static func report(objects: TileMapLayer, canopy: TileMapLayer, plan_result: Dictionary, accepted: Array, created: Array, existing: Array) -> Dictionary:
	var rejected: Array = plan_result["rejected"]
	var leftovers: Array = leftover_tiles(objects, canopy)
	var total: int = Placements.TREE_PLACEMENTS.size()
	var count_a: int = 0
	var count_b: int = 0
	var wrong_position: int = 0
	var wrong_id: int = 0
	var duplicate_ids: int = 0
	var duplicate_positions: int = 0
	var overlaps: int = 0
	var seen_ids: Dictionary = {}
	var seen_positions: Dictionary = {}
	var blocking: Array = []
	for old in existing:
		var old_node: Node2D = old as Node2D
		if old_node == null:
			continue
		var old_id: String = str(old_node.get("node_id"))
		if old_id != "":
			seen_ids[old_id] = true
		seen_positions[Vector2i(old_node.global_position)] = true
		var old_rect: Rect2 = old_node.call("get_blocking_rect")
		blocking.append(old_rect)
	for i in created.size():
		var p: Dictionary = accepted[i]
		var node: Node2D = created[i]
		var cell: Vector2i = p["cell"]
		if str(p["variant"]) == "A":
			count_a += 1
		else:
			count_b += 1
		var id: String = str(node.get("node_id"))
		if node.position != origin_for(cell):
			wrong_position += 1
		if id != make_id(cell):
			wrong_id += 1
		if seen_ids.has(id):
			duplicate_ids += 1
		seen_ids[id] = true
		var pos: Vector2i = Vector2i(node.position)
		if seen_positions.has(pos):
			duplicate_positions += 1
		seen_positions[pos] = true
		var rect: Rect2 = node.call("get_blocking_rect")
		for other in blocking:
			var other_rect: Rect2 = other
			if rect.intersects(other_rect):
				overlaps += 1
		# Só os recursos que já existiam entram na lista de comparação: entre as árvores convertidas, a conferência
		# dos 4 tiles (tile_keys) já garante que nenhuma divide tronco ou copa com outra.
	var ok: bool = rejected.is_empty() and leftovers.is_empty() and created.size() == total
	ok = ok and wrong_position == 0 and duplicate_ids == 0 and duplicate_positions == 0 and overlaps == 0
	var lines: PackedStringArray = PackedStringArray()
	lines.append("[Árvores do mapa 0.5.1] %d/%d convertidas (A=%d, B=%d) | já existiam na cena: %d recursos | tiles de árvore restantes: %d | IDs duplicados: %d | posições repetidas: %d | sobreposições: %d | posições erradas: %d%s" % [
		created.size(), total, count_a, count_b, existing.size(), leftovers.size(), duplicate_ids, duplicate_positions, overlaps, wrong_position,
		"  => OK" if ok else "  => ATENÇÃO"])
	if wrong_id > 0:
		lines.append("  aviso: %d ID(s) não seguem a convenção oak_map_<coluna>_<linha> da coordenada de origem" % wrong_id)
	for r in rejected:
		var rej: Dictionary = r
		lines.append("  NÃO convertida: %s | origem %s | tile %s | camada %s | atlas encontrado %s | motivo: %s" % [str(rej["id"]), str(rej["tree_cell"]), str(rej["cell"]), str(rej["layer"]), str(rej["atlas"]), str(rej["reason"])])
	for l in leftovers:
		var left: Dictionary = l
		lines.append("  sobra no mapa: tile %s | camada %s | atlas %s | %s" % [str(left["cell"]), str(left["layer"]), str(left["atlas"]), str(left["reason"])])
	return {"ok": ok, "lines": lines, "converted": created.size(), "total": total, "variant_a": count_a, "variant_b": count_b,
		"rejected": rejected.size(), "leftover": leftovers.size()}
