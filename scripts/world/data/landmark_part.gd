extends Resource
## 0.9.0: uma parte de um lugar grande (LandmarkDefinition), ex.: a fuselagem dianteira do avião, uma asa, um destroço.
##
## Coordenadas em PIXELS, relativas à origem do lugar (canto de cima/esquerda do tile do marcador LANDMARK):
##   - `position`: ponto de apoio da parte (onde ela toca o chão). Nas partes que ordenam por Y, é o Y usado na
##     ordenação: o jogador acima dele passa por trás, abaixo dele passa na frente.
##   - `sprite_offset`: canto de cima/esquerda da imagem em relação ao ponto de apoio.
##   - `solid_rects`: retângulos de colisão em relação ao ponto de apoio (podem ser vários).
## Para trocar a arte: substitua o PNG no mesmo caminho (mesmo tamanho) ou aponte `texture` para o novo e ajuste
## `sprite_offset`. A colisão e a posição não dependem da imagem.

@export var part_id: String = ""
@export var texture: Texture2D
@export var position: Vector2 = Vector2.ZERO
@export var sprite_offset: Vector2 = Vector2.ZERO
## true = deitada no chão (asa, marcas no chão): desenhada abaixo de tudo o que ordena por Y.
@export var flat: bool = false
@export var solid_rects: Array[Rect2] = []
## Fica semitransparente quando o jogador está atrás dela (como as copas).
@export var fade_when_behind: bool = false
## 0.10.0: ordem de desenho das partes deitadas (camada do chão): menor desenha antes (fica embaixo). Partes de pé
## não usam: ordenam por Y pelo `position` (o ponto de apoio), junto com o jogador, as árvores e as construções.
@export var draw_order: int = 0
