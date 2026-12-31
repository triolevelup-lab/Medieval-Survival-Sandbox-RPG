extends RefCounted
## O diagrama mostra uma magia de cada vez. Examinar ramos e trocar de
## escola não altera o caminho aprendido nem a magia em uso.
const UI = preload("ui.gd")
const Arc = preload("arcanos.gd")
var _spell := -1
var _node := 0


func open(hud) -> void:
	var p = hud.window("spells", "Artes arcanas")
	var s: Dictionary = hud.game.state
	var active := int(s.get("spell", -1))
	var free: bool = hud.game.meta.free
	if _spell < 0:
		_spell = maxi(0, active)
	var school := _spell / 4
	var hue: Color = Arc.HUES[school]
	var available := Arc.points(s)
	var points := "1 ponto arcano" if available == 1 else "%d pontos arcanos" % available
	UI.label(p, "Aprendizado livre" if free else points, 313, 14, 274, 30, 19, UI.GREEN, 1)
	UI.label(p, "Toque nas runas para explorar", 309, 44, 282, 24, 15, UI.FAINT, 1)
	UI.button(p, "Atlas", 621, 17, 161, 51, overview.bind(hud), false, 18)
	UI.label(p, "ESCOLAS", 32, 80, 191, 34, 15, UI.GOLD)
	for i in Arc.SCHOOLS.size():
		var b = UI.button(p, Arc.SCHOOLS[i], 30, 119 + i * 58, 194, 52, _inspect.bind(hud, i * 4, 0), school == i, 17)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		for state in ["normal", "hover", "pressed"]:
			b.get_theme_stylebox(state).content_margin_left = 51
		var badge := Rune.new()
		badge.symbol = i
		badge.hue = Arc.HUES[i]
		badge.focus_mode = Control.FOCUS_NONE
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UI.place(b, badge, 4, 4, 44, 44)
	for k in 4:
		var id := school * 4 + k
		var label: String = Arc.SPELLS[id]
		if id == active:
			label += "  ·  ativa"
		var b = UI.button(p, label, 244 + k % 2 * 356, 83 + (k / 2) * 58, 346, 51, _inspect.bind(hud, id, 0), id == _spell, 17)
		if Arc.has_node(s, id, 0) and id != _spell:
			b.add_theme_color_override("font_color", UI.GREEN)
	var sky := StarMap.new()
	sky.hue = hue
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.place(p, sky, 242, 200, 394, 382)
	for i in Arc.NODE.size():
		var learned := Arc.has_node(s, _spell, i)
		sky.known.append(learned)
		var spot := Rune.new()
		spot.symbol = school if i == 0 else 7 + i
		spot.hue = hue
		spot.learned = learned
		spot.selected = i == _node
		spot.unlocked = i == 0 or sky.known[Arc.parent(i)]
		spot.focus_mode = Control.FOCUS_NONE
		spot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		spot.pressed.connect(_inspect.bind(hud, _spell, i), CONNECT_DEFERRED)
		var point := sky.at(i)
		UI.place(sky, spot, point.x - 31, point.y - 31, 62, 62)
	_details(hud, p, s, active, free, hue, sky.known.count(true))


func _details(hud, p, s: Dictionary, active: int, free: bool, hue: Color, total: int) -> void:
	var info = UI.panel(p, 645, 205, 301, 372, "081c29", Color(hue, .48), 12)
	var status := "%d mana    ·    %d/%d talentos" % [Arc.energy(s, _spell), total, Arc.NODE.size()]
	UI.label(info, status, 13, 6, 275, 32, 16, hue, 1)
	_wrap(info, Arc.DESCS[_spell], 37, 61)
	var line := ColorRect.new()
	line.color = Color(hue, .38)
	UI.place(info, line, 23, 106, 255, 1)
	UI.label(info, Arc.NODE[_node], 12, 112, 277, 33, 23, UI.IVORY, 1, true)
	_wrap(info, Arc.hint(_spell, _node), 147, 47)
	var learned := Arc.has_node(s, _spell, _node)
	var ready := Arc.can_learn(s, _spell, _node, free)
	var action := "Aprender e usar" if free else "Aprender e usar · 1 ponto"
	var enabled := ready
	if hud.game.guest:
		action = "Só o anfitrião"
		enabled = false
	elif learned:
		enabled = active != _spell
		action = "Ativar magia" if enabled else "Magia ativa"
	elif not ready:
		var previous := Arc.parent(_node)
		action = "Requer " + Arc.NODE[previous] if previous >= 0 and not Arc.has_node(s, _spell, previous) else "Faltam pontos"
	var cb := _confirm.bind(hud, _spell, _node)
	UI.button(info, action, 13, 198, 275, 52, cb, enabled, 16).disabled = not enabled
	var current: String = Arc.SPELLS[active] if active >= 0 else "Magia padrão"
	UI.label(info, "Em uso · " + current, 9, 262, 283, 35, 16, UI.GREEN, 1)
	UI.button(info, "Usar magia padrão", 13, 306, 275, 51, _default.bind(hud), false, 17).disabled = active < 0 or hud.game.guest


func _wrap(info, txt: String, y: int, height: int) -> void:
	var label = UI.label(info, txt, 12, y, 277, height, 15, UI.FAINT, 1)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _inspect(hud, spell: int, node: int) -> void:
	if hud.menu != "spells":
		return
	_spell = spell
	_node = node
	open(hud)


func _confirm(hud, spell: int, node: int) -> void:
	if hud.menu != "spells" or hud.game.guest or spell != _spell or node != _node:
		return
	var s: Dictionary = hud.game.state
	if Arc.has_node(s, spell, node):
		if s.get("spell", -1) == spell:
			return
		s.spell = spell
	elif not Arc.learn(s, spell, node, hud.game.meta.free):
		return
	hud.game.changed()
	open(hud)


func _default(hud) -> void:
	if hud.menu != "spells" or hud.game.guest or hud.game.state.get("spell", -1) < 0:
		return
	hud.game.state.spell = -1
	hud.game.changed()
	open(hud)


class StarMap extends Control:
	var known: Array[bool] = []
	var hue: Color

	func at(i: int) -> Vector2:
		if i == 0:
			return size * 0.5
		var tier: int = i if i < 4 else Arc.parent(i)
		var angle := TAU * (tier - 1) / 3.
		if i >= 4:
			angle += deg_to_rad(36 * ((i - 4) % 3 - 1))
		return (size * .5 + Vector2.UP.rotated(angle) * (76 if i < 4 else 151)).round()

	func _draw() -> void:
		var c := at(0)
		draw_circle(c, 178, Color("081b2b"))
		for i in 96:
			var v := Vector2.UP.rotated(i * 2.4)
			draw_circle(c + v * (i * 37 % 173), 2 if i % 5 == 0 else 1, Color(hue, .32))
		for r in [76, 151, 177, 181]:
			draw_arc(c, r, 0, TAU, 96, Color(hue, .33), 1.3, true)
		for i in 60:
			var v := Vector2.UP.rotated(i * TAU / 60)
			draw_line(c + v * 178, c + v * (166 if i % 5 == 0 else 173), Color(hue, .51), 1.5, true)
		for i in range(1, known.size()):
			var a := at(Arc.parent(i))
			var b := at(i)
			var light := hue if known[i] else Color(hue, .42 if known[Arc.parent(i)] else .17)
			draw_line(a, b, Color(light, light.a * .18), 8, true)
			draw_line(a, b, light, 2, true)
			draw_circle((a + b) * .5, 3, light)


class Rune extends BaseButton:
	var symbol: int
	var hue: Color
	var selected := false
	var learned := false
	var unlocked := true
	var ink: Color
	var face: Color

	func _draw() -> void:
		var badge := mouse_filter == Control.MOUSE_FILTER_IGNORE
		var over := not badge and get_draw_mode() != DRAW_NORMAL
		var c := size * .5
		var radius := 17 if badge else (27 if symbol < 8 else 23)
		var outline := UI.GOLD if learned else hue
		if not unlocked:
			outline = outline.lerp(Color("112736"), .65)
		face = Color("102536").lerp(hue, .42 if learned else .09)
		ink = hue.lightened(.21) if unlocked else hue.lerp(Color("739195"), .55)
		if badge:
			ink = hue
		if learned or over:
			ink = UI.IVORY
		if selected or over:
			draw_circle(c, radius + 7, Color(hue, .24))
			draw_arc(c, radius + 5, 0, TAU, 42, UI.GOLD, 2, true)
		draw_circle(c, radius, outline)
		draw_circle(c, radius - 2, face)
		var scale_icon := (radius - 4) / 16.
		draw_set_transform(c, 0, Vector2.ONE * scale_icon)
		_icon()
		draw_set_transform(Vector2.ZERO)
		if learned:
			draw_circle(c + Vector2(15, 16), 8, UI.GOLD)
			draw_polyline(PackedVector2Array([c + Vector2(11, 16), c + Vector2(14, 19), c + Vector2(19, 13)]), UI.DARK, 2, true)

	func _path(points: Array, fill := false) -> void:
		var trace := PackedVector2Array()
		for i in range(0, points.size(), 2):
			trace.append(Vector2(points[i], points[i + 1]))
		if fill:
			draw_colored_polygon(trace, ink)
		else:
			draw_polyline(trace, ink, 2, true)

	func _icon() -> void:
		match symbol:
			0: # Ruptura
				_path([0,-13, -11,0, -3,11, -5,1, 0,-4, -3,-5], true)
				_path([3,-11, 11,0, 0,13, 3,2, 0,1, 5,-4], true)
			1:
				_path([-4,-14, 5,-6, 6,0, 10,-3, 11,4, 5,11, -5,11, -10,5, -8,-3, -5,1, -2,-5], true)
				draw_circle(Vector2(0, 7), 4, face)
			2:
				for i in 6:
					var d := Vector2.UP.rotated(i * TAU / 6)
					draw_line(Vector2.ZERO, d * 13, ink, 2, true)
					draw_line(d * 6, d * 9 + d.orthogonal() * 3, ink, 2, true)
					draw_line(d * 6, d * 9 - d.orthogonal() * 3, ink, 2, true)
			3:
				_path([0,-12, 9,-12, 2,-2, 9,-2, -6,14, -2,3, -9,3], true)
			4:
				_path([-6,6, -7,-4, 0,-9, 11,-11, 8,1, 2,7, -4,8, 4,-3], true)
				_path([-10,11, 1,0])
			5:
				draw_circle(Vector2.ZERO, 6, ink)
				for i in 8:
					var d := Vector2.UP.rotated(i * TAU / 8)
					draw_line(d * 9, d * 13, ink, 2, true)
			6:
				draw_circle(Vector2.ZERO, 11, ink)
				draw_circle(Vector2(4, -4), 9, face)
				draw_circle(Vector2(6, -4), 2, ink)
			7:
				for i in 2:
					draw_arc(Vector2(-5 + i * 10, 0), 7, 0, TAU, 28, ink, 2, true)
			8, 12: # Potência, Eco
				_path([-10,5, 0,-6, 10,5])
				if symbol == 12:
					_path([-10,11, 0,0, 10,11])
				else:
					_path([0,-6, 0,11])
			9, 14: # Alcance, Horizonte
				draw_arc(Vector2.ZERO, 10, 0, TAU, 28, ink, 2, true)
				if symbol == 9:
					draw_circle(Vector2.ZERO, 3, ink)
				else:
					_path([-13,2, 13,2])
			10, 13, 17: # Eficiência, Reserva, Sintonia
				_path([0,-12, 8,0, 8,6, 3,11, -4,11, -8,6, -8,0, 0,-12])
				if symbol == 13:
					draw_circle(Vector2(0, 4), 3, ink)
				elif symbol == 17:
					_path([-4,4, 0,0, 4,4])
			11, 18: # Vigor, Fôlego
				_path([-8,0, 8,0])
				_path([0,-8, 0,8])
				if symbol == 18:
					draw_arc(Vector2.ZERO, 12, 0, TAU, 28, ink, 2, true)
			15: # Ímpeto
				_path([-12,-8, 10,-8, 1,6, -3,9, -9,10, -4,4, -10,4, -5,-2, -10,-2], true)
			16, 19: # Refúgio, Amparo
				_path([-10,-6, 0,-10, 10,-6, 8,3, 0,11, -8,3, -10,-6])
				if symbol == 19:
					_path([0,-7, 0,10])

## O atlas mantém um único CanvasItem para desenhar os 416 nós. As oito
## áreas maiores recebem toque e abrem as ramificações em tamanho de leitura.
func overview(hud):
	var p=hud.window("spells","Atlas das magias")
	var s=hud.game.state
	var balance="Aprendizado livre" if hud.game.meta.free else "%d pontos     ·     +2 por nível"%Arc.points(s)
	UI.label(p,balance,331,17,317,51,17,UI.GREEN,1)
	UI.button(p,"Talentos",652,17,134,51,hud.skills,false,17)
	var atlas:=Atlas.new()
	atlas.state=s
	atlas.mouse_filter=Control.MOUSE_FILTER_IGNORE
	UI.place(p,atlas,24,85,930,460)
	for i in 8:
		var center=atlas.center(i)
		var badge=Rune.new()
		badge.hue=Arc.HUES[i]
		badge.symbol=i
		badge.mouse_filter=Control.MOUSE_FILTER_IGNORE
		UI.place(atlas,badge,center.x-24,center.y-24,48,48)
		var btn=Button.new()
		btn.flat=true
		btn.focus_mode=Control.FOCUS_NONE
		btn.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		var id=4*i
		if s.spell>=0 and s.spell/4==i:id=s.spell
		btn.pressed.connect(_inspect.bind(hud,id,0),CONNECT_DEFERRED)
		UI.place(atlas,btn,center.x-110,center.y-88,220,217)
	UI.label(p,"8 escolas     ·     32 magias     ·     416 talentos     ·     Toque em uma escola para abrir seus ramos",17,542,944,49,16,UI.IVORY,1)

class Atlas extends Control:
	var state:Dictionary

	func center(i:int)->Vector2:
		return Vector2(119+(i%4)*231,89+(i/4)*237)

	func _draw():
		draw_rect(Rect2(Vector2.ZERO,size),Color("071b29"))
		for i in 630:
			var pos:=Vector2(i*503%927,(i*463+i*i*7)%458)
			draw_circle(pos,1.5 if i%8==0 else .75,Color("d0e4f2",.12+.07*(i%4)))
		for i in 8:
			var c:=center(i)
			var hue:Color=Arc.HUES[i]
			var known:=0
			for r in [32,68,81]:
				draw_arc(c,r,-PI,PI,80,Color(hue,.15),1.,true)
			for j in 4:
				var spell:=i*4+j
				var angle:=PI/4.+j*PI/2.
				var pos:=c+Vector2(cos(angle)*84,sin(angle)*60)
				var learned:=Arc.has_node(state,spell,0)
				var points:=[pos]
				draw_line(c,pos,UI.GOLD if learned else Color(hue,.32),1.8,true)
				for k in range(1,13):
					var tier:=k if k<4 else Arc.parent(k)
					var direction:=angle+TAU*tier/3.
					if k>=4:direction+=deg_to_rad(37*((k-4)%3-1))
					var pt:=pos+Vector2.from_angle(direction)*(18. if k<4 else 34.)
					points.append(pt)
					var lit:=Arc.has_node(state,spell,k)
					known+=int(lit)
					draw_line(points[Arc.parent(k)],pt,UI.GOLD if lit else Color(hue,.48),1.5,true)
					draw_circle(pt,4. if k<4 else 3.,UI.GOLD if lit else hue.darkened(.19))
					draw_circle(pt,1.4,UI.IVORY if lit else hue.lightened(.34))
				known+=int(learned)
				draw_circle(pos,10,Color(hue,.18))
				draw_circle(pos,6,UI.GOLD if learned else hue)
				draw_circle(pos,3,UI.IVORY if learned else UI.DARK)
				if state.spell==spell:draw_arc(pos,12,0,TAU,32,UI.IVORY,1.5,true)
			var caption=Arc.SCHOOLS[i]+"  "+str(known)+"/52"
			draw_string(UI.font(),c+Vector2(-110,108),caption,HORIZONTAL_ALIGNMENT_CENTER,220,17,hue.lightened(.2))
