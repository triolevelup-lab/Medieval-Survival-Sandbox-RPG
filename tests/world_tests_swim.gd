extends "res://tests/world_tests_0101.gd"
## Testes da NATAÇÃO PRÓPRIA (animações exportadas da Oficina de personagens). Mesmas utilidades e mesma pasta de teste
## (user://test_sandbox/) dos testes da 0.10.1. Rodam DENTRO do motor (Godot 4.3, sem janela): NÃO substituem o teste
## num aparelho Android.
##
## Uso (pelo tests/run_world_tests.sh):
##   godot --headless --path . --script res://tests/world_tests_swim.gd -- --test-saves --phase=<fase>
## Fases:
##   swimanim    A exportação (PNG, transparência, manifesto, quadros, FPS, origem dos pés, 4 direções, nomes);
##               B animação (braçada e boiar próprios nas 4 direções, sem caminhada disfarçada, repetição, entrada e
##               saída); C visual (cabeça fora d'água, corpo visível, sem corte, uma linha d'água só, shader ativo, sem
##               pulo de quadro); D controles (entrar e sair pelos 4 lados, soltar, retomar, trocar de direção, joystick
##               virtual de verdade, teclado); E cores (lago azul e rio dourado, rasas sem natação); F equipamentos (sem
##               armadura, túnica acolchoada, peitoral de madeira, arma e ferramenta escondidas na água, ajustes de terra
##               iguais); G regressão (ações bloqueadas, colisão, slime, velocidades, terra igual)
##   compat0101  H: depois de "clean --fixture=0101": o save REAL da 0.10.1 (gravado nadando) abre sem migração, já
##               nadando com as animações novas, e gravado de novo continua versão 4 sem nenhum dado de animação
##               (a fase swim0101_b da 0.10.1 roda em seguida no mesmo save)

## 0.10.3: as folhas de natação ORIGINAIS (e o manifesto da oficina) saíram do runtime e estão guardadas, sem nenhuma
## mudança, em tools/texture_sources/player01_original/ (pasta com .gdignore, mesmo caminho relativo de antes); o jogo
## desenha pelos atlas recortados. Estes testes continuam conferindo as folhas originais e, pelo manifesto do atlas, que
## cada quadro do jogo é exatamente o quadro certo da folha original.
const SWIM_ROOT := "res://tools/texture_sources/player01_original/assets/characters/player01/"
const SWIM_DIR := "res://tools/texture_sources/player01_original/assets/characters/player01/animations/swim/"
const SWIM_MANIFEST := "res://tools/texture_sources/player01_original/assets/characters/player01/animations/swim/metadata/swim_metadata.json"
const CLUB_MANIFEST := "res://tools/texture_sources/wildlife/layers.json"
const ATLAS_MANIFEST := "res://tools/texture_sources/player01_original/geracao/atlas_manifest.json"
const SWIM_DIRS4 := ["down", "up", "left", "right"]
## grupo -> [quadros, fps, repete, afundar (pixels locais), animação da oficina]
const GROUPS := {
	"swim": [10, 10.0, true, 40.0, "swim_crawl"],
	"swim_idle": [10, 7.0, true, 54.0, "swim_tread"],
	"swim_wade": [8, 5.0, true, 58.0, "swim_wade_deep"],
}
const LAYER_FRAMES := {
	"corpo": "res://assets/characters/player01/player01_base_frames.tres",
	"acolchoada": "res://assets/equipment/player01/player01_armor_frames.tres",
	"madeira": "res://assets/equipment/player01/player01_wooden_chestplate_frames.tres",
}
const LAYER_FILE := {"corpo": "character_base", "acolchoada": "armor/character_armor", "madeira": "wooden_chestplate/character_wooden_chestplate"}
const FX_0101 := "res://tests/fixtures/save_0101/"
## Cabeça fora d'água: pelo menos tantos pixels secos (alfa 255) na janela 7 x 7 em volta do centro da cabeça.
const HEAD_DRY_MIN := 15

var _imgs: Dictionary = {}
var _man: Dictionary = {}
var _atlas_idx: Dictionary = {}


func _run() -> void:
	match phase:
		"swimanim":
			await _phase_swimanim()
		"compat0101":
			await _phase_compat0101()
		_:
			await super._run()


# ---------------------------------------------------------------- utilidades

## Imagem de uma textura do projeto. 0.10.3: uma folha original guardada em tools/texture_sources/ (pasta fora da
## importação) é SEMPRE lida do PNG e recebe o mesmo fix_alpha_edges do importador (process/fix_alpha_border): o
## resultado é byte a byte a textura que a 0.10.2 importava (conferido nas 41 folhas com a importação da 0.10.2).
## Nunca pelo load(): o .import foi junto com a folha, mas a pasta tem .gdignore e o Godot não importa nada ali; num
## clone novo não existe o .ctex e o load() falha (só funcionaria com um cache velho da 0.10.2 em .godot/imported/).
func _image(path: String) -> Image:
	if not _imgs.has(path):
		var img: Image = null
		if path.begins_with("res://tools/texture_sources/"):
			if FileAccess.file_exists(path):
				img = Image.load_from_file(ProjectSettings.globalize_path(path))
				if img != null:
					img.convert(Image.FORMAT_RGBA8)
					img.fix_alpha_edges()
		elif ResourceLoader.exists(path):
			var t: Texture2D = load(path)
			img = t.get_image() if t != null else null
		elif FileAccess.file_exists(path):
			img = Image.load_from_file(ProjectSettings.globalize_path(path))
			if img != null:
				img.convert(Image.FORMAT_RGBA8)
				img.fix_alpha_edges()
		if img != null and img.get_format() != Image.FORMAT_RGBA8:
			img = img.duplicate()
			img.convert(Image.FORMAT_RGBA8)
		_imgs[path] = img
	return _imgs[path]


## 0.10.3: de qual folha ORIGINAL e de qual quadro 176 x 152 dela é um AtlasTexture do jogo, pelo manifesto do atlas
## (chave: SpriteFrames::id do sub-recurso). Confere que a página, a região e a margem do recurso carregado são as do
## manifesto e que o tamanho lógico continua 176 x 152; senão devolve {}.
## {"path": folha original, "region": quadro na folha, "atlas_path": página do atlas, "atlas_region": região na página,
##  "margin": margem (deslocamento do recorte)}
func _src_of(at: AtlasTexture) -> Dictionary:
	if at == null or at.atlas == null:
		return {}
	if _atlas_idx.is_empty():
		for q in (read_json(ATLAS_MANIFEST).get("quadros", []) as Array):
			_atlas_idx["res://%s::%s" % [q["spriteframes"], q["sub"]]] = q
		# As duas camadas de porrete têm fontes próprias. Nunca substituem chaves históricas.
		for q in read_json(CLUB_MANIFEST).get("quadros", []):
			var key := "res://%s::%s" % [q["spriteframes"], q["sub"]]
			if not _atlas_idx.has(key) and str(q["spriteframes"]).ends_with("_club_frames.tres"):
				_atlas_idx[key] = q
	var q: Dictionary = _atlas_idx.get(at.resource_path, {})
	if q.is_empty():
		return {}
	var fr: Array = q["fonte_regiao"]
	var ar: Array = q["regiao_atlas"]
	var rt: Array = q["regiao_tres"]   # regiao_atlas + a compensação (< 0,02 px) do 1e-5 do shader 2D
	var mg: Array = q["margem"]
	if at.atlas.resource_path != str(q["pagina"]) or at.region != Rect2(float(rt[0]), float(rt[1]), float(rt[2]), float(rt[3])) \
			or _page_rect(at) != Rect2i(int(ar[0]), int(ar[1]), int(ar[2]), int(ar[3])) \
			or Rect2i(at.margin) != Rect2i(int(mg[0]), int(mg[1]), int(mg[2]), int(mg[3])) or Vector2i(at.get_size()) != Vector2i(176, 152):
		return {}
	return {"path": "res://" + str(q["fonte"]), "region": Rect2i(int(fr[0]), int(fr[1]), int(fr[2]), int(fr[3])),
			"atlas_path": at.atlas.resource_path, "atlas_region": _page_rect(at), "margin": Rect2i(at.margin)}


## 0.10.3: os pixels da página que o AtlasTexture desenha. A origem da `region` tem uma fração (múltiplo de 1/4096, menor
## que 0,02) que compensa o 1e-5 que o shader 2D soma à coordenada de textura; os pixels são os da região arredondada.
func _page_rect(at: AtlasTexture) -> Rect2i:
	return Rect2i(Vector2i(at.region.position.round()), Vector2i(at.region.size.round()))


## 0.10.3: quantos pixels do quadro desenhado pelo AtlasTexture diferem do quadro `cell` da folha original, nas texturas
## como o Godot as importa: dentro do recorte, R, G, B e A iguais (inclusive o RGB que o importador põe nos pixels de alfa
## 0); fora do recorte (a margem, onde o AtlasTexture não desenha nada) a folha original tem de ser toda alfa 0.
## -1 se faltar imagem.
func _frame_diff(at: AtlasTexture, sheet: String, cell: Rect2i) -> int:
	var src: Image = _image(sheet)
	var page: Image = _image(at.atlas.resource_path) if at != null and at.atlas != null else null
	if src == null or page == null:
		return -1
	var r := _page_rect(at)
	var m := Vector2i(at.margin.position)
	if Vector2i(at.margin.size) != cell.size - r.size:
		return -1
	var a: Image = src.get_region(Rect2i(cell.position + m, r.size))
	var b: Image = page.get_region(r)
	var diff: int = 0
	if a.get_data() != b.get_data():
		for y in r.size.y:
			for x in r.size.x:
				if a.get_pixel(x, y).to_rgba32() != b.get_pixel(x, y).to_rgba32():
					diff += 1
	var outside: Image = src.get_region(cell)
	outside.fill_rect(Rect2i(m, r.size), Color(0, 0, 0, 0))
	if not outside.is_invisible():
		for y in cell.size.y:
			for x in cell.size.x:
				if outside.get_pixel(x, y).a8 != 0:
					diff += 1
	return diff


## Quantos pixels de cada alfa no retângulo (0, 253, 254, 255 e "outro").
func _alpha_hist(img: Image, r: Rect2i) -> Dictionary:
	var out := {0: 0, 253: 0, 254: 0, 255: 0, "outro": 0}
	var data: PackedByteArray = img.get_data()
	var w: int = img.get_width()
	for y in range(r.position.y, r.end.y):
		var i: int = (y * w + r.position.x) * 4 + 3
		for x in r.size.x:
			var a: int = data[i]
			if a == 0 or a == 255 or a == 254 or a == 253:
				out[a] += 1
			else:
				out["outro"] += 1
			i += 4
	return out


## A moldura do quadro (1 pixel em volta) é toda transparente: nada cortado na borda.
func _border_clear(img: Image, r: Rect2i) -> bool:
	for x in range(r.position.x, r.end.x):
		if img.get_pixel(x, r.position.y).a8 != 0 or img.get_pixel(x, r.end.y - 1).a8 != 0:
			return false
	for y in range(r.position.y, r.end.y):
		if img.get_pixel(r.position.x, y).a8 != 0 or img.get_pixel(r.end.x - 1, y).a8 != 0:
			return false
	return true


func _manifest() -> Dictionary:
	if _man.is_empty():
		_man = read_json(SWIM_MANIFEST)
	return _man


func _pack_of(res_path: String) -> Dictionary:
	var rel: String = res_path.trim_prefix(SWIM_ROOT)
	return (_manifest().get("pacotes", {}) as Dictionary).get(rel, {})


## Pixels secos (alfa 255) na janela 7 x 7 em volta do centro da cabeça do quadro (posição vinda da oficina).
func _head_dry(res_path: String, region: Rect2i) -> int:
	var p: Dictionary = _pack_of(res_path)
	if p.is_empty():
		return -1
	var row: int = region.position.y / region.size.y
	var col: int = region.position.x / region.size.x
	var hd: Array = ((p["cabeca"] as Array)[row] as Array)[col][0]
	var img: Image = _image(res_path)
	var n: int = 0
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			if img.get_pixel(region.position.x + int(hd[0]) + dx, region.position.y + int(hd[1]) + dy).a8 == 255:
				n += 1
	return n


## Quadro atual de um AnimatedSprite2D: folha (caminho) e região. 0.10.3: a folha e o quadro ORIGINAIS de onde o quadro
## do atlas veio (_src_of: conferido com o manifesto do atlas), mais a página e a região do atlas de fato desenhadas.
func _cur(spr: AnimatedSprite2D) -> Dictionary:
	if spr.sprite_frames == null or not spr.sprite_frames.has_animation(spr.animation):
		return {}
	var at := spr.sprite_frames.get_frame_texture(spr.animation, spr.frame) as AtlasTexture
	if at == null:
		return {}
	return _src_of(at)


## Amostra por quadro de física (estado, animação, quadro, shader, cabeça seca no quadro atual).
func _sample_full() -> Dictionary:
	var smp: Dictionary = _swim_sample()
	var spr: AnimatedSprite2D = player.get_node("Sprite")
	var m: ShaderMaterial = _swim_mat()
	var c: Dictionary = _cur(spr)
	smp["sink_param"] = float(m.get_shader_parameter("sink_local"))
	smp["path"] = str(c.get("path", ""))
	smp["head"] = _head_dry(smp["path"], c["region"]) if smp["path"].begins_with(SWIM_DIR) and int(smp["state"]) == 2 else 49
	smp["progress"] = spr.frame_progress
	return smp


## Igual a _swim_drive, mas com a amostra completa.
func _drive(dir: Vector2, max_s: float, stop: Callable) -> Dictionary:
	var changes: Array = []
	var cb := func(st: int): changes.append(st)
	player.connect("swim_state_changed", cb)
	var samples: Array = []
	player.call("set_touch_vector", dir)
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(max_s * 1000.0):
		await physics_frame
		var smp: Dictionary = _sample_full()
		smp["ms"] = Time.get_ticks_msec() - t0
		samples.append(smp)
		if bool(stop.call(smp)):
			break
	player.call("set_touch_vector", Vector2.ZERO)
	await physics_frame
	player.disconnect("swim_state_changed", cb)
	return {"samples": samples, "changes": changes}


## Centro de um bloco (2·half+1)² de água funda de um terreno dado (ids), mais perto de `center`.
func _open_deep_of(s: RefCounted, center: Vector2i, half: int, max_r: int, ids: Array) -> Vector2i:
	var tid: Dictionary = s.get("terrain_index")
	var want: Array = []
	for id in ids:
		want.append(int(tid.get(id, -9)))
	for r in range(0, max_r + 1):
		for y in range(center.y - r, center.y + r + 1):
			var step: int = 1 if absi(y - center.y) == r else 2 * r
			var x: int = center.x - r
			while x <= center.x + r:
				var c := Vector2i(x, y)
				if _deep_block(s, c, half) and want.has(int(s.call("terrain_at", c))):
					return c
				x += maxi(step, 1)
	return Vector2i(999999, 0)


func _v2i(a: Variant) -> Vector2i:
	if not (a is Array) or (a as Array).size() != 2:
		return Vector2i(-1, -1)
	return Vector2i(int(a[0]), int(a[1]))


func _group_of(anim: String) -> String:
	return anim.substr(0, anim.rfind("_"))


# ---------------------------------------------------------------- A: exportação (arquivos e recursos)

func _test_a_export() -> void:
	var man: Dictionary = _manifest()
	var packs: Dictionary = man.get("pacotes", {})
	check("A manifesto: existe, no formato do pacote da oficina, 9 folhas (corpo + 2 armaduras × nadar, boiar, entrar/sair)",
			packs.size() == 9 and str(man.get("gerado_por", "")).contains("Oficina de personagens")
			and (man.get("linhas", []) as Array) == SWIM_DIRS4, "%d folhas" % packs.size())
	var re := RegEx.create_from_string("^character_(base|armor|wooden_chestplate)_(swim|swim_idle|swim_wade)_4dir_176x152\\.png$")
	var names_ok := true
	var size_ok := true
	var keys_ok := true
	var origin_ok := true
	var alpha_ok := true
	var clear_ok := true
	var border_ok := true
	var marks_ok := true
	var sha_ok := true
	var detail := PackedStringArray()
	for rel in packs.keys():
		var p: Dictionary = packs[rel]
		var path: String = SWIM_ROOT + str(rel)
		var anims: Dictionary = p.get("animacoes", {})
		var group: String = ""
		for k in anims.keys():
			group = _group_of(str(k))
		var want: Array = GROUPS.get(group, [0, 0.0, false, 0.0, ""])
		names_ok = names_ok and re.search(str(rel).get_file()) != null and str(rel).begins_with("animations/swim/")
		var img: Image = _image(path)
		if img == null:
			size_ok = false
			detail.append("sem imagem: " + path)
			continue
		var n: int = int(want[0])
		size_ok = size_ok and img.get_size() == Vector2i(176 * n, 152 * 4) and _v2i(p.get("quadro", [])) == Vector2i(176, 152)
		origin_ok = origin_ok and _v2i(p.get("origem_dos_pes", [])) == Vector2i(88, 128) \
				and int(p.get("corpo_subido_px", -1)) == (12 if group != "swim_wade" else 0)
		var k_ok: bool = anims.size() == 4
		for i in 4:
			var a: Dictionary = anims.get("%s_%s" % [group, SWIM_DIRS4[i]], {})
			k_ok = k_ok and a.has_all(["linha", "quadros", "fps", "repete", "y"]) and int(a["linha"]) == i and int(a["quadros"]) == n \
					and is_equal_approx(float(a["fps"]), float(want[1])) and bool(a["repete"]) == bool(want[2]) and int(a["y"]) == i * 152
		keys_ok = keys_ok and k_ok and str(p.get("animacao_da_oficina", "")) == str(want[4])
		sha_ok = sha_ok and FileAccess.get_sha256(path) == str(p.get("sha256", ""))
		var h: Dictionary = _alpha_hist(img, Rect2i(Vector2i.ZERO, img.get_size()))
		alpha_ok = alpha_ok and int(h["outro"]) == 0
		clear_ok = clear_ok and float(h[0]) / float(img.get_width() * img.get_height()) > 0.6 and int(h[255]) > 0
		var masked: bool = group != "swim_wade"
		var is_body: bool = str(rel).get_file().begins_with("character_base")
		if masked:
			marks_ok = marks_ok and int(h[254]) > 0 and int(h[253]) > 0
		else:
			marks_ok = marks_ok and int(h[254]) == 0 and int(h[253]) == 0
		for r in 4:
			for c in n:
				var fr := Rect2i(c * 176, r * 152, 176, 152)
				if not _border_clear(img, fr):
					border_ok = false
					detail.append("%s quadro %d,%d encosta na borda" % [str(rel).get_file(), r, c])
				if masked and is_body:
					var fh: Dictionary = _alpha_hist(img, fr)
					if int(fh[254]) == 0 or int(fh[255]) < 300:
						marks_ok = false
						detail.append("%s quadro %d,%d sem marca ou corpo pequeno" % [str(rel).get_file(), r, c])
	check("A arquivos: nomes character_<camada>_<animação>_4dir_176x152.png na pasta animations/swim", names_ok)
	check("A PNG: RGBA, folha = quadros × 4 linhas, quadro uniforme 176 × 152 (o mesmo de terra)", size_ok, ", ".join(detail))
	check("A manifesto: quadro, origem_dos_pes, animacoes (linha, quadros, fps, repete, y) certos; animação da oficina certa", keys_ok)
	check("A origem dos pés (88, 128) igual às folhas de terra do player01 (braçada e boiar com o corpo 12 px mais alto no quadro)", origin_ok)
	check("A PNG são os exportados (sha256 do manifesto)", sha_ok)
	check("A transparência real: só alfa 0, 253, 254 e 255 (nada semitransparente), mais de 60%% vazio, sem fundo", alpha_ok and clear_ok)
	check("A nenhum quadro encosta na borda (nada cortado: cabeça, mãos e pés inteiros)", border_ok)
	check("A marca de água: nadar e boiar têm pixels abaixo da superfície e linha de contato em TODOS os quadros do corpo; entrar/sair não têm (linha gradual)",
			marks_ok, ", ".join(detail))
	# folhas de terra: só alfa 0 ou 255 (a marca nunca aparece em terra)
	var land_ok := true
	var land_n: int = 0
	var seen: Dictionary = {}
	for tres in _all_layer_frames():
		var sf: SpriteFrames = load(tres)
		for anim in sf.get_animation_names():
			if str(anim).begins_with("swim"):
				continue
			for f in sf.get_frame_count(anim):
				var at := sf.get_frame_texture(anim, f) as AtlasTexture
				# 0.10.3: a folha original do quadro (o atlas das armaduras junta terra e água numa página só)
				var src: String = str(_src_of(at).get("path", ""))
				if at == null or seen.has(src):
					continue
				seen[src] = true
				var limg: Image = _image(src)
				if limg == null:
					land_ok = false
					detail.append("sem folha original: %s" % at.resource_path)
					continue
				var lh: Dictionary = _alpha_hist(limg, Rect2i(Vector2i.ZERO, limg.get_size()))
				land_n += 1
				if int(lh[253]) + int(lh[254]) > 0:
					land_ok = false
					detail.append(src)
	check("A folhas de terra (corpo, armaduras, armas, ferramentas: %d) sem nenhuma marca de água" % land_n, land_ok and land_n >= 20)
	# SpriteFrames: as 12 animações em cada camada de corpo/armadura, apontando para as folhas certas
	var sf_ok := true
	var sf_detail := PackedStringArray()
	for layer in LAYER_FRAMES.keys():
		var sf: SpriteFrames = load(LAYER_FRAMES[layer])
		var names: PackedStringArray = sf.get_animation_names()
		if names.size() != 40:
			sf_ok = false
			sf_detail.append("%s: %d animações" % [layer, names.size()])
		for g in GROUPS.keys():
			var want: Array = GROUPS[g]
			for i in 4:
				var anim := "%s_%s" % [g, SWIM_DIRS4[i]]
				if not sf.has_animation(anim) or sf.get_frame_count(anim) != int(want[0]) \
						or not is_equal_approx(sf.get_animation_speed(anim), float(want[1])) or sf.get_animation_loop(anim) != bool(want[2]):
					sf_ok = false
					sf_detail.append("%s %s" % [layer, anim])
					continue
				var sheet: String = SWIM_DIR + "%s_%s_4dir_176x152.png" % [LAYER_FILE[layer], g]
				for c in sf.get_frame_count(anim):
					var at := sf.get_frame_texture(anim, c) as AtlasTexture
					# 0.10.3: o quadro vem do atlas; tem de ser o quadro (c, linha i) da folha original, pixel a pixel
					var src: Dictionary = _src_of(at)
					if at == null or str(src.get("path", "")) != sheet or src.get("region", Rect2i()) != Rect2i(c * 176, i * 152, 176, 152) \
							or _frame_diff(at, sheet, Rect2i(c * 176, i * 152, 176, 152)) != 0 \
							or not is_equal_approx(sf.get_frame_duration(anim, c), 1.0):
						sf_ok = false
						sf_detail.append("%s %s quadro %d" % [layer, anim, c])
						break
	check("A SpriteFrames: corpo, túnica acolchoada e peitoral de madeira com as 28 de terra + 12 de natação (4 direções, quadros, FPS, repetição; cada quadro do atlas = o quadro certo da folha original, pixel a pixel)",
			sf_ok, ", ".join(sf_detail))
	# armas e ferramentas não têm natação: somem na água (nada nas mãos nadando)
	var no_hands := true
	for tres in _all_layer_frames():
		if LAYER_FRAMES.values().has(tres):
			continue
		var sf: SpriteFrames = load(tres)
		for anim in sf.get_animation_names():
			if str(anim).begins_with("swim"):
				no_hands = false
	check("A armas e ferramentas sem animação de natação (a camada some na água: nada nas mãos)", no_hands)
	# afundamento do player.gd = o do manifesto (plano da água da oficina no ponto de apoio)
	var consts: Dictionary = (player.get_script() as Script).get_script_constant_map()
	var sinks_ok := true
	for rel in packs.keys():
		var p: Dictionary = packs[rel]
		var g: String = ""
		for k in (p["animacoes"] as Dictionary).keys():
			g = _group_of(str(k))
		var want_sink: float = float(GROUPS[g][3])
		sinks_ok = sinks_ok and int((p["agua"] as Dictionary)["afundar_local"]) == int(want_sink)
	sinks_ok = sinks_ok and float(consts.get("SWIM_SINK_STROKE", -1)) == 40.0 and float(consts.get("SWIM_SINK_FLOAT", -1)) == 54.0 \
			and float(consts.get("SWIM_SINK_WADE", -1)) == 58.0
	check("A afundamento do player.gd = manifesto (braçada 40, boiar 54, entrar/sair 58 pixels locais)", sinks_ok)
	# oeste desenhado (não é o leste espelhado)
	var body: Image = _image(SWIM_DIR + "character_base_swim_4dir_176x152.png")
	var diff: int = 0
	var opaque: int = 0
	for y in 152:
		for x in 176:
			var a: Color = body.get_pixel(x, 2 * 152 + y)
			var b: Color = body.get_pixel(175 - x, 3 * 152 + y)
			if a.a8 > 0:
				opaque += 1
				if a.a8 != b.a8 or not a.is_equal_approx(b):
					diff += 1
	check("A esquerda desenhada pela oficina (oeste direto, não o leste espelhado): %d%% dos pixels diferem" % (diff * 100 / maxi(opaque, 1)),
			opaque > 500 and diff * 100 / opaque >= 20)


func _all_layer_frames() -> Array:
	var out: Array = []
	for dir in ["res://assets/characters/player01/", "res://assets/equipment/player01/", "res://assets/tools/player01/"]:
		var da := DirAccess.open(dir)
		if da == null:
			continue
		for f in da.get_files():
			if f.ends_with("_frames.tres"):
				out.append(dir + f)
	return out


# ---------------------------------------------------------------- fase principal

func _phase_swimanim() -> void:
	var t_start: int = Time.get_ticks_msec()
	await start_game()
	_test_a_export()
	var s: RefCounted = src()
	var lake := Vector2i(120, 576)
	var river := Vector2i(-161, 466)
	var spr: AnimatedSprite2D = player.get_node("Sprite")
	var m: ShaderMaterial = _swim_mat()
	var walk_speed: float = float(player.get("move_speed"))
	var factor: float = float(player.get("swim_speed_factor"))
	# tira armadura, arma e ferramenta (F começa sem nada)
	for slot in ["armor", "weapon", "tool"]:
		if str(game.equipment.get_equipped_id(slot)) != "":
			game.unequip_item(slot)
	await frames(2)

	# ---------------- B/C: nadar num trecho largo do lago azul
	var open_t: Vector2i = _open_deep_of(s, lake, 4, 260, ["deep_water"])
	if check("B: trecho largo de água funda azul (9 x 9 tiles) perto do lago", open_t.x != 999999, str(open_t)):
		await go_to(_feet_of(open_t))
		player.call("teleport_to", _feet_of(open_t))
		await frames(3)
		check("B teleporte na água funda: já SWIMMING, parado = boiar próprio (swim_idle_%s), linha horizontal desligada, afunda 54" % str(player.get("facing")),
				int(player.get("swim_state")) == 2 and String(spr.animation) == "swim_idle_" + str(player.get("facing"))
				and float(m.get_shader_parameter("water_line")) >= 999.0 and float(m.get_shader_parameter("sink_local")) == 54.0)
		var all_samples: Array = []
		for dn in ["up", "down", "left", "right"]:
			var dv: Vector2 = {"up": Vector2.UP, "down": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT}[dn]
			var p0: Vector2 = player.global_position
			var run: Dictionary = await _drive(dv, 1.25, func(_smp): return false)
			var smps: Array = run["samples"]
			all_samples.append_array(smps)
			var moved: Vector2 = player.global_position - p0
			var anim_ok := true
			var frames_seen: Dictionary = {}
			var wrapped := false
			var steps_ok := true
			var prev: int = -1
			var head_min: int = 49
			var path_ok := true
			var sink_ok := true
			for i in range(3, smps.size()):
				var smp: Dictionary = smps[i]
				anim_ok = anim_ok and str(smp["anim"]) == "swim_" + dn and int(smp["state"]) == 2 and is_equal_approx(float(smp["scale"]), 1.0)
				path_ok = path_ok and str(smp["path"]) == SWIM_DIR + "character_base_swim_4dir_176x152.png"
				sink_ok = sink_ok and float(smp["sink_param"]) == 40.0 and float(smp["line"]) >= 999.0
				var f: int = int(smp["frame"])
				frames_seen[f] = true
				if prev >= 0:
					var step: int = (f - prev + 10) % 10
					steps_ok = steps_ok and step <= 2
					wrapped = wrapped or f < prev
				prev = f
				head_min = mini(head_min, int(smp["head"]))
			check("B nadar %s: animação própria swim_%s (crawl da oficina) do começo ao fim, x1 (FPS exportado), na direção certa" % [dn, dn],
					anim_ok and (run["changes"] as Array).is_empty() and moved.normalized().dot(dv) > 0.99 and moved.length() > 60.0,
					"andou %s" % moved.round())
			check("B nadar %s: não é caminhada disfarçada (quadros da folha de natação, nada de walk_)" % dn, path_ok)
			check("B nadar %s: os 10 quadros andam em ordem e a braçada repete (volta ao quadro 0), sem reiniciar a cada quadro" % dn,
					frames_seen.size() == 10 and wrapped and steps_ok, "%d quadros" % frames_seen.size())
			check("C nadar %s: cabeça fora d'água em todos os quadros (>= %d de 49 pixels secos; menor %d), corpo afundado 40, linha desligada" % [dn, HEAD_DRY_MIN, head_min],
					head_min >= HEAD_DRY_MIN and sink_ok)
			var v: float = _speed_in(smps, 2)
			check("G nadar %s: velocidade de natação igual (%.0f%% de %.0f = %.1f px/s)" % [dn, factor * 100.0, walk_speed, walk_speed * factor],
					absf(v - walk_speed * factor) <= walk_speed * factor * 0.05, "%.1f px/s" % v)
		# soltar: boiar próprio, sem deriva
		var p1: Vector2 = player.global_position
		var rest: Dictionary = await _drive(Vector2.ZERO, 1.6, func(_smp): return false)
		var drift: float = 0.0
		var idle_ok := true
		var idle_frames: Dictionary = {}
		var idle_head: int = 49
		for i in range(2, (rest["samples"] as Array).size()):
			var smp: Dictionary = rest["samples"][i]
			drift = maxf(drift, (smp["pos"] as Vector2).distance_to(p1))
			idle_ok = idle_ok and str(smp["anim"]) == "swim_idle_right" and float(smp["sink_param"]) == 54.0 and float(smp["line"]) >= 999.0
			idle_frames[int(smp["frame"])] = true
			idle_head = mini(idle_head, int(smp["head"]))
		check("B soltar: para na hora e troca para o boiar próprio (swim_idle_right, pernada da oficina), sem deriva (%.3f px)" % drift,
				drift < 0.01 and idle_ok and (rest["changes"] as Array).is_empty() and float(m.get_shader_parameter("bob")) == 1.0)
		check("B boiar: quadros andando a 7 por segundo (%d quadros diferentes em 1,6 s), cabeça e ombros fora d'água (menor %d)" % [idle_frames.size(), idle_head],
				idle_frames.size() >= 9 and idle_head >= HEAD_DRY_MIN)
		# retomar e trocar de direção mantendo a fase da braçada
		# (o controle fica seguro na troca: esquerda -> cima sem soltar, como o jogador faz no joystick)
		var resume_ok := true
		player.call("set_touch_vector", Vector2.LEFT)
		for i in 22:
			await physics_frame
			resume_ok = resume_ok and int(player.get("swim_state")) == 2
		var before: Dictionary = {"anim": String(spr.animation), "frame": spr.frame}
		player.call("set_touch_vector", Vector2.UP)
		await physics_frame
		var after_anim: String = String(spr.animation)
		var after_frame: int = spr.frame
		player.call("set_touch_vector", Vector2.ZERO)
		await physics_frame
		check("B retomar: volta à braçada (swim_left) sem nova entrada", str(before["anim"]) == "swim_left" and resume_ok)
		check("B/D trocar de direção nadando: troca só a animação (swim_up) e a braçada continua do mesmo quadro (%d -> %d), mesma âncora" % [int(before["frame"]), after_frame],
				after_anim == "swim_up" and (after_frame - int(before["frame"]) + 10) % 10 <= 1
				and spr.position == Vector2(0, -14) and spr.offset == Vector2(0, -20))
		# C: uma linha d'água só, shader ativo, âncora fixa, sem pulo de afundamento
		var one_line := true
		var anchor_ok := true
		for smp in all_samples:
			one_line = one_line and (int(smp["state"]) != 2 or float(smp["line"]) >= 999.0)
		check("C uma linha d'água só: nadando, a linha horizontal fica desligada e a água vem só da marca da folha", one_line)
		check("C shader da natação ativo no corpo e herdado pelas camadas (armadura, arma, ferramenta)",
				m != null and m.shader != null and m.shader.resource_path == "res://assets/shaders/player_swim.gdshader"
				and float(m.get_shader_parameter("submerge")) == 1.0
				and (spr.get_node("ArmorLayer") as CanvasItem).use_parent_material and (spr.get_node("WeaponLayer") as CanvasItem).use_parent_material
				and (spr.get_node("ToolLayer") as CanvasItem).use_parent_material)
		for n in ["ArmorLayer", "WeaponLayer", "ToolLayer"]:
			anchor_ok = anchor_ok and (spr.get_node(n) as AnimatedSprite2D).offset == Vector2(0, -20)
		check("C âncora igual à de terra: Sprite em (0, -14), escala 0,5, offset (0, -20); camadas com o mesmo offset", anchor_ok
				and spr.position == Vector2(0, -14) and spr.scale == Vector2(0.5, 0.5) and spr.offset == Vector2(0, -20))
		check("C corpo visível nadando (sem sumir, opaco)", spr.is_visible_in_tree() and spr.modulate.a * player.modulate.a >= 0.99)

		# ---------------- D: teclado e joystick virtual de verdade
		player.call("teleport_to", _feet_of(open_t))
		await frames(3)
		var kp: Vector2 = player.global_position
		var key := InputEventKey.new()
		key.physical_keycode = KEY_D
		key.keycode = KEY_D
		key.pressed = true
		Input.parse_input_event(key)
		Input.flush_buffered_events()
		var kseen: Dictionary = {}
		for i in 36:
			await physics_frame
			kseen[String(spr.animation)] = true
		var key_anim: String = String(spr.animation)
		var key_moved: float = player.global_position.x - kp.x
		key.pressed = false
		Input.parse_input_event(key)
		Input.flush_buffered_events()
		await physics_frame
		await physics_frame
		check("D teclado (tecla D): nada para a direita com swim_right; solta = swim_idle_right",
				key_anim == "swim_right" and key_moved > 25.0 and String(spr.animation) == "swim_idle_right", "andou %.1f, viu %s" % [key_moved, str(kseen.keys())])
		var hud: Node = main.get_node("HUD")
		var touch: Node = hud.get("touch")
		var base: Control = touch.get("joy_base")
		var center: Vector2 = base.get_global_rect().get_center()
		var jp: Vector2 = player.global_position
		var t_down := InputEventScreenTouch.new()
		t_down.index = 0
		t_down.position = center
		t_down.pressed = true
		touch.call("_input", t_down)
		var drag := InputEventScreenDrag.new()
		drag.index = 0
		drag.position = center + Vector2(0, -40)
		touch.call("_input", drag)
		for i in 36:
			await physics_frame
		var joy_anim: String = String(spr.animation)
		var joy_moved: float = jp.y - player.global_position.y
		var t_up := InputEventScreenTouch.new()
		t_up.index = 0
		t_up.position = center + Vector2(0, -40)
		t_up.pressed = false
		touch.call("_input", t_up)
		await physics_frame
		await physics_frame
		var jrest: Vector2 = player.global_position
		await frames(20)
		check("D joystick virtual (toque e arrasto no círculo do HUD): nada para cima com swim_up; soltar = swim_idle_up sem deriva",
				joy_anim == "swim_up" and joy_moved > 25.0 and String(spr.animation) == "swim_idle_up" and player.global_position.distance_to(jrest) < 0.01,
				"andou %.1f" % joy_moved)

		# ---------------- E: cor do lago azul
		var tid: Dictionary = s.get("terrain_index")
		var blue: Color = s.call("terrain_def", int(tid["deep_water"])).get("map_color")
		var tint_blue: Color = m.get_shader_parameter("water_tint")
		check("E lago azul (água funda): a parte de baixo usa a cor do lago (%s)" % blue.to_html(false),
				tint_blue.is_equal_approx(blue) and blue.b > blue.r)

		# ---------------- F: equipamentos na água
		await _test_f_equipment(open_t)

		# ---------------- G: ações de terra bloqueadas, colisão e slime
		player.call("teleport_to", _feet_of(open_t))
		await frames(3)
		var h: Node = player.get("harvester")
		player.set("_cooldown", 0.0)
		player.call("try_attack", true)
		check("G nadando com a animação nova: sem atacar, coletar ou construir",
				not bool(player.get("_attacking")) and int(h.call("try_harvest")) == -1 and not bool(player.call("play_build", player.global_position + Vector2(20, 0)))
				and String(spr.animation).begins_with("swim"))
		var slime: Node = load("res://scenes/slime.tscn").instantiate()
		check("G colisão igual: jogador camada 2 / máscara 5, slime máscara %d (bate na água, camada 8)" % int(slime.get("collision_mask")),
				(player as CharacterBody2D).collision_layer == 2 and (player as CharacterBody2D).collision_mask == 5
				and (int(slime.get("collision_mask")) & 8) != 0)
		slime.free()

	# ---------------- E: rio dourado e águas rasas
	var gold_t: Vector2i = _open_deep_of(s, river, 1, 220, ["golden_deep_water"])
	if check("E: trecho de água funda dourada (3 x 3 tiles) no Rio Dourado", gold_t.x != 999999, str(gold_t)):
		await go_to(_feet_of(gold_t))
		player.call("teleport_to", _feet_of(gold_t))
		await frames(3)
		var tid2: Dictionary = s.get("terrain_index")
		var gold: Color = s.call("terrain_def", int(tid2["golden_deep_water"])).get("map_color")
		var tint: Color = m.get_shader_parameter("water_tint")
		check("E rio dourado (água funda): nadando com boiar próprio e a parte de baixo na cor do rio (%s), não um azul fixo" % gold.to_html(false),
				int(player.get("swim_state")) == 2 and String(spr.animation).begins_with("swim_idle_") and tint.is_equal_approx(gold) and gold.r > gold.b)
		var run_g: Dictionary = await _drive(Vector2.RIGHT, 0.5, func(_smp): return false)
		var last_g: Dictionary = (run_g["samples"] as Array).back()
		check("E rio dourado: braçada própria (swim_right) com a cabeça fora d'água", str(last_g["anim"]) == "swim_right" and int(last_g["head"]) >= HEAD_DRY_MIN)
	for id in ["shallow_water", "golden_shallow_water"]:
		var sh_t: Vector2i = _shallow_spot(s, id, lake if id == "shallow_water" else river)
		if not check("E/G %s: tile raso livre para pisar" % id, sh_t.x != 999999, str(sh_t)):
			continue
		await go_to(_feet_of(sh_t))
		player.call("teleport_to", _feet_of(sh_t))
		await frames(3)
		check("E/G %s (profundidade 1): não ativa a natação (NORMAL, idle_ de terra, sem submersão)" % id,
				int(player.get("swim_state")) == 0 and float(player.call("get_submerge")) == 0.0 and String(spr.animation).begins_with("idle_")
				and float(m.get_shader_parameter("water_line")) >= 999.0)

	# ---------------- B/C/D: entrar e sair pelos 4 lados com as animações de entrada e saída
	await _test_sides(s, lake, river)

	# ---------------- G: terra continua igual
	player.call("teleport_to", spawn_feet())
	await go_to(spawn_feet())
	await frames(3)
	var land: Dictionary = await _drive(Vector2.RIGHT, 0.4, func(_smp): return false)
	var ll: Dictionary = (land["samples"] as Array).back()
	check("G terra: caminhada de sempre (walk_right, folha de terra, x1), estado NORMAL, sem linha, velocidade de caminhada",
			str(ll["anim"]) == "walk_right" and str(ll["path"]).contains("/base/") and is_equal_approx(float(ll["scale"]), 1.0)
			and int(ll["state"]) == 0 and float(ll["line"]) >= 999.0 and is_equal_approx(float(player.call("current_move_speed")), walk_speed))
	print("    fase swimanim em %d ms" % (Time.get_ticks_msec() - t_start))
	await finish()


## Tile raso (profundidade 1) do terreno `id`, sem bloqueio, cercado de tiles não fundos, perto de `center`.
func _shallow_spot(s: RefCounted, id: String, center: Vector2i) -> Vector2i:
	var want: int = int((s.get("terrain_index") as Dictionary).get(id, -9))
	for r in range(0, 120):
		for y in range(center.y - r, center.y + r + 1):
			for x in [center.x - r, center.x + r] if absi(y - center.y) != r else range(center.x - r, center.x + r + 1):
				var t := Vector2i(x, y)
				if int(s.call("terrain_at", t)) != want or bool(s.call("is_tile_blocked", t)):
					continue
				var ok := true
				for dy in [-1, 0, 1]:
					for dx in [-1, 0, 1]:
						ok = ok and _depth(s, t + Vector2i(dx, dy)) != 2
				if ok:
					return t
	return Vector2i(999999, 0)


# ---------------------------------------------------------------- F: equipamentos

func _test_f_equipment(open_t: Vector2i) -> void:
	var spr: AnimatedSprite2D = player.get_node("Sprite")
	var armor: AnimatedSprite2D = spr.get_node("ArmorLayer")
	var weapon: AnimatedSprite2D = spr.get_node("WeaponLayer")
	var tool: AnimatedSprite2D = spr.get_node("ToolLayer")
	player.call("teleport_to", _feet_of(open_t))
	await frames(3)
	check("F sem armadura na água: camada da armadura escondida, corpo nadando", not armor.visible and String(spr.animation).begins_with("swim"))
	if inv_index("wooden_chestplate") < 0:
		game.inventory.add_item("wooden_chestplate", 1)
	for item in ["padded_tunic", "wooden_chestplate"]:
		var idx: int = inv_index(item)
		if not check("F %s no inventário" % item, idx >= 0):
			continue
		game.equip_item(idx)
		await frames(2)
		var def: Resource = game.equipment.get_equipped_def("armor")
		# em terra, olhando para a direita: posição da camada (ajuste do item) para comparar na água
		player.call("teleport_to", spawn_feet())
		await go_to(spawn_feet())
		await _drive(Vector2.RIGHT, 0.2, func(_smp): return false)
		await frames(2)
		var land_pos: Vector2 = armor.position
		var land_behind: bool = armor.show_behind_parent
		await go_to(_feet_of(open_t))
		player.call("teleport_to", _feet_of(open_t))
		await frames(2)
		# nadando (braçada) com o controle seguro: a armadura acompanha cada quadro
		var stroke_ok := true
		var stroke_frames: Dictionary = {}
		player.call("set_touch_vector", Vector2.RIGHT)
		for i in 50:
			await physics_frame
			await process_frame
			if i >= 3:
				stroke_ok = stroke_ok and armor.visible and String(spr.animation) == "swim_right" and armor.animation == spr.animation \
						and armor.frame == spr.frame and _cur(armor).get("path", "") == SWIM_DIR + "%s_swim_4dir_176x152.png" % (
						"armor/character_armor" if item == "padded_tunic" else "wooden_chestplate/character_wooden_chestplate")
				stroke_frames[spr.frame] = true
		player.call("set_touch_vector", Vector2.ZERO)
		await physics_frame
		check("F %s nadando: armadura visível na braçada, com a folha de natação dela e o mesmo quadro do corpo (%d quadros vistos)" % [item, stroke_frames.size()],
				stroke_ok and stroke_frames.size() >= 7)
		var sync_ok := true
		for i in 4:
			await physics_frame
			await process_frame
			sync_ok = sync_ok and armor.visible and armor.animation == spr.animation and armor.frame == spr.frame
		var ca: Dictionary = _cur(armor)
		var marks: Dictionary = _alpha_hist(_image(str(ca.get("path", SWIM_DIR + "armor/character_armor_swim_4dir_176x152.png"))),
				ca.get("region", Rect2i(0, 0, 176, 152)))
		check("F %s na água: camada visível com a mesma animação e o mesmo quadro do corpo (%s)" % [item, String(spr.animation)],
				sync_ok and String(armor.animation).begins_with("swim_idle_") and def != null and str(def.get("item_id")) == item)
		check("F %s: alinhada (offset (0, -20), mesmo ajuste de posição e ordem de desenho de terra: %s); sem ajuste novo só para a água" % [item, land_pos],
				armor.offset == Vector2(0, -20) and armor.position == land_pos and armor.show_behind_parent == land_behind
				and armor.use_parent_material)
		check("F %s: quadro da armadura com a marca de água da oficina (a parte embaixo d'água tinge junto com o corpo)" % item,
				str(ca.get("path", "")).begins_with(SWIM_DIR) and int(marks[255]) > 0 and int(marks[254]) + int(marks[253]) > 0)
	game.unequip_item("armor")
	await frames(2)
	# arma e ferramenta: escondidas na água, de volta em terra
	for pair in [["weapon", "simple_sword"], ["tool", "basic_pickaxe"]]:
		var idx: int = inv_index(pair[1])
		if idx >= 0 and str(game.equipment.get_equipped_id(pair[0])) == "":
			game.equip_item(idx)
	await frames(2)
	player.call("teleport_to", _feet_of(open_t))
	await frames(3)
	await _drive(Vector2.LEFT, 0.3, func(_smp): return false)
	await process_frame
	var hidden: bool = not weapon.visible and not tool.visible
	player.call("teleport_to", spawn_feet())
	await go_to(spawn_feet())
	await _drive(Vector2.LEFT, 0.3, func(_smp): return false)
	await process_frame
	check("F arma (%s) e ferramenta (%s) equipadas: somem na água (nada nas mãos nadando) e a espada volta em terra" % [
			str(game.equipment.get_equipped_id("weapon")), str(game.equipment.get_equipped_id("tool"))],
			hidden and weapon.visible and str(game.equipment.get_equipped_id("weapon")) != "")
	for slot in ["weapon", "tool"]:
		game.unequip_item(slot)
	await frames(2)


# ---------------------------------------------------------------- B/C/D: entrada e saída pelos 4 lados

func _test_sides(s: RefCounted, lake: Vector2i, river: Vector2i) -> void:
	for side in ["N", "S", "O", "L"]:
		var d: Vector2i = SWIM_SIDES[side]
		var dn: String = _dir_name(d)
		var back: String = _dir_name(-d)
		var lane: Dictionary = {}
		var cands: Array = _swim_lanes(s, lake, 48, d, 4)
		cands.append_array(_swim_lanes(s, river, 30, d, 3))
		var tries: int = 0
		for c in cands:
			if tries >= 12:
				break
			tries += 1
			var a: Vector2 = _feet_of(c["start"])
			await go_to(a)
			if _lane_clear(a, _feet_of((c["deep"] as Vector2i) + d * 2)):
				lane = c
				break
		if not check("D %s: faixa de margem para entrar e sair" % side, not lane.is_empty()):
			continue
		player.call("teleport_to", _feet_of(lane["start"]))
		await frames(3)
		var deep_t: Vector2i = lane["deep"]
		var enter: Dictionary = await _drive(Vector2(d), 8.0,
				func(smp): return int(smp["state"]) == 2 and _along(smp["tile"], deep_t + d * 2, d) >= 0)
		var ent_ok := true
		var ent_n: int = 0
		var swim_ok := true
		var sinks: Array = []
		var heads := 49
		var bad: String = ""
		for k in (enter["samples"] as Array).size():
			var smp: Dictionary = enter["samples"][k]
			var ok_now := true
			match int(smp["state"]):
				0:
					# (a 1ª amostra é lida antes de o jogador processar o controle naquele quadro de física)
					ok_now = str(smp["anim"]) == "walk_" + dn or k == 0
				1:
					ent_n += 1
					# linha gradual: desligada só enquanto nada está submerso (submersão 0), depois de 60 até 32
					var line: float = float(smp["line"])
					ok_now = str(smp["anim"]) == "swim_wade_" + dn and float(smp["sink_param"]) == 58.0 \
							and ((line <= 60.0 and line >= 32.0) or (line >= 999.0 and float(smp["sub"]) == 0.0))
					sinks.append(float(smp["sink"]))
			if not ok_now and bad == "":
				bad = "amostra: estado %d, %s, sub %.2f, linha %.0f, afundar %.0f" % [int(smp["state"]), str(smp["anim"]), float(smp["sub"]),
						float(smp["line"]), float(smp["sink_param"])]
			ent_ok = ent_ok and ok_now
		for smp in enter["samples"]:
			match int(smp["state"]):
				2:
					swim_ok = swim_ok and str(smp["anim"]) == "swim_" + dn and float(smp["line"]) >= 999.0
					heads = mini(heads, int(smp["head"]))
		var rising := true
		for i in range(1, sinks.size()):
			rising = rising and float(sinks[i]) >= float(sinks[i - 1])
		check("B/D %s: entrar = andar com a água subindo (swim_wade_%s, linha gradual 60 -> 32, corpo descendo até 58) em %d quadros" % [side, dn, ent_n],
				ent_ok and ent_n >= 15 and rising and _names(enter["changes"]) == "ENTERING_WATER,SWIMMING",
				"%s %s %s" % [_names(enter["changes"]), "" if rising else "afundamento voltou atrás", bad])
		check("B/C %s: depois da entrada, braçada própria (swim_%s), cabeça fora d'água (menor %d), sempre visível" % [side, dn, heads],
				swim_ok and heads >= HEAD_DRY_MIN and _always_visible(enter["samples"]))
		var land_t: Vector2i = lane["start"]
		var leave: Dictionary = await _drive(Vector2(-d), 8.0,
				func(smp): return int(smp["state"]) == 0 and _along(smp["tile"], land_t, d) <= 0)
		var ex_ok := true
		var ex_n: int = 0
		var land_ok := true
		var sinks2: Array = []
		for smp in leave["samples"]:
			match int(smp["state"]):
				3:
					ex_n += 1
					ex_ok = ex_ok and str(smp["anim"]) == "swim_wade_" + back and float(smp["sink_param"]) == 58.0
					sinks2.append(float(smp["sink"]))
				0:
					land_ok = land_ok and str(smp["anim"]) == "walk_" + back and float(smp["line"]) >= 999.0
		var falling := true
		for i in range(1, sinks2.size()):
			falling = falling and float(sinks2[i]) <= float(sinks2[i - 1])
		check("B/D %s: sair = andar com a água descendo (swim_wade_%s, corpo subindo) em %d quadros, depois caminhada de terra (walk_%s)" % [side, back, ex_n, back],
				ex_ok and land_ok and ex_n >= 15 and falling and _names(leave["changes"]) == "EXITING_WATER,NORMAL" and _always_visible(leave["samples"]),
				_names(leave["changes"]))


# ---------------------------------------------------------------- H: save real da 0.10.1

func _phase_compat0101() -> void:
	var fx_world: Dictionary = read_json(FX_0101 + "world_save.json")
	var fx_char: Dictionary = read_json(FX_0101 + "save_game.json")
	var e: Dictionary = read_json(FX_0101 + "expect_swim0101.json")
	check("H save da 0.10.1: arquivos de teste presentes (mundo versão 4, personagem versão 2, gravado nadando)",
			int(fx_world.get("version", 0)) == 4 and int(fx_char.get("version", 0)) == 2 and not e.is_empty())
	var disk_before: String = FileAccess.get_file_as_string(SANDBOX + "world_save.json")
	var changes: Array = []
	await start_game()
	player.connect("swim_state_changed", func(st: int): changes.append(st))
	await frames(10)
	var spr: AnimatedSprite2D = player.get_node("Sprite")
	var m: ShaderMaterial = _swim_mat()
	var p := Vector2(float(e["x"]), float(e["y"]))
	check("H abre sem migração: mesmo lugar (%s), mapa %s, arquivo do mundo intacto ao abrir" % [p, str(e["map"])],
			player.global_position.distance_to(p) < 1.0 and str(world.call("current_map_id")) == str(e["map"])
			and FileAccess.get_file_as_string(SANDBOX + "world_save.json") == disk_before)
	check("H volta já nadando (SWIMMING, sem animação de entrada) com o boiar próprio (%s), marca da oficina e afundamento 54" % String(spr.animation),
			int(player.get("swim_state")) == 2 and changes.is_empty() and String(spr.animation).begins_with("swim_idle_")
			and float(m.get_shader_parameter("water_line")) >= 999.0 and float(m.get_shader_parameter("sink_local")) == 54.0)
	var run: Dictionary = await _drive(Vector2.UP, 0.6, func(_smp): return false)
	var last: Dictionary = (run["samples"] as Array).back()
	check("H nada com a braçada própria depois de abrir o save da 0.10.1 (swim_up)",
			str(last["anim"]) == "swim_up" and (run["changes"] as Array).is_empty() and player.global_position.y < p.y - 20.0)
	# grava de novo no mesmo lugar (a swim0101_b da 0.10.1 roda em seguida e confere o lugar)
	player.call("teleport_to", p)
	await frames(3)
	save_all()
	await frames(2)
	var w2: Dictionary = read_json(SANDBOX + "world_save.json")
	var c2: Dictionary = read_json(SANDBOX + "save_game.json")
	var raw: String = FileAccess.get_file_as_string(SANDBOX + "world_save.json") + FileAccess.get_file_as_string(SANDBOX + "save_game.json")
	check("H gravado de novo: mundo versão 4 e personagem versão 2, as mesmas chaves (nada novo no save)",
			int(w2.get("version", 0)) == 4 and int(c2.get("version", 0)) == 2 and _same_keys(w2, fx_world) and _same_keys(c2, fx_char)
			and _same_keys(w2.get("player", {}), fx_world.get("player", {})))
	check("H o save não guarda nada da natação nem da animação (estado, submersão, quadro, swim_)",
			raw.findn("swim") < 0 and raw.findn("submer") < 0 and raw.findn("anim") < 0 and raw.findn("frame") < 0)
	check("H personagem igual ao da 0.10.1 (nível, XP, vida, inventário, equipamentos)",
			int(c2.get("level", -1)) == int(fx_char.get("level", -2)) and int(c2.get("xp", -1)) == int(fx_char.get("xp", -2))
			and int(c2.get("hp", -1)) == int(fx_char.get("hp", -2)) and _sorted_json(c2.get("inventory", [])) == _sorted_json(fx_char.get("inventory", []))
			and _sorted_json(c2.get("equipment", {})) == _sorted_json(fx_char.get("equipment", {})))
	await finish()


func _same_keys(a: Variant, b: Variant) -> bool:
	if not (a is Dictionary) or not (b is Dictionary):
		return false
	var ka: Array = (a as Dictionary).keys()
	var kb: Array = (b as Dictionary).keys()
	ka.sort()
	kb.sort()
	return ka == kb
