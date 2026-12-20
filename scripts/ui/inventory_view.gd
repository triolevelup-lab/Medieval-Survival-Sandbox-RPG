extends RefCounted
## Ajuda das janelas de inventário (0.6): quantidade "livre" de cada slot, descontando o que está
## reservado na grade de criação. A reserva sai dos ÚLTIMOS slots primeiro, na mesma ordem em que a
## criação consome os materiais (Inventory._remove_silent), para o número mostrado bater com o resultado.


## Lista com a quantidade a mostrar em cada slot (0 para slots vazios).
## `inventory` é o Inventory do jogo (Game.inventory); `panel` é o CraftingPanel da janela.
static func free_counts(inventory, panel) -> Array:
	var result: Array = []
	var count: int = inventory.get_slot_count()
	for i in count:
		var data: Variant = inventory.get_slot(i)
		result.append(0 if data == null else int(data["count"]))
	if panel == null or panel.get("grid") == null:
		return result
	var left: Dictionary = panel.grid.get_requirements()
	var i2: int = count - 1
	while i2 >= 0:
		var data2: Variant = inventory.get_slot(i2)
		if data2 != null:
			var id: String = str(data2["id"])
			var take: int = mini(int(left.get(id, 0)), int(result[i2]))
			if take > 0:
				result[i2] = int(result[i2]) - take
				left[id] = int(left[id]) - take
		i2 -= 1
	return result
