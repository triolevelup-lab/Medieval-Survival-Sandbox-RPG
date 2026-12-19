extends Control
## 0.10.7 (pendência 2): saída na tela quando o save trava (sessão bloqueada).
## Até a 0.10.6 o jogo só pausava com um aviso no canto. No Android o jogador não acessa a pasta do jogo, então
## ficava parado sem ter o que fazer. Este painel aparece por cima de tudo e funciona com o jogo pausado
## (process_mode ALWAYS). A pausa e o aviso continuam como antes. O painel não apaga nem grava nada:
## - TENTAR DE NOVO tira a pausa e reabre a cena. A abertura confere os arquivos outra vez e, se houver, abre pela
##   última cópia verificada. É o mesmo que fechar e abrir o jogo. Se ainda não der, o painel volta.
## - SAIR DO JOGO fecha o jogo. Com a sessão bloqueada nada é gravado ao sair.
## Os toques são tratados aqui, pelo índice do dedo, como no UiTouch, que fica pausado junto com o jogo.
## Usa a moldura e o botão da interface do jogo (assets/ui), sem arte nova e sem filtro.

signal retry_requested
signal quit_requested

const PANEL: Texture2D = preload("res://assets/ui/panel_frame.png")
const BUTTON: Texture2D = preload("res://assets/ui/btn_action.png")
const COLOR_TITLE := Color(0.96, 0.85, 0.54, 1)
const COLOR_TEXT := Color(0.96, 0.93, 0.84, 1)
const COLOR_WARNING := Color(1.0, 0.7, 0.45, 1)
const COLOR_SHADOW := Color(0.13, 0.1, 0.17, 1)
const TEXT_WIDTH := 300.0
const SAFE_TEXT := "Nada foi apagado. Os arquivos com problema ficam guardados na pasta do jogo."
const RETRY_TEXT := "TENTAR DE NOVO confere os arquivos outra vez e, se existir, abre pela última cópia verificada."

## Moldura do painel (centralizada; cresce para os dois lados se o texto pedir).
var frame: PanelContainer
var retry_button: Control
var quit_button: Control
var reason_label: Label
var _pressed: Dictionary = {}   # índice do dedo -> botão tocado


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build()


## Mostra o painel com o motivo da trava (o texto de Game.session.blocked).
func show_message(message: String) -> void:
	_fill_screen()
	reason_label.text = message if message != "" else "Não foi possível abrir a partida."
	visible = true
	move_to_front()


## Reabre a partida. Nada é apagado: a abertura só confere os arquivos de novo.
func retry() -> void:
	retry_requested.emit()
	var tree := get_tree()
	tree.paused = false
	if tree.reload_current_scene() != OK:
		tree.paused = true
		reason_label.text = "Não foi possível reabrir agora. Feche e abra o jogo."


func quit_game() -> void:
	quit_requested.emit()
	get_tree().quit()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var touch := event as InputEventScreenTouch
	if touch == null:
		return
	get_viewport().set_input_as_handled()   # com o painel aberto, nenhum toque chega ao jogo
	if touch.pressed:
		var hit: Control = _button_at(touch.position)
		if hit != null:
			_pressed[touch.index] = hit
			hit.modulate = Color(0.72, 0.72, 0.72, 1)
		return
	var button: Control = _pressed.get(touch.index, null)
	_pressed.erase(touch.index)
	if button == null:
		return
	button.modulate = Color.WHITE
	if _button_at(touch.position) == button:
		if button == retry_button:
			retry()
		elif button == quit_button:
			quit_game()


func _button_at(pos: Vector2) -> Control:
	for button in [retry_button, quit_button]:
		var b: Control = button
		if b.is_visible_in_tree() and b.get_global_rect().has_point(pos):
			return b
	return null


# ---------------------------------------------------------------- montagem

func _build() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.04, 0.08, 0.72)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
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
	p.offset_left = -165.0
	p.offset_right = 165.0
	p.offset_top = -80.0
	p.offset_bottom = 80.0
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(p)
	frame = p
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	v.add_child(_text("PARTIDA PROTEGIDA", COLOR_TITLE))
	reason_label = _text("", COLOR_WARNING)
	v.add_child(reason_label)
	v.add_child(_text(SAFE_TEXT, COLOR_TEXT))
	v.add_child(_text(RETRY_TEXT, COLOR_TEXT))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	retry_button = _button("TENTAR DE NOVO", Vector2(132, 30))
	quit_button = _button("SAIR DO JOGO", Vector2(112, 30))
	row.add_child(retry_button)
	row.add_child(quit_button)


## Ocupa a tela inteira do pai (âncoras 0..1 e margens 0), como o BuildingHud.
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


func _text(text_value: String, color: Color) -> Label:
	var label := _label(text_value, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.custom_minimum_size = Vector2(TEXT_WIDTH, 0)
	return label


func _label(text_value: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", COLOR_SHADOW)
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	return label


func _button(text_value: String, min_size: Vector2) -> Control:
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
