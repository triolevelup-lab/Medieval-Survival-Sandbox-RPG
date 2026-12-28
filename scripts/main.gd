extends Node
## Cena principal: liga o mundo, o jogador e a interface (HUD).
## 0.6: liga também o modo de posicionamento de estruturas e a interação com a bancada de trabalho.
## 0.7: Bancada de Construção, modo de posicionamento das peças (girar, espelhar, ajustar), modo de edição
## (mover, girar, demolir) e portas/janelas/portões que abrem com um toque.
## 0.7.1: construção manual. Peça colocada fica em construção; tocar nela a seleciona (painel + botão CONSTRUIR)
## e cada toque em CONSTRUIR, com o Martelo de Construção equipado, dá uma martelada.

const PlacementController = preload("res://scripts/world/placement_controller.gd")
const BuildingPlacement = preload("res://scripts/building/building_placement_controller.gd")
const BuildingSystemScript = preload("res://scripts/building/building_system.gd")
const BuildingInteraction = preload("res://scripts/building/building_interaction.gd")
const ConstructionWorker = preload("res://scripts/building/construction_worker.gd")

@onready var world: Node2D = $World
@onready var hud: CanvasLayer = $HUD

var fauna_actions
var placement: PlacementController
var build_placement: BuildingPlacement
var building: Node
## Modo de edição de construções (aberto pela Bancada de Construção) e peça selecionada nele.
var _edit_mode: bool = false
var _edit_selected: String = ""
var _pending_demolish: String = ""
## 0.7.1: construção em andamento selecionada (painel + CONSTRUIR). "" = nenhuma.
var selected_building_structure_id: String = ""
var worker: ConstructionWorker
var _last_placed_sid: String = ""


func _enter_tree() -> void:
	Game.start_classic()


func _ready() -> void:
	if not world.save_ready or Game.session == null or Game.session.blocked != "" or Game.session.world_id != world.world_id:
		get_tree().paused = true
		var reason: String = Game.session.blocked if Game.session != null and Game.session.blocked != "" else "Não foi possível abrir a partida."
		Game.notice.emit(reason, "warning")
		hud.show_save_blocked(reason)   # 0.10.7: saída na tela (tentar de novo ou sair), sem apagar nada
		return
	var player = world.get_player()
	hud.bind_player(player)
	fauna_actions = preload("res://scripts/wildlife/actions.gd").new()
	add_child(fauna_actions)
	fauna_actions.setup(self)
	hud.move_vector_changed.connect(player.set_touch_vector)
	hud.attack_pressed.connect(func() -> void: player.try_attack())
	hud.attack_held.connect(func() -> void: player.try_attack(true))
	hud.world_tapped.connect(_on_world_tapped)
	player.target_changed.connect(hud.on_target_changed)
	# Coleta: o botão COLETAR do HUD chama o coletor do jogador; o painel do recurso acompanha o alvo de interação.
	hud.harvest_pressed.connect(func() -> void: player.harvester.try_harvest())
	hud.bind_harvester(player.harvester)
	# Posicionamento de estruturas (botão COLOCAR do inventário -> prévia no mundo -> CONFIRMAR/CANCELAR).
	placement = PlacementController.new()
	placement.name = "Placement"
	add_child(placement)
	placement.setup(world, player)
	placement.started.connect(func(_item_id: String) -> void: hud.show_placement(true))
	placement.finished.connect(func(_placed: bool) -> void: hud.show_placement(false))
	placement.status_changed.connect(hud.set_placement_status)
	hud.place_requested.connect(_on_place_requested)
	hud.placement_confirm_pressed.connect(placement.confirm)
	hud.placement_cancel_pressed.connect(placement.cancel)
	hud.world_dragged.connect(_on_world_dragged)
	# 0.7: construção
	building = world.get_building()
	build_placement = BuildingPlacement.new()
	build_placement.name = "BuildPlacement"
	add_child(build_placement)
	build_placement.setup(world, player, building)
	build_placement.started.connect(_on_build_started)
	build_placement.finished.connect(_on_build_finished)
	build_placement.status_changed.connect(func(t: String, ok: bool, cost: String) -> void: hud.building_hud.set_status(t, ok, cost))
	# 0.7.1: colocar não constrói mais sozinho (a martelada é do jogador, com o martelo)
	building.piece_built.connect(func(node: Node2D) -> void: _last_placed_sid = node.structure_id)
	building.piece_completed.connect(_on_piece_completed)
	building.changed.connect(_on_building_changed)
	building.view_leaving.connect(_on_view_leaving)
	worker = ConstructionWorker.new()
	worker.name = "ConstructionWorker"
	add_child(worker)
	worker.setup(building, player)
	worker.work_done.connect(_on_work_done)
	hud.bind_building(building)
	hud.build_action_pressed.connect(_on_build_action)
	hud.build_requested.connect(_on_build_requested)
	hud.edit_requested.connect(_enter_edit_mode)
	var bh = hud.building_hud
	bh.nudge_pressed.connect(func(d: Vector2i) -> void: build_placement.nudge(d))
	bh.rotate_pressed.connect(func(dir: int) -> void: build_placement.rotate(dir))
	bh.mirror_pressed.connect(func() -> void: build_placement.toggle_mirror())
	bh.confirm_pressed.connect(func() -> void: build_placement.confirm())
	bh.cancel_pressed.connect(func() -> void: build_placement.cancel())
	bh.edit_action.connect(_on_edit_action)
	bh.dialog_answered.connect(_on_dialog_answered)
	# Aviso, se o arquivo do mundo não pôde ser usado (a interface já está ligada ao Game.notice).
	var world_notice: String = world.get_world_notice()
	if world_notice != "":
		Game.notice.emit(world_notice, "warning")
	var migration_notice: String = world.get_migration_notice()
	if migration_notice != "":
		Game.notice.emit(migration_notice, "info")


func _to_world(viewport_pos: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * viewport_pos


func _on_place_requested(item_id: String) -> void:
	if world.wildlife.mount != "":
		Game.notice.emit("Desmonte para construir.","warning")
		return
	hud.close_all_windows()
	if _edit_mode:
		_exit_edit_mode()
	placement.start(item_id)


func _on_world_dragged(viewport_pos: Vector2) -> void:
	if placement.is_active():
		placement.move_to(_to_world(viewport_pos))
	elif build_placement.is_active():
		build_placement.set_target(_to_world(viewport_pos))


## Toque na área de jogo. Prioridade: fauna e âncora > inimigo > bancada > construção em andamento >
## porta/janela/portão pronto > passagem de caverna (0.8.0) > árvore/pedra > capim > limpar.
## Os alvos são independentes: tocar numa árvore NÃO muda o inimigo selecionado.
## No modo de posicionamento, o toque só move a prévia. No modo de edição, o toque escolhe uma peça construída.
func _on_world_tapped(viewport_pos: Vector2) -> void:
	var player = world.get_player()
	if player.dead:
		return
	var world_pos: Vector2 = _to_world(viewport_pos)
	if placement.is_active():
		placement.move_to(world_pos)
		return
	if build_placement.is_active():
		build_placement.set_target(world_pos)
		return
	if hud.is_modal_open():
		return
	if _edit_mode:
		_select_for_edit(building.piece_at(world_pos, true, true))
		return
	if fauna_actions.select(world_pos):
		return
	var enemy = world.enemy_at(world_pos)
	if enemy != null:
		player.set_target(enemy)
		return
	var structure = world.structure_at(world_pos)
	if structure != null:
		_interact_with_structure(structure, player)
		return
	var unfinished = building.unfinished_piece_at(world_pos)
	if unfinished != null:
		_select_construction(unfinished.structure_id)
		return
	var piece = building.piece_at(world_pos, false, false)
	if BuildingInteraction.is_interactive(piece) and piece.state == 2:
		_select_construction("")
		var msg: String = BuildingInteraction.toggle(building, piece, player)
		if msg != "":
			Game.notice.emit(msg, "warning")
		return
	var link = world.link_at(world_pos)
	if link != null:
		_select_construction("")
		_use_link(link, player)
		return
	var resource_node = world.resource_node_at(world_pos)
	if resource_node != null:
		_select_construction("")
		player.harvester.set_interaction_target(resource_node)
		return
	if fauna_actions.select_grass(world_pos):
		return
	player.clear_target()
	player.harvester.clear_interaction_target()
	_select_construction("")


## 0.8.0: entrada/saída de caverna tocada: perto entra; longe, avisa.
func _use_link(link: Node, player: Node2D) -> void:
	player.call("face_towards", link.global_position)
	if not bool(link.call("is_in_reach", player.global_position)):
		player.call("say", "Chegue mais perto da passagem.")
		return
	var reason: String = world.travel_through(link)
	if reason != "":
		Game.notice.emit(reason, "warning")


## Bancada tocada: perto abre a janela (de trabalho ou de construção); longe, avisa.
func _interact_with_structure(structure: Node, player: Node2D) -> void:
	structure.call("flash")
	var is_construction: bool = str(structure.call("get_structure_type")) == "construction_bench"
	if not bool(structure.call("is_in_reach", player.global_position)):
		Game.notice.emit("Aproxime-se da bancada de construção." if is_construction else "Aproxime-se da bancada.", "warning")
		return
	player.call("face_towards", structure.global_position)
	if is_construction:
		hud.open_construction(structure)
	else:
		hud.open_crafting_table(structure)


# ---------------------------------------------------------------- construção

func _on_build_requested(piece_id: String) -> void:
	if placement.is_active():
		placement.cancel()
	build_placement.start_place(piece_id)


func _on_build_started(_mode: int) -> void:
	hud.set_building_mode(true, false, build_placement.can_rotate(), build_placement.can_mirror())


func _on_build_finished(_done: bool) -> void:
	if _edit_mode:
		_select_for_edit(null)
		hud.set_building_mode(false, true)
	else:
		hud.set_building_mode(false, false)
		# a última peça colocada (ainda em construção) já fica selecionada para o martelo
		if _last_placed_sid != "" and building.unfinished_piece(_last_placed_sid) != null:
			_select_construction(_last_placed_sid)
	_last_placed_sid = ""


# ---------------------------------------------------------------- construção manual (0.7.1)

## Seleciona a construção em andamento (ou "" para nenhuma). Tira a árvore/pedra selecionada (são exclusivos).
func _select_construction(sid: String) -> void:
	if selected_building_structure_id != "" and selected_building_structure_id != sid:
		var old = building.pieces.get(selected_building_structure_id, null)
		if old != null and is_instance_valid(old):
			old.call("set_selected", false)
	if sid != "" and building.unfinished_piece(sid) == null:
		sid = ""
	selected_building_structure_id = sid
	if sid != "":
		var player = world.get_player()
		player.harvester.clear_interaction_target()
		building.pieces[sid].call("set_selected", true)
	hud.set_construction_target(sid)


func _on_view_leaving(sid: String, node: Node2D) -> void:
	if sid == selected_building_structure_id:
		_select_construction("")
	if sid == _edit_selected:
		_select_for_edit(null)
	if sid == _pending_demolish:
		_pending_demolish = ""
	if sid == build_placement.moving_sid:
		build_placement.cancel()
	if node.is_in_group("structures") and (hud.crafting_table_window.get_bench() == node or hud.construction_window.get_bench() == node):
		hud.close_all_windows()


func _on_build_action() -> void:
	if selected_building_structure_id == "":
		return
	if building.unfinished_piece(selected_building_structure_id) == null:
		_select_construction("")
		return
	worker.try_work(selected_building_structure_id)


func _on_work_done(result: Dictionary) -> void:
	if not bool(result.get("ok", false)):
		var reason: String = str(result.get("reason", ""))
		if reason != "":
			world.get_player().call("say", reason)
			if reason.begins_with("Não foi possível salvar"):
				Game.notice.emit(reason, "warning")


func _on_piece_completed(node: Node2D) -> void:
	Game.notice.emit("Construção concluída: %s!" % node.data.display_name, "info")
	if node.structure_id == selected_building_structure_id:
		node.call("set_selected", false)
		_select_construction("")


## Algo mudou nas construções (colocar, mover, demolir...): a seleção some se a peça não está mais em construção.
func _on_building_changed() -> void:
	if selected_building_structure_id != "" and building.unfinished_piece(selected_building_structure_id) == null:
		_select_construction("")


# ---------------------------------------------------------------- modo de edição

func _enter_edit_mode() -> void:
	_select_construction("")
	_edit_mode = true
	_edit_selected = ""
	hud.set_building_mode(false, true)
	hud.building_hud.set_edit_selection("")
	Game.notice.emit("Modo de edição: toque numa peça construída.", "info")


func _exit_edit_mode() -> void:
	_select_for_edit(null)
	_edit_mode = false
	hud.set_building_mode(false, false)


func _select_for_edit(piece: Node2D) -> void:
	if _edit_selected != "" and building.pieces.has(_edit_selected):
		building.pieces[_edit_selected].call("set_selected", false)
	_edit_selected = ""
	if piece == null:
		hud.building_hud.set_edit_selection("")
		return
	_edit_selected = piece.structure_id
	piece.call("set_selected", true)
	var d = piece.data
	hud.building_hud.set_edit_selection("%s (%s) - escolha uma ação" % [d.display_name, d.material_label()])


func _on_edit_action(action: String) -> void:
	match action:
		"exit":
			_exit_edit_mode()
			return
		"deselect":
			_select_for_edit(null)
			return
	if _edit_selected == "" or not building.pieces.has(_edit_selected):
		_select_for_edit(null)
		return
	var piece: Node2D = building.pieces[_edit_selected]
	var player: Node2D = world.get_player()
	if player.global_position.distance_to(piece.global_position) > BuildingSystemScript.BUILD_RANGE:
		Game.notice.emit("Longe demais. Aproxime-se da peça.", "warning")
		return
	match action:
		"move":
			var sid: String = _edit_selected
			building.pieces[sid].call("set_selected", false)
			_edit_selected = ""
			build_placement.start_move(sid)
		"rotate":
			var r: Dictionary = building.rotate_piece(_edit_selected)
			if bool(r["ok"]):
				Game.notice.emit("Peça girada.", "info")
				_select_for_edit(building.pieces.get(_edit_selected, null))
			else:
				Game.notice.emit(str(r["reason"]), "warning")
		"demolish":
			var refund: Dictionary = piece.data.get_refund()
			var parts := PackedStringArray()
			for id in refund.keys():
				parts.append("%d %s" % [int(refund[id]), Game.items.get_display_name(str(id))])
			var extra: String = "Devolve: " + ", ".join(parts) + "." if not parts.is_empty() else "Não devolve material."
			_pending_demolish = _edit_selected
			hud.building_hud.ask("Tem certeza de que deseja demolir esta estrutura?", "%s. %s" % [piece.data.display_name, extra])


func _on_dialog_answered(yes: bool) -> void:
	var sid: String = _pending_demolish
	_pending_demolish = ""
	if not yes or sid == "":
		return
	var r: Dictionary = building.demolish(sid)
	if bool(r["ok"]):
		_edit_selected = ""
		hud.building_hud.set_edit_selection("")
		var msg: String = "Estrutura demolida."
		if str(r.get("refund", "")) != "":
			msg += " Recuperado: %s." % str(r["refund"])
		Game.notice.emit(msg, "info")
	else:
		Game.notice.emit(str(r["reason"]), "warning")


# ---------------------------------------------------------------- teclado (testes no computador)

## R gira (Shift+R para o outro lado), setas ajustam, F espelha, Enter confirma, Esc cancela / sai da edição.
func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if build_placement.is_active():
		match key.physical_keycode:
			KEY_R:
				build_placement.rotate(-1 if key.shift_pressed else 1)
			KEY_F:
				build_placement.toggle_mirror()
			KEY_LEFT:
				build_placement.nudge(Vector2i(-1, 0))
			KEY_RIGHT:
				build_placement.nudge(Vector2i(1, 0))
			KEY_UP:
				build_placement.nudge(Vector2i(0, -1))
			KEY_DOWN:
				build_placement.nudge(Vector2i(0, 1))
			KEY_ENTER, KEY_KP_ENTER:
				build_placement.confirm()
			KEY_ESCAPE:
				build_placement.cancel()
			_:
				return
		get_viewport().set_input_as_handled()
	elif _edit_mode and key.physical_keycode == KEY_ESCAPE and not hud.building_hud.is_dialog_open():
		_exit_edit_mode()
		get_viewport().set_input_as_handled()
	elif key.physical_keycode == KEY_B and not _edit_mode and not hud.is_modal_open() and not hud.any_window_open():
		_on_build_action()   # B = CONSTRUIR (teste no computador)
		get_viewport().set_input_as_handled()
