extends SceneTree
## Executar com dois processos e raízes XDG separadas. O primeiro usa --host.
## O ensaio usa a interface da jornada para os comandos legítimos. Os dois
## comandos deliberadamente inválidos precisam atravessar o mesmo canal.
const Book = preload("res://bruma/grimorio.gd")
const Arc = preload("res://bruma/arcanos.gd")
const Mat = preload("res://bruma/materiais.gd")
const Burst = preload("res://bruma/efeito_arcano.gd")
const Store = preload("res://bruma/arquivo.gd")
const TILE := Vector2i(2,0)
const WALL := "built:cerejeira"
const SPELL := 23
var sword := Book.design(0,"ouro",0,"pinho")
var shield := Book.design(6,"rubi",0,"lunar")
var host := false
var checks := 0
var failures := 0
var shell
var game

func _initialize():
	var args := OS.get_cmdline_user_args()
	if not "--test-saves" in args or not "--menu" in args:
		quit(2)
		return
	host = "--host" in args
	call_deferred("run")

func check(ok, what: String):
	checks += 1
	if not ok:
		failures += 1
		print("FALHA ", what)

func until(ready: Callable, what: String) -> bool:
	var end := Time.get_ticks_msec()+8000
	while Time.get_ticks_msec()<end:
		await process_frame
		if ready.call():
			check(true,what)
			return true
	check(false,what)
	return false

func run():
	shell=load("res://bruma/inicio.tscn").instantiate()
	root.add_child(shell)
	if host:
		shell.new_world()
		shell.world_title="Teste de acabamentos"
		shell.word="Rua da Figueira"
		shell.mode=false
		shell.online=true
		shell.create_now()
		print("HOST_START")
	else:
		shell.network()
		shell.connect_to("127.0.0.1")
	if await until(func():return shell.game and shell.game.heroes.size()==2,"entrada da equipe"):
		game=shell.game
		if host:await serve()
		else:await visit()
	print("LAN_MATERIAIS ", "host" if host else "cliente", " ",checks," provas, ",failures," falhas")
	quit(failures)

func serve():
	var guest=game.net.known.keys()[0]
	var bag=game.state.bag
	# Sobrevivência. Disponibilizar apenas o necessário para duas receitas
	# e uma parede, além da provisão inicial.
	for gear in [sword,shield]:
		var cost=Book.recipe(gear)
		for k in cost:Book.add(game.state,k,cost[k])
		game.hud.make(gear)
		game.hud.close()
	Book.add(game.state,"cerejeira")
	game.earn(88)
	check(Arc.learn(game.state,SPELL,0,false),"compra da magia compartilhada")
	game.changed()
	check(game.state.gear.get(0)==sword and game.state.gear.get(1)==shield,"anfitrião equipou os itens")
	if not await until(func():return game.ground.cell(TILE)==WALL,"parede do convidado"):return
	check(bag.cerejeira==0 and bag.madeira==6,"um tronco da cor certa")
	check(game.blocked(TILE),"colisão no anfitrião")
	if not await until(func():return game.guards.get(guest,false),"defesa do convidado"):return
	check(game.heroes[guest]._shield.guarding,"escudo erguido na outra tela")
	game.guard(true)
	if not await until(func():return not game.guards.get(guest,false),"convidado baixou a guarda"):return
	game.guard(false)
	if not await until(func():return game.ward_until>game.elapsed,"magia decidida no anfitrião"):return
	await create_timer(.45).timeout
	game.travel(6,"lavanda")
	check(game.ground.cell(TILE)=="floor","camada distinta")
	await create_timer(.75).timeout
	game.travel(0)
	check(game.ground.cell(TILE)==WALL,"parede após viagem")
	if not await until(func():return game.ground.cell(TILE)=="floor","desmontagem remota"):return
	check(bag.cerejeira==1 and bag.madeira==6,"uma única devolução")
	if not await until(func():return game.heroes.size()==1,"desconexão"):return
	check(not game.guards.has(guest),"sem guarda antiga")
	check(game.save(),"gravação")
	var s=Store.open(game.meta)
	check(s.bag.cerejeira==1 and s.gear.get(0)==sword and s.spell==SPELL,"confirmação do estado")

func visit():
	if not await until(func():return game.state.spell==SPELL and game.state.gear.get(1)==shield,"equipamento sincronizado"):return
	for hero in game.heroes.values():
		check(hero._weapon==sword and hero._shield.item==shield,"equipamento em cada corpo")
		check(hero._shield._metal==Mat.color("rubi") and hero._shield._wood==Mat.color("lunar"),"cores do escudo")
		check(hero.original._weapon._metal==Mat.color("ouro") and hero.original._weapon._timber==Mat.color("pinho"),"cores da lâmina e cabo")
	game.net.send_packet(1,["act","magic",TILE,"",game.map_key,0])
	await create_timer(.3).timeout
	check(game.mana==100. and not game.zone.get_children().any(func(n):return n is Burst),"ignora magia atrasada de outra seleção")
	game.net.send_packet(1,["act","build",TILE,WALL+":extra",game.map_key])
	await create_timer(.45).timeout
	check(game.ground.cell(TILE)=="floor" and game.state.bag.cerejeira==1,"rejeitar identificador inválido")
	game.net.send_packet(1,["act","build",TILE,WALL,"6@outro"])
	await create_timer(.45).timeout
	check(game.ground.cell(TILE)=="floor" and game.state.bag.cerejeira==1,"rejeitar comando de outro destino")
	game.hud.bench.shape="built"
	game.hud.bench.material_id="cerejeira"
	game.cursor=TILE
	game.request("build")
	if not await until(func():return game.ground.cell(TILE)==WALL,"parede no cliente"):return
	check(game.heroes[game.me].original.action.begins_with("build_"),"gesto do martelo")
	check(game.blocked(TILE) and game.state.bag.cerejeira==0,"colisão e estoque no cliente")
	game.guard(true)
	if not await until(func():return game.guards.get(1,false),"guarda do anfitrião"):return
	check(game.heroes[1]._shield.guarding,"animação de guarda")
	game.guard(false)
	if not await until(func():return not game.guards.get(1,false),"anfitrião baixou a guarda"):return
	await create_timer(.40).timeout
	game.cursor=game.tile(game.here())
	game.request("magic")
	if not await until(func():return game.zone.get_children().any(func(n):return n is Burst),"efeito no convidado"):return
	if not await until(func():return game.state.realm==6,"viagem do convidado"):return
	check(game.ground.cell(TILE)=="floor","sem parede na dimensão")
	if not await until(func():return game.state.realm==0 and game.ground.cell(TILE)==WALL,"parede no retorno"):return
	game.cursor=TILE
	game.request("remove")
	if not await until(func():return game.ground.cell(TILE)=="floor" and game.state.bag.cerejeira==1,"reembolso da madeira original"):return
	shell.exit_world()
