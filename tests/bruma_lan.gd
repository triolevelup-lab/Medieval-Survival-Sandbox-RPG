extends SceneTree
var shell
var master=false
var sent=false
var arrived=false
var ported=false
var connected=false
var start
var selected
var announced=false

func _initialize():
	if not "--test-saves" in OS.get_cmdline_user_args():quit(2);return
	master="--host" in OS.get_cmdline_user_args()
	call_deferred("run")

func run():
	start=Time.get_ticks_msec()
	shell=load("res://bruma/inicio.tscn").instantiate()
	root.add_child(shell)
	if master:
		shell.new_world()
		shell.world_title="Cooperativo"
		shell.word="Rua da Figueira"
		shell.mode=true
		shell.online=true
		shell.create_now()
		print("HOST_START")
	else:
		shell.network()
	while Time.get_ticks_msec()-start<18000:
		await create_timer(.05).timeout
		if not master and not sent and (shell.link.found.size()>0 or Time.get_ticks_msec()-start>2400):
			sent=true
			announced=not shell.link.found.is_empty()
			print("DISCOVERY ",announced," ",shell.link.found)
			shell.connect_to(shell.link.found.keys()[0] if announced else "127.0.0.1")
		var g=shell.game
		if not g:continue
		if g.heroes.size()>=2 and not connected:
			connected=true
			print("PLAYERS ",g.heroes.size())
			if not master:g.hud.stick=Vector2.RIGHT
		if master:
			if g.ground.cell(Vector2i(3,0))=="built" and not ported:
				print("HOST_EDIT ",g.ground.cell(Vector2i(3,0)))
				ported=true
				await create_timer(1.).timeout
				g.travel(6,"caju")
			if ported and g.heroes.size()==1:
				print("HOST_SUCCESS")
				g.save()
				quit()
				return
		elif connected:
			if not arrived and g.here().x>=71:
				g.hud.stick=Vector2.ZERO
				g.cursor=Vector2i(3,0)
				g.request("build")
				arrived=true
				print("CLIENT_WALK ",g.here())
			if arrived and g.ground.cell(Vector2i(3,0))=="built" and not ported:
				ported=true
				print("CLIENT_EDIT")
			if ported and g.state.realm==6 and g.state.code=="caju":
				print("CLIENT_SUCCESS")
				shell.exit_world()
				quit()
				return
	print("FAIL ", master," ",connected," ",ported)
	quit(1)
