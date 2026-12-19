extends CanvasLayer
## Interface do jogo: vida, nível e XP do jogador, alvo selecionado, controles de toque,
## botões do inventário/personagem, avisos de recompensa e as janelas de inventário e personagem.
## Coleta: painel do recurso selecionado (nome, resistência, ferramenta) e o botão HARVEST,
## que só aparecem enquanto há uma árvore ou pedra selecionada.
## 0.6: janela da bancada de trabalho (modal, 3x3), barra do modo de posicionamento (CONFIRMAR/CANCELAR)
## e regra de uma janela por vez (inventário, personagem e bancada nunca ficam abertos juntos).
## 0.7.1: construção selecionada (peça em construção): painel com o progresso e o botão CONSTRUIR, no mesmo
## lugar do HARVEST. Os dois nunca aparecem juntos.

signal move_vector_changed(vector: Vector2)
signal attack_pressed
signal attack_held
signal world_tapped(viewport_position: Vector2)
signal world_dragged(viewport_position: Vector2)
signal harvest_pressed
## 0.6: pedidos que a cena principal repassa ao controle de posicionamento.
signal place_requested(item_id: String)
signal placement_confirm_pressed
signal placement_cancel_pressed
## 0.7: pedidos da Bancada de Construção (a cena principal liga ao modo de posicionamento/edição).
signal build_requested(piece_id: String)
signal edit_requested
## 0.7.1: botão CONSTRUIR (uma martelada na construção selecionada).
signal build_action_pressed

const HarvestRules = preload("res://scripts/harvesting/harvest_rules.gd")
const CraftingRecipe = preload("res://scripts/data/crafting_recipe.gd")
const BuildingHud = preload("res://scripts/ui/building_hud.gd")
const SaveBlockedPanel = preload("res://scripts/ui/save_blocked_panel.gd")

const HINT_SECONDS := 12.0
const HINT_SWITCH_SECONDS := 6.0
const HINT_SECOND_TEXT := "Toque numa árvore ou pedra e aperte HARVEST."
const FEED_SECONDS := 3.0
const MAX_FEED_LINES := 5
const COLOR_XP := Color(0.62, 0.78, 1.0)
const COLOR_LOOT := Color(0.75, 0.95, 0.7)
const COLOR_INFO := Color(0.96, 0.92, 0.76)
const COLOR_WARNING := Color(1.0, 0.7, 0.45)
const COLOR_OK := Color(0.62, 0.9, 0.55)
const COLOR_BAD := Color(1.0, 0.7, 0.45)
const HARVEST_DIM := 0.5
const MATERIAL_NAMES := {"wood": "Madeira", "stone": "Pedra"}

@onready var player_bar: TextureProgressBar = $Root/PlayerPanel/HpBar
@onready var player_label: Label = $Root/PlayerPanel/HpLabel
@onready var target_panel: Control = $Root/TargetPanel
@onready var target_name: Label = $Root/TargetPanel/NameLabel
@onready var target_bar: TextureProgressBar = $Root/TargetPanel/HpBar
@onready var target_label: Label = $Root/TargetPanel/HpLabel
@onready var hint: Label = $Root/HintLabel
@onready var touch: Node = $Root/TouchControls
@onready var level_label: Label = $Root/PlayerPanel/LevelLabel
@onready var xp_bar: TextureProgressBar = $Root/PlayerPanel/XpBar
@onready var xp_label: Label = $Root/PlayerPanel/XpLabel
@onready var inventory_button: Control = $Root/InventoryButton
@onready var character_button: Control = $Root/CharacterButton
@onready var loot_feed: VBoxContainer = $Root/LootFeed
@onready var inventory_window: Control = $Root/InventoryWindow
@onready var character_window: Control = $Root/CharacterWindow
@onready var ui_touch: Node = $Root/UiTouch
@onready var resource_panel: Control = $Root/ResourcePanel
@onready var resource_name: Label = $Root/ResourcePanel/NameLabel
@onready var resource_bar: TextureProgressBar = $Root/ResourcePanel/HpBar
@onready var resource_hp_label: Label = $Root/ResourcePanel/HpLabel
@onready var resource_tool_label: Label = $Root/ResourcePanel/ToolLabel
@onready var resource_status_label: Label = $Root/ResourcePanel/StatusLabel
@onready var harvest_button: Control = $Root/HarvestButton
@onready var harvest_caption: Label = $Root/HarvestButton/Caption
@onready var crafting_table_window: Control = $Root/CraftingTableWindow
@onready var recipe_book_window: Control = $Root/RecipeBookWindow
@onready var construction_window: Control = $Root/ConstructionWindow
## 0.7: barras de posicionamento e edição e a caixa de confirmação (montadas por código).
var building_hud: BuildingHud
## 0.10.7: painel "partida protegida" (save travado). Criado só quando a sessão trava.
var save_blocked_panel: SaveBlockedPanel = null
## 0.7.1: construção selecionada (painel e botão CONSTRUIR).
@onready var build_action_button: Control = $Root/BuildActionButton
@onready var build_action_caption: Label = $Root/BuildActionButton/Caption
@onready var construction_panel: Control = $Root/ConstructionPanel
@onready var construction_name: Label = $Root/ConstructionPanel/NameLabel
@onready var construction_material: Label = $Root/ConstructionPanel/MaterialLabel
@onready var construction_bar: TextureProgressBar = $Root/ConstructionPanel/ProgressBar
@onready var construction_progress_label: Label = $Root/ConstructionPanel/ProgressLabel
@onready var construction_remaining: Label = $Root/ConstructionPanel/RemainingLabel
@onready var construction_tool_label: Label = $Root/ConstructionPanel/ToolLabel
@onready var construction_status: Label = $Root/ConstructionPanel/StatusLabel
@onready var placement_bar: Control = $Root/PlacementBar
@onready var placement_status: Label = $Root/PlacementBar/Layout/StatusLabel
@onready var confirm_button: Control = $Root/PlacementBar/Layout/Buttons/ConfirmButton
@onready var cancel_button: Control = $Root/PlacementBar/Layout/Buttons/CancelButton

var _target = null
## Árvore/pedra selecionada (alvo de interação) e o coletor do jogador.
var _resource = null
var _harvester = null
var _player = null
## 0.7.1: BuildingSystem e ID da construção selecionada ("" = nenhuma).
var _building_system = null
var _construction_sid: String = ""
## 0.6.1: de onde o Livro de Receitas foi aberto ("inventory" ou "table"); "" = fechado.
var _book_source: String = ""


func _ready() -> void:
	Game.notice.connect(_on_notice)
	Game.save_blocked.connect(show_save_blocked)
	touch.move_vector_changed.connect(func(v: Vector2) -> void: move_vector_changed.emit(v))
	touch.attack_pressed.connect(func() -> void: attack_pressed.emit())
	touch.attack_held.connect(func() -> void: attack_held.emit())
	touch.world_tapped.connect(func(p: Vector2) -> void: world_tapped.emit(p))
	touch.world_dragged.connect(func(p: Vector2) -> void: world_dragged.emit(p))
	# Toques sobre botões e janelas não viram joystick, ataque nem seleção no mundo.
	touch.ui_blocker = Callable(ui_touch, "is_over_ui")
	ui_touch.register(inventory_button, _toggle_inventory)
	ui_touch.register(character_button, _toggle_character)
	set_process(false)
	var tw := create_tween()
	tw.tween_interval(HINT_SWITCH_SECONDS)
	tw.tween_callback(func() -> void: hint.text = HINT_SECOND_TEXT)
	tw.tween_interval(HINT_SECONDS - HINT_SWITCH_SECONDS)
	tw.tween_property(hint, "modulate:a", 0.0, 1.5)


func bind_player(player) -> void:
	_player = player
	player.health_changed.connect(_on_player_health)
	player.died.connect(close_all_windows)
	_on_player_health(player.health, player.max_health)
	Game.progression.xp_changed.connect(_on_xp_changed)
	Game.progression.leveled_up.connect(_on_leveled_up)
	_on_xp_changed(Game.progression.level, Game.progression.xp, Game.progression.required_xp())
	Game.reward_granted.connect(_on_reward_granted)
	inventory_window.setup(ui_touch)
	character_window.setup(ui_touch, player)
	crafting_table_window.setup(ui_touch)
	crafting_table_window.closed.connect(_on_crafting_table_closed)
	recipe_book_window.setup(ui_touch)
	recipe_book_window.closed.connect(_on_recipe_book_closed)
	construction_window.setup(ui_touch)
	construction_window.closed.connect(_on_construction_window_closed)
	construction_window.build_requested.connect(func(piece_id: String) -> void: build_requested.emit(piece_id))
	construction_window.edit_requested.connect(func() -> void: edit_requested.emit())
	inventory_window.book_requested.connect(func() -> void: open_recipe_book("inventory"))
	crafting_table_window.book_requested.connect(func() -> void: open_recipe_book("table"))
	inventory_window.place_requested.connect(func(item_id: String) -> void: place_requested.emit(item_id))
	ui_touch.register(placement_bar)
	building_hud = BuildingHud.new()
	building_hud.name = "BuildingHud"
	$Root.add_child(building_hud)
	$Root.move_child(building_hud, ui_touch.get_index())
	building_hud.setup(ui_touch)   # 0.7.1: a barra agora ocupa a tela inteira (correção da 0.7.0)
	ui_touch.register(confirm_button, func() -> void: placement_confirm_pressed.emit())
	ui_touch.register(cancel_button, func() -> void: placement_cancel_pressed.emit())
	for startup in Game.startup_notices:
		var info: Dictionary = startup
		_on_notice(str(info.get("text", "")), str(info.get("kind", "info")))
	Game.startup_notices.clear()


## Liga o painel do recurso e o botão HARVEST ao coletor do jogador.
func bind_harvester(harvester) -> void:
	_harvester = harvester
	harvester.target_changed.connect(_on_resource_target_changed)
	ui_touch.register(harvest_button, _on_harvest_button)
	_on_resource_target_changed(null)


func _on_player_health(current: int, maximum: int) -> void:
	player_bar.max_value = maximum
	player_bar.value = current
	player_label.text = "%d/%d" % [current, maximum]


## Chamado quando o jogador seleciona (ou deseleciona) um inimigo.
func on_target_changed(new_target) -> void:
	if _target != null and is_instance_valid(_target) and _target.health_changed.is_connected(_on_target_health):
		_target.health_changed.disconnect(_on_target_health)
	_target = new_target
	if _target == null:
		target_panel.visible = false
		return
	_target.health_changed.connect(_on_target_health)
	target_name.text = str(_target.enemy_name)
	_on_target_health(_target.health, _target.max_health)
	target_panel.visible = true


func _on_target_health(current: int, maximum: int) -> void:
	target_bar.max_value = maximum
	target_bar.value = current
	target_label.text = "%d/%d" % [current, maximum]


# ---------------------------------------------------------------- recurso selecionado (coleta)

func _on_harvest_button() -> void:
	# Com uma janela aberta o botão fica por baixo dela: não coleta por engano.
	if any_window_open() or placement_bar.visible or is_building_ui_active():
		return
	harvest_pressed.emit()


func _on_resource_target_changed(new_node) -> void:
	if _resource != null and is_instance_valid(_resource) and _resource.hp_changed.is_connected(_on_resource_hp):
		_resource.hp_changed.disconnect(_on_resource_hp)
	_resource = new_node
	if _resource == null or not is_instance_valid(_resource):
		_resource = null
		resource_panel.visible = false
		harvest_button.visible = false
		_update_processing()
		return
	_resource.hp_changed.connect(_on_resource_hp)
	resource_name.text = str(_resource.get_display_name())
	_on_resource_hp(int(_resource.hp), int(_resource.get_max_hp()))
	resource_panel.visible = true
	harvest_button.visible = true
	set_process(true)
	_refresh_resource_status()


func _on_resource_hp(current: int, maximum: int) -> void:
	resource_bar.max_value = maximum
	resource_bar.value = current
	resource_hp_label.text = "%d/%d" % [current, maximum]


func _update_processing() -> void:
	set_process(_resource != null or _construction_sid != "" or crafting_table_window.is_open() or construction_window.is_open())


func _process(_delta: float) -> void:
	# O livro suspende a janela 3x3, mas ainda usa a mesma bancada.
	if _player != null:
		var bench: Node = crafting_table_window.get_bench()
		if bench == null:
			bench = construction_window.get_bench()
		if bench != null and (not is_instance_valid(bench) or not bench.is_in_reach(_player.global_position)):
			close_all_windows()
	_refresh_resource_status()
	_refresh_construction_status()


# ---------------------------------------------------------------- construção selecionada (0.7.1)

## Liga o botão CONSTRUIR ao BuildingSystem (o painel consulta só a peça selecionada).
func bind_building(building_system) -> void:
	_building_system = building_system
	ui_touch.register(build_action_button, _on_build_action_button)
	set_construction_target("")


func _on_build_action_button() -> void:
	if any_window_open() or placement_bar.visible or is_building_ui_active() or is_modal_open():
		return
	build_action_pressed.emit()


func get_construction_target() -> String:
	return _construction_sid


## Mostra (sid != "") ou esconde o painel da construção e o botão CONSTRUIR. Esconde a coleta enquanto isso.
func set_construction_target(sid: String) -> void:
	_construction_sid = sid
	var visible_now: bool = sid != "" and not is_building_ui_active()
	construction_panel.visible = visible_now
	build_action_button.visible = visible_now
	if sid != "":
		resource_panel.visible = false
		harvest_button.visible = false
		set_process(true)
		_refresh_construction_status()
	else:
		_update_processing()


func _refresh_construction_status() -> void:
	if _construction_sid == "" or _building_system == null or _player == null:
		return
	var check: Dictionary = _building_system.can_work_on_piece(_construction_sid, _player.global_position, int(_building_system.equipped_tool_type()))
	var code: String = str(check.get("code", "missing"))
	if code == "missing" or code == "completed":
		return   # a cena principal limpa a seleção (peça pronta ou removida)
	var node = _building_system.pieces.get(_construction_sid, null)
	if node == null:
		return
	construction_name.text = str(check["name"])
	construction_material.text = "Material: " + str(MATERIAL_NAMES.get(str(node.data.material_type), str(node.data.material_type)))
	var progress: int = int(check["progress"])
	var required: int = int(check["required"])
	construction_bar.max_value = required
	construction_bar.value = progress
	construction_progress_label.text = "Construção: %d/%d" % [progress, required]
	var remaining: int = int(check["remaining"])
	construction_remaining.text = "Falta 1 martelada" if remaining == 1 else "Faltam %d marteladas" % remaining
	var has_hammer: bool = code != "no_hammer"
	construction_tool_label.text = "Ferramenta: Martelo"
	construction_tool_label.add_theme_color_override("font_color", COLOR_OK if has_hammer else COLOR_BAD)
	var status: String = "Pronta para construir"
	match code:
		"no_hammer":
			status = "Equipe o Martelo de Construção"
		"far":
			status = "Aproxime-se da construção"
		"blocked":
			status = str(check["reason"]).trim_suffix(".")
	construction_status.text = status
	var ok: bool = code == "ok"
	construction_status.add_theme_color_override("font_color", COLOR_OK if ok else COLOR_BAD)
	# apagado quando não dá para martelar agora, mas continua tocável (o personagem diz o motivo)
	build_action_button.self_modulate = Color(1, 1, 1, 1.0 if ok else HARVEST_DIM)
	build_action_caption.modulate = Color(1, 1, 1, 1.0 if ok else HARVEST_DIM)


## Ferramenta exigida (verde se a equipada serve, laranja se não) e situação atual (alcance, ferramenta).
func _refresh_resource_status() -> void:
	if _resource == null or not is_instance_valid(_resource) or _harvester == null:
		return
	var required: int = int(_resource.get_required_tool())
	var check: int = int(_harvester.peek_status())
	var tool_ok: bool = check != HarvestRules.Check.NO_TOOL and check != HarvestRules.Check.WRONG_TOOL and check != HarvestRules.Check.WEAK_TOOL
	if required == 0:
		resource_tool_label.text = "Ferramenta: nenhuma"
	else:
		resource_tool_label.text = "Ferramenta: " + HarvestRules.tool_name(required)
	resource_tool_label.add_theme_color_override("font_color", COLOR_OK if tool_ok else COLOR_BAD)
	var status: String = ""
	match check:
		HarvestRules.Check.OK:
			status = "Pronto para coletar"
		HarvestRules.Check.OUT_OF_RANGE:
			status = HarvestRules.MSG_OUT_OF_RANGE
		HarvestRules.Check.NO_TOOL:
			status = "Sem ferramenta equipada"
		HarvestRules.Check.WRONG_TOOL:
			status = "Ferramenta errada equipada"
		HarvestRules.Check.WEAK_TOOL:
			status = HarvestRules.MSG_WEAK_TOOL
	resource_status_label.text = status
	resource_status_label.add_theme_color_override("font_color", COLOR_OK if check == HarvestRules.Check.OK else COLOR_BAD)
	# O botão fica "apagado" quando não dá para coletar agora, mas continua tocável (mostra o motivo).
	var available: bool = check == HarvestRules.Check.OK
	harvest_button.self_modulate = Color(1, 1, 1, 1.0 if available else HARVEST_DIM)
	harvest_caption.modulate = Color(1, 1, 1, 1.0 if available else HARVEST_DIM)


# ---------------------------------------------------------------- nível e experiência

func _on_xp_changed(level: int, xp: int, required: int) -> void:
	level_label.text = "Nv %d" % level
	xp_bar.max_value = required
	xp_bar.value = xp
	xp_label.text = "%d/%d" % [xp, required]


func _on_leveled_up(_new_level: int, _levels_gained: int) -> void:
	level_label.modulate = Color(1.7, 1.6, 0.8)
	create_tween().tween_property(level_label, "modulate", Color.WHITE, 0.8)


# ---------------------------------------------------------------- janelas

func _toggle_inventory() -> void:
	if placement_bar.visible or recipe_book_window.is_open() or building_hud.build_bar.visible or building_hud.is_dialog_open():
		return   # durante o posicionamento as janelas ficam fechadas (CONFIRMAR ou CANCELAR primeiro)
	if inventory_window.is_open():
		inventory_window.close()
	else:
		character_window.close()
		crafting_table_window.close()
		inventory_window.open()


func _toggle_character() -> void:
	if placement_bar.visible or recipe_book_window.is_open() or building_hud.build_bar.visible or building_hud.is_dialog_open():
		return
	if character_window.is_open():
		character_window.close()
	else:
		inventory_window.close()
		crafting_table_window.close()
		character_window.open()


func any_window_open() -> bool:
	return inventory_window.is_open() or character_window.is_open() or crafting_table_window.is_open() or recipe_book_window.is_open() or construction_window.is_open()


## true se uma janela que trava o mundo está aberta (bancada ou Livro de Receitas).
func is_modal_open() -> bool:
	return crafting_table_window.is_open() or recipe_book_window.is_open() or construction_window.is_open() or (building_hud != null and building_hud.is_dialog_open())


func close_all_windows() -> void:
	recipe_book_window.close()   # primeiro o livro: ele devolve a janela de origem, que fecha logo abaixo
	construction_window.close()
	inventory_window.close()
	character_window.close()
	crafting_table_window.close()


func is_crafting_table_open() -> bool:
	return crafting_table_window.is_open()


## Abre a janela da bancada (modal): fecha as outras janelas e trava andar, atacar e coletar.
func open_crafting_table(bench: Node) -> void:
	if placement_bar.visible:
		return
	inventory_window.close()
	character_window.close()
	crafting_table_window.open(bench)
	_update_processing()
	touch.release_all()
	if _player != null:
		_player.set_touch_vector(Vector2.ZERO)
		_player.input_locked = true


func _on_crafting_table_closed() -> void:
	_update_processing()
	if _player != null:
		_player.input_locked = false


# ---------------------------------------------------------------- Bancada de Construção (0.7)

## Abre o catálogo de construção (modal): fecha as outras janelas e trava andar, atacar e coletar.
func open_construction(bench: Node) -> void:
	if placement_bar.visible or is_building_ui_active():
		return
	close_all_windows()
	construction_window.open(bench)
	_update_processing()
	touch.release_all()
	if _player != null:
		_player.set_touch_vector(Vector2.ZERO)
		_player.input_locked = true


func _on_construction_window_closed() -> void:
	_update_processing()
	if _player != null and not crafting_table_window.is_open():
		_player.input_locked = false


## true enquanto a barra de posicionamento ou de edição de construção está na tela.
func is_building_ui_active() -> bool:
	return building_hud != null and (building_hud.build_bar.visible or building_hud.edit_bar.visible)


## Liga/desliga as barras e esconde o botão de coleta e o painel do recurso enquanto elas estão na tela.
func set_building_mode(build_bar_on: bool, edit_bar_on: bool, can_rotate: bool = true, can_mirror: bool = false) -> void:
	if build_bar_on:
		building_hud.show_build_bar(true, can_rotate, can_mirror)
	else:
		building_hud.build_bar.visible = false
		building_hud.show_edit_bar(edit_bar_on)
	var active: bool = build_bar_on or edit_bar_on
	if active:
		close_all_windows()
		harvest_button.visible = false
		resource_panel.visible = false
		build_action_button.visible = false
		construction_panel.visible = false
	elif _construction_sid != "":
		set_construction_target(_construction_sid)
	else:
		_on_resource_target_changed(_resource)


# ---------------------------------------------------------------- Livro de Receitas (0.6.1)

## Abre o livro no lugar da janela de origem (ela fica escondida, com a grade intacta) e trava o mundo.
func open_recipe_book(source: String) -> void:
	if recipe_book_window.is_open() or placement_bar.visible:
		return
	if source == "table":
		if not crafting_table_window.is_open():
			return
		crafting_table_window.suspend()
		recipe_book_window.open(CraftingRecipe.StationType.WORKBENCH_3X3, crafting_table_window.get_reservations)
	else:
		if not inventory_window.is_open():
			return
		inventory_window.suspend()
		recipe_book_window.open(CraftingRecipe.StationType.INVENTORY_2X2, inventory_window.get_reservations)
	_book_source = source
	touch.release_all()
	if _player != null:
		_player.set_touch_vector(Vector2.ZERO)
		_player.input_locked = true


## Fechou o livro: volta para a janela de onde ele foi aberto (sem fechá-la).
func _on_recipe_book_closed() -> void:
	var source: String = _book_source
	_book_source = ""
	if source == "table":
		crafting_table_window.resume()   # o personagem continua travado enquanto a bancada estiver aberta
	else:
		inventory_window.resume()
		if _player != null and not crafting_table_window.is_open():
			_player.input_locked = false


# ---------------------------------------------------------------- modo de posicionamento (0.6)

func show_placement(active: bool) -> void:
	placement_bar.visible = active
	if active:
		close_all_windows()


func set_placement_status(text: String, ok: bool) -> void:
	placement_status.text = text
	placement_status.add_theme_color_override("font_color", COLOR_OK if ok else COLOR_BAD)
	confirm_button.modulate = Color(1, 1, 1, 1.0 if ok else 0.55)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_I:
		_toggle_inventory()
	elif key.physical_keycode == KEY_C:
		_toggle_character()
	elif key.physical_keycode == KEY_ESCAPE:
		if building_hud != null and building_hud.is_dialog_open():
			building_hud.call("_answer", false)
			return
		if recipe_book_window.is_open():
			recipe_book_window.close()   # Esc no livro volta para a janela anterior
			return
		close_all_windows()
		if placement_bar.visible:
			placement_cancel_pressed.emit()


# ---------------------------------------------------------------- avisos de recompensa e mensagens

func _on_reward_granted(summary: Dictionary) -> void:
	var xp: int = int(summary.get("xp", 0))
	if xp > 0:
		_feed("+%d XP" % xp, COLOR_XP)
	var drops: Array = summary.get("drops", [])
	for drop in drops:
		_feed("+%d %s" % [int(drop["amount"]), str(drop["name"])], COLOR_LOOT)


## 0.10.7 (pendência 2): saída na tela quando o save trava. A pausa e o aviso no canto continuam; o painel fica por
## cima de tudo com TENTAR DE NOVO e SAIR DO JOGO (scripts/ui/save_blocked_panel.gd). Nada é apagado nem gravado.
func show_save_blocked(message: String) -> void:
	if save_blocked_panel == null:
		save_blocked_panel = SaveBlockedPanel.new()
		save_blocked_panel.name = "SaveBlockedPanel"
		$Root.add_child(save_blocked_panel)
	save_blocked_panel.show_message(message)


func _on_notice(text: String, kind: String) -> void:
	_feed(text, COLOR_WARNING if kind == "warning" else COLOR_INFO)


## Mostra uma linha de texto no canto superior direito; some sozinha depois de alguns segundos.
func _feed(text: String, color: Color) -> void:
	var line := Label.new()
	line.text = text
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size = Vector2(190, 0)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_color_override("font_color", color)
	line.add_theme_color_override("font_shadow_color", Color(0.13, 0.1, 0.17, 1))
	line.add_theme_constant_override("shadow_offset_x", 1)
	line.add_theme_constant_override("shadow_offset_y", 1)
	loot_feed.add_child(line)
	if loot_feed.get_child_count() > MAX_FEED_LINES:
		var oldest: Node = loot_feed.get_child(0)
		loot_feed.remove_child(oldest)
		oldest.queue_free()
	var tween := line.create_tween()
	tween.tween_interval(FEED_SECONDS)
	tween.tween_property(line, "modulate:a", 0.0, 0.5)
	tween.tween_callback(line.queue_free)
