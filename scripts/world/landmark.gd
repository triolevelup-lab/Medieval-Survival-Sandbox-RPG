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
	# 0.10.0: as deitadas entram na camada do chão pela ordem de desenho (draw_order; empate = ordem da lista)
	var list: Array = []
	for i in (def.get("parts") as Array).size():
		var p0: Resource = def.get("parts")[i]
		if p0 != null:
			list.append([int(p0.get("draw_order")) if bool(p0.get("flat")) else 0, i, p0])
	list.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	for e in list:
		var p: Resource = e[2]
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
