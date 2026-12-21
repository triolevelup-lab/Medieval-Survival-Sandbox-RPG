extends Node
## Sistema de construção (0.7): a ÚNICA porta de entrada para criar, mover, girar, demolir, abrir e fechar peças.
## A interface só pede; este nó confere tudo, faz a transação (tudo ou nada) e grava o mundo e o personagem.
## Preparado para um servidor no futuro: cada operação recebe só dados simples (IDs, célula, rotação) e devolve
## um dicionário {"ok", "reason", ...}.
##
## A grade e o índice existem também fora da tela. Só as cenas residentes entram em pieces.
## Material e construção são confirmados juntos. Uma recusa restaura o registro original,
## inclusive campos históricos que a representação não utiliza.
##
## 0.7.1: a peça colocada fica EM CONSTRUÇÃO até o jogador terminar com o Martelo de Construção
## (can_work_on_piece / apply_work_to_piece). Peça em construção ocupa a grade, mas não bloqueia o jogador,
## não entra na navegação, nas conexões automáticas nem nos cômodos.

signal view_leaving(sid: String, node: Node2D)
signal changed
signal piece_built(piece: Node2D)
## 0.7.1: uma peça em construção terminou (todas as marteladas dadas e o mundo gravado).
signal piece_completed(piece: Node2D)
## 0.7.1: o progresso de uma peça mudou (martelada aplicada ou desfeita).
signal work_progressed(piece: Node2D)

const BuildPieceData = preload("res://scripts/data/build_piece_data.gd")
const Stream = preload("res://scripts/building/building_stream.gd")
const Grid = preload("res://scripts/building/building_grid.gd")
const Autotiler = preload("res://scripts/building/building_autotiler.gd")
const RoomDetector = preload("res://scripts/building/building_room_detector.gd")
const Inventory = preload("res://scripts/systems/inventory.gd")
const PIECE_SCENE: PackedScene = preload("res://scenes/building/building_piece.tscn")

const RECORD_TYPE := "building_piece"
## Distância máxima (pixels) entre o jogador e a peça para construir.
const BUILD_RANGE := 200.0
## Distância máxima para abrir/fechar portas e janelas.
const INTERACT_RANGE := 56.0
## Células livres mínimas ao redor do jogador depois de construir (para não se trancar sem saída).
const MIN_FREE_AREA := 160
const SAVE_DELAY := 0.6
## 0.7.1: tipo de ferramenta que constrói (ItemData.ToolType.HAMMER).
const HAMMER_TOOL := 3
const HAMMER_ITEM := "construction_hammer"

var world: Node2D
var entities: Node2D
var floor_layer: Node2D
var roof_layer: Node2D
var grid: Grid = Grid.new()
var stream: Stream
var pieces: Dictionary = {}        # structure_id -> nó da peça
var autotiler: Autotiler = Autotiler.new()
var rooms: RoomDetector = RoomDetector.new()
## false até a grade ser restaurada do save: nada pode ser construído antes disso.
var ready_for_building: bool = false

var _world_state: Node
var _save_timer: Timer
var _player_cell: Vector2i = Vector2i(-99999, -99999)
var _rooms_dirty: bool = true
var _faded: Dictionary = {}


func setup(the_world: Node2D, world_state: Node, entities_node: Node2D, floor_node: Node2D, roof_node: Node2D) -> void:
	world = the_world
	_world_state = world_state
	entities = entities_node
	floor_layer = floor_node
	roof_layer = roof_node
	stream = Stream.new(self, world.get_chunk_manager())
	autotiler.setup(self)
	_save_timer = Timer.new()
	_save_timer.one_shot = true
	add_child(_save_timer)
	_save_timer.timeout.connect(_save_world_now)


func _db():
	return Game.building_pieces


# ---------------------------------------------------------------- restauração (ao abrir o jogo)

## Indexa a partida sem criar cenas distantes. A câmera determina a residência depois.
func restore_from_world_state() -> void:
	var restored: int = 0
	var skipped: int = 0
	var finished_now: Array = []
	for key in _world_state.structure_ids():
		var rec := structure_record(key)
		if str(rec.get("type", "")) != RECORD_TYPE:
			var def: Resource = Game.items.get_placeable(str(rec.get("type", "")))
			if def != null:
				stream.add_bench(key,def,Vector2(rec.get("x",0),rec.get("y",0)))
			else:
				push_warning("Estrutura desconhecida preservada: "+str(key))
			continue
		var sid: String = str(key)
		var data: BuildPieceData = _db().get_piece(str(rec.get("piece_id", "")))
		if data == null:
			push_warning("Construção: peça '%s' de tipo desconhecido preservada no arquivo (%s)." % [sid, str(rec.get("piece_id", ""))])
			skipped += 1
			continue
		var c: Vector2i = Vector2i(_as_int(rec.get("cell_x", 0)), _as_int(rec.get("cell_y", 0)))
		var rot: int = _as_int(rec.get("rotation", 0))
		var slot: Variant = _slot_for(data, c, rot)
		if _occupant(data, slot) != "":
			push_warning("Construção: peça '%s' disputa o lugar de outra; preservada no arquivo, mas não aparece." % sid)
			skipped += 1
			continue
		var open_key: String = "window_state" if data.interaction_type == BuildPieceData.Interaction.WINDOW else "door_state"
		var is_open: bool = str(rec.get(open_key, "closed")) == "open"
		var unfinished: bool = str(rec.get("construction_state", "COMPLETED")) != "COMPLETED"
		# 0.7.1: só registros novos (com "construction_progress") voltam em construção.
		# Registros da 0.7.0 sem esse campo terminam agora, como antes, sem cobrar nada de novo.
		var manual: bool = unfinished and rec.has("construction_progress")
		_index_piece(sid,data,c,rot,1 if manual else 2,is_open and not manual and data.is_openable())
		if not manual and not rec.has("construction_progress"):
			finished_now.append(sid)   # registro da 0.7.0: regrava já com os campos novos (peça pronta)
		restored += 1
	for sid in finished_now:
		# Migração 0.7.0 já existente. Não precisa montar a cena.
		var rec := structure_record(sid)
		rec.construction_state = "COMPLETED"
		rec.construction_hits_required = stream.entries[sid].data.construction_hits_required
		rec.construction_progress = rec.construction_hits_required
		_world_state.add_structure(sid,rec)
	if not finished_now.is_empty():
		_request_save()
	_rooms_dirty = true
	ready_for_building = true
	print("[Construção 0.7.1] Peças restauradas: %d | ignoradas (preservadas no arquivo): %d" % [restored, skipped])


# ---------------------------------------------------------------- grade

func _slot_for(data: BuildPieceData, c: Vector2i, rot: int) -> Variant:
	if data.is_edge():
		return Grid.edge_for(c, rot)
	return c


func _occupant(data: BuildPieceData, slot: Variant) -> String:
	if data.is_edge():
		return grid.get_edge(slot)
	if data.is_vertex():
		return grid.get_vertex(slot)
	return grid.get_roof(slot) if data.is_roof() else grid.get_floor(slot)


func structure_record(sid: String) -> Dictionary:
	return _world_state.structure_record(sid)


func stream_info() -> Dictionary:
	return stream.info()


func restore_view(sid: String, e: Stream.Entry, rec: Dictionary) -> void:
	var node := _spawn(e.data,sid,e.cell,e.rotation_step,rec.get("mirror",false),e.state,e.is_open)
	node.placed_at = _as_int(rec.get("placed_at",0))
	if e.state == 1:
		node.begin_manual_construction(int(rec.construction_progress),int(rec.get("construction_hits_required",e.data.construction_hits_required)))
	var t := Time.get_ticks_usec()
	if e.data.is_cell():
		autotiler.refresh_cell(e.cell)
		if e.data.is_roof() and _faded.has(e.cell):
			node.set_faded(true)
	elif e.data.is_edge():
		autotiler.refresh_vertices(Grid.edge_vertices(Grid.edge_for(e.cell,e.rotation_step)))
	stream.stats.autotile_us += Time.get_ticks_usec()-t


func _index_piece(sid: String, data: BuildPieceData, c: Vector2i, rot: int, state: int, opened: bool) -> void:
	var slot: Variant = _slot_for(data,c,rot)
	var layer: Dictionary = grid.edges if data.is_edge() else (grid.vertices if data.is_vertex() else (grid.roofs if data.is_roof() else grid.floors))
	layer[slot] = sid
	stream.add_piece(sid,data,c,rot,state,opened)


func _occupy(node: Node2D) -> void:
	_index_piece(node.structure_id,node.data,node.cell,node.rotation_step,node.state,node.is_open)


func _vacate(node: Node2D) -> void:
	var data: BuildPieceData = node.data
	var slot: Variant = node.call("slot_key")
	var layer: Dictionary = grid.edges if data.is_edge() else (grid.vertices if data.is_vertex() else (grid.roofs if data.is_roof() else grid.floors))
	if str(layer.get(slot, "")) == node.structure_id:
		layer.erase(slot)
	stream.erase(node.structure_id)


func _spawn(data: BuildPieceData, sid: String, c: Vector2i, rot: int, mirror: bool, state: int, open_state: bool) -> Node2D:
	var node: Node2D = PIECE_SCENE.instantiate()
	node.call("setup", data, sid, c, rot, mirror, state, open_state)
	var parent: Node2D = entities
	if data.render_layer == BuildPieceData.RenderLayer.GROUND:
		parent = floor_layer
	elif data.render_layer == BuildPieceData.RenderLayer.ROOF:
		parent = roof_layer
	parent.add_child(node)
	if sid != "":
		pieces[sid] = node
	return node


func _remove_node(node: Node2D) -> void:
	pieces.erase(node.structure_id)
	node.state = 3
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	node.queue_free()


## Células e vértices em volta de uma peça (para atualizar conexões só ali).
func _touched(data: BuildPieceData, c: Vector2i, rot: int) -> Dictionary:
	var cells: Array = []
	var verts: Array = []
	if data.is_edge():
		var e: Vector3i = Grid.edge_for(c, rot)
		cells = Grid.edge_cells(e)
		verts = Grid.edge_vertices(e)
	elif data.is_vertex():
		verts = [c]
		cells = [c, c - Vector2i(1, 0), c - Vector2i(0, 1), c - Vector2i(1, 1)]
	else:
		cells = [c]
		verts = Grid.cell_vertices(c)
	return {"cells": cells, "verts": verts}


func _after_change(areas: Array) -> void:
	var cells: Array = []
	var verts: Array = []
	for a in areas:
		var d: Dictionary = a
		cells.append_array(d["cells"])
		verts.append_array(d["verts"])
	autotiler.refresh_cells_around(cells)
	autotiler.refresh_vertices(verts)
	_rooms_dirty = true
	world.call("refresh_navigation")
	changed.emit()


# ---------------------------------------------------------------- conferência (validação)

func _in_build_area(data: BuildPieceData, c: Vector2i, rot: int) -> bool:
	# 0.8.0: a área de construção é a do mapa atual (o mundo responde). 0.9.0: sem mundo, nada é construível
	# (antes havia uma reserva com o tamanho fixo do mapa de teste da 0.7.1).
	if world == null or not world.has_method("is_build_area_cell"):
		return false
	if data.is_edge():
		for p in Grid.edge_vertices(Grid.edge_for(c, rot)):
			if not bool(world.call("is_build_area_vertex", p)):
				return false
		return true
	if data.is_vertex():
		return bool(world.call("is_build_area_vertex", c))
	return bool(world.call("is_build_area_cell", c))


## Confere se a peça pode ficar ali. Não muda nada.
## `moving_sid`: a peça que está sendo movida (não conta como obstáculo para si mesma).
## Retorna {"ok", "reason", "replaces" (ID da parede que uma porta/janela substitui, ou "")}.
func can_place(piece_id: String, c: Vector2i, rot: int, mirror: bool, moving_sid: String = "") -> Dictionary:
	var res: Dictionary = {"ok": false, "reason": "", "replaces": ""}
	var data: BuildPieceData = _db().get_piece(piece_id)
	if data == null or not data.enabled:
		res["reason"] = "Peça desconhecida."
		return res
	if not ready_for_building:
		res["reason"] = "O mundo ainda está carregando."
		return res
	if not _in_build_area(data, c, rot):
		res["reason"] = "Fora da área de construção."
		return res
	var slot: Variant = _slot_for(data, c, rot)
	var occ: String = _occupant(data, slot)
	if occ != "" and occ != moving_sid:
		var other: Stream.Entry = stream.entries.get(occ)
		if data.replaces_walls and moving_sid == "" and other != null and other.data.category == BuildPieceData.Category.WALL and other.data.wall_height >= data.wall_height:
			res["replaces"] = occ
		else:
			res["reason"] = "Já existe uma peça neste lugar."
			return res
	var ghost_rect: Rect2 = _footprint_for(data, c, rot)
	var player: Node2D = world.call("get_player")
	# obstáculos do mapa
	if data.is_cell() and not data.is_roof():
		if bool(world.call("is_tile_blocked", c)):
			res["reason"] = "Há um obstáculo do mapa aqui."
			return res
	if ghost_rect.size != Vector2.ZERO:
		for cc in _cells_of_rect(ghost_rect):
			if bool(world.call("is_tile_blocked", cc)):
				res["reason"] = "Há um obstáculo do mapa aqui."
				return res
	# árvores, pedras e bancadas
	var check_rect: Rect2 = ghost_rect
	if data.is_cell() and not data.is_roof():
		check_rect = Rect2(c.x * 32 + 2, c.y * 32 + 2, 28, 28)
	if check_rect.size != Vector2.ZERO:
		for n in _resource_nodes_near(check_rect):
			var r: Rect2 = n.call("get_footprint_rect")
			if r.size != Vector2.ZERO and r.grow(2.0).intersects(check_rect):
				res["reason"] = "Muito perto de uma árvore ou pedra."
				return res
		if ghost_rect.size != Vector2.ZERO:
			for s in stream.query(ghost_rect.grow(1.0)).values():
				if s.bench == null:
					continue
				var sr: Rect2 = s.foot
				if sr.grow(1.0).intersects(ghost_rect):
					res["reason"] = "Há uma bancada neste lugar."
					return res
	# peças sólidas de outros lugares que se cruzam (ex.: pilar encostado no meio de uma parede)
	if ghost_rect.size != Vector2.ZERO:
		for sid in stream.query(ghost_rect):
			if sid == moving_sid or sid == res["replaces"]:
				continue
			var p: Stream.Entry = stream.entries[sid]
			if p.data == null or p.data.is_cell():
				continue
			var pr: Rect2 = p.foot
			if pr.size == Vector2.ZERO:
				continue
			if _rects_conflict(data, ghost_rect, p, pr):
				res["reason"] = "Atravessa outra construção."
				return res
	# jogador e slimes (só peças que bloqueiam)
	if ghost_rect.size != Vector2.ZERO and data.blocks_player:
		if world.wildlife != null and world.wildlife.occupies(ghost_rect.grow(1)):
			res["reason"] = "Há um animal na área da construção."
			return res
		var pr2 := Rect2(player.global_position - Vector2(7, 6), Vector2(14, 8))
		if pr2.intersects(ghost_rect.grow(1.0)):
			res["reason"] = "Saia do lugar da construção."
			return res
		for e in get_tree().get_nodes_in_group("enemies"):
			if e.is_dead:
				continue
			if Rect2(e.global_position - Vector2(10, 8), Vector2(20, 10)).intersects(ghost_rect.grow(1.0)):
				res["reason"] = "Um inimigo está no caminho."
				return res
	# alcance
	var anchor: Vector2 = _anchor_world(data, c, rot)
	if player.global_position.distance_to(anchor) > BUILD_RANGE:
		res["reason"] = "Longe demais. Aproxime-se."
		return res
	# apoio
	var ignore: Dictionary = {}
	if moving_sid != "":
		ignore[moving_sid] = true
	if not _support_ok(data, c, rot, ignore):
		res["reason"] = "Precisa de apoio (piso, parede ou pilar embaixo)." if data.is_roof() else "Precisa de apoio nas pontas (pilar ou parede)."
		return res
	# não se trancar sem saída
	if data.blocks_navigation and ghost_rect.size != Vector2.ZERO:
		if not bool(world.call("player_keeps_space", ghost_rect, MIN_FREE_AREA, _door_rects(), moving_sid_rect(moving_sid))):
			res["reason"] = "Você ficaria preso sem saída."
			return res
	res["ok"] = true
	return res


## 0.8.0: recursos perto do retângulo (o mundo grande tem centenas; o índice por chunk evita olhar todos).
func _resource_nodes_near(rect: Rect2) -> Array:
	if world != null and world.has_method("get_chunk_manager"):
		var out: Array = []
		var cm: Node = world.call("get_chunk_manager")
		if cm != null:
			for n in cm.call("nodes_near", rect.grow(96.0)):
				if n.is_in_group("resource_nodes"):
					out.append(n)
			return out
	return get_tree().get_nodes_in_group("resource_nodes")


func moving_sid_rect(sid: String) -> Rect2:
	if sid == "" or not pieces.has(sid):
		return Rect2()
	return pieces[sid].call("get_footprint_rect")


func _rects_conflict(data: BuildPieceData, a: Rect2, other: Stream.Entry, b: Rect2) -> bool:
	# Paredes que se encontram num vértice só se tocam nas pontas: isso é permitido (vira canto/T/cruz).
	var shrink_a: Rect2 = a.grow(-3.0) if data.is_edge() else a.grow(-1.0)
	var shrink_b: Rect2 = b.grow(-3.0) if other.data.is_edge() else b.grow(-1.0)
	if data.is_vertex() and other.data.is_edge():
		return false   # pilar no vértice de uma parede é a junta dela
	if data.is_edge() and other.data.is_vertex():
		return false
	return shrink_a.intersects(shrink_b)


func _footprint_for(data: BuildPieceData, c: Vector2i, rot: int) -> Rect2:
	if data.is_cell():
		return Rect2()
	if data.collision_kind == BuildPieceData.CollisionKind.NONE or not data.blocks_player:
		return Rect2()
	var fs: Vector2 = data.footprint_size
	if data.is_vertex():
		var vp := Vector2(c.x * 32, c.y * 32)
		return Rect2(vp - fs * 0.5, fs)
	var e: Vector3i = Grid.edge_for(c, rot)
	var pos: Vector2 = Grid.edge_position(e)
	if e.x == Grid.H:
		return Rect2(pos + Vector2(-fs.x * 0.5, -fs.y * 0.5), fs)
	return Rect2(pos + Vector2(-fs.y * 0.5, -fs.x), Vector2(fs.y, fs.x))


func _anchor_world(data: BuildPieceData, c: Vector2i, rot: int) -> Vector2:
	if data.is_edge():
		return Grid.edge_position(Grid.edge_for(c, rot))
	if data.is_vertex():
		return Vector2(c.x * 32, c.y * 32)
	return Vector2(c.x * 32 + 16, c.y * 32 + 16)


func _cells_of_rect(r: Rect2) -> Array:
	var out: Array = []
	var a := Vector2i(floori(r.position.x / 32.0), floori(r.position.y / 32.0))
	var b := Vector2i(floori((r.end.x - 0.01) / 32.0), floori((r.end.y - 0.01) / 32.0))
	for x in range(a.x, b.x + 1):
		for y in range(a.y, b.y + 1):
			out.append(Vector2i(x, y))
	return out


func _door_rects() -> Array:
	var out: Array = []
	for p in stream.query(world.navigation.window_px()).values():
		if p.data != null and p.data.collision_kind == BuildPieceData.CollisionKind.DOOR:
			out.append(p.foot)
	return out


# ---------------------------------------------------------------- apoio (telhados e vigas)

func _alive(sid: String, ignore: Dictionary) -> bool:
	return sid != "" and not ignore.has(sid) and stream.entries.has(sid)


## Célula com apoio direto: piso, parede/porta/janela/arco numa das bordas, ou pilar num dos cantos.
func _direct_support(c: Vector2i, ignore: Dictionary) -> bool:
	if _alive(grid.get_floor(c), ignore):
		return true
	for e in Grid.cell_edges(c):
		var sid: String = grid.get_edge(e)
		if _alive(sid, ignore) and (stream.entries[sid].data.is_wall_like() or stream.entries[sid].data.autotile_group == "beam"):
			return true
	for v in Grid.cell_vertices(c):
		if _alive(grid.get_vertex(v), ignore):
			return true
	return false


func _roof_supported(c: Vector2i, ignore: Dictionary) -> bool:
	if _direct_support(c, ignore):
		return true
	# beiral: uma célula de telhado sem apoio pode avançar 1 célula a partir de um telhado apoiado
	for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
		var n: Vector2i = c + d
		if _alive(grid.get_roof(n), ignore) and _direct_support(n, ignore):
			return true
	return false


func _vertex_supported(v: Vector2i, ignore: Dictionary) -> bool:
	if _alive(grid.get_vertex(v), ignore):
		return true
	var e: Dictionary = Grid.vertex_edges(v)
	for k in e.keys():
		var sid: String = grid.get_edge(e[k])
		if _alive(sid, ignore) and stream.entries[sid].data.is_wall_like():
			return true
	return false


func _support_ok(data: BuildPieceData, c: Vector2i, rot: int, ignore: Dictionary) -> bool:
	match data.support_requirements:
		BuildPieceData.Support.ROOF:
			return _roof_supported(c, ignore)
		BuildPieceData.Support.ENDS:
			var ends: Array = Grid.edge_vertices(Grid.edge_for(c, rot))
			return _vertex_supported(ends[0], ignore) or _vertex_supported(ends[1], ignore)
	return true


## Peças que perderiam o apoio se `sid` sumisse (telhados e vigas por perto). Lista de IDs.
func dependents_of(sid: String) -> Array:
	var out: Array = []
	if not stream.entries.has(sid):
		return out
	var ignore: Dictionary = {sid: true}
	var center: Vector2i = stream.entries[sid].cell
	var neighborhood := Rect2(Vector2((center-Vector2i(3,3))*32),Vector2(224,224))
	for other_sid in stream.query(neighborhood):
		var p: Stream.Entry = stream.entries[other_sid]
		if other_sid == sid or p.data == null:
			continue
		if p.data.support_requirements == BuildPieceData.Support.NONE:
			continue
		if absi(p.cell.x - center.x) > 3 or absi(p.cell.y - center.y) > 3:
			continue
		if not _support_ok(p.data, p.cell, p.rotation_step, ignore):
			out.append(other_sid)
	return out


# ---------------------------------------------------------------- materiais

## Quanto falta de cada material para a peça ({} = tem tudo).
func missing_materials(piece_id: String) -> Dictionary:
	var data: BuildPieceData = _db().get_piece(piece_id)
	var missing: Dictionary = {}
	if data == null:
		return missing
	for id in data.material_costs.keys():
		var lack: int = int(data.material_costs[id]) - Game.inventory.get_count(str(id))
		if lack > 0:
			missing[id] = lack
	return missing


func describe_missing(missing: Dictionary) -> String:
	var parts := PackedStringArray()
	for id in missing.keys():
		var n: int = int(missing[id])
		parts.append("%d %s" % [n, Game.items.get_display_name(str(id))])
	return "Faltam " + ", ".join(parts) + "."


# ---------------------------------------------------------------- operações (tudo ou nada)

func place_piece(piece_id: String, c: Vector2i, rot: int, mirror: bool) -> Dictionary:
	var check: Dictionary = can_place(piece_id, c, rot, mirror)
	if not bool(check["ok"]):
		return {"ok": false, "reason": str(check["reason"])}
	var data: BuildPieceData = _db().get_piece(piece_id)
	var missing: Dictionary = missing_materials(piece_id)
	if not missing.is_empty():
		return {"ok": false, "reason": describe_missing(missing)}
	if check.replaces != "" and not pieces.has(check.replaces):
		return {"ok":false,"reason":"Aguarde a montagem da parede."}
	if not Game.begin_inventory():
		return {"ok":false, "reason":"Gravação indisponível."}
	var sid: String = str(_world_state.call("new_structure_id", "bp"))
	var replaced_sid: String = str(check["replaces"])
	var replaced: Node2D = pieces.get(replaced_sid, null) if replaced_sid != "" else null
	var replaced_record: Dictionary = {}
	var areas: Array = [_touched(data, c, rot)]
	if replaced != null:
		replaced_record = structure_record(replaced_sid)
		areas.append(_touched(replaced.data, replaced.cell, replaced.rotation_step))
		_vacate(replaced)
		_world_state.call("remove_structure", replaced_sid)
	var node: Node2D = _spawn(data, sid, c, rot, mirror, 1, false)
	node.placed_at = int(Time.get_unix_time_from_system())
	_occupy(node)
	if not _world_state.call("add_structure", sid, _record(node)):
		_undo_place(node, replaced, replaced_record)
		Game.end_inventory(false)
		return {"ok":false, "reason":"Registro inválido. Nada foi gasto."}
	var outcome: int = Game.inventory.exchange(data.material_costs, [])
	if outcome != Inventory.Exchange.OK:
		_undo_place(node, replaced, replaced_record)
		Game.end_inventory(false)
		return {"ok": false, "reason": "Materiais insuficientes."}
	var refund_text: String = ""
	if replaced != null:
		var rdata: BuildPieceData = _db().get_piece(str(replaced_record.get("piece_id", "")))
		if rdata != null:
			refund_text = _give_refund(rdata.get_refund())
	if not _world_state.call("commit_action", "build"):
		_undo_place(node, replaced, replaced_record)
		Game.end_inventory(false)
		return {"ok": false, "reason": "Não foi possível salvar o mundo. Nada foi gasto."}
	if replaced != null:
		_remove_node(replaced)
	Game.end_inventory(true)
	# 0.7.1: a peça fica em construção (alicerce/andaime) até o jogador terminar com o martelo
	_dust(node.global_position, data.material_type)
	_after_change(areas)
	piece_built.emit(node)
	return {"ok": true, "reason": "", "sid": sid, "position": node.global_position, "refund": refund_text}


func _undo_place(node: Node2D, replaced: Node2D, original: Dictionary) -> void:
	_vacate(node)
	_world_state.call("remove_structure", node.structure_id)
	_remove_node(node)
	if replaced != null:
		_occupy(replaced)
		_world_state.call("add_structure", replaced.structure_id, original)
	# Nenhuma conexão ou rota foi publicada antes do commit.


# ---------------------------------------------------------------- construção manual (0.7.1)

## Peça em construção com este ID (ou null).
func unfinished_piece(sid: String) -> Node2D:
	var node: Node2D = pieces.get(sid, null)
	if node == null or not is_instance_valid(node) or node.state != 1:
		return null
	return node


## Peça em construção tocada nesta posição (paredes, pilares, telhados e pisos). Só peças em construção.
func unfinished_piece_at(world_pos: Vector2) -> Node2D:
	var best: Node2D = null
	for sid in stream.query(Rect2(world_pos,Vector2.ONE)):
		var p: Node2D = pieces.get(sid)
		if p == null:
			continue
		if p.state != 1 or p.data.is_cell():
			continue
		if p.call("contains_point", world_pos) and (best == null or p.global_position.y > best.global_position.y):
			best = p
	if best != null:
		return best
	var rc := Vector2i(floori(world_pos.x / 32.0), floori((world_pos.y + 56.0) / 32.0))
	var rsid: String = grid.get_roof(rc)
	if rsid != "" and unfinished_piece(rsid) != null and not pieces[rsid].faded:
		return pieces[rsid]
	var fc := Vector2i(floori(world_pos.x / 32.0), floori(world_pos.y / 32.0))
	var fsid: String = grid.get_floor(fc)
	if fsid != "" and unfinished_piece(fsid) != null:
		return pieces[fsid]
	return null


## Distância do jogador até a peça (0 = encostado/dentro). Peças sem base física usam a célula inteira.
func work_distance(node: Node2D, from: Vector2) -> float:
	var r: Rect2 = node.call("get_footprint_rect")
	if r.size == Vector2.ZERO:
		r = Rect2(node.global_position - Vector2(16, 16), Vector2(32, 32))
		if node.data.is_cell():
			r = Rect2(Vector2(node.cell.x * 32, node.cell.y * 32), Vector2(32, 32))
	var closest := Vector2(clampf(from.x, r.position.x, r.end.x), clampf(from.y, r.position.y, r.end.y))
	return closest.distance_to(from)


## Ponto da peça para onde o personagem vira ao martelar.
func work_point(node: Node2D) -> Vector2:
	if node.data.is_cell():
		return Vector2(node.cell.x * 32 + 16, node.cell.y * 32 + 16)
	return node.global_position


## Pode dar uma martelada nesta peça agora? Não muda nada.
## `equipped_tool`: ItemData.ToolType da ferramenta equipada (0 = nenhuma).
## Retorna {"ok", "reason", "code", "progress", "required", "remaining", "piece_id", "name"}.
## code: "ok", "missing", "completed", "no_hammer", "far", "blocked".
func can_work_on_piece(structure_id: String, player_position: Vector2, equipped_tool: int) -> Dictionary:
	var res: Dictionary = {"ok": false, "reason": "", "code": "missing", "progress": 0, "required": 0, "remaining": 0, "piece_id": "", "name": ""}
	var node: Node2D = pieces.get(structure_id, null)
	if node == null or not is_instance_valid(node):
		res["reason"] = "Esta construção não existe mais."
		return res
	var required: int = int(node.construction_hits_required)
	var progress: int = int(node.construction_progress)
	res["piece_id"] = node.data.piece_id
	res["name"] = node.data.display_name
	res["required"] = required
	res["progress"] = progress if node.state == 1 else required
	res["remaining"] = maxi(0, required - int(res["progress"]))
	if node.state != 1:
		res["code"] = "completed"
		res["reason"] = "Esta construção já está pronta."
		return res
	if equipped_tool != HAMMER_TOOL:
		res["code"] = "no_hammer"
		res["reason"] = "Equipe o Martelo de Construção no espaço Ferramenta."
		return res
	if work_distance(node, player_position) > INTERACT_RANGE:
		res["code"] = "far"
		res["reason"] = "Aproxime-se da construção."
		return res
	# a última martelada liga a colisão: ninguém pode estar em cima da peça nessa hora
	if progress + 1 >= required and node.data.blocks_player:
		var r: Rect2 = node.call("get_footprint_rect")
		if r.size != Vector2.ZERO:
			if world.wildlife != null and world.wildlife.occupies(r.grow(1)):
				res["code"] = "blocked"
				res["reason"] = "Há um animal na área da construção."
				return res
			if Rect2(player_position - Vector2(7, 6), Vector2(14, 8)).intersects(r.grow(1.0)):
				res["code"] = "blocked"
				res["reason"] = "Saia de cima da construção."
				return res
			for e in get_tree().get_nodes_in_group("enemies"):
				if not e.is_dead and Rect2(e.global_position - Vector2(10, 8), Vector2(20, 10)).intersects(r.grow(1.0)):
					res["code"] = "blocked"
					res["reason"] = "Algo está no caminho."
					return res
	res["ok"] = true
	res["code"] = "ok"
	return res


## Aplica UMA martelada (chamado no quadro de impacto da animação). Confere tudo de novo antes.
## Grava o mundo; se a gravação falhar, a martelada é desfeita.
## Retorna {"ok", "reason", "completed", "progress", "required", "name"}.
func apply_work_to_piece(structure_id: String) -> Dictionary:
	var player: Node2D = world.call("get_player")
	var tool_type: int = equipped_tool_type()
	var check: Dictionary = can_work_on_piece(structure_id, player.global_position, tool_type)
	var out: Dictionary = {"ok": false, "reason": str(check["reason"]), "completed": false, "progress": int(check["progress"]), "required": int(check["required"]), "name": str(check["name"])}
	if not bool(check["ok"]):
		return out
	if bool(player.get("dead")):
		out["reason"] = ""
		return out
	var tool_def: Resource = Game.equipment.get_equipped_def("tool")
	if tool_def == null or str(tool_def.get("item_id")) != HAMMER_ITEM:
		out["reason"] = "Equipe o Martelo de Construção no espaço Ferramenta."
		return out
	var node: Node2D = pieces[structure_id]
	var original := structure_record(structure_id)
	var before: int = int(node.construction_progress)
	var done: bool = bool(node.call("apply_work_progress", 1))
	if not _world_state.call("add_structure", structure_id, _record(node)) or not _world_state.call("save_now"):
		if done:
			node.call("reopen_construction")
		node.call("revert_work_progress", before)
		_world_state.call("add_structure", structure_id, original)
		out["reason"] = "Não foi possível salvar o mundo. A martelada foi desfeita."
		out["progress"] = before
		work_progressed.emit(node)
		return out
	_dust(work_point(node), node.data.material_type)
	out["ok"] = true
	out["progress"] = int(node.construction_progress)
	out["completed"] = done
	if done:
		stream.entries[structure_id].state = 2
		_after_change([_touched(node.data, node.cell, node.rotation_step)])
		_world_state.call("add_structure", structure_id, _record(node))   # cômodo atualizado
		_request_save()
		piece_completed.emit(node)
	work_progressed.emit(node)
	return out


## Tipo de ferramenta equipada agora (ItemData.ToolType; 0 = nenhuma).
func equipped_tool_type() -> int:
	var def: Resource = Game.equipment.get_equipped_def("tool")
	if def == null:
		return 0
	return int(def.get("tool_type"))


## Move (e/ou gira) uma peça já construída. Não gasta material. A peça original só muda depois de tudo conferido.
func move_piece(sid: String, c: Vector2i, rot: int, mirror: bool) -> Dictionary:
	var node: Node2D = pieces.get(sid, null)
	if node == null:
		return {"ok": false, "reason": "Peça não encontrada."}
	var data: BuildPieceData = node.data
	if not data.can_be_moved:
		return {"ok": false, "reason": "Esta peça não pode ser movida."}
	if node.state != 2:
		return {"ok": false, "reason": "Termine a construção primeiro."}
	if c == node.cell and posmod(rot, 4) == node.rotation_step and mirror == node.mirrored:
		return {"ok": true, "reason": "", "unchanged": true}
	if world.wildlife != null and not world.wildlife.attached("fence",sid).is_empty():
		return {"ok":false,"reason":"Desamarre o animal antes de mover a cerca."}
	var check: Dictionary = can_place(data.piece_id, c, rot, mirror, sid)
	if not bool(check["ok"]):
		return {"ok": false, "reason": str(check["reason"])}
	if str(check["replaces"]) != "":
		return {"ok": false, "reason": "Já existe uma peça neste lugar."}
	var deps: Array = dependents_of(sid)
	if not deps.is_empty():
		return {"ok": false, "reason": "Há telhado ou viga apoiado nesta peça. Remova-os primeiro."}
	var original := structure_record(sid)
	var old_cell: Vector2i = node.cell
	var old_rot: int = node.rotation_step
	var old_mirror: bool = node.mirrored
	var areas: Array = [_touched(data, old_cell, old_rot), _touched(data, c, rot)]
	_vacate(node)
	node.call("setup", data, sid, c, rot, mirror, 2, node.is_open)
	_occupy(node)
	if not _world_state.call("add_structure", sid, _record(node)) or not _world_state.call("save_now"):
		_vacate(node)
		node.call("setup", data, sid, old_cell, old_rot, old_mirror, 2, node.is_open)
		_occupy(node)
		_world_state.call("add_structure", sid, original)
		_after_change(areas)
		return {"ok": false, "reason": "Não foi possível salvar o mundo. A peça voltou ao lugar."}
	_after_change(areas)
	return {"ok": true, "reason": ""}


## Gira no lugar: pisos/telhados mudam a direção do desenho; paredes passam para o próximo lado da célula.
func rotate_piece(sid: String) -> Dictionary:
	var node: Node2D = pieces.get(sid, null)
	if node == null:
		return {"ok": false, "reason": "Peça não encontrada."}
	var data: BuildPieceData = node.data
	if not data.can_be_rotated and not data.is_edge():
		return {"ok": false, "reason": "Esta peça não gira."}
	var steps: int = 4 if data.is_edge() else maxi(1, data.rotation_steps)
	return move_piece(sid, node.cell, (node.rotation_step + 1) % steps, node.mirrored)


## Demole e devolve parte do material (BuildPieceData.demolition_refund_ratio, arredondado para baixo).
func demolish(sid: String) -> Dictionary:
	var node: Node2D = pieces.get(sid, null)
	if node == null:
		return {"ok": false, "reason": "Peça não encontrada."}
	var data: BuildPieceData = node.data
	if not data.can_be_demolished:
		return {"ok": false, "reason": "Esta peça não pode ser demolida."}
	var deps: Array = dependents_of(sid)
	if not deps.is_empty():
		return {"ok": false, "reason": "Há telhado ou viga apoiado nesta peça. Demola-os primeiro."}
	if not Game.begin_inventory():
		return {"ok":false, "reason":"Gravação indisponível."}
	var rec := structure_record(sid)
	var area: Dictionary = _touched(data, node.cell, node.rotation_step)
	var pos: Vector2 = node.global_position
	if not _world_state.call("remove_structure", sid):
		Game.end_inventory(false)
		return {"ok":false, "reason":"Peça ausente no registro do mundo."}
	var refund_text: String = _give_refund(data.get_refund())
	var fauna = world.wildlife
	var tied: Dictionary = fauna.detach_for_removal("fence",sid) if fauna != null else {}
	var ok: bool = _world_state.call("commit_action", "demolish")
	if fauna != null:
		fauna.finish_removal(tied,ok)
	if not ok:
		_world_state.call("add_structure", sid, rec)
		Game.end_inventory(false)
		return {"ok": false, "reason": "Não foi possível salvar o mundo. Nada foi demolido."}
	_vacate(node)
	_remove_node(node)
	Game.end_inventory(true)
	_dust(pos, data.material_type)
	_after_change([area])
	return {"ok": true, "reason": "", "refund": refund_text}


## Devolve materiais. O que não couber fica como recompensa pendente (nunca se perde).
func _give_refund(refund: Dictionary) -> String:
	var parts := PackedStringArray()
	for id in refund.keys():
		var n: int = int(refund[id])
		if n <= 0:
			continue
		Game.inventory.add_or_hold(str(id), n)
		parts.append("%d %s" % [n, Game.items.get_display_name(str(id))])
	return ", ".join(parts)


## Abre/fecha porta, portão ou janela.
func toggle_open(sid: String) -> Dictionary:
	var node: Node2D = pieces.get(sid, null)
	if node == null or not node.data.is_openable():
		return {"ok": false, "reason": ""}
	if node.state != 2:
		return {"ok": false, "reason": "Termine a construção primeiro."}
	var opening: bool = not node.is_open
	if not opening and node.data.collision_kind == BuildPieceData.CollisionKind.DOOR:
		var r: Rect2 = _footprint_for(node.data, node.cell, node.rotation_step).grow(2.0)
		var player: Node2D = world.call("get_player")
		if world.wildlife != null and world.wildlife.occupies(r):
			return {"ok":false,"reason":"Há um animal na passagem."}
		if Rect2(player.global_position - Vector2(7, 6), Vector2(14, 8)).intersects(r):
			return {"ok": false, "reason": "Saia da passagem para fechar."}
		for e in get_tree().get_nodes_in_group("enemies"):
			if not e.is_dead and Rect2(e.global_position - Vector2(10, 8), Vector2(20, 10)).intersects(r):
				return {"ok": false, "reason": "Algo está no caminho."}
	node.call("set_open", opening, true)
	# 0.10.7 (pendência 3): porta, portão e janela não gastam nem dão nada, então voltam para o intervalo de
	# gravação (_request_save), como até a 0.10.4. Desde a 0.10.5 cada toque gravava o mundo inteiro na hora
	# (save_now), o que custa caro com milhares de peças. O registro entra no estado do mundo agora (marca pendente)
	# e é confirmado pelo temporizador, por outra ação, pelo autosave, pela pausa, pela perda de foco, pelo Voltar ou
	# ao fechar. Se a gravação falhar, o aviso de sempre aparece e a marca pendente continua para a próxima tentativa.
	if not _world_state.call("add_structure", sid, _record(node)):
		node.call("set_open", not opening, false)
		_world_state.call("add_structure", sid, _record(node))
		return {"ok":false, "reason":"Falha ao salvar. A alteração foi desfeita."}
	stream.entries[sid].is_open = opening
	_request_save()
	world.call("refresh_navigation")
	return {"ok": true, "reason": "", "open": opening}


# ---------------------------------------------------------------- toque e consulta

## Peça tocada (posição do mundo) ou null. Prioridade: peças em pé (a da frente), telhado visível, piso.
func piece_at(world_pos: Vector2, include_floors: bool = true, include_roofs: bool = true) -> Node2D:
	var best: Node2D = null
	for sid in stream.query(Rect2(world_pos,Vector2.ONE)):
		var p: Node2D = pieces.get(sid)
		if p == null:
			continue
		if p.data.is_cell():
			continue
		if p.call("contains_point", world_pos) and (best == null or p.global_position.y > best.global_position.y):
			best = p
	if best != null:
		return best
	if include_roofs:
		var c := Vector2i(floori(world_pos.x / 32.0), floori((world_pos.y + 56.0) / 32.0))
		var rsid: String = grid.get_roof(c)
		if rsid != "" and pieces.has(rsid) and not pieces[rsid].faded:
			return pieces[rsid]
	if include_floors:
		var fc := Vector2i(floori(world_pos.x / 32.0), floori(world_pos.y / 32.0))
		var fsid: String = grid.get_floor(fc)
		if fsid != "" and pieces.has(fsid):
			return pieces[fsid]
	return null


func is_in_reach(node: Node2D, from: Vector2) -> bool:
	var r: Rect2 = node.call("get_footprint_rect")
	if r.size == Vector2.ZERO:
		r = Rect2(node.global_position - Vector2(16, 16), Vector2(32, 32))
	var closest := Vector2(clampf(from.x, r.position.x, r.end.x), clampf(from.y, r.position.y, r.end.y))
	return closest.distance_to(from) <= INTERACT_RANGE


# ---------------------------------------------------------------- telhados e cômodos

func _physics_process(_delta: float) -> void:
	if not ready_for_building or world == null:
		return
	var player: Node2D = world.call("get_player")
	var pc := Vector2i(floori(player.global_position.x / 32.0), floori(player.global_position.y / 32.0))
	if pc == _player_cell and not _rooms_dirty:
		return
	_player_cell = pc
	if _rooms_dirty:
		_rooms_dirty = false
		var t := Time.get_ticks_usec()
		rooms.rebuild(grid, _is_room_boundary)
		stream.stats.rooms_us += Time.get_ticks_usec()-t
	var target: Dictionary = rooms.roofs_to_fade(grid, pc)
	for c in _faded.keys():
		if not target.has(c):
			var sid: String = grid.get_roof(c)
			if pieces.has(sid):
				pieces[sid].call("set_faded", false)
	for c in target.keys():
		var sid2: String = grid.get_roof(c)
		if pieces.has(sid2):
			pieces[sid2].call("set_faded", true)
	_faded = target


func _is_room_boundary(sid: String) -> bool:
	return stream.entries.has(sid) and stream.entries[sid].state == 2 and stream.entries[sid].data.is_wall_like()


func room_id_at(c: Vector2i) -> int:
	return rooms.room_at(c)


# ---------------------------------------------------------------- efeitos e salvamento

func _dust(pos: Vector2, material: String) -> void:
	var p := CPUParticles2D.new()
	p.position = pos + Vector2(0, -6)
	p.z_index = 30
	p.one_shot = true
	p.emitting = false
	p.amount = 14
	p.lifetime = 0.55
	p.explosiveness = 0.9
	p.direction = Vector2(0, -1)
	p.spread = 80.0
	p.gravity = Vector2(0, 160)
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 70.0
	p.scale_amount_min = 1.5
	p.scale_amount_max = 3.0
	p.color = Color(0.78, 0.66, 0.5, 0.9) if material == "wood" else Color(0.72, 0.74, 0.8, 0.9)
	world.add_child(p)
	p.emitting = true
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)


## Registro salvo de uma peça (BuildingPiece.to_record) + "room_id": o cômodo em que ela está (0 = fora/borda).
## O cômodo é recalculado ao abrir o jogo; o número salvo é só informativo.
func _record(node: Node2D) -> Dictionary:
	var rec: Dictionary = node.call("to_record")
	rec["room_id"] = rooms.room_at(node.cell)
	return rec


func _request_save() -> void:
	if _save_timer != null and _save_timer.is_stopped():
		_save_timer.start(SAVE_DELAY)


func _save_world_now() -> void:
	_world_state.call("save_now")


func _as_int(v: Variant) -> int:
	if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT:
		return int(v)
	return 0
