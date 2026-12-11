extends Resource
## 0.8.0: um mapa do jogo (a superfície ou uma caverna). Somente dados.
##
## A geografia é PLANEJADA: vem de imagens em que 1 pixel = 1 tile de 32 px.
## - terrain_image: cor de cada pixel = terreno (paleta: map_color dos TerrainDefinition).
## - biome_image: cor = bioma (paleta: map_color dos BiomeDefinition). Pode ter resolução menor (biome_scale).
## - density_image (opcional): cinza = concentração de vegetação (preto = sem árvores, branco = densidade total do bioma).
## Para aumentar o mundo, aumente as imagens (e ajuste origin_pixel se crescer para cima/esquerda).
##
## Coordenadas: o tile (0, 0) do mapa fica no pixel `origin_pixel` da imagem de terreno. Na superfície, o mapa da
## 0.7.1 ocupa os tiles (0,0)-(39,27): por isso nenhuma coordenada salva mudou.

enum Kind { OVERWORLD, CAVE }

@export var map_id: String = ""
@export var display_name: String = ""
@export var kind: Kind = Kind.OVERWORLD
## Imagens do mapa (importadas como "Image" ou como textura; as duas formas funcionam).
@export var terrain_image: Resource
@export var biome_image: Resource
@export var density_image: Resource
## Quantos tiles cada pixel da imagem de bioma/densidade representa (1 = mesma resolução do terreno).
@export_range(1, 16, 1) var biome_scale: int = 1
@export_range(1, 16, 1) var density_scale: int = 1
## Pixel da imagem de terreno que corresponde ao tile (0, 0) do mapa.
@export var origin_pixel: Vector2i = Vector2i.ZERO
## Deslocamento (em TILES) onde este mapa é montado no espaço do jogo: tile do mundo = tile local + world_offset.
## A superfície fica em (0, 0); cada caverna fica numa faixa própria, longe (sem nada em comum com a superfície).
## Use múltiplos de 32 (tamanho das regiões de gravação). Não mude depois de lançado: as posições salvas mudariam.
@export var world_offset: Vector2i = Vector2i.ZERO
## Número fixo que muda a distribuição das árvores e pedras deste mapa (mudar = outra floresta; IDs mudam).
@export var map_seed: int = 1
## Bioma usado onde a imagem de bioma não tem cor conhecida.
@export var default_biome_id: String = "temperate_forest"
## Terreno usado onde a imagem de terreno não tem cor conhecida (e fora dela, se outside_terrain_id estiver vazio).
@export var default_terrain_id: String = "grass"
## Terreno fora das imagens (borda do mundo). Bloqueia o movimento.
@export var outside_terrain_id: String = "deep_water"
## Bioma do subterrâneo / céu (futuro: iluminação). Cavernas usam uma cor escura.
@export var ambient_color: Color = Color(1, 1, 1, 1)
## Permite construções e bancadas neste mapa.
@export var allows_building: bool = true
## Região que usa o mapa antigo (0.7.1) em vez do terreno gerado. Rect2i() = nenhuma.
@export var legacy_rect: Rect2i = Rect2i()

@export_group("Lugares")
@export var markers: Array[Resource] = []
@export var regions: Array[Resource] = []
## Tile de chegada padrão (personagem novo / sem posição salva).
@export var spawn_tile: Vector2i = Vector2i.ZERO
