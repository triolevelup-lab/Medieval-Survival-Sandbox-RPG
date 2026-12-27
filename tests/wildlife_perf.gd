extends "res://tests/wildlife_field.gd"
## Executar com --fixed-fps 60. Os tempos abaixo são de relógio, sem o passo de espera de um telefone.
const KINDS = ["rabbit_field","deer","sheep","horse","mountain_goat","wild_ram","cattle","marmot","peacock","cave_bat"]

func _run() -> void:
	var opened=Time.get_ticks_usec()
	await start_game()
	sim=world.wildlife
	inv=game.inventory
	await frames(20)
	var open_ms=(Time.get_ticks_usec()-opened)/1000.
	base=player.global_position
	if phase=="forest":
		world._enter_map("overworld",world._cell_to_feet(Vector2i(323,651)))
	elif phase=="cave":
		world._enter_map("cave_large",world._cell_to_feet(world.get_map_source("cave_large").spawn_tile_world()))
	var natural=phase in ["natural","houses","forest","cave"]
	if not natural:
		for a in sim.live.values():
			sim.despawn(a)
		sim.pending.clear()
		await frames(4)
		if phase.begins_with("far"):
			# Registros lógicos sem corpos, longe da câmera, no mesmo mapa sintético.
			for i in int(phase.substr(3)):
				var id="far"+str(i)
				var pos=base+Vector2(2400+32*(i%50),32*floori(i/50.))
				var row={"type":"sheep","young":false,"hp":10,"x":pos.x,"y":pos.y,
					"parent":"","tie":"","anchor":"","ax":0,"ay":0,"ko":0,"trust":0,"calm":0,
					"mounted":false,"saddle":false,"reins":false}
				sim.records[id]=row
				sim._index(id,row)
				ws().wildlife_update(sim.map,id,row)
		elif phase=="combat":
			for i in 5:
				var fox=specimen("red_fox",base+Vector2((i-2)*65,42))
				var prey=specimen("rabbit_field",fox.position+Vector2(16,0))
				fox.facing=Vector2.RIGHT
				fox.victim=prey.uid
				fox.switch("attack")
		elif phase=="gallop":
			var horse=specimen("horse",base)
			horse.row.mounted=true
			horse.row.trust=3
			sim.ride(horse)
			player.set_touch_vector(Vector2.RIGHT)
		else:
			var count=20 if phase in ["ties","flock"] else int(phase)
			for i in count:
				var kind="sheep" if phase in ["ties","flock"] else KINDS[i%10]
				var pos=base+Vector2((i%10-5)*56,(floori(i/10.)-2)*48)
				var a=specimen(kind,pos)
				if phase=="ties":
					a.row.merge({"tie":"tree","anchor":"test"+str(i),"ax":pos.x-32,"ay":pos.y},true)
	await frames(24)
	var costs=[]
	var ai=0.0
	var nav=0.0
	var last=Time.get_ticks_usec()
	var rope_start=rope_time()
	for i in 240:
		await process_frame
		var now=Time.get_ticks_usec()
		costs.append((now-last)/1000.)
		last=now
		ai+=sim.stats.ai_us
		nav+=sim.stats.nav_us
	var rope_end=rope_time()
	var times=[]
	for i in 5:
		sim.snapshot()
		var t=Time.get_ticks_usec()
		var success=ws().commit_action("perf")
		times.append((Time.get_ticks_usec()-t)/1000.)
		if not success:
			check("gravar",false)
	costs.sort()
	times.sort()
	var tex={}
	for a in sim.live.values():
		for page in a._pages.values():
			tex[page]=page.get_width()*page.get_height()*4
	var result={"scenario":phase,"active":sim.live.size(),"logical_changes":sim.records.size(),"open_ms":open_ms,
		"nodes":get_node_count(),"objects":Performance.get_monitor(Performance.OBJECT_COUNT),
		"orphan":Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		"static_mb":OS.get_static_memory_usage()/1e6,"rss_mb":memory("VmRSS:"),"peak_mb":memory("VmHWM:"),
		"pages_rgba_mb":tex.values().reduce(func(a,b):return a+b,0)/1e6,
		"mean_ms":costs.reduce(func(a,b):return a+b,0)/costs.size(),"median_ms":costs[119],"p95_ms":costs[227],
		"p99_ms":costs[237],"max_ms":costs.back(),"save_ms":times[2],"ai_ms":ai/240000.,"nav_ms":nav/240000.,
		"pieces":ws().structure_count(),"regions":ws().loaded_region_count()}
	result.merge({"chunk_max_ms":cm().stats.max_build_ms,"atlas_us":sim.stats.get("atlas_us"),
		"atlas_loads":sim.stats.get("atlas_loads"),"atlas_hits":sim.stats.get("atlas_hits"),
		"rope_ms":(rope_end-rope_start)/240000. if sim.stats.has("atlas_hits") and phase=="ties" else null,
		"tied":sim.live.values().filter(func(a):return a.row.tie!="").size()})
	if phase.begins_with("far"):
		var dirty=[]
		for i in 5:
			var row=sim.records.far0.duplicate()
			row.x+=1
			sim.records.far0=row
			ws().wildlife_update(sim.map,"far0",row)
			var t=Time.get_ticks_usec()
			var ok=ws().commit_action("perf_move")
			dirty.append((Time.get_ticks_usec()-t)/1000.)
			check("mestre alterado",ok)
		dirty.sort()
		result.dirty_ms=dirty[2]
		result.dirty_samples_ms=dirty
		result.master_bytes=ws().master_bytes().size()
	print("FAUNA_RESULT ",JSON.stringify(result))
	await finish()

func memory(field):
	var f=FileAccess.open("/proc/self/status",FileAccess.READ)
	if f:
		for i in 120:
			var line=f.get_line()
			if line.begins_with(field):
				return float(line.split(":",false)[1].strip_edges().split(" ")[0])*1024./1e6
	return null

func rope_time():
	var us=0
	if phase=="ties" and sim.stats.has("atlas_hits"):
		for a in sim.live.values():
			us+=a.leash.cost_us
	return us
