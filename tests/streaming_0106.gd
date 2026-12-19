extends "res://tests/world_tests_0104.gd"
## Mesmo ensaio nas duas versões. Amostragem externa ao intervalo cronometrado.
var ticks: Array[int] = []
var last_tick := 0
var seen := {}
var trace: Array = []
var started := 0

func _tick() -> void:
	var now := Time.get_ticks_usec()
	if last_tick:
		ticks.append(now - last_tick)
	last_tick = now


func _sample(label: String) -> void:
	var state := ws()
	var manager := cm()
	var regions: Dictionary = state.get("_regions")
	var dirty: Dictionary = state.get("_region_dirty")
	var pins := {}
	var records := 0
	var empty := 0
	var eligible := 0
	var protected := 0
	for c in manager.get("_chunks"):
		var box: Rect2 = manager.call("chunk_rect_px", c)
		for corner in [box.position, box.end - Vector2.ONE, Vector2(box.position.x,box.end.y-1), Vector2(box.end.x-1,box.position.y)]:
			pins[state.call("storage_key_for", manager.get("src").map_id, corner)] = true
	for k in state.get("_node_keys").values():
		pins[k] = true
	for k in regions:
		records += regions[k].nodes.size()
		empty += int(regions[k].nodes.is_empty())
		protected += int(pins.has(k))
		eligible += int(not pins.has(k) and not dirty.has(k))
	var sample := {"label":label, "time_ms":(Time.get_ticks_usec()-started)/1000.0,
		"resident":regions.size(),"protected":protected,"dirty":dirty.size(),"eligible":eligible,
		"empty":empty,"records":records,"seen":seen.size(),"index":manager.call("index_size"),
		"registered":state.call("registered_count"),"chunks":manager.get("stats").duplicate(),
		"globals":manager.call("global_count"),"active":manager.call("active_global_count"),
		"stats":state.get("stats").duplicate(),"static_mb":OS.get_static_memory_usage()/1e6,
		"objects":Performance.get_monitor(Performance.OBJECT_COUNT),
		"nodes":Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		"orphans":Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)}
	if not ticks.is_empty():
		ticks.sort()
		var n := ticks.size()
		sample.frames = {"n":n,"mean":float(ticks.reduce(func(a,b): return a+b))/n/1000.0,
			"p50":ticks[ceili(n*0.50)-1]/1000.0,"p95":ticks[ceili(n*0.95)-1]/1000.0,
			"p99":ticks[ceili(n*0.99)-1]/1000.0,"max":ticks.back()/1000.0,
			"over16":ticks.filter(func(v):return v>16667).size(),"over33":ticks.filter(func(v):return v>33333).size()}
	if OS.get_name() == "Linux":
		var out := []
		if OS.execute("cat", ["/proc/%d/status" % OS.get_process_id()], out) == 0:
			for line in str(out[0]).split("\n"):
				if line.begins_with("VmRSS:") or line.begins_with("VmHWM:"):
					sample[line.left(5)] = int(line.split(":")[1])*1024/1e6
	print("SAMPLE ", JSON.stringify(sample))
	ticks.clear()
	last_tick = 0


func geometry() -> String:
	var entries: Array[String] = []
	for c in cm().call("loaded_chunks"):
		var chunk: Dictionary = cm().get("_chunks")[c]
		for layer in chunk.node.get_children():
			if layer is TileMapLayer:
				entries.append(str(c,layer.name,layer.tile_map_data.hex_encode()))
			elif layer is StaticBody2D:
				for shape in layer.get_children():
					entries.append(str(c,layer.collision_layer,shape.position,shape.shape.size))
		for obj in chunk.objects:
			if obj.has_method("to_record"):
				entries.append(str(obj.node_id,obj.data.resource_id,obj.position,obj.hp,obj.is_exhausted()))
	entries.sort()
	return "\n".join(entries).sha256_text()


func _arrived(c: Vector2i) -> void:
	var k: String = ws().call("storage_key_for",cm().get("src").map_id,cm().call("chunk_rect_px",c).get_center())
	seen[k] = true
	trace.append(k)


func _route() -> void:
	var bounds: Rect2i = src().get("bounds_tiles")
	var visits := 0
	for i in 15:
		var tile := bounds.position+Vector2i(80+(i%6)*173,200+floori(i/6.0)*240)
		if await go_to(world.call("_cell_to_feet",tile)):
			visits += 1
		print("GEO ",tile," ",geometry())
	await go_to(spawn_feet())
	await frames(45)
	save_all()
	check("15 destinos",visits==15)


func _extended(lap: int) -> void:
	# Isolar o gerenciador. Cada janela cruza quatro regiões, sem movimentar o avatar.
	var manager := cm()
	var bounds: Rect2i = src().get("bounds_tiles")
	var ok := true
	for i in 125:
		var center := Vector2(bounds.position+Vector2i(32+64*(i%20),32+64*floori(i/20.0)))*32
		manager.call("unload_all")
		manager.call("load_area_now",Rect2(center-Vector2(32,32),Vector2(64,64)),center)
		await frames(2)
		ok = ok and manager.call("loaded_chunks").size()==4
		if ws().has_method("cache_info"):
			ok = ok and ws().call("loaded_region_count")<=48 and ws().get("_regions").size()==ws().get("_recency").size()
		if i%25==24:
			_sample("lap%d-%d"%[lap,i+1])
	check("125 janelas e metadados, volta %d"%lap,ok and seen.size()>=500)


## Imobiliza a janela para separar diferenças de geração de mudanças de enquadramento.
func _fixed() -> void:
	world.set_process(false)
	player.set_physics_process(false)
	var bounds: Rect2i = src().get("bounds_tiles")
	var poses := []
	for i in 15:
		var tile := bounds.position+Vector2i(80+(i%6)*173,200+floori(i/6.0)*240)
		poses.append(["overworld", world.call("_cell_to_feet",tile)])
	var e := read_json(EXPECT_0104)
	if e.has("house"):
		poses.append(["overworld",Vector2(e.house[0],e.house[1])*32+Vector2(48,48)])
	for cave in ["cave_small","cave_medium","cave_large"]:
		poses.append([cave,marker_pos(cave,"exit")])
	var hashes := []
	for lap in 2:
		var current := []
		for dest in poses:
			world.call("_enter_map",dest[0],dest[1])
			await frames(3)
			var digest := geometry()
			current.append(digest)
			print("FIXED ",lap," ",dest," ",cm().loaded_chunks().size()," ",digest)
			check("janela presente "+str(dest),cm().is_pos_loaded(dest[1]))
		if lap:
			check("segunda visita idêntica",current==hashes)
		hashes = current


func _run() -> void:
	started = Time.get_ticks_usec()
	await start_game()
	if phase=="fixed":
		await _fixed()
		await finish()
		return
	cm().chunk_loaded.connect(_arrived)
	process_frame.connect(_tick)
	_sample("open")
	await frames(90)
	_sample("idle")
	await _route()
	_sample("route")
	var start := player.global_position
	player.call("set_touch_vector",Vector2.RIGHT)
	var gaps := 0
	for i in 180:
		await process_frame
		for c in cm().call("chunks_in_px",world.call("_view_rect")):
			gaps += int(not cm().call("is_loaded",c))
	player.call("set_touch_vector",Vector2.ZERO)
	print("WALK ",start," -> ",player.global_position," gaps=",gaps)
	check("movimento e cobertura",player.global_position.distance_to(start)>32 and gaps==0)
	_sample("walk")
	var edge := Vector2(cm().call("chunk_of_pos",start))*512
	for i in 40:
		player.global_position = edge+Vector2(1 if i%2 else -1,0)
		await frames(3)
	_sample("edge")
	world.set_process(false)
	player.process_mode = Node.PROCESS_MODE_DISABLED
	for lap in 3:
		await _extended(lap)
	print("TRACE ",JSON.stringify(trace))
	await finish()
