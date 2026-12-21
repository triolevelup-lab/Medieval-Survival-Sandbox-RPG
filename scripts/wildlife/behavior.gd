extends RefCounted
## Percepção local, pontuação de perigo/fome/grupo e preparação do ataque.
const PLAYER := "@player"
const CHASE_LIMIT := 5.5
const HUNT_THRESHOLD := .62


# O tempo de perseguição inclui o preparo e a recuperação dos ataques.
# A duração independe do número de decisões que couberam no orçamento.
static func metabolism(a, delta: float) -> void:
	if a.pursuing>0:
		a.pursuing += delta
	a.hunt_rest = maxf(0,a.hunt_rest-delta)
	var rate := .012
	if a.profile.diet=="predator":
		rate = .001 if a.uid=="ancestor" else .002
	a.hunger = minf(1,a.hunger+delta*rate)


static func fed(a, prey) -> void:
	# Mesmo uma presa pequena dá trégua. O Ancestral volta a ter fome depois
	# de dez minutos ativos. Não salvar uma alteração contínua da fome.
	a.pursuing = 0
	a.hunt_rest = 90 if prey.radius<a.radius*.55 else 150
	a.hunger = 0
	a.row.hunger = 0
	a.manager.remember(a)
	a.manager.ecology.meal.emit(a.uid,prey.uid)


static func _prey_score(a, b, d: float) -> float:
	if b.protected() or b.row.ko>0 or b.row.get("claimed",false):
		return 0
	var relative_size: float = b.radius/a.radius
	var risk: float = b.profile.attack/maxf(a.health,1)
	# A lista do catálogo é um pré-requisito, não uma ordem de atacar.
	if relative_size>2.35 or risk>.36 or (relative_size>1.5 and a.health<a.max_health*.6):
		return 0
	var injury: float = 1.0-float(b.health)/b.max_health
	return a.hunger*1.25+injury*.2-d/300.0-relative_size*.16-risk-.08*float(b.row.young)


static func _tied(sim, a, pos: Vector2) -> void:
	var end: Vector2 = sim.anchor(a.row)
	var led: bool = a.row.tie=="player"
	var radius := pos.distance_to(end)
	var cycle := floori(sim.clock/3.5)
	var choice := posmod(hash([a.uid,cycle]),100)
	var inward: bool = radius>sim.LENGTH*.67 or led
	a.intention = Vector2.ZERO
	if (led and radius<=46) or (not inward and choice>=44):
		if not led:
			a.rethink = .65
		a.switch("eat" if a.hunger>.6 else ("rest" if choice>80 else "idle"))
		return
	# Nunca apontar para dentro do poste. Se a passagem está fechada, experimentar
	# uma rota lateral curta dentro da folga antes de descansar.
	var radial := end.direction_to(pos)
	if radial.is_zero_approx():
		radial = Vector2.RIGHT
	var ring := 38.0 if led else 56.0
	var angle := 0.0 if inward else .8*signf(21.5-choice)
	for offset in [0.0,.55,-.55,1.12,-1.12]:
		var goal := end + radial.rotated(angle+offset)*ring
		var step := (goal-pos).limit_length(32)
		if step.length()<6 or not sim.visible_to(a,pos+step) or not sim.can_move(a,pos+step):
			continue
		var speed: float = minf(a.profile.run_speed,126) if led else a.profile.speed
		a.rethink = .14 if led else .38
		a.intention = step.limit_length(speed*a.rethink)/a.rethink
		a.switch("run" if a.intention.length()>a.profile.speed*1.3 else "walk")
		return
	a.switch("idle")
	a.rethink = .4 if led else .8


static func think(sim, a, _elapsed: float) -> void:
	if a.is_dead or a.row.mounted or a.row.ko > 0 or a.held_by != "" or a.mode in ["attack","grab","hurt","recover"]:
		return
	var pos: Vector2 = a.global_position
	var s: Dictionary = a.profile
	var move := Vector2.ZERO
	var player = sim.world.player
	var hero: Vector2 = player.global_position
	var distance := pos.distance_to(hero)
	a.rethink = (0.14 if distance < 340 else 0.41) * a.courage
	var flee := 0.0
	var threat := Vector2.ZERO
	var target
	var priority := 0.0
	var social := Vector2.ZERO
	var separation := Vector2.ZERO
	var hunger: float = a.hunger
	var aggressive: bool = s.temperament in ["territorial","hostile","hunter"] and not a.row.young
	if a.row.tie != "":
		_tied(sim,a,pos)
		return
	# Acesso à sela, rédeas e montaria após soltar ou desmontar.
	if a.row.trust>=3 and distance<=100:
		a.intention = Vector2.ZERO
		a.switch("eat" if hunger>.62 else "idle")
		return
	var from_home := pos.distance_to(a.home)
	if a.pursuing>=CHASE_LIMIT or (a.pursuing>0 and from_home>380):
		a.pursuing = 0
		a.hunt_rest = 12.0*a.courage
		sim.stats.giveups = int(sim.stats.get("giveups",0))+1
	var ready: bool = a.hunt_rest<=0 and from_home<380 and a.health>a.max_health*.3
	var hunting: bool = ready and not a.row.young and hunger>=HUNT_THRESHOLD and not s.prey.is_empty()
	var sense := 155.0 if aggressive else 86.0
	if not player.dead and not a.protected() and distance < sense + minf(60,player.velocity.length()*.45) and sim.visible_to(a,hero):
		if aggressive and ready and (s.temperament == "hostile" or distance < 85 or a.health < a.max_health):
			target = player
			priority = 1.15
		else:
			flee = maxf(0,1-distance/(sense+58))
			threat = hero
	for b in sim.nearby(pos):
		if a == b or b.is_dead or b.held_by != "":
			continue
		var bp: Vector2 = b.global_position
		var d := pos.distance_to(bp)
		if d > 240:
			continue
		if d < a.radius+b.radius+10:
			separation += bp.direction_to(pos)
		if a.row.type == b.row.type:
			if d > 45 and (a.row.parent == b.uid or s.temperament == "herd"):
				social += pos.direction_to(bp)+b.facing*.25
			continue
		if b.row.type in s.predators and not b.row.young and b.row.ko<=0 and 1.0-d/210.0 > flee and sim.visible_to(a,bp):
			threat = bp
			flee = 1.0-d/210.0
		if hunting and b.row.type in s.prey:
			var score := _prey_score(a,b,d)
			if score > priority and a.facing.dot(pos.direction_to(bp)) > -.6 and sim.visible_to(a,bp):
				target = b
				priority = score
	var fast := false
	a.intention = Vector2.ZERO
	if flee > .1 and (priority < flee or a.health < a.max_health*.3):
		move = threat.direction_to(pos)
		fast = true
	elif target != null:
		a.pursuing = maxf(.001,a.pursuing)
		move = sim.steer(a,target.global_position)
		fast = true
		if pos.distance_to(target.global_position) < sim.reach(a,target):
			a.facing = pos.direction_to(target.global_position)
			if a.cooldown <= 0:
				a.victim = PLAYER if target == player else target.uid
				a.switch("grab" if a.uid == "ancestor" and target != player and target.radius <= 12 else "attack")
				a.cooldown = 2.1 if a.radius > 22 else 1.3
			else:
				a.switch("alert")
			return
	else:
		if a.pursuing>0:
			a.pursuing = 0
			a.hunt_rest = 3.0
		if from_home > 150 and not a.protected():
			move = sim.steer(a,a.home)
		elif hunger > (.22 if a.mode == "eat" else .7) and s.diet == "grazer":
			a.switch("eat")
		elif social != Vector2.ZERO:
			move = social.normalized()
		else:
			var cycle := floori(sim.clock/2.1)
			var roll := posmod(hash([a.uid,cycle]),100)
			if roll < 48:
				move = Vector2.RIGHT.rotated(roll*.72)
			else:
				a.switch("alert" if roll < 68 else ("rest" if roll > 85 else "idle"))
	move = (move+separation*.65).normalized()
	if move != Vector2.ZERO:
		a.switch("run" if fast else "walk")
		a.intention = move * float(s.run_speed if fast else s.speed) * (.75 if a.row.young else 1.0)
