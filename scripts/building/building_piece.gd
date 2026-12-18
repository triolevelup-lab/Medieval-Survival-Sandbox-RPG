extends Node2D
## Uma peça construída (0.7): piso, parede, porta, janela, telhado, pilar, viga, arco, cerca ou portão.
## Uma única cena genérica (scenes/building/building_piece.tscn) serve para todas: o visual, a colisão e o
## comportamento vêm do BuildPieceData. A peça não conhece o inventário nem o save: quem cria, move, gira,
## demole, abre e fecha é o BuildingSystem.
##
## Estados: PREVIEW (fantasma, sem física, nunca é salvo), UNDER_CONSTRUCTION (montando), COMPLETED, DESTROYED.
## 0.7.1: a montagem é MANUAL. A peça nasce UNDER_CONSTRUCTION com 0 marteladas; cada martelada (Martelo de
## Construção + botão CONSTRUIR) soma 1. O desenho avança pelos 4 estágios de montagem da arte e, ao chegar em
## construction_hits_required, a peça fica COMPLETED: só então ganha colisão, entra na navegação e nas conexões.
## Posição do nó (ponto de apoio, usado na ordenação por Y):
## - célula: canto de cima/esquerda da célula (pisos na camada do chão, telhados na camada de cima);
## - borda H: meio da borda; borda V: ponta sul da borda; vértice: o próprio canto.

signal construction_finished(piece: Node2D)

const BuildPieceData = preload("res://scripts/data/build_piece_data.gd")
const Grid = preload("res://scripts/building/building_grid.gd")

enum State { PREVIEW, UNDER_CONSTRUCTION, COMPLETED, DESTROYED }
const STATE_NAMES := ["PREVIEW", "UNDER_CONSTRUCTION", "COMPLETED", "DESTROYED"]
const COLOR_OK := Color(0.55, 1.0, 0.6, 0.62)
const COLOR_BAD := Color(1.0, 0.4, 0.38, 0.62)
const COLOR_SELECTED := Color(1.25, 1.2, 0.85, 1.0)
const ROOF_FADED_ALPHA := 0.22

var data: BuildPieceData
var structure_id: String = ""
## Célula escolhida (para vértices: o próprio vértice).
var cell: Vector2i = Vector2i.ZERO
var rotation_step: int = 0
var mirrored: bool = false
var state: int = State.COMPLETED
var is_open: bool = false
var placed_at: int = 0
var mask: int = 0
var faded: bool = false
## 0.7.1: marteladas já dadas e marteladas necessárias (cópia do BuildPieceData no momento da colocação).
var construction_progress: int = 0
var construction_hits_required: int = 1

var _tile: Sprite2D
var _sprite: AnimatedSprite2D
var _body: StaticBody2D
var _fade_tween: Tween
var _build_tween: Tween


## Prepara a peça. Pode ser chamado de novo para mudar posição/rotação (mover e girar).
func setup(piece: BuildPieceData, sid: String, at_cell: Vector2i, rot: int, mirror: bool, new_state: int, open_state: bool) -> void:
	data = piece
	structure_id = sid
	cell = at_cell
	rotation_step = posmod(rot, maxi(1, piece.rotation_steps)) if not piece.is_edge() else posmod(rot, 4)
	mirrored = mirror and piece.can_mirror
	state = new_state
	construction_hits_required = maxi(1, piece.construction_hits_required)
	is_open = open_state and piece.is_openable()
	name = "Piece_" + sid if sid != "" else "PieceGhost"
	if not is_in_group("building_pieces") and new_state != State.PREVIEW:
		add_to_group("building_pieces")
	position = world_position()
	_build_visual()
	_rebuild_collision()
	apply_visual()


# ---------------------------------------------------------------- grade

func slot_key() -> Variant:
	if data.is_edge():
		return Grid.edge_for(cell, rotation_step)
	return cell


func edge_key() -> Vector3i:
	return Grid.edge_for(cell, rotation_step)


func world_position() -> Vector2:
	if data.is_edge():
		return Grid.edge_position(edge_key())
	return Vector2(cell.x * Grid.TILE, cell.y * Grid.TILE)


func orientation() -> String:
	if data.is_vertex():
		return "p"
	if data.is_edge():
		return "h" if edge_key().x == Grid.H else "v"
	return "cell"


# ---------------------------------------------------------------- visual

func _build_visual() -> void:
	if data.is_cell():
		if _tile == null:
			_tile = Sprite2D.new()
			_tile.name = "Tile"
			_tile.centered = false
			_tile.region_enabled = true
			add_child(_tile)
		_tile.texture = data.tile_atlas
		_tile.position = data.tile_draw_offset
	else:
		if _sprite == null:
			_sprite = AnimatedSprite2D.new()
			_sprite.name = "Sprite"
			_sprite.centered = false
			add_child(_sprite)
			_sprite.animation_finished.connect(_on_sprite_finished)
		_sprite.sprite_frames = data.sprite_frames
		_sprite.offset = -data.anchor_offset
		_sprite.scale = Vector2(-1, 1) if mirrored else Vector2.ONE


func set_mask(new_mask: int) -> void:
	mask = new_mask
	if data != null and data.is_cell() and state != State.UNDER_CONSTRUCTION:
		_set_tile_frame(mask)


func _set_tile_frame(m: int) -> void:
	var ts: Vector2i = data.tile_size
	var rot_block: int = (rotation_step % 2) if data.rotation_steps > 1 else 0
	var col: int = m % 4
	var row: int = int(m / 4) + rot_block * 4
	_tile.region_rect = Rect2(col * ts.x, row * ts.y, ts.x, ts.y)


func _set_tile_build_frame(k: int) -> void:
	var ts: Vector2i = data.tile_size
	_tile.region_rect = Rect2(k * ts.x, 8 * ts.y, ts.x, ts.y)


## Animação parada que combina com o estado atual (fechada/aberta, peça pronta).
func apply_visual() -> void:
	if state == State.UNDER_CONSTRUCTION:
		_apply_construction_stage()
		return
	if data.is_cell():
		_set_tile_frame(mask)
		return
	_sprite.speed_scale = 1.0
	var anim: String = _idle_animation()
	if _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation(anim):
		_sprite.play(anim)
		_sprite.stop()
		_sprite.frame = 0


func _idle_animation() -> String:
	var o: String = orientation()
	if data.is_openable():
		return o + ("_open" if is_open else "_closed")
	return o


## Fantasma do modo de posicionamento: verde (pode) ou vermelho (não pode).
func set_ghost(valid: bool) -> void:
	modulate = COLOR_OK if valid else COLOR_BAD


func set_selected(selected: bool) -> void:
	modulate = COLOR_SELECTED if selected else Color.WHITE
	if faded and not selected:
		modulate.a = ROOF_FADED_ALPHA


## Telhado transparente quando o jogador está dentro (ou embaixo) dele.
func set_faded(value: bool) -> void:
	if faded == value:
		return
	faded = value
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(self, "modulate:a", ROOF_FADED_ALPHA if value else 1.0, 0.25)


# ---------------------------------------------------------------- construção (montagem manual, 0.7.1)

## Começa (ou retoma, ao carregar o jogo) a montagem manual com `progress` marteladas já dadas.
func begin_manual_construction(progress: int = 0, hits_required: int = -1) -> void:
	if _build_tween != null and _build_tween.is_valid():
		_build_tween.kill()
	if hits_required > 0:
		construction_hits_required = clampi(hits_required, 1, 20)
	construction_progress = clampi(progress, 0, construction_hits_required - 1)
	state = State.UNDER_CONSTRUCTION
	_update_collision_enabled()
	apply_visual()


func is_under_construction() -> bool:
	return state == State.UNDER_CONSTRUCTION


func get_construction_progress() -> int:
	return construction_progress


func get_construction_ratio() -> float:
	return float(construction_progress) / float(maxi(1, construction_hits_required))


## Soma marteladas. Retorna true se a peça ficou pronta com esta martelada.
func apply_work_progress(amount: int = 1) -> bool:
	if state != State.UNDER_CONSTRUCTION:
		return false
	construction_progress = mini(construction_hits_required, construction_progress + maxi(0, amount))
	if construction_progress >= construction_hits_required:
		finish_construction()
		return true
	apply_visual()
	return false


## Volta uma martelada (a gravação do mundo falhou). Só vale para peças ainda em construção.
func revert_work_progress(previous: int) -> void:
	if state != State.UNDER_CONSTRUCTION:
		return
	construction_progress = clampi(previous, 0, construction_hits_required - 1)
	apply_visual()


## Peça pronta: desenho final, colisão ligada. Quem atualiza conexões, navegação e cômodos é o BuildingSystem.
func finish_construction() -> void:
	if state == State.DESTROYED:
		return
	if _build_tween != null and _build_tween.is_valid():
		_build_tween.kill()
	state = State.COMPLETED
	construction_progress = construction_hits_required
	if _sprite != null:
		_sprite.speed_scale = 1.0
	_update_collision_enabled()
	apply_visual()
	construction_finished.emit(self)


## Desfaz a conclusão (a gravação do mundo falhou): a peça volta a ficar em construção na última martelada.
func reopen_construction() -> void:
	if state != State.COMPLETED:
		return
	begin_manual_construction(construction_hits_required - 1)


## Compatibilidade com a 0.7.0 (termina na hora).
func finish_construction_now() -> void:
	finish_construction()


## Estágio de montagem que combina com o progresso. Os quadros de montagem da arte são: projeto (andaime),
## ~1/3, ~2/3 e quase pronta; a peça PRONTA usa o desenho final. 0 marteladas = projeto; depois o estágio
## acompanha a fração feita (quadro = parte inteira de fração × quadros), sem nunca voltar.
func construction_stage(frames: int) -> int:
	if frames <= 1:
		return 0
	var ratio: float = get_construction_ratio()
	return clampi(int(floor(ratio * float(frames))), 0, frames - 1)


func _apply_construction_stage() -> void:
	if data.is_cell():
		_set_tile_build_frame(construction_stage(maxi(1, data.construction_frames)))
		return
	var anim: String = orientation() + "_build"
	if _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation(anim):
		var frames: int = _sprite.sprite_frames.get_frame_count(anim)
		_sprite.speed_scale = 1.0
		_sprite.play(anim)
		_sprite.stop()
		_sprite.frame = construction_stage(frames)
		return
	# sem arte de montagem: mostra a peça pronta meio transparente
	var idle: String = _idle_animation()
	if _sprite.sprite_frames != null and _sprite.sprite_frames.has_animation(idle):
		_sprite.play(idle)
		_sprite.stop()
		_sprite.frame = 0


func _on_sprite_finished() -> void:
	var anim: String = String(_sprite.animation)
	if anim.ends_with("_opening") or anim.ends_with("_closing"):
		apply_visual()


# ---------------------------------------------------------------- portas, portões e janelas

## Abre ou fecha com animação. A colisão muda junto (a janela continua bloqueando como parede).
func set_open(value: bool, animate: bool = true) -> void:
	if not data.is_openable() or state == State.UNDER_CONSTRUCTION:
		return
	is_open = value
	_update_collision_enabled()
	if animate and state == State.COMPLETED and _sprite != null:
		var anim: String = orientation() + ("_opening" if value else "_closing")
		if _sprite.sprite_frames.has_animation(anim):
			_sprite.speed_scale = 1.0
			_sprite.play(anim)
			return
	apply_visual()


# ---------------------------------------------------------------- colisão e navegação

func _local_rects() -> Array:
	return local_rects(data, edge_key().x == Grid.H)


static func local_rects(data: BuildPieceData, horizontal: bool) -> Array:
	var kind: int = data.collision_kind
	if kind == BuildPieceData.CollisionKind.NONE or not data.blocks_player:
		return []
	var fs: Vector2 = data.footprint_size
	if data.is_vertex():
		return [Rect2(-fs.x * 0.5, -fs.y * 0.5, fs.x, fs.y)]
	if data.is_cell():
		return []
	if kind == BuildPieceData.CollisionKind.JAMBS:
		if horizontal:
			return [Rect2(-16, -fs.y * 0.5, 6, fs.y), Rect2(10, -fs.y * 0.5, 6, fs.y)]
		return [Rect2(-fs.y * 0.5, -32, fs.y, 6), Rect2(-fs.y * 0.5, -6, fs.y, 6)]
	if horizontal:
		return [Rect2(-fs.x * 0.5, -fs.y * 0.5, fs.x, fs.y)]
	return [Rect2(-fs.y * 0.5, -fs.x, fs.y, fs.x)]


func _rebuild_collision() -> void:
	if _body != null:
		remove_child(_body)
		_body.queue_free()
		_body = null
	if state == State.PREVIEW:
		return
	var rects: Array = _local_rects()
	if rects.is_empty():
		return
	_body = StaticBody2D.new()
	_body.name = "Body"
	_body.collision_layer = 1
	_body.collision_mask = 0
	for r in rects:
		var rect: Rect2 = r
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = rect.size
		shape.shape = box
		shape.position = rect.get_center()
		_body.add_child(shape)
	add_child(_body)
	_update_collision_enabled()


func _update_collision_enabled() -> void:
	if _body == null:
		return
	# 0.7.1: peça em construção não bloqueia o jogador (só ocupa o lugar na grade)
	var off: bool = state == State.UNDER_CONSTRUCTION or (data.collision_kind == BuildPieceData.CollisionKind.DOOR and is_open)
	for child in _body.get_children():
		var shape := child as CollisionShape2D
		if shape != null:
			shape.set_deferred("disabled", off)


## Retângulo (mundo) que bloqueia a navegação dos inimigos agora. Rect2() = não bloqueia.
func get_blocking_rect() -> Rect2:
	if state != State.COMPLETED or not data.blocks_navigation:
		return Rect2()
	if data.collision_kind == BuildPieceData.CollisionKind.DOOR and is_open:
		return Rect2()
	var rects: Array = _local_rects()
	if rects.is_empty():
		return Rect2()
	var r: Rect2 = rects[0]
	for i in range(1, rects.size()):
		r = r.merge(rects[i])
	return Rect2(global_position + r.position, r.size)


## Base física em coordenadas do mundo (para conferir sobreposição com jogador, slimes e outros objetos).
func get_footprint_rect() -> Rect2:
	var rects: Array = _local_rects()
	if rects.is_empty():
		return Rect2()
	var r: Rect2 = rects[0]
	for i in range(1, rects.size()):
		r = r.merge(rects[i])
	return Rect2(global_position + r.position, r.size)


## Área de toque (o desenho visível da peça).
func get_touch_rect() -> Rect2:
	if data.is_cell():
		var ts: Vector2i = data.tile_size
		return Rect2(global_position + data.tile_draw_offset, Vector2(ts.x, mini(ts.y, 32)))
	var h: float = float(data.wall_height) + 8.0
	match orientation():
		"h":
			return Rect2(global_position + Vector2(-16, -h - 4), Vector2(32, h + 8))
		"v":
			return Rect2(global_position + Vector2(-6, -32 - h), Vector2(12, 40 + 4))
	return Rect2(global_position + Vector2(-9, -h - 8), Vector2(18, h + 12))


func contains_point(world_pos: Vector2) -> bool:
	return get_touch_rect().grow(1.0).has_point(world_pos)


# ---------------------------------------------------------------- persistência

## Registro salvo no arquivo do mundo (seção "structures"): só textos e números.
func to_record() -> Dictionary:
	var rec: Dictionary = {
		"type": "building_piece",
		"structure_id": structure_id,
		"piece_id": data.piece_id,
		"material_type": data.material_type,
		"x": int(round(position.x)),
		"y": int(round(position.y)),
		"cell_x": cell.x,
		"cell_y": cell.y,
		"rotation": rotation_step,
		"mirror": mirrored,
		"variant": 0,
		"placed_at": placed_at,
		"construction_state": STATE_NAMES[clampi(state, 0, 3)],
		"construction_progress": construction_progress if state == State.UNDER_CONSTRUCTION else construction_hits_required,
		"construction_hits_required": construction_hits_required,
	}
	if data.is_openable():
		var key: String = "window_state" if data.interaction_type == BuildPieceData.Interaction.WINDOW else "door_state"
		rec[key] = "open" if is_open else "closed"
	return rec
