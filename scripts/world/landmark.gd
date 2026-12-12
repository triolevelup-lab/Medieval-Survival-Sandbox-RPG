extends RefCounted
## 0.9.0: monta e desmonta um lugar grande (LandmarkDefinition) no mapa atual.
## Partes deitadas (asas no chão) vão para a camada dos pisos (abaixo de tudo o que ordena por Y); as outras vão para
## Entities (ordenam por Y pelo ponto de apoio). Cada retângulo sólido vira uma forma de colisão na camada 1 (a mesma
## dos troncos, pedras e paredes).

const LandmarkPartNode = preload("res://scripts/world/landmark_part_node.gd")

var definition: Resource
var origin: Vector2 = Vector2.ZERO
var nodes: Array = []          # partes montadas (Node2D)
var fade_parts: Array = []     # partes que ficam transparentes com o jogador atrás


func build(def: Resource, origin_px: Vector2, entities: Node2D, floor_layer: Node2D) -> void:
	definition = def
	origin = origin_px
	for p in def.get("parts"):
		if p == null:
			continue
		var node := LandmarkPartNode.new()
		node.setup(p, origin_px + Vector2(p.get("position")))
		node.name = "Landmark_%s_%s" % [str(def.get("landmark_id")), str(p.get("part_id"))]
		if bool(p.get("flat")):
			floor_layer.add_child(node)
		else:
			entities.add_child(node)
		nodes.append(node)
		if bool(p.get("fade_when_behind")):
			fade_parts.append(node)


func clear() -> void:
	for n in nodes:
		if is_instance_valid(n):
			(n as Node).queue_free()
	nodes.clear()
	fade_parts.clear()
