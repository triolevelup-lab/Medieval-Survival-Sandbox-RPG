extends Node2D
## Humano de Bruma. Coordenadas em pixels locais, com o chão em (0, 0).
## O menu e o mundo partilham o corte das peças, os materiais e o esqueleto.

const BODIES = ["Masculino", "Feminino"]
const HAIR = ["Mechas soltas", "Franja lateral", "Rente à nuca", "Ondas longas", "Rabo de cavalo", "Tranças", "Coque alto", "Cachos", "Moicano", "Liso comprido", "Curto espetado", "Sem cabelo"]
const GLASSES = ["Sem óculos", "Redondos", "Retangulares", "Dourados", "Monóculo"]
const TOPS = ["Túnica do vale", "Camisa de linho", "Colete de feira", "Casaco do norte", "Blusa de renda", "Manto de viagem", "Gibão de corte", "Camisa de laços", "Faixa do vento", "Capa de romeiro", "Bata de ervas", "Túnica de escriba", "Colete de couro", "Blusa de verão", "Camisa de convés", "Manto das estrelas", "Jaleco de botica", "Corpete de festa", "Casaca de gala", "Tecido de açafrão"]
const BOTTOMS = ["Calça de viagem", "Calça de linho", "Calça de montaria", "Bombacha", "Calções de feira", "Calça de faixas", "Calça de corte", "Calça de convés", "Calça de botica", "Calções bordados", "Calça do norte", "Calça de remendos", "Saia de pregas", "Saia de linho", "Saia de festa", "Saia do vale", "Saia de renda", "Saia de viagem", "Saia de pétalas", "Saia de corte"]
const SKINS = [Color("fbd9bf"), Color("f3b789"), Color("df966d"), Color("bd7452"), Color("965738"), Color("714031"), Color("512f2d")]
const HAIR_COLORS = [Color("663b32"), Color("352635"), Color("9a5434"), Color("c36135"), Color("daa248"), Color("f1d69d"), Color("a8a6a6"), Color("ece3db"), Color("863b54"), Color("483965"), Color("273a4c"), Color("346763")]
const EYES = [Color("379598"), Color("619752"), Color("518dd7"), Color("ab6336"), Color("daa444"), Color("884c98"), Color("53424c"), Color("9faebb")]
const FABRICS = [Color("248988"), Color("365487"), Color("9f3b4b"), Color("755599"), Color("397052"), Color("95a851"), Color("d09438"), Color("c56b38"), Color("904f37"), Color("584156"), Color("393b4d"), Color("88736e"), Color("e3d7b3"), Color("ae6576"), Color("668fba"), Color("81c2b0")]
const INK = Color("211b2d")
const FLAX = Color("f3dbad")
const GOLD = Color("edaf4f")
const GLOW = Color("fff0a2")
const BOOT = Color("6d3d32")
const STRAP = Color("985337")
const SOLE = Color("392436")
const CUFF = Color("bb7341")
# Comprimento das mangas, volume no ombro e extensão além do cinto.
const SLEEVES = [14, 9, 20, 22, 12, 20, 21, 16, 5, 23, 11, 24, 4, 0, 12, 24, 17, 8, 21, 0]
const PUFF = [0, 1, 1, 1, 2, 1, 2, 0, 0, 2, 2, 0, 0, 0, 0, 0, 0, 2, 1, 0]
const HEMS = [5, 1, 2, 9, 1, 6, 4, 0, 3, 7, 5, 9, 2, 2, 1, 10, 7, 0, 4, 5]
const SKIRT_LENGTH = [14, 22, 29, 18, 24, 16, 21, 32]
const SKIRT_WIDTH = [4, 4, 9, 6, 7, 3, 8, 6]

static func defaults() -> Dictionary:
	return {"classic":1, "body":0, "height":100, "weight":100, "skin":1, "hair":0, "hair_color":0,
		"eyes":0, "glasses":0, "top":0, "top_color":0, "bottom":0, "bottom_color":1}

const Shield = preload("res://bruma/escudo.gd")
const Gesture = preload("res://bruma/gesto.gd")
const Book = preload("res://bruma/grimorio.gd")
var original
var _shield: Shield
var _weapon := ""
var _held: Gesture
var _working := false
var swimming := false
var look := defaults()
var angle := 0.0
var clock := 0.0
var stride := 0.0
var motion := 0.0
var seated := false:
	set(value):
		seated = value
		if original: original.visible = not seated and look.classic == 1
		_update_equipment(0.)
		queue_redraw()
var _seat := Vector2.ZERO
var _seat_heading := 0.0
var _stroke := 0.0
var _run := 0.0
var _elbow := 0.0
var _elapsed := 0.0
var _hz := 1.0
var _bulk := 1.0
var _front := 1.0
var _side := 0.0
var _hip := 4.0
var _shoulder := 7.0
var _bob := 0.0
var _sway := 0.0
var _top := 0
var _bottom := 0
var _style := 0
var _cloth: Array[Color]
var _pants: Array[Color]
var _flesh: Array[Color]
var _hair: Array[Color]
var _shirt := _dyes(FLAX)
var _boot := _dyes(BOOT)
var _belt := _dyes(STRAP)

func _ready() -> void:
	setup(look)

func setup(values: Dictionary) -> void:
	look = defaults()
	for key in look:
		look[key] = int(values.get(key, look[key]))
	for pair in [["skin", SKINS], ["hair", HAIR], ["hair_color", HAIR_COLORS], ["eyes", EYES],
			["glasses", GLASSES], ["top", TOPS], ["bottom", BOTTOMS], ["body", BODIES],
			["top_color", FABRICS], ["bottom_color", FABRICS]]:
		look[pair[0]] = clampi(look[pair[0]], 0, pair[1].size() - 1)
	look.classic = clampi(look.classic, 0, 1)
	if look.classic and not original:
		original = preload("protagonista.gd").new()
		add_child(original)
		original.set_weapon(_weapon)
		if _shield: move_child(_shield,-1)
	if original:
		original.visible = look.classic == 1 and not seated
		if original.visible: original.update_pose(0., angle, 0., swimming, false)
	_hz = clampf(look.height * 0.01, 0.85, 1.15)
	_bulk = clampf(look.weight * 0.01, 0.75, 1.35)
	_top = look.top
	_bottom = look.bottom
	_style = look.hair
	_cloth = _dyes(FABRICS[look.top_color])
	var trouser: Color = FABRICS[look.bottom_color]
	_pants = _dyes(trouser.lerp(INK, 0.18))
	_flesh = _dyes(SKINS[look.skin])
	_hair = _dyes(HAIR_COLORS[look.hair_color])
	_refresh_hand()
	_update_equipment(0.)
	queue_redraw()

## A montagem não altera a origem de colisão nem o movimento no mapa.
func sync_mount(offset: Vector2, heading: Vector2) -> void:
	_seat = offset
	_seat_heading = atan2(heading.x, heading.y)
	queue_redraw()

func set_shield(item_id: String, guarding: bool) -> void:
	if not _shield:
		if item_id == "": return
		_shield = Shield.new()
		add_child(_shield)
	_shield.equip(item_id,guarding)
	_update_equipment(0.)

func set_weapon(item_id: String) -> void:
	if not Book.equipment(item_id) or Book.number(item_id)%12 > 5: item_id = ""
	if _weapon == item_id: return
	_weapon = item_id
	if original: original.set_weapon(_weapon)
	_refresh_hand()
	queue_redraw()

func _refresh_hand() -> void:
	_working = false
	if look.classic or _weapon == "":
		if _held: _held.prepare("gesture", "", false)
		return
	_prepare_hand("attack",_weapon)

func _prepare_hand(what: String, id: String) -> void:
	if not _held:
		_held = Gesture.new()
		add_child(_held)
	_held.prepare(what,id,false)

func _update_equipment(delta: float) -> void:
	var on_foot := not seated and not swimming
	if _held:
		_held.visible = on_foot and not look.classic and _held.kind >= 0
	if _shield:
		_shield.visible = _shield.item != "" and on_foot and (not look.classic or original.depth == 0.)
		if _shield.visible:
			_shield.pose(delta,angle,original if look.classic else null,_hz,motion,stride)

func strike(direction: Vector2, what := "attack", equipment := "") -> void:
	if not direction.is_zero_approx():
		angle = atan2(direction.x, direction.y)
	_stroke = 0.35
	if what == "attack" and equipment == "": equipment = _weapon
	if original and original.visible and not swimming:
		original.swing(what, angle, equipment)
	elif not look.classic and not seated and not swimming:
		_prepare_hand(what,equipment)
		_working = true
	queue_redraw()

func tick(delta: float, velocity: Vector2, spin: bool = false) -> void:
	clock += delta
	_elapsed += delta
	_stroke = maxf(0.0, _stroke - delta)
	var speed := velocity.length()
	var old_angle := angle
	if spin:
		angle = wrapf(angle + delta * 0.78, -PI, PI)
	elif speed > 0.01 and _stroke < 0.18:
		angle = lerp_angle(angle, atan2(velocity.x, velocity.y), 1.0 - exp(-18.0 * delta))
	if original and original.visible:
		original.update_pose(delta, angle, speed, swimming, _stroke > 0.)
		_update_equipment(delta)
		return
	if _working and _stroke == 0.:
		_refresh_hand()
		queue_redraw()
	_update_equipment(delta)
	motion = move_toward(motion, 1.0 if speed > 0.01 else 0.0, delta * 6.0)
	_run = move_toward(_run, smoothstep(145.0, 290.0, speed), delta * 5.0)
	if motion > 0.0:
		var pace := clampf(speed * PI / (24.0 + _run * 11.0), 4.0, 23.0)
		stride = wrapf(stride + delta * pace, 0.0, TAU)
	var active := motion > 0.0 or _stroke > 0.0 or not is_equal_approx(angle, old_angle)
	if _elapsed >= (0.033 if active else 0.10):
		_elapsed = 0.0
		queue_redraw()

func _dyes(c: Color) -> Array[Color]:
	return [INK.lerp(c, 0.10), INK.lerp(c, 0.47), INK.lerp(c, 0.75), c,
		c.lerp(Color("fff1bd"), 0.29), c.lerp(Color("fff1dc"), 0.57)]

# Faixas inteiras preservam o desenho das bordas inclusive na ampliação do editor.
func _span(x0: float, x1: float, y: float, color: Color) -> void:
	var iy := _height(y)
	var next := _height(y + 1.0)
	if next > iy:
		draw_rect(Rect2(roundi(x0), iy, maxi(1, roundi(x1) - roundi(x0) + 1), next - iy), color)

# Não retirar linhas dos olhos, do cabelo nem da fivela ao encurtar a estatura.
func _height(y: float) -> int:
	var extra := roundf((_hz - 1.0) * 76.0)
	var fraction := 1.0
	if y >= 38.0:
		fraction = (76.0 - y) / 38.0 * 0.75
	elif y > 21.0:
		fraction = 1.0 - clampf((y - 21.0) / 12.0, 0.0, 1.0) * 0.25
	return roundi(y - 76.0 - extra * fraction) + (roundi(extra * 0.73) if seated else 0)

func _dot(x: float, y: float, color: Color) -> void:
	_span(x, x, y, color)

func _stitch(x: float, y: float, x2: float, y2: float, c: Color) -> void:
	var n := maxi(1, ceili(maxf(absf(x2 - x), absf(y2 - y))))
	for i in n + 1:
		var f := float(i) / n
		_dot(lerpf(x, x2, f), lerpf(y, y2, f), c)

func _round_part(x: float, y: float, r: float, colors: Array[Color], shade: int = 0) -> void:
	var l := roundi(x - r)
	var h := roundi(x + r)
	_span(l, h, y, colors[0])
	if h - l < 2:
		return
	_span(l + 1, h - 1, y, colors[1 + shade])
	if h - l >= 4:
		_span(l + 1, h - 2, y, colors[3 - shade])
		if h - l >= 6:
			_dot(l + 2, y, colors[4 - shade])
			_dot(h - 2, y, colors[2])

func _x(lateral: float, forward: float) -> float:
	return lateral * _front + forward * _side

func _draw() -> void:
	if original and look.classic:
		if seated: original.ride(self, _seat + Vector2(0, -37), _seat_heading)
		return
	if seated:
		draw_set_transform(_seat)
	_side = sin(_seat_heading if seated else angle)
	_front = cos(_seat_heading if seated else angle)
	_hip = (3.55 + 0.38 * look.body) * _bulk
	_shoulder = (7.05 - look.body) * _bulk
	_bob = roundf(-motion * (0.6 + 1.3 * cos(2.0 * stride)) + sin(clock * 2.8) * 0.55 * (1.0 - motion))
	_sway = 0.8 * motion * sin(stride) * _front
	if seated:
		_bob = roundf(0.52 * sin(clock * 2.8))
		_sway = 1.0 * _side
	else:
		_bob -= _run * cos(2.0 * stride)
		_sway += _side * _run * 2.5
	_elbow = smoothstep(0.0, 0.24, _stroke) * (1.0 - smoothstep(0.25, 0.39, _stroke))
	_sway += _elbow * _side * 2.5
	var far := 1 if _side > 0.0 else -1
	var near := -far
	if absf(_front) > 0.65 and motion > 0.25 and absf(_side) < 0.25:
		far = -1 if sin(stride) * _front > 0.0 else 1
		near = -far
	if _top in [5, 9, 15] and _front > -0.4:
		_cape()
	if _front >= -0.25:
		_back_hair()
	_arm(far, true)
	if seated:
		if absf(_side) < 0.66:
			_sitting_leg(far)
		_sitting_leg(near)
	else:
		_leg(far, true)
		_leg(near, false)
	if _bottom >= 12:
		_skirt()
	var raised := seated or _elbow > 0.01
	if (absf(_side) < 0.45 and not raised) or (raised and _front < -0.6):
		_arm(near, false)
	_torso()
	if _top in [5, 9, 15] and _front <= -0.4:
		_cape()
	if (absf(_side) >= 0.45 and not raised) or (raised and _front >= -0.6):
		_arm(near, false)
	_head()
	if _front < -0.25:
		_back_hair()

func _leg(s: int, far: bool) -> void:
	# No apoio o pé recua, na passagem o joelho sobe e leva o pé à frente.
	var wave := sin(stride)
	var swing := s * lerpf(wave, asin(wave) * 2.0 / PI, 0.68) * motion
	var lift := maxf(0.0, s * cos(stride)) * motion
	var rest := s * (1.0 - motion)
	var ankle := _x(s * (_hip + 1.45), (12.0 + _run * 5.5) * swing + rest * 2.55 - lift * _run * 6.0)
	var knee := _x(s * (_hip + 0.65), 6.5 * swing + (4.5 + 4.0 * _run) * lift + rest * 1.45 + 0.75)
	var root := _x(s * _hip, 0.0)
	var hip_y := 35 + roundi(_bob * 0.5)
	var floor_y := 75 - roundi((5.0 + _run * 10.0) * lift + maxf(0.0, s * _side * 1.8 - swing * _front * 2.0))
	var knee_y := 56 - roundi(lift * (3.0 + _run * 4.0))
	if _run > 0.26 and lift > 0.60:
		knee_y = mini(knee_y, floor_y - 13)
	var cuff_y := floor_y - (15 if _bottom in [2, 5, 10] else 11)
	var shade := int(far and absf(_side) > 0.4)
	for y in range(hip_y, floor_y + 1):
		var f := clampf(float(y - hip_y) / (knee_y - hip_y), 0.0, 1.0)
		var t := clampf(float(y - knee_y) / (floor_y - knee_y), 0.0, 1.0)
		var x := lerpf(lerpf(root, knee, f), ankle, t)
		var shin := maxf(0.0, sin(t * TAU)) * 0.55
		var w := (3.85 - 1.10 * f + shin) * _bulk + absf(_side) * (1.5 - 0.7 * f)
		if y >= cuff_y:
			var tip := clampf(float(y - floor_y + 5) / 2.0, 0.0, 1.0)
			x += (_side * 2.1 + s * 0.85 * _front) * tip
			w = 2.75 * _bulk + tip * (0.85 + 1.85 * absf(_side))
			w += 0.75 if y < cuff_y + 3 else 0.0
			if y == floor_y:
				_span(x - w + 0.6, x + w - 0.6, y, INK)
			elif y == floor_y - 1 or y == cuff_y:
				_span(x - w, x + w, y, SOLE)
			else:
				_round_part(x, y, w, _boot, shade)
				if y == cuff_y + 1 or y == floor_y - 5:
					_span(x - w + 1, x + w - 1, y, CUFF if not shade else STRAP)
					_dot(x + s * _front * (w - 1), y, GOLD)
				elif y == floor_y - 3:
					_span(x - w * 0.5, x + w * 0.25, y, CUFF)
			continue
		var colors := _pants
		var rim := false
		var outside := s * _front
		match _bottom:
			1:
				w += 0.65
				rim = y >= cuff_y - 3
			2:
				w += 0.85 * sin(f * PI)
			3:
				w += 1.9 * sin((y - hip_y) * PI / (cuff_y - hip_y))
				rim = y == cuff_y - 2
			4, 9:
				var end := knee_y - (4 if _bottom == 4 else 0)
				if y > end:
					colors = _flesh if _bottom == 4 else _shirt
					w -= 0.3
				else:
					w += 1.0
					rim = y >= end - 1
			5:
				rim = (y + s) % 5 == 1 and y >= knee_y - 7
			6:
				w += 1.0 if f < 0.7 else -0.25
				rim = y == knee_y - 6
			7:
				w += 0.5 if y < knee_y else t * 2.8
				rim = y == cuff_y - 1
			8:
				w += 0.7 if y < knee_y - 5 else 0.0
			10:
				w += 0.8 if y < knee_y else 0.0
				rim = y >= cuff_y - 2
			12, 13, 14, 15, 16, 17, 18, 19:
				colors = _shirt if _bottom in [12, 14, 16, 18] else _pants
				w -= 0.35
		_round_part(x, y, w, colors, shade)
		if rim:
			_span(x - w + 1, x + w - 1, y, FLAX if _bottom in [1, 4, 10] else GOLD)
		elif _bottom in [0, 2, 6, 7] and y < cuff_y - 1:
			_dot(x + outside * (w - 1.0), y, _pants[1] if _bottom == 0 else CUFF)
			if y in [knee_y - 2, knee_y + 1, cuff_y - 2]:
				_span(x - 1, x + 1, y, _pants[2])
			elif y == knee_y - 1:
				_dot(x + outside, y, _pants[4])
		elif _bottom == 8 and y >= 43 and y < 50:
			_span(x - 1, x + 1, y, STRAP if y > 44 else BOOT)
			if y == 45:
				_dot(x, y, GOLD)
		elif _bottom == 11 and absi(y - knee_y - 2 * s) < 3:
			_span(x - 1, x + 1, y, _belt[3] if (y + s) % 3 else _belt[4])
		elif y in [knee_y - 2, knee_y, cuff_y - 3] and colors == _pants:
			_span(x - 1, x + 1, y, _pants[1])

func _sitting_leg(s: int) -> void:
	var seat := Vector2(_x(_hip * s, 0), 37)
	var knee := Vector2(_x(11.0 * s, 8.0), 46 + s * _side * -1.8)
	var foot := Vector2(_x(12.0 * s, 4.5), 58 + s * _side * -1.8)
	_segment(seat, knee, _pants, _bulk * 3.55)
	_segment(knee, foot, _boot, _bulk * 2.75)
	_segment(foot, foot + Vector2(_side * 4.5, 1), _boot, 2.55)
	_span(foot.x - 2.0, foot.x + 2.0, foot.y - 7, CUFF)
	_dot(foot.x + s, foot.y - 7, GOLD)

func _segment(a: Vector2, b: Vector2, palette: Array[Color], width: float) -> void:
	var n := maxi(1, ceili(a.distance_to(b)))
	var points := PackedVector2Array()
	for i in n + 1:
		points.append(a.lerp(b, float(i) / n).round())
	var r := maxi(2, roundi(width))
	for shell in [0, 1]:
		var size := r - int(shell)
		for p in points:
			for j in range(-size, size + 1):
				var half := size - (1 if absi(j) == size else 0)
				var tone := 0 if not shell else (2 if j == size else (4 if j < 0 else 3))
				_span(p.x - half, p.x + half, p.y + j, palette[tone])

func _skirt() -> void:
	var idx := _bottom - 12
	var start := 36 + roundi(_bob * 0.5)
	var length: int = SKIRT_LENGTH[idx]
	if seated:
		length = mini(length, 14)
	for j in length:
		var t := float(j) / length
		var y := start + j
		var w := _hip * (1.65 + 0.3 * absf(_front)) + float(SKIRT_WIDTH[idx]) * pow(t, 1.45)
		if seated:
			w += 2.0 * t
		else:
			w += t * absf(sin(stride)) * motion * absf(_side) * (length * 0.18)
		var x := _sway * (1.0 - t) + sin(clock * 2.4 + t * 2.0) * t * 0.7
		var l := roundi(x - w)
		var r := roundi(x + w)
		var hem := length - j - 1
		_span(l, r, y, _pants[0])
		if hem == 0:
			continue
		_span(l + 1, r - 1, y, _pants[2])
		var folds := 6 if idx in [0, 2, 6] else 4
		for i in folds:
			var a := lerpf(l + 1, r, float(i) / folds)
			var b := lerpf(l + 1, r, float(i + 1) / folds)
			_span(a, b - 2, y, _pants[3 if i < folds - 1 else 2])
			_dot(a, y, _pants[4] if i < folds - 1 else _pants[3])
			_dot(b - 1, y, _pants[1])
			if idx in [4, 6] and hem == 2 + (i % 2):
				_span(a, b - 2, y, FLAX if idx == 4 else _pants[5])
			if idx == 2 and hem in [4, 5]:
				_dot(a + 1, y, GOLD)
		if idx == 3:
			_dot(x + w * 0.6 * _front, y, STRAP)
		if idx == 5:
			_span(l + 1, x + w * (1.0 - t) - 1, y, _pants[2])
			_dot(x + w * (1.0 - t), y, GOLD)
		if hem == 1 or (idx in [2, 3, 7] and hem == 3):
			_span(l + 1, r - 1, y, GOLD if idx in [2, 3, 7] else _pants[4])

func _cape() -> void:
	var length := 28 if _top == 5 else (44 if _top == 15 else 36)
	for j in length:
		var t := float(j) / length
		var x := _x(0, -5 - 2 * t - 3 * motion * t) + _sway + t * sin(clock * 2.0)
		var w := (4 + 5 * absf(_front)) * _bulk * (0.85 + t * 0.4)
		var y := j + 19 + _bob
		if j == length - 1:
			_span(x - w, x + w, y, INK)
		else:
			_round_part(x, y, w, _cloth, 1)
			for side in [-1.0, 1.0]:
				_dot(x + float(side) * w * 0.65, y, _cloth[1])
			if j == length - 3:
				_span(x - w + 1, x + w - 1, y, GOLD if _top == 15 else _cloth[4])

func _grip(point: Vector2) -> void:
	if not _held or not _held.visible: return
	var side := -1. if _side < -.25 or (absf(_side) < .25 and _front >= 0.) else 1.
	var shaft := Vector2(side*.71,-.71)
	if _stroke > 0.:
		var t := 1. - _stroke/.35
		var tilt := lerpf(-.42,1.65 + .58*_front,smoothstep(.23,.6,t))
		tilt = lerpf(tilt,.79,smoothstep(.68,1.,t))
		shaft = Vector2(side*sin(tilt),-cos(tilt))
	_held.follow(Vector2(point.x,_height(point.y)),shaft,_front < -.55 or _side < -.55)

func _arm(s: int, far: bool) -> void:
	if seated or _run > 0.26 or (_elbow > 0.01 and s == -1):
		var arm := Vector2(_x(s * (_shoulder + 0.65), 0) + _sway, 22.0 + _bob)
		var joint := Vector2(_x(s * (_shoulder + 1.6), 4) + _sway, 32.0 + _bob)
		var fist := Vector2(_x(s * 3.7, 15), 31 + _bob)
		if not seated and (_elbow <= 0.01 or s != -1):
			var pump := -s * sin(stride) * motion
			joint = Vector2(_x(s * (_shoulder + 2.6), -3.2 + 7.2 * pump) + _sway, 32 + _bob - absf(pump) * 3)
			fist = Vector2(_x(s * (_shoulder + 2.25), 6.2 + 13.0 * pump) + _sway, 36.0 + _bob - pump * 7.4)
		elif not seated:
			joint = Vector2(_x(s * (_shoulder + 1.6), 13 * _elbow) + _sway, 32.0 + _bob - _elbow * 6.0)
			fist = Vector2(_x(s * (9 - _elbow * 6), 25 * _elbow) + _sway, 43 + _bob - _elbow * (17 - _front * 3))
		if s == -1: _grip(fist)
		var upper := _shirt if _top in [2, 12, 17] else _cloth
		var lower := _belt if _top in [0, 8, 12, 19] else _flesh
		_segment(arm, joint, upper if SLEEVES[_top] else _flesh, 2.85 * _bulk)
		_segment(joint, fist, upper if SLEEVES[_top] > 16 else lower, 2.15 * _bulk)
		for j in range(-2, 3):
			_round_part(fist.x, fist.y + j, 2.85 - absi(j) * 0.44, _flesh, int(far))
		return
	var swing := -s * sin(stride) * motion
	var a := _x(s * (_shoulder + 1.05), 0.2) + _sway
	var b := _x(s * (_shoulder + 3.2), -2.1 + 5.0 * swing) + _sway
	var c := _x(s * (_shoulder + 2.6), 1.8 + (11.0 + 4.0 * _run) * swing) + _sway
	var start := 19 + roundi(_bob)
	var length := 28 - roundi(swing * swing * 3.0 + maxf(0.0, swing * (2.0 + 7.0 * _run)))
	if s == -1: _grip(Vector2(c,start + length - 3))
	var sleeve: int = SLEEVES[_top]
	sleeve = mini(sleeve, length - 4)
	for j in length:
		var u := minf(1.0, float(j) / 12.0)
		var v := maxf(0.0, float(j - 12) / (length - 12))
		var x := lerpf(lerpf(a, b, u), c, v)
		var y := start + j
		var w := (2.35 - 0.45 * u) * _bulk
		var colors := _flesh
		if j < sleeve:
			colors = _shirt if _top in [2, 12, 17] else _cloth
			w += 0.65 + maxf(0, 1.0 - u * 1.4) * float(PUFF[_top])
			if _top in [9, 11, 15]:
				w += v * 1.7
		elif j >= length - 4:
			w += 0.4 if j < length - 1 else -0.55
		elif _top in [0, 8, 12, 19] and j >= length - 9:
			colors = _belt
			w += 0.4
		w -= maxf(0.0, 1.8 - j)
		if j == 0 or j == length - 1:
			_span(x - w, x + w, y, INK)
			continue
		_round_part(x, y, w, colors, int(far and absf(_side) > 0.35))
		if j < sleeve and j in [4, 5, 7] and _top != 14:
			_dot(x - 1.5 + j % 2, y, colors[4 if not far else 3])
		if j == sleeve - 1 or (j == sleeve - 3 and _top in [0, 3, 6, 9, 15]):
			_span(x - w + 1, x + w - 1, y, GOLD if _top in [0, 6, 9, 15] else FLAX)
		elif j < sleeve and _top == 14 and j % 4 < 2:
			_span(x - w + 1, x + w - 1, y, FLAX)
		elif j == length - 7 and colors == _belt:
			_dot(x, y, GOLD)
		elif j == length - 3:
			_dot(x + s * _front, y, _flesh[1])
			_dot(x - s * _front * w, y, _flesh[2])

func _torso() -> void:
	var y0 := 18 + roundi(_bob)
	var waist := 36 + roundi(_bob * 0.5)
	var n := waist - y0
	var end := waist + int(HEMS[_top])
	var sign_f := 1 if _front > 0.0 else -1
	for y in range(y0, end + 1):
		var j := y - y0
		var k := y - waist
		var t := clampf(float(j) / n, 0.0, 1.0)
		var x := _sway * (1.0 - t * 0.8)
		var breadth := lerpf(_shoulder + 0.65, (5.95 - look.body * 0.75) * _bulk, smoothstep(0.2, 0.9, t))
		breadth -= maxf(0.0, 3.0 - j * 1.6)
		var w := lerpf((4.9 + sin(t * PI) * 0.7) * _bulk, breadth, absf(_front))
		if _top in [3, 5, 9, 10, 15]:
			w += 0.75
		if k > 0:
			w += 1.1 + float(k) * 0.24
		var l := roundi(x - w)
		var r := roundi(x + w)
		var center := clampi(roundi(x + _side * (w - 1) * sign_f), l + 1, r - 1)
		if y == end and k > 0:
			_span(l, r, y, INK)
			continue
		_round_part(x, y, w, _cloth)
		if j > 4 and k < -2:
			if j >= 8:
				var fold := (j - 8.0) / n
				_span(l + 1, l + 1 + fold * 3.0, y, _cloth[2])
				_dot(l + 1 + fold * 3.0, y, _cloth[3])
				_span(r - 1 - fold * 3.5, r - 1, y, _cloth[1])
				_dot(r - 2 - fold * 3.5, y, _cloth[2])
			if k in [-4, -3]:
				_span(x - 2 + (k + 4), x + 1, y, _cloth[2])
			_dot(x - w * 0.5, y, _cloth[4] if j < 8 else _cloth[3])
			_dot(x + w * (0.54 + t * 0.08), y, _cloth[2])
			if _top == 14 and j % 4 < 2:
				_span(l + 1, r - 1, y, FLAX)
			if _top in [3, 17] and j > 9:
				_span(l + 1, r - 1, y, _belt[2])
				_dot(l + 2, y, STRAP)
		if k > 0:
			_dot(x - w * 0.48 - k * 0.2, y, _cloth[2])
			_dot(x + w * 0.59 + k * 0.1, y, _cloth[1])
		if _front > 0.0:
			var neck := maxf(0.0, 3.6 - j * 0.9)
			var facing := absf(_front)
			var panel := 0
			if _top in [2, 3, 6, 9, 11, 12, 16, 18]:
				panel = roundi((1.2 + maxf(0.0, 2.5 - 0.3 * j)) * facing)
				if _top in [2, 12]:
					panel += roundi(facing * 1.3)
				var pl := maxi(l + 1, center - panel)
				var pr := mini(r - 1, center + panel)
				_span(pl, pr, y, FLAX if _top in [2, 9, 12, 16] else _cloth[1])
				_dot(pl, y, CUFF if _top in [2, 12] else GOLD)
				_dot(pr, y, CUFF if _top in [2, 12] else GOLD)
				if j % 3 == 2 and j > 3:
					_dot(center, y, GOLD if _top in [6, 18] else BOOT)
			if _top in [4, 13, 17]:
				neck = maxf(0.0, 4.2 - j * 0.85) * 1.2
			if neck > 0 and _top not in [3, 5, 8, 9, 15]:
				var gw := roundi(neck * facing)
				var a := maxi(l + 1, center - gw)
				var b := mini(r - 1, center + gw)
				_span(a, b, y, _flesh[2])
				_dot(a, y, FLAX if _top in [1, 4, 7, 10, 13, 17] else GOLD)
				_dot(b, y, FLAX if _top in [1, 4, 7, 10, 13, 17] else GOLD)
			if _top in [7, 17] and j >= 5 and k < -1:
				var lace := float((j + 1) % 4 - 2) * facing
				_dot(center - lace, y, FLAX)
				_dot(center + lace, y, FLAX)
			if _top in [4, 10] and j in [5, 6, 7]:
				var scallop := (7 - j) * 2
				_dot(center - facing * scallop, y, FLAX)
				_dot(center + facing * scallop, y, FLAX)
			if _top in [6, 18] and j in [7, 10, 13]:
				_span(maxi(l + 1, center - 3), mini(r - 1, center + 3), y, GOLD)
			if _top == 15 and j in [6, 7, 8]:
				var sparkle := 1 if j == 7 else 0
				_span(center - sparkle, center + sparkle, y, GLOW)
		if _top in [0, 8, 11, 19] and k < -1:
			var cross_x := clampi(roundi(x + _x((t * 2 - 1) * (w - 2), (w - 2) * sign_f)), l + 1, r - 1)
			_span(cross_x - 1, cross_x + 1, y, SOLE if _top == 0 else _cloth[1])
			_dot(cross_x, y, STRAP if _top == 0 else FLAX)
			_dot(cross_x - 1, y, CUFF if _top == 0 else GOLD)
			if j == 8:
				_span(cross_x - 1, cross_x + 1, y, GOLD)
		if j <= 4 and _top in [3, 5, 8, 9, 15]:
			var band := _shirt if _top == 3 else (_belt if _top == 8 else _cloth)
			_round_part(x, y, w + 1 - 0.45 * j, band)
			if j == 4:
				_span(l + 1, r - 1, y, band[1])
			if j >= 3 and _front >= 0:
				_dot(center, y, GOLD)
		if k in [-2, -1, 0]:
			var tint := _cloth[1] if _top in [4, 8, 17, 19] else _belt[2]
			_span(l, r, y, tint if k == -1 else SOLE)
			if k == -1:
				_span(l + 1, x - 1, y, STRAP if _top != 19 else GOLD)
			if _front > 0.15:
				_span(center - 1, center + 1, y, GOLD)
				_dot(center, y, BOOT if k == -1 else GLOW)
			var pouch := roundi(x + _x(4.4 * _bulk, 3.0 * _bulk))
			if _top in [0, 2, 5, 10, 12, 16] and k == 0 and _front > -0.1:
				for i in 5:
					var half := 2 if i != 4 else 1
					_span(pouch - half, pouch + half, y - 2 + i, SOLE)
					if i in [1, 2, 3]:
						_span(pouch - 1, pouch + 1, y - 2 + i, CUFF if i == 1 else STRAP)
				_dot(pouch, y, GOLD)
		elif k >= 2 and y == end - 1:
			_span(l + 1, r - 1, y, GOLD if _top in [0, 6, 9, 11, 15] else _cloth[4])
	if _front < -0.2 and _top in [5, 9, 15]:
		for i in 9:
			var r := 5.5 - 0.53 * i
			_round_part(_sway - 3.0 * _side, y0 + i, r, _cloth, 1)

func _back_hair() -> void:
	if _style not in [3, 4, 5, 6, 9]:
		return
	var length := 19 if _style == 3 else 24
	if _style == 6:
		length = 8
	var x0 := _sway + _x(0, -6)
	var wave := sin(clock * 2.3) * 0.65 + sin(stride + 0.4) * motion * 1.5
	for j in length:
		var t := float(j) / length
		var x := x0 + (wave - 2.3 * _side) * t
		var y := 6 + j + _bob
		match _style:
			3, 9:
				var w := 4 + absf(_front) * 3.8 + t
				if _style == 3:
					w += sin(j * 0.82)
				w -= maxf(0.0, (t - 0.82) * 14.0)
				_round_part(x, y, w, _hair)
				_dot(x - w * 0.47, y, _hair[2])
				_dot(x + w * 0.42, y, _hair[1])
				if j == length - 1:
					_span(x - w, x + w, y, _hair[0])
			4:
				var w := 2.2 + sin(t * 4.3)
				_round_part(x - sin(t * 3.7) * _side * 2.0, y - 2, w, _hair)
				if j == 2:
					_span(x - 2, x + 2, y - 2, GOLD)
			5:
				for s in [-1.0, 1.0]:
					var a := x + _x(float(s) * (5 + sin(t * PI) * 2.5), 1.8)
					_round_part(a, y, 2.4 - t - (0.6 if j % 3 == 0 else 0.0), _hair)
					if j == 20:
						_span(a - 1, a + 1, y, GOLD)
			6:
				_round_part(x - 1.6 * _side, y - 6, 4.0 * sin((j + 0.6) * PI / 8.0), _hair)

func _head() -> void:
	var x := _sway + 0.9 * _side
	var y := _bob
	var radius := 7.1 + (_bulk - 1) * 0.6
	for j in range(15, 20):
		_round_part(x - _side, y + j, 2.95, _flesh, 1)
	for j in range(1, 18):
		var w := radius
		if j < 6:
			w -= 0.23 * (6 - j) * (6 - j)
		elif j > 12:
			w -= 0.18 * (j - 12) * (j - 12)
		var ox := x + _side * maxf(0.0, j - 12.0) * 0.32
		if _front < -0.45 and _style != 11:
			_round_part(ox, y + j, maxf(0.0, w), _hair)
		elif j == 17:
			_span(ox - w, ox + w, y + j, _flesh[0])
		else:
			_round_part(ox, y + j, maxf(0.0, w), _flesh)
			if j in [14, 15, 16] and w > 2.0:
				_span(ox - w + 1, ox + w - 1, y + j, _flesh[2 if j == 16 else 3])
	# A mecha cobre progressivamente a nuca conforme a cabeça vira.
	if _style != 11:
		for j in range(6, 17):
			var sign_side := 1.0 if _side > 0.0 else -1.0
			var edge := x - sign_side * (radius + 0.55 - maxf(0.0, j - 12) * 0.48)
			var depth := clampf(1.5 - 6.0 * (_front - 0.75), 0.5, 2.0 * radius)
			depth += (1.5 if _style in [3, 7, 9] else 0.0) - 0.5 * maxf(0.0, j - 12)
			var inner := edge + sign_side * depth
			if _front < -0.52:
				edge = x - radius + maxf(0, j - 12) * 0.42
				inner = x + radius - maxf(0, j - 12) * 0.42
			if depth > 0.3:
				_span(minf(edge, inner), maxf(edge, inner), y + j, _hair[1])
				_dot(edge, y + j, INK)
				_dot(inner, y + j, INK)
				if j < 14 and depth > 3.0:
					_span(minf(edge, inner) + 1.0, maxf(edge, inner) - 1.0, y + j, _hair[2 if j > 10 else 3])
	for s in [-1, 1]:
		if float(s) * _side > 0.35:
			continue
		var ear := x + _x(float(s) * radius, -0.85)
		for j in 4:
			_span(ear - 1, ear + 1, y + 10 + j, INK)
			if j in [1, 2]:
				_span(ear - 0.5, ear + 0.4, y + 10 + j, _flesh[3 if j == 1 else 2])
		if look.body == 1:
			_dot(ear, y + 14, GOLD)
	if _front >= -0.20:
		var nose := x + _side * 6.5
		if absf(_side) > 0.85:
			_dot(nose + _side * 1.2, y + 12, INK)
			_dot(nose, y + 12, _flesh[3])
		else:
			_dot(nose, y + 13, _flesh[2])
		_span(nose - 1, nose + 0.45, y + 15, _flesh[1])
		if absf(_side) < 0.65:
			_dot(nose + 1, y + 14, _flesh[2])
		var blink := fmod(clock + 0.3, 3.8) < 0.15
		for s in [-1, 1]:
			if float(s) * _side > 0.66:
				continue
			var eye := x + _x(float(s) * 3.0, 4.45)
			_eye(eye, y + 10, s, blink)
		if look.glasses in [1, 2, 3] and absf(_side) < 0.66:
			_span(nose - 1, nose + 1, y + 10, GOLD if look.glasses == 3 else INK)
	if _style != 11:
		_fringe(x, y, radius)

func _eye(x: float, y: float, s: int, blink: bool) -> void:
	var iris: Color = EYES[look.eyes]
	_span(x - 1, x + 1, y - 2, _hair[1])
	_span(x - 1, x + 1, y, INK)
	if look.body == 1:
		_dot(x + 2 * s, y - 1, INK)
	if not blink:
		_span(x - 1, x + 1, y + 1, Color("fff0cf"))
		_span(x - 1, x + 1, y + 2, Color("f8d6b5"))
		var pupil := x + roundf(0.7 * _side)
		_dot(pupil, y + 1, INK)
		_dot(pupil + s, y + 1, iris.lerp(INK, 0.42))
		_dot(pupil, y + 2, iris)
		_dot(pupil + s, y + 2, INK)
		_dot(x - s, y + 1, Color.WHITE)
	if look.body == 1:
		_dot(x + s, y + 3, _flesh[3].lerp(Color("d7766b"), 0.58))
	var glasses: int = look.glasses
	if not glasses or (glasses == 4 and s == -1):
		return
	var frame := GOLD if glasses >= 3 else INK
	var w := 2 if glasses == 2 else 1
	_span(x - w, x + w, y - 1, frame)
	_span(x - w, x + w, y + 3, frame)
	for j in 3:
		_dot(x - 2, y + j, frame)
		_dot(x + 2, y + j, frame)
	_dot(x - 1, y - 1, GLOW if glasses >= 3 else Color("87939d"))
	if absf(_side) >= 0.66 and glasses != 4:
		_stitch(x + s * 2, y, x + s * 5, y + 1, frame)
	if glasses == 4:
		_stitch(x + 2, y + 2, x + 2, y + 6, GOLD)

func _fringe(x: float, y: float, radius: float) -> void:
	var short := _style in [2, 8]
	var locks := 0 if short else 1
	for j in range(0, 10):
		var w := radius + locks - 0.25 * maxf(0.0, 5.0 - j) ** 2.0
		if _style == 7:
			w += 1.1 if j % 3 != 2 else 0.4
		if _style == 8:
			w *= 0.45 + 0.55 * absf(_side)
		var cx := x - (_side * 0.55)
		if j < 6 or _front < -0.40:
			if j == 0:
				_span(cx - w, cx + w, y, INK)
			else:
				_round_part(cx, y + j, w, _hair)
		if short and j >= 5:
			continue
		if j == 3:
			_span(cx - w + 2, cx - 2, y + j, _hair[4])
		if _style in [0, 7, 10] and j < 5:
			_dot(cx + w + 0.6, y + j + 1, INK)
	if short:
		return
	var cut := -2.0 if _style in [1, 9] else 0.0
	for i in range(-3, 4):
		var base := x + i * 2.05 + _side * 0.5
		var sweep := (float(i) - cut) * 0.45
		var finish := 6.0 + absf(i - cut * 0.5) * 0.72
		if _style == 0:
			finish += 2.5 if i in [-3, 3] else (2.0 if i == 0 else 0.0)
			sweep = -2.5 if i < 0 else 1.6
			if i == 0:
				sweep = -1.0
		elif _style == 1:
			finish = 8.0 - i * 0.85
			sweep -= 3.1
		elif _style in [3, 4, 5, 6, 9]:
			finish += 4.0 if absi(i) >= 3 else 0.0
		elif _style == 7:
			finish += 1.0 if i % 2 == 0 else 0.0
			sweep *= 0.6
		elif _style == 10:
			finish -= 1.5
			sweep *= 1.45
		if _front < -0.40:
			finish = 10 + i % 3
			sweep = -1.0 - i * 0.37
		var tip := clampf(base + sweep, x - radius - 1.5, x + radius + 1.5)
		_stitch(base, y + 3, tip, y + finish, _hair[2 if i % 2 else 1])
		_stitch(base - 1, y + 3, tip - 1, y + finish - 1, _hair[3])
		if i in [-3, -1, 2]:
			_stitch(base - 1, y + 3, tip - 1, y + 5, _hair[4])
		_dot(tip, y + finish, INK)
		if i in [-2, -1, 1]:
			_dot(base - 1, y + 3, _hair[4])
		if _style == 0 and i in [-2, 1]:
			_stitch(base + 1, y + 1, base + 3, y, _hair[1])
		if _style == 10:
			_stitch(base, y + 3, base + 2, y + (0 if i % 2 else 1), _hair[1])
