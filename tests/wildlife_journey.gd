extends "res://tests/building_journey.gd"
## Cinco processos, uma pasta de teste. As duas primeiras etapas constroem e ampliam a casa.
const KINDS := ["sheep","sheep","cattle","horse"]
const POST := "bp_test_farm_22"
const GATE := "bp_test_farm_21"
const FARM := "farm_resident_"
var sim
var center: Vector2

func _run() -> void:
	await start_game()
	sim = world.wildlife
	var e := read_json(EXPECT_0104)
	if not check("casa e duas bancadas",e.get("structures")==36 or e.get("structures")==48):
		await finish()
		return
	if phase=="fence":
		await _check_reopened(e,"antes do curral")
		var house := Vector2i(e.house[0],e.house[1])
		var cell := _house_spot(house+Vector2i(8,0),[house,house+Vector2i(2,2)])
		if check("clareira perto da casa",cell.x!=-99999):
			e.farm=[cell.x,cell.y]
			var records := _house_records(cell,"farm")
			for key in records:
				var r: Dictionary = records[key]
				if r.piece_id!="wood_wall_log":
					continue
				r.piece_id="wood_fence_gate" if key==GATE else "wood_fence"
				var hits: int = game.building_pieces.get_piece(r.piece_id).construction_hits_required
				r.construction_progress=hits
				r.construction_hits_required=hits
				check("cerca "+key,ws().add_structure(key,r))
			check("48 estruturas",ws().structure_count()==48 and ws().commit_action("farm"))
			e.structures=48
			e.records=ws().get_structures()
			write_json(EXPECT_0104,e)
	else:
		center = Vector2(e.farm[0],e.farm[1])*32+Vector2(48,48)
		await go_to(center)
		await frames(20)
		if phase=="tour":
			await _stock(e)
		await _inspect("antes")
		await _tour()
		check("estrutura intacta",e.records==ws().get_structures())
		var b=world.building
		check("bancadas",b.stream.benches.has(EXTRA) and b.stream.benches.has(e.bench))
		check("porta e janela abertas",b.pieces[e.door].is_open and b.pieces[e.window].is_open)
		check("porta e janela fechadas",not b.pieces[CLOSED_DOOR].is_open and not b.pieces[CLOSED_WINDOW].is_open)
		await _inspect("depois")
		if phase=="return" and failures==0:
			await _gate()
	await finish()


func _stock(e: Dictionary) -> void:
	var b=world.building
	for i in 4:
		var pos=center+Vector2(-19+38*(i%2),-19+38*floori(i/2.))
		var id=FARM+str(i)
		var s=preload("res://scripts/wildlife/catalog.gd").all()[KINDS[i]]
		sim.spawn(id,{"type":KINDS[i],"young":false,"hp":sim.max_hp(s,false),"x":pos.x,"y":pos.y,
			"parent":"","tie":"","anchor":"","ax":0,"ay":0,"ko":0,"trust":0,"calm":0,
			"mounted":false,"saddle":false,"reins":false})
		var a=sim.live[id]
		if i==0:
			game.inventory.add_item("rope",1)
			a.row.ko=15
			check("amarra",sim.interact(a,"AMARRAR"))
			check("ancora",sim.interact(a,"PRENDER AQUI",b.pieces[POST]))
		if i==3:
			a.row.trust=3
			check("monta",sim.interact(a,"MONTAR"))
			check("desmonta",sim.interact(a,"DESMONTAR"))
		sim.remember(a)
	check("rebanho gravado",ws().commit_action("stock"))
	await go_to(Vector2(e.house[0],e.house[1])*32+Vector2(48,48))
	check("mesmos itens antes do passeio",counts_key(owned_counts())==counts_key(e.items))
	e.snapshot=_snapshot(e)
	write_json(EXPECT_0104,e)


func _inspect(label: String) -> void:
	await go_to(center)
	await frames(18)
	var pen:=Rect2(center-Vector2(48,48),Vector2(96,96))
	for i in 4:
		var id=FARM+str(i)
		var a=sim.live.get(id)
		var count:=0
		for actor in world.entities.get_children():
			if actor.get("uid")==id:
				count+=1
		if check(label+" único "+id,a!=null and count==1 and sim.records.has(id)):
			check(label+" estado "+id,pen.has_point(a.position) and a.row.type==KINDS[i] and
				(a.row.anchor==POST and a.row.tie=="fence" if i==0 else a.row.tie=="") and
				(i!=3 or a.row.trust==3 and not a.row.mounted),str(a.position-center))
	check(label+" portão fechado",not world.building.pieces[GATE].is_open)


func _route() -> void:
	var resident: WeakRef=weakref(sim.live[FARM+"1"])
	await super._route()
	check("descarregamento físico do morador",resident.get_ref()==null and not sim.live.has(FARM+"1"))
	for site in preload("res://tests/map_route_0108.gd").SITES.values():
		check("explora "+str(site),await go_to(world._cell_to_feet(site)))


func _gate() -> void:
	sim.set_physics_process(false)
	var b=world.building
	var a=sim.live[FARM+"1"]
	var gate=b.pieces[GATE].get_blocking_rect().get_center()
	var step: Vector2=center.direction_to(gate)
	player.position=center-Vector2(23,15)
	a.position=center
	for i in 55:
		await physics_frame
		a.walk(step*80,1./60)
	check("passagem bloqueada",a.position.distance_to(center)<48)
	check("abre o portão",b.toggle_open(GATE).ok)
	await frames(18)
	for i in 50:
		await physics_frame
		a.walk(step*80,1./60)
	check("passagem livre",a.position.distance_to(center)>52,str(a.position-center))
