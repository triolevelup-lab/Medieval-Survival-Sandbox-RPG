extends "res://tests/wildlife_tests.gd"
## Mata o processo dentro do publicador real. Cada cenário inicia com uma geração íntegra.
func _run() -> void:
	await start_game()
	sim=world.wildlife
	inv=game.inventory
	await frames(20)
	sim.set_physics_process(false)
	var arg=fixture.split("-")
	var op=arg[0]
	var cut=arg[1]
	var done=cut=="committed"
	if phase=="verify":
		var row=sim.records.get("test_"+op,{})
		if not check("registro preservado",not row.is_empty()):
			await finish()
			return
		match op:
			"tie","untie":
				var attached=(op=="tie")==done
				check("corda e vínculo",row.tie==("player" if attached else "") and inv.get_count("rope")==int(not attached))
			"kill":
				check("vida e carne",(row.hp==0)==done and inv.get_count("meat_rabbit_field")==int(done))
				check("experiência só após confirmar",game.progression.xp==(Catalog.all().rabbit_field.xp if done else 0))
			"trust": check("confiança e vínculo",row.trust==int(done) and row.tie=="player")
			"gear": check("sela e inventário",row.saddle==done and inv.get_count("horse_saddle")==int(not done))
			"mount": check("controle e montaria",row.mounted==done and (sim.mount!="")==done)
			"move": check("uma posição",(row.x>row.ax+400)==done)
		await finish()
		return
	var pos=player.global_position
	if not check("cria",place("test_"+op,"rabbit_field" if op=="kill" else "horse",pos)):
		await finish()
		return
	var a=sim.live["test_"+op]
	player.global_position=a.position+Vector2(3,0)
	if op=="tie":
		inv.add_item("rope",1)
		a.row.ko=20
	if op in ["untie","trust"]:
		a.row.tie="player"
		sim.lead=a.uid
	if op in ["gear","mount"]:
		a.row.trust=3
	if op=="gear":
		inv.add_item("horse_saddle",1)
	if op=="move":
		a.row.ax=a.position.x
	sim.remember(a)
	world._save_player_location(true)
	check("geração anterior",ws().commit_action("fixture"))
	game.session.stop_at=cut
	match op:
		"tie": sim.interact(a,"AMARRAR")
		"untie": sim.interact(a,"SOLTAR")
		"kill": sim.damage(a,1000,player)
		"trust": sim.interact(a,"ACALMAR")
		"gear": sim.interact(a,"SELA")
		"mount": sim.interact(a,"MONTAR")
		"move":
			a.position.x+=512
			sim.snapshot()
			ws().save_now()
	check("deveria ter interrompido",false)
	await finish()
