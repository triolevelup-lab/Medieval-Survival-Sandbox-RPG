extends Node2D
var t=0.
var frame=0.
func _process(delta):
	t+=delta
	if t>=frame:
		frame=t+.041
		queue_redraw()

func _draw():
	var c=Vector2(1030,349)
	var light=Color("ffcf7b",.41)
	for i in range(24):
		draw_circle(c,214-i*6,Color(1,.74,.32,.015))
	for a in [0,PI]:
		draw_arc(c,179,t*.09+a+.06,t*.09+a+PI-.06,70,light,1.4,true)
	draw_arc(c,186,0,TAU,150,Color("fff2ad",.25),1.1,true)
	for i in 48:
		var v=Vector2.RIGHT.rotated(i*TAU/48+t*.09)
		draw_line(c+v*174,c+v*(156 if i%6==0 else 168),light,1.4,true)
		if i%6==0:
			draw_circle(c+v*179,3,Color("ffe59a"))
	for i in 51:
		var u = fmod(t*.22+i*.421,1.)
		var x = 788.+sin(i*142.5)*128*u
		draw_rect(Rect2(x,490+114*u,7+cos(i*5.)*6,2),Color(1,.84,.48,(1.-u)*.72))
	for i in 8:
		var x=fposmod(1040-i*34-t*18,1660)-150
		var y=183+14*sin(i*9.43)+17*sin(t*.6+i*.17)
		var w=5.+i*.58
		for s in [-1,1]:
			draw_polyline(PackedVector2Array([Vector2(x,y),Vector2(x+w*.4*s,y-4),Vector2(x+w*s,y+sin(t*4+i)*5-3)]),Color("483d4b"),1.9,true)
	for i in 108:
		var pos=Vector2(fposmod(991*i+t*(6+i%9)+23*sin(t*.7+i),1280),720-fposmod(t*(9+i%19)+i*789,590))
		var k=.4+.37*sin(t*1.7+i*4)
		if pos.y<420 and pos.x<545: continue
		draw_circle(pos,5,Color(1,.65,.15,.14*k))
		draw_circle(pos,1.8 if i%3 else 2.7,Color(1,.86,.36,k))

