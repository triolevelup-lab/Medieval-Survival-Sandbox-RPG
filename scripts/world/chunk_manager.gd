extends Node
## 0.8.0: carrega e descarrega os chunks do mapa atual em volta da câmera.
##
## - Chunk = quadrado de `chunk_tiles` tiles (16 = 512 px). Coordenada do chunk = tile global / chunk_tiles.
## - Carrega o que entra na área visível + load_margin_tiles; descarrega o que sai da área visível +
##   unload_margin_tiles (margem maior = histerese, nada fica piscando na borda).
## - A montagem é dividida em passos e limitada a build_budget_ms por quadro (o jogo não trava ao andar).
##   Os chunks mais perto do jogador são montados primeiro.
## - Descarregar NÃO apaga nada: o estado de cada árvore/rocha está no WorldState (gravado por região),
##   e quando o chunk volta, cada objeto recebe o estado salvo pelo ID.
## - Nós "globais" (mapa antigo, bancadas, construções, slimes) não são criados nem apagados aqui: ficam
##   desligados (sem processar, sem física, invisíveis) enquanto o chunk onde estão não está carregado.

const MapSource = preload("res://scripts/world/map_source.gd")
const TerrainTileset = preload("res://scripts/world/terrain_tileset.gd")
const TerrainPainter = preload("res://scripts/world/terrain_painter.gd")
const ObjectScatter = preload("res://scripts/world/object_scatter.gd")
const WorldConfig = preload("res://scripts/world/data/world_config.gd")
const WorldMarker = preload("res://scripts/world/data/world_marker.gd")
const WorldLink = preload("res://scripts/world/world_link.gd")
const RESOURCE_SCENE: PackedScene = preload("res://scenes/resource_nodes/world_resource.tscn")

const TILE := 32
const PAD := 1
## 0.10.1: camada física da água funda (valor 8 = camada 4). O jogador não a tem na máscara (nada nela); o slime tem
## (máscara 15) e os raios de visão de slime e coletor também (máscara 9). Paredões e limites continuam na camada 1.
const WATER_LAYER := 8
## Montagem de um chunk em passos pequenos (um passo nunca é dividido; o orçamento por quadro decide quantos cabem):
## QUEUED -> (pinta o chão) -> PAINTED -> (colisão, plano de objetos, decoração) -> OBJECTS -> (cria objetos aos
## poucos) -> LOADED. O chão aparece antes dos objetos; um chunk só conta como carregado quando está completo.
const STATE_QUEUED := 0
const STATE_OBJECTS := 1
const STATE_LOADED := 2
const STATE_PAINTED := 3

signal chunk_loaded(chunk: Vector2i)
signal chunk_unloaded(chunk: Vector2i)

var config: WorldConfig
var src: MapSource
var tiles: TerrainTileset
var terrain_root: Node2D
var entities: Node2D
var world_state: Node
var chunk_tiles: int = 16

var _chunks: Dictionary = {}          # Vector2i -> Dictionary (registro do chunk)
var _paint_tables: Dictionary = {}
var _scatter_tables: Dictionary = {}
## 0.10.0: resource_id -> espécie (biomas + catálogo do mundo), para montar o que um registro salvo pede.
var _species_by_id: Dictionary = {}
## Índice espacial: chunk -> Array de nós (recursos, estruturas, passagens). Inclui os nós globais.
var _index: Dictionary = {}
var _index_chunk: Dictionary = {}     # id da instância -> chunk
## Nós globais ligados/desligados conforme o chunk onde estão.
var _globals: Dictionary = {}         # id da instância -> nó
var _globals_dirty: bool = false
var _on_resource_changed: Callable
## Custo médio (móvel) de cada tipo de passo de montagem, medido no próprio aparelho (usado pelo orçamento).
var _step_cost_us: Dictionary = {STATE_QUEUED: 800.0, STATE_PAINTED: 800.0, STATE_OBJECTS: 400.0}

## Estatísticas (sobreposição de depuração e relatório de desempenho).
var stats: Dictionary = {
	"loaded": 0, "queued": 0, "built_total": 0, "build_us": 0, "unload_us": 0, "cancelled": 0, "partial": 0, "unloaded_total": 0, "objects": 0,
	"last_build_ms": 0.0, "max_build_ms": 0.0, "last_step_ms": 0.0, "max_step_ms": 0.0, "max_frame_ms": 0.0,
}


func setup(cfg: WorldConfig, tileset_builder: TerrainTileset, terrain_container: Node2D, entities_node: Node2D,
		state: Node, resource_changed: Callable) -> void:
	config = cfg
	chunk_tiles = cfg.chunk_tiles
	tiles = tileset_builder
	terrain_root = terrain_container
	entities = entities_node
	world_state = state
	if state != null:
		state.set("chunk_regions", required_regions)
	_on_resource_changed = resource_changed


## A fila inteira participa, inclusive antes do primeiro register_node.
func required_regions() -> Dictionary:
	var pins := {}
	if src != null and world_state != null:
		for c in _chunks:
			pins.merge(world_state.call("storage_keys_for_rect", src.map_id, chunk_rect_tiles(c)))
	return pins


func _blocked() -> bool:
	return world_state != null and world_state.session != null and world_state.session.blocked != ""


## Troca o mapa atual (descarrega tudo do anterior).
func set_map(map_source: MapSource) -> void:
	unload_all()
	src = map_source
	_paint_tables = TerrainPainter.make_tables(src.terrains, src.terrain_index)
	_scatter_tables = ObjectScatter.make_tables(src)
	if _species_by_id.is_empty():
		_species_by_id = species_index(config)


## 0.10.0: resource_id -> espécie. Primeiro as listas dos biomas, depois o catálogo; a primeira com o ID vale (os três
## carvalhos originais têm o mesmo resource_id "oak_tree": são a mesma espécie com desenhos diferentes).
static func species_index(cfg: WorldConfig) -> Dictionary:
	var out: Dictionary = {}
	var lists: Array = []
	for b in cfg.biomes:
		if b != null:
			lists.append(b.get("tree_species"))
			lists.append(b.get("rock_species"))
	lists.append(cfg.species_catalog)
	for list in lists:
		for sp in list:
			if sp == null:
				continue
			var rid: String = str(sp.get("resource_id"))
			if rid != "" and not out.has(rid):
				out[rid] = sp
	return out


# ---------------------------------------------------------------- coordenadas

func chunk_of_tile(tile: Vector2i) -> Vector2i:
	return Vector2i(floori(float(tile.x) / chunk_tiles), floori(float(tile.y) / chunk_tiles))


func chunk_of_pos(p: Vector2) -> Vector2i:
	return chunk_of_tile(Vector2i(floori(p.x / TILE), floori(p.y / TILE)))


func chunk_rect_tiles(chunk: Vector2i) -> Rect2i:
	return Rect2i(chunk * chunk_tiles, Vector2i(chunk_tiles, chunk_tiles))


func chunk_rect_px(chunk: Vector2i) -> Rect2:
	return Rect2(Vector2(chunk * chunk_tiles * TILE), Vector2(chunk_tiles, chunk_tiles) * TILE)


## Chunks que tocam um retângulo de pixels, limitados ao mapa.
func chunks_in_px(rect: Rect2) -> Array:
	var out: Array = []
	if src == null:
		return out
	var t0 := Vector2i(floori(rect.position.x / TILE), floori(rect.position.y / TILE))
	var t1 := Vector2i(floori((rect.end.x - 0.01) / TILE), floori((rect.end.y - 0.01) / TILE))
	var b: Rect2i = src.bounds_tiles
	t0 = Vector2i(maxi(t0.x, b.position.x), maxi(t0.y, b.position.y))
	t1 = Vector2i(mini(t1.x, b.end.x - 1), mini(t1.y, b.end.y - 1))
	if t1.x < t0.x or t1.y < t0.y:
		return out
	var c0: Vector2i = chunk_of_tile(t0)
	var c1: Vector2i = chunk_of_tile(t1)
	for cy in range(c0.y, c1.y + 1):
		for cx in range(c0.x, c1.x + 1):
			out.append(Vector2i(cx, cy))
	return out


func is_loaded(chunk: Vector2i) -> bool:
	return _chunks.has(chunk) and int(_chunks[chunk]["state"]) == STATE_LOADED


func is_pos_loaded(p: Vector2) -> bool:
	return is_loaded(chunk_of_pos(p))


func loaded_chunks() -> Array:
	var out: Array = []
	for c in _chunks.keys():
		if int(_chunks[c]["state"]) == STATE_LOADED:
			out.append(c)
	return out


func pending_count() -> int:
	return _chunks.size() - loaded_chunks().size()


# ---------------------------------------------------------------- atualização (a cada quadro)

## `view` = área visível da câmera (pixels). `focus` = posição do jogador (prioridade de montagem).
func update(view: Rect2, focus: Vector2) -> void:
	if src == null or _blocked():
		return
	var t_start: int = Time.get_ticks_usec()
	var load_rect: Rect2 = view.grow(config.load_margin_tiles * TILE)
	var keep_rect: Rect2 = view.grow(config.unload_margin_tiles * TILE)
	for c in chunks_in_px(load_rect):
		if not _chunks.has(c):
			_chunks[c] = {"state": STATE_QUEUED, "objects": [], "plan": [], "next": 0, "us": 0}
	var to_unload: Array = []
	for c in _chunks.keys():
		if not chunk_rect_px(c).intersects(keep_rect):
			to_unload.append(c)
	var u0: int = Time.get_ticks_usec()
	for c in to_unload:
		_unload(c)
	_enforce_limit(focus, view)
	stats["max_unload_ms"] = maxf(float(stats.get("max_unload_ms", 0.0)), float(Time.get_ticks_usec() - u0) / 1000.0)
	_build_with_budget(focus, config.build_budget_ms * 1000.0)
	if _globals_dirty:
		var g0: int = Time.get_ticks_usec()
		refresh_globals()
		stats["max_globals_ms"] = maxf(float(stats.get("max_globals_ms", 0.0)), float(Time.get_ticks_usec() - g0) / 1000.0)
	_update_stats()
	var frame_ms: float = float(Time.get_ticks_usec() - t_start) / 1000.0
	stats["max_frame_ms"] = maxf(float(stats["max_frame_ms"]), frame_ms)


## Carrega AGORA (sem orçamento) tudo o que toca a área. Usado ao abrir o jogo e ao trocar de mapa.
func load_area_now(view: Rect2, focus: Vector2) -> void:
	if src == null or _blocked():
		return
	for c in chunks_in_px(view.grow(config.load_margin_tiles * TILE)):
		if not _chunks.has(c):
			_chunks[c] = {"state": STATE_QUEUED, "objects": [], "plan": [], "next": 0, "us": 0}
	_build_with_budget(focus, INF)
	refresh_globals()
	_update_stats()


func _build_with_budget(focus: Vector2, budget_us: float) -> void:
	var start: int = Time.get_ticks_usec()
	var steps: int = 0
	while not _blocked():
		var c: Variant = _next_to_build(focus)
		if c == null:
			return
		var kind: int = int(_chunks[c]["state"])
		# o primeiro passo do quadro sempre roda (senão nada andaria); os outros só se o custo médio
		# daquele tipo de passo ainda couber no orçamento (antes o último passo podia estourar o orçamento)
		if steps > 0 and float(Time.get_ticks_usec() - start) + _step_estimate_us(kind) > budget_us:
			return
		var s0: int = Time.get_ticks_usec()
		_build_step(c)
		if config.debug_cpu_slowdown > 1.0:   # só em teste de desempenho (imita aparelho lento)
			OS.delay_usec(int(float(Time.get_ticks_usec() - s0) * (config.debug_cpu_slowdown - 1.0)))
		var step_us: int = Time.get_ticks_usec() - s0
		stats.build_us += step_us
		_learn_step_cost(kind, step_us)
		steps += 1
		var step_ms: float = float(step_us) / 1000.0
		stats["last_step_ms"] = step_ms
		stats["max_step_ms"] = maxf(float(stats["max_step_ms"]), step_ms)
		if float(Time.get_ticks_usec() - start) >= budget_us:
			return


func _step_estimate_us(kind: int) -> float:
	return float(_step_cost_us.get(kind, 500.0))


func _learn_step_cost(kind: int, us: int) -> void:
	_step_cost_us[kind] = lerpf(_step_estimate_us(kind), float(us), 0.2)


func _next_to_build(focus: Vector2) -> Variant:
	var best: Variant = null
	var best_d: float = INF
	for c in _chunks.keys():
		if int(_chunks[c]["state"]) == STATE_LOADED:
			continue
		var d: float = chunk_rect_px(c).get_center().distance_squared_to(focus)
		if d < best_d:
			best_d = d
			best = c
	return best


func _enforce_limit(focus: Vector2, view: Rect2) -> void:
	if _chunks.size() <= config.max_loaded_chunks:
		return
	var list: Array = _chunks.keys()
	list.sort_custom(func(a, b): return chunk_rect_px(a).get_center().distance_squared_to(focus) > chunk_rect_px(b).get_center().distance_squared_to(focus))
	var extra: int = _chunks.size() - config.max_loaded_chunks
	for c in list:
		if not chunk_rect_px(c).intersects(view):
			_unload(c)
			extra -= 1
			if extra == 0:
				break


# ---------------------------------------------------------------- montagem

func _build_step(chunk: Vector2i) -> void:
	var rec: Dictionary = _chunks[chunk]
	var t0: int = Time.get_ticks_usec()
	if int(rec["state"]) == STATE_QUEUED:
		_build_paint(chunk, rec)
		rec["state"] = STATE_PAINTED
	elif int(rec["state"]) == STATE_PAINTED:
		_build_plan(chunk, rec)
		if _blocked():
			_unload(chunk)
			return
		rec["state"] = STATE_OBJECTS
	else:
		var plan: Array = rec["plan"]
		var i: int = int(rec["next"])
		var end: int = mini(plan.size(), i + config.objects_per_step)
		while i < end:
			var obj: Node = _spawn_object(plan[i])
			if obj != null:
				(rec["objects"] as Array).append(obj)
			if _blocked():
				_unload(chunk)
				return
			i += 1
		rec["next"] = i
		if i >= plan.size():
			rec["state"] = STATE_LOADED
			rec["plan"] = []
			stats["built_total"] = int(stats["built_total"]) + 1
	rec["us"] = int(rec["us"]) + (Time.get_ticks_usec() - t0)
	if int(rec["state"]) == STATE_LOADED:
		stats["last_build_ms"] = float(rec["us"]) / 1000.0
		stats["max_build_ms"] = maxf(float(stats["max_build_ms"]), float(stats["last_build_ms"]))
		_globals_dirty = true
		if config.log_chunk_events:
			print("[Mundo 0.8] chunk %s carregado em %.2f ms (%d objetos)" % [chunk, stats["last_build_ms"], (rec["objects"] as Array).size()])
		chunk_loaded.emit(chunk)


## Passo 1: pinta o chão (camadas de tiles). O nó do chunk já entra na cena.
func _build_paint(chunk: Vector2i, rec: Dictionary) -> void:
	var n: int = chunk_tiles
	var origin: Vector2i = chunk * n
	var block: PackedByteArray = src.terrain_block(origin - Vector2i(PAD, PAD), Vector2i(n + PAD * 2, n + PAD * 2))
	var node := Node2D.new()
	node.name = "C_%d_%d" % [chunk.x, chunk.y]
	var base_px := Vector2(origin * TILE)
	var dual_px: Vector2 = base_px - Vector2(TILE * 0.5, TILE * 0.5)
	var base: TileMapLayer = _layer("Base", dual_px)
	node.add_child(base)
	var over: Array = []
	for i in 3:
		var l: TileMapLayer = _layer("Over%d" % (i + 1), dual_px)
		node.add_child(l)
		over.append(l)
	var paths: TileMapLayer = _layer("Paths", base_px)
	node.add_child(paths)
	var decor: TileMapLayer = _layer("Decor", base_px)
	node.add_child(decor)
	TerrainPainter.paint(origin, n, block, _paint_tables, tiles, {"base": base, "over": over, "paths": paths},
			src.def.map_seed)
	rec["node"] = node
	rec["block"] = block
	rec["decor_layer"] = decor
	terrain_root.add_child(node)


## 0.10.1: corpo estático com os retângulos juntados de `cells` (n × n, 1 = sólido), na camada `layer`.
func _collision_body(body_name: String, layer: int, group: String, cells: PackedByteArray, base_px: Vector2) -> StaticBody2D:
	var n: int = chunk_tiles
	var body := StaticBody2D.new()
	body.name = body_name
	body.collision_layer = layer
	body.collision_mask = 0
	body.add_to_group(group)
	for r in MapSource.greedy_rects(cells, n, n, Vector2i.ZERO):
		var rr: Rect2i = r
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(rr.size * TILE)
		shape.shape = rect
		shape.position = Vector2(rr.position * TILE) + rect.size * 0.5
		body.add_child(shape)
	body.position = base_px
	return body


## Passo 2: colisão do terreno, plano de objetos (o que nasce onde), decoração e passagens.
func _build_plan(chunk: Vector2i, rec: Dictionary) -> void:
	var n: int = chunk_tiles
	var origin: Vector2i = chunk * n
	var block: PackedByteArray = rec["block"]
	var node: Node2D = rec["node"]
	var decor: TileMapLayer = rec["decor_layer"]
	var base_px := Vector2(origin * TILE)
	# colisão do terreno bloqueado: retângulos juntados. 0.10.1: a água funda fica num corpo separado
	# ("WaterCollision", camada WATER_LAYER), que bloqueia inimigos e raios de visão, mas não o jogador (ele nada).
	var mask := PackedByteArray()
	mask.resize(n * n)
	var water := PackedByteArray()
	water.resize(n * n)
	var bw: int = n + PAD * 2
	var any: bool = false
	var any_water: bool = false
	for j in n:
		for i in n:
			var t: int = block[(j + PAD) * bw + i + PAD]
			if src.terrain_blocks(t):
				if src.terrain_water_depth(t) >= 2:
					water[j * n + i] = 1
					any_water = true
				else:
					mask[j * n + i] = 1
					any = true
	if any:
		node.add_child(_collision_body("Collision", 1, "terrain_collision", mask, base_px))
	if any_water:
		node.add_child(_collision_body("WaterCollision", WATER_LAYER, "water_collision", water, base_px))
	# objetos e decoração planejados
	var plan: Dictionary = ObjectScatter.plan(src, origin, n, block, _scatter_tables)
	for d in plan["decor"]:
		var dd: Dictionary = d
		decor.set_cell(Vector2i(dd["tile"]) - origin, tiles.decor_source_for(src.biome_def(int(dd["biome"]))), dd["atlas"])
	var objects: Array = plan["objects"]
	_drop_under_buildings(chunk, objects)
	merge_saved_records(chunk, objects)
	# passagens (entradas/saídas de caverna) deste chunk
	var rect: Rect2i = chunk_rect_tiles(chunk)
	for m in src.markers():
		var mk: WorldMarker = m
		if mk.is_link() and rect.has_point(src.marker_world_tile(mk)):
			objects.append({"link": mk})
	rec["plan"] = objects
	rec["next"] = 0
	rec.erase("block")
	rec.erase("decor_layer")


## 0.10.0 ("o registro manda"): o que o jogador mudou vale mais que o plano gerado. Para cada registro salvo deste
## chunk: se o plano tem o mesmo ID com outra espécie (o habitat mudou), monta a espécie salva; se o plano não tem
## mais esse objeto, ele volta (mesma posição do sorteio) e o objeto planejado no mesmo quadradinho 2x2 sai. Assim
## uma árvore machucada, um toco ou uma pedra minerada nunca somem nem passam o estado para outra espécie.
## Retorna quantos objetos o registro trocou ou trouxe de volta.
func merge_saved_records(chunk: Vector2i, objects: Array) -> int:
	if world_state == null or src == null:
		return 0
	var rect: Rect2i = chunk_rect_tiles(chunk)
	var keys: Dictionary = world_state.call("storage_keys_for_rect", src.map_id, rect)
	var by_id: Dictionary = {}
	for i in objects.size():
		var o: Dictionary = objects[i]
		if o.has("id"):
			by_id[str(o["id"])] = i
	var changed: int = 0
	var drop_cells: Dictionary = {}
	var added: Array = []
	for key in keys.keys():
		var recs: Dictionary = world_state.call("region_records", key)
		if _blocked():
			return 0
		for id in recs.keys():
			var info: Dictionary = ObjectScatter.parse_object_id(src.map_id, str(id))
			if info.is_empty() or not rect.has_point(info["tile"]):
				continue
			var rec: Variant = recs[id]
			if typeof(rec) != TYPE_DICTIONARY:
				continue
			var rid: String = str((rec as Dictionary).get("resource_id", ""))
			var sp: Resource = _species_by_id.get(rid)
			if sp == null:
				continue   # espécie desconhecida: o registro fica guardado e o register_node avisa
			if by_id.has(str(id)):
				var o: Dictionary = objects[by_id[str(id)]]
				if str((o["species"] as Resource).get("resource_id")) != rid:
					o["species"] = sp
					changed += 1
				continue
			var tile: Vector2i = info["tile"]
			drop_cells[Vector2i(floori(tile.x / 2.0), floori(tile.y / 2.0))] = true
			added.append({"id": str(id), "kind": int(info["kind"]), "species": sp, "tile": tile,
					"pos": ObjectScatter.object_pos(src.def.map_seed, int(info["kind"]), tile), "saved": true})
	if not added.is_empty():
		for i in range(objects.size() - 1, -1, -1):
			var o: Dictionary = objects[i]
			if o.has("tile") and not o.has("saved"):
				var t: Vector2i = o["tile"]
				if drop_cells.has(Vector2i(floori(t.x / 2.0), floori(t.y / 2.0))):
					objects.remove_at(i)
		objects.append_array(added)
		changed += added.size()
	stats["records_merged"] = int(stats.get("records_merged", 0)) + changed
	return changed


## 0.10.0: objeto planejado embaixo de uma construção do jogador (bancada, parede, piso...) não nasce. Com o habitat
## novo, uma árvore pode ser planejada onde antes não havia nada e o jogador construiu.
func _drop_under_buildings(chunk: Vector2i, objects: Array) -> void:
	var area: Rect2 = chunk_rect_px(chunk).grow(64.0)
	var blockers: Array = []
	if entities == null or not entities.is_inside_tree():
		return
	# pelos grupos (as peças restauradas ao abrir o jogo ficam fora do índice espacial)
	for nd in entities.get_tree().get_nodes_in_group("building_pieces"):
		if not area.has_point((nd as Node2D).global_position) or (nd as Node).is_queued_for_deletion():
			continue
		var r: Rect2 = nd.call("get_footprint_rect")
		var pd: Resource = nd.get("data")
		if r.size == Vector2.ZERO and pd != null and pd.call("is_cell") and not pd.call("is_roof"):
			r = nd.call("get_touch_rect")   # piso: a célula inteira (o telhado fica no alto e não conta)
		if r.size != Vector2.ZERO:
			blockers.append(r)
	for nd in entities.get_tree().get_nodes_in_group("structures"):
		if not area.has_point((nd as Node2D).global_position) or (nd as Node).is_queued_for_deletion():
			continue
		var r2: Rect2 = nd.call("get_blocking_rect") if nd.has_method("get_blocking_rect") else Rect2()
		if r2.size != Vector2.ZERO:
			blockers.append(r2)
	if blockers.is_empty():
		return
	for i in range(objects.size() - 1, -1, -1):
		var o: Dictionary = objects[i]
		if not o.has("species"):
			continue
		var fp: Rect2 = (o["species"] as Resource).get("footprint_rect")
		var foot := Rect2(Vector2(o["pos"]) + fp.position, fp.size)
		for b in blockers:
			if (b as Rect2).intersects(foot):
				objects.remove_at(i)
				stats["dropped_under_buildings"] = int(stats.get("dropped_under_buildings", 0)) + 1
				break


func _layer(layer_name: String, pos: Vector2) -> TileMapLayer:
	var l := TileMapLayer.new()
	l.name = layer_name
	l.tile_set = tiles.tileset
	l.position = pos
	l.collision_enabled = false
	l.navigation_enabled = false
	return l


func _spawn_object(p: Dictionary) -> Node:
	if p.has("link"):
		var mk: WorldMarker = p["link"]
		var link := WorldLink.new()
		link.setup(mk, src.map_id)
		var t: Vector2i = src.marker_world_tile(mk)
		link.position = Vector2(t.x * TILE + 16, t.y * TILE + 28)
		entities.add_child(link)
		index_add(link)
		return link
	var node: Node2D = RESOURCE_SCENE.instantiate() as Node2D
	node.name = str(p["id"]).replace(":", "_")
	node.set("data", p["species"])
	node.set("node_id", str(p["id"]))
	node.set("marker_on_top", true)
	node.position = p["pos"]
	node.set_meta("chunk_object", true)
	entities.add_child(node)
	if world_state != null:
		world_state.call("register_node", node, str(world_state.call("storage_key_for", src.map_id, node.position)))
	if _on_resource_changed.is_valid():
		node.connect("became_exhausted", _on_resource_changed)
		node.connect("restored", _on_resource_changed)
		node.connect("footprint_changed", _on_resource_changed)
	index_add(node)
	return node


# ---------------------------------------------------------------- descarga

func _unload(chunk: Vector2i) -> void:
	if not _chunks.has(chunk):
		return
	var rec: Dictionary = _chunks[chunk]
	var start := Time.get_ticks_usec()
	var was_loaded: bool = int(rec["state"]) == STATE_LOADED
	for o in rec["objects"]:
		var obj: Node = o
		if not is_instance_valid(obj):
			continue
		if world_state != null and obj.has_method("to_record"):
			world_state.call("unregister_node", obj)
		index_remove(obj)
		obj.queue_free()
	if rec.has("node") and is_instance_valid(rec["node"]):
		(rec["node"] as Node).queue_free()
	_chunks.erase(chunk)
	if world_state != null:
		world_state.call("request_maintenance")
	_globals_dirty = true
	stats["unloaded_total"] = int(stats["unloaded_total"]) + 1
	if config != null and config.log_chunk_events:
		print("[Mundo 0.8] chunk %s descarregado" % chunk)
	stats.unload_us += Time.get_ticks_usec() - start
	if was_loaded:
		chunk_unloaded.emit(chunk)
	else:
		stats.cancelled += 1


func unload_all() -> void:
	for c in _chunks.keys():
		_unload(c)
	refresh_globals()
	_update_stats()


func _update_stats() -> void:
	stats.partial = 0
	var loaded: int = 0
	var objects: int = 0
	for c in _chunks.keys():
		if int(_chunks[c]["state"]) == STATE_LOADED:
			loaded += 1
		elif _chunks[c].state != STATE_QUEUED:
			stats.partial += 1
		objects += (_chunks[c]["objects"] as Array).size()
	stats["loaded"] = loaded
	stats["queued"] = _chunks.size() - loaded
	stats["objects"] = objects


# ---------------------------------------------------------------- índice espacial

func index_add(node: Node2D) -> void:
	var c: Vector2i = chunk_of_pos(node.global_position)
	var key: int = node.get_instance_id()
	if _index_chunk.has(key):
		index_remove(node)
	if not _index.has(c):
		_index[c] = []
	(_index[c] as Array).append(node)
	_index_chunk[key] = c


func index_remove(node: Node) -> void:
	var key: int = node.get_instance_id()
	if not _index_chunk.has(key):
		return
	var c: Vector2i = _index_chunk[key]
	_index_chunk.erase(key)
	if _index.has(c):
		(_index[c] as Array).erase(node)
		if (_index[c] as Array).is_empty():
			_index.erase(c)


## Nós do índice (recursos, estruturas, passagens) em chunks que tocam o retângulo (pixels).
func nodes_near(rect: Rect2) -> Array:
	var out: Array = []
	var c0: Vector2i = chunk_of_pos(rect.position)
	var c1: Vector2i = chunk_of_pos(rect.end)
	for cy in range(c0.y, c1.y + 1):
		for cx in range(c0.x, c1.x + 1):
			var list: Variant = _index.get(Vector2i(cx, cy))
			if list == null:
				continue
			for n in list:
				if is_instance_valid(n) and not (n as Node).is_queued_for_deletion():
					out.append(n)
	return out


func index_size() -> int:
	return _index_chunk.size()


# ---------------------------------------------------------------- nós globais (ligar / desligar)

func register_global(node: Node2D) -> void:
	var key: int = node.get_instance_id()
	if _globals.has(key):
		return
	_globals[key] = node
	if not node.tree_exiting.is_connected(_on_global_exiting):
		node.tree_exiting.connect(_on_global_exiting.bind(node))
	_set_active(node, src != null and is_pos_loaded(node.global_position))


func _on_global_exiting(node: Node) -> void:
	_globals.erase(node.get_instance_id())
	index_remove(node)


func global_count() -> int:
	return _globals.size()


func active_global_count() -> int:
	var n: int = 0
	for k in _globals.keys():
		var node: Node = _globals[k]
		if is_instance_valid(node) and node.process_mode != Node.PROCESS_MODE_DISABLED:
			n += 1
	return n


## Liga os nós globais cujo chunk está carregado e desliga os outros.
func refresh_globals() -> void:
	_globals_dirty = false
	for k in _globals.keys():
		var node: Node2D = _globals[k]
		if not is_instance_valid(node) or node.is_queued_for_deletion():
			_globals.erase(k)
			continue
		_set_active(node, src != null and is_pos_loaded(node.global_position))


func _set_active(node: Node2D, active: bool) -> void:
	var mode: int = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	if node.process_mode != mode:
		node.process_mode = mode
	if node.visible != active:
		node.visible = active
