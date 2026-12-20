extends RefCounted
## Só o tempo ativo conta. A primeira geração selvagem tem no máximo uma cria por casal.
const MATURITY := 1800
const INTERVAL := 900
const CAP := 4

static func mature(sim,a) -> bool:
	if a.is_dead or not a.row.young or a.held_by!="" or a.row.ko>0 or a.mode in ["death","hurt","recover"]:
		return false
	var size: float = a.profile.radius
	if not sim.viable(a.position,size) or a.row.get("age",0)<MATURITY:
		return false
	for b in sim.nearby(a.position):
		if b!=a and a.position.distance_to(b.position)<size+b.radius:
			return false
	var hp := maxi(1,roundi(a.profile.health*float(a.health)/a.max_health))
	if not sim.commit(a,"grow",{"young":false,"parent":"","hp":hp}):
		return false
	a.max_health=int(a.profile.health)
	a.enemy_name=a.profile.display_name
	a.radius=size
	a.get_child(0).shape.radius=size
	a.atlas=load("res://assets/wildlife/"+a.row.type+".tres")
	a._pages.clear()
	a._pose=-1
	a.pose()
	a.health_changed.emit(hp,a.max_health)
	return true

static func available(a) -> bool:
	return (a.profile.category=="animal" and not a.row.young and a.held_by=="" and not a.protected()
		and a.health==a.max_health and a.row.ko==0 and a.hunger<.45 and a.mode in ["idle","eat","walk","rest"]
		and not a.row.get("bred",false) and not a.uid.begins_with("born_"))

static func birth(sim,a,b) -> bool:
	if not available(a) or not available(b) or a.row.type!=b.row.type or a.uid==b.uid:
		return false
	if a.position.distance_to(b.position)>88 or not sim.visible_to(a,b.position):
		return false
	if a.position.distance_to(sim.world.player.position)<410 or sim.live.size()>=32:
		return false
	var count := 0
	for other in sim.nearby(a.position):
		if other.row.type==a.row.type:
			count+=1
	if count>=CAP:
		return false
	var id: String = "born_"+(a.uid if a.uid<b.uid else b.uid)
	for i in 8:
		var spot: Vector2 = a.position+Vector2.RIGHT.rotated(i*TAU/8)*(a.radius*2+18)
		if not sim.world.chunks.is_pos_loaded(spot) or not sim.visible_to(a,spot):
			continue
		var tile := Vector2i((spot/32).floor())
		if not sim.Catalog.allowed(a.profile,sim.biome_at(sim.world.current_map,tile)):
			continue
		if not sim.create(id,a.row.type,spot,true,a.uid):
			continue
		var child=sim.live[id]
		sim.remember(child)
		b.row.bred=true
		sim.remember(b)
		if sim.commit(a,"birth",{"bred":true}):
			return true
		# Nenhum sinal de recompensa ou atualização separada no disco em caso de recusa.
		b.row.erase("bred")
		sim.remember(b)
		var bucket=sim.index[sim.world.chunks.chunk_of_pos(spot)]
		bucket.erase(id)
		if bucket.is_empty():
			sim.index.erase(sim.world.chunks.chunk_of_pos(spot))
		sim.records.erase(id)
		sim.ws.wildlife_update(sim.map,id,{})
		sim.live.erase(id)
		child.queue_free()
		return false
	return false

static func step(sim,seconds: int) -> void:
	for a in sim.live.values():
		if a.is_dead or a.profile.category!="animal":
			continue
		if a.row.young:
			a.row.age=mini(MATURITY,int(a.row.get("age",0))+seconds)
			sim.remember(a)
			if a.row.age>=MATURITY:
				mature(sim,a)
			continue
		if not available(a):
			continue
		a.family_time+=seconds
		if a.family_time<INTERVAL:
			continue
		for b in sim.nearby(a.position):
			if b.family_time>=INTERVAL and birth(sim,a,b):
				return
