extends RefCounted
## 0.8.0: transforma uma folha de árvores (PNG em grade, ex.: 512x640 = 4x4 células de 128x160) em espécies de
## árvore do jogo (.tres), SEM redimensionar nada (pixel art intacta: só recorta e posiciona).
##
## Quem chama: slice_tree_sheet.gd (linha de comando) ou slice_tree_sheet_editor.gd (botão no editor).
## O que entra: um manifesto JSON (veja tree_sheet.example.json) dizendo qual célula é qual espécie/estado.
## O que sai:
##   - um .tres por espécie (ResourceNodeData) com AtlasTextures apontando para a folha (sem copiar a imagem);
##   - opcional: a espécie acrescentada aos biomas indicados;
##   - opcional: a espécie no lugar de uma espécie provisória ("replaces": "pine_tree"), em todos os biomas onde ela
##     aparece, com o mesmo peso (a provisória sai da lista; o arquivo dela não é apagado);
##   - uma imagem de conferência (preview) com a base do tronco, a área do toque e o pé (colisão) de cada célula;
##   - um relatório no console (avisos: célula vazia, desenho encostando na borda da célula, tronco não achado...).
##
## Base do tronco (origem da árvore = ponto que fica no chão, usado na ordenação por Y):
##   - linha mais baixa com pixels opacos (alfa >= alpha_threshold; sombras semitransparentes são ignoradas);
##   - nas últimas `trunk_rows` linhas, as colunas mais cheias formam o tronco: o centro delas é o X da base;
##   - Y da base = fundo do tronco menos `anchor_lift` pixels (como as árvores originais).
##   Se a detecção errar, o manifesto aceita a base escolhida à mão ("base": {"healthy": [x, y]}).
##
## Estados com tamanhos/posições diferentes dentro da célula (ex.: o toco mais baixo) ficam alinhados pela base:
## cada AtlasTexture recebe uma margem transparente, então todos usam o mesmo sprite_offset.
##
## 0.9.0 — folhas que NÃO são uma grade ("layout": "regions"): cada estado diz o retângulo do desenho na folha e a
## base ({"rect": [x, y, w, h], "base": [x, y]}, em pixels da folha). É o formato que
## tools/world_authoring/user_sprites.py gera para as folhas enviadas pelo dono do projeto.
##   - árvores: estados healthy, damaged, bare (sem folhas), fallen (deitada, usada na queda) e stump. Viram
##     stage_textures = [healthy, damaged, bare] e falling_texture = fallen.
##   - rochas ("kind": "rock"): "stages" = 5 desenhos do maior ao montinho de pedrinhas. Cada tipo gera variantes que
##     COMEÇAM em desenhos diferentes ("variants": grande = 1º, media = 2º, pequena = 3º); o montinho é o esgotado.
##     A colisão e a área de toque encolhem a cada estágio.

const ResourceNodeData = preload("res://scripts/data/resource_node_data.gd")

## Tamanho -> [size_class, vida (golpes), madeira]. Proporcional ao tamanho, como pedido (grande 5, gigante 8).
const SIZES := {
	"small": [0, 2, 2],
	"medium": [1, 3, 3],
	"large": [2, 5, 5],
	"giant": [3, 8, 8],
}
const LOOT_PATH := "res://data/world/loot/wood_%d.tres"
const STONE_LOOT_PATH := "res://data/world/loot/stone_%d.tres"
## 0.9.0: estados das folhas em regiões (árvores).
const REGION_TREE_STATES := ["healthy", "damaged", "bare", "fallen", "stump"]
## 0.9.0: variantes de rocha -> [desenho inicial, vida, pedra, size_class, peso relativo no bioma, nome].
const ROCK_VARIANTS := {
	"grande": [0, 6, 3, 2, 0.25, "grande"],
	"media": [1, 4, 2, 1, 0.5, "média"],
	"pequena": [2, 2, 1, 0, 1.0, "pequena"],
}
const BIOME_DIR := "res://data/world/biomes/"
## Toco usado quando a folha não traz um (fica marcado como pendente/placeholder).
const FALLBACK_STUMP := "res://assets/resources/oak_tree_stump.png"
const FALLBACK_STUMP_ANCHOR := Vector2i(32, 64)

var problems: Array = []    # erros: nada é gravado se houver algum
var warnings: Array = []    # avisos: grava, mas é bom conferir
var report: Array = []      # linhas do relatório
var written: Array = []     # arquivos gravados

var _sheet_path: String = ""
var _sheet: Image
var _cell := Vector2i(128, 160)
var _grid := Vector2i(4, 4)
var _alpha: int = 128
var _trunk_rows: int = 12
var _lift: int = 2
var _layout: String = "grid"
var _kind: String = "tree"


## Lê o manifesto, analisa e (se dry_run = false) grava as espécies. Retorna true se não houve erro.
func run_manifest(manifest_path: String, dry_run: bool) -> bool:
	var text: String = FileAccess.get_file_as_string(manifest_path)
	if text == "":
		problems.append("Manifesto não encontrado ou vazio: %s" % manifest_path)
		return false
	var m: Variant = JSON.parse_string(text)
	if not (m is Dictionary):
		problems.append("Manifesto não é um JSON válido: %s" % manifest_path)
		return false
	return run(m, dry_run)


func run(m: Dictionary, dry_run: bool) -> bool:
	_sheet_path = str(m.get("sheet", ""))
	_cell = _vec2i(m.get("cell_size", [128, 160]), Vector2i(128, 160))
	_grid = _vec2i(m.get("grid", [4, 4]), Vector2i(4, 4))
	_alpha = int(m.get("alpha_threshold", 128))
	_trunk_rows = int(m.get("trunk_rows", 12))
	_lift = int(m.get("anchor_lift", 2))
	_layout = str(m.get("layout", "grid"))
	_kind = str(m.get("kind", "tree"))
	var out_dir: String = str(m.get("output_dir", "res://data/world/species/"))
	if not out_dir.ends_with("/"):
		out_dir += "/"
	_sheet = Image.load_from_file(ProjectSettings.globalize_path(_sheet_path)) if _sheet_path != "" else null
	if _sheet == null:
		problems.append("Não consegui abrir a folha '%s'." % _sheet_path)
		return false
	_sheet.convert(Image.FORMAT_RGBA8)
	var expected := Vector2i(_cell.x * _grid.x, _cell.y * _grid.y)
	if _layout == "regions":
		pass   # sem grade: cada estado diz o seu retângulo
	elif _sheet.get_size() != expected:
		warnings.append("A folha tem %dx%d; o manifesto descreve %dx%d (%dx%d células de %dx%d). Só a grade descrita é usada."
				% [_sheet.get_width(), _sheet.get_height(), expected.x, expected.y, _grid.x, _grid.y, _cell.x, _cell.y])
		if _sheet.get_width() < expected.x or _sheet.get_height() < expected.y:
			problems.append("A folha é menor que a grade descrita.")
			return false
	var species_list: Array = m.get("species", [])
	if species_list.is_empty():
		problems.append("O manifesto não lista nenhuma espécie.")
		return false
	var plans: Array = []
	var ids: Dictionary = {}
	for sp in species_list:
		var made: Array = []
		if _layout == "regions" and _kind == "rock":
			made = _plan_rock_regions(sp)
		elif _layout == "regions":
			made = [_plan_tree_regions(sp)]
		else:
			made = [_plan_species(sp)]
		for plan in made:
			if (plan as Dictionary).is_empty():
				continue
			if ids.has(plan["id"]):
				problems.append("Espécie repetida no manifesto: %s" % plan["id"])
				continue
			ids[plan["id"]] = true
			plans.append(plan)
	var preview_path: String = str(m.get("preview", "user://tree_sheet_preview.png"))
	_write_preview(plans, preview_path)
	if not problems.is_empty() or dry_run:
		return problems.is_empty()
	# precisa da folha importada (Texture2D) para as AtlasTextures apontarem para ela
	if not ResourceLoader.exists(_sheet_path):
		problems.append("A folha ainda não foi importada pelo Godot. Abra o projeto no editor (ou rode: godot --headless --import) e tente de novo.")
		return false
	var tex: Texture2D = load(_sheet_path) as Texture2D
	if tex == null:
		problems.append("A folha '%s' não carregou como textura." % _sheet_path)
		return false
	DirAccess.make_dir_recursive_absolute(out_dir)
	for plan in plans:
		if plan.has("rock"):
			_save_rock(plan, tex, out_dir)
		else:
			_save_species(plan, tex, out_dir)
	return problems.is_empty()


# ---------------------------------------------------------------- análise

func _plan_species(sp: Dictionary) -> Dictionary:
	var id: String = str(sp.get("id", ""))
	if id == "" or not id.is_valid_identifier():
		problems.append("Espécie com id inválido '%s' (use letras minúsculas, números e _)." % id)
		return {}
	var size: String = str(sp.get("size", "medium"))
	if not SIZES.has(size):
		problems.append("%s: tamanho '%s' desconhecido (use small, medium, large ou giant)." % [id, size])
		return {}
	var base_over: Dictionary = sp.get("base", {})
	var states: Dictionary = {}
	for st in ["healthy", "damaged", "stump"]:
		if not sp.has(st):
			continue
		var cell: Vector2i = _vec2i(sp[st], Vector2i(-1, -1))
		if cell.x < 0 or cell.y < 0 or cell.x >= _grid.x or cell.y >= _grid.y:
			problems.append("%s: célula %s de '%s' fora da grade %dx%d." % [id, str(sp[st]), st, _grid.x, _grid.y])
			return {}
		var a: Dictionary = _analyze_cell(cell, "%s/%s" % [id, st])
		if a.is_empty():
			return {}
		if base_over.has(st):
			a["anchor"] = _vec2i(base_over[st], a["anchor"])
			a["manual"] = true
		states[st] = a
	if not states.has("healthy"):
		problems.append("%s: falta a célula 'healthy' (árvore inteira)." % id)
		return {}
	var borrowed: Array = []
	if not states.has("damaged"):
		states["damaged"] = states["healthy"]   # mesma imagem; a barra de vida mostra o dano
	if not states.has("stump"):
		var st_img := Image.load_from_file(ProjectSettings.globalize_path(FALLBACK_STUMP))
		st_img.convert(Image.FORMAT_RGBA8)
		var bb: Rect2i = _bbox(st_img, Rect2i(Vector2i.ZERO, st_img.get_size()), 1)
		states["stump"] = {"cell": Vector2i(-1, -1), "region": bb, "anchor": FALLBACK_STUMP_ANCHOR, "opaque": bb,
				"trunk_w": 14, "manual": false, "external": FALLBACK_STUMP}
		borrowed.append("toco (usa o toco do carvalho original)")
	# moldura comum (relativa à base) que cabe todos os estados
	var u := Rect2i()
	var first := true
	for st in states:
		var a: Dictionary = states[st]
		var rel := Rect2i((a["region"] as Rect2i).position - (a["anchor"] as Vector2i), (a["region"] as Rect2i).size)
		u = rel if first else u.merge(rel)
		first = false
	var h: Dictionary = states["healthy"]
	var opaque_rel := Rect2i((h["opaque"] as Rect2i).position - (h["anchor"] as Vector2i), (h["opaque"] as Rect2i).size)
	var tw: int = clampi(int(h["trunk_w"]), 10, 28)
	tw -= tw % 2
	var size_info: Array = SIZES[size]
	var plan := {
		"id": id,
		"name": str(sp.get("name", id.capitalize())),
		"material": str(sp.get("material", "Madeira")),
		"size": size,
		"size_class": int(size_info[0]),
		"hp": int(sp.get("hp", size_info[1])),
		"wood": int(sp.get("wood", size_info[2])),
		"states": states,
		"frame": u,
		"select": Rect2(opaque_rel.position.x, opaque_rel.position.y, opaque_rel.size.x, -opaque_rel.position.y + 2),
		"footprint": Rect2(-tw / 2, -7, tw, 8),
		"chips": _chip_colors(h),
		"biomes": sp.get("biomes", {}),
		"replaces": str(sp.get("replaces", "")),
		"borrowed": borrowed,
	}
	var line := "%s (%s, %d golpes, %d madeira): base %s na célula %s%s; tronco %d px; desenho %dx%d" % [
			id, size, plan["hp"], plan["wood"], str(h["anchor"]), str(h["cell"]),
			" (manual)" if bool(h["manual"]) else "", int(h["trunk_w"]), u.size.x, u.size.y]
	report.append(line)
	for b in borrowed:
		warnings.append("%s: sem %s — conteúdo provisório até a folha trazer essa imagem." % [id, b])
	return plan


# ---------------------------------------------------------------- 0.9.0: folhas em regiões

## Um estado de uma folha em regiões: analisa o retângulo e, se o manifesto trouxer "base", usa a base dada.
func _region_state(entry: Variant, label: String) -> Dictionary:
	if not (entry is Dictionary) or not (entry as Dictionary).has("rect"):
		problems.append("%s: falta \"rect\" [x, y, largura, altura]." % label)
		return {}
	var r: Array = entry["rect"]
	var rect := Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3]))
	if rect.position.x < 0 or rect.position.y < 0 or rect.end.x > _sheet.get_width() or rect.end.y > _sheet.get_height():
		problems.append("%s: o retângulo %s sai da folha (%dx%d)." % [label, str(rect), _sheet.get_width(), _sheet.get_height()])
		return {}
	var a: Dictionary = _analyze_rect(rect, label)
	if a.is_empty():
		return {}
	if (entry as Dictionary).has("base"):
		a["anchor"] = _vec2i(entry["base"], a["anchor"] as Vector2i + rect.position) - rect.position
		a["manual"] = true
	return a


## Moldura comum (relativa à base) que cabe todos os estados dados.
func _frame_of(list: Array) -> Rect2i:
	var u := Rect2i()
	var first := true
	for a in list:
		var rel := Rect2i((a["region"] as Rect2i).position - (a["anchor"] as Vector2i), (a["region"] as Rect2i).size)
		u = rel if first else u.merge(rel)
		first = false
	return u


func _opaque_rel(a: Dictionary) -> Rect2i:
	return Rect2i((a["opaque"] as Rect2i).position - (a["anchor"] as Vector2i), (a["opaque"] as Rect2i).size)


## Árvore de uma folha em regiões (5 estados).
func _plan_tree_regions(sp: Dictionary) -> Dictionary:
	var id: String = str(sp.get("id", ""))
	if id == "" or not id.is_valid_identifier():
		problems.append("Espécie com id inválido '%s' (use letras minúsculas, números e _)." % id)
		return {}
	var size: String = str(sp.get("size", "medium"))
	if not SIZES.has(size):
		problems.append("%s: tamanho '%s' desconhecido (use small, medium, large ou giant)." % [id, size])
		return {}
	var states: Dictionary = {}
	for st in REGION_TREE_STATES:
		if not sp.has(st):
			problems.append("%s: falta o estado '%s'." % [id, st])
			return {}
		var a: Dictionary = _region_state(sp[st], "%s/%s" % [id, st])
		if a.is_empty():
			return {}
		states[st] = a
	var h: Dictionary = states["healthy"]
	var opaque_rel: Rect2i = _opaque_rel(h)
	var tw: int = clampi(int(h["trunk_w"]), 10, 28)
	tw -= tw % 2
	var size_info: Array = SIZES[size]
	var frame: Rect2i = _frame_of(states.values())
	report.append("%s (%s, %d golpes, %d madeira): base %s; tronco %d px; desenho %dx%d; moldura %dx%d (com a árvore deitada)" % [
			id, size, int(sp.get("hp", size_info[1])), int(sp.get("wood", size_info[2])), str(h["anchor"] as Vector2i + (h["rect"] as Rect2i).position),
			int(h["trunk_w"]), opaque_rel.size.x, opaque_rel.size.y, frame.size.x, frame.size.y])
	return {
		"id": id,
		"name": str(sp.get("name", id.capitalize())),
		"material": str(sp.get("material", "Madeira")),
		"size": size,
		"size_class": int(size_info[0]),
		"hp": int(sp.get("hp", size_info[1])),
		"wood": int(sp.get("wood", size_info[2])),
		"states": states,
		"frame": frame,
		"select": Rect2(opaque_rel.position.x, opaque_rel.position.y, opaque_rel.size.x, -opaque_rel.position.y + 2),
		"footprint": Rect2(-tw / 2, -7, tw, 8),
		"chips": _chip_colors(h),
		"biomes": sp.get("biomes", {}),
		"replaces": str(sp.get("replaces", "")),
		"borrowed": [],
		"regions": true,
	}


## Rocha de uma folha em regiões: 5 desenhos (do maior ao montinho). Uma espécie por variante pedida.
func _plan_rock_regions(sp: Dictionary) -> Array:
	var id: String = str(sp.get("id", ""))
	if id == "" or not id.is_valid_identifier():
		problems.append("Rocha com id inválido '%s'." % id)
		return []
	var stages_in: Array = sp.get("stages", [])
	if stages_in.size() != 5:
		problems.append("%s: são 5 desenhos (do maior ao montinho de pedrinhas); vieram %d." % [id, stages_in.size()])
		return []
	var analyzed: Array = []
	for i in 5:
		var a: Dictionary = _region_state(stages_in[i], "%s/desenho %d" % [id, i + 1])
		if a.is_empty():
			return []
		analyzed.append(a)
	var out: Array = []
	var base_name: String = str(sp.get("name", id.capitalize()))
	var biomes: Dictionary = sp.get("biomes", {})
	for v in sp.get("variants", ["grande", "media", "pequena"]):
		if not ROCK_VARIANTS.has(str(v)):
			problems.append("%s: variante '%s' desconhecida (grande, media ou pequena)." % [id, str(v)])
			continue
		var info: Array = ROCK_VARIANTS[str(v)]
		var used: Array = analyzed.slice(int(info[0]))
		var feet: Array = []
		var selects: Array = []
		for i in used.size() - 1:
			var op: Rect2i = _opaque_rel(used[i])
			var fw: int = maxi(10, int(round(op.size.x * 0.72)))
			fw -= fw % 2
			var fh: int = clampi(int(round(op.size.y * 0.28)), 8, 40)
			var cx: int = op.position.x + op.size.x / 2
			feet.append(Rect2(cx - fw / 2, 2 - fh, fw, fh))
			selects.append(Rect2(op.position.x, op.position.y, op.size.x, -op.position.y + 3))
		var first_op: Rect2i = _opaque_rel(used[0])
		var size_class: int = int(info[3])
		if size_class == 2 and first_op.size.x > 128:
			size_class = 3   # pedra com mais de 4 tiles de largura: espaço de gigante no mundo (grade de 6x6 tiles)
		var w: Dictionary = {}
		for b in biomes:
			w[b] = float(biomes[b]) * float(info[4])
		var states: Dictionary = {}
		for i in used.size():
			states["desenho_%d" % (int(info[0]) + i + 1)] = used[i]
		var vid: String = "%s_%s" % [id, str(v)]
		report.append("%s (%s: desenhos %d a 5, %d golpes, %d pedra): %dx%d; pé %s" % [
				vid, str(info[5]), int(info[0]) + 1, int(info[1]), int(info[2]), first_op.size.x, first_op.size.y, str(feet[0])])
		out.append({
			"id": vid,
			"rock": true,
			"name": "%s (%s)" % [base_name, str(info[5])],
			"material": str(sp.get("material", "Pedra")),
			"hp": int(info[1]),
			"stone": int(info[2]),
			"size_class": size_class,
			"stages": used,
			"states": states,
			"frame": _frame_of(used),
			"feet": feet,
			"selects": selects,
			"select": selects[0],
			"footprint": feet[0],
			"fade": int(info[0]) <= 1,
			"chips": _rock_chip_colors(used[0]),
			"biomes": w,
		})
	return out


func _rock_chip_colors(a: Dictionary) -> PackedColorArray:
	var rect: Rect2i = a["rect"]
	var opaque: Rect2i = a["opaque"]
	var out := PackedColorArray()
	for c in _top_colors(Rect2i(rect.position + opaque.position, opaque.size), 12):
		if (c as Color).get_luminance() >= 0.15 and out.size() < 3:   # o contorno quase preto não vira lasca
			out.append(c)
	if out.is_empty():
		out.append(Color(0.55, 0.55, 0.6))
	return out


## Analisa uma célula: região desenhada (alfa > 0), área opaca, base do tronco e largura do tronco.
func _analyze_cell(cell: Vector2i, label: String) -> Dictionary:
	var rect := Rect2i(cell * _cell, _cell)
	var region: Rect2i = _bbox(_sheet, rect, 1)
	if region.size == Vector2i.ZERO:
		problems.append("%s: a célula %s está vazia." % [label, str(cell)])
		return {}
	# desenho encostando na borda da célula = provavelmente cortado pela grade
	if region.position.x == rect.position.x or region.end.x == rect.end.x or region.position.y == rect.position.y:
		warnings.append("%s: o desenho encosta na borda da célula %s (pode estar cortado ou a grade não bate)." % [label, str(cell)])
	var a: Dictionary = _analyze_rect(rect, label)
	if not a.is_empty():
		a["cell"] = cell
		if absf((a["anchor"] as Vector2i).x - _cell.x * 0.5) > _cell.x * 0.3:
			warnings.append("%s: a base ficou longe do meio da célula (x=%d). Confira." % [label, (a["anchor"] as Vector2i).x])
	return a


## Analisa um retângulo da folha (célula da grade ou, na 0.9.0, o retângulo de um desenho).
func _analyze_rect(rect: Rect2i, label: String) -> Dictionary:
	var region: Rect2i = _bbox(_sheet, rect, 1)
	if region.size == Vector2i.ZERO:
		problems.append("%s: o retângulo %s está vazio." % [label, str(rect)])
		return {}
	var opaque: Rect2i = _bbox(_sheet, rect, _alpha)
	if opaque.size == Vector2i.ZERO:
		opaque = region
	# fundo do tronco: última linha com pelo menos 2 pixels opacos
	var bottom: int = -1
	for y in range(opaque.end.y - 1, opaque.position.y - 1, -1):
		var count := 0
		for x in range(opaque.position.x, opaque.end.x):
			if _sheet.get_pixel(x, y).a8 >= _alpha:
				count += 1
		if count >= 2:
			bottom = y
			break
	if bottom < 0:
		bottom = opaque.end.y - 1
	# colunas mais cheias nas últimas linhas = tronco
	var y0: int = maxi(opaque.position.y, bottom - _trunk_rows + 1)
	var counts: PackedInt32Array = PackedInt32Array()
	counts.resize(opaque.size.x)
	var best: int = 0
	for i in opaque.size.x:
		var c := 0
		for y in range(y0, bottom + 1):
			if _sheet.get_pixel(opaque.position.x + i, y).a8 >= _alpha:
				c += 1
		counts[i] = c
		best = maxi(best, c)
	var center_x: float = (opaque.position.x + opaque.end.x) * 0.5
	var run_start := -1
	var best_run := Vector2i(-1, -1)
	var best_dist: float = INF
	var limit: int = maxi(2, int(ceil(best * 0.6)))
	for i in opaque.size.x + 1:
		var full: bool = i < opaque.size.x and counts[i] >= limit
		if full and run_start < 0:
			run_start = i
		elif not full and run_start >= 0:
			var mid: float = opaque.position.x + (run_start + i - 1) * 0.5
			if absf(mid - center_x) < best_dist:
				best_dist = absf(mid - center_x)
				best_run = Vector2i(run_start, i - 1)
			run_start = -1
	var anchor_x: int
	var trunk_w: int
	if best_run.x < 0:
		warnings.append("%s: tronco não encontrado; usei o meio do desenho. Confira na imagem de conferência." % label)
		anchor_x = int(center_x)
		trunk_w = 14
	else:
		anchor_x = opaque.position.x + (best_run.x + best_run.y + 1) / 2
		trunk_w = best_run.y - best_run.x + 1
	var anchor := Vector2i(anchor_x, bottom + 1 - _lift) - rect.position
	return {
		"cell": Vector2i(-1, -1),
		"region": Rect2i(region.position - rect.position, region.size),   # relativo à célula
		"opaque": Rect2i(opaque.position - rect.position, opaque.size),
		"anchor": anchor,                                                  # relativo à célula
		"trunk_w": trunk_w,
		"manual": false,
		"rect": rect,
	}


func _bbox(img: Image, rect: Rect2i, min_alpha: int) -> Rect2i:
	var x0 := rect.end.x
	var y0 := rect.end.y
	var x1 := rect.position.x - 1
	var y1 := rect.position.y - 1
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			if img.get_pixel(x, y).a8 >= min_alpha:
				x0 = mini(x0, x)
				y0 = mini(y0, y)
				x1 = maxi(x1, x)
				y1 = maxi(y1, y)
	if x1 < x0:
		return Rect2i()
	return Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1)


## Cores das lascas: as 2 cores mais comuns do tronco e as 2 mais comuns da copa.
func _chip_colors(a: Dictionary) -> PackedColorArray:
	var rect: Rect2i = a["rect"]
	var anchor: Vector2i = a["anchor"]
	var opaque: Rect2i = a["opaque"]
	var trunk := Rect2i(rect.position + anchor + Vector2i(-int(a["trunk_w"]) / 2, -10), Vector2i(maxi(2, int(a["trunk_w"])), 8))
	var crown := Rect2i(rect.position + opaque.position, Vector2i(opaque.size.x, opaque.size.y / 2))
	var out := PackedColorArray()
	for r in [trunk, crown]:
		for c in _top_colors(r, 2):
			out.append(c)
	return out


func _top_colors(r: Rect2i, n: int) -> Array:
	var freq: Dictionary = {}
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if x < 0 or y < 0 or x >= _sheet.get_width() or y >= _sheet.get_height():
				continue
			var c: Color = _sheet.get_pixel(x, y)
			if c.a8 < _alpha:
				continue
			var key: int = c.to_rgba32() | 0xff
			freq[key] = int(freq.get(key, 0)) + 1
	var keys: Array = freq.keys()
	keys.sort_custom(func(a, b): return int(freq[a]) > int(freq[b]))
	var out: Array = []
	for k in keys.slice(0, n):
		out.append(Color.hex(int(k)))
	while out.size() < n:
		out.append(Color(0.43, 0.27, 0.16))
	return out


# ---------------------------------------------------------------- gravação

func _atlas_for(a: Dictionary, sheet_tex: Texture2D, frame: Rect2i) -> AtlasTexture:
	var at := AtlasTexture.new()
	var region: Rect2i = a["region"]
	var anchor: Vector2i = a["anchor"]
	if a.has("external"):
		at.atlas = load(str(a["external"])) as Texture2D
		at.region = Rect2(region)
	else:
		at.atlas = sheet_tex
		at.region = Rect2((a["rect"] as Rect2i).position + region.position, region.size)
	var rel_pos: Vector2i = region.position - anchor
	at.margin = Rect2(rel_pos - frame.position, frame.size - region.size)
	at.filter_clip = true
	return at


func _save_species(plan: Dictionary, sheet_tex: Texture2D, out_dir: String) -> void:
	var d: Resource = ResourceNodeData.new()
	var frame: Rect2i = plan["frame"]
	var states: Dictionary = plan["states"]
	d.set("resource_id", str(plan["id"]))
	d.set("display_name", plan["name"])
	d.set("max_hp", plan["hp"])
	d.set("damaged_below_fraction", 0.67)
	d.set("required_tool", 1)
	d.set("min_tool_power", 1)
	var loot_path: String = LOOT_PATH % int(plan["wood"])
	if not ResourceLoader.exists(loot_path):
		warnings.append("%s: não existe %s; usei wood_3. Crie a tabela se quiser outra quantidade." % [plan["id"], loot_path])
		loot_path = LOOT_PATH % 3
	d.set("reward_table", load(loot_path))
	d.set("texture_healthy", _atlas_for(states["healthy"], sheet_tex, frame))
	d.set("texture_damaged", _atlas_for(states["damaged"], sheet_tex, frame))
	d.set("texture_exhausted", _atlas_for(states["stump"], sheet_tex, frame))
	if plan.has("regions"):
		# 0.9.0: inteira -> com corte -> sem folhas (pela vida restante); a deitada aparece na queda
		var stage_list: Array[Texture2D] = []
		for st in ["healthy", "damaged", "bare"]:
			stage_list.append(_atlas_for(states[st], sheet_tex, frame))
		d.set("stage_textures", stage_list)
		d.set("falling_texture", _atlas_for(states["fallen"], sheet_tex, frame))
	d.set("sprite_offset", Vector2(frame.position))
	d.set("exhaust_effect", ResourceNodeData.EXHAUST_FALL)
	d.set("chip_colors", plan["chips"])
	d.set("hit_fx", "chop")
	d.set("exhausted_collision_size", Vector2.ZERO)
	d.set("select_rect", plan["select"])
	d.set("footprint_rect", plan["footprint"])
	d.set("category", 0)
	d.set("size_class", plan["size_class"])
	d.set("material_label", plan["material"])
	d.set("canopy_fade", true)
	d.set("placeholder", not (plan["borrowed"] as Array).is_empty())
	var path: String = out_dir + str(plan["id"]) + ".tres"
	var err: int = ResourceSaver.save(d, path, ResourceSaver.FLAG_CHANGE_PATH)
	if err != OK:
		problems.append("Não consegui gravar %s (erro %d)." % [path, err])
		return
	written.append(path)
	var biomes: Dictionary = plan["biomes"]
	for biome_id in biomes:
		_add_to_biome(str(biome_id), path, float(biomes[biome_id]))
	if str(plan["replaces"]) != "":
		_replace_in_biomes(str(plan["replaces"]), path)


## 0.9.0: rocha com estágios (pedra encolhe a cada golpe; o montinho é o esgotado, sem colisão).
func _save_rock(plan: Dictionary, sheet_tex: Texture2D, out_dir: String) -> void:
	var d: Resource = ResourceNodeData.new()
	var frame: Rect2i = plan["frame"]
	var used: Array = plan["stages"]
	d.set("resource_id", str(plan["id"]))
	d.set("display_name", plan["name"])
	d.set("max_hp", plan["hp"])
	d.set("damaged_below_fraction", 0.67)
	d.set("required_tool", 2)
	d.set("min_tool_power", 1)
	var loot_path: String = STONE_LOOT_PATH % int(plan["stone"])
	if not ResourceLoader.exists(loot_path):
		warnings.append("%s: não existe %s; usei stone_1." % [plan["id"], loot_path])
		loot_path = STONE_LOOT_PATH % 1
	d.set("reward_table", load(loot_path))
	var tex_list: Array[Texture2D] = []
	for i in used.size() - 1:
		tex_list.append(_atlas_for(used[i], sheet_tex, frame))
	d.set("stage_textures", tex_list)
	d.set("texture_healthy", tex_list[0])
	d.set("texture_damaged", tex_list[1] if tex_list.size() > 1 else tex_list[0])
	d.set("texture_exhausted", _atlas_for(used[used.size() - 1], sheet_tex, frame))
	var feet: Array[Rect2] = []
	for r in plan["feet"]:
		feet.append(r)
	var selects: Array[Rect2] = []
	for r in plan["selects"]:
		selects.append(r)
	d.set("stage_footprints", feet)
	d.set("stage_select_rects", selects)
	d.set("sprite_offset", Vector2(frame.position))
	d.set("exhaust_effect", ResourceNodeData.EXHAUST_CRUMBLE)
	d.set("chip_colors", plan["chips"])
	d.set("hit_fx", "spark")
	d.set("exhausted_collision_size", Vector2.ZERO)
	d.set("select_rect", plan["select"])
	d.set("footprint_rect", plan["footprint"])
	d.set("category", 1)
	d.set("size_class", plan["size_class"])
	d.set("material_label", plan["material"])
	d.set("canopy_fade", bool(plan["fade"]))
	d.set("placeholder", false)
	var path: String = out_dir + str(plan["id"]) + ".tres"
	var err: int = ResourceSaver.save(d, path, ResourceSaver.FLAG_CHANGE_PATH)
	if err != OK:
		problems.append("Não consegui gravar %s (erro %d)." % [path, err])
		return
	written.append(path)
	var biomes: Dictionary = plan["biomes"]
	for biome_id in biomes:
		_add_to_biome(str(biome_id), path, float(biomes[biome_id]), "rock")


func _add_to_biome(biome_id: String, species_path: String, weight: float, kind: String = "tree") -> void:
	var bpath: String = BIOME_DIR + biome_id + ".tres"
	if not ResourceLoader.exists(bpath):
		warnings.append("Bioma '%s' não existe (%s); a espécie não foi acrescentada a ele." % [biome_id, bpath])
		return
	var bio: Resource = load(bpath)
	var sp: Resource = load(species_path)
	var list_key: String = "rock_species" if kind == "rock" else "tree_species"
	var weights_key: String = "rock_weights" if kind == "rock" else "tree_weights"
	var list: Array = bio.get(list_key)
	var weights: PackedFloat32Array = bio.get(weights_key)
	while weights.size() < list.size():
		weights.append(1.0)
	var idx: int = -1
	for i in list.size():
		if list[i] != null and (list[i] as Resource).resource_path == species_path:
			idx = i
	if idx >= 0:
		weights[idx] = weight
	else:
		list.append(sp)
		weights.append(weight)
	bio.set(list_key, list)
	bio.set(weights_key, weights)
	var err: int = ResourceSaver.save(bio, bpath)
	if err != OK:
		problems.append("Não consegui gravar o bioma %s (erro %d)." % [bpath, err])
	elif not written.has(bpath):
		written.append(bpath)


## Põe a espécie nova no lugar de `old_id` (resource_id da espécie provisória) em todos os biomas onde ela aparece,
## com o mesmo peso. Se a nova já estiver no bioma (pelo "biomes" do manifesto), só tira a provisória.
func _replace_in_biomes(old_id: String, species_path: String) -> void:
	var sp: Resource = load(species_path)
	var changed: PackedStringArray = []
	for f in DirAccess.get_files_at(BIOME_DIR):
		if not f.ends_with(".tres"):
			continue
		var bpath: String = BIOME_DIR + f
		var bio: Resource = load(bpath)
		var list: Array = bio.get("tree_species")
		var weights: PackedFloat32Array = bio.get("tree_weights")
		while weights.size() < list.size():
			weights.append(1.0)
		var new_list: Array = []
		var new_weights: PackedFloat32Array = []
		var has_new := false
		for i in list.size():
			if list[i] != null and (list[i] as Resource).resource_path == species_path:
				has_new = true
		var found := false
		for i in list.size():
			var r: Resource = list[i]
			if r != null and str(r.get("resource_id")) == old_id:
				found = true
				if not has_new:
					new_list.append(sp)
					new_weights.append(weights[i])
					has_new = true
				continue
			new_list.append(r)
			new_weights.append(weights[i])
		if not found:
			continue
		list.assign(new_list)  # a propriedade é Array[Resource] tipado: um Array comum seria recusado sem erro
		bio.set("tree_species", list)
		bio.set("tree_weights", new_weights)
		var err: int = ResourceSaver.save(bio, bpath)
		if err != OK:
			problems.append("Não consegui gravar o bioma %s (erro %d)." % [bpath, err])
		else:
			written.append(bpath)
			changed.append(f.get_basename())
	if changed.is_empty():
		warnings.append("'replaces': nenhum bioma tem a espécie '%s'; nada foi trocado." % old_id)
	else:
		report.append("%s ficou no lugar de '%s' em: %s" % [str(sp.get("resource_id")), old_id, ", ".join(changed)])


# ---------------------------------------------------------------- imagem de conferência

## Desenha sobre a folha (tamanho original, sem ampliar): grade (magenta), área do toque (ciano),
## pé/colisão (amarelo) e a base do tronco (cruz vermelha).
func _write_preview(plans: Array, path: String) -> void:
	var img: Image = _sheet.duplicate()
	for gy in (_grid.y + 1 if _layout != "regions" else 0):
		for x in range(0, mini(img.get_width(), _grid.x * _cell.x)):
			img.set_pixel(x, mini(gy * _cell.y, img.get_height() - 1), Color.MAGENTA)
	for gx in (_grid.x + 1 if _layout != "regions" else 0):
		for y in range(0, mini(img.get_height(), _grid.y * _cell.y)):
			img.set_pixel(mini(gx * _cell.x, img.get_width() - 1), y, Color.MAGENTA)
	for plan in plans:
		var states: Dictionary = plan["states"]
		var si: int = 0   # índice do estágio (rochas)
		for st in states:
			var a: Dictionary = states[st]
			if a.has("external"):
				continue
			var origin: Vector2i = (a["rect"] as Rect2i).position + (a["anchor"] as Vector2i)
			var foot: Rect2 = plan["footprint"]
			var sel: Rect2 = plan["select"]
			if plan.has("rock"):
				if si >= (plan["feet"] as Array).size():
					foot = Rect2()   # montinho esgotado: sem colisão
					sel = Rect2()
				else:
					foot = plan["feet"][si]
					sel = plan["selects"][si]
			if st == "healthy" or (plan.has("rock") and sel.size != Vector2.ZERO):
				_rect_outline(img, Rect2i(origin + Vector2i(sel.position), Vector2i(sel.size)), Color.CYAN)
			if foot.size != Vector2.ZERO and st != "fallen":
				_rect_outline(img, Rect2i(origin + Vector2i(foot.position), Vector2i(foot.size)), Color.YELLOW)
			si += 1
			for k in range(-4, 5):
				_put(img, origin + Vector2i(k, 0), Color.RED)
				_put(img, origin + Vector2i(0, k), Color.RED)
	var err: int = img.save_png(path)
	if err == OK:
		report.append("Imagem de conferência: %s" % ProjectSettings.globalize_path(path))
	else:
		warnings.append("Não consegui gravar a imagem de conferência em %s." % path)


func _rect_outline(img: Image, r: Rect2i, c: Color) -> void:
	for x in range(r.position.x, r.end.x):
		_put(img, Vector2i(x, r.position.y), c)
		_put(img, Vector2i(x, r.end.y - 1), c)
	for y in range(r.position.y, r.end.y):
		_put(img, Vector2i(r.position.x, y), c)
		_put(img, Vector2i(r.end.x - 1, y), c)


func _put(img: Image, p: Vector2i, c: Color) -> void:
	if p.x >= 0 and p.y >= 0 and p.x < img.get_width() and p.y < img.get_height():
		img.set_pixelv(p, c)


func _vec2i(v: Variant, fallback: Vector2i) -> Vector2i:
	if v is Array and (v as Array).size() >= 2:
		return Vector2i(int(v[0]), int(v[1]))
	return fallback


func print_summary() -> void:
	for line in report:
		print("[Árvores] ", line)
	for w in warnings:
		print("[Árvores] AVISO: ", w)
	for p in problems:
		print("[Árvores] ERRO: ", p)
	for f in written:
		print("[Árvores] gravado: ", f)
