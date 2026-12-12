extends RefCounted
## Compara uma grade com uma receita. Somente funções estáticas (sem estado), fáceis de testar
## e de reaproveitar num servidor no futuro.
##
## Regras:
## - receitas com formato: o desenho da grade é recortado (linhas/colunas vazias da borda saem) e
##   precisa ser IGUAL ao desenho recortado da receita, célula por célula (vale em qualquer posição);
## - allow_mirror: o desenho espelhado na horizontal também vale;
## - receitas sem formato (preparado): só a contagem de cada item importa.

const CraftingRecipe = preload("res://scripts/data/crafting_recipe.gd")


## Retângulo ocupado da grade: Rect2i(x, y, largura, altura). Tamanho zero = grade vazia.
static func grid_bounds(ids: Array, width: int, height: int) -> Rect2i:
	var min_x: int = width
	var min_y: int = height
	var max_x: int = -1
	var max_y: int = -1
	for y in height:
		for x in width:
			if str(ids[y * width + x]) != "":
				min_x = mini(min_x, x)
				min_y = mini(min_y, y)
				max_x = maxi(max_x, x)
				max_y = maxi(max_y, y)
	if max_x < 0:
		return Rect2i()
	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)


## Retângulo ocupado do desenho da receita.
static func pattern_bounds(recipe: CraftingRecipe) -> Rect2i:
	var min_x: int = 1000
	var min_y: int = 1000
	var max_x: int = -1
	var max_y: int = -1
	for y in recipe.pattern.size():
		for x in recipe.pattern[y].length():
			if recipe.cell_item(x, y) != "":
				min_x = mini(min_x, x)
				min_y = mini(min_y, y)
				max_x = maxi(max_x, x)
				max_y = maxi(max_y, y)
	if max_x < 0:
		return Rect2i()
	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)


## true se a grade (lista de IDs, linha por linha) forma a receita.
static func matches(recipe: CraftingRecipe, ids: Array, width: int, height: int) -> bool:
	if recipe == null or not recipe.enabled or ids.size() != width * height:
		return false
	if not recipe.fits_grid(width, height):
		return false
	if recipe.shapeless:
		return _matches_shapeless(recipe, ids)
	var gb: Rect2i = grid_bounds(ids, width, height)
	var pb: Rect2i = pattern_bounds(recipe)
	if gb.size == Vector2i.ZERO or pb.size == Vector2i.ZERO:
		return false
	if gb.size != pb.size:
		return false
	if _compare(recipe, ids, width, gb, pb, false):
		return true
	return recipe.allow_mirror and _compare(recipe, ids, width, gb, pb, true)


static func _compare(recipe: CraftingRecipe, ids: Array, width: int, gb: Rect2i, pb: Rect2i, mirror: bool) -> bool:
	for dy in gb.size.y:
		for dx in gb.size.x:
			var px: int = (pb.size.x - 1 - dx) if mirror else dx
			var want: String = recipe.cell_item(pb.position.x + px, pb.position.y + dy)
			var have: String = str(ids[(gb.position.y + dy) * width + gb.position.x + dx])
			if want != have:
				return false
	return true


static func _matches_shapeless(recipe: CraftingRecipe, ids: Array) -> bool:
	var have: Dictionary = {}
	for c in ids:
		var id: String = str(c)
		if id != "":
			have[id] = int(have.get(id, 0)) + 1
	var want: Dictionary = recipe.get_requirements()
	if want.is_empty() or have.size() != want.size():
		return false
	for id in want.keys():
		if int(have.get(id, 0)) != int(want[id]):
			return false
	return true


## Desenho recortado em texto (para detectar receitas repetidas): "wood_plank,wood_plank|stick,".
static func signature(recipe: CraftingRecipe, mirror: bool = false) -> String:
	if recipe.shapeless:
		var parts := PackedStringArray()
		for id in recipe.shapeless_items:
			parts.append(str(id))
		parts.sort()
		return "shapeless:" + ",".join(parts)
	var pb: Rect2i = pattern_bounds(recipe)
	var rows := PackedStringArray()
	for dy in pb.size.y:
		var row := PackedStringArray()
		for dx in pb.size.x:
			var px: int = (pb.size.x - 1 - dx) if mirror else dx
			row.append(recipe.cell_item(pb.position.x + px, pb.position.y + dy))
		rows.append(",".join(row))
	return "|".join(rows)
