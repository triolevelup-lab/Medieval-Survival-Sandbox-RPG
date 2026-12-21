extends "res://tests/wildlife_field.gd"
## Godot 4.3, --fixed-fps 60 -- --test-saves --phase=prepare, depois reopen
## no mesmo XDG. A fase synthetic usa uma segunda pasta isolada.
const Schema = preload("res://scripts/systems/save_schema.gd")
const Tether = preload("res://scripts/wildlife/tether.gd")
const UID := "recovery_sheep"


func _run() -> void:
	await start_game()
	sim = world.wildlife
	inv = game.inventory
	await frames(24)
	sim.set_physics_process(false)
	base = player.global_position
	match phase:
		"prepare":
			await _defeat()
		"reopen":
			_check_release()
		"synthetic":
			_schema()
			_geometry()
			await _blocked()
		_:
			check("fase conhecida", false)
	await finish()


func _check_release() -> void:
	var row: Dictionary = sim.records.get(UID, {})
	check("identidade e vida preservadas", row.get("type") == "sheep" and row.hp > 0)
	check("sem ponta pendente", sim.lead == "" and row.get("tie") == "" and not row.get("release_pending", false))
	check("corda devolvida uma única vez", not sim.release_missing() and inv.get_count("rope") == 1)
	check("controle livre após a derrota", not player.dead and sim.mount == "" and not sim.live.has(UID))


func _defeat() -> void:
	var far := base + Vector2(8200, 0)
	world._enter_map("overworld", far)
	await frames(4)
	if not check("ovelha longe do renascimento", place(UID, "sheep", far)):
		return
	var a = sim.live[UID]
	player.global_position = a.position + Vector2(3, 0)
	a.row.ko = 30
	inv.add_item("rope", 1)
	if not check("amarração paga", sim.interact(a, "AMARRAR") and inv.get_count("rope") == 0):
		return
	# A gravação da devolução falha. Manter a falha até a descarga da ovelha
	# para testar o caminho que precisa trabalhar somente com o registro.
	game.session.fault = "commit"
	player._die()
	check("falha preserva o custo", sim.lead == UID and inv.get_count("rope") == 0)
	sim.set_physics_process(true)
	await frames(240)
	check("renascimento distante", not player.dead and not sim.live.has(UID) and player.global_position.distance_to(far) > 4000)
	check("sem pagamento durante a falha", sim.lead == UID and inv.get_count("rope") == 0)
	game.session.fault = ""
	await frames(150)
	_check_release()
	world._on_before_world_save()
	check("geração posterior gravada", ws().commit_action("wildlife_recovered"))


func _schema() -> void:
	var a = specimen("horse", base + Vector2(30, 0))
	var row: Dictionary = a.row.duplicate(true)
	row.trust = 3
	row.mounted = true
	var data := Schema.parse(ws().master_bytes())
	data.maps = {"overworld": {"wildlife_v1": {"x": row}}}
	check("montaria no mapa do jogador", Schema.valid(Schema.WORLD, data, data.world_id))
	data.maps["cave_large"] = {"wildlife_v1": {"y": row}}
	check("recusar controle em dois mapas", not Schema.valid(Schema.WORLD, data, data.world_id))
	for field in ["hunger", "claimed", "post_x", "neck_x", "vacancy", "release_pending"]:
		var bad := row.duplicate(true)
		bad[field] = "?"
		check("recusar campo inválido " + field, not Catalog.valid({"x": bad}))
	check("capim sem vaga de reposição", not Catalog.valid({"grass_1": {"type":"grass", "cut":true, "vacancy":5}}))


func _blocked() -> void:
	var tree
	for n in cm().nodes_near(Rect2(base - Vector2.ONE * 480, Vector2.ONE * 960)):
		if n.has_method("get_required_tool") and n.get_required_tool() == 1 and not n.is_exhausted() and n.get_blocking_rect().has_area():
			tree = n
			break
	if not check("árvore sólida", tree != null):
		return
	# Simula uma posição antiga que agora coincide com o tronco.
	var pos: Vector2 = tree.get_blocking_rect().get_center()
	var horse = specimen("horse", pos)
	var key: String = horse.uid
	horse.row.trust = 3
	horse.row.saddle = true
	sim.remember(horse)
	sim.despawn(horse)
	await frames(3)
	for i in 2:
		sim.populate(cm().chunk_of_pos(pos))
	check("não carregar o corpo no tronco", not sim.live.has(key))
	check("preservar registro e arreios", sim.records.has(key) and sim.records[key].trust == 3 and sim.records[key].saddle)


func _geometry() -> void:
	var block := Rect2(20, -10, 12, 20)
	var a := Vector2.ZERO
	var b := Vector2(75, 0)
	check("segmento vertical colinear", Tether.crosses(block, Vector2(20, -12), Vector2(20, 30)))
	check("segmento paralelo distinto", not Tether.crosses(block, Vector2(19, -12), Vector2(19, 30)))
	check("toque em quina", Tether.crosses(block, a, block.position))
	check("ambos os extremos internos", Tether.crosses(block, Vector2(21, 0), Vector2(22, 0)))
	check("ponto interno", Tether.crosses(block, block.get_center(), block.get_center()))
	check("extremo inalcançável", Tether.solve(a, block.get_center(), [block]).is_empty())
	var post := Tether.face(block, b)
	check("gancho para fora", not block.has_point(post) and Tether.clear(post, b, [block]))
	var path := Tether.solve(a, b, [block])
	var safe := path.size() >= 3 and Tether.length_of(path) <= Tether.LIMIT
	for i in range(1, path.size()):
		safe = safe and Tether.clear(path[i-1], path[i], [block])
	check("desvio dentro do comprimento e sem cruzar o poste", safe)
	# Oito segmentos de uma única parede ainda precisam de só duas curvas.
	var wall := []
	for i in 8:
		wall.append(Rect2(10 + 8*i, -3, 8, 6))
	path = Tether.solve(a, Vector2(100, 0), wall)
	safe = path.size() >= 3 and Tether.length_of(path) <= Tether.LIMIT
	for i in range(1, path.size()):
		safe = safe and Tether.clear(path[i-1], path[i], wall)
	check("contornar oito peças contíguas com poucas quinas", safe)
	# Um desvio cabe nos 128 pixels e pode encontrar um segundo obstáculo
	# a mais de 36 pixels do segmento direto.
	var leash := Tether.new()
	leash.obstacles(sim, base, base + Vector2(80, 0), {"tie": "player", "anchor": ""})
	var upper := Rect2(base + Vector2(30, -42), Vector2(18, 5))
	var solids := [Rect2(base + Vector2(34, -38), Vector2(12, 78))]
	if leash._box.intersects(upper):
		solids.append(upper)
	path = Tether.solve(base, base + Vector2(80, 0), solids)
	safe = path.size() >= 3 and Tether.length_of(path) <= Tether.LIMIT
	for i in range(1, path.size()):
		safe = safe and Tether.clear(path[i-1], path[i], [upper, solids[0]])
	check("considerar segundo obstáculo fora da faixa estreita", safe)
