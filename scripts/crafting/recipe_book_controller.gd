extends RefCounted
## Controlador do Livro de Receitas (0.6.1). Liga a janela do livro ao sistema de criação:
## consulta as receitas da estação, desconta o que está reservado na grade manual, pede a fabricação
## e avisa a janela quando a lista precisa ser refeita. Não guarda receitas nem consome itens sozinho.

signal changed

const CraftingRecipe = preload("res://scripts/data/crafting_recipe.gd")

## Estação do livro: CraftingRecipe.StationType.INVENTORY_2X2 (inventário) ou WORKBENCH_3X3 (bancada).
var station_type: int = CraftingRecipe.StationType.INVENTORY_2X2
## Função sem argumentos que devolve as reservas da grade manual ({"wood_plank": 2}).
var reserved_provider: Callable = Callable()


func setup(station: int, provider: Callable) -> void:
	station_type = station
	reserved_provider = provider
	if not Game.inventory.changed.is_connected(_on_inventory_changed):
		Game.inventory.changed.connect(_on_inventory_changed)


func reserved() -> Dictionary:
	if reserved_provider.is_valid():
		var r: Variant = reserved_provider.call()
		if typeof(r) == TYPE_DICTIONARY:
			return r
	return {}


## Receitas que dá para fabricar agora nesta estação (somente com material livre suficiente).
func get_entries() -> Array:
	return Game.crafting.get_craftable_recipes(station_type, reserved())


## Pede UMA fabricação. Retorna {"ok": bool, "message": String, ...} (ver Game.craft_recipe).
func craft(recipe_id: String) -> Dictionary:
	return Game.craft_recipe(recipe_id, station_type, reserved())


func station_label() -> String:
	if station_type == CraftingRecipe.StationType.WORKBENCH_3X3:
		return "Bancada 3x3"
	return "Inventário 2x2"


func _on_inventory_changed() -> void:
	changed.emit()
