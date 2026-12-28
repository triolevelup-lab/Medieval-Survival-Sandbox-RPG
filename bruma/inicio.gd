extends Node
const UI=preload("ui.gd")
const Store=preload("arquivo.gd")
const Hero=preload("avatar.gd")
var page:Control
var lobby:Node2D
var actor
var look:Dictionary
var edited:Dictionary
var screen=""
var game
var status
var slot_view=0
var mode=false
var size_idx=1
var online=false
var world_title=""
var word=""
var cursor=0
var spin=true
var link
var msg_timer=0.0
var start_time=0
var creating=false

func _ready():
	start_time=Time.get_ticks_msec()
	look=Store.read("heroi")
	if look.is_empty():look=Hero.defaults()
	rebuild()
	home()

func rebuild():
	lobby=Node2D.new()
	add_child(lobby)
	lobby.add_child(preload("vale.gd").new())
	lobby.add_child(preload("luzes.gd").new())
	actor=Hero.new()
	lobby.add_child(actor)
	actor.position=Vector2(1030,523)
	actor.scale=Vector2.ONE*3.88
	actor.setup(look)
	page=Control.new()
	page.size=Vector2(1280,720)
	page.mouse_filter=Control.MOUSE_FILTER_IGNORE
	lobby.add_child(page)

func _process(delta):
	if is_instance_valid(actor) and is_instance_valid(lobby):
		actor.tick(delta,Vector2.ZERO,spin)
	if msg_timer>0:
		msg_timer-=delta
		if msg_timer<=0 and is_instance_valid(status):status.visible=false

func announce(message):
	if is_instance_valid(status):status.queue_free()
	status=UI.panel(page,260,642,760,64,"112831","cda966")
	UI.label(status,message,14,5,730,52,19,UI.IVORY,1)
	msg_timer=4.0

func clean(id):
	UI.clear(page)
	screen=id
	spin=true
	if link and id!="lan":
		drop_link()
	actor.setup(look)

func home():
	clean("home")
	var sign=preload("brasao.gd").new()
	sign.mouse_filter=Control.MOUSE_FILTER_IGNORE
	UI.place(page,sign,71,79,472,96)
	var title=UI.label(page,"VÉSPERA",17,162,580,120,94,UI.IVORY,1,true)
	title.add_theme_color_override("font_shadow_color",Color("001621"))
	title.add_theme_constant_override("shadow_offset_y",5)
	UI.label(page,"R E I N O S   D A   B R U M A",44,274,526,44,21,UI.GOLD,1)
	UI.button(page,"Jogar",119,366,376,74,worlds,true,28)
	UI.button(page,"Criar mundo",119,455,376,68,new_world,false,23)
	UI.button(page,"Rede local",119,538,376,68,network,false,23)
	var hit=Button.new()
	hit.flat=true
	hit.focus_mode=Control.FOCUS_NONE
	hit.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	hit.pressed.connect(editor)
	for x in ["normal","hover","pressed"]:hit.add_theme_stylebox_override(x,StyleBoxEmpty.new())
	UI.place(page,hit,834,131,390,434)
	UI.button(page,"Personalizar",891,586,278,62,editor,false,21)
	UI.label(page,"EDIÇÃO PROCEDURAL",32,656,360,48,14,Color("8eadac"))

func sheet(title:String,back:Callable):
	var p=UI.panel(page,60,41,716,638,"081e29f7")
	UI.label(p,title,34,19,488,58,36,UI.IVORY,0,true)
	UI.button(p,"Voltar",546,20,140,54,back,false,19)
	return p

func worlds():
	clean("worlds")
	var p=sheet("Seus mundos",home)
	var all=Store.list_worlds()
	slot_view=clampi(slot_view,0,maxi(0,ceili(all.size()/4.)-1))
	UI.label(p,"NESTE APARELHO    ·    "+str(all.size()),34,84,355,38,16,UI.GOLD)
	UI.button(p,"Online  ·  Wi-Fi",466,86,220,48,network,false,18)
	if all.is_empty():
		UI.label(p,"Sua jornada começa aqui",22,243,668,67,32,UI.IVORY,1,true)
		UI.label(p,"Crie um mundo para explorar sua primeira semente.",23,306,666,43,20,UI.FAINT,1)
	for j in 4:
		var i=slot_view*4+j
		if i>=all.size():break
		var m=all[i]
		var y=150+j*91
		var card=UI.panel(p,28,y,658,82,"16353c","2d5255",9)
		UI.label(card,m.title,18,4,459,39,23)
		var sub=("Sandbox" if m.free else "Sobrevivência")+" · "+Store.SIZES[Store.SIDES.find(m.side)]+" · "+m.seed
		UI.label(card,sub,18,40,459,35,16,UI.FAINT)
		UI.button(card,"Jogar",499,12,145,58,choose.bind(m),true,19)
	if all.size()>4:
		UI.button(p,"‹",256,515,64,46,turn_worlds.bind(-1))
		UI.label(p,str(slot_view+1),321,515,68,46,19,UI.IVORY,1)
		UI.button(p,"›",392,515,64,46,turn_worlds.bind(1))
	UI.button(p,"Criar mundo",28,569,658,54,new_world,true)

func turn_worlds(by):
	slot_view+=by
	worlds()

func choose(m):
	clean("choose")
	var p=sheet(m.title,worlds)
	UI.label(p,("Sandbox" if m.free else "Sobrevivência")+"   ·   "+str(m.side)+" × "+str(m.side)+" blocos",34,108,648,64,24,UI.GOLD)
	UI.label(p,"Semente",34,208,650,40,18,UI.FAINT)
	var seed_field=UI.input(p,"",34,256,648,56,m.seed,56)
	seed_field.editable=false
	UI.label(p,"A partida só ficará visível enquanto estiver aberta em rede.",32,395,656,64,18,UI.FAINT)
	UI.button(p,"Jogar sozinho",34,467,648,64,enter.bind(m,false),true)
	UI.button(p,"Abrir para amigos no Wi-Fi",34,547,648,64,enter.bind(m,true))

func new_world():
	mode=false
	size_idx=1
	online=false
	world_title=""
	word=""
	form()

func switch(key,val):
	set(key,val)
	form()

func form():
	clean("new")
	var p=sheet("Criar mundo",worlds)
	UI.label(p,"Nome do mundo",32,86,638,37,19,UI.GOLD)
	var namefield=UI.input(p,"Meu mundo",32,125,652,53,world_title)
	namefield.text_changed.connect(func(s):world_title=s)
	UI.label(p,"Semente  ·  deixe em branco para sortear",32,188,638,36,19,UI.GOLD)
	UI.input(p,"Uma palavra ou um número",32,226,652,53,word,56).text_changed.connect(func(s):word=s)
	UI.button(p,"Sobrevivência",32,302,320,56,switch.bind("mode",false),not mode)
	UI.button(p,"Sandbox",364,302,320,56,switch.bind("mode",true),mode)
	UI.label(p,"Catálogo livre, construção sem custo e vida ilimitada." if mode else "Colete recursos, fabrique, enfrente criaturas e evolua.",34,361,660,43,18,UI.FAINT)
	for i in 4:
		UI.button(p,Store.SIZES[i],32+165*i,412,156,53,switch.bind("size_idx",i),i==size_idx,18)
	UI.label(p,"%d × %d blocos. Somente a área próxima fica ativa."%[Store.SIDES[size_idx],Store.SIDES[size_idx]],32,471,660,38,17,UI.FAINT)
	UI.button(p,"Wi-Fi local   ·   "+("Aberto para amigos" if online else "Desligado"),32,519,652,46,switch.bind("online",not online),online,17)
	UI.button(p,"Criar e jogar",32,577,652,49,create_now,true,20)

func create_now():
	if creating:return
	creating=true
	var m=Store.create(world_title if not world_title.strip_edges().is_empty() else "Meu mundo",word,size_idx,mode)
	creating=false
	if m.is_empty():
		announce("Não foi possível guardar o mundo. Confira o espaço livre.")
	else:
		enter(m,online)


func editor():
	edited=look.duplicate()
	cursor=0
	customize()

func customize():
	var old_spin=spin
	clean("edit")
	spin=old_spin
	actor.setup(edited)
	var p=sheet("Seu personagem",home)
	for i in 3:
		UI.button(p,["Corpo","Rosto","Roupas"][i],32+i*220,95,210,55,tab.bind(i),cursor==i,20)
	match cursor:
		0:
			pick(p,"Corpo","body",Hero.BODIES,172)
			pick(p,"Altura","height",[],233,85,115,5)
			pick(p,"Peso","weight",[],294,75,135,5)
			palette(p,"Tom de pele","skin",Hero.SKINS,378)
		1:
			pick(p,"Cabelo","hair",Hero.HAIR,170)
			pick(p,"Óculos","glasses",Hero.GLASSES,232)
			palette(p,"Cor do cabelo","hair_color",Hero.HAIR_COLORS,299)
			palette(p,"Cor dos olhos","eyes",Hero.EYES,422)
		2:
			pick(p,"Parte de cima","top",Hero.TOPS,163)
			pick(p,"Parte de baixo","bottom",Hero.BOTTOMS,219)
			palette(p,"Tecido de cima","top_color",Hero.FABRICS,272)
			palette(p,"Tecido de baixo","bottom_color",Hero.FABRICS,414)
	UI.button(p,"Salvar aparência",32,562,650,57,apply_look,true)
	UI.button(page,"Pausar giro" if spin else "Girar",903,589,252,57,toggle_spin)
	UI.button(page,"‹",820,589,68,57,rotate_model.bind(-1))
	UI.button(page,"›",1170,589,68,57,rotate_model.bind(1))

func toggle_spin():
	spin=not spin
	customize()

func rotate_model(by):
	spin=false
	customize()
	actor.angle+=by*PI/4
	actor.queue_redraw()

func pick(p,txt,key,options,y,low=0,high=-1,step=1):
	var limit=options.size()-1 if high<0 else high
	var v=int(edited[key])
	var desc=str(v)+"%" if options.is_empty() else options[v]+"  "+str(v+1)+"/"+str(limit+1)
	UI.label(p,txt,33,y,180,50,19,UI.GOLD)
	UI.button(p,"‹",213,y,62,50,adjust.bind(key,limit if v<=low else v-step))
	UI.label(p,desc,276,y,348,50,18,UI.IVORY,1)
	UI.button(p,"›",625,y,56,50,adjust.bind(key,low if v>=limit else v+step))

func palette(p,txt,key,colors,y):
	UI.label(p,txt,33,y,179,47,17,UI.GOLD)
	for i in colors.size():
		var b=UI.button(p,"",215+(i%8)*59,y+int(i/8)*55,51,49,adjust.bind(key,i))
		for a in ["normal","hover","pressed"]:
			b.add_theme_stylebox_override(a,UI.style(colors[i],UI.IVORY if i==edited[key] else ("ac9b7b" if a=="hover" else "28474c"),4 if i==edited[key] else 2,12))

func adjust(k,v):
	edited[k]=v
	customize()

func tab(i):
	cursor=i
	customize()

func apply_look():
	if Store.write("heroi",edited):
		look=edited.duplicate()
		home()
	else:announce("Não foi possível gravar a aparência.")

func _notification(what):
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_inside_tree():
		if is_instance_valid(game):game.back()
		elif screen!="home":home()

func drop_link():
	if link:
		link.stop()
		link.queue_free()
		link=null

func network():
	clean("lan")
	var p=sheet("Rede local",home)
	UI.label(p,"Conecte-se ao mesmo Wi-Fi do anfitrião.",32,90,656,41,21,UI.FAINT)
	UI.label(p,"MUNDOS ABERTOS",32,155,620,41,17,UI.GOLD)
	var rows=UI.place(p,Control.new(),32,199,648,245)
	UI.label(p,"Ou digite o IP local do anfitrião",32,461,625,42,18,UI.FAINT)
	var ip=UI.input(p,"192.168.1.10",32,505,438,55)
	UI.button(p,"Conectar",484,505,195,55,func():connect_to(ip.text.strip_edges()),true)
	UI.button(p,"Abrir um dos meus mundos",32,574,648,49,worlds,false,18)
	var net=load("res://bruma/rede.gd")
	if net:
		drop_link()
		link=net.new()
		add_child(link)
		link.scan(rows)

func connect_to(ip):
	if not ip.is_valid_ip_address() or not link:
		announce("Digite um endereço IP válido.")
		return
	link.join_world(ip)

func enter(m,shared):
	var state=Store.open(m)
	if state.is_empty():
		announce("Não foi possível ler a partida. Seus arquivos estão preservados.")
		return
	if shared:
		var net=load("res://bruma/rede.gd")
		if not net:return
		link=net.new()
		add_child(link)
		if not link.host(m):
			drop_link()
			announce("A rede local está ocupada. Tente novamente.")
			return
	begin(m,state)

func begin(meta,state):
	var runtime=load("res://bruma/jornada.gd")
	if not runtime:
		announce("Não foi possível iniciar a jornada.")
		drop_link()
		return
	screen="game"
	remove_child(lobby)
	lobby.queue_free()
	lobby=null
	actor=null
	game=runtime.new()
	game.name="Jornada"
	add_child(game)
	game.start(meta,state,look.duplicate(),link)

func exit_world(message=""):
	drop_link()
	if is_instance_valid(game):
		remove_child(game)
		game.queue_free()
		game=null
		rebuild()
	worlds()
	if message!="":announce(message)

