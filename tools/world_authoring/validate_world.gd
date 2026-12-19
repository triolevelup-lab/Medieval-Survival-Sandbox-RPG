extends SceneTree
## 0.8.0: confere o mundo planejado (rodar depois de mudar as imagens do mapa, os biomes ou as espécies).
##
##   godot --headless --path . --script res://tools/world_authoring/validate_world.gd -- --test-saves
##
## Abre o jogo de verdade (com a pasta de saves de TESTE, o save do jogador nunca é tocado) e, para cada mapa:
##   - todo marcador (entrada/saída de caverna, lugares) fica em chão livre e é alcançável a pé a partir do início;
##   - toda passagem aponta para um mapa e um marcador que existem, e o ponto de chegada é chão livre;
##   - conta árvores, rochas e decorações por bioma (o mesmo cálculo que os chunks usam).
## Caminhar = tiles que não bloqueiam (água funda, paredões e objetos sólidos do mapa antigo bloqueiam).
## Árvores e rochas NÃO são tratadas como bloqueio (o tronco ocupa só uma parte do tile).
## Código de saída = número de problemas.

const ObjectScatter = preload("res://scripts/world/object_scatter.gd")
const WorldMarker = preload("res://scripts/world/data/world_marker.gd")
const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var problems: int = 0
var _done := false


func _initialize() -> void:
	if not OS.get_cmdline_user_args().has("--test-saves"):
		push_error("Use -- --test-saves (o validador abre o jogo e não deve mexer no save de verdade).")
		quit(99)
		return
	_run.call_deferred()


func _process(_d: float) -> bool:
	return _done


func _bad(msg: String) -> void:
	problems += 1
	print("[Validação] PROBLEMA: ", msg)


func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 5:
		await process_frame
	var world: Node = main.get_node("World")
	var cfg: Resource = world.get("config")
	var t0: int = Time.get_ticks_msec()
	var reach: Dictionary = {}   # map_id -> {tile: true}
	for m in cfg.get("maps"):
		var map_id: String = str(m.get("map_id"))
		var src: RefCounted = world.call("get_map_source", map_id)
		if src == null:
			_bad("mapa %s não carregou" % map_id)
			continue
		var start: Vector2i
		if map_id == str(cfg.get("start_map_id")):
			start = src.call("spawn_tile_world")
		else:
			var exit_m: Resource = null
			for mk in src.call("markers"):
				if int(mk.get("kind")) == WorldMarker.Kind.CAVE_EXIT:
					exit_m = mk
			if exit_m == null:
				_bad("%s não tem saída" % map_id)
				continue
			start = _arrival_tile(world, src, exit_m)
		var walk: Dictionary = _flood(src, start)
		reach[map_id] = walk
		var bounds: Rect2i = src.get("bounds_tiles")
		print("[Validação] %s: %dx%d tiles, %d alcançáveis a pé a partir de %s" % [map_id, bounds.size.x, bounds.size.y, walk.size(), str(start)])
		_check_markers(world, src, walk)
		_check_fords(src, start, walk)
		_count_objects(src)
	# passagens: o destino existe e a chegada é alcançável no outro mapa
	for m in cfg.get("maps"):
		var src: RefCounted = world.call("get_map_source", str(m.get("map_id")))
		if src == null:
			continue
		for mk in src.call("markers"):
			if not bool(mk.call("is_link")):
				continue
			var dst: RefCounted = world.call("get_map_source", str(mk.get("target_map_id")))
			if dst == null:
				_bad("%s/%s aponta para o mapa '%s', que não existe" % [src.get("map_id"), mk.get("marker_id"), mk.get("target_map_id")])
				continue
			var tm: Resource = dst.call("find_marker", str(mk.get("target_marker_id")))
			if tm == null:
				_bad("%s/%s aponta para o marcador '%s' de %s, que não existe" % [src.get("map_id"), mk.get("marker_id"), mk.get("target_marker_id"), dst.get("map_id")])
				continue
			var arrive: Vector2i = _arrival_tile(world, dst, tm)
			var dst_reach: Dictionary = reach.get(str(dst.get("map_id")), {})
			if not dst_reach.has(arrive):
				_bad("chegada de %s/%s em %s %s não é alcançável" % [src.get("map_id"), mk.get("marker_id"), dst.get("map_id"), str(arrive)])
			else:
				print("[Validação] passagem %s/%s -> %s/%s: ok" % [src.get("map_id"), mk.get("marker_id"), dst.get("map_id"), tm.get("marker_id")])
	print("[Validação] terminado em %d ms: %d problema(s)" % [Time.get_ticks_msec() - t0, problems])
	_done = true
	quit(problems)


func _arrival_tile(world: Node, src: RefCounted, mk: Resource) -> Vector2i:
	var p: Vector2 = world.call("_arrival_position", src, mk)
	return Vector2i(floori(p.x / 32.0), floori(p.y / 32.0))


func _flood(src: RefCounted, start: Vector2i, extra_blocked: Dictionary = {}) -> Dictionary:
	var seen: Dictionary = {}
	if not bool(src.call("contains_tile", start)) or bool(src.call("is_tile_blocked", start)):
		_bad("%s: ponto inicial %s não é chão livre" % [src.get("map_id"), str(start)])
		return seen
	var queue: Array = [start]
	seen[start] = true
	var head := 0
	while head < queue.size():
		var t: Vector2i = queue[head]
		head += 1
		for d in DIRS:
			var n: Vector2i = t + d
			if seen.has(n) or extra_blocked.has(n) or not bool(src.call("contains_tile", n)) or bool(src.call("is_tile_blocked", n)):
				continue
			seen[n] = true
			queue.append(n)
	return seen


func _check_markers(world: Node, src: RefCounted, walk: Dictionary) -> void:
	for mk in src.call("markers"):
		var t: Vector2i = src.call("marker_world_tile", mk)
		var kind: int = int(mk.get("kind"))
		var label: String = "%s/%s" % [src.get("map_id"), mk.get("marker_id")]
		var check: Vector2i = t
		if kind == WorldMarker.Kind.CAVE_ENTRANCE or kind == WorldMarker.Kind.CAVE_EXIT:
			check = _arrival_tile(world, src, mk)   # a passagem é usada de pé ao lado dela
		elif bool(src.call("is_tile_blocked", t)):
			# lugar marcado no meio de algo (ex.: o centro de um lago): basta a margem ser alcançável
			var shore: int = _nearest_reachable(t, walk, 16)
			if shore < 0:
				_bad("%s está em tile bloqueado %s e não tem margem alcançável a até 16 tiles" % [label, str(t)])
			else:
				print("[Validação] %s (no meio de área bloqueada) alcançável pela margem a %d tiles" % [label, shore])
			continue
		if not walk.has(check):
			_bad("%s %s não é alcançável a pé" % [label, str(check)])
		else:
			print("[Validação] %s alcançável" % label)


func _count_objects(src: RefCounted) -> void:
	var tables: Dictionary = ObjectScatter.make_tables(src)
	var bounds: Rect2i = src.get("bounds_tiles")
	var n := 16
	var per_biome: Dictionary = {}
	var trees := 0
	var rocks := 0
	var decor := 0
	var species: Dictionary = {}
	var cy: int = floori(bounds.position.y / float(n)) * n
	while cy < bounds.end.y:
		var cx: int = floori(bounds.position.x / float(n)) * n
		while cx < bounds.end.x:
			var origin := Vector2i(cx, cy)
			var block: PackedByteArray = src.call("terrain_block", origin - Vector2i(1, 1), Vector2i(n + 2, n + 2))
			var p: Dictionary = ObjectScatter.plan(src, origin, n, block, tables)
			for o in p["objects"]:
				var b: String = str((src.call("biome_def", src.call("biome_at", o["tile"])) as Resource).get("biome_id"))
				per_biome[b] = int(per_biome.get(b, 0)) + 1
				var sid: String = str((o["species"] as Resource).get("resource_id"))
				species[sid] = int(species.get(sid, 0)) + 1
				if int(o["kind"]) == ObjectScatter.KIND_TREE:
					trees += 1
				else:
					rocks += 1
			decor += (p["decor"] as Array).size()
			cx += n
		cy += n
	print("[Validação] %s: %d árvores, %d rochas, %d decorações | por bioma %s" % [src.get("map_id"), trees, rocks, decor, str(per_biome)])
	print("[Validação] %s: por espécie %s" % [src.get("map_id"), str(species)])


## Vau = trecho raso de um rio. Fecha o vau (água em volta dele vira bloqueio) e mede quanto do mapa deixa de ser
## alcançável: se nada muda, o vau não é necessário (o rio tem outra passagem) — só um aviso.
func _check_fords(src: RefCounted, start: Vector2i, walk: Dictionary) -> void:
	for mk in src.call("markers"):
		if str(mk.get("poi_type")) != "ford":
			continue
		var t: Vector2i = src.call("marker_world_tile", mk)
		var closed: Dictionary = {}
		for dy in range(-5, 6):
			for dx in range(-5, 6):
				var c: Vector2i = t + Vector2i(dx, dy)
				if dx * dx + dy * dy <= 25 and int(src.call("terrain_water_depth", src.call("terrain_at", c))) > 0:
					closed[c] = true
		var without: Dictionary = _flood(src, start, closed)
		var lost_all: int = 0
		for k in walk:
			if not without.has(k) and not closed.has(k):
				lost_all += 1
		if lost_all > 0:
			print("[Validação] %s/%s: liga as margens (fechado, %d tiles ficariam inalcançáveis)" % [src.get("map_id"), mk.get("marker_id"), lost_all])
		else:
			print("[Validação] %s/%s é um atalho: dá para contornar o rio (pela nascente ou por outro trecho)" % [src.get("map_id"), mk.get("marker_id")])


## Distância (anéis de tiles) até o tile alcançável mais próximo, ou -1.
func _nearest_reachable(t: Vector2i, walk: Dictionary, max_r: int) -> int:
	for r in range(1, max_r + 1):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) == r and walk.has(t + Vector2i(dx, dy)):
					return r
	return -1
