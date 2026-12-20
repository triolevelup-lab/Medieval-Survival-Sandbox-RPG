extends RefCounted
## Conexões automáticas (0.7). Atualiza SÓ a região que mudou:
## - pisos e telhados: escolhe o quadro do atlas pela máscara de vizinhos (N=1, L=2, S=4, O=8). Pisos se ligam
##   com pisos do mesmo material; telhados se ligam com qualquer telhado (formam uma cobertura contínua);
## - paredes, portas, janelas, arcos e cercas: desenha uma junta (poste) em cada vértice onde há canto (L), T,
##   cruz, ponta exposta ou encontro com parede norte-sul. Em trechos retos leste-oeste não há junta (emenda lisa).
##   Num vértice com pilar/coluna, o próprio pilar faz a junta.

const Stream = preload("res://scripts/building/building_stream.gd")
const Grid = preload("res://scripts/building/building_grid.gd")
const BuildPieceData = preload("res://scripts/data/build_piece_data.gd")
const POSTS_SHEET: Texture2D = preload("res://assets/building/details/wall_joints_sheet.png")
const FRAME := Vector2i(56, 104)
const ANCHOR := Vector2(28, 96)
## Índice do quadro no atlas das juntas (gerado com a arte): grupo_altura_tipo.
const POST_INDEX := {
	"wall_wood_56_full": 0, "wall_wood_56_cap": 1, "wall_wood_28_full": 2, "wall_wood_28_cap": 3,
	"wall_stone_56_full": 4, "wall_stone_56_cap": 5, "wall_stone_28_full": 6, "wall_stone_28_cap": 7,
	"fence_wood_24_full": 8, "fence_wood_24_cap": 9, "fence_stone_28_full": 10, "fence_stone_28_cap": 11,
}

var system: Node                 # BuildingSystem
var _posts: Dictionary = {}      # Vector2i -> Sprite2D


func setup(building_system: Node) -> void:
	system = building_system


# ---------------------------------------------------------------- pisos e telhados

## 0.7.1: só peças PRONTAS entram nas conexões (a peça em construção mostra o próprio andaime).
func _piece(sid: String) -> Stream.Entry:
	if sid == "":
		return null
	var p: Stream.Entry = system.stream.entries.get(sid)
	if p == null or p.state != 2:
		return null
	return p


func _connects(a: Stream.Entry, b: Stream.Entry) -> bool:
	if a == null or b == null:
		return false
	if a.data.is_roof():
		return b.data.is_roof()
	return b.data.category == a.data.category and b.data.material_type == a.data.material_type


func refresh_cell(c: Vector2i) -> void:
	for layer in [system.grid.floors, system.grid.roofs]:
		var me: Stream.Entry = _piece(str(layer.get(c, "")))
		if me == null or not system.pieces.has(layer[c]):
			continue
		var m: int = 0
		var bits := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
		for i in 4:
			var other: Stream.Entry = _piece(str(layer.get(c + bits[i], "")))
			if _connects(me, other):
				m |= 1 << i
		system.pieces[layer[c]].set_mask(m)


## Atualiza as células e as vizinhas (uma peça nova muda a borda das peças ao lado).
func refresh_cells_around(cells: Array) -> void:
	var done: Dictionary = {}
	for c in cells:
		var cc: Vector2i = c
		for d in [Vector2i.ZERO, Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
			var k: Vector2i = cc + d
			if not done.has(k):
				done[k] = true
				refresh_cell(k)


# ---------------------------------------------------------------- juntas das paredes

func _edge_piece(e: Vector3i) -> Stream.Entry:
	var p: Stream.Entry = _piece(system.grid.get_edge(e))
	if p == null:
		return null
	var g: String = p.data.autotile_group
	if g.begins_with("wall_") or g.begins_with("fence_"):
		return p
	return null


func refresh_vertex(v: Vector2i) -> void:
	var resident := false
	for edge in Grid.vertex_edges(v).values():
		if system.pieces.has(system.grid.get_edge(edge)):
			resident = true
			break
	var key: String = _post_key(v) if resident else ""
	if key == "":
		if _posts.has(v):
			var old: Sprite2D = _posts[v]
			old.get_parent().remove_child(old)
			old.queue_free()
			_posts.erase(v)
		return
	var spr: Sprite2D = _posts.get(v, null)
	if spr == null:
		spr = Sprite2D.new()
		spr.name = "Joint_%d_%d" % [v.x, v.y]
		spr.texture = POSTS_SHEET
		spr.centered = false
		spr.region_enabled = true
		# 1 px abaixo do vértice: na mesma linha, a junta fica por cima das paredes leste-oeste
		spr.position = Vector2(v.x * Grid.TILE, v.y * Grid.TILE + 1)
		spr.offset = -ANCHOR - Vector2(0, 1)
		system.entities.add_child(spr)
		_posts[v] = spr
	var idx: int = int(POST_INDEX[key])
	spr.region_rect = Rect2((idx % 8) * FRAME.x, int(idx / 8) * FRAME.y, FRAME.x, FRAME.y)


func _post_key(v: Vector2i) -> String:
	if system.grid.get_vertex(v) != "":
		return ""   # pilar ou coluna no vértice: ele é a junta
	var e: Dictionary = Grid.vertex_edges(v)
	var left: Stream.Entry = _edge_piece(e["left"])
	var right: Stream.Entry = _edge_piece(e["right"])
	var up: Stream.Entry = _edge_piece(e["up"])
	var down: Stream.Entry = _edge_piece(e["down"])
	if left == null and right == null and up == null and down == null:
		return ""
	if up == null and down == null and left != null and right != null:
		return ""   # trecho reto leste-oeste: emenda sem junta
	var tallest: Stream.Entry = null
	for p in [left, right, up, down]:
		if p != null and (tallest == null or int(p.data.wall_height) > int(tallest.data.wall_height)):
			tallest = p
	var group: String = tallest.data.autotile_group
	var h: int = int(tallest.data.wall_height)
	var kind: String = "cap" if down != null and int(down.data.wall_height) >= h else "full"
	var key: String = "%s_%d_%s" % [group, h, kind]
	if not POST_INDEX.has(key):
		key = "%s_%d_%s" % [group, 56 if group.begins_with("wall_") else h, kind]
	return key if POST_INDEX.has(key) else ""


func refresh_vertices(verts: Array) -> void:
	var done: Dictionary = {}
	for v in verts:
		if not done.has(v):
			done[v] = true
			refresh_vertex(v)


func refresh_all() -> void:
	for c in system.grid.floors.keys():
		refresh_cell(c)
	for c in system.grid.roofs.keys():
		refresh_cell(c)
	var verts: Array = []
	for e in system.grid.edges.keys():
		verts.append_array(Grid.edge_vertices(e))
	for v in _posts.keys():
		verts.append(v)
	refresh_vertices(verts)


func clear() -> void:
	for v in _posts.keys():
		var s: Sprite2D = _posts[v]
		s.queue_free()
	_posts.clear()
