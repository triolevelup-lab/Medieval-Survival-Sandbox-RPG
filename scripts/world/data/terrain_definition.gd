extends Resource
## 0.8.0: um tipo de terreno (grama, terra, areia, neve, água...). Somente dados.
## Cada terreno é um .tres em res://data/world/terrains/. A cor `map_color` é a cor usada nas imagens de terreno
## dos mapas (1 pixel = 1 tile). Para acrescentar um terreno: novo .tres + uma cor nova + a folha de tiles.
##
## Modos de desenho (autotile):
## - VARIANTS: tile cheio, escolhe uma das variações (determinístico pela posição). Sem bordas.
## - CORNER16: grade dual, 16 tiles por cantos (Wang 2-corner), COM transparência fora do terreno. O terreno de
##   prioridade maior desenha a sua borda por cima dos de prioridade menor. Folha: 4 x 4 tiles, índice da máscara
##   = NO*1 + NE*2 + SO*4 + SE*8 (1 = o canto é deste terreno), na ordem de leitura (linha a linha).
##   O tile 15 (cheio) pode ter variações extras em `full_variants`.
## - EDGE4: tiles por lados (16), opacos, na grade normal. Índice = N*1 + L*2 + S*4 + O*8 (1 = o vizinho daquele
##   lado NÃO é deste terreno). É o formato da trilha de terra que já existia no tileset (linha 1).

enum Mode { VARIANTS, CORNER16, EDGE4 }

@export var terrain_id: String = ""
@export var display_name: String = ""
## Cor deste terreno nas imagens de mapa (sem transparência).
@export var map_color: Color = Color.BLACK
## Quem desenha por cima de quem nas divisas (maior = por cima).
@export var priority: int = 0
@export var mode: Mode = Mode.VARIANTS

@export_group("Folha de tiles")
## Imagem com os tiles deste terreno (32 x 32 cada).
@export var texture: Texture2D
## Canto (em tiles) do primeiro tile dentro da textura.
@export var atlas_origin: Vector2i = Vector2i.ZERO
## VARIANTS: quantos tiles cheios, lado a lado a partir de atlas_origin.
@export var variant_count: int = 1
## CORNER16: tiles cheios extras (coordenadas de atlas), sorteados de forma fixa pela posição. Vazio = só o tile 15.
@export var full_variants: Array[Vector2i] = []
## Quadros de animação (1 = sem animação). Os quadros ficam lado a lado, cada um deslocado `animation_stride` tiles.
@export_range(1, 16, 1) var animation_frames: int = 1
@export var animation_stride: int = 4
@export var animation_fps: float = 4.0

@export_group("Jogo")
## Bloqueia o jogador e os inimigos (água funda, paredão de rocha, parede de caverna).
@export var blocks_movement: bool = false
## Água: 0 = não, 1 = rasa (dá para andar), 2 = funda (bloqueia). Preparado para natação/pesca/barcos no futuro.
@export_range(0, 2, 1) var water_depth: int = 0
## Pode receber construções e bancadas.
@export var allows_building: bool = true
## Arte provisória (substituir pela arte definitiva). Aparece no relatório de assets pendentes.
@export var placeholder: bool = false


func is_water() -> bool:
	return water_depth > 0
