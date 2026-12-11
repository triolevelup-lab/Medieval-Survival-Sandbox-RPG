extends Node
## Controles de toque: joystick virtual (esquerda), botão de ataque (direita) e toque no mundo.
## Usa os índices dos dedos, então joystick + ataque + seleção funcionam ao mesmo tempo (multitoque).
## No computador, o mouse vira toque (configurado no project.godot) para facilitar o teste.

signal move_vector_changed(vector: Vector2)
signal attack_pressed
signal attack_held
signal world_tapped(viewport_position: Vector2)
## 0.6: dedo arrastando na área de jogo (fora do joystick e do ataque). Usado para mover a prévia da estrutura.
signal world_dragged(viewport_position: Vector2)

const KNOB_TRAVEL := 30.0
const JOYSTICK_HIT_SCALE := 1.6
const ATTACK_HIT_SCALE := 1.3
const TAP_MAX_MOVE := 16.0

@export var attack_normal_texture: Texture2D
@export var attack_pressed_texture: Texture2D

@onready var joy_base: Control = $"../JoystickBase"
@onready var joy_knob: Control = $"../JoystickBase/Knob"
@onready var attack_button: TextureRect = $"../AttackButton"

## Função (posição) -> bool: true se o toque caiu sobre a interface (janelas e botões).
var ui_blocker: Callable = Callable()

var _joy_finger: int = -1
var _attack_finger: int = -1
var _taps: Dictionary = {}
var _knob_rest: Vector2 = Vector2.ZERO
var _vector: Vector2 = Vector2.ZERO


func _ready() -> void:
	_knob_rest = joy_knob.position


func _input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if touch != null:
		if touch.pressed:
			_press(touch.index, touch.position)
		else:
			_release(touch.index, touch.position)
		return
	var drag := event as InputEventScreenDrag
	if drag != null and drag.index == _joy_finger:
		_update_joystick(drag.position)
	elif drag != null and _taps.has(drag.index):
		world_dragged.emit(drag.position)


func _process(_delta: float) -> void:
	if _attack_finger != -1:
		attack_held.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_release_all()


func _press(index: int, pos: Vector2) -> void:
	if ui_blocker.is_valid() and ui_blocker.call(pos):
		return
	if _joy_finger == -1 and _inside_circle(joy_base, pos, JOYSTICK_HIT_SCALE):
		_joy_finger = index
		_update_joystick(pos)
		get_viewport().set_input_as_handled()
	elif _attack_finger == -1 and _inside_circle(attack_button, pos, ATTACK_HIT_SCALE):
		_attack_finger = index
		attack_button.texture = attack_pressed_texture
		attack_pressed.emit()
		get_viewport().set_input_as_handled()
	else:
		_taps[index] = pos


func _release(index: int, pos: Vector2) -> void:
	if index == _joy_finger:
		_joy_finger = -1
		_reset_joystick()
	elif index == _attack_finger:
		_attack_finger = -1
		attack_button.texture = attack_normal_texture
	elif _taps.has(index):
		var start: Vector2 = _taps[index]
		_taps.erase(index)
		if start.distance_to(pos) <= TAP_MAX_MOVE:
			world_tapped.emit(pos)


## Solta joystick, ataque e toques em andamento (usado ao abrir uma janela que trava o jogo, 0.6).
func release_all() -> void:
	_release_all()


func _release_all() -> void:
	_joy_finger = -1
	_attack_finger = -1
	_taps.clear()
	attack_button.texture = attack_normal_texture
	_reset_joystick()


func _update_joystick(pos: Vector2) -> void:
	var center := joy_base.get_global_rect().get_center()
	var offset := (pos - center).limit_length(KNOB_TRAVEL)
	joy_knob.position = _knob_rest + offset
	_set_vector(offset / KNOB_TRAVEL)


func _reset_joystick() -> void:
	joy_knob.position = _knob_rest
	_set_vector(Vector2.ZERO)


func _set_vector(v: Vector2) -> void:
	if v != _vector:
		_vector = v
		move_vector_changed.emit(v)


func _inside_circle(control: Control, pos: Vector2, hit_scale: float) -> bool:
	var rect := control.get_global_rect()
	return pos.distance_to(rect.get_center()) <= rect.size.x * 0.5 * hit_scale
