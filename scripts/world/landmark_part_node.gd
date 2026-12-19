extends Node2D
## 0.9.0: uma parte montada de um lugar grande (imagem + colisão). Ver landmark_part.gd.

var part: Resource
var sprite: Sprite2D
var body: StaticBody2D


func setup(p: Resource, world_pos: Vector2) -> void:
	part = p
	position = world_pos
	set_meta("chunk_object", true)   # não é estrutura nem peça: o mundo não registra como objeto global
	add_to_group("landmark_parts")
	var tex: Texture2D = p.get("texture")
	if tex != null:
		sprite = Sprite2D.new()
		sprite.texture = tex
		sprite.centered = false
		sprite.offset = p.get("sprite_offset")
		add_child(sprite)
	var rects: Array = p.get("solid_rects")
	if not rects.is_empty():
		body = StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		add_child(body)
		for r in rects:
			var rr: Rect2 = r
			var shape := CollisionShape2D.new()
			var rs := RectangleShape2D.new()
			rs.size = rr.size
			shape.shape = rs
			shape.position = rr.position + rr.size * 0.5
			body.add_child(shape)


## Retângulo da imagem em coordenadas de mundo.
func get_visual_rect() -> Rect2:
	if sprite == null or sprite.texture == null:
		return Rect2(global_position, Vector2.ZERO)
	return Rect2(global_position + sprite.offset, sprite.texture.get_size())


func set_canopy_alpha(a: float) -> void:
	if sprite != null:
		sprite.modulate.a = a
