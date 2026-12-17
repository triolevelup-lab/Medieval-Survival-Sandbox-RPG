extends SceneTree
## Natação própria: confere, RENDERIZANDO (precisa de janela: xvfb-run no Linux), que o shader do jogador
## (assets/shaders/player_swim.gdshader) lê a marca da oficina no alfa de cada pixel das folhas de natação:
## 254 = embaixo d'água (pinta com a cor da água), 253 = linha de contato (espuma), 255 = acima (cor intacta).
## Usa cores de teste puras (água vermelha, espuma verde, opacidade 1) e compara pixel a pixel com o PNG.
## Também com o modulate do sprite em alfa 0,5 e em terra (submerge 0: nada muda).
##
##   xvfb-run -a godot --rendering-driver opengl3 --path . --script res://tools/world_authoring/check_swim_shader_render.gd

const SHEETS := [
	"res://assets/characters/player01/animations/swim/character_base_swim_4dir_176x152.png",
	"res://assets/characters/player01/animations/swim/character_base_swim_idle_4dir_176x152.png",
	"res://assets/characters/player01/animations/swim/armor/character_armor_swim_4dir_176x152.png",
]
var _done := false
var _fail := 0


func _initialize() -> void:
	_run.call_deferred()


func _process(_d: float) -> bool:
	return _done


func _run() -> void:
	for path in SHEETS:
		for case in [["agua", 1.0, 1.0], ["agua_modulate_0.5", 1.0, 0.5], ["terra", 0.0, 1.0]]:
			for cell in [Vector2i(0, 0), Vector2i(3, 2), Vector2i(7, 3)]:
				await _check(path, cell, str(case[0]), float(case[1]), float(case[2]))
	print("[Shader] %s" % ("TUDO CERTO" if _fail == 0 else "%d casos com diferença" % _fail))
	_done = true
	quit(_fail)


func _check(path: String, cell: Vector2i, label: String, submerge: float, alpha: float) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(176, 152)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.size = Vector2(176, 152)
	vp.add_child(bg)
	var tex: Texture2D = load(path)
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = Rect2(cell.x * 176, cell.y * 152, 176, 152)
	var spr := Sprite2D.new()
	spr.centered = false
	spr.texture = at
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.modulate = Color(1, 1, 1, alpha)
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/player_swim.gdshader")
	for kv in [["submerge", submerge], ["sink_local", 0.0], ["water_line", 1000.0], ["bob", 0.0], ["under_tint", 1.0],
			["under_alpha", 1.0], ["foam_mix", 1.0], ["water_tint", Color(1, 0, 0)], ["foam_color", Color(0, 1, 0)]]:
		m.set_shader_parameter(kv[0], kv[1])
	spr.material = m
	vp.add_child(spr)
	for i in 4:
		await process_frame
	var out: Image = vp.get_texture().get_image()
	out.convert(Image.FORMAT_RGBA8)
	var src: Image = tex.get_image()
	src.convert(Image.FORMAT_RGBA8)
	var counts := {253: 0, 254: 0, 255: 0}
	var bad := 0
	var first := ""
	for y in 152:
		for x in 176:
			var p: Color = src.get_pixel(cell.x * 176 + x, cell.y * 152 + y)
			var a: int = p.a8
			if a == 0:
				continue
			var want: Color = Color(p.r, p.g, p.b)
			if submerge > 0.0 and a == 254:
				want = Color(1, 0, 0)
			elif submerge > 0.0 and a == 253:
				want = Color(0, 1, 0)
			want = want * (float(a) / 255.0 * alpha)   # sobre fundo preto
			var got: Color = out.get_pixel(x, y)
			counts[a] += 1
			if absi(got.r8 - roundi(want.r * 255.0)) > 2 or absi(got.g8 - roundi(want.g * 255.0)) > 2 or absi(got.b8 - roundi(want.b * 255.0)) > 2:
				bad += 1
				if first == "":
					first = "(%d,%d) alfa %d: esperado %s, veio %s" % [x, y, a, want.to_html(false), got.to_html(false)]
	if bad > 0:
		_fail += 1
	print("[Shader] %-60s quadro %s %-18s 255:%4d 254:%4d 253:%3d  diferenças %d %s" % [path.get_file(), cell, label, counts[255],
			counts[254], counts[253], bad, first])
	vp.queue_free()
	await process_frame
