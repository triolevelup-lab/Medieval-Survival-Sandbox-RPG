extends RefCounted
## Inventário em slots. Cada slot guarda null (vazio) ou {"id": String, "count": int}.
## Regra de ouro: item que não cabe NUNCA é descartado. Ele fica em `pending` (recompensas pendentes)
## e entra no inventário automaticamente assim que houver espaço.

signal changed
signal item_added(item_id: String, amount: int)
signal overflowed(item_id: String, amount: int)
signal pending_flushed(amount: int)

const ItemDatabase = preload("res://scripts/systems/item_database.gd")
const ItemData = preload("res://scripts/data/item_data.gd")

## Resultado de exchange() (troca atômica usada pela criação de itens, 0.6).
enum Exchange { OK, MISSING, FULL }

var slots: Array = []
var pending: Array = []

var _db: ItemDatabase
var _flushing: bool = false


func setup(db: ItemDatabase, slot_count: int) -> void:
	_db = db
	slots.clear()
	for i in slot_count:
		slots.append(null)
	pending.clear()


func get_slot_count() -> int:
	return slots.size()


## Retorna null (slot vazio) ou o dicionário {"id", "count"} do slot. Não modifique o resultado.
func get_slot(index: int) -> Variant:
	if index < 0 or index >= slots.size():
		return null
	return slots[index]


func get_count(item_id: String) -> int:
	var total: int = 0
	for s in slots:
		if s != null and s["id"] == item_id:
			total += int(s["count"])
	return total


func get_pending_total() -> int:
	var total: int = 0
	for p in pending:
		total += int(p["count"])
	return total


func find_empty_slot() -> int:
	for i in slots.size():
		if slots[i] == null:
			return i
	return -1


func count_empty_slots() -> int:
	var n: int = 0
	for s in slots:
		if s == null:
			n += 1
	return n


func _stack_limit(item_id: String) -> int:
	var def: ItemData = _db.get_item(item_id)
	if def == null:
		return 1
	return def.get_stack_limit()


## Adiciona sem emitir sinais. Retorna a quantidade que NÃO coube.
func _add(item_id: String, amount: int) -> int:
	if amount <= 0:
		return 0
	if not _db.has_item(item_id):
		return amount
	var limit: int = _stack_limit(item_id)
	var remaining: int = amount
	if limit > 1:
		for i in slots.size():
			if remaining <= 0:
				break
			if slots[i] == null:
				continue
			var slot: Dictionary = slots[i]
			if slot["id"] == item_id and int(slot["count"]) < limit:
				var put: int = mini(limit - int(slot["count"]), remaining)
				slot["count"] = int(slot["count"]) + put
				remaining -= put
	while remaining > 0:
		var empty: int = find_empty_slot()
		if empty == -1:
			break
		var put_new: int = mini(limit, remaining)
		slots[empty] = {"id": item_id, "count": put_new}
		remaining -= put_new
	return remaining


## Diz se TODOS os itens da lista cabem (considerando pilhas e slots vazios), sem alterar nada.
## `list` é uma lista de {"id": String, "amount": int}. Recompensas pendentes não contam como espaço.
func can_fit(list: Array) -> bool:
	var backup: Array = slots.duplicate(true)
	var fits: bool = true
	for entry in list:
		var d: Dictionary = entry
		if _add(str(d["id"]), int(d["amount"])) > 0:
			fits = false
			break
	for i in slots.size():
		slots[i] = backup[i]
	return fits


## Adiciona ao inventário. Retorna a quantidade que NÃO coube (0 = tudo guardado).
func add_item(item_id: String, amount: int) -> int:
	var remaining: int = _add(item_id, amount)
	var added: int = amount - remaining
	if added > 0:
		item_added.emit(item_id, added)
		changed.emit()
	return remaining


## Como add_item, mas o que não couber vira recompensa pendente (nunca se perde).
## Retorna a quantidade que ficou pendente.
func add_or_hold(item_id: String, amount: int) -> int:
	var remaining: int = add_item(item_id, amount)
	if remaining > 0:
		hold_pending(item_id, remaining)
		overflowed.emit(item_id, remaining)
		changed.emit()
	return remaining


## Guarda uma quantidade como recompensa pendente (sem tentar colocar nos slots).
func hold_pending(item_id: String, amount: int) -> void:
	if amount <= 0:
		return
	for p in pending:
		if p["id"] == item_id:
			p["count"] = int(p["count"]) + amount
			return
	pending.append({"id": item_id, "count": amount})


## Tenta colocar no inventário as recompensas pendentes (na ordem em que chegaram).
func flush_pending() -> int:
	if _flushing or pending.is_empty():
		return 0
	_flushing = true
	var moved: int = 0
	var still: Array = []
	for p in pending:
		var id: String = str(p["id"])
		var count: int = int(p["count"])
		var left: int = _add(id, count)
		moved += count - left
		if left > 0:
			still.append({"id": id, "count": left})
	pending = still
	_flushing = false
	if moved > 0:
		pending_flushed.emit(moved)
		changed.emit()
	return moved


## Remove a quantidade pedida (tudo ou nada). Retorna false se não houver o suficiente.
func remove_item(item_id: String, amount: int) -> bool:
	if amount <= 0 or get_count(item_id) < amount:
		return false
	_remove_silent(item_id, amount)
	_after_space_freed()
	return true


## Troca atômica (tudo ou nada): tira `removals` ({"id": quantidade}) e coloca `additions`
## ([{"id", "amount"}]) no inventário. Se faltar material, nada muda (MISSING). Se o resultado não couber,
## mesmo depois de tirar os materiais, tudo volta exatamente como estava (FULL). Nada vai para os pendentes:
## o resultado de uma criação só existe se couber de verdade.
func exchange(removals: Dictionary, additions: Array) -> int:
	for id in removals.keys():
		var need: int = int(removals[id])
		if need < 0 or get_count(str(id)) < need:
			return Exchange.MISSING
	for entry in additions:
		var add_entry: Dictionary = entry
		if not _db.has_item(str(add_entry["id"])) or int(add_entry["amount"]) <= 0:
			return Exchange.FULL
	var backup: Array = slots.duplicate(true)
	for id in removals.keys():
		var need2: int = int(removals[id])
		if need2 > 0:
			_remove_silent(str(id), need2)
	for entry in additions:
		var d: Dictionary = entry
		if _add(str(d["id"]), int(d["amount"])) > 0:
			for i in slots.size():
				slots[i] = backup[i]
			return Exchange.FULL
	for entry in additions:
		var done: Dictionary = entry
		item_added.emit(str(done["id"]), int(done["amount"]))
	_after_space_freed()
	return Exchange.OK


## Tira itens sem emitir sinais (quem chama confere a quantidade antes). Começa pelos últimos slots.
func _remove_silent(item_id: String, amount: int) -> void:
	var remaining: int = amount
	var i: int = slots.size() - 1
	while i >= 0 and remaining > 0:
		if slots[i] != null:
			var slot: Dictionary = slots[i]
			if slot["id"] == item_id:
				var take: int = mini(int(slot["count"]), remaining)
				slot["count"] = int(slot["count"]) - take
				remaining -= take
				if int(slot["count"]) <= 0:
					slots[i] = null
		i -= 1


func remove_from_slot(index: int, amount: int) -> bool:
	if index < 0 or index >= slots.size() or amount <= 0 or slots[index] == null:
		return false
	var slot: Dictionary = slots[index]
	if int(slot["count"]) < amount:
		return false
	slot["count"] = int(slot["count"]) - amount
	if int(slot["count"]) <= 0:
		slots[index] = null
	_after_space_freed()
	return true


## Troca o conteúdo de um slot por um item (usado ao substituir equipamentos).
func replace_slot(index: int, item_id: String, count: int) -> void:
	if index < 0 or index >= slots.size():
		return
	slots[index] = {"id": item_id, "count": count}
	changed.emit()


## Divide uma pilha: move `amount` unidades para um slot vazio.
func split_stack(index: int, amount: int) -> bool:
	if index < 0 or index >= slots.size() or slots[index] == null:
		return false
	var slot: Dictionary = slots[index]
	if amount < 1 or amount >= int(slot["count"]):
		return false
	var empty: int = find_empty_slot()
	if empty == -1:
		return false
	slot["count"] = int(slot["count"]) - amount
	slots[empty] = {"id": slot["id"], "count": amount}
	changed.emit()
	return true


## Junta pilhas iguais ao máximo permitido e remove os buracos entre os itens.
func consolidate() -> void:
	var entries: Array = []
	var stack_index: Dictionary = {}
	for s in slots:
		if s == null:
			continue
		var id: String = str(s["id"])
		var count: int = int(s["count"])
		if _stack_limit(id) > 1:
			if stack_index.has(id):
				var existing: Dictionary = entries[stack_index[id]]
				existing["count"] = int(existing["count"]) + count
			else:
				stack_index[id] = entries.size()
				entries.append({"id": id, "count": count})
		else:
			entries.append({"id": id, "count": count})
	var rebuilt: Array = []
	for e in entries:
		var id2: String = str(e["id"])
		var left: int = int(e["count"])
		var limit: int = _stack_limit(id2)
		while left > 0:
			var put: int = mini(limit, left)
			rebuilt.append({"id": id2, "count": put})
			left -= put
	for i in slots.size():
		slots[i] = rebuilt[i] if i < rebuilt.size() else null
	_after_space_freed()


func _after_space_freed() -> void:
	flush_pending()
	changed.emit()


## Carrega os slots salvos. Retorna a lista de entradas que não puderam ser colocadas:
## {"id", "count", "known"} (known = false quando o ID de item não existe mais).
func load_slots(raw: Array) -> Array:
	var rejected: Array = []
	for i in slots.size():
		slots[i] = null
	for i in raw.size():
		var entry: Variant = raw[i]
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = entry
		var id: String = str(d.get("id", ""))
		var count: int = int(d.get("count", 0))
		if id == "" or count <= 0:
			continue
		if not _db.has_item(id):
			rejected.append({"id": id, "count": count, "known": false})
			continue
		var limit: int = _stack_limit(id)
		var placed: int = mini(count, limit)
		if i < slots.size():
			slots[i] = {"id": id, "count": placed}
			if count > placed:
				rejected.append({"id": id, "count": count - placed, "known": true})
		else:
			rejected.append({"id": id, "count": count, "known": true})
	changed.emit()
	return rejected


## Cópia dos slots em formato simples (listas, dicionários, números e textos) para o JSON.
func to_array() -> Array:
	return slots.duplicate(true)


func pending_to_array() -> Array:
	return pending.duplicate(true)
