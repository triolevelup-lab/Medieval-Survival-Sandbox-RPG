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
##   shore0101     E: margens floridas do rio dourado: as 10 peças e a orientação de cada uma (na imagem enviada),
##                 faixas retas continuando de uma célula para a outra, cantos emendados com as faixas, água animada
##                 por baixo e flores paradas, uma margem atravessando 3 chunks seguidos, igual depois de descarregar
##   swim0101      F/G/H: natação pelo joystick (set_touch_vector): entrar e sair pelos 4 lados (pelos pés, gradual,
##                 sem repetir estado, cabeça sempre visível), nadar nas 4 direções, soltar/retomar, troca rápida,
##                 meia-volta na entrada, atravessar o rio, água rasa sem natação, slime sem natação, colisão na camada
##                 8, navegação/construção iguais, limite do mapa; grava nadando
##   swim0101_b    F: reabre o jogo: mesmo lugar, já nadando, sem transição, save versão 4 sem dados de natação
##   compat0100    J: depois de "clean --fixture=0100": o save REAL da 0.10.0 abre sem migração; nível, XP,
##                 equipamentos, inventário, vida, posição, as 34 construções (32 peças + 2 bancadas) e cada registro
##                 das regiões iguais; gravado de novo continua versão 4 e igual (a fase persist010_b roda em seguida no
##                 mesmo save)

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
		"shore0101":
			await _phase_shore()
		"swim0101":
			await _phase_swim()
		"swim0101_b":
			await _phase_swim_b()
		"compat0100":
			await _phase_compat0100()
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


# ---------------------------------------------------------------- E: margens floridas do rio dourado

const SHORE_SIDES := {"N": ["top"], "S": ["bottom"], "O": ["left"], "L": ["right"], "NO": ["top", "left"],
		"NE": ["top", "right"], "SO": ["left", "bottom"], "SE": ["bottom", "right"], "N2": ["top"], "LE2": ["right"]}
const SHORE_OPPOSITE := {"top": "bottom", "bottom": "top", "left": "right", "right": "left"}
const SHORE_STRAIGHT := {"N": 3, "S": 12, "O": 5, "L": 10}


## Fração de pixels de flor (rosado: azul >= verde - 8, fora do fundo branco) na faixa de 25 % de cada lado da peça,
## medida no terço do meio do outro sentido (para um canto não contar no lado vizinho).
func _flower_sides(img: Image, box: Rect2i) -> Dictionary:
	var out := {}
	for side in ["top", "bottom", "left", "right"]:
		var r: Rect2i
		var q: Vector2i = box.size / 4
		match side:
			"top":
				r = Rect2i(box.position + Vector2i(q.x, 0), Vector2i(box.size.x / 2, q.y))
			"bottom":
				r = Rect2i(box.position + Vector2i(q.x, box.size.y - q.y), Vector2i(box.size.x / 2, q.y))
			"left":
				r = Rect2i(box.position + Vector2i(0, q.y), Vector2i(q.x, box.size.y / 2))
			"right":
				r = Rect2i(box.position + Vector2i(box.size.x - q.x, q.y), Vector2i(q.x, box.size.y / 2))
		var n: int = 0
		var f: int = 0
		for y in range(r.position.y, r.end.y, 2):
			for x in range(r.position.x, r.end.x, 2):
				var c: Color = img.get_pixel(x, y)
				n += 1
				if mini(c.r8, mini(c.g8, c.b8)) <= 235 and c.b8 >= c.g8 - 8:
					f += 1
		out[side] = float(f) / maxf(1.0, float(n))
	return out


## Pixel de flor do tile margem (o que mudou em relação ao tile de borda comum da grama rosa), ou alfa 0.
func _shore_flower(shore: Image, grass: Image, mask: int, row: int, x: int, y: int) -> Color:
	var c: Color = shore.get_pixel(mask * 32 + x, row * 32 + y)
	# transparente não é flor (a importação muda o RGB dos pixels transparentes perto das bordas)
	if c.a8 == 0 or c == grass.get_pixel(mask * 32 + x, y):
		return Color(0, 0, 0, 0)
	return c


func _shore_line(shore: Image, grass: Image, mask: int, row: int, side: String) -> Array:
	var out: Array = []
	for i in 32:
		var x: int = 31 if side == "right" else (0 if side == "left" else i)
		var y: int = 31 if side == "down" else (0 if side == "up" else i)
		out.append(_shore_flower(shore, grass, mask, row, x, y))
	return out


func _phase_shore() -> void:
	var t_start: int = Time.get_ticks_msec()
	await start_game()
	var s: RefCounted = src()
	var tiles: RefCounted = cm().get("tiles")
	var ts: TileSet = tiles.get("tileset")
	var pg: int = int(s.get("terrain_index").get("pink_grass", -1))
	var gs: int = int(s.get("terrain_index").get("golden_shallow_water", -1))
	var gd: int = int(s.get("terrain_index").get("golden_deep_water", -1))
	var pgd: Resource = s.call("terrain_def", pg)
	var man: Dictionary = read_json(WATER_DIR + "golden_shore.json")
	check("E manifesto golden_shore.json lido", not man.is_empty())
	var src_png: String = WATER_DIR + "source/1000057186.png"
	check("E feita da imagem enviada 1000057186.png (sha256 confere, original intacta)",
			FileAccess.get_sha256(src_png) == str(man.get("source_sha256", "")))
	# as dez peças e a orientação de cada uma, medidas na imagem original
	var pieces: Array = man.get("pieces", [])
	check("E os 10 recortes da folha", pieces.size() == 10, "%d" % pieces.size())
	var sheet := Image.load_from_file(ProjectSettings.globalize_path(src_png))
	var orient_bad: Array = []
	for p in pieces:
		var role: String = str(p["role"])
		var bx: Array = p["box_px"]
		var fs: Dictionary = _flower_sides(sheet, Rect2i(int(bx[0]), int(bx[1]), int(bx[2]) - int(bx[0]), int(bx[3]) - int(bx[1])))
		var ok: bool = SHORE_SIDES.has(role)
		for side in SHORE_SIDES.get(role, []):
			ok = ok and float(fs[side]) >= 0.3
			if not (SHORE_SIDES[role] as Array).has(SHORE_OPPOSITE[side]):
				ok = ok and float(fs[SHORE_OPPOSITE[side]]) <= 0.1
		if not ok:
			orient_bad.append("%d %s %s" % [int(p["piece"]), role, fs])
	check("E orientação de cada peça confere na imagem (borda de cima, de baixo, laterais, cantos e as 2 variações)",
			orient_bad.is_empty(), str(orient_bad))
	# o terreno e o tileset
	var tex: Texture2D = pgd.get("shore_texture")
	check("E grama rosa: margem ligada à água dourada (rasa e funda), 2 variações, no mesmo sistema de bordas",
			tex != null and tex.resource_path == WATER_DIR + "pink_grass_golden_shore.png"
			and Array(pgd.get("shore_next_to")) == ["golden_shallow_water", "golden_deep_water"] and int(pgd.get("shore_variants")) == 2
			and int(tiles.get("shore_source")[pg]) >= 0 and int(tiles.get("edge_source")[pg]) >= 0)
	var ss: int = int(tiles.get("shore_source")[pg])
	var satlas: TileSetAtlasSource = ts.get_source(ss) if ss >= 0 else null
	var tile_bad: int = 0
	for row in 8:
		for m in range(1, 15):
			if satlas == null or not satlas.has_tile(Vector2i(m, row)) or satlas.get_tile_animation_frames_count(Vector2i(m, row)) != 1:
				tile_bad += 1
	check("E 112 tiles de margem (14 máscaras x 4 posições x 2 variações), parados (as flores não animam)", tile_bad == 0, "%d ruins" % tile_bad)
	var shore: Image = tex.get_image().duplicate() as Image
	if shore.is_compressed():
		shore.decompress()
	shore.convert(Image.FORMAT_RGBA8)
	var grass: Image = (pgd.get("edge_texture") as Texture2D).get_image().duplicate() as Image
	if grass.is_compressed():
		grass.decompress()
	grass.convert(Image.FORMAT_RGBA8)
	# retas: a faixa continua da posição 0 para a 1 (coluna 31 -> coluna 0, ou linha 31 -> linha 0)
	var straight_bad: Array = []
	for v in 2:
		for key in SHORE_STRAIGHT.keys():
			var m: int = SHORE_STRAIGHT[key]
			var horiz: bool = key == "N" or key == "S"
			for k in 2:
				var r0: int = v * 4 + (k * 2 if horiz else k)
				var r1: int = r0 + (1 if horiz else 2)
				var a: Array = _shore_line(shore, grass, m, r0, "right" if horiz else "down")
				var b: Array = _shore_line(shore, grass, m, r1, "left" if horiz else "up")
				var flowers: int = 0
				var differ: int = 0
				for i in 32:
					var fa: bool = (a[i] as Color).a > 0
					var fb: bool = (b[i] as Color).a > 0
					flowers += 1 if fa or fb else 0
					differ += 1 if fa != fb else 0
				if flowers < 6 or differ > 4:
					straight_bad.append("%s v%d k%d: %d flor, %d diferentes" % [key, v, k, flowers, differ])
	check("E retas: as flores passam de uma célula para a vizinha (mesma faixa, pixels vizinhos)", straight_bad.is_empty(), str(straight_bad))
	# cantos: a ponta de cada braço é igual à faixa reta da mesma posição (a célula vizinha continua sem corte)
	var mask_map: Dictionary = man.get("mask_map", {})
	var corner_bad: Array = []
	var corners_checked: int = 0
	for mk in mask_map.keys():
		var mi: Dictionary = mask_map[mk]
		if mi.get("corner") == null:
			continue
		for row in 8:
			for arm in mi["arms"]:
				var side: String = arm[0]
				var ref: int = SHORE_STRAIGHT[str(arm[1])]
				var a2: Array = _shore_line(shore, grass, int(mk), row, side)
				var b2: Array = _shore_line(shore, grass, ref, row, side)
				var diff: int = 0
				for i in 32:
					if a2[i] != b2[i]:
						diff += 1
				corners_checked += 1
				if diff > 2:
					corner_bad.append("m%s r%d %s: %d" % [mk, row, side, diff])
	check("E cantos (8 máscaras): a ponta de cada braço é a faixa reta da mesma posição (%d pontas)" % corners_checked,
			corners_checked == 8 * 8 * 2 and corner_bad.is_empty(), str(corner_bad.slice(0, 6)))
	# no mapa: células de margem pura (grama rosa + água dourada)
	var b: Rect2i = s.get("bounds_tiles")
	var w: int = b.size.x + 2
	var h: int = b.size.y + 2
	var ter: PackedByteArray = s.call("terrain_block", b.position - Vector2i.ONE, Vector2i(w, h))
	var n: int = int(cm().get("chunk_tiles"))
	var by_chunk := {}   # chunk -> {cell: mask}
	var n_shore: int = 0
	for y in h - 1:
		for x in w - 1:
			var k: int = y * w + x
			var cs: Array = [ter[k], ter[k + 1], ter[k + w], ter[k + w + 1]]
			var mask: int = 0
			var partner: int = 0
			for i in 4:
				if cs[i] == pg:
					mask |= 1 << i
				elif cs[i] == gs or cs[i] == gd:
					partner |= 1 << i
			if mask == 0 or partner == 0 or (mask | partner) != 15:
				continue
			var cell := Vector2i(b.position.x + x, b.position.y + y)   # célula da grade dupla = tile do canto SE
			var ch := Vector2i(floori(float(cell.x) / n), floori(float(cell.y) / n))
			if not by_chunk.has(ch):
				by_chunk[ch] = {}
			by_chunk[ch][cell] = mask
			n_shore += 1
	check("E o mapa tem margem florida (células grama rosa + água dourada)", n_shore > 500, "%d células" % n_shore)
	# três chunks seguidos com a margem passando pelas duas divisas, o mais perto do rio dourado do meio
	var best: Array = []
	var best_d: float = INF
	for ch in by_chunk.keys():
		for dir in [Vector2i(1, 0), Vector2i(0, 1)]:
			var trio: Array = [ch, ch + dir, ch + dir * 2]
			var ok3: bool = by_chunk.has(trio[1]) and by_chunk.has(trio[2])
			if ok3:
				for j in 2:
					ok3 = ok3 and _shore_crosses(by_chunk[trio[j]], by_chunk[trio[j + 1]], dir)
			if ok3:
				var dd: float = Vector2(ch * n).distance_to(Vector2(-161, 466))
				if dd < best_d:
					best_d = dd
					best = trio
	check("E achou uma margem atravessando 3 chunks seguidos", best.size() == 3, str(best))
	if best.size() != 3:
		await finish()
		return
	var mid: Vector2i = best[1]
	await go_to(_feet_of(_free_near(s, mid * n + Vector2i(n / 2, n / 2), 8)))
	var seed_value: int = int(s.get("def").get("map_seed"))
	var snap_before: Dictionary = _shore_snapshot(best, by_chunk)
	var paint_bad: Array = []
	var under_bad: int = 0
	var variants := {}
	for ch in best:
		var rec: Dictionary = cm().get("_chunks").get(ch, {})
		if not rec.has("node"):
			paint_bad.append("chunk %s não carregado" % ch)
			continue
		var origin: Vector2i = (ch as Vector2i) * n
		var base: TileMapLayer = (rec["node"] as Node).get_node("Base")
		var over: TileMapLayer = (rec["node"] as Node).get_node("Over1")
		for cell in by_chunk[ch].keys():
			var mask: int = by_chunk[ch][cell]
			var v: int = TerrainPainter.hash4(seed_value, cell.x >> 1, cell.y, 5) % 2
			variants[v] = true
			var want := Vector2i(mask, v * 4 + posmod(cell.y, 2) * 2 + posmod(cell.x, 2))
			var lc: Vector2i = cell - origin
			if over.get_cell_source_id(lc) != ss or over.get_cell_atlas_coords(lc) != want:
				if paint_bad.size() < 4:
					paint_bad.append("%s m%d: %d %s" % [cell, mask, over.get_cell_source_id(lc), over.get_cell_atlas_coords(lc)])
			var bsrc: int = base.get_cell_source_id(lc)
			var batlas: TileSetAtlasSource = ts.get_source(bsrc) if bsrc >= 0 else null
			if not (bsrc == int(tiles.get("full_source")[gs]) or bsrc == int(tiles.get("full_source")[gd])) or batlas == null \
					or batlas.get_tile_animation_frames_count(base.get_cell_atlas_coords(lc)) != 4:
				under_bad += 1
	var cells3: int = 0
	for ch in best:
		cells3 += (by_chunk[ch] as Dictionary).size()
	check("E jogo: %d células de margem em %s com o tile certo (máscara, posição, variação)" % [cells3, best], paint_bad.is_empty(), str(paint_bad))
	check("E jogo: por baixo das flores, a água dourada animada (4 quadros) em todas", under_bad == 0, "%d sem água animada" % under_bad)
	check("E jogo: as 2 variações aparecem", variants.size() == 2, str(variants.keys()))
	# descarregar e voltar: a margem volta igual
	await go_to(_feet_of(_free_near(s, Vector2i(120, 576), 6)))
	await frames(3)
	var gone: bool = true
	for ch in best:
		gone = gone and not (cm().get("_chunks") as Dictionary).has(ch)
	await go_to(_feet_of(_free_near(s, mid * n + Vector2i(n / 2, n / 2), 8)))
	var snap_after: Dictionary = _shore_snapshot(best, by_chunk)
	check("E jogo: depois de descarregar os 3 chunks e voltar, a margem volta igual (sem sumir nem duplicar)",
			gone and snap_before.size() == cells3 and snap_after == snap_before, "descarregou %s, %d/%d" % [gone, snap_after.size(), snap_before.size()])
	print("    fase shore0101 em %d ms" % (Time.get_ticks_msec() - t_start))
	await finish()


## A margem passa do chunk a para o chunk b (vizinho na direção dir): uma célula na divisa com o braço daquele lado
## e a célula do outro lado também é margem.
func _shore_crosses(a: Dictionary, b: Dictionary, dir: Vector2i) -> bool:
	for cell in a.keys():
		var nb: Vector2i = cell + dir
		if not b.has(nb):
			continue
		var m: int = a[cell]
		var arm: bool = ((m >> 1) & 1) != ((m >> 3) & 1) if dir.x == 1 else ((m >> 2) & 1) != ((m >> 3) & 1)
		if arm:
			return true
	return false


func _shore_snapshot(chunks: Array, by_chunk: Dictionary) -> Dictionary:
	var out := {}
	var n: int = int(cm().get("chunk_tiles"))
	for ch in chunks:
		var rec: Dictionary = cm().get("_chunks").get(ch, {})
		if not rec.has("node"):
			continue
		var over: TileMapLayer = (rec["node"] as Node).get_node("Over1")
		for cell in by_chunk[ch].keys():
			var lc: Vector2i = cell - (ch as Vector2i) * n
			out[cell] = [over.get_cell_source_id(lc), over.get_cell_atlas_coords(lc)]
	return out


# ---------------------------------------------------------------- natação (F/G/H)

## Lado da margem de onde o jogador vem -> direção do movimento ao entrar (N = vem do norte, anda para o sul).
const SWIM_SIDES := {"N": Vector2i(0, 1), "S": Vector2i(0, -1), "O": Vector2i(1, 0), "L": Vector2i(-1, 0)}
const SWIM_NAMES := ["NORMAL", "ENTERING_WATER", "SWIMMING", "EXITING_WATER"]
const EXPECT_SWIM := "user://test_sandbox/expect_swim0101.json"
## Alturas medidas nas folhas do protagonista (pixels LOCAIS do nó Sprite, offset já somado): topo da cabeça e
## pés mais baixos de idle/walk (linhas 32..142 da moldura de 152 -> -64..46). Na entrada e na saída (swim_wade) a
## linha horizontal ainda vale; nadando e boiando ela fica desligada (1000) e a água vem da marca da oficina na folha.
const SWIM_HEAD_TOP_LOCAL := -64.0
const SWIM_FEET_LOCAL := 46.0
const SWIM_SAMPLE_KEYS := ["state", "sub", "tile", "deep", "visible", "alpha", "line", "sink", "anim", "scale", "pos", "shadow"]


func _depth(s: RefCounted, t: Vector2i) -> int:
	if not bool(s.call("contains_tile", t)):
		return -1
	return int(s.call("terrain_water_depth", int(s.call("terrain_at", t))))


## Tile andável (não bloqueado) ou água funda (nada nela). Paredões, partes do avião e fora do mapa: false.
func _passable(s: RefCounted, t: Vector2i) -> bool:
	return bool(s.call("contains_tile", t)) and (not bool(s.call("is_tile_blocked", t)) or bool(s.call("is_tile_swimmable", t)))


## Faixa reta para entrar na água andando na direção d: 2 tiles de chão seco (profundidade 0), até 3 de água rasa,
## e então `deep_n` tiles de água funda seguidos. Laterais (±1) passáveis. {} se não serve.
func _swim_lane(s: RefCounted, start: Vector2i, d: Vector2i, deep_n: int) -> Dictionary:
	var perp := Vector2i(d.y, d.x)
	var k: int = 0
	while k < 2:
		var t: Vector2i = start + d * k
		if _depth(s, t) != 0 or bool(s.call("is_tile_blocked", t)):
			return {}
		k += 1
	while k < 5 and _depth(s, start + d * k) == 1:
		k += 1
	if _depth(s, start + d * k) != 2:
		return {}
	for j in deep_n:
		if _depth(s, start + d * (k + j)) != 2:
			return {}
	for i in k + deep_n:
		var t: Vector2i = start + d * i
		if not _passable(s, t) or not _passable(s, t + perp) or not _passable(s, t - perp):
			return {}
	return {"start": start, "dir": d, "deep": start + d * k, "k": k}


## Faixas candidatas (todas as que servem perto de `center`, da mais perto para a mais longe).
func _swim_lanes(s: RefCounted, center: Vector2i, radius: int, d: Vector2i, deep_n: int) -> Array:
	var out: Array = []
	for y in range(center.y - radius, center.y + radius + 1):
		for x in range(center.x - radius, center.x + radius + 1):
			var lane: Dictionary = _swim_lane(s, Vector2i(x, y), d, deep_n)
			if not lane.is_empty():
				lane["dist"] = Vector2(Vector2i(x, y) - center).length()
				out.append(lane)
	out.sort_custom(func(a, b): return float(a["dist"]) < float(b["dist"]))
	return out


## Nenhum objeto (recurso, construção, entrada de caverna) a menos de 26 px da linha entre a e b.
func _lane_clear(a: Vector2, b: Vector2) -> bool:
	for grp in ["resource_nodes", "structures", "world_links"]:
		for n in get_nodes_in_group(grp):
			var p: Vector2 = (n as Node2D).global_position
			if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < 26.0:
				return false
	return true


func _swim_mat() -> ShaderMaterial:
	return (player.get_node("Sprite") as CanvasItem).material as ShaderMaterial


func _swim_sample() -> Dictionary:
	var spr: AnimatedSprite2D = player.get_node("Sprite")
	var m: ShaderMaterial = _swim_mat()
	var t: Vector2i = player.call("feet_tile")
	var sub: float = float(m.get_shader_parameter("submerge"))
	return {"state": int(player.get("swim_state")), "sub": float(player.call("get_submerge")), "tile": t,
			"deep": _depth(src(), t) == 2, "visible": spr.is_visible_in_tree(), "alpha": spr.modulate.a * player.modulate.a,
			"line": float(m.get_shader_parameter("water_line")),
			"sink": floorf(float(m.get_shader_parameter("sink_local")) * sub * 0.5 + 0.5) * 2.0,
			"anim": String(spr.animation), "scale": spr.speed_scale, "pos": player.global_position, "frame": spr.frame,
			"shadow": (player.get_node("GroundShadow") as CanvasItem).modulate.a if (player.get_node("GroundShadow") as CanvasItem).visible else 0.0}


## Segura o joystick na direção `dir` (o mesmo caminho do toque: set_touch_vector) e grava uma amostra por quadro de
## física até `stop` ficar verdadeiro (ou `max_s`). Devolve as amostras e as trocas de estado vistas.
func _swim_drive(dir: Vector2, max_s: float, stop: Callable) -> Dictionary:
	var changes: Array = []
	var cb := func(st: int): changes.append(st)
	player.connect("swim_state_changed", cb)
	var samples: Array = []
	player.call("set_touch_vector", dir)
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(max_s * 1000.0):
		await physics_frame
		var smp: Dictionary = _swim_sample()
		smp["ms"] = Time.get_ticks_msec() - t0
		samples.append(smp)
		if bool(stop.call(smp)):
			break
	player.call("set_touch_vector", Vector2.ZERO)
	await physics_frame
	player.disconnect("swim_state_changed", cb)
	return {"samples": samples, "changes": changes}


func _names(states: Array) -> String:
	var out: PackedStringArray = []
	for s in states:
		out.append(SWIM_NAMES[int(s)])
	return ",".join(out)


## Transição (entrada ou saída) gradual: duração, valores distintos e sem voltar atrás.
func _transition_info(samples: Array, state: int, rising: bool) -> Dictionary:
	var vals: Array = []
	var first_ms: int = -1
	var last_ms: int = -1
	var monotonic: bool = true
	var prev: float = -1.0
	for smp in samples:
		if int(smp["state"]) != state:
			continue
		var v: float = float(smp["sub"])
		if prev >= 0.0 and ((rising and v < prev - 0.0001) or (not rising and v > prev + 0.0001)):
			monotonic = false
		prev = v
		if not vals.has(snappedf(v, 0.001)):
			vals.append(snappedf(v, 0.001))
		if first_ms < 0:
			first_ms = int(smp["ms"])
		last_ms = int(smp["ms"])
	return {"distinct": vals.size(), "ms": last_ms - first_ms if first_ms >= 0 else 0, "monotonic": monotonic}


## Corpo sempre visível e cabeça sempre acima da linha da água (pelo menos 30 px locais: cabeça e pescoço).
func _always_visible(samples: Array) -> bool:
	for smp in samples:
		if not bool(smp["visible"]) or float(smp["alpha"]) < 0.99:
			return false
		if float(smp["line"]) - (SWIM_HEAD_TOP_LOCAL + float(smp["sink"])) < 30.0:
			return false
	return true


## Velocidade média (px/s) nas amostras do estado `state` (exceto as 2 primeiras e a última).
func _speed_in(samples: Array, state: int) -> float:
	var sel: Array = []
	for smp in samples:
		if int(smp["state"]) == state:
			sel.append(smp)
	if sel.size() < 8:
		return 0.0
	var a: Dictionary = sel[2]
	var b: Dictionary = sel[sel.size() - 2]
	var dt: float = float(int(b["ms"]) - int(a["ms"])) / 1000.0
	return (b["pos"] as Vector2).distance_to(a["pos"]) / dt if dt > 0.0 else 0.0


## Centro do trecho de água funda (2·half+1)² mais perto de `center` (anéis até max_r), ou (999999, 0).
func _open_deep(s: RefCounted, center: Vector2i, half: int, max_r: int) -> Vector2i:
	for r in range(0, max_r + 1):
		for y in range(center.y - r, center.y + r + 1):
			var step: int = 1 if absi(y - center.y) == r else 2 * r
			var x: int = center.x - r
			while x <= center.x + r:
				if _deep_block(s, Vector2i(x, y), half):
					return Vector2i(x, y)
				x += maxi(step, 1)
	return Vector2i(999999, 0)


func _deep_block(s: RefCounted, c: Vector2i, half: int) -> bool:
	if _depth(s, c) != 2:
		return false
	for dy in range(-half, half + 1):
		for dx in range(-half, half + 1):
			if _depth(s, Vector2i(c.x + dx, c.y + dy)) != 2:
				return false
	return true


func _phase_swim() -> void:
	var t_start: int = Time.get_ticks_msec()
	await start_game()
	var s: RefCounted = src()
	var lake := Vector2i(120, 576)
	var river := Vector2i(-161, 466)
	var walk_speed: float = float(player.get("move_speed"))
	var factor: float = float(player.get("swim_speed_factor"))
	check("F config: fator de natação entre 0,70 e 0,80 e velocidade em terra sem mudança (88)",
			factor >= 0.70 and factor <= 0.80 and is_equal_approx(walk_speed, 88.0), "fator %.2f, terra %.1f" % [factor, walk_speed])
	# ---- regras do terreno continuam: funda = 2 (bloqueada), rasa = 1 (andável)
	var tid: Dictionary = s.get("terrain_index")
	var rules_ok: bool = true
	for id in ["deep_water", "golden_deep_water"]:
		var i: int = int(tid.get(id, -1))
		rules_ok = rules_ok and int(s.call("terrain_water_depth", i)) == 2 and bool(s.call("terrain_blocks", i)) and not bool(s.call("terrain_buildable", i))
	for id in ["shallow_water", "golden_shallow_water"]:
		var i: int = int(tid.get(id, -1))
		rules_ok = rules_ok and int(s.call("terrain_water_depth", i)) == 1 and not bool(s.call("terrain_blocks", i))
	check("F terreno: água funda continua profundidade 2, bloqueada e sem construção; rasa continua 1 e andável", rules_ok)

	# ---- F/H: entrar e sair pelos 4 lados
	var lanes_used: Dictionary = {}
	for side in ["N", "S", "O", "L"]:
		var d: Vector2i = SWIM_SIDES[side]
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
		if not check("F %s: faixa de margem para entrar (chão seco, água funda à frente)" % side, not lane.is_empty(), str(lane)):
			continue
		lanes_used[side] = lane
		var start_feet: Vector2 = _feet_of(lane["start"])
		player.call("teleport_to", start_feet)
		await frames(3)
		check("F %s: em terra o estado é NORMAL e a velocidade é a de caminhada" % side,
				int(player.get("swim_state")) == 0 and is_equal_approx(float(player.call("current_move_speed")), walk_speed))
		var deep_t: Vector2i = lane["deep"]
		var enter: Dictionary = await _swim_drive(Vector2(d), 8.0,
				func(smp): return int(smp["state"]) == 2 and _along(smp["tile"], deep_t + d * 2, d) >= 0)
		var smps: Array = enter["samples"]
		var first_enter: int = -1
		for i in smps.size():
			if int(smps[i]["state"]) != 0:
				first_enter = i
				break
		var by_feet: bool = first_enter >= 0 and bool(smps[first_enter]["deep"])
		for i in maxi(first_enter, 0):
			if bool(smps[i]["deep"]):
				by_feet = false   # os pés já estavam na funda e ainda não entrou
		check("F %s: a entrada começa quando o PONTO DE APOIO (pés) chega à água funda (não antes, não pela cabeça)" % side,
				by_feet, "amostra %d, tile %s" % [first_enter, str(smps[first_enter]["tile"]) if first_enter >= 0 else "-"])
		check("F %s: sequência NORMAL -> ENTERING_WATER -> SWIMMING, sem repetir" % side,
				_names(enter["changes"]) == "ENTERING_WATER,SWIMMING", _names(enter["changes"]))
		var ti: Dictionary = _transition_info(smps, 1, true)
		check("F %s: entrada gradual (>= 0,3 s, >= 8 valores, sem voltar atrás)" % side,
				int(ti["ms"]) >= 300 and int(ti["distinct"]) >= 8 and bool(ti["monotonic"]), str(ti))
		check("F %s: corpo sempre visível e cabeça sempre acima da água" % side, _always_visible(smps))
		var last: Dictionary = smps[smps.size() - 1]
		# natação própria (oficina): nadando, a parte de baixo do corpo fica embaixo d'água pela marca da folha (a linha
		# horizontal desliga), o corpo afunda até o plano da água (40 locais na braçada) e a sombra do chão some
		check("F %s: nadando, a parte de baixo do corpo fica embaixo d'água (marca da oficina, linha horizontal desligada) e a sombra do chão some" % side,
				int(last["state"]) == 2 and float(last["line"]) >= 999.0 and float(last["sink"]) == 40.0 and float(last["shadow"]) == 0.0,
				"linha %.0f, afundou %.0f" % [float(last["line"]), float(last["sink"])])
		check("F %s: nadando usa a braçada própria (swim_%s, crawl da oficina, no FPS exportado)" % [side, _dir_name(d)],
				str(last["anim"]) == "swim_" + _dir_name(d) and is_equal_approx(float(last["scale"]), 1.0), "%s x%.2f" % [last["anim"], float(last["scale"])])
		var v_swim: float = _speed_in(smps, 2)
		check("F %s: velocidade nadando = %.0f%% da caminhada" % [side, factor * 100.0], absf(v_swim - walk_speed * factor) <= walk_speed * factor * 0.05,
				"%.1f px/s (esperado %.1f)" % [v_swim, walk_speed * factor])
		# ---- H: sair pela mesma margem (andando na direção contrária)
		var land_t: Vector2i = lane["start"]
		var leave: Dictionary = await _swim_drive(Vector2(-d), 8.0,
				func(smp): return int(smp["state"]) == 0 and _along(smp["tile"], land_t, d) <= 0)
		var ls: Array = leave["samples"]
		check("H %s: sequência SWIMMING -> EXITING_WATER -> NORMAL, sem repetir" % side,
				_names(leave["changes"]) == "EXITING_WATER,NORMAL", _names(leave["changes"]))
		var exit_in_deep: bool = false
		for smp in ls:
			if int(smp["state"]) == 3 and bool(smp["deep"]):
				exit_in_deep = true
		check("H %s: a saída nunca começa com os pés ainda na água funda" % side, not exit_in_deep)
		var te: Dictionary = _transition_info(ls, 3, false)
		check("H %s: saída gradual (>= 0,3 s, >= 8 valores, o corpo sobe sem voltar)" % side,
				int(te["ms"]) >= 300 and int(te["distinct"]) >= 8 and bool(te["monotonic"]), str(te))
		check("H %s: corpo sempre visível na saída" % side, _always_visible(ls))
		var end: Dictionary = ls[ls.size() - 1] if ls.size() > 0 else {}
		check("H %s: em terra de novo: caminhada normal (walk_ x1), sombra de volta, sem linha d'água" % side,
				not end.is_empty() and int(end["state"]) == 0 and str(end["anim"]) == "walk_" + _dir_name(-d) and is_equal_approx(float(end["scale"]), 1.0)
				and float(end["shadow"]) >= 0.99 and float(end["line"]) >= 999.0 and is_equal_approx(float(player.call("current_move_speed")), walk_speed),
				str(end.get("anim", "")))
	if lanes_used.has("N"):
		var lane: Dictionary = lanes_used["N"]
		var d: Vector2i = lane["dir"]
		player.call("teleport_to", _feet_of(lane["start"]))
		await frames(2)
		var walk_run: Dictionary = await _swim_drive(Vector2(d), 0.6, func(_smp): return false)
		var v_walk: float = _speed_in(walk_run["samples"], 0)
		check("F: na terra a velocidade continua a de caminhada", absf(v_walk - walk_speed) <= walk_speed * 0.05, "%.1f px/s" % v_walk)
		# ---- F: meia-volta no meio da entrada (não fica preso na animação de entrada)
		player.call("teleport_to", _feet_of(lane["start"]))
		await frames(2)
		var deep_t: Vector2i = lane["deep"]
		var half: Dictionary = await _swim_drive(Vector2(d), 6.0, func(smp): return int(smp["state"]) == 1 and float(smp["sub"]) >= 0.4)
		var back: Dictionary = await _swim_drive(Vector2(-d), 6.0, func(smp): return int(smp["state"]) == 0 and float(smp["sub"]) == 0.0)
		check("F: voltar no meio da entrada sai da água sem travar (ENTERING -> EXITING -> NORMAL)",
				_names(half["changes"]) == "ENTERING_WATER" and _names(back["changes"]) == "EXITING_WATER,NORMAL",
				"%s | %s" % [_names(half["changes"]), _names(back["changes"])])

	# ---- G: nadar num trecho largo de água funda
	var open_t: Vector2i = _open_deep(s, lake, 4, 260)
	if check("G: trecho largo de água funda (9 x 9 tiles) perto do lago", open_t.x != 999999, str(open_t)):
		await go_to(_feet_of(open_t))
		player.call("teleport_to", _feet_of(open_t))
		await frames(3)
		check("G: teleporte para a água funda já começa nadando (sem transição)",
				int(player.get("swim_state")) == 2 and float(player.call("get_submerge")) == 1.0)
		var spr: AnimatedSprite2D = player.get_node("Sprite")
		for dn in ["up", "down", "left", "right"]:
			var dv: Vector2 = {"up": Vector2.UP, "down": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT}[dn]
			var p0: Vector2 = player.global_position
			var run: Dictionary = await _swim_drive(dv, 1.05, func(_smp): return false)
			var moved: Vector2 = player.global_position - p0
			# depois dos 3 primeiros quadros: sempre a mesma animação (não reinicia) e os quadros avançam
			var same_anim: bool = true
			var frames_seen: Dictionary = {}
			var smps: Array = run["samples"]
			for i in range(3, smps.size()):
				same_anim = same_anim and str(smps[i]["anim"]) == "swim_" + dn and int(smps[i]["state"]) == 2
				frames_seen[int(smps[i]["frame"])] = true
			check("G nadar %s: move na direção certa, continua SWIMMING, animação swim_%s sem reiniciar e quadros andando" % [dn, dn],
					(run["changes"] as Array).is_empty() and moved.normalized().dot(dv) > 0.99 and moved.length() > 40.0
					and same_anim and frames_seen.size() >= 3,
					"andou %s, quadros %d" % [moved.round(), frames_seen.size()])
		# soltar o controle: repouso
		var p1: Vector2 = player.global_position
		var rest: Dictionary = await _swim_drive(Vector2.ZERO, 1.2, func(_smp): return false)
		var drift: float = 0.0
		for smp in rest["samples"]:
			drift = maxf(drift, (smp["pos"] as Vector2).distance_to(p1))
		var m: ShaderMaterial = _swim_mat()
		check("G soltar: para na hora, repouso swim_idle_right (x1), parcialmente submerso, boiando, sem ser deslocado",
				drift < 0.01 and spr.animation == &"swim_idle_right" and is_equal_approx(spr.speed_scale, 1.0) and int(player.get("swim_state")) == 2
				and float(m.get_shader_parameter("bob")) == 1.0 and float(m.get_shader_parameter("submerge")) == 1.0 and (rest["changes"] as Array).is_empty(),
				"deslocamento %.3f px" % drift)
		var resume: Dictionary = await _swim_drive(Vector2.LEFT, 0.5, func(_smp): return false)
		var rl: Dictionary = (resume["samples"] as Array).back()
		check("G retomar: volta a nadar (swim_left x1) sem nova entrada",
				str(rl["anim"]) == "swim_left" and is_equal_approx(float(rl["scale"]), 1.0) and (resume["changes"] as Array).is_empty()
				and player.global_position.x < p1.x - 15.0)
		# troca rápida de direção
		var quick_changes: Array = []
		var qcb := func(st: int): quick_changes.append(st)
		player.connect("swim_state_changed", qcb)
		var seq: Array = [Vector2.RIGHT, Vector2.UP, Vector2.LEFT, Vector2.DOWN, Vector2.RIGHT, Vector2.DOWN, Vector2.UP, Vector2.LEFT]
		var anims_ok: bool = true
		for rep in 3:
			for dv in seq:
				player.call("set_touch_vector", dv)
				await physics_frame
				await physics_frame
				await physics_frame
				var want: String = "swim_" + {Vector2.RIGHT: "right", Vector2.LEFT: "left", Vector2.UP: "up", Vector2.DOWN: "down"}[dv]
				anims_ok = anims_ok and String(spr.animation) == want and int(player.get("swim_state")) == 2
		player.call("set_touch_vector", Vector2.ZERO)
		await physics_frame
		player.disconnect("swim_state_changed", qcb)
		check("G troca rápida de direção (24 trocas a cada 3 quadros): direção certa sempre, sem trocar de estado",
				anims_ok and quick_changes.is_empty(), _names(quick_changes))
		check("G nadando: velocidade de natação só na água (%.1f)" % (walk_speed * factor),
				is_equal_approx(float(player.call("current_move_speed")), walk_speed * factor))
		# sem ações de terra na água
		var h: Node = player.get("harvester")
		player.set("_cooldown", 0.0)
		player.call("try_attack", true)
		check("G nadando: sem atacar, coletar ou construir (avisos, nada acontece)",
				not bool(player.get("_attacking")) and int(h.call("try_harvest")) == -1 and not bool(player.call("play_build", player.global_position + Vector2(20, 0)))
				and not bool(player.get("harvesting")) and not bool(player.get("working")))
		# colisão: a água funda está na camada 8 (não na 1)
		var space: PhysicsDirectSpaceState2D = player.get_world_2d().direct_space_state
		var q := PhysicsPointQueryParameters2D.new()
		q.position = _feet_of(open_t) + Vector2(0, -8)
		q.collision_mask = 8
		var water_hit: bool = false
		for hh in space.intersect_point(q):
			water_hit = water_hit or (hh["collider"] as Node).is_in_group("water_collision")
		q.collision_mask = 1
		var land_hit: bool = not space.intersect_point(q).is_empty()
		check("F colisão: a água funda continua com colisão (camada 8, corpo WaterCollision) e não fica na camada 1",
				water_hit and not land_hit)
		check("F colisão: navegação e construção continuam tratando a água funda como bloqueada",
				bool(world.call("is_tile_blocked", open_t)) and bool(world.call("_is_cell_solid", open_t))
				and not bool((world.call("check_placement", "workbench", _feet_of(open_t)) as Dictionary).get("ok", false)))

	# ---- F: slime não entra na água funda (não ganhou natação)
	if lanes_used.has("O"):
		var lane: Dictionary = lanes_used["O"]
		var d: Vector2i = lane["dir"]
		var shore_t: Vector2i = (lane["deep"] as Vector2i) - d
		while _depth(s, shore_t) != 0:
			shore_t -= d
		await go_to(_feet_of(shore_t))
		var from := Transform2D(0.0, _feet_of((lane["deep"] as Vector2i) - d))
		var player_free: bool = not (player as CharacterBody2D).test_move(from, Vector2(d) * 48.0)
		player.call("teleport_to", _feet_of(lane["start"]) - Vector2(d) * 96.0)
		var slime: CharacterBody2D = load("res://scenes/slime.tscn").instantiate()
		slime.set("world", world)
		world.get_node("Entities").add_child(slime)
		slime.call("set_home", _feet_of((lane["deep"] as Vector2i) - d))
		slime.global_position = _feet_of((lane["deep"] as Vector2i) - d)
		await physics_frame
		var slime_blocked: bool = slime.test_move(from, Vector2(d) * 48.0)
		check("F colisão: o slime (máscara %d) bate na água funda; o jogador (máscara %d) entra" % [slime.collision_mask, (player as CharacterBody2D).collision_mask],
				slime_blocked and player_free and (slime.collision_mask & 8) != 0 and ((player as CharacterBody2D).collision_mask & 8) == 0)
		slime.queue_free()
		await frames(2)

	# ---- G: atravessar o rio dourado
	var crossed: bool = false
	var cross_tries: int = 0
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if crossed:
			break
		for c in _swim_lanes(s, river, 40, d, 2):
			if cross_tries >= 16:
				break
			var k: int = int(c["k"])
			var j: int = k
			while j < k + 14 and _depth(s, (c["start"] as Vector2i) + d * j) == 2:
				j += 1
			var far: int = j
			while far < j + 4 and _depth(s, (c["start"] as Vector2i) + d * far) == 1:
				far += 1
			var land: Vector2i = (c["start"] as Vector2i) + d * far
			if _depth(s, land) != 0 or bool(s.call("is_tile_blocked", land)) or j - k > 10:
				continue
			var path_ok: bool = true
			for i in range(0, far + 2):
				path_ok = path_ok and _passable(s, (c["start"] as Vector2i) + d * i)
			if not path_ok:
				continue
			var a: Vector2 = _feet_of(c["start"])
			cross_tries += 1
			await go_to(a)
			if not _lane_clear(a, _feet_of(land + d)):
				continue
			player.call("teleport_to", a)
			await frames(2)
			var cross: Dictionary = await _swim_drive(Vector2(d), 12.0,
					func(smp): return int(smp["state"]) == 0 and (smp["tile"] as Vector2i) == land + d)
			crossed = true
			check("G atravessar o rio (%d tiles de água funda, direção %s): entra, nada, sai e chega na outra margem" % [j - k, str(d)],
					_names(cross["changes"]) == "ENTERING_WATER,SWIMMING,EXITING_WATER,NORMAL"
					and player.call("feet_tile") == land + d and _always_visible(cross["samples"]),
					_names(cross["changes"]))
			break
	check("G: achou um trecho do rio para atravessar", crossed)

	# ---- F: água rasa não ativa natação
	var shallow_ok: bool = false
	var shallow_tries: int = 0
	for d in [Vector2i(1, 0), Vector2i(0, 1)]:
		if shallow_ok:
			break
		for y in range(river.y - 60, river.y + 60):
			if shallow_ok:
				break
			for x in range(river.x - 40, river.x + 40):
				var t0 := Vector2i(x, y)
				var good: bool = _depth(s, t0) == 0 and not bool(s.call("is_tile_blocked", t0))
				for i in range(1, 5):
					good = good and _depth(s, t0 + d * i) == 1
				good = good and _depth(s, t0 + d * 5) == 0 and not bool(s.call("is_tile_blocked", t0 + d * 5))
				if not good:
					continue
				for i in range(0, 6):
					for e in [-1, 0, 1]:
						var nb: Vector2i = t0 + d * i + Vector2i(d.y, d.x) * e
						good = good and _depth(s, nb) != 2 and not bool(s.call("is_tile_blocked", nb))
				if not good or shallow_tries >= 16:
					continue
				shallow_tries += 1
				await go_to(_feet_of(t0))
				if not _lane_clear(_feet_of(t0), _feet_of(t0 + d * 5)):
					continue
				player.call("teleport_to", _feet_of(t0))
				await frames(2)
				var sh: Dictionary = await _swim_drive(Vector2(d), 6.0, func(smp): return (smp["tile"] as Vector2i) == t0 + d * 5)
				var stayed: bool = (sh["changes"] as Array).is_empty()
				var on_shallow: int = 0
				for smp in sh["samples"]:
					stayed = stayed and int(smp["state"]) == 0 and float(smp["sub"]) == 0.0 and float(smp["line"]) >= 999.0
					if _depth(s, smp["tile"]) == 1:
						on_shallow += 1
				var v_sh: float = _speed_in(sh["samples"], 0)
				check("F água rasa: atravessa 4 tiles rasos andando (NORMAL, sem submersão, velocidade de caminhada)",
						stayed and on_shallow > 20 and absf(v_sh - walk_speed) <= walk_speed * 0.05,
						"%d quadros na rasa, %.1f px/s, tile inicial %s" % [on_shallow, v_sh, t0])
				shallow_ok = true
				break
	check("F água rasa: trecho de teste encontrado", shallow_ok)

	# ---- limite do mapa: nadando não se sai do mapa
	var bounds: Rect2i = s.get("bounds_tiles")
	var edge_t := Vector2i(999999, 0)
	for y in range(bounds.position.y + 4, bounds.end.y - 4, 7):
		if _depth(s, Vector2i(bounds.position.x, y)) == 2 and _depth(s, Vector2i(bounds.position.x + 1, y)) == 2:
			edge_t = Vector2i(bounds.position.x, y)
			break
	if edge_t.x != 999999:
		await go_to(_feet_of(edge_t))
		player.call("teleport_to", _feet_of(edge_t))
		await frames(3)
		var out: Dictionary = await _swim_drive(Vector2.LEFT, 1.5, func(_smp): return false)
		check("F limite: nadando para fora do mapa o jogador para na parede do limite",
				player.global_position.x >= float(bounds.position.x * TILE) - 1.0 and int(player.get("swim_state")) == 2,
				"x = %.1f (limite %d)" % [player.global_position.x, bounds.position.x * TILE])
	else:
		print("    (sem água funda na borda oeste do mapa: teste do limite pulado)")

	# ---- deixa o jogador nadando no lago e grava (a fase swim0101_b reabre)
	if open_t.x != 999999:
		var p_save: Vector2 = _feet_of(open_t) + Vector2(5, -3)
		await go_to(p_save)
		player.call("teleport_to", p_save)
		await frames(3)
		save_all()
		await frames(2)
		write_json(EXPECT_SWIM, {"x": p_save.x, "y": p_save.y, "map": world.call("current_map_id")})
		var raw: String = FileAccess.get_file_as_string("user://test_sandbox/world_save.json")
		var data: Variant = JSON.parse_string(raw)
		check("F save: continua versão 4 e não grava nada da natação (estado, submersão, quadros)",
				typeof(data) == TYPE_DICTIONARY and int((data as Dictionary).get("version", 0)) == 4 and raw.findn("swim") < 0 and raw.findn("submer") < 0,
				"versão %s" % str((data as Dictionary).get("version", "?")) if typeof(data) == TYPE_DICTIONARY else "")
	print("    fase swim0101 em %d ms" % (Time.get_ticks_msec() - t_start))
	await finish()


func _phase_swim_b() -> void:
	var e: Dictionary = read_json(EXPECT_SWIM)
	var changes: Array = []
	await start_game()
	player.connect("swim_state_changed", func(st: int): changes.append(st))
	var p := Vector2(float(e.get("x", 0.0)), float(e.get("y", 0.0)))
	check("F save: reabre no mesmo lugar dentro da água (o registro manda)",
			not e.is_empty() and player.global_position.distance_to(p) < 1.0 and str(world.call("current_map_id")) == str(e.get("map", "")),
			"%s x %s" % [player.global_position, p])
	await frames(10)
	check("F save: volta já nadando (SWIMMING, submerso, sem animação de entrada)",
			int(player.get("swim_state")) == 2 and float(player.call("get_submerge")) == 1.0 and changes.is_empty(), _names(changes))
	var run: Dictionary = await _swim_drive(Vector2.UP, 0.6, func(_smp): return false)
	check("F save: nada normalmente depois de reabrir", (run["changes"] as Array).is_empty() and player.global_position.y < p.y - 20.0)
	await finish()


func _dir_name(d: Vector2i) -> String:
	if d.x > 0:
		return "right"
	if d.x < 0:
		return "left"
	return "down" if d.y > 0 else "up"


## Quanto o tile `t` passou de `ref` na direção `d` (em tiles; negativo = ainda antes).
func _along(t: Vector2i, ref: Vector2i, d: Vector2i) -> int:
	return (t.x - ref.x) * d.x + (t.y - ref.y) * d.y


# ---------------------------------------------------------------- J: save real da 0.10.0 (tests/fixtures/save_0100)

const FX_0100 := "res://tests/fixtures/save_0100/"


## Arquivos .json das regiões dentro de `dir` (caminhos relativos a `base`), recursivo.
func _region_files(base: String, dir: String) -> Array:
	var out: Array = []
	var da := DirAccess.open(base + dir)
	if da == null:
		return out
	for f in da.get_files():
		if f.ends_with(".json"):
			out.append(dir + f)
	for d in da.get_directories():
		out.append_array(_region_files(base, dir + d + "/"))
	return out


func _sorted_json(v: Variant) -> String:
	return JSON.stringify(v, "", true)


## Todos os registros das regiões da 0.10.0 iguais aos atuais (memória do WorldState e arquivo gravado).
func _records_equal(files: Array, from_disk: bool) -> Array:
	var diffs: Array = []
	for f in files:
		var orig: Dictionary = read_json(FX_0100 + f)
		var key: String = str(orig.get("key", ""))
		var disk: Dictionary = read_json(SANDBOX + f) if from_disk else {}
		for id in (orig.get("nodes", {}) as Dictionary).keys():
			var want: String = _sorted_json(orig["nodes"][id])
			var got: Variant = ((disk.get("nodes", {}) as Dictionary).get(id, {})) if from_disk else ws().call("get_region_record", key, id)
			if _sorted_json(got) != want:
				diffs.append("%s %s: %s != %s" % [key, id, _sorted_json(got), want])
	return diffs


func _phase_compat0100() -> void:
	var w0: Dictionary = read_json(FX_0100 + "world_save.json")
	var c0: Dictionary = read_json(FX_0100 + "save_game.json")
	var before: Dictionary = read_json(SANDBOX + "world_save.json")
	check("J save 0.10.0: o arquivo copiado é o da 0.10.0 (versão 4, sem migrações)", not w0.is_empty() and int(before.get("version", 0)) == 4
			and not before.has("migrations") and _sorted_json(before) == _sorted_json(w0))
	await start_game()
	check("J save 0.10.0: abre sem migração (loaded_version 4) e sem arquivar nada", int(ws().get("loaded_version")) == 4
			and (ws().get("last_migration") as Dictionary).is_empty() and not DirAccess.dir_exists_absolute(PRE090))
	# ---- personagem: nível, XP, equipamentos, inventário, vida
	check("J save 0.10.0: nível e XP intactos (%d / %d)" % [int(c0.get("level", -1)), int(c0.get("xp", -1))],
			int(game.progression.level) == int(c0.get("level", -1)) and int(game.progression.xp) == int(c0.get("xp", -1)),
			"nível %d, xp %d" % [int(game.progression.level), int(game.progression.xp)])
	var eq_ok: bool = true
	for slot in (c0.get("equipment", {}) as Dictionary).keys():
		eq_ok = eq_ok and str(game.equipment.get_equipped_id(slot)) == str(c0["equipment"][slot])
	check("J save 0.10.0: equipamentos intactos %s" % str(c0.get("equipment")), eq_ok)
	check("J save 0.10.0: inventário intacto (sem duplicar nem perder)", counts_key(owned_counts()) == counts_key(saved_owned_counts(c0)),
			"%s | %s" % [counts_key(owned_counts()), counts_key(saved_owned_counts(c0))])
	check("J save 0.10.0: vida do personagem igual (%d)" % int(c0.get("hp", -1)), int(player.get("health")) == int(c0.get("hp", -1)),
			str(player.get("health")))
	# ---- posição salva
	var pl: Dictionary = w0.get("player", {})
	check("J save 0.10.0: o personagem abre no lugar salvo (%s, %.0f, %.0f), em terra, andando" % [pl.get("map_id"), float(pl.get("x", 0)), float(pl.get("y", 0))],
			str(world.call("current_map_id")) == str(pl.get("map_id")) and player.global_position.distance_to(Vector2(float(pl.get("x", 0)), float(pl.get("y", 0)))) < 1.0
			and int(player.get("swim_state")) == 0, str(player.global_position))
	# ---- construções e bancadas
	var b: Node = world.call("get_building")
	var pieces: Dictionary = b.get("pieces")
	var benches: Dictionary = {}
	for st in get_nodes_in_group("structures"):
		benches[str(st.get("structure_id"))] = true
	var missing: Array = []
	var n_pieces: int = 0
	for sid in (w0.get("structures", {}) as Dictionary).keys():
		var rec: Dictionary = w0["structures"][sid]
		if rec.has("piece_id"):
			n_pieces += 1
			if not pieces.has(sid) or int(pieces[sid].get("state")) != 2:
				missing.append(sid)
		elif not benches.has(sid):
			missing.append(sid)
	check("J save 0.10.0: as %d construções (%d peças prontas no Bosque e bancadas) continuam lá" % [(w0.get("structures", {}) as Dictionary).size(), n_pieces],
			missing.is_empty() and n_pieces >= 30, str(missing))
	# ---- registros das regiões (árvores cortadas, pedras mineradas, dano)
	var files: Array = _region_files(FX_0100, "world/")
	var gone: Array = []
	for f in files:
		if not FileAccess.file_exists(SANDBOX + f):
			gone.append(f)
	check("J save 0.10.0: as %d regiões continuam no mesmo lugar e com o mesmo nome" % files.size(), gone.is_empty() and files.size() >= 3, str(gone))
	var d1: Array = _records_equal(files, false)
	check("J save 0.10.0: cada registro (toco, dano, pedra minerada, espécie) igual ao da 0.10.0", d1.is_empty(), str(d1))
	# ---- grava de novo pela 0.10.1
	save_all()
	await frames(2)
	var w1: Dictionary = read_json(SANDBOX + "world_save.json")
	var c1: Dictionary = read_json(SANDBOX + "save_game.json")
	var k0: Array = c0.keys()
	var k1: Array = c1.keys()
	k0.sort()
	k1.sort()
	check("J save 0.10.0: gravado pela 0.10.1 continua versão 4, mesmo world_id, sem migração",
			int(w1.get("version", 0)) == 4 and str(w1.get("world_id", "")) == str(w0.get("world_id", "")) and not w1.has("migrations"))
	check("J save 0.10.0: save_game.json com os mesmos campos e os mesmos valores de nível, XP, equipamentos e inventário",
			k0 == k1 and int(c1.get("level", -1)) == int(c0.get("level", -2)) and int(c1.get("xp", -1)) == int(c0.get("xp", -2))
			and _sorted_json(c1.get("equipment")) == _sorted_json(c0.get("equipment"))
			and counts_key(saved_owned_counts(c1)) == counts_key(saved_owned_counts(c0)), "%s | %s" % [str(k0), str(k1)])
	check("J save 0.10.0: construções gravadas de novo iguais", _sorted_json(w1.get("structures")) == _sorted_json(w0.get("structures")))
	var d2: Array = _records_equal(files, true)
	check("J save 0.10.0: registros das regiões gravados de novo iguais", d2.is_empty(), str(d2))
	var swim_text: bool = false
	for f in ["world_save.json", "save_game.json"] + files:
		var raw: String = FileAccess.get_file_as_string(SANDBOX + f)
		swim_text = swim_text or raw.findn("swim") >= 0 or raw.findn("submer") >= 0 or raw.findn("water_frame") >= 0
	check("J save 0.10.0: nada da natação nem quadro de água gravado", not swim_text)
	await finish()
