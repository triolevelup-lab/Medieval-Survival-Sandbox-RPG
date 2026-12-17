extends "res://tests/world_tests_010.gd"
## Testes automáticos da 0.10.1. Mesmas utilidades e mesma pasta de teste (user://test_sandbox/) dos testes da 0.9.0 e
## da 0.10.0. Rodam DENTRO do motor (Godot 4.3, sem janela): NÃO substituem o teste num aparelho Android.
##
## Uso (pelo tests/run_world_tests.sh):
##   godot --headless --path . --script res://tests/world_tests_0101.gd -- --test-saves --phase=<fase>
## Fases:
##   states0101    A/B/I: Árvore Rosa Frondosa (5 estados: intacta, primeiro corte, muito danificada, caída, toco) e
##                 Rocha Rosa Maciça (5 estágios, colisão encolhendo): desenhos por golpe, queda sem girar a imagem,
##                 toco, restos sem colisão, recompensa uma vez só, mesma moldura (sem pulo) e persistência ao
##                 descarregar o chunk; deixa uma árvore e uma pedra só danificadas para a fase seguinte
##   states0101_b  I: reabre o jogo: toco, restos, dano parcial (vida, desenho e colisão) e itens iguais
##   water0101     C/D: as 4 águas com as imagens enviadas: ids, cor no mapa, prioridade, profundidade e bloqueio iguais;
##                 4 quadros a 3 por segundo, todos os tiles no mesmo relógio (sem início sorteado); peças por posição
##                 (gx mod 2, gy mod 2) dentro e entre chunks; emenda do bloco 2 x 2 sem salto; bordas = a mesma peça
##                 recortada; nenhuma borda faltando no mapa; animação só nos chunks carregados

const TREE_ID := "arvore_rosa_frondosa"
const ROCK_ID := "rocha_rosa_macica"
const EXPECT_0101 := "user://test_sandbox/expect_0101.json"
const TerrainPainter = preload("res://scripts/world/terrain_painter.gd")


func _run() -> void:
	match phase:
		"states0101":
			await _phase_states()
		"states0101_b":
			await _phase_states_b()
		"water0101":
			await _phase_water()
		_:
			await super._run()


# ---------------------------------------------------------------- utilidades

## Objetos planejados de uma espécie, do mais perto para o mais longe de `from`.
func _planned_of(objs: Array, rid: String, from: Vector2) -> Array:
	var out: Array = []
	for o in objs:
		var od: Dictionary = o
		if str((od["species"] as Resource).get("resource_id")) == rid:
			out.append(od)
	out.sort_custom(func(a, b): return (a["pos"] as Vector2).distance_to(from) < (b["pos"] as Vector2).distance_to(from))
	return out


## Último golpe pelo coletor de verdade, olhando cada quadro da queda (até `watch_s` segundos).
func _hit_and_watch(node: Node, watch_s: float) -> Dictionary:
	player.global_position = node.global_position + Vector2(0, 18)
	await frames(2)
	var h: Node = player.get("harvester")
	h.call("set_interaction_target", node)
	var data: Resource = node.get("data")
	var obs := {"result": int(h.call("try_harvest")), "saw_lying": false, "lying_texture_ok": false, "max_rotation": 0.0,
			"saw_blend": false, "stump_hidden_while_lying": true, "lying_frames": 0, "sprites_max": 0}
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(watch_s * 1000.0):
		await process_frame
		var n_spr: int = 0
		var lying_visible := false
		for c in node.get_children():
			if not (c is Sprite2D):
				continue
			n_spr += 1
			var s: Sprite2D = c
			obs["max_rotation"] = maxf(float(obs["max_rotation"]), absf(s.rotation))
			if s.name == "FallenTree":
				obs["saw_lying"] = true
				obs["lying_texture_ok"] = s.texture == data.get("falling_texture")
				if s.modulate.a > 0.05 and s.modulate.a < 0.95:
					obs["saw_blend"] = true
				if s.modulate.a >= 0.95:
					lying_visible = true
					obs["lying_frames"] = int(obs["lying_frames"]) + 1
		obs["sprites_max"] = maxi(int(obs["sprites_max"]), n_spr)
		var vis: Sprite2D = node.get("_visual")
		if lying_visible and vis != null and vis.self_modulate.a > 0.05:
			obs["stump_hidden_while_lying"] = false
	return obs


func _frame_sizes(d: Resource) -> Array:
	var out: Array = []
	for t in d.get("stage_textures"):
		out.append((t as Texture2D).get_size())
	if d.get("falling_texture") != null:
		out.append((d.get("falling_texture") as Texture2D).get_size())
	out.append((d.get("texture_exhausted") as Texture2D).get_size())
	return out


func _same_sizes(sizes: Array) -> bool:
	for s in sizes:
		if s != sizes[0]:
			return false
	return true


func _shape_size(node: Node) -> Vector2:
	var cs: CollisionShape2D = node.get("_body_shape")
	if cs == null or cs.disabled:
		return Vector2.ZERO
	return (cs.shape as RectangleShape2D).size


# ---------------------------------------------------------------- A/B/I

func _phase_states() -> void:
	await start_game()
	var tree_sp: Resource = load(USER_SPECIES_DIR + TREE_ID + ".tres")
	var rock_sp: Resource = load(USER_SPECIES_DIR + ROCK_ID + ".tres")
	check("A espécie %s carregada" % TREE_ID, tree_sp != null)
	check("B espécie %s carregada" % ROCK_ID, rock_sp != null)
	if tree_sp == null or rock_sp == null:
		await finish()
		return
	# dados: classes, recompensa, desenhos
	check("A gigante: resistência 8", int(tree_sp.get("max_hp")) == 8 and int(tree_sp.get("size_class")) == 3)
	var te: Resource = (tree_sp.get("reward_table") as Resource).get("entries")[0]
	check("A recompensa 8 madeira", str(te.get("item_id")) == "wood" and int(te.get("min_amount")) == 8 and int(te.get("max_amount")) == 8)
	check("A 3 estágios vivos + caída + toco", (tree_sp.get("stage_textures") as Array).size() == 3
			and tree_sp.get("falling_texture") != null and tree_sp.get("texture_exhausted") != null)
	check("A queda por dissolução (sem girar)", float(tree_sp.get("fall_blend_seconds")) > 0.0)
	var tsz: Array = _frame_sizes(tree_sp)
	check("A os 5 desenhos na mesma moldura (mesmo ponto de apoio, sem pulo)", _same_sizes(tsz), str(tsz))
	check("B média: resistência 4", int(rock_sp.get("max_hp")) == 4 and int(rock_sp.get("size_class")) == 1)
	var re: Resource = (rock_sp.get("reward_table") as Resource).get("entries")[0]
	check("B recompensa 2 pedras (igual à rocha rosa florida)", str(re.get("item_id")) == "stone" and int(re.get("min_amount")) == 2)
	check("B 4 estágios vivos + restos", (rock_sp.get("stage_textures") as Array).size() == 4 and rock_sp.get("texture_exhausted") != null)
	var rsz: Array = _frame_sizes(rock_sp)
	check("B os 5 desenhos na mesma moldura", _same_sizes(rsz), str(rsz))
	var fps: Array = rock_sp.get("stage_footprints")
	var shrinking := fps.size() == 4
	for i in range(1, fps.size()):
		var a0: Rect2 = fps[i - 1]
		var a1: Rect2 = fps[i]
		shrinking = shrinking and a1.get_area() < a0.get_area() and a0.encloses(a1)
	check("B colisão de cada estágio menor e dentro da anterior", shrinking, str(fps))
	check("B restos sem colisão", rock_sp.get("exhausted_collision_size") == Vector2.ZERO)
	# no mundo: o bosque tem as duas espécies novas
	var objs: Array = plan_all(src())
	var from: Vector2 = spawn_feet()
	var trees: Array = _planned_of(objs, TREE_ID, from)
	var rocks: Array = _planned_of(objs, ROCK_ID, from)
	check("A/B o plano do bosque tem as espécies novas", trees.size() >= 2 and rocks.size() >= 2,
			"%d árvores, %d pedras" % [trees.size(), rocks.size()])
	var expect := {}
	# ---- A: árvore até o toco
	equip_tool("basic_axe")
	var axe_power: int = int(game.items.get_item("basic_axe").tool_power)
	var t0: Dictionary = trees[0]
	await go_to(t0["pos"] + Vector2(0, 18))
	var tn: Node = node_by_id(str(t0["id"]))
	if check("A nó montado no chunk", tn != null):
		var st: Array = tree_sp.get("stage_textures")
		check("A estado 1 (intacta) com vida cheia", texture_of(tn) == st[0])
		var seen := {}
		var mismatch := 0
		var wood0: int = game.inventory.get_count("wood")
		var hits := 0
		while int(tn.get("hp")) > axe_power and hits < 20:
			if await harvest_hit(tn) != HarvestRules.Check.OK:
				break
			hits += 1
			var idx: int = int(tree_sp.call("stage_index", int(tn.get("hp"))))
			seen[idx] = true
			if texture_of(tn) != st[idx]:
				mismatch += 1
		check("A 1º golpe já mostra o primeiro corte; depois a muito danificada", seen.has(1) and seen.has(2) and mismatch == 0,
				"estágios vistos %s, %d diferenças" % [str(seen.keys()), mismatch])
		var obs: Dictionary = await _hit_and_watch(tn, 2.4)
		hits += 1
		check("A último golpe aceito e árvore esgotada", int(obs["result"]) == HarvestRules.Check.OK and bool(tn.call("is_exhausted")))
		check("A %d golpes (vida 8, machado poder %d)" % [ceili(8.0 / axe_power), axe_power], hits == ceili(8.0 / axe_power), str(hits))
		check("A queda mostra o desenho da árvore caída (estado 4)", bool(obs["saw_lying"]) and bool(obs["lying_texture_ok"]))
		check("A queda com transição (dissolução, sem troca seca)", bool(obs["saw_blend"]))
		check("A caída fica visível um instante", int(obs["lying_frames"]) >= 5, "%d quadros" % int(obs["lying_frames"]))
		check("A nenhuma imagem gira na queda", float(obs["max_rotation"]) < 0.001, str(obs["max_rotation"]))
		check("A o toco não aparece por baixo enquanto a caída está inteira", bool(obs["stump_hidden_while_lying"]))
		check("A acabou a queda: estado 5 (toco) e sprites extras removidos", texture_of(tn) == tree_sp.get("texture_exhausted")
				and (tn.get("_visual") as Sprite2D).self_modulate.a > 0.99 and tn.get_node_or_null("FallenTree") == null
				and tn.get_node_or_null("FallingTree") == null)
		check("A madeira +8 uma vez", game.inventory.get_count("wood") == wood0 + 8, "%d -> %d" % [wood0, game.inventory.get_count("wood")])
		check("A toco não é coletado de novo", await harvest_hit(tn) == HarvestRules.Check.EXHAUSTED)
		check("A toco sem colisão", _shape_size(tn) == Vector2.ZERO)
		expect["stump"] = {"id": t0["id"], "x": t0["pos"].x, "y": t0["pos"].y}
	# ---- A/I: segunda árvore só danificada (fica no estado 2 ou 3 para a persistência)
	var t1: Dictionary = trees[1]
	await go_to(t1["pos"] + Vector2(0, 18))
	var tn1: Node = node_by_id(str(t1["id"]))
	if check("I árvore parcial montada", tn1 != null):
		for i in 3:
			await harvest_hit(tn1)
		var hp1: int = int(tn1.get("hp"))
		var idx1: int = int(tree_sp.call("stage_index", hp1))
		check("I árvore parcial: vida %d, estágio %d" % [hp1, idx1], hp1 < 8 and hp1 > 0 and texture_of(tn1) == (tree_sp.get("stage_textures") as Array)[idx1])
		expect["tree_partial"] = {"id": t1["id"], "x": t1["pos"].x, "y": t1["pos"].y, "hp": hp1, "stage": idx1}
	# ---- B: pedra até os restos
	equip_tool("basic_pickaxe")
	var pick_power: int = int(game.items.get_item("basic_pickaxe").tool_power)
	var r0: Dictionary = rocks[0]
	await go_to(r0["pos"] + Vector2(0, 18))
	var rn: Node = node_by_id(str(r0["id"]))
	if check("B nó montado no chunk", rn != null):
		var rst: Array = rock_sp.get("stage_textures")
		check("B estágio 1 (intacta) com vida cheia", texture_of(rn) == rst[0])
		check("B colisão do estágio 1", _shape_size(rn) == (fps[0] as Rect2).size, str(_shape_size(rn)))
		var stone0: int = game.inventory.get_count("stone")
		var prev_area: float = INF
		var ok_shrink := true
		var ok_tex := true
		var seen_r := {}
		var hits_r := 0
		while not bool(rn.call("is_exhausted")) and hits_r < 10:
			if await harvest_hit(rn) != HarvestRules.Check.OK:
				break
			hits_r += 1
			if bool(rn.call("is_exhausted")):
				break
			var idx: int = int(rock_sp.call("stage_index", int(rn.get("hp"))))
			seen_r[idx] = true
			ok_tex = ok_tex and texture_of(rn) == rst[idx]
			var sz: Vector2 = _shape_size(rn)
			var br: Rect2 = rn.call("get_blocking_rect")
			ok_shrink = ok_shrink and sz == (fps[idx] as Rect2).size and br.size == sz and sz.x * sz.y < prev_area
			prev_area = sz.x * sz.y
		check("B estágios 2, 3 e 4 por golpe", seen_r.size() == 3 and ok_tex, str(seen_r.keys()))
		check("B a colisão diminui a cada estágio (corpo e área de bloqueio)", ok_shrink)
		check("B %d golpes (vida 4, picareta poder %d)" % [ceili(4.0 / pick_power), pick_power], hits_r == ceili(4.0 / pick_power), str(hits_r))
		await seconds(0.3)
		check("B estágio 5 (restos) no lugar", bool(rn.call("is_exhausted")) and texture_of(rn) == rock_sp.get("texture_exhausted"))
		check("B restos sem colisão", _shape_size(rn) == Vector2.ZERO and (rn.call("get_blocking_rect") as Rect2).size == Vector2.ZERO)
		check("B pedra +2 uma vez", game.inventory.get_count("stone") == stone0 + 2, "%d -> %d" % [stone0, game.inventory.get_count("stone")])
		check("B restos não são minerados de novo", await harvest_hit(rn) == HarvestRules.Check.EXHAUSTED)
		expect["rubble"] = {"id": r0["id"], "x": r0["pos"].x, "y": r0["pos"].y}
	# ---- B/I: segunda pedra só danificada
	var r1: Dictionary = rocks[1]
	await go_to(r1["pos"] + Vector2(0, 18))
	var rn1: Node = node_by_id(str(r1["id"]))
	if check("I pedra parcial montada", rn1 != null):
		await harvest_hit(rn1)
		await harvest_hit(rn1)
		var hpr: int = int(rn1.get("hp"))
		var idxr: int = int(rock_sp.call("stage_index", hpr))
		check("I pedra parcial: vida %d, estágio %d, colisão menor" % [hpr, idxr], hpr > 0 and idxr >= 1
				and _shape_size(rn1) == (fps[idxr] as Rect2).size)
		expect["rock_partial"] = {"id": r1["id"], "x": r1["pos"].x, "y": r1["pos"].y, "hp": hpr, "stage": idxr}
	# ---- I: descarrega o bosque e volta (o chunk é montado de novo a partir do registro)
	await go_to(spawn_feet() + Vector2(150 * TILE, 0))
	for key in ["stump", "tree_partial", "rubble", "rock_partial"]:
		if not expect.has(key):
			continue
		var e: Dictionary = expect[key]
		await go_to(Vector2(float(e["x"]), float(e["y"])) + Vector2(0, 18))
		var n: Node = node_by_id(str(e["id"]))
		check("I %s igual depois de descarregar o chunk" % key, n != null and _state_ok(n, e, key))
	expect["wood"] = game.inventory.get_count("wood")
	expect["stone"] = game.inventory.get_count("stone")
	save_all()
	write_json(EXPECT_0101, expect)
	await finish()


func _state_ok(n: Node, e: Dictionary, key: String) -> bool:
	var d: Resource = n.get("data")
	match key:
		"stump":
			return bool(n.call("is_exhausted")) and str(d.get("resource_id")) == TREE_ID and texture_of(n) == d.get("texture_exhausted")
		"rubble":
			return bool(n.call("is_exhausted")) and str(d.get("resource_id")) == ROCK_ID and texture_of(n) == d.get("texture_exhausted") \
					and _shape_size(n) == Vector2.ZERO
		"tree_partial":
			return int(n.get("hp")) == int(e["hp"]) and texture_of(n) == (d.get("stage_textures") as Array)[int(e["stage"])]
		"rock_partial":
			return int(n.get("hp")) == int(e["hp"]) and texture_of(n) == (d.get("stage_textures") as Array)[int(e["stage"])] \
					and _shape_size(n) == (d.get("stage_footprints")[int(e["stage"])] as Rect2).size
	return false


func _phase_states_b() -> void:
	await start_game()
	var expect: Dictionary = read_json(EXPECT_0101)
	check("I reabrir: expectativa lida", not expect.is_empty())
	check("I reabrir: madeira e pedra iguais (nada entregue de novo)", game.inventory.get_count("wood") == int(expect.get("wood", -1))
			and game.inventory.get_count("stone") == int(expect.get("stone", -1)),
			"madeira %d/%d, pedra %d/%d" % [game.inventory.get_count("wood"), int(expect.get("wood", -1)),
			game.inventory.get_count("stone"), int(expect.get("stone", -1))])
	for key in ["stump", "tree_partial", "rubble", "rock_partial"]:
		if not expect.has(key):
			check("I reabrir: %s gravado na fase anterior" % key, false)
			continue
		var e: Dictionary = expect[key]
		await go_to(Vector2(float(e["x"]), float(e["y"])) + Vector2(0, 18))
		var n: Node = node_by_id(str(e["id"]))
		check("I reabrir: %s igual (espécie, vida, desenho, colisão)" % key, n != null and _state_ok(n, e, key))
	var save: Dictionary = read_json(SANDBOX + "world_save.json")
	check("I reabrir: save continua versão 4", int(save.get("version", -1)) == 4, str(save.get("version", -1)))
	await finish()


# ---------------------------------------------------------------- C/D: águas animadas

## Os dados que NÃO podiam mudar (iguais aos .tres da 0.10.0): cor no mapa, prioridade, profundidade, bloqueio.
const WATER_0100 := {
	"shallow_water": [Color(0.247059, 0.52549, 0.776471), 1, 1, false, "1000057188.png", true],
	"deep_water": [Color(0.113725, 0.309804, 0.568627), 0, 2, true, "1000057187.png", false],
	"golden_shallow_water": [Color(0.909804, 0.745098, 0.235294), -1, 1, false, "1000057184.png", true],
	"golden_deep_water": [Color(0.721569, 0.52549, 0.043137), -2, 2, true, "1000057185.png", false],
}
const WATER_DIR := "res://assets/world/user_water/"


func _rgb_sum(img: Image, x: int, y: int) -> int:
	var c: Color = img.get_pixel(x, y)
	return c.r8 + c.g8 + c.b8


func _abs_diff(img: Image, a: Vector2i, b: Vector2i) -> int:
	var ca: Color = img.get_pixel(a.x, a.y)
	var cb: Color = img.get_pixel(b.x, b.y)
	return absi(ca.r8 - cb.r8) + absi(ca.g8 - cb.g8) + absi(ca.b8 - cb.b8)


## Bloco 2 x 2 (64 x 64) do quadro f, montado com as peças de posição do atlas.
func _water_block(img: Image, tiles_list: Array, off: Vector2i, f: int) -> Image:
	var blk := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for p in 4:
		var c: Vector2i = tiles_list[p] + off * f
		blk.blit_rect(img, Rect2i(c * 32, Vector2i(32, 32)), Vector2i((p % 2) * 32, (p / 2) * 32))
	return blk


func _phase_water() -> void:
	var t_start: int = Time.get_ticks_msec()
	await start_game()
	var s: RefCounted = src()
	var tiles: RefCounted = cm().get("tiles")
	var ts: TileSet = tiles.get("tileset")
	var man: Dictionary = read_json(WATER_DIR + "user_water.json")
	check("C/D manifesto user_water.json lido", not man.is_empty() and man.has("waters"))
	var idx := {}
	var src_of := {}   # fonte do tileset -> terreno
	for tid in WATER_0100.keys():
		var want: Array = WATER_0100[tid]
		var i: int = int(s.get("terrain_index").get(tid, -1))
		idx[tid] = i
		var d: Resource = s.call("terrain_def", i) if i >= 0 else null
		if d == null:
			check("C/D %s existe" % tid, false)
			continue
		var tag: String = "C" if tid.find("golden") < 0 else "D"
		check("%s %s: mesmo id, cor no mapa, prioridade, profundidade e bloqueio da 0.10.0" % [tag, tid],
				(d.get("map_color") as Color).is_equal_approx(want[0]) and int(d.get("priority")) == int(want[1])
				and int(d.get("water_depth")) == int(want[2]) and bool(d.get("blocks_movement")) == bool(want[3])
				and not bool(d.get("allows_building")))
		var tex: Texture2D = d.get("full_texture")
		check("%s %s: imagem nova (assets/world/user_water/), não provisória" % [tag, tid],
				tex != null and tex.resource_path == WATER_DIR + tid + ".png" and not bool(d.get("full_placeholder")))
		var info: Dictionary = (man.get("waters", {}) as Dictionary).get(tid, {})
		var src_png: String = WATER_DIR + "source/" + str(want[4])
		check("%s %s: feita da imagem enviada %s (sha256 do manifesto confere, original intacta)" % [tag, tid, want[4]],
				str(info.get("source", "")) == "source/" + str(want[4]) and FileAccess.get_sha256(src_png) == str(info.get("source_sha256", "")))
		check("%s %s: 4 quadros a 3 por segundo, bloco 2 x 2 por posição" % [tag, tid],
				int(d.get("animation_frames")) == 4 and is_equal_approx(float(d.get("animation_fps")), 3.0)
				and int(d.get("pattern_size")) == 2 and int(tiles.get("pattern")[i]) == 2 and (d.get("full_tiles") as Array).size() == 4)
		check("%s %s: bordas só onde o mapa precisa (rasa sim, funda não)" % [tag, tid],
				bool(d.get("pattern_edges")) == bool(want[5]) and (d.get("edge_texture") != null) == bool(want[5])
				and int(tiles.get("pattern_edges")[i]) == (1 if want[5] else 0))
		# animação no tileset: todos os tiles (cheios e de borda) com 4 quadros iguais, modo sincronizado
		var fs: int = int(tiles.get("full_source")[i])
		src_of[fs] = i
		var atlas: TileSetAtlasSource = ts.get_source(fs) if fs >= 0 else null
		var coords: Array = (tiles.get("full_coords")[i] as Array).duplicate()
		if bool(want[5]):
			var eo: Vector2i = tiles.get("edge_origin")[i]
			for r in 4:
				for m in range(1, 15):
					coords.append(eo + Vector2i(m, r))
		var anim_bad: Array = []
		for c in coords:
			if atlas == null or not atlas.has_tile(c) or atlas.get_tile_animation_frames_count(c) != 4 \
					or atlas.get_tile_animation_mode(c) != TileSetAtlasSource.TILE_ANIMATION_MODE_DEFAULT \
					or not is_equal_approx(atlas.get_tile_animation_frame_duration(c, 3), 1.0 / 3.0):
				anim_bad.append(str(c))
		check("%s %s: %d tiles animados no tileset (4 quadros, 1/3 s cada, mesmo relógio para todos)" % [tag, tid, coords.size()],
				anim_bad.is_empty(), str(anim_bad.slice(0, 4)))
		# pixels: os 4 quadros diferentes entre si; a emenda do bloco não salta; borda = a mesma peça recortada
		var img: Image = tex.get_image().duplicate() as Image
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		var off: Vector2i = d.get("frame_offset")
		var full: Array = d.get("full_tiles")
		var shas: Dictionary = {}
		var wrap_bad: Array = []
		for f in 4:
			var blk: Image = _water_block(img, full, off, f)
			var hc := HashingContext.new()
			hc.start(HashingContext.HASH_MD5)
			hc.update(blk.get_data())
			shas[hc.finish().hex_encode()] = true
			var inner: float = 0.0
			var n_in: int = 0
			var wrap: float = 0.0
			for a in 64:
				for b in 63:
					inner += _abs_diff(blk, Vector2i(b, a), Vector2i(b + 1, a)) + _abs_diff(blk, Vector2i(a, b), Vector2i(a, b + 1))
					n_in += 2
				wrap += _abs_diff(blk, Vector2i(63, a), Vector2i(0, a)) + _abs_diff(blk, Vector2i(a, 63), Vector2i(a, 0))
			inner /= n_in
			wrap /= 128.0
			if wrap > inner * 1.5 + 4.0:
				wrap_bad.append("q%d %.1f/%.1f" % [f, wrap, inner])
		check("%s %s: 4 quadros diferentes (animação de verdade)" % [tag, tid], shas.size() == 4, "%d distintos" % shas.size())
		check("%s %s: a emenda do bloco 2 x 2 não salta (diferença na volta ~ diferença entre vizinhos dentro)" % [tag, tid],
				wrap_bad.is_empty(), str(wrap_bad))
		if bool(want[5]):
			var eo2: Vector2i = tiles.get("edge_origin")[i]
			var edge_bad: int = 0
			for f in 4:
				for r in 4:
					var fc: Vector2i = (full[r] as Vector2i) + off * f
					for m in range(1, 15):
						var ec: Vector2i = eo2 + Vector2i(m, r) + off * f
						for y in 32:
							for x in 32:
								var ep: Color = img.get_pixel(ec.x * 32 + x, ec.y * 32 + y)
								if ep.a8 > 0 and ep != img.get_pixel(fc.x * 32 + x, fc.y * 32 + y):
									edge_bad += 1
			check("%s %s: as 224 bordas (14 máscaras x 4 posições x 4 quadros) são a mesma peça recortada (sem cor nova)" % [tag, tid],
					edge_bad == 0, "%d pixels diferentes" % edge_bad)
	# nenhuma borda faltando: em cada quadradinho 2 x 2 do mapa (com a volta de fora), quem fica POR CIMA tem borda
	var b: Rect2i = s.get("bounds_tiles")
	var w: int = b.size.x + 2
	var h: int = b.size.y + 2
	var ter: PackedByteArray = s.call("terrain_block", b.position - Vector2i.ONE, Vector2i(w, h))
	var tables: Dictionary = TerrainPainter.make_tables(s.get("terrains"), s.get("terrain_index"))
	var dual: PackedInt32Array = tables["dual"]
	var prio: PackedInt32Array = tables["prio"]
	var edge_src: PackedInt32Array = tiles.get("edge_source")
	var missing := {}
	for y in h - 1:
		var k: int = y * w
		for x in w - 1:
			var c0: int = dual[ter[k + x]]
			var c1: int = dual[ter[k + x + 1]]
			var c2: int = dual[ter[k + x + w]]
			var c3: int = dual[ter[k + x + w + 1]]
			if c0 == c1 and c1 == c2 and c2 == c3:
				continue
			var lo: int = mini(mini(prio[c0], prio[c1]), mini(prio[c2], prio[c3]))
			for c in [c0, c1, c2, c3]:
				if prio[c] > lo and edge_src[c] < 0:
					missing[_tid(s, c)] = int(missing.get(_tid(s, c), 0)) + 1
	check("C/D nenhuma borda faltando no mapa inteiro (%d x %d quadradinhos)" % [w - 1, h - 1], missing.is_empty(), _fmt_dict(missing))
	# no jogo: cada célula de água pintada usa a peça da sua posição global (dentro e entre chunks)
	var spots := [["rio dourado", Vector2i(-161, 466), ["golden_deep_water", "golden_shallow_water"]],
			["lago azul", Vector2i(120, 576), ["deep_water", "shallow_water"]]]
	var river_nodes: Array = []
	for sp in spots:
		var label: String = sp[0]
		var loaded: bool = await go_to(_feet_of(_free_near(s, sp[1], 6)))
		check("C/D jogo (%s): chunks carregados" % label, loaded)
		var seen := {}
		var bad: Array = []
		var chunks_with_water := {}
		for ch in cm().call("loaded_chunks"):
			var rec: Dictionary = cm().get("_chunks")[ch]
			var node: Node = rec.get("node")
			if node == null:
				continue
			if label == "rio dourado":
				river_nodes.append(weakref(node))
			var origin: Vector2i = (ch as Vector2i) * int(cm().get("chunk_tiles"))
			for lname in ["Base", "Over1", "Over2", "Over3"]:
				var l: TileMapLayer = node.get_node_or_null(lname)
				if l == null:
					continue
				for cell in l.get_used_cells():
					var sid: int = l.get_cell_source_id(cell)
					if not src_of.has(sid):
						continue
					var ti: int = src_of[sid]
					var gx: int = cell.x + origin.x
					var gy: int = cell.y + origin.y
					var ac: Vector2i = l.get_cell_atlas_coords(cell)
					var tid2: String = _tid(s, ti)
					seen[tid2] = int(seen.get(tid2, 0)) + 1
					chunks_with_water[ch] = true
					var pos: int = posmod(gy, 2) * 2 + posmod(gx, 2)
					var ok: bool
					if lname == "Base" or ac.x == 15 or int(tiles.get("pattern_edges")[ti]) == 0:
						ok = ac == tiles.call("full_tile_at", ti, 0, gx, gy)
					else:
						ok = ac.y == int((tiles.get("edge_origin")[ti] as Vector2i).y) + pos and ac.x >= 1 and ac.x <= 14
					if not ok and bad.size() < 4:
						bad.append("%s (%d,%d) %s" % [tid2, gx, gy, ac])
					elif not ok:
						bad.append("")
		var want_ids: Array = sp[2]
		var all_seen := true
		for wid in want_ids:
			all_seen = all_seen and int(seen.get(wid, 0)) > 0
		check("C/D jogo (%s): %s pintadas com as imagens novas" % [label, want_ids], all_seen, _fmt_dict(seen))
		check("C/D jogo (%s): cada célula usa a peça da sua posição (gx mod 2, gy mod 2) em %d chunks" % [label, chunks_with_water.size()],
				bad.is_empty() and chunks_with_water.size() >= 2, "%d erradas %s" % [bad.size(), bad.slice(0, 4)])
	# chunks descarregados: os nós do rio saíram da cena (nenhuma camada de água fica animando fora da tela)
	await frames(3)
	var alive: int = 0
	for wr in river_nodes:
		var n: Node = (wr as WeakRef).get_ref()
		if n != null and n.is_inside_tree():
			alive += 1
	check("C/D chunks do rio descarregados ao se afastar (sem animação fora dos chunks carregados)", river_nodes.size() > 0 and alive == 0,
			"%d de %d ainda na cena" % [alive, river_nodes.size()])
	var layers_in_tree: int = 0
	for c in (cm().get("terrain_root") as Node).get_children():
		for l in c.get_children():
			if l is TileMapLayer:
				layers_in_tree += 1
	var n_loaded: int = (cm().call("loaded_chunks") as Array).size()
	check("C/D camadas de chão na cena = chunks carregados x 6", layers_in_tree == n_loaded * 6, "%d camadas, %d chunks" % [layers_in_tree, n_loaded])
	print("    fase water0101 em %d ms" % (Time.get_ticks_msec() - t_start))
	await finish()
