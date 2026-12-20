extends RefCounted
## O índice usa coordenadas globais, inclusive nas cavernas deslocadas.
## Nenhuma fila contém Node. A existência vem do WorldState, não da câmera.
const Piece = preload("res://scripts/building/building_piece.gd")
const Data = preload("res://scripts/data/build_piece_data.gd")
const Grid = preload("res://scripts/building/building_grid.gd")


class Entry:
	var data: Data  # null para bancadas
	var bench: Resource
	var cell: Vector2i
	var rotation_step: int
	var state: int
	var is_open: bool
	var pos: Vector2
	var foot: Rect2
	var bounds: Rect2
	var map_id: String

	func get_blocking_rect() -> Rect2:
		if (
			data != null
			and (
				state != 2 or not data.blocks_navigation or (is_open and data.collision_kind == Data.CollisionKind.DOOR)
			)
		):
			return Rect2()
		return foot


var system: Node
var cm: Node
var entries := {}
var benches := {}
var _buckets := {}
var _bench_shapes := {}
var _pending := {}
var _release := {}
var _window := Rect2()
var _focus_cell := Vector2i.ZERO
var _dirty := true
var stats := {
	"loads": 0,
	"unloads": 0,
	"cancelled": 0,
	"retained": 0,
	"load_us": 0,
	"unload_us": 0,
	"query_us": 0,
	"index_us": 0,
	"autotile_us": 0,
	"rooms_us": 0,
	"peak_step_us": 0,
	"urgent": 0
}


func _init(owner: Node, manager: Node) -> void:
	system = owner
	cm = manager


func _keys(bounds: Rect2) -> Array:
	var first: Vector2i = cm.chunk_of_pos(bounds.position)
	var last: Vector2i = cm.chunk_of_pos(bounds.end - Vector2(0.01, 0.01))
	var out := []
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			out.append(Vector2i(x, y))
	return out


func _insert(sid: String, e: Entry) -> void:
	e.map_id = system.world.structure_map(e.pos)
	entries[sid] = e
	for c in _keys(e.bounds):
		if not _buckets.has(c):
			_buckets[c] = {}
		_buckets[c][sid] = e
	_dirty = true


func add_piece(sid: String, data: Data, cell: Vector2i, rot: int, state: int, opened: bool) -> void:
	var t := Time.get_ticks_usec()
	var e := Entry.new()
	e.data = data
	e.cell = cell
	e.rotation_step = posmod(rot, 4 if data.is_edge() else maxi(1, data.rotation_steps))
	e.state = state
	e.is_open = opened
	var edge := Grid.edge_for(cell, rot)
	e.pos = Grid.edge_position(edge) if data.is_edge() else Vector2(cell * Grid.TILE)
	# Inclui os dois batentes, a célula, o telhado elevado e as juntas nas extremidades.
	for local in Piece.local_rects(data, edge.x == Grid.H):
		var r := Rect2(e.pos + local.position, local.size)
		e.foot = r if not e.foot.has_area() else e.foot.merge(r)
	e.bounds = Rect2(Vector2(cell * Grid.TILE), Vector2.ONE * Grid.TILE)
	if data.is_cell():
		e.bounds = e.bounds.merge(Rect2(e.pos + data.tile_draw_offset, Vector2(data.tile_size)))
	else:
		# Quadro de 56 x 104 ancorado em (28,96), mais uma célula até a junta vizinha.
		var pad := data.anchor_offset + Vector2.ONE * Grid.TILE
		e.bounds = e.bounds.merge(Rect2(e.pos - pad, pad * 2))
		if e.foot.has_area():
			e.bounds = e.bounds.merge(e.foot)
	_insert(sid, e)
	stats.index_us += Time.get_ticks_usec() - t


func add_bench(sid: String, def: Resource, pos: Vector2) -> void:
	# Mede uma vez por tipo sem adicionar o modelo à cena. As duas bases têm larguras diferentes.
	if not _bench_shapes.has(def):
		var sample: Node = def.placeable_scene.instantiate()
		var shape: CollisionShape2D = sample.get_node("Footprint")
		var size: Vector2 = shape.shape.size
		var sprite: Sprite2D = sample.get_node("Sprite")
		_bench_shapes[def] = [Rect2(shape.position - size * 0.5, size), sprite.get_rect()]
		sample.free()
	var e := Entry.new()
	e.bench = def
	e.pos = pos
	e.foot = _bench_shapes[def][0]
	e.foot.position += pos
	e.bounds = _bench_shapes[def][1]
	e.bounds.position += pos
	e.bounds = e.bounds.merge(e.foot)
	_insert(sid, e)


func erase(sid: String) -> void:
	var e: Entry = entries[sid]
	for c in _keys(e.bounds):
		_buckets[c].erase(sid)
		if _buckets[c].is_empty():
			_buckets.erase(c)
	entries.erase(sid)
	_pending.erase(sid)
	_release.erase(sid)
	_dirty = true


func query(rect: Rect2) -> Dictionary:
	var t := Time.get_ticks_usec()
	var out := {}
	var map_id: String = system.world.current_map_id()
	for c in _keys(rect):
		if not _buckets.has(c):
			continue
		var bucket: Dictionary = _buckets[c]
		for sid in bucket:
			var e: Entry = bucket[sid]
			if e.map_id == map_id and e.bounds.intersects(rect):
				out[sid] = e
	stats.query_us += Time.get_ticks_usec() - t
	return out


func blockers(rect: Rect2, natural := false) -> Array:
	var out := []
	for e in query(rect).values():
		var r: Rect2 = e.foot if natural else e.get_blocking_rect()
		if natural and e.data != null and e.data.is_cell() and not e.data.is_roof():
			r = Rect2(e.pos + e.data.tile_draw_offset, Vector2(e.data.tile_size.x, mini(32, e.data.tile_size.y)))
		if r.has_area() and r.intersects(rect):
			out.append(r)
	return out


func _load(sid: String) -> void:
	if not entries.has(sid) or system.pieces.has(sid) or benches.has(sid):
		return
	var e: Entry = entries[sid]
	if e.map_id != system.world.current_map_id():
		return
	var t := Time.get_ticks_usec()
	var rec: Dictionary = system.structure_record(sid)
	if rec.is_empty():
		return
	if e.data != null:
		system.restore_view(sid, e, rec)
	else:
		var node: Node2D = system.world._spawn_structure(e.bench, sid, e.pos, int(rec.get("placed_at", 0)))
		if node == null:
			return
		benches[sid] = node
		cm.index_add(node)
	stats.loads += 1
	stats.load_us += Time.get_ticks_usec() - t


func _unload(sid: String) -> void:
	var t := Time.get_ticks_usec()
	var node: Node2D = benches.get(sid, system.pieces.get(sid))
	if node == null:
		return
	system.view_leaving.emit(sid, node)
	if benches.erase(sid):
		cm.index_remove(node)
	else:
		system.pieces.erase(sid)
	node.get_parent().remove_child(node)
	node.queue_free()
	var e: Entry = entries[sid]
	if e.data != null and e.data.is_edge():
		system.autotiler.refresh_vertices(Grid.edge_vertices(Grid.edge_for(e.cell, e.rotation_step)))
	stats.unloads += 1
	stats.unload_us += Time.get_ticks_usec() - t


func clear_views() -> void:
	stats.cancelled += _pending.size()
	_pending.clear()
	_release.clear()
	for sid in system.pieces.keys() + benches.keys():
		_unload(sid)
	_dirty = true


func _plan(view: Rect2, focus: Vector2) -> void:
	# Replaneja somente nas mudanças de tile, zoom ou índice. Uma margem extra cobre o arredondamento.
	var window := Rect2((view.position / Grid.TILE).floor() * Grid.TILE, view.size + Vector2.ONE * Grid.TILE)
	var cell := Vector2i((focus / Grid.TILE).floor())
	if not _dirty and window == _window and cell == _focus_cell:
		return
	_window = window
	_focus_cell = cell
	_dirty = false
	var player_tile := Rect2(Vector2(cell * Grid.TILE), Vector2.ONE * Grid.TILE)
	var near := player_tile.grow(system.BUILD_RANGE)
	var critical := player_tile.grow(system.INTERACT_RANGE)
	var load_area := window.grow(cm.config.load_margin_tiles * Grid.TILE)
	var keep := window.grow(cm.config.unload_margin_tiles * Grid.TILE)
	var wanted := query(load_area)
	if not load_area.encloses(near):
		wanted.merge(query(near))
	var urgent := {}
	var nearby := {}
	var visible := {}
	var prepare := {}
	for sid in wanted:
		if system.pieces.has(sid) or benches.has(sid):
			continue
		var e: Entry = wanted[sid]
		if e.foot.has_area() and e.foot.intersects(critical):
			urgent[sid] = true
		elif near.intersects(e.bounds):
			nearby[sid] = true
		elif window.intersects(e.bounds):
			visible[sid] = true
		else:
			prepare[sid] = true
	for sid in _pending:
		if not wanted.has(sid):
			stats.cancelled += 1
	_pending = nearby
	_pending.merge(visible)
	_pending.merge(prepare)
	_release.clear()
	for sid in system.pieces.keys() + benches.keys():
		if wanted.has(sid):
			continue
		if keep.intersects(entries[sid].bounds):
			stats.retained += 1
		else:
			_release[sid] = true
	# Um salto de câmera não pode deixar o jogador passar por uma parede antes do próximo passo físico.
	for sid in urgent:
		_load(sid)
		stats.urgent += 1


func update(view: Rect2, focus: Vector2, budget_us: float) -> void:
	var t := Time.get_ticks_usec()
	_plan(view, focus)
	# Mesmo saltos sucessivos não podem adiar para sempre a descarga anterior.
	if not _release.is_empty() and not _pending.is_empty():
		var first: String = _release.keys()[0]
		_release.erase(first)
		_unload(first)
	for queue in [_pending, _release]:
		for sid in queue.keys():
			queue.erase(sid)
			if is_same(queue, _pending):
				_load(sid)
			else:
				_unload(sid)
			if Time.get_ticks_usec() - t >= budget_us:
				break
		if Time.get_ticks_usec() - t >= budget_us:
			break
	stats.peak_step_us = maxi(stats.peak_step_us, Time.get_ticks_usec() - t)


func info() -> Dictionary:
	var result := stats.duplicate()
	result.merge(
		{
			"indexed": entries.size(),
			"pieces": system.pieces.size(),
			"benches": benches.size(),
			"posts": system.autotiler._posts.size(),
			"queued": _pending.size(),
			"releasing": _release.size(),
			"buckets": _buckets.size()
		}
	)
	return result
