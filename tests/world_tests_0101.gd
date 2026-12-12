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

const TREE_ID := "arvore_rosa_frondosa"
const ROCK_ID := "rocha_rosa_macica"
const EXPECT_0101 := "user://test_sandbox/expect_0101.json"


func _run() -> void:
	match phase:
		"states0101":
			await _phase_states()
		"states0101_b":
			await _phase_states_b()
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
