extends Control
const UI=preload("ui.gd")
const Book=preload("grimorio.gd")
const Mat=preload("materiais.gd")
const Arc=preload("arcanos.gd")
const Bench=preload("bancada.gd")
var bench=Bench.new()
var arts=preload("constelacao.gd").new()
var removing=false
var aiming=false
var aimed_spell=-1
var level_note
var level_ttl=0.
var magic_button
var shield_button
var shield_art
var guard_pointer=-1
const GUARD_CENTER=Vector2(992,386)
const PAD=Vector2(146,542)
var game
var stick=Vector2.ZERO
var pointer=-1
var running=false
var placing=false
var menu=""
var bar
var dialog
var hud_note
var zone_title
var progress
var use_button
var run_button
var saddle_button
var build_button
var area_name
var hint
var ttl=0.
var page=0
var progress2
var accent=Color("efc273")
var best=0
var ip=""

const PAD_BASE=preload("res://assets/ui/joystick_base.png")
const PAD_KNOB=preload("res://assets/ui/joystick_knob.png")
var life
var energy

# Moldura antiga ampliada sem distorcer os cantos, como no HUD clássico.
func frame(x,y,w,h):
	var f=NinePatchRect.new()
	f.texture=preload("res://assets/ui/panel_frame.png")
	for side in 4:f.set_patch_margin(side,5)
	f.scale=Vector2(2,2)
	f.mouse_filter=MOUSE_FILTER_IGNORE
	UI.place(bar,f,x,y,w/2.,h/2.)
	return UI.place(bar,Control.new(),x,y,w,h)

func command(txt,x,y,w,h,cb):
	var b=UI.button(bar,txt,x,y,w,h,cb,false,17)
	for state in ["normal","hover","pressed"]:
		var style=StyleBoxTexture.new()
		style.texture=preload("res://assets/ui/btn_action.png")
		for side in 4:style.set_texture_margin(side,5)
		style.modulate_color=Color("ccae97") if state=="pressed" else Color.WHITE
		b.add_theme_stylebox_override(state,style)
	return b

func badge(path,x,y,w,caption,cb):
	var b=TextureButton.new()
	b.texture_normal=load("res://assets/ui/"+path+".png")
	if path=="attack_button":b.texture_pressed=preload("res://assets/ui/attack_button_pressed.png")
	b.ignore_texture_size=true
	b.stretch_mode=TextureButton.STRETCH_SCALE
	b.focus_mode=Control.FOCUS_NONE
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.pressed.connect(cb,CONNECT_DEFERRED)
	b.button_down.connect(func():b.self_modulate=Color("e2b98c"))
	b.button_up.connect(func():b.self_modulate=Color.WHITE)
	UI.place(bar,b,x,y,w,w)
	var l=UI.label(b,caption,(w-124)/2.,w-3,124,25,15,UI.IVORY,1)
	l.add_theme_color_override("font_outline_color",Color("22182a"))
	l.add_theme_constant_override("outline_size",6)
	return l

func shortcut(x,y,caption,cb,magic=false):
	var action=preload("atalho.gd").new()
	action.text=caption
	action.magic=magic
	action.focus_mode=Control.FOCUS_NONE
	action.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	action.pressed.connect(cb,CONNECT_DEFERRED)
	return UI.place(bar,action,x,y,110,120)

func gauge(p,y,fill):
	var track=ColorRect.new()
	track.color=Color("141024")
	track.mouse_filter=MOUSE_FILTER_IGNORE
	UI.place(p,track,52,y,238,20)
	var amount=ColorRect.new()
	amount.mouse_filter=MOUSE_FILTER_IGNORE
	amount.color=Color(fill)
	UI.place(track,amount,2,2,234,16)
	return amount

func setup(g):
	game=g
	size=Vector2(1280,720)
	mouse_filter=MOUSE_FILTER_IGNORE
	bar=UI.place(self,Control.new(),0,0,1280,720)
	bar.mouse_filter=MOUSE_FILTER_IGNORE
	var p=frame(24,18,310,98)
	var heart=TextureRect.new()
	heart.texture=preload("res://assets/ui/heart_icon.png")
	UI.place(p,heart,11,35,34,34)
	progress=UI.label(p,"",17,6,275,26,15,UI.GOLD)
	life=gauge(p,34,"599d43")
	energy=gauge(p,60,"3365a1")
	progress2=UI.label(p,"",54,30,234,56,15,Color.WHITE,1)
	progress2.add_theme_constant_override("line_spacing",4)
	progress2.add_theme_color_override("font_outline_color",Color("1b1c31"))
	progress2.add_theme_constant_override("outline_size",3)
	var z=frame(417,18,446,72)
	zone_title=UI.label(z,"",8,7,430,30,18,UI.IVORY,1)
	area_name=UI.label(z,"",8,36,430,25,14,UI.GOLD,1)
	command("Guia",940,20,91,54,guide)
	command("Talentos",1039,20,120,54,skills)
	command("Menu",1167,20,89,54,pause_menu)
	run_button=command("Correr",79,648,134,54,toggle_run)
	for st in ["normal","hover","pressed"]:
		run_button.add_theme_stylebox_override(st,UI.style("35283bea" if st=="normal" else "694031","e4b252",3,26))
	badge("btn_inventory",1188,92,68,"Bolsa",bag)
	badge("recipe_book",1093,92,68,"Criar",craft)
	build_button=badge("btn_build",1001,463,94,"Construir",toggle_build)
	badge("btn_harvest",936,578,100,"Escavar",game.request.bind("dig"))
	saddle_button=command("Montar",744,482,168,67,game.saddle_action)
	badge("attack_button",1080,519,157,"Atacar",game.request.bind("fight"))
	magic_button=shortcut(1137,387,"Magia",aim_spell,true)
	shield_button=UI.panel(bar,GUARD_CENTER.x-45,GUARD_CENTER.y-45,90,90,"1f4051","f2c571",45)
	shield_button.mouse_filter=MOUSE_FILTER_IGNORE
	shield_button.visible=false
	shield_art=Bench.icon(shield_button,"",13,11,64)
	var shield_label=UI.label(shield_button,"Defender",-23,90,136,26,15,UI.IVORY,1)
	shield_label.add_theme_color_override("font_outline_color",Color("22182a"))
	shield_label.add_theme_constant_override("outline_size",6)
	use_button=shortcut(782,575,"Usar",game.request.bind("use"))
	dialog=UI.place(self,Control.new(),0,0,1280,720)
	dialog.visible=false
	var dim=ColorRect.new()
	dim.color=Color("071424a8")
	UI.place(dialog,dim,0,0,1280,720)
	hud_note=UI.panel(self,244,626,483,78,"102631f2","788469")
	hud_note.mouse_filter=MOUSE_FILTER_IGNORE
	hint=UI.label(hud_note,"",13,1,457,75,16,UI.IVORY,1)
	hud_note.visible=false
	level_note=UI.label(bar,"",375,95,530,37,19,UI.GOLD,1)
	level_note.add_theme_color_override("font_outline_color",UI.DARK)
	level_note.add_theme_constant_override("outline_size",6)
	if game.net:ip=game.net.local_ip()

func note(txt):
	hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	hint.text=txt
	hud_note.position=Vector2(399,630) if menu!="" else Vector2(244,626)
	hud_note.visible=true
	ttl=3.5

func level_up(level,gained):
	level_note.text="Nível %d   ·   +%d pontos arcanos"%[level,gained*2] if not game.meta.free else "Nível %d"%level
	level_ttl=4.

func _process(delta):
	if level_ttl>0:
		level_ttl-=delta
		if level_ttl<=0:level_note.text=""
	if ttl>0:
		ttl-=delta
		if ttl<=0:hud_note.visible=false

func cancel_tools():
	placing=false
	removing=false
	aiming=false
	build_button.text="Construir"
	magic_button.text="Magia"
	guard_pointer=-1
	game.guard(false)

func toggle_build():
	if placing or removing:
		cancel_tools()
		note("Construção encerrada.")
	else:bench.construction(self)

func aim_spell():
	if game.state.get("spell",-1)<0:
		game.request("magic")
		return
	var aim=not aiming
	cancel_tools()
	if not aim:return
	aiming=true
	aimed_spell=game.state.spell
	magic_button.text="Cancelar"
	var i=game.state.spell
	var tip="Toque no personagem" if i in Arc.SELF or i in Arc.AREA_SELF else "Toque no alvo"
	note(Arc.SPELLS[i]+"  ·  "+tip+"  ·  %d de mana"%Arc.energy(game.state,i))

func toggle_run():
	running=not running
	run_button.text="Caminhar" if running else "Correr"

func update_labels():
	var s=game.state
	progress.text="Nv. %d    %d XP    ·    %d moedas"%[Book.level(s.xp),s.xp,s.coins]
	var maximum=100+game.stats[5]*3
	life.size.x=234 if game.meta.free else clampf(234.*s.hp/maximum,0,234)
	energy.size.x=clampf(game.mana*2.34,0.,234.)
	progress2.text=("Vida infinita" if game.meta.free else "%d / %d"%[s.hp,maximum])+"\nMana %d"%game.mana
	var t=game.tile(game.here())
	zone_title.text=game.realm_title()+"   ·   "+game.BIOMES[game.ground.biome(t)]
	area_name.text="%s   •   %d, %d"%[game.meta.title.left(26),t.x,t.y]
	use_button.text=game.action_caption()
	var shield=game.state.gear.get(1,"")
	shield_button.visible=shield!="" and not game.heroes[game.me].seated and not game.heroes[game.me].swimming
	if shield_button.visible:shield_art.show_item(shield)
	elif guard_pointer!=-1:
		guard_pointer=-1
		game.guard(false)
	shield_button.self_modulate=Color("71ffd7") if game.guards.get(game.me,false) else Color.WHITE
	if not aiming:
		var spell=game.state.get("spell",-1)
		magic_button.text=Arc.SPELLS[spell] if spell>=0 else "Magia"
	saddle_button.visible=not game.guest and (game.mount!=-1 or game.closest_horse()!=-1)
	saddle_button.text="Desmontar" if game.mount!=-1 else "Montar"

func _draw():
	if menu!="":return
	var z=game.zone.position
	var target=game.cursor
	if aiming:
		var active=game.state.get("spell",-1)
		if active>=0:
			var reach=Arc.reach(game.state,active)
			if active in Arc.AREA_SELF:reach=game.Cast.radius(game.state,active)
			elif active in Arc.SELF:reach=48.
			draw_arc(game.here()+z,reach,0,TAU,90,Color(Arc.HUES[active/4],.62),2)
	elif game.center(target).distance_to(game.here())<=130:
		draw_rect(Rect2(game.center(target)+z-Vector2(22,22),Vector2(44,44)),Color("83f9e4" if placing else "ffdf86"),false,2)
	for e in game.effects:
		var k=(e[0]-game.elapsed)/.36
		var v=e[2]+z
		draw_line(e[1]+z,v,Color(e[3],k),4)
		draw_arc(v,9+29*(1.-k),0,TAU,28,Color(e[3],k),4)
	for e in game.chips:
		var k=clampf((game.elapsed-e[0]-.16)/.38,0.,1.)
		if k<=0:continue
		for i in 9:
			var pt=e[1]+z+Vector2(cos(i*2.4)*k*35,56*k*k-(51+i%4*12)*k)
			draw_rect(Rect2(pt.round(),Vector2(4+i%3,4)),Color(e[2].lightened((i%3)*.21),1.-k))
	for id in game.heroes:
		if id==game.me:continue
		var p=game.heroes[id].position+z
		draw_string(UI.font(),p-Vector2(68,93),"Anfitrião" if id==1 else "Aliado",HORIZONTAL_ALIGNMENT_CENTER,136,18,Color("fff5b1"))
	draw_texture_rect(PAD_BASE,Rect2(PAD-Vector2(94,94),Vector2(188,188)),false)
	draw_texture_rect(PAD_KNOB,Rect2((PAD+stick*49).round()-Vector2(40,40),Vector2(80,80)),false)

func _input(e):
	if menu!="":return
	if e is InputEventScreenTouch or e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		var idx=e.index if e is InputEventScreenTouch else -2
		if e.pressed and shield_button.visible and e.position.distance_to(GUARD_CENTER)<50:
			guard_pointer=idx
			game.guard(true)
			get_viewport().set_input_as_handled()
			return
		if not e.pressed and guard_pointer==idx:
			guard_pointer=-1
			game.guard(false)
			get_viewport().set_input_as_handled()
			return
	if e is InputEventScreenTouch:
		if e.pressed and e.position.distance_to(PAD)<94:
			pointer=e.index
			stick=((e.position-PAD)/58.).limit_length(1.)
			get_viewport().set_input_as_handled()
		elif e.index==pointer and not e.pressed:
			pointer=-1
			stick=Vector2.ZERO
			get_viewport().set_input_as_handled()
	elif e is InputEventScreenDrag and e.index==pointer:
		stick=((e.position-PAD)/58.).limit_length(1.)
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if e.position.distance_to(PAD)<94 and e.pressed and pointer==-1:
			pointer=-2
			stick=((e.position-PAD)/58.).limit_length(1.)
			get_viewport().set_input_as_handled()
		elif pointer==-2 and not e.pressed:
			stick=Vector2.ZERO
			pointer=-1
			get_viewport().set_input_as_handled()
	elif e is InputEventMouseMotion and pointer==-2:
		stick=((e.position-PAD)/58.).limit_length(1.)
		get_viewport().set_input_as_handled()

func close():
	if menu=="portal" and game.state.realm==0:
		var portal=game.things[game.portal_tile]
		portal.tone=Color(game.COLORS[0]) if game.state.portal=="" else game.Land.realm_color(game.code_key(game.state.portal))
	menu=""
	dialog.visible=false
	_release_page()
	bar.visible=true
	queue_redraw()

func _release_page():
	while dialog.get_child_count()>1:
		var n=dialog.get_child(1)
		dialog.remove_child(n)
		n.queue_free()

func window(id,title,back_action=Callable()):
	cancel_tools()
	stick=Vector2.ZERO
	pointer=-1
	game.walking_to=null
	game.pending_resource=null
	menu=id
	hud_note.visible=false
	bar.visible=false
	dialog.visible=true
	_release_page()
	var p=UI.panel(dialog,151,42,978,603,"0a222bf9","c1a56f")
	UI.label(p,title,32,15,720,55,34,UI.IVORY,0,true)
	UI.button(p,"Voltar",798,17,148,51,back_action if back_action.is_valid() else close,false,18)
	queue_redraw()
	return p

func pause_menu():
	var p=window("pause","Jornada")
	UI.label(p,game.meta.title,36,92,900,51,28,UI.GOLD)
	UI.label(p,"Semente  ·  "+game.meta.seed,36,148,903,44,19,UI.FAINT)
	UI.label(p,("Sandbox" if game.meta.free else "Sobrevivência")+"   ·   %d × %d blocos"%[game.meta.side,game.meta.side],36,198,902,42,21)
	var info="Partida individual"
	if game.net:info="Equipe no Wi-Fi   ·   "+("Convidado" if game.guest else ip)+"   ·   %d/4"%game.heroes.size()
	UI.label(p,info,36,250,905,43,20,UI.GREEN)
	UI.button(p,"Continuar",36,321,904,65,close,true)
	UI.button(p,"Guia de viagem",36,403,442,63,guide)
	UI.button(p,"Salvar",498,403,442,63,save_now).disabled=game.guest
	UI.button(p,"Sair da equipe" if game.guest else "Salvar e voltar aos mundos",36,488,904,65,game.quit_world)

func save_now():
	if game.save():note("Partida salva.")

func guide():
	var p=window("guide","Guia do viajante")
	var text=[
		["Mover","Use o controle ou WASD. Toque no recurso para se aproximar e colher."],
		["Interagir","Toque no tronco ou na rocha. Escolha peça e material em Construir."],
		["Escavar","F no chão abre uma gruta. Dentro dela, quebre paredes e veios."],
		["Explorar",("Gruta em %s e portal em %s."%[game.shaft,game.portal_tile]) if game.state.realm>=0 else "Volte pelo arco em (0, 0)."],
		["Aldeias","Mercador e curandeira a oeste (−33, 0). Ruínas a leste (49, 0)."],
		["Lutar","Espaço ataca. Segure Defender ou R de frente para o golpe. Q mira."],
		["Evoluir","Ganhe XP e abra Talentos → Magias. Toque no feitiço e mire."],
		["Wi-Fi","O grupo divide a bolsa, a vida e o progresso. O anfitrião salva."]]
	for i in text.size():
		UI.label(p,text[i][0],32,85+60*i,137,54,19,UI.GOLD)
		UI.label(p,text[i][1],174,85+60*i,783,54,17)

func portal():
	var p=window("portal","Arco das cinco terras")
	UI.label(p,"Escolha um reino ou inscreva uma palavra na pedra dimensional.",33,79,900,39,20,UI.FAINT)
	for i in range(1,6):
		var x=32+int((i-1)%3)*307
		var y=137+int((i-1)/3)*83
		var b=UI.button(p,game.REALMS[i],x,y,293,68,game.travel.bind(i))
		b.add_theme_color_override("font_color",Color(game.COLORS[i]).lightened(.28))
	UI.label(p,"Dimensão por palavra",33,311,901,45,26,UI.GOLD)
	var code=UI.input(p,"Por exemplo, maçã",33,377,598,60,game.state.portal,32)
	var live=UI.panel(p,579,393,28,28,"72888e","ffeab0",14)
	live.mouse_filter=MOUSE_FILTER_IGNORE
	var preview=func(txt):
		var hue=game.Land.realm_color(game.code_key(txt.strip_edges()))
		live.add_theme_stylebox_override("panel",UI.style(hue,UI.IVORY,2,14))
		var m=game.things[game.portal_tile]
		m.tone=hue
	code.text_changed.connect(preview)
	if code.text!="":preview.call(code.text)
	UI.button(p,"Atravessar",650,377,290,60,func():open_code(code.text),true)
	UI.label(p,"Uma pedra basta para a primeira inscrição de cada destino.",33,459,912,39,18,UI.FAINT)
	UI.label(p,"Pedras na bolsa   ·   "+("∞" if game.meta.free else str(_keys())),33,502,895,44,20)

func _keys():
	var count=0
	for k in game.state.bag:
		if k.get_slice("@",0)=="chave":count+=game.state.bag[k]
	return count

func open_code(txt):
	var code=txt.strip_edges()
	if code=="":note("Escreva uma semente para a pedra.");return
	var s=game.state
	var cost=not game.meta.free and not s.maps.has("6@"+code)
	var key=Book.available(s,"chave")
	if cost and key=="":note("Fabrique uma pedra dimensional primeiro.");return
	if cost:s.bag[key]-=1
	var prev=s.portal
	s.portal=code
	game.travel(6,code)
	if game.state.realm!=6:
		game.state.portal=prev
		if cost:Book.add(game.state,key)
		game.changed()


func bag():
	page=0
	bag_page()

func bag_page():
	var p=window("bag","Bolsa da equipe")
	var s=game.state
	var names=[]
	for key in s.bag:
		if s.bag[key]>0:names.append(key)
	page=clampi(page,0,maxi(0,ceili(names.size()/7.)-1))
	for i in 7:
		var n=page*7+i
		if n>=names.size():break
		var key=names[n]
		var y=82+61*i
		var item=Book.equipment(key)
		var wearing=key in s.gear.values()
		if item:
			UI.button(p,"",23,y,56,56,bench.compare.bind(self,key,true),false,17)
		Bench.icon(p,key,28,y+4,46)
		var parts=Book.title(key).split(" · ")
		var line="%d×  "%s.bag[key]+parts[0]
		UI.label(p,line,82,y,346,32 if parts.size()>1 else 54,15 if line.length()>31 else 17,UI.GREEN if wearing else UI.IVORY)
		if parts.size()>1:UI.label(p,parts[1],82,y+27,340,25,14,UI.GOLD)
		if key in Mat.NAMES:UI.button(p,"Construir",435,y+3,115,47,build_with.bind(key),false,15)
		if item or key in ["pocao","carne"]:
			UI.button(p,("Retirar" if wearing else "Equipar") if item else "Usar",435,y+3,115,47,wear.bind(key,wearing),wearing,15).disabled=game.guest
	UI.button(p,"‹",98,520,74,55,flip.bind(-1))
	UI.label(p,"%d / %d"%[page+1,maxi(1,ceili(names.size()/7.))],175,520,166,55,20,UI.GOLD,1)
	UI.button(p,"›",345,520,74,55,flip.bind(1))
	UI.label(p,"Equipamento",570,78,185,42,21,UI.GOLD)
	UI.label(p,"Toque no ícone",750,79,183,42,15,UI.FAINT,2)
	if game.meta.free:
		UI.button(p,"Recursos ilimitados",576,452,363,50,supplies,false,17).disabled=game.guest
	for i in 5:
		var v=s.gear.get(i,"")
		if v!="":
			UI.button(p,"",565,128+i*64,58,58,bench.compare.bind(self,v,true))
			Bench.icon(p,v,570,133+i*64,48)
		UI.label(p,Book.SLOTS[i]+("  ·  "+Mat.NAMES[Mat.finish(v)] if v!="" else ""),625,128+i*64,325,28,15,UI.FAINT)
		UI.label(p,Book.title(v).get_slice(" · ",0) if v!="" else "—",625,151+i*64,323,30,15)
	UI.button(p,"Fabricar itens",576,510,363,62,craft,true)

func build_with(key):
	bench.material_id=key
	bench.construction(self)

func supplies():
	if not game.meta.free or game.guest:return
	for k in Book.RES.keys()+Book.ORES+Mat.NAMES.keys():
		game.state.bag[k]=maxi(game.state.bag.get(k,0),999)
	game.changed()
	bag_page()
	note("Todos os materiais estão disponíveis na bolsa.")

func flip(by):
	page+=by
	bag_page()

func wear(key,remove=false):
	var s=game.state
	if game.guest or s.bag.get(key,0)<1:return
	if Book.equipment(key):
		var slot=Book.SLOT[Book.number(key)%12]
		if remove:
			if s.gear.get(slot)!=key:return
			s.gear.erase(slot)
		else:s.gear[slot]=key
		game.equipment_changed()
	elif key in ["pocao","carne"]:
		s.bag[key]-=1
		s.hp=mini(s.hp+(44 if key=="pocao" else 13),100+game.stats[5]*3)
	else:return
	game.changed()
	bag_page()
	if Book.equipment(key):note("Guardado na bolsa." if remove else Book.describe(key))

func craft():
	bench.open(self)

func make(id):
	if game.guest:return
	var cost=Book.recipe(id)
	if cost.is_empty():return
	if not game.meta.free:
		if not Book.enough(game.state,cost):return
		Book.consume(game.state,cost)
	Book.add(game.state,id)
	var item=Book.equipment(id)
	if item:
		game.state.gear[Book.SLOT[Book.number(id)%12]]=id
		game.equipment_changed()
	game.changed()
	craft()
	note(("Equipado  ·  " if item else "Na bolsa  ·  ")+Book.title(id))

func shop():
	var p=window("shop","Darim, mercador do vale")
	UI.label(p,"Seus recursos podem render moedas. Também vendo provisões.",32,94,906,42,20,UI.FAINT)
	UI.label(p,"%d moedas na bolsa"%game.state.coins,32,158,910,53,25,UI.GOLD)
	var ids=["madeira","pedra","fibra","pocao","chave"]
	for i in ids.size():
		var key=ids[i]
		var cost=[2,2,2,6,14][i]
		UI.label(p,"%s  ×  %d"%[Book.title(key),game.state.bag.get(key,0)],33,230+i*68,389,55,19)
		UI.button(p,"Comprar  ·  %d"%cost,444,230+i*68,230,55,trade.bind(key,cost),false,18).disabled=game.state.coins<cost
		UI.button(p,"Vender  ·  %d"%(cost/2),692,230+i*68,243,55,trade.bind(key,-cost/2),true,18).disabled=game.state.bag.get(key,0)<1

func trade(k,price):
	if price>0 and game.state.coins<price:return
	if price<0 and game.state.bag.get(k,0)<1:return
	game.state.coins-=price
	Book.add(game.state,k,signi(price))
	game.changed()
	shop()

func skills():
	var p=window("skills","Árvore de talentos")
	UI.button(p,"Atlas arcano",395,17,173,51,arts.overview.bind(self),false,17)
	UI.button(p,"Magias   ›",579,17,200,51,arts.open.bind(self),true,19)
	var s=game.state
	var depth=s.path.size()
	var lv=Book.level(s.xp)
	var pts=mini(lv,Book.LEVELS.size())-depth
	UI.label(p,"Nível %d    ·    %d XP    ·    %s escolhas disponíveis"%[lv,s.xp,"∞" if game.meta.free else str(maxi(0,pts))],30,77,895,33,18,UI.FAINT)
	var trail=[]
	var offset=maxi(0,depth-4) if depth<Book.LEVELS.size() else depth-5
	trail=s.path.slice(0,offset)
	for i in range(offset,offset+5):
		var x=30+185*(i-offset)
		var unlocked=i<depth
		UI.panel(p,x,132,175,86,"265453" if unlocked else "0f3037","e6b865" if depth==i else "44716f",8)
		UI.label(p,Book.LEVELS[i],x,138,175,30,15,UI.GOLD,1)
		var name1="Escolher" if depth==i else "—"
		if unlocked:
			name1=Book.tier_names(trail)[s.path[i]]
			trail.append(s.path[i])
		UI.label(p,name1,x,172,175,34,17,UI.IVORY,1)
	if depth<Book.LEVELS.size():
		var choices=Book.tier_names(trail)
		UI.label(p,"Escolha uma ramificação   ·   %d de 10"%(depth+1) if pts>0 or game.meta.free else "Próximo ponto ao atingir %d XP"%(22*lv*lv),32,236,898,45,20,UI.GOLD)
		for j in 4:
			var v=Book.benefit(trail,j)
			var label=choices[j]+"   ·   +%d %s"%[depth+3,Book.STAT[v]]
			UI.button(p,label,31+(j%2)*465,296+int(j/2)*78,450,65,learn.bind(j),false,17).disabled=game.guest or (not game.meta.free and pts<=0)
	else:UI.label(p,"Caminho completo",32,265,915,75,30,UI.GREEN,1,true)
	var values=[]
	for i in 6:values.append("%s +%d"%[Book.STAT[i],game.stats[i]])
	UI.label(p,"   •   ".join(values),30,457,920,52,15,UI.GREEN,1)
	UI.button(p,"Recomeçar caminho   ·   "+("livre" if game.meta.free else "15 moedas"),34,517,911,56,reset_path,false,19).disabled=game.guest or depth==0 or (not game.meta.free and s.coins<15)

func learn(j):
	var s=game.state
	if s.path.size()>=Book.LEVELS.size() or (not game.meta.free and Book.level(s.xp)<=s.path.size()):return
	s.path.append(j)
	game.stats=Book.stats(s)
	game.changed()
	skills()

func reset_path():
	if not game.meta.free:game.state.coins-=15
	game.state.path=[]
	game.stats=Book.stats(game.state)
	game.state.hp=mini(game.state.hp,100+game.stats[5]*3)
	game.changed()
	skills()
