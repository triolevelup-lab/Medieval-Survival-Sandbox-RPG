extends Node
## Modo de posicionamento das peças de construção (0.7): prévia fantasma, mover, girar, espelhar, ajustar na grade,
## confirmar e cancelar. Também é usado para MOVER uma peça já construída (modo de edição).
##
## Como a prévia acompanha o toque:
## - pisos: a célula tocada; telhados: a célula que aparece embaixo do dedo (o telhado é desenhado 56 px acima);
## - paredes/portas/janelas/cercas: a LINHA da grade mais próxima do toque (horizontal ou vertical, conforme a
##   rotação). Girar troca o lado da célula em que a peça fica (sul, oeste, norte, leste);
## - pilares e colunas: o canto da grade mais próximo.
## Nada é gasto aqui: quem confere e constrói é o BuildingSystem (só ao CONFIRMAR).

signal started(mode: int)
signal status_changed(text: String, ok: bool, cost_text: String)
signal finished(done: bool)
signal built(world_pos: Vector2)

const BuildPieceData = preload("res://scripts/data/build_piece_data.gd")
const PIECE_SCENE: PackedScene = preload("res://scenes/building/building_piece.tscn")
const GridOverlay = preload("res://scripts/building/build_grid_overlay.gd")

enum Mode { NONE, PLACE, MOVE }
const RECHECK_SECONDS := 0.15
const START_DISTANCE := 48.0
const ROOF_TOUCH_OFFSET := 56.0

var world: Node2D
var player: Node2D
var building: Node

var mode: int = Mode.NONE
var piece_id: String = ""
var moving_sid: String = ""
var cell: Vector2i = Vector2i.ZERO
var rot: int = 0
var mirror: bool = false

var _data: BuildPieceData
var _ghost: Node2D
var _grid: GridOverlay
var _recheck: float = 0.0
var _last_ok: bool = false


func setup(the_world: Node2D, the_player: Node2D, the_building: Node) -> void:
	world = the_world
	player = the_player
	building = the_building
	set_process(false)


func is_active() -> bool:
	return mode != Mode.NONE


func start_place(new_piece_id: String) -> bool:
	var data: BuildPieceData = Game.building_pieces.get_piece(new_piece_id)
	if data == null:
		return false
	_begin(Mode.PLACE, data)
	piece_id = new_piece_id
	moving_sid = ""
	rot = 0
	mirror = false
	set_target(player.global_position + _facing_vector() * START_DISTANCE)
	return true


## Mover uma peça já construída: a original fica meio transparente até confirmar (ou volta igual ao cancelar).
func start_move(sid: String) -> bool:
	var node: Node2D = building.pieces.get(sid, null)
	if node == null:
		return false
	_begin(Mode.MOVE, node.data)
	piece_id = node.data.piece_id
	moving_sid = sid
	cell = node.cell
	rot = node.rotation_step
	mirror = node.mirrored
	node.modulate.a = 0.35
	_update()
	return true


func _begin(new_mode: int, data: BuildPieceData) -> void:
	_clear_ghost()
	mode = new_mode
	_data = data
	_ghost = PIECE_SCENE.instantiate()
	_ghost.z_index = 40
	world.add_child(_ghost)
	if _grid == null:
		_grid = GridOverlay.new()
		_grid.name = "BuildGrid"
		_grid.z_index = 39
		world.add_child(_grid)
	_grid.visible = true
	player.set("arrow_keys_locked", true)
	set_process(true)
	started.emit(new_mode)


# ---------------------------------------------------------------- controles

func set_target(world_pos: Vector2) -> void:
	if not is_active():
		return
	if _data.is_vertex():
		cell = Vector2i(roundi(world_pos.x / 32.0), roundi(world_pos.y / 32.0))
	elif _data.is_edge():
		if rot % 2 == 0:
			var line: int = roundi(world_pos.y / 32.0)
			cell = Vector2i(floori(world_pos.x / 32.0), line - 1 if rot == 0 else line)
		else:
			var col: int = roundi(world_pos.x / 32.0)
			cell = Vector2i(col if rot == 1 else col - 1, floori(world_pos.y / 32.0))
	elif _data.is_roof():
		cell = Vector2i(floori(world_pos.x / 32.0), floori((world_pos.y + ROOF_TOUCH_OFFSET) / 32.0))
	else:
		cell = Vector2i(floori(world_pos.x / 32.0), floori(world_pos.y / 32.0))
	_update()


func nudge(d: Vector2i) -> void:
	if not is_active():
		return
	cell += d
	_update()


## dir: +1 = direita (horário), -1 = esquerda (anti-horário). Paredes: passa para o próximo lado da célula.
func rotate(dir: int) -> void:
	if not is_active():
		return
	var steps: int = 4 if _data.is_edge() else maxi(1, _data.rotation_steps)
	if steps <= 1:
		status_changed.emit("Esta peça não gira.", _last_ok, _cost_text())
		return
	rot = posmod(rot + dir, steps)
	_update()


func toggle_mirror() -> void:
	if not is_active():
		return
	if not _data.can_mirror:
		status_changed.emit("Esta peça não pode ser espelhada.", _last_ok, _cost_text())
		return
	mirror = not mirror
	_update()


func can_mirror() -> bool:
	return is_active() and _data.can_mirror


func can_rotate() -> bool:
	return is_active() and (_data.is_edge() or _data.rotation_steps > 1)


func confirm() -> void:
	if not is_active():
		return
	var result: Dictionary
	if mode == Mode.PLACE:
		result = building.place_piece(piece_id, cell, rot, mirror)
		if bool(result["ok"]):
			# 0.7.1: a peça fica em construção; quem termina é o jogador com o Martelo de Construção
			var msg: String = "Estrutura posicionada: %s. Termine com o Martelo de Construção." % _data.display_name
			if str(result.get("refund", "")) != "":
				msg += " Parede substituída (devolvido: %s)." % str(result["refund"])
			Game.notice.emit(msg, "info")
			built.emit(result["position"])
			# continua no modo de construção para colocar a próxima peça igual (CANCELAR sai)
			_update()
			return
	else:
		result = building.move_piece(moving_sid, cell, rot, mirror)
		if bool(result["ok"]):
			Game.notice.emit("Peça movida.", "info")
			_stop(true)
			return
	Game.notice.emit(str(result["reason"]), "warning")
	_update()


func cancel() -> void:
	if not is_active():
		return
	if mode == Mode.MOVE:
		Game.notice.emit("Movimento cancelado: a peça ficou onde estava.", "info")
	else:
		Game.notice.emit("Construção cancelada. Nada foi gasto.", "info")
	_stop(false)


func _stop(done: bool) -> void:
	if moving_sid != "" and building.pieces.has(moving_sid):
		building.pieces[moving_sid].modulate.a = 1.0
	_clear_ghost()
	mode = Mode.NONE
	moving_sid = ""
	player.set("arrow_keys_locked", false)
	set_process(false)
	finished.emit(done)


func _clear_ghost() -> void:
	if _ghost != null and is_instance_valid(_ghost):
		_ghost.queue_free()
	_ghost = null
	if _grid != null:
		_grid.visible = false


# ---------------------------------------------------------------- prévia

func _process(delta: float) -> void:
	if bool(player.get("dead")):
		cancel()
		return
	_recheck -= delta
	if _recheck <= 0.0:
		_update()


func _update() -> void:
	if not is_active() or _ghost == null:
		return
	_recheck = RECHECK_SECONDS
	_ghost.call("setup", _data, "", cell, rot, mirror, 0, false)
	_grid.set_center(cell)
	if _data.is_cell():
		_ghost.call("set_mask", _ghost_mask())
	var check: Dictionary = building.can_place(piece_id, cell, rot, mirror, moving_sid)
	var ok: bool = bool(check["ok"])
	var text: String = ""
	if ok:
		text = "Local livre: toque em CONFIRMAR"
		if str(check["replaces"]) != "":
			text = "Substitui a parede (devolve parte dela)"
	else:
		text = str(check["reason"])
	if ok and mode == Mode.PLACE:
		var missing: Dictionary = building.missing_materials(piece_id)
		if not missing.is_empty():
			ok = false
			text = building.describe_missing(missing)
	_last_ok = ok
	_ghost.call("set_ghost", ok)
	status_changed.emit(text, ok, _cost_text())


func _ghost_mask() -> int:
	var layer: Dictionary = building.grid.roofs if _data.is_roof() else building.grid.floors
	var m: int = 0
	var dirs: Array = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
	for i in 4:
		var sid: String = str(layer.get(cell + dirs[i], ""))
		if sid == "" or sid == moving_sid or not building.stream.entries.has(sid):
			continue
		var other = building.stream.entries[sid]
		if _data.is_roof() or other.data.material_type == _data.material_type:
			m |= 1 << i
	return m


func _cost_text() -> String:
	if _data == null:
		return ""
	if mode == Mode.MOVE:
		return "Mover não gasta material."
	var parts := PackedStringArray()
	for id in _data.material_costs.keys():
		parts.append("%d %s (tem %d)" % [int(_data.material_costs[id]), Game.items.get_display_name(str(id)), Game.inventory.get_count(str(id))])
	return "Custo: " + ", ".join(parts)


func _facing_vector() -> Vector2:
	match str(player.get("facing")):
		"up":
			return Vector2.UP
		"left":
			return Vector2.LEFT
		"right":
			return Vector2.RIGHT
	return Vector2.DOWN
