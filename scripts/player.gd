extends CharacterBody2D
## Guerreiro jogável: movimentação em 4 direções, animações e ataque por seleção de alvo.
## 0.5.2: visual do protagonista Player 01 (96 × 128 com margem, escala 0,5) e animação attack_<direção>.

signal health_changed(current: int, maximum: int)
signal target_changed(target: Node)
signal died
signal respawned
## 0.7.1: martelada de construção. build_impact = quadro de impacto da animação build_ (o martelo bate);
## build_ended = a animação terminou ou foi interrompida (morte, outra animação).
signal build_impact
signal build_ended
## 0.10.1: o estado da natação mudou (SwimState). Um estado de cada vez; emitido só na troca.
signal swim_state_changed(state: int)

const FloatingText = preload("res://scripts/floating_text.gd")
const FxOneShot = preload("res://scripts/fx_oneshot.gd")
const ItemData = preload("res://scripts/data/item_data.gd")

## false = andar só nas 4 direções (norte, sul, leste, oeste). true = também em diagonal.
const ALLOW_DIAGONAL := false
const DEADZONE := 0.25
const SPRITE_REST_POSITION := Vector2(0, -14)

## 0.10.1: natação na água funda (profundidade 2). Integrada a este controlador (não existe outro):
## NORMAL (terra/água rasa) -> ENTERING_WATER (o corpo desce e a água sobe das pernas ao peito) -> SWIMMING
## -> EXITING_WATER (o corpo sobe) -> NORMAL. A troca olha só o tile do ponto de apoio (os pés = global_position),
## e só quando esse tile muda. Sem oxigênio, afogamento, energia ou dano: só movimento e visual.
enum SwimState { NORMAL, ENTERING_WATER, SWIMMING, EXITING_WATER }
const SWIM_STATE_NAMES := ["NORMAL", "ENTERING_WATER", "SWIMMING", "EXITING_WATER"]
const SWIM_TILE := 32.0
const SWIM_NO_TILE := Vector2i(1 << 30, 1 << 30)
## Duração da entrada e da saída (segundos).
const SWIM_ENTER_SECONDS := 0.4
const SWIM_EXIT_SECONDS := 0.4
## Natação própria (animações da Oficina de personagens; desde a 0.10.3 desenhadas pelos atlas de
## assets/characters/player01/atlas/, folhas originais fora do runtime: ver docs/0103_ATLAS_MANIFEST.md):
## SWIMMING andando = swim_<direção> (crawl); SWIMMING parado = swim_idle_<direção> (pernada de sustentação);
## ENTERING_WATER e EXITING_WATER = swim_wade_<direção> (andando com a água subindo/descendo até o peito).
## Os estados, a profundidade pelos pés e as velocidades são os mesmos da 0.10.1; muda só o que é desenhado.
const SWIM_ANIM_STROKE := "swim_"
const SWIM_ANIM_FLOAT := "swim_idle_"
const SWIM_ANIM_WADE := "swim_wade_"
## Linha da água em pixels LOCAIS da folha (já com o corpo afundado). Só na entrada e na saída: começa abaixo dos pés
## (nada coberto) e termina no ponto de apoio (32 = altura dos pés em terra), com o peito na linha. Nadando e boiando a
## linha fica desligada: o que está embaixo d'água vem da marca da oficina no alfa da folha (shader).
const SWIM_LINE_DRY := 60.0
const SWIM_LINE_FULL := 32.0
const SWIM_LINE_OFF := 1000.0
## Quanto cada folha desce (pixels LOCAIS; 2 = 1 pixel do mundo) para o plano da água da oficina cair no ponto de
## apoio. Valores de "afundar_local" no manifesto swim_metadata.json (os testes conferem). Na braçada e no boiar o corpo
## foi desenhado 12 px mais alto no quadro (as pernas embaixo d'água cabem sem corte), por isso afundam 12 a mais.
const SWIM_SINK_STROKE := 40.0
const SWIM_SINK_FLOAT := 54.0
const SWIM_SINK_WADE := 58.0

@export var move_speed: float = 88.0
## 0.10.1: velocidade nadando = move_speed × este fator (0,70 a 0,80). A velocidade em terra não muda.
@export_range(0.7, 0.8, 0.01) var swim_speed_factor: float = 0.75
## HP base (sem bônus). O HP máximo real é max_health: base + bônus de nível + equipamentos.
@export var base_max_health: int = 100
@export var damage_min: int = 6
@export var damage_max: int = 10
@export var attack_range: float = 42.0
@export var attack_cooldown: float = 0.6
@export var auto_target_radius: float = 110.0
@export var respawn_time: float = 2.5

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var slash_fx: Sprite2D = $SlashFx
@onready var camera: Camera2D = $Camera2D
## Coletor (alvo de interação e golpes de coleta). Ver scripts/harvesting/harvester.gd.
@onready var harvester: Node = $Harvester
@onready var ground_shadow: Sprite2D = $GroundShadow

var health: int = 100
var max_health: int = 100
var facing: String = "down"
var wildlife
var target: Node = null
var dead: bool = false
## true enquanto a animação de coleta (machado/picareta) toca: o personagem fica parado e não ataca.
var harvesting: bool = false
## 0.6: true enquanto uma janela que trava o jogo está aberta (bancada): sem andar, atacar ou coletar.
var input_locked: bool = false
## 0.5.2: estado VISUAL do ataque (attack_<direção>). Não interfere no dano, alcance, alvo ou cooldown:
## só impede que idle/walk substituam a animação de ataque antes de ela terminar.
var _attacking: bool = false
var _attack_anim: StringName = &""

var _harvest_anim: StringName = &""
## 0.7: animação de construção (martelo).
## 0.7.1: durante a martelada (working) o personagem fica parado, sem atacar nem coletar.
var _building: bool = false
var working: bool = false
## Quadro (0-5) da animação build_ em que o martelo bate na peça.
const BUILD_IMPACT_FRAME := 3
var _build_anim: StringName = &""
## 0.7: setas do teclado reservadas para ajustar a prévia da construção (WASD continua andando).
var arrow_keys_locked: bool = false
var _touch_vector: Vector2 = Vector2.ZERO
var _cooldown: float = 0.0
var _spawn_position: Vector2 = Vector2.ZERO
var _swing_tween: Tween
var _lunge_tween: Tween
var _flash_tween: Tween
var _mat: ShaderMaterial
var _shake_strength: int = 0
var _shake_time: float = 0.0
## 0.10.1: natação. swim_state = um SwimState; _submerge = 0 (seco) .. 1 (nadando).
var swim_state: int = SwimState.NORMAL
var _submerge: float = 0.0
var _water_probe: Object = null
var _feet_tile: Vector2i = SWIM_NO_TILE
var _feet_deep: bool = false
var _bobbing: bool = false
## Nadando parado (folha de boiar) ou com movimento (braçada): muda quanto o corpo afunda.
var _swim_floating: bool = false


func _ready() -> void:
	_recalculate_max_health()
	health = max_health if Game.current_health <= 0 else mini(Game.current_health, max_health)
	Game.report_health(health)
	Game.progression.leveled_up.connect(_on_leveled_up)
	Game.equipment.changed.connect(_on_equipment_changed)
	_spawn_position = global_position
	_mat = sprite.material as ShaderMaterial
	sprite.animation_finished.connect(_on_sprite_animation_finished)
	sprite.frame_changed.connect(_on_sprite_frame_changed)
	sprite.play("idle_down")
	_apply_submerge()


## Posiciona o jogador e define o ponto de renascimento.
## 0.10.1: o estado da natação acompanha o lugar novo na hora (sem transição): na água funda já começa nadando.
func teleport_to(world_pos: Vector2) -> void:
	global_position = world_pos
	_spawn_position = world_pos
	_reset_swim()


# ---------------------------------------------------------------- natação (0.10.1)

## O mundo (water_depth_at / water_tint_at). Chamado uma vez pelo world.gd.
func set_water_probe(probe: Object) -> void:
	_water_probe = probe
	_reset_swim()


## true fora do estado NORMAL (entrando, nadando ou saindo): sem atacar, coletar ou construir.
func is_in_water() -> bool:
	return swim_state != SwimState.NORMAL


## Nome do estado atual (para testes e depuração).
func get_swim_state_name() -> String:
	return SWIM_STATE_NAMES[swim_state]


## 0 = seco, 1 = nadando (progresso da entrada/saída).
func get_submerge() -> float:
	return _submerge


## Velocidade usada agora: a de natação só fora do estado NORMAL.
func current_move_speed() -> float:
	return move_speed * swim_speed_factor if swim_state != SwimState.NORMAL else move_speed


## Tile do ponto de apoio (os pés).
func feet_tile() -> Vector2i:
	return Vector2i(floori(global_position.x / SWIM_TILE), floori(global_position.y / SWIM_TILE))


## Consulta a profundidade só quando o tile dos pés muda (nada de varrer o mapa a cada quadro).
func _probe_feet(force: bool) -> void:
	var t: Vector2i = feet_tile()
	if t == _feet_tile and not force:
		return
	_feet_tile = t
	var deep: bool = _water_probe != null and int(_water_probe.call("water_depth_at", t)) >= 2
	if deep and _mat != null:
		_mat.set_shader_parameter("water_tint", _water_probe.call("water_tint_at", t))   # azul ou dourada
	_feet_deep = deep


func _set_swim_state(state: int) -> void:
	if state == swim_state:
		return
	swim_state = state
	swim_state_changed.emit(state)


## Passo da máquina de estados (depois do movimento do quadro). Um estado por vez; a entrada não se repete enquanto
## os pés continuam na água funda; a saída só começa com os pés fora dela.
func _update_swim(delta: float) -> void:
	_probe_feet(false)
	var before: float = _submerge
	match swim_state:
		SwimState.NORMAL:
			if _feet_deep:
				_set_swim_state(SwimState.ENTERING_WATER)
		SwimState.ENTERING_WATER:
			if not _feet_deep:
				_set_swim_state(SwimState.EXITING_WATER)   # voltou para a margem no meio da entrada
			else:
				_submerge = minf(1.0, _submerge + delta / SWIM_ENTER_SECONDS)
				if _submerge >= 1.0:
					_set_swim_state(SwimState.SWIMMING)
		SwimState.SWIMMING:
			if not _feet_deep:
				_set_swim_state(SwimState.EXITING_WATER)
		SwimState.EXITING_WATER:
			if _feet_deep:
				_set_swim_state(SwimState.ENTERING_WATER)   # voltou para a água no meio da saída
			else:
				_submerge = maxf(0.0, _submerge - delta / SWIM_EXIT_SECONDS)
				if _submerge <= 0.0:
					_set_swim_state(SwimState.NORMAL)
	if _submerge != before or (swim_state == SwimState.SWIMMING) != _bobbing:
		_apply_submerge()


## Aplica o progresso da entrada/saída no material (afundar, linha da água, boiar) e na sombra do chão.
## Só roda quando algo muda (transições); nadando ou em terra parado não mexe em nada.
func _apply_submerge() -> void:
	var e: float = smoothstep(0.0, 1.0, _submerge)
	_bobbing = swim_state == SwimState.SWIMMING
	if _mat != null:
		_mat.set_shader_parameter("submerge", e)
		_mat.set_shader_parameter("bob", 1.0 if _bobbing else 0.0)
		_apply_swim_shape()
	if ground_shadow != null:
		ground_shadow.modulate.a = 1.0 - e
		ground_shadow.visible = e < 1.0


## Afundamento e linha da água conforme o estado e a folha (braçada, boiar ou entrada/saída). Só nas trocas.
func _apply_swim_shape() -> void:
	if _mat == null:
		return
	var e: float = smoothstep(0.0, 1.0, _submerge)
	var sink: float = SWIM_SINK_WADE
	var line: float = SWIM_LINE_OFF
	if swim_state == SwimState.SWIMMING:
		sink = SWIM_SINK_FLOAT if _swim_floating else SWIM_SINK_STROKE
	elif e > 0.0:
		line = roundf(lerpf(SWIM_LINE_DRY, SWIM_LINE_FULL, e) * 0.5) * 2.0
	_mat.set_shader_parameter("sink_local", sink)
	_mat.set_shader_parameter("water_line", line)


## Ajusta o estado ao lugar atual sem transição (teleporte, viagem, renascimento, início do jogo).
func _reset_swim() -> void:
	_probe_feet(true)
	_submerge = 1.0 if _feet_deep else 0.0
	_set_swim_state(SwimState.SWIMMING if _feet_deep else SwimState.NORMAL)
	if sprite != null:
		sprite.speed_scale = 1.0
	_apply_submerge()


## 0.8.0: define só o ponto de renascimento (sem mover o jogador).
func set_spawn_point(world_pos: Vector2) -> void:
	_spawn_position = world_pos


func set_camera_limits(area: Rect2i) -> void:
	camera.limit_left = area.position.x
	camera.limit_top = area.position.y
	camera.limit_right = area.position.x + area.size.x
	camera.limit_bottom = area.position.y + area.size.y


## Chamado pelo joystick virtual (vetor de -1 a 1).
func set_touch_vector(v: Vector2) -> void:
	_touch_vector = v


func _physics_process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	if dead:
		velocity = Vector2.ZERO
		return
	var dir := _snap_direction(_read_input())
	if harvesting or working:
		dir = Vector2.ZERO   # durante o golpe de coleta ou a martelada o personagem fica parado
	if wildlife != null:
		if wildlife.mount != "":
			wildlife.drive(self, dir.normalized()*minf(1.0,_read_input().length()), delta)
			return
		var animal = wildlife.live.get(wildlife.lead)
		if animal != null:
			var next := global_position + dir*current_move_speed()*delta
			if next.distance_to(animal.global_position)>wildlife.LENGTH and next.distance_to(animal.global_position)>global_position.distance_to(animal.global_position):
				dir = Vector2.ZERO
	velocity = dir * current_move_speed()
	move_and_slide()
	_update_swim(delta)
	# segurança: se outra animação substituiu o ataque (coleta, morte...), o estado visual de ataque termina
	if _attacking and sprite.animation != _attack_anim:
		_attacking = false
	if _building and (sprite.animation != _build_anim or dir != Vector2.ZERO):
		_end_build()   # outra animação entrou: a martelada termina (o sistema confere tudo de novo)
	if not harvesting and not _attacking and not _building:
		_update_animation(dir)
	if target != null and (not is_instance_valid(target) or target.is_dead):
		clear_target()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode == KEY_SPACE and not input_locked:
		try_attack()


func _read_input() -> Vector2:
	if input_locked:
		return Vector2.ZERO
	if _touch_vector.length() > 0.0:
		return _touch_vector
	var v := Vector2.ZERO
	var arrows: bool = not arrow_keys_locked
	if Input.is_physical_key_pressed(KEY_A) or (arrows and Input.is_physical_key_pressed(KEY_LEFT)):
		v.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or (arrows and Input.is_physical_key_pressed(KEY_RIGHT)):
		v.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or (arrows and Input.is_physical_key_pressed(KEY_UP)):
		v.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or (arrows and Input.is_physical_key_pressed(KEY_DOWN)):
		v.y += 1.0
	return v


func _snap_direction(v: Vector2) -> Vector2:
	if v.length() < DEADZONE:
		return Vector2.ZERO
	if ALLOW_DIAGONAL:
		return v.limit_length(1.0)
	var horizontal: bool
	if facing == "left" or facing == "right":
		horizontal = absf(v.x) * 1.3 >= absf(v.y)
	else:
		horizontal = absf(v.x) > absf(v.y) * 1.3
	if horizontal:
		return Vector2(signf(v.x), 0.0)
	return Vector2(0.0, signf(v.y))


func _update_animation(dir: Vector2) -> void:
	if dir != Vector2.ZERO:
		_set_facing_from(dir)
	if swim_state == SwimState.NORMAL:
		_play(("walk_" if dir != Vector2.ZERO else "idle_") + facing)
	else:
		# natação própria: braçada, boiar parado ou andar com água no peito (entrada e saída), no FPS exportado
		var floating: bool = swim_state == SwimState.SWIMMING and dir == Vector2.ZERO
		var group: String = SWIM_ANIM_WADE
		if swim_state == SwimState.SWIMMING:
			group = SWIM_ANIM_FLOAT if floating else SWIM_ANIM_STROKE
		_play_swim(group)
		if floating != _swim_floating:
			_swim_floating = floating
			_apply_swim_shape()
	if sprite.speed_scale != 1.0:
		sprite.speed_scale = 1.0


## Toca <group><facing>. Trocar só a direção dentro do mesmo grupo mantém o quadro e o progresso (a braçada não
## recomeça); trocar de grupo (braçada <-> boiar <-> entrada/saída) começa do quadro 0.
func _play_swim(group: String) -> void:
	var anim_name := StringName(group + facing)
	if sprite.animation == anim_name:
		return
	var cur: String = String(sprite.animation)
	var same_group: bool = cur.substr(0, cur.rfind("_") + 1) == group
	var f: int = sprite.frame
	var progress: float = sprite.frame_progress
	sprite.play(anim_name)
	if same_group:
		sprite.set_frame_and_progress(f, progress)


func _set_facing_from(v: Vector2) -> void:
	if absf(v.x) > absf(v.y):
		facing = "right" if v.x > 0.0 else "left"
	else:
		facing = "down" if v.y > 0.0 else "up"


func _play(anim_name: String) -> void:
	if sprite.animation != StringName(anim_name):
		sprite.play(anim_name)


# ---------------------------------------------------------------- alvo e ataque

func set_target(new_target: Node) -> void:
	if new_target == target:
		return
	if target != null and is_instance_valid(target):
		target.set_selected(false)
	target = new_target
	if target != null:
		target.set_selected(true)
	target_changed.emit(target)


func clear_target() -> void:
	set_target(null)


func _find_nearest_enemy(radius: float) -> Node:
	var best: Node = null
	var best_dist := radius
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_dead:
			continue
		var enemy_pos: Vector2 = e.global_position
		var d: float = global_position.distance_to(enemy_pos)
		if d < best_dist:
			best_dist = d
			best = e
	return best


## `silent` = true quando o botão está sendo segurado (não mostra avisos repetidos).
func try_attack(silent: bool = false) -> void:
	if wildlife != null and wildlife.mount != "":
		if not silent:
			_say("Desmonte para lutar")
		return
	if dead or harvesting or working or input_locked or _cooldown > 0.0:
		return
	if is_in_water():
		if not silent:
			_say("Saia da água para atacar")   # 0.10.1: nadando não se ataca
		_cooldown = 0.25
		return
	if target == null or not is_instance_valid(target) or target.is_dead:
		var nearest := _find_nearest_enemy(auto_target_radius)
		if nearest == null:
			if not silent:
				_say("SEM ALVO")
			_cooldown = 0.25
			return
		set_target(nearest)
	var to_target: Vector2 = target.global_position - global_position
	_end_attack_visual()
	_set_facing_from(to_target)
	_play("idle_" + facing)
	var extra := 0.0
	if target.has_method("protected"):
		if target.protected() or target.row.ko > 0:
			return
		extra = target.radius
	if to_target.length() > attack_range + extra:
		if not silent:
			_say("LONGE DEMAIS!")
		_cooldown = 0.25
		return
	_cooldown = attack_cooldown * (1.5 if Game.equipment.get_equipped_id("weapon")=="stone_club" else 1.0)
	_play_attack_animation()
	_play_swing()
	var dmg: Vector2i = get_damage_range()
	target.take_damage(randi_range(dmg.x, dmg.y), self)


func _say(message: String) -> void:
	FloatingText.spawn(get_parent(), global_position + Vector2(0, -36), message, Color(1.0, 0.85, 0.5))


## Aviso curto sobre a cabeça do personagem (usado também pelo coletor).
func say(message: String) -> void:
	_say(message)


# ---------------------------------------------------------------- coleta (animação)

## Vira o personagem para um ponto do mundo (usa o eixo dominante: cima, baixo, esquerda ou direita).
func face_towards(world_pos: Vector2) -> void:
	var v: Vector2 = world_pos - (global_position + Vector2(0, -4))
	if v.length() > 0.5:
		_set_facing_from(v)


## Toca a animação de coleta da ferramenta (harvest_axe_<direção> ou harvest_pickaxe_<direção>) no corpo.
## As camadas (armadura e ferramenta) copiam a animação sozinhas; a arma fica escondida.
func play_harvest(tool_type: int) -> void:
	var prefix: String = "harvest_pickaxe_" if tool_type == ItemData.ToolType.PICKAXE else "harvest_axe_"
	var anim := StringName(prefix + facing)
	if sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(anim):
		push_warning("Player: animação de coleta ausente: " + String(anim))
		return
	if _lunge_tween != null and _lunge_tween.is_valid():
		_lunge_tween.kill()
	sprite.position = SPRITE_REST_POSITION
	_harvest_anim = anim
	_end_attack_visual()
	harvesting = true
	velocity = Vector2.ZERO
	sprite.play(anim)


## 0.7.1: martelada de construção (build_<direção>) virada para a peça. Só quem chama é o trabalhador de
## construção, depois de conferir martelo, alcance e peça. O martelo aparece pela camada de ferramenta
## (PlayerVisuals). Retorna false se não deu para começar (morto, ocupado ou animação ausente).
func play_build(world_pos: Vector2) -> bool:
	if dead or harvesting or working or input_locked or is_in_water():
		return false
	face_towards(world_pos)
	var anim := StringName("build_" + facing)
	if sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(anim):
		return false
	if _lunge_tween != null and _lunge_tween.is_valid():
		_lunge_tween.kill()
	sprite.position = SPRITE_REST_POSITION
	_end_attack_visual()
	_build_anim = anim
	_building = true
	working = true
	velocity = Vector2.ZERO
	sprite.stop()
	sprite.play(anim)
	return true


## Segurança: encerra uma martelada que não terminou sozinha (o personagem volta a andar).
func cancel_build() -> void:
	if _building or working:
		_end_build()
		if not dead:
			_play("idle_" + facing)


func _on_sprite_frame_changed() -> void:
	if _building and sprite.animation == _build_anim and sprite.frame == BUILD_IMPACT_FRAME:
		build_impact.emit()


func _end_build() -> void:
	var was: bool = _building or working
	_building = false
	working = false
	if was:
		build_ended.emit()


func _on_sprite_animation_finished() -> void:
	if _building and sprite.animation == _build_anim:
		_end_build()
		_play("idle_" + facing)
		return
	if harvesting and sprite.animation == _harvest_anim:
		harvesting = false
		_play("idle_" + facing)
	elif _attacking and sprite.animation == _attack_anim:
		_attacking = false
		_play("idle_" + facing)   # no próximo quadro de física vira walk se o jogador estiver andando


## 0.5.2: toca attack_<direção> no corpo (as camadas de armadura e espada acompanham pelo PlayerVisuals).
## Sem espada, é o golpe desarmado. Se a animação não existir, fica em idle (fallback seguro, nada trava).
func _play_attack_animation() -> void:
	var anim := StringName("attack_" + facing)
	if sprite.sprite_frames == null or not sprite.sprite_frames.has_animation(anim):
		_end_attack_visual()
		return
	_attack_anim = anim
	_attacking = true
	sprite.stop()
	sprite.play(anim)


func _end_attack_visual() -> void:
	_attacking = false
	_attack_anim = &""


func _facing_vector() -> Vector2:
	match facing:
		"right":
			return Vector2.RIGHT
		"left":
			return Vector2.LEFT
		"up":
			return Vector2.UP
	return Vector2.DOWN


func _play_swing() -> void:
	var dir := _facing_vector()
	slash_fx.rotation = dir.angle()
	slash_fx.scale = Vector2(0.8, 0.8)
	slash_fx.modulate = Color(1, 1, 1, 1)
	slash_fx.visible = true
	if _swing_tween != null and _swing_tween.is_valid():
		_swing_tween.kill()
	_swing_tween = create_tween().set_parallel(true)
	_swing_tween.tween_property(slash_fx, "scale", Vector2(1.1, 1.1), 0.16)
	_swing_tween.tween_property(slash_fx, "modulate:a", 0.0, 0.16)
	_swing_tween.chain().tween_callback(slash_fx.hide)
	if _lunge_tween != null and _lunge_tween.is_valid():
		_lunge_tween.kill()
	sprite.position = SPRITE_REST_POSITION
	_lunge_tween = create_tween()
	_lunge_tween.tween_property(sprite, "position", SPRITE_REST_POSITION + dir * 3.0, 0.06)
	_lunge_tween.tween_property(sprite, "position", SPRITE_REST_POSITION, 0.10)


# ---------------------------------------------------------------- vida

func take_damage(amount: int, _source: Node = null) -> void:
	if dead:
		return
	health = maxi(0, health - amount)
	_emit_health()
	FloatingText.spawn(get_parent(), global_position + Vector2(randi_range(-5, 5), -32), str(amount), Color(1.0, 0.4, 0.35))
	FxOneShot.spawn(get_parent(), global_position + Vector2(0, -14), "hit_player")
	_flash(Color(1.0, 0.25, 0.25), 0.85, 0.18)
	_shake(2, 0.14)
	if health == 0:
		_die()


func _emit_health() -> void:
	health_changed.emit(health, max_health)
	Game.report_health(health)


func _recalculate_max_health() -> void:
	max_health = Game.total_max_health(base_max_health)


## Dano atual (mínimo e máximo), já com Força e equipamentos. É o mesmo cálculo usado no ataque.
func get_damage_range() -> Vector2i:
	return Game.total_damage_range(damage_min, damage_max)


## Level up: HP máximo sobe (cálculo em Game.total_max_health) e o jogador recupera vida.
func _on_leveled_up(new_level: int, levels_gained: int) -> void:
	_recalculate_max_health()
	if not dead:
		health = mini(max_health, health + levels_gained * Game.config.heal_per_level)
	_emit_health()
	FloatingText.spawn(get_parent(), global_position + Vector2(0, -46), "NÍVEL %d!" % new_level, Color(1.0, 0.88, 0.35))
	var strength_gain: int = levels_gained * Game.config.strength_per_level
	if strength_gain > 0:
		get_tree().create_timer(0.25).timeout.connect(_show_strength_gain.bind(strength_gain))
	FxOneShot.spawn(get_parent(), global_position + Vector2(0, -14), "levelup")
	_flash(Color(1.0, 0.95, 0.55), 0.6, 0.3)


## Segundo texto do level up (um instante depois do "NÍVEL N!", para não sobrepor).
func _show_strength_gain(gain: int) -> void:
	FloatingText.spawn(get_parent(), global_position + Vector2(0, -36), "FORÇA +%d" % gain, Color(1.0, 0.62, 0.35))


## Equipou ou desequipou: o HP máximo muda e o HP atual nunca passa do novo limite.
func _on_equipment_changed(_slot_name: String) -> void:
	_recalculate_max_health()
	health = mini(health, max_health)
	_emit_health()


## Hit flash: o shader pinta o sprite de uma cor e volta ao normal.
func _flash(color: Color, strength: float, duration: float) -> void:
	if _mat == null:
		return
	_mat.set_shader_parameter("flash_color", color)
	_mat.set_shader_parameter("flash", strength)
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_method(_set_flash, strength, 0.0, duration)


func _set_flash(value: float) -> void:
	if _mat != null:
		_mat.set_shader_parameter("flash", value)


## Tremor curto e discreto da câmera (em pixels inteiros, para não borrar a pixel art).
func _shake(strength: int, duration: float) -> void:
	_shake_strength = strength
	_shake_time = duration


func _process(delta: float) -> void:
	if _shake_time <= 0.0:
		return
	_shake_time -= delta
	if _shake_time > 0.0:
		camera.offset = Vector2(randi_range(-_shake_strength, _shake_strength), randi_range(-_shake_strength, _shake_strength))
	else:
		camera.offset = Vector2.ZERO


func _die() -> void:
	dead = true
	harvesting = false
	_end_build()
	_end_attack_visual()
	clear_target()
	velocity = Vector2.ZERO
	_play("idle_" + facing)
	sprite.modulate = Color(0.55, 0.55, 0.65)
	_say("DERROTADO!")
	died.emit()
	await get_tree().create_timer(respawn_time).timeout
	health = max_health
	global_position = _spawn_position
	_reset_swim()   # 0.10.1: renasce em terra, sem transição de saída da água
	sprite.modulate = Color.WHITE
	dead = false
	_emit_health()
	respawned.emit()
