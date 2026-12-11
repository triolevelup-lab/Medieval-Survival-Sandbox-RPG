extends RefCounted
## Grade de construção (0.7): quem ocupa cada célula, borda e vértice. Só dados (IDs), nada de nós.
##
## Coordenadas (MapData.TILE_SIZE = 32):
## - célula (x, y): o quadrado de (x*32, y*32) a (x*32+32, y*32+32). Camadas separadas para piso e telhado.
## - borda H (x, y): a linha de cima da célula (x, y) — parede leste-oeste. Chave Vector3i(0, x, y).
## - borda V (x, y): a linha da esquerda da célula (x, y) — parede norte-sul. Chave Vector3i(1, x, y).
## - vértice (x, y): o canto de cima/esquerda da célula (x, y).
## Rotação de uma peça de borda em relação à célula escolhida: 0 = sul, 1 = oeste, 2 = norte, 3 = leste.

const TILE := 32
const H := 0
const V := 1

var floors: Dictionary = {}     # Vector2i -> structure_id
var roofs: Dictionary = {}      # Vector2i -> structure_id
var edges: Dictionary = {}      # Vector3i -> structure_id
var vertices: Dictionary = {}   # Vector2i -> structure_id


func clear() -> void:
	floors.clear()
	roofs.clear()
	edges.clear()
	vertices.clear()


## Borda ocupada por uma peça de borda colocada na célula `cell` com a rotação `rot`.
static func edge_for(cell: Vector2i, rot: int) -> Vector3i:
	match posmod(rot, 4):
		0:
			return Vector3i(H, cell.x, cell.y + 1)
		1:
			return Vector3i(V, cell.x, cell.y)
		2:
			return Vector3i(H, cell.x, cell.y)
	return Vector3i(V, cell.x + 1, cell.y)


## Posição do nó no mundo (o ponto de apoio usado na ordenação por Y).
static func edge_position(e: Vector3i) -> Vector2:
	if e.x == H:
		return Vector2(e.y * TILE + TILE * 0.5, e.z * TILE)
	return Vector2(e.y * TILE, e.z * TILE + TILE)


## As duas pontas (vértices) de uma borda.
static func edge_vertices(e: Vector3i) -> Array:
	if e.x == H:
		return [Vector2i(e.y, e.z), Vector2i(e.y + 1, e.z)]
	return [Vector2i(e.y, e.z), Vector2i(e.y, e.z + 1)]


## As células dos dois lados de uma borda.
static func edge_cells(e: Vector3i) -> Array:
	if e.x == H:
		return [Vector2i(e.y, e.z - 1), Vector2i(e.y, e.z)]
	return [Vector2i(e.y - 1, e.z), Vector2i(e.y, e.z)]


## As quatro bordas de uma célula: [norte, leste, sul, oeste].
static func cell_edges(c: Vector2i) -> Array:
	return [Vector3i(H, c.x, c.y), Vector3i(V, c.x + 1, c.y), Vector3i(H, c.x, c.y + 1), Vector3i(V, c.x, c.y)]


## As bordas que tocam um vértice: {"left", "right", "up", "down"}.
static func vertex_edges(v: Vector2i) -> Dictionary:
	return {
		"left": Vector3i(H, v.x - 1, v.y),
		"right": Vector3i(H, v.x, v.y),
		"up": Vector3i(V, v.x, v.y - 1),
		"down": Vector3i(V, v.x, v.y),
	}


static func cell_vertices(c: Vector2i) -> Array:
	return [c, Vector2i(c.x + 1, c.y), Vector2i(c.x, c.y + 1), Vector2i(c.x + 1, c.y + 1)]


func cell_layer(is_roof: bool) -> Dictionary:
	return roofs if is_roof else floors


func get_edge(e: Vector3i) -> String:
	return str(edges.get(e, ""))


func get_vertex(v: Vector2i) -> String:
	return str(vertices.get(v, ""))


func get_floor(c: Vector2i) -> String:
	return str(floors.get(c, ""))


func get_roof(c: Vector2i) -> String:
	return str(roofs.get(c, ""))


func is_empty() -> bool:
	return floors.is_empty() and roofs.is_empty() and edges.is_empty() and vertices.is_empty()
