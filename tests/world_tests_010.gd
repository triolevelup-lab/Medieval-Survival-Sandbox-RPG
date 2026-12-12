extends "res://tests/world_tests.gd"
## Testes automáticos da 0.10.0. Usam as mesmas utilidades e a mesma pasta de teste (user://test_sandbox/) dos testes
## da 0.9.0 (tests/world_tests.gd) e também rodam DENTRO do motor (Godot 4.3, sem janela). NÃO substituem o teste num
## aparelho Android.
##
## Uso (pelo tests/run_world_tests.sh):
##   godot --headless --path . --script res://tests/world_tests_010.gd -- --test-saves --phase=<fase>
## Fases:
##   habitat       E: o plano de objetos do mapa inteiro (todas as posições, sem montar a cena): nenhuma espécie fora
##                 do seu bioma/terreno, regras 1-10 do pedido, espaçamento das grandes e gigantes, determinismo
##   durability    F: uma árvore de cada tamanho (pequena, média, grande, gigante): vida, golpes, desenhos, queda,
##                 toco, recompensa e persistência ao descarregar o chunk
##   durability_b  F: reabre o jogo: os tocos continuam tocos e a madeira não foi entregue de novo
##   records       I/J: "o registro manda": um registro salvo de outra espécie (o habitat mudou) troca a espécie do
##                 plano e mantém o dano; um toco salvo onde o plano não gera mais nada volta (e tira o objeto planejado
##                 do mesmo quadradinho); construção em cima de objeto planejado tira o objeto
##   records_b     I/J: reabre o jogo e confere o mesmo

const ObjectScatter = preload("res://scripts/world/object_scatter.gd")
const EXPECT_010 := "user://test_sandbox/expect_010.json"

const SNOWY := ["snowy_pine_tree", "pinheiro_nevado", "pinheiro_nevado_alto", "arvore_de_gelo"]
const TROPICAL := ["tropical_tree", "coqueiro", "palmeira", "arvore_da_selva", "arvore_da_selva_pequena"]
const PALMS := ["coqueiro", "palmeira"]
const COLORFUL := ["arvore_azul", "arvore_turquesa", "arvore_roxa", "arvore_carmesim", "glicinia_escura"]
const WISTERIA := ["glicinia", "glicinia_lilas"]
const AUTUMN := ["betula_outono", "betula_outono_grande", "betula_dourada", "carvalho_outono", "bordo_vermelho",
		"bordo_vermelho_pequeno"]
const GREEN_PINES := ["pine_tree", "pinheiro_alto"]
const BLOSSOM := ["cerejeira", "cerejeira_pequena"]
const TEMPERATE_GREEN := ["oak_tree", "carvalho_verde", "carvalho", "carvalho_grande", "carvalho_ancestral", "betula",
		"carvalho_oliva"]
const DRY := ["dry_tree", "baoba", "baoba_pequeno", "acacia", "oliveira", "arvore_retorcida"]
const DESERT_ROCKS := ["calcario", "rocha_vermelha", "arenito", "rocha_marrom"]
const SNOWY_ROCKS := ["quartzo", "rocha_nevada"]
## Referência do pedido: classe de tamanho -> resistência e madeira.
const CLASS_HP := [2, 3, 5, 8]
const CLASS_NAMES := ["pequena", "média", "grande", "gigante"]


func _run() -> void:
	match phase:
		"habitat":
			await _phase_habitat()
		"durability":
			await _phase_durability()
		"durability_b":
			await _phase_durability_b()
		"records":
			await _phase_records()
		"records_b":
			await _phase_records_b()
		_:
			await super._run()


# ---------------------------------------------------------------- utilidades

## Plano de objetos de todos os chunks do mapa (o mesmo cálculo do ChunkManager, sem montar nada).
func plan_all(s: RefCounted) -> Array:
	var tables: Dictionary = ObjectScatter.make_tables(s)
	var n: int = int(world.config.chunk_tiles)
	var b: Rect2i = s.get("bounds_tiles")
	var c0 := Vector2i(floori(b.position.x / float(n)), floori(b.position.y / float(n)))
	var c1 := Vector2i(floori((b.end.x - 1) / float(n)), floori((b.end.y - 1) / float(n)))
	var out: Array = []
	for cy in range(c0.y, c1.y + 1):
		for cx in range(c0.x, c1.x + 1):
			var origin := Vector2i(cx, cy) * n
			var block: PackedByteArray = s.call("terrain_block", origin - Vector2i.ONE, Vector2i(n + 2, n + 2))
			out.append_array(ObjectScatter.plan(s, origin, n, block, tables)["objects"])
	return out


func base_id(rid: String) -> String:
	for suf in ["_grande", "_media", "_pequena"]:
		if rid.ends_with(suf):
			return rid.substr(0, rid.length() - suf.length())
	return rid


# ---------------------------------------------------------------- E: habitats

func _phase_habitat() -> void:
	await start_game()
	var s: RefCounted = src()
	var t0: int = Time.get_ticks_msec()
	var objs: Array = plan_all(s)
	var ms: int = Time.get_ticks_msec() - t0
	var n_trees: int = 0
	var n_rocks: int = 0
	var bad: Dictionary = {}          # regra -> [exemplos]
	var trees_by_biome: Dictionary = {}
	var green_pines_pf: int = 0
	var trees_pf_green: int = 0
	var temperate_counts: Dictionary = {}
	var large_tiles: Array = []
	var giant_tiles: Array = []
	var blossom: int = 0
	for o in objs:
		var od: Dictionary = o
		var sp: Resource = od["species"]
		var tile: Vector2i = od["tile"]
		var bio: Resource = s.call("biome_def", int(s.call("biome_at", tile)))
		var bid: String = str(bio.get("biome_id"))
		var tid: String = str(s.get("terrains")[int(s.call("terrain_at", tile))].get("terrain_id"))
		var rid: String = str(sp.get("resource_id"))
		var tag: String = "%s em %s/%s %s" % [rid, bid, tid, str(tile)]
		var rules: Array = []
		if not bool(sp.call("allows_habitat", bid, tid)):
			rules.append("habitat da espécie")
		if int(od["kind"]) == ObjectScatter.KIND_TREE:
			n_trees += 1
			trees_by_biome[bid] = int(trees_by_biome.get(bid, 0)) + 1
			if SNOWY.has(rid) and tid != "snow":
				rules.append("1 nevada fora da neve")
			if SNOWY.has(rid) and bid == "tropical_forest":
				rules.append("2 nevada na floresta tropical")
			if TROPICAL.has(rid) and tid == "snow":
				rules.append("3 tropical na neve")
			if TROPICAL.has(rid) and bid != "tropical_forest":
				rules.append("3b tropical fora da floresta tropical")
			if PALMS.has(rid) and bid == "temperate_forest":
				rules.append("4 palmeira na floresta temperada")
			if COLORFUL.has(rid) and bid != "colorful_grove":
				rules.append("5 colorida fora do Bosque Colorido")
			if WISTERIA.has(rid) and not ["colorful_grove", "pink_blossom_grove"].has(bid):
				rules.append("5b glicínia fora de ambiente florido")
			if AUTUMN.has(rid) and bid != "colorful_grove":
				rules.append("6 outono fora do Bosque Colorido")
			if GREEN_PINES.has(rid) and bid != "pine_forest":
				rules.append("7 pinheiro verde fora do pinheiral")
			if BLOSSOM.has(rid):
				blossom += 1
				if tid != "pink_grass":
					rules.append("8 cerejeira fora da grama rosa")
			if DRY.has(rid) and not ["dry", "rocky_highlands"].has(bid):
				rules.append("9 árvore seca fora do seco")
			if TEMPERATE_GREEN.has(rid):
				temperate_counts[bid] = int(temperate_counts.get(bid, 0)) + 1
			if bid == "pine_forest" and tid != "snow":
				trees_pf_green += 1
				if GREEN_PINES.has(rid) or rid.begins_with("abeto"):
					green_pines_pf += 1
			var sc: int = int(sp.get("size_class"))
			if sc == 2:
				large_tiles.append(tile)
			elif sc >= 3:
				giant_tiles.append(tile)
		else:
			n_rocks += 1
			var b0: String = base_id(rid)
			if (rid.contains("musgo") or rid.contains("musgosa")) and not ["grass", "dark_grass"].has(tid):
				rules.append("pedra musgosa fora da grama")
			if SNOWY_ROCKS.has(b0) and not ["cold", "mountains"].has(bid):
				rules.append("pedra nevada fora do frio")
			if DESERT_ROCKS.has(b0) and not ["dry", "rocky_highlands"].has(bid):
				rules.append("pedra desértica fora do seco")
			if rid.ends_with("_grande") and not ["mountains", "rocky_highlands", "cold", "dry", "dense_forest"].has(bid):
				rules.append("pedra grande fora de ambiente rochoso")
		for r in rules:
			if not bad.has(r):
				bad[r] = []
			if (bad[r] as Array).size() < 3:
				(bad[r] as Array).append(tag)
	check("E habitat: plano do mapa inteiro calculado", n_trees > 10000 and n_rocks > 1000,
			"%d árvores e %d pedras em %d ms" % [n_trees, n_rocks, ms])
	var total_bad: int = 0
	for r in bad.keys():
		total_bad += 1
		print("    regra quebrada: %s, ex.: %s" % [r, ", ".join(bad[r])])
	check("E habitat: zero combinações inválidas (espécie x bioma x terreno) em %d posições" % (n_trees + n_rocks),
			bad.is_empty(), "%d regras quebradas" % total_bad)
	for r in ["1 nevada fora da neve", "2 nevada na floresta tropical", "3 tropical na neve", "4 palmeira na floresta temperada",
			"5 colorida fora do Bosque Colorido", "6 outono fora do Bosque Colorido", "7 pinheiro verde fora do pinheiral",
			"8 cerejeira fora da grama rosa", "9 árvore seca fora do seco"]:
		check("E habitat regra %s: nenhuma" % r, not bad.has(r))
	check("E habitat regra 10: árvores temperadas verdes continuam nas florestas verdes",
			int(temperate_counts.get("temperate_forest", 0)) > 500 and int(temperate_counts.get("dense_forest", 0)) > 500,
			str(temperate_counts))
	check("E habitat: o pinheiral é floresta de coníferas (pinheiros e abetos na grama dele)",
			trees_pf_green > 0 and green_pines_pf == trees_pf_green, "%d de %d" % [green_pines_pf, trees_pf_green])
	print("    cerejeiras no plano: %d (o Bosque das Cerejeiras entra na etapa 3)" % blossom)
	# florestas densas continuam densas: árvores por tile de cada bioma
	var tiles_by_biome: Dictionary = _tiles_by_biome(s)
	var dens: Dictionary = {}
	for bid in trees_by_biome.keys():
		dens[bid] = float(trees_by_biome[bid]) / maxf(1.0, float(tiles_by_biome.get(bid, 1)))
	print("    árvores por tile: ", _fmt_dict(dens))
	check("E habitat: floresta densa continua a mais densa (densa > temperada > planície)",
			float(dens.get("dense_forest", 0)) > float(dens.get("temperate_forest", 0))
			and float(dens.get("temperate_forest", 0)) > float(dens.get("plains", 0)))
	# espaçamento: grandes a 3+ tiles umas das outras, gigantes a 5+ (distância de Chebyshev entre os tiles)
	check("E habitat: árvores grandes espaçadas (3+ tiles entre grandes)", _min_cheb(large_tiles) >= 3,
			"%d grandes, menor distância %d" % [large_tiles.size(), _min_cheb(large_tiles)])
	check("E habitat: gigantes não se amontoam (5+ tiles entre gigantes)", _min_cheb(giant_tiles) >= 5,
			"%d gigantes, menor distância %d" % [giant_tiles.size(), _min_cheb(giant_tiles)])
	# dados: toda espécie dos biomas do mundo tem habitat próprio e aceita o bioma onde está listada
	var no_hab: Array = []
	var dead: Array = []
	for b in s.get("biomes"):
		var bio: Resource = b
		for key in ["tree_species", "rock_species"]:
			for sp in bio.get(key):
				if sp == null:
					continue
				if (sp.get("allowed_biome_ids") as PackedStringArray).is_empty() or (sp.get("allowed_terrain_ids") as PackedStringArray).is_empty():
					no_hab.append(str(sp.resource_path))
				elif not (sp.get("allowed_biome_ids") as PackedStringArray).has(str(bio.get("biome_id"))):
					dead.append("%s em %s" % [sp.resource_path.get_file(), bio.get("biome_id")])
	check("E habitat: toda espécie dos biomas tem biomas e terrenos próprios", no_hab.is_empty(), str(no_hab.slice(0, 4)))
	check("E habitat: nenhum bioma lista espécie que não aceita aquele bioma", dead.is_empty(), str(dead.slice(0, 4)))
	_audit_all_trees()
	# determinismo: o mesmo chunk planejado duas vezes dá os mesmos objetos
	var again: Array = plan_all(s)
	var same: bool = again.size() == objs.size()
	if same:
		for i in objs.size():
			if str(objs[i]["id"]) != str(again[i]["id"]) or objs[i]["species"] != again[i]["species"]:
				same = false
				break
	check("E habitat: plano determinístico (duas vezes igual)", same)
	await finish()


## Todos os arquivos de espécie de árvore do projeto (as 45 suas, as antigas e as novas), gerados ou não.
func all_tree_species() -> Array:
	var out: Array = []
	for dir_path in ["res://data/resources/", "res://data/world/species/", "res://data/world/species/user/"]:
		for f in DirAccess.get_files_at(dir_path):
			if not f.ends_with(".tres"):
				continue
			var r: Resource = load(dir_path + f)
			if r != null and r.has_method("allows_habitat") and int(r.get("category")) == 0:
				out.append(r)
	return out


## F (dados): toda árvore tem resistência e madeira da classe dela, machado, toco sem colisão, área de toque e chão,
## e um desenho com a altura da classe (pequena até 80 px, média 80-120, grande 100-150, gigante 150 ou mais).
func _audit_all_trees() -> void:
	var trees: Array = all_tree_species()
	var problems: Array = []
	var by_class: Array = [0, 0, 0, 0]
	for sp in trees:
		var r: Resource = sp
		var rid: String = "%s (%s)" % [r.get("resource_id"), r.resource_path.get_file()]
		var sc: int = int(r.get("size_class"))
		by_class[clampi(sc, 0, 3)] += 1
		var hp: int = CLASS_HP[clampi(sc, 0, 3)]
		var loot: Resource = r.get("reward_table")
		var e: Resource = loot.get("entries")[0] if loot != null and not (loot.get("entries") as Array).is_empty() else null
		var tex: Texture2D = r.get("texture_healthy")
		var h: int = tex.get_height() if tex != null else 0
		var lo: int = [0, 80, 100, 150][clampi(sc, 0, 3)]
		var hi: int = [80, 120, 150, 400][clampi(sc, 0, 3)]
		if int(r.get("max_hp")) != hp:
			problems.append("%s: vida %d, classe pede %d" % [rid, int(r.get("max_hp")), hp])
		if e == null or str(e.get("item_id")) != "wood" or int(e.get("min_amount")) != hp or int(e.get("max_amount")) != hp:
			problems.append("%s: recompensa diferente de %d madeira" % [rid, hp])
		if int(r.get("required_tool")) != 1:
			problems.append("%s: não exige machado" % rid)
		if h < lo or h > hi:
			problems.append("%s: altura %d px fora da classe %s (%d-%d)" % [rid, h, CLASS_NAMES[sc], lo, hi])
		if r.get("texture_exhausted") == null:
			problems.append("%s: sem toco" % rid)
		if (r.get("exhausted_collision_size") as Vector2) != Vector2.ZERO:
			problems.append("%s: toco com colisão" % rid)
		if (r.get("select_rect") as Rect2).size == Vector2.ZERO or (r.get("footprint_rect") as Rect2).size == Vector2.ZERO:
			problems.append("%s: sem área de toque ou de chão" % rid)
		if int(r.get("exhaust_effect")) != 1:
			problems.append("%s: não tomba ao esgotar" % rid)
	for p in problems.slice(0, 8):
		print("    ", p)
	check("F auditoria: %d árvores (pequenas %d, médias %d, grandes %d, gigantes %d) com vida, madeira, machado, toco e altura da classe"
			% [trees.size(), by_class[0], by_class[1], by_class[2], by_class[3]], problems.is_empty() and trees.size() >= 51,
			"%d problemas" % problems.size())


func _tiles_by_biome(s: RefCounted) -> Dictionary:
	var out: Dictionary = {}
	var b: Rect2i = s.get("bounds_tiles")
	for y in range(b.position.y, b.end.y, 2):
		for x in range(b.position.x, b.end.x, 2):
			var bio: Resource = s.call("biome_def", int(s.call("biome_at", Vector2i(x, y))))
			if bio != null:
				out[str(bio.get("biome_id"))] = int(out.get(str(bio.get("biome_id")), 0)) + 4
	return out


func _fmt_dict(d: Dictionary) -> String:
	var parts: Array = []
	for k in d.keys():
		parts.append("%s %.3f" % [k, float(d[k])])
	parts.sort()
	return ", ".join(parts)


## Menor distância de Chebyshev entre dois tiles da lista (999 se houver menos de 2). Grade espacial para não ser N².
func _min_cheb(tiles: Array) -> int:
	var grid: Dictionary = {}
	for t in tiles:
		var k := Vector2i(floori(t.x / 8.0), floori(t.y / 8.0))
		if not grid.has(k):
			grid[k] = []
		(grid[k] as Array).append(t)
	var best: int = 999
	for t in tiles:
		var k := Vector2i(floori(t.x / 8.0), floori(t.y / 8.0))
		for dy in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				for u in grid.get(k + Vector2i(dx, dy), []):
					if u == t:
						continue
					best = mini(best, maxi(absi(u.x - t.x), absi(u.y - t.y)))
	return best


# ---------------------------------------------------------------- F: resistência por tamanho

## A árvore planejada mais perto de `from` com esta classe de tamanho (e machado).
func _nearest_planned_tree(objs: Array, from: Vector2, size_class: int) -> Dictionary:
	var best: Dictionary = {}
	var best_d: float = INF
	for o in objs:
		var od: Dictionary = o
		if int(od["kind"]) != ObjectScatter.KIND_TREE:
			continue
		var sp: Resource = od["species"]
		if int(sp.get("size_class")) != size_class:
			continue
		var d: float = (od["pos"] as Vector2).distance_to(from)
		if d < best_d:
			best_d = d
			best = od
	return best


func _phase_durability() -> void:
	await start_game()
	equip_tool("basic_axe")
	var power: int = int(game.items.get_item("basic_axe").tool_power)
	var objs: Array = plan_all(src())
	var expect: Dictionary = {"stumps": [], "wood": 0}
	var from: Vector2 = spawn_feet()
	for sc in 4:
		var label: String = "F árvore %s" % CLASS_NAMES[sc]
		var o: Dictionary = _nearest_planned_tree(objs, from, sc)
		if not check("%s: existe no mundo" % label, not o.is_empty()):
			continue
		var sp: Resource = o["species"]
		var hp: int = CLASS_HP[sc]
		var loot: Resource = sp.get("reward_table")
		var entry: Resource = loot.get("entries")[0] if loot != null else null
		check("%s (%s): resistência %d" % [label, sp.get("resource_id"), hp], int(sp.get("max_hp")) == hp, str(sp.get("max_hp")))
		check("%s: recompensa %d madeira" % [label, hp], entry != null and str(entry.get("item_id")) == "wood"
				and int(entry.get("min_amount")) == hp and int(entry.get("max_amount")) == hp)
		check("%s: exige machado" % label, int(sp.get("required_tool")) == 1)
		await go_to(o["pos"] + Vector2(0, 18))
		var node: Node = node_by_id(str(o["id"]))
		if not check("%s: nó montado no chunk" % label, node != null):
			continue
		var tex0: Texture2D = texture_of(node)
		var wood0: int = game.inventory.get_count("wood")
		check("%s: 1º golpe aceito" % label, await harvest_hit(node) == HarvestRules.Check.OK)
		var data: Resource = node.get("data")
		var changed: bool = texture_of(node) != tex0 or not bool(data.call("has_stages"))
		check("%s: desenho muda com o dano (estágios)" % label, changed)
		var hits: int = 1 + await harvest_until_exhausted(node, hp + 2)
		check("%s: %d golpes de machado (poder %d) até cair" % [label, ceili(float(hp) / power), power],
				hits == ceili(float(hp) / power) and bool(node.call("is_exhausted")), "%d golpes" % hits)
		await seconds(1.8)
		check("%s: caiu e virou toco" % label, texture_of(node) == data.get("texture_exhausted"))
		check("%s: madeira +%d uma vez" % [label, hp], game.inventory.get_count("wood") == wood0 + hp,
				"%d -> %d" % [wood0, game.inventory.get_count("wood")])
		check("%s: toco não é coletado de novo" % label, await harvest_hit(node) == HarvestRules.Check.EXHAUSTED)
		var pos: Vector2 = node.global_position
		var id: String = str(o["id"])
		await go_to(pos + Vector2(140 * TILE, 0))
		await go_to(pos + Vector2(0, 18))
		node = node_by_id(id)
		check("%s: continua toco depois de descarregar o chunk" % label, node != null and bool(node.call("is_exhausted")))
		(expect["stumps"] as Array).append({"id": id, "x": pos.x, "y": pos.y, "species": str(sp.get("resource_id"))})
	expect["wood"] = game.inventory.get_count("wood")
	save_all()
	write_json(EXPECT_010, expect)
	await finish()


func _phase_durability_b() -> void:
	await start_game()
	var expect: Dictionary = read_json(EXPECT_010)
	check("F reabrir: expectativa da fase anterior lida", not expect.is_empty())
	check("F reabrir: madeira igual (nada entregue de novo)", game.inventory.get_count("wood") == int(expect.get("wood", -1)),
			"%d / %d" % [game.inventory.get_count("wood"), int(expect.get("wood", -1))])
	for st in expect.get("stumps", []):
		var pos := Vector2(float(st["x"]), float(st["y"]))
		await go_to(pos + Vector2(0, 18))
		var node: Node = node_by_id(str(st["id"]))
		check("F reabrir: %s continua toco" % st["species"], node != null and bool(node.call("is_exhausted"))
				and str(node.get("data").get("resource_id")) == str(st["species"]))
	await finish()


# ---------------------------------------------------------------- I/J: "o registro manda"

func _other_cell_tile(tile: Vector2i) -> Vector2i:
	var gx: int = floori(tile.x / 2.0)
	var gy: int = floori(tile.y / 2.0)
	return Vector2i(gx * 2 + (1 - (tile.x - gx * 2)), gy * 2 + (1 - (tile.y - gy * 2)))


func _phase_records() -> void:
	await start_game()
	equip_tool("basic_axe")
	var objs: Array = plan_all(src())
	var home: Vector2 = spawn_feet() + Vector2(0, 30 * TILE)
	# 1) árvore planejada de uma espécie, com registro salvo de OUTRA espécie (cerejeira, que não nasce aqui)
	var a: Dictionary = _nearest_planned_tree(objs, home, 1)
	var b: Dictionary = {}
	var best: float = INF
	for o in objs:
		var od: Dictionary = o
		if int(od["kind"]) == ObjectScatter.KIND_TREE and od["id"] != a["id"] and (od["pos"] as Vector2).distance_to(a["pos"]) < best \
				and (od["pos"] as Vector2).distance_to(a["pos"]) > 4 * TILE:
			best = (od["pos"] as Vector2).distance_to(a["pos"])
			b = od
	check("I registros: duas árvores planejadas escolhidas", not a.is_empty() and not b.is_empty())
	await go_to(a["pos"] + Vector2(0, 18))
	var key_a: String = str(ws().call("storage_key_for", "overworld", a["pos"]))
	var key_b: String = str(ws().call("storage_key_for", "overworld", b["pos"]))
	var cherry: Resource = load("res://data/world/species/user/cerejeira.tres")
	var recs_a: Dictionary = ws().call("region_records", key_a)
	recs_a[str(a["id"])] = {"resource_id": "cerejeira", "hp": int(cherry.get("max_hp")) - 2, "exhausted": false, "visual": "damaged", "exhausted_at": 0}
	ws()._region_dirty[key_a] = true
	# 2) toco salvo de uma espécie seca no outro tile do quadradinho 2x2 de outra árvore planejada
	var stump_tile: Vector2i = _other_cell_tile(b["tile"])
	var stump_id: String = ObjectScatter.object_id("overworld", ObjectScatter.KIND_TREE, stump_tile)
	var recs_b: Dictionary = ws().call("region_records", key_b)
	recs_b[stump_id] = {"resource_id": "baoba", "hp": 0, "exhausted": true, "visual": "exhausted", "exhausted_at": 1700000000}
	ws()._region_dirty[key_b] = true
	# descarrega e volta: o chunk é planejado de novo e os registros mandam
	await go_to(a["pos"] + Vector2(160 * TILE, 0))
	await go_to(a["pos"] + Vector2(0, 18))
	var na: Node = node_by_id(str(a["id"]))
	check("I registros: espécie salva vale mais que a do plano (%s -> cerejeira)" % a["species"].get("resource_id"),
			na != null and str(na.get("data").get("resource_id")) == "cerejeira")
	check("I registros: dano salvo aplicado à espécie salva", na != null and int(na.get("hp")) == int(cherry.get("max_hp")) - 2,
			str(na.get("hp")) if na != null else "")
	await go_to(b["pos"] + Vector2(0, 18))
	var ns: Node = node_by_id(stump_id)
	check("I registros: toco salvo que o plano não gera mais voltou", ns != null and bool(ns.call("is_exhausted"))
			and str(ns.get("data").get("resource_id")) == "baoba")
	check("I registros: toco na posição do sorteio", ns != null and ns.position.distance_to(ObjectScatter.object_pos(src().def.map_seed, 0, stump_tile)) < 0.5)
	check("I registros: objeto planejado do mesmo quadradinho saiu (sem dois no lugar de um)", node_by_id(str(b["id"])) == null)
	check("I registros: a fusão conta as trocas", int(cm().stats.get("records_merged", 0)) >= 2, str(cm().stats.get("records_merged", 0)))
	# 3) bancada salva em cima de uma árvore planejada (como ficaria se o habitat novo plantasse uma árvore onde o
	#    jogador construiu): ao reabrir, a árvore não nasce embaixo da bancada
	var c3: Dictionary = {}
	best = INF
	for o in objs:
		var od: Dictionary = o
		var d3: float = (od["pos"] as Vector2).distance_to(home + Vector2(0, 20 * TILE))
		if int(od["kind"]) == ObjectScatter.KIND_TREE and d3 < best and od["id"] != a["id"] and od["id"] != b["id"]:
			best = d3
			c3 = od
	await go_to(c3["pos"] + Vector2(0, 40))
	check("I registros: (controle) a árvore planejada existe antes da bancada", node_by_id(str(c3["id"])) != null)
	ws().call("add_structure", "workbench_test_010", {"type": "workbench", "item_id": "workbench",
			"x": int(round((c3["pos"] as Vector2).x)), "y": int(round((c3["pos"] as Vector2).y)), "placed_at": 1700000000})
	save_all()
	write_json(EXPECT_010, {"a": {"id": a["id"], "x": a["pos"].x, "y": a["pos"].y, "hp": int(cherry.get("max_hp")) - 2},
			"stump": {"id": stump_id, "x": b["pos"].x, "y": b["pos"].y}, "b_id": b["id"],
			"bench_tree": {"id": c3["id"], "x": c3["pos"].x, "y": c3["pos"].y}})
	await finish()


func _phase_records_b() -> void:
	await start_game()
	var e: Dictionary = read_json(EXPECT_010)
	check("J reabrir: expectativa lida", not e.is_empty())
	var a: Dictionary = e.get("a", {})
	await go_to(Vector2(float(a.get("x", 0)), float(a.get("y", 0))) + Vector2(0, 18))
	var na: Node = node_by_id(str(a.get("id", "")))
	check("J reabrir: a espécie salva continua (cerejeira com o dano)", na != null and str(na.get("data").get("resource_id")) == "cerejeira"
			and int(na.get("hp")) == int(a.get("hp", -1)))
	var st: Dictionary = e.get("stump", {})
	await go_to(Vector2(float(st.get("x", 0)), float(st.get("y", 0))) + Vector2(0, 18))
	var ns: Node = node_by_id(str(st.get("id", "")))
	check("J reabrir: o toco salvo continua", ns != null and bool(ns.call("is_exhausted")))
	check("J reabrir: o objeto planejado no mesmo quadradinho continua fora", node_by_id(str(e.get("b_id", ""))) == null)
	var bt: Dictionary = e.get("bench_tree", {})
	await go_to(Vector2(float(bt.get("x", 0)), float(bt.get("y", 0))) + Vector2(0, 40))
	var bench_ok: bool = false
	for st2 in get_nodes_in_group("structures"):
		if str(st2.get("structure_id")) == "workbench_test_010":
			bench_ok = true
	check("J reabrir: a bancada salva está lá", bench_ok)
	check("J reabrir: a árvore planejada embaixo da bancada não nasce", node_by_id(str(bt.get("id", ""))) == null)
	var master: Dictionary = read_json(SANDBOX + "world_save.json")
	check("J reabrir: save do mundo continua na versão 4 (sem migração nova)", int(master.get("version", 0)) == 4 and not master.has("migrations"))
	await finish()
