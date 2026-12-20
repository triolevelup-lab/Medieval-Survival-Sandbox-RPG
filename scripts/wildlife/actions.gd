extends Node
## Usa a mesma zona das ações de coleta e construção, com alvos e custos revalidados no toque.
var main
var sim
var panel: VBoxContainer
var patch := ""
var post: Node
var buttons := []
var actions := []
var chosen := ""


func setup(scene) -> void:
	main = scene
	sim = main.world.wildlife
	sim.world.chunks.chunk_unloaded.connect(_chunk_gone)
	panel = VBoxContainer.new()
	main.hud.get_node("Root").add_child(panel)
	panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	panel.offset_left = -216
	panel.offset_right = -106
	panel.offset_top = -162
	panel.offset_bottom = -30
	panel.alignment = BoxContainer.ALIGNMENT_END
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 3:
		var b := Button.new()
		b.custom_minimum_size = Vector2(108,34)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(b)
		main.hud.ui_touch.register(b,act.bind(i))
		buttons.append(b)
	panel.hide()


func _chunk_gone(_chunk: Vector2i) -> void:
	if not sim.grass.has(patch):
		patch = ""
	if not is_instance_valid(post) or post.is_queued_for_deletion():
		post = null


func select(point: Vector2) -> bool:
	patch = ""
	post = null
	var player = sim.world.player
	if sim.mount != "":
		return true
	var best
	var distance := INF
	for a in sim.live.values():
		if a.is_dead or a.held_by!="":
			continue
		var area := Rect2(a.global_position+a.origin,a.region.size*.5).grow(6)
		var d := point.distance_to(area.get_center())
		if (d < 14 or area.has_point(point)) and d < distance:
			distance = d
			best = a
	if best == null and sim.lead != "":
		var n = main.world.resource_node_at(point)
		var piece = main.building.piece_at(point,false,false)
		if n != null and n.get_required_tool()==1:
			post = n
		elif piece != null and piece.data.piece_id in ["wood_fence","wood_fence_reinforced"]:
			post = piece
		if post != null:
			best = sim.live.get(sim.lead)
	if best == null:
		for key in sim.grass:
			if not sim.records.has(key) and point.distance_to(sim.grass[key].global_position-Vector2(0,9))<14:
				patch = key
				break
	if best == null and patch == "":
		return false
	main._select_construction("")
	player.harvester.clear_interaction_target()
	player.set_target(best)
	return true


func _process(_delta: float) -> void:
	panel.hide()
	var hud = main.hud
	var p = main.world.player
	if p.dead or main.world.is_traveling() or hud.any_window_open() or hud.is_building_ui_active() or hud.placement_bar.visible or hud.build_action_button.visible or hud.harvest_button.visible or hud.is_modal_open():
		return
	var list := []
	chosen = ""
	var a = p.target
	if sim.mount!="":
		chosen = sim.mount
		list = ["DESMONTAR"]
	elif sim.grass.has(patch) and not sim.records.has(patch):
		list = ["COLETAR"]
	elif is_instance_valid(a) and a.has_method("protected") and not a.is_dead:
		chosen = a.uid
		if a.row.tie!="":
			if is_instance_valid(post) and a.row.tie=="player":
				list.append("PRENDER AQUI")
			if a.profile.tameable and a.row.ko<=0 and a.row.trust<3 and not a.row.young:
				list.append("ACALMAR")
			list.append("SOLTAR" if a.row.tie=="player" else "DESAMARRAR")
		elif a.row.ko>0:
			list = ["AMARRAR"]
		elif a.row.trust>=3:
			list = ["MONTAR","SELA","RÉDEAS"]
	actions = list
	panel.visible = not list.is_empty()
	for i in buttons.size():
		buttons[i].visible = i < list.size()
		if i < list.size():
			buttons[i].text = list[i]
			if list[i]=="ACALMAR" and a.row.calm>0:
				buttons[i].text = "Aguarde %ds"%ceili(a.row.calm)
			elif list[i] in ["SELA","RÉDEAS"]:
				var slot := "saddle" if list[i]=="SELA" else "reins"
				buttons[i].text = ("− " if a.row[slot] else "+ ")+list[i]


func act(i: int) -> void:
	if not panel.visible or i >= actions.size():
		return
	if actions[i]=="COLETAR":
		if sim.collect(patch):
			patch = ""
	elif sim.live.has(chosen):
		if not sim.interact(sim.live[chosen],actions[i],post):
			sim.game.notice.emit("Ação indisponível. Confira a distância e o equipamento.","warning")
