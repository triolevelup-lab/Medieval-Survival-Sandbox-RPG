extends CharacterBody2D
## Slime (Protótipo 0.2): inimigo com máquina de estados.
## IDLE -> WANDER -> CHASE -> TELEGRAPH (aviso) -> ATTACK (golpe) -> RECOVERY -> CHASE/RETURN, com HURT e DEATH.
## Detecta o jogador com uma Area2D (aggro) + linha de visão, persegue com movimento físico
## (e pathfinding em grade quando há obstáculos) e só persegue até o limite de leash.

signal health_changed(current: int, maximum: int)
signal died(enemy: Node)
signal state_changed(new_state: int)

enum State { IDLE, WANDER, CHASE, TELEGRAPH, ATTACK, RECOVERY, RETURN, HURT, DEATH }

const FloatingText = preload("res://scripts/floating_text.gd")
const FxOneShot = preload("res://scripts/fx_oneshot.gd")

const SPRITE_REST_POSITION := Vector2(0, -14)
const BODY_CENTER := Vector2(0, -7)
const PLAYER_CENTER := Vector2(0, -4)
## 0.10.1: raios de visão batem no mundo (camada 1) e na água funda (camada 8), como antes da natação.
const WORLD_MASK := 9
## 0.10.1: o slime colide com o mundo, o jogador, outros slimes e a água funda (não nada).
const BODY_MASK := 15
const BAR_WIDTH := 24.0
const ENGAGE_FRACTION := 0.9       # começa o aviso a 90% do alcance, para sempre conseguir encostar
const SCAN_INTERVAL := 0.15
const NAV_INTERVAL := 0.3
const STUCK_CHECK_TIME := 0.5
const STUCK_MIN_MOVE := 4.0
const WAYPOINT_REACHED := 6.0

@export_group("Identidade")
@export var enemy_name: String = "Slime"
@export_group("Recompensas")
## Identificador usado para buscar o XP em data/game_config.tres.
@export var enemy_id: String = "slime"
## Tabela de loot (data/loot/*.tres) sorteada uma vez a cada morte.
@export var loot_table: Resource
@export_group("Vida e movimento")
@export var max_health: int = 30
@export var move_speed: float = 34.0
@export_group("Detecção (aggro)")
@export var aggro_radius: float = 96.0
@export var deaggro_radius: float = 160.0    # se o jogador ficar mais longe que isso, desiste
@export var leash_radius: float = 200.0      # distância máxima do ponto inicial
@export var lose_sight_time: float = 2.5     # tempo sem enxergar o jogador antes de desistir
@export_group("Ataque")
@export var damage_min: int = 3
@export var damage_max: int = 5
@export var attack_reach: float = 20.0
@export var windup_time: float = 0.5         # aviso antes do golpe
@export var attack_duration: float = 0.2
@export var recovery_time: float = 0.5
@export var attack_interval: float = 1.4     # recarga: de um início de ataque ao próximo
@export var interrupt_windup_on_hit: bool = false
@export_group("Reações")
@export var hurt_time: float = 0.25
@export var knockback_speed: float = 90.0
@export var corpse_time: float = 2.0
@export var respawn_delay: float = 8.0
@export_group("Vagar")
@export var wander_radius: float = 44.0
@export_group("Depuração")
@export var debug_show_state: bool = false

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var ring: Sprite2D = $SelectionRing
@onready var warning_icon: Sprite2D = $WarningIcon
@onready var aggro_area: Area2D = $AggroArea
@onready var aggro_shape: CollisionShape2D = $AggroArea/CollisionShape2D

var health: int = 30
var is_dead: bool = false
var reward_claimed: bool = false
var is_selected: bool = false
var home_position: Vector2 = Vector2.ZERO
var world: Node = null                 # injetado pelo mundo (fornece find_path)
var state: State = State.IDLE

var _state_time: float = 0.0
var _idle_duration: float = 2.0
var _attack_cd: float = 0.0
var _target: Node2D = null
var _knockback: Vector2 = Vector2.ZERO
var _wander_target: Vector2 = Vector2.ZERO
var _scan_timer: float = 0.0
var _lost_sight: float = 0.0
var _path: PackedVector2Array = PackedVector2Array()
var _nav_timer: float = 0.0
var _direct_clear: bool = true
var _force_path_time: float = 0.0
var _stuck_timer: float = 0.0
var _stuck_count: int = 0
var _last_pos: Vector2 = Vector2.ZERO
var _pulse: float = 0.0
var _flash_tween: Tween
var _sprite_tween: Tween
var _mat: ShaderMaterial
var _debug_font: Font


func _ready() -> void:
	health = max_health
	home_position = global_position
	_last_pos = global_position
	_mat = sprite.material as ShaderMaterial
	var circle := aggro_shape.shape as CircleShape2D
	if circle != null:
		circle.radius = aggro_radius
	_enter_state(State.IDLE)
	sprite.frame = randi() % 4          # cada slime começa num ponto diferente da animação
	_scan_timer = randf_range(0.0, SCAN_INTERVAL)


func set_home(world_pos: Vector2) -> void:
	home_position = world_pos
	global_position = world_pos
	_last_pos = world_pos


func set_selected(value: bool) -> void:
	is_selected = value
	ring.visible = value and not is_dead
	queue_redraw()


# ------------------------------------------------------------------ laço principal

func _process(delta: float) -> void:
	_pulse += delta
	if is_selected and not is_dead:
		ring.modulate.a = 0.7 + 0.3 * sin(_pulse * 6.0)
	if state == State.TELEGRAPH:
		var t: float = _state_time / maxf(windup_time, 0.01)
		var glow: float = 0.7 + 0.3 * absf(sin(_pulse * 14.0))
		sprite.self_modulate = Color(1.0, glow, glow)
		warning_icon.visible = t < 0.4 or int(_pulse * 14.0) % 2 == 0
		warning_icon.position.y = -38.0 - roundf(2.0 * absf(sin(_pulse * 10.0)))
		queue_redraw()


func _physics_process(delta: float) -> void:
	if state == State.DEATH:
		return
	_state_time += delta
	_attack_cd = maxf(0.0, _attack_cd - delta)
	match state:
		State.IDLE:
			_tick_idle(delta)
		State.WANDER:
			_tick_wander(delta)
		State.CHASE:
			_tick_chase(delta)
		State.TELEGRAPH:
			_tick_telegraph()
		State.ATTACK:
			_tick_attack()
		State.RECOVERY:
			_tick_recovery()
		State.RETURN:
			_tick_return(delta)
		State.HURT:
			_tick_hurt(delta)
	var intended: Vector2 = velocity
	move_and_slide()
	_check_stuck(delta, intended)


# ------------------------------------------------------------------ transições

func _enter_state(new_state: State) -> void:
	state = new_state
	_state_time = 0.0
	velocity = Vector2.ZERO
	_path = PackedVector2Array()
	_nav_timer = 0.0
	_force_path_time = 0.0
	warning_icon.visible = false
	sprite.self_modulate = Color.WHITE
	sprite.speed_scale = 1.0
	match new_state:
		State.IDLE:
			_play("idle")
			_idle_duration = randf_range(1.5, 3.5)
		State.WANDER:
			_play("walk")
			_pick_wander_target()
		State.CHASE:
			_play("walk")
			_lost_sight = 0.0
		State.TELEGRAPH:
			_attack_cd = attack_interval
			_play_scaled("windup", windup_time)
		State.ATTACK:
			_play_scaled("strike", attack_duration)
			_resolve_attack()
		State.RECOVERY:
			_play_scaled("recovery", recovery_time)
		State.RETURN:
			_target = null
			_play("walk")
		State.HURT:
			_play_scaled("hurt", hurt_time)
		State.DEATH:
			is_dead = true
			_target = null
			ring.visible = false
			set_deferred("collision_layer", 0)
			set_deferred("collision_mask", 0)
			aggro_area.set_deferred("monitoring", false)
			_play("death", true)
			died.emit(self)
			_run_death_sequence()
	queue_redraw()
	state_changed.emit(int(new_state))


func _play(anim_name: String, restart: bool = false) -> void:
	var key := StringName(anim_name)
	if restart or sprite.animation != key or not sprite.is_playing():
		sprite.animation = key
		sprite.frame = 0
		sprite.play(key)


## Toca uma animação esticando/encurtando a velocidade para que dure exatamente `duration` segundos.
func _play_scaled(anim_name: String, duration: float) -> void:
	var key := StringName(anim_name)
	var frames: SpriteFrames = sprite.sprite_frames
	var base_length: float = float(frames.get_frame_count(key)) / frames.get_animation_speed(key)
	sprite.speed_scale = base_length / maxf(duration, 0.05)
	_play(anim_name, true)


# ------------------------------------------------------------------ estados

func _tick_idle(delta: float) -> void:
	if _scan_for_player(delta):
		return
	if _state_time >= _idle_duration:
		_enter_state(State.WANDER)


func _tick_wander(delta: float) -> void:
	if _scan_for_player(delta):
		return
	var to_goal: Vector2 = _wander_target - global_position
	if to_goal.length() < 4.0 or _state_time > 3.0:
		_enter_state(State.IDLE)
		return
	velocity = to_goal.normalized() * move_speed * 0.5


func _tick_chase(delta: float) -> void:
	if not _target_valid():
		_enter_state(State.RETURN)
		return
	var player_pos: Vector2 = _target.global_position
	var dist: float = global_position.distance_to(player_pos)
	if global_position.distance_to(home_position) > leash_radius or dist > deaggro_radius:
		_enter_state(State.RETURN)
		return
	var sees: bool = _ray_clear_wide(global_position + BODY_CENTER, player_pos + PLAYER_CENTER)
	_lost_sight = 0.0 if sees else _lost_sight + delta
	if _lost_sight > lose_sight_time:
		_enter_state(State.RETURN)
		return
	if dist <= attack_reach * ENGAGE_FRACTION:
		if sees and _attack_cd <= 0.0:
			_enter_state(State.TELEGRAPH)
		else:
			velocity = Vector2.ZERO
			_play("idle")
		return
	_play("walk")
	_steer_toward(player_pos, delta, move_speed)


func _tick_telegraph() -> void:
	velocity = Vector2.ZERO
	if not _target_valid():
		_enter_state(State.RETURN)
		return
	if _state_time >= windup_time:
		_enter_state(State.ATTACK)


func _tick_attack() -> void:
	velocity = Vector2.ZERO
	if _state_time >= attack_duration:
		_enter_state(State.RECOVERY)


func _tick_recovery() -> void:
	velocity = Vector2.ZERO
	if _state_time >= recovery_time:
		_resume_after_interrupt()


func _tick_hurt(delta: float) -> void:
	_knockback = _knockback.move_toward(Vector2.ZERO, knockback_speed * 5.0 * delta)
	velocity = _knockback
	if _state_time >= hurt_time:
		_resume_after_interrupt()


func _tick_return(delta: float) -> void:
	var to_home: Vector2 = home_position - global_position
	if to_home.length() < 4.0:
		if health < max_health:
			health = max_health
			health_changed.emit(health, max_health)
			queue_redraw()
		_enter_state(State.IDLE)
		return
	_steer_toward(home_position, delta, move_speed)


func _resume_after_interrupt() -> void:
	if _target_valid() and global_position.distance_to(home_position) <= leash_radius:
		_enter_state(State.CHASE)
	else:
		_enter_state(State.RETURN)


# ------------------------------------------------------------------ aggro e visão

func _scan_for_player(delta: float) -> bool:
	_scan_timer -= delta
	if _scan_timer > 0.0:
		return false
	_scan_timer = SCAN_INTERVAL
	var candidate: Node2D = _find_player_in_aggro()
	if candidate == null:
		return false
	_target = candidate
	_enter_state(State.CHASE)
	return true


func _find_player_in_aggro() -> Node2D:
	if global_position.distance_to(home_position) > leash_radius:
		return null
	for body in aggro_area.get_overlapping_bodies():
		if not body.is_in_group("player"):
			continue
		var candidate := body as Node2D
		if candidate == null or candidate.dead:
			continue
		if _ray_clear(global_position + BODY_CENTER, candidate.global_position + PLAYER_CENTER):
			return candidate
	return null


func _target_valid() -> bool:
	return _target != null and is_instance_valid(_target) and not _target.dead


func _ray_clear(from: Vector2, to: Vector2) -> bool:
	var space := get_world_2d().direct_space_state
	var exclude: Array[RID] = [get_rid()]
	var query := PhysicsRayQueryParameters2D.create(from, to, WORLD_MASK, exclude)
	return space.intersect_ray(query).is_empty()


## Três raios paralelos (corpo do slime tem largura): evita achar que "dá para passar" por frestas.
func _ray_clear_wide(from: Vector2, to: Vector2) -> bool:
	var delta_v: Vector2 = to - from
	if delta_v.length() < 1.0:
		return true
	var side: Vector2 = delta_v.normalized().orthogonal() * 6.0
	return _ray_clear(from, to) and _ray_clear(from + side, to + side) and _ray_clear(from - side, to - side)


# ------------------------------------------------------------------ movimento e pathfinding

## Anda até `goal`: direto quando o caminho está livre, senão segue o caminho calculado pelo mundo (A* em grade).
func _steer_toward(goal: Vector2, delta: float, speed: float) -> void:
	_force_path_time = maxf(0.0, _force_path_time - delta)
	_nav_timer -= delta
	if _nav_timer <= 0.0:
		_nav_timer = NAV_INTERVAL
		_direct_clear = _force_path_time <= 0.0 and _ray_clear_wide(global_position + BODY_CENTER, goal + BODY_CENTER)
		if not _direct_clear and world != null:
			_path = world.find_path(global_position, goal)
			if _path.size() > 1:
				_path.remove_at(0)           # o primeiro ponto é a célula onde o slime já está
	var dest: Vector2 = goal
	if not _direct_clear:
		while _path.size() > 1 and global_position.distance_to(_path[0]) < WAYPOINT_REACHED:
			_path.remove_at(0)
		if _path.size() > 1:
			dest = _path[0]
	var to_dest: Vector2 = dest - global_position
	if to_dest.length() > 1.0:
		velocity = to_dest.normalized() * speed
	else:
		velocity = Vector2.ZERO


func _pick_wander_target() -> void:
	_wander_target = global_position
	for i in 6:
		var candidate: Vector2 = home_position + Vector2.from_angle(randf() * TAU) * randf_range(10.0, wander_radius)
		if _ray_clear_wide(global_position + BODY_CENTER, candidate + BODY_CENTER):
			_wander_target = candidate
			return


func _check_stuck(delta: float, intended: Vector2) -> void:
	if state != State.CHASE and state != State.RETURN and state != State.WANDER:
		_stuck_timer = 0.0
		_stuck_count = 0
		_last_pos = global_position
		return
	_stuck_timer += delta
	if _stuck_timer < STUCK_CHECK_TIME:
		return
	_stuck_timer = 0.0
	var moved: float = global_position.distance_to(_last_pos)
	_last_pos = global_position
	if intended.length() > 5.0 and moved < STUCK_MIN_MOVE:
		_stuck_count += 1
		_on_stuck()
	else:
		_stuck_count = 0


func _on_stuck() -> void:
	match state:
		State.WANDER:
			_enter_state(State.IDLE)
		State.CHASE:
			if _stuck_count >= 4:
				_enter_state(State.RETURN)
			else:
				_force_path_time = 1.5
				_nav_timer = 0.0
		State.RETURN:
			if _stuck_count >= 4:
				global_position = home_position      # último recurso: nunca fica preso para sempre
				_enter_state(State.IDLE)
			else:
				_force_path_time = 1.5
				_nav_timer = 0.0


# ------------------------------------------------------------------ ataque

## Momento do impacto: confere se o jogador está vivo e ao alcance; o dano é aplicado uma única vez.
func _resolve_attack() -> void:
	var dir: Vector2 = Vector2.DOWN
	var hit: bool = false
	if _target_valid():
		var to_target: Vector2 = _target.global_position - global_position
		dir = to_target.normalized()
		hit = to_target.length() <= attack_reach
	_lunge(dir)
	if hit:
		_target.take_damage(randi_range(damage_min, damage_max), self)
	else:
		FloatingText.spawn(get_parent(), global_position + Vector2(0, -30), "ERROU!", Color(0.78, 0.8, 0.88))
		FxOneShot.spawn(get_parent(), global_position + Vector2(0, -6) + dir * 12.0, "whiff")


func _lunge(dir: Vector2) -> void:
	if _sprite_tween != null and _sprite_tween.is_valid():
		_sprite_tween.kill()
	sprite.position = SPRITE_REST_POSITION
	_sprite_tween = create_tween()
	_sprite_tween.tween_property(sprite, "position", SPRITE_REST_POSITION + dir * 5.0, 0.07)
	_sprite_tween.tween_property(sprite, "position", SPRITE_REST_POSITION, 0.12)


func _hop() -> void:
	if _sprite_tween != null and _sprite_tween.is_valid():
		_sprite_tween.kill()
	sprite.position = SPRITE_REST_POSITION
	_sprite_tween = create_tween()
	_sprite_tween.tween_property(sprite, "position", SPRITE_REST_POSITION + Vector2(0, -3), 0.05)
	_sprite_tween.tween_property(sprite, "position", SPRITE_REST_POSITION, 0.08)


# ------------------------------------------------------------------ dano e morte

func take_damage(amount: int, source: Node = null) -> void:
	if state == State.DEATH:
		return
	health = maxi(0, health - amount)
	health_changed.emit(health, max_health)
	var push: Vector2 = Vector2.ZERO
	var attacker := source as Node2D
	if attacker != null:
		push = (global_position - attacker.global_position).normalized()
	FloatingText.spawn(get_parent(), global_position + Vector2(randi_range(-5, 5), -28), str(amount), Color.WHITE)
	FxOneShot.spawn(get_parent(), global_position + Vector2(0, -12), "hit_enemy")
	_flash(Color(1, 1, 1, 1), 1.0, 0.12)
	queue_redraw()
	if health == 0:
		_enter_state(State.DEATH)
		return
	if attacker != null and attacker.is_in_group("player"):
		_target = attacker
	var armored: bool = (state == State.TELEGRAPH or state == State.ATTACK) and not interrupt_windup_on_hit
	if armored:
		_hop()            # golpes leves não interrompem o ataque em andamento
		return
	_knockback = push * knockback_speed
	_enter_state(State.HURT)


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


func _run_death_sequence() -> void:
	await get_tree().create_timer(corpse_time).timeout
	if state != State.DEATH:
		return
	var fade := create_tween()
	fade.tween_property(sprite, "modulate:a", 0.0, 0.5)
	await fade.finished
	if state != State.DEATH:
		return
	hide()
	await get_tree().create_timer(maxf(0.1, respawn_delay - corpse_time - 0.5)).timeout
	if state == State.DEATH:
		_respawn()


## Retorna true UMA única vez por vida: garante XP e loot entregues só uma vez por morte.
func claim_reward() -> bool:
	if reward_claimed:
		return false
	reward_claimed = true
	return true


func _respawn() -> void:
	reward_claimed = false
	global_position = home_position
	health = max_health
	is_dead = false
	_attack_cd = 0.0
	_knockback = Vector2.ZERO
	sprite.position = SPRITE_REST_POSITION
	sprite.modulate = Color(1, 1, 1, 0)
	show()
	collision_layer = 4
	collision_mask = BODY_MASK
	aggro_area.monitoring = true
	_enter_state(State.IDLE)
	create_tween().tween_property(sprite, "modulate:a", 1.0, 0.35)
	health_changed.emit(health, max_health)
	queue_redraw()


# ------------------------------------------------------------------ desenho (aviso no chão, barra de vida)

func _draw() -> void:
	if is_dead:
		return
	if state == State.TELEGRAPH:
		_draw_telegraph()
	if is_selected or health < max_health:
		_draw_health_bar()
	if debug_show_state:
		_draw_debug()


## Aviso de ataque: elipse vermelha no chão com o alcance do golpe; o preenchimento cresce até o impacto.
func _draw_telegraph() -> void:
	var t: float = clampf(_state_time / maxf(windup_time, 0.01), 0.0, 1.0)
	var center := Vector2(0, -2)
	var fill_radius: float = maxf(4.0, attack_reach * t)
	var fill := PackedVector2Array()
	for i in 24:
		var a: float = float(i) / 24.0 * TAU
		fill.append(center + Vector2(cos(a) * fill_radius, sin(a) * fill_radius * 0.5))
	draw_colored_polygon(fill, Color(0.95, 0.2, 0.2, 0.30))
	var n: int = int(attack_reach * 6.0)
	for i in n:
		var a2: float = float(i) / float(n) * TAU
		var p := center + Vector2(roundf(cos(a2) * attack_reach), roundf(sin(a2) * attack_reach * 0.5))
		draw_rect(Rect2(p, Vector2(1, 1)), Color(1.0, 0.35, 0.3, 0.95))


func _draw_health_bar() -> void:
	var origin := Vector2(-BAR_WIDTH * 0.5, -26.0)
	draw_rect(Rect2(origin + Vector2(-1, -1), Vector2(BAR_WIDTH + 2, 5)), Color(0.13, 0.1, 0.17, 1))
	draw_rect(Rect2(origin, Vector2(BAR_WIDTH, 3)), Color(0.35, 0.12, 0.15, 1))
	var ratio: float = float(health) / float(max_health)
	draw_rect(Rect2(origin, Vector2(BAR_WIDTH * ratio, 3)), Color(0.86, 0.3, 0.26, 1))


func _draw_debug() -> void:
	if _debug_font == null:
		_debug_font = load("res://assets/ui/pixel_font.fnt") as Font
		if _debug_font == null:
			_debug_font = ThemeDB.fallback_font
	var label: String = str(State.keys()[state])
	draw_string(_debug_font, Vector2(-24, -50), label, HORIZONTAL_ALIGNMENT_CENTER, 48, 8, Color(1, 1, 0.5))
