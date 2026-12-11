extends RefCounted
## 0.8.0: leitura de um mapa (MapDefinition): terreno, bioma e densidade de cada tile, a partir das imagens.
##
## Não cria nenhum nó: só responde perguntas ("que terreno tem no tile X?"). As imagens são lidas direto dos bytes
## (sem converter a imagem inteira no início), então abrir um mapa grande é instantâneo; cada chunk lê só o pedaço
## dele. Tiles fora da imagem usam outside_terrain_id (borda do mundo, bloqueada).
##
## Coordenadas:
##   tile GLOBAL (do mundo) = tile LOCAL + def.world_offset.  Pixel da imagem = tile LOCAL + def.origin_pixel.
##   Na superfície world_offset = (0, 0): o tile (0, 0) é o canto do mapa antigo (0.7.1), como sempre foi.

const MapDefinition = preload("res://scripts/world/data/map_definition.gd")
const TerrainDefinition = preload("res://scripts/world/data/terrain_definition.gd")
const BiomeDefinition = preload("res://scripts/world/data/biome_definition.gd")
const WorldMarker = preload("res://scripts/world/data/world_marker.gd")
const WorldRegion = preload("res://scripts/world/data/world_region.gd")

const TILE := 32

var def: MapDefinition
var map_id: String = ""
## Listas compartilhadas do mundo (o índice é o número usado nos blocos de terreno).
var terrains: Array = []
var biomes: Array = []
var terrain_index: Dictionary = {}   # terrain_id -> int
var biome_index: Dictionary = {}     # biome_id -> int

## Retângulo do mapa em tiles GLOBAIS (o tamanho da imagem de terreno).
var bounds_tiles: Rect2i = Rect2i()
## Retângulo do mapa antigo em tiles GLOBAIS (Rect2i() = não tem).
var legacy_tiles: Rect2i = Rect2i()

var outside_terrain: int = 0
var default_terrain: int = 0
var default_biome: int = 0
## Tiles extra que bloqueiam (objetos com colisão do mapa antigo). Preenchido pelo mundo.
var extra_solid: Dictionary = {}

var _t := {}   # imagem de terreno: {"data", "w", "h", "bpp"}
var _b := {}
var _d := {}
var _terrain_by_color: Dictionary = {}
var _biome_by_color: Dictionary = {}
var _blocks: PackedByteArray = PackedByteArray()   # por terreno: 1 = bloqueia
var _water: PackedByteArray = PackedByteArray()    # por terreno: profundidade
var _buildable: PackedByteArray = PackedByteArray()
var _priority: PackedInt32Array = PackedInt32Array()
var _region_list: Array = []
var _marker_list: Array = []


func setup(map_def: MapDefinition, terrain_list: Array, biome_list: Array) -> void:
	def = map_def
	map_id = def.map_id
	terrains = terrain_list
	biomes = biome_list
	for i in terrains.size():
		var t: TerrainDefinition = terrains[i]
		terrain_index[t.terrain_id] = i
		_terrain_by_color[_color_key(t.map_color)] = i
		_blocks.append(1 if t.blocks_movement else 0)
		_water.append(t.water_depth)
		_buildable.append(1 if t.allows_building else 0)
		_priority.append(t.priority)
	for i in biomes.size():
		var b: BiomeDefinition = biomes[i]
		biome_index[b.biome_id] = i
		_biome_by_color[_color_key(b.map_color)] = i
	default_terrain = int(terrain_index.get(def.default_terrain_id, 0))
	outside_terrain = int(terrain_index.get(def.outside_terrain_id, default_terrain))
	default_biome = int(biome_index.get(def.default_biome_id, 0))
	_t = _image_info(def.terrain_image)
	_b = _image_info(def.biome_image)
	_d = _image_info(def.density_image)
	if _t.is_empty():
		push_error("Mapa '%s': imagem de terreno ausente ou inválida." % map_id)
		bounds_tiles = Rect2i(def.world_offset, Vector2i(16, 16))
	else:
		bounds_tiles = Rect2i(def.world_offset - def.origin_pixel, Vector2i(int(_t["w"]), int(_t["h"])))
	if def.legacy_rect.size != Vector2i.ZERO:
		legacy_tiles = Rect2i(def.legacy_rect.position + def.world_offset, def.legacy_rect.size)
	_region_list = def.regions.duplicate()
	_marker_list = def.markers.duplicate()


static func _color_key(c: Color) -> int:
	return (c.r8 << 16) | (c.g8 << 8) | c.b8


## Aceita uma Image (importador "Image") ou uma textura. Guarda os bytes crus (RGB8, RGBA8 ou L8).
func _image_info(res: Resource) -> Dictionary:
	var img: Image = null
	if res is Image:
		img = res as Image
	elif res is Texture2D:
		img = (res as Texture2D).get_image()
	if img == null or img.is_empty():
		return {}
	if img.is_compressed():
		img = img.duplicate() as Image
		img.decompress()
	var bpp: int = 0
	match img.get_format():
		Image.FORMAT_RGB8:
			bpp = 3
		Image.FORMAT_RGBA8:
			bpp = 4
		Image.FORMAT_L8:
			bpp = 1
		_:
			img = img.duplicate() as Image
			img.convert(Image.FORMAT_RGBA8)
			bpp = 4
	return {"data": img.get_data(), "w": img.get_width(), "h": img.get_height(), "bpp": bpp}


# ---------------------------------------------------------------- consultas por tile

func local_of(world_tile: Vector2i) -> Vector2i:
	return world_tile - def.world_offset


func world_of(local_tile: Vector2i) -> Vector2i:
	return local_tile + def.world_offset


func contains_tile(world_tile: Vector2i) -> bool:
	return bounds_tiles.has_point(world_tile)


func is_legacy_tile(world_tile: Vector2i) -> bool:
	return legacy_tiles.size != Vector2i.ZERO and legacy_tiles.has_point(world_tile)


## Índice do terreno no tile GLOBAL.
func terrain_at(world_tile: Vector2i) -> int:
	if _t.is_empty():
		return default_terrain
	var px: int = world_tile.x - def.world_offset.x + def.origin_pixel.x
	var py: int = world_tile.y - def.world_offset.y + def.origin_pixel.y
	return _terrain_pixel(px, py)


func _terrain_pixel(px: int, py: int) -> int:
	var w: int = _t["w"]
	if px < 0 or py < 0 or px >= w or py >= int(_t["h"]):
		return outside_terrain
	var data: PackedByteArray = _t["data"]
	var bpp: int = _t["bpp"]
	var i: int = (py * w + px) * bpp
	var key: int
	if bpp == 1:
		key = (data[i] << 16) | (data[i] << 8) | data[i]
	else:
		key = (data[i] << 16) | (data[i + 1] << 8) | data[i + 2]
	var found: Variant = _terrain_by_color.get(key)
	if found != null:
		return found
	return _nearest_color(key, _terrain_by_color, terrains, default_terrain)


## Cor fora da paleta (pintura com antisserrilhado, por exemplo): usa a cor conhecida mais parecida e lembra.
func _nearest_color(key: int, table: Dictionary, defs: Array, fallback: int) -> int:
	var r: int = (key >> 16) & 255
	var g: int = (key >> 8) & 255
	var b: int = key & 255
	var best: int = fallback
	var best_d: int = 1 << 30
	for i in defs.size():
		var c: Color = defs[i].get("map_color")
		var d: int = (c.r8 - r) * (c.r8 - r) + (c.g8 - g) * (c.g8 - g) + (c.b8 - b) * (c.b8 - b)
		if d < best_d:
			best_d = d
			best = i
	table[key] = best
	return best


## Índice do bioma no tile GLOBAL.
func biome_at(world_tile: Vector2i) -> int:
	if _b.is_empty():
		return default_biome
	var s: int = maxi(1, def.biome_scale)
	var px: int = floori(float(world_tile.x - def.world_offset.x + def.origin_pixel.x) / s)
	var py: int = floori(float(world_tile.y - def.world_offset.y + def.origin_pixel.y) / s)
	var w: int = _b["w"]
	if px < 0 or py < 0 or px >= w or py >= int(_b["h"]):
		return default_biome
	var data: PackedByteArray = _b["data"]
	var bpp: int = _b["bpp"]
	var i: int = (py * w + px) * bpp
	var key: int = (data[i] << 16) | (data[i + 1] << 8) | data[i + 2] if bpp >= 3 else 0
	var found: Variant = _biome_by_color.get(key)
	if found != null:
		return found
	return _nearest_color(key, _biome_by_color, biomes, default_biome)


## Densidade de vegetação (0 a 1) no tile GLOBAL. Sem imagem = 1.
func density_at(world_tile: Vector2i) -> float:
	if _d.is_empty():
		return 1.0
	var s: int = maxi(1, def.density_scale)
	var px: int = floori(float(world_tile.x - def.world_offset.x + def.origin_pixel.x) / s)
	var py: int = floori(float(world_tile.y - def.world_offset.y + def.origin_pixel.y) / s)
	var w: int = _d["w"]
	if px < 0 or py < 0 or px >= w or py >= int(_d["h"]):
		return 0.0
	var data: PackedByteArray = _d["data"]
	return float(data[(py * w + px) * int(_d["bpp"])]) / 255.0


## Bloco de terrenos (índices) começando no tile GLOBAL `origin`, `size` tiles, linha por linha.
func terrain_block(origin: Vector2i, size: Vector2i) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(size.x * size.y)
	var px0: int = origin.x - def.world_offset.x + def.origin_pixel.x
	var py0: int = origin.y - def.world_offset.y + def.origin_pixel.y
	var i: int = 0
	for y in size.y:
		for x in size.x:
			out[i] = terrain_at_pixel_fast(px0 + x, py0 + y)
			i += 1
	return out


func terrain_at_pixel_fast(px: int, py: int) -> int:
	if _t.is_empty():
		return default_terrain
	return _terrain_pixel(px, py)


# ---------------------------------------------------------------- regras do terreno

func terrain_blocks(index: int) -> bool:
	return index >= 0 and index < _blocks.size() and _blocks[index] == 1


func terrain_water_depth(index: int) -> int:
	return _water[index] if index >= 0 and index < _water.size() else 0


func terrain_buildable(index: int) -> bool:
	return index >= 0 and index < _buildable.size() and _buildable[index] == 1


func terrain_priority(index: int) -> int:
	return _priority[index] if index >= 0 and index < _priority.size() else 0


func terrain_def(index: int) -> TerrainDefinition:
	return terrains[index] if index >= 0 and index < terrains.size() else null


func biome_def(index: int) -> BiomeDefinition:
	return biomes[index] if index >= 0 and index < biomes.size() else null


## O tile GLOBAL bloqueia a passagem (terreno bloqueado, fora do mapa ou objeto sólido do mapa antigo)?
func is_tile_blocked(world_tile: Vector2i) -> bool:
	if not bounds_tiles.has_point(world_tile):
		return true
	if extra_solid.has(world_tile):
		return true
	return terrain_blocks(terrain_at(world_tile))


## Retângulos (tiles GLOBAIS) de terreno bloqueado dentro de `rect`, juntando tiles vizinhos (menos formas de colisão).
func blocked_rects(rect: Rect2i) -> Array:
	var block: PackedByteArray = terrain_block(rect.position, rect.size)
	var w: int = rect.size.x
	var h: int = rect.size.y
	var solid := PackedByteArray()
	solid.resize(w * h)
	for i in w * h:
		solid[i] = 1 if _blocks[block[i]] == 1 else 0
	return greedy_rects(solid, w, h, rect.position)


## Junta células marcadas (1) em retângulos: anda por linhas, estica para a direita e depois para baixo.
static func greedy_rects(mask: PackedByteArray, w: int, h: int, offset: Vector2i) -> Array:
	var used := mask.duplicate()
	var out: Array = []
	for y in h:
		for x in w:
			if used[y * w + x] != 1:
				continue
			var rw: int = 1
			while x + rw < w and used[y * w + x + rw] == 1:
				rw += 1
			var rh: int = 1
			var grow: bool = true
			while grow and y + rh < h:
				for xx in range(x, x + rw):
					if used[(y + rh) * w + xx] != 1:
						grow = false
						break
				if grow:
					rh += 1
			for yy in range(y, y + rh):
				for xx in range(x, x + rw):
					used[yy * w + xx] = 2
			out.append(Rect2i(offset.x + x, offset.y + y, rw, rh))
	return out


# ---------------------------------------------------------------- lugares

func markers() -> Array:
	return _marker_list


func find_marker(marker_id: String) -> WorldMarker:
	for m in _marker_list:
		if str(m.get("marker_id")) == marker_id:
			return m
	return null


## Tile GLOBAL de um marcador.
func marker_world_tile(m: WorldMarker) -> Vector2i:
	return m.tile + def.world_offset


## Região com nome que contém o tile GLOBAL (a primeira da lista vence), ou null.
func region_at(world_tile: Vector2i) -> WorldRegion:
	var local: Vector2i = local_of(world_tile)
	for r in _region_list:
		var reg: WorldRegion = r
		if reg.rect.has_point(local):
			return reg
	return null


func spawn_tile_world() -> Vector2i:
	return def.spawn_tile + def.world_offset


## Retângulo do mapa em pixels de mundo.
func bounds_px() -> Rect2:
	return Rect2(Vector2(bounds_tiles.position * TILE), Vector2(bounds_tiles.size * TILE))
