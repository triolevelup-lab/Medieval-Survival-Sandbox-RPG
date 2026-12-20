extends Resource
## Receita de criação (somente dados). Cada receita é um arquivo .tres em res://data/recipes/.
## Para criar uma receita nova basta adicionar um .tres nessa pasta: nenhum código precisa mudar.
##
## Formato do padrão (pattern): uma linha de texto por linha da grade, uma letra por célula.
## Espaço (" ") ou ponto (".") = célula vazia. Cada letra é traduzida em `ingredients`, por exemplo:
##   pattern = ["PPP", " G ", " G "]   ingredients = {"P": "wood_plank", "G": "stick"}
## As linhas e colunas vazias da borda são ignoradas: o desenho pode ser montado em qualquer posição
## de uma grade maior (translação). Com allow_mirror ligado, o desenho espelhado também vale.

## Onde a receita pode ser feita. Os valores novos entram sempre no FIM da lista.
## INVENTORY_2X2: grade pessoal do inventário (e também na bancada, que é maior).
## WORKBENCH_3X3: somente na bancada de trabalho.
enum StationType { INVENTORY_2X2, WORKBENCH_3X3 }

const STATION_SIZES := {
	StationType.INVENTORY_2X2: Vector2i(2, 2),
	StationType.WORKBENCH_3X3: Vector2i(3, 3),
}
const EMPTY_CHARS := [" ", "."]

@export var recipe_id: String = ""
@export var display_name: String = ""
@export var station_type: StationType = StationType.INVENTORY_2X2
## Tamanho do desenho (sem contar a translação). Precisa caber na estação.
@export var grid_width: int = 1
@export var grid_height: int = 1
@export var pattern: PackedStringArray = PackedStringArray()
## Letra -> ID do item. Ex.: {"P": "wood_plank"}
@export var ingredients: Dictionary = {}
## Unidades por célula preenchida, por ID. Receitas históricas usam uma.
@export var units: Dictionary = {}
@export var output_item_id: String = ""
@export var output_amount: int = 1
@export var allow_mirror: bool = false
## Receita sem formato (a posição não importa, só os itens). Preparado: nenhuma receita da 0.6 usa.
## Para receitas sem formato, a lista `shapeless_items` diz os itens (um por célula).
@export var shapeless: bool = false
@export var shapeless_items: PackedStringArray = PackedStringArray()
@export var enabled: bool = true
## Categoria livre para organizar no futuro (ex.: "materiais", "ferramentas", "armas", "estruturas").
@export var category: String = ""


static func station_size(station: int) -> Vector2i:
	return STATION_SIZES.get(station, Vector2i(3, 3))


static func is_empty_char(c: String) -> bool:
	return c == "" or EMPTY_CHARS.has(c)


## A receita pode ser feita numa estação com essa grade? (receitas do inventário também valem na bancada)
func fits_grid(width: int, height: int) -> bool:
	var need: Vector2i = station_size(station_type)
	return width >= need.x and height >= need.y


## Item de uma célula do desenho ("" = vazia).
func cell_item(x: int, y: int) -> String:
	if y < 0 or y >= pattern.size():
		return ""
	var row: String = pattern[y]
	if x < 0 or x >= row.length():
		return ""
	var c: String = row.substr(x, 1)
	if is_empty_char(c):
		return ""
	return str(ingredients.get(c, "?" + c))


## Quantidade total de cada ingrediente por criação: {"wood_plank": 6, "stick": 3}.
func get_requirements() -> Dictionary:
	var req: Dictionary = {}
	if shapeless:
		for id in shapeless_items:
			req[id] = int(req.get(id, 0)) + 1
		return req
	for y in pattern.size():
		for x in pattern[y].length():
			var id: String = cell_item(x, y)
			if id != "":
				req[id] = int(req.get(id, 0)) + int(units.get(id, 1))
	return req
