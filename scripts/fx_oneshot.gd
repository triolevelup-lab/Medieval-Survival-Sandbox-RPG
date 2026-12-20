extends AnimatedSprite2D
## Efeito visual de uso único (faísca de impacto, poeira de golpe errado). Toca uma vez e se remove.
## Animações disponíveis em assets/fx/fx_frames.tres: hit_enemy, hit_player, whiff, levelup, chop, spark.

var fx_name: String = "hit_enemy"


## Cria o efeito dentro de `host`, centrado na posição global `world_pos`.
static func spawn(host: Node, world_pos: Vector2, effect_name: String) -> void:
	if host == null:
		return
	var scene: PackedScene = load("res://scenes/fx/fx_oneshot.tscn")
	if scene == null:
		return
	var node = scene.instantiate()
	node.fx_name = effect_name
	host.add_child(node)
	node.global_position = world_pos.round()


func _ready() -> void:
	animation_finished.connect(queue_free)
	play(StringName(fx_name))
