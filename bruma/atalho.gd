extends BaseButton
## Ações adicionais da interface. A moldura segue o aro dos botões de ferramenta.
const UI=preload("ui.gd")
const HAND=[
	"         XX          ",
	"      XX XHX XX      ",
	"     XHHXXHX XHX     ",
	"     XHWXXHXXWHX XX  ",
	"     XHWXXLHXXHX XHX ",
	"     XHHXXLHXXHXXWHX ",
	"     XHHLLHHLLHXXHHX ",
	" XX  XHHHHHHHHHLHHX  ",
	"XWHX XHHHHHHHHHHHHX  ",
	"XWHHXHHHHHHHHHHHHHX  ",
	" XLHHHHHHHHHHHLLHLX  ",
	"  XLHHHHLHHHLLHHHLX  ",
	"   XLHHHHLLLHHHLLX   ",
	"    XLHHHHHHHLLLX    ",
	"     XLLLLLLLLLX     ",
	"     XXXXXXXXXXX     ",
	"     XGGWWGGGGGX     ",
	"     XRRRRRLLLRX     ",
	"     XXXXXXXXXXX     "]
const STAR=[
	"         W           ",
	"        GWG      W   ",
	"    X   GWG     WWW  ",
	"    XX GGWGG     W   ",
	"     XGGGWGGX        ",
	"     GGWWHWGGX       ",
	"  GGGGWWHHHWGGGGG    ",
	" WGWWWHHHWHHWWWWWGW  ",
	"  GGGGWWHHHWGGGGG    ",
	"     GGWWHWGGX       ",
	"     XXGGWGGXX       ",
	"       GGWGX         ",
	"   W    GWX   W      ",
	"  WWW   GWX          ",
	"   W     W           ",
	"         G           "]
var text="":
	set(value):
		if text!=value:
			text=value
			queue_redraw()
var magic=false

func _draw():
	var pressed=get_draw_mode()==DRAW_PRESSED
	var center=Vector2(size.x*.5,50)
	draw_set_transform(center+Vector2.DOWN*(2 if pressed else 0),0,Vector2.ONE*2)
	var gold=Color("f7cf72")
	var ink=Color("27182c")
	var face=Color("6752a4") if magic else Color("b87c31")
	draw_circle(Vector2.ZERO,24,ink)
	draw_circle(Vector2.ZERO,23,face.darkened(.3))
	draw_circle(Vector2.ZERO,22,gold)
	draw_circle(Vector2.ZERO,21,face.darkened(.32 if pressed else 0.))
	draw_arc(Vector2.ZERO,19,-2.9,-1.5,10,Color("ffe9ad8f"),1)
	var colors={"X":ink,"G":gold,"H":Color("85edff" if magic else "ffc488"),"L":Color("b36a45"),"W":Color("fffae4"),"R":Color("914640")}
	var art=STAR if magic else HAND
	for y in art.size():
		for x in art[y].length():
			if art[y][x]!=" ":
				draw_rect(Rect2(x-10,y-(7 if magic else 9),1,1),colors[art[y][x]])
	draw_set_transform(Vector2.ZERO)
	var pt=Vector2(-16,115)
	draw_string_outline(UI.font(),pt,text,HORIZONTAL_ALIGNMENT_CENTER,size.x+32,15,6,ink)
	draw_string(UI.font(),pt,text,HORIZONTAL_ALIGNMENT_CENTER,size.x+32,15,UI.IVORY)
