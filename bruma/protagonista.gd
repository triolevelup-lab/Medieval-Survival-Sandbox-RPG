extends AnimatedSprite2D
## Apresentação do player01 nos mundos por semente. Mesmos quadros, pivô
## dos pés e material da cena original. O corpo do mundo clássico é intocado.
const Rider = preload("res://scripts/wildlife/rider.gd")
const Gesture = preload("res://bruma/gesto.gd")
var _weapon: Gesture
var _tool: Gesture
var _equipped := ""
var _working := false
var depth := 0.0
var action := ""
var shadow := Sprite2D.new()

func _init():
	sprite_frames = load("res://assets/characters/player01/player01_base_frames.tres")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	offset = Vector2(0, -20)
	position.y = -35
	shadow.texture = load("res://assets/characters/player01/shadow/character_shadow_1frame_176x152.png")
	shadow.offset = offset
	shadow.show_behind_parent = true
	add_child(shadow)
	material = ShaderMaterial.new()
	material.shader = load("res://assets/shaders/player_swim.gdshader")
	frame_changed.connect(_sync_layers)
	animation_changed.connect(_sync_layers)
	play("idle_down")

static func direction(angle: float) -> String:
	return ["down","right","up","left"][posmod(roundi(angle / (PI / 2)), 4)]

func set_weapon(id: String):
	if id == _equipped: return
	_equipped = id
	if not _weapon:
		_weapon = Gesture.new()
		add_child(_weapon)
	_weapon.prepare("attack",id,true)
	_sync_layers()

func _sync_layers():
	if _weapon:
		_weapon.sync(self,not _working and depth == 0.)
	if _tool:
		_tool.sync(self,_working and depth == 0. and animation == action)

func swing(what: String, angle: float, equipment: String = ""):
	stop()
	_working = what != "attack" or equipment != _equipped
	if _working:
		if not _tool:
			_tool = Gesture.new()
			add_child(_tool)
		what = _tool.prepare(what,equipment,true)
	elif _weapon:
		what = _weapon.prepare(what,equipment,true)
	action = what + "_" + direction(angle)
	play(action)
	speed_scale = sprite_frames.get_frame_count(action) / (.35 * sprite_frames.get_animation_speed(action))
	_sync_layers()

func update_pose(delta: float, angle: float, speed: float, swimming: bool, swinging: bool):
	var d := direction(angle)
	var next := move_toward(depth, 1.0 if swimming else 0.0, delta / .4)
	var moving := speed > 1.0
	if next != depth or next > 0:
		depth = next
		var ease := smoothstep(0., 1., depth)
		var full := depth >= 1.
		shadow.visible = depth == 0
		material.set_shader_parameter("submerge", ease)
		material.set_shader_parameter("sink_local", (40. if moving else 54.) if full else 58.)
		material.set_shader_parameter("bob", 1. if full else 0.)
		material.set_shader_parameter("water_line", 1000. if full or depth == 0 else roundf(30. - 14.*ease)*2.)
	if swinging and action != "" and depth == 0:
		return
	if action != "":
		action = ""
		_working = false
		_sync_layers()
	speed_scale = 1.
	var pose := "run" if speed > 265. else ("walk" if moving else "idle")
	if depth > 0:
		pose = ("swim" if moving else "swim_idle") if depth >= 1. else "swim_wade"
	if animation != pose + "_" + d:
		play(pose + "_" + d)

func ride(canvas: Node2D, hip: Vector2, angle: float):
	var face := direction(angle)
	var side := face in ["left","right"]
	canvas.draw_set_transform(hip.round(), 0, Vector2.ONE * 1.55)
	for sign_x in [-1,1]:
		if side and sign_x * sin(angle) < 0:
			continue
		var leg := Rider._sprite(0 if side else 1, sign_x < 0)
		var lateral := -3 if side else 1
		canvas.draw_texture(leg, Vector2(lateral if sign_x == 1 else -lateral - leg.get_width(),-1))
	var torso := sprite_frames.get_frame_texture("idle_"+face, 0)
	canvas.draw_texture_rect_region(torso, Rect2(-44,-44,88,45), Rect2(0,0,176,90))
	if side:
		canvas.draw_texture(Rider._sprite(4,face=="left"), Vector2(-11 if face=="left" else -3,-10))
	canvas.draw_set_transform(Vector2.ZERO)
