extends SceneTree
## 0.8.0: medição dos parâmetros dos chunks (para escolher pelos números, não no chute).
## 0.9.0: medido de novo no mapa novo de 1024 x 1024 (trajeto a partir do local do acidente) e com a Parte C
## (tempo de abertura do jogo e memória). Os números da 0.8.0 NÃO valem para o mapa novo.
##
##   godot --headless --path . --script res://tools/world_authoring/benchmark_world.gd -- --test-saves [--sizes=8,16,32] [--seconds=40]
##        [--only-walk] [--margins=3,10;6,20] [--slowdown=4]   (slowdown: montagem N vezes mais lenta, imita aparelho lento)
##        [--only-startup] [--route=oeste]
## 0.10.0: --route=oeste anda pela expansão a oeste (Bosque das Cerejeiras, rio dourado, vaus e o istmo) em vez do
##         trajeto da 0.9.0 (que continua o padrão, para comparar com docs/090_MEDICOES.md).
##
## Parte A: custo de cada pedaço da montagem de um chunk (terreno, colisão, plano de objetos, criar objetos),
##          para cada tamanho de chunk, em 24 chunks espalhados pelos biomas.
## Parte B: o jogo de verdade, com o jogador andando um trajeto fixo na velocidade normal (88 px/s, 60 quadros/s
##          simulados) e depois correndo (3x). Mede o trabalho dos chunks por quadro, chunks/objetos/nós carregados
##          e se alguma parte VISÍVEL da tela ficou sem chunk pronto (buraco no chão).
## Parte C (0.9.0): abrir o jogo novo (do instanciar a cena até a tela em volta do jogador pronta), 3 vezes, e a
##          memória depois de abrir.
## Também confere que o tamanho do chunk não muda o mundo (mesmos objetos e IDs com qualquer tamanho).
##
## IMPORTANTE: os tempos são da máquina onde roda. Num celular Android a CPU é mais lenta (e o GDScript também);
## use isto para COMPARAR configurações e confira no aparelho com o painel de depuração (F3 / três dedos).

const MapSource = preload("res://scripts/world/map_source.gd")
const TerrainPainter = preload("res://scripts/world/terrain_painter.gd")
const ObjectScatter = preload("res://scripts/world/object_scatter.gd")
const TILE := 32
## Trajeto (0.9.0), em tiles a partir do ponto inicial (local do acidente): floresta do oeste, floresta densa,
## planícies e de volta. Calculado na hora a partir do mapa (veja _route()).
const ROUTE_TILES := [Vector2i(0, 0), Vector2i(-50, 12), Vector2i(-60, 70), Vector2i(10, 90), Vector2i(90, 40), Vector2i(70, -50), Vector2i(-10, -40)]
var ROUTE: Array = []
## 0.10.0: trajeto pela expansão a oeste, em tiles GLOBAIS: Bosque das Cerejeiras, vau do meio, nascente dourada,
## istmo do oeste, de volta pelo bosque até os vaus do sul.
const ROUTE_WEST := [Vector2i(-127, 650), Vector2i(-143, 597), Vector2i(-161, 490), Vector2i(-150, 462), Vector2i(-60, 420),
		Vector2i(-20, 384), Vector2i(-90, 560), Vector2i(-152, 746), Vector2i(-166, 844), Vector2i(-127, 650)]
var route_name: String = ""

var sizes: Array = [8, 12, 16, 24, 32]
var walk_seconds: float = 40.0
var margins: Array = []   # pares [carregar, descarregar] em tiles; vazio = os do world_config
var skip_a := false
var only_startup := false
var slowdown: float = 1.0
var _done := false


func _initialize() -> void:
	if not OS.get_cmdline_user_args().has("--test-saves"):
		push_error("Use -- --test-saves (o benchmark abre o jogo e não deve mexer no save de verdade).")
		quit(99)
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sizes="):
			sizes = []
			for s in a.substr(8).split(","):
				sizes.append(int(s))
		elif a.begins_with("--seconds="):
			walk_seconds = float(a.substr(10))
		elif a.begins_with("--margins="):
			for pair in a.substr(10).split(";"):
				var p: PackedStringArray = pair.split(",")
				margins.append([int(p[0]), int(p[1])])
		elif a == "--only-walk":
			skip_a = true
		elif a == "--only-startup":
			only_startup = true
		elif a.begins_with("--route="):
			route_name = a.substr(8)
		elif a.begins_with("--slowdown="):
			slowdown = float(a.substr(11))
	_run.call_deferred()


func _process(_d: float) -> bool:
	return _done


func _run() -> void:
	print("[Bench] %s, %s, %d núcleos, %s" % [OS.get_name(), OS.get_processor_name(), OS.get_processor_count(), Engine.get_version_info()["string"]])
	var cfg: Resource = load("res://data/world/world_config.tres")
	var original: Dictionary = {"chunk_tiles": cfg.get("chunk_tiles"), "max_loaded_chunks": cfg.get("max_loaded_chunks")}
	_route(cfg)
	await _part_c()
	if only_startup:
		_done = true
		quit(0)
		return
	if not skip_a:
		await _part_a(cfg)
		_same_world_check(cfg)
	var orig_margins: Array = [cfg.get("load_margin_tiles"), cfg.get("unload_margin_tiles")]
	var margin_list: Array = margins if not margins.is_empty() else [orig_margins]
	cfg.set("debug_cpu_slowdown", slowdown)
	if slowdown > 1.0:
		print("[Bench] montagem de chunks %.1fx mais lenta (imitando um aparelho mais lento)" % slowdown)
	for mg in margin_list:
		cfg.set("load_margin_tiles", mg[0])
		cfg.set("unload_margin_tiles", mg[1])
		print("[Bench] margens: carregar %d tiles, descarregar %d tiles" % [mg[0], mg[1]])
		for speed in [1.0, 3.0]:
			for n in sizes:
				await _part_b(cfg, n, speed, original)
	cfg.set("debug_cpu_slowdown", 1.0)
	cfg.set("load_margin_tiles", orig_margins[0])
	cfg.set("unload_margin_tiles", orig_margins[1])
	cfg.set("chunk_tiles", original["chunk_tiles"])
	cfg.set("max_loaded_chunks", original["max_loaded_chunks"])
	_done = true
	quit(0)


## Trajeto em pixels a partir do ponto inicial do mapa novo.
func _route(cfg: Resource) -> void:
	var src: MapSource = _overworld_source(cfg)
	var st: Vector2i = src.spawn_tile_world()
	ROUTE.clear()
	if route_name == "oeste":
		for t in ROUTE_WEST:
			ROUTE.append(Vector2(t * TILE) + Vector2(16, 24))
		var b: Resource = src.biome_def(src.biome_at(ROUTE_WEST[0]))
		print("[Bench] mapa %s: %d x %d tiles (limites %s) | trajeto OESTE a partir do tile %s (bioma %s)" % [src.map_id,
				src.bounds_tiles.size.x, src.bounds_tiles.size.y, src.bounds_tiles, ROUTE_WEST[0], b.biome_id])
		return
	for t in ROUTE_TILES:
		ROUTE.append(Vector2((st + t) * TILE) + Vector2(16, 24))
	print("[Bench] mapa %s: %d x %d tiles | trajeto a partir do tile %s" % [src.map_id, src.bounds_tiles.size.x, src.bounds_tiles.size.y, st])


# ---------------------------------------------------------------- parte C (0.9.0)

func _part_c() -> void:
	print("[Bench] PARTE C — abrir o jogo novo (jogador no local do acidente)")
	var mem_before: float = Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	for run in 3:
		var t0 := Time.get_ticks_usec()
		var main: Node = load("res://scenes/main.tscn").instantiate()
		root.add_child(main)
		var t_ready := Time.get_ticks_usec()
		var world: Node = main.get_node("World")
		var chunks: Node = world.call("get_chunk_manager")
		var player: Node2D = world.call("get_player")
		var frames := 0
		while frames < 600:
			await process_frame
			frames += 1
			var view := Rect2(player.global_position - Vector2(320, 180), Vector2(640, 360))
			var ready := true
			for c in chunks.call("chunks_in_px", view):
				if not bool(chunks.call("is_loaded", c)):
					ready = false
			if ready:
				break
		var t_view := Time.get_ticks_usec()
		var mem: float = Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
		print("[Bench]   abertura %d: cena pronta em %.0f ms, tela pronta em %.0f ms (%d quadros) | chunks %d, objetos %d, nós %d | memória %.1f MB (antes de abrir: %.1f MB)" % [
				run + 1, (t_ready - t0) / 1000.0, (t_view - t0) / 1000.0, frames, int(chunks.stats["loaded"]), int(chunks.stats["objects"]),
				int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), mem, mem_before])
		main.queue_free()
		for i in 5:
			await process_frame
	var cfg: Resource = load("res://data/world/world_config.tres")
	var src: MapSource = _overworld_source(cfg)
	var img_bytes: int = 0
	for info in [src.get("_t"), src.get("_b"), src.get("_d")]:
		if info is Dictionary and info.has("data"):
			img_bytes += (info["data"] as PackedByteArray).size()
	print("[Bench]   imagens do mapa na memória (terreno, bioma, densidade): %.1f MB" % (img_bytes / 1048576.0))


func _overworld_source(cfg: Resource) -> MapSource:
	var terrains: Array = cfg.get("terrains")
	var biomes: Array = cfg.get("biomes")
	for m in cfg.get("maps"):
		if str(m.get("map_id")) == "overworld":
			var src := MapSource.new()
			src.setup(m, terrains, biomes)
			return src
	return null


# ---------------------------------------------------------------- parte A

func _part_a(cfg: Resource) -> void:
	# usa o conjunto de tiles e as tabelas do jogo de verdade
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 3:
		await process_frame
	var world: Node = main.get_node("World")
	var chunks: Node = world.call("get_chunk_manager")
	var tset: RefCounted = world.get("terrain_tiles")
	var src: MapSource = world.call("get_map_source", "overworld")
	var paint_tables: Dictionary = chunks.get("_paint_tables")
	var scatter_tables: Dictionary = chunks.get("_scatter_tables")
	main.process_mode = Node.PROCESS_MODE_DISABLED
	var scene: PackedScene = load("res://scenes/resource_nodes/world_resource.tscn")
	var holder := Node2D.new()
	root.add_child(holder)
	print("[Bench] PARTE A — custo por chunk (média / máximo em ms), 24 chunks por tamanho")
	print("[Bench]   tam | tiles | bloco | pintura | colisão | plano | objetos/chunk | criar 1 objeto | total terreno")
	for n in sizes:
		var samples: Array = []
		var rng := RandomNumberGenerator.new()
		rng.seed = 808
		var acc := {"block": [], "paint": [], "coll": [], "plan": [], "objs": [], "spawn": []}
		var b: Rect2i = src.bounds_tiles
		var tries := 0
		while samples.size() < 24 and tries < 500:
			tries += 1
			var c := Vector2i(floori(rng.randi_range(b.position.x + 32, b.end.x - 64) / float(n)), floori(rng.randi_range(b.position.y + 32, b.end.y - 64) / float(n)))
			if src.terrain_water_depth(src.terrain_at(c * n + Vector2i(n / 2, n / 2))) == 2:
				continue   # chunk de mar aberto não conta (é barato e distorce a média)
			samples.append(c)
		for c in samples:
			var origin: Vector2i = c * n
			var t0 := Time.get_ticks_usec()
			var block: PackedByteArray = src.terrain_block(origin - Vector2i(1, 1), Vector2i(n + 2, n + 2))
			var t1 := Time.get_ticks_usec()
			var layers := {"base": TileMapLayer.new(), "over": [TileMapLayer.new(), TileMapLayer.new(), TileMapLayer.new()], "paths": TileMapLayer.new()}
			for l in [layers["base"], layers["paths"]] + layers["over"]:
				(l as TileMapLayer).tile_set = tset.get("tileset")
				(l as TileMapLayer).collision_enabled = false
				(l as TileMapLayer).navigation_enabled = false
				holder.add_child(l)
			TerrainPainter.paint(origin, n, block, paint_tables, tset, layers, src.def.map_seed)
			var t2 := Time.get_ticks_usec()
			var mask := PackedByteArray()
			mask.resize(n * n)
			for j in n:
				for i in n:
					if src.terrain_blocks(block[(j + 1) * (n + 2) + i + 1]):
						mask[j * n + i] = 1
			var rects: Array = MapSource.greedy_rects(mask, n, n, Vector2i.ZERO)
			var body := StaticBody2D.new()
			for r in rects:
				var sh := CollisionShape2D.new()
				var rs := RectangleShape2D.new()
				rs.size = Vector2((r as Rect2i).size * TILE)
				sh.shape = rs
				body.add_child(sh)
			holder.add_child(body)
			var t3 := Time.get_ticks_usec()
			var plan: Dictionary = ObjectScatter.plan(src, origin, n, block, scatter_tables)
			var t4 := Time.get_ticks_usec()
			var objs: Array = plan["objects"]
			var spawn_us := 0
			for o in objs.slice(0, 6):
				var s0 := Time.get_ticks_usec()
				var node: Node2D = scene.instantiate()
				node.set("data", o["species"])
				node.set("node_id", "bench_%d" % s0)
				node.position = o["pos"]
				holder.add_child(node)
				spawn_us += Time.get_ticks_usec() - s0
			acc["block"].append((t1 - t0) / 1000.0)
			acc["paint"].append((t2 - t1) / 1000.0)
			acc["coll"].append((t3 - t2) / 1000.0)
			acc["plan"].append((t4 - t3) / 1000.0)
			acc["objs"].append(float(objs.size()))
			if mini(6, objs.size()) > 0:
				acc["spawn"].append(spawn_us / 1000.0 / mini(6, objs.size()))
			for ch in holder.get_children():
				ch.queue_free()
			await process_frame
		var total: Array = []
		for i in acc["block"].size():
			total.append(acc["block"][i] + acc["paint"][i] + acc["coll"][i] + acc["plan"][i])
		print("[Bench]   %3d | %5d | %s | %s | %s | %s | %s | %s | %s" % [n, n * n, _mm(acc["block"]), _mm(acc["paint"]), _mm(acc["coll"]), _mm(acc["plan"]),
				"%.1f / %.0f" % [_avg(acc["objs"]), _max(acc["objs"])], _mm(acc["spawn"]), _mm(total)])
	holder.queue_free()
	main.queue_free()
	for i in 3:
		await process_frame


func _same_world_check(cfg: Resource) -> void:
	var src: MapSource = _overworld_source(cfg)
	var tables: Dictionary = ObjectScatter.make_tables(src)
	var st: Vector2i = src.spawn_tile_world()
	var area := Rect2i(st.x - 48, st.y - 48, 96, 96)   # 96x96 tiles em volta do local do acidente (vários biomas)
	var ref: Array = []
	var ok := true
	for n in sizes:
		var ids: Array = []
		for cy in range(floori(area.position.y / float(n)), floori((area.end.y - 1) / float(n)) + 1):
			for cx in range(floori(area.position.x / float(n)), floori((area.end.x - 1) / float(n)) + 1):
				var origin: Vector2i = Vector2i(cx, cy) * n
				var block: PackedByteArray = src.terrain_block(origin - Vector2i(1, 1), Vector2i(n + 2, n + 2))
				for o in ObjectScatter.plan(src, origin, n, block, tables)["objects"]:
					if area.has_point(o["tile"]):
						ids.append("%s|%s|%s" % [o["id"], (o["species"] as Resource).get("resource_id"), str(o["pos"])])
		ids.sort()
		if ref.is_empty():
			ref = ids
		elif ids != ref:
			ok = false
			print("[Bench] PROBLEMA: com chunk de %d tiles o mundo muda (%d objetos contra %d)" % [n, ids.size(), ref.size()])
	print("[Bench] mesmo mundo com qualquer tamanho de chunk: %s (%d objetos na área de teste)" % ["SIM" if ok else "NÃO", ref.size()])


# ---------------------------------------------------------------- parte B

func _part_b(cfg: Resource, n: int, speed: float, original: Dictionary) -> void:
	# mesma ÁREA máxima carregada para todos os tamanhos (o limite original é para 16 tiles)
	var base_area: float = float(original["max_loaded_chunks"]) * pow(float(original["chunk_tiles"]), 2)
	cfg.set("chunk_tiles", n)
	cfg.set("max_loaded_chunks", int(ceil(base_area / float(n * n))))
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 3:
		await process_frame
	var world: Node = main.get_node("World")
	var player: Node2D = world.call("get_player")
	var chunks: Node = world.call("get_chunk_manager")
	player.set_process(false)
	player.set_physics_process(false)
	# Quando o trajeto começa longe do ponto inicial (rota oeste), o jogador é levado de uma vez até o começo.
	# Esses quadros de espera (como uma tela de carregamento) são contados à parte, não como buraco andando.
	var wait_frames := 0
	player.global_position = ROUTE[0]
	while wait_frames < 600:
		var ready := true
		for c in chunks.call("chunks_in_px", Rect2(ROUTE[0] - Vector2(320, 180), Vector2(640, 360))):
			if not bool(chunks.call("is_loaded", c)):
				ready = false
				break
		if ready:
			break
		await process_frame
		wait_frames += 1
	if wait_frames > 0:
		for k in ["max_step_ms", "max_build_ms", "max_unload_ms", "max_globals_ms"]:
			chunks.stats[k] = 0.0
		chunks.stats["built_total"] = 0
		chunks.stats["unloaded_total"] = 0
	var frames: int = int(walk_seconds * 60.0)
	var step: float = 88.0 * speed / 60.0
	var seg := 0
	var pos: Vector2 = ROUTE[0]
	var work: Array = []
	var over3 := 0
	var over8 := 0
	var holes := 0
	var hole_frames: Array = []
	var loaded_sum := 0
	var loaded_max := 0
	var nodes_max := 0
	var objs_max := 0
	var mem_max := 0.0
	var dist := 0.0
	for f in frames:
		var target: Vector2 = ROUTE[(seg + 1) % ROUTE.size()]
		var d: Vector2 = target - pos
		if d.length() <= step:
			pos = target
			seg = (seg + 1) % ROUTE.size()
		else:
			pos += d.normalized() * step
		dist += step
		player.global_position = pos
		chunks.stats["max_frame_ms"] = 0.0
		await process_frame
		var ms: float = float(chunks.stats["max_frame_ms"])
		work.append(ms)
		if ms > 3.0:
			over3 += 1
		if ms > 8.0:
			over8 += 1
		# buraco: algum chunk que toca a parte visível (640x360 em volta do jogador) não está pronto
		var view := Rect2(pos - Vector2(320, 180), Vector2(640, 360))
		for c in chunks.call("chunks_in_px", view):
			if not bool(chunks.call("is_loaded", c)):
				holes += 1
				hole_frames.append(f)
				break
		var lc: int = int(chunks.stats["loaded"])
		loaded_sum += lc
		loaded_max = maxi(loaded_max, lc)
		objs_max = maxi(objs_max, int(chunks.stats["objects"]))
		if f % 30 == 0:
			nodes_max = maxi(nodes_max, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
			mem_max = maxf(mem_max, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0)
	work.sort()
	print("[Bench] PARTE B — chunk %2d tiles (limite %3d chunks), velocidade %.0fx, %.0f s, %.0f px andados:" % [n, cfg.get("max_loaded_chunks"), speed, walk_seconds, dist])
	print("[Bench]   trabalho dos chunks por quadro: média %.2f ms, p95 %.2f, p99 %.2f, máx %.2f | quadros >3 ms: %d, >8 ms: %d de %d" % [
			_avg(work), work[int(work.size() * 0.95)], work[int(work.size() * 0.99)], work[-1], over3, over8, frames])
	if wait_frames > 0:
		print("[Bench]   início longe do ponto inicial: %d quadros até a tela ficar pronta (como uma tela de carregamento; fora da contagem abaixo)" % wait_frames)
	print("[Bench]   quadros com BURACO visível: %d | chunks carregados: média %.1f, máx %d | objetos máx %d | nós máx %d | memória máx %.1f MB" % [
			holes, float(loaded_sum) / frames, loaded_max, objs_max, nodes_max, mem_max])
	if holes > 0:
		print("[Bench]   quadros com buraco: %s" % str(hole_frames.slice(0, 20)))
	print("[Bench]   montagem: maior passo %.2f ms, maior chunk inteiro %.2f ms, chunks montados %d, descarregados %d | maior descarga num quadro %.2f ms, maior atualização dos nós globais %.2f ms" % [
			float(chunks.stats["max_step_ms"]), float(chunks.stats["max_build_ms"]), int(chunks.stats["built_total"]), int(chunks.stats["unloaded_total"]),
			float(chunks.stats.get("max_unload_ms", 0.0)), float(chunks.stats.get("max_globals_ms", 0.0))])
	main.queue_free()
	for i in 3:
		await process_frame


func _avg(a: Array) -> float:
	if a.is_empty():
		return 0.0
	var s := 0.0
	for v in a:
		s += float(v)
	return s / a.size()


func _max(a: Array) -> float:
	var m := 0.0
	for v in a:
		m = maxf(m, float(v))
	return m


func _mm(a: Array) -> String:
	return "%.2f / %.2f" % [_avg(a), _max(a)]
