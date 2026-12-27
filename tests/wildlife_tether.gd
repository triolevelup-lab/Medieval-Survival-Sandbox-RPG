extends "res://tests/wildlife_farm.gd"
## Limite físico em campo livre, depois operações econômicas no curral de verdade.
const Schema = preload("res://scripts/systems/save_schema.gd")

func _run() -> void:
	await start_game()
	sim=world.wildlife
	inv=game.inventory
	await frames(24)
	sim.set_physics_process(false)
	if phase=="limit":
		await _limit()
	elif phase=="refund":
		await _prepare()
		if failures==0:
			await _refund()
	elif phase=="bench":
		_benches()
	elif phase=="cache":
		_cache()
	else:
		check("fase desconhecida",false)
	await finish()


func _measure(a) -> void:
	max_rope=maxf(max_rope,a.leash.used)
	violations+=int(a.leash.used>128.001 or a.row.tie!="player")


func _limit() -> void:
	var landmarks=world.current_map.landmark_solids
	var valid=not landmarks.is_empty()
	for solid in landmarks:
		var line=preload("res://scripts/wildlife/tether.gd").new()
		var obstacles=line.obstacles(sim,solid.position,solid.end,{"tie":"player","anchor":""})
		valid=valid and obstacles.has(solid)
	check("obstáculos do avião e das passagens",valid,str(landmarks.size()))
	var center:=Vector2(7890.24,19440)
	world._enter_map("overworld",center)
	await frames(12)
	var a=specimen("horse",center)
	player.global_position=center-Vector2(32,0)
	a.row.ko=15
	inv.add_item("rope",1)
	game.session.fault="commit"
	check("captura recusada sem custo",not sim.interact(a,"AMARRAR") and inv.get_count("rope")==1 and a.row.tie=="")
	game.session.fault=""
	if not check("captura paga",sim.interact(a,"AMARRAR") and inv.get_count("rope")==0):
		return
	a.row.ko=0
	check("folga inicial",a.leash.used<40)
	check("salva a guia",ws().commit_action("test_guiding"))
	var saved=ws().get_player_location()
	check("posição exata da mão no plano",Vector2(saved.x,saved.y)==player.position)
	for i in 100:
		await physics_frame
		a.walk(Vector2.RIGHT*180,1./60)
		_measure(a)
	check("satura no limite",a.leash.used>=127.99,str(a.leash.used))
	var end=a.position
	for i in 10:
		a.walk(Vector2.DOWN*60,1./60)
		_measure(a)
	check("movimento lateral",a.position.y>end.y+8,str(a.position))
	for i in 20:
		a.walk(Vector2.LEFT*90,1./60)
		_measure(a)
	check("pode se aproximar",a.leash.used<105)
	for i in 50:
		sim.guide(player,Vector2.LEFT*3)
		_measure(a)
	check("jogador também limitado",a.leash.used>=127.99 and sim.guide(player,a.position.direction_to(player.position)*5).length()<.01,str(a.leash.used))
	check("sem violação ou soltura",violations==0,str(violations))
	print("GUIA ",JSON.stringify({"max_px":max_rope,"error_px":maxf(max_rope-128,0),"violations":violations}))
	game.session.fault="commit"
	check("falha de soltura preserva guia",not sim.interact(a,"SOLTAR") and sim.lead==a.uid and inv.get_count("rope")==0)
	game.session.fault=""
	check("soltura intencional única",sim.interact(a,"SOLTAR") and not sim.interact(a,"SOLTAR") and inv.get_count("rope")==1)


func _pending_ropes() -> int:
	var n:=0
	for obj in inv.pending:
		if obj.id=="rope":
			n+=obj.count
	return n


func _refund() -> void:
	var tree=node_by_id("overworld:t_239_609")
	var horse=sim.live.demo1
	var sheep=sim.live.demo2
	var knot=sim.anchor(horse.row)
	inv.add_item("basic_axe",1)
	equip_tool("basic_axe")
	tree.take_hit(tree.hp-1,player.global_position)
	sim.check_anchors()
	check("tronco danificado ainda é âncora",tree.hp==1 and horse.row.tie=="tree" and sim.anchor(horse.row)==knot)
	game.session.fault="commit"
	await harvest_hit(tree)
	check("falha no corte restaura árvore e vínculo",tree.hp==1 and horse.row.tie=="tree" and inv.get_count("rope")==0)
	game.session.fault=""
	await harvest_hit(tree)
	check("derrubada e devolução na mesma geração",tree.is_exhausted() and horse.row.tie=="" and inv.get_count("rope")==1)
	sim.check_anchors()
	sim.check_anchors()
	check("repetição sem crédito extra",inv.get_count("rope")==1)
	# Agora o cavalo usa a corda recuperada na face interna de uma cerca comum.
	var common=world.building.pieces.bp_herd_3_4_0
	player.global_position=horse.position+Vector2(2,2)
	horse.row.ko=10
	check("mesmo cavalo",sim.interact(horse,"AMARRAR"))
	check("transferência para madeira",sim.interact(horse,"PRENDER AQUI",common) and horse.row.anchor==common.structure_id)
	check("não transfere duas vezes",not sim.interact(horse,"PRENDER AQUI",common) and inv.get_count("rope")==0)
	inv.add_item("wood",999999)
	game.session.fault="commit"
	check("falha mantém cerca e ovelha",not world.building.demolish(POST).ok and sheep.row.anchor==POST and ws().has_structure(POST))
	check("nenhuma recompensa fantasma",_pending_ropes()==0)
	game.session.fault=""
	check("demolição real",world.building.demolish(POST).ok)
	for i in 3:
		sim.check_anchors()
	check("uma corda pendente",sheep.row.tie=="" and inv.get_count("rope")==0 and _pending_ropes()==1)
	check("segundo vínculo independente",horse.row.tie=="fence" and horse.row.anchor==common.structure_id)


func _cache() -> void:
	var row=specimen("horse",player.position+Vector2(20,0)).row.duplicate(true)
	row.trust=3
	row.mounted=true
	var data={"x":row}
	ws().set_map_value("overworld","wildlife_v1",data)
	var saved=ws().master_bytes()
	check("montaria única aceita",not saved.is_empty())
	row.hp="inválido"
	check("dicionário de entrada isolado",Schema.parse(ws().master_bytes()).maps.overworld.wildlife_v1.x.hp is float)
	ws().wildlife_update("overworld","x",row)
	check("cache invalidado em mudança",ws().master_bytes().is_empty())
	row.hp=10
	ws().wildlife_update("overworld","x",row)
	check("corrigido",not ws().master_bytes().is_empty())
	ws().wildlife_update("overworld","y",row)
	check("unicidade também com cache quente",ws().master_bytes().is_empty())
	ws().wildlife_update("overworld","y",{})
	ws().wildlife_update("cave_large","y",row)
	check("sem controle simultâneo em caverna",ws().master_bytes().is_empty())
	ws().wildlife_update("cave_large","y",{})
	ws().wildlife_update("overworld","x",{})
	check("não revive registro removido",Schema.parse(ws().master_bytes()).maps.overworld.wildlife_v1.is_empty())


func _benches() -> void:
	var cell=world._world_to_cell(player.position)
	var benches=["workbench","construction_bench"]
	for x in range(-3,4):
		for y in range(-3,4):
			var pos=world._cell_to_feet(cell+Vector2i(x,y))
			if not benches.all(func(id): return world.check_placement(id,pos).ok):
				continue
			var horse=specimen("horse",pos)
			horse.row.trust=3
			horse.row.saddle=true
			sim.remember(horse)
			for state in ["presente","aguardando cena"]:
				var corner=Rect2(pos+Vector2.ONE*(horse.radius-1),Vector2(12,12))
				check("quina reservada "+state,sim.occupies(corner))
				for id in benches:
					var result=world.check_placement(id,pos)
					check(id+" recusa sobre cavalo "+state,not result.ok and result.reason=="Há uma criatura no local.",str(result))
				if state=="presente":
					sim.despawn(horse)
			sim.restore(horse.uid)
			var moved=sim.live[horse.uid]
			moved.position+=Vector2(56,0)
			_piece(1,0,2)
			check("nova peça confirmada",ws().commit_action("build"))
			var row=Schema.parse(ws().master_bytes()).maps.overworld.wildlife_v1[horse.uid]
			check("grava também a nova posição",Vector2(row.x,row.y)==moved.position)
			return
	check("clareira para bancadas",false)
