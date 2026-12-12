extends Node2D
## Fragmentos pequenos (quadradinhos de 1 a 2 px) que saltam quando um recurso é atingido.
## Não usa sistema de partículas: cada fragmento é um quadrado desenhado em pixels inteiros,
## sobe um pouco, cai com gravidade, para no chão e some. Discreto de propósito.

const GRAVITY := 190.0
const LIFETIME_MIN := 0.38
const LIFETIME_MAX := 0.62

var _chips: Array = []
var _time: float = 0.0
var _duration: float = 0.0


## Prepara o grupo de fragmentos (chame antes de add_child). `away` = direção em que os fragmentos saltam.
func setup(colors: PackedColorArray, count: int, away: Vector2, strength: float = 1.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var base_dir: Vector2 = away.normalized() if away.length() > 0.01 else Vector2.ZERO
	for i in count:
		var jitter := Vector2(rng.randf_range(-0.8, 0.8), rng.randf_range(-1.2, -0.3))
		var dir: Vector2 = (base_dir * 0.7 + jitter).normalized()
		var speed: float = rng.randf_range(34.0, 78.0) * strength
		var life: float = rng.randf_range(LIFETIME_MIN, LIFETIME_MAX)
		_duration = maxf(_duration, life)
		_chips.append({
			"pos": Vector2(rng.randf_range(-3.0, 3.0), rng.randf_range(-2.0, 2.0)),
			"vel": dir * speed,
			"size": 2 if rng.randf() < 0.4 else 1,
			"color": colors[rng.randi() % colors.size()],
			"life": life,
			"ground": rng.randf_range(4.0, 9.0),
		})


func _ready() -> void:
	z_index = 14
	if _chips.is_empty():
		queue_free()


func _process(delta: float) -> void:
	_time += delta
	for chip in _chips:
		var vel: Vector2 = chip["vel"]
		var pos: Vector2 = chip["pos"]
		vel.y += GRAVITY * delta
		pos += vel * delta
		var ground: float = chip["ground"]
		if pos.y > ground:
			pos.y = ground
			vel = Vector2.ZERO
		chip["vel"] = vel
		chip["pos"] = pos
	queue_redraw()
	if _time >= _duration:
		queue_free()


func _draw() -> void:
	for chip in _chips:
		var life: float = chip["life"]
		if _time >= life:
			continue
		var alpha: float = 1.0 - smoothstep(life * 0.6, life, _time)
		var color: Color = chip["color"]
		color.a = alpha
		var pos: Vector2 = chip["pos"]
		var size: int = chip["size"]
		draw_rect(Rect2(pos.round(), Vector2(size, size)), color)
