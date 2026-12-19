extends RefCounted
## 0.8.0: monta, no início do jogo, o TileSet dos terrenos a partir das definições (TerrainDefinition).
## Cada imagem vira uma fonte de atlas. Só os tiles realmente usados são criados. A animação da água é a
## animação de tiles do próprio Godot: todos os tiles de água animam juntos, sem custo por tile no script.
##
## O mapa antigo (camadas Ground/Objects/Canopy de world.tscn) continua usando assets/tilesets/medieval_tileset.tres,
## sem nenhuma mudança.

const TerrainDefinition = preload("res://scripts/world/data/terrain_definition.gd")
const TILE := Vector2i(32, 32)

var tileset: TileSet
## Fonte do atlas do tileset original (decoração: flores, tufos, pedrinhas).
var decor_source: int = -1
## 0.10.0: fonte da decoração dos biomas que têm imagem própria (biome_id -> id da fonte).
var decor_source_by_biome: Dictionary = {}

var _source_by_texture: Dictionary = {}   # caminho/ID da textura -> id da fonte
## Por índice de terreno:
var full_source := PackedInt32Array()
var full_coords: Array = []   # Array[Array[Vector2i]]
var edge_source := PackedInt32Array()
var edge_origin: Array = []   # Array[Vector2i]
## 0.10.1: lado do bloco sem emenda (0 = tiles cheios sorteados) e se as bordas também são por posição.
var pattern := PackedInt32Array()
var pattern_edges := PackedByteArray()
## 0.10.1: margem (bordas com acabamento): fonte, número de variações e, por terreno, quais terrenos a ativam.
var shore_source := PackedInt32Array()
var shore_variants := PackedInt32Array()
var shore_partners: Array = []   # Array[PackedByteArray], 1 = terreno parceiro
var problems: Array = []


func build(terrains: Array, decor_texture: Texture2D, decor_tiles: Array, biomes: Array = []) -> TileSet:
	tileset = TileSet.new()
	tileset.tile_size = TILE
	var id_index := {}
	for i in terrains.size():
		id_index[(terrains[i] as TerrainDefinition).terrain_id] = i
	for i in terrains.size():
		var t: TerrainDefinition = terrains[i]
		var fs: int = -1
		var coords: Array = []
		var pat: int = t.pattern_size if t.mode == TerrainDefinition.Mode.CORNER16 else 0
		if pat > 0 and t.full_tiles.size() != pat * pat:
			problems.append("terreno '%s': pattern_size %d pede %d tiles cheios (tem %d)" % [t.terrain_id, pat, pat * pat, t.full_tiles.size()])
			pat = 0
		if t.full_texture != null and not t.full_tiles.is_empty():
			fs = _source_for(t.full_texture)
			for c in t.full_tiles:
				if _ensure_tile(fs, c, t) or pat > 0:
					coords.append(c)   # por posição: a ordem da lista é a posição (não pode pular nenhum)
		var es: int = -1
		var rows: int = pat * pat if pat > 0 and t.pattern_edges else 1
		if t.edge_texture != null:
			es = _source_for(t.edge_texture)
			var first: int = 1 if t.mode == TerrainDefinition.Mode.CORNER16 else 0
			var last: int = 14 if t.mode == TerrainDefinition.Mode.CORNER16 else 15
			for r in rows:
				for m in range(first, last + 1):
					_ensure_tile(es, t.edge_origin + Vector2i(m, r), t)
		pattern.append(pat)
		pattern_edges.append(1 if rows > 1 else 0)
		var ss: int = -1
		var partners := PackedByteArray()
		partners.resize(terrains.size())
		if t.shore_texture != null and t.mode == TerrainDefinition.Mode.CORNER16 and es >= 0:
			ss = _source_for(t.shore_texture)
			for v in t.shore_variants:
				for p in 4:
					for m in range(1, 15):
						if not _ensure_tile(ss, Vector2i(m, v * 4 + p), null):
							ss = -1
			for pid in t.shore_next_to:
				if id_index.has(pid):
					partners[int(id_index[pid])] = 1
				else:
					problems.append("terreno '%s': shore_next_to tem um terreno que não existe: '%s'" % [t.terrain_id, pid])
		shore_source.append(ss)
		shore_variants.append(maxi(1, t.shore_variants))
		shore_partners.append(partners)
		full_source.append(fs)
		full_coords.append(coords)
		edge_source.append(es)
		edge_origin.append(t.edge_origin)
		if t.mode == TerrainDefinition.Mode.CORNER16 and coords.is_empty():
			problems.append("terreno '%s' sem tile cheio" % t.terrain_id)
	if decor_texture != null:
		decor_source = _source_for(decor_texture)
		for c in decor_tiles:
			_ensure_tile(decor_source, c, null)
	# 0.10.0: decoração com imagem própria do bioma; tiles de várias células para desenhos maiores que 32 px
	for b in biomes:
		var tex: Texture2D = b.get("decor_texture")
		if tex == null:
			continue
		var sid: int = _source_for(tex)
		decor_source_by_biome[str(b.get("biome_id"))] = sid
		var list: Array = b.get("decor_tiles")
		for c in list:
			_ensure_sized_tile(sid, c, b.call("decor_size", c))
	return tileset


## 0.10.0: fonte de decoração de um bioma (a imagem dele ou, sem imagem própria, o tileset original).
func decor_source_for(biome: Resource) -> int:
	if biome == null:
		return decor_source
	return int(decor_source_by_biome.get(str(biome.get("biome_id")), decor_source))


## 0.10.0: tile de `size` células. O Godot desenha um tile grande centrado na célula; texture_origin sobe o desenho
## para a base dele coincidir com a base da célula (o desenho fica "em pé" na célula onde nasceu).
func _ensure_sized_tile(source_id: int, coords: Vector2i, size: Vector2i) -> bool:
	var src := tileset.get_source(source_id) as TileSetAtlasSource
	var grid: Vector2i = src.get_atlas_grid_size()
	if coords.x < 0 or coords.y < 0 or coords.x + size.x > grid.x or coords.y + size.y > grid.y:
		problems.append("tile %s (%s) fora da imagem %s" % [coords, size, src.texture.resource_path])
		return false
	if src.has_tile(coords):
		return true
	if not src.has_room_for_tile(coords, size, 1, Vector2i.ZERO, 1):
		problems.append("tile %s (%s) ocupado em %s" % [coords, size, src.texture.resource_path])
		return false
	src.create_tile(coords, size)
	if size.y > 1:
		src.get_tile_data(coords, 0).texture_origin = Vector2i(0, (size.y - 1) * TILE.y / 2)
	return true


func _source_for(tex: Texture2D) -> int:
	var key: String = tex.resource_path if tex.resource_path != "" else str(tex.get_instance_id())
	if _source_by_texture.has(key):
		return _source_by_texture[key]
	var src := TileSetAtlasSource.new()
	src.texture = tex
	src.texture_region_size = TILE
	var id: int = tileset.add_source(src)
	_source_by_texture[key] = id
	return id


func _ensure_tile(source_id: int, coords: Vector2i, t: TerrainDefinition) -> bool:
	var src := tileset.get_source(source_id) as TileSetAtlasSource
	var grid: Vector2i = src.get_atlas_grid_size()
	if coords.x < 0 or coords.y < 0 or coords.x >= grid.x or coords.y >= grid.y:
		problems.append("tile %s fora da imagem %s" % [coords, src.texture.resource_path])
		return false
	if src.has_tile(coords):
		return true
	if not src.has_room_for_tile(coords, Vector2i.ONE, 1, Vector2i.ZERO, 1):
		problems.append("tile %s ocupado em %s" % [coords, src.texture.resource_path])
		return false
	src.create_tile(coords)
	if t != null and t.animation_frames > 1:
		var off: Vector2i = t.frame_offset
		if off.x == 0 and off.y > 0:
			src.set_tile_animation_columns(coords, 1)
			src.set_tile_animation_separation(coords, Vector2i(0, off.y - 1))
		elif off.y == 0 and off.x > 0:
			src.set_tile_animation_columns(coords, 0)
			src.set_tile_animation_separation(coords, Vector2i(off.x - 1, 0))
		else:
			problems.append("terreno '%s': frame_offset precisa ser só horizontal ou só vertical" % t.terrain_id)
			return true
		var rows_needed: int = coords.y + off.y * (t.animation_frames - 1)
		var cols_needed: int = coords.x + off.x * (t.animation_frames - 1)
		if rows_needed >= grid.y or cols_needed >= grid.x:
			problems.append("terreno '%s': a imagem não tem os %d quadros da animação" % [t.terrain_id, t.animation_frames])
			return true
		src.set_tile_animation_frames_count(coords, t.animation_frames)
		var duration: float = 1.0 / maxf(0.1, t.animation_fps)
		for f in t.animation_frames:
			src.set_tile_animation_frame_duration(coords, f, duration)
	return true


func full_tile(terrain: int, h: int) -> Vector2i:
	var list: Array = full_coords[terrain]
	if list.is_empty():
		return Vector2i(-1, -1)
	return list[h % list.size()]


func edge_tile(terrain: int, mask: int) -> Vector2i:
	return edge_origin[terrain] + Vector2i(mask, 0)


## 0.10.1: tile cheio da célula (gx, gy): por posição nos terrenos com bloco sem emenda, sorteado (h) nos outros.
func full_tile_at(terrain: int, h: int, gx: int, gy: int) -> Vector2i:
	var p: int = pattern[terrain]
	if p <= 0:
		return full_tile(terrain, h)
	var list: Array = full_coords[terrain]
	return list[posmod(gy, p) * p + posmod(gx, p)]


## 0.10.1: tile de borda da célula (gx, gy): a mesma peça de posição do tile cheio, recortada pela máscara.
func edge_tile_at(terrain: int, mask: int, gx: int, gy: int) -> Vector2i:
	if pattern_edges[terrain] == 0:
		return edge_tile(terrain, mask)
	var p: int = pattern[terrain]
	return edge_origin[terrain] + Vector2i(mask, posmod(gy, p) * p + posmod(gx, p))


## 0.10.1: tile de margem da célula (gx, gy) para a máscara do terreno; h = sorteio fixo do bloco (gx >> 1, gy).
func shore_tile(terrain: int, mask: int, gx: int, gy: int, h: int) -> Vector2i:
	var v: int = h % shore_variants[terrain]
	return Vector2i(mask, v * 4 + posmod(gy, 2) * 2 + posmod(gx, 2))
