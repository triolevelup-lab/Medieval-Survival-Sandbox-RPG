extends "res://tests/wildlife_field.gd"
## Mundo de teste. Curral atravessando x=240, duas âncoras, um portão e um vizinho.
const START := Vector2i(237,606)
const PEN := Rect2(7584,19392,352,160)
const GATE := "bp_herd_8_0_2"
const POST := "bp_herd_4_0_2"
const TYPES := ["horse","sheep","cattle","sheep","horse","sheep","mountain_goat","rabbit_field","cattle","sheep"]
const POS := [Vector2(113,104),Vector2(144,35),Vector2(171,83),Vector2(285,68),Vector2(208,115),
	Vector2(102,46),Vector2(321,33),Vector2(177,37),Vector2(264,118),Vector2(60,54)]
var elapsed := 0
var max_rope := 0.0
var violations := 0
var escapes := 0
var pressure := 0

func _piece(x:int,y:int,rotation:int) -> void:
	var cell := START+Vector2i(x,y)
	var sid := "bp_herd_%d_%d_%d"%[x,y,rotation]
	var kind := "wood_fence_reinforced" if (x+y)%2==0 else "wood_fence"
	if sid==GATE:
		kind="wood_fence_gate"
	var hits: int = game.building_pieces.get_piece(kind).construction_hits_required
	var record := {"type":"building_piece","structure_id":sid,"piece_id":kind,"cell_x":cell.x,"cell_y":cell.y,
		"rotation":rotation,"mirror":false,"variant":0,"room_id":0,"placed_at":1,"construction_state":"COMPLETED",
		"construction_progress":hits,"construction_hits_required":hits,"material_type":"wood","x":cell.x*32+16,"y":cell.y*32+16}
	check(sid,ws().add_structure(sid,record))

func _prepare() -> void:
	for x in 11:
		_piece(x,0,2)
		_piece(x,4,0)
	for y in 5:
		_piece(0,y,1)
		_piece(10,y,3)
	for i in 3:
		_piece(12+i,0,2)
		_piece(12+i,2,0)
		_piece(12,i,1)
		_piece(14,i,3)
	check("grava 44 peças",ws().commit_action("herd"))
	world.building.restore_from_world_state()
	world._enter_map("overworld",PEN.get_center())
	await frames(16)
	var tree=node_by_id("overworld:t_239_609")
	if not check("árvore real e cerca reforçada",tree!=null and world.building.pieces.has(POST)):
		return
	check("duas partições",cm().chunks_in_px(PEN).size()>=2)
	for i in TYPES.size():
		var pos=PEN.position+POS[i]
		check("posição válida "+str(i),sim.viable(pos,Catalog.all()[TYPES[i]].radius))
		var a=specimen(TYPES[i],pos)
		a.row.claimed=true
		if i in [0,1]:
			a.row.ko=12
			player.global_position=pos+Vector2(0,-4)
			inv.add_item("rope",1)
			check("captura "+a.uid,sim.interact(a,"AMARRAR"))
			var post=tree if i==0 else world.building.pieces[POST]
			game.session.fault="commit"
			check("falha ao trocar mantém guia",not sim.interact(a,"PRENDER AQUI",post) and sim.lead==a.uid and a.row.tie=="player")
			game.session.fault=""
			check("transfere "+a.uid,sim.interact(a,"PRENDER AQUI",post))
			a.row.ko=0
		if TYPES[i]=="horse":
			a.row.trust=3
		sim.remember(a)
	player.global_position=PEN.get_center()
	var wolf=specimen("gray_wolf",PEN.position+Vector2(267,-26))
	wolf.hunger=1
	check("curral inicial",ws().commit_action("herd_stock"))
	await frames(3)


func _stats(step:int) -> void:
	var f=FileAccess.open("/proc/self/status",FileAccess.READ)
	var row={"tick":step,"real_s":(Time.get_ticks_msec()-elapsed)/1000.,"loaded":cm().stats.built_total,
		"unloaded":cm().stats.unloaded_total,"spawn":sim.stats.loads,"despawn":sim.stats.unloads,
		"frames_loaded":sim.stats.atlas_loads,"hits":sim.stats.atlas_hits,"objects":Performance.get_monitor(Performance.OBJECT_COUNT),
		"nodes":get_node_count(),"orphans":Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		"regions":ws().loaded_region_count(),"master":ws().stats.master_writes,"ai_us":sim.stats.ai_us,
		"rope_us":sim.live.demo1.leash.cost_us+sim.live.demo2.leash.cost_us,"max":max_rope,"escapes":escapes,"violations":violations}
	if f:
		while not f.eof_reached():
			var line=f.get_line()
			for k in ["VmRSS","VmHWM"]:
				if line.begins_with(k+":"):
					row[k+"_mb"]=float(line.split(":")[1].strip_edges().split(" ")[0])*1024./1e6
	print("FARM ",JSON.stringify(row))


func _stress(seconds_to_run:int) -> void:
	elapsed=Time.get_ticks_msec()
	var herd=[]
	for i in TYPES.size():
		herd.append(sim.live["demo"+str(i+1)])
	var wolf=sim.live.demo11
	var ai=sim.Behavior
	for tick in seconds_to_run*60:
		await physics_frame
		sim.clock+=1./60
		if tick%12==0:
			sim.bins.clear()
			for a in herd+[wolf]:
				var c:=Vector2i((a.position/sim.STEP).floor())
				if not sim.bins.has(c):
					sim.bins[c]=[]
				sim.bins[c].append(a)
			for a in herd+[wolf]:
				ai.think(sim,a,.2)
		for a in herd+[wolf]:
			if tick%120==0:
				# Direções diagonais e choques de uma queda de taxa de quadros.
				var aim: Vector2 = PEN.get_center().direction_to(a.position) if a!=wolf else Vector2.DOWN
				a.walk(aim*500,.16)
				pressure+=1
			a.tick(1./60)
			if PEN.has_point(a.position)==(a==wolf):
				escapes+=1
			if a.row.tie!="":
				max_rope=maxf(max_rope,a.leash.used)
				violations+=int(a.leash.used>128.01)
		if tick%3600==0:
			_stats(tick)
	_stats(seconds_to_run*60)
	check("sem fuga nem intrusão do lobo",escapes==0,str(escapes))
	check("limite do percurso",violations==0,str(max_rope))
	check("ataques de pressão",pressure>0,str(pressure))
	sim.snapshot()
	check("partida confirmada",ws().commit_action("herd_check"))


func _inspect() -> void:
	for i in TYPES.size():
		var id="demo"+str(i+1)
		var a=sim.live.get(id)
		if check("mesmo id "+id,a!=null and sim.records.has(id) and a.row.type==TYPES[i] and a.health>0):
			check("dentro e único "+id,PEN.has_point(a.position) and world.entities.get_children().filter(func(n):return n.get("uid")==id).size()==1)
			if i<2:
				check("corda "+id,a.row.anchor==("overworld:t_239_609" if i==0 else POST) and a.leash.route.size()>1)
			if TYPES[i]=="horse":
				check("domado "+id,a.row.trust==3)
	check("sem corda duplicada",inv.get_count("rope")==0)
	check("portão fechado salvo",not world.building.pieces[GATE].is_open and ws().structure_count()==44)


func _run() -> void:
	await start_game()
	sim=world.wildlife
	inv=game.inventory
	await frames(20)
	sim.set_physics_process(false)
	if phase=="farm":
		await _prepare()
		if failures==0:
			if DisplayServer.get_name()!="headless":
				await shot("fazenda_fechada")
			await _stress(maxi(1,int(fixture)))
			_inspect()
			var memory=weakref(sim.live.demo1)
			for site in preload("res://tests/map_route_0108.gd").SITES.values():
				check("visita "+str(site),await go_to(world._cell_to_feet(site)))
			for cave in ["cave_small","cave_medium","cave_large"]:
				await go_to(marker_pos("overworld",cave+"_entrance")+Vector2(0,30))
				check("entra "+cave,await travel(cave+"_entrance",cave))
				check("corpos liberados",memory.get_ref()==null and not sim.live.has("demo1"))
				await go_to(marker_pos(cave,"exit")+Vector2(0,30))
				check("sai "+cave,await travel("exit","overworld"))
			world._enter_map("overworld",PEN.get_center())
			for c in cm().loaded_chunks():
				sim.populate(c)
			await frames(10)
			_inspect()
			world._on_before_world_save()
			check("fecha",ws().commit_action("farm_exit"))
	else:
		for c in cm().loaded_chunks():
			sim.populate(c)
		await frames(10)
		_inspect()
		if failures==0:
			var b=world.building
			var gate=b.pieces[GATE].get_blocking_rect().get_center()
			var sheep=sim.live.demo4
			sheep.position=gate+Vector2.DOWN*25
			await frames(2)
			sheep.walk(Vector2.UP*600,.12)
			check("alta velocidade contra portão",sheep.position.y>gate.y)
			# Um lobo bloqueando o portão ainda tem corpo, mesmo com a folha aberta.
			var wolf=sim.live.demo11
			check("lobo do lado de fora",wolf.position.y<gate.y or not PEN.has_point(wolf.position))
			if wolf.position.distance_to(gate)<36:
				if DisplayServer.get_name()!="headless":
					await shot("lobo_barrado")
				wolf.walk(Vector2.UP*100,.35)
			check("vão sem predador",wolf.position.distance_to(gate)>20)
			check("abre",b.toggle_open(GATE).ok)
			await frames(10)
			sheep.walk(Vector2.UP*60,(sheep.position.y-gate.y)/60.)
			check("entra no vão",sheep.position.distance_to(gate)<1)
			check("fechar sobre animal é recusado",not b.toggle_open(GATE).ok and b.pieces[GATE].is_open)
			if DisplayServer.get_name()!="headless":
				await shot("fazenda_aberta")
			sheep.walk(Vector2.UP*90,.16)
			check("agora atravessa",sheep.position.y<gate.y)
	await finish()
