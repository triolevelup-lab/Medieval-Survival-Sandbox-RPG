extends Resource
## 0.10.0: aparência de uma passagem (entrada de caverna na superfície ou saída dentro da caverna). Fica no marcador
## (WorldMarker.link_visual); sem ela a passagem usa a imagem provisória da 0.8.0.
##
## Coordenadas em PIXELS relativas ao ponto da passagem (o ponto onde o jogador fica para usar: meio do tile do
## marcador, 4 px acima da borda de baixo; é a `position` do nó WorldLink):
##   - `sprite_offset`: canto de cima/esquerda da imagem;
##   - `sort_offset`: ponto usado na ordenação por Y. Na entrada é o próprio ponto da passagem (o jogador na frente da
##     boca aparece na frente da caverna). Na saída (na parede de baixo da caverna, o jogador chega pelo norte) fica no
##     alto da abertura: o jogador dentro do arco aparece na frente dele;
##   - `solid_rects`: colisão (os pés das rochas/raízes dos lados e o fundo da boca), deixando livres o tile do
##     marcador e o tile de chegada;
##   - `select_rect`: área de toque (a boca da caverna).

@export var visual_id: String = ""
@export var texture: Texture2D
@export var sprite_offset: Vector2 = Vector2.ZERO
@export var sort_offset: Vector2 = Vector2.ZERO
@export var solid_rects: Array[Rect2] = []
@export var select_rect: Rect2 = Rect2(-24, -40, 48, 44)
## Fica semitransparente com o jogador atrás (como as copas e o avião).
@export var fade_when_behind: bool = true
@export var placeholder: bool = false
