extends RefCounted
## Catálogo de receitas: carrega todos os .tres da pasta RECIPE_DIR, confere cada um e responde
## "qual receita esta grade forma?". Receita inválida é avisada no log e fica de fora (não trava o jogo).

const CraftingRecipe = preload("res://scripts/data/crafting_recipe.gd")
const Matcher = preload("res://scripts/crafting/crafting_recipe_matcher.gd")
const ItemDatabase = preload("res://scripts/systems/item_database.gd")
const RECIPE_DIR := "res://data/recipes"

var _recipes: Dictionary = {}     # recipe_id -> CraftingRecipe (somente as válidas)
var _order: Array = []            # ordem de carregamento (ordem alfabética dos arquivos)
var errors: PackedStringArray = PackedStringArray()


func load_all(items: ItemDatabase, dir: String = RECIPE_DIR) -> void:
	_recipes.clear()
	_order.clear()
	errors.clear()
	var files: PackedStringArray = DirAccess.get_files_at(dir)
	var names: Array = []
	for file_name in files:
		var clean: String = file_name.trim_suffix(".remap")
		if clean.ends_with(".tres") or clean.ends_with(".res"):
			names.append(clean)
	names.sort()
	for clean in names:
		var res: Resource = load(dir + "/" + str(clean))
		var recipe := res as CraftingRecipe
		if recipe == null:
			_error("arquivo de receita inválido: " + str(clean))
			continue
		add_recipe(recipe, items)
	if _recipes.is_empty():
		push_warning("Receitas: nenhuma receita válida encontrada em " + dir)


## Confere e adiciona uma receita. Retorna false (com aviso) se ela tiver algum problema.
func add_recipe(recipe: CraftingRecipe, items: ItemDatabase) -> bool:
	var problems: PackedStringArray = validate(recipe, items)
	if not problems.is_empty():
		for p in problems:
			_error("'%s': %s" % [recipe.recipe_id, p])
		return false
	_recipes[recipe.recipe_id] = recipe
	_order.append(recipe.recipe_id)
	return true


## Lista de problemas da receita (vazia = receita válida).
func validate(recipe: CraftingRecipe, items: ItemDatabase) -> PackedStringArray:
	var p := PackedStringArray()
	if recipe.recipe_id == "":
		p.append("recipe_id vazio")
		return p
	if _recipes.has(recipe.recipe_id):
		p.append("recipe_id repetido")
	if items != null and not items.has_item(recipe.output_item_id):
		p.append("item de resultado inexistente: " + recipe.output_item_id)
	if recipe.output_amount < 1:
		p.append("output_amount precisa ser 1 ou mais")
	if items != null and items.has_item(recipe.output_item_id):
		var limit: int = items.get_item(recipe.output_item_id).get_stack_limit()
		if recipe.output_amount > limit:
			p.append("output_amount maior que a pilha do item (%d)" % limit)
	var station: Vector2i = CraftingRecipe.station_size(recipe.station_type)
	for id in recipe.units:
		if recipe.shapeless or id not in recipe.ingredients.values() or not recipe.units[id] is int or recipe.units[id] < 1 or recipe.units[id] > 99:
			p.append("quantidade por célula inválida")
	if recipe.shapeless:
		if recipe.shapeless_items.is_empty():
			p.append("receita sem formato sem itens")
		if recipe.shapeless_items.size() > station.x * station.y:
			p.append("itens demais para a estação")
		for id in recipe.shapeless_items:
			if items != null and not items.has_item(id):
				p.append("ingrediente inexistente: " + id)
		return p
	if recipe.grid_width < 1 or recipe.grid_height < 1:
		p.append("grid_width/grid_height inválidos")
	if recipe.grid_width > station.x or recipe.grid_height > station.y:
		p.append("o desenho (%dx%d) não cabe na estação (%dx%d)" % [recipe.grid_width, recipe.grid_height, station.x, station.y])
	if recipe.pattern.size() != recipe.grid_height:
		p.append("pattern tem %d linhas, grid_height é %d" % [recipe.pattern.size(), recipe.grid_height])
	var used := 0
	for y in recipe.pattern.size():
		var row: String = recipe.pattern[y]
		if row.length() != recipe.grid_width:
			p.append("linha %d do pattern tem %d colunas, grid_width é %d" % [y + 1, row.length(), recipe.grid_width])
		for x in row.length():
			var c: String = row.substr(x, 1)
			if CraftingRecipe.is_empty_char(c):
				continue
			used += 1
			if not recipe.ingredients.has(c):
				p.append("letra '%s' sem ingrediente" % c)
				continue
			var id: String = str(recipe.ingredients[c])
			if items != null and not items.has_item(id):
				p.append("ingrediente inexistente: " + id)
	if used == 0:
		p.append("pattern vazio")
	if p.is_empty():
		var sig: String = Matcher.signature(recipe)
		var sig_m: String = Matcher.signature(recipe, true)
		for other_id in _order:
			var other: CraftingRecipe = _recipes[other_id]
			var other_sig: String = Matcher.signature(other)
			var same: bool = other_sig == sig or (recipe.allow_mirror and other_sig == sig_m)
			if not same and other.allow_mirror:
				same = Matcher.signature(other, true) == sig
			if same:
				p.append("mesmo desenho da receita '%s'" % other_id)
	return p


func _error(text: String) -> void:
	errors.append(text)
	push_warning("Receitas: " + text)


func has_recipe(recipe_id: String) -> bool:
	return _recipes.has(recipe_id)


func get_recipe(recipe_id: String) -> CraftingRecipe:
	return _recipes.get(recipe_id, null)


func count() -> int:
	return _recipes.size()


## Receitas que podem ser feitas numa grade desse tamanho (2x2 = só as do inventário; 3x3 = todas).
func get_for_grid(width: int, height: int) -> Array:
	var list: Array = []
	for id in _order:
		var r: CraftingRecipe = _recipes[id]
		if r.enabled and r.fits_grid(width, height):
			list.append(r)
	return list


## Receita formada pela grade, ou null. Receitas da bancada nunca são reconhecidas na grade 2x2.
func find_match(ids: Array, width: int, height: int) -> CraftingRecipe:
	for id in _order:
		var r: CraftingRecipe = _recipes[id]
		if Matcher.matches(r, ids, width, height):
			return r
	return null


## Receita que a grade formaria numa grade maior (3x3), ou null. Serve para avisar na grade 2x2:
## "Esta receita precisa da bancada".
func find_bigger_grid_match(ids: Array, width: int, height: int) -> CraftingRecipe:
	var big_w: int = maxi(width, 3)
	var big_h: int = maxi(height, 3)
	if big_w == width and big_h == height:
		return null
	# Copia o desenho para uma grade 3x3 e procura de novo.
	var big: Array = []
	for i in big_w * big_h:
		big.append("")
	for y in height:
		for x in width:
			big[y * big_w + x] = ids[y * width + x]
	return find_match(big, big_w, big_h)
