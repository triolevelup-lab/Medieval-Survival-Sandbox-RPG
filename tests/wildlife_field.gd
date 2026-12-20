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
	a.position=Vector2(next)*32+Vector2(16,16)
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
	var id="demo"+str(counter)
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
	await shot("corda")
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
