extends RefCounted
## Só uma morte confirmada de um animal selvagem comum abre uma vaga.
## O relógio é local. A carga do chunk e o tempo fora da partida não o adiantam.
signal meal(hunter: String, prey: String)

const REGION := 768.0
const MAX_REGION := 18
const MAX_SPECIES := 4
const MAX_PREDATORS := 3
const MAX_ACTIVE := 32
const FARM_MARGIN := 160.0
const OFFSCREEN := 410.0
const PREFIX := "arrival_"

var _waiting := {} # chunk da morte -> {id: segundos restantes}
var _turn := 0


static func wild(row: Dictionary) -> bool:
	return (not row.get("claimed",false) and row.tie == "" and row.trust == 0
		and not row.mounted and not row.saddle and not row.reins and row.ko <= 0)


static func near_farm(sim, pos: Vector2) -> bool:
	var area := Rect2(pos,Vector2.ZERO).grow(FARM_MARGIN)
	if not sim.world.building.stream.query(area).is_empty():
		return true
	for other in sim.live.values():
		if not other.is_dead and not wild(other.row) and area.has_point(other.global_position):
			return true
	return false


static func _next_id(uid: String) -> String:
	# A lápide wild_ original fica para sempre. A sequência do último imigrante
	# permite avançar sem ressuscitar nenhum ID ou acumular uma lápide por ciclo.
	if uid.begins_with("wild_"):
		return PREFIX+"1_"+uid
	if uid.begins_with(PREFIX):
		var parts := uid.trim_prefix(PREFIX).split("_",true,1)
		if parts.size()==2 and parts[0].is_valid_int() and parts[1].begins_with("wild_"):
			var n := int(parts[0])
			if n > 0 and n < 2147483647:
				return PREFIX+str(n+1)+"_"+parts[1]
	return ""


static func death_patch(sim, a) -> Dictionary:
	var patch := {"hp":0,"trust":0}
	if (a.row.young or not wild(a.row) or _next_id(a.uid)=="" or a.profile.category!="animal"
			or near_farm(sim,a.global_position)):
		return patch
	# Os predadores repõem-se mais devagar. A variação evita vagas simultâneas.
	var delay := 1200 if a.profile.diet=="predator" else 450
	patch.vacancy = delay + 30 * posmod(hash([sim.map,a.uid]),6)
	return patch


func enter(sim) -> void:
	_waiting.clear()
	_turn = 0
	for uid in sim.records:
		var row: Dictionary = sim.records[uid]
		if row.has("vacancy"):
			_enqueue(sim,uid,row)


func died(sim, a) -> void:
	if a.row.has("vacancy"):
		_enqueue(sim,a.uid,a.row)


func _enqueue(sim, uid: String, row: Dictionary) -> void:
	if row.hp != 0 or row.young or not wild(row) or _next_id(uid)=="":
		return
	if sim.Catalog.all()[row.type].category!="animal":
		return
	var chunk: Vector2i = sim.world.chunks.chunk_of_pos(Vector2(row.x,row.y))
	if not _waiting.has(chunk):
		_waiting[chunk] = {}
	_waiting[chunk][uid] = int(row.vacancy)


static func room(sim, profile: Dictionary, pos: Vector2) -> bool:
	# Mesma capacidade para imigração e nascimento. Não contar o registro e
	# o corpo dele duas vezes, nem ignorar o vizinho de um chunk descarregado.
	if sim.live.size()>=MAX_ACTIVE or near_farm(sim,pos):
		return false
	var neighbors := []
	for a in sim.live.values():
		if not a.is_dead and a.global_position.distance_squared_to(pos)<=REGION*REGION:
			neighbors.append(a.row)
	for c in sim.world.chunks.chunks_in_px(Rect2(pos,Vector2.ZERO).grow(REGION)):
		for key in sim.index.get(c,{}):
			if sim.live.has(key):
				continue
			var r: Dictionary = sim.records[key]
			if r.hp>0 and Vector2(r.x,r.y).distance_squared_to(pos)<=REGION*REGION:
				neighbors.append(r)
	if neighbors.size()>=MAX_REGION:
		return false
	var count := 0
	var hunters := 0
	var prey := 0
	for row in neighbors:
		if row.type==profile.species_id:
			count += 1
		if sim.Catalog.all()[row.type].diet=="predator":
			hunters += 1
		if row.type in profile.prey and wild(row):
			prey += 1
	if profile.diet=="predator" and (hunters>=MAX_PREDATORS or prey < (hunters+1)*2):
		return false
	return count<MAX_SPECIES


func _arrive(sim, uid: String) -> bool:
	var row: Dictionary = sim.records[uid]
	var profile: Dictionary = sim.Catalog.all()[row.type]
	var id := _next_id(uid)
	if sim.live.has(uid) or sim.live.has(id) or sim.records.has(id):
		return false
	var death := Vector2(row.x,row.y)
	var view: Rect2 = sim.world._view_rect().grow(80.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([sim.map,id,floori(sim.clock/30.0)])
	var src = sim.world.current_map
	for attempt in 16:
		var spot := death+Vector2.RIGHT.rotated(rng.randf()*TAU)*rng.randf_range(192,REGION)
		var tile := Vector2i((spot/32).floor())
		spot = Vector2(tile)*32+Vector2(16,16)
		if view.has_point(spot) or spot.distance_to(sim.world.player.global_position)<OFFSCREEN:
			continue
		if not sim.world.chunks.is_pos_loaded(spot) or not src.contains_tile(tile):
			continue
		if not sim.Catalog.allowed(profile,sim.biome_at(src,tile)):
			continue
		if not room(sim,profile,spot):
			continue
		var danger := false
		for a in sim.live.values():
			if not a.is_dead and a.row.type in profile.predators and a.global_position.distance_to(spot)<240:
				danger = true
				break
		if danger or not sim.create(id,row.type,spot):
			continue
		# Sem recompensa nem efeito externo. Os dois registros seguem juntos
		# na próxima geração, como a movimentação, sem forçar uma gravação.
		sim.remember(sim.live[id])
		if uid.begins_with(PREFIX):
			sim.records.erase(uid)
			sim.ws.wildlife_update(sim.map,uid,{})
		else:
			row.erase("vacancy")
			sim.ws.wildlife_update(sim.map,uid,row)
		return true
	return false


func step(sim, seconds: int) -> void:
	if _waiting.is_empty():
		return
	var ready := []
	for c in sim.world.chunks.loaded_chunks():
		if not _waiting.has(c):
			continue
		var bucket: Dictionary = _waiting[c]
		for uid in bucket:
			var row: Dictionary = sim.records[uid]
			var remaining := maxi(0,int(bucket[uid])-seconds)
			bucket[uid] = remaining
			# Salvar em blocos, sem marcar a partida a cada decisão da IA.
			if int(row.vacancy)-remaining>=120 or (remaining==0 and row.vacancy!=0):
				row.vacancy = remaining
				sim.ws.wildlife_update(sim.map,uid,row)
			if remaining==0:
				ready.append([c,uid])
	# No máximo uma tentativa por período. Rodízio para que uma vaga sem
	# espaço não bloqueie as demais, inclusive em áreas de caça frequente.
	if ready.is_empty() or not sim.pending.is_empty():
		return
	var item: Array = ready[_turn%ready.size()]
	_turn += 1
	if _arrive(sim,item[1]):
		_waiting[item[0]].erase(item[1])
		if _waiting[item[0]].is_empty():
			_waiting.erase(item[0])
