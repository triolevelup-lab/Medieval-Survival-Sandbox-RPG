extends "res://tests/wildlife_farm.gd"
## --phase=session --fixture=10 sem --fixed-fps. Um minuto por trecho do percurso.
## O teste gera seu curral em uma raiz exclusiva e usa o controlador de verdade.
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
	elapsed=Time.get_ticks_msec()
	_stats(0)
	var a=sim.live.demo5
	player.position=a.position+Vector2(0,-8)
	check("monta sem sela",sim.interact(a,"MONTAR"))
	var start=sim.clock
	sim.set_physics_process(true)
	var trips=0
	var minutes=maxi(int(fixture),1)
	for minute in minutes:
		var move=Time.get_ticks_msec()
		for i in 4:
			player.set_touch_vector(Vector2.RIGHT.rotated(PI*i*.5))
			await seconds(.37)
		player.set_touch_vector(Vector2.ZERO)
		await seconds(.35)
		if sim.mount!="":
			check("galope contido",PEN.has_point(player.position))
			check("desce",sim.interact(sim.live[sim.mount],"DESMONTAR"))
		if minute==0:
			sim.plant_at("grass_session",player.position,2)
			check("coleta",sim.collect("grass_session"))
			var rabbit=specimen("rabbit_field",player.position+Vector2(8,0))
			sim.damage(rabbit,1000,player)
			check("caça",rabbit.is_dead and inv.get_count("meat_rabbit_field")==1)
		if minute%3==1:
			var cave=["cave_small","cave_medium","cave_large"][trips%3]
			await go_to(marker_pos("overworld",cave+"_entrance")+Vector2(0,30))
			check("entra "+cave,await travel(cave+"_entrance",cave))
			await seconds(2)
			print("CAVE ",cave," ",OS.get_static_memory_usage()/1e6)
			check("retorna "+cave,await travel("exit","overworld"))
			trips+=1
			await go_to(PEN.get_center())
			await frames(35)
		while Time.get_ticks_msec()-move<60000:
			await seconds(.5)
		sim.snapshot()
		check("grava "+str(minute),ws().commit_action("session"))
		if not check("animal e guia presentes",sim.live.has("demo1") and sim.live.has("demo2")):
			break
		_stats((minute+1)*3600)
	print("SESSION ",Time.get_ticks_msec()-elapsed," ms, jogo ",sim.clock-start," s, viagens ",trips*2)
	_inspect()
	await finish()
