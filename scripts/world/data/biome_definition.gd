extends Resource
## 0.8.0: um bioma (floresta temperada, floresta densa, pinheiros, região fria...). Somente dados.
## Cada bioma é um .tres em res://data/world/biomes/. A cor `map_color` é a cor do bioma nas imagens de bioma.
##
## A vegetação NÃO é sorteada a cada partida: cada árvore/pedra nasce de uma conta fixa sobre a posição
## (sempre a mesma), dentro do que o bioma permite. A imagem de densidade do mapa controla onde a floresta
## fica mais fechada ou mais aberta.

@export var biome_id: String = ""
@export var display_name: String = ""
@export var map_color: Color = Color.BLACK
## Cor usada no painel de depuração e no minimapa.
@export var debug_color: Color = Color.WHITE

@export_group("Árvores")
## Espécies possíveis (arquivos de recurso: data/world/species/...) e o peso de cada uma (mesma ordem).
@export var tree_species: Array[Resource] = []
@export var tree_weights: PackedFloat32Array = PackedFloat32Array()
## Chance de nascer uma árvore em cada célula candidata de 2 x 2 tiles (0 = nenhuma, 1 = todas).
@export_range(0.0, 1.0, 0.01) var tree_density: float = 0.3
## Distância mínima entre troncos, em tiles (além da grade de 2 tiles).
@export_range(1.0, 8.0, 0.5) var tree_min_spacing_tiles: float = 1.5
## Terrenos onde árvores podem nascer.
@export var tree_terrains: PackedStringArray = PackedStringArray(["grass"])

@export_group("Rochas")
@export var rock_species: Array[Resource] = []
@export var rock_weights: PackedFloat32Array = PackedFloat32Array()
## Chance por célula candidata de 4 x 4 tiles.
@export_range(0.0, 1.0, 0.01) var rock_density: float = 0.05
@export var rock_terrains: PackedStringArray = PackedStringArray(["grass", "dirt", "stone_ground"])

@export_group("Decoração (tiles sem colisão)")
## Tiles de enfeite (coordenadas no tileset medieval: flores, tufos, pedrinhas), com o peso de cada um.
@export var decor_tiles: Array[Vector2i] = []
@export var decor_weights: PackedFloat32Array = PackedFloat32Array()
## Chance de enfeite por tile livre.
@export_range(0.0, 1.0, 0.01) var decor_density: float = 0.04
@export var decor_terrains: PackedStringArray = PackedStringArray(["grass"])


## Escolhe um item de `list` com `weights` a partir de um número 0..1 (determinístico).
static func pick_weighted(list: Array, weights: PackedFloat32Array, r: float) -> Variant:
	if list.is_empty():
		return null
	var total: float = 0.0
	for i in list.size():
		total += weights[i] if i < weights.size() else 1.0
	if total <= 0.0:
		return list[0]
	var acc: float = 0.0
	var target: float = r * total
	for i in list.size():
		acc += weights[i] if i < weights.size() else 1.0
		if target < acc:
			return list[i]
	return list[list.size() - 1]
