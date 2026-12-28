extends Node2D

const Store=preload("arquivo.gd")
const Hero=preload("avatar.gd")
const Land=preload("terreno.gd")
const Mark=preload("marco.gd")
const Beast=preload("fauna.gd")
const Book=preload("grimorio.gd")
const Hud=preload("painel.gd")
const BIOMES=["Campinas","Bosque","Neve","Sertão","Cerejeiras","Mangue de âmbar","Campos de vidro","Mata lunar","Subsolo"]
const REALMS=["Vale de Véspera","Fornalha","Marés de Coral","Prisma","Eclipse","Altos Ventos","Runa"]
const COLORS=["ffc979","f05934","51efcb","ad86ff","ec62bc","8cdcf4"]
const CENTER=Vector2(640,382)
var portal_tile=Vector2i(42,3)
var shaft=Vector2i.ZERO
const START=Vector2(24,24)

var map_key=""
var world_key=0
var meta:Dictionary
var state:Dictionary
var look:Dictionary
var net
var guest=false
var me=1
var zone
var ground
var group
var heroes={}
var steering={}
var last_input={}
var creatures={}
var things={}
var protected={}
var landmarks={}
var data
var hud
var stats=[]
var effects=[]
var elapsed=0.
var next_action={}
var check_time=0.
var last_save=0.
var dirty=false
var facing=Vector2.DOWN
var cursor=Vector2i(0,1)
var mouse_time=0.
var walking_to=null
var last_area=Vector2i.MAX
var spawn_cool=0.
var follow_action=null
var mount=-1
var mana=100.
var in_transition=false
var send_map=false
var goal={}
var edit_log={}
var quitting=false

func start(m,s,appearance,connection):
	meta=m
	state=s
	look=appearance
	net=connection
	guest=net!=null and not net.server
	if guest:me=net.own_id
	stats=Book.stats(state)
	zone=Node2D.new()
	add_child(zone)
	group=Node2D.new()
	group.y_sort_enabled=true
	zone.add_child(group)
	link_player(me,look)
	hud=Hud.new()
	add_child(hud)
	hud.setup(self)
	activate()
	if not guest:
		save()
	notify("Toque para andar ou coletar um recurso próximo." if not guest else "Na equipe, os recursos e a progressão são compartilhados.")

func _notification(what):
	if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_WM_CLOSE_REQUEST:
		if is_instance_valid(hud) and not guest and not quitting:save()

func save():
	if guest:return true
	state.pos=heroes[1].position
	if not Store.save(meta,state):
		notify("Falha ao gravar. Libere espaço e tente salvar novamente.")
		return false
	dirty=false
	last_save=elapsed
	return true

func quit_world():
	if not guest and not save():return
	quitting=true
	get_parent().call_deferred("exit_world","Partida salva." if not guest else "Você saiu da equipe.")

func back():
	if hud.menu!="":hud.close()
	else:hud.pause_menu()

func changed():
	dirty=true
	if net and not guest:net.changed=true

func notify(txt,id=0):
	if id>1:
		if net:net.send_packet(id,["note",txt])
	elif hud:hud.note(txt)

func realm_title():
	if state.realm<0:return "Grutas profundas"
	if state.realm==6:return "Runa · "+state.code
	return REALMS[state.realm]

func tile(p):return Vector2i((p/48.).floor())
func center(t):return Vector2(t)*48.+Vector2(24,24)
func tile_key(t):return "%d,%d"%[t.x,t.y]
func here():return heroes[me].position
func layer_name():return str(state.realm)+"@"+state.code
func code_key(word):return ("runa/"+word).sha256_text().left(15).hex_to_int()
func blocked(t):return protected.has(t) or ground.cell(t) not in ["floor","flower","water"]

func mark(kind,t,caption="",col=Color.WHITE,broken=false):
	var a=Mark.new()
	a.init(kind,caption,col,broken)
	a.position=center(t)
	group.add_child(a)
	things[t]=a
	if kind in ["portal","mine","guard","chest","npc"]:landmarks[t]=kind
	if kind=="house":
		var w=1
		for x in range(-w,w+1):
			for y in range(-1,1):protected[t+Vector2i(x,y)]=true
	return a

# A posição de cada peça e os retângulos vêm da definição histórica.
# O tamanho da clareira varia entre mundos, a escala relativa das peças não.
const CRASH=Vector2i(-11,-17)
const WRECK_SCALE=2.0

func crash_site():
	var site=mark("plane",CRASH)
	# Marcador do avião em (239,461). Pés no tile (247,473)
	# com deslocamento original (16,24) somado à diferença em tiles.
	site.position=START-Vector2(8*32+16,12*32+24)*WRECK_SCALE
	site.y_sort_enabled=true
	var flat=Node2D.new()
	flat.position=site.position
	group.add_child(flat)
	flat.z_index=-1
	flat.name="Asas"
	var plane=load("res://data/world/landmarks/crashed_plane.tres")
	var layers=plane.parts.duplicate()
	layers.sort_custom(func(a,b):return a.draw_order<b.draw_order)
	for part in layers:
		var texture=Sprite2D.new()
		texture.texture=part.texture
		texture.centered=false
		texture.offset=part.sprite_offset
		texture.scale=Vector2.ONE*WRECK_SCALE
		texture.position=part.position*WRECK_SCALE
		if part.flat:
			flat.add_child(texture)
		else:site.add_child(texture)
		var art=Rect2(site.position+(part.position+part.sprite_offset)*WRECK_SCALE,part.texture.get_size()*WRECK_SCALE)
		for y in range(tile(art.position).y,tile(art.end).y+1):
			for x in range(tile(art.position).x,tile(art.end).x+1):
				ground.reserve(Vector2i(x,y),0)
		for rect in part.solid_rects:
			var body=Rect2(site.position+(part.position+rect.position)*WRECK_SCALE,rect.size*WRECK_SCALE)
			for y in range(tile(body.position).y,tile(body.end).y+1):
				for x in range(tile(body.position).x,tile(body.end).x+1):
					var t=Vector2i(x,y)
					if body.grow(9).has_point(center(t)):protected[t]=true



func village(t:Vector2i,ruin:bool):
	ground.reserve(t,6)
	for x in [-4,0,4]:
		mark("house",t+Vector2i(x,-2),"",Color.WHITE,ruin)
	if ruin:
		if not data.chests.has(t):mark("chest",t,"Relíquia")
		return
	mark("guard",t+Vector2i(2,1),"Guardião")
	for i in 2:
		var u=t+Vector2i(-3+i*3,0)
		var h=Hero.new()
		h.setup({"classic":0,"body":i,"top":4+i*5,"bottom":2+i*11,"hair":2+i*2,"top_color":7+i,"skin":2+i,"hair_color":2})
		h.position=center(u)
		group.add_child(h)
		things[u]=h
		landmarks[u]="merchant" if i==0 else "healer"
		var nameplate=preload("ui.gd").label(h,"Darim" if i==0 else "Íria",-50,-108,100,28,16,Color("fff4bf"),1)
		nameplate.add_theme_color_override("font_outline_color",Color("111b28"))
		nameplate.add_theme_constant_override("outline_size",5)

func activate():
	if guest and mount!=-1:leave_saddle()
	if ground:
		zone.remove_child(ground)
		ground.queue_free()
	for node in group.get_children():
		if node not in heroes.values():
			group.remove_child(node)
			node.queue_free()
	for obj in [things,landmarks,creatures,protected,edit_log,goal]:obj.clear()
	map_key=layer_name()
	if not state.maps.has(map_key):state.maps[map_key]={"edits":{},"dead":{},"chests":{},"tunnels":{}}
	data=state.maps[map_key]
	if not data.has("horses"):data.horses={}
	mount=-1
	var r=int(state.realm)
	world_key=code_key(state.code) if state.code!="" else (meta.seed+"/"+str(r)).sha256_text().left(15).hex_to_int()
	ground=Land.new()
	ground.z_index=-2
	zone.add_child(ground)
	zone.move_child(ground,0)
	ground.setup(world_key,r,meta.side,data.edits)
	if r==0:
		crash_site()
		var offset=int(world_key%5)
		village(Vector2i(-33,-3+offset),false)
		village(Vector2i(49,2-offset),true)
	if r>=0:
		var c=Color(COLORS[0]) if state.portal=="" else Land.realm_color(code_key(state.portal))
		if r>0:c=Land.realm_color(world_key) if r==6 else Color(COLORS[r])
		portal_tile=Vector2i(42,3) if r==0 else Vector2i(6,-2)
		ground.reserve(portal_tile,1)
		mark("portal",portal_tile,"",c)
		shaft=ground.grotto()
		var cliff=mark("mine",shaft)
		cliff.stone_color=ground.biome(shaft)
		cliff.seed_key=ground.grain(shaft)
		for y in range(-3,1):
			var w=2 if y==-3 else 3
			for x in range(-w,w+1):protected[shaft+Vector2i(x,y)]=true
	else:
		mark("portal",Vector2i.ZERO,"Subir",Color("ffc961"))
	for t in data.tunnels:
		if not things.has(t):
			mark("hole",t)
			landmarks[t]="mine"
	for h in heroes.values():
		h.position=state.pos
		if blocked(tile(h.position)):h.position=START
	walking_to=null
	last_area=Vector2i.MAX
	facing=Vector2.DOWN
	mouse_time=0
	cursor=tile(here())+Vector2i.DOWN
	center_camera()
	if not guest:
		populate()
		var saddle=data.get("saddle",-1)
		if saddle in creatures:seat(saddle)
	hud.close()
	hud.update_labels()
	changed()

func center_camera():
	zone.position=(CENTER-here()).round()
	ground.focus(here())

func travel(realm:int,code="",origin=null):
	if guest or in_transition:return
	if mount!=-1:
		notify("Desmonte para iniciar a viagem.")
		return
	in_transition=true
	send_map=true
	var old=state.duplicate(true)
	old.pos=here()
	if origin!=null:
		state.return_pos=here()
		if origin!=shaft and not data.tunnels.has(origin):data.tunnels[origin]=true
	elif state.realm==0 and realm>0:
		state.overworld_pos=here()
	if realm<0:state.pos=Vector2(24,72)
	elif state.realm<0:state.pos=state.get("return_pos",START)
	elif realm==0:state.pos=state.get("overworld_pos",START)
	else:state.pos=START
	state.realm=realm
	state.code=code
	if not Store.save(meta,state):
		state=old
		activate()
		notify("Viagem cancelada por falha na gravação.")
	else:
		activate()
		notify("Chegada · "+realm_title())
	in_transition=false

func input_dir():
	if hud.menu!="":return Vector2.ZERO
	var v=hud.stick
	if v.length()<.08:
		v=Vector2(int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
			int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	if v.length()>.08:walking_to=null
	elif walking_to!=null:
		if here().distance_to(walking_to)<6:walking_to=null
		else:v=here().direction_to(walking_to)
	return v.limit_length(1.)

func clear_path(a,b):
	var n=ceili(a.distance_to(b)/10.)
	for i in range(1,n):
		var t=tile(a.lerp(b,i/float(n)))
		if t!=tile(b) and blocked(t):return false
	return true

func space(p,r=10):
	for v in [Vector2(-r,-r),Vector2(r,-r),Vector2(-r,r),Vector2(r,r)]:
		if blocked(tile(p+v)):return false
	return true

func slide(p,d,r=10):
	var n=maxi(1,ceili(d.length()/8.))
	for i in n:
		var dx=Vector2(d.x/n,0)
		var dy=Vector2(0,d.y/n)
		if space(p+dx,r):p+=dx
		if space(p+dy,r):p+=dy
	return p

func _physics_process(delta):
	if not hud or quitting:return
	if hud.menu!="" and net==null:return
	elapsed+=delta
	mana=minf(100,mana+delta*12)
	if not guest:
		for id in heroes:
			var a=heroes[id]
			var input=input_dir() if id==me else (steering.get(id,Vector2.ZERO) if elapsed-last_input.get(id,-100)<.45 else Vector2.ZERO)
			var speed=(205+stats[2]*3)*(1.45 if id==me and (hud.running or Input.is_key_pressed(KEY_SHIFT)) else 1.)
			if ground.cell(tile(a.position))=="water":speed*=.75
			var old=a.position
			var mounted=id==1 and mount!=-1
			if mounted:speed*=1.62
			if input.length()>.04:
				a.position=slide(old,input*speed*delta,17 if mounted else 10)
				if id==me:
					facing=input.normalized()
					mouse_time=0
					if old==a.position:walking_to=null
				dirty=true
			a.swimming=not mounted and ground.cell(tile(a.position))=="water"
			a.tick(delta,(a.position-old)/delta)
			if mounted:
				creatures[mount].position=a.position
				creatures[mount].velocity=(a.position-old)/delta
				data.horses[mount][0]=a.position
		if elapsed>=spawn_cool:
			spawn_cool=elapsed+.55
			populate()
		update_beasts(delta)
		if dirty and elapsed-last_save>12:
			last_save=elapsed
			save()
	else:
		for id in heroes:
			var a=heroes[id]
			var pos=goal.get(id,a.position)
			var v=(pos-a.position)*19.
			a.position=a.position.lerp(pos,minf(1.,delta*19))
			a.swimming=ground.cell(tile(a.position))=="water"
			a.tick(delta,v)
			if id==me and v.length()>2:facing=v.normalized()
		for a in creatures.values():
			if a.rider:a.position=a.rider.position
			a.animate(delta)
	center_camera()
	if mouse_time<elapsed:
		cursor=tile(here()+facing*52)
	if elapsed>check_time:
		check_time=elapsed+.12
		hud.update_labels()
	if not effects.is_empty():
		for e in effects.duplicate():
			if elapsed>e[0]:effects.erase(e)
	hud.queue_redraw()

func _unhandled_input(event):
	if hud and event.is_action_pressed("ui_cancel"):
		back()
		return
	if hud==null or hud.menu!="":return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_E:request("use")
			KEY_B:request("build")
			KEY_Q:request("magic")
			KEY_F:request("dig")
			KEY_I:hud.bag()
			KEY_K:hud.skills()
			KEY_SPACE:request("fight")
			KEY_M:hud.guide()
	if event is InputEventMouseButton and event.pressed:
		if event.button_index!=MOUSE_BUTTON_LEFT and event.button_index!=MOUSE_BUTTON_RIGHT:return
		var p=event.position-zone.position
		cursor=tile(p)
		mouse_time=elapsed+4
		for a in creatures.values():
			if p.distance_to(a.position-Vector2(0,20))<31:
				if a.kind==0 and not guest and a.position.distance_to(here())<126:
					saddle_action()
					return
				cursor=tile(a.position)
				request("fight")
				return
		for t in landmarks:
			if p.distance_to(center(t)-Vector2(0,37))<47:
				cursor=t
				break
		if center(cursor).distance_to(here())<=125:
			walking_to=null
			if event.button_index==MOUSE_BUTTON_RIGHT:request("build")
			elif hud.placing:request("build")
			elif cursor in landmarks or ground.cell(cursor) not in ["floor","water"]:request("use")
			else:walking_to=p
		else:walking_to=center(cursor)

func request(action):
	if guest:
		net.send_packet(1,["act",action,cursor])
	else:perform(action,cursor,me)


func spawn_animal(id,p:Vector2i):
	var a=Beast.new()
	group.add_child(a)
	a.position=center(p)
	a.setup(ground.biome(p),state.realm,world_key,id)
	a.set_meta("hp",36+(id%20))
	a.set_meta("spawn",p)
	a.set_meta("hit",0.)
	a.set_meta("fear",0.)
	a.set_meta("think",0.)
	a.set_meta("slow",0.)
	creatures[id]=a
	return a

func populate():
	# A população é uma função de células de 8x8. O id é da célula de origem.
	var required={}
	for id in data.horses:
		var row=data.horses[id]
		for player in heroes.values():
			if player.position.distance_to(row[0])<890 or data.get("saddle")==id:
				required[id]=true
				if not creatures.has(id):
					var a=spawn_animal(id,row[1])
					a.position=row[0]
					a.velocity=Vector2.ZERO
				break
	for h in heroes.values():
		var home=Vector2i((h.position/384.).floor())
		for y in range(home.y-1,home.y+2):
			for x in range(home.x-2,home.x+3):
				var id=(y+512)*1024+x+512
				if data.dead.has(id) or id in data.horses:continue
				required[id]=true
				if creatures.has(id):continue
				var cell0=Vector2i(x*8,y*8)
				for k in 8:
					var n=ground.grain(cell0+Vector2i(k,k+3))
					var p=cell0+Vector2i(n%8,(n>>6)%8)
					if p in things or blocked(p) or ground.cell(p)=="water" or p.length()<3:continue
					spawn_animal(id,p)
					break
	for id in creatures.keys():
		if not required.has(id):
			creatures[id].queue_free()
			creatures.erase(id)

func update_beasts(delta):
	for id in creatures:
		var a=creatures[id]
		if id in data.horses:
			a.animate(delta)
			continue
		var nearest=1
		for pid in heroes:
			if a.position.distance_squared_to(heroes[pid].position)<a.position.distance_squared_to(heroes[nearest].position):
				nearest=pid
		var target=heroes[nearest].position
		var dist=a.position.distance_to(target)
		if dist>760:continue
		if elapsed>=a.get_meta("think"):
			a.set_meta("think",elapsed+.22+(id%13)*.019)
			var dir=Vector2.from_angle(float(ground.grain(Vector2i(id,floori(elapsed/2))))*.03)
			var v=dir*(19 if id%3!=int(elapsed/2.)%3 else 0)
			if a.get_meta("fear")>elapsed or (not a.hostile and dist<92):
				v=target.direction_to(a.position)*104
			elif a.hostile and dist<305 and target.distance_to(START)>120 and not meta.free:
				v=a.position.direction_to(target)*87 if dist>36 else Vector2.ZERO
			if a.position.distance_to(center(a.get_meta("spawn")))>280:v=a.position.direction_to(center(a.get_meta("spawn")))*65
			if a.get_meta("slow")>elapsed:v*=.35
			a.velocity=v
		var old=a.position
		a.position=slide(old,a.velocity*delta,9)
		a.velocity=(a.position-old)/delta
		a.animate(delta)
		if a.hostile and not meta.free and dist<44 and elapsed>a.get_meta("hit") and target.distance_to(START)>120 and clear_path(a.position,target):
			a.strike(a.position.direction_to(target))
			a.set_meta("hit",elapsed+1.65)
			state.hp-=maxi(1,9-int(stats[1]/3.))
			effects.append([elapsed+.36,a.position,target,Color("f28557")])
			if state.hp<=0:
				state.hp=100+stats[5]*3
				if mount!=-1:leave_saddle()
				for h in heroes.values():h.position=START
				walking_to=null
				notify("A bruma trouxe a equipe de volta à entrada.")
			changed()
		# Guarda protege as casas, sem conceder recompensas ao jogador.
		if a.hostile and a.position.distance_squared_to(center(Vector2i(-31,-2+int(world_key%5))))<19000 and state.realm==0:
			a.set_meta("fear",elapsed+1.5)
			a.velocity=Vector2.RIGHT*80

func earn(n:int):
	var lv=Book.level(state.xp)
	state.xp+=n
	changed()
	if Book.level(state.xp)>lv:notify("Nível %d! Abra Talentos para evoluir."%Book.level(state.xp))

func strike(p,t,magic,id):
	var range_px=310 if magic else (216 if int(state.gear.get(0,-1))%12==2 else 108)
	if magic and mana<19:
		notify("A magia está recarregando.",id)
		return
	var chosen=-1
	var best=INF
	for uid in creatures:
		if uid in data.horses:continue
		var a=creatures[uid]
		var d=a.position.distance_to(p)
		if d>range_px or not clear_path(p,a.position):continue
		var cost=d+a.position.distance_to(center(t))*.9
		if cost<best:
			best=cost
			chosen=uid
	if chosen==-1:
		notify("Chegue mais perto de uma criatura.",id)
		return
	if magic:mana-=19
	var path=state.path
	var school=path[1] if path.size()>1 and path[0]==1 else -1
	var power=13+stats[0]+Book.level(state.xp)
	if magic:
		power=16+stats[3]*2+(7 if school==0 else 0)
		if path.size()>2 and path[2]==0:power+=8
	var hue=Color(["fe8952","93e8fa","8ef490","e0adff"][school] if school>=0 else "9feaff")
	var impact=creatures[chosen].position
	heroes[id].strike(p.direction_to(impact))
	if path.size()>5:
		if path[5]==0:power+=maxi(1,Book.level(state.xp))
		if path[5]==1:mana=minf(mana+4,100)
		if path[5]==3:state.hp=mini(100+stats[5]*3,state.hp+3)
	if path.size()>6 and path[6]==2 and magic:power+=int(mana*.18)
	if path.size()>7 and path[7]==1:power+=6
	if path.size()>8 and path[8]==0 and state.hp<55:power+=24
	if path.size()>9 and path[9]==0:power+=stats[0]
	var reach=135 if school==3 else 92
	for uid in creatures.keys():
		var a=creatures[uid]
		if uid in data.horses:continue
		if uid!=chosen and not (magic and (school==3 or (path.size()>2 and path[2] in [1,3])) and impact.distance_to(a.position)<reach and clear_path(impact,a.position)):continue
		effects.append([elapsed+.36,p-Vector2(0,37),a.position-Vector2(0,18),hue if magic else Color("fff4a3")])
		var hp=a.get_meta("hp")-power
		if magic and school==1:a.set_meta("slow",elapsed+4)
		if magic and school==2:state.hp=mini(100+stats[5]*3,state.hp+6)
		if hp<=0:
			data.dead[uid]=true
			Book.add(state,"essencia")
			Book.add(state,"carne")
			state.coins+=4
			earn(18)
			creatures.erase(uid)
			notify(a.title+"  ·  +18 XP   +1 essência",id)
			a.queue_free()
		else:
			a.set_meta("hp",hp)
			if not a.hostile:a.set_meta("fear",elapsed+2.5)
			notify("%s   ·   %d PV"%[a.title,hp],id)

func nearest_mark(p):
	var nearest=null
	var best=120.
	for t in landmarks:
		var dist=p.distance_to(center(t))
		if dist<best:
			best=dist
			nearest=t
	return nearest

func action_caption():
	var t=nearest_mark(here())
	if t!=null:
		return {"portal":"Portal" if state.realm>=0 else "Subir","mine":"Descer","guard":"Conversar","merchant":"Trocar","healer":"Curar","chest":"Abrir"}.get(landmarks[t],"Usar")
	var c=ground.cell(cursor)
	if c=="tree":return "Cortar"
	if c=="flower":return "Colher"
	if c=="wall" or c=="rock" or c.begins_with("ore:"):return "Minerar"
	return "Usar"

func mark_action(t,id):
	var kind=landmarks[t]
	if kind in ["portal","mine"]:
		if id!=1:
			notify("O anfitrião conduz a viagem do grupo.",id)
			return
		if kind=="mine":
			travel(-state.realm-1,state.code,t)
		elif state.realm<0:travel(-state.realm-1,state.code)
		elif state.realm>0:travel(0)
		else:hud.portal()
	elif kind=="chest" and not data.chests.has(t):
		data.chests[t]=true
		var relic=str(144+ground.grain(t)%2160)
		Book.add(state,relic)
		Book.add(state,"chave")
		earn(30)
		notify("Relíquia encontrada · "+Book.title(relic),id)
		things[t].queue_free()
		things.erase(t)
		landmarks.erase(t)
	elif kind=="healer":
		if state.coins>=3 or meta.free:
			if not meta.free:state.coins-=3
			state.hp=100+stats[5]*3
			changed()
			notify("Íria restaurou a vida da equipe.",id)
		else:notify("Íria · Uma cura custa 3 moedas.",id)
	elif kind=="merchant":
		if id==1:hud.shop()
		else:notify("Darim · O anfitrião negocia pela equipe.",id)
	elif kind=="guard":
		notify("Guardião · Há uma relíquia na aldeia abandonada a leste.",id)

func set_cell(t,value):
	ground.edit(t,value)
	if net and not guest and not net.known.is_empty():edit_log[t]=value
	changed()

func perform(action,t:Vector2i,id):
	if not heroes.has(id) or abs(t.x)>meta.side or abs(t.y)>meta.side:return
	if elapsed<next_action.get(id,0):return
	next_action[id]=elapsed+.25
	var p=heroes[id].position
	if action=="fight" or action=="magic":
		strike(p,t,action=="magic",id)
		return
	if action=="use":
		var m=nearest_mark(p)
		if m!=null and (t in landmarks or ground.cell(t)=="floor" or mouse_time<=elapsed):
			mark_action(t if t in landmarks and center(t).distance_to(p)<=125 else m,id)
			return
	if center(t).distance_to(p)>126 or not clear_path(p,center(t)):
		notify("Aproxime-se e deixe o caminho livre.",id)
		return
	var c=ground.cell(t)
	if t in protected or t in things or c in ["water","border"]:
		notify("Não é possível modificar este lugar.",id)
		return
	if action=="build":
		if c!="floor" or (not meta.free and state.bag.get("madeira",0)<1):
			notify("Precisa de chão livre e uma madeira.",id)
			return
		for a in group.get_children():
			if a.position.distance_to(center(t))<48:
				notify("Esse espaço está ocupado.",id)
				return
		if center(t).distance_to(START)<69 or center(t).distance_to(state.get("return_pos",START))<65 or center(t).distance_to(state.get("overworld_pos",START))<65:
			notify("Deixe livre o ponto de chegada.",id)
			return
		if not meta.free:state.bag.madeira-=1
		heroes[id].strike(p.direction_to(center(t)), "build")
		set_cell(t,"built")
		notify("Parede erguida.",id)
		return
	if c=="floor":
		if action=="dig" and state.realm>=0 and id==1:
			if center(t).distance_to(START)<69 or center(t).distance_to(p)<42:
				notify("Abra o túnel a um passo de você, fora da chegada.")
				return
			travel(-state.realm-1,state.code,t)
		else:notify("Escolha uma parede, planta ou rocha próxima.",id)
		return
	var item="pedra"
	match c:
		"tree","built":item="madeira"
		"flower":item={5:"ambar",6:"vidro",7:"lua"}.get(ground.biome(t),"fibra")
		_:
			if c.begins_with("ore:"):item=c.substr(4)
	var count=1
	if c!="built":
		count=1+int(stats[4]/5)+(2 if c=="tree" else 0)
		earn(7 if c.begins_with("ore:") else 4)
		if c=="tree":Book.add(state,"fibra")
		if state.path.size()>7 and state.path[7]==0:count+=2
	Book.add(state,item,count)
	heroes[id].strike(p.direction_to(center(t)),"harvest_axe" if c=="tree" else "harvest_pickaxe")
	set_cell(t,"floor")
	effects.append([elapsed+.36,p-Vector2(0,40),center(t),Color("ffcd77")])
	notify("+%d %s"%[count,Book.title(item)],id)


# O anfitrião processa comandos e envia mudanças de blocos por canal confiável.
# As posições podem ser substituídas pela amostra seguinte.
func link_player(id,appearance):
	if heroes.has(id):return
	var a=Hero.new()
	group.add_child(a)
	a.setup(appearance)
	a.position=heroes[1].position if heroes.has(1) else state.pos
	heroes[id]=a

func remote_move(id,v):
	steering[id]=v
	last_input[id]=elapsed

func unlink(id):
	if heroes.has(id):
		heroes[id].queue_free()
		heroes.erase(id)
	steering.erase(id)
	last_input.erase(id)
	next_action.erase(id)
	goal.erase(id)
	if net and not guest:
		for pid in net.known:net.send_packet(pid,["people",appearances()])

func appearances():
	var styles={}
	for id in heroes:styles[id]=heroes[id].look
	return styles

func sync_people(styles):
	for id in heroes.keys():
		if id!=me and not styles.has(id):unlink(id)
	for id in styles:link_player(id,styles[id])

func shared_data():
	var packet={}
	for k in ["xp","gear","bag","hp","coins","path","code","portal","realm","pos"]:
		packet[k]=state[k]
	packet["zone"]=map_key
	packet["changed_tiles"]=edit_log.duplicate()
	packet["chests"]=data.chests
	if send_map:packet["map"]=data
	return packet

func sync_data(packet):
	for k in ["xp","gear","bag","hp","coins","path","code","portal","realm","pos"]:
		state[k]=packet[k]
	stats=Book.stats(state)
	if packet.zone!=map_key:
		state.maps.clear()
		state.maps[packet.zone]=packet.map
		activate()
	else:
		for t in packet.changed_tiles:ground.edit(t,packet.changed_tiles[t])
		for t in packet.chests:
			if things.has(t) and landmarks.get(t)=="chest":
				things[t].queue_free()
				things.erase(t)
				landmarks.erase(t)
		if things.has(portal_tile) and state.realm==0 and state.portal!="":
			things[portal_tile].tone=Land.realm_color(code_key(state.portal))

func serialize_party():
	var positions={}
	for id in heroes:positions[id]=heroes[id].position
	var fauna={}
	for uid in creatures:
		var a=creatures[uid]
		fauna[uid]=[a.position,a.velocity,a.get_meta("spawn")]
	return [map_key,positions,fauna,state.hp,mana,mount]

func sync_party(p):
	if p[0]!=map_key:return
	goal=p[1]
	if p[5]!=mount and mount!=-1:leave_saddle()
	var fauna=p[2]
	state.hp=p[3]
	mana=p[4]
	for uid in creatures.keys():
		if not fauna.has(uid):
			creatures[uid].queue_free()
			creatures.erase(uid)
	for uid in fauna:
		if not creatures.has(uid):spawn_animal(uid,fauna[uid][2])
		var a=creatures[uid]
		a.position=fauna[uid][0]
		a.velocity=fauna[uid][1]
	if 1 in heroes and p[5]!=-1 and mount==-1 and p[5] in creatures:seat(p[5])



func closest_horse():
	var best=126.
	var found=-1
	for uid in creatures:
		var a=creatures[uid]
		if a.kind!=0:continue
		var d=here().distance_to(a.position)
		if d<best and clear_path(here(),a.position):
			best=d
			found=uid
	return found

func seat(uid):
	mount=uid
	var a=creatures[uid]
	heroes[1].seated=true
	heroes[1].z_index=1
	a.rider=heroes[1]
	data.saddle=uid
	changed()

func leave_saddle():
	if mount in creatures:
		creatures[mount].rider=null
		creatures[mount].velocity=Vector2.ZERO
	heroes[1].seated=false
	heroes[1].z_index=0
	data.saddle=-1
	mount=-1
	changed()

func saddle_action():
	if guest:return
	if mount!=-1:
		for k in 16:
			var p=here()+Vector2.RIGHT.rotated(k*TAU/16)*54
			if not space(p) or not clear_path(here(),p) or ground.cell(tile(p))=="water":continue
			var free=true
			for a in group.get_children():
				if a!=heroes[1] and a.position.distance_to(p)<32:free=false
			if not free:continue
			leave_saddle()
			heroes[1].position=p
			walking_to=null
			notify("Cavalo deixado aqui.")
			return
		notify("Sem espaço para desmontar.")
		return
	var uid=closest_horse()
	if uid<0:return
	var a=creatures[uid]
	if not space(a.position,17):
		notify("Aguarde o cavalo sair da passagem.")
		return
	if uid not in data.horses:
		if not meta.free and state.bag.get("sela",0)<1:
			notify("Fabrique uma sela para este cavalo.")
			return
		if not meta.free:state.bag.sela-=1
		data.horses[uid]=[a.position,a.get_meta("spawn")]
	heroes[1].position=a.position
	walking_to=null
	seat(uid)
	notify("Montado. Use Correr para galopar.")
