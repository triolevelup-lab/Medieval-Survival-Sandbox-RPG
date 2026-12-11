extends Node2D
## Texto flutuante (dano, avisos). Desenhado com a fonte pixel do projeto.

const LIFETIME := 1.0
const RISE_SPEED := 18.0
const FONT_SIZE := 8

var text: String = ""
var color: Color = Color.WHITE

var _font: Font
var _width: float = 0.0
var _age: float = 0.0


## Cria um texto flutuante dentro de `host` na posição global `world_pos`.
static func spawn(host: Node, world_pos: Vector2, message: String, tint: Color = Color.WHITE) -> void:
	if host == null:
		return
	var scene: PackedScene = load("res://scenes/fx/floating_text.tscn")
	if scene == null:
		return
	var node = scene.instantiate()
	node.text = message
	node.color = tint
	host.add_child(node)
	node.global_position = world_pos.round()


func _ready() -> void:
	_font = load("res://assets/ui/pixel_font.fnt") as Font
	if _font == null:
		_font = ThemeDB.fallback_font
	_width = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	queue_redraw()


func _process(delta: float) -> void:
	_age += delta
	position.y -= RISE_SPEED * delta
	modulate.a = 1.0 - smoothstep(0.55, 1.0, _age / LIFETIME)
	if _age >= LIFETIME:
		queue_free()


func _draw() -> void:
	if _font == null:
		return
	var origin := Vector2(roundf(-_width * 0.5), 0.0)
	draw_string(_font, origin + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color(0.13, 0.1, 0.17, 1))
	draw_string(_font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, color)
