extends SceneTree
## Conferência visual dos modelos. Execute com uma pasta externa após "--".
## O PNG é uma captura do teste. Nenhuma textura é usada para desenhar o bicho.

const Creature := preload("res://bruma/fauna.gd")
const Avatar := preload("res://bruma/avatar.gd")
const HABITATS := [
	"Planície", "Floresta", "Neve", "Árido", "Cerejeira", "Mangue de âmbar",
	"Campos de vidro", "Mata lunar", "Caverna", "Brasa", "Maré", "Cristal",
	"Eclipse", "Vento", "Dimensão por código"
]
const SAMPLE_KEY := 681954
var _out: String
var _viewport: SubViewport
var _failures := 0


func _initialize() -> void:
	call_deferred("_catalog")


func _catalog() -> void:
	var args := Array(OS.get_cmdline_user_args())
	args.erase("--test-saves")
	args.erase("--menu")
	if DisplayServer.get_name() == "headless" or args.size() != 1 or not args[0].is_absolute_path():
		printerr("Use uma tela e informe uma pasta externa absoluta para as capturas.")
		quit(1)
		return
	_out = args[0]
	if DirAccess.make_dir_recursive_absolute(_out) != OK:
		quit(1)
		return
	_viewport = SubViewport.new()
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_viewport)
	_viewport.size = Vector2i(1500, 1400)
	for i in Creature.SPECIES.size():
		var pos := Vector2(i % 6 * 250, floori(i / 6.0) * 280)
		_rect(pos, Vector2(250, 280), Color("e3ddd0") if i % 2 == 0 else Color("d1d8ce"))
		_rect(pos + Vector2(12, 16), Vector2(4, 14), Color("49796b") if i % 2 == 0 else Color("b96038"))
		_label(pos + Vector2(24, 15), HABITATS[i >> 1].to_upper(), 12)
		_label(pos + Vector2(12, 242), Creature.SPECIES[i][0], 17)
		var creature := _sample(i, SAMPLE_KEY, pos + Vector2(125, 211), 2.0, Vector2(-0.8, 0.6))
		if creature == null:
			printerr("Modelo sem representante ", i)
			quit(2)
			return
	await _capture("fauna.png")
	for group in 5:
		_viewport.size = Vector2i(1540, 930)
		for j in 6:
			var i := group * 6 + j
			var y := j * 155
			_rect(Vector2(0, y), Vector2(1540, 155), Color("e3ddd0") if j % 2 == 0 else Color("d1d8ce"))
			_label(Vector2(12, y + 123), Creature.SPECIES[i][0], 14)
			var actor := Avatar.new()
			actor.position = Vector2(80, y + 107)
			actor.setup(Avatar.defaults())
			_viewport.add_child(actor)
			for d in 8:
				var direction := Vector2(sin(d * TAU / 8.0), cos(d * TAU / 8.0))
				_sample(i, SAMPLE_KEY, Vector2(258 + d * 171, y + 107), 1.0, direction)
		await _capture("vistas_%d.png" % (group + 1))
	_viewport.size = Vector2i(1280, 520)
	for i in 8:
		var pos := Vector2(i % 4 * 320, floori(i / 4.0) * 260)
		var key := [15, 2871, 92467, SAMPLE_KEY][i % 4] as int
		_rect(pos, Vector2(320, 260), Color("e3ddd0") if i % 2 == 0 else Color("d1d8ce"))
		_label(pos + Vector2(12, 13), "Chave %d" % key, 15)
		_sample(28 + int(i >= 4), key, pos + Vector2(157, 192), 2.0, Vector2(-0.86, 0.51))
	await _capture("mutacoes.png")
	_verify()
	print("Conferência de fauna • %d modelos, oito vistas e quatro chaves. Falhas %d" % [Creature.SPECIES.size(), _failures])
	quit(1 if _failures else 0)


func _verify() -> void:
	var seen := {}
	var a := Creature.new()
	var b := Creature.new()
	for habitat in HABITATS.size():
		var biome := habitat if habitat <= 8 else 0
		var realm := -1 if biome == 8 else maxi(0, habitat - 8)
		for uid in 32:
			a.setup(biome, realm, SAMPLE_KEY, uid)
			b.setup(biome, realm, SAMPLE_KEY, uid)
			seen[a.title] = true
			if a.kind != b.kind or a.tint != b.tint or a.hostile != b.hostile or a.clock != b.clock:
				_failures += 1
			if a.kind != habitat * 2 + int(a.hostile):
				_failures += 1
			a.velocity = Vector2(34, 26)
			a.animate(0.1)
			if not is_equal_approx(a.clock, b.clock + 0.1):
				_failures += 1
	if seen.size() != Creature.SPECIES.size():
		_failures += 1
	a.free()
	b.free()


func _rect(pos: Vector2, size: Vector2, color: Color) -> void:
	var region := ColorRect.new()
	region.position = pos
	region.size = size
	region.color = color
	_viewport.add_child(region)


func _label(pos: Vector2, text: String, size: int) -> void:
	var label := Label.new()
	label.text = text
	label.position = pos
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", Color("303836"))
	_viewport.add_child(label)


func _sample(i: int, key: int, pos: Vector2, zoom: float, direction: Vector2) -> Node2D:
	var habitat := i >> 1
	var biome := habitat if habitat <= 8 else 0
	var realm := maxi(habitat - 8, 0)
	if biome == 8:
		realm = -1
	var animal := Creature.new()
	for uid in 256:
		animal.setup(biome, realm, key, uid)
		if animal.kind == i:
			animal.position = pos
			animal.scale = Vector2.ONE * zoom
			animal.velocity = direction * 8
			animal.animate(0.0)
			_viewport.add_child(animal)
			return animal
	animal.free()
	return null


func _capture(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var error := _viewport.get_texture().get_image().save_png(_out.path_join(name))
	if error != OK:
		printerr("Falha ao gravar ", name, error)
		_failures += 1
	for child in _viewport.get_children():
		child.free()
