extends RefCounted
const IVORY=Color("fff1ce")
const GOLD=Color("efc273")
const FAINT=Color("afc8c4")
const GREEN=Color("60d7b7")
const INK=Color("1f2321")
const DARK=Color("0a2029")
static var title_font
static var body_font

static func font(serif=false):
	if title_font==null:
		title_font=SystemFont.new()
		title_font.font_names=PackedStringArray(["Liberation Serif","Noto Serif","DejaVu Serif","serif"])
		title_font.font_weight=700
		body_font=SystemFont.new()
		body_font.font_names=PackedStringArray(["DejaVu Sans","Roboto","sans-serif"])
		body_font.font_weight=600
	return title_font if serif else body_font

static func style(fill,edge,width=2,r=9):
	var s=StyleBoxFlat.new()
	s.bg_color=Color(fill)
	s.border_color=Color(edge)
	s.set_border_width_all(width)
	s.set_corner_radius_all(r)
	s.content_margin_left=9
	s.content_margin_right=9
	return s

static func place(root,node,x,y,w,h):
	root.add_child(node)
	node.position=Vector2(x,y)
	node.size=Vector2(w,h)
	return node

static func panel(root,x,y,w,h,fill="0a222df7",edge="a99467",radius=15):
	var p=Panel.new()
	p.add_theme_stylebox_override("panel",style(fill,edge,2,radius))
	return place(root,p,x,y,w,h)

static func label(root,txt,x,y,w,h,px=21,col=IVORY,align=0,serif=false):
	var l=Label.new()
	l.text=txt
	l.horizontal_alignment=align
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color",col)
	l.add_theme_font_override("font",font(serif))
	l.add_theme_font_size_override("font_size",px)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	l.clip_text=true
	return place(root,l,x,y,w,h)

static func button(root,txt,x,y,w,h,cb,active=false,px=21):
	var b=Button.new()
	b.text=txt
	b.focus_mode=Control.FOCUS_NONE
	b.clip_text=true
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font",font())
	b.add_theme_font_size_override("font_size",px)
	b.add_theme_stylebox_override("normal",style("edbe6c" if active else "10343dee","ffe8a6" if active else "749589",2,9))
	b.add_theme_stylebox_override("hover",style("ffdc88" if active else "1f5253","ffda86",2,9))
	b.add_theme_stylebox_override("pressed",style("d99851" if active else "215356","ffc675",3,9))
	b.add_theme_stylebox_override("disabled",style("10252b","35585b",1,9))
	for st in ["","_hover","_pressed","_focus"]:
		b.add_theme_color_override("font"+st+"_color",INK if active else IVORY)
	b.add_theme_color_override("font_disabled_color",Color("749589"))
	b.pressed.connect(cb, CONNECT_DEFERRED)
	return place(root,b,x,y,w,h)

static func input(root,hint,x,y,w,h,initial="",limit=32):
	var e=LineEdit.new()
	e.text=initial
	e.max_length=limit
	e.placeholder_text=hint
	e.add_theme_font_override("font",font())
	e.add_theme_font_size_override("font_size",21)
	e.add_theme_color_override("font_color",IVORY)
	e.add_theme_color_override("font_placeholder_color",Color("91a5a6"))
	e.add_theme_stylebox_override("normal",style("071b23","4c7271",2))
	e.add_theme_stylebox_override("focus",style("082530","e9b968",2))
	e.clear_button_enabled=true
	return place(root,e,x,y,w,h)

static func clear(root):
	for child in root.get_children():
		root.remove_child(child)
		child.queue_free()
