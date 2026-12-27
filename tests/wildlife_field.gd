extends "res://tests/wildlife_tests.gd"
## Capturas de cenas controladas. As entidades sintéticas só existem nesta partida de teste.
var out = OS.get_environment("FAUNA_OUT")
var base: Vector2
var counter = 0

func _run() -> void:
	await start_game()
	sim=world.wildlife
	inv=game.inventory
	await frames(24)
	sim.set_physics_process(false)
	base=player.global_position
	check("origens em terra e no habitat",_habitats())
	match phase:
		"gallery": await _gallery()
		"migration": await _migration()
		"giant": await _giant()
		"trees": await _trees()
		"caves": await _caves()
		"pen","pen_back": await _pen(phase=="pen_back")
		"family": await _family()
		_: check("fase",false)
	await finish()

func _habitats() -> bool:
	for a in sim.live.values():
		var tile=Vector2i((a.home/32).floor())
		if not Catalog.allowed(a.profile,sim.biome_at(world.current_map,tile)):
			return false
	return true

func _migration() -> void:
	var point=base
	check("animal antes de mudar",place("walker","horse",point))
	var a=sim.live.walker
	var old=cm().chunk_of_pos(a.home)
	var next=cm().chunk_rect_tiles(old+Vector2i.RIGHT).get_center()
	# O centro histórico (264,600) fica no avião. Exercitar separadamente
	# o bloqueio do landmark e a migração para uma célula válida no mesmo chunk.
	check("avião continua sólido",world.current_map.is_tile_blocked(next))
	var point_found := false
	for x in range(1,8):
		var candidate=Vector2(next+Vector2i(x,0))*32+Vector2(16,16)
		if sim.viable(candidate,a.radius):
			a.position=candidate
			point_found=true
			break
	check("destino da migração livre",point_found)
	var expected=a.position
	var dest=cm().chunk_of_pos(a.position)
	var wr=weakref(a)
	sim.snapshot()
	sim._leave(old)
	check("deixa origem sem perder o indivíduo",sim.live.has("walker") and sim.index[dest].has("walker"))
	sim._leave(dest)
	await frames(3)
	check("corpo realmente liberado",wr.get_ref()==null)
	sim.populate(old)
	check("nenhum clone na origem",not sim.live.has("walker"))
	world._enter_map("overworld",Vector2(next)*32)
	sim.populate(dest)
	check("um registro e um corpo no destino",sim.live.has("walker") and sim.records.has("walker"))
	check("posição exata na migração",sim.live.has("walker") and sim.live.walker.position==expected)
	check("cache dentro da regra",ws().loaded_region_count()<=48)

func _trees() -> void:
	var tree
	for n in cm().nodes_near(Rect2(base-Vector2.ONE*480,Vector2.ONE*960)):
		if n.has_method("get_required_tool") and n.get_required_tool()==1 and not n.is_exhausted():
			tree=n
			break
	if not check("árvore de verdade",tree!=null):
		return
	check("ovelha",place("lamb","sheep",tree.global_position))
	var a=sim.live.lamb
	player.global_position=a.position+Vector2(4,0)
	inv.add_item("rope",1)
	a.row.ko=30
	check("condução",sim.interact(a,"AMARRAR"))
	check("âncora árvore",sim.interact(a,"PRENDER AQUI",tree))
	check("mesmo recurso no registro",sim.records.lamb.anchor==tree.node_id)
	if DisplayServer.get_name()!="headless":
		a.queue_redraw()
		await shot("ancora_arvore")
	var home=a.position
	world._enter_map("overworld",base+Vector2(8200,0))
	await frames(4)
	check("âncora fora da tela",not sim.live.has("lamb") and sim.records.lamb.tie=="tree")
	world._enter_map("overworld",home)
	sim.populate(cm().chunk_of_pos(home))
	sim.check_anchors()
	check("a mesma corda volta",sim.live.has("lamb") and sim.live.lamb.row.tie=="tree")
	check("desamarra",sim.interact(sim.live.lamb,"DESAMARRAR") and inv.get_count("rope")==1)

func _caves() -> void:
	for id in ["cave_small","cave_medium","cave_large"]:
		var map=world.get_map_source(id)
		world._enter_map(id,world._cell_to_feet(map.spawn_tile_world()))
		await frames(3)
		for c in cm().loaded_chunks():
			sim.populate(c)
		check(id+" sem capim e só fauna local",sim.live.size()>0 and sim.grass.is_empty() and _habitats() and sim.map==id,sim.diagnostics())
	world._enter_map("overworld",base)
	for c in cm().loaded_chunks():
		sim.populate(c)
	check("volta",sim.grass.size()>0 and _habitats())

func _giant() -> void:
	var center=Vector2(sim._ancestor)*32+Vector2(16,16)
	world._enter_map("overworld",center+Vector2(0,96))
	for c in cm().loaded_chunks():
		sim.populate(c)
	if not check("ancestral surge no mundo",sim.live.has("ancestor")):
		return
	var a=sim.live.ancestor
	check("gigante único",not sim.create("ancestor","ancient_devourer",base))
	var b=specimen("rabbit_field",a.position+Vector2(52,0))
	a.facing=Vector2.RIGHT
	a.victim=b.uid
	a.switch("grab")
	a.tick(.65)
	check("agarra no impacto",b.held_by==a.uid and b.health==b.max_health)
	a.tick(.28)
	sim.cancel(a)
	check("solta sem apagar",b.held_by=="" and not b.is_dead and b.collision_layer==16)
	a.switch("idle")
	a.victim=b.uid
	a.switch("grab")
	a.tick(.7)
	a.tick(.76)
	check("consumo único",b.is_dead and a.mode=="eat" and inv.get_count("meat_rabbit_field")==0)

func specimen(kind,pos,young=false):
	counter+=1
	var id="ancestor" if kind=="ancient_devourer" else "demo"+str(counter)
	var s=Catalog.all()[kind]
	sim.spawn(id,{"type":kind,"young":young,"hp":sim.max_hp(s,young),"x":pos.x,"y":pos.y,
		"parent":"","tie":"","anchor":"","ax":0,"ay":0,"ko":0,"trust":0,"calm":0,
		"mounted":false,"saddle":false,"reins":false})
	return sim.live[id]

func shot(label):
	await frames(4)
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	check(label,img.save_png(out.path_join(label+".png"))==OK)

func _gallery() -> void:
	var horse=specimen("horse",base+Vector2(65,5))
	horse.facing=Vector2.LEFT
	horse.pose()
	var child=specimen("horse",base+Vector2(102,29),true)
	child.facing=Vector2.LEFT
	child.pose()
	var sheep=specimen("sheep",base+Vector2(-60,12))
	var bunny=specimen("rabbit_field",base+Vector2(-22,8))
	var herb=specimen("deer",base+Vector2(-106,-20))
	herb.facing=Vector2.LEFT
	herb.pose()
	var monster=specimen("green_slime",base+Vector2(40,62))
	main.fauna_actions.select(horse.position+horse.origin+horse.region.size*.25)
	check("seleção pelo controle",player.target==horse)
	await shot("campo")
	horse.row.ko=29
	horse.switch("down")
	horse.phase=1
	horse.pose()
	await shot("captura")
	horse.row.ko=0
	horse.row.tie="player"
	horse.switch("idle")
	horse.pose()
	horse.leash.refresh(horse)
	await shot("corda")
	horse.position+=Vector2(61,0)
	horse.leash.refresh(horse)
	await shot("corda_tensa")
	horse.position-=Vector2(61,0)
	horse.row.merge({"tie":"","trust":3,"saddle":true,"reins":true,"mounted":true},true)
	sim.ride(horse)
	horse.facing=Vector2.RIGHT
	child.global_position+=Vector2(39,0)
	sim.drive(player,Vector2.RIGHT,.016)
	await shot("montaria")
	sim._unseat(horse)
	horse.row.mounted=false
	sim.despawn(horse)
	var giant=specimen("ancient_devourer",player.global_position+Vector2(-109,48))
	giant.facing=Vector2.RIGHT
	giant.victim=bunny.uid
	giant.switch("grab")
	giant.tick(.79)
	giant.tick(.11)
	await shot("gigante")
	sim.cancel(giant)
	sim.despawn(giant)
	await frames(60)
	for item in ["padded_tunic","wooden_club","wooden_chestplate","stone_club"]:
		var index=inv.find_empty_slot()
		inv.add_item(item,1)
		check("equipar "+item,game.equip_item(index))
		if item.ends_with("club"):
			player._set_facing_from(Vector2.LEFT)
			player._play_attack_animation()
			await frames(7)
			check("camada de arma acoplada",player.sprite.get_node("WeaponLayer").sprite_frames==game.items.get_item(item).visual_frames)
			await shot(item)
			await frames(50)
	for kind in ["horse","rabbit_field","sheep","wild_boar","gray_wolf","deer","green_slime","ancient_devourer"]:
		inv.add_item(Catalog.all()[kind].meat_item_id,1)
	main.hud._toggle_inventory()
	await shot("inventario")
	main.hud._toggle_inventory()
	world._enter_map("overworld",base)
	await frames(4)
	var wolf=specimen("gray_wolf",base+Vector2(-62,19))
	var deer=specimen("deer",base+Vector2(46,26))
	wolf.hunger=1
	wolf.facing=Vector2.RIGHT
	wolf.home=wolf.position
	player.global_position=base+Vector2(0,-82)
	for i in 16:
		await physics_frame
		sim.bins[Vector2i((wolf.position/sim.STEP).floor())]=[wolf,deer]
		if i==0:
			sim.Behavior.think(sim,wolf,.2)
			sim.Behavior.think(sim,deer,.2)
		wolf.tick(1./60)
		deer.tick(1./60)
	await shot("predador")
	world._enter_map("overworld",world._cell_to_feet(Vector2i(-39,199)))
	await frames(4)
	var snow=player.global_position
	specimen("arctic_fox",snow+Vector2(48,9))
	specimen("arctic_hare",snow-Vector2(42,3))
	specimen("polar_bear",snow+Vector2(94,-16))
	await shot("neve")
	var cave=world.get_map_source("cave_large")
	world._enter_map("cave_large",world._cell_to_feet(cave.spawn_tile_world()))
	await frames(4)
	specimen("blind_salamander",player.position+Vector2(-37,10))
	specimen("cave_bat",player.position+Vector2(-62,-28))
	specimen("deep_spider",player.position+Vector2(55,10))
	await shot("caverna")

func _pen(reopening):
	var data=game.building_pieces.get_piece("wood_fence")
	var builder=world.building
	if reopening:
		if not check("reabre a cerca e o morador",ws().structure_count()==12 and sim.records.has("demo1")):
			return
		var row=sim.records.demo1
		world._enter_map("overworld",Vector2(row.x,row.y))
		sim.populate(cm().chunk_of_pos(Vector2(row.x,row.y)))
		check("ovelha no curral",sim.live.has("demo1") and sim.live.demo1.row.tie=="fence")
		var sid=sim.live.demo1.row.anchor
		check("poste carregado",builder.pieces.has(sid))
		var n=inv.get_count("rope")
		check("demolição real",builder.demolish(sid).ok)
		sim.check_anchors()
		sim.check_anchors()
		check("queda da âncora devolve uma só vez",inv.get_count("rope")==n+1 and sim.live.demo1.row.tie=="")
		return
	var cell=_house_spot(Vector2i((base/32).floor()),[])
	var recs=_house_records(cell,"pen")
	for key in recs:
		var r=recs[key]
		if r.piece_id!="wood_wall_log":
			continue
		r.piece_id="wood_fence_gate" if key=="bp_test_pen_21" else "wood_fence"
		var hits=game.building_pieces.get_piece(r.piece_id).construction_hits_required
		r.construction_progress=hits
		r.construction_hits_required=hits
		check("peça "+key,ws().add_structure(key,r))
	builder.restore_from_world_state()
	var center=Vector2(cell)*32+Vector2(48,48)
	world._enter_map("overworld",center)
	await frames(5)
	var sheep=specimen("sheep",center)
	check("as doze peças",builder.pieces.size()==12)
	var near_fence=builder.pieces.bp_test_pen_22
	var step=center.direction_to(near_fence.position)
	for i in 60:
		await physics_frame
		sheep.walk(step*65,1./60)
	check("cerca bloqueia andar",center.distance_to(sheep.position)<48)
	inv.add_item("rope",1)
	sheep.row.ko=10
	check("captura no curral",sim.interact(sheep,"AMARRAR"))
	check("prende em parede da cerca",sim.interact(sheep,"PRENDER AQUI",near_fence))
	if DisplayServer.get_name()!="headless":
		sheep.queue_redraw()
		await shot("cercado")
	world._enter_map("overworld",base+Vector2(5000,0))
	check("sem presença física",not sim.live.has(sheep.uid) and not builder.pieces.has(near_fence.structure_id))
	check("grava antes de sair",ws().save_now())

func _family() -> void:
	var a=specimen("horse",base)
	var b=specimen("horse",base+Vector2(37,0))
	a.hunger=0
	b.hunger=0
	player.global_position=base+Vector2(480,0)
	check("sem ninhada no habitat errado",not sim.Family.birth(sim,a,b))
	var kind="deer"
	if not Catalog.allowed(Catalog.all()[kind],"dense_forest"):
		for s in Catalog.all().values():
			if s.category=="animal" and s.radius<12 and Catalog.allowed(s,"dense_forest"):
				kind=s.species_id
				break
	sim.despawn(a)
	sim.despawn(b)
	await frames(3)
	a=specimen(kind,base)
	b=specimen(kind,base+Vector2(32,0))
	a.hunger=0
	b.hunger=0
	game.session.fault="commit"
	check("nascimento revertido",not sim.Family.birth(sim,a,b) and not a.row.has("bred") and not b.row.has("bred") and not sim.live.has("born_"+a.uid))
	game.session.fault=""
	if not check("nascimento local",sim.Family.birth(sim,a,b)):
		return
	var young=sim.live["born_"+a.uid]
	check("filiação",young.row.young and young.row.parent==a.uid and not sim.Family.birth(sim,a,b))
	var radius=young.radius
	young.row.age=1800
	check("cresce com mesmo identificador",sim.Family.mature(sim,young) and young.radius>radius and not sim.records[young.uid].young)
