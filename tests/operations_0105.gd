extends "res://tests/save_integrity_0105.gd"
## Falha no último passo antes do índice, seguida por uma nova tentativa e reabertura.
const Grid105 = preload("res://scripts/crafting/crafting_grid.gd")
const EXPECT := SANDBOX + "expect_operations.json"


func _run() -> void:
	if phase == "schema":
		_schema_checks()
	elif phase == "actions":
		await start_game()
		await go_to(spawn_feet())
		fixture = "normal"
		await _floor_case()
		var b: Node = world.call("get_building")
		var id: String = b.pieces.keys()[0]
		var refund: Dictionary = b.pieces[id].data.get_refund()
		game.session.fault = "commit"
		check("demolição desfeita", not b.demolish(id).ok and b.pieces.has(id) and ws().has_structure(id) and not owned_counts().has("wood_plank"))
		game.session.fault = ""
		check("reembolso confirmado uma vez", b.demolish(id).ok and not b.pieces.has(id) and owned_counts().get("wood_plank",0) == refund.get("wood_plank",0))
		_craft()
		await _bench()
		await go_to(spawn_feet())
		equip_tool("basic_pickaxe")
		var rock: Node = nearest_generated(player.global_position,1)
		check("pedra disponível", rock != null)
		if rock != null:
			var hp: int = rock.hp
			game.equipment.get_equipped_def("tool").tool_power = hp
			save_all()
			var before := owned_counts()
			game.session.fault = "commit"
			_pressure(0)
			await harvest_hit(rock)
			_pressure(100)
			check("mineração desfeita", rock.hp == hp and owned_counts() == before)
			game.session.fault = ""
			_pressure(0)
			await harvest_hit(rock)
			_pressure(100)
			check("mineração confirmada", rock.is_exhausted() and owned_counts() != before, str(owned_counts()))
			write_json(EXPECT, {"id": rock.node_id, "x": rock.position.x, "y": rock.position.y, "items": owned_counts(), "ids": ws().get_structures().keys()})
	elif phase == "again":
		await start_game()
		var expected := read_json(EXPECT)
		await go_to(Vector2(expected.x, expected.y))
		var rock := node_by_id(expected.id)
		check("pedra esgotada", rock != null and rock.is_exhausted())
		check("equipamento e inventário", game.equipment.get_equipped_id("tool") == "basic_pickaxe" and counts_key(owned_counts()) == counts_key(expected.items))
		check("só a bancada, sem o piso", ws().structure_count() == 1 and ws().has_structure(expected.ids[0]) and not owned_counts().has("workbench"))
	else:
		check("fase desconhecida",false)
	await finish()


func _craft() -> void:
	var grid := Grid105.new()
	grid.setup(2,2)
	grid.set_cell(0,"wood")
	game.inventory.add_item("wood",2)
	save_all()
	var before := owned_counts()
	game.session.fault = "commit"
	check("grade desfeita", not game.craft_from_grid(grid) and owned_counts() == before)
	check("livro desfeito", not game.craft_recipe("wood_planks",0).ok and owned_counts() == before)
	game.session.fault = ""
	check("grade confirmada", game.craft_from_grid(grid))
	check("livro confirmado", game.craft_recipe("wood_planks",0).ok and not owned_counts().has("wood") and owned_counts().get("wood_plank") == before.get("wood_plank",0)+8)


func _bench() -> void:
	game.inventory.add_item("workbench", 1)
	var base := spawn_feet() + Vector2(-6*TILE,4*TILE)
	await go_to(base)
	for y in range(-3,4):
		for x in range(-3,4):
			player.global_position = base + Vector2(x*64,y*64)
			await frames(1)
			var pos: Vector2 = player.global_position + Vector2(64,0)
			if not world.check_placement("workbench",pos).ok:
				continue
			save_all()
			game.session.fault = "commit"
			check("bancada desfeita", not world.place_structure("workbench",pos).ok and ws().structure_count() == 0 and owned_counts().get("workbench") == 1)
			game.session.fault = ""
			await frames(2)
			check("bancada confirmada", world.place_structure("workbench",pos).ok and ws().structure_count() == 1 and not owned_counts().has("workbench"))
			return
	check("local de bancada",false)


func _schema_checks() -> void:
	check("abrir", game.select_world("demo_world"))
	var s: RefCounted = game.session
	var data := {"version":1,"world_id":"demo_world","key":REGION,"nodes":{TREE:{"resource_id":"carvalho","hp":3,"exhausted":false}}}
	check("região consistente", Gen.Schema.valid(REGION,data,"demo_world"))
	for pair in [["key", FAR],["world_id","B"],["version",2],["nodes",[]],["nodes",{"overworld:t_1_2":data.nodes[TREE]}],["nodes",{"cave_small:t_239_609":data.nodes[TREE]}]]:
		var bad := data.duplicate(true)
		bad[pair[0]] = pair[1]
		check("rejeitar " + str(pair), not Gen.Schema.valid(REGION,bad,"demo_world"))
	data.nodes[TREE].hp = 0
	check("HP incoerente", not Gen.Schema.valid(REGION,data,"demo_world"))
	var initial := game.to_dict() as Dictionary
	for field in ["inventory","equipment","xp","pending","unknown_items","version","hp"]:
		var bad := initial.duplicate(true)
		bad.erase(field)
		check("recusar personagem sem " + field, not s.commit({Gen.PLAYER:JSON.stringify(bad).to_utf8_buffer()},"invalid"))
	var other := Gen.new("demo_world")
	check("segunda sessão", other.open())
	check("gravar na primeira", game.save_now())
	check("escritor antigo bloqueado", not other.commit({Gen.PLAYER:Gen.read(s.path(Gen.PLAYER))},"stale") and other.blocked != "")
