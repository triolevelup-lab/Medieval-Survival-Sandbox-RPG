extends Node
## Modo de posicionamento de estruturas (0.6). Mostra uma prévia (fantasma) da estrutura alinhada à grade
## de tiles, verde quando o local serve e vermelha quando não serve, e espera CONFIRMAR ou CANCELAR.
##
## Mover a prévia: tocar (ou arrastar o dedo) na área de jogo. O jogador pode andar com o joystick enquanto isso.
## O item só é consumido quando a estrutura é realmente colocada e o mundo foi salvo (World.place_structure).

signal started(item_id: String)
signal status_changed(text: String, ok: bool)
signal finished(placed: bool)

const ItemData = preload("res://scripts/data/item_data.gd")
const COLOR_OK := Color(0.55, 1.0, 0.55, 0.72)
const COLOR_BAD := Color(1.0, 0.45, 0.4, 0.72)
const RECHECK_SECONDS := 0.12
## Distância inicial da prévia à frente do jogador (pixels).
const START_DISTANCE := 40.0

var world: Node2D
var player: Node2D

var item_id: String = ""
var _target: Vector2 = Vector2.ZERO
var _ghost: Sprite2D
var _last_check: Dictionary = {}
var _recheck: float = 0.0


func setup(the_world: Node2D, the_player: Node2D) -> void:
	world = the_world
	player = the_player
	_ghost = Sprite2D.new()
	_ghost.name = "PlacementGhost"
	_ghost.visible = false
	_ghost.z_index = 50
	world.add_child(_ghost)
	set_process(false)


func is_active() -> bool:
	return item_id != ""


## Entra no modo de posicionamento. Retorna false (com aviso) se o item não puder ser colocado agora.
func start(new_item_id: String) -> bool:
	var def: ItemData = Game.items.get_item(new_item_id)
	if def == null or not def.is_placeable():
		Game.notice.emit("Este item não pode ser colocado.", "warning")
		return false
	if Game.inventory.get_count(new_item_id) < 1:
		Game.notice.emit("Você não tem este item no inventário.", "warning")
		return false
	if bool(player.get("dead")):
		return false
	item_id = new_item_id
	_ghost.texture = def.placeable_preview if def.placeable_preview != null else def.icon
	_ghost.offset = def.placeable_preview_offset if def.placeable_preview != null else Vector2(0, -16)
	_ghost.visible = true
	_target = player.global_position + _facing_vector() * START_DISTANCE
	_recheck = 0.0
	set_process(true)
	started.emit(item_id)
	_update()
	return true


## Novo ponto escolhido pelo toque (posição de mundo).
func move_to(world_pos: Vector2) -> void:
	if not is_active():
		return
	_target = world_pos
	_update()


func confirm() -> void:
	if not is_active():
		return
	var result: Dictionary = world.place_structure(item_id, _target)
	if bool(result["ok"]):
		var name_text: String = Game.items.get_display_name(item_id)
		_stop()
		Game.notice.emit("%s colocada." % name_text, "info")
		finished.emit(true)
		return
	Game.notice.emit(str(result["reason"]), "warning")
	_update()


func cancel() -> void:
	if not is_active():
		return
	_stop()
	Game.notice.emit("Posicionamento cancelado.", "info")
	finished.emit(false)


func _stop() -> void:
	item_id = ""
	_ghost.visible = false
	set_process(false)


func _process(delta: float) -> void:
	if bool(player.get("dead")):
		cancel()
		return
	_recheck -= delta
	if _recheck <= 0.0:
		_update()


## Revalida o local (o jogador ou um slime pode ter se mexido) e atualiza cor e texto.
func _update() -> void:
	_recheck = RECHECK_SECONDS
	_last_check = world.check_placement(item_id, _target)
	var ok: bool = bool(_last_check["ok"])
	_ghost.position = _last_check["position"]
	_ghost.modulate = COLOR_OK if ok else COLOR_BAD
	status_changed.emit("Local livre: toque em CONFIRMAR" if ok else str(_last_check["reason"]), ok)


func _facing_vector() -> Vector2:
	match str(player.get("facing")):
		"up":
			return Vector2.UP
		"left":
			return Vector2.LEFT
		"right":
			return Vector2.RIGHT
	return Vector2.DOWN
