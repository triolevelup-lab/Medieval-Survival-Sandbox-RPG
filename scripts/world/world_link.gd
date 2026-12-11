extends Node2D
## 0.8.0: passagem entre mapas (entrada de caverna na superfície, saída dentro da caverna).
## É criada pelo chunk onde o marcador fica. Tocar nela perto faz a viagem (world.travel_through).
## A imagem é PROVISÓRIA (assets/world/placeholder/caves/): troque em LINK_TEXTURES quando a arte chegar.

const WorldMarker = preload("res://scripts/world/data/world_marker.gd")

const LINK_TEXTURES := {
	WorldMarker.Kind.CAVE_ENTRANCE: preload("res://assets/world/placeholder/caves/cave_entrance.png"),
	WorldMarker.Kind.CAVE_EXIT: preload("res://assets/world/placeholder/caves/cave_exit.png"),
}
## Distância (pixels) até a base da passagem para conseguir usar.
const USE_RANGE := 44.0

var marker: WorldMarker
var map_id: String = ""
var _sprite: Sprite2D
var _select: Rect2 = Rect2(-24, -40, 48, 44)


func setup(m: WorldMarker, owner_map_id: String) -> void:
	marker = m
	map_id = owner_map_id
	name = "Link_" + m.marker_id


func _ready() -> void:
	add_to_group("world_links")
	_sprite = Sprite2D.new()
	_sprite.name = "Visual"
	_sprite.centered = false
	var tex: Texture2D = LINK_TEXTURES.get(marker.kind) if marker != null else null
	_sprite.texture = tex
	if tex != null:
		var size: Vector2 = tex.get_size()
		_sprite.offset = Vector2(-floorf(size.x * 0.5), -size.y + 4.0)
		_select = Rect2(-size.x * 0.5, -size.y + 4.0, size.x, size.y)
	add_child(_sprite)


func get_display_name() -> String:
	return marker.display_name if marker != null else ""


func contains_point(world_pos: Vector2) -> bool:
	return Rect2(global_position + _select.position, _select.size).grow(4.0).has_point(world_pos)


func get_interaction_distance(from: Vector2) -> float:
	return from.distance_to(global_position)


func is_in_reach(from: Vector2) -> bool:
	return get_interaction_distance(from) <= USE_RANGE
