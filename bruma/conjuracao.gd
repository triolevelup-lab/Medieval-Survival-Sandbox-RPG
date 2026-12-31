extends RefCounted
## Somente o anfitrião aplica os efeitos. Clientes recebem posições para o desenho.
const Arc=preload("arcanos.gd")
const Mat=preload("materiais.gd")
const Book=preload("grimorio.gd")

static func use(g,id:int,t:Vector2i)->bool:
	var s:Dictionary=g.state
	var spell:int=s.spell
	if g.guest or not Arc.has_node(s,spell,0) or g.elapsed<g.last_spell.get(id,0.):return false
	var energy:=Arc.energy(s,spell)
	if g.mana<energy:
		g.notify("Precisa de %d de mana."%energy,id)
		return false
	var hero=g.heroes[id]
	var p:Vector2=hero.position
	var dest:Vector2=g.center(t)
	var power:=Arc.potency(s,spell)
	var extra:=Arc.enhancement(s,spell)
	var range_px:=Arc.reach(s,spell)
	if p.distance_to(dest)>range_px or g.ground.cell(t)=="border":
		g.notify("Mire dentro do círculo.",id)
		return false
	var sites:=[]
	if spell<4 or spell==17:
		var items:=gather(g,p,t,spell,power,sites)
		if items.is_empty():
			g.notify("Nenhum recurso compatível ao alcance.",id)
			return false
		g.loot_note(items,id)
	elif spell==28:
		if hero.seated or not g.space(dest) or g.slide(p,dest-p).distance_to(dest)>.5 or not g.clear_path(p,dest):
			g.notify("Precisa de passagem livre e espaço para pousar.",id)
			return false
		hero.position=dest
	elif spell==31:
		if s.hp<=10 or g.mana>=97:
			g.notify("Precisa de mais de 10 de vida e espaço para mana.",id)
			return false
		s.hp-=10
		g.mana+=42*power+6*extra
		dest=p
	elif spell in [19,20,23]:
		dest=p
		if spell==23:
			g.ward_until=maxf(g.ward_until,g.elapsed+8.*power+extra*2)
		else:
			if s.hp>=100+g.stats[5]*3:
				g.notify("A vida já está cheia.",id)
				return false
			if spell==19 and not g.meta.free:
				if s.bag.get("fibra",0)<1:
					g.notify("Seiva exige 1 fibra.",id)
					return false
				s.bag.fibra-=1
			g.heal(roundi((42 if spell==19 else 25)*power)+6*extra)
	else:
		if spell in Arc.AREA_SELF:dest=p
		if not g.clear_path(p,dest) or g.blocked(g.tile(dest)):
			g.notify("A magia precisa de um caminho livre.",id)
			return false
		var targets:=select_targets(g,p,dest,spell,range_px)
		if targets.is_empty() and (spell!=21 or s.hp>=100+g.stats[5]*3):
			g.notify("Mire em uma criatura ao alcance.",id)
			return false
		# A Maré devolve mana na vitória. Debitar primeiro evita perder a
		# recompensa quando a reserva estava cheia no instante do lançamento.
		g.mana-=energy
		energy=0
		if spell==21:g.heal(roundi(14.*power))
		for uid in targets:
			var a=g.creatures[uid]
			sites.append(a.position-Vector2(0,17))
			affect(g,id,p,uid,spell,power)
		if sites.size()==1:dest=sites[0]
	g.mana=clampf(g.mana-energy+(3 if g.sigils.has(1) else 0)+(5 if Arc.has_node(s,spell,6) else 0),0.,100.)
	if Arc.has_node(s,spell,4):g.heal(3)
	if Arc.has_node(s,spell,11):g.heal(5)
	var haste:=(power if spell==28 else 0.)+3.*int(Arc.has_node(s,spell,8))
	if haste>0.:g.swift_until=maxf(g.swift_until,g.elapsed+haste)
	var ward:=3*int(Arc.has_node(s,spell,9))+4*int(Arc.has_node(s,spell,12))
	if ward:
		var until=g.elapsed+ward
		if spell==23:until+=8.*power+extra*2
		g.ward_until=maxf(g.ward_until,until)
	g.last_spell[id]=g.elapsed+.65
	g.gesture(id,dest,"gesture")
	g.flash(p-Vector2(0,40),dest,spell,sites)
	g.changed()
	return true

static func gather(g,p:Vector2,t:Vector2i,spell:int,power:float,sites:Array)->Dictionary:
	var dest:Vector2=g.center(t)
	if not g.clear_path(p,dest):return {}
	var cells:=[]
	var line:=spell in [0,3]
	if line:
		var dir:=dest-p
		var step:=Vector2i(signi(int(dir.x)),0) if absf(dir.x)>absf(dir.y) else Vector2i(0,signi(int(dir.y)))
		if step==Vector2i.ZERO:return {}
		for i in roundi((4 if spell==0 else 6)*power):cells.append(t+i*step)
	elif spell==1:
		cells=[t]
		for step in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			for i in (1+int(power>1.)+int(power>1.4)):cells.append(t+(i+1)*step)
	else:
		var radius:=(2 if spell==17 else 1)+int(power>1.)+int(power>1.4)
		for y in range(-radius,radius+1):
			for x in range(-radius,radius+1):cells.append(t+Vector2i(x,y))
	var result:={}
	for tile in cells:
		var c:String=g.ground.cell(tile)
		if tile in g.protected or tile in g.things or c in ["border","water"] or Mat.shape(c)!="":
			if line:break
			continue
		if not line and not g.clear_path(p,g.center(tile)):continue
		if spell in [1,3] and not (c in ["wall","rock"] or c.begins_with("ore:")):
			if line and g.blocked(tile):break
			continue
		if spell==2 and (c!="tree" or g.ground.biome(tile) in [3,6]):continue
		if spell==17 and c!="flower":continue
		var loot:Dictionary=g.harvest(tile)
		if loot.is_empty():continue
		sites.append(g.center(tile))
		for k in loot:result[k]=result.get(k,0)+loot[k]
	return result

static func radius(s,spell:int)->int:
	var area={5:110,7:130,9:155,11:128,15:100,16:115,21:140,22:190,25:180,27:105,30:136}
	return area.get(spell,100)+(24*Arc.enhancement(s,spell) if spell in Arc.AREA_SELF else 0)

static func select_targets(g,p:Vector2,dest:Vector2,spell:int,reach:int)->Array:
	var close:=[]
	var selected:=[]
	var axis:=p.direction_to(dest)
	var area:=radius(g.state,spell)
	for uid in g.creatures:
		if uid in g.data.horses:continue
		var q:Vector2=g.creatures[uid].position
		if p.distance_to(q)>reach or not g.clear_path(p,q):continue
		var dist:=q.distance_to(dest)
		if spell in [6,14,18]:
			var rel:=q-p
			if axis.dot(rel)<=0:continue
			if spell==18 and absf(axis.cross(rel))>29:continue
			if spell!=18 and axis.dot(rel.normalized())<.72:continue
			selected.append(uid)
		elif spell in [4,8,10,12,13,24,26,29]:
			if dist<68:close.append([dist,uid])
		elif dist<=area:
			if g.clear_path(dest,q):selected.append(uid)
	if not close.is_empty():
		close.sort_custom(func(a,b):return a[0]<b[0])
		selected.append(close[0][1])
	if spell==13 and selected:
		while selected.size()<4:
			var last:Vector2=g.creatures[selected.back()].position
			var best:=145.
			var candidate:=-1
			for uid in g.creatures:
				if uid in g.data.horses or uid in selected:continue
				var q:Vector2=g.creatures[uid].position
				if last.distance_to(q)<best and g.clear_path(last,q):
					best=last.distance_to(q)
					candidate=uid
			if candidate==-1:break
			selected.append(candidate)
	return selected

static func affect(g,id:int,p:Vector2,uid:int,spell:int,power:float):
	var a=g.creatures[uid]
	var hp:int=a.get_meta("hp")
	var strength:=int({4:34,5:20,6:24,7:13,8:21,9:11,10:7,11:9,12:38,13:16,14:10,15:14,16:6,18:25,21:12,22:8,24:23,25:4,26:48 if hp<=22 else 16,27:12,29:8,30:14}.get(spell,10))
	var damage:=roundi((strength+g.stats[3]*1.5+Book.level(g.state.xp))*power)
	if spell/4==1 and g.sigils.has(8):damage+=6
	if spell/4==3 and g.sigils.has(14):damage+=5
	if spell in [8,9]:a.set_meta("slow",g.elapsed+(6 if spell==8 else 4))
	if spell in [10,11,15,16]:a.set_meta("frozen",g.elapsed+{10:3,11:2,15:2,16:4}[spell])
	if spell in [7,22,25]:a.set_meta("fear",g.elapsed+(7 if spell==25 else 4))
	if spell in [14,29,30]:
		var v:=p.direction_to(a.position)*80
		if spell==29:v=-v.limit_length(maxf(0.,p.distance_to(a.position)-32.))
		a.position=g.slide(a.position,v,9)
	if spell in [24,27]:g.heal(ceili(mini(damage,hp)*(.50 if spell==24 else .25)))
	g.damage_animal(uid,damage,id)
