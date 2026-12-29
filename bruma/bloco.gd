extends Node2D
## Geometria de pixel art, retida pelo CanvasItem. O piso e os volumes são
## separados para que as copas cruzem os limites de bloco sem cortes.

const Mat = preload("res://bruma/materiais.gd")

# Cada paleta tem solo (3 tons), sombras e lâminas (3), flor, copa (5).
const COLORS := [
	"64944b 75a44f 85af56 4d8141 97bd5e bbd569 fff1ac 204733 276039 3e8138 65a53c 98c74b",
	"386647 457649 56874c 2c5a42 6b9853 92b956 e0986b 123940 165046 236649 468850 78ad5c",
	"a4c6d2 b6d6de c7e1e1 739eb0 cfe7eb f4ffff 6681ce 234455 30636a 45858a a0d2da e9f8f0",
	"c78856 d69b60 e1ae6e aa6a4f ecc080 f7d38b e24a40 49453d 4f6b46 738946 9ea54d caca61",
	"8e9759 a0a464 b5b272 787b50 cbc686 f9d998 f794ba 683857 a94568 da6585 f48fa5 ffc6c4",
	"42776e 54897a 659881 385962 80ae81 a5ca85 ffc65b 52344a 914c3a bc6a33 e19032 f9bf4f",
	"59929b 6fa7aa 84b8b3 497888 9acdc1 c5e5ce bca9fd 304465 416484 50a3b5 85d9d6 d8f5ef",
	"394c70 465c7f 536b8e 303e66 607da0 8ca9c3 9df1ef 201d48 362e66 514286 775bab a28bd7",
	"343444 3d3f51 49495b 25283a 606071 797584 6ed8cc 151a27 282234 4a4254 6d6170 92828b",
]
const WATER := [Color("23668a"), Color("2e87a0"), Color("46b6b9"), Color("a3e4d0")]
const SHADE := Color("16243d", 0.26)
const INK := Color("332638")
const SUN := Color("eaa357")
const STEP := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

var _land
var _start: Vector2i
var _objects: bool
var _rng := RandomNumberGenerator.new()
var _paint: PackedColorArray
var _water := PackedColorArray()


static func palettes(realm: int, tint: Color) -> Array:
	var result := []
	for line in COLORS:
		var ramp := PackedColorArray()
		for hex in line.split(" "):
			var col := Color(hex)
			if realm == 1:
				col = col.lerp(Color("dc4231"), 0.25)
			elif realm == 6:
				col = Color.from_hsv(fposmod(tint.h + (col.h - 0.5) * 0.45, 1.0),
					clampf(col.s * 1.1, 0.18, 0.82), col.v)
			ramp.append(col)
		result.append(ramp)
	return result


func setup(land: Node2D, coord: Vector2i, objects: bool) -> void:
	_land = land
	_objects = objects
	_start = coord * land.CHUNK
	position = Vector2(_start) * land.TILE
	for color in WATER:
		var water: Color = color
		if land.realm == 1:
			water = water.lerp(Color("aa5854"), 0.57)
		elif land.realm == 4:
			water = water.lerp(Color("473a82"), 0.42)
		elif land.realm == 6:
			water = water.lerp(land.palettes[6][8], 0.34)
		_water.append(water)


# Cada camada reúne a sua geometria em uma malha 2D. Os vetores
# temporários só existem durante a montagem ou edição do bloco.
var mesh: ArrayMesh
var vertices := PackedVector2Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()

func _draw() -> void:
	for row in _land.CHUNK:
		for col in _land.CHUNK:
			var t := _start + Vector2i(col, row)
			var value: String = _land.cell(t)
			var paving := value.begins_with("piso:")
			if _objects and (value == "floor" or value == "water" or value == "border" or paving):
				continue
			var b: int = _land.biome(t)
			_paint = _land.palettes[b]
			var n: int = _land.grain(t)
			_rng.seed = n
			var x: int = col * _land.TILE
			var y: int = row * _land.TILE
			if _objects:
				match value:
					"tree":
						_tree(x + 24, y + 33, b, n)
					"rock":
						_rock(x + 24, y + 32, b, n)
					"flower":
						_flowers(x + 24, y + 29, b)
					_:
						if value == "wall" or value.begins_with("ore:"):
							_wall(x, y, t, value, n)
						else:
							_construction(x, y, t, value, n)
			elif paving:
				_construction(x, y, t, value, n)
			elif value == "border":
				_box(x, y, 48, 48, Color("1a1c2e"))
			elif value == "water":
				_stream(x, y, t, n)
			elif value == "wall" or value.begins_with("ore:"):
				_box(x, y, 48, 48, _paint[0])
			else:
				_grass(x, y, t, b, n)


	if vertices.is_empty():
		mesh = null
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	draw_mesh(mesh, null)
	vertices = PackedVector2Array()
	colors = PackedColorArray()
	indices = PackedInt32Array()


func _box(x: int, y: int, w: int, h: int, c: Color) -> void:
	var n := vertices.size()
	vertices.append(Vector2(x, y))
	vertices.append(Vector2(x+w, y))
	vertices.append(Vector2(x+w, y+h))
	vertices.append(Vector2(x, y+h))
	colors.append(c)
	colors.append(c)
	colors.append(c)
	colors.append(c)
	indices.append(n)
	indices.append(n+1)
	indices.append(n+2)
	indices.append(n)
	indices.append(n+2)
	indices.append(n+3)


func _spot(x: int, y: int, w: int, h: int, c: Color) -> void:
	_box(x - w + 4, y - h, 2 * w - 8, h * 2, c)
	_box(x - w, y - h + 2, 4, h * 2 - 4, c)
	_box(x + w - 4, y - h + 2, 4, h * 2 - 4, c)


func _grass(x: int, y: int, t: Vector2i, b: int, n: int) -> void:
	var noise: FastNoiseLite = _land.grass
	_box(x, y, 48, 48, _paint[1])
	# O ruído é amostrado em coordenadas contínuas, inclusive sobre costuras.
	# As manchas são preenchidas por faixas contíguas da mesma cor.
	for j in 5:
		var band := 1
		var left := 0
		var top := y + 10 * j
		var height := 8 if j == 4 else 10
		for i in 7:
			var current := 1
			if i < 6:
				var value := noise.get_noise_2d(t.x + i / 6.0, t.y + j / 5.0)
				current = 2 if value > 0.235 else (0 if value < -0.18 else 1)
			if current != band:
				if band != 1:
					_box(x + left * 8, top, (i - left) * 8, height, _paint[band])
				band = current
				left = i
	# Interrompe o contorno de um bioma com pequenas ilhas da cor vizinha.
	for d in 4:
		var other: int = _land.biome(t + STEP[d])
		if other != b:
			var neighbor: PackedColorArray = _land.palettes[other]
			for i in 6:
				var depth := 2 + _rng.randi_range(0, 6) * 2
				_strip(x, y, d, i * 8, 0, 8, depth, _paint[1].lerp(neighbor[1], 0.45))
				if depth >= 8:
					_strip(x, y, d, i * 8, 0, 6, depth - 6, neighbor[1])
	for j in 4:
		var sx := x + _rng.randi_range(2, 43)
		var sy := y + _rng.randi_range(4, 44)
		var hi := _paint[4] if j % 2 == 0 else _paint[0]
		_box(sx, sy, _rng.randi_range(2, 5), 2, hi)
		if (n >> j) & 4:
			_box(sx - 2, sy - 2, 3, 2, hi)
	if b == 8 or b == 3:
		if n % 3 == 0:
			_rubble(x + 7 + n % 31, y + 7 + (n >> 6) % 32)
		if b == 8 and n % 23 == 0:
			_mushrooms(x + 19, y + 20, _paint[6])
		return
	for k in (1 + n % 3):
		var sx := x + _rng.randi_range(5, 40)
		var sy := y + _rng.randi_range(7, 44)
		_blade(sx, sy, k == 0 and n % 4 == 0)
	if n % 9 == 0:
		var fx := x + 8 + (n >> 7) % 30
		var fy := y + 11 + (n >> 12) % 25
		var color := _paint[6] if n % 2 == 0 else _paint[5]
		for i in 3:
			var a := fx + _rng.randi_range(-7, 6)
			var h := fy + _rng.randi_range(-7, 6)
			_box(a, h, 3, 3, color)
			_box(a + 2, h + 3, 2, 2, _paint[3])
	elif b == 4 and n % 3 == 0:
		for i in 5:
			_box(x + _rng.randi_range(1, 43), y + _rng.randi_range(1, 45), 4, 2, _paint[11])


func _blade(x: int, y: int, light: bool) -> void:
	_box(x - 3, y, 7, 2, _paint[0])
	_box(x, y - 3, 2, 4, _paint[3])
	_box(x - 3, y - 2, 2, 2, _paint[3])
	_box(x + 3, y - 3, 2, 2, _paint[4])
	if light:
		_box(x, y - 6, 2, 3, _paint[5])
		_box(x - 5, y - 4, 3, 2, _paint[4])


func _rubble(x: int, y: int) -> void:
	_box(x - 3, y, 12, 4, _paint[3])
	_box(x, y - 4, 7, 6, _paint[4])
	_box(x - 2, y - 2, 4, 4, _paint[5])
	_box(x + 10, y - 6, 3, 3, _paint[4])


func _strip(x: int, y: int, d: int, start: int, inset: int, width: int, depth: int, color: Color) -> void:
	match d:
		0: _box(x + start, y + inset, width, depth, color)
		1: _box(x + 48 - inset - depth, y + start, depth, width, color)
		2: _box(x + start, y + 48 - inset - depth, width, depth, color)
		3: _box(x + inset, y + start, depth, width, color)


func _stream(x: int, y: int, t: Vector2i, n: int) -> void:
	_box(x, y, 48, 48, _water[1])
	for k in 6:
		var sx := x + _rng.randi_range(0, 32)
		var sy := y + _rng.randi_range(1, 44)
		var light := _water[2] if k % 2 else _water[0]
		_box(sx, sy, _rng.randi_range(5, 15), 2, light)
		if k == 1:
			_box(sx + 5, sy - 2, 4, 2, _water[3])
	if n % 27 == 4 and _land.realm != 1:
		_spot(x + 23, y + 25, 10, 6, _water[0])
		_spot(x + 23, y + 23, 9, 5, Color("63a768"))
		_box(x + 22, y + 24, 5, 4, _water[0])
		_box(x + 19, y + 17, 8, 4, Color("ffb3c4"))
		_box(x + 21, y + 14, 4, 6, Color("ffe5c8"))
	var shores := 0
	for d in 4:
		var land: Vector2i = t + STEP[d]
		if _land.cell(land) == "water":
			continue
		shores |= 1 << d
		var neighbor: PackedColorArray = _land.palettes[_land.biome(land)]
		for k in 8:
			var f := _rng.randi_range(0, 2) * 2
			if (k < 2 or k > 5):
				f += 2
			var a := k * 6
			var cut := 4 if d == 0 else 1
			_strip(x, y, d, a, 0, 6, f + 8 + cut, _water[2])
			_strip(x, y, d, a, 0, 6, f + 5 + cut, _water[0])
			_strip(x, y, d, a, 0, 6, f + 3 + cut, Color("735040"))
			_strip(x, y, d, a, 0, 6, f + 3, Color("c38a56"))
			_strip(x, y, d, a, 0, 6, f + 1, neighbor[0])
			if _rng.randf() < 0.47:
				_strip(x, y, d, a, f + 8 + cut, 5, 2, _water[3])
			if d == 0 and _rng.randf() < 0.29:
				_blade(x + a + 2, y + f + 1, true)
	# Arredonda os cantos côncavos e convexos nas diagonais dos rios.
	for d in 4:
		var j := (d + 1) & 3
		var cx := x + (48 if d < 2 else 0)
		var cy := y + (48 if d == 1 or d == 2 else 0)
		var sx := -1 if d < 2 else 1
		var sy := -1 if d == 1 or d == 2 else 1
		var mask := (1 << d) | (1 << j)
		if shores & mask == mask:
			for i in 4:
				var depth := 19 - i * 4
				_box(cx + mini(0, sx * depth), cy + i * sy * 4 + mini(0, sy * 4), depth, 4, _paint[0])
		elif shores & mask == 0 and _land.cell(t + STEP[d] + STEP[j]) != "water":
			_box(cx + mini(0, sx * 7), cy + mini(0, sy * 7), 7, 7, _water[2])
			_box(cx + mini(0, sx * 4), cy + mini(0, sy * 4), 4, 4, _water[3])


func _tree(x: int, y: int, b: int, n: int) -> void:
	x += (n >> 5) % 9 - 4
	var h := 48 + (n >> 10) % 18
	_spot(x + 9, y + 1, 27, 9, SHADE)
	_spot(x + 3, y + 1, 17, 5, SHADE)
	if b == 3:
		_cactus(x, y, h, n)
		return
	if b == 6:
		_crystal(x, y, 15, h, _paint[10])
		_crystal(x - 12, y, 10, h - 22, _paint[9])
		_crystal(x + 13, y + 2, 8, h - 27, _paint[11])
		return
	# A casca escurece o tom da madeira que vai para a bolsa. A escora
	# das raízes e o padrão da casca distinguem também troncos de cor próxima.
	var timber := Mat.source("tree", b, n)
	var grain := Mat.color(timber)
	var bark := grain.lerp(INK, 0.40)
	var gleam := grain.lightened(0.21)
	var trunk := 6 + (n >> 14) % 3
	if timber in ["carvalho", "nogueira"]:
		trunk += 2
	elif timber in ["pinho", "betula"]:
		trunk -= 1
	_box(x - trunk, y - h, 2 * trunk, h, INK)
	_box(x - trunk + 2, y - h, trunk + 2, h - 2, bark)
	_box(x - trunk + 3, y - h, 3, h - 5, grain)
	for sign_dir in [-1, 1]:
		var d := int(sign_dir)
		var branches := _rng.randi_range(3, 5)
		for i in branches:
			var shift := i * d * 3
			var rise := y - 20 - i * 4
			_box(x + shift - 4, rise, 9, 7, INK)
			_box(x + shift - 3, rise + 1, 5, 4, bark)
		# Raízes de espessuras diferentes, soldadas à base do tronco.
		for i in range(3, -1, -1):
			var root_x := x + d * (3 + 3 * i)
			var length := 15 - i * 2
			var base := y - 9 + i * 3 + (1 if d == -1 else -2)
			if timber == "mangue":
				root_x += d * i
				base -= (3 - i) * 2
			_box(root_x - length / 2, base, length, 6, INK)
			_box(root_x - length / 2 + 1, base, length - 3, 4, bark)
			_box(root_x - length / 2 + 1, base, length - 5, 2, grain)
	_box(x - 6, y - 16, 10, 18, bark)
	_box(x - 4, y - 17, 4, 18, grain)
	_box(x - 4, y - 6, 3, 10, gleam)
	_box(x - 2, y + 3, 5, 3, bark)
	match timber:
		"betula", "cerejeira":
			# Lenticelas e placas claras na casca.
			var pale := grain.lightened(0.55 if timber == "betula" else 0.18)
			_box(x - 4, y - 22, 7, 19, pale)
			for i in 3:
				_box(x - 5 + i % 2 * 5, y - 19 + i * 6, 4, 2, bark)
		"lunar":
			for i in 3:
				_box(x - 3 + i % 2 * 3, y - 18 + i * 5, 2, 3, _paint[6])
		"carvalho", "nogueira":
			_box(x - 7, y - 13, 2, 10, grain)
			_box(x, y - 10, 4, 5, grain)
			_box(x + 1, y - 9, 2, 3, INK)
	_blade(x + 12, y + 3, false)
	if timber == "pinho":
		_fir(x, y, h)
		return
	var w := 27 + (n >> 17) % 7
	var cy := y - h + 5
	_spot(x, cy + 3, w - 4, 23, _paint[7])
	_spot(x - 2, cy, w - 2, 16, _paint[8])
	if b == 5:
		for i in 7:
			var dx := x + (i - 3) * 8
			var length := _rng.randi_range(19, 35)
			_box(dx, cy, 3, length, _paint[7])
			_box(dx, cy + length - 5, 2, 6, _paint[10])
	# Grupos de folhagem sobrepostos, com a luz de cima e à esquerda.
	_crown(x + w - 9, cy + 5, 15, 12, 8)
	_crown(x - w + 10, cy + 8, 14, 13, 9)
	_crown(x + 5, cy + 14, 18, 12, 8)
	_crown(x + 15, cy - 9, 15, 14, 9)
	_crown(x - 15, cy - 6, 18, 13, 10)
	_crown(x - 1, cy - 17, 17, 13, 10)
	for i in 18:
		var dx := _rng.randi_range(-23, 23)
		var dy := _rng.randi_range(-18, 19)
		var c := _paint[11] if dx + dy < 2 else _paint[10]
		_box(x + dx, cy + dy, 4, 3, c)
		_box(x + dx + 3, cy + dy - 2, 3, 2, c)
	if b == 4 or b == 7 or (b == 0 and n % 3 == 0):
		for k in 6:
			var tx := x + _rng.randi_range(-23, 23)
			var ty := cy + _rng.randi_range(-13, 13)
			_box(tx - 1, ty, 6, 5, _paint[7])
			_box(tx, ty - 1, 4, 4, _paint[6] if b != 0 else Color("ee6944"))
			_box(tx, ty - 1, 2, 2, Color("fff4c9"))


func _crown(x: int, y: int, w: int, h: int, light: int) -> void:
	for i in range(-h, h, 3):
		var edge := int(w * sqrt(maxf(0.0, 1.0 - float(i * i) / (h * h)))) + 2
		var left := x - edge - _rng.randi_range(0, 3)
		var width := x + edge + _rng.randi_range(0, 3) - left
		_box(left, y + i, width, 4, _paint[7])
		if i > -h and i < h - 3:
			_box(left + 2, y + i, width - 5, 3, _paint[light - 1])
			if i < h - 5:
				_box(left + 2, y + i, int(width * 0.66), 3, _paint[light])
			if i < -h * 0.25:
				_box(left + 2, y + i, int(width * 0.40), 3, _paint[light + 1])


func _fir(x: int, y: int, h: int) -> void:
	var broad := _rng.randi_range(1, 4)
	for tier in 5:
		var cy := y - h + 34 - tier * 13
		var span := 24 - tier * 4 + broad
		# Silhueta irregular dos galhos baixos, com acúmulo de neve acima.
		for j in range(0, span, 3):
			var left := x - span + j
			var right := x + span - j - 3
			var top := cy - j - (j >> 1) + span / 2
			var weight := 10 + mini(j, 10)
			for k in 2:
				var tx := left if k == 0 else right
				var peak := top + _rng.randi_range(-2, 2)
				var droop := _rng.randi_range(0, 4)
				_box(tx, peak - 1, 4, weight + droop + 3, _paint[7])
				_box(tx, peak, 3, weight + droop - 2, _paint[9 if k == 0 else 8])
				_box(tx, peak, 3, 5 + droop, _paint[11 if k == 0 else 10])
				if j % 2 == 1:
					_box(tx, peak + weight - 3, 3, 4, _paint[8])
		_box(x - 5, cy - 15, 10, 19, _paint[9])
		_box(x - 3, cy - 9, 5, 16, _paint[10])
		_box(x, cy - 9, 4, 10, _paint[11])
	var tip := y - h - 43
	for j in 6:
		_box(x - j - 1, tip + j * 3, j * 2 + 3, 4, _paint[7])
		_box(x - j, tip + j * 3, j + 1, 3, _paint[11])
		_box(x + 1, tip + j * 3, j, 3, _paint[10])


func _cactus(x: int, y: int, h: int, n: int) -> void:
	_box(x - 9, y - h + 4, 18, h, _paint[7])
	_box(x - 6, y - h, 12, h, _paint[8])
	_box(x - 5, y - h + 3, 3, h - 5, _paint[11])
	_box(x + 1, y - h + 4, 3, h - 6, _paint[9])
	for d in [-1, 1]:
		var ht: int = y - 17 - 8 * d
		var sx: int = x + d * 16
		_box(sx - 6, ht - 14, 12, 21, _paint[7])
		_box(sx - 3, ht - 16, 7, 19, _paint[10])
		_box(x + 6 * d - 8, ht, 17, 10, _paint[8])
		_box(x + 6 * d - 8, ht, 17, 3, _paint[10])
	if n % 2 == 1:
		_box(x - 7, y - h - 3, 10, 6, _paint[6])
		_box(x - 5, y - h - 6, 5, 4, Color("ffb545"))


func _mushrooms(x: int, y: int, c: Color) -> void:
	for i in 3:
		var dx := x + 7 * i
		var dy := y + (6 if i % 2 == 0 else 0)
		_box(dx, dy, 3, 7, Color("e8d5b8"))
		_box(dx - 4, dy - 3, 11, 5, c.darkened(0.25))
		_box(dx - 2, dy - 5, 7, 4, c)
		_box(dx - 1, dy - 5, 2, 2, Color("fffce4"))


func _flowers(x: int, y: int, b: int) -> void:
	_spot(x + 3, y + 3, 15, 5, SHADE)
	if b == 1 or b == 7:
		_mushrooms(x - 6, y - 10, _paint[6])
		return
	for j in 6:
		var tx := x + _rng.randi_range(-13, 12)
		var ty := y + _rng.randi_range(-5, 6)
		_box(tx - 2, ty - 7, 5, 9, _paint[3])
		_box(tx + 2, ty - 5, 5, 3, _paint[3])
		_box(tx, ty - 6, 4, 2, _paint[5])
	for i in 3:
		var tx := x + (i - 1) * 9
		var ty := y - (9 if i != 1 else 16)
		_box(tx - 1, ty, 3, 11, _paint[3])
		_box(tx - 5, ty - 2, 11, 5, _paint[6].darkened(0.28))
		_box(tx - 2, ty - 6, 5, 10, _paint[6])
		_box(tx - 4, ty - 3, 9, 4, _paint[6])
		_box(tx - 1, ty - 2, 3, 3, SUN)


func _crystal(x: int, y: int, w: int, h: int, c: Color) -> void:
	var glow := c.lightened(0.42)
	_box(x - w, y - h + w, w * 2, h - w, c.darkened(0.45))
	_box(x - w + 2, y - h + w, w - 1, h - w - 2, c)
	_box(x + 1, y - h + w, w - 3, h - w - 2, c.darkened(0.18))
	_box(x - w + 2, y - h + w, 2, h - w - 5, glow)
	for i in range(0, w, 2):
		_box(x - i - 1, y - h + i, i + 1, 2, glow)
		_box(x, y - h + i, i + 1, 2, c)


func _rock(x: int, y: int, b: int, n: int) -> void:
	var mineral := Mat.source("rock", b, n)
	var slate := Mat.color(mineral)
	_spot(x + 5, y + 3, 22, 7, SHADE)
	_stone(x - 2, y, 16, 20 + n % 7, slate)
	_stone(x + 11, y + 3, 9, 13, slate.lightened(0.1))
	_stone(x - 14, y + 4, 7, 9, slate.darkened(0.14))
	_inclusions(x - 12, y - 14, mineral, slate, n)
	if b == 2:
		_spot(x - 4, y - 20 - n % 7, 11, 4, _paint[11])
	elif b == 6:
		_crystal(x + 8, y - 8, 6, 20, _paint[10])
	elif n % 2 == 1 and b != 3:
		_blade(x + 9, y + 5, true)


func _stone(x: int, y: int, w: int, h: int, color: Color) -> void:
	var glow := color.lightened(0.36)
	var dark := color.darkened(0.27)
	_box(x - w + 3, y - h, w * 2 - 6, h, INK)
	_box(x - w, y - h + 5, w * 2, h - 6, INK)
	_box(x - w + 2, y - h + 5, w * 2 - 4, h - 8, dark)
	_box(x - w + 5, y - h + 1, w * 2 - 10, h - 5, color)
	_box(x - w + 2, y - h + 4, w, h - 8, color)
	_box(x - w + 5, y - h + 1, w, 4, glow)
	_box(x - w + 3, y - h + 4, 4, maxi(2, h / 3), glow)
	_box(x - 2, y - 4, w, 2, dark)


func _wall(x: int, y: int, t: Vector2i, value: String, n: int) -> void:
	var south: String = _land.cell(t + Vector2i.DOWN)
	var north: String = _land.cell(t + Vector2i.UP)
	var exposed := south == "floor" or south.begins_with("piso:")
	var up := north == "floor" or north.begins_with("piso:")
	var lift := 15 if exposed else 3
	var cap := y + 48 - lift
	_box(x, y, 48, 48, _paint[7])
	if exposed:
		_box(x + 1, cap, 46, 12, _paint[8])
		for j in 5:
			var h := _rng.randi_range(6, 14)
			_box(x + j * 9 + 1, cap - 1, 8, h, _paint[9])
			_box(x + j * 9 + 1, cap - 1, 3, h - 4, _paint[10])
		_box(x, y + 48, 48, 6, SHADE)
	if up:
		_box(x, y - 4, 48, 7, SHADE)
	_box(x + 1, y, 46, 48 - lift, _paint[8])
	var cut := 15 + n % 18
	var stone := _paint[9].lightened((n % 7) * 0.017)
	var span := cap - y
	match n % 4:
		0:
			_slab(x, y, cut, span - 1, stone)
			_slab(x + cut, y, 48 - cut, span, stone.darkened(0.12))
		1, 2:
			var split := span / 2 + n % 4
			_slab(x, y, 48, split, stone)
			_slab(x, y + split, cut, span - split, stone.lightened(0.03))
			_slab(x + cut, y + split, 48 - cut, span - split, stone.darkened(0.05))
		_:
			_slab(x, y, 48, span, stone)
			for i in 4:
				_box(x + 8 + i * 3, y + 17 - i * 2, 4, 3, _paint[8])
	if value.begins_with("ore:"):
		var ore := Mat.color(value.substr(4))
		_spot(x + 24, y + 22, 17, 9, _paint[7])
		for i in 5:
			var dx := x + 10 + i * 7
			var dy := y + 20 + (i * 7 + n) % 11
			var h := _rng.randi_range(9, 17)
			_crystal(dx, dy, 5, h, ore)
			_box(dx - 2, dy - h + 1, 2, 3, Color("fff8e0"))
	elif n % 6 == 0:
		_box(x + 10, y + 14, 11, 3, _paint[8])
		_box(x + 18, y + 12, 7, 3, _paint[8])


func _slab(x: int, y: int, w: int, h: int, c: Color) -> void:
	var tilt := _rng.randi_range(0, 4)
	_box(x + 1, y, w - 2, h - 2, c.darkened(0.12))
	_box(x + 4, y + tilt, w - 9, h - tilt, c)
	_box(x + 2, y + 3, w - 6, h - 11, c)
	_box(x + 5, y + tilt, maxi(w / 2 - 1, 4), 3, _paint[10])
	_box(x + 7, y + tilt + 3, 4, 2, _paint[10])
	_box(x + w - 9, y + h - 5, 5, 4, _paint[8])
	_box(x + 2, y + tilt + 4, 6, 4, _paint[10])
	_box(x + w - 6, y + h - 9, 4, 5, _paint[8])


# A malha usa a matéria-prima gravada na peça mesmo fora do bioma de origem.
# Os entalhes variam pela célula, sem sorteios nem texturas adicionais.
func _construction(x: int, y: int, t: Vector2i, value: String, n: int) -> void:
	var kind := Mat.shape(value)
	var stock := Mat.material(value)
	var tone := Mat.color(stock)
	var timber := Mat.wood(stock)
	if kind == "cerca":
		_fence(x, y, t, tone, timber)
		return
	var paving := kind == "piso"
	if not paving:
		_box(x, y + 7, 48, 46, SHADE)
	if timber:
		_boards(x, y, tone, n, paving)
	else:
		_masonry(x, y, stock, tone, n, paving)


func _boards(x: int, y: int, tone: Color, n: int, paving: bool) -> void:
	var seam := tone.lerp(INK, 0.43 if paving else 0.68)
	var sun := tone.lightened(0.26)
	var recess := tone.lerp(INK, 0.25)
	_box(x, y, 48, 48, seam)
	# Réguas escalonadas no piso, tábuas inteiras travadas por vigas na parede.
	for row in 4:
		var top := y + row * 12
		var shape := n >> (row * 4)
		var board := tone if shape & 1 else tone.darkened(0.09)
		_box(x, top, 48, 11 if paving else 10, board)
		_box(x, top, 48, 1 if paving else 2, sun)
		var knot := x + 11 + (shape >> 1) % 21
		_box(knot - 7, top + 5, 18, 1, recess)
		if shape & 2:
			_box(knot, top + 4, 6, 4, recess)
			_box(knot + 1, top + 4, 4, 1, sun)
			_box(knot + 2, top + 5, 2, 2, seam)
		else:
			_box(knot + 6, top + 3, 10, 1, recess)
		if paving:
			var joint := x + 7 + shape % 5 + (row & 1) * 24
			_box(joint, top, 1, 11, seam)
			_box(joint + 3, top + 4, 2, 2, seam)
	if paving:
		return
	_box(x, y - 4, 48, 10, INK)
	_box(x, y - 3, 48, 5, sun)
	_box(x, y + 1, 48, 3, recess)
	for side in [x + 2, x + 37]:
		_box(side, y - 5, 9, 53, INK)
		_box(side + 1, y - 4, 7, 50, recess)
		_box(side + 1, y, 4, 45, tone)
		_box(side + 1, y - 4, 7, 4, sun)
		for joint in [y + 5, y + 35]:
			_box(side, joint, 9, 6, Color("423746"))
			_box(side + 1, joint, 7, 2, Color("857770"))
			_box(side + 3, joint + 1, 2, 2, Color("f3cb83"))


func _inclusions(x: int, y: int, stock: String, tone: Color, n: int) -> void:
	var light := tone.lightened(0.30)
	var dark := tone.lerp(INK, 0.41)
	match stock:
		"marmore", "quartzito":
			for i in 4:
				_box(x + 3 * i, y + 4 - i, 4, 1, dark if stock == "marmore" else light)
		"xisto", "arenito":
			_box(x, y + 1, 13, 2, dark)
			_box(x + 3, y + 4, 9, 1, light)
		_:
			_box(x + n % 3, y + 3, 3, 2, light)
			_box(x + 7, y + 1, 2, 2, dark)
			_box(x + 9, y + 4, 3, 1, light)


func _masonry(x: int, y: int, stock: String, tone: Color, n: int, paving: bool) -> void:
	# Juntas alternadas, pedra saliente na frente e capeamento iluminado.
	var mortar := tone.lerp(INK, 0.38 if paving else 0.80)
	var lip := tone.lightened(0.16 if paving else 0.30)
	_box(x, y, 48, 48, mortar)
	var height := 24 if paving else 13
	for row in (2 if paving else 3):
		var top := y + height * row + (0 if paving else 9)
		var left := x
		var width := 24 if paving or row % 2 == 0 else 12
		while left < x + 48:
			var grain := left / 12 + row + n
			var face := tone.darkened((grain % 4) * 0.035)
			if paving:
				_box(left + 1, top + 1, 23, 23, face)
				_box(left + 1, top + 1, 22, 1, lip)
				_box(left + 1, top + 2, 1, 20, lip)
				_inclusions(left + 4 + grain % 5, top + 5 + grain % 10, stock, face, grain)
			else:
				_box(left + 1, top + 2, width - 1, height - 4, face)
				_box(left + 3, top, width - 5, height - 1, face)
				_box(left + 2, top, width - 5, 2, lip)
				_box(left + 1, top + 2, 2, 3, lip)
				if width == 24:
					_inclusions(left + 5, top + 4, stock, face, grain)
			left += width
			width = mini(24, x + 48 - left)
	if not paving:
		_box(x, y - 4, 48, 14, INK)
		for i in 2:
			var edge := x + i * 24
			_box(edge + 1, y - 3, 23, 10, tone.darkened(0.16))
			_box(edge + 1, y - 3, 23, 7, lip)
			_box(edge + 3, y - 3, 15, 2, lip.lightened(0.39))


func _fence(x: int, y: int, t: Vector2i, tone: Color, timber: bool) -> void:
	# Consulta a grade, inclusive além da malha visível. A edição do terreno
	# invalida também o bloco vizinho, então retirar uma peça solta a junção.
	var north := _connects(t + Vector2i.UP)
	var south := _connects(t + Vector2i.DOWN)
	var east := _connects(t + Vector2i.RIGHT)
	var west := _connects(t + Vector2i.LEFT)
	var rail := tone if timber else Color("635665")
	var light := rail.lightened(0.31)
	var shade := rail.lerp(INK, 0.46)
	var vertical := north or south
	if vertical:
		var start := y if north else y + 22
		var height := (y + 48 if south else y + 24) - start
		_box(x + 24, start, 12, height, SHADE)
		_box(x + 18, start, 12, height, INK)
		_box(x + 20, start, 8, height, shade)
		_box(x + 20, start, 5, height, rail)
		_box(x + 20, start, 2, height, light)
	if not vertical or east or west:
		var start := x if not vertical or west else x + 24
		var width := 48 if not vertical or (west and east) else 24
		_box(start, y + 32, width, 7, SHADE)
		for top in [y + 6, y + 21]:
			_box(start, top, width, 9, INK)
			_box(start, top + 1, width, 6, shade)
			_box(start, top + 1, width, 4, rail)
			_box(start, top + 1, width, 2, light)
		if not vertical:
			var half := 6 if timber else 9
			if not west:
				_post(x + half, y, tone, timber)
			if not east:
				_post(x + 48 - half, y, tone, timber)
	if vertical or (west and east):
		_post(x + 24, y, tone, timber)


func _connects(t: Vector2i) -> bool:
	return Mat.shape(_land.cell(t)) in ["cerca", "built"]


func _post(x: int, y: int, tone: Color, timber: bool) -> void:
	var w := 6 if timber else 9
	_box(x - w, y - 1, w * 2, 39, INK)
	_box(x - w + 2, y, w * 2 - 4, 36, tone.lerp(INK, 0.35))
	_box(x - w + 2, y, w, 34, tone)
	_box(x - w, y - 3, w * 2, 7, INK)
	_box(x - w + 1, y - 2, w * 2 - 2, 4, tone.lightened(0.34))
	_box(x - w + 2, y - 2, w, 2, tone.lightened(0.59))
	for top in [y + 9, y + 24]:
		if timber:
			_box(x - 2, top, 4, 4, INK)
			_box(x - 2, top, 3, 2, Color("cec1aa"))
		else:
			_box(x - w + 1, top, w * 2 - 2, 2, INK)
			_box(x - w + 2, top + 2, w + 1, 2, tone.lightened(0.29))
