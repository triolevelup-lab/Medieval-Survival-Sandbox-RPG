extends Control
## Um ícone por espaço visível. A paleta é a mesma do recurso no cenário.
## O desenho só é calculado ao trocar o item, inclusive na tela de fabricação.
const Mat = preload("res://bruma/materiais.gd")
const Book = preload("res://bruma/grimorio.gd")
const SIDE := 28
const INK := Color("20182b")
const GLINT := Color("fff7dc")
const BRASS := Color("f3bb5c")
const LEATHER := Color("954636")
const SPELLS := [
	"50f4ce", "87acff", "a2f3ff", "f1a553", "b992fe", "ff7199", "35d7fb", "8fffb1",
	"b8b9d7", "63baff", "8ee545", "fff673", "b063ff", "8fbccc", "f78afb", "ff6332"
]

var _id := ""
var _icon: ImageTexture
var _canvas: Image
var _wood: Color
var _metal: Color
var _gem: Color


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func show_item(id: String) -> void:
	if id == _id:
		return
	_id = id
	if id.is_empty():
		_icon = null
		queue_redraw()
		return
	_canvas = Image.create(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	var base := id.get_slice("@", 0)
	var finish := id.get_slice("@", 1)
	if base.is_valid_int() and int(base) >= 0 and int(base) < Book.COUNT:
		var n := int(base)
		_metal = Mat.color(Mat.head(id))
		_wood = Mat.color(finish if Mat.wood(finish) else "madeira")
		_gem = Color(SPELLS[n / 144])
		_equipment(n % 12)
	elif not Mat.shape(base).is_empty():
		_piece(Mat.shape(base), Mat.material(base))
	elif Mat.wood(base):
		_log(Mat.color(base))
	elif Mat.stone(base):
		_boulder(Mat.color(base))
	elif base in Book.ORES:
		_ore(Mat.color(base))
	else:
		_supply(base, finish)
	_outline()
	if _icon == null:
		_icon = ImageTexture.create_from_image(_canvas)
	else:
		_icon.update(_canvas)
	_canvas = null
	queue_redraw()


func _draw() -> void:
	if _icon != null:
		var square := Vector2.ONE * minf(size.x, size.y)
		draw_texture_rect(_icon, Rect2(((size - square) * .5).round(), square), false)


func _outline() -> void:
	# Contornar a silhueta pronta evita traços pretos entre as facetas.
	# A cópia dos bytes é só uma referência enquanto ninguém altera o buffer.
	var pixels := _canvas.get_data()
	for y in range(1, SIDE - 1):
		for x in range(1, SIDE - 1):
			var a := (x + y * SIDE) * 4 + 3
			if pixels[a] == 0 and (pixels[a - 4] or pixels[a + 4] or pixels[a - 4 * SIDE] or pixels[a + 4 * SIDE]):
				_canvas.set_pixel(x, y, INK)


func _box(x: int, y: int, w: int, h: int, c: Color) -> void:
	_canvas.fill_rect(Rect2i(x, y, w, h), c)


func _oval(x: int, y: int, rx: int, ry: int, c: Color) -> void:
	for row in range(-ry, ry + 1):
		var dx := roundi(rx * sqrt(1.0 - pow(row / (ry + .35), 2)))
		_box(x - dx, y + row, 2 * dx + 1, 1, c)


func _shade(c: Color) -> Color:
	return c.lerp(INK, .55)


func _light(c: Color) -> Color:
	return c.lerp(GLINT, .46)


func _jewel(x: int, y: int, r: int, c: Color) -> void:
	for i in range(-r, r + 1):
		var w := r - absi(i)
		_box(x - w, y + i, 2 * w + 1, 1, _shade(c) if i > 0 else c)
		_box(x - w, y + i, w, 1, c if i > 0 else _light(c))
	_box(x - 1, y - 1, 2, 1, GLINT)


func _spark(x: int, y: int, c: Color) -> void:
	_box(x, y - 2, 1, 5, c)
	_box(x - 2, y, 5, 1, c)
	_box(x, y - 1, 1, 3, GLINT)


# Eixo comum de cabos e lâminas a 45°. O veio acompanha a pega.
func _shaft(start: int, end: int) -> void:
	for x in range(start, end + 1):
		var y := 27 - x
		var c := BRASS if x == start + 1 or x == end else _wood
		_box(x - 2, y, 5, 1, _shade(c))
		_box(x - 2, y, 3, 1, c)
		_box(x - 2 if x % 6 < 3 else x - 1, y, 1, 1, _light(c))


func _equipment(kind: int) -> void:
	match kind:
		0, 5: _blade(kind == 5)
		1, 11: _axe(kind == 11)
		2: _bow()
		3, 4: _pole(kind == 3)
		6, 7: _shield(kind == 7)
		8:
			_boot(5, 4)
			_boot(13, 7)
		9, 10: _pendant(kind == 9)


func _blade(short: bool) -> void:
	var guard := 14 if short else 11
	_shaft(4, guard)
	_jewel(4, 23, 2, BRASS)
	for step in range(guard, 25):
		var y := 27 - step
		var x := step - ((step - guard) / 3 if short else 0)
		var w := mini(25 - step, 6 if short else 4)
		_box(x - w, y, w * 2, 1, _shade(_metal))
		_box(x - w, y, w + 1, 1, _metal)
		_box(x - w, y, maxi(1, w / 2), 1, _light(_metal))
		_box(x + w - 1, y, 1, 1, _metal)
		if x >= 20 or x == 17:
			_box(x - w, y, 1, 1, GLINT)
	# Guarda com pontas levantadas e rebite de gema.
	var span := 4 if short else 6
	for dx in range(-span, span + 1):
		var y := 27 - guard + dx - maxi(absi(dx) - 4, 0)
		_box(guard + dx, y - 2, 1, 5, _shade(BRASS))
		_box(guard + dx, y - 2, 1, 3, _wood)
		_box(guard + dx, y - 2, 1, 1, BRASS)
	_jewel(guard, 27 - guard, 3, _gem)


func _axe(pick: bool) -> void:
	_shaft(4, 20)
	# A picareta termina em pontas, o machado alarga até o gume.
	for i in range(-8, 9):
		var y := 10 + i
		var x := 17 + i - (i * i) / 12
		var w := 4 - absi(i) / 2
		if not pick:
			if i < -5:
				continue
			w = 3 if i < 2 else 4 + (i - 2) / 2
			x = 17 + i if i < 2 else 19 - (i - 4) * (i - 4) / 6
		_box(x - w, y, 2 * w + 1, 1, _shade(_metal))
		_box(x - w, y, maxi(1, w - 1), 1, _metal)
		_box(x, y, w + 1, 1, _light(_metal))
		if i < -2 or i > 2:
			_box(x + w, y, 1, 1, GLINT)
	if not pick:
		for i in 4:
			_box(12 + i, 19 + i, 12 - i * 3, 1, _light(_metal))
			_box(12 + i, 19 + i, 2, 1, GLINT)
	_jewel(17, 10, 4, BRASS)
	_jewel(17, 10, 2, _gem)


func _bow() -> void:
	for i in range(-11, 12):
		var x := 19 - (i * i) / 10
		var y := 14 + i
		_box(7, y, 1, 1, _light(_metal))
		var c := _metal if absi(i) > 8 else _wood
		_box(x - 4, y, 7, 1, _shade(c))
		_box(x - 3, y, 6, 1, c)
		_box(x + 1, y, 1, 1, _light(c))
	_box(3, 13, 19, 2, _shade(BRASS))
	_box(3, 13, 19, 1, BRASS)
	for i in 4:
		_box(19, 10 + i, i * 2 + 1, 1, _light(_metal))
		_box(19, 17 - i, i * 2 + 1, 1, _metal)
	_jewel(19, 14, 2, _gem)


func _pole(staff: bool) -> void:
	_shaft(4, 17)
	if staff:
		_oval(18, 9, 7, 7, _shade(_metal))
		_oval(17, 8, 7, 6, _metal)
		_jewel(17, 8, 6, _light(_metal))
		_jewel(17, 8, 5, _gem)
		_spark(22, 5, _gem)
		_box(8, 5, 3, 6, _metal)
		_box(8, 4, 2, 5, _light(_metal))
		_box(9, 10, 3, 3, _wood)
		_box(16, 15, 6, 2, _wood)
		_box(20, 14, 5, 2, _metal)
	else:
		for x in range(16, 26):
			var w := mini(x - 15, 25 - x)
			_box(x - w, 27 - x, 2 * w + 1, 1, _metal)
			_box(x - w, 27 - x, w + 1, 1, _light(_metal))
			_box(x - w, 27 - x, 1, 1, GLINT)
		_box(8, 11, 9, 3, _shade(_gem))
		_box(5, 9, 8, 4, _gem)
		_box(8, 9, 4, 1, _light(_gem))
		_box(3, 8, 2, 2, _gem)
		_box(4, 12, 3, 2, _gem)
		_jewel(15, 12, 2, BRASS)


func _shield(round_shield: bool) -> void:
	for y in range(3, 25):
		var w := 10 - maxi(0, y - 15)
		if round_shield:
			w = roundi(sqrt(115.0 - pow(y - 13.5, 2)))
		elif y < 7:
			w = 3 + (y - 3) * 2
		_box(14 - w, y, 2 * w + 1, 1, _metal)
		_box(14 - w, y, w, 1, _light(_metal))
		if w > 3 and y > 5 and y < 22:
			_box(16 - w, y, 2 * w - 3, 1, _shade(_wood))
			for x in range(17 - w, 12 + w):
				if x % 5 != 0:
					_box(x, y, 1, 1, _light(_wood) if x % 5 == 1 else _wood)
	_oval(14, 13, 5, 5, INK)
	_oval(14, 13, 4, 4, _metal)
	_jewel(14, 13, 3, _gem)
	for p in [Vector2i(5, 12), Vector2i(14, 4), Vector2i(23, 12)]:
		_box(p.x, p.y, 1, 2, GLINT)


func _boot(x: int, y: int) -> void:
	_box(x - 1, y - 1, 10, 17, INK)
	_box(x, y + 1, 8, 13, _shade(_wood))
	_box(x, y + 2, 5, 12, _wood)
	_box(x - 1, y, 10, 3, _metal)
	_box(x - 1, y, 7, 1, _light(_metal))
	_box(x, y + 8, 8, 2, BRASS)
	_box(x - 1, y + 12, 12, 5, _shade(_metal))
	_box(x + 2, y + 11, 8, 4, _metal)
	_box(x + 6, y + 12, 6, 3, _metal)
	_box(x + 5, y + 11, 4, 1, _light(_metal))
	_box(x + 9, y + 12, 2, 1, GLINT)
	_box(x - 1, y + 12, 2, 3, _light(_wood))
	_jewel(x + 4, y + 8, 2, _gem)


func _pendant(ring: bool) -> void:
	_oval(14, 14, 10, 10, _shade(_metal))
	_oval(13, 13, 10, 10, _metal)
	_oval(12, 12, 9, 9, _light(_metal))
	_oval(14, 14, 7 if ring else 9, 7 if ring else 9, Color.TRANSPARENT)
	var y := 9 if ring else 18
	_jewel(14, y, 7, _shade(_wood))
	_jewel(14, y, 6, _wood)
	_jewel(14, y, 5, BRASS)
	_jewel(14, y, 4, _gem)
	_spark(11, y - 3, GLINT)


func _log(c: Color) -> void:
	_oval(9, 18, 7, 6, _shade(c))
	for i in 9:
		var x := 9 + i
		var y := 18 - i
		_box(x - 7, y, 14, 1, _shade(c))
		_box(x - 7, y, 3, 1, _light(c))
		_box(x - 4, y, 5, 1, c)
		_box(x + 2, y + 2, 2, 1, c)
		if i > 1 and i < 6:
			_box(x - 3, y, 1, 1, _shade(c))
	_oval(17, 9, 7, 7, _shade(c))
	_oval(17, 9, 6, 6, _light(c))
	_oval(17, 9, 4, 4, c)
	_oval(17, 9, 3, 3, _light(c))
	_oval(17, 9, 1, 1, c)
	_box(12, 6, 2, 1, GLINT)
	_box(21, 11, 3, 1, _shade(c))
	_box(20, 10, 2, 1, _shade(c))


func _boulder(c: Color) -> void:
	for i in 16:
		var x := 3 + maxi(0, 6 - i) + i / 8
		var width := 20 - maxi(0, 5 - i) * 2 - i / 7
		_box(x, 6 + i, width, 1, _shade(c))
		_box(x, 6 + i, width - i / 2, 1, c)
		if i < 6:
			_box(x, 6 + i, width - i - 3, 1, _light(c))
	_box(7, 14, 4, 2, _light(c))
	_box(10, 12, 2, 2, _light(c))
	_box(13, 12, 2, 3, _shade(c))
	_box(12, 15, 2, 2, _shade(c))
	_box(10, 17, 3, 1, _shade(c))
	_box(17, 18, 7, 4, c)
	_box(19, 16, 4, 3, _light(c))
	_box(15, 21, 10, 2, _shade(c))


func _ore(c: Color) -> void:
	for i in 3:
		var x := 7 + i * 6
		var top := 3 if i == 1 else 10 - i
		for y in range(top, 22):
			var half := mini(4, y - top)
			var kink := (y - top) / 5 * (1 - i)
			_box(x - half + kink, y, 1 + 2 * half, 1, _shade(c))
			_box(x - half + kink, y, half + 2, 1, c)
			_box(x - half + kink, y, 2, 1, _light(c))
			if y < top + 4:
				_box(x - half + kink, y, half + 1, 1, _light(c))
		_jewel(x, 20 + i % 2, 3, c)
	_spark(12, 7, _light(c))


func _piece(form: String, material_id: String) -> void:
	var c := Mat.color(material_id)
	var wood := Mat.wood(material_id)
	if form == "cerca":
		for y in [9, 16]:
			_box(3, y, 22, 4, _shade(c))
			_box(3, y, 22, 3, c)
			_box(3, y, 22, 1, _light(c))
	else:
		var top := 9 if form == "piso" else 4
		_box(3, top, 22, 23 - top, _shade(c))
		for i in 3:
			var y := top + i * (4 if form == "piso" else 6)
			var h := 3 if form == "piso" else 5
			_box(3, y, 22, h, c)
			_box(3, y, 22, 1, _light(c))
			if wood:
				_box(8 + i * 2, y + 1, 5, 1, _shade(c))
			else:
				_box(9 + i % 2 * 8, y, 1, h, _shade(c))
	if form == "cerca" or (form == "built" and wood):
		for x in [4, 19]:
			_box(x, 4, 5, 19, _shade(c))
			_box(x + 1, 4, 3, 18, c)
			_box(x, 4, 5, 3, _light(c))
			for y in [10, 17]:
				_box(x + 1, y, 2, 2, BRASS)
	if form == "built":
		_box(2, 3, 24, 3, _light(c))
		_box(2, 6, 24, 1, _shade(c))


func _saddle(c: Color) -> void:
	for x in range(3, 25):
		var top := 9 - (x - 14) * (x - 14) / 18
		top = maxi(5, top)
		_box(x, top, 1, 16 - top, _shade(c))
		_box(x, top, 1, 13 - top, c)
		_box(x, top, 1, 2, _light(c))
	_oval(14, 14, 7, 6, _shade(LEATHER))
	_oval(13, 13, 6, 5, LEATHER)
	_box(12, 11, 4, 10, _shade(c))
	_box(12, 11, 2, 10, c)
	_box(10, 19, 8, 6, BRASS)
	_box(11, 20, 6, 3, Color.TRANSPARENT)
	_jewel(13, 12, 2, BRASS)


func _sprig(base: String) -> void:
	var leaf := Color("67b853")
	for i in 18:
		_box(9 + i / 3, 24 - i, 2, 1, _shade(leaf))
		_box(9 + i / 3, 23 - i, 1, 1, _light(leaf))
	for i in 9:
		var d := mini(i + 1, 9 - i)
		_box(3 + i, 12 + i, 1, d, leaf)
		_box(3 + i, 12 + i, 1, 1, _light(leaf))
		_box(12 + i, 19 - i, d, 2, leaf)
		_box(12 + i, 19 - i, d, 1, _light(leaf))
	var petals: Color = {"ambar": BRASS, "lua": Color("a88bfd"), "vidro": Color("42d9e8")}.get(base, leaf)
	if base in ["ambar", "fibra"]:
		for i in 5:
			_box(10 + i * 2, 4 + i % 2 * 3, 2, 6, petals)
			_box(10 + i * 2, 3 + i % 2 * 3, 1, 4, _light(petals))
	else:
		for offset in [Vector2i(-4, -2), Vector2i(0, -4), Vector2i(4, -2), Vector2i(3, 2), Vector2i(-3, 2)]:
			_jewel(15 + offset.x, 9 + offset.y, 3, petals)
		_jewel(15, 9, 2, BRASS)


func _supply(base: String, finish: String) -> void:
	match base:
		"chave":
			_jewel(14, 14, 11, Mat.color(finish if Mat.stone(finish) else "pedra"))
			_jewel(14, 14, 8, BRASS)
			_jewel(14, 14, 7, Color("6435b3"))
			_jewel(14, 14, 5, Color("82f4ff"))
			_jewel(14, 14, 3, INK)
		"sela": _saddle(Mat.color(finish if Mat.wood(finish) else "madeira"))
		"corda":
			for y in [15, 10]:
				_oval(13, y, 10, 7, _shade(BRASS))
				_oval(13, y, 10, 6, BRASS)
				_oval(13, y, 7, 4, Color.TRANSPARENT if y == 15 else _shade(BRASS))
				for i in 6:
					_box(7 + i * 2, y + 4, 1, 2, _light(BRASS))
			for i in 8:
				_box(16 + i, 16 + i, 3, 2, BRASS)
				_box(16 + i, 16 + i, 1, 1, _light(BRASS))
		"carne":
			_box(17, 6, 7, 4, GLINT)
			_oval(22, 5, 2, 2, GLINT)
			_oval(23, 9, 2, 2, GLINT)
			_oval(14, 13, 8, 7, _shade(LEATHER))
			_oval(12, 14, 8, 8, LEATHER)
			_oval(10, 17, 7, 7, _light(LEATHER))
			_oval(10, 17, 6, 6, Color("c84256"))
			_oval(10, 17, 2, 2, GLINT)
		"pocao":
			_box(10, 4, 8, 10, Color("a1e7ff"))
			_box(9, 3, 10, 4, LEATHER)
			_box(9, 3, 10, 1, BRASS)
			_oval(14, 16, 9, 8, Color("77b9c9"))
			_oval(14, 16, 8, 7, Color("d1f9ef"))
			_oval(14, 17, 7, 6, Color("9a2250"))
			_oval(14, 16, 7, 5, Color("ec3550"))
			_oval(14, 13, 6, 2, Color("ff91a0"))
			_spark(9, 14, GLINT)
		"essencia":
			_jewel(13, 14, 9, Color("7378f4"))
			_jewel(13, 14, 6, Color("67f3d7"))
			_spark(13, 13, GLINT)
			_spark(21, 6, BRASS)
			_spark(6, 21, BRASS)
		_: _sprig(base)
