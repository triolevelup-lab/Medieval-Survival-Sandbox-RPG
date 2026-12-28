extends Node2D
# A origem é o pé do objeto ou a soleira.
var kind=""
var tone=Color("74fff5")
var t=0.
var caption=""
var broken=false
var rng=RandomNumberGenerator.new()
const UI=preload("ui.gd")

func init(type,desc="",col=Color("74fff5"),ruin=false):
	kind=type
	caption=desc
	tone=col
	broken=ruin

func _process(delta):
	if kind=="portal":
		t+=delta
		if t>.075:
			t=0
			queue_redraw()

func box(x,y,w,h,col):
	draw_rect(Rect2(x,y,w,h),Color(col))

func poly(corners,col):
	var pts=PackedVector2Array()
	for i in range(0,corners.size(),2):pts.append(Vector2(corners[i],corners[i+1]))
	draw_colored_polygon(pts,Color(col))

func arch():
	var phase=Time.get_ticks_msec()/1000.
	var center=Vector2(0,-56)
	draw_set_transform(center,0,Vector2(.76,1.0))
	for i in 8:draw_circle(Vector2.ZERO,54+i*4,Color(tone,.04))
	draw_circle(Vector2.ZERO,55,Color("263541"))
	for i in 21:
		var a=(i+.02)*TAU/21
		var b=(i+.95)*TAU/21
		var r=Vector2.RIGHT.rotated(a)
		var s=Vector2.RIGHT.rotated(b)
		draw_colored_polygon(PackedVector2Array([r*44,r*55,s*55,s*44]),Color("8a8d87" if i>10 else "535567"))
		draw_line(r*52,s*52,Color("dcb679"),2)
		draw_circle(r*49+s*0,tone.r*2+1,tone)
	draw_circle(Vector2.ZERO,43,tone.darkened(.68))
	for j in 6:
		var a=phase*.86+j
		draw_arc(Vector2.ZERO,10+j*6+sin(a)*2,a,a+4.6,32,Color(tone,j*.13),3)
	draw_arc(Vector2.ZERO,42,0,TAU,64,tone,3)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	for x in [-44,29]:
		box(x,-40,16,40,"36324a")
		box(x+2,-38,12,37,"6d7171")
		box(x-2,-42,20,6,"dcb876")
		box(x+6,-31,4,16,tone)
	for k in 4:
		box(-55+k*3,-3-k*5,110-k*6,6,["463b42","78644f","958575","b7a385"][k])

func plane():
	# Asas partidas, turbinas, fuselagem inclinada e cauda separada.
	draw_set_transform(Vector2(-8,-34),-.31,Vector2.ONE)
	poly([-104,-10,-51,-30,92,-12,114,25,40,22,-112,19],"29393578")
	for d in [-1,1]:
		draw_set_transform(Vector2(-8,-34),-.31,Vector2(1,d))
		poly([-14,9,34,11,-31,87,-52,84,-45,67,-54,59],"3a4647")
		poly([-10,9,31,11,-32,82,-48,82,-40,65,-49,58],"acb0a5")
		poly([12,16,26,16,-32,78,-40,78],"e0d2ad")
		poly([-37,49,-12,49,-21,59,-45,59],"af5030")
		box(-7,29,36,17,"48504f")
		box(-4,30,32,10,"e0d7bb")
		box(25,31,6,12,"233238")
	draw_set_transform(Vector2(-8,-34),-.31,Vector2.ONE)
	poly([-80,-15,60,-24,86,-16,101,-10,102,7,85,18,-50,16,-43,6,-73,5],"334246")
	poly([-69,-15,60,-23,84,-15,100,-9,98,3,84,13,-46,9,-35,3,-60,2],"a9aea0")
	poly([-60,-13,54,-22,81,-15,92,-8,-36,-1],"dfdcc8")
	poly([-55,-3,90,-8,96,-5,-48,3],"c66136")
	for i in 7:
		box(-32+i*12,-12-roundi(i*.66),7,6,"293c46")
		box(-31+i*12,-12-roundi(i*.66),4,2,"9bcac6")
	poly([62,-18,80,-14,89,-9,61,-9],"263940")
	box(71,-17,3,9,"928674")
	poly([-133,11,-107,1,-121,-30,-99,-30,-71,-1,-74,6,-92,11,-83,18,-121,17],"3b4244")
	poly([-123,9,-103,2,-117,-28,-100,-28,-77,0,-82,8],"e2cbab")
	poly([-117,-28,-100,-28,-92,-18,-113,-18],"bd5633")
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	for i in 28:
		box(rng.randi_range(-131,97),rng.randi_range(2,33),rng.randi_range(2,13),4,["59524a","ad9170","895141"][i%3])

func house():
	box(-64,-86,128,89,"3a3035")
	box(-59,-83,118,77,"c09564" if not broken else "766054")
	for x in [-60,-22,16,54]:
		box(x,-73,7,70,"644034")
	box(-16,-48,31,47,"392c33")
	for x in [-45,30]:
		box(x,-50,18,25,"3b2d32")
		box(x+3,-47,12,18,"ffbb61" if not broken else "162029")
		box(x+7,-47,3,20,"523a31")
	for j in 11:
		var x=28+j*5
		box(-x,-153+j*8,x*2,12,"4b3540")
		box(-x+3,-152+j*8,2*x-6,6,["994a40","ab5742","cb6842"][j%3] if not broken else "66505b")
		if broken and j>3:
			box(x-53,-152+j*8,j*3,8,"3e3742")
	box(-34,-156,68,8,"e6a15e" if not broken else "564953")
	if broken:
		for j in 11:box(-53+j*3,-83,7,rng.randi_range(7,46),"406044")

func _draw():
	rng.seed=2942
	draw_set_transform(Vector2(0,-4),0,Vector2(1,.28))
	draw_circle(Vector2.ZERO,79 if kind in ["house","plane"] else 49,Color("15293455"))
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	match kind:
		"portal":arch()
		"plane":plane()
		"house":house()
		"mine":
			for j in 5:
				box(-70+j*8,-54-j*12,140-j*16,55+j*12,["39313f","584957","726071","927e78","b59680"][j])
			box(-37,-57,74,58,"1c192b")
			for x in [-42,31]:
				box(x,-69,12,68,"503630")
				box(x+2,-67,5,66,"996242")
				box(x,-20,11,8,"586268")
			box(-52,-72,104,14,"674032")
			box(-50,-72,100,4,"d89555")
			box(21,-57,8,13,"ffbc57")
			for j in 3:box(-29+j*6,-5-j*6,58-j*12,5,"574452")
		"chest":
			box(-24,-33,48,32,"422734")
			box(-21,-30,42,26,"995233")
			for x in [-19,15]:box(x,-30,5,27,"e5a64e")
			box(-21,-21,42,4,"432c2d")
			box(-5,-22,10,10,"fedb68")
		"guard":
			for x in [-16,5]:box(x,-22,11,22,"493743")
			box(-20,-56,40,42,"2d3d50")
			box(-14,-57,28,38,"568186")
			box(-16,-34,32,6,"bb8743")
			box(-15,-78,30,24,"abbac0")
			box(-17,-67,34,8,"263743")
			box(-8,-66,4,5,"ffda72")
			box(3,-66,4,5,"ffda72")
			box(-4,-86,8,24,"dd8b41")
			box(22,-93,5,90,"654132")
			poly([16,-86,24,-112,33,-86,24,-76],"e0d9ca")
			poly([-30,-48,-2,-48,-2,-23,-16,-14,-30,-23],"da9349")
			poly([-26,-44,-6,-44,-6,-26,-16,-19,-26,-26],"335267")
			box(-18,-42,4,19,"edba58")
			box(-23,-36,14,4,"edba58")
	if caption!="":
		var ypos=-146 if kind=="portal" else (-132 if kind!="chest" else -68)
		draw_rect(Rect2(-87,ypos,174,28),Color("071923d9"))
		draw_string(UI.font(),Vector2(-85,ypos+20),caption,HORIZONTAL_ALIGNMENT_CENTER,170,15,UI.IVORY)

