extends RefCounted
## 0.8.0: grade de caminhos dos inimigos (A*, células de 16 px) numa JANELA em volta do jogador.
##
## Antes (0.7.1) a grade cobria o mapa inteiro (80x56 células). Num mundo grande isso seria caro demais, então
## ela cobre (2 * raio + 1) chunks em volta do chunk do jogador e é refeita quando ele muda de chunk.
## Os slimes só pedem caminhos perto do jogador; a conferência de "não se trancar" da construção também.
##
## Três camadas de bloqueio:
##   1) terreno bloqueado (água funda, paredões, borda do mapa) + objetos sólidos do mapa antigo: base;
##   2) recursos em pé, bancadas e construções: "obstáculos", refeitos a cada mudança (refresh_blockers).

const MapSource = preload("res://scripts/world/map_source.gd")

const NAV_CELL := 16
const TILE := 32

var astar: AStarGrid2D
var center_chunk := Vector2i(1 << 30, 1 << 30)
var map_id: String = ""
## Janela atual em TILES globais.
var window_tiles: Rect2i = Rect2i()
var _blocker_cells: Dictionary = {}
var _src: MapSource
var last_rebuild_ms: float = 0.0
var last_blockers_ms: float = 0.0


func _init() -> void:
	astar = AStarGrid2D.new()
	astar.cell_size = Vector2(NAV_CELL, NAV_CELL)
	astar.offset = Vector2(NAV_CELL, NAV_CELL) * 0.5
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE


func needs_rebuild(chunk: Vector2i, current_map: String) -> bool:
	return chunk != center_chunk or current_map != map_id


## Refaz a janela em volta de `chunk`. `blockers` = nós com get_blocking_rect() dentro da janela.
func rebuild(src: MapSource, chunk: Vector2i, chunk_tiles: int, radius: int, blockers: Array) -> void:
	var t0: int = Time.get_ticks_usec()
	_src = src
	center_chunk = chunk
	map_id = src.map_id
	var side: int = (radius * 2 + 1) * chunk_tiles
	window_tiles = Rect2i((chunk - Vector2i(radius, radius)) * chunk_tiles, Vector2i(side, side))
	astar.region = Rect2i(window_tiles.position * 2, window_tiles.size * 2)
	astar.update()
	# terreno bloqueado, em retângulos juntados (uma chamada por retângulo, feita pelo motor)
	for r in src.blocked_rects(window_tiles):
		var rr: Rect2i = r
		astar.fill_solid_region(Rect2i(rr.position * 2, rr.size * 2), true)
	# partes sólidas dos lugares grandes (0.9.0: o avião)
	for t in src.landmark_blocked.keys():
		var tile: Vector2i = t
		if window_tiles.has_point(tile):
			astar.fill_solid_region(Rect2i(tile * 2, Vector2i(2, 2)), true)
	_blocker_cells.clear()
	_mark_blockers(blockers)
	last_rebuild_ms = float(Time.get_ticks_usec() - t0) / 1000.0


## Obstáculos que mudam (recurso cortado, bancada colocada, parede construída).
func refresh_blockers(blockers: Array) -> void:
	if _src == null:
		return
	var t0: int = Time.get_ticks_usec()
	for c in _blocker_cells.keys():
		var cell: Vector2i = c
		astar.set_point_solid(cell, base_solid(cell))
	_blocker_cells.clear()
	_mark_blockers(blockers)
	last_blockers_ms = float(Time.get_ticks_usec() - t0) / 1000.0


func _mark_blockers(blockers: Array) -> void:
	for n in blockers:
		var rect: Rect2
		if n is Rect2:
			rect = n
		elif is_instance_valid(n) and not n.is_queued_for_deletion():
			rect = n.call("get_blocking_rect")
		else:
			continue
		if rect.size == Vector2.ZERO:
			continue
		var first: Vector2i = to_cell(rect.position)
		var last: Vector2i = to_cell(rect.end - Vector2(0.01, 0.01))
		for cx in range(first.x, last.x + 1):
			for cy in range(first.y, last.y + 1):
				var c := Vector2i(cx, cy)
				if astar.is_in_boundsv(c):
					astar.set_point_solid(c, true)
					_blocker_cells[c] = true


## Célula de 16 px sólida por causa do mapa (terreno ou objeto do mapa antigo).
func base_solid(nav_cell: Vector2i) -> bool:
	if _src == null:
		return true
	return _src.is_tile_blocked(Vector2i(floori(nav_cell.x / 2.0), floori(nav_cell.y / 2.0)))


static func to_cell(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / NAV_CELL), floori(p.y / NAV_CELL))


func window_px() -> Rect2:
	return Rect2(Vector2(window_tiles.position * TILE), Vector2(window_tiles.size * TILE))


func cell_count() -> int:
	return astar.region.size.x * astar.region.size.y
