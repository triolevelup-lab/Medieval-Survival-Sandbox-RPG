extends CharacterBody2D
## Corpo temporário. O registro pertence a Wildlife, inclusive enquanto a cena não existe.
signal health_changed(hp: int, maximum: int)

var manager
var uid: String
var row: Dictionary
var profile: Dictionary
var enemy_name: String
var max_health: int
var health: int:
	get: return int(row.hp)
var is_dead: bool:
	get: return health <= 0
var radius: float
var selected := false
var facing := Vector2.DOWN
var intention := Vector2.ZERO
var mode := "idle"
var phase := 0.0
var rethink := 0.0
var family_time := 0
var hunger := 0.0
var courage := 1.0
var cooldown := 0.0
var pursuing := 0.0
var victim := ""
var held_by := ""
var lift_start := Vector2.ZERO
var impact_done := false
var home: Vector2
var atlas
var page: Texture2D
var region := Rect2()
var origin := Vector2.ZERO
var sockets := {}
var _pose := -1
var _clip := ""
var _pages := {}
var leash := preload("res://scripts/wildlife/tether.gd").new()
var hunt_rest := 0.0


func setup(owner_node, key: String, data: Dictionary, spec: Dictionary) -> void:
	manager = owner_node
	uid = key
	row = data
	profile = spec
	enemy_name = ("Filhote · " if row.young else "") + str(profile.display_name)
	max_health = manager.max_hp(profile, row.young)
	radius = maxf(2, profile.radius * (0.65 if row.young else 1.0))
	position = Vector2(row.x, row.y)
	home = position
	courage = 0.8 + posmod(uid.hash(), 41) * 0.01
	hunger = row.get("hunger",posmod(uid.hash(),90)*.01)
	rethink = posmod(uid.hash(), 220) / 1000.0
	motion_mode = MOTION_MODE_FLOATING
	collision_layer = 16
	collision_mask = 17 if profile.can_fly else 25
	var hit := CollisionShape2D.new()
	hit.shape = CircleShape2D.new()
	hit.shape.radius = radius
	add_child(hit)
	atlas = load("res://assets/wildlife/"+row.type+("_young" if row.young else "")+".tres")
	if row.ko > 0:
		mode = "down"
		phase = 1.0
	pose()


func set_selected(value: bool) -> void:
	selected = value
	queue_redraw()


func take_damage(amount: int, attacker: Node = null) -> void:
	if not is_dead and amount > 0:
		manager.damage(self, amount, attacker)


func protected() -> bool:
	return row.tie != "" or row.trust >= 3 or row.mounted


func switch(next: String) -> void:
	if next == mode:
		return
	mode = next
	if next not in ["walk","trot","run","gallop"] or _clip not in ["walk","trot","run","gallop"]:
		phase = 0
	impact_done = false


func pose() -> void:
	var clip := mode if atlas.animations.has(mode) else "idle"
	var seq: Array = atlas.animations[clip]
	var direction := posmod(roundi(atan2(facing.x, facing.y) * 4.0 / PI), 8)
	var idx: int = seq[0] + direction * seq[1] + mini(int(phase*seq[1]), seq[1]-1)
	if _pose == idx:
		return
	if _clip != clip:
		_pages.clear()
		_clip = clip
	_pose = idx
	var at: int = idx * atlas.stride
	var table: PackedInt32Array = atlas.frames
	var slot := table[at]
	if not _pages.has(slot):
		_pages[slot] = manager.texture(atlas.pages[slot])
	page = _pages[slot]
	region = Rect2(table[at+1], table[at+2], table[at+3], table[at+4])
	origin = Vector2(table[at+5], table[at+6]) * 0.5
	at += 7
	for socket in atlas.sockets:
		sockets[socket] = Vector2(table[at],table[at+1]) * 0.5
		at += 3
	queue_redraw()


func tick(delta: float) -> void:
	if held_by != "":
		return
	cooldown = maxf(0,cooldown-delta)
	row.calm = maxf(0,row.calm-delta)
	rethink -= delta
	manager.Behavior.metabolism(self,delta)
	var seq: Array = atlas.animations.get(mode, atlas.animations.idle)
	phase += delta * float(seq[2])/seq[1]
	if is_dead:
		phase = minf(1,phase)
	elif row.ko > 0:
		phase = minf(1,phase)
		row.ko = maxf(0, row.ko-delta)
		if row.ko <= 0:
			switch("recover")
			manager.remember(self)
	elif mode in ["attack","grab"]:
		if not impact_done and int(phase*seq[1]) >= int(seq[3]):
			impact_done = true
			manager.hit(self)
		if mode == "grab":
			pose()
			manager.carry(self)
		if phase >= 1:
			manager.cancel(self)
			switch("idle")
			rethink = 0
	elif mode in ["hurt","recover"]:
		if phase >= 1:
			switch("idle")
			rethink = 0
	else:
		phase = fmod(phase,1.0)
		if mode == "eat":
			hunger = maxf(0, hunger-delta*.27)
		if not row.mounted and not intention.is_zero_approx():
			walk(intention,delta)
	pose()


func walk(desired: Vector2,delta: float) -> void:
	if is_dead or row.ko > 0 or held_by != "":
		return
	var dir := desired.normalized()
	var motion := desired*delta
	# O índice lógico também vale para peças sem StaticBody na cena.
	# Cada subpasso curto testa o piso, a corda e depois o corpo varrido.
	var count := clampi(ceili(motion.length()/4.0),1,32)
	var step := motion.limit_length(128)/count
	var start := global_position
	for i in count:
		var attempt := step
		if row.tie != "":
			attempt = leash.constrain(self,step,false,dir)
		if attempt.is_zero_approx() or not manager.traversable(self,attempt):
			break
		var hit := move_and_collide(attempt,false,.04)
		if hit != null:
			break
	velocity = (global_position-start)/maxf(delta,.00001)
	if velocity.length_squared() < .01:
		intention = Vector2.ZERO
		rethink = maxf(rethink,.22)
	elif row.tie != "":
		facing = dir
	else:
		facing = velocity.normalized()
	if row.tie != "":
		leash.refresh(self)


func _draw() -> void:
	if page == null:
		return
	if row.tie != "":
		leash.draw(self)
	if selected:
		draw_arc(Vector2.ZERO,radius+4,0,TAU,20,Color.GOLD,1.5)
	if held_by == "":
		draw_set_transform(Vector2.ZERO,0,Vector2(1.5,0.62))
		draw_circle(Vector2.ZERO,radius,Color(0.08,0.04,0.06,.26))
		draw_set_transform(Vector2.ZERO)
	draw_texture_rect_region(page,Rect2(origin,region.size*.5),region)
	if row.saddle or row.reins:
		preload("res://scripts/wildlife/rider.gd").tack(self)
	if row.mounted:
		_rider()
	if selected or health < max_health:
		var y := minf(origin.y-5.0, sockets.rider.y-36.0) if row.mounted else origin.y-5.0
		draw_rect(Rect2(-12,y,24,3),Color("38232e"))
		draw_rect(Rect2(-11,y+1,22.0*health/max_health,1),Color("ec9259"))

# Recorte superior da pose real, preservando o encaixe da armadura e o balanço da sela.
func _rider() -> void:
	preload("res://scripts/wildlife/rider.gd").draw(self)
