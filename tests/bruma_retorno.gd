extends SceneTree
## Percorre a tela inicial em 1280 × 720 pelo mesmo fluxo de toque dos botões.
var checks := 0
var failures := 0

func _initialize():
	if not "--test-saves" in OS.get_cmdline_user_args() or not "--menu" in OS.get_cmdline_user_args():
		quit(2)
		return
	call_deferred("run")

func check(ok, label):
	checks+=1
	if not ok:
		failures+=1
		print("FALHA ",label)

func touch(x,y):
	for d in [true,false]:
		var e=InputEventScreenTouch.new()
		e.pressed=d
		e.index=0
		e.position=Vector2(x,y)
		Input.parse_input_event(e)
		await process_frame
	await process_frame

func capture(file):
	var out=OS.get_environment("VESPERA_OUT")
	if not out.is_empty():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join(file+".png"))

func run():
	change_scene_to_file("res://bruma/inicio.tscn")
	for i in 4:await process_frame
	var c=current_scene
	var global=root.get_node("Game")
	check(global.config==null and global.session==null, "catálogos e save clássico adiados")
	check(not ResourceLoader.has_cached("res://data/world/world_config.tres"),"sem carregar mapas")
	check(c.actor.original.visible,"protagonista padrão")
	var demo=c.actor.original
	for i in 4:
		var angle=i*PI*.5
		var suffix="_"+["down","right","up","left"][i]
		for pose in ["idle","walk","run","swim_wade","swim","swim_idle"]:
			var speed={"idle":0,"walk":200,"run":300,"swim_wade":80,"swim":80,"swim_idle":0}[pose]
			demo.update_pose(.1 if pose=="swim_wade" else .5,angle,speed,pose.begins_with("swim"),false)
			check(demo.animation==pose+suffix,pose+suffix)
		demo.update_pose(.5,angle,0,false,false)
		for pose in ["attack","build","harvest_pickaxe","harvest_axe"]:
			demo.swing(pose,angle)
			check(demo.animation==pose+suffix,pose+suffix)
	demo.update_pose(.5,0,0,false,false)
	await capture("titulo")
	await touch(1026,400)
	check(c.screen=="edit" and c.cursor==-1,"toque no personagem original")
	await touch(635,161)
	check(c.cursor==2 and not c.actor.original.visible,"roupas alternativas")
	await touch(159,160)
	check(c.cursor==-1 and c.actor.original.visible,"restauração explícita")
	await touch(390,632)
	check(c.screen=="home" and c.look.classic==1,"salvar modelo original")
	c.new_world()
	c.word="maré"
	c.world_title="Casa do lago"
	c.create_now()
	var g=c.game
	for i in 4:await process_frame
	g.hud.hud_note.visible=false
	await capture("acidente")
	var actor=g.heroes[1]
	check(actor.original.sprite_frames==load("res://assets/characters/player01/player01_base_frames.tres"),"mesmos quadros em jogo")
	check(actor.original.animation=="idle_down","espera")
	check(g.things[g.CRASH].get_child_count()+g.group.get_node("Asas").get_child_count()==68,"68 peças originais")
	check(g.space(g.here()),"chegada desimpedida")
	g.hud.stick=Vector2.DOWN
	for i in 8:await physics_frame
	check(actor.original.animation=="walk_down","caminhada")
	await touch(145,673)
	g.hud.stick=Vector2.DOWN
	for i in 8:await physics_frame
	check(actor.original.animation=="run_down","corrida")
	g.hud.stick=Vector2.ZERO
	await touch(1220,124)
	check(g.hud.menu=="bag","bolsa por toque")
	g.hud.close()
	var site=g.shaft
	check(site.y>10 and g.blocked(site),"gruta fora da clareira")
	check(g.space(g.center(site+Vector2i.DOWN)),"soleira livre")
	actor.position=g.center(site+Vector2i(0,2))
	for i in 11:await physics_frame
	g.hud.hud_note.visible=false
	check(g.hud.use_button.text=="Descer","ação da entrada")
	await capture("entrada")
	await touch(825,655)
	check(g.state.realm==-1,"toque em Descer")
	for i in 18:await physics_frame
	await touch(822,654)
	check(g.state.realm==0 and g.shaft==site,"retorno ao mesmo local")
	check(g.save(),"gravação isolada")
	c.exit_world()
	c.home()
	await process_frame
	check(global.session==null,"partida original continua intocada")
	await touch(288,655)
	check(c.screen=="classic","opção do mundo original")
	await touch(393,600)
	for i in 12:await process_frame
	check(current_scene and current_scene.name=="Main","cena completa da 0.11.0")
	check(global.session!=null and global.session.blocked=="","sessão clássica")
	check(root.content_scale_size==Vector2i(640,360) and Input.is_emulating_touch_from_mouse() and not Input.is_emulating_mouse_from_touch(),"controles clássicos")
	if current_scene and current_scene.name=="Main":
		check(current_scene.get_node("World").get_landmark_parts().size()==68,"avião clássico")
		await capture("classico")
	print("RETORNO ",checks," provas, ",failures," falhas")
	quit(failures)
