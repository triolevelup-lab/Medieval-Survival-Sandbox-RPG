extends RefCounted
## Sorteio de loot. Funciona com qualquer tabela (loot_table.gd); não conhece monstros nem inventário.

const LootTable = preload("res://scripts/data/loot_table.gd")
const LootEntry = preload("res://scripts/data/loot_entry.gd")


## Rola a tabela UMA vez. Cada entrada tem a sua própria checagem de chance.
## Retorna uma lista de {"id": String, "amount": int}. Não altera nenhum inventário.
static func roll(table: LootTable, rng: RandomNumberGenerator) -> Array:
	var drops: Array = []
	if table == null:
		return drops
	for raw in table.entries:
		var entry := raw as LootEntry
		if entry == null or entry.item_id == "":
			continue
		if entry.drop_chance <= 0.0:
			continue
		if entry.drop_chance < 100.0 and rng.randf() * 100.0 >= entry.drop_chance:
			continue
		var low: int = mini(entry.min_amount, entry.max_amount)
		var high: int = maxi(entry.min_amount, entry.max_amount)
		var amount: int = rng.randi_range(low, high)
		if amount > 0:
			drops.append({"id": entry.item_id, "amount": amount})
	return drops


## Pior caso da tabela: a MAIOR quantidade que cada entrada pode entregar (ignora a chance de cair).
## Usado para garantir que há espaço no inventário ANTES de esgotar um recurso.
## Retorna uma lista de {"id": String, "amount": int}.
static func max_drops(table: LootTable) -> Array:
	var drops: Array = []
	if table == null:
		return drops
	for raw in table.entries:
		var entry := raw as LootEntry
		if entry == null or entry.item_id == "" or entry.drop_chance <= 0.0:
			continue
		var high: int = maxi(entry.min_amount, entry.max_amount)
		if high > 0:
			drops.append({"id": entry.item_id, "amount": high})
	return drops
