extends "res://tests/wildlife_farm.gd"
## Capturas em uma partida sintética com os dois pontos fixos e o portão.
func _run() -> void:
	await start_game()
	sim=world.wildlife
	inv=game.inventory
	await frames(24)
	sim.set_physics_process(false)
	await _prepare()
	if failures:
		await finish()
		return
	var a=sim.live.demo1
	var wolf=sim.live.demo11
	var tree=node_by_id(a.row.anchor)
	# Deixar os avisos da injeção de falha terminarem sua exibição.
	await seconds(6)
	await shot("curral_fechado")
	player.position=tree.position+Vector2(-20,-24)
	a.walk(Vector2(100,18),.59)
	await seconds(.7)
	a.facing=Vector2.LEFT
	a.pose()
	a.leash.refresh(a)
	await shot("cavalo_arvore")
	player.position=a.position+Vector2(3,0)
	check("retirar do tronco",sim.interact(a,"DESAMARRAR"))
	a=sim.live.demo5
	player.position=a.position+Vector2(2,2)
	var post=world.building.pieces.bp_herd_7_4_0
	a.row.ko=10
	check("amarrar",sim.interact(a,"AMARRAR"))
	check("prender na cerca",sim.interact(a,"PRENDER AQUI",post))
	a.row.ko=0
	a.walk(Vector2(0,-105),.5)
	a.facing=Vector2.RIGHT
	a.pose()
	player.position=a.position+Vector2(61,-24)
	await seconds(.6)
	a.leash.refresh(a)
	await shot("cavalo_cerca")
	var gate=world.building.pieces[GATE]
	player.position=gate.position+Vector2(12,40)
	await seconds(.8)
	wolf.walk(Vector2.DOWN*380,.1)
	check("predador detido",not PEN.has_point(wolf.position))
	await shot("lobo_barrado")
	wolf.walk(Vector2.UP*100,.35)
	check("abre passagem livre",world.building.toggle_open(GATE).ok)
	await frames(16)
	await shot("curral_aberto")
	await _lone_tree()
	await finish()


func _lone_tree() -> void:
	world._enter_map("overworld",world._cell_to_feet(Vector2i(258,610)))
	await frames(14)
	var trunk=node_by_id("overworld:t_258_610")
	if not check("árvore isolada",trunk!=null):
		return
	var pos=trunk.position+Vector2(-43,-28)
	if not check("espaço ao lado do tronco",sim.viable(pos,16)):
		return
	var horse=specimen("horse",pos)
	player.position=trunk.position+Vector2(-21,-15)
	horse.row.ko=15
	inv.add_item("rope",1)
	check("cavalo da clareira",sim.interact(horse,"AMARRAR"))
	check("nó no tronco",sim.interact(horse,"PRENDER AQUI",trunk))
	horse.row.ko=0
	horse.walk(Vector2(-98,-48),.64)
	horse.facing=Vector2.RIGHT
	horse.pose()
	horse.leash.refresh(horse)
	player.position=trunk.position+Vector2(-39,-8)
	player.camera.reset_smoothing()
	await seconds(.6)
	await shot("cavalo_no_tronco")
