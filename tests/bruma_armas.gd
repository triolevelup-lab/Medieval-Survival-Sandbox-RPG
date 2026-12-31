extends SceneTree
## Godot 4.3, com janela em 1280 × 720. VESPERA_OUT opcional recebe armas.png.
## As poses da prancha usam escala inteira de 2×, sem interpolar os pixels.
const Hero = preload("res://bruma/avatar.gd")
const Book = preload("res://bruma/grimorio.gd")
const Mat = preload("res://bruma/materiais.gd")
const UI = preload("res://bruma/ui.gd")
const MATERIALS = ["ouro","rubi","esmeralda","diamante"]
const WOODS = ["nogueira","betula","cedro","lunar"]
const DIRECTIONS = [Vector2.DOWN,Vector2.RIGHT,Vector2.UP,Vector2.LEFT]
var checks := 0
var failed := 0

func _initialize():
	if "--test-saves" not in OS.get_cmdline_user_args() or DisplayServer.get_name() == "headless":
		quit(2)
		return
	root.content_scale_size = Vector2i(1280,720)
	call_deferred("run")

func check(ok, what):
	checks += 1
	if not ok:
		failed += 1
		print("FALHA ",what)

func exercise(classic: int):
	var h = Hero.new()
	root.add_child(h)
	h.setup({"classic":classic})
	for shape in 6:
		var weapon = Book.design(shape, "rubi", 4, "pinho")
		var shield = Book.design(6+shape%2, "ferro", 2, "cedro")
		h.set_weapon(weapon)
		h.set_shield(shield,true)
		for dir in DIRECTIONS:
			h.angle = atan2(dir.x,dir.y)
			h.tick(.15,Vector2.ZERO)
			var layer = h.original._weapon if classic else h._held
			check(layer.visible and layer.kind == shape and layer._metal == Mat.color("rubi"),"arma visível e metal correto")
			check(h._shield.visible and h._shield.lift == 1. and h._shield._wood == Mat.color("cedro"),"guarda elevada na outra mão")
			if shape == 1 and classic:
				check(layer.material == null,"machado desenhado sem aplicar a cor duas vezes")
			h.strike(dir)
			h.tick(.02,Vector2.ZERO)
			var gesture = "harvest_axe" if shape == 1 else "attack"
			check(layer.visible and (not classic or h.original.action.begins_with(gesture)),"gesto da arma escolhida")
			h.tick(.36,Vector2.ZERO)
		h.swimming = true
		h.tick(.5,Vector2.ZERO)
		var hand = h.original._weapon if classic else h._held
		check(not hand.visible and not h._shield.visible,"mãos livres ao nadar")
		h.swimming = false
		h.tick(.5,Vector2.ZERO)
		check(hand.visible and h._shield.visible,"equipamento retorna ao sair da água")
		h.set_weapon("")
		h.set_shield("",false)
		h.tick(.1,Vector2.ZERO)
		check(not hand.visible and not h._shield.visible,"remoção limpa")
	for effect in ["build","harvest_axe","harvest_pickaxe"]:
		h.strike(Vector2.RIGHT,effect)
		h.tick(.02,Vector2.ZERO)
		var tool = h.original._tool if classic else h._held
		check(tool.visible,"ferramenta em uso")
		h.tick(.36,Vector2.ZERO)
		check(not tool.visible,"fim da coleta sem arma fantasma")
	h.queue_free()

func sheet():
	var page = Control.new()
	root.add_child(page)
	RenderingServer.set_default_clear_color(Color("0b1c27"))
	for j in MATERIALS.size():
		var x = 158+278*j
		var metal = MATERIALS[j]
		var wood = WOODS[j]
		var tone = Mat.color(metal)
		var panel = UI.panel(page,x,15,263,689,Color("122d35").lerp(tone,.07),Color(tone,.55),13)
		UI.label(panel,Book.title(metal),0,3,263,35,25,tone,1,true)
		UI.label(panel,Book.title(wood),0,37,263,22,16,UI.IVORY,1)
		for i in 3:
			var body = Hero.new()
			panel.add_child(body)
			body.scale = Vector2.ONE * 2
			body.position = Vector2([131,113,95][i],262+210*i)
			body.angle = 0. if i == 0 else PI/2
			body.set_weapon(Book.design(0,metal,0,wood))
			body.set_shield(Book.design(6,metal,0,wood),i==1)
			if i == 2:body.strike(Vector2.RIGHT)
			body.tick(.16,Vector2.ZERO)
			body.original.pause()
			body.original.frame = 3 if i==2 else 0
			body.tick(.01,Vector2.ZERO)
			check(body.original._weapon.material.get_shader_parameter("gume") == tone,"lâmina no tom escolhido")
			check(body._shield._metal == tone and body._shield._wood == Mat.color(wood),"borda e centro do escudo")
	for i in 3:
		UI.label(page,["Repouso","Defesa","Ataque"][i],0,138+210*i,156,55,23,UI.GOLD,1,true)
	await RenderingServer.frame_post_draw
	var picture = root.get_texture().get_image()
	check(picture.get_size() == Vector2i(1280,720),"resolução de captura")
	for j in MATERIALS.size():
		# Quadro de impacto, recorte só da lâmina estendida à direita.
		var edge = picture.get_region(Rect2i(158+278*j+180,555,62,35))
		var target = Mat.color(MATERIALS[j])
		var matches := 0
		for y in edge.get_height():
			for x in edge.get_width():
				var col = edge.get_pixel(x,y)
				if absf(col.r-target.r)+absf(col.g-target.g)+absf(col.b-target.b)<.02:
					matches+=1
		check(matches>0,"cor da lâmina na renderização de "+MATERIALS[j])
	var destination := OS.get_environment("VESPERA_OUT")
	if not destination.is_empty() and picture.save_png(destination.path_join("armas.png")) != OK:
		push_error("Falha ao guardar a prancha.")
		failed += 1

func run():
	exercise(1)
	exercise(0)
	await process_frame
	await sheet()
	print("ARMAS ",checks," provas, ",failed," falhas")
	quit(failed)
