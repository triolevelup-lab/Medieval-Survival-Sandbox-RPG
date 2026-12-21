extends Node
## Coletor do personagem (filho do Player). Guarda o ALVO DE INTERAÇÃO (árvore ou depósito), que é
## independente do alvo de combate (inimigo): escolher uma árvore nunca muda o inimigo selecionado.
##
## Cada vez que COLETAR é pressionado acontece NO MÁXIMO um golpe:
## alvo válido -> alcance -> ferramenta -> caminho livre -> espaço no inventário (só no golpe final)
## -> personagem vira e toca a animação -> o golpe é aplicado no momento do impacto da animação.
## Há um intervalo mínimo entre golpes, então um toque nunca vira vários golpes.

signal target_changed(node: Node)

const HarvestRules = preload("res://scripts/harvesting/harvest_rules.gd")
const LootSystem = preload("res://scripts/systems/loot_system.gd")
const FloatingText = preload("res://scripts/floating_text.gd")
const Equipment = preload("res://scripts/systems/equipment.gd")

## Alcance de interação (pixels, do centro do corpo até a área do recurso no chão).
@export var interaction_range: float = 48.0
## Intervalo mínimo entre dois golpes (segundos).
@export var harvest_interval: float = 0.7
## Tempo entre apertar o botão e o golpe acertar (é o quadro de impacto da animação de coleta).
@export var impact_delay: float = 0.2

var interaction_target: Node = null

var _player: CharacterBody2D
var _cooldown: float = 0.0
var _pending: bool = false
var _token: int = 0


func _ready() -> void:
	_player = get_parent() as CharacterBody2D
	if _player == null:
		push_error("Harvester: precisa ser filho do jogador.")
		return
	_player.connect("died", _on_player_died)


func _process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode == KEY_H:
		try_harvest()


# ---------------------------------------------------------------- alvo de interação

func set_interaction_target(node: Node) -> void:
	if node == interaction_target:
		return
	_release_target()
	interaction_target = node
	if node != null:
		node.call("set_selected", true)
		node.connect("became_exhausted", _on_target_exhausted)
	target_changed.emit(interaction_target)


func clear_interaction_target() -> void:
	set_interaction_target(null)


func has_target() -> bool:
	return interaction_target != null and is_instance_valid(interaction_target)


func _release_target() -> void:
	if interaction_target != null and is_instance_valid(interaction_target):
		interaction_target.call("set_selected", false)
		if interaction_target.is_connected("became_exhausted", _on_target_exhausted):
			interaction_target.disconnect("became_exhausted", _on_target_exhausted)
	interaction_target = null


func _on_target_exhausted(node: Node) -> void:
	if node == interaction_target:
		clear_interaction_target()


func _on_player_died() -> void:
	_token += 1
	_pending = false
	clear_interaction_target()


# ---------------------------------------------------------------- informações (interface)

func _body_center() -> Vector2:
	return _player.global_position + Vector2(0, -4)


func _equipped_tool() -> Dictionary:
	var def: Resource = Game.equipment.get_equipped_def(Equipment.SLOT_TOOL)
	if def == null:
		return {"type": 0, "power": 0}
	return {"type": int(def.get("tool_type")), "power": int(def.get("tool_power"))}


func get_distance() -> float:
	if not has_target():
		return INF
	return float(interaction_target.call("get_interaction_distance", _body_center()))


func is_in_range() -> bool:
	return get_distance() <= interaction_range


## Verificações baratas (sem física e sem inventário), para a interface atualizar o painel e o botão.
func peek_status() -> int:
	return HarvestRules.evaluate(_context(false))


## Contexto das regras. `full` = false pula a checagem de caminho e de espaço (mais caras).
func _context(full: bool) -> Dictionary:
	var ctx: Dictionary = {
		"dead": _player.dead,
		"has_target": has_target(),
		"range": interaction_range,
		"blocked": false,
		"has_space": true,
	}
	if not has_target():
		return ctx
	var node: Node = interaction_target
	var tool_info: Dictionary = _equipped_tool()
	ctx["exhausted"] = bool(node.call("is_exhausted"))
	ctx["distance"] = get_distance()
	ctx["required_tool"] = int(node.call("get_required_tool"))
	ctx["min_power"] = int(node.call("get_min_tool_power"))
	ctx["equipped_type"] = int(tool_info["type"])
	ctx["equipped_power"] = int(tool_info["power"])
	ctx["hp"] = int(node.get("hp"))
	if full:
		ctx["blocked"] = _is_blocked(node)
		ctx["has_space"] = Game.inventory.can_fit(LootSystem.max_drops(node.call("get_reward_table") as Resource))
	return ctx


## Há algo sólido (pedra, tronco de outra árvore, cerca...) entre o personagem e o recurso?
func _is_blocked(node: Node) -> bool:
	var from: Vector2 = _body_center()
	var to: Vector2 = node.call("get_interaction_point", from)
	if from.distance_to(to) < 1.0:
		return false
	var space: PhysicsDirectSpaceState2D = _player.get_world_2d().direct_space_state
	# 0.10.1: máscara 9 = mundo (1) + água funda (8): a água continua impedindo coletar do outro lado do rio
	var query := PhysicsRayQueryParameters2D.create(from, to, 9, _ray_exclusions(node))
	return not space.intersect_ray(query).is_empty()


## Corpos que o teste de caminho livre ignora: o próprio alvo e as paredes invisíveis do limite do mundo.
## As árvores da faixa de floresta ficam ATRÁS dessas paredes (o jogador não entra ali): as paredes continuam
## travando o movimento, mas não devem impedir de cortar uma árvore encostada nelas (0.5.1).
func _ray_exclusions(target: Node) -> Array[RID]:
	var rids: Array[RID] = [(target as CollisionObject2D).get_rid()]
	for wall in get_tree().get_nodes_in_group("world_bounds"):
		var body := wall as CollisionObject2D
		if body != null:
			rids.append(body.get_rid())
	return rids


# ---------------------------------------------------------------- coletar

## Chamado pelo botão COLETAR (ou pela tecla H). No máximo UM golpe por chamada.
## Retorna o resultado da verificação (HarvestRules.Check); -1 = ignorado (golpe em andamento ou intervalo).
func try_harvest() -> int:
	if _player == null or _player.input_locked:
		return -1   # 0.6: janela da bancada aberta
	if not _player.dead and (_pending or _cooldown > 0.0 or _player.harvesting or bool(_player.get("working"))):
		return -1   # um golpe de cada vez: toques durante o intervalo são ignorados em silêncio
	if not _player.dead and bool(_player.call("is_in_water")):
		_player.call("say", "Saia da água para coletar")   # 0.10.1: nadando não se coleta
		return -1
	var check: int = HarvestRules.evaluate(_context(true))
	if check != HarvestRules.Check.OK:
		_warn(check)
		return check
	var node: Node = interaction_target
	var tool_info: Dictionary = _equipped_tool()
	var aim: Vector2 = node.call("get_interaction_point", _body_center())
	_cooldown = harvest_interval
	_pending = true
	_token += 1
	_player.call("face_towards", aim)
	_player.call("play_harvest", int(tool_info["type"]))
	get_tree().create_timer(impact_delay).timeout.connect(_on_impact.bind(_token))
	return HarvestRules.Check.OK


## Momento do impacto: revalida tudo (o jogador pode ter trocado de ferramenta ou o inventário ter enchido).
func _on_impact(token: int) -> void:
	if token != _token or not _pending:
		return
	_pending = false
	if not has_target():
		return
	var check: int = HarvestRules.evaluate(_context(true))
	if check != HarvestRules.Check.OK:
		_warn(check)
		return
	var node: Node = interaction_target
	var tool_info: Dictionary = _equipped_tool()
	var power: int = HarvestRules.hit_power(int(node.call("get_required_tool")), int(tool_info["type"]), int(tool_info["power"]))
	if power < int(node.get("hp")):
		node.call("take_hit", power, _player.global_position)
		return
	var world_state := get_tree().get_first_node_in_group("world_state")
	if world_state == null or not Game.begin_inventory():
		Game.notice.emit("Coleta indisponível. Verifique o salvamento.", "warning")
		return
	var summary := Game.prepare_resource_rewards(str(node.call("get_resource_id")), node.call("get_reward_table") as Resource)
	var when := int(Time.get_unix_time_from_system())
	var fauna = _player.get("wildlife")
	var tied: Dictionary = fauna.detach_for_removal("tree",node.get("node_id")) if fauna != null else {}
	var done: bool = world_state.call("commit_exhaustion", node, when)
	if fauna != null:
		fauna.finish_removal(tied,done)
	if not done:
		Game.end_inventory(false)
		Game.notice.emit("Falha ao salvar. O último golpe foi cancelado.", "warning")
		return
	node.call("take_hit", power, _player.global_position)
	Game.end_inventory(true)
	Game.reward_granted.emit(summary)
	var drops: Array = summary.get("drops", [])
	var line: int = 0
	for drop in drops:
		var text: String = "+%d %s" % [int(drop["amount"]), str(drop["name"])]
		FloatingText.spawn(node.get_parent(), node.global_position + Vector2(0, -26 - line * 10), text, Color(0.75, 0.95, 0.7))
		line += 1


func _warn(check: int) -> void:
	var required: int = 0
	if has_target():
		required = int(interaction_target.call("get_required_tool"))
	var message: String = HarvestRules.message_for(check, required)
	if message == "":
		return
	_player.call("say", message)
	if check == HarvestRules.Check.INVENTORY_FULL:
		Game.notice.emit("Inventário cheio! Libere espaço para continuar.", "warning")
