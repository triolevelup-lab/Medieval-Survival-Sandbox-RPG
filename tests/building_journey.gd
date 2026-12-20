extends "res://tests/region_cache_0106.gd"
## Estende a partida real de persist0104. As 35 estruturas, árvores e pedras
## daquela fase continuam verificadas por _tour em dois processos.
const EXTRA := "test_second_bench"
const CLOSED_DOOR := "bp_test_c0104_18"
const CLOSED_WINDOW := "bp_test_c0104_20"


func _run() -> void:
	await start_game()
	var e := read_json(EXPECT_0104)
	var b: Node = world.get_building()
	if phase == "extend":
		await _check_reopened(e, "antes da ampliação")
		for id in [CLOSED_DOOR, CLOSED_WINDOW]:
			var rec: Dictionary = ws().structure_record(id)
			rec.piece_id = "wood_door_plank" if id == CLOSED_DOOR else "wood_window_lattice"
			rec["door_state" if id == CLOSED_DOOR else "window_state"] = "closed"
			check("registro da casa " + id, ws().add_structure(id, rec))
		var p := Vector2(e.house[0] * 32 + 16, e.house[1] * 32 + 24)
		check(
			"segunda bancada",
			ws().add_structure(
				EXTRA,
				{"type": "construction_bench", "item_id": "construction_bench", "x": p.x, "y": p.y, "placed_at": 1}
			)
		)
		check("confirma os 36 registros", ws().structure_count() == 36 and ws().commit_action("fixture"))
		e.structures = 36
		e.snapshot = _snapshot(e)
		e.records = ws().get_structures()
		write_json(EXPECT_0104, e)
	else:
		await _tour()
		check("36 registros integrais", e.records == ws().get_structures())
		check("as duas bancadas", b.stream.benches.has(EXTRA) and b.stream.benches.has(e.bench))
		check("folhas fechadas", not b.pieces[CLOSED_DOOR].is_open and not b.pieces[CLOSED_WINDOW].is_open)
		check("folhas abertas", b.pieces[e.door].is_open and b.pieces[e.window].is_open)
	await finish()


func _route() -> void:
	var b: Node = world.get_building()
	var door: WeakRef = weakref(b.pieces[CLOSED_DOOR])
	var bench: WeakRef = weakref(b.stream.benches[EXTRA])
	await super._route()
	check("destruição real durante viagem", door.get_ref() == null and bench.get_ref() == null)


func travel(marker: String, destination: String) -> bool:
	var result: bool = await super.travel(marker, destination)
	var b: Node = world.get_building()
	if destination != "overworld":
		check(
			"sem cenas da superfície em " + destination,
			b.pieces.is_empty() and b.stream.benches.is_empty() and b.autotiler._posts.is_empty()
		)
	return result
