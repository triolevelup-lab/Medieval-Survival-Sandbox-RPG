extends RefCounted
## Sistema de criação: confere a grade, a receita, os materiais e o espaço, e cria o item (tudo ou nada).
##
## A interface só PEDE (preview / craft); quem decide é este sistema. No futuro, com servidor, a mesma
## pergunta pode ser enviada ao servidor com os mesmos dados simples (IDs da grade e tamanho).

const CraftingRecipe = preload("res://scripts/data/crafting_recipe.gd")
const CraftingGrid = preload("res://scripts/crafting/crafting_grid.gd")
const CraftingRecipeDatabase = preload("res://scripts/crafting/crafting_recipe_database.gd")
const ItemDatabase = preload("res://scripts/systems/item_database.gd")
const Inventory = preload("res://scripts/systems/inventory.gd")

## Valores novos sempre no FIM. 0.6.1: UNKNOWN_RECIPE e WRONG_STATION (fabricação pelo Livro de Receitas).
enum Status { OK, EMPTY, NO_RECIPE, NEEDS_WORKBENCH, MISSING_MATERIALS, INVENTORY_FULL, UNKNOWN_RECIPE, WRONG_STATION }

const MESSAGES := {
	Status.EMPTY: "Coloque materiais na grade.",
	Status.NO_RECIPE: "Nenhuma receita com esse formato.",
	Status.NEEDS_WORKBENCH: "Esta receita precisa da bancada de trabalho.",
	Status.MISSING_MATERIALS: "Materiais insuficientes.",
	Status.INVENTORY_FULL: "Inventário cheio! Libere espaço para criar.",
	Status.UNKNOWN_RECIPE: "Receita não encontrada.",
	Status.WRONG_STATION: "Esta receita precisa da bancada de trabalho.",
}

var recipes: CraftingRecipeDatabase
var _items: ItemDatabase
var _inventory: Inventory


func setup(items: ItemDatabase, inventory: Inventory) -> void:
	_items = items
	_inventory = inventory
	recipes = CraftingRecipeDatabase.new()
	recipes.load_all(items)


## O que a grade forma agora, sem mudar nada:
## {"status", "recipe" (ou null), "output_id", "amount", "missing": {id: quantidade que falta}}
func preview(grid: CraftingGrid) -> Dictionary:
	var result: Dictionary = {"status": Status.EMPTY, "recipe": null, "output_id": "", "amount": 0, "missing": {}}
	if grid == null or grid.is_empty():
		return result
	var ids: Array = grid.to_ids()
	var recipe: CraftingRecipe = recipes.find_match(ids, grid.width, grid.height)
	if recipe == null:
		var bigger: CraftingRecipe = recipes.find_bigger_grid_match(ids, grid.width, grid.height)
		result["status"] = Status.NEEDS_WORKBENCH if bigger != null else Status.NO_RECIPE
		return result
	result["recipe"] = recipe
	result["output_id"] = recipe.output_item_id
	result["amount"] = recipe.output_amount
	var missing: Dictionary = missing_for(recipe.get_requirements())
	result["missing"] = missing
	if not missing.is_empty():
		result["status"] = Status.MISSING_MATERIALS
		return result
	result["status"] = Status.OK
	return result


## Quanto falta de cada item para cobrir a lista pedida ({} = tem tudo).
## `reserved` (0.6.1): unidades presas na grade manual, descontadas do que existe.
func missing_for(requirements: Dictionary, reserved: Dictionary = {}) -> Dictionary:
	var missing: Dictionary = {}
	for id in requirements.keys():
		var free: int = _inventory.get_count(str(id)) - int(reserved.get(id, 0))
		var lack: int = int(requirements[id]) - free
		if lack > 0:
			missing[id] = lack
	return missing


## Cria UMA vez o resultado da grade. Consome as quantidades da receita, como no livro.
## Tudo ou nada: se faltar material ou espaço, o inventário não muda.
## Retorna o mesmo dicionário de preview() com o status final.
func craft(grid: CraftingGrid) -> Dictionary:
	var result: Dictionary = preview(grid)
	if int(result["status"]) != Status.OK:
		return result
	var recipe: CraftingRecipe = result["recipe"]
	var outcome: int = _inventory.exchange(recipe.get_requirements(), [{"id": recipe.output_item_id, "amount": recipe.output_amount}])
	if outcome == Inventory.Exchange.MISSING:
		result["status"] = Status.MISSING_MATERIALS
	elif outcome == Inventory.Exchange.FULL:
		result["status"] = Status.INVENTORY_FULL
	return result


# ---------------------------------------------------------------- Livro de Receitas (0.6.1)

## Receitas que podem ser feitas AGORA na estação (CraftingRecipe.StationType): habilitadas, permitidas
## pela estação e com TODOS os materiais livres em quantidade suficiente. `reserved` são as unidades
## presas na grade manual ({"wood_plank": 2}); elas não contam como livres.
## Cada entrada: {"recipe_id", "name", "output_id", "amount", "station", "ingredients": [{"id", "amount"}]}.
func get_craftable_recipes(station_type: int, reserved: Dictionary = {}) -> Array:
	var size: Vector2i = CraftingRecipe.station_size(station_type)
	var list: Array = []
	for r in recipes.get_for_grid(size.x, size.y):
		var recipe: CraftingRecipe = r
		var req: Dictionary = recipe.get_requirements()
		if req.is_empty() or not missing_for(req, reserved).is_empty():
			continue
		var ingredients: Array = []
		for id in req.keys():
			ingredients.append({"id": str(id), "amount": int(req[id])})
		list.append({
			"recipe_id": recipe.recipe_id,
			"name": recipe.display_name,
			"output_id": recipe.output_item_id,
			"amount": recipe.output_amount,
			"station": recipe.station_type,
			"ingredients": ingredients,
		})
	return list


## Fabrica UMA vez a receita pelo ID, sem a grade (Livro de Receitas). Mesmo cuidado da grade manual:
## receita existe e está habilitada, a estação permite, os materiais LIVRES bastam (as reservas da grade
## não são tocadas) e o resultado cabe; a troca é atômica (exchange do inventário, tudo ou nada).
## Retorna {"status", "recipe" (ou null), "output_id", "amount", "missing"}.
func craft_recipe(recipe_id: String, station_type: int, reserved: Dictionary = {}) -> Dictionary:
	var result: Dictionary = {"status": Status.UNKNOWN_RECIPE, "recipe": null, "output_id": "", "amount": 0, "missing": {}}
	var recipe: CraftingRecipe = recipes.get_recipe(recipe_id)
	if recipe == null or not recipe.enabled:
		return result
	result["recipe"] = recipe
	result["output_id"] = recipe.output_item_id
	result["amount"] = recipe.output_amount
	var size: Vector2i = CraftingRecipe.station_size(station_type)
	if not recipe.fits_grid(size.x, size.y):
		result["status"] = Status.WRONG_STATION
		return result
	var req: Dictionary = recipe.get_requirements()
	var missing: Dictionary = missing_for(req, reserved)
	result["missing"] = missing
	if req.is_empty() or not missing.is_empty():
		result["status"] = Status.MISSING_MATERIALS
		return result
	var outcome: int = _inventory.exchange(req, [{"id": recipe.output_item_id, "amount": recipe.output_amount}])
	if outcome == Inventory.Exchange.OK:
		result["status"] = Status.OK
	elif outcome == Inventory.Exchange.MISSING:
		result["status"] = Status.MISSING_MATERIALS
	else:
		result["status"] = Status.INVENTORY_FULL
	return result


static func message(status: int) -> String:
	return str(MESSAGES.get(status, ""))
