extends SceneTree
## Sobrevivência, entrada por toque e reabertura em outro processo.
const Store=preload("res://bruma/arquivo.gd")
const Mat=preload("res://bruma/materiais.gd")
const Book=preload("res://bruma/grimorio.gd")
const Arc=preload("res://bruma/arcanos.gd")
var out=OS.get_environment("VESPERA_OUT")
var checks:=0
var failures:=0
var args=OS.get_cmdline_user_args()
var shell
var g
var sword:=Book.design(0,"rubi",2,"cerejeira")
var shield:=Book.design(6,"diamante",1,"nogueira")
const ORIGIN:=Vector2i(-61,37)

func _initialize():
	if "--test-saves" not in args or "--menu" not in args:
		quit(2)
		return
	call_deferred("run")

func verify(ok,caption):
	checks+=1
	if not ok:
		failures+=1
		print("FALHA ",caption)

func fire(x,y,pressed):
	var e=InputEventScreenTouch.new()
	e.pressed=pressed
	e.index=0
	e.position=Vector2(x,y)
	Input.parse_input_event(e)
	for i in 2:await process_frame

func tap(x,y):
	await fire(x,y,true)
	await fire(x,y,false)

func photo(file):
	if not out.is_empty():
		await RenderingServer.frame_post_draw
		verify(root.get_texture().get_image().save_png(out.path_join(file+".png"))==OK,file)

func finish():
	print("MATERIAIS ",checks," provas, ",failures," falhas")
	quit(failures)

func issue(action,t,piece="built"):
	g.next_action.clear()
	g.perform(action,t,1,piece)

func run():
	shell=load("res://bruma/inicio.tscn").instantiate()
	root.add_child(shell)
	await process_frame
	if "--again" in args:
		var rows=Store.list_worlds().filter(func(v):return v.title=="Bosque das runas")
		verify(rows.size()==1,"ficha única")
		if rows.size()!=1:finish();return
		shell.enter(rows[0],false)
		g=shell.game
		verify(g.state.gear[0]==sword and g.state.gear[1]==shield,"equipados após reabrir")
		verify(g.state.bag[sword]==1 and g.state.bag[shield]==1,"inventário ao reabrir")
		verify(g.heroes[1]._weapon==sword and g.heroes[1]._shield.item==shield,"aparência após reabrir")
		verify(g.ground.cell(ORIGIN+Vector2i.RIGHT)=="built:cerejeira","parede ao reabrir")
		verify(g.ground.cell(ORIGIN+Vector2i.DOWN)=="piso:marmore","piso original")
		verify(g.ground.cell(ORIGIN+Vector2i.LEFT)=="cerca:cedro","cerca original")
		verify(Arc.has_node(g.state,0,1) and g.state.spell==0,"magia persistente")
		verify(Arc.points(g.state)==Book.level(g.state.xp)*2-2,"pontos persistentes")
		verify(g.ground.cell(ORIGIN+Vector2i(0,-2))=="floor","destruição persistente")
		finish()
		return
	shell.new_world()
	shell.world_title="Bosque das runas"
	shell.word="maré"
	shell.mode=false
	shell.create_now()
	g=shell.game
	var a=g.heroes[1]
	var hud=g.hud
	var s=g.state
	g.spawn_cool=INF
	for uid in g.creatures:
		g.creatures[uid].position=g.center(Vector2i(-30,6))
	var types={}
	# Recursos gerados pelo jogo. Procurar uma face acessível e usar a ação real.
	for y in range(-96,97):
		for x in range(-96,97):
			var t=Vector2i(x,y)
			var c=g.ground.cell(t)
			if c not in ["tree","rock"]:continue
			var key=Mat.source(c,g.ground.biome(t),g.ground.grain(t))
			if key in types or g.blocked(t+Vector2i.DOWN) or t in g.protected or t in g.things:continue
			types[key]=t
			a.position=g.center(t+Vector2i.DOWN)
			g.mouse_time=g.elapsed+2
			var before=s.bag.get(key,0)
			issue("use",t)
			verify(g.ground.cell(t)=="floor" and s.bag.get(key,0)>before,"recolhe "+key)
			var qty=s.bag.get(key)
			issue("use",t)
			verify(s.bag.get(key)==qty,"bloqueia coleta repetida de "+key)
	verify(types.size()==16,"8 madeiras, 6 rochas, fibra e cristal")
	# Sob os destroços uma rocha de teste deve permanecer protegida, mesmo com magia.
	var wreck=Vector2i(6,0)
	g.set_cell(wreck,"rock")
	verify(wreck in g.protected and g.harvest(wreck).is_empty(),"proteção dos destroços")
	var sites=[]
	verify(g.Cast.gather(g,g.center(Vector2i(6,2)),wreck,0,1.,sites).is_empty() and g.ground.cell(wreck)=="rock","proteção da fuselagem na magia")
	for y in range(-6,3):
		for x in range(-2,3):
			var point=ORIGIN+Vector2i(x,y)
			verify(not point in g.protected and not point in g.things,"campo de teste disponível "+str(point))
			g.set_cell(point,"floor")
	a.position=g.center(ORIGIN)
	g.center_camera()
	await process_frame
	var before_xp=s.xp
	for key in [sword,shield]:
		var cost=Book.recipe(key)
		var stock=s.bag.duplicate()
		hud.make(key)
		verify(s.bag==stock,"sem fabricação grátis")
		for k in cost:Book.add(s,k,cost[k])
		if key==sword:
			hud.bench.mineral=7
			hud.bench.timber=6
			hud.bench.rune=2
			await tap(1125,124)
			verify(hud.menu=="craft" and hud.bench.product()==sword,"toque em Criar")
			await photo("oficina")
		else:
			hud.bench.form=6
			hud.bench.mineral=6
			hud.bench.timber=3
			hud.bench.rune=1
			hud.craft()
		await tap(814,590)
		for k in cost:verify(s.bag[k]==stock.get(k,0),"consumo "+k)
		verify(s.bag.get(key,0)==1 and key in s.gear.values(),"fabricou e equipou "+key)
		hud.close()
	verify(s.xp==before_xp,"não ganhou XP de coleta na fabricação")
	await tap(1218,121)
	await photo("bolsa")
	var unchanged=s.duplicate(true)
	await tap(741,201)
	verify(hud.menu=="compare","ver peça equipada pelo ícone")
	await tap(1015,86)
	verify(hud.menu=="bag","volta à bolsa")
	hud.bench.form=4
	hud.bench.mineral=4
	hud.bench.rune=1
	hud.craft()
	await tap(491,590)
	verify(hud.menu=="compare","comparar receita sem fabricar")
	await photo("comparar")
	await tap(1015,86)
	verify(hud.menu=="craft" and hud.bench.form==4 and hud.bench.mineral==4,"receita preservada")
	verify(s==unchanged,"ver os bônus não equipa, não consome e não altera a vida")
	hud.close()
	await tap(1045,505)
	verify(hud.menu=="build","abre Construir pelo martelo")
	await tap(184+62,42+183+62*2+23)
	verify(hud.bench.material_id=="cerejeira","seleção por toque")
	await photo("construir")
	await tap(957,572)
	var right=ORIGIN+Vector2i.RIGHT
	var stock=s.bag.cerejeira
	g.next_action.clear()
	await tap(688,382)
	verify(g.ground.cell(right)=="built:cerejeira" and s.bag.cerejeira==stock-1,"montagem por toque")
	issue("build",right,"built:cerejeira")
	verify(s.bag.cerejeira==stock-1,"sem gasto duplo")
	issue("remove",right)
	issue("remove",right)
	verify(s.bag.cerejeira==stock,"reembolso uma vez")
	issue("build",right,"built:cerejeira")
	issue("build",ORIGIN+Vector2i.DOWN,"piso:marmore")
	issue("build",ORIGIN+Vector2i.LEFT,"cerca:cedro")
	verify(g.blocked(right) and g.blocked(ORIGIN+Vector2i.LEFT) and not g.blocked(ORIGIN+Vector2i.DOWN),"colisões")
	hud.cancel_tools()
	for i in 25:await physics_frame
	a.angle=0.
	hud.hud_note.visible=false
	await fire(992,386,true)
	for i in 10:await physics_frame
	verify(g.guards.get(1,false) and g.hit_damage(1,a.position+Vector2.DOWN*20)==0,"bloqueio frontal")
	verify(g.hit_damage(1,a.position+Vector2.UP*20)>0,"costas expostas")
	await photo("defesa")
	await fire(992,386,false)
	verify(g.hit_damage(1,a.position+Vector2.DOWN*20)>0,"defesa solta")
	await tap(1101,50)
	await tap(628,85)
	verify(hud.menu=="spells","abre atlas")
	await photo("atlas")
	await tap(294,224)
	verify(hud.arts._spell==0,"escola do atlas")
	hud.skills()
	await process_frame
	await tap(820,85)
	verify(hud.menu=="spells","Talentos e Magias")
	var balance=Arc.points(s)
	await tap(944,474)
	await tap(590,360)
	await tap(944,474)
	verify(Arc.has_node(s,0,1) and s.get("spell")==0 and Arc.points(s)==balance-2,"compra de magia e nó por toque")
	await photo("talentos")
	hud.close()
	for j in range(2,5):g.set_cell(ORIGIN+Vector2i(0,-j),"rock")
	g.set_cell(ORIGIN+Vector2i(0,-5),"built:granito")
	g.set_cell(ORIGIN+Vector2i(0,-6),"tree")
	g.next_action.clear()
	await tap(1184,430)
	verify(hud.aiming,"mira no HUD")
	await tap(640,287)
	verify(g.ground.cell(ORIGIN+Vector2i(0,-2))=="floor" and g.mana<100,"atinge rocha")
	verify(g.ground.cell(ORIGIN+Vector2i(0,-5))=="built:granito" and g.ground.cell(ORIGIN+Vector2i(0,-6))=="tree","barreira e árvore atrás")
	for i in 13:await physics_frame
	await photo("ruptura")
	g.travel(-1,"",ORIGIN+Vector2i.DOWN*2)
	g.travel(0)
	verify(g.ground.cell(right)=="built:cerejeira" and g.blocked(right),"parede após viagem")
	verify(g.save(),"salva")
	finish()
