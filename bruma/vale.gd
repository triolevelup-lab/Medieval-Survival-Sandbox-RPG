extends Node2D
# Cenário do título. Geometria estática é desenhada uma vez, sem consultar o mundo.
var rng := RandomNumberGenerator.new()

func box(x,y,w,h,col):
	draw_rect(Rect2(floor(x),floor(y),ceil(w),ceil(h)),Color(col))

func shape(points,col):
	draw_colored_polygon(PackedVector2Array(points), Color(col))

func peakline(y:int, amp:float, tone:String, snow:bool):
	var ridge := PackedVector2Array([Vector2(0,720)])
	var h0 = 0
	for x in range(0,1290,8):
		var v = sin(x*0.016+amp)*0.48+sin(x*0.035+amp)*0.16+sin(x*0.004-amp)*0.53
		var h = round((y+amp*v-abs(x-690)*0.20+rng.randf_range(-5,5))/3)*3
		ridge.append(Vector2(x,h))
		if snow and x>0:
			var tip = min(h,h0)
			var d = max(0.0,(y-tip-55)*0.28)
			if d>2:
				box(x-8,tip-1,8,d,Color("fff1bc",0.43))
		h0=h
	ridge.append(Vector2(1288,720))
	draw_colored_polygon(ridge,Color(tone))

func fir(x:float,y:float,h:float,col:Color,lit:Color):
	var step = maxf(2.0,h/66.0)
	box(x-h*.022,y-h,h*.045,h,col)
	for j in range(10):
		var d = (.065+.079*j)*h
		var w = h*(.027+.016*j)
		for k in range(4):
			var l = w*(.35+.29*k)
			var u = x-l*rng.randf_range(.77,1.15)
			box(u,y-h+d+k*step*1.9,l+x-u,step*2.4,col)
			if j%3!=1:
				box(u if x>660 else x+l-step,y-h+d+k*step*1.9,step*1.3,step,lit)

func spire(x:int,y:int,w:int,h:int):
	var top=y-h
	box(x-w*.5,top,w,h,"435069")
	box(x,top,w*.5,h,"746277")
	box(x+w*.5-3,top,3,h,"d5957d")
	for k in range(15):
		var width=w*(.04+.081*k)
		box(x-width*.5,top-w*1.65+w*.11*k,width,ceil(w*.12),"38435f")
		box(x+width*.28,top-w*1.65+w*.11*k,max(1,width*.19),ceil(w*.12),"965e6e")
	box(x-1,top-w*1.65-14,2,16,"38435f")
	shape([Vector2(x+1,top-w*1.65-14),Vector2(x+20,top-w*1.65-12),Vector2(x+1,top-w*1.65-5)],"ba5851")
	box(x-w*.6,top,w*1.2,5,"3c405a")
	for j in range(9,h-8,17):
		for a in [-1,1]:
			box(x+w*.25*a-1,top+j,3,7,"ffc782" if rng.randf()>.34 else "343953")

func _draw():
	rng.seed=937629
	var sky=Gradient.new()
	sky.colors=PackedColorArray([Color("163350"),Color("476889"),Color("c8898a"),Color("ffbe81"),Color("ffe5a3")])
	sky.offsets=PackedFloat32Array([0,.32,.64,.88,1])
	for y in range(0,456,4):
		box(0,y,1280,4,sky.sample(float(y)/452))
	for n in 144:
		var x=rng.randi_range(0,1280)
		var y=rng.randi_range(0,213)
		box(x,y,2,2,Color("fff6ce",rng.randf_range(.1,.82)))
	for n in 22:
		draw_circle(Vector2(799,296),244-8*n,Color(1,.65,.24,.025))
	draw_circle(Vector2(799,296),72,Color("ffdd94"))
	draw_circle(Vector2(799,296),65,Color("fff4ba"))
	for n in 27:
		var x=rng.randi_range(-80,1350)
		var y=rng.randi_range(39,341)
		for k in 9:
			var h=rng.randi_range(1,9)*3
			box(x+rng.randf_range(-90,40),y-h,rng.randf_range(30,131),h,Color("ffd693",.083))
		box(x-70,y,120,3,Color("ffdaad",.34))
	peakline(410,90,"9e7581",true)
	peakline(445,63,"665e78",false)
	peakline(478,58,"415570",false)
	# Cidade suspensa, com torre de vigia diante do sol.
	for i in range(39):
		var x=rng.randi_range(526,758)
		var h=rng.randi_range(12,45)
		box(x,429-h,14,h,"584e69")
		box(x+8,438-h,3,6,"ffca84")
	spire(602,437,18,77)
	spire(711,432,24,103)
	spire(661,431,29,157)
	spire(627,436,21,101)
	box(620,360,100,80,"394a62")
	for k in range(10):
		box(620+k*10,354,6,7,"394a62")
		box(620+k*10,371,3,13,"f9b170")
	spire(685,435,18,96)
	spire(571,436,17,56)
	spire(740,436,12,50)
	shape([Vector2(310,547),Vector2(488,459),Vector2(605,409),Vector2(700,412),Vector2(778,437),Vector2(834,509),Vector2(1080,576)],"2b4357")
	for i in 125:
		var x=rng.randi_range(0,1280)
		var h=43+rng.randf_range(0,70)
		fir(x,510+abs(680-x)*.08,h,Color("233e51"),Color("375369"))
	for y in range(486,720,3):
		var t=(y-486.)/234.
		box(0,y,1280,3,Color("ce9181").lerp(Color("18536a"),sqrt(t)))
		var x=785+rng.randf_range(-119,119)*(t+.2)
		box(x-rng.randf_range(12,69),y,rng.randf_range(35,117),3,Color("ffcb78",.66-.42*t))
	for i in 520:
		box(rng.randf_range(0,1280),rng.randf_range(489,720),rng.randf_range(3,61),2,Color("b9dace",.15))
	for side in [-1,1]:
		for i in range(57):
			var d=rng.randf_range(0,550)
			var x=652+d*side
			var y=clamp(465+d*.31,495,720)
			if d<205: continue
			box(x-10,y,38,730-y,"172f3e")
			fir(x,y+15,55+d*.42*rng.randf_range(.35,1.1),Color("142e3b"),Color("2b4b51"))
		for i in range(12):
			var x=0 if side==-1 else 1280
			x-=side*rng.randi_range(0,207)
			fir(x,735,112+abs(x-640)*rng.randf_range(.33,1.45),Color("0a212b"),Color("11333b"))
	# Leitura do título em todas as proporções.
	for i in 93:
		box(i*8,0,8,720,Color("051923",.83*(1.-smoothstep(.22,1.,i/93.))))
	for i in 48:
		box(0,720-4*i,1280,4,Color("05141f",.95*(1.-i/48.)))
	for i in 9:
		fir(14+i*50,735,rng.randf_range(120,320),Color("091e28"),Color("0e2832"))
	# Pedra coberta de musgo e pequenas flores, à frente do lago.
	var ledge=[Vector2(787,720),Vector2(824,584),Vector2(854,569),Vector2(875,539),Vector2(980,509),Vector2(1124,513),Vector2(1241,549),Vector2(1280,542),Vector2(1280,720)]
	shape(ledge,"10212c")
	for i in range(88):
		var x=rng.randi_range(865,1280)
		var y=531+pow(abs(x-1050.)/206.,2)*35+rng.randf_range(0,52)
		box(x,y,22,115,Color("172c36").lerp(Color("091922"),rng.randf()))
	for i in range(160):
		var x=rng.randi_range(850,1280)
		var y=519+pow(abs(x-1050.)/206.,2)*36+rng.randf_range(-7,32)
		var c=["2a534e","235449","527858","344e48","547053"][rng.randi()%5]
		box(x,y,18,6,c)
		if rng.randf()<.36:
			for j in 4:
				box(x+3*j,y-rng.randi_range(3,12),2,12,c)
			if rng.randf()>.3:box(x,y-9,5,4,"ffb75c")
	for j in range(3):
		draw_set_transform(Vector2(1030,544-j*9),0,Vector2(1,.22))
		draw_circle(Vector2.ZERO,139-4*j,Color(["162e38","997d56","344646"][j]))
	draw_arc(Vector2.ZERO,118,0,TAU,80,Color("d4b971"),3)
	draw_circle(Vector2.ZERO,91,Color("25393c"))
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
	for i in range(24):
		draw_circle(Vector2(1030,349),214-i*6,Color(1,.74,.32,.015))
