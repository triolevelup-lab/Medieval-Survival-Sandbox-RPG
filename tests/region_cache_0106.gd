extends "res://tests/streaming_0106.gd"
## Executar com tests/run_streaming_0106.py --suite. Todas as falhas usam somente o sandbox.
const CAVES := SANDBOX + "caves106.json"
const DENSE := "overworld/r_0_0"

func _run() -> void:
	await start_game()
	match phase:
		"cache": await _cache()
		"chunks": await _chunks_case()
		"broken": await _broken()
		"pending": await _pending()
		"tour", "return": await _tour()
		_: check("fase inválida",false)
	await finish()


func _pressure() -> void:
	for i in 64:
		ws().region_records("overworld/r_%d_99" % i)
	await frames(2)


func _hashes(path: String) -> Dictionary:
	var out := {}
	for file in DirAccess.get_files_at(path):
		out[path + file] = FileAccess.get_sha256(path + file)
	for dir in DirAccess.get_directories_at(path):
		out.merge(_hashes(path + dir + "/"))
	return out


## 0.10.7 (pendência 4): o personagem pede um save ao nascer (player._ready → Game.report_health → request_save,
## intervalo de 0,6 s). Se esse temporizador vencesse dentro de uma janela de hashes, a operação "character" mudava
## save_game.json, o índice e uma réplica, e a verificação falhava por corrida de tempo, não por defeito do cache.
## O pedido pendente é confirmado antes de cada janela. Os limites e as verificações continuam os mesmos.
func _settle_player() -> void:
	var timer: Timer = game._save_timer
	var flushed: bool = timer.is_stopped() or game.save_now()
	check("nenhum save do personagem pendente antes da janela", flushed and timer.is_stopped())


func _cache() -> void:
	var w := ws()
	world.set_process(false)
	cm().unload_all()
	await frames(3)
	w.notification(Node.NOTIFICATION_OS_MEMORY_WARNING)
	await frames(2)
	check("sem dependentes sob aviso de memória",w.loaded_region_count()==0)
	_settle_player()
	var before := _hashes(SANDBOX)
	for i in 48:
		w.region_records("overworld/r_%d_0" % i)
	check("vazia legítima",w.region_records(DENSE).is_empty() and w._regions.has(DENSE))
	w.region_records("overworld/r_48_0")
	await frames(2)
	check("só a menos recente sai",w.loaded_region_count()==48 and w._regions.has(DENSE) and not w._regions.has("overworld/r_1_0"))
	await _pressure()
	check("descarte real sem escrita",not w._regions.has(DENSE) and before==_hashes(SANDBOX))
	check("ausência recarregada",w.region_records(DENSE).is_empty() and not FileAccess.file_exists(w.session.path(DENSE)))
	for i in 55:
		var key := "overworld/r_%d_0"%i
		var data: Dictionary = w.region_records(key)
		for j in (512 if i==0 else 1):
			data["overworld:t_%d_%d"%[32*i+j%32,floori(j/32.0)]] = {"resource_id":"oak_tree","hp":2,"exhausted":false}
		w._region_dirty[key] = true
	w.session.fault = "commit"
	check("escrita recusada",not w.save_now())
	await _pressure()
	var info: Dictionary = w.cache_info()
	check("55 sujas protegidas após erro",info.dirty==55 and info.resident==55 and info.eligible==0 and info.records==566,str(info))
	var runs: int = w.stats.passes
	await frames(10)
	check("sem repetição ociosa",w.stats.passes==runs)
	w.session.fault = ""
	check("nova tentativa confirmada",w.save_now())
	await frames(2)
	check("retorna ao limite após commit",w.loaded_region_count()==48 and w._region_dirty.is_empty())
	_settle_player()
	before = _hashes(SANDBOX)
	var start := Time.get_ticks_usec()
	var ok := true
	for i in 20:
		await _pressure()
		ok = ok and not w._regions.has(DENSE) and w._recency.size()==48
		var reads: int = w.stats.region_loads
		var data: Dictionary = w.region_records(DENSE)
		ok = ok and w.stats.region_loads==reads+1 and data.size()==512 and data["overworld:t_0_0"].hp==2
	check("20 descartes e releituras com 512 registros",ok,str([Time.get_ticks_usec()-start,w.stats]))
	check("hashes das projeções, índices e réplicas preservados",_hashes(SANDBOX)==before)
	await _pressure()
	var file: String = w.session.path(DENSE)
	write_json(file,{"world_id":"outro"})
	var notices := []
	game.notice.connect(func(msg,_kind): notices.append(msg))
	check("recuperação tardia",w.region_records(DENSE).size()==512 and FileAccess.get_sha256(file)==w.session.current.files[DENSE] and notices.size()==1)
	await _pressure()
	check("recuperação idempotente sem repetir alerta",w.region_records(DENSE).size()==512 and notices.size()==1)


func _chunks_case() -> void:
	var m := cm()
	var w := ws()
	world.set_process(false)
	var tree := node_by_id("overworld:t_239_609")
	var ref: WeakRef = weakref(tree)
	var instance := tree.get_instance_id()
	var pins: Dictionary = m.required_regions()
	await _pressure()
	check("ativos sob pressão",w._regions.has_all(pins.keys()))
	m.unload_all()
	check("desregistro antes de destruir",not w.is_registered(tree.node_id) and not tree.persistence_enabled and not m._index_chunk.has(instance))
	await frames(3)
	check("queue_free concluído e índice limpo",ref.get_ref()==null and w.registered_count()==0 and m.index_size()==0)
	check("piso matemático e fronteira",w.storage_key_for("overworld",Vector2(-0.1,0))=="overworld/r_-1_0" and w.storage_key_for("overworld",Vector2(1023.99,0))==DENSE and w.storage_key_for("overworld",Vector2(1024,0))=="overworld/r_1_0")
	check("retângulo semiaberto",w.storage_keys_for_rect("overworld",Rect2i(-32,0,32,32))=={"overworld/r_-1_0":true})
	w.storage_region_tiles = 4
	check("regiões intermediárias",w.storage_keys_for_rect("cave_large",Rect2i(-8,-8,16,16)).size()==16)
	w.storage_region_tiles = 32
	var focus := Vector2(1024,6144)
	m.config.build_budget_ms = 0.001
	m.update(Rect2(focus-Vector2(64,64),Vector2(128,128)),focus)
	var c: Vector2i = m._chunks.keys()[0]
	for pos in m._chunks:
		if m._chunks[pos].state==3:
			c = pos
	m._build_step(c)
	var key: String = w.storage_key_for("overworld",m.chunk_rect_px(c).get_center())
	await _pressure()
	check("plano ainda sem nós preservado",m._chunks[c].state==1 and w._regions.has(key) and w.registered_count()==0)
	m._unload(c)
	await _pressure()
	check("cancelamento libera a proteção",not m.required_regions().has(key) and not w._regions.has(key) and m.stats.cancelled>0)
	m.unload_all()
	m.load_area_now(Rect2(480,6624,64,64),Vector2(512,6656))
	m._unload(Vector2i(0,12))
	await _pressure()
	check("três chunks ainda compartilham a região",m.loaded_chunks().size()==3 and w._regions.has("overworld/r_0_6"))
	for size in [Vector2(640,360), Vector2(900,360), Vector2(1920,1080)]:
		var view := Rect2(focus-size*0.5,size)
		m.config.max_loaded_chunks = 4
		m.update(view,focus)
		m._build_with_budget(focus,INF)
		check("visível protegida %s"%size,not m.chunks_in_px(view).is_empty() and m.chunks_in_px(view).all(func(pos): return m.is_loaded(pos)))
	m.unload_all()
	await frames(3)
	check("sem nós ou referências residuais",m._index.is_empty() and m._chunks.is_empty() and m.required_regions().is_empty() and w._node_keys.is_empty())


func _pending() -> void:
	var w := ws()
	var tree := node_by_id("overworld:t_239_609")
	var key: String = w._node_keys[tree.node_id]
	var id: String = tree.node_id
	world.set_process(false)
	tree.hp -= 1
	w.update_node(tree)
	check("dano agendado",not w._timer.is_stopped() and w._region_dirty.has(key))
	cm().unload_all()
	w.session.fault = "commit"
	w.notification(Node.NOTIFICATION_OS_MEMORY_WARNING)
	await _pressure()
	await wait_until(func(): return w._timer.is_stopped(),2.0)
	check("dano preservado sem nó após falha do timer",w.stats.failed>0 and w._region_dirty.has(key) and w._regions[key].nodes[id].hp==2)
	check("troca recusada com pendência",not game.select_world("B") and game.session==w.session)
	w.session.fault = ""
	w.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await _pressure()
	check("pausa confirma antes do descarte",not w.is_dirty() and not w._regions.has(key))
	check("HP confirmado recarregado",w.get_region_record(key,id).hp==2)
	var other := WorldStateScript.new()
	root.add_child(other)
	other.setup("B")
	check("outro mundo começa sem esse registro",other.region_records(key).is_empty())
	other.region_records(key)[id] = {"resource_id":"oak_tree","hp":1,"exhausted":false}
	other._region_dirty[key] = true
	check("mesma chave em B",other.save_now())
	other.notification(Node.NOTIFICATION_OS_MEMORY_WARNING)
	await _pressure()
	check("duas sessões independentes após descarte",not other._regions.has(key) and not w._regions.has(key) and other.get_region_record(key,id).hp==1 and w.get_region_record(key,id).hp==2)
	other.free()


func _broken() -> void:
	var w := ws()
	var m := cm()
	world.set_process(false)
	m.unload_all()
	await frames(3)
	var key := "overworld/r_7_19"
	w.region_records(key)["overworld:t_239_609"] = {"resource_id":"oak_tree","hp":1,"exhausted":false}
	w._region_dirty[key] = true
	check("região confirmada",w.save_now())
	await _pressure()
	check("região saiu da RAM",not w._regions.has(key))
	var path: String = w.session.path(key)
	check("isolamento do teste",path.begins_with(SANDBOX) and w.session.meta.begins_with(SANDBOX))
	if failures:
		return
	for file in [path,path.get_basename()+".bak",w.session.meta+w.session.current.files[key]+".data"]:
		write_json(file,{})
	var pos := Vector2(239*32+16,609*32+28)
	m.load_area_now(Rect2(pos,Vector2(1,1)),pos)
	check("sem regeneração quando leitura falha",paused and w.session.blocked!="" and not w._regions.has(key) and not m.is_pos_loaded(pos) and node_by_id("overworld:t_239_609")==null)


func _tour() -> void:
	var e := read_json(EXPECT_0104)
	if not check("partida anterior completa",e.has("stump_region")):
		return
	await _check_reopened(e,"início")
	var saved := read_json(CAVES) if phase=="return" else {}
	if phase=="tour":
		await _route()
		await frames(3)
		check("toco realmente descartado",not ws()._regions.has(e.stump_region))
	equip_tool("basic_pickaxe")
	for cave in ["cave_small","cave_medium","cave_large"]:
		var entry: String = cave+"_entrance"
		await go_to(marker_pos("overworld",entry)+Vector2(0,30))
		if phase=="tour" and cave=="cave_small":
			var link := link_by_marker(entry)
			game.session.fault = "commit"
			var result: String = world.travel_through(link)
			await wait_until(func(): return not world.is_traveling(),5.0)
			check("viagem recusada preserva origem",result=="" and world.current_map_id()=="overworld" and cm().is_pos_loaded(player.global_position) and is_instance_valid(link))
			game.session.fault = ""
		if not check("entrada "+cave,await travel(entry,cave)):
			break
		if phase=="tour":
			var rock := nearest_generated(player.global_position,1,-1,-1,2)
			if not check("pedra íntegra "+cave,rock!=null):
				break
			var hp: int = rock.hp
			await harvest_hit(rock)
			saved[cave] = {"id":rock.node_id,"hp":rock.hp,"x":rock.global_position.x,"y":rock.global_position.y,"key":ws()._node_keys[rock.node_id]}
			check("dano sem recompensa "+cave,rock.hp<hp and rock.hp>0,str(saved[cave]))
		else:
			var d: Dictionary = saved[cave]
			await go_to(Vector2(d.x,d.y))
			var same := node_by_id(d.id)
			check("pedra e mapa "+cave,same!=null and same.hp==d.hp and _count_id(d.id)==1 and ws()._node_keys[d.id]==d.key and d.key.begins_with(cave+"/"))
		await go_to(marker_pos(cave,"exit")+Vector2(0,-20))
		check("saída "+cave,await travel("exit","overworld"))
		await _pressure()
		check("caverna saiu "+cave,not ws()._regions.has(saved[cave].key))
	if phase=="tour":
		write_json(CAVES,saved)
	await _check_reopened(e,"retorno")
	await frames(3)
	for sid in e.house_ids:
		var piece: Node = world.get_building().pieces[sid]
		var rec: Dictionary = ws().get_structures()[sid]
		check("peça %s"%sid,piece.cell==Vector2i(rec.cell_x,rec.cell_y) and piece.rotation_step==rec.rotation and piece.data.piece_id==rec.piece_id and piece.state==2)
	for k in ["tree_dmg","tree_stump","rock_mid","rock_done","border"]:
		var obj := node_by_id(e[k].id)
		check("espécie e ID "+k,obj!=null and obj.data.resource_id==ws().get_record(e[k].id).resource_id and _count_id(e[k].id)==1)
		var shape: CollisionShape2D = obj.get_node("TrunkShape")
		var blocking: Rect2 = obj.get_blocking_rect()
		check("colisão restaurada "+k,shape.disabled if blocking.size==Vector2.ZERO else not shape.disabled and shape.shape.size==blocking.size)
	check("commit após retorno",ws().commit_action("tour"))
