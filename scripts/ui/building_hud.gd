extends Control
## Controles de construção na tela (0.7), montados por código:
## - barra de POSICIONAMENTO: situação/motivo, custo, ajustes (setas), girar à esquerda/direita, espelhar,
##   CONFIRMAR e CANCELAR;
## - barra de EDIÇÃO: peça selecionada e MOVER, GIRAR, DEMOLIR, CANCELAR (desmarcar) e SAIR;
## - caixa de confirmação (ex.: "Tem certeza de que deseja demolir esta estrutura?").
## Só emite sinais: a cena principal chama o controle de posicionamento e o BuildingSystem.
## As barras ficam embaixo, entre o joystick e o botão de ataque (o joystick continua funcionando).
##
## 0.7.1 (correção): na 0.7.0 este nó era ligado à tela com set_anchors_preset() DEPOIS de entrar na árvore.
## Na Godot 4 isso mantém o tamanho atual (0 x 0 no canto de cima/esquerda), então as barras presas
## "embaixo" do nó ficavam acima da tela: invisíveis e sem receber toques. Agora o nó ocupa a tela inteira
## (âncoras E margens) e confere isso de novo sempre que uma barra aparece.
## CANCELAR fica sempre ativo; CONFIRMAR fica apagado (e não responde) enquanto a posição for inválida.

signal nudge_pressed(d: Vector2i)
signal rotate_pressed(dir: int)
signal mirror_pressed
signal confirm_pressed
signal cancel_pressed
signal edit_action(action: String)
signal dialog_answered(yes: bool)

const PANEL: Texture2D = preload("res://assets/ui/panel_frame.png")
const BUTTON: Texture2D = preload("res://assets/ui/btn_action.png")
const ICONS := {
	"left": preload("res://assets/ui/build_left.png"),
	"right": preload("res://assets/ui/build_right.png"),
	"up": preload("res://assets/ui/build_up.png"),
	"down": preload("res://assets/ui/build_down.png"),
	"rot_left": preload("res://assets/ui/build_rot_left.png"),
	"rot_right": preload("res://assets/ui/build_rot_right.png"),
	"mirror": preload("res://assets/ui/build_mirror.png"),
}
const COLOR_TITLE := Color(0.96, 0.85, 0.54, 1)
const COLOR_TEXT := Color(0.96, 0.93, 0.84, 1)
const COLOR_OK := Color(0.62, 0.9, 0.55, 1)
const COLOR_BAD := Color(1.0, 0.7, 0.45, 1)
const COLOR_SHADOW := Color(0.13, 0.1, 0.17, 1)

var build_bar: PanelContainer
var edit_bar: PanelContainer
var dialog: Control
var _status: Label
var _cost: Label
var _mirror_button: Control
var _confirm_button: Control
var _cancel_button: Control
var _rot_buttons: Array = []
var _edit_label: Label
var _edit_buttons: Dictionary = {}
var _dialog_text: Label
var _dialog_extra: Label


func setup(ui: Node) -> void:
	_fill_screen()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_build_bar(ui)
	_build_edit_bar(ui)
	_build_dialog(ui)


## Ocupa a tela inteira do pai (âncoras 0..1 e margens 0), em qualquer momento (dentro ou fora da árvore).
func _fill_screen() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	anchor_left = 0.0
	anchor_top = 0.0
	anchor_right = 1.0
	anchor_bottom = 1.0
	offset_left = 0.0
	offset_top = 0.0
	offset_right = 0.0
	offset_bottom = 0.0


# ---------------------------------------------------------------- barra de posicionamento

func _bottom_panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxTexture.new()
	style.texture = PANEL
	for side in ["left", "top", "right", "bottom"]:
		style.set("texture_margin_" + side, 8.0)
		style.set("content_margin_" + side, 6.0)
	p.add_theme_stylebox_override("panel", style)
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.anchor_top = 1.0
	p.anchor_bottom = 1.0
	p.offset_left = -195.0
	p.offset_right = 205.0
	p.offset_top = -86.0
	p.offset_bottom = -6.0
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	p.visible = false
	add_child(p)
	return p


func _build_build_bar(ui: Node) -> void:
	build_bar = _bottom_panel()
	ui.register(build_bar)   # o painel antes dos botões: os botões (registrados depois) têm prioridade
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 3)
	build_bar.add_child(v)
	_status = _label("", COLOR_TEXT)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_status)
	_cost = _label("", COLOR_TITLE)
	_cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_cost)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 3)
	v.add_child(row)
	for d in [["left", Vector2i(-1, 0)], ["up", Vector2i(0, -1)], ["down", Vector2i(0, 1)], ["right", Vector2i(1, 0)]]:
		var b: Control = _icon_button(str(d[0]))
		row.add_child(b)
		var step: Vector2i = d[1]
		ui.register(b, func() -> void: nudge_pressed.emit(step))
	row.add_child(_gap(6))
	for r in [["rot_left", -1], ["rot_right", 1]]:
		var rb: Control = _icon_button(str(r[0]))
		row.add_child(rb)
		_rot_buttons.append(rb)
		var dir: int = int(r[1])
		ui.register(rb, func() -> void: rotate_pressed.emit(dir))
	row.add_child(_gap(6))
	_mirror_button = _icon_button("mirror")
	row.add_child(_mirror_button)
	ui.register(_mirror_button, func() -> void: mirror_pressed.emit())
	row.add_child(_gap(6))
	_confirm_button = _text_button("CONFIRMAR", Vector2(72, 28))
	row.add_child(_confirm_button)
	ui.register(_confirm_button, func() -> void: confirm_pressed.emit())
	_cancel_button = _text_button("CANCELAR", Vector2(66, 28))
	row.add_child(_cancel_button)
	# CANCELAR é registrado por último: tem a maior prioridade da barra e nunca fica desativado
	ui.register(_cancel_button, func() -> void: cancel_pressed.emit())


func show_build_bar(active: bool, can_rotate: bool = true, can_mirror: bool = false) -> void:
	if active:
		_fill_screen()
		visible = true
	build_bar.visible = active
	if active:
		edit_bar.visible = false
	for b in _rot_buttons:
		var c: Control = b
		c.modulate = Color(1, 1, 1, 1.0 if can_rotate else 0.4)
	_mirror_button.modulate = Color(1, 1, 1, 1.0 if can_mirror else 0.4)


func set_status(text: String, ok: bool, cost_text: String) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", COLOR_OK if ok else COLOR_BAD)
	_cost.text = cost_text
	set_confirm_enabled(ok)


## CONFIRMAR apagado e sem resposta enquanto a posição não serve. CANCELAR continua sempre ativo.
func set_confirm_enabled(enabled: bool) -> void:
	if _confirm_button == null:
		return
	_confirm_button.set_meta("disabled", not enabled)
	_confirm_button.modulate = Color(1, 1, 1, 1.0 if enabled else 0.4)
	_cancel_button.set_meta("disabled", false)
	_cancel_button.modulate = Color(1, 1, 1, 1)


func is_confirm_enabled() -> bool:
	return _confirm_button != null and not bool(_confirm_button.get_meta("disabled", false))


# ---------------------------------------------------------------- barra de edição

func _build_edit_bar(ui: Node) -> void:
	edit_bar = _bottom_panel()
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 4)
	edit_bar.add_child(v)
	_edit_label = _label("MODO DE EDIÇÃO: toque numa peça construída.", COLOR_TITLE)
	_edit_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_edit_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_edit_label.custom_minimum_size = Vector2(380, 22)
	v.add_child(_edit_label)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 4)
	v.add_child(row)
	ui.register(edit_bar)
	for a in [["move", "MOVER"], ["rotate", "GIRAR"], ["demolish", "DEMOLIR"], ["deselect", "CANCELAR"], ["exit", "SAIR"]]:
		var b: Control = _text_button(str(a[1]), Vector2(70, 28))
		row.add_child(b)
		var action: String = str(a[0])
		_edit_buttons[action] = b
		ui.register(b, func() -> void: edit_action.emit(action))


func show_edit_bar(active: bool) -> void:
	if active:
		_fill_screen()
		visible = true
	edit_bar.visible = active
	if active:
		build_bar.visible = false


## Peça selecionada (texto) ou "" para nada selecionado. As ações de peça só valem com algo selecionado.
func set_edit_selection(text: String) -> void:
	var has: bool = text != ""
	_edit_label.text = text if has else "MODO DE EDIÇÃO: toque numa peça construída."
	for k in ["move", "rotate", "demolish", "deselect"]:
		var b: Control = _edit_buttons[k]
		b.set_meta("disabled", not has)
		b.modulate = Color(1, 1, 1, 1.0 if has else 0.4)


# ---------------------------------------------------------------- confirmação

func _build_dialog(ui: Node) -> void:
	dialog = Control.new()
	dialog.set_anchors_preset(Control.PRESET_FULL_RECT)
	dialog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dialog.visible = false
	add_child(dialog)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.04, 0.08, 0.55)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dialog.add_child(dim)
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxTexture.new()
	style.texture = PANEL
	for side in ["left", "top", "right", "bottom"]:
		style.set("texture_margin_" + side, 8.0)
		style.set("content_margin_" + side, 10.0)
	p.add_theme_stylebox_override("panel", style)
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.anchor_top = 0.5
	p.anchor_bottom = 0.5
	p.offset_left = -150.0
	p.offset_right = 150.0
	p.offset_top = -60.0
	p.offset_bottom = 60.0
	dialog.add_child(p)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	_dialog_text = _label("", COLOR_TITLE)
	_dialog_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialog_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dialog_text.custom_minimum_size = Vector2(276, 0)
	v.add_child(_dialog_text)
	_dialog_extra = _label("", COLOR_TEXT)
	_dialog_extra.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialog_extra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dialog_extra.custom_minimum_size = Vector2(276, 0)
	v.add_child(_dialog_extra)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	var yes: Control = _text_button("SIM", Vector2(90, 30))
	var no: Control = _text_button("NÃO", Vector2(90, 30))
	row.add_child(yes)
	row.add_child(no)
	ui.register(dim)
	ui.register(p)
	ui.register(yes, func() -> void: _answer(true))
	ui.register(no, func() -> void: _answer(false))


func ask(question: String, extra: String) -> void:
	_fill_screen()
	_dialog_text.text = question
	_dialog_extra.text = extra
	dialog.visible = true


func is_dialog_open() -> bool:
	return dialog.visible


func _answer(yes: bool) -> void:
	dialog.visible = false
	dialog_answered.emit(yes)


# ---------------------------------------------------------------- peças

func _gap(w: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, 1)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _label(text_value: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", COLOR_SHADOW)
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	return label


func _text_button(text_value: String, min_size: Vector2) -> Control:
	var b := NinePatchRect.new()
	b.texture = BUTTON
	b.patch_margin_left = 6
	b.patch_margin_top = 6
	b.patch_margin_right = 6
	b.patch_margin_bottom = 6
	b.custom_minimum_size = min_size
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cap := _label(text_value, COLOR_TITLE)
	cap.set_anchors_preset(Control.PRESET_FULL_RECT)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_child(cap)
	return b


func _icon_button(icon_key: String) -> Control:
	var b := NinePatchRect.new()
	b.texture = BUTTON
	b.patch_margin_left = 6
	b.patch_margin_top = 6
	b.patch_margin_right = 6
	b.patch_margin_bottom = 6
	b.custom_minimum_size = Vector2(28, 28)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon := TextureRect.new()
	icon.texture = ICONS[icon_key]
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(icon)
	return b
