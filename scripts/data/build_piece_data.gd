extends Resource
## Definição de uma peça de construção (0.7). Cada peça é um arquivo .tres na pasta data/building_pieces.
## O sistema de construção só lê estes dados: para cadastrar uma peça nova basta criar o .tres (e a arte).
##
## Modos de posicionamento:
## - CELL: ocupa uma célula de 32 x 32 (pisos e telhados). A imagem é um atlas 4 x 4 de "máscaras de vizinhos"
##   (N=1, L=2, S=4, O=8) para as bordas e cantos se ajustarem sozinhos; segunda metade = rotação de 90 graus;
##   última linha = 4 quadros de construção.
## - EDGE: ocupa a BORDA entre duas células (paredes, portas, janelas, cercas, vigas, arcos). A rotação escolhe o
##   lado da célula: 0 = sul, 1 = oeste, 2 = norte, 3 = leste. Animações em sprite_frames: "h" / "v" (e "_build",
##   "_closed", "_open", "_opening", "_closing" nas portas e janelas).
## - VERTEX: ocupa o canto entre quatro células (pilares e colunas). Animações "p" e "p_build".
## Os valores novos dos enums entram sempre no FIM (os .tres guardam números).

enum Category { FLOOR, WALL, DOOR, WINDOW, ROOF, SUPPORT, FENCE }
enum PlacementMode { CELL, EDGE, VERTEX }
enum RenderLayer { GROUND, ENTITIES, ROOF }
enum Interaction { NONE, DOOR, WINDOW }
enum Support { NONE, ROOF, ENDS }
enum CollisionKind { NONE, BOX, DOOR, JAMBS }

const CATEGORY_NAMES := {
	Category.FLOOR: "PISOS",
	Category.WALL: "PAREDES",
	Category.DOOR: "PORTAS",
	Category.WINDOW: "JANELAS",
	Category.ROOF: "TELHADOS",
	Category.SUPPORT: "PILARES E VIGAS",
	Category.FENCE: "CERCAS E MUROS",
}
const MATERIAL_NAMES := {"wood": "Madeira", "stone": "Pedra"}

@export var piece_id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var category: Category = Category.FLOOR
## Subcategoria mostrada no catálogo (ex.: "Madeira", "Pedra", "Cumeeiras", "Vigas", "Arcos").
@export var subcategory: String = ""
## "wood" ou "stone" (preparado para outros materiais no futuro).
@export var material_type: String = "wood"
## Custo por peça: {"wood_plank": 4, "stick": 2}. Sempre IDs de itens existentes.
@export var material_costs: Dictionary = {}
@export var icon: Texture2D
## Imagem grande mostrada no painel de detalhes da bancada.
@export var preview_texture: Texture2D

@export_group("Visual")
## Peças EDGE e VERTEX: animações da peça (ver acima).
@export var sprite_frames: SpriteFrames
## Peças CELL: atlas das máscaras de vizinhos (ver acima).
@export var tile_atlas: Texture2D
## Tamanho de um quadro do atlas das peças CELL (pisos 32 x 32, telhados 32 x 40 por causa do beiral).
@export var tile_size: Vector2i = Vector2i(32, 32)
## Deslocamento (pixels) do desenho de uma peça CELL em relação ao canto da célula (telhado: (0, -56)).
@export var tile_draw_offset: Vector2 = Vector2.ZERO
@export var construction_frames: int = 4
## Ponto de apoio dentro do quadro das peças EDGE/VERTEX (o ponto que fica sobre a grade).
@export var anchor_offset: Vector2 = Vector2(28, 96)
@export var render_layer: RenderLayer = RenderLayer.ENTITIES
## Ordenação por Y: sempre pelo ponto de apoio no chão ("base"), nunca pela altura da arte.
@export var sort_mode: String = "base"

@export_group("Grade e física")
@export var placement_mode: PlacementMode = PlacementMode.CELL
@export var grid_size: Vector2i = Vector2i(1, 1)
## Base física na orientação H (largura x profundidade). Na orientação V os lados se invertem.
@export var footprint_size: Vector2 = Vector2(32, 8)
@export var collision_kind: CollisionKind = CollisionKind.BOX
@export var blocks_player: bool = true
@export var blocks_enemies: bool = true
@export var blocks_navigation: bool = true
## Quantas rotações a peça aceita: 1 (não gira), 2 ou 4.
@export var rotation_steps: int = 1
## Grupo de conexão automática: "wall_wood", "wall_stone", "fence_wood", "fence_stone", "floor", "roof", "beam", "support".
@export var autotile_group: String = ""
## Altura visual da parede em pixels (56 = parede inteira, 28 = baixa, 24 = cerca). Usada pelas juntas.
@export var wall_height: int = 56
@export var support_requirements: Support = Support.NONE
## Portas e janelas podem ser colocadas no lugar de uma parede (a parede sai e devolve parte do material).
@export var replaces_walls: bool = false

@export_group("Interação e edição")
@export var is_interactive: bool = false
@export var interaction_type: Interaction = Interaction.NONE
## Quadros por segundo das animações de abrir/fechar.
@export var interaction_speed: float = 10.0
@export var can_be_moved: bool = true
@export var can_be_rotated: bool = true
@export var can_be_demolished: bool = true
@export var can_mirror: bool = false
@export_range(0.0, 1.0) var demolition_refund_ratio: float = 0.5
## 0.7.0: duração da montagem automática (não é mais usada desde a 0.7.1; mantida para compatibilidade).
@export var build_time: float = 0.5
## 0.7.1: marteladas necessárias para terminar a peça (cada toque em CONSTRUIR = uma martelada).
@export_range(1, 20) var construction_hits_required: int = 3
@export var enabled: bool = true


func is_cell() -> bool:
	return placement_mode == PlacementMode.CELL


func is_edge() -> bool:
	return placement_mode == PlacementMode.EDGE


func is_vertex() -> bool:
	return placement_mode == PlacementMode.VERTEX


func is_roof() -> bool:
	return category == Category.ROOF


func is_wall_like() -> bool:
	return autotile_group.begins_with("wall_")


func is_openable() -> bool:
	return is_interactive and interaction_type != Interaction.NONE


func category_label() -> String:
	return str(CATEGORY_NAMES.get(category, ""))


func material_label() -> String:
	return str(MATERIAL_NAMES.get(material_type, material_type))


## Materiais devolvidos ao demolir: custo x proporção, arredondado para baixo (nunca mais que o custo).
func get_refund() -> Dictionary:
	var refund: Dictionary = {}
	for id in material_costs.keys():
		var cost: int = int(material_costs[id])
		var back: int = mini(cost, int(floor(float(cost) * demolition_refund_ratio)))
		if back > 0:
			refund[id] = back
	return refund
