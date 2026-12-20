extends "res://tests/world_tests_0104.gd"
## Compara o ambiente em duas árvores usando a mesma cópia de uma partida com casa.
## As alterações temporais são locais a este processo de teste.
const Digest = preload("res://scripts/systems/save_generation.gd")

func _capture(label: String, map_id: String, pos: Vector2) -> void:
	world.call("_enter_map",map_id,pos)
	player.hide()
	player.camera.reset_smoothing()
	for enemy in get_nodes_in_group("enemies"):
		enemy.hide()
	for sprite in root.find_children("*","AnimatedSprite2D",true,false):
		sprite.pause()
		sprite.frame = 0
	await frames(8)
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	check("cobertura " + label,cm().is_pos_loaded(pos) and not image.is_empty())
	print("SCENE ",label," ",image.get_size()," ",Digest.digest(image.get_data()))


func _run() -> void:
	await start_game()
	world.set_process(false)
	player.set_physics_process(false)
	main.get_node("HUD").hide()
	var tiles: TileSet = cm().tiles.tileset
	for i in tiles.get_source_count():
		var atlas := tiles.get_source(tiles.get_source_id(i)) as TileSetAtlasSource
		for j in atlas.get_tiles_count():
			var tile := atlas.get_tile_id(j)
			if atlas.get_tile_animation_frames_count(tile)>1:
				atlas.set_tile_animation_speed(tile,0.000001)
	var e := read_json(EXPECT_0104)
	if not check("casa de referência",e.has("house") and ws().structure_count()==35):
		await finish()
		return
	var positions := {"acidente":spawn_feet(),"floresta":Vector2(238,604)*32,"bosque":Vector2(-127,650)*32,
		"rio":Vector2(-161,466)*32,"lago":Vector2(120,576)*32,"montanha":Vector2(468,310)*32,
		"borda":Vector2(224,672)*32,"casa":Vector2(e.house[0],e.house[1])*32+Vector2(48,48)}
	for label in positions:
		await _capture(label,"overworld",positions[label])
	for cave in ["cave_small","cave_medium","cave_large"]:
		await _capture(cave+"_entrada","overworld",marker_pos("overworld",cave+"_entrance"))
		await _capture(cave,cave,marker_pos(cave,"exit"))
	await finish()
