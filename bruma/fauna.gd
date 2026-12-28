extends Node2D
## Fauna de Bruma. As coordenadas do modelo são avanço, lateral e altura.
## A origem é o ponto de apoio no mapa. A simulação decide o deslocamento.

enum Kind {
	HORSE, WOLF, DEER, BOAR, FOX, BEAR, ARMADILLO, SCORPION,
	PEACOCK, SPIRIT, CAPYBARA, CAIMAN, GOAT, SPIDER, HARE, WATCHER,
	AXOLOTL, SLIME, RAM, NEWT, HERON, CRAB, STAG, GOLEM, OWL, BAT,
	JACKALOPE, EAGLE, ORYX, WYVERN
}

# Cada par reúne um bicho pacífico e um hostil. O último par herda a
# coloração e o formato da crista da chave da dimensão.
const SPECIES := [
	["Cavalo baio", 0xb75b35, 0x432d35, 1.05],
	["Lobo das campinas", 0x74737c, 0xf0dcb5, 0.83],
	["Cervo pintado", 0xae6638, 0xf6ddad, 0.92],
	["Javali de cerdas", 0x774738, 0xc88b49, 0.89],
	["Raposa polar", 0xe0e8fa, 0x91a8c4, 0.67],
	["Urso da neve", 0xede5ce, 0xb6c9da, 1.24],
	["Tatu rajado", 0xb8815d, 0x69434a, 0.69],
	["Escorpião de pedra", 0x995539, 0xffb147, 0.79],
	["Pavão das flores", 0x365aad, 0x2bb38d, 0.85],
	["Espírito de pétalas", 0xdf5488, 0xffdddf, 0.88],
	["Capivara do mangue", 0xb0753e, 0xf5cc85, 0.88],
	["Jacaré de âmbar", 0x416245, 0xf19a2e, 1.08],
	["Cabra de opala", 0xcbeadc, 0x4684b7, 0.91],
	["Aranha de vidro", 0x59679d, 0x8df6ef, 0.88],
	["Lebre lunar", 0x9882b5, 0xf6e4ff, 0.67],
	["Vigia da lua", 0x463952, 0x58dfc8, 1.10],
	["Salamandra cega", 0xf5b9ab, 0xce496e, 0.69],
	["Slime abissal", 0x66409f, 0xeb8bff, 0.82],
	["Carneiro de cinza", 0x6c5157, 0xf19941, 1.02],
	["Salamandra de brasa", 0x9a3433, 0xffad33, 0.93],
	["Garça de coral", 0xe8ecd9, 0xf88571, 0.92],
	["Caranguejo da maré", 0xcb5844, 0xf7ba6d, 0.93],
	["Cervo de prisma", 0x7e68c0, 0x82f4ea, 1.04],
	["Golem de quartzo", 0x6370a3, 0xa7fffb, 1.16],
	["Coruja da penumbra", 0x634967, 0xf6c66e, 0.77],
	["Morcego do eclipse", 0x47324e, 0xb75a7d, 0.91],
	["Lebre alada", 0xf0dcaf, 0xb5e2ef, 0.78],
	["Águia do vendaval", 0x834838, 0xf6bb5b, 1.00],
	["Órix da fenda", 0x3aa4a1, 0xffc472, 0.98],
	["Serpe da fenda", 0x71589f, 0xdff595, 1.08]
]

const INK := Color("291e30")
const CREAM := Color("fff1cf")
const GILT := Color("ffcd59")
static var _outline := PackedVector2Array([
	Vector2(-1, -0.31), Vector2(-0.75, -0.74), Vector2(-0.34, -1),
	Vector2(0.34, -1), Vector2(0.75, -0.74), Vector2(1, -0.31),
	Vector2(1, 0.31), Vector2(0.75, 0.74), Vector2(0.34, 1),
	Vector2(-0.34, 1), Vector2(-0.75, 0.74), Vector2(-1, 0.31)
])

var title: String
var hostile: bool
var tint: Color
var velocity := Vector2.ZERO
var clock := 0.0
var kind: int
var _accent: Color
var _size: float
var _mark: int
var _horn: float
var _forward := Vector2(-0.8, 0.6)
var _side := Vector2(0.6, 0.8)
var _phase := 0.0
var _next_draw := 0.0
var _stride := 0.0
var _lift := 0.0
var _bob := 0.0
var _breath := 0.0
var _beat := 0.0
var _span := 0.0
var _air := 0.0
var _gallop := 0.0
var _support := 0.57
var _brake := 1.0
var _takeoff := PackedVector2Array()
var _flutter := 0.0
var _hit := 0.0
var _lunge := 0.0
var _canvas: Node2D = self
var _cover: Node2D
var _horse_head := Vector3.ZERO
var rider: Node2D:
	set(value):
		if is_instance_valid(_cover):
			_cover.queue_free()
		_cover = null
		rider = value
		if is_instance_valid(rider) and kind == Kind.HORSE:
			_cover = Node2D.new()
			_cover.name = "Crina"
			_cover.draw.connect(_draw_cover)
			rider.add_child(_cover)
			_sync_rider()
		queue_redraw()


func setup(biome: int, realm: int, world_key: int, uid: int) -> void:
	var habitat := clampi(biome, 0, 8)
	if realm < 0 or biome == 8:
		habitat = 8
	elif realm > 0:
		habitat = 8 + mini(realm, 6)
	var individual := RandomNumberGenerator.new()
	individual.seed = hash(Vector3i(world_key, realm, uid))
	hostile = individual.randf() < 0.41
	kind = habitat * 2 + int(hostile)
	var data: Array = SPECIES[kind]
	title = data[0]
	tint = Color.hex((int(data[1]) << 8) | 255)
	_accent = Color.hex((int(data[2]) << 8) | 255)
	_size = float(data[3]) * individual.randf_range(0.95, 1.05)
	clock = individual.randf_range(0.0, TAU)
	_phase = clock
	_beat = _phase
	_stride = 0.0
	_gallop = 0.0
	_support = 0.57
	_brake = 1.0
	_span = 0.0
	_next_draw = 0.0
	_mark = individual.randi_range(0, 3)
	_horn = individual.randf_range(0.9, 1.1)
	if habitat == 14:
		var dimension := RandomNumberGenerator.new()
		dimension.seed = world_key
		var hue := fposmod(dimension.randf() + float(hostile) * 0.22, 1.0)
		tint = Color.from_hsv(hue, 0.56, 0.76)
		_accent = Color.from_hsv(fposmod(hue + 0.39, 1.0), 0.65, 1.0)
		_mark = dimension.randi_range(0, 3)
		_horn *= dimension.randf_range(0.7, 1.6)
	queue_redraw()


func strike(direction: Vector2) -> void:
	if not direction.is_zero_approx():
		_forward = direction.normalized()
		_side = Vector2(_forward.y, -_forward.x)
	_hit = 0.32
	_next_draw = 0.0
	queue_redraw()


func _sync_rider() -> void:
	if is_instance_valid(rider) and is_instance_valid(_cover):
		var offset := _p(0.0, 0.0, 45.0 + _bob) + Vector2(0.0, 37.0)
		rider.sync_mount(offset, _forward)
		_cover.visible = _forward.y > 0.10
		_cover.queue_redraw()


func _draw_cover() -> void:
	if not is_instance_valid(_cover) or _horse_head.z < 1.0:
		return
	_canvas = _cover
	_head(_horse_head.x, _horse_head.y, _horse_head.z)
	_canvas = self


func animate(delta: float) -> void:
	clock += delta
	_hit = maxf(0.0, _hit - delta)
	var speed := velocity.length()
	var effort := clampf(speed / 64.0, 0.0, 1.0)
	var moving := speed > 1.0
	# Comprimento de apoio por espécie. A passada fica curta na aproximação.
	var reach := 9.5
	match kind:
		Kind.HORSE, Kind.STAG, Kind.DEER, Kind.ORYX, Kind.WATCHER:
			reach = 13.5
		Kind.GOLEM, Kind.BEAR:
			reach = 12.5
		Kind.HARE, Kind.JACKALOPE, Kind.SLIME:
			reach = 15.0
		Kind.CRAB, Kind.SPIDER, Kind.SCORPION, Kind.PEACOCK, Kind.OWL:
			reach = 7.0
		Kind.AXOLOTL, Kind.NEWT, Kind.CAIMAN, Kind.WYVERN:
			reach = 7.5
	var activity := clampf(speed / 37.0, 0.0, 1.0)
	var vertical := absf(velocity.normalized().y)
	# Encurtar a passada frontal preserva o espaço entre os pares de patas.
	reach *= 1.0 - 0.30 * vertical * vertical
	var fraction := 0.35 if kind in [Kind.HARE, Kind.JACKALOPE, Kind.SLIME] else 0.57
	var cadence := clampf(speed * fraction / (2.0 * reach * _size), 0.76, 2.85)
	var support := minf(fraction, 2.0 * reach * 1.18 * _size * cadence / maxf(speed, 1.0))
	var span := speed * support / (2.0 * cadence * _size)
	var ease := 1.0 - exp(-delta * 19.0) if delta > 0.0 else 1.0
	if kind == Kind.HORSE:
		# Na parada, recolher cada casco da última posição de apoio.
		# Recalcular sua fase com o ritmo de repouso provoca saltos na freada.
		if moving or delta <= 0.0:
			_brake = 1.0
		elif _brake >= 1.0 and _span > 0.35:
			_takeoff = PackedVector2Array([_step(-1, false), _step(1, false), _step(-1, true), _step(1, true)])
			_brake = 0.0
		if _brake < 1.0:
			_brake = minf(1.0, _brake + delta / 0.32)
		var effort_gallop := smoothstep(112.0, 196.0, speed)
		_gallop = lerpf(_gallop, effort_gallop, ease)
	_support = lerpf(_support, support, ease)
	_stride = lerpf(_stride, activity, ease)
	_span = lerpf(_span, span, ease)
	_phase = wrapf(_phase + delta * cadence * TAU, 0.0, TAU)
	var wing_rate := 2.0
	match kind:
		Kind.BAT:
			wing_rate = 3.1
		Kind.EAGLE:
			wing_rate = 1.45
		Kind.WYVERN:
			wing_rate = 1.15
	_beat = wrapf(_beat + delta * (wing_rate + effort * 0.32) * TAU, 0.0, TAU)
	if moving and _hit < 0.16:
		var target := velocity.normalized()
		_forward = _forward.slerp(target, ease).normalized() if delta > 0.0 else target
		_side = Vector2(_forward.y, -_forward.x)
	# O CanvasItem conserva os polígonos entre poses.
	var flying := kind in [Kind.EAGLE, Kind.BAT, Kind.SPIRIT, Kind.JACKALOPE, Kind.WYVERN]
	_next_draw -= delta
	if _next_draw > 0.0 and delta > 0.0:
		return
	_next_draw = maxf(_next_draw, -0.005) + 1.0 / (30.0 if flying or _hit > 0.0 or _stride > 0.01 or _brake < 1.0 else 12.0)
	_update_pose()
	_sync_rider()
	queue_redraw()


func _draw() -> void:
	var shadow := 20.0
	if kind in [Kind.HARE, Kind.JACKALOPE, Kind.OWL, Kind.AXOLOTL, Kind.BAT]:
		shadow = 14.0
	_disk(Vector2.ZERO, Vector2(shadow, shadow * 0.36) * _size, Color(0.10, 0.06, 0.16, 0.3))
	_update_pose()
	_draw_body()


func _update_pose() -> void:
	_lunge = smoothstep(0.0, 0.23, _hit) * (1.0 - smoothstep(0.24, 0.37, _hit))
	_breath = sin(clock * (2.15 + 0.12 * _mark))
	_flutter = sin(clock * 4.25 + 0.6 * _mark)
	_bob = 0.92 * _breath - _stride * cos(_phase * 2.0) * 1.05
	_air = 0.0
	_lift = 0.0
	if kind == Kind.HORSE:
		# O tronco comprime na recepção da dianteira e sobe na suspensão.
		_bob = lerpf(_bob, -2.6 * cos(_phase - 2.12), _gallop)
	if kind in [Kind.HARE, Kind.JACKALOPE, Kind.SLIME]:
		# Impulso, arco balístico, contato e absorção nos posteriores.
		var t := clampf((_phase / TAU - 0.15) / 0.65, 0.0, 1.0)
		_air = 4.0 * t * (1.0 - t) * _stride
		_lift = _air * (11.0 if kind == Kind.JACKALOPE else 8.0)
		_bob = _breath * 0.75 - (_stride - _air) * 2.2


func _draw_body() -> void:
	match kind:
		Kind.SCORPION, Kind.SPIDER, Kind.CRAB:
			_carapace()
		Kind.PEACOCK, Kind.HERON, Kind.OWL, Kind.BAT, Kind.EAGLE:
			_bird()
		Kind.SPIRIT, Kind.SLIME:
			_wisp()
		Kind.GOLEM:
			_golem()
		_:
			_beast()


# Projeção oblíqua. A profundidade dos pares de patas muda com a direção.
func _p(x: float, y: float, z: float, advance := 0.0) -> Vector2:
	if kind in [Kind.CAIMAN, Kind.NEWT, Kind.AXOLOTL, Kind.WYVERN]:
		# Onda da coluna. Não arrasta os dedos que suportam o peso.
		var bend := sin(_phase + x * 0.061) * _stride * 2.4
		y += bend * smoothstep(2.0, 8.0, z)
	if _lunge > 0.0:
		var shift := _lunge * smoothstep(2.0, 18.0, z)
		x += shift * (7.0 + 4.0 * smoothstep(6.0, 29.0, x))
		z -= shift * 3.0
	var plane := _forward * x + _side * y
	# O avanço é medido no plano do mapa, enquanto a anatomia usa profundidade oblíqua.
	var screen := Vector2(plane.x, plane.y * 0.47 - z - _lift) + _forward * advance
	return (screen * _size).round()


func _near() -> int:
	return 1 if _side.y >= 0.0 else -1


func _disk(p: Vector2, radius: Vector2, c: Color) -> void:
	var axes := Transform2D(Vector2(radius.x, 0), Vector2(0, radius.y), p)
	_canvas.draw_colored_polygon(axes * _outline, c)


func _oval(p: Vector2, rx: float, ry: float, c: Color, rim := true) -> void:
	var r := Vector2(rx, ry) * _size
	if rim:
		_disk(p, r + Vector2.ONE, INK)
	_disk(p, r, c.darkened(0.32))
	_disk(p - r * Vector2(0.04, 0.14), r * Vector2(0.94, 0.84), c)
	if r.y > 3.8:
		_disk(p - r * Vector2(0.23, 0.46), r * Vector2(0.56, 0.36), c.lightened(0.19))


func _ball(p: Vector2, length: float, width: float, height: float, c: Color, rim := true) -> void:
	var rx := Vector2(length * _forward.x, width * _side.x).length()
	var depth := Vector2(length * _forward.y, width * _side.y).length()
	_oval(p, rx, Vector2(height, depth * 0.47).length(), c, rim)


func _dot(p: Vector2, radius: float, c: Color) -> void:
	var r := maxf(1.0, radius * _size)
	_canvas.draw_rect(Rect2((p - Vector2.ONE * r).round(), Vector2.ONE * roundf(r * 2.0)), c)


func _eye(p: Vector2, radius := 2.0, c := INK) -> void:
	if fmod(clock + _mark * 0.37, 4.15) < 0.125 and kind not in [Kind.SPIDER, Kind.SCORPION, Kind.CRAB, Kind.GOLEM, Kind.WATCHER]:
		_disk(p, Vector2(radius + 0.8, 0.8) * _size, INK)
		return
	_disk(p, Vector2(radius + 0.6, radius + 1.0) * _size, INK)
	if c != INK:
		_disk(p, Vector2(radius, radius + 0.4) * _size, c)
	_canvas.draw_rect(Rect2(p - Vector2.ONE, Vector2.ONE), Color.WHITE)


func _strip(a: Vector2, b: Vector2, span: Vector2, ra: float, rb: float, c: Color) -> void:
	var quad := PackedVector2Array([a - span * ra, a + span * ra, b + span * rb, b - span * rb])
	_canvas.draw_primitive(quad, PackedColorArray([c]), PackedVector2Array())


func _limb(a: Vector2, b: Vector2, ra: float, rb: float, c: Color, rim := true) -> void:
	var axis := (b - a).orthogonal().normalized()
	if axis == Vector2.ZERO:
		return
	if axis.y > 0.0:
		axis = -axis
	var wa := ra * _size
	var wb := rb * _size
	if rim:
		_strip(a, b, axis, wa + 1, wb + 1, INK)
	_strip(a, b, axis, wa, wb, c.darkened(0.29))
	_strip(a + axis * wa * 0.28, b + axis * wb * 0.28, axis, wa * 0.71, wb * 0.71, c)


func _gem(a: Vector2, b: Vector2, radius: float, col: Color) -> void:
	var mid := a.lerp(b, 0.44)
	_limb(a, mid, radius * 0.65, radius, col.darkened(0.14))
	_limb(mid, b, radius, 0.2, col)
	_limb(mid, b, radius * 0.34, 0.1, col.lightened(0.56), false)


func _flower(p: Vector2, r: float) -> void:
	for i in 5:
		_disk(p + Vector2.from_angle(i * TAU / 5.0) * r, Vector2.ONE * r * 0.84, Color("ff98af"))
	_dot(p, 1.4, GILT)


func _step(side: int, front: bool, delay := 0.0) -> Vector2:
	# Apoio em velocidade constante. No retorno,
	# uma curva cúbica desacelera a pata antes de tocar o chão.
	var t := _phase / TAU + delay
	var flex := 5.2
	if kind in [Kind.HARE, Kind.JACKALOPE]:
		t = fposmod(t + 0.20, 1.0)
		if t < _support:
			return Vector2(_span * (1.0 - 2.0 * t / _support), 0.0)
		var spring := (t - _support) / (1.0 - _support)
		var tuck := _air * (-1.4 if front else 1.4)
		return Vector2(_span * (2.0 * smoothstep(0.0, 1.0, spring) - 1.0) + tuck, _air * (2.4 if front else 4.0))
	if kind == Kind.HORSE:
		if _brake < 1.0:
			var previous := _takeoff[int(side > 0) + 2 * int(front)]
			var late := 0.17 if front == (side > 0) else 0.0
			var t_stop := smoothstep(late, late + 0.83, _brake)
			var return_lift := minf(3.3, absf(previous.x) * 0.36) * sin(t_stop * PI)
			return previous * (1.0 - t_stop) + Vector2.UP * -return_lift
		# No galope o par dianteiro recebe o peso após os posteriores.
		# Os apoios escalonados deixam uma fase de suspensão para os quatro cascos.
		t -= (lerpf(0.5, 0.11, _gallop) if side > 0 else 0.0)
		t -= lerpf(0.33, 0.37, _gallop) if front else 0.0
		flex = 5.2 + 4.5 * _gallop
	elif side > 0:
		t += 0.5
	if front and kind != Kind.HORSE:
		t += 0.5 if kind in [Kind.WOLF, Kind.FOX, Kind.SPIDER, Kind.CRAB, Kind.SCORPION] else 0.67
	if kind in [Kind.GOLEM, Kind.HERON, Kind.WATCHER]:
		flex = 8.0
	elif kind in [Kind.AXOLOTL, Kind.NEWT, Kind.CAIMAN, Kind.WYVERN]:
		flex = 3.0
	t = fposmod(t, 1.0)
	if t <= _support:
		return Vector2(_span * (1.0 - 2.0 * t / _support), 0.0)
	var u := (t - _support) / (1.0 - _support)
	return Vector2(_span * (2.0 * smoothstep(0.0, 1.0, u) - 1.0), sin(PI * u) * flex * _stride)


func _leg(x: float, y: float, hip: float, side: int, front: bool, hoof: bool, thick: float, near: bool) -> void:
	var step := _step(side, front)
	var color := tint if near else tint.darkened(0.29)
	var bend := step.y * (0.62 if front and hoof else 0.36)
	var knee := _p(x + (-2 if front else 4) + bend, side * y, hip * 0.54 + step.y * 0.58, step.x * 0.45)
	var heel := _p(x + (0 if front else -2), side * y, hip * 0.22 + step.y, step.x)
	var foot := _p(x + 1, side * y, 2 + step.y, step.x)
	var lower := color.darkened(0.36) if kind in [Kind.HORSE, Kind.BOAR] else color
	if kind in [Kind.WOLF, Kind.FOX] and near:
		lower = CREAM
	_limb(_p(x, side * y, hip), knee, thick, thick * 0.63, color)
	_oval(knee, thick * 0.65, thick * 0.68, color, false)
	_limb(knee, heel, thick * 0.57, thick * 0.36, lower)
	_limb(heel, foot, thick * 0.36, thick * 0.35, lower)
	_oval(foot, thick * 0.66, 2.1, INK if hoof else lower)


func _beast() -> void:
	var hoof := kind in [Kind.HORSE, Kind.DEER, Kind.GOAT, Kind.RAM, Kind.STAG, Kind.ORYX]
	var small := kind in [Kind.HARE, Kind.JACKALOPE]
	var reptile := kind in [Kind.CAIMAN, Kind.NEWT, Kind.AXOLOTL, Kind.WYVERN]
	var half := 13.0
	var girth := 9.0
	var hip := 23.0
	var neck := 7.0
	var head := 8.5
	if hoof:
		hip = 34.0
		neck = 14.0
	if small:
		half = 8.0
		hip = 14.0
		neck = 10.0
		head = 9.0
	elif reptile:
		half = 15.0
		hip = 10.0
		neck = 1.0
		girth = 7.0
		head = 7.0
	elif kind in [Kind.HORSE, Kind.BEAR]:
		half = 16.0
		girth = 12.0
		head = 10.0
	elif kind in [Kind.BOAR, Kind.ARMADILLO, Kind.CAPYBARA]:
		hip = 16.0
		neck = 0.5
		girth = 11.0
	elif kind in [Kind.GOAT, Kind.RAM]:
		hip = 26.0
		girth = 11.0
		neck = 9.0
	elif kind == Kind.WATCHER:
		hip = 44.0
		neck = -3.0
		girth = 8.0
	if kind == Kind.WYVERN:
		hip = 15.0 + _mark
		neck = 8.0
	if kind == Kind.CAIMAN:
		girth = 9.0
		half = 17.0
	var top := hip + _bob
	var nod := sin(_phase * 2.0 - 0.45) * _stride
	var sniff := pow(maxf(0.0, sin(clock * 1.24)), 4.0) * (1.0 - _stride)
	var hx := half + girth + 5.0 + (1.0 if reptile else 1.7) * sniff + nod
	var hz := top + neck + 0.8 * _breath + nod * (1.65 if hoof else 0.75)
	hz -= sniff * (5.4 if hoof else 1.7)
	if kind == Kind.HORSE:
		hx += 2.4 * _gallop
		hz += _gallop * (-3.0 + 1.6 * sin(_phase - 0.4))
		_horse_head = Vector3(hx, hz, head)
	var side := _near()
	var leg_width := 5.0 if hoof else girth * 0.55
	if kind == Kind.WATCHER:
		leg_width = 3.5
	if kind == Kind.BEAR:
		leg_width = 7.9
	var stance := girth * (1.45 if reptile else 0.69)
	for front in [false, true]:
		_leg(half if front else -half, stance, top, -side, front, hoof, leg_width, false)
	if kind in [Kind.JACKALOPE, Kind.WYVERN]:
		_wing(-side, 2.0, top + 4, 0.55)
	if _forward.y >= 0:
		_tail(half, girth, top)
	else:
		_head(hx, hz, head)
	for front in [false, true]:
		_leg(half if front else -half, stance, top, side, front, hoof, leg_width, true)
	var rear := _p(-half, 0, top)
	var chest := _p(half, 0, top)
	_limb(rear, chest, girth, girth, tint)
	_oval(rear, girth, girth + 1, tint)
	_oval(chest, girth, girth, tint)
	_ball(_p(0, 0, top), half + girth * 0.78, girth, girth, tint, false)
	_coat(half, girth, top)
	if kind in [Kind.JACKALOPE, Kind.WYVERN]:
		_wing(side, 2.0, top + 4, 0.7)
	if _forward.y < 0:
		_tail(half, girth, top)
	else:
		_head(hx, hz, head)


func _tail(half: float, girth: float, z: float) -> void:
	var base := -half - girth * 0.68
	var root := _p(base, 0, z + 3)
	var swish := 2.35 * sin(clock * 2.2 + 0.5) + _stride * sin(_phase - 0.6) * 2.35
	var curl := 2.6 * _flutter + 1.7 * _stride * sin(_phase - 1.1)
	match kind:
		Kind.HARE, Kind.JACKALOPE:
			_oval(_p(base - 3, 0, z + 3 + _flutter + _air * 2.0), 5.0, 5.0, CREAM)
		Kind.WOLF, Kind.FOX:
			var elbow := _p(base - 13, swish, z - 2 + curl * 0.46)
			var tip := _p(base - 26, swish * 2, z + curl + (4 if kind == Kind.FOX else -8))
			var tail_color := CREAM if kind == Kind.FOX else tint.darkened(0.25)
			if kind == Kind.FOX:
				_oval(elbow, 9, 8, tint)
			_limb(root, elbow, 4, 6, tint)
			_oval(elbow, 6, 6, tint, false)
			_limb(elbow, tip, 6, 0.5, tail_color)
			_limb(elbow, tip + Vector2.UP * 3, 2.5, 0.1, tint, false)
		Kind.CAPYBARA, Kind.BEAR:
			pass
		Kind.HORSE:
			for i in 3:
				var elbow := _p(base - 7 - 2 * _gallop, (i-1)*3 + swish * 0.5, z - 7 + curl * 0.4 + 4.2 * _gallop)
				_limb(root, elbow, 3.5, 3, _accent)
				_limb(elbow, _p(base - 11 + i * 2 + curl - _gallop * 13, swish * 2 + (i-1)*4, z - 25 + i * 3 + _flutter + 13.0 * _gallop), 3, 0.4, _accent)
		Kind.CAIMAN, Kind.NEWT, Kind.AXOLOTL, Kind.WYVERN, Kind.ARMADILLO:
			var mid := _p(base - 18, swish * 2, z - 1)
			var tip := _p(base - (21 if kind == Kind.ARMADILLO else 33), swish * 3 + 6, z + 1 + curl)
			_limb(root, mid, 6, 3.5, tint)
			_limb(mid, tip, 3.5, 0.3, tint)
			if kind == Kind.CAIMAN:
				for i in 4:
					var p := root.lerp(mid, i * 0.24)
					_gem(p, p + Vector2(-_forward.x * 4, -8 + i), 2, _accent)
		_:
			_limb(root, _p(base - 7, swish, z - 4), 3.4, 1.1, _accent)


func _coat(half: float, girth: float, z: float) -> void:
	var side := _near()
	if kind == Kind.ARMADILLO:
		_ball(_p(0,0,z + 3), half + girth, girth, girth, tint)
	if kind == Kind.CAIMAN:
		for i in 5:
			_dot(_p(i * 5 - 10, side * girth * 0.85, z + 2), 1.3, _accent)
	for i in 7:
		var x := lerpf(-half, half, i / 6.0)
		var top := _p(x, 0, z + girth)
		match kind:
			Kind.DEER, Kind.STAG:
				_dot(_p(x, side * girth * 0.72, z + 3 + i % 2 * 3), 1.3, CREAM)
			Kind.WATCHER:
				_limb(top, _p(x - 7, 0, z - 6 + i % 3), 4.5, 0.5, Color("38705b"))
				_limb(top, _p(x - 5, side * 6, z - 3), 3.5, 0.5, _accent.darkened(0.27))
			Kind.ARMADILLO:
				_limb(_p(x, -side * 6, z + 8), _p(x, side * 8, z - 3), 2.3, 1.8, tint if i % 2 == 0 else _accent)
			Kind.BOAR:
				_limb(top + Vector2.DOWN * 3, _p(x - 7, 0, z + girth + 4 + i % 2), 3, 0.2, _accent)
			Kind.NEWT:
				_dot(_p(x, side * girth * 0.66, z + 1 + i % 2 * 4), 1.5, _accent)
				_limb(top, top + Vector2(0, -4 - i % 2), 2.3, 0.3, GILT, false)
			Kind.CAIMAN, Kind.ORYX, Kind.WYVERN:
				var height := 4 + (i + _mark) % 3
				if kind != Kind.CAIMAN:
					height += _mark
				_gem(top + Vector2.DOWN * 3, _p(x - 5, 0, z + girth + height), 2.9, _accent)
			Kind.FOX, Kind.WOLF, Kind.BEAR, Kind.CAPYBARA:
				_dot(_p(x, side * girth * 0.66, z + 4 + i % 3), 0.9, tint.lightened(0.2))


func _antlers(x: float, z: float, side: int) -> void:
	var base := _p(x, side * 4, z)
	var mid := _p(x - 5, side * 11, z + 9 * _horn)
	var tip := _p(x - 9, side * 16, z + 20 * _horn)
	match kind:
		Kind.DEER, Kind.WATCHER:
			var color := Color("80462b") if kind == Kind.DEER else tint
			_limb(base, mid, 2, 1.5, color)
			_limb(mid, tip, 1.6, 0.2, color)
			_limb(mid, _p(x + 5, side * 14, z + 15 * _horn), 1.4, 0.2, color)
			_limb(mid.lerp(tip, 0.48), _p(x - 16, side * 11, z + 15 * _horn), 1, 0.1, color)
		Kind.RAM:
			_oval(mid + Vector2.DOWN * 7, 8, 8, _accent)
			_oval(mid + Vector2.DOWN * 8, 4, 4, tint)
			_limb(mid, base + Vector2.DOWN * 7, 3.5, 1, _accent)
		Kind.STAG, Kind.GOAT, Kind.ORYX:
			if kind == Kind.GOAT:
				tip = mid + Vector2(-_forward.x * 2, -5)
			_gem(base, tip, 3.2, _accent)
			if kind == Kind.STAG or (kind == Kind.ORYX and _mark >= 2):
				_gem(mid, _p(x + 3, side * 14, z + 14), 2.9, Color("ffc1de"))


func _head(x: float, z: float, r: float) -> void:
	var side := _near()
	var reptile := kind in [Kind.CAIMAN, Kind.NEWT, Kind.AXOLOTL, Kind.WYVERN]
	var long_face := kind in [Kind.HORSE, Kind.BOAR, Kind.WATCHER, Kind.CAIMAN, Kind.ARMADILLO]
	var p := _p(x, 0, z)
	var reach := 13 if long_face else 8
	if kind == Kind.CAIMAN:
		reach = 19
	var nose := _p(x + reach, 0, z - (8 if long_face and not reptile else 3))
	var base := _p(x - 14, 0, z - (14 if kind in [Kind.HORSE, Kind.DEER, Kind.STAG, Kind.ORYX] else 5))
	_limb(base, p, r * 0.92, r * 0.68, tint)
	if kind == Kind.HORSE:
		for j in 5:
			var hair := base.lerp(p, j * 0.22) - Vector2(_forward.x * 6, 7)
			_oval(hair, 3.8, 3.8, _accent, false)
			_limb(hair, hair + Vector2(-_forward.x * 6, 10 + j % 2 * 3 + _flutter * 1.5), 3.8, 0.2, _accent)
	elif kind in [Kind.FOX, Kind.WOLF, Kind.DEER, Kind.GOAT, Kind.STAG]:
		_limb(p, base + Vector2(0, 9), r * 0.78, 0.6, CREAM)
	for ear_side in [-side, side]:
		var ear := _p(x - 3, ear_side * r * 0.7, z + r * 0.80)
		var height := 11.0
		if kind in [Kind.HARE, Kind.JACKALOPE]:
			height = 26.0
		if kind in [Kind.BEAR, Kind.CAPYBARA]:
			_oval(ear, 3.7, 3.7, tint)
			_dot(ear, 1, INK)
		elif kind == Kind.AXOLOTL:
			for i in 3:
				_limb(ear, _p(x - 9, ear_side * (12 + i * 2), z + 12 - i * 4 + sin(clock * 6.8 - i) * 1.8), 2, 0.4, _accent)
		elif not reptile and kind != Kind.WATCHER:
			var twitch := pow(maxf(0.0, sin(clock * 3.3 + ear_side)), 6.0)
			var flick := twitch * 4.0 + _air * 7.0 + _stride * sin(_phase + ear_side) * 1.5
			var tip := _p(x - 6.0 - flick, ear_side * (r + 2 + twitch * 2), z + r * 0.5 + height - flick * 0.4)
			_limb(ear, tip, 4.0, 0.4, tint)
			_limb(ear, tip.lerp(ear, 0.3), 2, 0.2, Color("dd9785"), false)
		_antlers(x - 3, z + 4, ear_side)
	_ball(p, r, r, r * 0.96, tint)
	if _forward.y < -0.86:
		return
	if kind in [Kind.WOLF, Kind.FOX]:
		_limb(p + Vector2(0, 2), p - Vector2(10 * _forward.x, -4), 4.0, 0.25, CREAM)
	if kind in [Kind.CAPYBARA, Kind.BEAR]:
		_oval(nose.lerp(p, 0.36), 6, 5, _accent)
	elif reptile:
		_limb(p + Vector2.DOWN * 2, nose + Vector2.DOWN * 2, r * 0.83, r * 0.54, INK)
	_limb(p, nose, r * 0.75, r * 0.43, tint, false)
	if kind == Kind.HORSE:
		_limb(p + Vector2.UP * 6, nose, 2.6, 1.1, CREAM, false)
		_limb(p + Vector2.UP * r, p + Vector2(-_forward.x * 4, -1), 3, 0.5, _accent)
	if reptile:
		_limb(p, nose, r * 0.85, r * 0.56, tint, false)
		_oval(nose, 3.5, 3, tint, false)
		if kind != Kind.AXOLOTL:
			for i in 3:
				_dot(p.lerp(nose, 0.43 + i * 0.22) + Vector2.DOWN * 3, 1, CREAM)
			if kind == Kind.CAIMAN:
				_dot(nose + Vector2.UP * 2, 1, INK)
	else:
		_oval(nose, 3.4, 2.5, Color("d2917d") if kind == Kind.BOAR else INK)
	if kind == Kind.BOAR:
		_limb(nose, nose + Vector2(5 * _forward.x, -6), 1.8, 0.3, CREAM)
	if kind != Kind.AXOLOTL:
		for s in [-side, side]:
			if (s == side or _forward.y > 0.78) and _forward.y > -0.85:
				_eye(_p(x + r * 0.38, s * r * 0.68, z + 2), 1.8, _accent if kind == Kind.WATCHER else INK)


func _carapace() -> void:
	var scorpion := kind == Kind.SCORPION
	var crab := kind == Kind.CRAB
	var z := 13 + _bob
	if scorpion:
		var joint := _p(-12, 0, z)
		var curl := _flutter * 3.3 + _stride * cos(_phase) * 1.5
		var index := 0
		for link in [Vector3(-24, 1, 17), Vector3(-29, 0, 29), Vector3(-24, 0, 40), Vector3(-12, 0, 44), Vector3(-3, 0, 39)]:
			index += 1
			var offset := index * 0.25 * curl
			var end := _p(link.x + offset, link.y + _breath * index, link.z + _bob - offset * 0.6)
			_limb(joint, end, 3, 3, tint)
			_oval(end, 4, 4, _accent)
			joint = end
		_gem(joint, _p(-1 + curl * 1.8 + _lunge * 9, 6 * _breath, 30 + _bob - curl - _lunge * 6), 3, INK)
	for side in [-1, 1]:
		for j in 4:
			var x := 9.0 - 6.0 * j
			var step := _step(side, j % 2 == 1, j * 0.055)
			var hinge := _p(x * 1.5, side * (18 + j % 2 * 3), z + (4 if crab else 11) + step.y * 0.64, step.x * 0.55)
			var foot := _p(x * 2.4, side * 28, step.y, step.x)
			_limb(_p(x, side * 6, z), hinge, 2.6, 1.7, tint)
			_limb(hinge, foot, 2.0, 0.15, tint)
			_oval(hinge, 2.5, 2.5, _accent)
	_ball(_p(-6, 0, z), 13, 12 if not crab else 16, 10, tint)
	_ball(_p(8, 0, z), 10, 10, 7, tint)
	if kind == Kind.SPIDER:
		for i in 3:
			_gem(_p(-4 - i * 4, 0, z + 7), _p(-6 - i * 5, 0, z + 14 + i % 2 * 4), 3.6, _accent)
	for side in [-1, 1]:
		if _forward.y > -0.85:
			_eye(_p(14, side * 4, z + 3), 2.0, GILT)
		if crab or scorpion:
			var snap := pow(maxf(0.0, sin(clock * 3.1 + side * 0.9)), 2.0)
			var reach := 3.5 * _lunge + 3.4 * snap + _stride * sin(_phase + side) * 2.8
			var claw := _p(20 + reach, side * 22, z + (4 if crab else 0) + reach)
			_limb(_p(5, side * 8, z), claw, 2.5, 3.5, tint)
			_oval(claw, 6.8, 5.5, tint)
			for tip in [-1, 1]:
				_limb(claw + Vector2(0, tip * 3), _p(33 + reach, side * (21 + tip * snap * 2.0), z + tip * (2 + snap * 4.8) + (5 if crab else 0) + reach), 3.1, 0.25, _accent)
		elif _forward.y > -0.85:
			_eye(_p(12, side * 8, z + 4), 1.6, GILT)
			_limb(_p(15, side * 5, z), _p(19, side * (3.0 + _flutter * 1.7), z - 7 + _flutter * 1.8), 2, 0.4, CREAM)

	if _forward.y < -0.45:
		_ball(_p(-6, 0, z), 13, 12 if not crab else 16, 10, tint)


# A borda da asa segue o pulso com atraso. Ao subir, recolhe a ponta.
func _wing_point(x: float, lateral: float, z: float, base: float) -> Vector2:
	var distal := clampf(absf(lateral) / 46.0, 0.0, 1.0)
	var beat := _beat - 0.94 * distal
	var amount := 0.85
	if kind == Kind.EAGLE:
		amount *= 1.0 - 0.82 * smoothstep(0.36, 0.95, sin(clock * 1.6))
	elif kind in [Kind.WYVERN, Kind.JACKALOPE]:
		amount *= 0.63 + _stride * 0.33
	var tilt := amount * sin(beat)
	if tilt < 0.0:
		tilt *= minf(1.0, (z + base + _lift - 2.5) / maxf(1.0, absf(lateral) * amount))
	var projected := lateral * cos(tilt) * (1.0 - maxf(0.0, cos(beat)) * 0.23 * distal)
	return _p(x + 3 * tilt * distal, projected, z + base + absf(lateral) * sin(tilt))


func _wing(side: int, x: float, z: float, factor: float) -> void:
	var hub := _p(x, side * 4, z)
	var elbow := _wing_point(x + 6, side * 19 * factor, z, 12 * factor)
	var wrist := _wing_point(x - 5, side * 33 * factor, z, 15 * factor)
	var color := _accent if kind == Kind.JACKALOPE else tint
	if kind in [Kind.BAT, Kind.WYVERN]:
		var tail := _p(x - 13, side * 3, z - 8)
		for i in 4:
			var tip := _wing_point(x - 19 + i * 7, side * (11 + i * 11) * factor, z, (i * 5 - 7) * factor)
			_canvas.draw_primitive(PackedVector2Array([elbow, tail, tip]), PackedColorArray([_accent.darkened(0.11 * i)]), PackedVector2Array())
			_limb(elbow, tip, 1.6, 0.3, tint)
			tail = tip
	else:
		for j in 8:
			var t := j / 7.0
			var root := elbow.lerp(wrist, t)
			var tip := _wing_point(x - 23 + t * 9, side * (11 + 36 * t) * factor, z, (11 * t - 6 + j % 2 * 2) * factor)
			_limb(root, tip, 4 * factor, 0.5, color if j % 2 == 0 else color.darkened(0.24))
	_limb(hub, elbow, 4.6, 3.4, color)
	_limb(elbow, wrist, 3.5, 1.1, color)


func _bird() -> void:
	var flying := kind in [Kind.BAT, Kind.EAGLE]
	var peacock := kind == Kind.PEACOCK
	var heron := kind == Kind.HERON
	var owl := kind == Kind.OWL
	var z := (27.0 if heron else 17.0) + _bob
	var side := _near()
	if flying:
		_lift = 21.0 - 3.7 * sin(_beat - 0.72) + 1.6 * _breath
		_wing(-side, 3, z, 1)
	for s in [-1, 1]:
		var step := _step(s, false)
		if flying:
			step = Vector2(-4.0 + sin(_beat - 0.9) * 1.5, 0.0)
		var foot := _p(2, s * 4, step.y + (9 if flying else 1), step.x)
		var hip := _p(0, s * 4, z - 1)
		if heron:
			var joint := _p(-2 - step.y * 0.3, s * 4, z * 0.52 + step.y * 0.66, step.x * 0.45)
			_limb(hip, joint, 1.8, 1.4, GILT)
			_limb(joint, foot, 1.4, 1, GILT)
		else:
			_limb(hip, foot, 1.8, 1, GILT)
		_limb(foot, foot + Vector2(4 * _forward.x, 1), 1, 0.5, GILT)
	if peacock:
		for i in range(-4, 5):
			var fan := pow(maxf(0.0, sin(clock * 1.46)), 2.0) * (1.0 - _stride)
			var tail := _p(-52 + absf(i) * 3 + fan * 8.0, i * (4.5 + fan * 3.5), 4 + absf(i) + fan * 21 + 2 * sin(clock * 3 + i * 0.46))
			var root := _p(-7, 0, z)
			_limb(root, tail, 4, 2, _accent if i % 2 == 0 else _accent.darkened(0.27))
			_oval(tail, 3.4, 3.3, GILT, false)
			_dot(tail, 1.8, tint)
	elif kind != Kind.BAT:
		for i in 5:
			_limb(_p(-5, 0, z), _p(-22, i * 4 - 8, z - 3), 3, 1.5, tint)
	_ball(_p(0, 0, z), 14, 9, 10, tint)
	var gaze := sin(clock * 2.9) * (1.0 - _stride)
	var hx := (6.0 if owl else 13.0) + _stride * sin(_phase * 2.0) * 1.8 + gaze * 2.2
	var hz := z + (21 if peacock or heron else 9) + _breath * 1.3
	if heron:
		hz -= 7.0 * pow(maxf(0.0, gaze), 3.0)
	var p := _p(hx, 0, hz)
	if flying:
		_wing(side, 3, z, 1)
	elif not owl:
		_oval(_p(-3, side * 6, z + 1), 9, 6.5, _accent if peacock else tint)
		if absf(_forward.x) > 0.1:
			for j in 3:
				_dot(_p(j * 4 - 7, side * 8, z + 2), 1, GILT if peacock else _accent)
	_limb(_p(6, 0, z), p, 6, 4, tint)
	if peacock:
		for i in [-1, 0, 1]:
			var crest := _p(hx - 2, i * 4, hz + 15)
			_limb(p, crest, 1, 0.4, INK)
			_dot(crest, 1.7, _accent)
	if owl or kind == Kind.BAT:
		for s in [-1, 1]:
			_limb(p + Vector2(s * 6, 0), p + Vector2(s * 11, -14), 4, 0.4, tint)
	_oval(p, 11 if owl else 7, 10 if owl else 7, tint)
	var beak := _p(hx + (17 if heron else 9), 0, hz - 4)
	if _forward.y > -0.85:
		_limb(p, beak, 3.2, 0.4, GILT if kind != Kind.BAT else _accent)
	if kind == Kind.EAGLE:
		_limb(p + Vector2.UP * 3, p + Vector2(-6 * _forward.x, -6), 3, 1.3, GILT)
	for s in [-side, side]:
		if _forward.y < -0.85:
			continue
		if owl:
			if s != side and _forward.y < 0.65:
				continue
			var eye := p + Vector2(_forward.x * 6 + _side.x * s * 4, 0)
			_oval(eye, 4.5, 5, CREAM, false)
			_eye(eye, 2.9, GILT)
		elif (s == side or _forward.y > 0.78) and _forward.y > -0.85:
			_eye(_p(hx + 3, s * 4.5, hz + 1.7), 1.7, GILT if kind == Kind.BAT else INK)


func _wisp() -> void:
	if kind == Kind.SLIME:
		var stretch := _breath * 0.09 + _air * 0.20 - (_stride - _air) * 0.19
		var p := _p(0, 0, 12 + _bob)
		_oval(_p(0, 0, 6), 20 * (1.0 - stretch), 8 * (1.0 + stretch), tint)
		_oval(p, 17 * (1.0 - stretch), 15 * (1.0 + stretch), tint, false)
		for i in 4:
			var spot := _p((-12 + i * 8) * (1.0 - stretch), 8, 4 + i % 2 * 4 + sin(clock * 4.2 + i))
			_oval(spot, 4, 4, _accent.darkened(0.4), false)
		for s in [-1, 1]:
			if _forward.y > -0.85 and (s == _near() or _forward.y > 0.7):
				_eye(_p(10, s * 6, 13 + _bob), 2.5, _accent)
		_disk(p + Vector2(-6, -8), Vector2(4, 2), Color("f4dcff"))
		_dot(p + Vector2(2, -10), 1.1, CREAM)
		return
	_lift = 10 + 3 * sin(clock * 2.8)
	var core := _p(0, 0, 32 + _bob)
	for i in 10:
		var d := Vector2.from_angle(TAU * i / 10.0 + _forward.angle() + 0.46 * _breath)
		var petal := core + Vector2(d.x * 17, 14 + d.y * 9)
		var end := petal + Vector2(d.x * 8 - 5 + _flutter * 2.7, 12 + sin(clock * 4.0 - i) * 3.0)
		var color := _accent if i % 3 == 0 else tint
		_limb(core, petal, 3, 6, color)
		_limb(petal, end, 6, 0.1, color)
	_oval(core, 7, 11, tint)
	_oval(core + Vector2.UP * 11, 7, 8, _accent)
	for side in [-1, 1]:
		if _forward.y > -0.85 and (side == _near() or _forward.y > 0.7):
			_dot(core + Vector2(_forward.x * 4 + _side.x * side * 3, -10), 1, INK)
		_flower(core + Vector2(side * 5, -19), 3)
		_limb(core, _p(4, side * 19, 32 + 4.5 * sin(clock * 3.3 + side)), 3, 0.2, _accent)
	if _forward.y > -0.85:
		_flower(core, 3)


func _golem() -> void:
	var z := 38 + _bob - _stride * cos(_phase * 2)
	var sway := sin(_phase) * _stride * 2.0
	for s in [-1, 1]:
		var step := _step(s, false)
		var foot := _p(0, s * 10, step.y + 4, step.x)
		var knee := _p(2.0 + step.y * 0.47, s * 9, z * 0.5 + step.y * 0.5, step.x * 0.5)
		_limb(_p(0, s * 7 + sway, z), knee, 8, 7, tint)
		_limb(knee, foot, 7, 6, tint)
		_oval(foot, 9, 6, tint)
	_ball(_p(0, 0, z), 15, 20, 20, tint)
	for s in [-1, 1]:
		var swing := -_step(s, false).x + (11.0 * _lunge if s == _near() else 0.0)
		var shoulder := _p(1 + swing * 0.15, s * 18 + sway, z + 5)
		var elbow := _p(-6 + swing * 0.52, s * 24 + sway, z - 9 + _breath)
		var hand := _p(9 + swing, s * 26, z - 22 + absf(swing) * 0.35 + 2 * _breath)
		_limb(shoulder, elbow, 10, 7, tint)
		_limb(elbow, hand, 7, 5.5, tint)
		_oval(hand, 9, 10, tint)
		_oval(shoulder, 11, 10, tint)
		for j in 3:
			_gem(shoulder + Vector2((j - 1) * 4, -4), shoulder + Vector2((j - 1) * 9, -17 - j % 2 * 7), 4, _accent)
	var head := _p(10, 0, z + 10)
	_oval(head, 12, 10, tint)
	if _forward.y > -0.45:
		for side in [-1, 1]:
			if side == _near() or _forward.y > 0.7:
				_eye(_p(16, side * 5, z + 11), 2.4, _accent)
		_gem(head + Vector2.DOWN * 11, head + Vector2.DOWN * 25, 5, _accent)
	else:
		_ball(_p(-7, 0, z + 6), 12, 17, 14, tint)
		for j in 3:
			_gem(_p(-8, j * 6 - 6, z + 13), _p(-13, j * 9 - 9, z + 25), 4.0, _accent)
