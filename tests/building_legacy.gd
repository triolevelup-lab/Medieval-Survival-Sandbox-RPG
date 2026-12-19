extends "res://tests/world_tests.gd"
## Registros de exemplo no oeste da superfície. Só a primeira peça tem definição e lugar disponível.
const POS := Vector2(-4592, 20368)
const CELL := Vector2i(-144, 636)
const EXTRA := {"observacao": "preservar", "itens": ["a", "b"]}
const FLOOR_REC := {
	"type": "building_piece",
	"x": -4592,
	"y": 20368,
	"cell_x": -144,
	"cell_y": 636,
	"piece_id": "wood_floor_planks",
	"extension": EXTRA
}
const FOREIGN := {"type": "special_table", "x": -4550, "y": 20368, "extension": EXTRA}


# O leitor JSON da Godot converte números em float. Aplique o mesmo caminho à expectativa
# para comparar todos os campos com os mesmos tipos, inclusive os desconhecidos.
func _matches(id: String, expected: Dictionary) -> bool:
	return ws().structure_record(id) == JSON.parse_string(JSON.stringify(expected))


func _run() -> void:
	await start_game()
	var mystery := FLOOR_REC.duplicate(true)
	mystery.piece_id = "missing_piece"
	if phase == "seed":
		check("legado sem progresso", ws().add_structure("a_floor", FLOOR_REC))
		check("tipo desconhecido", ws().add_structure("foreign", FOREIGN))
		check("peça desconhecida", ws().add_structure("mystery", mystery))
		check("conflito de grade", ws().add_structure("z_floor", FLOOR_REC))
		check("confirma quatro registros", ws().commit_action("fixture"))
	else:
		var b: Node = world.get_building()
		world.set_process(false)
		player.set_physics_process(false)
		if phase == "reopen":
			check(
				"reabre na peça que acabou de visitar",
				player.global_position.distance_to(POS) < 1 and b.pieces.has("a_floor")
			)
			world._enter_map("overworld", spawn_feet())
			await frames(3)
		check("sem cena distante", b.pieces.is_empty() and b.grid.get_floor(CELL) == "a_floor")
		world._enter_map("overworld", POS)
		await frames(3)
		check(
			"única representação",
			b.stream.entries.size() == 1 and b.pieces.has("a_floor") and b.pieces.a_floor.state == 2
		)
		check(
			"grade negativa", cm().chunk_of_pos(POS).x == -9 and b.stream.query(Rect2(POS, Vector2.ONE)).has("a_floor")
		)
		cm().unload_all()
		await frames(3)
		check("conserva desconhecidos", _matches("foreign", FOREIGN) and _matches("mystery", mystery))
		check("conserva conflito", _matches("z_floor", FLOOR_REC))
		check("não descarta metadados", ws().structure_record("a_floor").extension == EXTRA)
		check("gravação após saída", ws().structure_count() == 4 and ws().commit_action("legacy-check"))
	await finish()
