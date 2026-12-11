extends Resource
## 0.8.0: um ponto fixo do mapa: entrada/saída de caverna, ponto de interesse, ponto de chegada.
## Fica listado no MapDefinition. Os IDs são estáveis (vão para o save quando o jogador usa uma passagem).

enum Kind { POINT_OF_INTEREST, CAVE_ENTRANCE, CAVE_EXIT, SPAWN }

@export var marker_id: String = ""
@export var display_name: String = ""
@export var kind: Kind = Kind.POINT_OF_INTEREST
## Tile do marcador em coordenadas LOCAIS do mapa (pixel da imagem - origin_pixel do mapa). O tile no mundo é
## local + world_offset do mapa. No mapa principal local = global (o canto do mapa antigo é o tile 0,0).
@export var tile: Vector2i = Vector2i.ZERO
## Para entradas e saídas: o mapa de destino e o marcador de chegada nele.
@export var target_map_id: String = ""
@export var target_marker_id: String = ""
## Tipo livre para pontos de interesse ("ruins", "camp", "lake"...). Usado só pela depuração por enquanto.
@export var poi_type: String = ""
## Raio (tiles) sem árvores nem pedras em volta do marcador.
@export_range(0, 8, 1) var clear_radius_tiles: int = 2


func is_link() -> bool:
	return kind == Kind.CAVE_ENTRANCE or kind == Kind.CAVE_EXIT
