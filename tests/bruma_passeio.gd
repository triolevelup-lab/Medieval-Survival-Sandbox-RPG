extends SceneTree
## Captação de jogo em diretório novo. Entre as cenas posicionamos o ator
## perto dos destroços, da montaria e da soleira, sem editar o terreno.
var out := OS.get_environment("VESPERA_MOVIE")
var number := 0

func _initialize():
	if out.is_empty() or not "--test-saves" in OS.get_cmdline_user_args() or DirAccess.dir_exists_absolute(out):
		quit(2)
		return
	if DirAccess.make_dir_recursive_absolute(out) != OK:
		quit(2)
		return
	call_deferred("run")

func record(frames: int):
	for i in frames:
		await RenderingServer.frame_post_draw
		var file := out.path_join("%04d.png" % number)
		if root.get_texture().get_image().save_png(file)!=OK:
			quit(3)
			return
		number+=1

func run():
	var app=load("res://bruma/inicio.tscn").instantiate()
	root.add_child(app)
	for i in 4:await process_frame
	await record(64)
	app.new_world()
	app.world_title="Casa do lago"
	app.word="maré"
	app.mode=true
	app.create_now()
	var game=app.game
	game.hud.hud_note.visible=false
	var hero=game.heroes[1]
	await record(18)
	game.hud.stick=Vector2.DOWN
	await record(38)
	game.hud.stick=Vector2.RIGHT
	await record(24)
	game.hud.stick=Vector2.ZERO
	await record(12)
	var horse=-1
	for id in game.creatures:
		if game.creatures[id].kind==0:
			horse=id
			break
	if horse>=0:
		hero.position=game.center(Vector2i.ZERO)
		game.creatures[horse].position=hero.position+Vector2(60,0)
		game.saddle_action()
		game.hud.hud_note.visible=false
		game.hud.stick=Vector2.DOWN
		await record(26)
		game.hud.stick=Vector2.RIGHT
		await record(22)
		game.hud.stick=Vector2.ZERO
		await record(10)
		if game.mount!=-1:game.saddle_action()
	hero.position=game.center(game.shaft+Vector2i(0,2))
	game.hud.hud_note.visible=false
	game.hud.update_labels()
	await record(33)
	game.request("use")
	await record(27)
	game.hud.stick=Vector2.RIGHT
	await record(24)
	print("PASSEIO ",number," quadros, subsolo = ",game.state.realm)
	quit(0 if game.state.realm==-1 else 1)
