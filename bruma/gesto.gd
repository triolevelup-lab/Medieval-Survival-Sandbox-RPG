extends Node2D
## A camada acompanha o quadro do corpo, sem um segundo relógio.
## Uma única referência à última folha usada evita recarregar a cada golpe.
const Mat = preload("res://bruma/materiais.gd")
const Book = preload("res://bruma/grimorio.gd")
const Icon = preload("res://bruma/miniatura.gd")
const INK := Color("241c2c")
const GLINT := Color("fff6de")
const AXE := 1
const PICK := 11
const HAMMER := 12
const SHEETS := {
	0: "res://assets/equipment/player01/player01_sword_frames.tres",
	AXE: "res://assets/tools/player01/player01_axe_frames.tres",
	PICK: "res://assets/tools/player01/player01_pickaxe_frames.tres",
	HAMMER: "res://assets/tools/player01/player01_hammer_frames.tres",
}

# Centro da pega medido na camada da espada de player01, relativo ao centro
# de cada quadro de 176 × 152. As outras armas seguem a mesma mão.
# Os pontos de apoio da mão oposta ficam em escudo.gd.
const GRIP := {
	"idle_down":[Vector2(-13,16),Vector2(-14,15),Vector2(-13,16),Vector2(-13,16)],
	"idle_up":[Vector2(15,12),Vector2(16,11),Vector2(15,12),Vector2(15,12)],
	"idle_left":[Vector2(-6,6),Vector2(-6,5),Vector2(-6,6),Vector2(-5,4)],
	"idle_right":[Vector2(1,20),Vector2(1,20),Vector2(1,20),Vector2(0,20)],
	"walk_down":[Vector2(-15,22),Vector2(-14,13),Vector2(-15,14),Vector2(-15,21),Vector2(-12,20),Vector2(-12,23)],
	"walk_up":[Vector2(16,5),Vector2(16,18),Vector2(15,15),Vector2(16,5),Vector2(14,-4),Vector2(14,-6)],
	"walk_left":[Vector2(-16,3),Vector2(11,4),Vector2(7,4),Vector2(-16,3),Vector2(-20,0),Vector2(-24,0)],
	"walk_right":[Vector2(12,21),Vector2(-7,21),Vector2(-3,21),Vector2(12,20),Vector2(20,14),Vector2(24,14)],
	"run_down":[Vector2(-15,21),Vector2(-12,17),Vector2(-12,19),Vector2(-15,20),Vector2(-13,12),Vector2(-13,15)],
	"run_up":[Vector2(20,-26),Vector2(13,-1),Vector2(13,0),Vector2(19,-26),Vector2(13,-32),Vector2(14,-30)],
	"run_left":[Vector2(-36,-8),Vector2(-19,-2),Vector2(-19,-1),Vector2(-36,-7),Vector2(-36,-14),Vector2(-37,-12)],
	"run_right":[Vector2(35,11),Vector2(14,15),Vector2(15,16),Vector2(35,9),Vector2(36,1),Vector2(37,2)],
	"attack_down":[Vector2(-18,14),Vector2(-27,-12),Vector2(-32,-21),Vector2(2,19),Vector2(-15,19)],
	"attack_right":[Vector2(19,12),Vector2(-5,7),Vector2(10,-7),Vector2(34,-2),Vector2(22,12)],
	"attack_up":[Vector2(19,-10),Vector2(27,-7),Vector2(33,-31),Vector2(-7,-21),Vector2(17,-9)],
	"attack_left":[Vector2(-19,-9),Vector2(2,-20),Vector2(-8,-45),Vector2(-33,-1),Vector2(-22,-5)]
}
var kind := -1
var _gem: Color
var _timber: Color
var _metal: Color
var _sheet: SpriteFrames
var _finish: ShaderMaterial
var _tinted := false
var _grip: Vector2
var _aim: Vector2

func _init():
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func prepare(what: String, equipment: String, classic: bool) -> String:
	var gear := Book.number(equipment) % 12 if Book.equipment(equipment) else -1
	match what:
		"harvest_axe": kind = AXE
		"harvest_pickaxe": kind = PICK
		"build": kind = HAMMER
		"attack": kind = gear if gear >= 0 and gear <= 5 else -1
		_: kind = -1
	visible = kind >= 0
	if not visible:
		_sheet = null
		material = null
		return "attack"
	var crafted := gear == kind
	_tinted = classic and crafted and kind in SHEETS
	_gem = Color(Icon.SPELLS[Book.number(equipment)/144]) if crafted else Color("e2ba77")
	_timber = Mat.color(Mat.finish(equipment)) if crafted else Color("a87344")
	_metal = Mat.color(Mat.head(equipment)) if crafted else Color("8798ac")
	material = null
	if classic and kind in SHEETS:
		if not _sheet or _sheet.resource_path != SHEETS[kind]:
			_sheet = load(SHEETS[kind])
		if crafted:
			if not _finish:
				_finish = ShaderMaterial.new()
				_finish.shader = preload("res://bruma/acabamento.gdshader")
			_finish.set_shader_parameter("cabo", _timber)
			_finish.set_shader_parameter("gume", _metal)
			material = _finish
	else:
		_sheet = null
	queue_redraw()
	return "harvest_axe" if kind == AXE else what

func sync(body: AnimatedSprite2D, active: bool):
	visible = active and kind >= 0
	if not visible: return
	var atlas_pose := _sheet and _sheet.has_animation(body.animation)
	# Em repouso o machado é desenhado com sua cor final pelo próprio nó.
	# O shader remapeia só a paleta do atlas durante a machadada.
	var use_shader: bool = atlas_pose and _tinted
	if use_shader != (material != null):
		material = _finish if use_shader else null
	var dir := String(body.animation).get_slice("_",1)
	show_behind_parent = not atlas_pose and dir in ["up","left"]
	queue_redraw()

func follow(grip: Vector2, aim: Vector2, behind: bool) -> void:
	_grip = grip.round()
	_aim = aim.normalized()
	show_behind_parent = behind
	queue_redraw()

func _draw():
	var body := get_parent() as AnimatedSprite2D
	if body:
		if kind in SHEETS and _sheet and _sheet.has_animation(body.animation):
			var tex := _sheet.get_frame_texture(body.animation,body.frame)
			draw_texture(tex,body.offset - tex.get_size() * .5)
			return
		if not GRIP.has(body.animation):
			return
		_grip = body.offset + GRIP[body.animation][body.frame]
		var name_parts := String(body.animation).split("_")
		var side := -1. if name_parts[1] in ["left","down"] else 1.
		var forward := Vector2(side,0)
		if body.animation == &"attack_down": forward = Vector2(.35,.94)
		elif body.animation == &"attack_up": forward = Vector2(-.35,-.94)
		if name_parts[0] != "attack":
			_aim = Vector2(side*.7,-.71)
		else:
			_aim = [Vector2(side*.6,-.8),Vector2(-side*.45,-.9),Vector2(-side*.28,-.96),forward,forward.rotated(-side*.36)][body.frame]
	_draw_weapon()

func _bar(a: Vector2, b: Vector2, width: int, c: Color):
	draw_line(a.round(), b.round(), INK, width+2)
	draw_line(a.round(), b.round(), c, width)
	if width >= 3:
		draw_line((a-Vector2.ONE).round(),(b-Vector2.ONE).round(),c.lightened(.45),1)

func _riveted(p: Vector2, size: int, c: Color):
	p = p.round()
	for i in range(-size,size+1):
		var w := size - absi(i)
		draw_rect(Rect2(p.x-w,p.y+i,2*w+1,1),INK)
		if w > 0:
			draw_rect(Rect2(p.x-w+1,p.y+i,2*w-1,1),c if i < 0 else c.darkened(.28))
	draw_rect(Rect2(p.x-1,p.y-1,2,1),GLINT)

func _edge(base: Vector2, axis: Vector2, length: int, width: int):
	var cross := axis.orthogonal()
	var last := base + axis * length
	var a := (base+cross*width).round()
	var b := (base-cross*width).round()
	var top := (last+axis*2.).round()
	var m := (base+axis*2.).round()
	draw_colored_polygon(PackedVector2Array([a,b,top]),INK)
	draw_colored_polygon(PackedVector2Array([(a-cross).round(),m,last.round()]),_metal.lightened(.32))
	draw_colored_polygon(PackedVector2Array([m,(b+cross).round(),last.round()]),_metal.darkened(.2))

func _draw_weapon():
	var normal := _aim.orthogonal()
	var h := _grip + _aim * 24
	match kind:
		2: # Arco recurvo e corda
			var bow := PackedVector2Array()
			for i in range(-4,5):
				bow.append((_grip + normal * (i*6) - _aim * (i*i*.68)).round())
			draw_line(bow[0],bow[8],GLINT,1)
			draw_polyline(bow,INK,5)
			draw_polyline(bow,_timber,3)
			draw_polyline(bow,_timber.lightened(.48),1)
			_bar(_grip-normal*5,_grip+normal*5,3,_metal)
			for tip in [bow[0],bow[8]]: _riveted(tip,3,_metal)
		3: # Cajado
			_bar(_grip-19*_aim,h,3,_timber)
			_riveted(_grip-19*_aim,3,_metal)
			draw_circle(h,8,INK)
			draw_circle(h,7,_metal)
			draw_circle(h,6,_metal.darkened(.38))
			for k in [-1.,1.]:
				_bar(h-7*_aim,h+normal*7*k + _aim*3,2,_metal)
			_riveted(h,6,_gem)
		1,11,12: # Ferramentas no corpo de roupa personalizada
			_bar(_grip-6*_aim,h,3,_timber)
			if kind == PICK:
				var arc := PackedVector2Array([h-normal*16-_aim*5,h-normal*6,h+normal*6,h+normal*16-_aim*5])
				draw_polyline(arc,INK,6)
				draw_polyline(arc,_metal,4)
				draw_polyline(arc,_metal.lightened(.45),1)
			elif kind == HAMMER:
				_bar(h-normal*8,h+normal*8,8,_metal)
			else:
				_bar(h-normal*6,h+normal*6,6,_metal)
				var edge := h+normal*10
				for i in range(6):
					var q := edge + normal * (i-5)
					var w := 4+i
					draw_line(q-_aim*w,q+_aim*w,INK,3)
					draw_line(q-_aim*(w-1),q+_aim*(w-1),_metal,2)
				draw_line(edge-9*_aim,edge+9*_aim,_metal.lightened(.56),2)
			_riveted(h,3,_gem)
		0,4,5: # Espada, lança e adaga
			var base := h if kind == 4 else _grip+_aim*6
			var tail := _grip-_aim*(16 if kind==4 else 7)
			_bar(tail,base,3,_timber)
			_riveted(tail,3,_metal)
			if kind == 4:
				_edge(base,_aim,17,5)
				_bar(base-3*_aim,base-5*_aim+normal*9,2,_gem)
			else:
				var tip := base+_aim*(22 if kind==0 else 10)
				_bar(base,tip,5,_metal)
				_edge(tip,_aim,5,4)
				_bar(base-normal*7,base+normal*7,3,_timber)
			_riveted(base,3,_gem)
