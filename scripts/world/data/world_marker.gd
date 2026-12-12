extends Resource
## 0.8.0: um ponto fixo do mapa: entrada/saída de caverna, ponto de interesse, ponto de chegada.
## Fica listado no MapDefinition. Os IDs são estáveis (vão para o save quando o jogador usa uma passagem).

## 0.9.0: ENEMY_SPAWN (onde um slime nasce) e LANDMARK (lugar grande montado por partes, ex.: o avião) entram no
## fim da lista, para não mudar o número dos tipos que já existiam nos .tres.
enum Kind { POINT_OF_INTEREST, CAVE_ENTRANCE, CAVE_EXIT, SPAWN, ENEMY_SPAWN, LANDMARK }

@export var marker_id: String = ""
@export var display_name: String = ""
@export var kind: Kind = Kind.POINT_OF_INTEREST
## Tile do marcador em coordenadas LOCAIS do mapa (pixel da imagem - origin_pixel do mapa). O tile no mundo é
## local + world_offset do mapa.
@export var tile: Vector2i = Vector2i.ZERO
## Para entradas e saídas: o mapa de destino e o marcador de chegada nele.
@export var target_map_id: String = ""
@export var target_marker_id: String = ""
## Tipo livre para pontos de interesse ("ruins", "camp", "lake"...). Usado só pela depuração por enquanto.
@export var poi_type: String = ""
## 0.9.0: para LANDMARK, os dados do lugar (LandmarkDefinition). O tile do marcador é a origem do lugar.
@export var landmark: Resource
## 0.10.0: para entradas e saídas, a aparência da passagem (LinkVisual: imagem, colisão, área de toque). Vazio = imagem
## provisória da 0.8.0.
@export var link_visual: Resource
## Raio (tiles) sem árvores nem pedras em volta do marcador.
@export_range(0, 8, 1) var clear_radius_tiles: int = 2


func is_link() -> bool:
	return kind == Kind.CAVE_ENTRANCE or kind == Kind.CAVE_EXIT
