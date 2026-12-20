extends "res://tests/world_tests.gd"
## Medição isolada. Nunca adicione a cena de jogo nesta fase.
const Source = preload("res://scripts/world/map_source.gd")

func mem() -> Array:
	var out := []
	OS.execute("cat", ["/proc/%d/status" % OS.get_process_id()], out)
	var rss := -1
	if out:
		for line in str(out[0]).split("\n"):
			if line.begins_with("VmRSS:"):
				rss = line.split(":")[1].to_int() * 1024
	return [OS.get_static_memory_usage(), rss]

func _run() -> void:
	var before := mem()
	var t := Time.get_ticks_usec()
	var cfg: Resource = load("res://data/world/world_config.tres")
	var total := Time.get_ticks_usec()-t
	print("CONFIG ", [before,mem(),total])
	var sources := []
	for d in cfg.maps:
		var s := Source.new()
		var initial := mem()
		t = Time.get_ticks_usec()
		s.setup(d,cfg.terrains,cfg.biomes)
		var dt := Time.get_ticks_usec()-t
		var detail := {"id":s.map_id, "markers":s.markers().size(), "regions":d.regions.size(),
			"blocked":s.landmark_blocked.size(), "bounds":str(s.bounds_tiles), "setup_us":dt,
			"before":initial, "after":mem(), "tables":s._blocks.size()*3 + s._priority.size()*4}
		for key in ["terrain_image","biome_image","density_image"]:
			var img: Image = d.get(key)
			if img:
				detail[key]=[img.get_width(),img.get_height(),img.get_format(),img.get_data_size()]
		print("MAP ", JSON.stringify(detail))
		sources.append(s)
	print("ALL ",mem())
	sources.clear()
	print("NO_SOURCES ",mem())
	# Experimento destrutivo só no objeto deste processo. Não grava nem altera o arquivo.
	for d in cfg.maps:
		for key in ["terrain_image","biome_image","density_image"]:
			if not d.get(key):
				continue
			var img: Image = d.get(key)
			var ref := weakref(img) as WeakRef
			img = null
			var path: String = d.get(key).resource_path
			var m := mem()
			d.set(key,null)
			var released := mem()
			var dead := ref.get_ref()==null and not ResourceLoader.has_cached(path)
			t = Time.get_ticks_usec()
			d.set(key,ResourceLoader.load(path))
			print("DROP ",[d.map_id,key,m,released,dead,Time.get_ticks_usec()-t])
			check("releitura "+path,d.get(key) is Image)
	await finish()
