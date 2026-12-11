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

var _source_by_texture: Dictionary = {}   # caminho/ID da textura -> id da fonte
## Por índice de terreno:
var full_source := PackedInt32Array()
var full_coords: Array = []   # Array[Array[Vector2i]]
var edge_source := PackedInt32Array()
var edge_origin: Array = []   # Array[Vector2i]
var problems: Array = []


func build(terrains: Array, decor_texture: Texture2D, decor_tiles: Array) -> TileSet:
	tileset = TileSet.new()
	tileset.tile_size = TILE
	for i in terrains.size():
		var t: TerrainDefinition = terrains[i]
		var fs: int = -1
		var coords: Array = []
		if t.full_texture != null and not t.full_tiles.is_empty():
			fs = _source_for(t.full_texture)
			for c in t.full_tiles:
				if _ensure_tile(fs, c, t):
					coords.append(c)
		var es: int = -1
		if t.edge_texture != null:
			es = _source_for(t.edge_texture)
			var first: int = 1 if t.mode == TerrainDefinition.Mode.CORNER16 else 0
			var last: int = 14 if t.mode == TerrainDefinition.Mode.CORNER16 else 15
			for m in range(first, last + 1):
				_ensure_tile(es, t.edge_origin + Vector2i(m, 0), t)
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
	return tileset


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
