extends RefCounted
## Percepção local, pontuação de perigo/fome/grupo e preparação do ataque.
const PLAYER := "@player"


static func think(sim, a, elapsed: float) -> void:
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
	var aggressive: bool = s.temperament in ["territorial", "hostile","hunter"] and not a.row.young
	if a.row.tie != "":
		var end: Vector2 = sim.anchor(a.row)
		if pos.distance_to(end) > sim.LENGTH*.45:
			move = sim.steer(a,end)
		else:
			a.switch("idle")
		a.intention = move * minf(s.run_speed,112)
		if move != Vector2.ZERO:
			a.switch("walk")
		return
	var sense := 155.0 if aggressive else 86.0
	if not player.dead and not a.protected() and distance < sense + minf(60,player.velocity.length()*.45) and sim.visible_to(a,hero):
		if aggressive and (s.temperament == "hostile" or distance < 85 or a.health < a.max_health):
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
		if b.row.type in s.predators and 1.0-d/210.0 > flee and sim.visible_to(a,bp):
			threat = bp
			flee = 1.0-d/210.0
		if b.row.type in s.prey and not a.row.young and hunger > .38 and not b.protected():
			var score: float = hunger*1.4 - d/320 - 0.3*b.health/a.max_health
			if score > priority and a.facing.dot(pos.direction_to(bp)) > -.6 and sim.visible_to(a,bp):
				target = b
				priority = score
	var fast := false
	a.intention = Vector2.ZERO
	if flee > .1 and (priority < flee or a.health < a.max_health*.3):
		move = threat.direction_to(pos)
		fast = true
	elif target != null and a.pursuing < 6.0 and pos.distance_to(a.home) < 400:
		a.pursuing += a.rethink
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
		a.pursuing = maxf(0,a.pursuing-elapsed*2)
		if pos.distance_to(a.home) > 150 and not a.protected():
			move = sim.steer(a,a.home)
		elif social != Vector2.ZERO:
			move = social.normalized()
		elif hunger > (.22 if a.mode == "eat" else .7) and s.diet == "grazer":
			a.switch("eat")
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
