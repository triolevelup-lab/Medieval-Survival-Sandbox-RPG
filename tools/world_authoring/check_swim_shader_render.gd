extends SceneTree
## Natação própria: confere, RENDERIZANDO (precisa de janela: xvfb-run no Linux), que o shader do jogador
## (assets/shaders/player_swim.gdshader) lê a marca da oficina no alfa de cada pixel das folhas de natação:
## 254 = embaixo d'água (pinta com a cor da água), 253 = linha de contato (espuma), 255 = acima (cor intacta).
## Usa cores de teste puras (água vermelha, espuma verde, opacidade 1) e compara pixel a pixel com o PNG.
## Também com o modulate do sprite em alfa 0,5 e em terra (submerge 0: nada muda).
## 0.10.3: desenha o quadro do JOGO (AnimatedSprite2D com o SpriteFrames de verdade, quadro recortado no atlas com margin)
## e compara com o quadro da folha ORIGINAL (guardada em tools/texture_sources/player01_original/); os pixels vazios da
## folha original têm de sair como o fundo (nada desenhado a mais pela margem do atlas).
##
##   xvfb-run -a godot --rendering-driver opengl3 --path . --script res://tools/world_authoring/check_swim_shader_render.gd

const SRC_SWIM := "res://tools/texture_sources/player01_original/assets/characters/player01/animations/swim/"
## [SpriteFrames do jogo, grupo de animação, folha original]
const SHEETS := [
	["res://assets/characters/player01/player01_base_frames.tres", "swim", SRC_SWIM + "character_base_swim_4dir_176x152.png"],
	["res://assets/characters/player01/player01_base_frames.tres", "swim_idle", SRC_SWIM + "character_base_swim_idle_4dir_176x152.png"],
	["res://assets/equipment/player01/player01_armor_frames.tres", "swim", SRC_SWIM + "armor/character_armor_swim_4dir_176x152.png"],
]
const DIRS4 := ["down", "up", "left", "right"]
var _done := false
var _fail := 0


func _initialize() -> void:
	_run.call_deferred()


func _process(_d: float) -> bool:
	return _done


func _run() -> void:
	for sheet in SHEETS:
		for case in [["agua", 1.0, 1.0], ["agua_modulate_0.5", 1.0, 0.5], ["terra", 0.0, 1.0]]:
			for cell in [Vector2i(0, 0), Vector2i(3, 2), Vector2i(7, 3)]:
				await _check(sheet, cell, str(case[0]), float(case[1]), float(case[2]))
	print("[Shader] %s" % ("TUDO CERTO" if _fail == 0 else "%d casos com diferença" % _fail))
	_done = true
	quit(_fail)


func _check(sheet: Array, cell: Vector2i, label: String, submerge: float, alpha: float) -> void:
	var path: String = sheet[2]
	var vp := SubViewport.new()
	vp.size = Vector2i(176, 152)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.size = Vector2(176, 152)
	vp.add_child(bg)
	var spr := AnimatedSprite2D.new()
	spr.sprite_frames = load(sheet[0])
	spr.animation = "%s_%s" % [sheet[1], DIRS4[cell.y]]
	spr.frame = cell.x
	spr.centered = false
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
	var src: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
	src.convert(Image.FORMAT_RGBA8)
	var at := spr.sprite_frames.get_frame_texture(spr.animation, spr.frame) as AtlasTexture
	var counts := {253: 0, 254: 0, 255: 0}
	var bad := 0
	var first := ""
	for y in 152:
		for x in 176:
			var p: Color = src.get_pixel(cell.x * 176 + x, cell.y * 152 + y)
			var a: int = p.a8
			if a == 0:
				# vazio na folha original: tem de sair o fundo preto (nada desenhado pela margem do atlas)
				var g0: Color = out.get_pixel(x, y)
				if g0.r8 != 0 or g0.g8 != 0 or g0.b8 != 0:
					bad += 1
					if first == "":
						first = "(%d,%d) vazio na folha, veio %s" % [x, y, g0.to_html(false)]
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
	print("[Shader] %-46s quadro %s %-18s atlas %s %s 255:%4d 254:%4d 253:%3d  diferenças %d %s" % [path.get_file(), cell, label,
			at.atlas.resource_path.get_file() if at != null else "-", at.region if at != null else "-", counts[255], counts[254], counts[253], bad, first])
	vp.queue_free()
	await process_frame
