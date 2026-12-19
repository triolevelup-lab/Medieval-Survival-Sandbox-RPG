extends "res://tests/region_cache_0106.gd"
## Somente em uma cópia completa de persist0104. Os defeitos são locais ao processo.
const EXPECT_MAP := SANDBOX + "map_visit.json"
const MAP_CFG := "res://data/world/world_config.tres"

func _run() -> void:
	if phase == "reject":
		await _invalid_start()
	else:
		await start_game()
		match phase:
			"entry": await _entry()
			"return_map": await _return_map()
			"bad_link": await _bad_link()
			"release": await _release_views()
			_: check("fase conhecida",false,phase)
	await finish()


func _invalid_start() -> void:
	var before := _hashes(SANDBOX)
	main = load("res://scenes/main.tscn").instantiate()
	world = main.get_node("World")
	var cfg: Resource = load(MAP_CFG).duplicate()
	var surface: Resource = cfg.maps[0].duplicate()
	cfg.maps[0] = surface
	match fixture:
		"missing": surface.terrain_image = null
		"empty": surface.terrain_image = Image.new()
		"biome": surface.biome_image = null
		"size": surface.density_image = Image.create(8,8,false,Image.FORMAT_L8)
		"outside": surface.outside_terrain_id = "missing"
		"duplicate": cfg.maps.append(surface)
		"definition": cfg.maps[1] = null
		"overlap":
			var other: Resource = cfg.maps[1].duplicate()
			other.world_offset = Vector2i(220,620)
			cfg.maps[1] = other
		"saved_map": cfg.maps.remove_at(1)
		_: check("defeito conhecido",false)
	world.world_config = cfg
	root.add_child(main)
	await frames(12)
	var panel: Control = main.get_node("HUD").save_blocked_panel
	check("bloqueio com motivo "+fixture,not world.save_ready and paused and not game.session.blocked.is_empty())
	check("saída acessível",panel != null and panel.visible and panel.can_process())
	check("sem mapa fictício",world.current_map==null and get_nodes_in_group("resource_nodes").is_empty())
	check("arquivos preservados",not before.is_empty() and before==_hashes(SANDBOX))


func _at_entry(id: String) -> Node:
	var marker := id+"_entrance"
	var p := marker_pos("overworld",marker)+Vector2(0,24)
	player.teleport_to(p)
	await go_to(p)
	await frames(5)
	return link_by_marker(marker)


func _bad_link() -> void:
	var gate := await _at_entry("cave_small")
	if not check("passagem inicial",gate!=null):
		return
	_settle_player()
	var target: RefCounted = world.get_map_source("cave_small")
	var marker: Resource = gate.marker
	var old_id: String = marker.target_marker_id
	var old_map: String = marker.target_map_id
	var old_t: Dictionary = target._t
	var old_mask: Dictionary = target.landmark_blocked
	var before := _hashes(SANDBOX)
	var seq: int = game.session.current.seq
	var pos := player.global_position
	marker.target_map_id = "fantasma"
	check("destino inexistente",world.travel_through(gate)!="")
	marker.target_map_id = old_map
	marker.target_marker_id = "fantasma"
	check("marcador inexistente",world.travel_through(gate)!="")
	marker.target_marker_id = old_id
	target._t = {}
	check("dados ausentes",world.travel_through(gate)!="")
	target._t = {"data": PackedByteArray([0])}
	check("camada sem dimensões",world.travel_through(gate)!="")
	target._t = old_t.duplicate()
	target._t.data = PackedByteArray([1,2])
	check("dados truncados",world.travel_through(gate)!="")
	target._t = old_t
	target.landmark_blocked = {}
	var center: Vector2i = target.marker_world_tile(target.find_marker("exit"))
	for x in range(-5,6):
		for y in range(-5,6):
			target.landmark_blocked[center+Vector2i(x,y)] = true
	check("sem tile de chegada",world.travel_through(gate)!="" and not world.is_traveling())
	target.landmark_blocked = old_mask
	check("recusa sem gravação",before==_hashes(SANDBOX))
	check("início de fade",world.travel_through(gate)=="")
	check("segundo pedido recusado",world.travel_through(gate)!="")
	target._t = {}
	check("falha durante o fade",await wait_until(func(): return not world.is_traveling(),4))
	target._t = old_t
	check("falha antes do commit preserva origem",game.session.current.seq==seq and world.current_map_id()=="overworld"
		and player.global_position.distance_to(pos)<1 and is_instance_valid(gate) and world._fade_rect.color.a==0)
	game.session.fault = "commit"
	check("tentativa com gravação recusada",world.travel_through(gate)=="" and await wait_until(func():return not world.is_traveling(),4))
	game.session.fault = ""
	check("sem publicação parcial",game.session.current.seq==seq and world.current_map_id()=="overworld"
		and ws().get_player_location().map_id=="overworld" and cm().is_pos_loaded(player.global_position) and player.can_process())
	check("nova tentativa válida",await travel(gate.marker.marker_id,"cave_small"))


func _entry() -> void:
	var gate := await _at_entry(fixture)
	if not check("abrir caverna",gate!=null and await travel(fixture+"_entrance",fixture)):
		return
	equip_tool("basic_pickaxe")
	var rock := nearest_generated(player.global_position,1,-1,-1,2)
	if not check("recurso na caverna",rock!=null):
		return
	var hp: int = rock.hp
	var entry_pos := player.global_position
	await harvest_hit(rock)
	check("dano parcial",rock.hp<hp and rock.hp>0)
	player.teleport_to(entry_pos)
	await frames(6)
	world._save_player_location(true)
	check("confirmação dentro da caverna",ws().commit_action("test_inside"))
	var rec: Dictionary = ws().get_player_location()
	var tile: Vector2i = world._world_to_cell(player.global_position)
	write_json(EXPECT_MAP,{"location":rec,"rock":rock.node_id,"hp":rock.hp,"person":game.to_dict(),
		"terrain":world.current_map.terrain_at(tile),"records":ws().get_structures()})
	check("retorno confirmado",rec.map_id==fixture and rec.return_map=="overworld")


func _return_map() -> void:
	var e := read_json(EXPECT_MAP)
	var loc: Dictionary = e.location
	var p := Vector2(loc.x,loc.y)
	var s: RefCounted = world.current_map
	var tile: Vector2i = world._world_to_cell(p)
	check("mapa salvo e posição "+fixture,s.map_id==fixture and player.global_position.distance_to(p)<1)
	check("ambiente e permissão",world._ambient.color==s.def.ambient_color and s.def.ambient_color!=Color.WHITE and not s.def.allows_building)
	check("terreno livre, paredes e navegação",s.terrain_at(tile)==int(e.terrain) and not s.is_tile_blocked(tile)
		and world.navigation.map_id==fixture and not get_nodes_in_group("terrain_collision").is_empty())
	check("personagem integral",JSON.parse_string(JSON.stringify(game.to_dict()))==e.person)
	var rock := node_by_id(e.rock)
	check("recurso único e dano",rock!=null and rock.hp==int(e.hp) and _count_id(e.rock)==1)
	check("casa lógica sem cenas",ws().get_structures()==e.records and world.building.pieces.is_empty() and world.building.stream.benches.is_empty())
	check("sem avião na caverna",world.get_landmark_parts().is_empty())
	var back := Vector2(loc.return_x,loc.return_y)
	check("saída",await travel("exit","overworld"))
	check("retorno correto",player.global_position.distance_to(back)<1 and world.navigation.map_id=="overworld"
		and world._ambient.color==Color.WHITE and not world.get_landmark_parts().is_empty(),str([player.global_position,back]))
	await _check_reopened(read_json(EXPECT_0104),"após sair")
	check("todos os registros",ws().get_structures()==e.records)


func _release_views() -> void:
	var overlay: Node = world.debug_overlay
	_settle_player()
	var seq: int = game.session.current.seq
	var initial := _hashes(SANDBOX)
	var ids := {}
	for id in world._sources:
		ids[id] = world.get_map_source(id)
	for i in 3:
		overlay.set_enabled(true)
		var ref := weakref(overlay._minimap.texture) as WeakRef
		check("textura sob demanda",ref.get_ref()!=null)
		overlay.set_enabled(false)
		await frames(3)
		check("textura solta no fechamento",ref.get_ref()==null)
	check("painel não publicou",seq==game.session.current.seq and initial==_hashes(SANDBOX))
	var n := get_nodes_in_group("enemies").size()
	var plane := weakref(world.get_landmark_parts()[0]) as WeakRef
	var gate := await _at_entry("cave_medium")
	var old_link := weakref(gate) as WeakRef
	check("ida",await travel("cave_medium_entrance","cave_medium"))
	await frames(4)
	check("liberação de partes e passagem",old_link.get_ref()==null and plane.get_ref()==null)
	ws().notification(Node.NOTIFICATION_OS_MEMORY_WARNING)
	await frames(4)
	check("pressão preserva dados em uso",cm().src==world.current_map and cm().is_pos_loaded(player.global_position))
	check("volta",await travel("exit","overworld"))
	check("mesmo catálogo, sem duplicação",ids==world._sources and n>0 and get_nodes_in_group("enemies").size()==n)
	check("limites históricos",world.structure_map(Vector2(-255,130)*32)=="overworld"
		and world.structure_map(Vector2(800,0)*32)=="cave_small" and world.structure_map(Vector2(992,0)*32)=="cave_large")
	check("bordas semiabertas",not src().contains_tile(Vector2i(-257,128)) and src().contains_tile(Vector2i(-256,128))
		and src().contains_tile(Vector2i(1023,1151)) and not src().contains_tile(Vector2i(1024,1151)))
