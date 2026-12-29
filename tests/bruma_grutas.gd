extends SceneTree
# Verifica a soleira a pé, com terreno, destroços e edificações de verdade.
const Store = preload("res://bruma/arquivo.gd")
const Shell = preload("res://bruma/inicio.tscn")
var checks := 0
var failures := 0

func _initialize():
	if not "--test-saves" in OS.get_cmdline_user_args():
		quit(2)
		return
	call_deferred("run")

func verify(ok, label, seed_text):
	checks += 1
	if not ok:
		failures += 1
		print("FALHA ", label," ",seed_text)

func reachable(game, target: Vector2i) -> bool:
	var open := [Vector2i.ZERO]
	var visited := {Vector2i.ZERO:true}
	var i := 0
	while i < open.size():
		var v: Vector2i = open[i]
		i += 1
		if v == target:
			return true
		for offset in [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]:
			var n: Vector2i = v + offset
			if visited.has(n) or absi(n.x)>26 or absi(n.y)>38:
				continue
			visited[n] = true
			if game.space(game.center(n)):
				open.append(n)
	return false

func run():
	var app=Shell.instantiate()
	root.add_child(app)
	var places := {}
	for i in 24:
		var seed_text = "Encosta "+str(i)
		var meta = Store.create("Gruta",seed_text,i%4,false)
		app.enter(meta,false)
		var game=app.game
		var door: Vector2i=game.shaft
		places[door]=true
		var foot := door+Vector2i.DOWN
		verify(game.blocked(door) and not game.blocked(foot),"rocha e trilha",seed_text)
		verify(reachable(game,foot),"acesso a partir do avião",seed_text)
		verify(game.ground.cell(foot)=="floor","piso da entrada",seed_text)
		game.heroes[1].position=game.center(foot)
		game.request("use")
		verify(game.state.realm==-1 and game.space(game.here()),"descida",seed_text)
		game.next_action.clear()
		game.request("use")
		verify(game.state.realm==0 and game.shaft==door and game.tile(game.here())==foot,"retorno",seed_text)
		app.exit_world()
		await process_frame
	verify(places.size()>1,"escolha do relevo varia com a semente","")
	print("GRUTAS ",checks," provas, ",failures," falhas, ",places.size()," locais")
	quit(1 if failures else 0)
