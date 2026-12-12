extends Node2D
## 0.8.0: passagem entre mapas (entrada de caverna na superfície, saída dentro da caverna).
## É criada pelo chunk onde o marcador fica. Tocar nela perto faz a viagem (world.travel_through).
## 0.10.0: a aparência vem do marcador (link_visual, ver link_visual.gd): imagem, colisão, área de toque, ordenação e
## transparência. Sem ela, a imagem PROVISÓRIA da 0.8.0 (LINK_TEXTURES).

const WorldMarker = preload("res://scripts/world/data/world_marker.gd")

const LINK_TEXTURES := {
	WorldMarker.Kind.CAVE_ENTRANCE: preload("res://assets/world/placeholder/caves/cave_entrance.png"),
	WorldMarker.Kind.CAVE_EXIT: preload("res://assets/world/placeholder/caves/cave_exit.png"),
}
## Distância (pixels) até a base da passagem para conseguir usar.
const USE_RANGE := 44.0

var marker: WorldMarker
var map_id: String = ""
var visual: Resource
var _sprite: Sprite2D
var _select: Rect2 = Rect2(-24, -40, 48, 44)
var _body: StaticBody2D


func setup(m: WorldMarker, owner_map_id: String) -> void:
	marker = m
	map_id = owner_map_id
	name = "Link_" + m.marker_id


func _ready() -> void:
	add_to_group("world_links")
	_sprite = Sprite2D.new()
	_sprite.name = "Visual"
	_sprite.centered = false
	visual = marker.get("link_visual") if marker != null else null
	if visual != null and visual.get("texture") != null:
		_setup_visual()
		return
	var tex: Texture2D = LINK_TEXTURES.get(marker.kind) if marker != null else null
	_sprite.texture = tex
	if tex != null:
		var size: Vector2 = tex.get_size()
		_sprite.offset = Vector2(-floorf(size.x * 0.5), -size.y + 4.0)
		_select = Rect2(-size.x * 0.5, -size.y + 4.0, size.x, size.y)
	add_child(_sprite)


## 0.10.0: imagem definitiva. A imagem é filha ordenada por Y (y_sort deste nó): o ponto de ordenação dela é
## `sort_offset`, sem mudar a posição da passagem (onde o jogador fica para usar).
func _setup_visual() -> void:
	y_sort_enabled = true
	var tex: Texture2D = visual.get("texture")
	var sort: Vector2 = visual.get("sort_offset")
	_sprite.texture = tex
	_sprite.position = sort
	_sprite.offset = Vector2(visual.get("sprite_offset")) - sort
	_select = visual.get("select_rect")
	add_child(_sprite)
	var rects: Array = visual.get("solid_rects")
	if rects.is_empty():
		return
	_body = StaticBody2D.new()
	_body.name = "Collision"
	_body.collision_layer = 1
	_body.collision_mask = 0
	add_child(_body)
	for r in rects:
		var rr: Rect2 = r
		var shape := CollisionShape2D.new()
		var rs := RectangleShape2D.new()
		rs.size = rr.size
		shape.shape = rs
		shape.position = rr.position + rr.size * 0.5
		_body.add_child(shape)


## Transparência com o jogador atrás (world._update_canopy_fade), como as copas.
func uses_canopy_fade() -> bool:
	return visual != null and bool(visual.get("fade_when_behind"))


func get_sort_y() -> float:
	return global_position.y + (Vector2(visual.get("sort_offset")).y if visual != null else 0.0)


func get_visual_rect() -> Rect2:
	if _sprite == null or _sprite.texture == null:
		return Rect2(global_position, Vector2.ZERO)
	return Rect2(global_position + _sprite.position + _sprite.offset, _sprite.texture.get_size())


func set_canopy_alpha(a: float) -> void:
	if _sprite != null:
		_sprite.modulate.a = a


func get_display_name() -> String:
	return marker.display_name if marker != null else ""


func contains_point(world_pos: Vector2) -> bool:
	return Rect2(global_position + _select.position, _select.size).grow(4.0).has_point(world_pos)


func get_interaction_distance(from: Vector2) -> float:
	return from.distance_to(global_position)


func is_in_reach(from: Vector2) -> bool:
	return get_interaction_distance(from) <= USE_RANGE
