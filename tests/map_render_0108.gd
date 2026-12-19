extends "res://tests/world_render_0106.gd"
## Usa a preparação histórica (personagem, HUD, inimigos e animações) e captura RGBA.
const Route = preload("res://tests/map_route_0108.gd")

func _capture(label: String, map_id: String, pos: Vector2) -> void:
	await super._capture(label,map_id,pos)
	check("PNG "+label,root.get_texture().get_image().save_png("user://"+label+".png")==OK)
	if label=="acidente":
		var sites := Route.SITES.duplicate()
		sites["tropical_land"] = Vector2i(195,934)
		for id in sites:
			await super._capture(id,map_id,Vector2(sites[id]*32)+Vector2(16,20))
			check("PNG "+id,root.get_texture().get_image().save_png("user://"+id+".png")==OK)
