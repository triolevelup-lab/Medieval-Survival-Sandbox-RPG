extends StaticBody2D
## Recurso coletável do mapa (árvore, depósito de pedra...). É uma cena independente, com comportamento
## e estado próprios: NÃO é uma imagem decorativa do mapa de tiles.
##
## Tudo que muda de um tipo para outro vem do arquivo de dados (resource_node_data.gd), então um recurso
## novo (minério, arbusto...) é só um novo .tres + uma cena igual a esta.
##
## Cada recurso tem um ID estável (node_id) escolhido no mapa. O estado (vida, esgotado, hora do esgotamento)
## é gravado pelo WorldState, num arquivo separado do save do personagem.

signal hp_changed(current: int, maximum: int)
signal became_exhausted(node: Node)
signal restored(node: Node)
## 0.9.0: a área no chão mudou sem esgotar (rocha que encolheu de estágio). O mapa de caminhos se refaz.
signal footprint_changed(node: Node)
## Qualquer mudança que precise ser gravada (vida, aparência, esgotado, renascido).
signal state_changed

const ResourceNodeData = preload("res://scripts/data/resource_node_data.gd")
const ChipBurst = preload("res://scripts/harvesting/chip_burst.gd")
const FxOneShot = preload("res://scripts/fx_oneshot.gd")
const HIT_SHADER: Shader = preload("res://assets/shaders/hit_flash.gdshader")

const COLOR_BRACKET := Color(1.0, 0.86, 0.45, 1.0)
const COLOR_BAR_BACK := Color(0.13, 0.1, 0.17, 1.0)
const COLOR_BAR_EMPTY := Color(0.36, 0.26, 0.22, 1.0)
const COLOR_BAR_FILL := Color(0.96, 0.72, 0.25, 1.0)
const FALL_ANGLE := 1.45
const FALL_SECONDS := 0.5

@export var data: Resource
## ID estável deste recurso no mundo (por exemplo "oak_01"). Não pode se repetir nem mudar entre versões.
@export var node_id: String = ""
## Alcance extra (pixels) somado ao alcance de coleta, SÓ para recursos encostados nas paredes invisíveis do
## limite do mundo (as árvores da fileira inferior da floresta). 0 = comportamento normal, igual ao 0.5.
@export var reach_bonus: float = 0.0
## Desenha o marcador de seleção e a barra de resistência por cima das árvores vizinhas. Ligado nas árvores
## que vieram do mapa (0.5.1): elas ficam encostadas umas nas outras e a copa da vizinha esconderia a barra.
@export var marker_on_top: bool = false
## Distância (pixels) da barra de resistência abaixo da base do recurso. A fileira inferior da floresta usa um
## valor negativo, porque abaixo da base dela já é fora do mapa (a câmera não mostra) e a barra sumiria.
@export var bar_dy: float = 9.0

## Ligado pelo WorldState quando o ID é válido e único. Sem isso o recurso funciona, mas não é salvo.
var persistence_enabled: bool = false
var hp: int = 0
var state: String = ResourceNodeData.STATE_HEALTHY
## Hora (segundos desde 1970) em que foi esgotado; 0 = não esgotado.
var exhausted_at: int = 0

var _selected: bool = false
var _pulse: float = 0.0
var _visual: Sprite2D
var _marker: Node2D
var _body_shape: CollisionShape2D
var _select_shape: CollisionShape2D
var _mat: ShaderMaterial
var _flash_tween: Tween
var _shake_tween: Tween
var _fall_tween: Tween
var _respawn_timer: Timer


func _ready() -> void:
	add_to_group("resource_nodes")
	collision_layer = 1
	collision_mask = 0
	_visual = $Visual
	_body_shape = $TrunkShape
	# 0.8.0: a área de seleção é opcional (os recursos gerados pelo mundo não têm: o toque usa select_rect dos dados).
	_select_shape = get_node_or_null("SelectArea/SelectShape") as CollisionShape2D
	var area: Area2D = get_node_or_null("SelectArea") as Area2D
	if area != null:
		area.collision_layer = 0
		area.collision_mask = 0
		area.monitoring = false
		area.monitorable = false
	var d := _def()
	if d == null:
		push_error("ResourceNode '%s': falta o arquivo de dados (data)." % name)
		return
	hp = d.max_hp
	# Formas de colisão e de seleção são cópias próprias (a cena pode ser instanciada várias vezes).
	var body_shape := RectangleShape2D.new()
	body_shape.size = d.footprint_rect.size
	_body_shape.shape = body_shape
	if _select_shape != null:
		var select_shape := RectangleShape2D.new()
		select_shape.size = d.select_rect.size
		_select_shape.shape = select_shape
		_select_shape.position = d.select_rect.get_center()
	# O material do hit flash é criado só no primeiro golpe (_ensure_material): dezenas de árvores paradas
	# sem material próprio são desenhadas em lote, o que poupa a GPU do celular.
	_visual.centered = false
	_visual.offset = d.sprite_offset
	# Marcador de seleção e barra de resistência: desenhados por cima da imagem.
	_marker = Node2D.new()
	_marker.name = "Marker"
	if marker_on_top:
		_marker.z_index = 1
	add_child(_marker)
	_marker.draw.connect(_on_marker_draw)
	_refresh_visual()
	_apply_collision()
	set_process(false)


func _def() -> ResourceNodeData:
	return data as ResourceNodeData


## 0.9.0: área no chão AGORA (com estágios de dano a rocha encolhe; esgotado = a base onde nasceu).
func _footprint(d: ResourceNodeData) -> Rect2:
	return d.footprint_for(hp, is_exhausted())


## 0.9.0: área de toque AGORA.
func _select_rect(d: ResourceNodeData) -> Rect2:
	return d.select_rect_for(hp)


# ---------------------------------------------------------------- informações (para a interface)

func get_display_name() -> String:
	var d := _def()
	return d.display_name if d != null else name


func get_max_hp() -> int:
	var d := _def()
	return d.max_hp if d != null else 0


func get_required_tool() -> int:
	var d := _def()
	return d.required_tool if d != null else 0


func get_min_tool_power() -> int:
	var d := _def()
	return d.min_tool_power if d != null else 0


func get_reward_table() -> Resource:
	var d := _def()
	return d.reward_table if d != null else null


func get_resource_id() -> String:
	var d := _def()
	return d.resource_id if d != null else ""


func is_exhausted() -> bool:
	return state == ResourceNodeData.STATE_EXHAUSTED


func is_pristine() -> bool:
	var d := _def()
	return d == null or (state == ResourceNodeData.STATE_HEALTHY and hp >= d.max_hp)


func is_selected() -> bool:
	return _selected


# ---------------------------------------------------------------- toque e distância

func _global_rect(local_rect: Rect2) -> Rect2:
	return Rect2(global_position + local_rect.position, local_rect.size)


## true se o ponto (posição de mundo) está sobre a área de seleção. Recurso esgotado não pode ser tocado.
func contains_point(world_pos: Vector2) -> bool:
	var d := _def()
	if d == null or is_exhausted():
		return false
	return _global_rect(_select_rect(d)).grow(2.0).has_point(world_pos)


## Ponto do recurso mais próximo de `from` (na área ocupada no chão).
func get_interaction_point(from: Vector2) -> Vector2:
	var d := _def()
	if d == null:
		return global_position
	var r := _global_rect(_footprint(d))
	return Vector2(clampf(from.x, r.position.x, r.end.x), clampf(from.y, r.position.y, r.end.y))


## Distância (em pixels) de `from` até a área ocupada no chão (menos o alcance extra, se o recurso tiver um).
func get_interaction_distance(from: Vector2) -> float:
	return maxf(0.0, from.distance_to(get_interaction_point(from)) - reach_bonus)


## Retângulo (coordenadas globais) que ainda bloqueia o caminho. Tamanho zero = não bloqueia.
## Área do tronco/base no chão, mesmo com o recurso esgotado (0.6: impede colocar uma estrutura em cima
## de um toco que vai voltar a crescer).
func get_footprint_rect() -> Rect2:
	var d := _def()
	if d == null:
		return Rect2()
	if is_exhausted() and d.has_stages() and not d.respawn_enabled and d.stage_footprints.size() == d.stage_textures.size():
		# 0.9.0: rocha quebrada que não volta: sobra só o montinho; reserva o menor estágio, não a rocha inteira
		return _global_rect(d.stage_footprints[d.stage_footprints.size() - 1])
	return _global_rect(_footprint(d))


func get_blocking_rect() -> Rect2:
	var d := _def()
	if d == null:
		return Rect2()
	if not is_exhausted():
		return _global_rect(_footprint(d))
	if d.exhausted_collision_size == Vector2.ZERO:
		return Rect2()
	return _global_rect(_exhausted_rect(d))


func _exhausted_rect(d: ResourceNodeData) -> Rect2:
	var size: Vector2 = d.exhausted_collision_size
	var center_x: float = d.footprint_rect.get_center().x
	return Rect2(center_x - size.x * 0.5, d.footprint_rect.end.y - size.y, size.x, size.y)


# ---------------------------------------------------------------- seleção

func set_selected(value: bool) -> void:
	if _selected == value:
		return
	_selected = value
	set_process(_selected and not is_exhausted())
	_pulse = 0.0
	if _marker != null:
		_marker.modulate.a = 1.0
		_marker.queue_redraw()


## 0.8.0: transparência da copa (o jogador passou por trás). 1 = normal.
func set_canopy_alpha(alpha: float) -> void:
	if _visual != null and not is_equal_approx(_visual.modulate.a, alpha):
		_visual.modulate.a = alpha


func uses_canopy_fade() -> bool:
	var d := _def()
	return d != null and d.canopy_fade and not is_exhausted()


## 0.8.0: área da imagem (coordenadas globais), usada pela transparência das copas.
func get_visual_rect() -> Rect2:
	var d := _def()
	if d == null:
		return Rect2()
	return _global_rect(_select_rect(d))


func _process(delta: float) -> void:
	_pulse += delta
	if _marker != null:
		_marker.modulate.a = 0.78 + 0.22 * sin(_pulse * 7.0)


# ---------------------------------------------------------------- dano (um golpe por chamada)

## Aplica UM golpe. `from_pos` = posição de quem bateu (os fragmentos e a queda vão para o lado oposto).
## Retorna true se ESTE golpe esgotou o recurso (a recompensa é entregue por quem chamou, uma única vez).
func take_hit(power: int, from_pos: Vector2) -> bool:
	var d := _def()
	if d == null or is_exhausted() or power <= 0:
		return false
	var old_stage: int = d.stage_index(hp)
	hp = maxi(0, hp - power)
	var away: Vector2 = global_position - from_pos
	_play_hit_feedback(d, away)
	hp_changed.emit(hp, d.max_hp)
	if hp <= 0:
		_exhaust(d, away)
		return true
	var new_state: String = d.state_for_hp(hp)
	if new_state != state or d.stage_index(hp) != old_stage:
		state = new_state
		_refresh_visual()
		_apply_collision()   # 0.9.0: o estágio novo pode ter outra área no chão (a rocha encolhe)
		if d.footprint_for(hp, false) != d.footprint_for(hp + power, false):
			footprint_changed.emit(self)
	_marker.queue_redraw()
	state_changed.emit()
	return false


func _exhaust(d: ResourceNodeData, away: Vector2) -> void:
	hp = 0
	state = ResourceNodeData.STATE_EXHAUSTED
	exhausted_at = int(Time.get_unix_time_from_system())
	_selected = false
	set_process(false)
	_marker.modulate.a = 1.0
	_marker.queue_redraw()
	_apply_collision()
	match d.exhaust_effect:
		ResourceNodeData.EXHAUST_FALL:
			_play_fall(d, away)
		ResourceNodeData.EXHAUST_CRUMBLE:
			_play_crumble(d, away)
		_:
			_refresh_visual()
	if d.respawn_enabled:
		_schedule_respawn(d.respawn_seconds)
	became_exhausted.emit(self)
	state_changed.emit()


# ---------------------------------------------------------------- efeitos (discretos)

func _play_hit_feedback(d: ResourceNodeData, away: Vector2) -> void:
	_flash(0.9, 0.14)
	_shake(1 if away.x >= 0.0 else -1)
	var fp: Rect2 = _footprint(d)
	var local_impact := Vector2(fp.get_center().x, fp.position.y - 6.0)
	var toward_player: Vector2 = -away.normalized() * 6.0 if away.length() > 0.01 else Vector2.ZERO
	var impact: Vector2 = global_position + local_impact + toward_player
	if d.hit_fx != "":
		FxOneShot.spawn(get_parent(), impact, d.hit_fx)
	_spawn_chips(d, impact, away, 5, 1.0)


func _spawn_chips(d: ResourceNodeData, world_pos: Vector2, away: Vector2, count: int, strength: float) -> void:
	if d.chip_colors.is_empty():
		return
	var burst := ChipBurst.new()
	burst.setup(d.chip_colors, count, away, strength)
	get_parent().add_child(burst)
	burst.global_position = world_pos.round()


## Cria (uma vez) o material próprio do hit flash, para que um recurso não pisque junto com o outro.
func _ensure_material() -> void:
	if _mat != null or _visual == null:
		return
	_mat = ShaderMaterial.new()
	_mat.shader = HIT_SHADER
	_mat.set_shader_parameter("flash", 0.0)
	_mat.set_shader_parameter("flash_color", Color(1, 1, 1, 1))
	_visual.material = _mat


func _flash(strength: float, duration: float) -> void:
	_ensure_material()
	if _mat == null:
		return
	_mat.set_shader_parameter("flash", strength)
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_method(_set_flash, strength, 0.0, duration)


func _set_flash(value: float) -> void:
	if _mat != null:
		_mat.set_shader_parameter("flash", value)


## Tremor curto da imagem (1 px para cada lado, sempre em pixels inteiros).
func _shake(dir: int) -> void:
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()
	_visual.position = Vector2.ZERO
	_shake_tween = create_tween()
	_shake_tween.tween_property(_visual, "position:x", float(dir), 0.04)
	_shake_tween.tween_property(_visual, "position:x", float(-dir), 0.05)
	_shake_tween.tween_property(_visual, "position:x", 0.0, 0.05)


## Árvore: a imagem inteira tomba para longe do jogador e some; o toco já aparece no lugar.
## 0.9.0: com falling_texture (a árvore deitada desenhada na folha), a árvore pende um pouco e é trocada pela
## deitada, que fica no chão um instante e some. As imagens da folha tombam sempre para a direita: tombando para
## a esquerda, a imagem é espelhada.
func _play_fall(d: ResourceNodeData, away: Vector2) -> void:
	if d.falling_texture != null:
		_play_fall_drawn(d, away)
		return
	var falling := Sprite2D.new()
	falling.name = "FallingTree"
	falling.centered = false
	falling.offset = d.sprite_offset
	falling.texture = d.texture_for_state(ResourceNodeData.STATE_DAMAGED)
	_ensure_material()
	falling.material = _mat
	add_child(falling)
	_refresh_visual()
	var dir: float = 1.0 if away.x >= 0.0 else -1.0
	if _fall_tween != null and _fall_tween.is_valid():
		_fall_tween.kill()
	_fall_tween = create_tween()
	_fall_tween.tween_property(falling, "rotation", dir * FALL_ANGLE, FALL_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_fall_tween.tween_callback(_on_tree_landed.bind(d, dir))
	_fall_tween.tween_property(falling, "modulate:a", 0.0, 0.3)
	_fall_tween.tween_callback(falling.queue_free)


func _play_fall_drawn(d: ResourceNodeData, away: Vector2) -> void:
	if d.fall_blend_seconds > 0.0:
		_play_fall_blend(d, away)
		return
	var dir: float = 1.0 if away.x >= 0.0 else -1.0
	var tilting := Sprite2D.new()
	tilting.name = "FallingTree"
	tilting.centered = false
	tilting.offset = d.sprite_offset
	tilting.texture = d.stage_textures[d.stage_textures.size() - 1] if d.has_stages() else d.texture_for_state(ResourceNodeData.STATE_DAMAGED)
	_ensure_material()
	tilting.material = _mat
	add_child(tilting)
	var lying := Sprite2D.new()
	lying.name = "FallenTree"
	lying.centered = false
	lying.texture = d.falling_texture
	lying.flip_h = dir < 0.0
	# espelhada, a imagem vira em torno da origem: o deslocamento X também
	lying.offset = d.sprite_offset if dir > 0.0 else Vector2(-d.sprite_offset.x - float(d.falling_texture.get_width()), d.sprite_offset.y)
	lying.modulate.a = 0.0
	add_child(lying)
	_refresh_visual()
	if _fall_tween != null and _fall_tween.is_valid():
		_fall_tween.kill()
	_fall_tween = create_tween()
	_fall_tween.tween_property(tilting, "rotation", dir * 0.35, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_fall_tween.tween_callback(func() -> void:
		tilting.queue_free()
		lying.modulate.a = 1.0)
	_fall_tween.tween_callback(_on_tree_landed.bind(d, dir))
	_fall_tween.tween_interval(0.7)
	_fall_tween.tween_property(lying, "modulate:a", 0.0, 0.4)
	_fall_tween.tween_callback(lying.queue_free)


## 0.10.1 (espécies com fall_blend_seconds > 0, ex.: Árvore Rosa Frondosa): o último estágio se dissolve no desenho
## da árvore caída enviado na folha (sem girar a imagem e sem troca seca); o caído fica no chão um instante e se
## dissolve no toco. O toco usa self_modulate, que a transparência das copas (modulate) não mexe.
func _play_fall_blend(d: ResourceNodeData, away: Vector2) -> void:
	var dir: float = 1.0 if away.x >= 0.0 else -1.0
	var standing := Sprite2D.new()
	standing.name = "FallingTree"
	standing.centered = false
	standing.offset = d.sprite_offset
	standing.texture = d.stage_textures[d.stage_textures.size() - 1] if d.has_stages() else d.texture_for_state(ResourceNodeData.STATE_DAMAGED)
	_ensure_material()
	standing.material = _mat
	add_child(standing)
	var lying := Sprite2D.new()
	lying.name = "FallenTree"
	lying.centered = false
	lying.texture = d.falling_texture
	lying.flip_h = dir < 0.0
	lying.offset = d.sprite_offset if dir > 0.0 else Vector2(-d.sprite_offset.x - float(d.falling_texture.get_width()), d.sprite_offset.y)
	lying.modulate.a = 0.0
	add_child(lying)
	_refresh_visual()
	_visual.self_modulate.a = 0.0
	if _fall_tween != null and _fall_tween.is_valid():
		_fall_tween.kill()
	_fall_tween = create_tween()
	_fall_tween.tween_property(standing, "modulate:a", 0.0, d.fall_blend_seconds)
	_fall_tween.parallel().tween_property(lying, "modulate:a", 1.0, d.fall_blend_seconds)
	_fall_tween.tween_callback(standing.queue_free)
	_fall_tween.tween_callback(_on_tree_landed.bind(d, dir))
	_fall_tween.tween_interval(0.7)
	_fall_tween.tween_property(lying, "modulate:a", 0.0, 0.4)
	_fall_tween.parallel().tween_property(_visual, "self_modulate:a", 1.0, 0.4)
	_fall_tween.tween_callback(lying.queue_free)


func _on_tree_landed(d: ResourceNodeData, dir: float) -> void:
	var landing: Vector2 = global_position + Vector2(dir * 30.0, -2.0)
	_spawn_chips(d, landing, Vector2(dir, 0.0), 8, 0.9)


## Pedra: a imagem vira os restos, com uma rajada um pouco maior de fragmentos.
func _play_crumble(d: ResourceNodeData, away: Vector2) -> void:
	_refresh_visual()
	var fp: Rect2 = d.footprint_rect
	if d.has_stages() and d.stage_footprints.size() == d.stage_textures.size():
		fp = d.stage_footprints[d.stage_footprints.size() - 1]   # 0.9.0: quebra onde a rocha está agora (o último estágio)
	var local_center := Vector2(fp.get_center().x, fp.position.y)
	_spawn_chips(d, global_position + local_center, away, 10, 1.2)


# ---------------------------------------------------------------- aparência e colisão

func _refresh_visual() -> void:
	var d := _def()
	if d == null or _visual == null:
		return
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()
	_visual.position = Vector2.ZERO
	_visual.rotation = 0.0
	_visual.modulate.a = 1.0
	_visual.self_modulate.a = 1.0
	_visual.texture = d.texture_for(state, hp)
	if _marker != null:
		_marker.queue_redraw()


func _apply_collision() -> void:
	var d := _def()
	if d == null or _body_shape == null:
		return
	var rect_shape := _body_shape.shape as RectangleShape2D
	if is_exhausted():
		if d.exhausted_collision_size == Vector2.ZERO:
			_body_shape.set_deferred("disabled", true)
			return
		var er := _exhausted_rect(d)
		rect_shape.size = er.size
		_body_shape.position = er.get_center()
		_body_shape.set_deferred("disabled", false)
	else:
		var fp: Rect2 = _footprint(d)
		rect_shape.size = fp.size
		_body_shape.position = fp.get_center()
		_body_shape.set_deferred("disabled", false)


func _on_marker_draw() -> void:
	var d := _def()
	if d == null or is_exhausted():
		return
	if _selected:
		_draw_brackets(d)
	if _selected or hp < d.max_hp:
		_draw_hp_bar(d)


## Quatro cantos ao redor da área ocupada no chão (marca o recurso selecionado).
func _draw_brackets(d: ResourceNodeData) -> void:
	var r: Rect2 = _footprint(d).grow(5.0)
	var x0: int = int(roundf(r.position.x))
	var y0: int = int(roundf(r.position.y))
	var x1: int = int(roundf(r.end.x))
	var y1: int = int(roundf(r.end.y))
	var n: int = 4
	for corner in [[x0, y0, 1, 1], [x1, y0, -1, 1], [x0, y1, 1, -1], [x1, y1, -1, -1]]:
		var cx: int = corner[0]
		var cy: int = corner[1]
		var sx: int = corner[2]
		var sy: int = corner[3]
		var hx: int = cx if sx > 0 else cx - n
		var vx: int = cx if sx > 0 else cx - 1
		var hy: int = cy if sy > 0 else cy - 1
		var vy: int = cy if sy > 0 else cy - n
		_marker.draw_rect(Rect2(hx, hy, n, 1), COLOR_BRACKET)
		_marker.draw_rect(Rect2(vx, vy, 1, n), COLOR_BRACKET)


## Barrinha de resistência pequena, logo abaixo do recurso (só aparece selecionado ou já danificado).
func _draw_hp_bar(d: ResourceNodeData) -> void:
	var fp: Rect2 = _footprint(d)
	var width: int = int(clampf(fp.size.x + 8.0, 22.0, 44.0))
	width -= width % 2
	var x: int = int(roundf(fp.get_center().x - width * 0.5))
	var y: int = int(roundf(fp.end.y + bar_dy))
	_marker.draw_rect(Rect2(x - 1, y - 1, width + 2, 5), COLOR_BAR_BACK)
	_marker.draw_rect(Rect2(x, y, width, 3), COLOR_BAR_EMPTY)
	if hp > 0:
		var fill: int = maxi(1, int(roundf(float(width) * float(hp) / float(d.max_hp))))
		_marker.draw_rect(Rect2(x, y, fill, 3), COLOR_BAR_FILL)


# ---------------------------------------------------------------- estado do mundo (save)

## Registro deste recurso para o arquivo do mundo.
func to_record() -> Dictionary:
	return {
		"resource_id": get_resource_id(),
		"hp": hp,
		"exhausted": is_exhausted(),
		"visual": state,
		"exhausted_at": exhausted_at,
	}


## Aplica um registro salvo (sem emitir sinais de mudança e sem entregar recompensa nenhuma).
## A aparência é recalculada a partir da vida restante.
func apply_saved_state(rec: Dictionary) -> void:
	var d := _def()
	if d == null:
		return
	var saved_hp: int = clampi(_as_int(rec.get("hp", d.max_hp), d.max_hp), 0, d.max_hp)
	var saved_exhausted: bool = bool(rec.get("exhausted", false)) or saved_hp <= 0
	if saved_exhausted:
		hp = 0
		state = ResourceNodeData.STATE_EXHAUSTED
		exhausted_at = _as_int(rec.get("exhausted_at", 0), 0)
		if d.respawn_enabled and exhausted_at > 0:
			var elapsed: float = float(int(Time.get_unix_time_from_system()) - exhausted_at)
			if elapsed >= d.respawn_seconds:
				restore_full()
				return
			_schedule_respawn(d.respawn_seconds - elapsed)
	else:
		hp = maxi(1, saved_hp)
		state = d.state_for_hp(hp)
		exhausted_at = 0
	_refresh_visual()
	_apply_collision()
	hp_changed.emit(hp, d.max_hp)


## Volta ao estado original (usado pelo renascimento, quando ligado nos dados).
func restore_full() -> void:
	var d := _def()
	if d == null:
		return
	if _respawn_timer != null:
		_respawn_timer.stop()
	if _fall_tween != null and _fall_tween.is_valid():
		_fall_tween.kill()
	hp = d.max_hp
	state = ResourceNodeData.STATE_HEALTHY
	exhausted_at = 0
	_refresh_visual()
	_apply_collision()
	hp_changed.emit(hp, d.max_hp)
	restored.emit(self)
	state_changed.emit()


func _schedule_respawn(seconds: float) -> void:
	if _respawn_timer == null:
		_respawn_timer = Timer.new()
		_respawn_timer.one_shot = true
		add_child(_respawn_timer)
		_respawn_timer.timeout.connect(restore_full)
	_respawn_timer.start(maxf(0.1, seconds))


func _as_int(value: Variant, fallback: int) -> int:
	if typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT:
		return int(value)
	return fallback
