extends Node2D
## Uma animação efêmera por lançamento, em coordenadas do mundo.
## Só recebe posições. Não retém alvos, não consulta terreno nem aplica dano.
enum School { BREAK, FIRE, ICE, STORM, NATURE, LIGHT, SHADOW, AETHER }
const FLIGHT := .15
const LIFE := .72
const INK := Color("281e39")
const WHITE := Color("fff9dd")
const ACCENTS := [
	Color("ffc978"), Color("ffd448"), Color("ecffff"), Color("bc90ff"),
	Color("eff578"), Color("fff2a6"), Color("df7cff"), Color("82ffed")
]

var _from: Vector2
var _to: Vector2
var _sites := PackedVector2Array()
var _school: int
var _shape: int
var _tone: Color
var _edge: Color
var _age := 0.0
var _heading: float


func cast(origin: Vector2, target: Vector2, spell: int, tiles: Array, tint: Color) -> void:
	_from = origin
	_to = target
	_heading = (target - origin).angle()
	_school = clampi(spell / 4, 0, School.AETHER)
	_shape = posmod(spell, 4)
	_tone = tint
	_edge = ACCENTS[_school]
	_age = 0.0
	z_index = 3
	_sites.clear()
	for site in tiles:
		if site != target:
			_sites.append(site)
	queue_redraw()


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	if _age < FLIGHT * 1.8:
		_trail()
	if _age < FLIGHT:
		return
	var phase := (_age - FLIGHT) / (LIFE - FLIGHT)
	var spread := 1. - (1. - phase) * (1. - phase)
	var r := 12. + spread * (25 + 4 * _shape)
	modulate.a = 1. - smoothstep(.45, 1., phase)
	for p in _sites:
		var delay := minf(.25, _to.distance_to(p) / 640.)
		if phase >= delay:
			_aftershock(p, (phase - delay) / (1. - delay))
	# Dois arcos interrompidos projetam a marca no chão.
	var angle := phase * 2. + _shape * PI / 4.
	_arc(_to, r, .54, angle, PI * .83, Color(_tone, .84))
	_arc(_to, r, .54, angle + PI, PI * .83, Color(_tone, .84))
	draw_circle(_to, 16. + 12. * sin(phase * PI), Color(_tone, .22))
	match _school:
		School.BREAK: _fracture(r, phase)
		School.FIRE: _flames(phase)
		School.ICE: _frost(r, phase)
		School.STORM: _bolt(phase)
		School.NATURE: _leaves(r, phase)
		School.LIGHT: _dawn(r, phase)
		School.SHADOW: _eclipse(r, phase)
		School.AETHER: _orbit(r, phase)
	if phase < .36:
		_star(_to, 14. * (1. - phase / .36), WHITE)
	for i in 9 + _shape:
		var v := Vector2.from_angle(i * 2.4 + _shape) * r * (1. + i % 3 * .18)
		v.y = v.y * .62 - phase * (18 + i % 5 * 5)
		_dot(_to + v, 2 + i % 3, _edge if i % 2 == 0 else _tone)


func _dot(p: Vector2, width: int, c: Color) -> void:
	draw_rect(Rect2((p - Vector2.ONE * (width / 2)).round(), Vector2.ONE * width), c)


func _star(p: Vector2, r: float, c: Color) -> void:
	r = ceilf(r)
	p = p.round()
	draw_rect(Rect2(p.x - 1, p.y - r, 2, r * 2), c)
	draw_rect(Rect2(p.x - r, p.y - 1, r * 2, 2), c)
	_dot(p, 4, WHITE)


func _arc(p: Vector2, r: float, squash: float, start: float, extent: float, c: Color) -> void:
	var points := PackedVector2Array()
	for i in 13:
		var v := Vector2.from_angle(start + extent * i / 12.) * r
		points.append((p + Vector2(v.x, v.y * squash)).round())
	draw_polyline(points, c, 2.)
	_dot(points[12], 3, WHITE)


func _trail() -> void:
	var end := _age / FLIGHT
	var h := minf(_from.distance_to(_to) * .24, 44.)
	for i in 12:
		var u := end - i * .07
		if u < 0. or u > 1.:
			continue
		var p := _from.lerp(_to, u) + Vector2.UP * h * sin(u * PI)
		var fade := 1. - i / 12.
		draw_circle(p, 11. * fade, Color(_tone, .26))
		_dot(p, 8 - i / 2, _tone)
		if not i:
			_star(p, 8., WHITE)
		elif i % 2 == 0:
			_dot(p + Vector2.DOWN * sin(i * 3.8 + _shape) * 10., 3, _edge)


func _aftershock(p: Vector2, u: float) -> void:
	var r := 6. + 15. * sin(u * PI * .6)
	draw_circle(p, r, Color(_tone, .18))
	_arc(p, r, .55, u * PI, TAU * .87, _tone)
	if _school == School.STORM and _shape == 1 and u < .6:
		var bend := (p - _to).orthogonal().normalized() * 9.
		var arc := PackedVector2Array([_to, _to.lerp(p, .33) + bend, _to.lerp(p, .6) - bend, p])
		draw_polyline(arc, _tone, 4.)
		draw_polyline(arc, WHITE, 2.)
	_star(p + Vector2.UP * u * 23., 5. * (1. - u), _edge)


func _fracture(r: float, u: float) -> void:
	var chips := 6 if _shape == 2 else 4 + _shape
	for i in chips:
		var angle := _heading + i * TAU / chips
		if _shape == 0 or _shape == 3:
			angle = _heading + (PI if i % 2 else 0.) + sin(i * 2.7) * .45
		var d := Vector2.from_angle(angle) * Vector2(1., .68)
		var p := _to + r * d
		var kink := p.lerp(_to, .5) + d.orthogonal() * 5.
		var crack := PackedVector2Array([_to, kink, p - d * 6., p + d.orthogonal() * 5.])
		draw_polyline(crack, INK, 5.)
		draw_polyline(crack, _edge, 2.)
		p.y -= (23 + i % 3 * 9) * 4. * u * (1. - u)
		if _shape == 2:
			draw_line(p, p + d * 14., Color("ab6439"), 6.)
			draw_line(p, p + d * 14., _edge, 2.)
		else:
			_dot(p, 8, INK)
			_dot(p + Vector2.UP, 6, _tone)
			_dot(p - Vector2(2, 3), 3, _edge)


func _flames(u: float) -> void:
	var count := 3 + _shape
	for i in count:
		var d := (i + .5) / count - .5
		var p := _to + Vector2(d * (26. if _shape == 0 else 56.), sin(i * 4.2) * 7.)
		if _shape == 2:
			p = _to + Vector2.from_angle(_heading + d * 1.4) * 45. * u
		var height := (5 + i % 3) * sin(PI * (.12 + .82 * u))
		for j in ceili(height):
			var q := p + Vector2(sin(j * .8 + u * 8. + i) * (j + 1), -j * 7.)
			var w := maxi(2, 15 - j * 2)
			_dot(q, w, _tone)
			if _shape == 3 and j > 3:
				_dot(q + Vector2.UP * 6., w - 1, INK)
			else:
				_dot(q + Vector2.UP * 2., w - 1, _edge if j > 0 else WHITE)


func _frost(r: float, u: float) -> void:
	var count := 1 if _shape == 0 else 4 + _shape
	for i in count:
		var v := Vector2.from_angle(i * TAU / count + .25) if count > 1 else Vector2.UP
		var p := _to + v * r * Vector2(.57, .34)
		var h := 56 if count == 1 else 22 + i % 3 * 10
		var tip := p + Vector2(v.x * r * .35, -h * sin((.15 + u * .8) * PI))
		var mid := (p + tip) * .5
		draw_colored_polygon(PackedVector2Array([p, mid + Vector2.LEFT * 7., tip, mid + Vector2.RIGHT * 7.]), _tone)
		draw_line(p, tip, _edge, 3.)
		if i % 2 == 0:
			_star(tip, 4., WHITE)


func _bolt(u: float) -> void:
	if _shape == 2:
		for i in 4:
			_arc(_to + Vector2.UP * i * 11., 13. + i * 8., .45, u * 9. + i, 4.5, _tone)
		return
	var origin := _to + Vector2(12, -110)
	for i in (3 if _shape == 3 else 1):
		var path := PackedVector2Array([origin])
		for j in range(1, 8):
			var side := sin(j * j * 1.9 + i * 7. + floorf(u * 6.))
			path.append(origin.lerp(_to, j / 8.) + Vector2.RIGHT * side * (16 + i * 4))
		path.append(_to)
		draw_polyline(path, Color(_edge, .42), 8.)
		draw_polyline(path, _tone, 4.)
		draw_polyline(path, _tone if i else WHITE, 2.)


func _leaves(r: float, u: float) -> void:
	for i in 3 + _shape:
		var p := _to
		var angle := (i * TAU / (3 + _shape)) if _shape != 2 else _heading + i * .12
		for j in 6:
			var q := _to + Vector2.from_angle(angle + .33 * j + u * 3.) * r * (j + 1) / 7.
			q.y -= j * u * 8.
			draw_line(p, q, _tone, 3.)
			if j % 2:
				_dot(q, 7, _tone)
				_dot(q - Vector2(2, 2), 4, _edge)
			p = q
		if _shape == 1:
			_dot(p, 10, Color("f389bf"))
		_star(p, 5., _edge)


func _dawn(r: float, u: float) -> void:
	var rays := 4 + _shape * 3
	for i in rays:
		var d := Vector2.from_angle(u * 1.5 + i * TAU / rays)
		draw_line(_to + d * 9., _to + d * r * (1.4 if i % 2 == 0 else .8), _edge, 3.)
	var p := _to + Vector2.UP * u * 46.
	_arc(p, 19., .42, 0., TAU, _tone)
	_star(p, 13., WHITE)


func _eclipse(r: float, u: float) -> void:
	var p := _to + Vector2.UP * 21.
	if _shape == 0:
		p = p.lerp(_from, u * u)
	draw_circle(p, 16., _edge)
	draw_circle(p + Vector2(7 - _shape * 2, -2), 14., INK)
	for i in 3:
		_arc(p, r * (1. - u * .6), 1., TAU * i / 3. - u * 5., PI * .44, _tone)


func _orbit(r: float, u: float) -> void:
	for i in 3:
		var angle := i * PI / 3. + u * 1.5
		if _shape == 0:
			angle = _heading + PI / 2.
			draw_set_transform(_from.lerp(_to, .3 * (i + 1)), angle)
		elif _shape == 1:
			draw_set_transform(_to.lerp(_from, u * .6), angle)
		else:
			draw_set_transform(_to, angle * (1. if _shape == 2 else -1.))
		_arc(Vector2.ZERO, r, .44, u * TAU + i, TAU * .91, _edge if i == 1 else _tone)
	draw_set_transform(Vector2.ZERO)
	_star(_to, 8., WHITE)
