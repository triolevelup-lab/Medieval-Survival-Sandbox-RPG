extends "res://tests/map_route_0108.gd"
## Experimento APENAS na base descartável. Sem alterar assets, escopo de processo único.
func _run() -> void:
	await start_game()
	var s := src()
	var fields := ["terrain_image","biome_image","density_image"]
	var arrays := ["_t","_b","_d"]
	for i in 3:
		check("entrada",await hop("cave_small",true))
		var refs := []
		var paths := []
		var pack := []
		var t := Time.get_ticks_usec()
		for field in fields:
			var img: Image = s.def.get(field)
			refs.append(weakref(img))
			paths.append(img.resource_path)
			if phase=="pack":
				pack.append(img.get_data().compress(FileAccess.COMPRESSION_FASTLZ))
		for j in fields.size():
			s.def.set(fields[j],null)
			s.set(arrays[j],{})
		var drop := Time.get_ticks_usec()-t
		await frames(16)
		check("descarte real",refs.all(func(r): return r.get_ref()==null))
		log_point("drop",{"drop_us":drop,"compressed":pack.reduce(func(n,p):return n+p.size(),0)})
		t = Time.get_ticks_usec()
		for j in fields.size():
			var restored: Image
			if phase=="pack":
				var raw: PackedByteArray = pack[j].decompress(1310720*(1 if j==2 else 3),FileAccess.COMPRESSION_FASTLZ)
				restored = Image.create_from_data(1280,1024,false,Image.FORMAT_L8 if j==2 else Image.FORMAT_RGB8,raw)
			else:
				restored = load(paths[j])
			s.def.set(fields[j],restored)
			s.set(arrays[j],s._image_info(restored))
		var elapsed := Time.get_ticks_usec()-t
		pack.clear()
		log_point("reloaded",{"reload_us":elapsed})
		check("volta",await hop("cave_small",false))
	await finish()
