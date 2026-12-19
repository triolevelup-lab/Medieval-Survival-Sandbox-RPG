extends Resource
## Tipo de terreno do mundo (0.8.0). Somente dados: cor no mapa de terrenos, prioridade de desenho, imagens e regras.
##
## O mundo é pintado a partir de uma imagem (1 pixel = 1 tile). A cor do pixel diz qual terreno é aquele tile
## (map_color). As bordas entre terrenos diferentes são desenhadas numa "grade dupla" (meio tile deslocada):
## cada célula desenhada olha os 4 tiles dos cantos e empilha os terrenos em ordem de prioridade
## (o de menor prioridade preenche a célula; os outros desenham só a parte deles por cima).
## Assim junções de 3 ou 4 terrenos diferentes funcionam sem precisar de um tile para cada combinação.
##
## Formato das imagens (o mesmo para a arte definitiva):
##   full_texture + full_tiles: tiles cheios (32x32) usados no meio do terreno, sorteados de forma fixa por posição.
##   edge_texture + edge_origin: 16 tiles em linha; o tile da coluna "máscara" tem o terreno só nos cantos marcados
##     (NO=1, NE=2, SO=4, SE=8). A coluna 15 (todos os cantos) não é usada: o meio usa os tiles cheios.
##   Modo EDGE4 (caminhos): 16 tiles em linha, coluna = lados onde o vizinho NÃO é o mesmo terreno
##     (N=1, L=2, S=4, O=8). É o formato da estrada de terra do tileset original.
##   Animação (água): cada quadro fica deslocado de frame_offset (em tiles) do quadro anterior, na MESMA imagem.
##   0.10.1 (água com as imagens enviadas): pattern_size / pattern_edges, peças escolhidas pela posição.

enum Mode { CORNER16, EDGE4 }

@export var terrain_id: String = ""
@export var display_name: String = ""
## Cor exata deste terreno na imagem de terrenos do mapa.
@export var map_color: Color = Color.BLACK
## Ordem de desenho nas bordas: maior = por cima. Também é a ordem usada nas junções de vários terrenos.
@export var priority: int = 0
@export var mode: Mode = Mode.CORNER16
## Só no modo EDGE4: terreno que fica embaixo (para a grade dupla), por exemplo "grass" sob a estrada.
@export var base_terrain_id: String = ""

@export_group("Imagens")
@export var full_texture: Texture2D
## Coordenadas (em tiles de 32 px) dos tiles cheios dentro de full_texture.
@export var full_tiles: Array[Vector2i] = []
@export var edge_texture: Texture2D
## Primeiro tile (máscara 0) da linha de bordas dentro de edge_texture.
@export var edge_origin: Vector2i = Vector2i.ZERO
@export_range(1, 16, 1) var animation_frames: int = 1
## Deslocamento (em tiles) entre um quadro e o próximo. Os quadros ficam na mesma imagem.
@export var frame_offset: Vector2i = Vector2i(0, 2)
@export var animation_fps: float = 3.0
## 0.10.1: > 0 = superfície contínua (água): full_tiles são as P x P peças de um bloco sem emenda, na ordem
## p = (gy mod P) * P + (gx mod P), e cada célula usa a peça da sua posição (nada de sorteio). Assim as linhas da
## água continuam de um tile para o outro e de um chunk para o outro, e o desenho só se repete a cada P tiles.
@export_range(0, 8, 1) var pattern_size: int = 0
## 0.10.1: com pattern_size, as bordas também são por posição: a linha edge_origin.y + p tem as 14 máscaras da peça p.
@export var pattern_edges: bool = false
## 0.10.1: margem com acabamento (ex.: as flores da grama rosa na beira do rio dourado). É o MESMO sistema de bordas:
## quando os cantos da célula que não são deste terreno são todos de terrenos de shore_next_to, a borda usa o tile
## de shore_texture da mesma máscara no lugar do tile comum. Formato: linha = variação * 4 + posição
## ((gy mod 2) * 2 + (gx mod 2)), coluna = máscara (1-14). Sem animação; o terreno de baixo continua animado.
@export var shore_texture: Texture2D
@export var shore_next_to: PackedStringArray = PackedStringArray()
## Variações da margem, sorteadas de forma fixa por bloco de 2 células na horizontal (gx >> 1, gy).
@export_range(1, 8, 1) var shore_variants: int = 1

@export_group("Jogo")
## Bloqueia a passagem (água funda, paredão de pedra, parede de caverna).
@export var blocks_movement: bool = false
## 0 = seco, 1 = água rasa (dá para andar), 2 = água funda (bloqueia). Preparado para nadar/pescar/barcos no futuro.
@export_range(0, 2, 1) var water_depth: int = 0
## Pode construir em cima.
@export var allows_building: bool = true
## 0.10.0: estrada desenhada como terreno da grade dupla (ex.: pink_dirt_path). Como os caminhos EDGE4, nada nasce
## em cima nem a 1 tile dela (árvores e rochas).
@export var is_road: bool = false

@export_group("Situação da arte")
## Tiles cheios provisórios (gerados a partir da arte existente).
@export var full_placeholder: bool = false
## Bordas provisórias.
@export var edge_placeholder: bool = true


## Nada nasce em cima nem a 1 tile: caminhos EDGE4 (sempre) e terrenos marcados como estrada.
func is_path_like() -> bool:
	return mode == Mode.EDGE4 or is_road


func is_water() -> bool:
	return water_depth > 0


func is_placeholder() -> bool:
	return full_placeholder or edge_placeholder
