extends Node
## Somente entidades próximas têm corpo. As mudanças acompanham a geração do mundo.
const Catalog = preload("res://scripts/wildlife/catalog.gd")
const Animal = preload("res://scripts/wildlife/animal.gd")
const Family = preload("res://scripts/wildlife/family.gd")
const Behavior = preload("res://scripts/wildlife/behavior.gd")
const LENGTH := 128.0
const STEP := 240.0
const MAX_BRAIN_US := 1400
const FIELD := "wildlife_v1"

var world
var ws
var game
var map := ""
var live := {}
var grass := {}
var records := {}
var index := {}
var bins := {}
var pending := {}
var lead := ""
var mount := ""
var clock := 0.0
var stats := {"loads":0, "unloads":0, "ai_us":0, "nav_us":0, "decisions":0}
var _cursor := 0
var _family_seconds := 0.0
var _snapshot := 0.0
var _ancestor := Vector2i.ZERO
var _habitats := {}


func setup(scene) -> void:
	world = scene
	ws = world.get_world_state()
	game = get_node("/root/Game")
	for spec in Catalog.all().values():
		if spec.species_id in ["ancient_devourer","green_slime"]:
			continue # único por mundo e marcadores históricos, respectivamente
		for biome in [spec.primary_biome] + spec.secondary_biomes:
			if not _habitats.has(biome):
				_habitats[biome] = [[],[]]
			_habitats[biome][int(spec.category=="monster")].append(spec)
	world.player.died.connect(_lost_control)
	world.chunks.chunk_loaded.connect(_queue)
	world.chunks.chunk_unloaded.connect(_leave)
	# Um único candidato de origem, independente da ordem em que se visita o mapa.
	var src = world.get_map_source(world.config.start_map_id)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([src.map_id,src.def.map_seed,"ancestor"])
	for i in 4096:
		var tile: Vector2i = src.bounds_tiles.position + Vector2i(rng.randi_range(0,src.bounds_tiles.size.x-1),rng.randi_range(0,src.bounds_tiles.size.y-1))
		if biome_at(src,tile) == "dense_forest" and tile.distance_to(src.spawn_tile_world()) > 20 and src.blocked_rects(Rect2i(tile-Vector2i(2,2),Vector2i(5,5))).is_empty():
			_ancestor = tile
			break
	enter()


func enter() -> void:
	map = world.current_map_id()
	_family_seconds = 0.0
	bins.clear()
	records = ws.get_map_data(map).get(FIELD,{})
	index.clear()
	pending.clear()
	lead = ""
	mount = ""
	for uid in records:
		var r: Dictionary = records[uid]
		if r.type == "grass" or r.hp <= 0:
			continue
		_index(uid,r)
		if r.tie == "player":
			lead = uid
		if r.mounted:
			mount = uid
	for c in world.chunks.loaded_chunks():
		_queue(c)


func _queue(chunk: Vector2i) -> void:
	pending[chunk] = true


func _index(uid: String,r: Dictionary) -> void:
	var chunk: Vector2i = world.chunks.chunk_of_pos(Vector2(r.x,r.y))
	if not index.has(chunk):
		index[chunk] = {}
	index[chunk][uid] = true


func remember(a) -> void:
	var r: Dictionary = a.row
	r.x = snappedf(a.global_position.x,.125)
	r.y = snappedf(a.global_position.y,.125)
	var old: Dictionary = records.get(a.uid,{})
	if old == r:
		return
	if not old.is_empty():
		var origin: Vector2i = world.chunks.chunk_of_pos(Vector2(old.x,old.y))
		if index.has(origin):
			index[origin].erase(a.uid)
			if index[origin].is_empty():
				index.erase(origin)
	records[a.uid] = r.duplicate(true)
	if r.hp > 0:
		_index(a.uid,r)
	ws.wildlife_update(map,a.uid,r)


func snapshot() -> void:
	for a in live.values():
		if world.chunks.chunk_of_pos(a.global_position) != world.chunks.chunk_of_pos(a.home) or a.protected() or a.row.ko > 0 or a.health < a.max_health or a.row.trust > 0 or a.row.parent != "" or records.has(a.uid):
			remember(a)


func _leave(chunk: Vector2i) -> void:
	pending.erase(chunk)
	for uid in grass.keys():
		if world.chunks.chunk_of_pos(grass[uid].global_position) == chunk:
			grass[uid].queue_free()
			grass.erase(uid)
	for a in live.values():
		if world.chunks.chunk_of_pos(a.global_position) == chunk:
			despawn(a)


func despawn(a) -> void:
	if world.player.target == a:
		world.player.clear_target()
	cancel(a)
	if live.has(a.held_by):
		cancel(live[a.held_by])
	if a.row.young or a.protected() or a.health != a.max_health or a.row.ko > 0 or a.row.trust > 0 or records.has(a.uid) or a.home.distance_to(a.global_position) > .5:
		remember(a)
	live.erase(a.uid)
	a.queue_free()
	stats.unloads += 1


func biome_at(src,tile: Vector2i) -> String:
	return str(src.biome_def(src.biome_at(tile)).biome_id)


func viable(pos: Vector2, radius: float, spawning := true, flying := false) -> bool:
	var area := Rect2(pos-Vector2.ONE*radius,Vector2.ONE*radius*2)
	var src = world.current_map
	if not src.bounds_px().encloses(area):
		return false
	var first := Vector2i((area.position/32).floor())
	var last := Vector2i((area.end/32).floor())
	for y in range(first.y,last.y+1):
		for x in range(first.x,last.x+1):
			var tile := Vector2i(x,y)
			if src.is_tile_blocked(tile) or (not flying and src.terrain_water_depth(src.terrain_at(tile)) > 0):
				return false
	if not world.building.stream.blockers(area,spawning).is_empty():
		return false
	if spawning:
		for n in world.chunks.nodes_near(area.grow(70)):
			if n.has_method("get_blocking_rect") and n.get_blocking_rect().intersects(area):
				return false
	return true


func populate(chunk: Vector2i) -> void:
	var cm = world.chunks
	if not cm.is_loaded(chunk):
		return
	for uid in index.get(chunk,{}):
		if not live.has(uid):
			spawn(uid,records[uid].duplicate(true))
	if map == "overworld" and _ancestor != Vector2i.ZERO and cm.chunk_of_tile(_ancestor)==chunk:
		# O terreno livre não basta. Árvores e paredes já montadas podem fechar o primeiro ponto.
		if not records.has("ancestor") and not live.has("ancestor"):
			var interior: Rect2i = cm.chunk_rect_tiles(chunk).grow(-2)
			for i in interior.get_area():
				var cell := interior.position + Vector2i(i%interior.size.x, floori(float(i)/interior.size.x))
				if biome_at(world.current_map,cell)=="dense_forest" and create("ancestor","ancient_devourer",Vector2(cell)*32+Vector2(16,16)):
					break
	var src = world.current_map
	var rect: Rect2i = cm.chunk_rect_tiles(chunk)
	for i in 8:
		var plant := i >= 2
		var uid := ("grass_" if plant else "wild_")+"%d_%d_%d"%[chunk.x,chunk.y,i]
		if live.has(uid) or (records.has(uid) and not plant):
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(["fauna",src.def.map_seed,map,uid])
		if i==1 and rng.randf() < .48:
			continue
		for attempt in 7:
			var tile := rect.position + Vector2i(rng.randi_range(1,rect.size.x-2),rng.randi_range(1,rect.size.y-2))
			if not src.contains_tile(tile):
				continue
			var pos := Vector2(tile)*32+Vector2(16,16)
			var habitat := biome_at(src,tile)
			if plant:
				if habitat not in ["plains","temperate_forest","dense_forest","tropical_forest","pink_blossom_grove","colorful_grove"] or src.terrain_def(src.terrain_at(tile)).terrain_id not in ["grass","dark_grass","pink_grass","dirt"]:
					continue
				if habitat == "dense_forest" and src.density_at(tile) > .86:
					continue
				if viable(pos,9) and not grass.has(uid):
					plant_at(uid,pos,posmod(uid.hash(),3))
					break
				continue
			if not _habitats.has(habitat):
				continue
			var pool: Array = _habitats[habitat][int(rng.randf()<.18)]
			if pool.is_empty():
				continue
			var s: Dictionary = pool[rng.randi_range(0,pool.size()-1)]
			if s.radius > 20 and rng.randf() < .8:
				break
			if tile.distance_to(src.spawn_tile_world()) < (8 if s.category == "monster" else 3):
				continue
			if create(uid,s.species_id,pos):
				if s.category=="animal" and rng.randf() < .26:
					var baby := pos + Vector2(32,0)
					if src.contains_tile(tile+Vector2i.RIGHT) and Catalog.allowed(s,biome_at(src,tile+Vector2i.RIGHT)):
						create(uid+"_j",s.species_id,baby,true,uid if s.temperament=="herd" else "")
				break


func max_hp(spec: Dictionary,young: bool) -> int:
	return maxi(1, int(spec.health * (.5 if young else 1.0)))


func create(uid: String, kind: String, pos: Vector2, young := false, parent := "") -> bool:
	if live.has(uid) or records.has(uid):
		return false
	var s: Dictionary = Catalog.all()[kind]
	if not viable(pos,s.radius+4):
		return false
	for other in live.values():
		if other.global_position.distance_to(pos) < other.radius+s.radius+10:
			return false
	spawn(uid,{"type":kind,"young":young,"hp":max_hp(s,young),"x":pos.x,"y":pos.y,
		"parent":parent,"tie":"","anchor":"","ax":0,"ay":0,"ko":0,"trust":0,"calm":0,
		"mounted":false,"saddle":false,"reins":false})
	return true


func spawn(uid: String,row: Dictionary) -> void:
	if live.has(uid) or row.hp <= 0:
		return
	var a := Animal.new()
	a.setup(self,uid,row,Catalog.all()[row.type])
	world.entities.add_child(a)
	live[uid] = a
	stats.loads += 1
	if row.mounted:
		ride(a)


func plant_at(uid: String,pos: Vector2,size: int) -> void:
	var patch := Sprite2D.new()
	var cut := records.has(uid)
	patch.texture = load("res://assets/items/fibrous_grass_%d%s.png"%[size,"_cut" if cut else ""])
	patch.offset = Vector2(0,-13)
	patch.scale = Vector2.ONE*(.49+size*.105)
	patch.position = pos
	patch.set_meta("size",size)
	world.entities.add_child(patch)
	grass[uid] = patch


func _physics_process(delta: float) -> void:
	if world == null or world.is_traveling() or game.session.blocked != "":
		return
	clock += delta
	if not pending.is_empty():
		var c: Vector2i = pending.keys()[0]
		pending.erase(c)
		populate(c)
	_snapshot += delta
	if _snapshot >= 1:
		_snapshot = 0
		if lead!="" and live.has(lead) and (world.player.dead or live[lead].global_position.distance_to(world.player.global_position)>LENGTH+16):
			release(live[lead])
		snapshot()
		check_anchors()
	bins.clear()
	var actors := live.values()
	for a in actors:
		var key := Vector2i((a.global_position/STEP).floor())
		if not bins.has(key):
			bins[key] = []
		bins[key].append(a)
	_family_seconds += delta
	if _family_seconds >= 30:
		_family_seconds -= 30
		Family.step(self,30)
	stats.nav_us = 0
	var t := Time.get_ticks_usec()
	for i in actors.size():
		_cursor = (_cursor+1)%actors.size()
		var a = actors[_cursor]
		if a.rethink <= 0:
			Behavior.think(self,a,.2)
			stats.decisions += 1
		if Time.get_ticks_usec()-t >= MAX_BRAIN_US:
			break
	stats.ai_us = Time.get_ticks_usec()-t
	for a in actors:
		a.tick(delta)
		if a.is_dead and a.phase >= 1:
			despawn(a)


func nearby(pos: Vector2) -> Array:
	var c := Vector2i((pos/STEP).floor())
	var found := []
	for i in range(-1,2):
		for j in range(-1,2):
			found.append_array(bins.get(c+Vector2i(i,j),[]))
	return found


func visible_to(a,pos: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(a.global_position,pos,1)
	return world.get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func steer(a,destination: Vector2) -> Vector2:
	var t := Time.get_ticks_usec()
	var pos: Vector2 = a.global_position
	var goal := destination
	if not visible_to(a,destination):
		var path: PackedVector2Array = world.find_path(pos,destination)
		for point in path:
			if pos.distance_to(point)>5:
				goal = point
				break
	stats.nav_us += Time.get_ticks_usec()-t
	return pos.direction_to(goal)


func anchor(r: Dictionary) -> Vector2:
	return world.player.global_position if r.tie=="player" else Vector2(r.ax,r.ay)


func can_move(a,pos: Vector2) -> bool:
	if not world.chunks.is_pos_loaded(pos) or not viable(pos,a.radius,false,a.profile.can_fly):
		return false
	if a.row.tie != "" and pos.distance_to(anchor(a.row)) > LENGTH:
		return false
	return true


func reach(a,b) -> float:
	return a.radius+(8 if b == world.player else b.radius)+16


func hit(a) -> void:
	var b = world.player if a.victim == Behavior.PLAYER else live.get(a.victim)
	if b == null or a.is_dead or not visible_to(a,b.global_position):
		return
	if a.global_position.distance_to(b.global_position)>reach(a,b) or a.facing.dot(a.global_position.direction_to(b.global_position))<.25:
		return
	if b != world.player and (b.is_dead or b.protected() or b.held_by!="" or b.row.type not in a.profile.prey):
		return
	if a.mode=="grab":
		if b != world.player and b.radius <= 12 and b.row.ko<=0:
			b.held_by = a.uid
			b.intention = Vector2.ZERO
			b.collision_layer = 0
			b.z_index = 1
			b.switch("down")
			b.phase = 1
			b.pose()
		return
	b.take_damage(int(a.profile.attack),a)


func carry(a) -> void:
	var b = live.get(a.victim)
	if b == null or b.held_by != a.uid:
		return
	# A posição física e salva continua no apoio. Apenas a apresentação acompanha a mão.
	var offset: Vector2 = a.global_position-b.global_position+a.sockets.hand.lerp(a.sockets.mouth,clampf((a.phase-.56)*4,0,1))
	b.origin = offset - b.region.size*.25
	b.queue_redraw()
	if a.phase >= .9:
		damage(b,b.health,a)


func cancel(a) -> void:
	var b = live.get(a.victim)
	if b != null and b.held_by == a.uid:
		b.held_by = ""
		b.collision_layer = 16
		b.z_index = 0
		b._pose = -1
		b.switch("idle")
		b.pose()
	a.victim = ""


## As mutações só ficam visíveis depois que a mesma geração confirma o personagem.
func commit(a, op: String, patch: Dictionary, cost := "", drops := [], xp := 0) -> bool:
	if not is_instance_valid(a) or live.get(a.uid) != a or a.is_dead or world.is_traveling() or not game.begin_inventory():
		return false
	if cost != "" and not game.inventory.remove_item(cost,1):
		return game.end_inventory(false)
	var before: Dictionary = a.row.duplicate(true)
	var level: int = game.progression.level
	var points: int = game.progression.xp
	var delivered: Array = game._deliver_drops(drops)
	game.progression.set_block_signals(true)
	var gained: int = game.progression.add_xp(xp)
	game.progression.set_block_signals(false)
	a.row.merge(patch,true)
	remember(a)
	world._save_player_location(true)
	var ok: bool = ws.commit_action("wildlife_"+op)
	if not ok:
		a.row = before
		remember(a)
		game.progression.level = level
		game.progression.xp = points
	game.end_inventory(ok)
	if ok:
		if gained:
			game.progression.leveled_up.emit(game.progression.level,gained)
		if xp:
			game.progression.xp_changed.emit(game.progression.level,game.progression.xp,game.progression.required_xp())
		if xp or not delivered.is_empty():
			game.reward_granted.emit({"drops":delivered,"xp":xp,"levels_gained":gained})
	return ok


func damage(a,amount: int,source) -> void:
	if a.is_dead or a.row.ko > 0 or a.protected() or (a.held_by != "" and live.get(a.held_by)!=source):
		return
	var human: bool = source==world.player
	if human and (not visible_to(a,source.global_position) or source.global_position.distance_to(a.global_position)>source.attack_range+a.radius):
		return
	var club: bool = human and game.equipment.get_equipped_id("weapon") in ["wooden_club","stone_club"]
	var hp: int = maxi(0,a.health-amount)
	var half: int = ceili(a.max_health*.5)
	if club and a.profile.capturable and hp<=half:
		if not commit(a,"knockout",{"hp":mini(half,a.health),"ko":30.0}):
			return
		cancel(a)
		a.switch("down")
	elif hp == 0:
		var drops := []
		if human:
			drops.append({"id":a.profile.meat_item_id,"amount":1 if a.row.young or a.radius<9 else 2})
			for id in a.profile.additional_drops:
				drops.append({"id":id,"amount":1})
		if not commit(a,"death",{"hp":0,"trust":0}, "",drops,int(a.profile.xp) if human and not a.row.young else 0):
			return
		cancel(a)
		if not human and source is Animal:
			cancel(source)
			source.hunger = .85
			source.switch("eat")
			source.rethink = 2.6
			source.intention = Vector2.ZERO
		if world.player.target == a:
			world.player.clear_target()
		a.switch("death")
		a.collision_layer = 0
	else:
		cancel(a)
		a.row.hp = hp
		remember(a)
		a.switch("hurt")
		a.phase = 0
	a.health_changed.emit(a.health,a.max_health)


func collect(uid: String) -> bool:
	if not grass.has(uid) or records.has(uid) or world.is_traveling():
		return false
	var node: Sprite2D = grass[uid]
	if world.player.dead or world.player.input_locked or mount!="" or world.player.is_in_water() or world.player.working or world.player.harvesting:
		return false
	if world.player.global_position.distance_to(node.global_position)>57 or not visible_to(node,world.player.global_position):
		game.notice.emit("Aproxime-se do capim.","warning")
		return false
	if not game.begin_inventory():
		return false
	var size: int = node.get_meta("size")
	var count: int = [1,2,4][size] + posmod(uid.hash(),2 if size==0 else 3)
	var drops: Array = game._deliver_drops([{"id":"plant_fiber","amount":count}])
	var cut := {"type":"grass","cut":true}
	ws.wildlife_update(map,uid,cut)
	var ok: bool = ws.commit_action("wildlife_fiber")
	if ok:
		records[uid] = cut
		node.texture = load("res://assets/items/fibrous_grass_%d_cut.png"%size)
	else:
		ws.wildlife_update(map,uid,{})
	game.end_inventory(ok)
	if ok:
		game.reward_granted.emit({"drops":drops,"xp":0,"levels_gained":0})
	return ok


func interact(a,verb: String,post = null) -> bool:
	var p = world.player
	if not is_instance_valid(a) or a.is_dead or a.held_by!="" or live.get(a.uid)!=a or p.dead or p.input_locked or p.is_in_water() or p.working or p.harvesting:
		return false
	if p.global_position.distance_to(a.global_position) > (LENGTH+2 if a.row.tie=="player" else 62) or not visible_to(a,p.global_position):
		game.notice.emit("Aproxime-se por um caminho livre.","warning")
		return false
	match verb:
		"AMARRAR":
			if a.row.ko<=0 or not a.profile.capturable or a.row.tie!="" or lead!="" or mount!="":
				return false
			if game.inventory.get_count("rope")==0:
				game.notice.emit("Você precisa de uma corda.","warning")
				return false
			if commit(a,"tie",{"tie":"player"},"rope"):
				lead = a.uid
				return true
		"SOLTAR","DESAMARRAR":
			if a.row.tie!="":
				return release(a)
		"PRENDER AQUI":
			if lead!=a.uid or not is_instance_valid(post) or post.is_queued_for_deletion():
				return false
			var pos: Vector2 = post.global_position
			if p.global_position.distance_to(pos)>62 or a.global_position.distance_to(pos)>LENGTH:
				return false
			var tree: bool = post.has_method("get_required_tool")
			if tree:
				if post.get_required_tool()!=1 or post.is_exhausted() or not ws.is_registered(post.node_id):
					return false
			elif post.state!=2 or post.data.piece_id not in ["wood_fence","wood_fence_reinforced"]:
				return false
			var id: String = post.node_id if tree else post.structure_id
			if commit(a,"anchor",{"tie":"tree" if tree else "fence","anchor":id,"ax":pos.x,"ay":pos.y}):
				lead = ""
				return true
		"ACALMAR":
			if a.row.type=="horse" and not a.row.young and a.row.tie!="" and a.row.ko<=0 and a.row.calm<=0 and a.row.trust<3:
				if commit(a,"calm",{"trust":a.row.trust+1,"calm":5}):
					game.notice.emit("Confiança %d/3"%a.row.trust,"info")
					return true
		"SELA","RÉDEAS":
			if a.row.trust==3 and not a.row.mounted:
				var slot := "saddle" if verb=="SELA" else "reins"
				var id := "horse_"+slot
				var equipped: bool = a.row[slot]
				return commit(a,"gear",{slot:not equipped},"" if equipped else id,[{"id":id,"amount":1}] if equipped else [])
		"MONTAR":
			if mount!="" or lead!="" or not a.profile.mountable or a.row.young or a.row.trust!=3 or a.row.tie!="" or a.row.ko>0 or p.get("_attacking") or p.get("_cooldown")>0:
				return false
			if commit(a,"mount",{"mounted":true}):
				ride(a)
				return true
		"DESMONTAR":
			if mount==a.uid:
				return dismount(a)
	return false


func release(a) -> bool:
	if a.row.tie=="":
		return false
	if not commit(a,"release",{"tie":"","anchor":"","ax":0,"ay":0},"",[{"id":"rope","amount":1}]):
		return false
	if lead==a.uid:
		lead = ""
	a.queue_redraw()
	return true


func check_anchors() -> void:
	for a in live.values():
		if a.row.tie=="fence" and not ws.has_structure(a.row.anchor):
			release(a)
		elif a.row.tie=="tree" and world.chunks.is_pos_loaded(anchor(a.row)):
			var key: String = ws.storage_key_for(map,anchor(a.row))
			if ws.get_region_record(key,a.row.anchor).get("exhausted",false):
				release(a)


# A montaria e os arreios ficam no local da queda. Nunca puxar o animal até o ponto de renascimento.
func _lost_control() -> void:
	var a = live.get(mount)
	if a != null:
		a.row.mounted = false
		remember(a)
		_unseat(a)
	var tied = live.get(lead)
	if tied != null:
		release(tied)


func ride(a) -> void:
	mount = a.uid
	var p = world.player
	p.clear_target()
	p.harvester.clear_interaction_target()
	p.collision_mask = 0
	p.collision_layer = 0
	p.global_position = a.global_position
	p.get_node("GroundShadow").hide()
	p.sprite.hide()
	a.queue_redraw()
	a.intention = Vector2.ZERO
	a.switch("idle")
	game.notice.emit("Montado. Desmonte para lutar, trabalhar, nadar ou viajar.","info")


func drive(p,direction: Vector2,delta: float) -> void:
	var a = live.get(mount)
	if a == null:
		return
	var speed: float = p.current_move_speed()
	if direction.is_zero_approx():
		a.switch("idle")
	else:
		var run: bool = direction.length() > .95
		a.switch("gallop" if run else ("trot" if direction.length()>.72 else "walk"))
		a.walk(direction.normalized()*speed*(1.8 if run else (1.5 if a.mode=="trot" else 1.15)),delta)
		p._set_facing_from(direction)
	p.global_position = a.global_position
	p.velocity = Vector2.ZERO
	p._play("idle_"+p.facing)
	a.queue_redraw()
	a.pose()


func dismount(a) -> bool:
	var p = world.player
	for i in 16:
		var spot: Vector2 = a.global_position+Vector2.RIGHT.rotated(TAU*i/16)*(a.radius+17)
		if not world.chunks.is_pos_loaded(spot) or not viable(spot,10) or not visible_to(a,spot):
			continue
		var shape := PhysicsShapeQueryParameters2D.new()
		shape.shape = CircleShape2D.new()
		shape.shape.radius = 10
		shape.transform = Transform2D(0,spot)
		if not world.get_world_2d().direct_space_state.intersect_shape(shape,1).is_empty():
			continue
		p.global_position = spot
		if not commit(a,"dismount",{"mounted":false}):
			p.global_position = a.global_position
			world._save_player_location(true)
			return false
		_unseat(a)
		return true
	game.notice.emit("Sem espaço para desmontar.","warning")
	return false


func diagnostics() -> String:
	var monsters := 0
	var ropes := 0
	var pages := {}
	for a in live.values():
		monsters += int(a.profile.category=="monster")
		ropes += int(a.row.tie!="")
		pages[a.page] = true
	var target = world.player.target
	var note := ""
	if is_instance_valid(target) and target is Animal:
		note = "  %s %s %s HP %d %s confiança %d %s"%[target.enemy_name,target.uid,target.mode,target.health,target.row.tie,target.row.trust,world.chunks.chunk_of_pos(target.global_position)]
	note += "  %s • %d montado • nav %d µs • entradas/saídas %d/%d"%[map,int(mount!=""),stats.nav_us,stats.loads,stats.unloads]
	return "Fauna %d · monstros %d · registros %d · cordas %d · páginas %d · IA %d µs%s"%[live.size()-monsters,monsters,records.size(),ropes,pages.size(),stats.ai_us,note]



func _unseat(a) -> void:
	var p = world.player
	mount = ""
	p.collision_mask = 5
	p.collision_layer = 2
	p.get_node("GroundShadow").show()
	p.sprite.show()
	a.queue_redraw()
	p.sprite.position = p.SPRITE_REST_POSITION
