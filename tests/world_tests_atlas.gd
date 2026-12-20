extends "res://tests/world_tests_swim.gd"
## 0.10.3: testes da COMPACTAÇÃO DAS FOLHAS DO PERSONAGEM EM ATLAS (corpo, armaduras, armas e ferramentas do player01).
## As folhas originais (176 x 152 por quadro) saíram do runtime e estão guardadas sem mudança em
## tools/texture_sources/player01_original/; o jogo desenha pelos atlas recortados gerados por
## tools/texture_optimization/otimizar_atlas.py. Mesmas utilidades e mesma pasta de teste (user://test_sandbox/) dos
## testes anteriores. Rodam DENTRO do motor (Godot 4.3, Linux): NÃO substituem o teste num aparelho Android.
##
## Uso (pelo tests/run_world_tests.sh):
##   godot --headless --path . --script res://tests/world_tests_atlas.gd -- --test-saves --phase=<fase>
## Fases:
##   atlas_optimization    A inventário das fontes (todas as folhas e quadros mapeados, nada esquecido, nada ativo
##                         apontando para folha migrada, fontes fora do runtime); B recorte (todos os pixels dentro,
##                         recorte justo, deslocamento e origem dos pés); C atlas (páginas carregam, limites, importação
##                         igual à da 0.10.2, regiões sem sobreposição, espaçamento vazio, sem vazamento); D equivalência
##                         de pixels (PNG e textura importada, R, G, B, A, marcas 253/254/255 da natação); E SpriteFrames
##                         (nomes, quadros, FPS, repetição, duração, 4 direções na ordem das folhas, sem espelhamento);
##                         F no jogo, sem janela (andar, atacar, cortar, minerar, construir, entrar, nadar, boiar, sair,
##                         trocar de direção: cada quadro mostrado é o quadro certo da folha original, camadas em
##                         sincronia, mesma escala, mesmo shader, armas e ferramentas escondidas na água)
##   atlas_optimization_f  F RENDERIZADO (precisa de janela: xvfb-run + --rendering-driver opengl3, SEM --headless):
##                         cada estado é desenhado no jogo com o atlas e de novo com as texturas da 0.10.2 refeitas byte a
##                         byte, no mesmo lugar, com o mesmo material e o tempo parado; as telas são comparadas pixel a pixel
##                         (zoom 1 e 3); e 3 varreduras da câmera em posições fracionárias perto da borda dos pixels da
##                         textura (ver _camera_sweep: compensação do 1e-5 do shader 2D; empates numéricos à parte)
##                         ([--out=pasta] grava recortes para a documentação)
##   atlas_optimization_g  G depois de "clean --fixture=0102": o save REAL da 0.10.2 abre sem migração (personagem,
##                         inventário, equipamentos, posição, construções), o personagem desenha pelos atlas e, gravado de
##                         novo, continua versão 4 / 2 com as mesmas chaves (a fase persist010_b roda em seguida)

const ItemData = preload("res://scripts/data/item_data.gd")
const SRC_ROOT := "res://tools/texture_sources/player01_original/"
const OPT_CONFIG := "res://tools/texture_optimization/player01.json"
const FX_0102 := "res://tests/fixtures/save_0102/"
## alinhamento dos recortes (pixels da folha): escala 0,5 no jogo, então 2 pixels da folha = 1 pixel do mundo, e o
## snap_2d_vertices_to_pixel arredonda os cantos do retângulo desenhado para pixels inteiros do mundo
const ALIGN: int = 2
## pixels transparentes em volta do desenho: o 1e-5 do shader 2D faz um pixel da tela logo fora do retângulo desenhado
## ler a primeira linha/coluna dele; com a borda transparente ele lê transparente, como no quadro inteiro da 0.10.2
const BORDER: int = 1
const SHADOW_PATH := "res://assets/characters/player01/shadow/character_shadow_1frame_176x152.png"
## SpriteFrames do jogo -> quadros (AtlasTexture) de cada um
const RUNTIME_FRAMES := {
	"res://assets/characters/player01/player01_base_frames.tres": 260,
	"res://assets/equipment/player01/player01_armor_frames.tres": 260,
	"res://assets/equipment/player01/player01_wooden_chestplate_frames.tres": 260,
	"res://assets/equipment/player01/player01_sword_frames.tres": 84,
	"res://assets/equipment/player01/player01_wooden_sword_frames.tres": 84,
	"res://assets/tools/player01/player01_axe_frames.tres": 20,
	"res://assets/tools/player01/player01_pickaxe_frames.tres": 20,
	"res://assets/tools/player01/player01_hammer_frames.tres": 24,
}
## pasta da folha original esperada para cada camada (no espelho das fontes)
const LAYER_SOURCES := {
	"Sprite": ["characters/player01/base/", "characters/player01/animations/swim/character_base_"],
	"ArmorLayer": ["equipment/player01/armor/", "equipment/player01/wooden_chestplate/", "animations/swim/armor/", "animations/swim/wooden_chestplate/"],
	"WeaponLayer": ["equipment/player01/sword/", "equipment/player01/wooden_sword/"],
	"ToolLayer": ["tools/player01/axe/", "tools/player01/pickaxe/", "tools/player01/hammer/"],
}
const LAYERS := ["ArmorLayer", "WeaponLayer", "ToolLayer"]

var _amf: Dictionary = {}
var _raws: Dictionary = {}
var _by_path: Dictionary = {}
var _old_cache: Dictionary = {}
var _sheet_tex: Dictionary = {}
var _out_dir: String = ""
var _sweep_control: int = 0
var _sweeps: int = 0
var _sweep_ties: int = 0
var _sweep_tie_diff: int = 0
var _sweep_tie_px: int = 0


func _run() -> void:
	match phase:
		"atlas_optimization":
			await _phase_atlas()
		"atlas_optimization_f":
			await _phase_atlas_render()
		"atlas_optimization_g":
			await _phase_atlas_save()
		_:
			await super._run()


# ---------------------------------------------------------------- utilidades

func _amanifest() -> Dictionary:
	if _amf.is_empty():
		_amf = read_json(ATLAS_MANIFEST)
	return _amf


## PNG cru (sem o fix_alpha_edges do importador), RGBA8.
func _raw(path: String) -> Image:
	if not _raws.has(path):
		var img: Image = Image.load_from_file(ProjectSettings.globalize_path(path)) if FileAccess.file_exists(path) else null
		if img != null:
			img.convert(Image.FORMAT_RGBA8)
		_raws[path] = img
	return _raws[path]


func _rect_of(a: Variant) -> Rect2i:
	return Rect2i(int(a[0]), int(a[1]), int(a[2]), int(a[3]))


## AtlasTexture carregado de cada quadro do manifesto ("res://<SpriteFrames>::<id>").
func _atlas_by_path() -> Dictionary:
	if _by_path.is_empty():
		for path in RUNTIME_FRAMES.keys():
			var sf: SpriteFrames = load(path)
			for anim in sf.get_animation_names():
				for i in sf.get_frame_count(anim):
					var at := sf.get_frame_texture(anim, i) as AtlasTexture
					if at != null:
						_by_path[at.resource_path] = at
	return _by_path


func _where(q: Dictionary) -> String:
	var u: Array = q.get("usos", [])
	var first: Dictionary = u[0] if u.size() > 0 else {}
	return "%s %s (%s, direção %s, quadro %d)" % [str(q["spriteframes"]).get_file(), str(q["sub"]), str(first.get("animacao", "?")),
			str(first.get("direcao", "?")), int(first.get("indice", -1))]


## Parâmetros de importação ([params]) de um arquivo .import.
func _import_params(path: String) -> Dictionary:
	var out: Dictionary = {}
	var txt: String = FileAccess.get_file_as_string(path)
	var i: int = txt.find("[params]")
	if i < 0:
		return out
	for line in txt.substr(i + 8).split("\n", false):
		var kv: PackedStringArray = line.split("=", true, 1)
		if kv.size() == 2:
			out[kv[0].strip_edges()] = kv[1].strip_edges()
	return out


func _walk_files(dir: String, exts: Array, out: Array) -> void:
	var da := DirAccess.open(dir)
	if da == null:
		return
	for f in da.get_files():
		if exts.has(f.get_extension()):
			out.append(dir.path_join(f))
	for d in da.get_directories():
		if not FileAccess.file_exists(dir.path_join(d).path_join(".gdignore")):
			_walk_files(dir.path_join(d), exts, out)


# ---------------------------------------------------------------- fase atlas_optimization (sem janela)

func _phase_atlas() -> void:
	await start_game()
	var man: Dictionary = _amanifest()
	if not check("A manifesto do atlas lido (%s)" % ATLAS_MANIFEST, not man.is_empty()):
		await finish()
		return
	_test_atlas_a(man)
	_test_atlas_b(man)
	_test_atlas_c(man)
	_test_atlas_d(man)
	_test_atlas_e(man)
	await _test_atlas_f_states()
	await finish()


func _test_atlas_a(man: Dictionary) -> void:
	var res: Dictionary = man.get("resumo", {})
	check("A manifesto: ferramenta %s versão %s; 41 folhas originais, 1012 quadros, 8 SpriteFrames, %d páginas" % [
			str(man.get("ferramenta", "")), str(man.get("versao_ferramenta", "")), int(res.get("paginas", 0))],
			str(man.get("versao_ferramenta", "")) != "" and int(res.get("folhas", 0)) == 41 and int(res.get("quadros", 0)) == 1012
			and (man.get("spriteframes", []) as Array).size() == 8 and (man.get("quadros", []) as Array).size() == 1012)
	# fontes guardadas sem mudança, no mesmo caminho relativo da 0.10.2
	var src_ok := true
	var bad := PackedStringArray()
	var cats: Dictionary = {}
	for f in man["fontes"]:
		var p: String = "res://" + str(f["arquivo"])
		var old: String = str(f["caminho_na_0102"])
		cats[str(f["categoria"])] = int(cats.get(str(f["categoria"]), 0)) + 1
		if not FileAccess.file_exists(p) or FileAccess.get_sha256(p) != str(f["sha256"]) or p != SRC_ROOT + old.trim_prefix("res://"):
			src_ok = false
			bad.append(p.get_file())
	check("A as 41 folhas originais guardadas sem mudança em tools/texture_sources/player01_original/ (mesmo caminho relativo da 0.10.2, SHA-256 do manifesto) %s" % cats,
			src_ok and (man["fontes"] as Array).size() == 41, ", ".join(bad))
	# O conjunto dos 8 SpriteFrames originais e exatamente as duas novas armas.
	var used: Array = [String((player.get_node("Sprite") as AnimatedSprite2D).sprite_frames.resource_path)]
	for id in game.items.get_all_ids():
		var vf: Variant = game.items.get_item(id).get("visual_frames")
		if vf is SpriteFrames and not used.has((vf as SpriteFrames).resource_path):
			used.append((vf as SpriteFrames).resource_path)
	used.sort()
	var want: Array = RUNTIME_FRAMES.keys()
	var clubs := ["res://assets/equipment/player01/wooden_club_frames.tres", "res://assets/equipment/player01/stone_club_frames.tres"]
	want.append_array(clubs)
	want.sort()
	check("A o jogo usa os 8 SpriteFrames históricos e os dois porretes", used == want and want.size()==10, str(used))
	var layer_data := read_json(CLUB_MANIFEST)
	var hashes: Dictionary = layer_data.get("sha256", {})
	var hashes_ok := hashes.size()==4
	for file in hashes:
		hashes_ok = hashes_ok and FileAccess.get_sha256("res://"+str(file)) == hashes[file]
	check("A fontes e páginas dos porretes íntegras", hashes_ok)
	for path in clubs:
		var sf: SpriteFrames = load(path)
		var frames_checked := 0
		var distinct := {}
		for anim in sf.get_animation_names():
			for i in sf.get_frame_count(anim):
				var tex := sf.get_frame_texture(anim,i) as AtlasTexture
				var data := _src_of(tex)
				if not data.is_empty() and not str(anim).begins_with("swim"):
					distinct[tex.resource_path] = true
					frames_checked += 1
		check("A %s 84 quadros de terra mapeados" % path.get_file(),frames_checked==84 and distinct.size()==84)
	# todos os quadros mapeados e nenhuma animação esquecida
	var mapped: int = 0
	var missing := PackedStringArray()
	var per: Dictionary = {}
	var anims_rt: Dictionary = {}
	for path in RUNTIME_FRAMES.keys():
		var sf: SpriteFrames = load(path)
		var n: int = 0
		for anim in sf.get_animation_names():
			anims_rt["%s:%s" % [path, anim]] = sf.get_frame_count(anim)
			for i in sf.get_frame_count(anim):
				if _src_of(sf.get_frame_texture(anim, i) as AtlasTexture).is_empty():
					missing.append("%s %s %d" % [path.get_file(), anim, i])
				else:
					mapped += 1
				n += 1
		per[path] = n
	var anims_man: Dictionary = {}
	for item in man["spriteframes"]:
		for a in item["animacoes"]:
			anims_man["res://%s:%s" % [str(item["runtime"]), str(a["nome"])]] = int(a["quadros"])
	check("A todos os quadros mapeados: %d de 1012 resolvem para a folha e o quadro originais pelo manifesto (página, região e margem conferidas)" % mapped,
			mapped == 1012 and missing.is_empty(), ", ".join(missing.slice(0, 5)))
	check("A nenhuma animação nem equipamento esquecido: as %d animações dos 8 SpriteFrames (corpo, túnica acolchoada, peitoral de madeira, espada, espada de madeira, machado, picareta, martelo) = as da origem" % anims_rt.size(),
			anims_rt == anims_man and per == RUNTIME_FRAMES and anims_rt.size() == 40 * 3 + 16 * 2 + 4 * 3)
	# nada ativo depende de folha migrada
	var files: Array = []
	for d in ["res://assets", "res://scenes", "res://data", "res://scripts"]:
		_walk_files(d, ["tres", "tscn", "gd", "gdshader", "res", "cfg"], files)
	var hits := PackedStringArray()
	for f in files:
		var txt: String = FileAccess.get_file_as_string(f)
		if txt.contains("_4dir_176x152.png") or txt.contains("animations/swim/") or txt.contains("texture_sources"):
			hits.append(f)
	var gone := true
	for f in man["fontes"]:
		gone = gone and not ResourceLoader.exists(str(f["caminho_na_0102"])) and not FileAccess.file_exists(str(f["caminho_na_0102"]))
	check("A nenhuma textura ativa depende de folha migrada: %d arquivos do runtime (assets, scenes, data, scripts) lidos, nenhum cita as folhas nem a pasta das fontes; elas não existem mais no runtime" % files.size(),
			hits.is_empty() and gone and files.size() > 50, ", ".join(hits))
	# fontes fora do runtime e da exportação
	# (a exportação em si é conferida fora daqui, com um .pck de teste: ver docs/0103_RELATORIO_OTIMIZACAO.md)
	var first_src: String = "res://" + str(man["fontes"][0]["arquivo"])
	check("A fontes fora do runtime: .gdignore em tools/texture_sources/, player01_original/ e tools/texture_optimization/ (o Godot não importa nem exporta pastas com .gdignore)",
			FileAccess.file_exists("res://tools/texture_sources/.gdignore") and FileAccess.file_exists(SRC_ROOT + ".gdignore")
			and FileAccess.file_exists("res://tools/texture_optimization/.gdignore") and FileAccess.file_exists(first_src))
	var shadow: Sprite2D = player.get_node("GroundShadow") as Sprite2D
	check("A a sombra do chão (1 quadro, Sprite2D à parte no player.tscn) continua a mesma textura, fora do atlas",
			shadow != null and shadow.texture != null and shadow.texture.resource_path == SHADOW_PATH)


func _test_atlas_b(man: Dictionary) -> void:
	var tight := true
	var inside := true
	var off_ok := true
	var trimmed: int = 0
	var bad := PackedStringArray()
	for q in man["quadros"]:
		var page: Image = _raw(str(q["pagina"]))
		var r: Rect2i = _rect_of(q["regiao_atlas"])
		var mg: Rect2i = _rect_of(q["margem"])
		var d: Array = q["desenho"]
		var rec: Array = q["recorte"]
		if page == null:
			tight = false
			bad.append("sem página " + str(q["pagina"]))
			continue
		# recorte justo: o menor retângulo com tudo o que está desenhado, estendido só até coordenadas pares (escala 0,5 +
		# snap_2d_vertices_to_pixel: cantos em coordenada par caem em pixel inteiro, como os do quadro 176 x 152)
		var cell: Image = _raw("res://" + str(q["fonte"])).get_region(_rect_of(q["fonte_regiao"]))
		var used: Rect2i = cell.get_used_rect()
		var x0: int = maxi(0, used.position.x - BORDER)
		var y0: int = maxi(0, used.position.y - BORDER)
		var x1: int = mini(176, used.end.x + BORDER)
		var y1: int = mini(152, used.end.y + BORDER)
		x0 -= x0 % ALIGN
		y0 -= y0 % ALIGN
		x1 = mini(176, x1 + (ALIGN - x1 % ALIGN) % ALIGN)
		y1 = mini(152, y1 + (ALIGN - y1 % ALIGN) % ALIGN)
		if used.size == Vector2i.ZERO:
			x0 = 0
			y0 = 0
			x1 = ALIGN
			y1 = ALIGN
		if Rect2i(mg.position, r.size) != Rect2i(x0, y0, x1 - x0, y1 - y0) or mg.position.x % ALIGN != 0 or mg.position.y % ALIGN != 0 \
				or r.size.x % ALIGN != 0 or r.size.y % ALIGN != 0:
			tight = false
			bad.append("folga ou alinhamento: %s (desenho %s, recorte %s)" % [_where(q), used, Rect2i(mg.position, r.size)])
		if page.get_region(r).get_used_rect() != Rect2i(used.position - mg.position, used.size):
			tight = false
			bad.append("conteúdo deslocado: " + _where(q))
		# tudo o que está desenhado na folha original fica dentro do recorte (nenhum pixel isolado descartado)
		cell.fill_rect(Rect2i(mg.position, r.size), Color(0, 0, 0, 0))
		if not cell.is_invisible():
			inside = false
			bad.append("pixel fora do recorte: " + _where(q))
		if int(d[0]) != r.size.x or int(d[1]) != r.size.y or mg.position != Vector2i(int(rec[0]), int(rec[1])) or mg.size != Vector2i(176, 152) - r.size:
			off_ok = false
			bad.append("deslocamento: " + _where(q))
		if r.size != Vector2i(176, 152):
			trimmed += 1
	check("B nada descartado: em todos os 1012 quadros, todo pixel desenhado da folha original (contorno, sombra, alfa 253/254, pixel solto) cai dentro do recorte", inside, ", ".join(bad.slice(0, 5)))
	check("B recorte justo: cada região = o menor retângulo com tudo o que está desenhado + 1 pixel transparente em volta, estendido só até coordenadas pares (escala 0,5 + snap de vértices; %d de 1012 quadros recortados)" % trimmed,
			tight and trimmed == 1012 and int(read_json(OPT_CONFIG).get("alinhamento_recorte", 0)) == ALIGN
			and int(read_json(OPT_CONFIG).get("borda_transparente", -1)) == BORDER, ", ".join(bad.slice(0, 5)))
	check("B deslocamento do recorte guardado: margin = (deslocamento, 176 - largura, 152 - altura) em todos os quadros", off_ok)
	# origem dos pés: quadro lógico 176 x 152 e a cena do jogador igual à da 0.10.2
	var size_ok := true
	for at in _atlas_by_path().values():
		size_ok = size_ok and Vector2i((at as AtlasTexture).get_size()) == Vector2i(176, 152) and not (at as AtlasTexture).filter_clip
	var spr: AnimatedSprite2D = player.get_node("Sprite")
	var layers_ok := true
	for ln in LAYERS:
		var l: AnimatedSprite2D = spr.get_node(ln)
		layers_ok = layers_ok and l.offset == Vector2(0, -20) and l.centered and l.scale == Vector2.ONE and l.use_parent_material
	check("B origem dos pés (88, 128) mantida: todo quadro continua 176 x 152 (centralizado), corpo na posição (0, -14), escala 0,5, offset (0, -20); camadas com offset (0, -20)",
			size_ok and spr.centered and spr.position == Vector2(0, -14) and spr.scale == Vector2(0.5, 0.5) and spr.offset == Vector2(0, -20) and layers_ok
			and _v2i(man.get("origem_dos_pes", [])) == Vector2i(88, 128) and _v2i(man.get("quadro_logico", [])) == Vector2i(176, 152))


func _test_atlas_c(man: Dictionary) -> void:
	var cfg: Dictionary = read_json(OPT_CONFIG)
	var gap: int = int(cfg.get("espacamento", 0))
	var params0102: Dictionary = {}
	var same_src_params := true
	for f in man["fontes"]:
		var p: Dictionary = f.get("importacao_0102", {})
		if params0102.is_empty():
			params0102 = p
		same_src_params = same_src_params and p == params0102
	var pages_ok := true
	var import_ok := true
	var sha_ok := true
	var dims := PackedStringArray()
	for pg in man["paginas"]:
		var path: String = "res://" + str(pg["caminho"])
		var t: Texture2D = load(path)
		var img: Image = t.get_image() if t != null else null
		var w: int = int(pg["largura"])
		var h: int = int(pg["altura"])
		dims.append("%s %dx%d" % [str(pg["grupo"]), w, h])
		pages_ok = pages_ok and img != null and img.get_size() == Vector2i(w, h) and [512, 1024, 2048].has(w) and h <= 2048 \
				and img.get_format() == Image.FORMAT_RGBA8 and not img.has_mipmaps()
		import_ok = import_ok and _import_params(path + ".import") == params0102
		sha_ok = sha_ok and FileAccess.get_sha256(path) == str(pg["sha256"])
	check("C as 5 páginas carregam: RGBA8, sem mipmaps, largura 512/1024/2048, no máximo 2048 x 2048 (%s)" % ", ".join(dims),
			pages_ok and (man["paginas"] as Array).size() == 5)
	check("C importação das páginas = a das 41 folhas da 0.10.2 (sem perdas, sem mipmaps, fix_alpha_border, sem pré-multiplicar, sem limite de tamanho)",
			import_ok and same_src_params and str(params0102.get("compress/mode", "")) == "0" and str(params0102.get("mipmaps/generate", "")) == "false")
	check("C páginas = as geradas (SHA-256 do manifesto); filtro do projeto nearest",
			sha_ok and int(ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter", -1)) == 0)
	# compensação do 1e-5 que o shader 2D soma à coordenada de textura (snap de vértices ligado): a origem da região de
	# cada quadro leva 1e-5 x (tamanho da folha original - tamanho da página) pixels, em múltiplos de 1/4096
	var bias: float = float(cfg.get("compensar_vies_uv", 0.0))
	var by_path: Dictionary = _atlas_by_path()
	var comp_ok := bias == 1e-5 and bool(ProjectSettings.get_setting("rendering/2d/snap/snap_2d_vertices_to_pixel", false))
	var comp_max: float = 0.0
	var comp_bad := PackedStringArray()
	var sheet_size: Dictionary = {}
	for f in man["fontes"]:
		sheet_size[str(f["arquivo"])] = Vector2(float(f["largura"]), float(f["altura"]))
	var page_size: Dictionary = {}
	for pg in man["paginas"]:
		page_size["res://" + str(pg["caminho"])] = Vector2(float(pg["largura"]), float(pg["altura"]))
	for q in man["quadros"]:
		var at: AtlasTexture = by_path.get("res://%s::%s" % [q["spriteframes"], q["sub"]])
		var want: Vector2 = ((sheet_size[str(q["fonte"])] - page_size[str(q["pagina"])]) * bias * 4096.0).round() / 4096.0
		var r: Rect2i = _rect_of(q["regiao_atlas"])
		if at == null or at.region.position != Vector2(r.position) + want or at.region.size != Vector2(r.size):
			comp_ok = false
			comp_bad.append(_where(q))
		comp_max = maxf(comp_max, maxf(absf(want.x), absf(want.y)))
	check("C compensação do 1e-5 do shader 2D: origem de cada região = região na página + 1e-5 x (folha original - página) em múltiplos de 1/4096 (maior: %.4f px)" % comp_max,
			comp_ok and comp_max < 0.02, ", ".join(comp_bad.slice(0, 5)))
	# regiões: dentro da página, sem sobreposição, com espaçamento vazio entre elas, e nada fora delas
	var by_page: Dictionary = {}
	for q in man["quadros"]:
		var regs: Dictionary = by_page.get(str(q["pagina"]), {})
		regs[_rect_of(q["regiao_atlas"])] = true
		by_page[str(q["pagina"])] = regs
	var overlap := PackedStringArray()
	var bleed := PackedStringArray()
	var unique: int = 0
	for path in by_page.keys():
		var page: Image = _raw(path)
		var regs: Array = (by_page[path] as Dictionary).keys()
		unique += regs.size()
		regs.sort_custom(func(a, b): return a.position.y < b.position.y or (a.position.y == b.position.y and a.position.x < b.position.x))
		for i in regs.size():
			var a: Rect2i = regs[i]
			if a.position.x < 0 or a.position.y < 0 or a.end.x > page.get_width() or a.end.y > page.get_height():
				overlap.append("fora da página: %s %s" % [path.get_file(), a])
			for j in range(i + 1, regs.size()):
				var b: Rect2i = regs[j]
				if b.position.y >= a.end.y + gap:
					break
				if a.grow(gap).intersects(b) or b.grow(gap).intersects(a):
					overlap.append("%s %s %s" % [path.get_file(), a, b])
		var rest: Image = page.duplicate() as Image
		for r in regs:
			rest.fill_rect(r, Color(0, 0, 0, 0))
		if rest.get_data() != Image.create(page.get_width(), page.get_height(), false, Image.FORMAT_RGBA8).get_data():
			bleed.append(path.get_file())
	check("C %d regiões únicas (1012 quadros; %d dividem a região de um quadro idêntico) dentro das páginas, sem sobreposição e com %d px vazios entre elas" % [
			unique, 1012 - unique, gap], overlap.is_empty() and unique == int((man["resumo"] as Dictionary)["conteudos_unicos"]) and gap >= 4,
			", ".join(overlap.slice(0, 5)))
	check("C sem vazamento: fora das regiões as páginas são só (0, 0, 0, 0)", bleed.is_empty(), ", ".join(bleed))


func _test_atlas_d(man: Dictionary) -> void:
	var by_path: Dictionary = _atlas_by_path()
	var raw_diff: int = 0
	var imp_diff: int = 0
	var first := ""
	var marks_ok := true
	var marks_frames: int = 0
	var order_ok := true
	for q in man["quadros"]:
		var at: AtlasTexture = by_path.get("res://%s::%s" % [q["spriteframes"], q["sub"]])
		var sheet: String = "res://" + str(q["fonte"])
		var cell: Rect2i = _rect_of(q["fonte_regiao"])
		if at == null:
			raw_diff += 1
			continue
		# PNG: região do atlas colada na margem, num quadro 176 x 152 vazio = quadro da folha original (R, G, B, A)
		var rebuilt := Image.create(176, 152, false, Image.FORMAT_RGBA8)
		rebuilt.blit_rect(_raw(str(q["pagina"])), _page_rect(at), Vector2i(at.margin.position))
		var orig: Image = _raw(sheet).get_region(cell)
		if rebuilt.get_data() != orig.get_data():
			for y in 152:
				for x in 176:
					if rebuilt.get_pixel(x, y).to_rgba32() != orig.get_pixel(x, y).to_rgba32():
						raw_diff += 1
						if first == "":
							first = "%s pixel (%d, %d) da folha %s" % [_where(q), x, y, sheet.get_file()]
		# textura importada (o que o Godot desenha)
		var di: int = _frame_diff(at, sheet, cell)
		if di != 0:
			imp_diff += maxi(di, 1)
			if first == "":
				first = "importada: %s" % _where(q)
		# marcas da natação: as mesmas quantidades de alfa 255, 254, 253 (e 0) quadro a quadro
		var hb: Dictionary = _alpha_hist(orig, Rect2i(0, 0, 176, 152))
		var ha: Dictionary = _alpha_hist(rebuilt, Rect2i(0, 0, 176, 152))
		if int(hb[253]) + int(hb[254]) > 0:
			marks_frames += 1
		if hb != ha or int(ha["outro"]) != 0:
			marks_ok = false
		# ordem: quadro i da animação <grupo>_<direção> = coluna i, linha da direção (baixo, cima, esquerda, direita)
		for u in q["usos"]:
			var row: int = SWIM_DIRS4.find(str(u["direcao"]))
			order_ok = order_ok and row >= 0 and cell.position == Vector2i(int(u["indice"]) * 176, row * 152)
	check("D PNG: os 1012 quadros refeitos do atlas = quadro da folha original em R, G, B e A, pixel a pixel (27.073.024 pixels): %d diferentes" % raw_diff,
			raw_diff == 0, first)
	check("D textura importada (o que o Godot desenha): dentro do recorte R, G, B e A iguais aos da folha da 0.10.2, fora dele alfa 0: %d diferentes" % imp_diff,
			imp_diff == 0, first)
	check("D natação: alfa 255, 254 e 253 com as mesmas quantidades quadro a quadro (%d quadros com marca: corpo e 2 armaduras, nadar e boiar); só 0, 253, 254 e 255 (nada semitransparente, sem pré-multiplicação)" % marks_frames,
			marks_ok and marks_frames == 240)
	check("D cada quadro vem da coluna do índice e da linha da direção (baixo, cima, esquerda, direita) da folha original: nada trocado", order_ok)


func _test_atlas_e(man: Dictionary) -> void:
	var res_ok := true
	var bad := PackedStringArray()
	for item in man["spriteframes"]:
		var rt: String = FileAccess.get_file_as_string("res://" + str(item["runtime"]))
		var orig: String = FileAccess.get_file_as_string("res://" + str(item["origem"]))
		var a: int = rt.find("\n[resource]\n")
		var b: int = orig.find("\n[resource]\n")
		if a < 0 or b < 0 or rt.substr(a) != orig.substr(b) or FileAccess.get_sha256("res://" + str(item["origem"])) != str(item["origem_sha256"]):
			res_ok = false
			bad.append(str(item["runtime"]).get_file())
	check("E a parte [resource] dos 8 SpriteFrames do jogo é byte a byte a da 0.10.2 (nomes, ordem dos quadros, duração, FPS, repetição)", res_ok, ", ".join(bad))
	var props_ok := true
	var dirs_ok := true
	var flip_ok := true
	for item in man["spriteframes"]:
		var sf: SpriteFrames = load("res://" + str(item["runtime"]))
		var bases: Dictionary = {}
		for a in item["animacoes"]:
			var n: String = str(a["nome"])
			props_ok = props_ok and sf.has_animation(n) and sf.get_frame_count(n) == int(a["quadros"]) \
					and is_equal_approx(sf.get_animation_speed(n), float(a["fps"])) and sf.get_animation_loop(n) == bool(a["repete"])
			for i in sf.get_frame_count(n):
				props_ok = props_ok and is_equal_approx(sf.get_frame_duration(n, i), 1.0)
				var at := sf.get_frame_texture(n, i) as AtlasTexture
				flip_ok = flip_ok and at != null and at.region.size.x > 0 and at.region.size.y > 0
			var d: String = n.get_slice("_", n.get_slice_count("_") - 1)
			if not SWIM_DIRS4.has(d):
				dirs_ok = false
			var base: String = n.trim_suffix("_" + d)
			bases[base] = int(bases.get(base, 0)) + 1
		for base in bases.keys():
			dirs_ok = dirs_ok and int(bases[base]) == 4
	check("E nomes, quantidade de quadros, FPS, repetição e duração 1,0 de cada animação iguais aos da origem", props_ok)
	check("E todas as animações nas 4 direções (down, up, left, right), cada uma com a sua folha: nenhuma espelhada (regiões positivas, sem flip)", dirs_ok and flip_ok)


# ---------------------------------------------------------------- F: no jogo, sem janela

## Problemas do quadro atual: o corpo e cada camada visível mostram o quadro certo da folha original da camada certa,
## em sincronia com o corpo, com a mesma escala e o mesmo shader.
func _state_problems(label: String, want_water: bool) -> PackedStringArray:
	var out := PackedStringArray()
	var spr: AnimatedSprite2D = player.get_node("Sprite")
	var mat: ShaderMaterial = _swim_mat()
	if spr.scale != Vector2(0.5, 0.5) or spr.offset != Vector2(0, -20) or spr.flip_h or spr.flip_v:
		out.append("%s: escala/offset/flip do corpo" % label)
	if mat == null or mat.shader == null or mat.shader.resource_path != "res://assets/shaders/player_swim.gdshader":
		out.append("%s: shader do corpo" % label)
	var nodes: Array = [spr]
	for ln in LAYERS:
		nodes.append(spr.get_node(ln))
	for n in nodes:
		var s: AnimatedSprite2D = n
		if not s.visible:
			continue
		if s != spr and (s.animation != spr.animation or s.frame != spr.frame or not s.use_parent_material or s.flip_h):
			out.append("%s: %s fora de sincronia (%s %d x %s %d)" % [label, s.name, s.animation, s.frame, spr.animation, spr.frame])
		var at := s.sprite_frames.get_frame_texture(s.animation, s.frame) as AtlasTexture if s.sprite_frames != null else null
		var src: Dictionary = _src_of(at)
		if src.is_empty():
			out.append("%s: %s sem quadro do atlas (%s %d)" % [label, s.name, s.animation, s.frame])
			continue
		var ok_dir := false
		for frag in LAYER_SOURCES[String(s.name)]:
			ok_dir = ok_dir or str(src["path"]).contains(frag)
		var q: Dictionary = _amanifest_index().get(at.resource_path, {})
		var used_here := false
		for u in q.get("usos", []):
			used_here = used_here or (str(u["animacao"]) == String(s.animation) and int(u["indice"]) == s.frame)
		if not ok_dir or not used_here:
			out.append("%s: %s mostra %s %s (esperado %s quadro %d)" % [label, s.name, str(src["path"]).get_file(), src["region"], s.animation, s.frame])
		if not str(src["atlas_path"]).contains("/atlas/"):
			out.append("%s: %s não desenha pelo atlas" % [label, s.name])
	if want_water:
		for ln in ["WeaponLayer", "ToolLayer"]:
			if (spr.get_node(ln) as CanvasItem).visible:
				out.append("%s: %s visível na água" % [label, ln])
	return out


var _aidx: Dictionary = {}
var _probe: Node = null


## Espera o fim do processamento do quadro (depois do _process de todos os nós, inclusive o PlayerVisuals que copia
## animação e quadro do corpo para as camadas): o estado lido é o que vai ser desenhado.
func _end_of_frame() -> void:
	if _probe == null:
		var gd := GDScript.new()
		gd.source_code = "extends Node\nsignal done\nfunc _process(_d: float) -> void:\n\tdone.emit()\n"
		gd.reload()
		_probe = Node.new()
		_probe.set_script(gd)
		_probe.process_priority = 1000000
		root.add_child(_probe)
	await _probe.done


func _amanifest_index() -> Dictionary:
	if _aidx.is_empty():
		for q in _amanifest()["quadros"]:
			_aidx["res://%s::%s" % [q["spriteframes"], q["sub"]]] = q
	return _aidx


func _equip_set(list: Array) -> void:
	for slot in ["armor", "weapon", "tool"]:
		if str(game.equipment.get_equipped_id(slot)) != "":
			game.unequip_item(slot)
	for id in list:
		var idx: int = inv_index(id)
		if idx < 0:
			game.inventory.add_item(id, 1)
			idx = inv_index(id)
		game.equip_item(idx)
	await frames(2)


## Amostra por quadro de física durante `secs` com o joystick em `dir` (ou parado) ou até `until` ficar verdadeiro.
func _watch(label: String, dir: Vector2, secs: float, want_water: bool, until: Callable = Callable()) -> Dictionary:
	var spr: AnimatedSprite2D = player.get_node("Sprite")
	var probs := PackedStringArray()
	var anims: Dictionary = {}
	var frames_seen: Dictionary = {}
	player.call("set_touch_vector", dir)
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(secs * 1000.0):
		await _end_of_frame()
		probs.append_array(_state_problems(label, want_water))
		anims[String(spr.animation)] = true
		frames_seen["%s:%d" % [spr.animation, spr.frame]] = true
		if until.is_valid() and bool(until.call()):
			break
	return {"problems": probs, "anims": anims.keys(), "frames": frames_seen.size()}


func _test_atlas_f_states() -> void:
	var spr: AnimatedSprite2D = player.get_node("Sprite")
	var s: RefCounted = src()
	var land: Vector2i = _free_near(s, Vector2i(113, 560), 12)
	await go_to(_feet_of(land))
	player.call("teleport_to", _feet_of(land))
	# andar nas 4 direções com túnica acolchoada + espada (camadas na frente e atrás conforme a direção)
	await _equip_set(["padded_tunic", "simple_sword"])
	var all_probs := PackedStringArray()
	var walk_frames: int = 0
	var walk_anims: Array = []
	for d in [Vector2.DOWN, Vector2.RIGHT, Vector2.UP, Vector2.LEFT]:
		var r: Dictionary = await _watch("andando", d, 0.5, false)
		all_probs.append_array(r["problems"])
		walk_frames += int(r["frames"])
		walk_anims.append_array(r["anims"])
	player.call("set_touch_vector", Vector2.ZERO)
	await frames(3)
	check("F andar nas 4 direções (túnica acolchoada + espada): corpo, armadura e espada mostram o quadro certo do atlas, em sincronia (%d quadros, %s)" % [walk_frames, ", ".join(walk_anims)],
			all_probs.is_empty() and walk_frames >= 12 and walk_anims.has("walk_down") and walk_anims.has("walk_left"), ", ".join(all_probs.slice(0, 4)))
	# atacar: o golpe de verdade precisa de um inimigo perto (testado em play010); aqui toca o visual do ataque
	all_probs.clear()
	player.call("_play_attack_animation")
	var ra: Dictionary = await _watch("atacando", Vector2.ZERO, 0.6, false)
	check("F atacar com espada: attack_* com corpo, armadura e espada do atlas (%d quadros)" % int(ra["frames"]),
			(ra["problems"] as PackedStringArray).is_empty() and str(ra["anims"]).contains("attack_") and int(ra["frames"]) >= 3, ", ".join((ra["problems"] as PackedStringArray).slice(0, 4)))
	await frames(10)
	# cortar, minerar e construir com peitoral de madeira + espada de madeira (a arma some durante a coleta)
	var acts := [["basic_axe", ItemData.ToolType.AXE, "harvest_axe_"], ["basic_pickaxe", ItemData.ToolType.PICKAXE, "harvest_pickaxe_"],
			["construction_hammer", ItemData.ToolType.HAMMER, "build_"]]
	for act in acts:
		await _equip_set(["wooden_chestplate", "wooden_sword", act[0]])
		if int(act[1]) == ItemData.ToolType.HAMMER:
			player.call("play_build", player.global_position + Vector2(40, 0))
		else:
			player.call("play_harvest", int(act[1]))
		var rh: Dictionary = await _watch("ação", Vector2.ZERO, 0.8, false)
		var tool_seen: bool = (spr.get_node("ToolLayer") as CanvasItem).visible or str(rh["anims"]).contains(str(act[2]))
		check("F %s%s (peitoral de madeira + espada de madeira): corpo, armadura e ferramenta do atlas, quadro certo e em sincronia (%d quadros)" % [act[2], "*", int(rh["frames"])],
				(rh["problems"] as PackedStringArray).is_empty() and str(rh["anims"]).contains(str(act[2])) and tool_seen and int(rh["frames"]) >= 3,
				", ".join((rh["problems"] as PackedStringArray).slice(0, 4)))
		if player.has_method("cancel_build"):
			player.call("cancel_build")
		await frames(20)
	# água: entrar, nadar, boiar, trocar de direção e sair, com túnica acolchoada + espada + machado (somem na água)
	await _equip_set(["padded_tunic", "simple_sword", "basic_axe"])
	var lanes: Array = _swim_lanes(s, Vector2i(113, 568), 14, Vector2i(0, 1), 4)
	var lane: Dictionary = {}
	for l in lanes:
		if _lane_clear(_feet_of(l["start"]), _feet_of(l["deep"])):
			lane = l
			break
	if not check("F faixa de entrada no lago azul", not lane.is_empty()):
		return
	await go_to(_feet_of(lane["start"]))
	player.call("teleport_to", _feet_of(lane["start"]))
	await frames(3)
	var re: Dictionary = await _watch("entrando", Vector2.DOWN, 4.0, false, func(): return str(player.call("get_swim_state_name")) == "SWIMMING")
	var probs_e := PackedStringArray()
	for p in re["problems"]:
		if not String(p).contains("visível na água"):
			probs_e.append(p)
	check("F entrar na água (swim_wade): corpo e armadura do atlas, em sincronia (%s)" % ", ".join(re["anims"]),
			probs_e.is_empty() and str(re["anims"]).contains("swim_wade_"), ", ".join(probs_e.slice(0, 4)))
	var rs: Dictionary = await _watch("nadando", Vector2.DOWN, 0.6, true)
	var rr: Dictionary = await _watch("trocando de direção", Vector2.RIGHT, 0.5, true)
	var rf: Dictionary = await _watch("boiando", Vector2.ZERO, 0.8, true)
	var water_probs := PackedStringArray()
	water_probs.append_array(rs["problems"])
	water_probs.append_array(rr["problems"])
	water_probs.append_array(rf["problems"])
	check("F nadar, trocar de direção e boiar: braçada e boiar próprios do atlas (corpo e túnica no quadro certo), espada e machado escondidos (%s)" % ", ".join(
			(rs["anims"] as Array) + (rr["anims"] as Array) + (rf["anims"] as Array)),
			water_probs.is_empty() and str(rs["anims"]).contains("swim_down") and str(rr["anims"]).contains("swim_right")
			and str(rf["anims"]).contains("swim_idle_") and int(rs["frames"]) >= 4, ", ".join(water_probs.slice(0, 4)))
	var rx: Dictionary = await _watch("saindo", Vector2.UP, 5.0, false, func(): return str(player.call("get_swim_state_name")) == "NORMAL")
	var probs_x := PackedStringArray()
	for p in rx["problems"]:
		if not String(p).contains("visível na água"):
			probs_x.append(p)
	player.call("set_touch_vector", Vector2.ZERO)
	await frames(4)
	check("F sair da água: volta a andar em terra com espada e túnica do atlas (%s)" % ", ".join(rx["anims"]),
			probs_x.is_empty() and str(player.call("get_swim_state_name")) == "NORMAL" and (spr.get_node("WeaponLayer") as CanvasItem).visible
			and _state_problems("terra de novo", false).is_empty(), ", ".join(probs_x.slice(0, 4)))
	# trocar de direção em terra sem recomeçar a animação nem dessincronizar as camadas
	var rd := PackedStringArray()
	for d in [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN]:
		var r2: Dictionary = await _watch("trocando de direção em terra", d, 0.3, false)
		rd.append_array(r2["problems"])
	player.call("set_touch_vector", Vector2.ZERO)
	check("F trocar de direção em terra (esquerda, cima, direita, baixo): camadas no quadro certo do atlas, em sincronia", rd.is_empty(), ", ".join(rd.slice(0, 4)))


# ---------------------------------------------------------------- F renderizado (precisa de janela)

## SpriteFrames como na 0.10.2: os mesmos nomes, FPS, repetição e durações, cada quadro com a folha original inteira
## (ImageTexture com os bytes que o importador da 0.10.2 gerava) e a região 176 x 152 do quadro.
func _old_frames(sf: SpriteFrames) -> SpriteFrames:
	if sf == null:
		return null
	if _old_cache.has(sf.resource_path):
		return _old_cache[sf.resource_path]
	var old := SpriteFrames.new()
	for anim in sf.get_animation_names():
		if not old.has_animation(anim):
			old.add_animation(anim)
		old.set_animation_speed(anim, sf.get_animation_speed(anim))
		old.set_animation_loop(anim, sf.get_animation_loop(anim))
		for i in sf.get_frame_count(anim):
			var s: Dictionary = _src_of(sf.get_frame_texture(anim, i) as AtlasTexture)
			var o := AtlasTexture.new()
			if not _sheet_tex.has(s["path"]):
				_sheet_tex[s["path"]] = ImageTexture.create_from_image(_image(s["path"]))
			o.atlas = _sheet_tex[s["path"]]
			o.region = Rect2(s["region"])
			old.add_frame(anim, o, sf.get_frame_duration(anim, i))
	if not sf.has_animation("default") and old.has_animation("default"):
		old.remove_animation("default")
	_old_cache[sf.resource_path] = old
	return old


## Controle da varredura de câmera: os quadros do atlas SEM a compensação do 1e-5 (origem da região arredondada).
func _uncomp_frames(sf: SpriteFrames) -> SpriteFrames:
	if sf == null:
		return null
	var key: String = sf.resource_path + "|sem_compensacao"
	if _old_cache.has(key):
		return _old_cache[key]
	var out := SpriteFrames.new()
	for anim in sf.get_animation_names():
		if not out.has_animation(anim):
			out.add_animation(anim)
		out.set_animation_speed(anim, sf.get_animation_speed(anim))
		out.set_animation_loop(anim, sf.get_animation_loop(anim))
		for i in sf.get_frame_count(anim):
			var at := sf.get_frame_texture(anim, i) as AtlasTexture
			var o := AtlasTexture.new()
			o.atlas = at.atlas
			o.region = Rect2(_page_rect(at))
			o.margin = at.margin
			out.add_frame(anim, o, sf.get_frame_duration(anim, i))
	if not sf.has_animation("default") and out.has_animation("default"):
		out.remove_animation("default")
	_old_cache[key] = out
	return out


## Cópia do nó Sprite e das 3 camadas (mesma ordem de filhos), sem duplicate(): duplicar copiaria `animation` antes de
## `sprite_frames` nas camadas vazias e o Godot reclamaria de animação inexistente.
func _make_clone(spr: AnimatedSprite2D) -> AnimatedSprite2D:
	var clone := AnimatedSprite2D.new()
	for c in spr.get_children():
		if c is AnimatedSprite2D:
			var l := AnimatedSprite2D.new()
			l.name = c.name
			clone.add_child(l)
	return clone


## modo: 0 = os SpriteFrames do jogo (atlas), 1 = como na 0.10.2 (folhas inteiras), 2 = atlas sem a compensação (controle)
func _copy_sprite(from: AnimatedSprite2D, to: AnimatedSprite2D, modo: int) -> void:
	var sf: SpriteFrames = from.sprite_frames
	to.sprite_frames = sf if modo == 0 else (_old_frames(sf) if modo == 1 else _uncomp_frames(sf))
	if to.sprite_frames != null and to.sprite_frames.has_animation(from.animation):
		to.animation = from.animation
		to.set_frame_and_progress(from.frame, from.frame_progress)
	for prop in ["visible", "position", "offset", "scale", "rotation", "centered", "flip_h", "flip_v", "show_behind_parent",
			"use_parent_material", "material", "modulate", "self_modulate", "z_index", "z_as_relative", "texture_filter", "light_mask"]:
		to.set(prop, from.get(prop))
	for c in from.get_children():
		if c is AnimatedSprite2D and to.has_node(NodePath(c.name)):
			_copy_sprite(c, to.get_node(NodePath(c.name)), modo)


func _snap() -> Image:
	for i in 4:
		await process_frame
	var img: Image = root.get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	return img


func _img_diff(a: Image, b: Image) -> int:
	if a.get_size() != b.get_size():
		return -1
	if a.get_data() == b.get_data():
		return 0
	var n: int = 0
	var da: PackedByteArray = a.get_data()
	var db: PackedByteArray = b.get_data()
	var i: int = 0
	while i < da.size():
		if da[i] != db[i] or da[i + 1] != db[i + 1] or da[i + 2] != db[i + 2]:
			n += 1
		i += 4
	return n


## Compara a tela com o personagem do jogo (atlas) e com uma cópia parada dele usando as texturas da 0.10.2, no mesmo
## lugar, com o mesmo material e o tempo parado (Engine.time_scale = 0 para o TIME dos shaders, as águas e a câmera).
func _render_case(label: String, zooms: Array) -> void:
	var spr: AnimatedSprite2D = player.get_node("Sprite")
	var cam: Camera2D = root.get_viewport().get_camera_2d()
	player.set_physics_process(false)
	player.set_process(false)
	Engine.time_scale = 0.0
	var info: String = "%s | %s %d | %s" % [str(player.call("get_swim_state_name")), spr.animation, spr.frame,
			"/".join([game.equipment.get_equipped_id("armor"), game.equipment.get_equipped_id("weapon"), game.equipment.get_equipped_id("tool")])]
	var vis := PackedStringArray()
	for ln in LAYERS:
		if (spr.get_node(ln) as CanvasItem).visible:
			vis.append(ln)
	for z in zooms:
		var old_zoom: Vector2 = cam.zoom
		cam.zoom = Vector2(z, z)
		cam.reset_smoothing()
		var a: Image = await _snap()
		var a2: Image = await _snap()
		spr.visible = false
		var empty: Image = await _snap()
		var clone := _make_clone(spr)
		player.add_child(clone)
		player.move_child(clone, spr.get_index() + 1)
		_copy_sprite(spr, clone, 0)
		clone.visible = true
		var c_new: Image = await _snap()
		_copy_sprite(spr, clone, 1)
		clone.visible = true
		var b: Image = await _snap()
		clone.queue_free()
		spr.visible = true
		await process_frame
		var d_static: int = _img_diff(a, a2)
		var d_clone: int = _img_diff(a, c_new)
		var d_old: int = _img_diff(a, b)
		var covered: int = _img_diff(a, empty)
		check("F tela %-44s zoom %.0f: atlas x 0.10.2 = %d pixels diferentes (personagem cobre %d pixels; cena parada %d; cópia fiel %d) [%s; camadas %s]" % [
				label, float(z), d_old, covered, d_static, d_clone, info, ",".join(vis)],
				d_old == 0 and d_static == 0 and d_clone == 0 and covered > 300)
		if _out_dir != "":
			_save_crop(label, z, a, b)
		cam.zoom = old_zoom
		cam.reset_smoothing()
	Engine.time_scale = 1.0
	player.set_physics_process(true)
	player.set_process(true)
	await frames(2)


## Varredura da câmera em posições fracionárias (zoom 1, o do jogo). Com o snap de vértices, o retângulo de cada quadro
## cai em pixel inteiro do MUNDO, mas a câmera pode parar em fração de pixel; aí o centro de cada pixel da tela lê a
## textura numa fração f do pixel da textura, a mesma em toda a figura: f = fração de (0,5 + 2 x centro da câmera).
## O shader 2D soma 1e-5 à coordenada de textura normalizada, ou seja, b = 1e-5 x tamanho da textura em pixels; o pixel
## lido é o de baixo/direita quando f + b passa de 1. Posições testadas (e = 1 - f):
##  - grade de 1/8 de pixel do mundo (16 posições, longe de qualquer borda);
##  - perto da borda: e dentro das faixas em que o atlas SEM a compensação (b da página != b da folha) lê o vizinho,
##    e longe dos empates (abaixo). Atlas x 0.10.2 tem de dar 0 aqui (critério); o controle sem compensação mostra que
##    a varredura enxerga o problema;
##  - empate: e = b da folha original (1e-5 x 704, 880, 1056, 1408, 1760 em x; 1e-5 x 608 em y): a 0.10.2 lê a menos de
##    0,0002 px da borda entre dois pixels e quem decide é o arredondamento do float de 32 bits da GPU, não a textura;
##    nenhum atlas reproduz isso (os números da conta são outros). Registrado à parte ([INFO] e documentação).
## Uma posição conta como empate se o e alcançado está a menos de 2 ulp da coordenada da câmera (+ 0,0005) de um b
## das folhas (a fração da câmera só anda em passos de 1 ulp do float: 0,00024 em x ~ 3600, 0,002 em y ~ 18000).
const SWEEP_EX: Array = [0.0058, 0.0122, 0.0158]
const SWEEP_EY: Array = [0.001, 0.0125, 0.014]
const SWEEP_TIE_X: Array = [0.00704, 0.0088, 0.01056, 0.01408, 0.0176]
const SWEEP_TIE_Y: Array = [0.00608]


func _ulp32(v: float) -> float:
	return pow(2.0, floor(log(maxf(absf(v), 1.0)) / log(2.0)) - 23.0)


func _tie_dist(e: float, ties: Array) -> float:
	var d: float = 1.0
	for t in ties:
		d = minf(d, absf(e - float(t)))
	return d


func _camera_sweep(label: String) -> void:
	if not is_equal_approx(root.get_viewport().get_final_transform().x.x, 2.0):
		print("[INFO] varredura de câmera pulada (%s): a conta de f vale para a escala 2 (janela 1280 x 720), escala atual %.2f" % [
				label, root.get_viewport().get_final_transform().x.x])
		return
	_sweeps += 1
	var spr: AnimatedSprite2D = player.get_node("Sprite")
	var cam: Camera2D = root.get_viewport().get_camera_2d()
	player.set_physics_process(false)
	player.set_process(false)
	Engine.time_scale = 0.0
	var zoom0: Vector2 = cam.zoom
	var offset0: Vector2 = cam.offset
	cam.zoom = Vector2.ONE
	cam.offset = Vector2.ZERO
	cam.reset_smoothing()
	await frames(2)
	var c0: Vector2 = cam.get_screen_center_position()
	var to_off := func(e: float, axis: int) -> float:
		return fposmod((0.5 - e) / 2.0 - fposmod(c0[axis], 0.5), 0.5)
	var targets: Array = []
	for iy in 4:
		for ix in 4:
			targets.append(Vector2(ix, iy) / 8.0)
	for ex in SWEEP_EX:
		targets.append(Vector2(to_off.call(ex, 0), 0.0))
	for ey in SWEEP_EY:
		targets.append(Vector2(0.0, to_off.call(ey, 1)))
	for ex in SWEEP_EX:
		for ey in SWEEP_EY:
			targets.append(Vector2(to_off.call(ex, 0), to_off.call(ey, 1)))
	for t in SWEEP_TIE_X:
		targets.append(Vector2(to_off.call(t, 0), 0.0))
	for t in SWEEP_TIE_Y:
		targets.append(Vector2(0.0, to_off.call(t, 1)))
	var info: String = "%s %d" % [spr.animation, spr.frame]
	var clone := _make_clone(spr)
	player.add_child(clone)
	player.move_child(clone, spr.get_index() + 1)
	var diff_total: int = 0
	var diff_cases: int = 0
	var ctrl_cases: int = 0
	var near: int = 0
	var stable: int = 0
	var ties: int = 0
	var tie_diff_cases: int = 0
	var tie_diff_px: int = 0
	for t in targets:
		cam.offset = t
		cam.reset_smoothing()
		var c: Vector2 = cam.get_screen_center_position()
		var e := Vector2(1.0 - fposmod(0.5 + 2.0 * c.x, 1.0), 1.0 - fposmod(0.5 + 2.0 * c.y, 1.0))
		var tol := Vector2(2.0 * _ulp32(c.x) + 0.0005, 2.0 * _ulp32(c.y) + 0.0005)
		var is_tie: bool = _tie_dist(e.x, SWEEP_TIE_X) < tol.x or _tie_dist(e.y, SWEEP_TIE_Y) < tol.y
		spr.visible = true
		clone.visible = false
		var a: Image = await _snap()
		spr.visible = false
		_copy_sprite(spr, clone, 1)
		clone.visible = true
		var b: Image = await _snap()
		_copy_sprite(spr, clone, 2)
		clone.visible = true
		var k: Image = await _snap()
		var d: int = _img_diff(a, b)
		var dk: int = _img_diff(b, k)
		if is_tie:
			ties += 1
			if d != 0:
				tie_diff_cases += 1
				tie_diff_px += d
			print("[INFO] empate %s: e = (%.5f, %.5f) atlas x 0.10.2 = %d pixels; sem compensação = %d" % [label, e.x, e.y, d, dk])
			continue
		stable += 1
		if e.x < 0.02 or e.y < 0.02:
			near += 1
		diff_total += d
		if d != 0:
			diff_cases += 1
			print("[INFO] diferença %s: e = (%.5f, %.5f) atlas x 0.10.2 = %d pixels" % [label, e.x, e.y, d])
		if dk != 0:
			ctrl_cases += 1
	clone.queue_free()
	spr.visible = true
	_sweep_control += ctrl_cases
	_sweep_ties += ties
	_sweep_tie_diff += tie_diff_cases
	_sweep_tie_px += tie_diff_px
	check("F câmera em %d posições fracionárias fora de empate (%d com o ponto lido a menos de 0,02 px da borda do pixel da textura), %s [%s]: atlas x 0.10.2 = %d pixels diferentes (%d posições); controle sem a compensação do 1e-5: %d posições diferentes" % [
			stable, near, label, info, diff_total, diff_cases, ctrl_cases], diff_total == 0 and near >= 12)
	print("[INFO] empates numéricos em %s: %d posições, %d com diferença (%d pixels)" % [label, ties, tie_diff_cases, tie_diff_px])
	cam.offset = offset0
	cam.zoom = zoom0
	cam.reset_smoothing()
	Engine.time_scale = 1.0
	player.set_physics_process(true)
	player.set_process(true)
	await frames(2)


func _save_crop(label: String, z: float, a: Image, b: Image) -> void:
	var k: float = float(a.get_width()) / root.get_visible_rect().size.x
	var p: Vector2 = player.get_global_transform_with_canvas().origin * k
	var half := Vector2i(int(70.0 * z * k * 0.5), int(70.0 * z * k * 0.5))
	var r := Rect2i(Vector2i(p) - Vector2i(half.x, int(half.y * 1.5)), Vector2i(half.x * 2, half.y * 2)).intersection(Rect2i(Vector2i.ZERO, a.get_size()))
	var name: String = label.to_lower().replace(" ", "_").replace(",", "").replace("(", "").replace(")", "").replace("+", "")
	a.get_region(r).save_png("%s/%s_zoom%d_atlas.png" % [_out_dir, name, int(z)])
	b.get_region(r).save_png("%s/%s_zoom%d_0102.png" % [_out_dir, name, int(z)])


func _hold_until(dir: Vector2, cond: Callable, max_s: float) -> bool:
	player.call("set_touch_vector", dir)
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(max_s * 1000.0):
		await physics_frame
		if bool(cond.call()):
			return true
	return bool(cond.call())


func _phase_atlas_render() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out_dir = a.substr(6)
			DirAccess.make_dir_recursive_absolute(_out_dir)
	if DisplayServer.get_name() == "headless":
		check("F renderizado precisa de janela (xvfb-run, sem --headless)", false)
		await finish()
		return
	await start_game()
	var spr: AnimatedSprite2D = player.get_node("Sprite")
	var s: RefCounted = src()
	var zooms: Array = [1.0, 3.0]
	var land: Vector2i = _free_near(s, Vector2i(113, 560), 12)
	await go_to(_feet_of(land))
	player.call("teleport_to", _feet_of(land))
	await frames(10)
	# terra
	await _equip_set([])
	await _render_case("terra parado sem equipamento", zooms)
	await _equip_set(["padded_tunic", "simple_sword"])
	await _hold_until(Vector2.RIGHT, func(): return spr.animation == &"walk_right" and spr.frame >= 2, 2.0)
	await _render_case("andando direita tunica + espada", zooms)
	await _camera_sweep("andando direita tunica + espada")
	await _equip_set(["wooden_chestplate", "wooden_sword"])
	await _hold_until(Vector2.UP, func(): return spr.animation == &"walk_up" and spr.frame >= 3, 2.0)
	await _render_case("andando cima madeira + espada de madeira", zooms)
	player.call("set_touch_vector", Vector2.ZERO)
	await frames(4)
	# correr: as animações run_* existem nos SpriteFrames, mas o jogo não as toca (só walk/idle): postas direto
	player.set_physics_process(false)
	spr.play(&"run_left")
	spr.set_frame_and_progress(3, 0.0)
	await frames(3)
	await _render_case("correndo esquerda (posta direto)", zooms)
	spr.play(&"idle_down")
	await frames(3)
	await _equip_set(["padded_tunic", "simple_sword"])
	player.call("_play_attack_animation")
	await _hold_until(Vector2.ZERO, func(): return String(spr.animation).begins_with("attack_") and spr.frame >= 2, 1.0)
	await _render_case("atacando tunica + espada", zooms)
	await frames(30)
	for act in [["basic_axe", ItemData.ToolType.AXE, "harvest_axe_", "cortando machado"],
			["basic_pickaxe", ItemData.ToolType.PICKAXE, "harvest_pickaxe_", "minerando picareta"],
			["construction_hammer", ItemData.ToolType.HAMMER, "build_", "construindo martelo"]]:
		await _equip_set(["wooden_chestplate", "wooden_sword", act[0]])
		if int(act[1]) == ItemData.ToolType.HAMMER:
			player.call("play_build", player.global_position + Vector2(-40, 0))
		else:
			player.call("play_harvest", int(act[1]))
		await _hold_until(Vector2.ZERO, func(): return String(spr.animation).begins_with(str(act[2])) and spr.frame >= 2, 1.0)
		await _render_case("%s + madeira" % act[3], zooms)
		if player.has_method("cancel_build"):
			player.call("cancel_build")
		await frames(30)
	# água azul: entrar, nadar, boiar, sair
	await _equip_set(["padded_tunic", "simple_sword", "basic_axe"])
	var lanes: Array = _swim_lanes(s, Vector2i(113, 568), 14, Vector2i(0, 1), 4)
	var lane: Dictionary = {}
	for l in lanes:
		if _lane_clear(_feet_of(l["start"]), _feet_of(l["deep"])):
			lane = l
			break
	if check("F faixa de entrada no lago azul", not lane.is_empty()):
		await go_to(_feet_of(lane["start"]))
		player.call("teleport_to", _feet_of(lane["start"]))
		await frames(5)
		await _hold_until(Vector2.DOWN, func(): return str(player.call("get_swim_state_name")) == "ENTERING_WATER" and float(player.call("get_submerge")) > 0.4, 4.0)
		await _render_case("entrando lago azul tunica", zooms)
		await _hold_until(Vector2.DOWN, func(): return str(player.call("get_swim_state_name")) == "SWIMMING" and String(spr.animation) == "swim_down" and spr.frame >= 3, 4.0)
		await _render_case("nadando lago azul tunica", zooms)
		await _camera_sweep("nadando lago azul tunica")
		player.call("set_touch_vector", Vector2.ZERO)
		await _equip_set(["wooden_chestplate"])
		await _hold_until(Vector2.ZERO, func(): return String(spr.animation).begins_with("swim_idle_") and spr.frame >= 4, 3.0)
		await _render_case("boiando lago azul madeira", zooms)
		await _equip_set(["padded_tunic", "simple_sword"])
		await _hold_until(Vector2.UP, func(): return str(player.call("get_swim_state_name")) == "EXITING_WATER" and float(player.call("get_submerge")) < 0.7, 5.0)
		await _render_case("saindo lago azul tunica", zooms)
		await _camera_sweep("saindo lago azul tunica")
		await _hold_until(Vector2.UP, func(): return str(player.call("get_swim_state_name")) == "NORMAL", 4.0)
		player.call("set_touch_vector", Vector2.ZERO)
	# rio dourado
	var gold: Vector2i = _open_deep_of(s, Vector2i(-161, 466), 1, 200, ["golden_deep_water"])
	if check("F água funda aberta no rio dourado", gold.x != 999999, str(gold)):
		await _equip_set([])
		await go_to(_feet_of(gold))
		player.call("teleport_to", _feet_of(gold))
		await frames(5)
		await _hold_until(Vector2.RIGHT, func(): return String(spr.animation) == "swim_right" and spr.frame >= 5, 1.5)
		await _render_case("nadando rio dourado sem armadura", zooms)
		player.call("set_touch_vector", Vector2.ZERO)
		await _equip_set(["padded_tunic"])
		await _hold_until(Vector2.ZERO, func(): return String(spr.animation).begins_with("swim_idle_") and spr.frame >= 2, 3.0)
		await _render_case("boiando rio dourado tunica", zooms)
	var stretch: float = root.get_viewport().get_final_transform().x.x
	print("[INFO] tela %s, escala %.2f" % [str(root.get_viewport().get_texture().get_size()), stretch])
	if _sweeps > 0 or is_equal_approx(stretch, 2.0):
		check("F a varredura de câmera enxerga o problema que a compensação resolve: sem ela, %d posições mudariam o pixel lido (tela %s, escala %.1f)" % [
				_sweep_control, str(root.get_viewport().get_texture().get_size()), stretch], _sweep_control > 0 and _sweeps == 3)
	print("[INFO] empates numéricos (registro, não é critério; ver docs/0103_RELATORIO_OTIMIZACAO.md): %d posições forçadas no empate, %d com diferença (%d pixels)" % [
			_sweep_ties, _sweep_tie_diff, _sweep_tie_px])
	await finish()


# ---------------------------------------------------------------- G: save real da 0.10.2

func _phase_atlas_save() -> void:
	var fx_world: Dictionary = read_json(FX_0102 + "world_save.json")
	var fx_char: Dictionary = read_json(FX_0102 + "save_game.json")
	var e: Dictionary = read_json(FX_0102 + "expect_persist010.json")
	check("G save da 0.10.2: arquivos de teste presentes (mundo versão 4, personagem versão 2)",
			int(fx_world.get("version", 0)) == 4 and int(fx_char.get("version", 0)) == 2 and not e.is_empty())
	var disk_before: String = FileAccess.get_file_as_string(SANDBOX + "world_save.json")
	await start_game()
	await frames(10)
	var p := Vector2(float(e["player"]["x"]), float(e["player"]["y"]))
	check("G abre sem migração: mesmo lugar (%s) no mapa overworld, arquivo do mundo intacto ao abrir" % p,
			player.global_position.distance_to(p) < 1.0 and str(world.call("current_map_id")) == "overworld"
			and FileAccess.get_file_as_string(SANDBOX + "world_save.json") == disk_before)
	check("G personagem da 0.10.2: nível %d, XP %d, vida %d" % [int(fx_char["level"]), int(fx_char["xp"]), int(fx_char["hp"])],
			int(game.progression.level) == int(fx_char["level"]) and int(game.progression.xp) == int(fx_char["xp"]) and int(game.current_health) == int(fx_char["hp"]),
			"%s %s %s" % [game.progression.level, game.progression.xp, game.current_health])
	check("G inventário e equipamentos iguais (%s)" % counts_key(owned_counts()),
			counts_key(owned_counts()) == counts_key(e["inventory"]) and str(game.equipment.get_equipped_id("weapon")) == "simple_sword"
			and str(game.equipment.get_equipped_id("tool")) == "basic_pickaxe" and str(game.equipment.get_equipped_id("armor")) == "")
	var b: Node = world.call("get_building")
	var pieces: Dictionary = b.get("pieces")
	var fx_structs: Dictionary = fx_world.get("structures", {})
	var n_pieces := 0
	var have := 0
	var benches: Array = []
	for id in fx_structs.keys():
		visit_structure(id)
		if str((fx_structs[id] as Dictionary).get("type", "")) == "workbench":
			benches.append(str(id))
		else:
			n_pieces += 1
			if pieces.has(id):
				have += 1
	var benches_have := 0
	for sid in benches:
		visit_structure(sid)
		if b.stream.benches.has(sid):
			benches_have += 1
	visit_structure(str(e["floor"]))
	check("G construções da 0.10.2 restauradas: %d de %d peças (casa, piso, porta) e %d de %d bancadas" % [have, n_pieces, benches_have, benches.size()],
			pieces.has(str(e["floor"])) and pieces.has(str(e["door"])) and benches.has(str(e["workbench"]))
			and have == n_pieces and n_pieces > 0 and benches_have == benches.size() and benches.size() > 0)
	# o personagem desenha pelos atlas (corpo e espada em terra; túnica ao vestir)
	await _end_of_frame()
	var probs: PackedStringArray = _state_problems("save 0.10.2", false)
	var spr: AnimatedSprite2D = player.get_node("Sprite")
	check("G o personagem do save da 0.10.2 desenha pelos atlas: corpo e espada no quadro certo (%s)" % spr.animation,
			probs.is_empty() and (spr.get_node("WeaponLayer") as CanvasItem).visible, ", ".join(probs))
	var idx: int = inv_index("padded_tunic")
	game.equip_item(idx)
	await frames(3)
	await _end_of_frame()
	probs = _state_problems("túnica no save 0.10.2", false)
	check("G vestindo a túnica do inventário do save: armadura do atlas alinhada e em sincronia", probs.is_empty()
			and (spr.get_node("ArmorLayer") as CanvasItem).visible, ", ".join(probs))
	game.unequip_item("armor")
	await frames(3)
	player.call("teleport_to", p)
	await frames(3)
	save_all()
	await frames(2)
	var w2: Dictionary = read_json(SANDBOX + "world_save.json")
	var c2: Dictionary = read_json(SANDBOX + "save_game.json")
	var raw: String = FileAccess.get_file_as_string(SANDBOX + "world_save.json") + FileAccess.get_file_as_string(SANDBOX + "save_game.json")
	var raw0: String = FileAccess.get_file_as_string(FX_0102 + "world_save.json") + FileAccess.get_file_as_string(FX_0102 + "save_game.json")
	check("G gravado de novo: mundo versão 4 e personagem versão 2, as mesmas chaves (nada novo no save)",
			int(w2.get("version", 0)) == 4 and int(c2.get("version", 0)) == 2 and _same_keys(w2, fx_world) and _same_keys(c2, fx_char)
			and _same_keys(w2.get("player", {}), fx_world.get("player", {})))
	check("G o save não guarda nada de textura (atlas, png, região, quadro) que a 0.10.2 não guardava",
			raw.countn("atlas") == raw0.countn("atlas") and raw.countn(".png") == raw0.countn(".png") and raw.countn("region") == raw0.countn("region")
			and raw.countn("frame") == raw0.countn("frame"))
	check("G personagem igual ao da 0.10.2 depois de gravar (nível, XP, vida, itens, equipamentos)",
			int(c2.get("level", -1)) == int(fx_char["level"]) and int(c2.get("xp", -1)) == int(fx_char["xp"]) and int(c2.get("hp", -1)) == int(fx_char["hp"])
			and counts_key(saved_owned_counts(c2)) == counts_key(saved_owned_counts(fx_char))
			and _sorted_json(c2.get("equipment", {})) == _sorted_json(fx_char.get("equipment", {})))
	await finish()
