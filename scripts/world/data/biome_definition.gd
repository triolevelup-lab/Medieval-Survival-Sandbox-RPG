extends Resource
## Bioma do mundo (0.8.0). Somente dados: quais árvores, rochas e decorações aparecem e com que frequência.
## O bioma de cada tile vem da imagem de biomas do mapa (cor = map_color).
##
## Como os objetos são distribuídos (sempre igual para o mesmo mundo, sem sorteio a cada vez que joga):
##   o mapa é dividido em quadradinhos de 2x2 tiles. Cada quadradinho recebe NO MÁXIMO um objeto:
##   árvore (chance tree_density), rocha (chance rock_density) ou nada. Isso garante espaço entre os objetos.
##   A decoração (flores, tufos) é decidida tile a tile (decor_density) e nunca bloqueia nada.
## 0.10.0: a espécie só nasce onde o habitat dela permite (allowed_biome_ids / allowed_terrain_ids em
## ResourceNodeData). O sorteio é feito só entre as espécies válidas para o bioma E o terreno do tile.

@export var biome_id: String = ""
@export var display_name: String = ""
## Cor exata deste bioma na imagem de biomas do mapa.
@export var map_color: Color = Color.BLACK
## Cor usada na sobreposição de depuração e no minimapa.
@export var debug_color: Color = Color.WHITE

@export_group("Árvores")
## Espécies (arquivos de dados de recurso) e pesos (mesma ordem; peso maior = mais comum).
@export var tree_species: Array[Resource] = []
@export var tree_weights: PackedFloat32Array = PackedFloat32Array()
## Chance de cada quadradinho de 2x2 tiles ter uma árvore (0 a 1). Multiplicada pela imagem de densidade.
@export_range(0.0, 1.0, 0.01) var tree_density: float = 0.3
## Terrenos onde árvores podem nascer.
@export var tree_terrains: PackedStringArray = PackedStringArray(["grass"])

@export_group("Rochas")
@export var rock_species: Array[Resource] = []
@export var rock_weights: PackedFloat32Array = PackedFloat32Array()
@export_range(0.0, 1.0, 0.01) var rock_density: float = 0.03
@export var rock_terrains: PackedStringArray = PackedStringArray(["grass", "dirt", "stone_ground"])

@export_group("Decoração (tiles sem colisão)")
## Coordenadas dos tiles de decoração no tileset original (assets/tilesets/medieval_tileset.png).
@export var decor_tiles: Array[Vector2i] = []
@export var decor_weights: PackedFloat32Array = PackedFloat32Array()
@export_range(0.0, 1.0, 0.01) var decor_density: float = 0.04
@export var decor_terrains: PackedStringArray = PackedStringArray(["grass"])
## 0.10.0: imagem própria da decoração deste bioma (vazio = tileset original). As coordenadas de decor_tiles passam a
## ser nesta imagem.
@export var decor_texture: Texture2D
## 0.10.0: tamanho, em células de 32 px, de cada tile de decor_tiles (mesma ordem; faltando = 1x1). Desenho maior que
## um tile usa um tile de várias células (sem reduzir o desenho), apoiado na base da célula onde nasce e centrado nela.
@export var decor_tile_sizes: Array[Vector2i] = []


## 0.10.0: tamanho (células) do tile de decoração `atlas` deste bioma.
func decor_size(atlas: Vector2i) -> Vector2i:
	var i: int = decor_tiles.find(atlas)
	if i >= 0 and i < decor_tile_sizes.size():
		return decor_tile_sizes[i]
	return Vector2i.ONE


## 0.10.0: espécies da lista que podem nascer neste bioma e terreno, com o peso do bioma vezes o habitat_weight.
## Retorna [lista, pesos]. Uma espécie sem os campos de habitat (outro tipo de recurso) passa sem filtro.
static func habitat_candidates(list: Array, weights: PackedFloat32Array, biome_id: String, terrain_id: String) -> Array:
	var out: Array = []
	var w := PackedFloat32Array()
	for i in list.size():
		var sp: Resource = list[i]
		if sp == null:
			continue
		var hw: float = 1.0
		if sp.has_method("allows_habitat"):
			if not bool(sp.call("allows_habitat", biome_id, terrain_id)):
				continue
			hw = float(sp.get("habitat_weight"))
		var bw: float = weights[i] if i < weights.size() else 1.0
		if bw * hw <= 0.0:
			continue
		out.append(sp)
		w.append(bw * hw)
	return [out, w]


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
