extends RefCounted
## 0.8.0: decide quais árvores, rochas e decorações existem num chunk. Determinístico: o mesmo mapa e a mesma
## semente geram sempre os mesmos objetos, nos mesmos lugares e com os mesmos IDs (é isso que permite salvar
## só o que o jogador mudou).
##
## Regra (veja biome_definition.gd): quadradinhos de 2x2 tiles, no máximo um objeto em cada.
##   árvore: tile sorteado dentro do quadradinho (deslocamento de até 3 px no X);
##   rocha:  sempre o tile de cima/esquerda do quadradinho (as rochas são mais largas que um tronco).
## Objetos grandes pedem espaço (spacing_step): árvore grande (size_class 2) só nos quadradinhos com X e Y pares
## (grade de 4x4 tiles, a regra da 0.8.0) e gigante (3) numa grade de 6x6 tiles; rocha pela largura do desenho
## (até 2 tiles: qualquer quadradinho; até 4 tiles: 4x4; mais: 6x6). Num quadradinho que não serve para a espécie
## sorteada, o sorteio se refaz entre as espécies do bioma que cabem ali (mesmos pesos).
## Não nasce nada: no mapa antigo (e 1 tile em volta), perto de marcadores, em estradas (e 1 tile em volta),
## onde a imagem de densidade é 0 (preto),
## em terreno não listado no bioma, em água ou em terreno bloqueado.
##
## IDs: "<mapa>:t_<x>_<y>" (árvore) e "<mapa>:r_<x>_<y>" (rocha), com o tile GLOBAL da base. Estáveis enquanto a
## imagem do mapa e a semente não mudarem.

const MapSource = preload("res://scripts/world/map_source.gd")
const BiomeDefinition = preload("res://scripts/world/data/biome_definition.gd")
const TerrainPainter = preload("res://scripts/world/terrain_painter.gd")
const WorldMarker = preload("res://scripts/world/data/world_marker.gd")

const TILE := 32
const PAD := 1

const KIND_TREE := 0
const KIND_ROCK := 1
## size_class a partir do qual a árvore precisa de espaço (ResourceNodeData: 0 pequeno, 1 médio, 2 grande, 3 gigante).
const LARGE_SIZE_CLASS := 2


## Tabelas por bioma (feito uma vez por mapa): terrenos permitidos em forma de lista de bytes por índice de terreno.
static func make_tables(src: MapSource) -> Dictionary:
	var tree_ok: Array = []
	var rock_ok: Array = []
	var decor_ok: Array = []
	for b in src.biomes:
		var bio: BiomeDefinition = b
		tree_ok.append(_allowed(src, bio.tree_terrains))
		rock_ok.append(_allowed(src, bio.rock_terrains))
		decor_ok.append(_allowed(src, bio.decor_terrains))
	var path_like := PackedByteArray()
	for t in src.terrains:
		path_like.append(1 if int(t.get("mode")) == 1 else 0)
	# zonas sem objetos: em volta dos marcadores (0.9.0: o mapa de teste da 0.7.1 não existe mais)
	var clear: Array = []
	for m in src.markers():
		var mk: WorldMarker = m
		if mk.clear_radius_tiles > 0:
			var c: Vector2i = src.marker_world_tile(mk)
			var r: int = mk.clear_radius_tiles
			clear.append(Rect2i(c - Vector2i(r, r), Vector2i(r * 2 + 1, r * 2 + 1)))
	return {"tree_ok": tree_ok, "rock_ok": rock_ok, "decor_ok": decor_ok, "path_like": path_like, "clear": clear}


static func _allowed(src: MapSource, ids: PackedStringArray) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(src.terrains.size())
	for id in ids:
		if src.terrain_index.has(id):
			out[int(src.terrain_index[id])] = 1
	return out


static func _cleared(tile: Vector2i, clear: Array) -> bool:
	for r in clear:
		if (r as Rect2i).has_point(tile):
			return true
	return false


## Lista de objetos do chunk: [{"id", "kind", "species", "tile", "pos"}...] e decoração [{"tile", "atlas"}...].
## `block` = terrenos a partir de (origin - PAD), lado n + 2*PAD (o mesmo bloco da pintura).
static func plan(src: MapSource, origin: Vector2i, n: int, block: PackedByteArray, tables: Dictionary) -> Dictionary:
	var objects: Array = []
	var decor: Array = []
	var occupied: Dictionary = {}
	var bw: int = n + PAD * 2
	var seed_value: int = src.def.map_seed
	var tree_ok: Array = tables["tree_ok"]
	var rock_ok: Array = tables["rock_ok"]
	var decor_ok: Array = tables["decor_ok"]
	var path_like: PackedByteArray = tables["path_like"]
	var clear: Array = tables["clear"]
	var gx0: int = floori(origin.x / 2.0)
	var gy0: int = floori(origin.y / 2.0)
	var gx1: int = floori((origin.x + n - 1) / 2.0)
	var gy1: int = floori((origin.y + n - 1) / 2.0)
	for gy in range(gy0, gy1 + 1):
		for gx in range(gx0, gx1 + 1):
			var cell0 := Vector2i(gx * 2, gy * 2)
			var bi: int = src.biome_at(cell0)
			var bio: BiomeDefinition = src.biome_def(bi)
			if bio == null:
				continue
			var r: float = TerrainPainter.hash01(seed_value, gx, gy, 11)
			var tree_p: float = bio.tree_density * src.density_at(cell0) if not bio.tree_species.is_empty() else 0.0
			var rock_p: float = bio.rock_density if not bio.rock_species.is_empty() else 0.0
			var kind: int = -1
			var tile: Vector2i
			if r < tree_p:
				kind = KIND_TREE
				var h: int = TerrainPainter.hash4(seed_value, gx, gy, 12)
				tile = cell0 + Vector2i(h & 1, (h >> 1) & 1)
			elif r < tree_p + rock_p:
				kind = KIND_ROCK
				tile = cell0
			else:
				continue
			# o objeto tem que estar dentro deste chunk (os quadradinhos podem atravessar a borda do chunk)
			if tile.x < origin.x or tile.y < origin.y or tile.x >= origin.x + n or tile.y >= origin.y + n:
				continue
			var lx: int = tile.x - origin.x + PAD
			var ly: int = tile.y - origin.y + PAD
			var t: int = block[ly * bw + lx]
			var allowed: PackedByteArray = tree_ok[bi] if kind == KIND_TREE else rock_ok[bi]
			if allowed[t] != 1 or src.terrain_blocks(t) or src.terrain_water_depth(t) > 0:
				continue
			if _near_path(block, bw, lx, ly, path_like):
				continue
			if _cleared(tile, clear):
				continue
			if src.density_at(tile) <= 0.0:
				continue   # densidade 0 na imagem = nada nasce aqui (trilhas fora da grama, clareiras desenhadas à mão)
			var r2: float = TerrainPainter.hash01(seed_value, tile.x, tile.y, 13)
			var species: Resource
			var id: String
			var pos := Vector2(tile.x * TILE + 16, tile.y * TILE + 28)
			if kind == KIND_TREE:
				species = BiomeDefinition.pick_weighted(bio.tree_species, bio.tree_weights, r2)
				# árvores grandes/gigantes (copa de 3-6 tiles) só nascem na grade delas, para não se amontoarem;
				# nos outros quadradinhos o sorteio se refaz entre as que cabem (ou nenhuma árvore).
				if species != null and not _fits(species, KIND_TREE, gx, gy):
					species = _pick_fitting(bio.tree_species, bio.tree_weights, r2, gx, gy, KIND_TREE)
				id = "%s:t_%d_%d" % [src.map_id, tile.x, tile.y]
				pos.x += float(TerrainPainter.hash4(seed_value, tile.x, tile.y, 14) % 7) - 3.0
			else:
				species = BiomeDefinition.pick_weighted(bio.rock_species, bio.rock_weights, r2)
				if species != null and not _fits(species, KIND_ROCK, gx, gy):
					species = _pick_fitting(bio.rock_species, bio.rock_weights, r2, gx, gy, KIND_ROCK)
				id = "%s:r_%d_%d" % [src.map_id, tile.x, tile.y]
			if species == null:
				continue
			occupied[tile] = true
			objects.append({"id": id, "kind": kind, "species": species, "tile": tile, "pos": pos})
	# decoração (tile a tile, nunca bloqueia)
	for j in n:
		for i in n:
			var tile2 := Vector2i(origin.x + i, origin.y + j)
			if occupied.has(tile2):
				continue
			var bi2: int = src.biome_at(tile2)
			var bio2: BiomeDefinition = src.biome_def(bi2)
			if bio2 == null or bio2.decor_tiles.is_empty() or bio2.decor_density <= 0.0:
				continue
			if TerrainPainter.hash01(seed_value, tile2.x, tile2.y, 21) >= bio2.decor_density:
				continue
			var t2: int = block[(j + PAD) * bw + (i + PAD)]
			if (decor_ok[bi2] as PackedByteArray)[t2] != 1:
				continue
			var pick: Variant = BiomeDefinition.pick_weighted(bio2.decor_tiles, bio2.decor_weights, TerrainPainter.hash01(seed_value, tile2.x, tile2.y, 22))
			decor.append({"tile": tile2, "atlas": pick})
	return {"objects": objects, "decor": decor}


## 0.9.0: lado da grade (em quadradinhos de 2x2 tiles) que o objeto exige; 1 = qualquer quadradinho.
## Árvores: grande (size_class 2) = 2, como na 0.8.0; gigante (3) = 3.
## Rochas: pela largura do desenho (select_rect): até 64 px = 1, até 128 px = 2, mais = 3. As rochas da 0.8.0 têm até
## 52 px, então continuam em qualquer quadradinho (as cavernas não mudam).
static func spacing_step(species: Resource, kind: int) -> int:
	if kind == KIND_TREE:
		var sc: int = int(species.get("size_class"))
		return 3 if sc >= 3 else (2 if sc >= LARGE_SIZE_CLASS else 1)
	var w: float = (species.get("select_rect") as Rect2).size.x
	return 3 if w > 128.0 else (2 if w > 64.0 else 1)


static func _fits(species: Resource, kind: int, gx: int, gy: int) -> bool:
	var step: int = spacing_step(species, kind)
	return step <= 1 or (posmod(gx, step) == 0 and posmod(gy, step) == 0)


## Sorteio (mesmo número) só entre as espécies que cabem neste quadradinho. Nenhuma = null (nada nasce).
static func _pick_fitting(list: Array, weights: PackedFloat32Array, r: float, gx: int, gy: int, kind: int) -> Resource:
	var fl: Array = []
	var fw := PackedFloat32Array()
	for i in list.size():
		var sp: Resource = list[i]
		if sp != null and _fits(sp, kind, gx, gy):
			fl.append(sp)
			fw.append(weights[i] if i < weights.size() else 1.0)
	return BiomeDefinition.pick_weighted(fl, fw, r) as Resource


static func _near_path(block: PackedByteArray, bw: int, lx: int, ly: int, path_like: PackedByteArray) -> bool:
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			if path_like[block[(ly + dy) * bw + lx + dx]] == 1:
				return true
	return false
