extends "res://tests/world_tests.gd"
## A mesma pasta isolada nas fases prepare, reopen e final. O processo de teste exige --test-saves.
const Catalog = preload("res://scripts/wildlife/catalog.gd")
var sim
var inv

func _run() -> void:
	await start_game()
	sim = world.wildlife
	inv = game.inventory
	for i in 20:
		await physics_frame
	print("NATURAL ",sim.diagnostics()," capim=",sim.grass.size()," ancestral=",sim._ancestor)
	check("capim em clareiras iniciais",sim.grass.size()>0)
	check("fauna de origem",sim.live.size()>0)
	check("há candidato único ao ancestral",sim._ancestor!=Vector2i.ZERO)
	sim.set_physics_process(false)
	if phase=="prepare":
		_check_catalog()
		_capture()
	elif phase=="reopen":
		_return()
	elif phase=="final":
		check("não renasce a presa",sim.records.get("doe",{}).get("hp",-1)==0 and not sim.live.has("doe"))
		check("carne em uma única cópia",inv.get_count("meat_rabbit_field")==1)
		check("desmontou sem duplicar",sim.mount=="" and sim.live.has("pony") and sim.records.pony.trust==3)
	elif phase=="recipes":
		_recipes()
	elif phase=="hunt":
		_hunt()
	else:
		check("fase conhecida",false)
	await frames(3)
	await finish()

func _check_catalog() -> void:
	var models = 0
	var count = 0
	var clips = 0
	var pages = {}
	check("54 fichas",Catalog.all().size()==54)
	for s in Catalog.all().values():
		var ok = game.items.has_item(s.meat_item_id)
		for young in [false,true]:
			if young and s.category!="animal":
				continue
			var atlas = load("res://assets/wildlife/"+s.species_id+("_young" if young else "")+".tres")
			models += 1
			for path in atlas.pages:
				pages[path]=true
				ok = ok and ResourceLoader.exists(path)
			for clip in atlas.animations.values():
				count += clip[1]*8
				clips += 1
				ok = ok and (clip[0]+clip[1]*8)*atlas.stride<=atlas.frames.size()
		check("páginas, carne e sequências "+s.species_id,ok)
	print("CATÁLOGO ",models," ",clips," ",count," ",pages.size())
	check("total de modelos e quadros",models==90 and count==44544)
	check("schema rejeita ficha incompleta",not Catalog.valid({"wolf":{"type":"gray_wolf"}}))

func _capture() -> void:
	var pos = player.global_position
	if not check("espaço para cavalo",place("pony","horse",pos)):
		return
	var a = sim.live.pony
	player.global_position = a.global_position+Vector2(8,0)
	var spot = player.global_position
	sim.plant_at("grass_test",spot,2)
	game.session.fault="commit"
	check("fibra revertida",not sim.collect("grass_test") and inv.get_count("plant_fiber")==0)
	game.session.fault=""
	check("colhe uma vez",sim.collect("grass_test") and not sim.collect("grass_test"))
	var n = inv.get_count("plant_fiber")
	check("tufo grande",n>=4 and n<=6)
	inv.add_item("plant_fiber",11-n)
	check("11 fibras não bastam",not game.craft_recipe("rope",1).ok)
	inv.add_item("plant_fiber",1)
	check("livro consome 12",game.craft_recipe("rope",1).ok and inv.get_count("plant_fiber")==0 and inv.get_count("rope")==1)
	var slot = inv.find_empty_slot()
	inv.add_item("wooden_club",1)
	check("equipar porrete",game.equip_item(slot))
	sim.damage(a,a.max_health,player)
	check("porrete interrompe em metade",a.health==ceili(a.max_health*.5) and a.row.ko==30)
	game.session.fault="commit"
	check("corda não some em falha",not sim.interact(a,"AMARRAR") and inv.get_count("rope")==1 and a.row.tie=="")
	game.session.fault=""
	check("captura consome uma vez",sim.interact(a,"AMARRAR") and not sim.interact(a,"AMARRAR") and inv.get_count("rope")==0 and sim.lead==a.uid)
	check("limite físico da corda",not sim.can_move(a,spot+Vector2(150,0)))
	a.tick(29.9)
	check("29,9 segundos ainda caído",a.row.ko>0)
	a.tick(.2)
	check("acordou ainda preso",a.row.ko==0 and a.row.tie=="player")
	a.tick(1.2)
	for i in 3:
		check("acalmar sem repetição %d"%i,sim.interact(a,"ACALMAR") and not sim.interact(a,"ACALMAR"))
		a.tick(5.1)
	check("devolve corda só uma vez",sim.interact(a,"SOLTAR") and not sim.interact(a,"SOLTAR") and inv.get_count("rope")==1)
	for pair in [["horse_saddle","SELA"],["horse_reins","RÉDEAS"]]:
		inv.add_item(pair[0],1)
		check("equipamento "+pair[1],sim.interact(a,pair[1]) and inv.get_count(pair[0])==0)
	check("montaria",sim.interact(a,"MONTAR") and sim.mount==a.uid and a.row.mounted)
	check("schema de montaria",Catalog.valid(sim.records))
	check("confirmar conjunto",game.save_now() and ws().save_now())

func _return() -> void:
	if not check("reabre montado",sim.live.has("pony") and sim.mount=="pony"):
		return
	var a = sim.live.pony
	check("mesmo cavalo e arreios",a.row.trust==3 and a.row.saddle and a.row.reins and a.row.mounted and a.global_position.distance_to(player.global_position)<1)
	check("tufo não duplica",sim.records.has("grass_test") and inv.get_count("plant_fiber")==0)
	game.session.fault="commit"
	check("desmontagem revertida",not sim.interact(a,"DESMONTAR") and a.row.mounted and sim.mount==a.uid)
	game.session.fault=""
	check("desmontagem",sim.interact(a,"DESMONTAR") and not a.row.mounted)
	var chunk = cm().chunk_of_pos(a.global_position)
	var old = weakref(a)
	sim._leave(chunk)
	check("remove do índice vivo",not sim.live.has("pony") and sim.index[chunk].has("pony"))
	sim.populate(chunk)
	sim.populate(chunk)
	check("mesmo id, outra instância",sim.live.has("pony") and sim.live.pony!=old.get_ref() and sim.live.pony.row.saddle)
	if not check("coloca presa",place("doe","rabbit_field",player.global_position)):
		return
	var b = sim.live.doe
	player.global_position = b.global_position+Vector2(5,0)
	game.unequip_item("weapon")
	var xp = game.progression.xp
	game.session.fault="commit"
	sim.damage(b,1000,player)
	check("falha não mata nem paga",not b.is_dead and inv.get_count("meat_rabbit_field")==0 and game.progression.xp==xp)
	game.session.fault=""
	sim.damage(b,1000,player)
	sim.damage(b,1000,player)
	check("morte só paga uma vez",b.is_dead and inv.get_count("meat_rabbit_field")==1)
	check("grava",game.save_now() and ws().save_now())

func place(uid,kind,pos) -> bool:
	for i in range(1,18):
		for j in 16:
			var spot = pos+Vector2.RIGHT.rotated(j*TAU/16)*(i*24)
			if sim.create(uid,kind,spot):
				return true
	return false

func _hunt() -> void:
	var prior = inv.get_count("meat_rabbit_field")
	check("predador",place("fox","red_fox",player.global_position))
	var a = sim.live.fox
	var pos = a.global_position+Vector2(15,0)
	sim.create("prey","rabbit_field",pos+Vector2(40,0))
	if not sim.live.has("prey"):
		place("prey","rabbit_field",pos)
	var b = sim.live.prey
	b.global_position=pos
	a.facing=Vector2.RIGHT
	a.victim=b.uid
	a.switch("attack")
	a.tick(.01)
	check("preparação sem golpe",b.health==b.max_health)
	a.tick(.5)
	var hp=b.health
	a.tick(.05)
	check("impacto único",hp<b.max_health and b.health==hp)
	sim.damage(b,1000,a)
	check("predação sem pagamento ao jogador",b.is_dead and a.mode=="eat" and inv.get_count("meat_rabbit_field")==prior)

func _recipes() -> void:
	var Grid=load("res://scripts/crafting/crafting_grid.gd")
	var costs={"rope":{"plant_fiber":12},"wooden_club":{"wood":12},"stone_club":{"stone":20},
		"horse_saddle":{"raw_hide":6,"rope":2,"wood":4},"horse_reins":{"raw_hide":2,"rope":1}}
	var i=10
	for id in costs:
		var r=load("res://data/recipes/r%d_%s.tres"%[i,id])
		i+=1
		var grid=Grid.new()
		grid.setup(3,3)
		for y in r.grid_height:
			for x in r.grid_width:
				grid.set_cell(3*y+x,r.cell_item(x,y))
		check(id+" custo exato",r.get_requirements()==costs[id])
		var before={}
		for item in costs[id]:
			before[item]=inv.get_count(item)
			inv.add_item(item,costs[id][item])
		check(id+" sem bancada é recusada",not game.craft_recipe(id,0).ok)
		var preview=game.crafting.preview(grid)
		if not check(id+" desenho reconhecido",preview.output_id==id,str(preview)):
			continue
		var total=inv.get_count(id)
		game.session.fault="commit"
		check(id+" falha sem produto",not game.craft_from_grid(grid) and inv.get_count(id)==total)
		game.session.fault=""
		check(id+" grade produz um",game.craft_from_grid(grid) and inv.get_count(id)==total+1)
		for item in costs[id]:
			check(id+" consumo "+item,inv.get_count(item)==before[item])
		if id.ends_with("_club"):
			var layer=game.items.get_item(id).visual_frames
			check("camada "+id,layer.has_animation("attack_down") and layer.has_animation("walk_left") and layer.has_animation("idle_up"))
