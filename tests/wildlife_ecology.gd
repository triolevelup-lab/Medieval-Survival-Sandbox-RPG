extends "res://tests/wildlife_tests.gd"
## tests/run_ecology.py. Uma partida por cenário, passo físico acelerado,
## sem salto dos relógios de vida, movimento, colisões ou quadros de impacto.
const CASES := {
	"A":["plains",["sheep","sheep","sheep*","cattle","cattle","horse","rabbit_field","field_maw"]],
	"B":["temperate_forest",["deer","deer","deer*","gray_wolf","rabbit_field","rabbit_field","red_fox","squirrel","squirrel"]],
	"C":["dense_forest",["deer","brown_bear","wild_boar","sheep","gray_wolf","sheep","squirrel","moss_eater","badger"]],
	"D":["cold",["arctic_hare","arctic_fox","arctic_hare","arctic_fox","polar_bear","arctic_hare","arctic_hare","ice_slime"]],
	"E":["cave",["cave_bat","deep_spider","blind_salamander","blind_salamander","cave_devourer","cave_bat","abyss_slime"]],
	"F":["plains",["sheep","sheep","cattle","horse"]],
	"G":["dense_forest",["ancient_devourer","sheep","squirrel","deer","deer","badger","sheep","squirrel"]],
	"H":["temperate_forest",[]],
	"I":["plains",["sheep","sheep","sheep","rabbit_field","rabbit_field","rabbit_field","horse","cattle","cattle","horse"]]
}

var center: Vector2
var kinds := {}
var ages := {}
var seen := {}
var causes := {}
var actions := []
var captures := {}
var elapsed := 0.0
var started: int
var first_clock: float
var smallest := 0
var largest := 0
var pen_escapes := {}
var extra_population := {}
var player_hits := 0
var max_tension := 0.0
var initial_commits := 0
var grabbed := {}
var initial_spots := []


func _run() -> void:
	await start_game()
	sim = world.wildlife
	inv = game.inventory
	sim.set_physics_process(false)
	if not check("cenário identificado",CASES.has(phase)):
		await finish()
		return
	var habitat: String = CASES[phase][0]
	var map_id := "cave_large" if phase=="E" else "overworld"
	var source = world.get_map_source(map_id)
	var tile := _site(source,habitat)
	if not check("terreno no bioma",tile!=Vector2i.ZERO,str(tile)):
		await finish()
		return
	center = Vector2(tile)*32+Vector2(16,16)
	world._enter_map(map_id,center)
	await frames(18)
	if phase=="F":
		await _farm(tile)
	elif phase=="H":
		for c in cm().loaded_chunks():
			sim.populate(c)
	else:
		_seed_group(habitat)
	sim.pending.clear()
	sim.ecology.meal.connect(_meal)
	if not check("grupo inicial",not sim.live.is_empty() and failures==0):
		await finish()
		return
	for a in sim.live.values():
		initial_spots.append({"uid":a.uid,"species":a.row.type,"young":a.row.young,
			"x":a.global_position.x,"y":a.global_position.y,"hunger":a.hunger,
			"biome":sim.biome_at(source,Vector2i((a.global_position/32).floor()))})
	print("SEED ",JSON.stringify({"case":phase,"map":map_id,"hero":str(center),"initial":initial_spots}))
	first_clock=sim.clock
	initial_commits=ws().stats.get("commits",0)
	started=Time.get_ticks_usec()
	_sample(true)
	var minutes := int(fixture) if int(fixture)>0 else 60
	var hz := maxi(1,int(OS.get_environment("ECO_HZ")))
	Engine.physics_ticks_per_second=hz
	sim.set_physics_process(true)
	await physics_frame
	for tick in range(1,hz*60*minutes+1):
		# Evita o renascimento do protagonista, que mudaria a amostra de área.
		if player.health<player.max_health:
			player_hits += 1
			player.health=player.max_health
		if phase=="I" and tick%(hz*120)==0:
			_hunt()
		await physics_frame
		elapsed=sim.clock-first_clock
		_sample(false)
		if tick%(hz*60)==0:
			var minute := int(tick/(hz*60.0))
			if minute in [10,30,60] or minute==minutes:
				_report(minute)
	sim.set_physics_process(false)
	check("tempo simulado",absf(elapsed-minutes*60)<.2,str(elapsed))
	check("censo sem entradas inesperadas",extra_population.is_empty(),str(extra_population))
	check("gravação e catálogo",ws().save_now() and Catalog.valid(sim.records))
	if phase=="F":
		check("fazenda sem fugas ou duplicação",pen_escapes.is_empty() and sim.live.size()==4 and captures.size()==2)
		check("tensão no limite",max_tension<=sim.LENGTH+.02,str(max_tension))
	if phase=="G":
		check("um único ancestral",sim.live.has("ancestor") and kinds.ancient_devourer.max==1)
	if phase=="I" and minutes>=10:
		check("caça exercitada",not causes.is_empty())
	await finish()


func _site(source,biome: String) -> Vector2i:
	var rng := RandomNumberGenerator.new()
	rng.seed=110
	for i in 20000:
		var t: Vector2i = source.bounds_tiles.position+Vector2i(rng.randi_range(0,source.bounds_tiles.size.x-1),rng.randi_range(0,source.bounds_tiles.size.y-1))
		if sim.biome_at(source,t)!=biome or not source.blocked_rects(Rect2i(t-Vector2i(2,2),Vector2i(5,5))).is_empty():
			continue
		if phase!="E":
			if t.distance_to(sim._ancestor)<60 or t.distance_to(source.spawn_tile_world())<60:
				continue
			if sim.biome_at(source,t+Vector2i(16,0))!=biome or sim.biome_at(source,t-Vector2i(16,0))!=biome:
				continue
		return t
	return Vector2i.ZERO


func _seed_group(habitat: String) -> void:
	var list: Array = CASES[phase][1]
	var offsets := [Vector2(-508,30),Vector2(480,-40),Vector2(-200,360),Vector2(150,-340)]
	var group := []
	for i in list.size():
		var kind: String = list[i].trim_suffix("*")
		var uid := "ancestor" if kind=="ancient_devourer" else "wild_eco_%s_%d"%[phase,i]
		var young: bool = kind!=list[i]
		var parent := "wild_eco_%s_0"%phase if young else ""
		var origin: Vector2 = center+offsets[floori(i/3.0)]
		if i%3!=0 and not group.is_empty():
			origin=group[-1].position
		var made := false
		for radius in range(0,896,16):
			for angle in 16:
				var pt := origin+Vector2.RIGHT.rotated(angle*TAU/16)*radius
				if not cm().is_pos_loaded(pt) or pt.distance_to(center)<150:
					continue
				var tile := Vector2i((pt/32).floor())
				if not world.current_map.contains_tile(tile) or sim.biome_at(world.current_map,tile)!=habitat:
					continue
				if sim.create(uid,kind,pt,young,parent):
					made=true
					break
			if made:
				break
		if not check("coloca "+uid+" "+kind,made):
			return
		var a=sim.live[uid]
		group.append(a)
		if a.profile.diet=="predator":
			a.hunger=.90
	for a in group:
		var d := INF
		for b in group:
			if b.row.type in a.profile.prey and a.position.distance_to(b.position)<d:
				d=a.position.distance_to(b.position)
				a.facing=a.position.direction_to(b.position)


func _farm(tile: Vector2i) -> void:
	var cell:=_house_spot(tile,[])
	if not check("clareira",cell.x!=-99999):
		return
	var records := _house_records(cell,"ecopen")
	for key in records:
		var r: Dictionary = records[key]
		if r.piece_id!="wood_wall_log":
			continue
		r.piece_id="wood_fence_gate" if key=="bp_test_ecopen_21" else "wood_fence"
		var hits: int = game.building_pieces.get_piece(r.piece_id).construction_hits_required
		r.construction_progress=hits
		r.construction_hits_required=hits
		check("peça "+key,ws().add_structure(key,r))
	world.building.restore_from_world_state()
	center = Vector2(cell)*32+Vector2(48,48)
	world._enter_map("overworld",center)
	await frames(8)
	for i in 4:
		var pos := center+Vector2(-19+38*(i%2),-19+38*floori(i/2.0))
		var uid := "wild_eco_F_%d"%i
		if not check("morador "+uid,sim.create(uid,CASES.F[1][i],pos)):
			return
		var a=sim.live[uid]
		if i<2:
			inv.add_item("rope",1)
			a.row.ko=15
			if check("amarrar",sim.interact(a,"AMARRAR")):
				captures[uid]=true
			if i==0:
				check("prender no poste",sim.interact(a,"PRENDER AQUI",world.building.pieces.bp_test_ecopen_22))
			else:
				check("soltar dentro do curral",sim.interact(a,"SOLTAR"))
		if i==3:
			a.row.trust=3
		sim.remember(a)


func _hunt() -> void:
	var old: Vector2 = player.global_position
	for a in sim.live.values():
		if a.is_dead or a.row.young or a.protected() or a.row.type.begins_with("ancient"):
			continue
		# Intervenção controlada no alcance. Não cronometra input nem animação.
		player.global_position=a.global_position+Vector2.RIGHT*8
		sim.damage(a,500,player)
		player.global_position=old
		if a.is_dead:
			causes[a.uid]="player"
			return


func _meal(hunter: String, prey: String) -> void:
	causes[prey]=sim.live[hunter].row.type


func _event(a,what: String,cause: String="") -> void:
	var e := {"s":snappedf(elapsed,.001),"uid":a.uid,"type":a.row.type,
		"event":what,"x":a.global_position.x,"y":a.global_position.y}
	if cause!="":
		e.cause=cause
	if what=="arrival":
		e.distance=a.global_position.distance_to(player.global_position)
		e.visible=world._view_rect().has_point(a.global_position)
		check("imigração fora da tela "+a.uid,not e.visible and e.distance>=410)
	actions.append(e)


func _sample(first: bool) -> void:
	var alive := 0
	for data in kinds.values():
		data.final=0
		data.young=0
		data.active=0
	for a in sim.live.values():
		var kind: String = a.row.type
		if not kinds.has(kind):
			kinds[kind]={"initial":0,"final":0,"min":0,"max":0,"young":0,"young_start":0,"matured":0,
				"births":0,"deaths":0,"causes":{},"captures":0,"replacements":0,"active":0,"active_peak":0}
		var info: Dictionary = kinds[kind]
		info.active+=1
		if not seen.has(a.uid):
			seen[a.uid]=true
			ages[a.uid]=a.row.young
			if first:
				info.initial+=1
				info.young_start+=int(a.row.young)
				info.captures+=int(captures.has(a.uid))
			elif a.uid.begins_with("born_"):
				info.births+=1
				_event(a,"birth")
			elif a.uid.begins_with("arrival_"):
				info.replacements+=1
				_event(a,"arrival")
			else:
				extra_population[a.uid]=true
		if a.held_by!="":
			grabbed[a.uid]=true
		if a.is_dead:
			if seen[a.uid]:
				seen[a.uid]=false
				info.deaths+=1
				var cause: String = causes.get(a.uid,"unknown")
				info.causes[cause]=int(info.causes.get(cause,0))+1
				_event(a,"death",cause)
			continue
		if not seen[a.uid]:
			extra_population[a.uid]=true
		if ages[a.uid] and not a.row.young:
			info.matured+=1
			ages[a.uid]=false
			_event(a,"grown")
		info.final+=1
		info.young+=int(a.row.young)
		alive+=1
		if phase=="F":
			if not Rect2(center-Vector2(48,48),Vector2(96,96)).has_point(a.position):
				pen_escapes[a.uid]=true
			max_tension=maxf(max_tension,a.leash.used)
	for data in kinds.values():
		data.min=data.final if first else mini(data.min,data.final)
		data.max=maxi(data.max,data.final)
		data.active_peak=maxi(data.active_peak,data.active)
	smallest=alive if first else mini(smallest,alive)
	largest=maxi(largest,alive)


func _report(minute: int) -> void:
	var census_ok := true
	var alive := 0
	for info in kinds.values():
		alive+=info.final
		if info.initial+info.births+info.replacements-info.deaths!=info.final or info.causes.has("unknown"):
			census_ok=false
	var data := {"case":phase,"map":sim.map,"minutes":minute,"sim_s":elapsed,
		"wall_s":(Time.get_ticks_usec()-started)/1e6,"physics_hz":Engine.physics_ticks_per_second,
		"active":sim.live.size(),"living":alive,"min_living":smallest,"max_living":largest,
		"species":kinds,"records":sim.records.size(),"commits":int(ws().stats.get("commits",0))-initial_commits,
		"giveups":sim.stats.get("giveups",0),"player_hit_frames":player_hits,
		"grabbed_ids":grabbed.keys(),"max_rope":max_tension,"escapes":pen_escapes.keys(),
		"events":actions}
	print("ECO ",JSON.stringify(data))
	check("balanço por espécie, minuto "+str(minute),census_ok)
