extends Control
var ink=Color("ffda8a")
func _draw():
	for d in [-1,1]:
		var c=Vector2(236,48)
		draw_line(c+Vector2(46*d,0),c+Vector2(152*d,0),ink,1.3,true)
		for i in 3:
			var x=c+Vector2((49+i*13)*d,0)
			draw_colored_polygon(PackedVector2Array([x,x+Vector2(19*d,-9),x+Vector2(9*d,0),x+Vector2(19*d,9)]),ink)
		for j in 3:
			var p=c+Vector2(d*(152+j*14),0)
			draw_circle(p,4-j,ink)
	for i in 16:
		var dir=Vector2.UP.rotated(i*TAU/16)
		var r=48 if i%8==0 else (41 if i%4==0 else (33 if i%2==0 else 23))
		var p=Vector2(236,48)
		draw_colored_polygon(PackedVector2Array([p+dir*11+dir.orthogonal()*4,p+r*dir,p+dir*11-dir.orthogonal()*4]),ink)
	draw_arc(Vector2(236,48),19,0,TAU,64,ink,1.5,true)
	draw_circle(Vector2(236,48),8,ink)
	draw_circle(Vector2(236,48),4,Color("15333a"))

