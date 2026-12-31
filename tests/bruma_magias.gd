extends SceneTree
## Verifica efeitos observáveis no mundo, no alvo, no personagem ou na bolsa.
const Arc=preload("res://bruma/arcanos.gd")
const Book=preload("res://bruma/grimorio.gd")
const Burst=preload("res://bruma/efeito_arcano.gd")
const ORIGIN=Vector2i(-61,37)
const AIM=ORIGIN+Vector2i.RIGHT*2
var checks:=0
var failures:=0
var g
var s
var hero
var target
var second
var horse

func _initialize():
	var args=OS.get_cmdline_user_args()
	if "--test-saves" not in args or "--menu" not in args:
		quit(2)
		return
	call_deferred("run")

func check(ok,caption):
	checks+=1
	if not ok:
		failures+=1
		print("FALHA ",caption)

func fixture(spell):
	g.mana=68.
	g.ward_until=0.
	g.swift_until=0.
	g.last_spell.clear()
	g.next_action.clear()
	hero.position=g.center(ORIGIN)
	s.hp=46
	s.spell=spell
	for a in [target,second,horse]:
		a.set_meta("hp",200)
		a.set_meta("slow",0.)
		a.set_meta("frozen",0.)
		a.set_meta("fear",0.)
	target.position=g.center(AIM)
	second.position=target.position+Vector2(38,-5)
	horse.position=target.position+Vector2(17,-8)
	for x in range(0,10):g.set_cell(ORIGIN+Vector2i(x,0),"floor")

func run():
	var app=load("res://bruma/inicio.tscn").instantiate()
	root.add_child(app)
	app.new_world()
	app.word="maré"
	app.world_title="Círculo de prova"
	app.mode=false
	app.create_now()
	g=app.game
	g.set_physics_process(false)
	s=g.state
	hero=g.heroes[1]
	g.elapsed=8.
	for uid in g.creatures.keys():
		g.creatures[uid].queue_free()
		g.creatures.erase(uid)
	target=g.spawn_animal(2300,AIM)
	second=g.spawn_animal(2301,AIM+Vector2i.RIGHT)
	horse=g.spawn_animal(2302,AIM)
	g.data.horses[2302]=[horse.position,AIM]
	for x in range(-5,11):
		for y in range(-4,5):g.set_cell(ORIGIN+Vector2i(x,y),"floor")
	s.bag.fibra=5
	fixture(5)
	g.perform("magic",AIM,1)
	check(g.mana==68 and target.get_meta("hp")==200,"sem magia sem desbloqueio")
	s.xp=22*31*31
	for i in 32:
		fixture(i)
		var name1=Arc.SPELLS[i]
		var old_pos=hero.position
		var old_target=target.position
		check(Arc.learn(s,i,0,false),"aquisição "+name1)
		match i:
			0,3:
				for k in (4 if i==0 else 6):
					g.set_cell(AIM+Vector2i(k,0),"wall" if k%2==0 else "ore:ouro")
			1:
				for direction in [Vector2i.ZERO,Vector2i.UP,Vector2i.RIGHT]:g.set_cell(AIM+direction,"rock")
			2:g.set_cell(AIM,"tree")
			17:g.set_cell(AIM,"flower")
			26:target.set_meta("hp",21)
		g.perform("magic",AIM,1)
		var ok=false
		match i:
			0:ok=s.bag.get("basalto",0)==2 and s.bag.ouro==2
			1:ok=g.ground.cell(AIM+Vector2i.UP)=="floor" and g.ground.cell(AIM+Vector2i.RIGHT)=="floor"
			2:ok=g.ground.cell(AIM)=="floor" and s.bag.fibra==6
			3:ok=s.bag.basalto==5 and s.bag.ouro==5
			4,12:ok=target.get_meta("hp")<200 and second.get_meta("hp")==200
			5,6,13,18:ok=target.get_meta("hp")<200 and second.get_meta("hp")<200
			7,22,25:ok=target.get_meta("fear")>g.elapsed
			8,9:ok=target.get_meta("slow")>g.elapsed
			10,11,15,16:ok=target.get_meta("frozen")>g.elapsed
			14,30:ok=target.position.x>old_target.x
			17:ok=g.ground.cell(AIM)=="floor" and s.bag.fibra==7
			19:ok=s.bag.fibra==6 and s.hp==88
			20:ok=s.hp==71
			21,24,27:ok=s.hp>46 and target.get_meta("hp")<200
			23:ok=g.ward_until>g.elapsed
			26:
				ok=g.data.dead.has(2300) and not g.creatures.has(2300) and s.bag.carne==1
				target=g.spawn_animal(2303,AIM)
			28:ok=hero.position!=old_pos and g.tile(hero.position)==AIM
			29:ok=target.position.x<old_target.x
			31:ok=s.hp==36 and g.mana>68
		check(ok,"efeito de "+name1)
		check(horse.get_meta("hp")==200 and horse.position==old_target+Vector2(17,-8),"proteção da montaria em "+name1)
		if i!=31:check(is_equal_approx(g.mana,68.-Arc.energy(s,i)),"custo de "+name1)
		var after=g.mana
		g.next_action.clear()
		g.perform("magic",AIM,1)
		check(g.mana==after,"sem repetir "+name1+" durante a recarga")
	fixture(28)
	g.set_cell(AIM+Vector2i.LEFT,"built")
	g.perform("magic",AIM,1)
	check(hero.position==g.center(ORIGIN) and g.mana==68,"passo interrompido por muro")
	fixture(28)
	for node in [1,5,2,8]:
		check(Arc.learn(s,28,node,false),"melhora Passo "+str(node))
	g.perform("magic",AIM,1)
	check(is_equal_approx(g.swift_until-g.elapsed,4.45),"Passo preserva Potência e Eco ao ganhar Ímpeto")
	fixture(0)
	g.set_cell(AIM,"ore:ouro")
	g.mana=0
	g.perform("magic",AIM,1)
	check(s.bag.ouro==5 and g.ground.cell(AIM)=="ore:ouro","sem mana não extrai")
	fixture(31)
	s.hp=10
	g.perform("magic",AIM,1)
	check(s.hp==10 and g.mana==68,"transfusão não mata")
	fixture(23)
	for node in [2,7,9,3,12]:
		check(Arc.learn(s,23,node,false),"melhora Sentinela "+str(node))
	g.perform("magic",ORIGIN,1)
	check(is_equal_approx(g.ward_until-g.elapsed,21.),"Sentinela soma alcance e proteção")
	fixture(30)
	check(Arc.learn(s,30,2,false) and g.Cast.radius(s,30)==160,"alcance altera área real do pulso")
	fixture(4)
	g.set_cell(ORIGIN+Vector2i.RIGHT,"built:pinho")
	g.set_cell(ORIGIN+Vector2i.DOWN,"cerca:cedro")
	check(not g.clear_path(hero.position,g.center(ORIGIN+Vector2i.ONE)),"sem atirar em diagonal entre dois sólidos")
	g.set_cell(ORIGIN+Vector2i.DOWN,"floor")
	check(g.clear_path(hero.position,g.center(ORIGIN+Vector2i.ONE)),"um lado livre")
	fixture(25)
	target.hostile=true
	target.position=hero.position+Vector2.RIGHT*27
	g.perform("magic",ORIGIN,1)
	var hp=s.hp
	g.update_beasts(1./60.)
	check(s.hp==hp and target.get_meta("fear")>g.elapsed,"medo impede o golpe")
	test_runes()
	for i in 60:await process_frame
	check(not g.zone.get_children().any(func(node):return node is Burst),"efeitos liberados")
	print("MAGIAS ",checks," provas, ",failures," falhas")
	quit(failures)

func equip(rune:int,form:=0):
	fixture(4)
	s.gear={Book.SLOT[form]:Book.design(form,"cobre",rune,"betula")}
	g.equipment_changed()
	check(g.sigils.keys()==[rune],"runa equipada "+str(rune))

func test_runes():
	target.hostile=false
	g.spawn_cool=INF
	s.xp=0
	equip(0)
	g.set_cell(AIM,"flower")
	g.harvest(AIM)
	check(s.hp==48,"Aurora cura ao colher")
	equip(1)
	s.gear[1]=Book.design(6,"ferro",1,"pinho")
	g.equipment_changed()
	g.perform("magic",AIM,1)
	check(g.mana==68-Arc.energy(s,4)+3,"Ecos devolve mana uma vez mesmo em duas peças")
	equip(2)
	g.strike(hero.position,AIM,false,1)
	check(target.get_meta("slow")>g.elapsed,"Geada no golpe físico")
	equip(3)
	g.set_cell(AIM,"rock")
	check(g.harvest(AIM).values()[0]==2+int(g.stats[4]/5),"Dunas rende mais pedra")
	equip(4)
	g._physics_process(.05)
	check(is_equal_approx(g.mana,68.9),"Lua regenera mana")
	equip(7)
	g.hud.stick=Vector2.RIGHT
	g.hud.running=true
	var origin=hero.position
	g._physics_process(.05)
	check(absf(hero.position.x-origin.x-(205+g.stats[2]*3)*1.624*.05)<.01,"Ventos acelera a corrida")
	g.hud.running=false
	g.hud.stick=Vector2.ZERO
	for pair in [[8,4,34,6],[14,12,38,5]]:
		equip(pair[0])
		s.spell=pair[1]
		g.perform("magic",AIM,1)
		var damage=roundi(pair[2]+g.stats[3]*1.5+Book.level(s.xp))+pair[3]
		check(target.get_meta("hp")==200-damage,"dano elemental "+str(s.spell))
	equip(9)
	target.position=g.center(ORIGIN+Vector2i.RIGHT*7)
	check(target.position.distance_to(hero.position)>288,"alvo além da mira padrão")
	g.perform("magic",g.tile(target.position),1)
	check(target.get_meta("hp")<200,"Céu chega ao alvo")
	equip(10,1)
	g.set_cell(AIM,"tree")
	var loot=g.harvest(AIM)
	check(s.hp==47 and loot.values().max()==4+int(g.stats[4]/5),"Seiva e machado ao cortar")
	equip(12)
	g.damage_animal(2303,2,1)
	check(target.get_meta("hp")==198,"Vazio não ajuda contra alvo saudável")
	target.set_meta("hp",22)
	g.damage_animal(2303,2,1)
	check(target.get_meta("hp")==14,"Vazio em alvo ferido")
	equip(13,6)
	target.position=hero.position+Vector2(sin(hero.angle),cos(hero.angle))*24.
	target.hostile=true
	target.set_meta("hit",0.)
	g.guard(true)
	g.update_beasts(.016)
	check(s.hp==46 and g.mana==71,"Bruma devolve mana ao bloquear")
	g.guard(false)
	target.hostile=false
	equip(15)
	g.strike(hero.position,AIM,false,1)
	check(target.get_meta("hp")==200-13-g.stats[0]-Book.level(s.xp)-4,"Chama em ataque próximo")
	equip(5)
	s.gear[1]=Book.design(6,"ferro",6,"pinho")
	s.gear[4]=Book.design(11,"ouro",11,"carvalho")
	g.equipment_changed()
	var xp=s.xp
	g.damage_animal(2303,300,1)
	g.damage_animal(2303,300,1)
	check(s.hp==50 and g.mana==76 and s.xp==xp+21,"Ocaso, Maré e Estrelas apenas na primeira vitória")
	equip(6)
	g.mana=100.
	# A criatura anterior já morreu. Use uma nova para testar outra vitória.
	target=g.spawn_animal(2304,AIM)
	target.set_meta("hp",1)
	g.perform("magic",AIM,1)
	check(g.data.dead.has(2304) and g.mana==100-Arc.energy(s,4)+8,"Maré após débito com mana cheia")
