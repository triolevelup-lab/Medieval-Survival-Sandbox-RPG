extends Node2D
## O terreno é consultável sem montar o mundo inteiro. Só a janela da câmera
## conserva comandos de desenho. As chaves de gravação são coordenadas de tile.

const BLOCK := preload("res://bruma/bloco.gd")
const TILE := 48
const CHUNK := 8
const BIOMES := [0, 3, 5, 6, 7, 2, 6]
const MINERALS := [
	"cobre", "ferro", "carvao", "prata", "ouro", "lapis",
	"diamante", "rubi", "esmeralda", "ametista", "safira", "titanio"
]
const TREE_CHANCE := [42, 220, 96, 27, 146, 154, 52, 204]
const FLOWER_CHANCE := [49, 38, 24, 22, 61, 47, 40, 45]
const ROCK_CHANCE := [25, 33, 55, 72, 21, 25, 58, 32]
const EMPTY_RECT := Rect2i(0, 0, 0, 0)

var realm: int
var world_key: int
var side: int
var _half: int
var _salt: int
var _edits: Dictionary
var _free := {}
var _natural := {}
var _blocks := {}
var _objects := Node2D.new()
var _window := EMPTY_RECT
var _warp := FastNoiseLite.new()
var _streams := FastNoiseLite.new()
var _woods := FastNoiseLite.new()
var _pockets := FastNoiseLite.new()
var grass := FastNoiseLite.new()
var palettes: Array = []


static func realm_color(key: int) -> Color:
	var hue := float(hash(key) % 3600) / 3600.0
	return Color.from_hsv(hue, 0.56, 0.84)


func setup(key: int, dimension: int, width: int, edits: Dictionary) -> void:
	for chunk in _blocks:
		_release(chunk)
	_blocks.clear()
	_free.clear()
	_natural.clear()
	_window = EMPTY_RECT
	world_key = key
	realm = dimension
	side = width
	_half = side >> 1
	_edits = edits
	_salt = (hash(key) ^ (realm * 982451653)) & 0x7fffffff
	_configure(_warp, 1, 0.028, 2)
	_configure(_streams, 2, 0.018, 2)
	_configure(_woods, 3, 0.081, 2)
	_configure(_pockets, 4, 0.055, 2)
	_configure(grass, 5, 0.35, 3)
	palettes = BLOCK.palettes(realm, realm_color(world_key))
	if not _objects.is_inside_tree() and _objects.get_parent() == null:
		_objects.name = "Vegetacao"
		add_child(_objects)


func _configure(noise: FastNoiseLite, channel: int, frequency: float, octaves: int) -> void:
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.seed = _salt ^ (channel * 66589)
	noise.frequency = frequency
	noise.fractal_octaves = octaves
	noise.fractal_gain = 0.39


## O resultado não depende da ordem em que os blocos entraram na câmera.
func grain(t: Vector2i) -> int:
	var n := (t.x * 73856093 ^ t.y * 19349663 ^ _salt) & 0x7fffffff
	n = ((n ^ (n >> 16)) * 0x45d9f3b) & 0x7fffffff
	n = ((n ^ (n >> 16)) * 0x45d9f3b) & 0x7fffffff
	return n ^ (n >> 16)


func biome(tile: Vector2i) -> int:
	if realm < 0:
		return 8
	if realm > 0:
		return BIOMES[mini(realm, 6)]
	if Vector2((tile.x - 6.) / 34., (tile.y + 6.) / 16.).length_squared() < 1. or (absi(tile.x) < 11 and absi(tile.y) < 8):
		return 0
	# As linhas deslocadas impedem que quatro regiões se encontrem em cruz.
	var yy := tile.y + 16.0 + _warp.get_noise_2d(tile.x, tile.y) * 14.0
	var row := floori(yy / 32.0)
	var xx := tile.x + 16.0 + (row & 1) * 15.0 + _warp.get_noise_2d(tile.y + 313, tile.x - 78) * 14.0
	var col := floori(xx / 32.0)
	var step_x := 1 + ((_salt >> 2) & 2)
	var step_y := 2 + ((_salt >> 5) & 4)
	return (col * step_x + row * step_y) & 7


func reserve(tile: Vector2i, half: int) -> void:
	for y in range(tile.y - half, tile.y + half + 1):
		for x in range(tile.x - half, tile.x + half + 1):
			_free[Vector2i(x, y)] = true


func cell(tile: Vector2i) -> String:
	if tile.x < -_half or tile.y < -_half or tile.x >= _half or tile.y >= _half:
		return "border"
	if not _edits.is_empty():
		var key := "%d,%d" % [tile.x, tile.y]
		if _edits.has(key):
			return _edits[key]
	if (absi(tile.x) <= 9 and absi(tile.y) <= 6) or _free.has(tile):
		return "floor"
	if _natural.has(tile):
		return _natural[tile]
	# O cache só acelera sondagens locais. Voar por todo o mapa não o faz crescer.
	if _natural.size() >= 8192:
		_natural.clear()
	var value := _underground(tile) if realm < 0 else _surface(tile)
	_natural[tile] = value
	return value


func _surface(t: Vector2i) -> String:
	var b := biome(t)
	var n := grain(t)
	var x := float(t.x)
	var y := float(t.y)
	var basin := _streams.get_noise_2d(x, y)
	var width := 0.066 if b != 5 else 0.138
	if b == 3:
		width = 0.029
	var river := absf(basin) < width or basin < -0.61
	# Pequenos vaus atravessam os rios, inclusive o curso junto à clareira.
	if realm == 0 and Vector2((x - 6.) / 36., (y + 6.) / 18.).length_squared() < 1.:
		river = false
	elif absf(x) < 19 and absf(y) < 14:
		var bend := x - 12.5 + 1.55 * sin(y * 0.31 + float(_salt % 6))
		river = absf(bend) < 1.45 and absi(t.y - 3) > 1
	elif absi(posmod(t.x, 37) - 17) <= 1 or absi(posmod(t.y, 37) - 17) <= 1:
		river = false
	if river:
		return "water"
	var local := _woods.get_noise_2d(x, y)
	var trees := int(TREE_CHANCE[b]) + int(165.0 * local)
	if absf(x) < 16 and absf(y) < 10:
		trees = maxi(trees, 161)
	var roll := n % 1000
	if roll < trees:
		return "tree"
	if (n >> 12) % 1000 < int(ROCK_CHANCE[b]):
		return "rock"
	if (n >> 20) % 1000 < int(FLOWER_CHANCE[b]):
		return "flower"
	return "floor"


func _underground(t: Vector2i) -> String:
	# Duas galerias sinuosas atravessam a câmara de chegada. Os outros
	# corredores conectam salões naturais e deixam paredes para escavar.
	var x := float(t.x)
	var y := float(t.y)
	if absf(y - sin(x * 0.14) * 3.4) < 1.65 or absf(x + cos(y * 0.13) * 3.0) < 1.65:
		return "floor"
	var room := _pockets.get_noise_2d(x, y)
	if room > 0.14 or absf(_woods.get_noise_2d(x, y)) < 0.113:
		return "floor"
	var n := grain(t)
	var patch := Vector2i(floori(x / 4), floori(y / 4))
	var vein := grain(patch + Vector2i(177, -491))
	if n % 100 < (31 if vein % 7 < 2 else 3):
		var material := (vein >> 8) % MINERALS.size()
		if n % 4 == 0:
			material %= 3
		return "ore:" + MINERALS[material]
	return "wall"


func edit(tile: Vector2i, value: String) -> void:
	if tile.x < -_half or tile.y < -_half or tile.x >= _half or tile.y >= _half:
		return
	_edits["%d,%d" % [tile.x, tile.y]] = value
	var first := _chunk_at(tile - Vector2i.ONE)
	var last := _chunk_at(tile + Vector2i.ONE)
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var chunk := Vector2i(x, y)
			if _blocks.has(chunk):
				for layer in _blocks[chunk]:
					layer.queue_redraw()


func _chunk_at(tile: Vector2i) -> Vector2i:
	return Vector2i(floori(float(tile.x) / CHUNK), floori(float(tile.y) / CHUNK))


func _release(chunk: Vector2i) -> void:
	for node in _blocks[chunk]:
		node.get_parent().remove_child(node)
		node.queue_free()


func focus(pos: Vector2) -> void:
	# Margem inferior maior para as copas que passam do limite do bloco.
	var center := Vector2i((pos / TILE).floor())
	var first := _chunk_at(center - Vector2i(15, 9))
	var last := _chunk_at(center + Vector2i(15, 11))
	var next := Rect2i(first, last - first + Vector2i.ONE)
	if next == _window:
		return
	for coord in _blocks.keys():
		if not next.has_point(coord):
			_release(coord)
			_blocks.erase(coord)
	var order := 0
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var c := Vector2i(x, y)
			if not _window.has_point(c):
				var ground := BLOCK.new()
				var props := BLOCK.new()
				ground.setup(self, c, false)
				props.setup(self, c, true)
				add_child(ground)
				_objects.add_child(props)
				_blocks[c] = [ground, props]
			_objects.move_child(_blocks[c][1], order)
			order += 1
	move_child(_objects, -1)
	_window = next

## Escolhe um afloramento por relevo, pedras e acesso pela face sul.
## Nunca usa a lista de edições do jogador para mudar a entrada no retorno.
func grotto() -> Vector2i:
	var best := -INF
	var site := Vector2i.ZERO
	for y in range(13, 30, 2):
		for x in range(-12, 11, 2):
			var p := Vector2i(x,y)
			var score := _warp.get_noise_2d(x,y) * 3.0 + (grain(p) % 10) * .04
			for dy in range(-3, 3):
				for dx in range(-3, 4):
					var cell_type := _surface(p + Vector2i(dx,dy))
					if cell_type == "water": score -= 7.0
					elif dy <= 0 and cell_type == "rock": score += 2.0
					elif dy > 0 and cell_type == "floor": score += .1
			if score > best:
				best = score
				site = p
	for y in range(-3, 3):
		var w := 3 if y <= 0 else 1
		for x in range(-w,w+1):
			_free[site + Vector2i(x,y)] = true
	return site
