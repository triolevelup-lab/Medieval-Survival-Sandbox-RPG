extends "res://tests/building_route.gd"
## Mesmo script na 0.10.7 e na entrega. Métricas de processo exclusivas do Linux.
const SITES := {
	"temperate_forest":Vector2i(168,699), "dense_forest":Vector2i(323,651),
	"cold":Vector2i(-39,199), "snow":Vector2i(215,235), "mountains":Vector2i(826,511),
	"pink_blossom_grove":Vector2i(-22,656), "golden_deep_water":Vector2i(-157,737),
	"tropical_forest":Vector2i(-206,996), "pine_forest":Vector2i(487,391),
	"dry":Vector2i(531,1020), "colorful_grove":Vector2i(597,849),
	"deep_water":Vector2i(11,673), "shore":Vector2i(-181,679)
}
const CAVES := ["cave_small","cave_medium","cave_large"]
var began := 0
var peak := 0
var stages := []

func rss() -> int:
	var f := FileAccess.open("/proc/self/status", FileAccess.READ)
	if f:
		for line in f.get_buffer(8192).get_string_from_ascii().split("\n"):
			if line.begins_with("VmRSS:"):
				return line.to_int()*1024
	return -1

func info() -> Dictionary:
	var pixels := 0
	var ready := 0
	for s in world._sources.values():
		if not s._t.is_empty():
			ready += 1
		for img in [s._t,s._b,s._d]:
			if not img.is_empty():
				pixels += img.data.size()
	return {"bytes":pixels,"resident":ready,"registered":world._sources.size()}

func log_point(label: String, extra := {}) -> void:
	var row := info()
	row.merge(extra)
	row.merge({"label":label,"id":world.current_map_id(),"ms":Time.get_ticks_msec()-began,
		"rss":rss(),"static":OS.get_static_memory_usage(),"objects":Performance.get_monitor(Performance.OBJECT_COUNT),
		"nodes":get_node_count(),"orphans":Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		"resources":Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),"regions":ws().loaded_region_count(),
		"build_us":cm().stats.build_us,"unload_us":cm().stats.unload_us,"seq":game.session.current.seq,
		"pieces":world.get_building().pieces.size(),"logical":ws().structure_count()})
	print("POINT ",JSON.stringify(row))

func _monitor() -> void:
	var value := rss()
	peak = maxi(peak,value)
	if stages.is_empty() or stages[-1][0] != world.current_map_id():
		stages.append([world.current_map_id(),Time.get_ticks_msec()-began,value,OS.get_static_memory_usage()])

func hop(cave: String, enter: bool) -> bool:
	var mark := cave+"_entrance" if enter else "exit"
	var goal := cave if enter else "overworld"
	var pos := marker_pos(world.current_map_id(),mark)+Vector2(0,20 if enter else -20)
	player.teleport_to(pos)
	if not await go_to(pos):
		return false
	await frames(5)
	var link := link_by_marker(mark)
	if not link:
		return false
	var seq: int = game.session.current.seq
	var cost: int = ws().stats.commit_us
	peak = 0
	stages = []
	_monitor()
	process_frame.connect(_monitor)
	var t := Time.get_ticks_usec()
	var reason: String = world.travel_through(link)
	var request := Time.get_ticks_usec()-t
	var ok := await wait_until(func(): return not world.is_traveling(),8.0)
	var duration := Time.get_ticks_usec()-t
	process_frame.disconnect(_monitor)
	var delta: int = game.session.current.seq-seq
	var detail := {"trip_us":duration,"request_us":request,"commit_us":ws().stats.commit_us-cost,
		"writes":delta,"peak":peak,"stages":stages,"nav_ms":world.navigation.last_rebuild_ms}
	if world.has_method("map_metrics"):
		detail.merge(world.map_metrics())
	await frames(8)
	log_point(goal,detail)
	return ok and reason=="" and world.current_map_id()==goal and delta>=1 and game.session.blocked=="" and cm().is_pos_loaded(player.global_position)

func _run() -> void:
	began = Time.get_ticks_msec()
	await start_game()
	var opening := Time.get_ticks_msec()-began
	await frames(30)
	check("RSS e mapa",rss()>0 and world.current_map_id()=="overworld")
	log_point("open",{"open_ms":opening})
	if phase=="route":
		for name in SITES:
			var tile: Vector2i = SITES[name]
			var pos := Vector2(tile*TILE)+Vector2(16,20)
			player.teleport_to(pos)
			check(name,await go_to(pos))
			await frames(15)
			var s := src()
			log_point(name,{"terrain":s.terrain_def(s.terrain_at(tile)).terrain_id,"biome":s.biome_def(s.biome_at(tile)).biome_id})
		for mode in ["terrain_at","biome_at","density_at"]:
			var t := Time.get_ticks_usec()
			var s := src()
			var acc := 0.0
			for i in 50000:
				acc += float(s.call(mode,Vector2i(i%1280-256,128+(i*73)%1024)))
			print("QUERY ",JSON.stringify([mode,Time.get_ticks_usec()-t,acc]))
	var cycles := 0
	var seconds_goal := int(fixture) if phase=="soak" else 0
	var start := Time.get_ticks_msec()
	while cycles < (3 if phase=="route" else 25) or Time.get_ticks_msec()-start<seconds_goal*1000:
		var id: String = CAVES[cycles%3]
		if not check("entrada "+id,await hop(id,true)):
			break
		if seconds_goal>0:
			await seconds(10.0)
		if not check("volta "+id,await hop(id,false)):
			break
		cycles += 1
		if seconds_goal>0:
			await seconds(10.0)
	log_point("end",{"cycles":cycles,"elapsed":Time.get_ticks_msec()-start})
	await finish()
