extends RefCounted
## Um espigão de lajes fraturadas. A trilha entra sob duas camadas
## de rocha. A cobertura acompanha a vegetação ou a neve do bioma.
var canvas: Node2D
var dice := RandomNumberGenerator.new()
var slate: Color
var grass: Color
var soil: Color

func shape(points: Array, color: Color):
	var path := PackedVector2Array()
	for i in range(0,points.size(),2):
		path.append(Vector2(points[i],points[i+1]))
	canvas.draw_colored_polygon(path,color)

func dash(x, y, w, h, c):
	canvas.draw_rect(Rect2(x,y,w,h),c)

func slab(x: int, y: int, w: int, h: int, shade: float, moss := true):
	var cap := slate.lightened(shade) if shade >= 0 else slate.darkened(-shade)
	if h < 17 or w < 17:
		shape([x, y+h/2, x+w/3,y, x+w-2,y+1, x+w,y+h-2, x+2,y+h],cap.darkened(.5))
		shape([x+1, y+h/2, x+w/3,y+1, x+w-3,y+2, x+w-4,y+h-3, x+2,y+h-2],cap)
		dash(x+w/3,y+1,w/3,2,cap.lightened(.3))
		return
	var cut := dice.randi_range(2,6)
	var bottom := y + h
	var lip := y + roundi(h*.27)
	var edge := x + w
	var corner := x + roundi(.25*w)
	var tip := x + roundi(.76*w)
	var middle := x + roundi(.57*w)
	shape([x,lip,corner,y+1,tip,y,edge,lip-1,edge-1,bottom-2,tip,bottom, x+2,bottom-2],cap.darkened(.60))
	shape([x+1,lip,corner,y+2,tip,y+1,edge-2,lip,tip,lip+cut,middle,lip+cut,corner,lip+2],cap.lightened(.25))
	shape([x+1,lip,corner,lip+2,middle,lip+cut,middle-2,bottom-4,corner,bottom-3,x+3,bottom-5],cap)
	shape([middle,lip+cut,tip,lip+cut,edge-2,lip,edge-3,bottom-4,tip,bottom-2,middle-2,bottom-4],cap.darkened(.31))
	dash(x+1,lip,corner-x,1,cap.lightened(.42))
	dash(middle,lip+cut,tip-middle,1,cap.lightened(.15))
	if w>20:
		dash(x+5,bottom-7,w/4,2,cap.darkened(.17))
		dash(middle+2,lip+cut+3,2,h/5,cap.darkened(.45))
	if moss:
		for j in range(1,w-4,3):
			var head := lip - roundi(sin(PI*j/w)*(lip-y)) + dice.randi_range(0,2)
			var size := dice.randi_range(2,6)
			dash(x+j,head,4,size+1,grass.darkened(.46))
			dash(x+j,head-1,3,size,grass)
			dash(x+j,head-1,3,1,grass.lightened(.26))
			if dice.randi()%5 == 0:
				var fall := dice.randi_range(3, mini(22, h))
				dash(x+j+1,head+size,1,fall,grass.darkened(.45))
				for leaf in range(1,fall,3):
					dash(x+j-1+leaf%2*2,head+size+leaf,2,2,grass.darkened(.15))

func paint(node: Node2D, biome: int, key: int, dug: bool):
	canvas=node
	dice.seed=key
	var palette: PackedStringArray = preload("bloco.gd").COLORS[biome].split(" ")
	slate=Color(["74727b","676675","8298a8","ac6548","87737c","6b686c","587287","595379"][biome])
	grass=Color(palette[2] if biome!=2 else palette[5])
	soil=Color(palette[0]).lerp(Color("b28b63"),.74)
	canvas.draw_set_transform(Vector2.ZERO,0,Vector2(2,2))
	if dug:
		shape([-12,1,-9,-6,2,-9,11,-4,12,2,5,8,-6,7],Color("624535"))
		shape([-11,1,-8,-5,2,-7,10,-3,8,3,1,6,-8,4],Color("211d2a"))
		for j in 3:dash(-6+j,2+j*2,12-j,1,soil.darkened(.55-.16*j))
		for j in 8:dash(dice.randi_range(-12,9),dice.randi_range(7,10),3,1,soil)
	else:
		ridge()
	canvas.draw_set_transform(Vector2.ZERO)

func ridge():
	shape([-105,-3,-65,-31,43,-36,109,-7,86,6,42,11,-32,8,-73,7],Color("14223461"))
	# O caminho se estreita e escurece sob a saliência.
	for j in range(43,-8,-1):
		var width := 12 + roundi(j*.19) + dice.randi_range(0,4)
		var x := roundi(sin(j*.13)*4.)
		dash(x-width,j,width*2,1,Color(soil,clampf(1-j*.023,.05,1)))
		for i in 3:
			dash(x+dice.randi_range(-width-6,width+5),j,dice.randi_range(1,5),1,soil.darkened(.27 if i==0 else .03))
	shape([-84,-7,-68,-45,-29,-68,39,-63,93,-16,69,3,-53,1],slate.darkened(.72))
	for p in [[-88,-52,45,43],[-60,-76,47,58],[-52,-108,58,69],[-11,-85,59,60],[33,-62,47,49],[59,-41,29,38]]:
		slab(p[0],p[1]+dice.randi_range(-4,4),p[2],p[3],.03)
	slab(-98,-40,32,38,-.25)
	slab(-80,-57,53,53,-.19)
	slab(-45,-62,48,29,.04)
	slab(-5,-65,53,32,-.1)
	slab(30,-47,37,38,-.07)
	shape([-32,-1,-34,-17,-26,-35,-9,-43,18,-40,34,-26,33,-1,7,6],slate.darkened(.54))
	shape([-28,0,-27,-16,-17,-33,-10,-38,17,-33,26,-20,27,2,4,6],Color("2c2635"))
	shape([-23,1,-20,-17,-13,-28,3,-34,16,-27,21,-18,24,3,-3,5],Color("141321"))
	shape([-16,0,-12,-17,0,-26,11,-19,15,-3,4,2],Color("0a0c17"))
	for j in 10:
		dash(-13-j,j-3,24+j*2,1,Color(soil.darkened(.22),.05+j*.075))
	slab(-95,-33,34,34,-.1)
	slab(-74,-42,36,40,.01)
	slab(-49,-35,25,37,-.12,false)
	slab(-34,-47,31,18,-.20,false)
	for j in 13:
		var x := dice.randi_range(-16,20)
		var fall := dice.randi_range(4,15)
		var top := -38 + absi(x)/4
		dash(x,top,1,fall,grass.darkened(.65))
		for k in range(1,fall,3):
			dash(x-k%2,top+k,2,2,grass.darkened(.36))
	slab(21,-37,28,39,-.17,false)
	slab(41,-36,42,36,.02)
	slab(65,-27,34,27,-.08)
	for sign_x in [-1,1]:
		for i in 16:
			var x: int = dice.randi_range(27,103)*sign_x
			var w := dice.randi_range(7,19)
			var y := dice.randi_range(-3,7)
			if i<6:slab(x-w/2,y-w,w,w+1,-.05,i%3==1)
			else:dash(x,y+5,3,2,slate.lightened(.1))
			for j in 3:
				var px := x+j*2
				var py := y+4
				var h := dice.randi_range(3,8)
				dash(px,py-h,2,h,grass.darkened(.34))
				dash(px-1,py-h,2,h-1,grass)
				dash(px-2,py-h-1,2,2,grass.lightened(.3))
