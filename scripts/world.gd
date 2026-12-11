extends Node2D
## Monta o mapa a partir de map_data.gd (TileMapLayer + TileSet), cria limites, os slimes e liga os
## recursos coletáveis ao estado do mundo. Os recursos são: os 4 carvalhos e os 3 depósitos de pedra colocados
## em world.tscn e (0.5.1) as 85 árvores da floresta, que ainda são desenhadas pelo mapa de tiles e são
## convertidas em ResourceNodes assim que o mapa é montado (_convert_map_trees).
## 0.6: estruturas colocadas pelo jogador (bancada de trabalho): conferência do local, colocação com
## salvamento imediato, restauração a partir do arquivo do mundo e bloqueio na navegação dos slimes.

const MapData = preload("res://scripts/map_data.gd")
const MapTrees = preload("res://scripts/world/map_trees.gd")
const SLIME_SCENE: PackedScene = preload("res://scenes/slime.tscn")
const FloatingText = preload("res://scripts/floating_text.gd")
const WorldStateScript = preload("res://scripts/world/world_state.gd")
const ItemData = preload("res://scripts/data/item_data.gd")
const BuildingSystem = preload("res://scripts/building/building_system.gd")

## Faixa de floresta (em pixels) onde o jogador não entra.
const EDGE_MARGIN := 64.0
const WALL_THICKNESS := 64.0
const SELECT_RADIUS := 26.0
## Distância máxima (pixels) entre o jogador e o local onde a estrutura será colocada.
const PLACE_RANGE := 112.0
## Base sólida da estrutura em relação ao ponto de apoio (igual a Footprint em scenes/structures/workbench.tscn).
const PLACE_FOOTPRINT := Rect2(-16, -12, 32, 12)
## Folga mínima entre a estrutura e troncos/pedras/outras estruturas.
const PLACE_CLEARANCE := 6.0

@onready var ground: TileMapLayer = $Ground
@onready var objects: TileMapLayer = $Objects
@onready var canopy: TileMapLayer = $Canopy
@onready var entities: Node2D = $Entities
@onready var player: CharacterBody2D = $Entities/Player

## Identificador estável deste mundo (vai no arquivo do mundo). Não mude depois de lançar, senão o
## progresso dos recursos não é reconhecido. Um mundo futuro (outra seed, outro mapa) usa outro ID.
@export var world_id: String = "demo_world"

var _nav: AStarGrid2D
## 0.7: a grade de navegação dos inimigos passou a ter células de 16 px (meio tile). Assim uma parede, que fica
## na BORDA entre dois tiles, bloqueia só a faixa dela e não os dois tiles inteiros.
const NAV_CELL := 16
## Sistema de construção (0.7): pisos, paredes, portas, janelas, telhados, pilares, cercas.
var building: BuildingSystem
var floor_layer: Node2D
var roof_layer: Node2D
var _world_state: Node
## Células da grade de navegação marcadas como sólidas por causa de recursos (para poder desmarcar).
var _resource_cells: Dictionary = {}


func _ready() -> void:
	_fill_layer(ground, MapData.GROUND)
	_fill_layer(objects, MapData.OBJECTS)
	_fill_layer(canopy, MapData.CANOPY)
	_convert_map_trees()
	_build_bounds()
	_build_navigation()
	_create_building_layers()
	_setup_world_state()
	player.teleport_to(_cell_to_feet(MapData.PLAYER_SPAWN))
	player.set_camera_limits(Rect2i(0, 0, MapData.WIDTH * MapData.TILE_SIZE, MapData.HEIGHT * MapData.TILE_SIZE))
	for cell in MapData.SLIME_SPAWNS:
		_spawn_slime(cell)


func get_player() -> CharacterBody2D:
	return player


## Aviso do estado do mundo para a interface ("" = nada a avisar).
func get_world_notice() -> String:
	if _world_state == null:
		return ""
	return str(_world_state.get("load_notice"))


## Recurso coletável tocado (posição de mundo) ou null. Se vários se sobrepõem, vale o da frente.
## Recursos esgotados não são selecionáveis.
func resource_node_at(world_pos: Vector2) -> Node:
	var best: Node = null
	for n in get_tree().get_nodes_in_group("resource_nodes"):
		if not n.call("contains_point", world_pos):
			continue
		if best == null or n.global_position.y > best.global_position.y:
			best = n
	return best


## Retorna o inimigo vivo mais próximo do ponto tocado (posição de mundo) ou null.
func enemy_at(world_pos: Vector2) -> Node:
	var best: Node = null
	var best_dist := SELECT_RADIUS
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_dead:
			continue
		var center: Vector2 = e.global_position + Vector2(0, -10)
		var d: float = center.distance_to(world_pos)
		if d < best_dist:
			best_dist = d
			best = e
	return best


## Atualização 0.5.1: as árvores que eram só desenho do mapa (tiles de Objects + Canopy) viram recursos coletáveis.
## Ordem: 1) o mapa já foi montado; 2) remove SÓ os tiles das árvores que passaram na conferência; 3) cria as
## instâncias; 4) dá a cada uma o seu node_id fixo; 5) coloca na cena (Entities, que ordena por Y). Em seguida,
## _setup_world_state() faz: 6) iniciar o estado do mundo; 7) registrar os nós; 8) restaurar o que estava salvo;
## 9) atualizar a navegação. Árvore que não confere com TREE_PLACEMENTS NÃO é convertida e fica como estava.
func _convert_map_trees() -> void:
	var existing: Array = []
	var taken_ids: Dictionary = {}
	for n in get_tree().get_nodes_in_group("resource_nodes"):
		existing.append(n)
		var existing_id: String = str(n.get("node_id"))
		if existing_id != "":
			taken_ids[existing_id] = str(n.name)
	var result: Dictionary = MapTrees.plan(objects, canopy, taken_ids)
	var accepted: Array = result["accepted"]
	for p in accepted:
		var plan_entry: Dictionary = p
		var tree_cell: Vector2i = plan_entry["cell"]
		MapTrees.erase_tiles(objects, canopy, tree_cell)
	var created: Array = []
	for p in accepted:
		var node: Node2D = MapTrees.create_node(p)
		entities.add_child(node)
		created.append(node)
	var report: Dictionary = MapTrees.report(objects, canopy, result, accepted, created, existing)
	for line in report["lines"]:
		print(line)
	if not bool(report["ok"]):
		push_warning("Árvores do mapa: a conversão não foi completa (veja as linhas '[Árvores do mapa 0.5.1]' no log).")


## Cria o estado do mundo (arquivo separado do personagem) e apresenta cada recurso do mapa a ele.
func _setup_world_state() -> void:
	_world_state = WorldStateScript.new()
	_world_state.name = "WorldState"
	add_child(_world_state)
	_world_state.call("setup", world_id)
	for n in get_tree().get_nodes_in_group("resource_nodes"):
		_world_state.call("register_node", n)
		n.connect("became_exhausted", _on_resource_nav_changed)
		n.connect("restored", _on_resource_nav_changed)
	# 0.6: estruturas são restauradas depois dos recursos e antes da navegação.
	_restore_structures()
	# 0.7: peças de construção (grade, estados de portas/janelas, conexões, colisões) e só depois a navegação.
	building.setup(self, _world_state, entities, floor_layer, roof_layer)
	building.restore_from_world_state()
	_refresh_resource_navigation()


## 0.7: camada dos pisos (logo acima do chão e dos objetos do mapa, abaixo de tudo o que ordena por Y),
## camada dos telhados (acima de tudo) e o nó do sistema de construção.
func _create_building_layers() -> void:
	floor_layer = Node2D.new()
	floor_layer.name = "BuildFloors"
	add_child(floor_layer)
	move_child(floor_layer, objects.get_index() + 1)
	roof_layer = Node2D.new()
	roof_layer.name = "BuildRoofs"
	roof_layer.z_index = 20
	add_child(roof_layer)
	building = BuildingSystem.new()
	building.name = "Building"
	add_child(building)


func get_building() -> BuildingSystem:
	return building


## Atualiza os obstáculos da navegação (recursos, bancadas e construções). Chamado depois de cada mudança.
func refresh_navigation() -> void:
	_refresh_resource_navigation()


## true se o tile tem obstáculo sólido do mapa (ou é a faixa da borda).
func is_tile_blocked(cell: Vector2i) -> bool:
	return _is_cell_solid(cell)


func _on_resource_nav_changed(_node: Node) -> void:
	_refresh_resource_navigation()


## Recursos em pé e estruturas (0.6) bloqueiam a grade dos inimigos; árvore cortada (sem colisão) libera as células.
func _refresh_resource_navigation() -> void:
	if _nav == null:
		return
	for cell in _resource_cells.keys():
		var old_cell: Vector2i = cell
		_nav.set_point_solid(old_cell, _nav_base_solid(old_cell))
	_resource_cells.clear()
	var blockers: Array = get_tree().get_nodes_in_group("resource_nodes")
	blockers.append_array(get_tree().get_nodes_in_group("structures"))
	blockers.append_array(get_tree().get_nodes_in_group("building_pieces"))
	for n in blockers:
		if n.is_queued_for_deletion():
			continue
		var rect: Rect2 = n.call("get_blocking_rect")
		if rect.size == Vector2.ZERO:
			continue
		var first: Vector2i = _world_to_nav(rect.position)
		var last: Vector2i = _world_to_nav(rect.end - Vector2(0.01, 0.01))
		for cx in range(first.x, last.x + 1):
			for cy in range(first.y, last.y + 1):
				var c := Vector2i(cx, cy)
				if _nav.is_in_boundsv(c):
					_nav.set_point_solid(c, true)
					_resource_cells[c] = true


# ---------------------------------------------------------------- estruturas colocadas (0.6)

## Recria as estruturas salvas no arquivo do mundo. Tipo desconhecido fica preservado no arquivo (não aparece).
func _restore_structures() -> void:
	var saved: Dictionary = _world_state.call("get_structures")
	var restored: int = 0
	for key in saved.keys():
		var id: String = str(key)
		var rec: Dictionary = saved[key]
		if str(rec.get("type", "")) == BuildingSystem.RECORD_TYPE:
			continue   # 0.7: peças de construção são restauradas pelo BuildingSystem
		var def: ItemData = Game.items.get_placeable(str(rec.get("type", "")))
		if def == null:
			push_warning("Mundo: estrutura de tipo desconhecido preservada no arquivo: %s (%s)" % [id, str(rec.get("type", ""))])
			continue
		var pos: Vector2 = Vector2(float(rec.get("x", 0)), float(rec.get("y", 0)))
		if _spawn_structure(def, id, pos, int(rec.get("placed_at", 0))) != null:
			restored += 1
	if restored > 0:
		print("[Mundo 0.6] Estruturas restauradas: %d" % restored)


func _spawn_structure(def: ItemData, id: String, pos: Vector2, placed_at: int) -> Node2D:
	var node := def.placeable_scene.instantiate() as Node2D
	if node == null:
		push_error("Mundo: a cena da estrutura '%s' não é um Node2D." % def.placeable_type)
		return null
	node.name = "Structure_" + id
	node.set("structure_id", id)
	node.set("item_id", def.item_id)
	node.set("placed_at", placed_at)
	node.position = pos
	entities.add_child(node)
	return node


## Estrutura tocada (posição de mundo) ou null. Se várias se sobrepõem, vale a da frente.
func structure_at(world_pos: Vector2) -> Node:
	var best: Node = null
	for s in get_tree().get_nodes_in_group("structures"):
		if s.is_queued_for_deletion() or not s.call("contains_point", world_pos):
			continue
		if best == null or s.global_position.y > best.global_position.y:
			best = s
	return best


## Ponto de apoio (base) da estrutura para um toque em world_pos: centro da célula, base no pé da célula.
func snap_structure_position(world_pos: Vector2) -> Vector2:
	return _cell_to_feet(_world_to_cell(world_pos))


## Confere se o item pode ser colocado no local tocado. Não muda nada.
## Retorna {"ok": bool, "reason": String, "position": Vector2 (já alinhada à grade), "cell": Vector2i}.
func check_placement(item_id: String, world_pos: Vector2) -> Dictionary:
	var cell: Vector2i = _world_to_cell(world_pos)
	var pos: Vector2 = _cell_to_feet(cell)
	var result: Dictionary = {"ok": false, "reason": "", "position": pos, "cell": cell}
	var def: ItemData = Game.items.get_item(item_id)
	if def == null or not def.is_placeable():
		result["reason"] = "Este item não pode ser colocado."
		return result
	if cell.x < 2 or cell.y < 2 or cell.x >= MapData.WIDTH - 2 or cell.y >= MapData.HEIGHT - 2:
		result["reason"] = "Fora da área do mapa."
		return result
	var fp: Rect2 = def.placeable_footprint
	var foot := Rect2(pos + fp.position, fp.size)
	var ta: Vector2i = _world_to_cell(foot.position)
	var tb: Vector2i = _world_to_cell(foot.end - Vector2(0.01, 0.01))
	for tx in range(ta.x, tb.x + 1):
		for ty in range(ta.y, tb.y + 1):
			var tc := Vector2i(tx, ty)
			if tc.x < 2 or tc.y < 2 or tc.x >= MapData.WIDTH - 2 or tc.y >= MapData.HEIGHT - 2:
				result["reason"] = "Fora da área do mapa."
				return result
			if objects.get_cell_source_id(tc) != -1 or _is_cell_solid(tc):
				result["reason"] = "Há um obstáculo aqui."
				return result
	# 0.7: paredes, pilares e outras construções sólidas
	for bp in get_tree().get_nodes_in_group("building_pieces"):
		var br: Rect2 = bp.call("get_footprint_rect")
		if br.size != Vector2.ZERO and br.grow(2.0).intersects(foot):
			result["reason"] = "Há uma construção aqui."
			return result
	for n in get_tree().get_nodes_in_group("resource_nodes"):
		var r: Rect2 = n.call("get_footprint_rect")
		if r.size != Vector2.ZERO and r.grow(PLACE_CLEARANCE).intersects(foot):
			result["reason"] = "Muito perto de uma árvore ou pedra."
			return result
	for s in get_tree().get_nodes_in_group("structures"):
		if s.is_queued_for_deletion():
			continue
		var sr: Rect2 = s.call("get_blocking_rect")
		if sr.grow(PLACE_CLEARANCE).intersects(foot):
			result["reason"] = "Já existe uma estrutura aqui."
			return result
	var player_rect := Rect2(player.global_position - Vector2(8, 7), Vector2(16, 9))
	if player_rect.intersects(foot.grow(2.0)):
		result["reason"] = "Saia do local para colocar."
		return result
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_dead:
			continue
		var enemy_rect := Rect2(e.global_position - Vector2(11, 8), Vector2(22, 10))
		if enemy_rect.intersects(foot.grow(2.0)):
			result["reason"] = "Um inimigo está no caminho."
			return result
	if player.global_position.distance_to(pos) > PLACE_RANGE:
		result["reason"] = "Longe demais. Aproxime-se do local."
		return result
	if not _reachable_after_blocking(foot):
		result["reason"] = "O local ficaria sem acesso."
		return result
	result["ok"] = true
	return result


## Com o(s) tile(s) da base ocupado(s), o jogador ainda chega a pelo menos um dos lados? (0.7: em células de 16 px,
## bloqueando os tiles inteiros, como antes.)
func _reachable_after_blocking(foot: Rect2) -> bool:
	if _nav == null:
		return true
	var start: Vector2i = _nearest_free_cell(_world_to_nav(player.global_position))
	if start.x < 0:
		return true   # jogador num lugar estranho (preso): não bloqueia por isso
	var tiles: Array = []
	var a: Vector2i = _world_to_cell(foot.position)
	var b: Vector2i = _world_to_cell(foot.end - Vector2(0.01, 0.01))
	for tx in range(a.x, b.x + 1):
		for ty in range(a.y, b.y + 1):
			tiles.append(Vector2i(tx, ty))
	var blocked: Dictionary = {}
	for t in tiles:
		var tile: Vector2i = t
		for k in 4:
			blocked[Vector2i(tile.x * 2 + (k % 2), tile.y * 2 + int(k / 2))] = true
	var player_tile: Vector2i = _world_to_cell(player.global_position)
	for t in tiles:
		var tile2: Vector2i = t
		if absi(player_tile.x - tile2.x) + absi(player_tile.y - tile2.y) <= 1:
			return true   # o jogador já está encostado no local
	var saved: Dictionary = {}
	for nc in blocked.keys():
		if _nav.is_in_boundsv(nc):
			saved[nc] = _nav.is_point_solid(nc)
			_nav.set_point_solid(nc, true)
	var ok: bool = false
	for nc in blocked.keys():
		var c: Vector2i = nc
		for d in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
			var side: Vector2i = c + d
			if blocked.has(side) or not _nav.is_in_boundsv(side) or _nav.is_point_solid(side):
				continue
			if side == start or not _nav.get_id_path(start, side).is_empty():
				ok = true
				break
		if ok:
			break
	for nc in saved.keys():
		_nav.set_point_solid(nc, saved[nc])
	return ok


## 0.7: depois de bloquear `rect`, o jogador ainda tem espaço (pelo menos `min_cells` células de 16 px alcançáveis)?
## Portas contam como passagem (dá para abrir). `ignore_rect`: base de uma peça que está sendo movida.
func player_keeps_space(rect: Rect2, min_cells: int, door_rects: Array, ignore_rect: Rect2) -> bool:
	if _nav == null:
		return true
	var free_override: Dictionary = {}
	for r in door_rects:
		_mark_rect(r, free_override)
	_mark_rect(ignore_rect, free_override)
	var extra: Dictionary = {}
	_mark_rect(rect, extra)
	var start: Vector2i = _world_to_nav(player.global_position)
	var queue: Array = [start]
	var seen: Dictionary = {start: true}
	var head: int = 0
	while head < queue.size():
		var c: Vector2i = queue[head]
		head += 1
		if queue.size() >= min_cells:
			return true
		for d in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if seen.has(n) or not _nav.is_in_boundsv(n) or extra.has(n):
				continue
			if _nav.is_point_solid(n) and not free_override.has(n):
				continue
			seen[n] = true
			queue.append(n)
	return queue.size() >= min_cells


func _mark_rect(r: Variant, into: Dictionary) -> void:
	if typeof(r) != TYPE_RECT2:
		return
	var rect: Rect2 = r
	if rect.size == Vector2.ZERO:
		return
	var a: Vector2i = _world_to_nav(rect.position)
	var b: Vector2i = _world_to_nav(rect.end - Vector2(0.01, 0.01))
	for x in range(a.x, b.x + 1):
		for y in range(a.y, b.y + 1):
			into[Vector2i(x, y)] = true


## Coloca a estrutura de um item do inventário. Ordem (sem duplicar e sem perder o item):
## 1) confere o local e o item; 2) cria a estrutura e registra no estado do mundo; 3) grava o mundo;
## 4) só então consome 1 item do inventário e grava o personagem; 5) atualiza a navegação.
## Se a gravação do mundo falhar, a estrutura é desfeita e o item continua no inventário.
## Retorna {"ok": bool, "reason": String}.
func place_structure(item_id: String, world_pos: Vector2) -> Dictionary:
	var check: Dictionary = check_placement(item_id, world_pos)
	if not bool(check["ok"]):
		return {"ok": false, "reason": str(check["reason"])}
	if Game.inventory.get_count(item_id) < 1:
		return {"ok": false, "reason": "Você não tem este item no inventário."}
	var def: ItemData = Game.items.get_item(item_id)
	var id: String = str(_world_state.call("new_structure_id", def.placeable_type))
	var node: Node2D = _spawn_structure(def, id, check["position"], int(Time.get_unix_time_from_system()))
	if node == null:
		return {"ok": false, "reason": "Não foi possível criar a estrutura."}
	_world_state.call("add_structure", id, node.call("to_record"))
	if not bool(_world_state.call("save_now")):
		_undo_structure(node, id)
		return {"ok": false, "reason": "Não foi possível salvar o mundo. A estrutura não foi colocada."}
	if not Game.consume_placed_item(item_id):
		_undo_structure(node, id)
		_world_state.call("save_now")
		return {"ok": false, "reason": "O item não está mais no inventário."}
	_refresh_resource_navigation()
	return {"ok": true, "reason": ""}


func _undo_structure(node: Node, id: String) -> void:
	_world_state.call("remove_structure", id)
	if is_instance_valid(node):
		entities.remove_child(node)
		node.queue_free()


func _fill_layer(layer: TileMapLayer, data: Array) -> void:
	if not layer.get_used_cells().is_empty():
		return   # mapa já pintado no editor: não sobrescreve
	var i := 0
	while i + 3 < data.size():
		layer.set_cell(Vector2i(data[i], data[i + 1]), MapData.SOURCE_ID, Vector2i(data[i + 2], data[i + 3]))
		i += 4


func _cell_to_feet(cell: Vector2i) -> Vector2:
	return Vector2(cell.x * MapData.TILE_SIZE + 16, cell.y * MapData.TILE_SIZE + 24)


func _spawn_slime(cell: Vector2i) -> void:
	var slime := SLIME_SCENE.instantiate()
	slime.world = self                  # permite ao slime pedir caminhos (find_path)
	slime.connect("died", _on_enemy_died)
	entities.add_child(slime)
	slime.set_home(_cell_to_feet(cell))


## Recompensas de morte: XP e loot, uma vez por vida do inimigo (claim_reward controla isso).
func _on_enemy_died(enemy: Node) -> void:
	if not enemy.claim_reward():
		return
	var enemy_id: String = enemy.enemy_id
	var table: Resource = enemy.loot_table
	var summary: Dictionary = Game.grant_enemy_rewards(enemy_id, table)
	var xp: int = int(summary.get("xp", 0))
	if xp > 0:
		var enemy_pos: Vector2 = enemy.global_position
		FloatingText.spawn(entities, enemy_pos + Vector2(0, -40), "+%d XP" % xp, Color(0.62, 0.78, 1.0))


func _build_bounds() -> void:
	var body := StaticBody2D.new()
	body.name = "Bounds"
	body.collision_layer = 1
	body.collision_mask = 0
	# O coletor ignora estas paredes no teste de caminho livre (as árvores da borda ficam atrás delas).
	body.add_to_group("world_bounds")
	add_child(body)
	var full := Vector2(MapData.WIDTH * MapData.TILE_SIZE, MapData.HEIGHT * MapData.TILE_SIZE)
	var inner := Rect2(Vector2(EDGE_MARGIN, EDGE_MARGIN), full - Vector2(EDGE_MARGIN, EDGE_MARGIN) * 2.0)
	var t := WALL_THICKNESS
	var walls: Array[Rect2] = [
		Rect2(inner.position.x - t, inner.position.y - t, inner.size.x + t * 2.0, t),
		Rect2(inner.position.x - t, inner.end.y, inner.size.x + t * 2.0, t),
		Rect2(inner.position.x - t, inner.position.y, t, inner.size.y),
		Rect2(inner.end.x, inner.position.y, t, inner.size.y),
	]
	for wall in walls:
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = wall.size
		shape.shape = rect
		shape.position = wall.get_center()
		body.add_child(shape)


# ---------------------------------------------------------------- navegação (A* em grade)

## Grade de navegação: células com tiles que têm colisão (e a faixa de floresta da borda) são sólidas.
func _build_navigation() -> void:
	_nav = AStarGrid2D.new()
	_nav.region = Rect2i(0, 0, MapData.WIDTH * 2, MapData.HEIGHT * 2)
	_nav.cell_size = Vector2(NAV_CELL, NAV_CELL)
	_nav.offset = Vector2(NAV_CELL, NAV_CELL) * 0.5
	_nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_nav.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_nav.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_nav.update()
	for x in MapData.WIDTH * 2:
		for y in MapData.HEIGHT * 2:
			var cell := Vector2i(x, y)
			if _nav_base_solid(cell):
				_nav.set_point_solid(cell, true)


## Célula de navegação (16 px) sólida por causa do mapa: o tile de 32 px que a contém é sólido.
func _nav_base_solid(nav_cell: Vector2i) -> bool:
	return _is_cell_solid(Vector2i(floori(nav_cell.x / 2.0), floori(nav_cell.y / 2.0)))


func _world_to_nav(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / NAV_CELL), floori(p.y / NAV_CELL))


func _is_cell_solid(cell: Vector2i) -> bool:
	if cell.x < 2 or cell.y < 2 or cell.x >= MapData.WIDTH - 2 or cell.y >= MapData.HEIGHT - 2:
		return true
	var data: TileData = objects.get_cell_tile_data(cell)
	if data == null:
		return false
	return data.get_collision_polygons_count(0) > 0


## Caminho (lista de pontos de mundo) entre duas posições, desviando de obstáculos sólidos.
## Retorna uma lista vazia se não houver caminho.
func find_path(from_world: Vector2, to_world: Vector2) -> PackedVector2Array:
	if _nav == null:
		return PackedVector2Array()
	var from_cell: Vector2i = _nearest_free_cell(_world_to_nav(from_world))
	var to_cell: Vector2i = _nearest_free_cell(_world_to_nav(to_world))
	if from_cell.x < 0 or to_cell.x < 0:
		return PackedVector2Array()
	return _nav.get_point_path(from_cell, to_cell)


func _world_to_cell(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / MapData.TILE_SIZE), floori(p.y / MapData.TILE_SIZE))


## Célula de NAVEGAÇÃO livre mais próxima (raio de até 4 células de 16 px).
func _nearest_free_cell(cell: Vector2i) -> Vector2i:
	for radius in 5:
		for dx in range(-radius, radius + 1):
			for dy in range(-radius, radius + 1):
				if maxi(absi(dx), absi(dy)) != radius:
					continue
				var c := Vector2i(cell.x + dx, cell.y + dy)
				if _nav.is_in_boundsv(c) and not _nav.is_point_solid(c):
					return c
	return Vector2i(-1, -1)
