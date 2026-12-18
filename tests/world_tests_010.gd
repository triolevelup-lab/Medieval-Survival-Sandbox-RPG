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
##   map010        A/B/C/D: o mapa da 0.9.0 continua igual (pixels, marcadores, regiões e plano de objetos da área
##                 antiga), a expansão a oeste (tamanho, cores, emenda, caminho a pé), o Bosque das Cerejeiras (terreno,
##                 estradas, espécies, decoração) e o rio dourado (regras das margens, foz, vaus); no jogo: chunks com
##                 x negativo carregam, o chão é pintado e a água dourada funda tem colisão
##   plane010      G: o avião montado com as peças da sua folha (pixels iguais aos da folha, manifesto, colisão por
##                 parte, nada de árvore embaixo, passagem pela quebra, transparência atrás das partes)
##   caves010      H: entradas e saídas das cavernas com a sua folha (raízes na floresta, rocha nas montanhas; escura
##                 fora, iluminada dentro; pixels vindos da folha), colisão, tiles livres, área de toque, transparência,
##                 ida e volta das três cavernas (chegada e volta no lugar certo) e nada das cavernas mudou
##   caves010_b    H: reabre o jogo dentro da caverna grande: mesmo lugar, saída com a arte, volta para a entrada certa
##   persist010    I/J: na expansão (x negativo): corta uma árvore rosa, minera uma pedra rosa, constrói bancada, piso,
##                 porta e uma casa pronta, fabrica, entra na gruta e mexe numa pedra, descarrega o bosque e volta, grava
##   persist010_b  I/J: reabre o jogo: tudo continua igual (toco, pedra, dano, construções, cômodo e telhado, itens)
##   compat090     J: depois de "clean --fixture=090" e "restart": o save REAL da 0.9.0 continua versão 4, sem
##                 migração, com as regiões no mesmo lugar, e gravado de novo pela 0.10.0 continua versão 4
##   play010       J: livro de receitas pela interface (inventário 2x2 e bancada 3x3), combate com a espada contra um
##                 slime do mapa (dano, morte, XP e loot uma vez só, volta do slime), slime ferindo o jogador, save
##   digest        só imprime o resumo do plano de objetos da área antiga e das cavernas (gera PLAN_090 e CAVES_090)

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
		"caves010":
			await _phase_caves010()
		"caves010_b":
			await _phase_caves010_b()
		"persist010":
			await _phase_persist010()
		"persist010_b":
			await _phase_persist010_b()
		"compat090":
			await _phase_compat090()
		"play010":
			await _phase_play010()
		"map010":
			await _phase_map010()
		"digest":
			await _phase_digest()
		"plane010":
			await _phase_plane010()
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
	var dist: Dictionary = {}         # bioma -> {espécie: quantidade} (para docs/010_RELATORIO.md)
	for o in objs:
		var od: Dictionary = o
		var sp: Resource = od["species"]
		var tile: Vector2i = od["tile"]
		var bio: Resource = s.call("biome_def", int(s.call("biome_at", tile)))
		var bid: String = str(bio.get("biome_id"))
		var tid: String = str(s.get("terrains")[int(s.call("terrain_at", tile))].get("terrain_id"))
		var rid: String = str(sp.get("resource_id"))
		if not dist.has(bid):
			dist[bid] = {}
		dist[bid][rid] = int(dist[bid].get(rid, 0)) + 1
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
	print("    cerejeiras no plano: %d" % blossom)
	var biome_ids: Array = dist.keys()
	biome_ids.sort()
	for bid in biome_ids:
		var pairs: Array = []
		for rid in dist[bid].keys():
			pairs.append([int(dist[bid][rid]), str(rid)])
		pairs.sort_custom(func(a, b): return a[0] > b[0] or (a[0] == b[0] and a[1] < b[1]))
		var txt: PackedStringArray = []
		for pr in pairs:
			txt.append("%s %d" % [pr[1], pr[0]])
		print("    distribuição %s: %s" % [bid, ", ".join(txt)])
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


# ---------------------------------------------------------------- A-D: mapa antigo, expansão, bosque, rio dourado

## Área da 0.9.0 em tiles GLOBAIS e em pixels das imagens novas (1280x1024: a faixa nova ocupa os pixels 0-255).
const OLD_AREA := Rect2i(0, 128, 1024, 1024)
const OLD_PIXELS := Rect2i(256, 0, 1024, 1024)
const NEW_BOUNDS := Rect2i(-256, 128, 1280, 1024)
## sha256 dos pixels das imagens da 0.9.0 (terreno e bioma em RGB8, densidade em L8), as mesmas guardadas em
## data/world/maps/overworld/expansion_010.json pela ferramenta da expansão.
const SHA_090 := {
	"terrain": "c2f5b47761824f3334a8b59b80ef32e26d2ac3c6967710708f9da851bb58608a",
	"biome": "f826575fb93c5deb153ed904ff6eaafd60c388edf27db4103e3406039f27c5b3",
	"density": "4ee4f8e3e6c8339d029a34f67853dba22cd763f56a8fa3995dfb79620df81a2e",
}
## Plano de objetos e decoração da área antiga (todos os 4096 chunks), calculado com o mapa da 0.9.0 (as imagens e o
## overworld.tres de antes da expansão) e o código atual: a fase "digest" imprime o mesmo resumo (ver docs/010_MEDICOES.md).
const PLAN_090 := "8c6520944cb9e5d35966ecbb56d975a1c7052b721cdce5579f7ee82b807e8dc2"
const PLAN_090_COUNTS := Vector3i(53302, 27878, 0)
## As imagens da água azul (não podem mudar: o dourado é arquivo novo).
const BLUE_WATER_SHA := {
	"res://assets/world/placeholder/terrain/deep_water.png": "24e20a1029d4c7554c8741c8b78a722d43a7a0607ec44c721493dfc68376c0e8",
	"res://assets/world/placeholder/terrain/shallow_water.png": "cc9d14d289b2bfcad8e6e7151c15ec3b02a8125160edb4600883057615cc6f2d",
}
const PINK_SPECIES := ["arvore_rosa_grande", "arvore_rosa_pequena", "rocha_rosa_dupla", "rocha_rosa_florida"]
const GOLDEN_FORDS := ["vau_dourado_da_nascente", "vau_dourado_do_meio", "vau_dourado_da_clareira", "vau_dourado_do_sul"]
const DIRS4 := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
## 0.9.0 (data/world/maps/overworld.tres antes da expansão): marcador -> [tipo, tile local]
const MARKERS_090 := {
	"spawn": [3, Vector2i(247, 473)],
	"crashed_plane": [5, Vector2i(239, 461)],
	"cave_small_entrance": [1, Vector2i(322, 409)],
	"cave_medium_entrance": [1, Vector2i(842, 402)],
	"cave_large_entrance": [1, Vector2i(412, 168)],
	"local_do_acidente": [0, Vector2i(250, 468)],
	"coracao_da_floresta": [0, Vector2i(425, 560)],
	"clareira_antiga": [0, Vector2i(118, 560)],
	"mirante_da_cordilheira": [0, Vector2i(868, 590)],
	"pico_gelado": [0, Vector2i(480, 52)],
	"planalto_rochoso": [0, Vector2i(712, 372)],
	"bosque_colorido": [0, Vector2i(625, 715)],
	"praia_do_sul": [0, Vector2i(300, 978)],
	"desfiladeiro_seco": [0, Vector2i(905, 885)],
	"lago_do_norte": [0, Vector2i(600, 235)],
	"lago_azul": [0, Vector2i(318, 300)],
	"lago_da_clareira": [0, Vector2i(330, 545)],
	"lago_grande": [0, Vector2i(655, 565)],
	"lago_congelado": [0, Vector2i(205, 120)],
	"oasis": [0, Vector2i(800, 865)],
	"vau_norte": [0, Vector2i(575, 300)],
	"vau_do_meio": [0, Vector2i(530, 465)],
	"vau_do_sul": [0, Vector2i(492, 655)],
	"vau_da_costa": [0, Vector2i(438, 822)],
	"vau_do_bosque": [0, Vector2i(228, 390)],
	"vau_oeste": [0, Vector2i(106, 452)],
	"vau_da_cordilheira": [0, Vector2i(760, 489)],
	"vau_do_lago": [0, Vector2i(585, 545)],
	"slime_1": [4, Vector2i(292, 508)],
	"slime_2": [4, Vector2i(196, 438)],
	"slime_3": [4, Vector2i(300, 424)],
	"slime_4": [4, Vector2i(186, 520)],
}
## 0.9.0: as 12 regiões com nome, na mesma ordem (a primeira da lista vence em region_at)
const REGIONS_090 := [
	["local_do_acidente", Rect2i(222, 446, 60, 46)],
	["terras_geladas", Rect2i(0, 0, 1024, 150)],
	["montanhas_do_norte", Rect2i(300, 140, 400, 90)],
	["cordilheira_leste", Rect2i(820, 150, 204, 650)],
	["pinheiral", Rect2i(0, 150, 820, 190)],
	["planalto_rochoso", Rect2i(640, 330, 180, 110)],
	["bosque_colorido", Rect2i(585, 680, 80, 70)],
	["floresta_do_oeste", Rect2i(0, 340, 400, 360)],
	["planicies_centrais", Rect2i(400, 340, 420, 340)],
	["costa_tropical", Rect2i(0, 700, 380, 324)],
	["terras_secas", Rect2i(560, 760, 464, 264)],
	["vale_do_rio", Rect2i(380, 680, 180, 344)],
]


func _img_sha(res: Resource, rect: Rect2i, fmt: int) -> String:
	var img: Image = (res as Image) if res is Image else (res as Texture2D).get_image()
	img = img.duplicate() as Image
	if img.is_compressed():
		img.decompress()
	var part: Image = img.get_region(rect)
	if part.get_format() != fmt:
		part.convert(fmt)
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	hc.update(part.get_data())
	return hc.finish().hex_encode()


func _img_size(res: Resource) -> Vector2i:
	if res is Image:
		return (res as Image).get_size()
	return (res as Texture2D).get_size()


## Resumo (sha256) do plano de objetos e decoração dos chunks de `area` (tiles globais, múltiplos do chunk).
func _plan_digest(s: RefCounted, area: Rect2i) -> Dictionary:
	var tables: Dictionary = ObjectScatter.make_tables(s)
	var n: int = int(world.config.chunk_tiles)
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	var n_obj: int = 0
	var n_dec: int = 0
	for cy in range(area.position.y / n, area.end.y / n):
		for cx in range(area.position.x / n, area.end.x / n):
			var origin := Vector2i(cx, cy) * n
			var block: PackedByteArray = s.call("terrain_block", origin - Vector2i.ONE, Vector2i(n + 2, n + 2))
			var plan: Dictionary = ObjectScatter.plan(s, origin, n, block, tables)
			var parts := PackedStringArray(["#%d,%d" % [cx, cy]])
			for o in plan["objects"]:
				var p: Vector2 = o["pos"]
				parts.append("%s|%s|%.2f,%.2f" % [o["id"], o["species"].get("resource_id"), p.x, p.y])
			for d in plan["decor"]:
				var t: Vector2i = d["tile"]
				var a: Vector2i = d["atlas"]
				parts.append("d%d,%d|%d,%d|%d" % [t.x, t.y, a.x, a.y, int(d["biome"])])
			n_obj += (plan["objects"] as Array).size()
			n_dec += (plan["decor"] as Array).size()
			hc.update(";".join(parts).to_utf8_buffer())
	return {"sha": hc.finish().hex_encode(), "objects": n_obj, "decor": n_dec}


## Fase "digest": só imprime o resumo do plano da área antiga (para gerar PLAN_090 com o mapa da 0.9.0).
func _phase_digest() -> void:
	await start_game()
	var dg: Dictionary = _plan_digest(src(), OLD_AREA)
	print("[DIGEST] mapa %s, plano da área antiga: %s objetos %d decoração %d chunks %d" % [str(src().get("bounds_tiles")),
			dg["sha"], dg["objects"], dg["decor"], (OLD_AREA.size.x / 16) * (OLD_AREA.size.y / 16)])
	for cave in CAVES_090.keys():
		var cs: RefCounted = world.call("get_map_source", cave)
		var cd: Dictionary = _plan_digest(cs, _chunk_area(cs.get("bounds_tiles")))
		print("[DIGEST] %s: %s objetos %d decoração %d" % [cave, cd["sha"], cd["objects"], cd["decor"]])
	await finish()


## Retângulo de tiles arredondado para fora até chunks inteiros.
func _chunk_area(r: Rect2i) -> Rect2i:
	var n: int = int(world.config.chunk_tiles)
	var p0 := Vector2i(floori(float(r.position.x) / n), floori(float(r.position.y) / n)) * n
	var p1 := Vector2i(ceili(float(r.end.x) / n), ceili(float(r.end.y) / n)) * n
	return Rect2i(p0, p1 - p0)


## Terreno de todo o mapa num só bloco (índices), começando em bounds.position.
func _all_terrain(s: RefCounted) -> PackedByteArray:
	var b: Rect2i = s.get("bounds_tiles")
	return s.call("terrain_block", b.position, b.size)


## Inundação a pé (4 vizinhos) no mapa inteiro: 1 = alcançável. Usa o terreno e os tiles dos landmarks.
func _walk_flood(s: RefCounted, ter: PackedByteArray, start: Vector2i) -> PackedByteArray:
	var b: Rect2i = s.get("bounds_tiles")
	var w: int = b.size.x
	var h: int = b.size.y
	var blocked := PackedByteArray()
	blocked.resize(s.get("terrains").size())
	for i in blocked.size():
		blocked[i] = 1 if bool(s.call("terrain_blocks", i)) else 0
	var lm: Dictionary = s.get("landmark_blocked")
	var seen := PackedByteArray()
	seen.resize(w * h)
	var q := PackedInt32Array()
	q.resize(w * h)
	var s0: Vector2i = start - b.position
	var i0: int = s0.y * w + s0.x
	if blocked[ter[i0]] == 1:
		return seen
	seen[i0] = 1
	q[0] = i0
	var head: int = 0
	var tail: int = 1
	while head < tail:
		var i: int = q[head]
		head += 1
		var x: int = i % w
		var y: int = i / w
		for d in 4:
			var nx: int = x + (1 if d == 0 else (-1 if d == 1 else 0))
			var ny: int = y + (1 if d == 2 else (-1 if d == 3 else 0))
			if nx < 0 or ny < 0 or nx >= w or ny >= h:
				continue
			var j: int = ny * w + nx
			if seen[j] == 1 or blocked[ter[j]] == 1:
				continue
			if not lm.is_empty() and lm.has(Vector2i(nx, ny) + b.position):
				continue
			seen[j] = 1
			q[tail] = j
			tail += 1
	return seen


func _tid(s: RefCounted, index: int) -> String:
	return str(s.get("terrains")[index].get("terrain_id"))


func _feet_of(tile: Vector2i) -> Vector2:
	return world.call("_cell_to_feet", tile)


## Tile livre (não bloqueado) mais perto de `t` (anéis até r), ou `t`.
func _free_near(s: RefCounted, t: Vector2i, r: int) -> Vector2i:
	for k in range(0, r + 1):
		for dy in range(-k, k + 1):
			for dx in range(-k, k + 1):
				if maxi(absi(dx), absi(dy)) == k and not bool(s.call("is_tile_blocked", t + Vector2i(dx, dy))):
					return t + Vector2i(dx, dy)
	return t


## Chunk carregado com o tile: {"node", "decor_layer", ...} ou {}.
func _chunk_rec(tile: Vector2i) -> Dictionary:
	var c: Vector2i = cm().call("chunk_of_tile", tile)
	var recs: Dictionary = cm().get("_chunks")
	return recs.get(c, {})


## Alguma camada de chão do chunk usa a fonte `source_id` do tileset?
func _chunk_uses_source(rec: Dictionary, source_id: int) -> bool:
	var node: Node = rec.get("node")
	if node == null or source_id < 0:
		return false
	for l in node.get_children():
		if l is TileMapLayer:
			for c in (l as TileMapLayer).get_used_cells():
				if (l as TileMapLayer).get_cell_source_id(c) == source_id:
					return true
	return false


## A colisão do chunk cobre o centro do tile? 0.10.1: a água funda fica no corpo "WaterCollision" (camada 8), os
## paredões no "Collision" (camada 1); os dois contam como colisão do terreno.
func _collision_covers(rec: Dictionary, tile: Vector2i) -> bool:
	var node: Node = rec.get("node")
	if node == null:
		return false
	for body_name in ["Collision", "WaterCollision"]:
		if not node.has_node(body_name):
			continue
		var body: Node2D = node.get_node(body_name)
		var p: Vector2 = Vector2(tile * TILE) + Vector2(TILE, TILE) * 0.5 - body.position
		for sh in body.get_children():
			var cs: CollisionShape2D = sh
			var r := Rect2(cs.position - (cs.shape as RectangleShape2D).size * 0.5, (cs.shape as RectangleShape2D).size)
			if r.has_point(p):
				return true
	return false


func _phase_map010() -> void:
	await start_game()
	var s: RefCounted = src()
	var d: Resource = s.get("def")
	var t_start: int = Time.get_ticks_msec()
	# ------------------------------------------------ A: o mapa da 0.9.0 continua igual
	# arquivos dos mapas sem sub-recurso repetido (a ferramenta da expansão já repetiu um bloco ao rodar de novo)
	var dup_ids: Array = []
	for mp in ["overworld", "cave_small", "cave_medium", "cave_large"]:
		var seen: Dictionary = {}
		for line in FileAccess.get_file_as_string("res://data/world/maps/%s.tres" % mp).split("\n"):
			if line.begins_with("[sub_resource ") or line.begins_with("[ext_resource "):
				var sid: String = line.get_slice(" id=\"", 1).get_slice("\"", 0)
				if seen.has(sid):
					dup_ids.append("%s:%s" % [mp, sid])
				seen[sid] = true
	check("A mapa: arquivos dos mapas sem bloco repetido", dup_ids.is_empty(), str(dup_ids))
	check("A mapa: mesmo map_id, semente e deslocamento", str(d.get("map_id")) == "overworld" and int(d.get("map_seed")) == 9090
			and d.get("world_offset") == Vector2i(0, 128), "%s %d %s" % [d.get("map_id"), d.get("map_seed"), d.get("world_offset")])
	check("A mapa: as coordenadas antigas não mudaram (a faixa nova fica à esquerda: origin_pixel (256, 0))",
			d.get("origin_pixel") == Vector2i(256, 0) and s.call("local_of", Vector2i(0, 128)) == Vector2i.ZERO,
			str(d.get("origin_pixel")))
	check("A mapa: nascimento no mesmo tile (247, 473)", d.get("spawn_tile") == Vector2i(247, 473), str(d.get("spawn_tile")))
	for key in ["terrain", "biome", "density"]:
		var res: Resource = d.get(key + "_image")
		var fmt: int = Image.FORMAT_L8 if key == "density" else Image.FORMAT_RGB8
		var sha: String = _img_sha(res, OLD_PIXELS, fmt)
		check("A mapa: pixels da área antiga de %s idênticos aos da 0.9.0 (sha256)" % key, sha == str(SHA_090[key]),
				sha.substr(0, 16))
	var moved: Array = []
	var missing: Array = []
	for mid in MARKERS_090.keys():
		var mk: Resource = s.call("find_marker", mid)
		if mk == null:
			missing.append(mid)
		elif int(mk.get("kind")) != int(MARKERS_090[mid][0]) or mk.get("tile") != MARKERS_090[mid][1]:
			moved.append("%s %s" % [mid, mk.get("tile")])
	check("A mapa: os 32 marcadores da 0.9.0 continuam (mesmo tipo e tile)", missing.is_empty() and moved.is_empty(),
			"faltando %s, mudados %s" % [str(missing), str(moved)])
	var regs: Array = s.get("_region_list")
	var reg_bad: Array = []
	for i in REGIONS_090.size():
		var r: Resource = regs[i] if i < regs.size() else null
		if r == null or str(r.get("region_id")) != str(REGIONS_090[i][0]) or r.get("rect") != REGIONS_090[i][1]:
			reg_bad.append(str(REGIONS_090[i][0]))
	check("A mapa: as 12 regiões da 0.9.0 continuam iguais e na frente da lista", reg_bad.is_empty(), str(reg_bad))
	var t0: int = Time.get_ticks_msec()
	var dg: Dictionary = _plan_digest(s, OLD_AREA)
	check("A mapa: plano de objetos e decoração da área antiga idêntico ao do mapa da 0.9.0 (4096 chunks)",
			str(dg["sha"]) == PLAN_090 and int(dg["objects"]) == PLAN_090_COUNTS.x and int(dg["decor"]) == PLAN_090_COUNTS.y,
			"%s: %d objetos, %d decorações (%d ms)" % [str(dg["sha"]).substr(0, 16), dg["objects"], dg["decor"], Time.get_ticks_msec() - t0])
	# ------------------------------------------------ B: expansão
	var b: Rect2i = s.get("bounds_tiles")
	check("B expansão: mapa 1280x1024 tiles, a faixa nova a oeste (x -256 a -1)", b == NEW_BOUNDS, str(b))
	var new_tiles: int = (b.size.x * b.size.y) - OLD_AREA.size.x * OLD_AREA.size.y
	check("B expansão: %d tiles novos (pedido: 256 ou mais; bioma novo 200x200 ou mais)" % new_tiles, new_tiles >= 256 * 1024)
	for key in ["terrain", "biome", "density"]:
		check("B expansão: imagem de %s com 1280x1024" % key, _img_size(d.get(key + "_image")) == Vector2i(1280, 1024))
	var ter: PackedByteArray = _all_terrain(s)
	var w: int = b.size.x
	# cores: todo pixel de terreno e de bioma é uma cor da paleta (nada de cor "parecida")
	var tbc: Dictionary = s.get("_terrain_by_color")
	var bbc: Dictionary = s.get("_biome_by_color")
	var off_t: int = 0
	var off_b: int = 0
	for pair in [["terrain_image", tbc], ["biome_image", bbc]]:
		var img: Image = d.get(pair[0])
		img = img.duplicate() as Image
		if img.get_format() != Image.FORMAT_RGB8:
			img.convert(Image.FORMAT_RGB8)
		var data: PackedByteArray = img.get_data()
		var table: Dictionary = pair[1]
		var bad: int = 0
		var i: int = 0
		while i < data.size():
			if not table.has((data[i] << 16) | (data[i + 1] << 8) | data[i + 2]):
				bad += 1
			i += 3
		if pair[0] == "terrain_image":
			off_t = bad
		else:
			off_b = bad
	check("B expansão: todo pixel de terreno é uma cor de terreno conhecida", off_t == 0, "%d fora da paleta" % off_t)
	check("B expansão: todo pixel de bioma é uma cor de bioma conhecida", off_b == 0, "%d fora da paleta" % off_b)
	# emenda: a coluna x=-1 continua a coluna x=0 (terra com terra, água com água, sem parede na borda antiga)
	var seam_bad: Array = []
	var seam_land: int = 0
	for y in range(b.position.y, b.end.y):
		var tw: int = ter[(y - b.position.y) * w + (-1 - b.position.x)]
		var te: int = ter[(y - b.position.y) * w + (0 - b.position.x)]
		var w_water: bool = int(s.call("terrain_water_depth", tw)) > 0
		var e_water: bool = int(s.call("terrain_water_depth", te)) > 0
		if w_water != e_water:
			seam_bad.append(y)
		if not e_water:
			seam_land += 1
			if bool(s.call("terrain_blocks", tw)):
				seam_bad.append(y)
	check("B expansão: emenda na borda antiga sem degrau (x=-1 continua x=0 em todas as 1024 linhas)",
			seam_bad.is_empty() and seam_land >= 60, "%d linhas de terra na emenda, problemas em %s" % [seam_land, str(seam_bad.slice(0, 5))])
	# a pé: do nascimento até o bosque, o istmo, a nascente e a costa oeste
	t0 = Time.get_ticks_msec()
	var reach: PackedByteArray = _walk_flood(s, ter, s.call("spawn_tile_world"))
	var n_reach: int = reach.count(1)
	var new_reach: int = 0
	for y in b.size.y:
		for x in 256:
			new_reach += reach[y * w + x]
	print("    a pé a partir do nascimento: %d tiles (%d na faixa nova) em %d ms" % [n_reach, new_reach, Time.get_ticks_msec() - t0])
	check("B expansão: a faixa nova é alcançável a pé a partir do nascimento (pela terra, sem buraco)", new_reach > 100000,
			"%d tiles" % new_reach)
	for mid in ["bosque_das_cerejeiras", "istmo_do_oeste", "nascente_dourada"] + GOLDEN_FORDS:
		var mk: Resource = s.call("find_marker", mid)
		if not check("B expansão: marcador novo %s existe" % mid, mk != null):
			continue
		var t: Vector2i = s.call("marker_world_tile", mk)
		var ok: bool = false
		for dy in range(-6, 7):
			for dx in range(-6, 7):
				var u: Vector2i = t + Vector2i(dx, dy) - b.position
				if u.x >= 0 and u.y >= 0 and u.x < w and u.y < b.size.y and reach[u.y * w + u.x] == 1:
					ok = true
		check("B expansão: %s alcançável a pé (até 6 tiles)" % mid, ok, str(t))
	var reg_new: Resource = s.call("region_at", Vector2i(-127, 650))
	check("B expansão: região nova no bosque", reg_new != null and str(reg_new.get("region_id")) == "bosque_das_cerejeiras",
			str(reg_new.get("region_id")) if reg_new != null else "nenhuma")
	var reg_old: Resource = s.call("region_at", s.call("spawn_tile_world"))
	check("B expansão: região do nascimento continua a mesma", reg_old != null and str(reg_old.get("region_id")) == "local_do_acidente")
	# ------------------------------------------------ C: Bosque das Cerejeiras
	var cfg: Resource = world.get("config")
	var grove: Resource = null
	var gi: int = int(s.get("biome_index").get("pink_blossom_grove", -1))
	if gi >= 0:
		grove = s.call("biome_def", gi)
	check("C bosque: bioma pink_blossom_grove no mundo", grove != null)
	var pg: int = int(s.get("terrain_index").get("pink_grass", -1))
	var road: int = int(s.get("terrain_index").get("pink_dirt_path", -1))
	var pgd: Resource = s.call("terrain_def", pg) if pg >= 0 else null
	var rdd: Resource = s.call("terrain_def", road) if road >= 0 else null
	check("C bosque: grama rosa com bordas (16 cantos) e 6 variações cheias da sua folha", pgd != null and pgd.get("edge_texture") != null
			and not bool(pgd.get("edge_placeholder")) and not bool(pgd.get("full_placeholder")) and _distinct(pgd.get("full_tiles")) >= 6,
			"%d variações" % (_distinct(pgd.get("full_tiles")) if pgd != null else 0))
	check("C bosque: estrada de terra rosa é estrada (nada nasce nela) e fica embaixo da grama (a grama desenha a borda)",
			rdd != null and bool(rdd.get("is_road")) and bool(rdd.call("is_path_like")) and int(rdd.get("priority")) < int(pgd.get("priority")))
	check("C bosque: arquivos da sua folha (não placeholder)", pgd != null and str(pgd.get("full_texture").resource_path).begins_with("res://assets/world/user_biomes/pink_blossom/")
			and str(rdd.get("full_texture").resource_path).begins_with("res://assets/world/user_biomes/pink_blossom/"))
	var bimg: Image = (d.get("biome_image") as Image).duplicate() as Image
	if bimg.get_format() != Image.FORMAT_RGB8:
		bimg.convert(Image.FORMAT_RGB8)
	var gc: Color = grove.get("map_color") if grove != null else Color.BLACK
	var gkey: int = (gc.r8 << 16) | (gc.g8 << 8) | gc.b8
	var bdata: PackedByteArray = bimg.get_data()
	var g_n: int = 0
	var g0 := Vector2i(99999, 99999)
	var g1 := Vector2i(-99999, -99999)
	for y in bimg.get_height():
		for x in bimg.get_width():
			var i: int = (y * bimg.get_width() + x) * 3
			if ((bdata[i] << 16) | (bdata[i + 1] << 8) | bdata[i + 2]) == gkey:
				g_n += 1
				g0 = Vector2i(mini(g0.x, x), mini(g0.y, y))
				g1 = Vector2i(maxi(g1.x, x), maxi(g1.y, y))
	var gsize: Vector2i = g1 - g0 + Vector2i.ONE
	check("C bosque: %d tiles, caixa %dx%d (pedido: 200x200 ou mais)" % [g_n, gsize.x, gsize.y], g_n >= 40000 and gsize.x >= 200 and gsize.y >= 200)
	check("C bosque: fica só na faixa nova (nada do mapa antigo virou bosque)", g1.x < 256, "pixel x máx %d" % g1.x)
	# estradas: os 14 encaixes de borda aparecem (retas, curvas por fora e por dentro, pontas), rede ligada pelos vaus
	var masks: Dictionary = {}
	var n_road: int = 0
	var gs_i: int = int(s.get("terrain_index").get("golden_shallow_water", -1))
	for y in range(0, b.size.y - 1):
		for x in range(0, 255):
			var a: int = ter[y * w + x]
			var bb: int = ter[y * w + x + 1]
			var c: int = ter[(y + 1) * w + x]
			var dd: int = ter[(y + 1) * w + x + 1]
			if a == road:
				n_road += 1
			var all_in: bool = true
			var m: int = 0
			var k: int = 0
			for t in [a, bb, c, dd]:
				if t == pg:
					m |= 1 << k
				elif t != road:
					all_in = false
				k += 1
			if all_in and m != 0 and m != 15:
				masks[m] = int(masks.get(m, 0)) + 1
	check("C bosque: %d tiles de estrada rosa" % n_road, n_road >= 2000)
	# 12 encaixes: 4 retas (3, 5, 10, 12), 4 curvas por fora (1, 2, 4, 8) e 4 por dentro (7, 11, 13, 14); os 2 em
	# diagonal (6, 9) só aparecem quando duas estradas se encostam pela ponta, o que o desenho das estradas evita
	var need: Array = [1, 2, 3, 4, 5, 7, 8, 10, 11, 12, 13, 14]
	var lacking: Array = need.filter(func(m): return not masks.has(m))
	check("C bosque: bordas da estrada com os 12 encaixes de retas, curvas por fora e cantos por dentro", lacking.is_empty(),
			"faltam %s; presentes %s" % [str(lacking), str(masks)])
	var net_comps: Array = _components(ter, w, b.size.y, 256, [road, gs_i])
	check("C bosque: rede de estradas ligada (uma só, atravessando o rio pelos vaus)", net_comps.size() == 1, str(net_comps))
	var junctions: Array = _junctions(ter, w, b.size.y, road, gs_i)
	check("C bosque: estradas com cruzamentos e ramificações (3+ pontos com 3 ou mais saídas)", junctions.size() >= 3,
			"%d: %s" % [junctions.size(), str(junctions.slice(0, 6))])
	# objetos: espécies rosas só no bosque e na grama rosa; nada na estrada nem encostado nela
	t0 = Time.get_ticks_msec()
	var objs: Array = plan_all(s)
	var pink_counts: Dictionary = {}
	var pink_bad: Array = []
	var on_road: Array = []
	var grove_species: Dictionary = {}
	for o in objs:
		var od: Dictionary = o
		var rid: String = str(od["species"].get("resource_id"))
		var tile: Vector2i = od["tile"]
		var bt: Resource = s.call("biome_def", int(s.call("biome_at", tile)))
		var tt: String = _tid(s, int(s.call("terrain_at", tile)))
		if str(bt.get("biome_id")) == "pink_blossom_grove":
			grove_species[rid] = int(grove_species.get(rid, 0)) + 1
		if PINK_SPECIES.has(rid):
			pink_counts[rid] = int(pink_counts.get(rid, 0)) + 1
			if str(bt.get("biome_id")) != "pink_blossom_grove" or tt != "pink_grass":
				pink_bad.append("%s %s" % [rid, tile])
		for dy in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				var nb: int = int(s.call("terrain_at", tile + Vector2i(dx, dy)))
				if nb == road:
					on_road.append("%s %s" % [rid, tile])
	print("    espécies no bosque: ", grove_species, " (plano em %d ms)" % (Time.get_ticks_msec() - t0))
	for rid in PINK_SPECIES:
		check("C bosque: %s nasce no bosque" % rid, int(pink_counts.get(rid, 0)) > 0, "%d" % int(pink_counts.get(rid, 0)))
	check("C bosque: espécies rosas só no bosque e na grama rosa", pink_bad.is_empty(), str(pink_bad.slice(0, 4)))
	check("C bosque: nenhuma árvore ou pedra na estrada nem encostada nela", on_road.is_empty(), str(on_road.slice(0, 4)))
	check("C bosque: cerejeiras e glicínias também moram no bosque", int(grove_species.get("cerejeira", 0)) > 0
			and int(grove_species.get("glicinia", 0)) + int(grove_species.get("glicinia_lilas", 0)) > 0)
	var cherry_out: int = 0
	for o in objs:
		if BLOSSOM.has(str(o["species"].get("resource_id"))) and _tid(s, int(s.call("terrain_at", o["tile"]))) != "pink_grass":
			cherry_out += 1
	check("C bosque: cerejeira só na grama rosa", cherry_out == 0, "%d fora" % cherry_out)
	# decoração do bosque: atlas próprio, peças de 1x1, 2x1 e 2x2, nunca na estrada, sem física
	var tiles: RefCounted = cm().get("tiles")
	var ts: TileSet = tiles.get("tileset")
	var gsrc: int = int(tiles.call("decor_source_for", grove))
	check("C bosque: decoração com atlas próprio (a sua folha), separada da decoração antiga",
			gsrc >= 0 and gsrc != int(tiles.get("decor_source")) and grove.get("decor_texture") != null
			and str(grove.get("decor_texture").resource_path).begins_with("res://assets/world/user_biomes/pink_blossom/"))
	var atlas: TileSetAtlasSource = ts.get_source(gsrc) if gsrc >= 0 else null
	var size_bad: Array = []
	var sizes: Dictionary = {}
	for a in grove.get("decor_tiles"):
		var want: Vector2i = grove.call("decor_size", a)
		sizes[want] = true
		if atlas == null or not atlas.has_tile(a) or atlas.get_tile_size_in_atlas(a) != want:
			size_bad.append(str(a))
	check("C bosque: %d decorações, tamanhos 1x1/2x1/2x2 certos no atlas" % (grove.get("decor_tiles") as Array).size(),
			size_bad.is_empty() and sizes.size() == 3, str(size_bad))
	check("C bosque: decoração sem física (o tileset do chão não tem camada de colisão)", ts.get_physics_layers_count() == 0,
			"%d camadas" % ts.get_physics_layers_count())
	# ------------------------------------------------ D: rio dourado
	var gd_i: int = int(s.get("terrain_index").get("golden_deep_water", -1))
	var gdd: Resource = s.call("terrain_def", gd_i) if gd_i >= 0 else null
	var gsd: Resource = s.call("terrain_def", gs_i) if gs_i >= 0 else null
	check("D rio: água dourada funda bloqueia (profundidade 2), rasa passa (1), animadas (4 quadros)",
			gdd != null and gsd != null and bool(gdd.get("blocks_movement")) and int(gdd.get("water_depth")) == 2
			and not bool(gsd.get("blocks_movement")) and int(gsd.get("water_depth")) == 1
			and int(gdd.get("animation_frames")) == 4 and int(gsd.get("animation_frames")) == 4)
	check("D rio: arquivos próprios (a água azul não foi trocada)", gdd != null and str(gdd.get("full_texture").resource_path).ends_with("golden_deep_water.png")
			and str(gsd.get("full_texture").resource_path).ends_with("golden_shallow_water.png"))
	for path in BLUE_WATER_SHA.keys():
		check("D rio: %s igual ao da 0.9.0 (sha256)" % path.get_file(), FileAccess.get_sha256(path) == str(BLUE_WATER_SHA[path]))
	var bd_i: int = int(s.get("terrain_index").get("deep_water", -1))
	var bs_i: int = int(s.get("terrain_index").get("shallow_water", -1))
	var rules: Dictionary = {}
	var mouth: int = 0
	var gy0: int = 99999
	var gy1: int = -99999
	var n_gd: int = 0
	var n_gs: int = 0
	for y in range(1, b.size.y - 1):
		for x in range(1, w - 1):
			var t: int = ter[y * w + x]
			if t != gd_i and t != gs_i:
				continue
			if t == gd_i:
				n_gd += 1
			else:
				n_gs += 1
			gy0 = mini(gy0, y)
			gy1 = maxi(gy1, y)
			for dy in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					var nb: int = ter[(y + dy) * w + x + dx]
					if nb == bd_i:
						rules["dourada encosta em azul funda"] = Vector2i(x, y) + b.position
					if t == gd_i and nb == bs_i:
						rules["dourada funda encosta em azul"] = Vector2i(x, y) + b.position
					if t == gd_i and nb == road:
						rules["dourada funda encosta na estrada"] = Vector2i(x, y) + b.position
					if t == gd_i and nb != gd_i and nb != gs_i:
						rules["dourada funda encosta em terra (sem margem rasa)"] = Vector2i(x, y) + b.position
					if nb == bs_i and absi(dx) + absi(dy) == 1:
						mouth += 1
	check("D rio: %d tiles de água dourada funda e %d de rasa" % [n_gd, n_gs], n_gd > 500 and n_gs > 500)
	check("D rio: margens certas (funda sempre com margem rasa, sem encostar no azul nem na estrada)", rules.is_empty(), str(rules))
	check("D rio: tem foz (a água dourada rasa encontra a água azul rasa)", mouth > 0, "%d encontros" % mouth)
	check("D rio: atravessa o bosque de norte a sul (%d linhas)" % (gy1 - gy0 + 1), gy1 - gy0 + 1 >= 300)
	var widths: Dictionary = {}
	for y in range(gy0, gy1 + 1, 8):
		var cnt: int = 0
		for x in range(0, 256):
			if ter[y * w + x] == gd_i or ter[y * w + x] == gs_i:
				cnt += 1
		widths[cnt] = true
	check("D rio: largura variável (%d larguras diferentes)" % widths.size(), widths.size() >= 4)
	for mid in GOLDEN_FORDS:
		var mk: Resource = s.call("find_marker", mid)
		if mk == null:
			check("D rio: vau %s existe" % mid, false)
			continue
		var t: Vector2i = s.call("marker_world_tile", mk)
		var cross: String = _ford_cross(s, t, gd_i, gs_i)
		check("D rio: %s atravessa de margem a margem a pé (água rasa)" % mid, cross.begins_with("ok"), cross)
	# ------------------------------------------------ B/C/D no jogo: chunks carregados, chão pintado, colisão
	var cerej: Resource = s.call("find_marker", "bosque_das_cerejeiras")
	var spots: Array = [
		["istmo", s.call("marker_world_tile", s.call("find_marker", "istmo_do_oeste"))],
		["bosque", s.call("marker_world_tile", cerej)],
		["vau", s.call("marker_world_tile", s.call("find_marker", "vau_dourado_do_meio"))],
		["costa oeste", _west_coast(s, ter, 650)],
	]
	for sp in spots:
		var label: String = sp[0]
		var tile: Vector2i = _free_near(s, sp[1], 8)
		var feet: Vector2 = _feet_of(tile)
		var loaded: bool = await go_to(feet)
		var rec: Dictionary = _chunk_rec(tile)
		var painted: int = 0
		if rec.has("node"):
			for l in (rec["node"] as Node).get_children():
				if l is TileMapLayer:
					painted += (l as TileMapLayer).get_used_cells().size()
		check("B jogo (%s %s): chunk carregado e chão pintado" % [label, tile], loaded and painted > 0, "%d células" % painted)
		check("B jogo (%s): chave do save com x negativo" % label,
				str(ws().call("storage_key_for", "overworld", feet)).contains("r_-"), str(ws().call("storage_key_for", "overworld", feet)))
		if label == "bosque":
			check("C jogo: grama rosa pintada com a sua folha", _chunk_uses_source(rec, int(tiles.get("full_source")[pg]))
					or _chunk_uses_source(rec, int(tiles.get("edge_source")[pg])))
			var dec_ok: bool = false
			var dec_phys: int = 0
			for c in cm().call("loaded_chunks"):
				var r2: Dictionary = cm().get("_chunks")[c]
				var cn: Node = r2.get("node")
				var dl: TileMapLayer = cn.get_node_or_null("Decor") if cn != null else null
				if dl == null:
					continue
				if dl.collision_enabled:
					dec_phys += 1
				for cell in dl.get_used_cells():
					if dl.get_cell_source_id(cell) == gsrc:
						dec_ok = true
						break
			check("C jogo: decoração rosa nos chunks do bosque", dec_ok)
			check("C jogo: camadas de decoração sem colisão", dec_phys == 0, "%d com colisão" % dec_phys)
			var pr: Node = null
			for o in objs:
				if str(o["species"].get("resource_id")).begins_with("rocha_rosa") and (o["pos"] as Vector2).distance_to(feet) < 20 * TILE:
					pr = node_by_id(str(o["id"]))
					if pr != null:
						break
			check("C jogo: pedra rosa minerável montada como recurso (picareta, pedra)", pr != null and int(pr.get("data").get("required_tool")) == 2
					and str(pr.get("data").get("reward_table").get("entries")[0].get("item_id")) == "stone")
		if label == "vau":
			check("D jogo: água dourada pintada", _chunk_uses_source(rec, int(tiles.get("full_source")[gs_i]))
					or _chunk_uses_source(rec, int(tiles.get("full_source")[gd_i])))
			var deep_t := Vector2i(999999, 0)
			for r in range(1, 20):
				for dy in range(-r, r + 1):
					for dx in range(-r, r + 1):
						if deep_t.x == 999999 and int(s.call("terrain_at", tile + Vector2i(dx, dy))) == gd_i:
							deep_t = tile + Vector2i(dx, dy)
			var rec2: Dictionary = _chunk_rec(deep_t)
			check("D jogo: água dourada funda tem colisão no chunk %s" % deep_t, deep_t.x != 999999 and bool(s.call("is_tile_blocked", deep_t))
					and _collision_covers(rec2, deep_t))
			check("D jogo: o vau não tem colisão (dá para ficar em pé nele)", not _collision_covers(rec, tile) and not bool(s.call("is_tile_blocked", tile)))
	print("    fase map010 em %d ms" % (Time.get_ticks_msec() - t_start))
	await finish()


func _distinct(arr: Variant) -> int:
	var seen: Dictionary = {}
	for v in arr:
		seen[v] = true
	return seen.size()


## Componentes (4 vizinhos) dos tiles com terreno em `kinds`, só nas colunas 0..cols-1 do bloco. Devolve os tamanhos.
func _components(ter: PackedByteArray, w: int, h: int, cols: int, kinds: Array) -> Array:
	var seen := PackedByteArray()
	seen.resize(w * h)
	var sizes: Array = []
	var q := PackedInt32Array()
	q.resize(w * h)
	for y in h:
		for x in cols:
			var i0: int = y * w + x
			if seen[i0] == 1 or not kinds.has(int(ter[i0])):
				continue
			seen[i0] = 1
			q[0] = i0
			var head: int = 0
			var tail: int = 1
			while head < tail:
				var i: int = q[head]
				head += 1
				var cx: int = i % w
				var cy: int = i / w
				for dd in DIRS4:
					var nx: int = cx + dd.x
					var ny: int = cy + dd.y
					if nx < 0 or ny < 0 or nx >= cols or ny >= h:
						continue
					var j: int = ny * w + nx
					if seen[j] == 0 and kinds.has(int(ter[j])):
						seen[j] = 1
						q[tail] = j
						tail += 1
			sizes.append(tail)
	return sizes


## Pontos da estrada com 3 ou mais saídas: no círculo de raio 6 em volta do tile, a estrada (ou o vau) aparece em 3+
## trechos separados. Pontos a menos de 10 tiles uns dos outros contam uma vez. Devolve os tiles (globais).
func _junctions(ter: PackedByteArray, w: int, h: int, road: int, ford: int) -> Array:
	var ring: Array = []
	for i in 96:
		var a: float = TAU * i / 96.0
		ring.append(Vector2i(roundi(6.0 * cos(a)), roundi(6.0 * sin(a))))
	var out: Array = []
	for y in range(6, h - 6):
		for x in range(6, 250):
			if ter[y * w + x] != road:
				continue
			var arcs: int = 0
			var prev: bool = false
			var first: bool = false
			for k in 96:
				var o: Vector2i = ring[k]
				var t: int = ter[(y + o.y) * w + x + o.x]
				var on: bool = t == road or t == ford
				if k == 0:
					first = on
				elif on and not prev:
					arcs += 1
				prev = on
			if first and not prev:
				arcs += 1
			if arcs < 3:
				continue
			var p := Vector2i(x - 256, y + 128)
			var near: bool = false
			for q in out:
				if absi(q.x - p.x) <= 10 and absi(q.y - p.y) <= 10:
					near = true
					break
			if not near:
				out.append(p)
	return out


## Atravessa o rio na linha do vau, de oeste para leste: "ok ..." se toda a água dourada da linha é rasa e há terra
## livre dos dois lados (até 14 tiles do marcador).
func _ford_cross(s: RefCounted, t: Vector2i, gd_i: int, gs_i: int) -> String:
	for dy in range(-2, 3):
		var row: int = t.y + dy
		var x0: int = t.x
		while x0 > t.x - 14 and [gd_i, gs_i].has(int(s.call("terrain_at", Vector2i(x0, row)))):
			x0 -= 1
		var x1: int = t.x
		while x1 < t.x + 14 and [gd_i, gs_i].has(int(s.call("terrain_at", Vector2i(x1, row)))):
			x1 += 1
		if not [gd_i, gs_i].has(int(s.call("terrain_at", Vector2i(t.x, row)))):
			continue
		var all_free: bool = not bool(s.call("is_tile_blocked", Vector2i(x0, row))) and not bool(s.call("is_tile_blocked", Vector2i(x1, row)))
		for x in range(x0, x1 + 1):
			if bool(s.call("is_tile_blocked", Vector2i(x, row))):
				all_free = false
		if all_free and x1 - x0 >= 3:
			# o vau é atalho de verdade: perto dele, rio acima ou abaixo, a água é funda
			var deep_near: bool = false
			for yy in range(row - 16, row + 17):
				for xx in range(x0 - 4, x1 + 5):
					if int(s.call("terrain_at", Vector2i(xx, yy))) == gd_i:
						deep_near = true
			if not deep_near:
				return "sem água funda perto do vau (não é travessia)"
			return "ok linha %d, x %d a %d (%d tiles de água)" % [row, x0, x1, x1 - x0 - 1]
	return "nenhuma linha atravessável perto de %s" % str(t)


## Primeiro tile livre de terra vindo do oeste na linha global `gy`.
func _west_coast(s: RefCounted, ter: PackedByteArray, gy: int) -> Vector2i:
	var b: Rect2i = s.get("bounds_tiles")
	for x in range(b.position.x, 0):
		var t: int = ter[(gy - b.position.y) * b.size.x + (x - b.position.x)]
		if int(s.call("terrain_water_depth", t)) == 0 and not bool(s.call("terrain_blocks", t)):
			return Vector2i(x, gy)
	return Vector2i(-200, gy)


# ---------------------------------------------------------------- G: avião com as peças do dono do projeto

## As três cavernas da 0.9.0 (nada delas muda na 0.10.0): limites, semente, saída, início, imagem do terreno (sha256
## do arquivo) e o plano de objetos (resumo de _plan_digest, medido com os mapas da 0.9.0 e com os de agora: iguais).
const CAVES_JSON := "res://assets/world/user_caves/caves.json"
const CAVES_SRC := "res://assets/world/user_caves/source/1000057174.png"
const EXPECT_CAVES := "user://test_sandbox/expect_caves010.json"
const CAVES_090 := {
	"cave_small": {"bounds": Rect2i(800, 0, 40, 32), "seed": 101, "exit": Vector2i(20, 28), "spawn": Vector2i(20, 27),
			"entrance": "cave_small_entrance", "objects": 11,
			"plan": "b2e6523f4e5713cd087415809085475742e4ea295f2b8c43d1f36832c789e896",
			"terrain": "7ff19c06224e00ef4f040f5f20b8cd0b58b506f58942a72b5519010e6ab6fc26"},
	"cave_medium": {"bounds": Rect2i(896, 0, 64, 48), "seed": 202, "exit": Vector2i(32, 43), "spawn": Vector2i(32, 42),
			"entrance": "cave_medium_entrance", "objects": 28,
			"plan": "92149d4d502c51e947d66440dec90631d9eabd742eb1c057077214d037a946e5",
			"terrain": "d0bfe417888e698a6bda2dd7f3f0e65f442f38534a95335582956575ac324232"},
	"cave_large": {"bounds": Rect2i(992, 0, 96, 72), "seed": 303, "exit": Vector2i(48, 66), "spawn": Vector2i(48, 65),
			"entrance": "cave_large_entrance", "objects": 76,
			"plan": "adc066b4098a23b1bd3232680243274396616fb0db90a36243c82b59c4fe35a7",
			"terrain": "d58de941530cebccac0f16de1207067c6e9f1eb850be5fc81dcdd2fca8d2f990"},
}
const AIRCRAFT_JSON := "res://assets/world/user_aircraft/aircraft.json"
const AIRCRAFT_SRC := "res://assets/world/user_aircraft/source/1000057173.png"


func _phase_plane010() -> void:
	await start_game()
	var s: RefCounted = src()
	var mk: Resource = s.call("find_marker", "crashed_plane")
	var lm: Resource = mk.get("landmark") if mk != null else null
	check("G avião: marcador no mesmo tile da 0.9.0 (239, 461) e início no mesmo tile (247, 473)", mk != null
			and mk.get("tile") == Vector2i(239, 461) and s.get("def").get("spawn_tile") == Vector2i(247, 473))
	if lm == null:
		await finish()
		return
	check("G avião: arte definitiva (placeholder = false)", not bool(lm.get("placeholder")))
	var parts: Array = lm.get("parts")
	var old_art: Array = []
	var pieces_used: Dictionary = {}
	for p in parts:
		var path: String = str(p.get("texture").resource_path)
		if not path.begins_with("res://assets/world/user_aircraft/parts/"):
			old_art.append(path)
		pieces_used[path.get_file().get_basename()] = true
	check("G avião: todas as partes usam as suas peças (nada do avião provisório)", old_art.is_empty(), str(old_art.slice(0, 3)))
	check("G avião: %d partes montadas com %d peças diferentes da folha" % [parts.size(), pieces_used.size()],
			parts.size() >= 40 and pieces_used.size() >= 60)
	var m: Dictionary = read_json(AIRCRAFT_JSON)
	var mp: Dictionary = m.get("pieces", {})
	var no_reason: Array = []
	for name in mp.keys():
		var e: Dictionary = mp[name]
		if (e.get("used_by", []) as Array).is_empty() and str(e.get("unused_reason", "")) == "":
			no_reason.append(name)
		if pieces_used.has(name) != not (e.get("used_by", []) as Array).is_empty():
			no_reason.append(name + " (manifesto diferente da montagem)")
	check("G avião: %d peças no manifesto, cada uma usada ou com o motivo de não ser" % mp.size(), mp.size() >= 70 and no_reason.is_empty(),
			str(no_reason))
	check("G avião: a ilustração completa é só referência (não vira parte)", (m.get("reference", {}) as Dictionary).has("rect")
			and not pieces_used.has("referencia"))
	# pixels: cada peça é a folha original recortada, mesmo tamanho, mesmas cores (transparência binária)
	var sheet := Image.load_from_file(ProjectSettings.globalize_path(AIRCRAFT_SRC))
	var sheet_ok: bool = sheet != null and not sheet.is_empty()
	check("G avião: folha original guardada em source/ e legível", sheet_ok)
	var px_bad: Array = []
	if sheet_ok:
		sheet.convert(Image.FORMAT_RGBA8)
		var sd: PackedByteArray = sheet.get_data()
		var sw: int = sheet.get_width()
		for name in mp.keys():
			var e: Dictionary = mp[name]
			var r: Array = e["source_rect"]
			var tex: Texture2D = load("res://assets/world/user_aircraft/" + str(e["file"]))
			var img: Image = tex.get_image()
			img.convert(Image.FORMAT_RGBA8)
			if img.get_width() != int(r[2]) or img.get_height() != int(r[3]):
				px_bad.append("%s: tamanho %s, recorte %s" % [name, img.get_size(), r])
				continue
			var d: PackedByteArray = img.get_data()
			var opaque: int = 0
			var wrong: int = 0
			for y in img.get_height():
				for x in img.get_width():
					var i: int = (y * img.get_width() + x) * 4
					var a: int = d[i + 3]
					if a == 0:
						continue
					if a != 255:
						wrong += 1
						continue
					opaque += 1
					var j: int = ((int(r[1]) + y) * sw + int(r[0]) + x) * 4
					if sd[j + 3] < 128 or sd[j] != d[i] or sd[j + 1] != d[i + 1] or sd[j + 2] != d[i + 2]:
						wrong += 1
			if wrong > 0 or opaque != int(e["pixels"]):
				px_bad.append("%s: %d pixels diferentes, %d opacos (manifesto %d)" % [name, wrong, opaque, int(e["pixels"])])
	check("G avião: as %d peças têm os pixels da folha (sem redimensionar, sem filtro, alfa 0 ou 255)" % mp.size(),
			sheet_ok and px_bad.is_empty(), str(px_bad.slice(0, 3)))
	# colisão: por parte, do formato dela, nada de um retângulo gigante
	var solids: Array = lm.call("solid_rects")
	var vr: Rect2 = lm.call("visual_rect")
	var big: Array = []
	var area: float = 0.0
	for r in solids:
		var rr: Rect2 = r
		area += rr.get_area()
		if rr.size.x > 300 or rr.size.y > 80:
			big.append(str(rr))
	check("G avião: %d retângulos de colisão, nenhum gigante (até 300 x 80 px)" % solids.size(), solids.size() >= 15 and big.is_empty(),
			str(big))
	check("G avião: colisão cobre só %.0f%% da área do desenho (dá para andar perto e entre os destroços)" % (area * 100.0 / vr.get_area()),
			area < vr.get_area() * 0.2)
	var origin := Vector2(s.call("marker_world_tile", mk) * TILE)
	# nenhuma árvore ou pedra do mundo embaixo do avião
	var objs: Array = plan_all(s)
	var under: Array = []
	var lb: Dictionary = s.get("landmark_blocked")
	for o in objs:
		var pos: Vector2 = o["pos"]
		if pos.distance_to(origin + vr.get_center()) > vr.size.length():
			continue
		var fp: Rect2 = o["species"].get("footprint_rect")
		var wr := Rect2(pos + fp.position, fp.size)
		for r in solids:
			if Rect2(origin + (r as Rect2).position, (r as Rect2).size).intersects(wr):
				under.append("%s %s" % [o["species"].get("resource_id"), o["tile"]])
				break
		if lb.has(o["tile"]):
			under.append("%s no tile bloqueado %s" % [o["species"].get("resource_id"), o["tile"]])
	check("G avião: nenhuma árvore ou pedra do mundo embaixo das partes", under.is_empty(), str(under.slice(0, 4)))
	# no jogo
	var lp: Array = world.call("get_landmark_parts")
	check("G jogo: todas as partes montadas", lp.size() == parts.size(), "%d de %d" % [lp.size(), parts.size()])
	var flat_order: Array = []
	var floor_parent: Node = null
	for n in lp:
		if bool(n.get("part").get("flat")):
			floor_parent = n.get_parent()
	var sorted_ok: bool = true
	if floor_parent != null:
		var last: int = -999999
		for c in floor_parent.get_children():
			if c in lp and bool(c.get("part").get("flat")):
				var o2: int = int(c.get("part").get("draw_order"))
				if o2 < last:
					sorted_ok = false
				last = o2
				flat_order.append(o2)
	check("G jogo: partes deitadas na camada do chão na ordem de desenho (%d)" % flat_order.size(), sorted_ok and flat_order.size() > 20)
	await go_to(spawn_feet())
	await frames(5)
	var space: PhysicsDirectSpaceState2D = player.get_world_2d().direct_space_state
	var hit: int = 0
	for r in solids:
		var q := PhysicsPointQueryParameters2D.new()
		q.position = origin + (r as Rect2).get_center()
		q.collision_mask = 1
		for h in space.intersect_point(q):
			if lp.has((h["collider"] as Node).get_parent()):
				hit += 1
				break
	check("G jogo: cada retângulo de colisão tem corpo no jogo", hit == solids.size(), "%d/%d" % [hit, solids.size()])
	var spawn_tile: Vector2i = s.call("spawn_tile_world")
	var free_around: bool = true
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if lb.has(spawn_tile + Vector2i(dx, dy)):
				free_around = false
	check("G jogo: início livre (o tile e os 8 vizinhos fora da colisão do avião)", free_around and not bool(s.call("is_tile_blocked", spawn_tile)))
	# a quebra da fuselagem é uma passagem: do início até o outro lado do avião por dentro dela
	var north: Vector2i = _free_near(s, Vector2i(floori((origin.x + 340) / TILE), floori((origin.y + 8) / TILE)), 3)
	var path: PackedVector2Array = world.call("find_path", spawn_feet(), _feet_of(north))
	var plen: float = 0.0
	for i in range(1, path.size()):
		plen += path[i].distance_to(path[i - 1])
	check("G jogo: passagem pela quebra da fuselagem (do início ao outro lado em %.0f px; dar a volta passaria de 900)" % plen,
			path.size() > 1 and plen < 700.0)
	# transparência: atrás da cabine aberta ela fica transparente
	var cabin: Node = null
	for n in lp:
		if str(n.get("part").get("part_id")) == "fuselagem_cabine_aberta":
			cabin = n
	player.global_position = origin + Vector2(180, 270)
	player.velocity = Vector2.ZERO
	await seconds(0.5)   # a transparência é conferida de tempos em tempos (canopy_check_interval)
	var a_behind: float = cabin.get("sprite").modulate.a if cabin != null else 1.0
	player.global_position = spawn_feet()
	await seconds(0.5)
	var a_front: float = cabin.get("sprite").modulate.a if cabin != null else 0.0
	check("G jogo: a cabine fica transparente com o jogador atrás e volta com ele na frente", a_behind < 0.9 and a_front > 0.99,
			"%.2f / %.2f" % [a_behind, a_front])
	check("G jogo: nada do avião antigo montado", get_nodes_in_group("landmark_parts").all(
			func(n): return str(n.get("part").get("texture").resource_path).begins_with("res://assets/world/user_aircraft/")))
	await finish()


# ---------------------------------------------------------------- H: entradas e saídas das cavernas (0.10.0)

func _arrival_tile(mk: Resource, t: Vector2i) -> Vector2i:
	return t + (Vector2i(0, 1) if int(mk.get("kind")) == 1 else Vector2i(0, -1))


## Objetos planejados nos chunks em volta de um tile (raio em tiles).
func _plan_near(s: RefCounted, t: Vector2i, r: int) -> Array:
	var tables: Dictionary = ObjectScatter.make_tables(s)
	var n: int = int(world.config.chunk_tiles)
	var area: Rect2i = _chunk_area(Rect2i(t - Vector2i(r, r), Vector2i(r * 2 + 1, r * 2 + 1)))
	var out: Array = []
	for cy in range(area.position.y / n, area.end.y / n):
		for cx in range(area.position.x / n, area.end.x / n):
			var origin := Vector2i(cx, cy) * n
			var block: PackedByteArray = s.call("terrain_block", origin - Vector2i.ONE, Vector2i(n + 2, n + 2))
			out.append_array(ObjectScatter.plan(s, origin, n, block, tables)["objects"])
	return out


func _link_body_hits(link: Node, p: Vector2) -> bool:
	var q := PhysicsPointQueryParameters2D.new()
	q.position = p
	q.collision_mask = 1
	for h in player.get_world_2d().direct_space_state.intersect_point(q):
		if (h["collider"] as Node).get_parent() == link:
			return true
	return false


## Espera a viagem terminar no mapa `id`.
func _wait_map(id: String) -> bool:
	return await wait_until(func(): return _on_map(id), 10.0)


func _on_map(id: String) -> bool:
	return str(world.call("current_map_id")) == id and not bool(world.call("is_traveling"))


func _link_alpha(link: Node) -> float:
	var spr: Sprite2D = link.get("_sprite")
	return spr.modulate.a if spr != null else -1.0


func _phase_caves010() -> void:
	await start_game()
	var ov: RefCounted = src()
	# 1. nada das cavernas mudou
	for cave in CAVES_090.keys():
		var e: Dictionary = CAVES_090[cave]
		var cs: RefCounted = world.call("get_map_source", cave)
		var def: Resource = cs.get("def")
		var ex: Resource = cs.call("find_marker", "exit")
		check("H %s: tamanho, posição global, semente, saída e início iguais aos da 0.9.0" % cave,
				cs.get("bounds_tiles") == e["bounds"] and int(def.get("map_seed")) == int(e["seed"])
				and def.get("spawn_tile") == e["spawn"] and ex != null and ex.get("tile") == e["exit"]
				and int(ex.get("kind")) == 2 and str(ex.get("target_map_id")) == "overworld"
				and str(ex.get("target_marker_id")) == str(e["entrance"]) and (def.get("markers") as Array).size() == 1,
				"%s %s" % [str(cs.get("bounds_tiles")), str(ex.get("tile") if ex else null)])
		check("H %s: imagem do terreno igual à da 0.9.0 (layout interno)" % cave,
				FileAccess.get_sha256("res://data/world/maps/%s/terrain.png" % cave) == str(e["terrain"]))
		var cd: Dictionary = _plan_digest(cs, _chunk_area(e["bounds"]))
		check("H %s: mesmos recursos mineráveis e decoração da 0.9.0 (%d objetos, plano igual)" % [cave, int(cd["objects"])],
				str(cd["sha"]) == str(e["plan"]) and int(cd["objects"]) == int(e["objects"]), str(cd["sha"]))
	# 2. a arte certa em cada passagem
	var links: Array = []   # [mapa, marcador, imagem esperada]
	for cave in CAVES_090.keys():
		var ent: Resource = ov.call("find_marker", CAVES_090[cave]["entrance"])
		var bio: Resource = ov.call("biome_def", int(ov.call("biome_at", ov.call("marker_world_tile", ent))))
		var family: String = "rocha" if str(bio.get("biome_id")) == "mountains" else "raizes"
		links.append(["overworld", ent, family + "_escura", str(bio.get("biome_id"))])
		links.append([cave, (world.call("get_map_source", cave) as RefCounted).call("find_marker", "exit"),
				family + "_iluminada", str(bio.get("biome_id"))])
	for l in links:
		var mk: Resource = l[1]
		var v: Resource = mk.get("link_visual")
		var path: String = str(v.get("texture").resource_path) if v != null and v.get("texture") != null else ""
		check("H %s/%s (bioma %s): arte '%s' da sua folha, definitiva" % [l[0], mk.get("marker_id"), l[3], l[2]],
				path == "res://assets/world/user_caves/parts/%s.png" % l[2] and not bool(v.get("placeholder")), path)
	# 3. pixels: cada pixel da imagem reduzida é um dos pixels do bloco 3 x 3 da folha; opaco se o bloco for metade
	#    ou mais opaco; nada de alfa intermediário (sem filtro, sem cor nova)
	var m: Dictionary = read_json(CAVES_JSON)
	var k: int = int(m.get("reduction", 0))
	var sheet := Image.load_from_file(ProjectSettings.globalize_path(CAVES_SRC))
	var sheet_ok: bool = sheet != null and not sheet.is_empty() and k == 3
	check("H folha original guardada em source/ e legível; redução 1/%d" % k, sheet_ok)
	var images: Dictionary = m.get("images", {})
	var bad: Array = []
	if sheet_ok:
		sheet.convert(Image.FORMAT_RGBA8)
		var sd: PackedByteArray = sheet.get_data()
		var sw: int = sheet.get_width()
		for name in images.keys():
			var e: Dictionary = images[name]
			var r: Array = e["source_rect"]
			var img: Image = (load("res://assets/world/user_caves/" + str(e["file"])) as Texture2D).get_image()
			img.convert(Image.FORMAT_RGBA8)
			var want := Vector2i(ceili(float(r[2]) / k), ceili(float(r[3]) / k))
			if img.get_size() != want:
				bad.append("%s: tamanho %s, esperado %s" % [name, img.get_size(), want])
				continue
			var d: PackedByteArray = img.get_data()
			var w: int = img.get_width()
			var wrong: int = 0
			for y in img.get_height():
				for x in w:
					var i: int = (y * w + x) * 4
					var a: int = d[i + 3]
					var cnt: int = 0
					var same: bool = false
					for by in k:
						var sy: int = int(r[1]) + y * k + by
						if sy >= int(r[1]) + int(r[3]):
							continue
						for bx in k:
							var sx: int = int(r[0]) + x * k + bx
							if sx >= int(r[0]) + int(r[2]):
								continue
							var j: int = (sy * sw + sx) * 4
							if sd[j + 3] >= 128:
								cnt += 1
								if sd[j] == d[i] and sd[j + 1] == d[i + 1] and sd[j + 2] == d[i + 2]:
									same = true
					var opaque: bool = cnt * 2 >= k * k
					if (a != 0 and a != 255) or (a == 255) != opaque or (a == 255 and not same):
						wrong += 1
			if wrong > 0:
				bad.append("%s: %d pixels diferentes" % [name, wrong])
	check("H as %d imagens das cavernas vêm só dos pixels da folha (redução 1/3 sem filtro, sem cor nova)" % images.size(),
			sheet_ok and images.size() == 4 and bad.is_empty(), str(bad))
	var unused: Array = []
	for name in images.keys():
		if (images[name].get("used_by", []) as Array).is_empty():
			unused.append(name)
	for vid in (m.get("visuals", {}) as Dictionary).keys():
		if (m["visuals"][vid].get("used_by", []) as Array).is_empty():
			unused.append(vid)
	check("H manifesto: as 4 imagens e as 4 aparências estão em uso", unused.is_empty() and (m.get("visuals", {}) as Dictionary).size() == 4,
			str(unused))
	# 4. colisão e tiles livres (dados): o marcador e a chegada livres, os lados da boca bloqueados, nada embaixo
	for l in links:
		var s: RefCounted = world.call("get_map_source", l[0])
		var mk: Resource = l[1]
		var t: Vector2i = s.call("marker_world_tile", mk)
		var arr: Vector2i = _arrival_tile(mk, t)
		var lb: Dictionary = s.get("landmark_blocked")
		check("H %s/%s: tile do marcador e de chegada livres, lados da boca bloqueados" % [l[0], mk.get("marker_id")],
				not bool(s.call("is_tile_blocked", t)) and not bool(s.call("is_tile_blocked", arr))
				and lb.has(t + Vector2i(-1, 0)) and lb.has(t + Vector2i(1, 0)) and not lb.has(t) and not lb.has(arr))
		var v: Resource = mk.get("link_visual")
		var point := Vector2(t * TILE) + Vector2(16, 28)
		var under: Array = []
		for o in _plan_near(s, t, 8):
			var fp: Rect2 = o["species"].get("footprint_rect")
			var wr := Rect2(Vector2(o["pos"]) + fp.position, fp.size)
			for r in v.get("solid_rects"):
				if Rect2(point + (r as Rect2).position, (r as Rect2).size).intersects(wr) or lb.has(o["tile"]):
					under.append("%s %s" % [o["species"].get("resource_id"), o["tile"]])
					break
		check("H %s/%s: nenhuma árvore, pedra ou minério embaixo da colisão" % [l[0], mk.get("marker_id")], under.is_empty(),
				str(under.slice(0, 3)))
	# 5. no jogo: entradas (arte, colisão, toque, transparência) e ida e volta de cada caverna
	for cave in CAVES_090.keys():
		var ent_id: String = CAVES_090[cave]["entrance"]
		var ent_mk: Resource = ov.call("find_marker", ent_id)
		var et: Vector2i = ov.call("marker_world_tile", ent_mk)
		var stand: Vector2 = _feet_of(_arrival_tile(ent_mk, et))
		await go_to(stand)
		await frames(3)
		var link: Node = link_by_marker(ent_id)
		check("H jogo %s: entrada montada com a arte e %d formas de colisão" % [ent_id, (ent_mk.get("link_visual").get("solid_rects") as Array).size()],
				link != null and link.get("_sprite").texture == ent_mk.get("link_visual").get("texture")
				and link.get_node_or_null("Collision") != null
				and link.get_node("Collision").get_child_count() == (ent_mk.get("link_visual").get("solid_rects") as Array).size())
		if link == null:
			continue
		var hits: int = 0
		var rects: Array = ent_mk.get("link_visual").get("solid_rects")
		for r in rects:
			if _link_body_hits(link, link.global_position + (r as Rect2).get_center()):
				hits += 1
		check("H jogo %s: colisão no jogo (%d/%d) e nada no lugar de chegada" % [ent_id, hits, rects.size()],
				hits == rects.size() and not _link_body_hits(link, stand) and not _link_body_hits(link, link.global_position))
		var sel: Rect2 = ent_mk.get("link_visual").get("select_rect")
		check("H jogo %s: tocar na boca escolhe a passagem; ao alcance de quem chega" % ent_id,
				bool(link.call("contains_point", link.global_position + sel.get_center()))
				and world.call("link_at", link.global_position + sel.get_center()) == link and bool(link.call("is_in_reach", stand)))
		player.global_position = link.global_position + Vector2(0, -70)
		await seconds(0.5)
		var a_behind: float = _link_alpha(link)
		player.global_position = stand
		await seconds(0.5)
		var a_front: float = _link_alpha(link)
		check("H jogo %s: transparente com o jogador atrás, opaca com ele na frente" % ent_id, a_behind < 0.9 and a_front > 0.99,
				"%.2f / %.2f" % [a_behind, a_front])
		# ida: chega no chão livre acima da saída
		var reason: String = str(world.call("travel_through", link))
		var arrived: bool = reason == "" and await _wait_map(cave)
		var cs: RefCounted = world.call("get_map_source", cave)
		var ex_mk: Resource = cs.call("find_marker", "exit")
		var xt: Vector2i = cs.call("marker_world_tile", ex_mk)
		var in_pos: Vector2 = _feet_of(_arrival_tile(ex_mk, xt))
		check("H jogo %s: entrou e chegou no tile acima da saída" % cave, arrived and player.global_position.distance_to(in_pos) < 1.0,
				"%s / %s %s" % [str(player.global_position), str(in_pos), reason])
		await go_to(in_pos)
		var exit_link: Node = link_by_marker("exit")
		check("H jogo %s: saída com a arte iluminada, colisão e o jogador na frente do arco" % cave, exit_link != null
				and exit_link.get("_sprite").texture == ex_mk.get("link_visual").get("texture")
				and exit_link.get_node_or_null("Collision") != null and float(exit_link.call("get_sort_y")) < in_pos.y
				and not _link_body_hits(exit_link, in_pos) and bool(exit_link.call("is_in_reach", in_pos)))
		if exit_link == null:
			continue
		player.global_position = in_pos + Vector2(0, -80)
		await seconds(0.5)
		var x_behind: float = _link_alpha(exit_link)
		player.global_position = in_pos
		await seconds(0.5)
		var x_front: float = _link_alpha(exit_link)
		check("H jogo %s: saída transparente com o jogador atrás do arco, opaca na boca" % cave, x_behind < 0.9 and x_front > 0.99,
				"%.2f / %.2f" % [x_behind, x_front])
		# volta: no mesmo lugar de onde entrou
		reason = str(world.call("travel_through", exit_link))
		var back: bool = reason == "" and await _wait_map("overworld")
		check("H jogo %s: saiu e voltou para o mesmo lugar na frente da entrada" % cave,
				back and player.global_position.distance_to(stand) < 1.0, "%s / %s" % [str(player.global_position), str(stand)])
		check("H jogo %s: avião montado de novo depois da volta" % cave,
				(world.call("get_landmark_parts") as Array).size() == (ov.call("find_marker", "crashed_plane").get("landmark").get("parts") as Array).size())
	# 6. fica dentro da caverna grande e salva (caves010_b reabre)
	var lg: Resource = ov.call("find_marker", "cave_large_entrance")
	var lstand: Vector2 = _feet_of(_arrival_tile(lg, ov.call("marker_world_tile", lg)))
	await go_to(lstand)
	await frames(3)
	var llink: Node = link_by_marker("cave_large_entrance")
	var ok: bool = llink != null and str(world.call("travel_through", llink)) == "" and await _wait_map("cave_large")
	var inside: Vector2 = player.global_position + Vector2(0, -64)
	await go_to(inside)
	save_all()
	check("H salvar dentro da caverna grande", ok)
	write_json(EXPECT_CAVES, {"x": inside.x, "y": inside.y, "back_x": lstand.x, "back_y": lstand.y})
	await finish()


func _phase_caves010_b() -> void:
	await start_game()
	var e: Dictionary = read_json(EXPECT_CAVES)
	var inside := Vector2(float(e.get("x", 0.0)), float(e.get("y", 0.0)))
	var back := Vector2(float(e.get("back_x", 0.0)), float(e.get("back_y", 0.0)))
	check("H reabrir: o jogo abre dentro da caverna grande, no mesmo lugar", world.call("current_map_id") == "cave_large"
			and player.global_position.distance_to(inside) < 1.0, "%s %s" % [world.call("current_map_id"), str(player.global_position)])
	var cs: RefCounted = world.call("get_map_source", "cave_large")
	var ex_mk: Resource = cs.call("find_marker", "exit")
	var stand: Vector2 = _feet_of(_arrival_tile(ex_mk, cs.call("marker_world_tile", ex_mk)))
	await go_to(stand)
	var link: Node = link_by_marker("exit")
	check("H reabrir: saída com a arte iluminada de rocha", link != null and str(link.get("_sprite").texture.resource_path).ends_with("/rocha_iluminada.png"))
	var ok: bool = link != null and str(world.call("travel_through", link)) == "" and await _wait_map("overworld")
	check("H reabrir: sair volta para a frente da entrada das Cavernas Profundas", ok and player.global_position.distance_to(back) < 1.0,
			"%s / %s" % [str(player.global_position), str(back)])
	var ent: Node = link_by_marker("cave_large_entrance")
	check("H reabrir: entrada com a arte escura de rocha", ent != null and str(ent.get("_sprite").texture.resource_path).ends_with("/rocha_escura.png"))
	await finish()


# ---------------------------------------------------------------- I/J: persistência e compatibilidade na expansão (0.10.0)

const EXPECT_PERSIST := "user://test_sandbox/expect_persist010.json"
const PINK_TREES := ["arvore_rosa_pequena", "arvore_rosa_grande"]
const PINK_ROCKS := ["rocha_rosa_dupla", "rocha_rosa_florida"]


## Nó de recurso montado mais perto de `pos` cuja espécie está em `ids` (só os que ainda não foram coletados).
func _nearest_of(pos: Vector2, ids: Array, skip: Array = []) -> Node:
	var best: Node = null
	var best_d: float = INF
	for n in get_nodes_in_group("resource_nodes"):
		if n.is_queued_for_deletion() or bool(n.call("is_exhausted")) or str(n.get("node_id")) in skip:
			continue
		var d: Resource = n.get("data")
		if d == null or not ids.has(str(d.get("resource_id"))):
			continue
		var dist: float = pos.distance_to(n.global_position)
		if dist < best_d:
			best_d = dist
			best = n
	return best


func _region_file(map_id: String, pos: Vector2) -> String:
	return SANDBOX + "world/demo_world/%s.json" % str(ws().call("storage_key_for", map_id, pos))


func _phase_persist010() -> void:
	await start_game()
	var expect: Dictionary = {}
	var grove: Vector2 = marker_pos("overworld", "bosque_das_cerejeiras")
	await go_to(grove)
	var gchunk: Vector2i = cm().call("chunk_of_pos", grove)
	check("I oeste: chunk de x negativo (%s) carregado no Bosque das Cerejeiras" % str(gchunk), grove.x < 0 and gchunk.x < 0
			and bool(cm().call("is_loaded", gchunk)))
	# ---- árvore rosa: corta até virar toco
	equip_tool("basic_axe")
	var tree: Node = _nearest_of(grove, PINK_TREES)
	check("I oeste: uma árvore rosa perto do bosque", tree != null)
	if tree == null:
		await finish()
		return
	var tree_id: String = str(tree.get("node_id"))
	var tree_pos: Vector2 = tree.global_position
	var wood_before: int = game.inventory.get_count("wood")
	var reward: Resource = tree.call("get_reward_table")
	var hits: int = await harvest_until_exhausted(tree, 20)
	await seconds(1.6)
	var max_hp: int = int(tree.get("data").get("max_hp"))
	check("I oeste: árvore rosa (%s, vida %d) caiu em %d golpes e virou toco" % [tree.get("data").get("resource_id"), max_hp, hits],
			bool(tree.call("is_exhausted")) and hits == max_hp and texture_of(tree) == tree.get("data").get("texture_exhausted"))
	var wood_got: int = game.inventory.get_count("wood") - wood_before
	check("I oeste: madeira da árvore rosa entregue uma vez (+%d)" % wood_got, wood_got >= int(reward.entries[0].min_amount)
			and wood_got <= int(reward.entries[0].max_amount))
	# ---- segunda árvore rosa só com 1 golpe
	var tree2: Node = _nearest_of(grove, PINK_TREES, [tree_id])
	var tree2_rec: Dictionary = {"id": "", "hp": -1, "x": 0.0, "y": 0.0}
	if tree2 != null:
		await harvest_hit(tree2)
		# (o nó é recriado ao recarregar o chunk: guarda os dados agora)
		tree2_rec = {"id": str(tree2.get("node_id")), "hp": int(tree2.get("hp")), "x": tree2.global_position.x,
				"y": tree2.global_position.y}
	check("I oeste: segunda árvore rosa com dano parcial", tree2 != null and int(tree2.get("hp")) == int(tree2.get("data").get("max_hp")) - 1)
	# ---- pedra rosa: minera até o fim
	equip_tool("basic_pickaxe")
	var rock: Node = _nearest_of(grove, PINK_ROCKS)
	if rock == null:
		for off in [Vector2(-40, 0), Vector2(40, 0), Vector2(0, 40), Vector2(0, -40)]:
			await go_to(grove + off * TILE)
			rock = _nearest_of(player.global_position, PINK_ROCKS)
			if rock != null:
				break
	check("I oeste: uma pedra rosa encontrada", rock != null)
	var rock_id: String = ""
	var rock_pos := Vector2.ZERO
	if rock != null:
		rock_id = str(rock.get("node_id"))
		rock_pos = rock.global_position
		var stone_before: int = game.inventory.get_count("stone")
		var rhits: int = await harvest_until_exhausted(rock, 20)
		check("I oeste: pedra rosa (%s) minerada até o fim em %d golpes, com pedra no inventário" % [rock.get("data").get("resource_id"), rhits],
				bool(rock.call("is_exhausted")) and game.inventory.get_count("stone") > stone_before)
	# ---- construção em x negativo: bancada, piso e porta (pelo sistema de verdade)
	game.inventory.add_item("workbench", 1)
	var base: Vector2 = player.global_position
	var wb_pos := Vector2.ZERO
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			player.global_position = base + Vector2(dx * 64, dy * 64)
			await frames(1)
			var target: Vector2 = player.global_position + Vector2(64, 0)
			if bool((world.call("place_structure", "workbench", target) as Dictionary)["ok"]):
				wb_pos = target
				break
		if wb_pos != Vector2.ZERO:
			break
	var wb_id: String = ""
	for st in get_nodes_in_group("structures"):
		if str(st.get("item_id")) == "workbench":
			wb_id = str(st.get("structure_id"))
	check("J oeste: bancada colocada em x negativo (%.0f, %.0f) e registrada" % [wb_pos.x, wb_pos.y], wb_pos.x < 0 and wb_id != ""
			and bool(ws().call("has_structure", wb_id)))
	game.inventory.add_item("wood", 4)
	var planks_before: int = game.inventory.get_count("wood_plank")
	player.global_position = wb_pos + Vector2(0, 40)
	await frames(2)
	var craft: Dictionary = game.craft_recipe("wood_planks", 0)
	check("J oeste: fabricar tábuas no bioma novo (com a bancada colocada ao lado)", bool(craft.get("ok", false))
			and game.inventory.get_count("wood_plank") > planks_before, str(craft))
	var b: Node = world.call("get_building")
	for piece_id in ["stone_floor_bricks", "wood_door_plank"]:
		var data: Resource = game.building_pieces.get_piece(piece_id)
		for k in data.material_costs.keys():
			game.inventory.add_item(str(k), int(data.material_costs[k]))
	var pc := Vector2i(floori(player.global_position.x / TILE), floori(player.global_position.y / TILE))
	var floor_sid: String = ""
	var door_sid: String = ""
	for d in [Vector2i(0, 2), Vector2i(2, 2), Vector2i(-2, 2), Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, -3)]:
		var r: Dictionary = b.call("place_piece", "stone_floor_bricks", pc + d, 0, false)
		if bool(r["ok"]):
			floor_sid = str(r["sid"])
			break
	for d in [Vector2i(0, 4), Vector2i(3, 3), Vector2i(-3, 3), Vector2i(4, 0), Vector2i(-4, 0), Vector2i(0, -5)]:
		var r2: Dictionary = b.call("place_piece", "wood_door_plank", pc + d, 0, false)
		if bool(r2["ok"]):
			door_sid = str(r2["sid"])
			break
	check("J oeste: piso e porta colocados em células de x negativo", floor_sid != "" and door_sid != "" and pc.x < 0,
			"piso %s porta %s célula %s" % [floor_sid, door_sid, str(pc)])
	if inv_index("construction_hammer") < 0 and str(game.equipment.get_equipped_id("tool")) != "construction_hammer":
		game.inventory.add_item("construction_hammer", 1)
	equip_tool("construction_hammer")
	if floor_sid != "":
		check("J oeste: o piso fica pronto a marteladas", await _hammer_until_done(b, floor_sid))
	if door_sid != "":
		check("J oeste: a porta fica pronta e abre", await _hammer_until_done(b, door_sid)
				and bool((b.call("toggle_open", door_sid) as Dictionary).get("ok", false)))
	# ---- casa pronta (cômodo e telhado) no bioma novo, gravada como as casas da 0.9.0 (rooms_setup)
	var gt := Vector2i(floori(grove.x / TILE), floori(grove.y / TILE))
	var house: Vector2i = _house_spot(gt + Vector2i(10, 8), [gt, pc])
	check("J oeste: lugar livre para uma casa no bosque", house.x > -9999 and house.x < 0, str(house))
	var recs: Dictionary = _house_records(house, "rosa")
	for sid in recs:
		ws().call("add_structure", sid, recs[sid])
	# ---- caverna: entra, mexe numa pedra, sai
	await go_to(marker_pos("overworld", "cave_small_entrance") + Vector2(0, 30))
	check("I caverna: entrar na gruta", await travel("cave_small_entrance", "cave_small"))
	equip_tool("basic_pickaxe")
	var cave_rock: Node = nearest_generated(player.global_position, 1)
	var cave_rock_id: String = ""
	var cave_rock_pos := Vector2.ZERO
	if cave_rock != null:
		cave_rock_id = str(cave_rock.get("node_id"))
		cave_rock_pos = cave_rock.global_position
		await harvest_hit(cave_rock)
	check("I caverna: uma pedra da gruta com dano", cave_rock != null and int(cave_rock.get("hp")) == int(cave_rock.get("data").get("max_hp")) - 1)
	var cave_hp: int = int(cave_rock.get("hp")) if cave_rock != null else -1
	await go_to(marker_pos("cave_small", "exit") + Vector2(0, -20))
	check("I caverna: sair da gruta", await travel("exit", "overworld"))
	# ---- descarrega o bosque (longe, a leste) e volta
	await go_to(grove + Vector2(200 * TILE, 0))
	check("I oeste: o chunk do bosque foi descarregado", not bool(cm().call("is_loaded", gchunk)) and node_by_id(tree_id) == null)
	await go_to(tree_pos + Vector2(0, 18))
	var t2: Node = node_by_id(tree_id)
	check("I oeste: depois de voltar, a árvore rosa continua toco", t2 != null and bool(t2.call("is_exhausted")))
	if rock_id != "":
		await go_to(rock_pos + Vector2(0, 18))
		var r3: Node = node_by_id(rock_id)
		check("I oeste: depois de voltar, a pedra rosa continua minerada", r3 != null and bool(r3.call("is_exhausted")))
	check("I oeste: a bancada continua no lugar", wb_id != "" and bool(ws().call("has_structure", wb_id)))
	# ---- grava (regiões com coordenada negativa no nome do arquivo) e termina no bosque
	await go_to(grove)
	save_all()
	var tree_file: String = _region_file("overworld", tree_pos)
	check("I save: região do toco gravada em %s" % tree_file.get_file(), tree_file.get_file().contains("-")
			and FileAccess.file_exists(tree_file))
	expect = {"tree": {"id": tree_id, "x": tree_pos.x, "y": tree_pos.y}, "rock": {"id": rock_id, "x": rock_pos.x, "y": rock_pos.y},
			"tree2": tree2_rec,
			"workbench": wb_id, "floor": floor_sid, "door": door_sid, "house": [house.x, house.y],
			"cave_rock": {"id": cave_rock_id, "hp": cave_hp, "x": cave_rock_pos.x, "y": cave_rock_pos.y},
			"player": {"x": player.global_position.x, "y": player.global_position.y}, "inventory": owned_counts()}
	write_json(EXPECT_PERSIST, expect)
	await finish()


func _phase_persist010_b() -> void:
	await start_game()
	var e: Dictionary = read_json(EXPECT_PERSIST)
	check("I reabrir: dados da fase anterior", not e.is_empty())
	if e.is_empty():
		await finish()
		return
	check("I reabrir: o jogador abre no Bosque das Cerejeiras, no mesmo lugar", world.call("current_map_id") == "overworld"
			and player.global_position.distance_to(Vector2(e["player"]["x"], e["player"]["y"])) < 1.0, str(player.global_position))
	check("J reabrir: itens do personagem iguais (sem duplicar nem perder)", counts_key(owned_counts()) == counts_key(e["inventory"]),
			"%s | %s" % [counts_key(owned_counts()), counts_key(e["inventory"])])
	await go_to(Vector2(e["tree"]["x"], e["tree"]["y"]) + Vector2(0, 18))
	var n: Node = node_by_id(str(e["tree"]["id"]))
	check("I reabrir: árvore rosa continua toco", n != null and bool(n.call("is_exhausted")))
	if str(e["tree2"]["id"]) != "":
		await go_to(Vector2(e["tree2"]["x"], e["tree2"]["y"]) + Vector2(0, 18))
		n = node_by_id(str(e["tree2"]["id"]))
		check("I reabrir: segunda árvore rosa com o mesmo dano", n != null and int(n.get("hp")) == int(e["tree2"]["hp"])
				and int(n.get("hp")) < int(n.get("data").get("max_hp")))
	if str(e["rock"]["id"]) != "":
		await go_to(Vector2(e["rock"]["x"], e["rock"]["y"]) + Vector2(0, 18))
		n = node_by_id(str(e["rock"]["id"]))
		check("I reabrir: pedra rosa continua minerada", n != null and bool(n.call("is_exhausted")))
	var b: Node = world.call("get_building")
	var pieces: Dictionary = b.get("pieces")
	visit_structure(e.workbench)
	var wb_node: Node = null
	for st in get_nodes_in_group("structures"):
		if str(st.get("structure_id")) == str(e["workbench"]):
			wb_node = st
	check("J reabrir: bancada em x negativo restaurada", wb_node != null and wb_node.global_position.x < 0)
	visit_structure(e.floor)
	check("J reabrir: piso pronto restaurado", pieces.has(str(e["floor"])) and int(pieces[str(e["floor"])].get("state")) == 2)
	visit_structure(e.door)
	check("J reabrir: porta pronta e aberta como foi deixada", pieces.has(str(e["door"]))
			and int(pieces[str(e["door"])].get("state")) == 2 and bool(pieces[str(e["door"])].get("is_open")))
	var house := Vector2i(int(e["house"][0]), int(e["house"][1]))
	await _stand_in_cell(house + Vector2i(1, 1))
	var rooms: RefCounted = b.get("rooms")
	check("J reabrir: a casa no bosque virou cômodo e o telhado fica transparente com o jogador dentro",
			int(rooms.call("room_at", house + Vector2i(1, 1))) != 0 and _roofs_faded(b, house) == 9, str(_roofs_faded(b, house)))
	await _stand_in_cell(house + Vector2i(1, 12))
	check("J reabrir: fora da casa o telhado volta ao normal", _roofs_faded(b, house) == 0)
	if str(e["cave_rock"]["id"]) != "":
		await go_to(marker_pos("overworld", "cave_small_entrance") + Vector2(0, 30))
		check("I reabrir: entrar na gruta", await travel("cave_small_entrance", "cave_small"))
		await go_to(Vector2(e["cave_rock"]["x"], e["cave_rock"]["y"]) + Vector2(0, 18))
		n = node_by_id(str(e["cave_rock"]["id"]))
		check("I reabrir: pedra da gruta com o mesmo dano (%d)" % int(e["cave_rock"]["hp"]), n != null
				and int(n.get("hp")) == int(e["cave_rock"]["hp"]) and int(n.get("hp")) < int(n.get("data").get("max_hp")))
	await finish()


# ---------------------------------------------------------------- J: save real da 0.9.0 (tests/fixtures/save_090)

## Roda depois de "clean --fixture=090" e da fase "restart" (que abriu o save da 0.9.0, saiu da caverna e conferiu
## tudo): abre de novo, grava, e confere que os arquivos continuam no formato da 0.9.0 (versão 4, sem migração).
func _phase_compat090() -> void:
	var fx := "res://tests/fixtures/save_090/"
	var before: Dictionary = read_json(SANDBOX + "world_save.json")
	check("J save 0.9.0: o arquivo do mundo continua na versão 4 depois de aberto na 0.10.0", int(before.get("version", 0)) == 4
			and not before.has("migrations"), str(before.get("version")))
	await start_game()
	check("J save 0.9.0: nenhuma migração ao abrir (loaded_version 4)", int(ws().get("loaded_version")) == 4
			and (ws().get("last_migration") as Dictionary).is_empty() and not DirAccess.dir_exists_absolute(PRE090))
	var missing: Array = []
	for f in ["world/demo_world/overworld/r_7_19.json", "world/demo_world/overworld/r_22_16.json", "world/demo_world/cave_small/r_25_0.json"]:
		if not FileAccess.file_exists(SANDBOX + f):
			missing.append(f)
	check("J save 0.9.0: as regiões gravadas pela 0.9.0 continuam no mesmo lugar e com o mesmo nome", missing.is_empty(), str(missing))
	var ex: Dictionary = read_json(fx + "expect_090.json")
	var ct: Dictionary = ex.get("cut_tree", {})
	var rec: Dictionary = ws().call("get_region_record", str(ct.get("key", "")), str(ct.get("id", "")))
	check("J save 0.9.0: registro da árvore cortada na 0.9.0 continua esgotado", bool(rec.get("exhausted", false)), str(rec))
	save_all()
	var after: Dictionary = read_json(SANDBOX + "world_save.json")
	var c0: Dictionary = read_json(fx + "save_game.json")
	var c1: Dictionary = read_json(SANDBOX + "save_game.json")
	var k0: Array = c0.keys()
	var k1: Array = c1.keys()
	k0.sort()
	k1.sort()
	check("J save 0.9.0: gravado de novo pela 0.10.0 continua versão 4 (sem v5), mesmo world_id", int(after.get("version", 0)) == 4
			and str(after.get("world_id", "")) == "demo_world" and not after.has("migrations"))
	check("J save 0.9.0: save_game.json do personagem com os mesmos campos da 0.9.0", k0 == k1, "%s | %s" % [str(k0), str(k1)])
	await finish()


# ---------------------------------------------------------------- J: livro de receitas, combate e slimes

## J (pedido, item 14): o livro de receitas pela interface de verdade (inventário 2x2 e bancada 3x3), o combate com a
## espada contra um slime do mapa (dano, morte, XP e loot uma vez só, slime voltando) e o slime ferindo o jogador.
func _phase_play010() -> void:
	await start_game()
	var hud: CanvasLayer = main.get_node("HUD")
	var book: Control = hud.get("recipe_book_window")
	# ---- livro de receitas no inventário (2x2)
	game.inventory.add_item("wood", 6)
	hud.call("_toggle_inventory")
	await frames(2)
	check("J livro: inventário aberto pelo HUD", bool(hud.get("inventory_window").call("is_open")))
	hud.call("open_recipe_book", "inventory")
	await frames(2)
	check("J livro: abre a partir do inventário (2x2) e trava o personagem", bool(book.call("is_open")) and bool(player.get("input_locked")))
	var ids: Array = []
	for e in (book.get("controller").call("get_entries") as Array):
		ids.append(str(e["recipe_id"]))
	check("J livro 2x2: mostra as tábuas (há madeira) e não mostra receita só da bancada (gravetos)",
			ids.has("wood_planks") and not ids.has("sticks"), str(ids))
	var wood0: int = game.inventory.get_count("wood")
	var planks0: int = game.inventory.get_count("wood_plank")
	var r: Dictionary = book.get("controller").call("craft", "wood_planks")
	check("J livro 2x2: CRIAR fabrica as tábuas e gasta a madeira", bool(r.get("ok", false))
			and game.inventory.get_count("wood_plank") > planks0 and game.inventory.get_count("wood") < wood0,
			"madeira %d -> %d, tábuas %d -> %d" % [wood0, game.inventory.get_count("wood"), planks0, game.inventory.get_count("wood_plank")])
	book.call("close")
	await frames(2)
	check("J livro: fechar o livro volta para o inventário", not bool(book.call("is_open")) and bool(hud.get("inventory_window").get("visible")))
	hud.call("close_all_windows")
	await frames(2)
	# ---- bancada colocada perto do início e o livro da bancada (3x3)
	game.inventory.add_item("workbench", 1)
	var base: Vector2 = player.global_position
	var bench: Node = null
	for dy in range(-3, 4):
		for dx in range(-3, 4):
			player.global_position = base + Vector2(dx * 64, dy * 64)
			await frames(1)
			if bool((world.call("place_structure", "workbench", player.global_position + Vector2(64, 0)) as Dictionary)["ok"]):
				for st in get_nodes_in_group("structures"):
					if str(st.get("item_id")) == "workbench":
						bench = st
				break
		if bench != null:
			break
	check("J bancada: colocada no mundo", bench != null)
	if bench != null:
		hud.call("open_crafting_table", bench)
		await frames(2)
		check("J bancada: janela 3x3 aberta e personagem travado", bool(hud.call("is_crafting_table_open")) and bool(player.get("input_locked")))
		hud.call("open_recipe_book", "table")
		await frames(2)
		ids.clear()
		for e in (book.get("controller").call("get_entries") as Array):
			ids.append(str(e["recipe_id"]))
		check("J livro 3x3: abre a partir da bancada e mostra os gravetos (há tábuas)", bool(book.call("is_open")) and ids.has("sticks"), str(ids))
		var sticks0: int = game.inventory.get_count("stick")
		r = book.get("controller").call("craft", "sticks")
		check("J livro 3x3: CRIAR fabrica os gravetos", bool(r.get("ok", false)) and game.inventory.get_count("stick") == sticks0 + 4,
				"%d -> %d" % [sticks0, game.inventory.get_count("stick")])
		hud.call("close_all_windows")
		await frames(2)
		check("J bancada: fechar tudo destrava o personagem", not bool(player.get("input_locked")) and not bool(hud.call("any_window_open")))
	# ---- combate e slimes
	var slimes: Array = get_nodes_in_group("enemies")
	check("J slimes: os 4 slimes do mapa existem", slimes.size() == 4, str(slimes.size()))
	if slimes.is_empty():
		await finish()
		return
	var slime: Node2D = slimes[0]
	for s in slimes:
		if (s as Node2D).global_position.distance_to(player.global_position) < slime.global_position.distance_to(player.global_position):
			slime = s
	await go_to(slime.global_position + Vector2(14, 0))
	var hp0: int = int(player.get("health"))
	var hurt: bool = await wait_until(func(): return int(player.get("health")) < hp0, 12.0)
	check("J slime: percebe o jogador, ataca e fere (vida do jogador cai)", hurt, "%d -> %d" % [hp0, int(player.get("health"))])
	check("J slime: a vida do jogador vai para o HUD (Game.current_health)", int(game.current_health) == int(player.get("health")),
			"%d / %d" % [int(game.current_health), int(player.get("health"))])
	var dmg_bare: Vector2i = player.call("get_damage_range")
	var sword: int = inv_index("simple_sword")
	check("J combate: espada equipada", sword >= 0 and bool(game.equip_item(sword)) and str(game.equipment.get_equipped_id("weapon")) == "simple_sword")
	var dmg_sword: Vector2i = player.call("get_damage_range")
	check("J combate: a espada aumenta o dano", dmg_sword.y > dmg_bare.y, "%s -> %s" % [str(dmg_bare), str(dmg_sword)])
	var xp0: int = int(game.progression.xp) + int(game.progression.level) * 100000
	var gel0: int = game.inventory.get_count("slime_gel")
	var max_hp: int = int(slime.get("max_health"))
	var first_hit: int = -1
	var swings: int = 0
	while not bool(slime.get("is_dead")) and swings < 40:
		player.global_position = slime.global_position + Vector2(18, 0)
		player.call("set_target", slime)
		player.call("try_attack", true)
		swings += 1
		await seconds(float(player.get("attack_cooldown")) + 0.05)
		if first_hit < 0 and int(slime.get("health")) < max_hp:
			first_hit = max_hp - int(slime.get("health"))
	check("J combate: o golpe tira vida do slime (dentro do dano da espada)", first_hit >= dmg_sword.x and first_hit <= dmg_sword.y,
			"%d (espada %s)" % [first_hit, str(dmg_sword)])
	check("J combate: slime morto pela espada", bool(slime.get("is_dead")), "%d golpes, vida %d de %d" % [swings, int(slime.get("health")), max_hp])
	await frames(5)
	var xp1: int = int(game.progression.xp) + int(game.progression.level) * 100000
	var gel1: int = game.inventory.get_count("slime_gel")
	check("J slime: XP entregue", xp1 > xp0, "nível %d, xp %d" % [int(game.progression.level), int(game.progression.xp)])
	check("J slime: gel de slime entregue (loot 100%)", gel1 == gel0 + 1, "%d -> %d" % [gel0, gel1])
	player.call("try_attack", true)
	await seconds(1.0)
	check("J slime: sem recompensa repetida depois de morto",
			int(game.progression.xp) + int(game.progression.level) * 100000 == xp1 and game.inventory.get_count("slime_gel") == gel1)
	player.global_position = slime.get("home_position") + Vector2(400, 0)
	var back: bool = await wait_until(func(): return not bool(slime.get("is_dead")), 15.0)
	check("J slime: volta depois de um tempo, com a vida cheia", back and int(slime.get("health")) == max_hp,
			"%d de %d" % [int(slime.get("health")), max_hp])
	# ---- o que aconteceu vai para o save do personagem
	game.save_now()
	await frames(2)
	var sg: Dictionary = read_json(SANDBOX + "save_game.json")
	var saved: Dictionary = saved_inventory_counts(sg)
	check("J save: XP, nível, gel, gravetos e espada equipada gravados no personagem",
			int(sg.get("xp", -1)) == int(game.progression.xp) and int(sg.get("level", -1)) == int(game.progression.level)
			and int(saved.get("slime_gel", 0)) == gel1 and int(saved.get("stick", 0)) == game.inventory.get_count("stick")
			and str((sg.get("equipment", {}) as Dictionary).get("weapon", "")) == "simple_sword",
			"xp %s nível %s" % [str(sg.get("xp")), str(sg.get("level"))])
	await finish()
