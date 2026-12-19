extends "res://tests/world_tests_010.gd"
## 0.10.4: testes de PERSISTÊNCIA do mundo e dos chunks. Mesmas utilidades e mesma pasta de teste
## (user://test_sandbox/) dos testes anteriores; o save de verdade nunca é tocado. Cada fase é um processo novo do Godot
## (pelo tests/run_world_tests.sh), então "fechar e reabrir o jogo" é de verdade. Rodam DENTRO do motor (Godot 4.3,
## Linux, sem janela): NÃO substituem o teste num aparelho Android.
##
## Uso: godot --headless --path . --script res://tests/world_tests_0104.gd -- --test-saves --phase=<fase>
## Fases (na ordem do run_world_tests.sh):
##   persist0104       1 casa longe do início (casa 3 x 3 gravada + peças do sistema de verdade: piso, parede em
##                     construção, porta e janela prontas e abertas, bancada); 2 árvores: com dano, caída/toco;
##                     3 pedras: estágio intermediário e minerada; 5 objeto colocado; 8 superfície e caverna;
##                     9 dez ciclos de descarregar/voltar comparando tudo; 11 objeto na borda de chunk e de região;
##                     12 regeneração: as espécies não renascem e o mecanismo (desligado) só age se for ligado nos dados
##   persist0104_b     7 fechar e reabrir: tudo de persist0104 continua igual (e nada duplicado)
##   recover0104_break (sem abrir o jogo) estraga o arquivo principal do mundo, a região do toco e o save do personagem
##   recover0104       reabre: mundo, região e personagem voltam da cópia da gravação anterior (.bak), com aviso, e os
##                     arquivos estragados ficam guardados (nada é apagado)
##   recover0104_tmp_break / recover0104_tmp   gravação interrompida entre "o atual vira .bak" e "o novo assume":
##                     o arquivo principal sumiu e só uma imagem com o hash confirmado pode ser usada
##   goback0104        botão "voltar" do Android: o que estava no intervalo de gravação é gravado antes de fechar
##   savefail0104      gravação que falha não troca o arquivo nem o .bak, e a peça não é colocada (nada é gasto)
##   format0104        o arquivo principal montado pela 0.10.4 tem exatamente o mesmo conteúdo de antes; mapas sem
##                     sobreposição (as estruturas guardam x, y globais sem o mapa); rotação do .bak
##   worlds0104        10 mundos diferentes: registros por mundo em pastas separadas; o arquivo de outro mundo nunca é
##                     misturado; o mundo original continua na raiz dele

const EXPECT_0104 := "user://test_sandbox/expect_0104.json"
const WorldStateScript = preload("res://scripts/world/world_state.gd")
## Distância mínima (tiles) entre o início e a casa: bem além da margem de descarregar (20 tiles) mais a tela.
const FAR_TILES := 90
const CYCLES := 10
## Os recursos acompanhados ficam a no máximo esta distância (pixels) do centro da casa: todos montados quando o
## jogador está lá. E fora da área da casa (2 células de folga): nada nasce embaixo de construção ao reabrir.
const NEAR_PX := 340.0
const RESOURCE_SCENE: PackedScene = preload("res://scenes/resource_nodes/world_resource.tscn")


func _run() -> void:
	match phase:
		"persist0104":
			await _phase_persist0104()
		"persist0104_b":
			await _phase_persist0104_b()
		"recover0104_break":
			_phase_recover_break()
			await finish()
		"recover0104":
			await _phase_recover0104()
		"recover0104_tmp_break":
			_phase_recover_tmp_break()
			await finish()
		"recover0104_tmp":
			await _phase_recover0104_tmp()
		"goback0104":
			await _phase_goback0104()
		"savefail0104":
			await _phase_savefail0104()
		"format0104":
			await _phase_format0104()
		"worlds0104":
			await _phase_worlds0104()
		_:
			await super._run()


# ---------------------------------------------------------------- utilidades

func _abs(user_path: String) -> String:
	return ProjectSettings.globalize_path(user_path)


func _bytes(user_path: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(user_path) if FileAccess.file_exists(user_path) else PackedByteArray()


## Conteúdo de um arquivo JSON como dicionário ({} se não existe, não pode ser lido ou não é um dicionário).
func _dict_file(user_path: String) -> Dictionary:
	var v: Variant = _parse_file(user_path)
	return v if v is Dictionary else {}


## Conteúdo de um arquivo JSON, ou null se não existe ou não pode ser lido (sem mensagem de erro no console: os
## testes de recuperação leem de propósito arquivos estragados).
func _parse_file(user_path: String) -> Variant:
	if not FileAccess.file_exists(user_path):
		return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(user_path)) != OK:
		return null
	return json.data


## Quantos nós de recurso montados têm este id (mais de 1 = duplicado).
func _count_id(id: String) -> int:
	var n: int = 0
	for nd in get_nodes_in_group("resource_nodes"):
		if not nd.is_queued_for_deletion() and str(nd.get("node_id")) == id:
			n += 1
	return n


## Ids repetidos entre todos os nós de recurso montados agora.
func _duplicate_ids() -> int:
	var seen: Dictionary = {}
	var dup: int = 0
	for nd in get_nodes_in_group("resource_nodes"):
		if nd.is_queued_for_deletion():
			continue
		var id: String = str(nd.get("node_id"))
		if seen.has(id):
			dup += 1
		seen[id] = true
	return dup


func _node_state(id: String) -> Array:
	var n: Node = node_by_id(id)
	if n == null:
		return []
	return [int(n.get("hp")), bool(n.call("is_exhausted")), str(n.get("state"))]


func _bench_count(sid: String) -> int:
	var n: int = 0
	for st in get_nodes_in_group("structures"):
		if not st.is_queued_for_deletion() and str(st.get("structure_id")) == sid:
			n += 1
	return n


## Estado visível da peça (estado, aberta) e o que ela GRAVA (progresso da construção, porta/janela, célula). O campo
## interno construction_progress de uma peça PRONTA não é usado (o registro grava sempre o total de marteladas).
func _piece_state(b: Node, sid: String) -> Array:
	var p: Node = (b.get("pieces") as Dictionary).get(sid, null)
	if p == null:
		return []
	var rec: Dictionary = p.call("to_record")
	return [int(p.get("state")), bool(p.get("is_open")), str(rec.get("construction_state", "")), int(rec.get("construction_progress", -1)),
			str(rec.get("door_state", rec.get("window_state", ""))), int(rec.get("cell_x", 0)), int(rec.get("cell_y", 0)), int(rec.get("rotation", 0))]


## Recurso montado (não coletado, intacto) mais perto de `pos` que está na BORDA de um chunk e de uma região de
## armazenamento (tile na primeira ou na última coluna/linha dos dois).
func _border_node(pos: Vector2, avoid: Rect2) -> Node:
	var n_chunk: int = int(cm().get("chunk_tiles"))
	var n_region: int = int(ws().get("storage_region_tiles"))
	var best: Node = null
	var best_d: float = NEAR_PX
	for nd in get_nodes_in_group("resource_nodes"):
		if not nd.has_meta("chunk_object") or nd.is_queued_for_deletion() or bool(nd.call("is_exhausted")) or not bool(nd.call("is_pristine")):
			continue
		if avoid.has_point(nd.global_position):
			continue
		var t := Vector2i(floori(nd.global_position.x / TILE), floori(nd.global_position.y / TILE))
		var on_chunk: bool = posmod(t.x, n_chunk) in [0, n_chunk - 1] or posmod(t.y, n_chunk) in [0, n_chunk - 1]
		var on_region: bool = posmod(t.x, n_region) in [0, n_region - 1] or posmod(t.y, n_region) in [0, n_region - 1]
		if not (on_chunk and on_region):
			continue
		var d: float = nd.global_position.distance_to(pos)
		if d < best_d:
			best_d = d
			best = nd
	return best


## Em quantos arquivos de região (de todos os mapas deste mundo) aparece o registro deste id.
func _id_in_region_files(id: String) -> Array:
	var out: Array = []
	var base: String = SANDBOX + "world/demo_world/"
	for map_dir in DirAccess.get_directories_at(base):
		if map_dir.begins_with("_"):
			continue
		for f in json_files(base + map_dir + "/"):
			if not f.begins_with("r_") or f.contains("_invalido_"):
				continue
			var d: Variant = _parse_file(base + map_dir + "/" + f)
			if d is Dictionary and ((d as Dictionary).get("nodes", {}) as Dictionary).has(id):
				out.append(map_dir + "/" + f)
	return out


## Uma volta: vai longe (o lugar da casa descarrega) e volta.
func _away_and_back(site_px: Vector2, away_px: Vector2, site_chunk: Vector2i) -> Array:
	await go_to(away_px)
	var unloaded: bool = not bool(cm().call("is_loaded", site_chunk))
	await go_to(site_px)
	var loaded: bool = bool(cm().call("is_loaded", site_chunk))
	return [unloaded, loaded]


## Fotografia de tudo o que o jogador mudou perto da casa (para comparar volta a volta e depois de reabrir).
func _snapshot(e: Dictionary) -> String:
	var b: Node = world.call("get_building")
	var parts: Array = []
	for key in ["tree_dmg", "tree_stump", "rock_mid", "rock_done", "border"]:
		var t: Dictionary = e.get(key, {})
		if str(t.get("id", "")) != "":
			parts.append("%s=%s" % [key, str(_node_state(str(t["id"])))])
	for key in ["floor", "wall_wip", "door", "window"]:
		parts.append("%s=%s" % [key, str(_piece_state(b, str(e.get(key, ""))))])
	parts.append("bench=%d" % _bench_count(str(e.get("bench", ""))))
	parts.append("structures=%d" % int(ws().call("structure_count")))
	var side_pieces: int = 0
	for sid in (b.get("pieces") as Dictionary).keys():
		if not str(sid).begins_with("bp_test_c0104_"):
			side_pieces += 1
	parts.append("pieces_fora_da_casa_gravada=%d" % side_pieces)
	parts.append("items=" + counts_key(owned_counts()))
	return " | ".join(parts)


## Recurso intacto mais perto de `pos` (até NEAR_PX), fora de `avoid` (retângulo em pixels), da categoria pedida
## (0 árvore, 1 pedra) e com pelo menos `min_hp` de vida.
func _near_outside(pos: Vector2, category: int, min_hp: int, avoid: Rect2) -> Node:
	var best: Node = null
	var best_d: float = NEAR_PX
	for nd in get_nodes_in_group("resource_nodes"):
		if not nd.has_meta("chunk_object") or nd.is_queued_for_deletion() or bool(nd.call("is_exhausted")) or not bool(nd.call("is_pristine")):
			continue
		var d: Resource = nd.get("data")
		if int(d.get("category")) != category or int(d.get("max_hp")) < min_hp or avoid.has_point(nd.global_position):
			continue
		var dist: float = nd.global_position.distance_to(pos)
		if dist < best_d:
			best_d = dist
			best = nd
	return best


func _count_near(pos: Vector2, category: int, min_hp: int, avoid: Rect2, skip: Node = null) -> int:
	var n: int = 0
	for nd in get_nodes_in_group("resource_nodes"):
		if not nd.has_meta("chunk_object") or nd.is_queued_for_deletion() or bool(nd.call("is_exhausted")) or not bool(nd.call("is_pristine")):
			continue
		if nd == skip:
			continue
		var d: Resource = nd.get("data")
		if int(d.get("category")) == category and int(d.get("max_hp")) >= min_hp and not avoid.has_point(nd.global_position) \
				and nd.global_position.distance_to(pos) < NEAR_PX:
			n += 1
	return n


## Coloca uma peça (pelo sistema de verdade) na primeira célula livre da lista, dando o material antes.
func _place_first(b: Node, piece_id: String, cells: Array, rot: int) -> String:
	var data: Resource = game.building_pieces.get_piece(piece_id)
	for k in data.material_costs.keys():
		game.inventory.add_item(str(k), int(data.material_costs[k]))
	for c in cells:
		player.global_position = Vector2((c as Vector2i) * TILE) + Vector2(16, 70)
		await frames(1)
		var chk: Dictionary = b.call("can_place", piece_id, c, rot, false)
		if not bool(chk["ok"]) or str(chk.get("replaces", "")) != "":
			continue   # só em lugar vazio (uma porta no lado de uma parede trocaria a parede)
		var r: Dictionary = b.call("place_piece", piece_id, c, rot, false)
		if bool(r["ok"]):
			return str(r["sid"])
	return ""


## Martela uma peça só um pouco (fica EM CONSTRUÇÃO com progresso parcial).
func _hammer_some(b: Node, sid: String, hits: int) -> int:
	var node: Node2D = (b.get("pieces") as Dictionary).get(sid, null)
	if node == null:
		return -1
	var wp: Vector2 = b.call("work_point", node)
	for off in [Vector2(0, 30), Vector2(30, 0), Vector2(-30, 0), Vector2(0, -30), Vector2(0, 44), Vector2(44, 0)]:
		player.global_position = wp + off
		await frames(1)
		if bool((b.call("can_work_on_piece", sid, player.global_position, int(b.call("equipped_tool_type"))) as Dictionary)["ok"]):
			break
	for i in hits:
		b.call("apply_work_to_piece", sid)
	return int(node.get("construction_progress"))


# ---------------------------------------------------------------- persist0104 (testes 1, 2, 3, 5, 8, 9, 11, 12)

func _phase_persist0104() -> void:
	await start_game()
	await go_to(spawn_feet())
	var st: Vector2i = src().call("spawn_tile_world")
	var e: Dictionary = {}
	# ---- 1) casa grande LONGE do início: 3 x 3 gravada (30 peças) + peças do sistema de verdade ao lado.
	#      O lugar tem perto (e fora da área das construções) árvores e pedras para os testes 2, 3 e 11.
	var house := Vector2i(-99999, -99999)
	var site_px := Vector2.ZERO
	var avoid := Rect2()
	var seeds: Array = []
	for ring in [FAR_TILES + 6, FAR_TILES + 40, FAR_TILES + 80]:
		for k in 12:
			var ang: float = TAU * float(k) / 12.0 + 0.3
			seeds.append(Vector2i(int(cos(ang) * ring), int(sin(ang) * ring * 0.8)))
	for seed_off in seeds:
		var h: Vector2i = _house_spot(st + seed_off, [st])
		if h.x <= -9999 or absi(h.x - st.x) + absi(h.y - st.y) <= FAR_TILES:
			continue
		var px := Vector2(h * TILE) + Vector2(48, 48)
		await go_to(px)
		# área das construções: casa (0..2) e peças ao lado (5..10), bancada (-5..-3), com 2 células de folga
		var rect := Rect2(Vector2((h + Vector2i(-7, -2)) * TILE), Vector2(Vector2i(20, 11) * TILE))
		var bn0: Node = _border_node(px, rect)
		var nt: int = _count_near(px, 0, 2, rect, bn0)
		var nr3: int = _count_near(px, 1, 3, rect, bn0)
		var nr: int = _count_near(px, 1, 1, rect, bn0)
		print("    lugar %s: árvores %d, pedras %d (vida 3+: %d), borda %s" % [str(h), nt, nr, nr3, str(bn0 != null)])
		if nt >= 3 and nr3 >= 1 and nr >= 2 and bn0 != null:
			house = h
			site_px = px
			avoid = rect
			break
	check("1 casa: lugar livre a mais de %d tiles do início, com árvores, pedras e um recurso de borda por perto (%s)" % [FAR_TILES, str(house)],
			house.x > -9999)
	if house.x <= -9999:
		await finish()
		return
	var site_chunk: Vector2i = cm().call("chunk_of_pos", site_px)
	var recs: Dictionary = _house_records(house, "c0104")
	for sid in recs:
		ws().call("add_structure", sid, recs[sid])
	e["house"] = [house.x, house.y]
	e["house_ids"] = recs.keys()
	var b: Node = world.call("get_building")
	if inv_index("construction_hammer") < 0 and str(game.equipment.get_equipped_id("tool")) != "construction_hammer":
		game.inventory.add_item("construction_hammer", 1)
	# peças ao lado da casa (a casa gravada só vira nó ao reabrir; estas existem já e passam pelos ciclos)
	var side := house + Vector2i(5, 0)
	var cells: Array = []
	for dy in range(0, 6):
		for dx in range(0, 6):
			cells.append(side + Vector2i(dx, dy))
	e["floor"] = await _place_first(b, "wood_floor_planks", cells, 0)
	e["wall_wip"] = await _place_first(b, "wood_wall_log", cells, 0)
	e["door"] = await _place_first(b, "wood_door_plank", cells, 0)
	e["window"] = await _place_first(b, "wood_window_shutter", cells, 0)
	check("1 casa: piso, parede, porta e janela colocados pelo sistema de verdade", str(e["floor"]) != "" and str(e["wall_wip"]) != ""
			and str(e["door"]) != "" and str(e["window"]) != "", "%s %s %s %s" % [e["floor"], e["wall_wip"], e["door"], e["window"]])
	equip_tool("construction_hammer")
	var done_ok: bool = true
	for k in ["floor", "door", "window"]:
		if str(e[k]) != "":
			done_ok = await _hammer_until_done(b, str(e[k])) and done_ok
	check("1 casa: piso, porta e janela prontos a marteladas", done_ok)
	var wip: int = await _hammer_some(b, str(e["wall_wip"]), 1) if str(e["wall_wip"]) != "" else -1
	var wall_node: Node = (b.get("pieces") as Dictionary).get(str(e["wall_wip"]), null)
	check("1 casa: parede deixada EM CONSTRUÇÃO com progresso parcial (%d)" % wip, wall_node != null and wip >= 1
			and int(wall_node.get("state")) != 2 and wip < int(wall_node.get("data").get("construction_hits_required")))
	player.global_position = site_px + Vector2(0, -6 * TILE)
	await frames(2)
	var door_open: bool = str(e["door"]) != "" and bool((b.call("toggle_open", str(e["door"])) as Dictionary).get("ok", false))
	var win_open: bool = str(e["window"]) != "" and bool((b.call("toggle_open", str(e["window"])) as Dictionary).get("ok", false))
	check("1 casa: porta e janela abertas", door_open and win_open)
	# ---- 5) objeto colocado: bancada DENTRO da casa (célula do meio, sem paredes), ou ao lado se não couber
	game.inventory.add_item("workbench", 1)
	var bench_sid: String = ""
	var bench_cells: Array = [Vector2i(1, 1)]
	for dy in range(0, 5):
		for dx in range(-5, -2):
			bench_cells.append(Vector2i(dx, dy))
	for bc in bench_cells:
		if bench_sid != "":
			break
		var target := Vector2((house + Vector2i(bc)) * TILE) + Vector2(16, 24)
		player.global_position = target + Vector2(0, 40)
		await frames(1)
		if bool((world.call("place_structure", "workbench", target) as Dictionary)["ok"]):
			for s2 in get_nodes_in_group("structures"):
				if str(s2.get("item_id")) == "workbench" and s2.global_position.distance_to(target) < 40.0:
					bench_sid = str(s2.get("structure_id"))
	e["bench"] = bench_sid
	var inside: bool = false
	for st2 in get_nodes_in_group("structures"):
		if str(st2.get("structure_id")) == bench_sid:
			inside = Rect2(Vector2(house * TILE), Vector2(96, 96)).has_point(st2.global_position)
	e["bench_inside"] = inside
	check("5 objeto colocado: bancada %s, registrada" % ("DENTRO da casa" if inside else "ao lado da casa"), bench_sid != ""
			and bool(ws().call("has_structure", bench_sid)))
	# ---- 11) borda: recurso na borda de um chunk E de uma região de armazenamento
	# (escolhido antes das árvores e pedras: o mesmo recurso não serve para dois testes)
	await go_to(site_px)
	equip_tool("basic_axe")
	var bn: Node = _border_node(site_px, avoid)
	if bn != null:
		var bd: Resource = bn.get("data")
		equip_tool("basic_axe" if int(bd.get("category")) == 0 else "basic_pickaxe")
		e["border"] = {"id": str(bn.get("node_id")), "x": bn.global_position.x, "y": bn.global_position.y}
		await harvest_hit(bn)
	check("11 borda: recurso na borda de chunk e de região com dano", bn != null and int(bn.get("hp")) < int(bn.get("data").get("max_hp")),
			str(e.get("border", {})))
	await go_to(site_px)
	# ---- 2) árvores: uma com dano (estado intermediário) e uma derrubada até o toco
	equip_tool("basic_axe")
	await go_to(site_px)
	var t1: Node = _near_outside(site_px, 0, 2, avoid)
	var t2: Node = null
	if t1 != null:
		e["tree_dmg"] = {"id": str(t1.get("node_id")), "x": t1.global_position.x, "y": t1.global_position.y}
		await harvest_hit(t1)
		t2 = _near_outside(site_px, 0, 1, avoid)
	check("2 árvore: golpe parcial deixa a árvore danificada (estado intermediário)", t1 != null and int(t1.get("hp")) < int(t1.get("data").get("max_hp"))
			and not bool(t1.call("is_exhausted")), str(_node_state(str(t1.get("node_id")))) if t1 != null else "")
	if t2 != null:
		e["tree_stump"] = {"id": str(t2.get("node_id")), "x": t2.global_position.x, "y": t2.global_position.y}
		await harvest_until_exhausted(t2, 20)
		await seconds(1.6)   # a queda termina e fica o toco
	check("2 árvore: derrubada, caída e toco", t2 != null and bool(t2.call("is_exhausted")) and str(t2.get("state")) == "exhausted")
	# ---- 3) pedras: uma em estágio intermediário e uma minerada até o fim
	equip_tool("basic_pickaxe")
	var r1: Node = _near_outside(site_px, 1, 3, avoid)
	var r2: Node = null
	if r1 != null:
		e["rock_mid"] = {"id": str(r1.get("node_id")), "x": r1.global_position.x, "y": r1.global_position.y}
		await harvest_hit(r1)
		await harvest_hit(r1)
		r2 = _near_outside(site_px, 1, 1, avoid)
	check("3 pedra: estágio intermediário (dano, ainda de pé)", r1 != null and int(r1.get("hp")) < int(r1.get("data").get("max_hp"))
			and not bool(r1.call("is_exhausted")), str(_node_state(str(r1.get("node_id")))) if r1 != null else "")
	if r2 != null:
		e["rock_done"] = {"id": str(r2.get("node_id")), "x": r2.global_position.x, "y": r2.global_position.y}
		await harvest_until_exhausted(r2, 20)
	check("3 pedra: outra minerada até o fim", r2 != null and bool(r2.call("is_exhausted")))
	# ---- 9) dez ciclos de descarregar/voltar: tudo igual e nada duplicado
	var away := spawn_feet()
	var ref: String = _snapshot(e)
	var unload_all: bool = true
	var same_all: bool = true
	var dup_total: int = 0
	for i in CYCLES:
		var ul: Array = await _away_and_back(site_px, away, site_chunk)
		unload_all = unload_all and bool(ul[0]) and bool(ul[1])
		var now: String = _snapshot(e)
		if now != ref:
			same_all = false
			print("    volta %d diferente:\n      antes  %s\n      depois %s" % [i + 1, ref, now])
		dup_total += _duplicate_ids()
	check("9 ciclos: o lugar da casa descarregou e voltou nas %d voltas" % CYCLES, unload_all)
	check("9 ciclos: árvores, pedras, borda, peças, bancada e itens iguais depois de %d voltas" % CYCLES, same_all, ref)
	check("9 ciclos: nenhum recurso duplicado (ids repetidos: %d)" % dup_total, dup_total == 0)
	for key in ["tree_dmg", "tree_stump", "rock_mid", "rock_done", "border"]:
		var id: String = str((e.get(key, {}) as Dictionary).get("id", ""))
		if id != "":
			check("9 ciclos: %s montado uma vez só" % key, _count_id(id) == 1)
	check("9 ciclos: bancada uma vez só", _bench_count(bench_sid) == 1)
	# ---- 12) regeneração: nenhuma espécie renasce (dados) e o mecanismo só age se for ligado
	var stump: Node = node_by_id(str((e.get("tree_stump", {}) as Dictionary).get("id", "")))
	check("12 regeneração: o toco NÃO voltou a ser árvore depois das voltas", stump != null and bool(stump.call("is_exhausted")))
	var respawning: Array = []
	for sp in all_tree_species():
		if bool(sp.get("respawn_enabled")):
			respawning.append(str(sp.get("resource_id")))
	check("12 regeneração: nenhuma espécie de árvore com renascimento ligado nos dados", respawning.is_empty(), str(respawning))
	if stump != null:
		# o mecanismo é testado em recursos SOLTOS (fora do estado do mundo), para não mexer no toco de verdade
		var rec: Dictionary = stump.call("to_record")
		rec["exhausted_at"] = int(Time.get_unix_time_from_system()) - 100000
		var orig: Resource = stump.get("data")
		var on: Resource = orig.duplicate()
		on.set("respawn_enabled", true)
		on.set("respawn_seconds", 60.0)
		var loose_off: Node = RESOURCE_SCENE.instantiate()
		loose_off.set("data", orig)
		var loose_on: Node = RESOURCE_SCENE.instantiate()
		loose_on.set("data", on)
		root.add_child(loose_off)
		root.add_child(loose_on)
		await frames(1)
		loose_off.call("apply_saved_state", rec)
		loose_on.call("apply_saved_state", rec)
		check("12 regeneração: registro de 100000 s atrás continua toco com a espécie de verdade; numa cópia da espécie com renascimento LIGADO ele volta (o mecanismo só age se for ligado nos dados)",
				bool(loose_off.call("is_exhausted")) and not bool(loose_on.call("is_exhausted")))
		loose_off.queue_free()
		loose_on.queue_free()
		await frames(1)
		check("12 regeneração: o toco de verdade e o registro dele não mudaram", bool(stump.call("is_exhausted"))
				and bool((ws().call("get_region_record", str(ws().call("storage_key_for", "overworld", stump.position)), str(stump.get("node_id"))) as Dictionary).get("exhausted", false)))
	# ---- 8) superfície e caverna: mudanças independentes
	await go_to(marker_pos("overworld", "cave_small_entrance") + Vector2(0, 30))
	var in_cave: bool = await travel("cave_small_entrance", "cave_small")
	equip_tool("basic_pickaxe")
	var cr: Node = nearest_generated(player.global_position, 1) if in_cave else null
	if cr != null:
		e["cave_rock"] = {"id": str(cr.get("node_id")), "x": cr.global_position.x, "y": cr.global_position.y}
		await harvest_hit(cr)
		e["cave_rock"]["hp"] = int(cr.get("hp"))
		e["cave_rock"]["key"] = str(ws().call("storage_key_for", "cave_small", cr.position))
	check("8 caverna: pedra da gruta com dano", cr != null and int(cr.get("hp")) < int(cr.get("data").get("max_hp")))
	await go_to(marker_pos("cave_small", "exit") + Vector2(0, -20))
	var out_ok: bool = await travel("exit", "overworld")
	await go_to(site_px)
	check("8 superfície: depois da caverna, tudo perto da casa igual", out_ok and _snapshot(e) == ref, _snapshot(e))
	save_all()
	if cr != null:
		var files: Array = _id_in_region_files(str(e["cave_rock"]["id"]))
		check("8 caverna: o registro da pedra da gruta está só num arquivo da caverna (%s)" % str(files), files.size() == 1
				and str(files[0]).begins_with("cave_small/"))
	var bid: String = str((e.get("border", {}) as Dictionary).get("id", ""))
	if bid != "":
		var bfiles: Array = _id_in_region_files(bid)
		check("11 borda: o registro está em exatamente um arquivo de região (%s)" % str(bfiles), bfiles.size() == 1)
	# ---- grava duas vezes (o .bak fica igual ao arquivo atual, para a fase de recuperação) e guarda a expectativa
	e["snapshot"] = _snapshot(e)
	e["structures"] = int(ws().call("structure_count"))
	e["items"] = owned_counts()
	e["player"] = {"x": player.global_position.x, "y": player.global_position.y}
	e["stump_region"] = str(ws().call("storage_key_for", "overworld", Vector2(float(e["tree_stump"]["x"]), float(e["tree_stump"]["y"])))) if e.has("tree_stump") else ""
	_save_twice()
	write_json(EXPECT_0104, e)
	await finish()


## Grava tudo duas vezes: o arquivo principal, as regiões e o save do personagem ficam iguais ao .bak de cada um.
func _save_twice() -> void:
	save_all()
	ws().set("_master_dirty", true)
	var dirty: Dictionary = ws().get("_region_dirty")
	for key in ws().get("_regions").keys():
		dirty[key] = true
	save_all()
	game.save_now()


# ---------------------------------------------------------------- persist0104_b (teste 7)

func _check_reopened(e: Dictionary, label: String) -> void:
	var b: Node = world.call("get_building")
	var site_px := Vector2(Vector2i(int(e["house"][0]), int(e["house"][1])) * TILE) + Vector2(48, 48)
	await go_to(site_px)
	var pieces: Dictionary = b.get("pieces")
	var house_ok: int = 0
	for sid in e.get("house_ids", []):
		if pieces.has(str(sid)) and int(pieces[str(sid)].get("state")) == 2:
			house_ok += 1
	check("%s: casa 3 x 3 longe do início restaurada inteira (%d de %d peças)" % [label, house_ok, (e.get("house_ids", []) as Array).size()],
			house_ok == (e.get("house_ids", []) as Array).size() and house_ok == 30)
	var now: String = _snapshot(e)
	check("%s: árvores, pedras, borda, peças (porta e janela abertas, parede em construção), bancada e itens iguais" % label,
			now == str(e["snapshot"]), "" if now == str(e["snapshot"]) else "\n      gravado %s\n      agora   %s" % [e["snapshot"], now])
	check("%s: nenhum recurso duplicado" % label, _duplicate_ids() == 0)
	check("%s: mesmo número de estruturas gravadas (%d)" % [label, int(e["structures"])], int(ws().call("structure_count")) == int(e["structures"]))
	check("%s: itens do personagem iguais" % label, counts_key(owned_counts()) == counts_key(e["items"]))
	if e.has("cave_rock"):
		var rec: Dictionary = ws().call("get_region_record", str(e["cave_rock"]["key"]), str(e["cave_rock"]["id"]))
		check("%s: a pedra da gruta continua com o mesmo dano (registro da caverna)" % label, int(rec.get("hp", -1)) == int(e["cave_rock"]["hp"]))


func _phase_persist0104_b() -> void:
	await start_game()
	var e: Dictionary = read_json(EXPECT_0104)
	check("7 reabrir: expectativa da fase anterior", not e.is_empty())
	if e.is_empty():
		await finish()
		return
	check("7 reabrir: o jogador abre no mesmo lugar", player.global_position.distance_to(Vector2(float(e["player"]["x"]), float(e["player"]["y"]))) < 1.0,
			str(player.global_position))
	await _check_reopened(e, "7 reabrir")
	check("7 reabrir: abriu do arquivo principal (sem recuperação)", str(ws().get("recovered_from")) == "" and str(game.get("recovered_from")) == "")
	_save_twice()
	await finish()


# ---------------------------------------------------------------- recuperação pela cópia da gravação anterior

func _phase_recover_break() -> void:
	var e: Dictionary = read_json(EXPECT_0104)
	var master: String = SANDBOX + "world_save.json"
	var region: String = SANDBOX + "world/demo_world/%s.json" % str(e.get("stump_region", ""))
	var player_save: String = SANDBOX + "save_game.json"
	check("quebra: as cópias .bak existem e podem ser lidas (mundo, região do toco, personagem)",
			_parse_file(SANDBOX + "world_save.bak") is Dictionary and _parse_file(region.get_basename() + ".bak") is Dictionary
			and _parse_file(SANDBOX + "save_game.bak") is Dictionary)
	# Uma rotação que atravessa a troca do segundo pode mudar saved_at. Antes de
	# truncar, registrar a imagem exata e a prioridade de recuperação de cada arquivo.
	var expected := {}
	for file in [master, player_save]:
		var sha := FileAccess.get_sha256(file)
		var backup: String = file.get_basename()+".bak"
		var source: String = backup if FileAccess.get_sha256(backup)==sha else SANDBOX+"generations/"+sha+".data"
		check("candidato anterior ao dano " + file, not sha.is_empty() and FileAccess.get_sha256(source)==sha)
		expected[file] = {"sha":sha,"source":source}
	write_json(SANDBOX+"expected_recovery_0104.json",expected)
	var text: String = FileAccess.get_file_as_string(master)
	var f := FileAccess.open(master, FileAccess.WRITE)
	f.store_string(text.left(text.length() / 2))   # gravação cortada no meio
	f.close()
	f = FileAccess.open(region, FileAccess.WRITE)
	f.store_string("{\"version\": 1, \"nodes\": {\"x\"")
	f.close()
	f = FileAccess.open(player_save, FileAccess.WRITE)
	f.store_string("lixo")
	f.close()
	check("quebra: arquivo do mundo, região do toco e save do personagem estragados", not (_parse_file(master) is Dictionary)
			and not (_parse_file(region) is Dictionary) and not (_parse_file(player_save) is Dictionary))


func _invalid_copies(dir: String, prefix: String) -> Array:
	var out: Array = []
	for f in DirAccess.get_files_at(dir):
		if f.begins_with(prefix):
			out.append(f)
	return out


func _phase_recover0104() -> void:
	await start_game()
	var e: Dictionary = read_json(EXPECT_0104)
	var expected := read_json(SANDBOX+"expected_recovery_0104.json")
	for name in ["world_save.json","save_game.json"]:
		var file: String = SANDBOX+name
		var source: String = ws().get("recovered_from") if name=="world_save.json" else game.get("recovered_from")
		check("recuperação: origem verificada de "+name,source == expected[file].source,source.get_file())
		check("recuperação: bytes confirmados de "+name,FileAccess.get_sha256(file)==expected[file].sha)
	check("recuperação: o jogador é avisado", str(ws().get("load_notice")).contains("cópia"), str(ws().get("load_notice")))
	var bad_world: Array = _invalid_copies(_abs(SANDBOX), "world_save_invalido_")
	var bad_player: Array = _invalid_copies(_abs(SANDBOX), "save_game_invalido_")
	check("recuperação: os arquivos estragados foram guardados, não apagados (%s, %s)" % [str(bad_world), str(bad_player)],
			bad_world.size() == 1 and bad_player.size() == 1
			and FileAccess.get_file_as_string(SANDBOX + str(bad_player[0])) == "lixo")
	await _check_reopened(e, "recuperação")
	var region: String = SANDBOX + "world/demo_world/%s.json" % str(e.get("stump_region", ""))
	check("recuperação: a região do toco voltou da cópia (o toco não virou árvore de novo)",
			int((ws().get("stats") as Dictionary).get("regions_recovered", 0)) >= 1)
	var bad_region: Array = _invalid_copies(_abs(region.get_base_dir()), region.get_file().get_basename() + "_invalido_")
	check("recuperação: o arquivo estragado da região foi guardado (%s)" % str(bad_region), bad_region.size() == 1)
	save_all()
	check("recuperação: depois de gravar, os arquivos principais estão bons de novo",
			_parse_file(SANDBOX + "world_save.json") is Dictionary and _parse_file(region) is Dictionary
			and _parse_file(SANDBOX + "save_game.json") is Dictionary)
	_save_twice()
	await finish()


## Gravação interrompida bem no meio da troca: o atual já virou .bak e o temporário (completo) não assumiu o lugar.
func _phase_recover_tmp_break() -> void:
	var ok: bool = true
	for pair in [["world_save", true], ["save_game", false]]:
		var main_path: String = SANDBOX + str(pair[0]) + ".json"
		var data: Variant = _parse_file(main_path)
		ok = ok and data is Dictionary
		if not (data is Dictionary):
			continue
		var d: Dictionary = data
		d["teste_0104_marca"] = "tmp"
		if not bool(pair[1]):
			d["xp"] = int(d["xp"]) + 123
		var f := FileAccess.open(SANDBOX + str(pair[0]) + ".tmp", FileAccess.WRITE)
		f.store_string(JSON.stringify(d, "\t"))
		f.close()
		d["teste_0104_marca"] = "bak"
		f = FileAccess.open(SANDBOX + str(pair[0]) + ".bak", FileAccess.WRITE)
		f.store_string(JSON.stringify(d, "\t"))
		f.close()
		ok = ok and DirAccess.rename_absolute(_abs(main_path), _abs(SANDBOX + str(pair[0]) + "_antes_tmp0104.json")) == OK
	check("quebra (troca interrompida): sem arquivo principal, temporário completo e .bak presentes", ok
			and not FileAccess.file_exists(SANDBOX + "world_save.json") and not FileAccess.file_exists(SANDBOX + "save_game.json"))


func _phase_recover0104_tmp() -> void:
	await start_game()
	var e: Dictionary = read_json(EXPECT_0104)
	for key in ["world_save","save_game"]:
		var restored := _bytes(SANDBOX + key + ".json")
		var prior := _bytes(SANDBOX + key + "_antes_tmp0104.json")
		check("troca interrompida: %s ignora tmp e bak divergentes" % key,
				not restored.is_empty() and restored == prior and restored != _bytes(SANDBOX + key + ".tmp")
				and restored != _bytes(SANDBOX + key + ".bak"))
	check("troca interrompida: XP confirmado", game.to_dict().xp == _dict_file(SANDBOX + "save_game_antes_tmp0104.json").xp)
	await _check_reopened(e, "troca interrompida")
	save_all()
	check("troca interrompida: arquivos principais refeitos", _parse_file(SANDBOX + "world_save.json") is Dictionary
			and _parse_file(SANDBOX + "save_game.json") is Dictionary)
	await finish()


# ---------------------------------------------------------------- botão voltar do Android

func _phase_goback0104() -> void:
	await start_game()
	await go_to(spawn_feet())
	check("voltar: quit_on_go_back ligado (padrão do Godot): o jogo fecha logo depois do botão, sem WM_CLOSE_REQUEST",
			bool(get("quit_on_go_back")) and bool(ProjectSettings.get_setting("application/config/quit_on_go_back", true)))
	save_all()
	# 1) recurso: golpe e, ANTES do intervalo de gravação (0,6 s), o botão voltar
	equip_tool("basic_axe")
	var t: Node = nearest_generated(player.global_position, 0, -1, -1, 3)
	var id: String = str(t.get("node_id")) if t != null else ""
	var key: String = str(ws().call("storage_key_for", "overworld", t.position)) if t != null else ""
	var file: String = SANDBOX + "world/demo_world/%s.json" % key
	var hp0: int = int(t.get("hp")) if t != null else 0
	if t != null:
		player.global_position = t.global_position + Vector2(0, 18)
		await frames(2)
		var h: Node = player.get("harvester")
		h.call("set_interaction_target", t)
		h.call("try_harvest")
		await wait_until(func(): return int(t.get("hp")) < hp0, 3.0)
	var in_file_before: Dictionary = (_dict_file(file).get("nodes", {}) as Dictionary).get(id, {})
	check("voltar: (controle) o golpe ainda está só na memória, esperando a gravação", t != null and int(t.get("hp")) < hp0
			and bool(ws().call("is_dirty")) and int(in_file_before.get("hp", hp0)) == hp0)
	# 2) jogador: anda sem gravar; 3) personagem: ganha um item (gravação com intervalo)
	player.global_position += Vector2(3 * TILE, 0)
	var moved: Vector2 = player.global_position
	var logs_before: int = int(owned_counts().get("wood", 0))
	game.inventory.add_item("wood", 3)
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	var rec: Dictionary = (_dict_file(file).get("nodes", {}) as Dictionary).get(id, {})
	check("voltar: o golpe foi gravado no arquivo da região antes de fechar", t != null and int(rec.get("hp", -1)) == int(t.get("hp")) and not bool(ws().call("is_dirty")))
	var master: Dictionary = _dict_file(SANDBOX + "world_save.json")
	var pl: Dictionary = master.get("player", {})
	check("voltar: a posição do jogador foi gravada", Vector2(float(pl.get("x", 0)), float(pl.get("y", 0))).distance_to(moved) < 1.0,
			"%s x %s" % [str(pl), str(moved)])
	var sg: Dictionary = _dict_file(SANDBOX + "save_game.json")
	check("voltar: o item ganho foi gravado no save do personagem", int(saved_owned_counts(sg).get("wood", 0)) == logs_before + 3)
	await finish()


# ---------------------------------------------------------------- gravação que falha

func _phase_savefail0104() -> void:
	await start_game()
	await go_to(spawn_feet())
	save_all()
	save_all()
	var b: Node = world.call("get_building")
	var master: String = SANDBOX + "world_save.json"
	var bak: String = SANDBOX + "world_save.bak"
	var m0: PackedByteArray = _bytes(master)
	var b0: PackedByteArray = _bytes(bak)
	var pieces0: int = (b.get("pieces") as Dictionary).size()
	# o temporário não pode ser criado (no lugar dele há uma pasta): a gravação falha
	var block: String = _abs(SANDBOX + "world_save.tmp")
	DirAccess.make_dir_absolute(block)
	print("[TESTE] (a mensagem de erro \"não foi possível gravar o arquivo temporário\" logo abaixo é esperada: a gravação falha de propósito)")
	var st: Vector2i = src().call("spawn_tile_world")
	var data: Resource = game.building_pieces.get_piece("wood_floor_planks")
	for k in data.material_costs.keys():
		game.inventory.add_item(str(k), int(data.material_costs[k]))
	var items0: String = counts_key(owned_counts())
	var cell := Vector2i(-99999, 0)
	for r in range(3, 12):
		for dx in range(-r, r + 1):
			var c := st + Vector2i(dx, r)
			if cell.x == -99999 and bool((b.call("can_place", "wood_floor_planks", c, 0, false) as Dictionary)["ok"]):
				cell = c
	player.global_position = Vector2(cell * TILE) + Vector2(16, 70)
	await frames(1)
	var r1: Dictionary = b.call("place_piece", "wood_floor_planks", cell, 0, false)
	check("falha: com a gravação falhando, a peça NÃO é colocada e o motivo é dito", not bool(r1["ok"])
			and str(r1.get("reason", "")).contains("salvar"), str(r1))
	check("falha: nada foi gasto e nenhuma peça ficou", counts_key(owned_counts()) == items0 and (b.get("pieces") as Dictionary).size() == pieces0)
	check("falha: o arquivo do mundo e o .bak não mudaram", _bytes(master) == m0 and _bytes(bak) == b0)
	DirAccess.remove_absolute(block)   # a pasta criada por este teste (vazia)
	var r2: Dictionary = b.call("place_piece", "wood_floor_planks", cell, 0, false)
	check("falha: com a gravação de volta, a mesma peça é colocada", bool(r2["ok"]))
	check("falha: o arquivo anterior virou o .bak e o novo tem a peça", _bytes(bak) == m0
			and (_dict_file(master).get("structures", {}) as Dictionary).has(str(r2.get("sid", ""))))
	await finish()


# ---------------------------------------------------------------- formato do arquivo, mapas e .bak

## Como o dado fica depois de gravado e lido (no JSON todo número volta como decimal), sem a hora da gravação.
func _without_saved_at(d: Dictionary) -> Dictionary:
	var c: Dictionary = _as_read(d)
	c.erase("saved_at")
	return c


func _as_read(v: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(v))


func _phase_format0104() -> void:
	await start_game()
	await go_to(spawn_feet())
	var w: Node = ws()
	# estruturas variadas (ids com acento e aspas, números quebrados, listas e textos), como um save grande
	for i in 60:
		var sid: String = "bp_formato_%03d" % i
		if i == 7:
			sid = "bp_ação_\"aspas\"_\\barra"
		w.call("add_structure", sid, {"type": "building_piece", "structure_id": sid, "piece_id": "wood_floor_planks",
				"cell_x": -200 + i, "cell_y": 900 + (i % 5), "x": (-200 + i) * TILE + 16.5, "y": (900 + i % 5) * TILE + 16,
				"rotation": i % 4, "mirror": i % 2 == 0, "variant": 0, "placed_at": 1797000000 + i,
				"construction_state": "UNDER_CONSTRUCTION" if i % 3 == 0 else "COMPLETED", "construction_progress": i % 4,
				"construction_hits_required": 3, "material_type": "wood", "nota": "linha\nnova é ç", "lista": [1, 2.5, "três"]})
	var old_style: Variant = JSON.parse_string(JSON.stringify(w.call("to_dict"), "\t"))
	var new_text: String = w.call("master_text")
	var new_data: Variant = JSON.parse_string(new_text)
	check("formato: o texto novo é um JSON que pode ser lido", new_data is Dictionary)
	check("formato: mesmo conteúdo que a gravação antiga (JSON.stringify do to_dict)", new_data is Dictionary
			and _without_saved_at(new_data) == _without_saved_at(old_style))
	var keys: Array = ((new_data as Dictionary).get("structures", {}) as Dictionary).keys()
	var sorted: Array = keys.duplicate()
	sorted.sort()
	check("formato: estruturas na mesma ordem de antes (ids em ordem alfabética)", keys == sorted and keys.size() == int(w.call("structure_count")))
	# mudanças: troca (como a martelada), remove e acrescenta; o texto guardado nunca fica velho
	var rec: Dictionary = (w.call("get_structures") as Dictionary)["bp_formato_010"]
	rec["construction_progress"] = 3
	rec["construction_state"] = "COMPLETED"
	w.call("add_structure", "bp_formato_010", rec)
	w.call("remove_structure", "bp_formato_020")
	check("recusar peça sem célula bp_formato_999", not w.call("add_structure", "bp_formato_999", {"type": "building_piece", "x": 1.0, "y": 2.0, "piece_id": "wood_floor_planks"}))
	check("aceitar peça com célula bp_formato_999", w.call("add_structure", "bp_formato_999", {"type": "building_piece", "x": 48, "y": 80, "cell_x": 1, "cell_y": 2, "piece_id": "wood_floor_planks"}))
	new_data = JSON.parse_string(w.call("master_text"))
	var s2: Dictionary = (new_data as Dictionary).get("structures", {})
	check("formato: depois de trocar, remover e acrescentar, o texto acompanha (sem nada velho)",
			_without_saved_at(new_data) == _without_saved_at(w.call("to_dict")) and int((s2["bp_formato_010"] as Dictionary)["construction_progress"]) == 3
			and not s2.has("bp_formato_020") and s2.has("bp_formato_999"))
	# o arquivo gravado é lido por um estado do mundo novo exatamente igual
	w.call("save_now")
	var other: Node = WorldStateScript.new()
	root.add_child(other)
	other.call("setup", "demo_world")
	check("formato: o arquivo gravado é lido de novo com as mesmas estruturas", _as_read(other.call("get_structures")) == _as_read(w.call("get_structures"))
			and int(other.call("structure_count")) == int(w.call("structure_count")) and str(other.get("recovered_from")) == "")
	other.queue_free()
	# rotação do .bak: o .bak é sempre o arquivo anterior
	var before: PackedByteArray = _bytes(SANDBOX + "world_save.json")
	check("recusar peça sem célula bp_formato_998", not w.call("add_structure", "bp_formato_998", {"type": "building_piece", "x": 3.0, "y": 4.0, "piece_id": "wood_floor_planks"}))
	check("aceitar peça com célula bp_formato_998", w.call("add_structure", "bp_formato_998", {"type": "building_piece", "x": 112, "y": 144, "cell_x": 3, "cell_y": 4, "piece_id": "wood_floor_planks"}))
	w.call("save_now")
	check("formato: a cada gravação o arquivo anterior vira o .bak", _bytes(SANDBOX + "world_save.bak") == before
			and _bytes(SANDBOX + "world_save.json") != before)
	check("formato: nenhum temporário sobra depois de gravar", not FileAccess.file_exists(SANDBOX + "world_save.tmp"))
	# mapas: as estruturas guardam x, y GLOBAIS sem o mapa; isso só é seguro porque os mapas não se sobrepõem
	var srcs: Dictionary = world.get("_sources")
	var ids: Array = srcs.keys()
	var overlap: Array = []
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			if (srcs[ids[i]].get("bounds_tiles") as Rect2i).intersects(srcs[ids[j]].get("bounds_tiles") as Rect2i):
				overlap.append("%s x %s" % [ids[i], ids[j]])
	check("mapas: %d mapas, nenhum se sobrepõe a outro (as estruturas sem mapa não se misturam)" % ids.size(), ids.size() >= 4 and overlap.is_empty(), str(overlap))
	var k1: String = str(w.call("storage_key_for", "overworld", Vector2(100, 100)))
	var k2: String = str(w.call("storage_key_for", "cave_small", Vector2(100, 100)))
	check("mapas: o mesmo ponto em mapas diferentes vai para arquivos de região diferentes (%s, %s)" % [k1, k2], k1 != k2
			and k1.begins_with("overworld/") and k2.begins_with("cave_small/"))
	# dados inválidos (§16): o jogo ignora, avisa no registro e GUARDA à parte; nada é apagado sozinho
	w.call("save_now")
	w.set("_master_dirty", false)
	var md: Dictionary = _dict_file(SANDBOX + "world_save.json")
	var good: int = (md.get("structures", {}) as Dictionary).size()
	(md["structures"] as Dictionary)["bp_incompleta"] = {"type": "building_piece", "piece_id": "wood_floor_planks"}
	(md["structures"] as Dictionary)["bp_texto"] = "lixo"
	var f := FileAccess.open(SANDBOX + "world_save.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(md))
	f.close()
	var rdir: String = SANDBOX + "world/demo_world/overworld/"
	DirAccess.make_dir_recursive_absolute(_abs(rdir))
	f = FileAccess.open(rdir + "r_90_90.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 1, "world_id": "demo_world", "key": "overworld/r_90_90",
			"nodes": {"overworld:t_1_1": {"resource_id": "oak_tree", "hp": 1, "exhausted": false, "visual": "damaged", "exhausted_at": 0},
					"overworld:t_2_2": "lixo"}}))
	f.close()
	var damaged_master := _bytes(SANDBOX + "world_save.json")
	var damaged_region := _bytes(rdir + "r_90_90.json")
	var c: Node = WorldStateScript.new()
	root.add_child(c)
	c.call("setup", "demo_world")
	check("inválidos: as estruturas boas abrem e as 2 inválidas ficam fora do jogo", int(c.call("structure_count")) == good
			and not bool(c.call("has_structure", "bp_incompleta")))
	var reg: Dictionary = c.call("region_records", "overworld/r_90_90")
	check("região sem publicação não injeta nenhum nó", reg.is_empty() and c.session.blocked == "")
	c.set("_master_dirty", true)
	check("mestre restaurado volta a gravar", c.call("save_now"))
	c.queue_free()
	var mw := _invalid_copies(_abs(SANDBOX), "world_save_invalido_")
	var rr := _invalid_copies(_abs(rdir), "r_90_90_invalido_")
	check("mestre divergente preservado integralmente", mw.size() == 1 and _bytes(SANDBOX + mw[0]) == damaged_master
			and _dict_file(SANDBOX+"world_save.json").structures.size() == good)
	check("região avulsa preservada integralmente fora da partida", rr.size() == 1 and _bytes(rdir+rr[0]) == damaged_region
			and not FileAccess.file_exists(rdir+"r_90_90.json"))
	await finish()


# ---------------------------------------------------------------- mundos diferentes (teste 10)

func _phase_worlds0104() -> void:
	await start_game()
	await go_to(spawn_feet())
	var a: Node = ws()
	# mundo A (o do jogo): uma árvore com dano e uma estrutura
	equip_tool("basic_axe")
	var t: Node = nearest_generated(player.global_position, 0, -1, -1, 3)
	await harvest_hit(t)
	var key: String = str(a.call("storage_key_for", "overworld", t.position))
	var id: String = str(t.get("node_id"))
	check("recusar peça sem célula bp_mundo_a", not a.call("add_structure", "bp_mundo_a", {"type": "building_piece", "x": 5.0, "y": 6.0, "piece_id": "wood_floor_planks"}))
	check("aceitar peça com célula bp_mundo_a", a.call("add_structure", "bp_mundo_a", {"type": "building_piece", "x": 176, "y": 208, "cell_x": 5, "cell_y": 6, "piece_id": "wood_floor_planks"}))
	save_all()
	save_all()
	var a_region: String = SANDBOX + "world/demo_world/%s.json" % key
	var a_bytes: PackedByteArray = _bytes(a_region)
	var a_structures: int = int(a.call("structure_count"))
	# mundo B, com outro id, no mesmo jogo
	var b: Node = WorldStateScript.new()
	root.add_child(b)
	b.call("setup", "mundo_teste_b")
	check("B abre vazio sem ler o mestre de A", b.structure_count() == 0 and b.session.root != a.session.root and b.session.blocked == "")
	var original := _bytes(SANDBOX+"world_save.json")
	var b_nodes: Dictionary = b.call("region_records", key)
	check("10 mundos: o mundo B não vê o dano da árvore do A", not b_nodes.has(id))
	b_nodes[id] = {"resource_id": "teste", "hp": 1, "exhausted": false, "visual": "damaged", "exhausted_at": 0}
	(b.get("_region_dirty") as Dictionary)[key] = true
	check("recusar peça sem célula bp_mundo_b", not b.call("add_structure", "bp_mundo_b", {"type": "building_piece", "x": 7.0, "y": 8.0, "piece_id": "wood_floor_planks"}))
	check("aceitar peça com célula bp_mundo_b", b.call("add_structure", "bp_mundo_b", {"type": "building_piece", "x": 240, "y": 272, "cell_x": 7, "cell_y": 8, "piece_id": "wood_floor_planks"}))
	check("publicar B", b.call("save_now"))
	b.set_map_value("overworld","second",true)
	check("regravar B", b.call("save_now"))
	check("região de B na raiz isolada", _dict_file(b.session.path(key)).world_id == "mundo_teste_b"
			and _dict_file(b.session.path(key)).nodes[id].hp == 1)
	check("mestre de A inalterado", original == _bytes(SANDBOX+"world_save.json"))
	check("10 mundos: o arquivo de região do A não foi tocado", _bytes(a_region) == a_bytes)
	b.queue_free()
	# o A reabre (um estado novo, como abrir o jogo): o mestre de A não precisou de recuperação
	var a2: Node = WorldStateScript.new()
	root.add_child(a2)
	a2.call("setup", "demo_world")
	check("10 mundos: o A reabre com as estruturas dele (sem rollback), sem as do B",
			int(a2.call("structure_count")) == a_structures and bool(a2.call("has_structure", "bp_mundo_a"))
			and not bool(a2.call("has_structure", "bp_mundo_b")) and str(a2.get("recovered_from")) == "")
	var rec: Dictionary = a2.call("get_region_record", key, id)
	check("10 mundos: o A continua com o dano dele na árvore", int(rec.get("hp", -1)) == int(t.get("hp")))
	a2.queue_free()
	await frames(2)
	# o jogo (A) grava de novo: o arquivo principal volta a ser do A
	a.set("_master_dirty", true)
	save_all()
	check("10 mundos: depois de o A gravar, o arquivo principal é do A", str(_dict_file(SANDBOX + "world_save.json").get("world_id", "")) == "demo_world")
	await finish()
