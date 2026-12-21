extends "res://tests/wildlife_tests.gd"
## Ensaios dirigidos. Só a verificação de persistência avança diretamente o
## relógio da população. As medições de uma hora ficam em wildlife_ecology.gd.
const EXPECT := "user://test_sandbox/eco_origin.json"
const ID := "wild_eco_slot"
const FIRST := "arrival_1_"+ID
const SECOND := "arrival_2_"+ID
const CENTER := Vector2(19664,18768)


func _run() -> void:
	await start_game()
	sim=world.wildlife
	sim.set_physics_process(false)
	inv=game.inventory
	world._enter_map("overworld",CENTER)
	await frames(8)
	sim.pending.clear()
	match phase:
		"guards": _guards()
		"vacant": _vacant()
		"replace": _replace()
		"settled": _settled()
		_: check("fase",false)
	await finish()


func _guards() -> void:
	for pair in [["hunter","gray_wolf"],["wild_buck","wild_boar"],["wild_kit","rabbit_field"],
			["wild_claim","sheep"],["wild_gear","horse"],["ancestor","ancient_devourer"]]:
		if not check("insere "+pair[0],place(pair[0],pair[1],CENTER)):
			return
	var a=sim.live.hunter
	var prey=sim.live.wild_kit
	var boar=sim.live.wild_buck
	a.hunger=1.0
	check("javali na lista e com risco aceitável",boar.row.type in a.profile.prey and sim.Behavior._prey_score(a,boar,60)>0)
	a.row.hp=30
	check("lobo ferido evita risco",sim.Behavior._prey_score(a,boar,60)<=0)
	a.row.hp=a.max_health
	a.pursuing=sim.Behavior.CHASE_LIMIT
	sim.Behavior.think(sim,a,.2)
	check("desiste e descansa",a.pursuing==0 and a.hunt_rest>8 and a.mode not in ["attack","grab"])
	sim.Behavior.metabolism(a,1)
	sim.Behavior.think(sim,a,.2)
	check("não reinicia no passo seguinte",a.pursuing==0 and a.hunt_rest>0)
	prey.row.ko=10
	check("presa inconsciente fora da seleção",sim.Behavior._prey_score(a,prey,5)<=0)
	prey.row.ko=0
	var before: int = inv.get_count(prey.profile.meat_item_id)
	sim.damage(prey,1000,a)
	check("come e fica saciado",a.mode=="eat" and a.hunger==0 and sim.records.hunter.hunger==0 and before==inv.get_count(prey.profile.meat_item_id))
	sim.Behavior.metabolism(a,300)
	check("cinco minutos sem fome suficiente",a.hunger<sim.Behavior.HUNT_THRESHOLD)
	var ancient=sim.live.ancestor
	check("único sem reposição",not sim.Ecology.death_patch(sim,ancient).has("vacancy"))
	ancient.hunger=0
	sim.Behavior.metabolism(ancient,600)
	check("dez minutos sem nova caça do Ancestral",ancient.hunger<sim.Behavior.HUNT_THRESHOLD)
	var horse=sim.live.wild_gear
	horse.row.trust=3
	horse.row.mounted=true
	check("montaria não abre vaga",not sim.Ecology.death_patch(sim,horse).has("vacancy"))
	horse.row.mounted=false
	check("domesticado não reproduz",not sim.Family.available(horse))
	var sheep=sim.live.wild_claim
	player.global_position=sheep.global_position+Vector2.RIGHT*4
	inv.add_item("rope",1)
	sheep.row.ko=15
	check("amarra e solta",sim.interact(sheep,"AMARRAR") and sim.interact(sheep,"SOLTAR"))
	sheep.row.ko=0
	sheep.hunger=0
	check("captura anterior bloqueia cria, caça e reposição",sheep.row.get("claimed",false)
		and not sim.Family.available(sheep) and sim.Behavior._prey_score(a,sheep,5)<=0
		and not sim.Ecology.death_patch(sim,sheep).has("vacancy"))
	sim.damage(sheep,1000,player)
	check("morre sem vaga mesmo solta",sheep.is_dead and not sim.records.wild_claim.has("vacancy"))
	var r: Dictionary = sim.records[prey.uid].duplicate(true)
	r.vacancy=-1
	check("validação da espera",not Catalog.valid({prey.uid:r}))
	r.erase("vacancy")
	check("lápide anterior à atualização aceita",Catalog.valid({prey.uid:r}))


func _vacant() -> void:
	if not check("adulto comum",place(ID,"rabbit_field",CENTER)):
		return
	var a=sim.live[ID]
	player.global_position=a.position+Vector2.RIGHT*4
	game.session.fault="commit"
	sim.damage(a,1000,player)
	check("falha na morte não cria vaga",not a.is_dead and not a.row.has("vacancy") and sim.ecology._waiting.is_empty())
	game.session.fault=""
	sim.damage(a,1000,player)
	if not check("morte abre uma vaga",a.is_dead and sim.records[ID].get("vacancy",0)>=450):
		return
	var initial := int(a.row.vacancy)
	var chunk: Vector2i = cm().chunk_of_pos(a.global_position)
	sim.despawn(a)
	for i in 3:
		sim._leave(chunk)
		sim.populate(chunk)
	check("não nasce na recarga do chunk",not sim.live.has(ID) and not sim.live.has(FIRST) and sim.records[ID].vacancy==initial)
	sim.ecology.step(sim,120)
	check("espera parcial",sim.records[ID].vacancy==initial-120)
	world._enter_map("overworld",spawn_feet())
	sim.ecology.step(sim,3600)
	check("vaga fora da área ativa fica congelada",sim.records[ID].vacancy==initial-120 and not sim.live.has(FIRST))
	player.global_position=spawn_feet()
	write_json(EXPECT,{"vacancy":initial-120,"meat":inv.get_count("meat_rabbit_field")})
	check("grava espera",ws().save_now())


func _advance(id: String) -> void:
	for tick in 80:
		sim.clock+=30
		sim.ecology.step(sim,30)
		if sim.live.has(id):
			return


func _replace() -> void:
	var expected:=read_json(EXPECT)
	if not check("reabre com a mesma espera e sem duplicação",
		sim.records.get(ID,{}).get("vacancy",-1)==expected.vacancy and not sim.records.has(FIRST)):
		return
	sim.ecology.step(sim,int(expected.vacancy)-1)
	check("uma fração antes da hora",not sim.live.has(FIRST))
	_advance(FIRST)
	if not check("imigrante de ID novo",sim.live.has(FIRST) and not sim.live.has(ID) and sim.records[ID].hp==0):
		return
	var a=sim.live[FIRST]
	check("fora da tela e no habitat",not world._view_rect().grow(80).has_point(a.position)
		and a.position.distance_to(player.global_position)>=410 and Catalog.allowed(a.profile,sim.biome_at(world.current_map,Vector2i((a.position/32).floor()))))
	check("sem novo pagamento",expected.meat==inv.get_count("meat_rabbit_field"))
	player.global_position=a.position+Vector2.RIGHT*4
	sim.damage(a,1000,player)
	sim.despawn(a)
	player.global_position=CENTER
	world._save_player_location(true)
	_advance(SECOND)
	check("segunda imigração sem reaproveitar ID",sim.live.has(SECOND) and not sim.live.has(FIRST)
		and sim.records[ID].hp==0 and not sim.records.has(FIRST) and not sim.records[ID].has("vacancy"))
	check("grava nova população",ws().save_now())


func _settled() -> void:
	if not check("reabre a geração mais recente",sim.records.has(SECOND) and not sim.records.has(FIRST)
			and sim.records.get(ID,{}).get("hp",-1)==0 and sim.ecology._waiting.is_empty()):
		return
	var r: Dictionary = sim.records[SECOND]
	var chunk: Vector2i = cm().chunk_of_pos(Vector2(r.x,r.y))
	for i in 3:
		sim._leave(chunk)
		sim.populate(chunk)
		sim.ecology.step(sim,3600)
	var count:=0
	for a in sim.live.values():
		if a.uid.ends_with(ID):
			count+=1
	check("um corpo e nenhum ancestral ressuscitado",count==1 and sim.live.has(SECOND) and not sim.live.has(ID))
	check("dois pagamentos pelas duas mortes",inv.get_count("meat_rabbit_field")==read_json(EXPECT).meat+1)
