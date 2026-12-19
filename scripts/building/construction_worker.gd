extends Node
## Marteladas de construção (0.7.1). Liga o botão CONSTRUIR à animação do personagem e ao BuildingSystem.
##
## Cada toque em CONSTRUIR = no máximo UMA martelada:
## confere (peça em construção, martelo equipado, alcance) -> o personagem vira e toca build_<direção>
## (parado, sem atacar nem coletar) -> no quadro de impacto o BuildingSystem confere TUDO de novo e soma 1
## (grava o mundo; se falhar, desfaz). Toques durante a martelada são ignorados em silêncio.
## Se a animação não existir, a martelada é aplicada na hora (fallback seguro). Se o quadro de impacto
## nunca chegar (animação interrompida), nada é somado e o trabalhador fica livre de novo.

signal work_done(result: Dictionary)

## Tempo máximo de uma martelada antes de liberar o personagem (segurança; a animação tem 0,6 s).
const SAFETY_SECONDS := 1.2

var building: Node
var player: CharacterBody2D

var _busy: bool = false
var _applied: bool = false
var _sid: String = ""
var _token: int = 0


func setup(building_system: Node, the_player: CharacterBody2D) -> void:
	building = building_system
	player = the_player
	building.connect("view_leaving", _on_view_leaving)
	player.connect("build_impact", _on_impact)
	player.connect("build_ended", _on_ended)
	player.connect("died", _reset)


func _on_view_leaving(sid: String, _node: Node2D) -> void:
	if _busy and sid == _sid:
		_reset()
		player.call("cancel_build")


func is_busy() -> bool:
	return _busy


## Pede uma martelada na peça `sid`. Retorna o resultado da conferência (BuildingSystem.can_work_on_piece);
## {"ok": false, "reason": ""} quando o toque foi ignorado (martelada em andamento, jogador ocupado).
func try_work(sid: String) -> Dictionary:
	if _busy or player == null or bool(player.get("dead")) or bool(player.get("input_locked")):
		return {"ok": false, "reason": ""}
	if bool(player.get("harvesting")) or bool(player.get("working")):
		return {"ok": false, "reason": ""}
	if bool(player.call("is_in_water")):
		player.call("say", "Saia da água para construir")   # 0.10.1: nadando não se martela
		return {"ok": false, "reason": "Saia da água para construir"}
	var check: Dictionary = building.call("can_work_on_piece", sid, player.global_position, int(building.call("equipped_tool_type")))
	if not bool(check["ok"]):
		var reason: String = str(check["reason"])
		if reason != "":
			player.call("say", reason)
		return check
	var node: Node2D = building.pieces[sid]
	_sid = sid
	_applied = false
	if not bool(player.call("play_build", building.call("work_point", node))):
		# sem animação de construção: aplica na hora, sem travar nada
		_busy = true
		_apply()
		_busy = false
		return check
	_busy = true
	_token += 1
	get_tree().create_timer(SAFETY_SECONDS).timeout.connect(_on_safety_timeout.bind(_token))
	return check


## A martelada não terminou no tempo esperado: libera o personagem sem somar nada.
func _on_safety_timeout(token: int) -> void:
	if _busy and token == _token:
		player.call("cancel_build")
		_reset()


func _on_impact() -> void:
	if not _busy or _applied:
		return
	_apply()


func _apply() -> void:
	_applied = true
	var result: Dictionary = building.call("apply_work_to_piece", _sid)
	result["structure_id"] = _sid
	work_done.emit(result)


func _on_ended() -> void:
	_reset()


func _reset() -> void:
	_busy = false
	_applied = false
	_token += 1
