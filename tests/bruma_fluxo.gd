extends SceneTree
const Store=preload("res://bruma/arquivo.gd")
const Book=preload("res://bruma/grimorio.gd")
var shell
var checks=0
var failures=0
var args=OS.get_cmdline_user_args()

func _initialize():
	if not "--test-saves" in args:quit(2);return
	root.size=Vector2i(1280,720)
	call_deferred("run")

func expect(ok,what):
	checks+=1
	if not ok:
		failures+=1
		print("FALHA ",what)

func go(x,y):
	await process_frame
	for down in [true,false]:
		var e=InputEventScreenTouch.new()
		e.position=Vector2(x,y)
		e.index=0
		e.pressed=down
		Input.parse_input_event(e)
		await process_frame
	await process_frame

func play():
	shell=load("res://bruma/inicio.tscn").instantiate()
	root.add_child(shell)
	await process_frame
	expect(shell.screen=="home" and not shell.game,"sem mundo no título")
	expect(not ResourceLoader.has_cached("res://bruma/terreno.gd"),"sem terreno carregado")

func run():
	await play()
	if "--again" in args:
		var m=Store.list_worlds().filter(func(v):return v.title=="Pomar")
		expect(m.size()==1,"ficha reaparece")
		shell.enter(m[0],false)
		var g=shell.game
		expect(g.state.code=="maçã" and g.state.realm==6,"reabertura em dimensão por código")
		expect(g.ground.cell(Vector2i(2,0))=="built","parede da dimensão")
		expect(g.state.path.size()==10,"talentos persistem")
		expect(g.state.gear.get(0)=="0","equipamento persistente")
		g.travel(0)
		expect(g.ground.cell(Vector2i(2,0))=="floor","sem parede cruzando mapas")
		expect(g.state.portal=="maçã","inscrição presente")
		expect(g.data.horses.size()==1,"cavalo salvo")
		expect(g.state.maps.has("-1@"),"caverna persistente")
		finish()
		return
	await go(1055,600)
	expect(shell.screen=="edit","toque no personagem")
	if shell.screen!="edit":shell.editor()
	await go(620,156)
	expect(shell.cursor==2,"aba roupas")
	await go(710,226)
	expect(shell.edited.top==1,"variação de camisa")
	await go(431,627)
	expect(Store.read("heroi").get("top")==1,"gravar aparência")
	await go(260,390)
	expect(shell.screen=="worlds","botão jogar")
	await go(339,637)
	expect(shell.screen=="new","botão criar")
	await go(577,368)
	expect(shell.mode,"sandbox")
	await go(634,474)
	expect(shell.size_idx==3,"mundo imenso")
	shell.world_title="Pomar"
	shell.word="maré"
	await go(386,639)
	expect(shell.screen=="game","botão entrar")
	if not shell.game:finish();return
	var g=shell.game
	expect(g.meta.free and g.meta.side==2048,"modo e dimensão vieram da interface")
	expect(g.ground._blocks.size()<=25,"janela de renderização")
	var first=g.ground.cell(Vector2i(-12,81))
	expect(g.things.values().any(func(a):return a.get("kind")=="plane"),"avião no início")
	expect(g.landmarks.values().has("merchant") and g.landmarks.values().has("chest"),"vila e ruína")
	var counter={}
	for i in Book.COUNT:
		var key=str(i)
		counter[Book.title(key)]=true
		if Book.recipe(key).is_empty() or Book.props(key).max()<=0:expect(false,"sem efeito")
	expect(counter.size()==2304,"nomes de relíquias")
	g.hud.make("0")
	g.hud.wear("0")
	expect(g.stats[0]>0,"bônus aplicado")
	for i in 10:
		g.hud.learn((i+1)%4)
		expect(g.state.path.size()==i+1,"talento "+str(i))
	g.hud.close()
	var horse=-1
	for uid in g.creatures:
		if g.creatures[uid].kind==0:
			horse=uid
			break
	if horse!=-1:
		g.creatures[horse].position=g.START+Vector2(65,0)
		g.saddle_action()
		expect(g.mount==horse and g.heroes[1].seated,"sela")
		g.save()
		expect(Store.open(g.meta).maps["0@"].saddle==horse,"montaria persistente")
		g.saddle_action()
		expect(g.mount==-1 and not g.heroes[1].seated,"desmontar")
	else:expect(false,"cavalo de referência para a semente")
	g.heroes[1].position=g.START+Vector2(19,16)
	g.perform("dig",Vector2i(2,2),1)
	expect(g.protected.has(Vector2i(2,2)) and g.state.realm==0 and g.data.tunnels.is_empty(),"avião original impede escavar sob a fuselagem")
	g.next_action.clear()
	g.perform("dig",Vector2i(1,2),1)
	expect(g.state.realm==-1,"túnel em piso livre")
	var veins={}
	var sample
	for x in range(-90,90):
		for y in range(-90,90):
			var p=Vector2i(x,y)
			var c=g.ground.cell(p)
			if c.begins_with("ore:"):
				veins[c]=true
				if not sample and not g.blocked(p+Vector2i.RIGHT):sample=p
	expect(veins.size()==12,"veios subterrâneos")
	if sample:
		g.heroes[1].position=g.center(sample+Vector2i.RIGHT)
		var item=g.ground.cell(sample).substr(4)
		g.next_action.clear()
		g.perform("dig",sample,1)
		expect(g.ground.cell(sample)=="floor" and g.state.bag.get(item,0)>0,"minerar parede")
	g.travel(0)
	expect(g.ground.cell(Vector2i(-12,81))==first,"regeneração de superfície")
	var bios={}
	for x in range(-110,110,3):
		for y in range(-110,110,3):
			var p=Vector2i(x,y)
			bios[g.ground.biome(p)]=true
			if g.ground.cell(p).begins_with("ore:"):expect(false,"minério avulso")
	expect(bios.size()==8,"biomas")
	for r in range(1,6):
		g.travel(r)
		await process_frame
		expect(g.state.realm==r and g.ground.realm==r,"reino "+str(r))
		g.travel(0)
	g.hud.open_code("maçã")
	var key=g.world_key
	g.next_action.clear()
	g.perform("build",Vector2i(2,0),1)
	expect(g.ground.cell(Vector2i(2,0))=="built","construir")
	expect(g.slide(g.START,Vector2(240,0)).x<96,"colisão contínua")
	g.travel(0)
	g.hud.open_code("lima")
	expect(g.world_key!=key and g.ground.cell(Vector2i(2,0))=="floor","outra palavra")
	g.travel(0)
	g.hud.open_code("maçã")
	expect(g.world_key==key and g.ground.cell(Vector2i(2,0))=="built","palavra repetida")
	expect(g.save(),"salvar")
	var old=g.meta
	shell.exit_world()
	await process_frame
	expect(shell.screen=="worlds" and shell.game==null,"voltar à seleção")
	for i in 4:
		var m=Store.create("Outra","maré",i,false)
		expect(not m.free and m.id!=old.id and m.side==Store.SIDES[i],"novo slot isolado")
		var st=Store.open(m)
		expect(st.pos==Vector2(24,24) and st.maps.is_empty(),"sem mapa pré-criado")
		if i==0:
			st.coins=7
			Store.save(m,st)
			st.coins=21
			Store.save(m,st)
			var f=FileAccess.open(Store.root()+m.id+".world",FileAccess.WRITE)
			f.store_string("corte simulado")
			f.close()
			expect(Store.open(m).coins==7,"recuperação pela última cópia válida")
			shell.enter(m,false)
			var game=shell.game
			game.hud.make("143")
			expect(not game.state.bag.has("143"),"sem relíquia grátis na sobrevivência")
			game.state.bag.fibra=12
			game.hud.make("corda")
			expect(game.state.bag.fibra==9 and game.state.bag.corda==1,"consumo exato")
			game.hud.learn(1)
			game.hud.learn(2)
			expect(game.state.path==[1],"XP limita avanço")
			game.earn(25)
			game.hud.learn(2)
			expect(game.state.path==[1,2],"magia ao subir de nível")
			shell.exit_world()
	finish()

func finish():
	print("FLUXO ",checks," provas, ",failures," falhas")
	quit(1 if failures else 0)
