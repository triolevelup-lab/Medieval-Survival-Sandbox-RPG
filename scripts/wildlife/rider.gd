extends Node2D
## Somente a apresentação. Os pés, colisão e a gravação são controlados por Wildlife.
## A cintura fica na linha 88 do quadro original. Abaixo dela desenhamos calça,
## dobra do joelho e bota em pixel art própria. O tronco usa a roupa real do jogador.
const DURATION := .44
const COLORS := {
	"x": Color("141321"), "d": Color("212c4b"), "b": Color("314977"),
	"h": Color("506da1"), "s": Color("52362c"), "l": Color("855036"),
	"g": Color("d9a459"), "w": Color("fff1bc"),
	"r": Color("922e31"), "m": Color("541e2c"), "t": Color("ebaf78")
}
const SIDE := [
	".xxxxx........",
	"xbbbddxx......",
	"xbhhbbddxx....",
	"xbbhhbbbdxx...",
	".xdbbbhhbbx...",
	"..xxddbbbdx...",
	"....xxxbbdx...",
	".....xdhdx....",
	".....xxxxxx...",
	"....xllglsx...",
	"....xlswsx....",
	"....xlsssx....",
	"...xxlssx.....",
	"...xllssxx....",
	"...xlsllslxx..",
	"...xsssssllx..",
	"...xxxxxxxxx..",
]
const FRONT := [
	"xxxxxx.......",
	"xbbbdxx......",
	"xbhhbbxx.....",
	"xdbbhbbxx....",
	".xdbbhbbxx...",
	"..xdbbhbdx...",
	"...xxdbbdx...",
	".....xbhdx...",
	".....xxxxxx..",
	".....xlggsx..",
	".....xlswlx..",
	".....xlsssx..",
	".....xslssx..",
	".....xllssx..",
	".....xlllsx..",
	".....xssssxx.",
	".....xxxxxxx.",
]
const SADDLE := [
	"..xx...........xxx...",
	".xglx.........xlglx..",
	".xllxxxxxxxxxxllslx..",
	".xsllggggggglllssxx..",
	"xmsllllllllllsssssxx.",
	"xrmsglllllllgsssmrrx.",
	"xrrmsssslsssssmmrrgx.",
	"xgrrmmmglgmrrrrrgmmx.",
	".xmgggrlglrgggggmmx..",
	"..xmmmrlslrmmmmmmx...",
	"...xxxxlsxxxxxxxx....",
	"......xlslx..........",
	"......xgggx..........",
	"......x...x..........",
	"......xgggx..........",
]
const POMMEL := [
	"..xxxxxxxxxxxxxx..",
	".xgllllllllllllgx.",
	"xslsssssssssssslsx",
	"xmggggggggggggggmx",
	"xrxmrsssssssrmxrrx",
	"xgxrglllllllgxgrgx",
	"xsxxxxxxxxxxxxxxsx",
	"xx..............xx",
]
const ARM := [
	".xxx..........",
	"xtlsx.........",
	"xtlsx......xx.",
	"xllsx.....xttx",
	"xllsx..xxgtlsx",
	"xgllxxxlltssx.",
	"xllsllgssxxx..",
	".xllssxxx.....",
	"..xxxx........",
]
const SPRITES := [SIDE, FRONT, SADDLE, POMMEL, ARM]
static var _sprites := {}

var _horse
var _start: Vector2
var _mounting: bool
var _elapsed := 0.0


static func _sprite(id: int, mirrored := false) -> Texture2D:
	var key := 2 * id + int(mirrored)
	if not _sprites.has(key):
		var rows: Array = SPRITES[id]
		var img := Image.create(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
		for y in rows.size():
			for x in rows[y].length():
				var ink: String = rows[y][x]
				if COLORS.has(ink):
					img.set_pixel(x, y, COLORS[ink])
		if mirrored:
			img.flip_x()
		_sprites[key] = ImageTexture.create_from_image(img)
	return _sprites[key]


## Os arreios de perfil têm estribo. De frente, apenas as abas aparecem
## dos lados do pescoço. A correia liga a embocadura à mão ou à sela vazia.
static func tack(a) -> void:
	var center: Vector2 = a.sockets.saddle.round()
	var f: Vector2 = a.facing
	var side := absf(f.x) > .4
	if a.row.saddle:
		if side:
			a.draw_texture(_sprite(2, f.x < 0), center - Vector2(10, 3))
		else:
			var saddle := _sprite(3)
			if f.y > 0:
				for x in [0, 15]:
					var slice := Rect2(x, 0, 3, 8)
					a.draw_texture_rect_region(saddle, Rect2(center + Vector2(x - 9, 0), slice.size), slice)
			else:
				a.draw_texture(saddle, center - Vector2(9, 2))
	if not a.row.reins:
		return
	var mouth: Vector2 = a.sockets.mouth
	for sign_x in [-1, 1]:
		if side and sign_x * f.x < 0:
			continue
		var bit := mouth + Vector2(-3 * sign_x if side else 4 * sign_x, -2)
		var hand := center + Vector2(sign_x * (9 if side else 7), -6 if a.row.mounted else 1)
		var bend := bit.lerp(hand, .56) + Vector2(0 if side else 3 * sign_x, 3)
		a.draw_polyline(PackedVector2Array([bit, bend, hand]), Color("3a201c"), 1.5)
		a.draw_rect(Rect2(bit.round() - Vector2.ONE, Vector2(2, 2)), Color("e8b755"))


static func _body(canvas: Node2D, p, direction: Vector2, hip: Vector2, seated: bool) -> void:
	var view := "right" if direction.x > 0 else "left"
	if absf(direction.x) < .4:
		view = "down" if direction.y > 0 else "up"
	var anim := StringName("idle_" + view)
	var region := Rect2(0, 0, 176, 90 if seated else 152)
	var body: AnimatedSprite2D = p.sprite
	var armor: AnimatedSprite2D = body.get_node("ArmorLayer")
	for layer in ([armor, body] if armor.show_behind_parent else [body, armor]):
		var frames: SpriteFrames = layer.sprite_frames
		if frames == null or (layer == armor and not layer.visible) or not frames.has_animation(anim):
			continue
		var frame := mini(body.frame, frames.get_frame_count(anim) - 1)
		var tex := frames.get_frame_texture(anim, frame)
		var offset: Vector2 = armor.position * .5 if layer == armor else Vector2.ZERO
		canvas.draw_texture_rect_region(tex, Rect2(hip - Vector2(44, 44) + offset, region.size * .5), region)


static func _seated(canvas: Node2D, a, hip: Vector2, swing := 0.0) -> void:
	var f: Vector2 = a.facing
	var side := absf(f.x) > .4
	var diagonal := side and absf(f.y) > .4
	var p = a.manager.world.player
	var moving: bool = a.mode in ["walk", "trot", "gallop", "run"]
	var bounce := 0.0
	if moving:
		# O quadril segue o encaixe. Joelhos e tronco absorvem a passada um pouco depois.
		bounce = sin(a.phase * TAU - .6) * (1.1 if a.mode == "gallop" else .6)
	for sign_x in [-1, 1]:
		if side and sign_x * f.x < 0:
			continue
		var leg := _sprite(0 if side else 1, sign_x < 0)
		var lateral := -3.0 if side else 1.0
		if diagonal:
			lateral += 2.0 * signf(f.y)
		var x: float = lateral if sign_x == 1 else -lateral - leg.get_width()
		var y := -1.0 + bounce + swing * 5.0
		canvas.draw_texture(leg, hip + Vector2(x, y).round())
	var lean := Vector2(signf(f.x) * (bounce + swing * 2.0), -bounce * .5).round()
	_body(canvas, p, f, hip + lean, true)
	if side:
		var grip := _sprite(4, f.x < 0)
		canvas.draw_texture(grip, hip + lean + Vector2(-11 if f.x < 0 else -3, -10))


static func draw(a) -> void:
	var p = a.manager.world.player
	if not p.has_node("RiderTransition"):
		_seated(a, a, a.sockets.rider.round())


## Após uma operação confirmada. Não é chamado ao reabrir montado, morrer ou reverter.
static func transition(a, foot_position: Vector2, mounting: bool) -> void:
	var p = a.manager.world.player
	var old = p.get_node_or_null("RiderTransition")
	if old != null:
		old._finish()
	var visual = new()
	visual.name = "RiderTransition"
	visual._horse = a
	visual._start = foot_position
	visual._mounting = mounting
	visual.z_index = 1
	p.add_child(visual)
	p.sprite.hide()
	a.queue_redraw()


func _process(delta: float) -> void:
	var p = get_parent()
	_elapsed += delta
	if _elapsed >= DURATION or not is_instance_valid(_horse) or _horse.is_queued_for_deletion() \
			or p.dead or p.is_in_water() or p.working or p.harvesting or p._attacking \
			or _horse.row.mounted != _mounting:
		_finish()
		return
	queue_redraw()


func _finish() -> void:
	var p = get_parent()
	if p.wildlife.mount == "":
		p.sprite.show()
	if is_instance_valid(_horse):
		_horse.queue_redraw()
	p.remove_child(self)
	queue_free()


func _draw() -> void:
	if not is_instance_valid(_horse):
		return
	var p = get_parent()
	var t := _elapsed / DURATION if _mounting else 1.0 - _elapsed / DURATION
	var ground := to_local(_start if _mounting else p.global_position) - Vector2(0, 18)
	var seat := to_local(_horse.to_global(_horse.sockets.rider))
	# Agacha, impulsiona o corpo, passa a perna e acomoda o peso ao pousar.
	var dip := sin(PI * clampf(t / .24, 0, 1))
	var lift := sin(PI * smoothstep(.12, .96, t))
	var hip := ground.lerp(seat, smoothstep(.08, .93, t))
	hip.y += 2.0 * dip - 7.0 * lift
	if t < .36:
		_body(self, p, ground.direction_to(seat), hip.round(), false)
	else:
		_seated(self, _horse, hip.round(), lift)
