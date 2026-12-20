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
	var uid="ancestor" if op=="giant" else "test_"+op
	var post="bp_test_anchor_18"
	if phase=="verify":
		var row=sim.records.get(uid,{})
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
			"giant":
				check("único, vida e carne",(row.hp==0)==done and inv.get_count("meat_ancient_devourer")==2*int(done))
				check("350 XP ou zero",game.progression.level==(3 if done else 1) and game.progression.xp==(100 if done else 0))
				check("não recria o ancestral",not sim.create(uid,"ancient_devourer",player.position))
			"post":
				check("poste removido só após publicar",ws().has_structure(post)!=done)
				sim.check_anchors()
				sim.check_anchors()
				check("corda após conciliar duas vezes",sim.records[uid].tie==("" if done else "fence") and inv.get_count("rope")==int(done))
			"trust": check("confiança e vínculo",row.trust==int(done) and row.tie=="player")
			"gear": check("sela e inventário",row.saddle==done and inv.get_count("horse_saddle")==int(not done))
			"mount": check("controle e montaria",row.mounted==done and (sim.mount!="")==done)
			"move": check("uma posição",(row.x>row.ax+400)==done)
		await finish()
		return
	var pos=player.global_position
	var kind={"kill":"rabbit_field","giant":"ancient_devourer"}.get(op,"horse")
	if not check("cria",place(uid,kind,pos)):
		await finish()
		return
	var a=sim.live[uid]
	player.global_position=a.position+Vector2(3,0)
	if op=="post":
		var cell=Vector2i((pos/32).floor())
		var r=_house_records(cell,"anchor")[post]
		r.piece_id="wood_fence"
		var hits=game.building_pieces.get_piece(r.piece_id).construction_hits_required
		r.construction_hits_required=hits
		r.construction_progress=hits
		check("coloca âncora",ws().add_structure(post,r))
		world.building.restore_from_world_state()
		await frames(12)
		var loc=world.building.pieces[post].position
		a.row.merge({"anchor":post,"tie":"fence","ax":loc.x,"ay":loc.y},true)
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
		"post": world.building.demolish(post)
		"kill","giant": sim.damage(a,2000,player)
		"trust": sim.interact(a,"ACALMAR")
		"gear": sim.interact(a,"SELA")
		"mount": sim.interact(a,"MONTAR")
		"move":
			a.position.x+=512
			sim.snapshot()
			ws().save_now()
	check("deveria ter interrompido",false)
	await finish()
