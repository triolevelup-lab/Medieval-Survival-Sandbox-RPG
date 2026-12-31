extends SceneTree
## Encenação com recursos e matérias-primas de teste. A coleta, os golpes,
## os menus, o lançamento e a construção usam a própria jornada.
var out := OS.get_environment("VESPERA_MOVIE")
var frame := 0
var g
const Book=preload("res://bruma/grimorio.gd")
const Arc=preload("res://bruma/arcanos.gd")

func _initialize():
	var args=OS.get_cmdline_user_args()
	if "--menu" not in args or "--test-saves" not in args or out=="" or DirAccess.dir_exists_absolute(out):
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(out)
	call_deferred("run")

func record(n:int):
	for i in n:
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(out.path_join("%04d.png"%frame))!=OK:quit(3);return
		frame+=1

func tap(v):
	for press in [true,false]:
		var e=InputEventScreenTouch.new()
		e.position=v
		e.index=0
		e.pressed=press
		Input.parse_input_event(e)
		await record(2)

func run():
	var app=load("res://bruma/inicio.tscn").instantiate()
	root.add_child(app)
	app.new_world()
	app.word="maré"
	app.world_title="Oficina das cerejeiras"
	app.mode=false
	app.create_now()
	g=app.game
	var hero=g.heroes[1]
	var hud=g.hud
	g.spawn_cool=INF
	for uid in g.creatures:
		g.creatures[uid].queue_free()
	g.creatures.clear()
	var site=Vector2i.ZERO
	for x in range(-98,98):
		for y in range(21,108):
			var point=Vector2i(x,y)
			if g.ground.biome(point)==4 and g.ground.cell(point)=="tree" and g.ground.biome(point+Vector2i.LEFT*6)==4 and g.ground.biome(point+Vector2i.UP)==4:
				site=point
				break
		if site!=Vector2i.ZERO:break
	if site==Vector2i.ZERO:quit(4);return
	for x in range(-8,5):
		for y in range(-4,4):
			if x==0 and y==0:continue
			var t=site+Vector2i(x,y)
			if y==-4 and x%2==0:g.set_cell(t,"tree")
			elif y==3 and x%3==0:g.set_cell(t,"flower")
			else:g.set_cell(t,"floor")
	g.set_cell(site+Vector2i.UP,"tree")
	hero.position=g.center(site+Vector2i.LEFT*5)
	g.center_camera()
	hud.hud_note.visible=false
	await record(16)
	await tap(g.center(site)+g.zone.position)
	await record(49)
	await tap(g.center(site+Vector2i.UP)+g.zone.position)
	await record(22)
	if g.state.bag.get("cerejeira",0)<6:
		print("FALHA coleta por toque ",g.state.bag)
		quit(5)
		return
	for key in ["rubi","diamante","ambar","vidro"]:Book.add(g.state,key,4)
	hud.bench.timber=6
	hud.bench.mineral=7
	hud.bench.rune=2
	hud.craft()
	await record(43)
	await tap(Vector2(805,593))
	await record(16)
	hud.bench.form=6
	hud.bench.mineral=6
	hud.bench.rune=1
	hud.craft()
	await record(37)
	await tap(Vector2(805,593))
	await record(12)
	hud.bench.form=4
	hud.bench.mineral=4
	hud.bench.timber=3
	hud.craft()
	await record(13)
	await tap(Vector2(491,590))
	if hud.menu!="compare":quit(8);return
	await record(65)
	await tap(Vector2(1015,86))
	await record(10)
	hud.close()
	hud.hud_note.visible=false
	hud.stick=Vector2.DOWN
	await record(8)
	hud.stick=Vector2.ZERO
	await record(14)
	g.guard(true)
	await record(23)
	g.guard(false)
	await record(12)
	hud.bench.material_id="cerejeira"
	hud.bench.construction(hud)
	await record(34)
	await tap(Vector2(951,562))
	var wall=g.tile(g.here())+Vector2i(2,0)
	await tap(g.center(wall)+g.zone.position)
	await record(23)
	if g.ground.cell(wall)!="built:cerejeira":
		print("FALHA construir ",g.ground.cell(wall),g.state.bag)
		quit(6)
		return
	hud.cancel_tools()
	hud.arts.overview(hud)
	await record(42)
	await tap(Vector2(294,224))
	await record(26)
	await tap(Vector2(944,474))
	await record(21)
	await tap(Vector2(590,360))
	await record(17)
	await tap(Vector2(944,474))
	await record(31)
	if not Arc.has_node(g.state,0,1) or Arc.points(g.state)!=0:quit(9);return
	hud.close()
	var rock=g.tile(g.here())+Vector2i(-2,0)
	for j in 4:g.set_cell(rock+Vector2i.LEFT*j,"rock")
	await record(14)
	await tap(Vector2(1185,433))
	await record(9)
	await tap(g.center(rock)+g.zone.position)
	await record(33)
	print("FILME ",frame," quadros. ",g.state.gear," ",g.ground.cell(rock))
	quit(0 if g.ground.cell(rock)=="floor" and g.state.gear.size()==2 else 7)
