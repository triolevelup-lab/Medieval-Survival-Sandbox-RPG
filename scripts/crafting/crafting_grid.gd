extends RefCounted
## Grade de criação (2x2 no inventário, 3x3 na bancada). Guarda SÓ o desenho: o ID do item em cada célula.
##
## Os itens NÃO saem do inventário quando são colocados na grade: cada célula apenas "reserva" 1 unidade.
## Assim nada se perde se a janela fechar, o jogo for minimizado ou o aplicativo for encerrado no meio:
## os materiais só são consumidos no momento da criação (Inventory.exchange, tudo ou nada).

signal changed

var width: int = 2
var height: int = 2
var cells: Array = []   # String por célula ("" = vazia), linha por linha


func setup(w: int, h: int) -> void:
	width = maxi(1, w)
	height = maxi(1, h)
	cells.clear()
	for i in width * height:
		cells.append("")
	changed.emit()


func size() -> int:
	return cells.size()


func get_cell(index: int) -> String:
	if index < 0 or index >= cells.size():
		return ""
	return str(cells[index])


func set_cell(index: int, item_id: String) -> void:
	if index < 0 or index >= cells.size() or str(cells[index]) == item_id:
		return
	cells[index] = item_id
	changed.emit()


func clear_cell(index: int) -> void:
	set_cell(index, "")


func clear() -> void:
	var had_any: bool = not is_empty()
	for i in cells.size():
		cells[i] = ""
	if had_any:
		changed.emit()


func is_empty() -> bool:
	for c in cells:
		if str(c) != "":
			return false
	return true


## Quantas unidades de cada item a grade reserva: {"wood_plank": 4}.
func get_requirements() -> Dictionary:
	var req: Dictionary = {}
	for c in cells:
		var id: String = str(c)
		if id != "":
			req[id] = int(req.get(id, 0)) + 1
	return req


func reserved(item_id: String) -> int:
	var n: int = 0
	for c in cells:
		if str(c) == item_id:
			n += 1
	return n


## Cópia simples das células (para o verificador de receitas ou, no futuro, para enviar ao servidor).
func to_ids() -> Array:
	return cells.duplicate()
