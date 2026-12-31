extends Node2D
## Braço esquerdo. A guarda só anima a peça. O anfitrião arbitra a defesa.
const Mat = preload("res://bruma/materiais.gd")
const Book = preload("res://bruma/grimorio.gd")
const Icon = preload("res://bruma/miniatura.gd")
const INK := Color("241c2c")
const GLINT := Color("ffefd4")
const GUARD := [Vector2(9,-57),Vector2(22,-62),Vector2(-18,-69),Vector2(-17,-48)]

# Centros da mão de apoio no player01, em pixels relativos aos pés.
# As mãos não oscilam juntas. Espelhar a camada da espada deixaria o
# escudo solto atrás do punho durante a corrida e o ataque de perfil.
const SUPPORT := {
	"idle_down":[Vector2(15,-40),Vector2(14,-41),Vector2(15,-40),Vector2(15,-40)],
	"idle_up":[Vector2(-14,-43),Vector2(-14,-44),Vector2(-14,-43),Vector2(-14,-43)],
	"idle_right":[Vector2(9,-39),Vector2(9,-40),Vector2(9,-39),Vector2(9,-39)],
	"idle_left":[Vector2(-6,-34),Vector2(-6,-35),Vector2(-6,-34),Vector2(-6,-34)],
	"walk_down":[Vector2(13,-35),Vector2(14,-33),Vector2(15,-38),Vector2(13,-35),Vector2(15,-44),Vector2(14,-44)],
	"walk_up":[Vector2(-14,-48),Vector2(-14,-58),Vector2(-15,-60),Vector2(-14,-48),Vector2(-14,-34),Vector2(-14,-36)],
	"walk_right":[Vector2(12,-39),Vector2(22,-53),Vector2(26,-53),Vector2(12,-39),Vector2(-3,-42),Vector2(-4,-42)],
	"walk_left":[Vector2(-12,-33),Vector2(-5,-40),Vector2(-4,-40),Vector2(-12,-33),Vector2(9,-31),Vector2(5,-31)],
	"run_down":[Vector2(12,-36),Vector2(16,-40),Vector2(15,-39),Vector2(12,-36),Vector2(15,-38),Vector2(14,-38)],
	"run_up":[Vector2(-13,-69),Vector2(-14,-85),Vector2(-15,-82),Vector2(-13,-69),Vector2(-16,-54),Vector2(-16,-53)],
	"run_right":[Vector2(36,-63),Vector2(36,-71),Vector2(36,-70),Vector2(36,-63),Vector2(2,-64),Vector2(3,-64)],
	"run_left":[Vector2(-38,-49),Vector2(-35,-55),Vector2(-36,-52),Vector2(-38,-49),Vector2(-14,-39),Vector2(-16,-42)],
	"attack_down":[Vector2(17,-41),Vector2(0,-41),Vector2(14,-41),Vector2(25,-49),Vector2(21,-43)],
	"attack_right":[Vector2(21,-64),Vector2(27,-57),Vector2(24,-63),Vector2(24,-58),Vector2(19,-65)],
	"attack_up":[Vector2(-17,-62),Vector2(-10,-62),Vector2(-14,-62),Vector2(-27,-55),Vector2(-19,-61)],
	"attack_left":[Vector2(-21,-45),Vector2(-28,-57),Vector2(-24,-48),Vector2(-8,-38),Vector2(-18,-43)]
}
var item := ""
var guarding := false
var lift := 0.
var _round := false
var _wood: Color
var _metal: Color
var _gem: Color
var _side := false
var _strap := Vector2.ZERO

func equip(id: String, defend: bool):
	guarding = defend
	if id == item: return
	item = id
	if not Book.equipment(item) or Book.number(item) % 12 not in [6,7]:
		item = ""
		lift = 0.
		visible = false
		return
	_round = Book.number(item) % 12 == 7
	_wood = Mat.color(Mat.finish(item))
	_metal = Mat.color(Mat.head(item))
	_gem = Color(Icon.SPELLS[Book.number(item) / 144])
	queue_redraw()

func pose(delta: float, angle: float, body: AnimatedSprite2D, height: float, moving: float, phase: float):
	lift = move_toward(lift,1. if guarding else 0.,delta * 8.)
	var dir := posmod(roundi(angle / (PI / 2)),4)
	var hand := Vector2.ZERO
	var slung := false
	var raise: Vector2 = GUARD[dir]
	if body:
		# Machadada, picareta e martelo usam as duas mãos. Nesses quadros
		# o escudo viaja às costas com o tronco, sem flutuar no ar.
		slung = not guarding and not SUPPORT.has(body.animation)
		if slung:
			hand = [Vector2(0,-54),Vector2(-10,-62),Vector2(0,-62),Vector2(10,-62)][dir]
		else:
			var positions: Array = SUPPORT.get(body.animation, SUPPORT["idle_"+["down","right","up","left"][dir]])
			hand = positions[body.frame % positions.size()]
	else:
		hand = [Vector2(12,-34),Vector2(6,-36),Vector2(-12,-34),Vector2(-6,-36)][dir]
		hand.x += sin(angle) * sin(phase) * moving * 9.
		hand.y *= height
		raise *= height * .78
	var side := dir in [1,3]
	if side != _side:
		_side = side
		queue_redraw()
	show_behind_parent = (dir != 2) if slung else (dir in [1,2])
	position = hand.lerp(raise, smoothstep(0.,1.,lift)).round()
	# Presilha do antebraço. De perfil, a madeira fica adiante da mão
	# durante a defesa. A correia mantém a peça ligada ao braço.
	var strap := Vector2.ZERO
	if side and lift > 0.:
		var elbow := Vector2(0,-57 if dir == 1 else -41)
		if not body: elbow.y = -34. * height
		strap = (hand.lerp(elbow,smoothstep(0.,1.,lift))-position).round()
	if _strap != strap:
		_strap = strap
		queue_redraw()

func _draw():
	if item == "": return
	if not _strap.is_zero_approx():
		draw_line(_strap,Vector2.ZERO,INK,8)
		draw_line(_strap,Vector2.ZERO,Color("714735"),6)
		draw_line(_strap-Vector2.DOWN,Vector2.UP,Color("ca895a"),2)
		draw_circle(_strap*.64,3,_metal.darkened(.35))
		draw_circle(_strap*.64-Vector2.ONE,1.5,_metal.lightened(.38))
	# Escudo pontudo e broquel circular, madeira no centro, rebordo do minério.
	var h := 12 if _round else 17
	var width := 6 if _side else (12 if _round else 14)
	for y in range(-h,h+1):
		var u := float(y)/h
		var ratio := sqrt(1.-u*u) if _round else minf(1.,minf(1.1-2.*(-u-.7),1.15-u))
		var w := maxi(1,roundi(ratio*width))
		draw_rect(Rect2(-w-1,y,2*w+3,1),INK)
		if absi(y)==h: continue
		draw_rect(Rect2(-w,y,w,1),_metal.lightened(.22))
		draw_rect(Rect2(0,y,w+1,1),_metal.darkened(.12))
		if w<5 or y<4-h or y>h-4: continue
		var rim := 2 if _side else 3
		draw_rect(Rect2(rim-w,y,2*(w-rim)+1,1),_wood.darkened(.42))
		for x in range(rim+1-w,w-rim):
			var k := posmod(x,5)
			if k == 0: continue
			var c := _wood.lightened(.22) if k == 1 else _wood
			if absf(y-((x+7)%5))<2. and absi(x)>5: c = c.darkened(.15)
			draw_rect(Rect2(x,y,1,1),c if x<0 else c.darkened(.12))
		draw_rect(Rect2(-w,y,1,1),GLINT)
	for x in [-width+1,width-1]:
		draw_rect(Rect2(x-1,-4,2,2),GLINT)
	draw_rect(Rect2(-1,2-h,2,2),GLINT)
	var r := 5 if _side else 6
	draw_circle(Vector2(0,-2),r,INK)
	draw_circle(Vector2(0,-2),r-1,_metal)
	for y in range(3-r,r-2):
		var w := r-2-absi(y)
		draw_rect(Rect2(-w,y-2,w*2+1,1),_gem if y<0 else _gem.darkened(.28))
	draw_rect(Rect2(-1,-4,2,1),GLINT)
