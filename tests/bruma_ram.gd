extends SceneTree
# Rode em processo novo, um diretório XDG por ensaio. Linux. A mesma
# sonda também abre o projeto de referência 0.11.0.
func _initialize():
	call_deferred("bench")

func bench():
	var args=OS.get_cmdline_user_args()
	if not "--test-saves" in args:quit(2);return
	var stage=args[-1]
	var project=ProjectSettings.get_setting("application/run/main_scene")
	var start=Time.get_ticks_usec()
	var shell=load(project).instantiate()
	root.add_child(shell)
	if stage=="original":
		current_scene=shell
		shell.enter_classic()
	for i in 3:await process_frame
	if stage in ["small","giant"]:
		shell.new_world()
		shell.world_title="Véspera"
		shell.word="maré"
		shell.size_idx=3 if stage=="giant" else 0
		shell.create_now()
	if stage=="list":
		var store=load("res://bruma/arquivo.gd")
		for i in 24:store.create("Mundo %d"%i,"Vento",3,false)
		shell.worlds()
	for i in 57:await process_frame
	var ms=(Time.get_ticks_usec()-start)*.001
	var t0=Time.get_ticks_usec()
	var times=[]
	for i in 180:
		await process_frame
		var clock=Time.get_ticks_usec()
		times.append((clock-t0)*.001)
		t0=clock
	times.sort()
	var result={"case":stage,"display":DisplayServer.get_name(),"nodes":get_node_count(),"static":OS.get_static_memory_usage(),"textures":int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)),"ms_to_60":ms,"p50":times[89],"p95":times[170],"p99":times[178],"max_ms":times[179],"terrain_cached":ResourceLoader.has_cached("res://bruma/terreno.gd")}
	var rows=[]
	OS.execute("cat",["/proc/%d/status"%OS.get_process_id()],rows)
	for line in rows[0].split("\n"):
		if line.begins_with("VmRSS:") or line.begins_with("VmHWM:"):
			result[line.split(":")[0]]=int(line.split(":")[1].strip_edges().split(" ")[0])*1024
	print("VESPERA ",JSON.stringify(result))
	quit()
