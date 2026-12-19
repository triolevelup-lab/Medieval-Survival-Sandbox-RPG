extends Node
## Despachante de toques da interface (botões, slots e janelas).
## Usa o índice de cada dedo, como o joystick virtual: dá para andar com um dedo e tocar na interface com outro.
## Cada controle registrado tem uma ação (toque completo dentro dele) ou apenas bloqueia o toque (painéis).
## 0.6.1: área de recorte opcional (itens de uma lista com rolagem só valem dentro da parte visível),
## cancelamento de um toque (quando o dedo arrasta a lista) e limpeza de controles que não existem mais.

## 0.6.1: avisam onde cada dedo encostou/soltou (a lista do Livro de Receitas usa para rolar).
signal touch_pressed(index: int, position: Vector2)
signal touch_released(index: int)

var _entries: Array = []
var _active: Dictionary = {}   # índice do dedo -> {"entry": Dictionary, "rest": cor original}


## Registra um controle. Sem `action`, ele só impede que o toque "atravesse" para o jogo (ex.: painel da janela).
## Os registrados por último têm prioridade (um botão registrado depois do painel vence o painel).
## `clip` (opcional): o toque só vale se também cair dentro desse controle (área visível de uma lista).
func register(control: Control, action: Callable = Callable(), clip: Control = null) -> void:
	_prune()
	_entries.append({"control": control, "action": action, "clip": clip})


## true se a posição (em pixels da tela virtual) está sobre algum controle visível e registrado.
func is_over_ui(pos: Vector2) -> bool:
	return _find(pos) >= 0


## Esquece o toque deste dedo sem executar a ação (ex.: o dedo começou a rolar a lista).
func cancel(index: int) -> void:
	if not _active.has(index):
		return
	var state: Dictionary = _active[index]
	_active.erase(index)
	var entry: Dictionary = state["entry"]
	if is_instance_valid(entry["control"]):
		var control: Control = entry["control"]
		control.modulate = state["rest"]


func _hit(entry: Dictionary, pos: Vector2) -> bool:
	if not is_instance_valid(entry["control"]):
		return false
	var control: Control = entry["control"]
	if not control.is_visible_in_tree():
		return false
	if not control.get_global_rect().has_point(pos):
		return false
	var clip: Variant = entry.get("clip")
	if clip != null:
		if not is_instance_valid(clip):
			return false
		var clip_control: Control = clip
		if not clip_control.get_global_rect().has_point(pos):
			return false
	return true


func _find(pos: Vector2) -> int:
	for i in range(_entries.size() - 1, -1, -1):
		if _hit(_entries[i], pos):
			return i
	return -1


## Tira da lista os controles que já foram apagados (os toques em andamento guardam a própria entrada).
func _prune() -> void:
	var kept: Array = []
	for entry in _entries:
		var e: Dictionary = entry
		if is_instance_valid(e["control"]):
			kept.append(e)
	_entries = kept


func _input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if touch == null:
		return
	if touch.pressed:
		touch_pressed.emit(touch.index, touch.position)
		var i: int = _find(touch.position)
		if i < 0:
			return
		var entry: Dictionary = _entries[i]
		var control: Control = entry["control"]
		var rest: Color = control.modulate
		_active[touch.index] = {"entry": entry, "rest": rest}
		if _is_actionable(entry):
			control.modulate = Color(rest.r * 0.72, rest.g * 0.72, rest.b * 0.72, rest.a)
		get_viewport().set_input_as_handled()
	elif not touch.pressed:
		touch_released.emit(touch.index)
	if not touch.pressed and _active.has(touch.index):
		var state: Dictionary = _active[touch.index]
		_active.erase(touch.index)
		var entry2: Dictionary = state["entry"]
		get_viewport().set_input_as_handled()
		if not is_instance_valid(entry2["control"]):
			return
		var control2: Control = entry2["control"]
		control2.modulate = state["rest"]
		if _is_actionable(entry2) and _hit(entry2, touch.position):
			var action: Callable = entry2["action"]
			action.call()


func _is_actionable(entry: Dictionary) -> bool:
	var action: Callable = entry["action"]
	var control: Control = entry["control"]
	return action.is_valid() and not control.get_meta("disabled", false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		for index in _active.keys():
			var state: Dictionary = _active[index]
			var entry: Dictionary = state["entry"]
			if is_instance_valid(entry["control"]):
				var control: Control = entry["control"]
				control.modulate = state["rest"]
		_active.clear()
