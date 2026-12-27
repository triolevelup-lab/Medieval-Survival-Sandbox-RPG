extends "res://tests/wildlife_field.gd"
const RATE := 24
var frame_index := 0
var coords = {}
var traces = {}
var active = []
var heading = ""

func _run() -> void:
	await start_game()
	sim=world.wildlife
	inv=game.inventory
	await frames(24)
	sim.set_physics_process(false)
	player.set_physics_process(false)
	main.hud.hide()
	for a in sim.live.values():
		sim.despawn(a)
	await frames(3)
	var groups = {}
	for s in Catalog.all().values():
		if not groups.has(s.primary_biome):
			groups[s.primary_biome] = []
		groups[s.primary_biome].append([s.species_id,false,s.visual_scale])
		if s.category=="animal":
			groups[s.primary_biome].append([s.species_id,true,s.visual_scale*.59])
	locate(groups)
	for biome in groups:
		if not coords.has(biome):
			continue
		await stage(biome,groups[biome])
		if phase=="sample":
			break
	if phase=="all":
		await special()
	var log=FileAccess.open(out.path_join("trace.json"),FileAccess.WRITE)
	log.store_string(JSON.stringify(traces))
	log.close()
	print("TOTAL ",frame_index)
	await finish()

func locate(groups):
	var rng=RandomNumberGenerator.new()
	rng.seed=72396413
	var scores={}
	for id in ["overworld","cave_large"]:
		var src=world.get_map_source(id)
		var area=src.bounds_tiles.grow(-7)
		for i in (22000 if id=="overworld" else 800):
			var c=area.position+Vector2i(rng.randi_range(0,area.size.x-1),rng.randi_range(0,area.size.y-1))
			var b=sim.biome_at(src,c)
			if not groups.has(b) or (b=="cave")!=(id=="cave_large") or src.is_tile_blocked(c) or src.terrain_water_depth(src.terrain_at(c))!=0:
				continue
			var score=0.
			var threshold=scores.get(b,1e6)
			for x in [-8,-4,0,4,8]:
				for y in [-3,0,3]:
					var t=c+Vector2i(x,y)
					score+=src.density_at(t)+float(sim.biome_at(src,t)!=b)*4+5*float(src.is_tile_blocked(t) or src.terrain_water_depth(src.terrain_at(t))!=0)
				if score>=threshold:
					break
			if score<threshold:
				scores[b]=score
				coords[b]=[id,c]
	print("LOCAIS ",coords,scores)
	check("biomas",groups.size()==coords.size())

func place_scene(biome):
	for a in active:
		if is_instance_valid(a) and sim.live.has(a.uid):
			sim.despawn(a)
	active=[]
	await frames(3)
	base=world._cell_to_feet(coords[biome][1])
	world._enter_map(coords[biome][0],base)
	player.set_physics_process(false)
	await frames(5)
	player.camera.reset_smoothing()

func stage(biome,models):
	await place_scene(biome)
	heading=biome
	models.sort_custom(func(a,b):return a[2]>b[2])
	var row1=ceil(models.size()/2.)
	var row2=models.size()-row1
	for i in models.size():
		var s=Catalog.all()[models[i][0]]
		var count=row1 if i<row1 else row2
		var col=i if i<row1 else i-row1
		var pos=base+Vector2((col+.5-count/2.)*560/count-26,-44 if i<row1 else 112)
		var best=INF
		var selected=pos
		var radius=s.radius*(.65 if models[i][1] else 1)
		for dy in [0,12,-12,24,-24,36,-36]:
			for dx in [0,-8,8,-16,16,-24,24]:
				var start=pos+Vector2(dx,dy)
				var cost=0.
				if not sim.viable(start,radius+1) or sim.biome_at(world.current_map,Vector2i((start/32).floor()))!=biome:
					continue
				for offset in [0,12,24,36,48]:
					var lane=start+Vector2(offset,0)
					if not sim.viable(lane,radius+1):cost+=1000
				cost+=Vector2(dx,dy).length()
				if cost<best:
					best=cost
					selected=start
		if best==INF:
			print("SEM FAIXA ",s.species_id," ",models[i][1]," ",pos)
		var a=specimen(s.species_id,selected,models[i][1])
		a.facing=Vector2.RIGHT
		a.pose()
		active.append(a)
		check("local "+s.species_id+" jovem="+str(models[i][1]),sim.viable(selected,radius) and sim.biome_at(world.current_map,Vector2i((selected/32).floor()))==biome)
	print("GRUPO ",biome," ",models," ",frame_index)
	if phase=="locate":
		return
	for i in 60:
		for a in active:
			if i==0:
				a.switch("idle")
			if i==6:
				a.switch("walk")
				a.intention=Vector2.RIGHT*a.profile.speed*(.75 if a.row.young else 1.)
			if i==26:
				a.switch("run")
				a.intention=Vector2.RIGHT*a.profile.run_speed*(.75 if a.row.young else 1.)
			if i==42:
				a.intention=Vector2.ZERO
				a.facing=Vector2(1,1).normalized()
				a.switch("attack" if a.atlas.animations.has("attack") else "alert")
			a.tick(1./RATE)
		await record()

func special():
	await place_scene("plains")
	var a=specimen("horse",base-Vector2(18,0))
	active=[a]
	a.row.trust=3
	a.row.reins=true
	a.row.saddle=true
	a.facing=Vector2.RIGHT
	a.pose()
	heading="horse"
	for i in 75:
		if i==3:
			check("monta",sim.interact(a,"MONTAR"))
		if i==59:
			check("desmonta",sim.interact(a,"DESMONTAR"))
		if a.row.mounted:
			var input=Vector2.ZERO
			if i>=15 and i<48:
				input=Vector2.RIGHT.rotated(floor((i-15.)/8.)*PI/4.)*(.7 if i<23 else (.8 if i<31 else 1.))
			sim.drive(player,input,1./RATE)
		a.tick(1./RATE)
		await record()
	await place_scene("dense_forest")
	var giant=specimen("ancient_devourer",base+Vector2(-88,74))
	var prey=specimen("rabbit_field",giant.position+Vector2(50,0))
	active=[giant,prey]
	heading="ancient_devourer"
	giant.facing=Vector2.RIGHT
	giant.victim=prey.uid
	giant.switch("grab")
	var previous=prey.origin+prey.region.size*.25
	var jump=0.
	for i in 55:
		giant.tick(1./RATE)
		prey.tick(1./RATE)
		var center=prey.origin+prey.region.size*.25
		if prey.held_by==giant.uid and not prey.is_dead:
			jump=maxf(jump,center.distance_to(previous))
		previous=center
		if i==19:check("presa segura",prey.held_by==giant.uid)
		if i==37:check("presa consumida",prey.is_dead and not prey.is_visible_in_tree())
		await record()
	check("subida gradual em vez de salto de 30 px no plano",jump<15,str(jump))

func record():
	await RenderingServer.frame_post_draw
	var pic=root.get_texture().get_image()
	if frame_index==0:
		print("SAIDA ",pic.get_size()," FORMATO ",pic.get_format())
	pic.convert(Image.FORMAT_RGB8)
	if (phase=="all" or frame_index%10==0) and pic.save_png(out.path_join("f%04d.png" % frame_index))!=OK:
		push_error("falha ao gravar prova")
	if not traces.has(heading):
		traces[heading]=[]
	var rows=[]
	for a in active:
		var point=a.get_global_transform_with_canvas().origin
		rows.append([a.row.type+("_young" if a.row.young else ""),a.mode,a._pose,roundi(point.x*2),roundi(point.y*2)])
	traces[heading].append([frame_index,rows])
	frame_index+=1
