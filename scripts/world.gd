extends Node2D
## Mundo do jogo.
##
## 0.8.0 (World & Environment): um mundo grande (regiões, biomas, rios, lagos e cavernas), descrito por imagens +
## arquivos de dados (data/world/) e montado em CHUNKS que carregam e descarregam conforme o jogador anda
## (chunk_manager.gd). As cavernas são mapas separados, montados em faixas distantes do espaço do jogo (só um mapa
## fica carregado por vez).
##
## 0.9.0 (Complete World Redesign): o mapa de teste da 0.7.1 SAIU do jogo (camadas de tiles, árvores convertidas,
## recursos fixos da cena, obstáculos e slimes nas posições antigas). O mundo é só o que está em data/world/.
## O jogador começa no local da queda do avião (marcador SPAWN do mapa); os slimes nascem nos marcadores
## ENEMY_SPAWN; os lugares grandes (o avião) são LANDMARKs montados quando o mapa é montado.
##
## Continua igual: estruturas (0.6) e peças de construção (0.7), a interface pública usada pelo resto do jogo
## (get_player, resource_node_at, enemy_at, structure_at, check_placement, place_structure, find_path,
## is_tile_blocked, player_keeps_space, refresh_navigation...).

const SLIME_SCENE: PackedScene = preload("res://scenes/slime.tscn")
const FloatingText = preload("res://scripts/floating_text.gd")
const WorldStateScript = preload("res://scripts/world/world_state.gd")
const ItemData = preload("res://scripts/data/item_data.gd")
const BuildingSystem = preload("res://scripts/building/building_system.gd")
const WorldConfig = preload("res://scripts/world/data/world_config.gd")
const MapDefinition = preload("res://scripts/world/data/map_definition.gd")
const WorldMarker = preload("res://scripts/world/data/world_marker.gd")
const MapSource = preload("res://scripts/world/map_source.gd")
const TerrainTileset = preload("res://scripts/world/terrain_tileset.gd")
const ChunkManager = preload("res://scripts/world/chunk_manager.gd")
const WorldNavigation = preload("res://scripts/world/world_navigation.gd")
const WorldLink = preload("res://scripts/world/world_link.gd")
const WorldDebugOverlay = preload("res://scripts/world/debug/world_debug_overlay.gd")
const DEFAULT_CONFIG_PATH := "res://data/world/world_config.tres"
const DECOR_TEXTURE: Texture2D = preload("res://assets/tilesets/medieval_tileset.png")
const LandmarkNode = preload("res://scripts/world/landmark.gd")
const TILE := 32

const WALL_THICKNESS := 64.0
const SELECT_RADIUS := 26.0
## Distância máxima (pixels) entre o jogador e o local onde a estrutura será colocada.
const PLACE_RANGE := 112.0
## Base sólida da estrutura em relação ao ponto de apoio (igual a Footprint em scenes/structures/workbench.tscn).
const PLACE_FOOTPRINT := Rect2(-16, -12, 32, 12)
## Folga mínima entre a estrutura e troncos/pedras/outras estruturas.
const PLACE_CLEARANCE := 6.0
## Tiles de borda do mapa onde não se constrói (igual à margem da 0.7.1).
const BUILD_EDGE := 2

@onready var entities: Node2D = $Entities
@onready var player: CharacterBody2D = $Entities/Player

## Identificador estável deste mundo (vai no arquivo do mundo). Não mude depois de lançar, senão o
## progresso dos recursos não é reconhecido. Um mundo futuro (outra seed, outro mapa) usa outro ID.
@export var world_id: String = "demo_world"
## 0.8.0: configuração do mundo (mapas, terrenos, biomas, chunks). Vazio = data/world/world_config.tres.
@export var world_config: Resource

## 0.7: a grade de navegação dos inimigos tem células de 16 px (meio tile). 0.8.0: cobre uma janela em volta do jogador.
const NAV_CELL := 16
## Resposta "nenhuma célula livre" de _nearest_free_cell.
const NO_CELL := Vector2i(1 << 30, 1 << 30)
var _nav: AStarGrid2D
var navigation: WorldNavigation
## Sistema de construção (0.7): pisos, paredes, portas, janelas, telhados, pilares, cercas.
var building: BuildingSystem
var floor_layer: Node2D
var roof_layer: Node2D
var _world_state: Node

## 0.8.0
var config: WorldConfig
var current_map: MapSource
var chunks: ChunkManager
var terrain_tiles: TerrainTileset
var terrain_root: Node2D
var debug_overlay: Node
var _sources: Dictionary = {}          # map_id -> MapSource
var _landmark_nodes: Array = []        # 0.9.0: partes dos lugares grandes (avião) do mapa atual
var _bounds: StaticBody2D
var _ambient: CanvasModulate
var _fade_layer: CanvasLayer
var _fade_rect: ColorRect
var _traveling: bool = false
var _map_times := {}
var _map_setup_us := 0
var _config_us := 0
var _travel_count := 0
var _faded_canopies: Dictionary = {}
var _canopy_timer: float = 0.0
var _location_timer: float = 0.0
var _autosave_timer: float = 0.0
var _player_extra: Dictionary = {}
var _nav_dirty: bool = false


var wildlife
var save_ready := false


func _enter_tree() -> void:
	save_ready = Game.select_world(world_id)
	if not save_ready:
		get_tree().paused = true
		set_process(false)


func _ready() -> void:
	if not save_ready or Game.session == null or Game.session.blocked != "" or Game.session.world_id != world_id:
		return
	var started := Time.get_ticks_usec()
	var cfg: Resource = world_config if world_config != null else load(DEFAULT_CONFIG_PATH)
	config = cfg as WorldConfig
	_config_us = Time.get_ticks_usec()-started
	if config == null:
		_block_map("Configuração de mundo indisponível.")
		return
	# 1) mundo: mapas, terrenos, chunks (0.9.0: não existe mais o mapa de teste da 0.7.1)
	var problem := _setup_world_maps()
	if not problem.is_empty():
		_block_map(problem)
		return
	_create_building_layers()
	# 2) estado salvo: estruturas, construções (os recursos do mundo são registrados pelos chunks)
	_setup_world_state()
	if Game.session.blocked != "":
		return
	# 3) onde o jogador começa (posição salva ou ponto inicial: o local da queda do avião)
	var start: Dictionary = _start_location()
	if start.is_empty():
		_block_map("O mapa salvo está indisponível.")
		return
	player.call("set_water_probe", self)   # 0.10.1: a natação consulta a profundidade da água pelo mundo
	_enter_map(str(start["map_id"]), start["pos"])
	_spawn_map_enemies()
	chunks.refresh_globals()
	wildlife = preload("res://scripts/wildlife/wildlife.gd").new()
	wildlife.name = "Wildlife"
	add_child(wildlife)
	wildlife.setup(self)
	player.set("wildlife",wildlife)
	_setup_debug_overlay()


func get_player() -> CharacterBody2D:
	return player


## Aviso do estado do mundo para a interface ("" = nada a avisar).
func get_world_notice() -> String:
	if _world_state == null:
		return ""
	return str(_world_state.get("load_notice"))


## 0.9.0: aviso informativo quando um save antigo acabou de ser levado para o mundo novo ("" = nada).
func get_migration_notice() -> String:
	if _world_state == null:
		return ""
	return str(_world_state.get("migration_notice"))


## 0.8.0: estado do mundo (para testes e depuração).
func get_world_state() -> Node:
	return _world_state


func get_chunk_manager() -> ChunkManager:
	return chunks


func current_map_id() -> String:
	return current_map.map_id if current_map != null else ""


func get_map_source(map_id: String) -> MapSource:
	return _sources.get(map_id)


## Recurso coletável tocado (posição de mundo) ou null. Se vários se sobrepõem, vale o da frente.
## Recursos esgotados não são selecionáveis.
func resource_node_at(world_pos: Vector2) -> Node:
	var best: Node = null
	for n in chunks.nodes_near(Rect2(world_pos - Vector2(96, 32), Vector2(192, 128))):
		if not n.is_in_group("resource_nodes") or not (n as Node2D).is_visible_in_tree():
			continue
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
		if e.is_dead or not (e as Node2D).is_visible_in_tree():
			continue
		var center: Vector2 = e.global_position + Vector2(0, -10)
		var d: float = center.distance_to(world_pos)
		if d < best_dist:
			best_dist = d
			best = e
	return best


## 0.8.0: passagem (entrada/saída de caverna) tocada, ou null.
func link_at(world_pos: Vector2) -> Node:
	# 0.10.0: as bocas novas das cavernas são mais altas (área de toque até ~110 px acima do ponto da passagem)
	for n in chunks.nodes_near(Rect2(world_pos - Vector2(128, 32), Vector2(256, 160))):
		if n is WorldLink and n.call("contains_point", world_pos):
			return n
	return null


## A tela de proteção de main.gd funciona mesmo antes de o mundo ser montado.
func _block_map(reason: String) -> void:
	save_ready = false
	Game.session.blocked = reason + " Partida preservada. Confira os arquivos do jogo."
	get_tree().paused = true
	set_process(false)
	push_error(Game.session.blocked)


## Diagnóstico sob demanda. Os tempos de chegada abrangem somente a última montagem.
func map_metrics() -> Dictionary:
	var result := _map_times.duplicate()
	var pixels := 0
	for s in _sources.values():
		pixels += s.pixel_bytes()
	result.merge({"maps":_sources.size(), "pixel_bytes":pixels, "setup_us":_map_setup_us,
		"config_us":_config_us, "travels":_travel_count})
	return result


func _setup_world_maps() -> String:
	var started := Time.get_ticks_usec()
	for m in config.maps:
		var def := m as MapDefinition
		if def == null or def.map_id.is_empty() or _sources.has(def.map_id):
			return "Definição de mapa ausente ou repetida."
		var src := MapSource.new()
		if not src.setup(def, config.terrains, config.biomes):
			return "Dados inválidos no mapa %s." % def.map_id
		for other in _sources.values():
			if src.bounds_tiles.intersects(other.bounds_tiles):
				return "Limites de mapas sobrepostos."
		_sources[def.map_id] = src
	if not _sources.has(config.start_map_id):
		return "Mapa inicial ausente."
	_map_setup_us = Time.get_ticks_usec()-started
	var decor_tiles: Dictionary = {}
	for b in config.biomes:
		if b.get("decor_texture") != null:
			continue   # 0.10.0: bioma com imagem própria de decoração (o TerrainTileset monta a fonte dele)
		for t in b.get("decor_tiles"):
			decor_tiles[t] = true
	terrain_tiles = TerrainTileset.new()
	terrain_tiles.build(config.terrains, DECOR_TEXTURE, decor_tiles.keys(), config.biomes)
	for p in terrain_tiles.problems:
		push_warning("Terrenos 0.8.0: " + str(p))
	# camada dos terrenos: a primeira do mundo (tudo o resto é desenhado por cima)
	terrain_root = Node2D.new()
	terrain_root.name = "Terrain"
	add_child(terrain_root)
	move_child(terrain_root, 0)
	_ambient = CanvasModulate.new()
	_ambient.name = "Ambient"
	add_child(_ambient)
	_fade_layer = CanvasLayer.new()
	_fade_layer.name = "MapFade"
	_fade_layer.layer = 90
	add_child(_fade_layer)
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0, 0, 0, 0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_layer.add_child(_fade_rect)
	navigation = WorldNavigation.new()
	_nav = navigation.astar
	chunks = ChunkManager.new()
	chunks.name = "Chunks"
	add_child(chunks)
	return ""


func _setup_debug_overlay() -> void:
	debug_overlay = WorldDebugOverlay.new()
	debug_overlay.name = "WorldDebug"
	add_child(debug_overlay)
	debug_overlay.call("setup", self, config.debug_overlay_on_start)


## Cria o estado do mundo (arquivo separado do personagem). Os recursos do mundo se registram pelos chunks.
func _setup_world_state() -> void:
	_world_state = WorldStateScript.new()
	_world_state.name = "WorldState"
	add_child(_world_state)
	_world_state.call("setup", world_id, _migration_config(), Game.session)
	if Game.session.blocked != "":
		return
	_world_state.connect("before_save", _on_before_world_save)
	chunks.setup(config, terrain_tiles, terrain_root, entities, _world_state, _on_resource_nav_changed)
	building.setup(self, _world_state, entities, floor_layer, roof_layer)
	chunks.buildings = building.stream
	building.restore_from_world_state()


## O formato histórico das construções usa posições globais, também nos mapas deslocados.
func structure_map(pos: Vector2) -> String:
	for id in _sources:
		if _sources[id].bounds_px().has_point(pos):
			return id
	return config.start_map_id


## 0.9.0: o que a migração de um save antigo (versões 1 a 3) faz: a superfície (mapa inicial) é arquivada, porque a
## geografia é nova; as cavernas, que não mudaram por dentro, ficam (estruturas dentro delas continuam).
func _migration_config() -> Dictionary:
	var keep: Array = []
	for id in _sources.keys():
		if str(id) != config.start_map_id:
			keep.append((_sources[id] as MapSource).bounds_px())
	return {"archive_maps": [config.start_map_id], "keep_rects": keep}


## 0.7: camada dos pisos (logo acima do chão, abaixo de tudo o que ordena por Y),
## camada dos telhados (acima de tudo) e o nó do sistema de construção.
func _create_building_layers() -> void:
	floor_layer = Node2D.new()
	floor_layer.name = "BuildFloors"
	add_child(floor_layer)
	move_child(floor_layer, terrain_root.get_index() + 1)
	roof_layer = Node2D.new()
	roof_layer.name = "BuildRoofs"
	roof_layer.z_index = 20
	add_child(roof_layer)
	building = BuildingSystem.new()
	building.name = "Building"
	add_child(building)


func get_building() -> BuildingSystem:
	return building


# ---------------------------------------------------------------- mapas, chunks e viagem (0.8.0)

## Posição inicial: a salva (se o mapa existe e o lugar é andável) ou o ponto inicial do mapa de início.
func _start_location() -> Dictionary:
	var loc: Dictionary = _world_state.call("get_player_location")
	var map_id: String = str(loc.get("map_id", ""))
	if map_id != "" and not _sources.has(map_id):
		return {}
	if map_id != "":
		var pos := Vector2(float(loc.get("x", 0.0)), float(loc.get("y", 0.0)))
		var src: MapSource = _sources[map_id]
		var tile: Vector2i = _world_to_cell(pos)
		if src.contains_tile(tile) and src.is_tile_blocked(tile) and not src.is_tile_swimmable(tile):
			# 0.10.0: o lugar salvo ficou bloqueado (ex.: a arte nova de um lugar grande ocupa o tile): o jogador fica
			# no tile livre mais perto, em vez de voltar ao início do mapa
			var free: Vector2i = _nearest_unblocked_tile(src, tile, 8)
			if free != NO_CELL:
				push_warning("Mundo: posição salva bloqueada (%s em %s). O jogador vai para o tile livre mais perto %s." % [pos, map_id, free])
				pos = _cell_to_feet(free)
				tile = free
		# 0.10.1: salvo nadando (água funda) também vale: o jogador volta já nadando (o estado de natação não é salvo)
		if src.contains_tile(tile) and (not src.is_tile_blocked(tile) or src.is_tile_swimmable(tile)):
			for k in ["return_map", "return_x", "return_y"]:
				if loc.has(k):
					_player_extra[k] = loc[k]
			return {"map_id": map_id, "pos": pos}
		push_warning("Mundo: posição salva inválida (%s em %s). O jogador volta ao início." % [pos, map_id])
	var start_id: String = config.start_map_id
	var start_src: MapSource = _sources[start_id]
	return {"map_id": start_id, "pos": _cell_to_feet(start_src.spawn_tile_world())}


## 0.10.0: tile não bloqueado mais perto (anéis até `max_radius` tiles), só pelos dados do mapa. NO_CELL se não houver.
func _nearest_unblocked_tile(src: MapSource, tile: Vector2i, max_radius: int) -> Vector2i:
	for radius in range(1, max_radius + 1):
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if maxi(absi(dx), absi(dy)) != radius:
					continue
				var c := Vector2i(tile.x + dx, tile.y + dy)
				if src.contains_tile(c) and not src.is_tile_blocked(c):
					return c
	return NO_CELL


## Monta o mapa `map_id` com o jogador em `pos` (pixels). Descarrega o mapa anterior.
func _enter_map(map_id: String, pos: Vector2) -> void:
	var src: MapSource = _sources[map_id]
	_clear_canopy_fade()
	current_map = src
	var started := Time.get_ticks_usec()
	chunks.set_map(src)
	_map_times.switch_us = Time.get_ticks_usec()-started
	_build_landmarks(src)
	_rebuild_bounds()
	player.set_camera_limits(Rect2i(src.bounds_px()))
	_ambient.color = src.def.ambient_color
	player.teleport_to(pos)
	player.call("set_spawn_point", _cell_to_feet(src.spawn_tile_world()))
	var cam: Camera2D = player.get("camera")
	if cam != null:
		cam.reset_smoothing()
	started = Time.get_ticks_usec()
	chunks.load_area_now(_view_rect_at(pos), pos)
	if wildlife != null:
		wildlife.enter()
	_map_times.chunks_us = Time.get_ticks_usec()-started
	_recenter_navigation(true)
	_save_player_location(true)


## 0.9.0: monta os lugares grandes (LANDMARK) do mapa e desmonta os do mapa anterior.
func _build_landmarks(src: MapSource) -> void:
	for lm in _landmark_nodes:
		lm.clear()
	_landmark_nodes.clear()
	for m in src.markers_of_kind(WorldMarker.Kind.LANDMARK):
		var mk: WorldMarker = m
		if mk.landmark == null:
			push_warning("Mundo: marcador LANDMARK '%s' sem dados (landmark)." % mk.marker_id)
			continue
		var lm := LandmarkNode.new()
		lm.build(mk.landmark, Vector2(src.marker_world_tile(mk) * TILE), entities, floor_layer)
		_landmark_nodes.append(lm)


## 0.9.0: partes montadas dos lugares grandes do mapa atual (para testes e depuração).
func get_landmark_parts() -> Array:
	var out: Array = []
	for lm in _landmark_nodes:
		out.append_array(lm.nodes)
	return out


func _view_rect() -> Rect2:
	var cam: Camera2D = player.get("camera")
	if cam == null or not cam.is_inside_tree():
		return _view_rect_at(player.global_position)
	var size: Vector2 = get_viewport().get_visible_rect().size / cam.zoom
	return Rect2(cam.get_screen_center_position() - size * 0.5, size)


func _view_rect_at(pos: Vector2) -> Rect2:
	var size: Vector2 = get_viewport().get_visible_rect().size
	var cam: Camera2D = player.get("camera")
	if cam != null:
		size /= cam.zoom
	return Rect2(pos - size * 0.5, size)


func _process(delta: float) -> void:
	if current_map == null or _traveling:
		return
	chunks.update(_view_rect(), player.global_position)
	_recenter_navigation(false)
	if _nav_dirty:
		_nav_dirty = false
		_refresh_resource_navigation()
	_canopy_timer -= delta
	if _canopy_timer <= 0.0:
		_canopy_timer = config.canopy_check_interval
		_update_canopy_fade()
	_location_timer -= delta
	if _location_timer <= 0.0:
		_location_timer = 1.0
		_save_player_location(false)
	if config.player_position_autosave_seconds > 0.0:
		_autosave_timer += delta
		if _autosave_timer >= config.player_position_autosave_seconds:
			_autosave_timer = 0.0
			if bool(_world_state.call("is_dirty")):
				_world_state.call("save_now")


func _save_player_location(force: bool) -> void:
	if current_map == null or _world_state == null or bool(player.get("dead")):
		return
	var spawn: Vector2 = _cell_to_feet(current_map.spawn_tile_world())
	var min_move: float = 0.0 if force else config.player_position_min_move
	_world_state.call("set_player_location", current_map.map_id, player.global_position, spawn, _player_extra, min_move, wildlife != null and wildlife.lead!="")


func _on_before_world_save() -> void:
	if wildlife != null:
		wildlife.snapshot()
	_save_player_location(true)


## Usa uma passagem (entrada/saída de caverna). Chamado por main.gd quando o jogador toca nela de perto.
## Retorna "" se a viagem começou, ou o motivo de não ter começado.
func travel_through(link: Node) -> String:
	if _traveling:
		return "..."
	var started := Time.get_ticks_usec()
	if not is_instance_valid(link) or not link is WorldLink or link.is_queued_for_deletion() or link.map_id != current_map_id():
		return "Passagem indisponível."
	var mk: WorldMarker = link.get("marker")
	if mk == null or not mk.is_link() or current_map.find_marker(mk.marker_id) != mk or not _sources.has(mk.target_map_id):
		return "Esta passagem ainda não leva a lugar nenhum."
	var target: MapSource = _sources[mk.target_map_id]
	var arrival: WorldMarker = target.find_marker(mk.target_marker_id)
	if not target.valid_layers():
		return "Não foi possível carregar o mapa de destino."
	if (arrival == null or not arrival.is_link() or arrival.kind == mk.kind
			or not target.contains_tile(target.marker_world_tile(arrival))):
		return "Esta passagem ainda não leva a lugar nenhum."
	var pos: Vector2
	var leaving_to_overworld: bool = arrival.kind == WorldMarker.Kind.CAVE_ENTRANCE
	if leaving_to_overworld and str(_player_extra.get("return_map", "")) == target.map_id:
		pos = Vector2(float(_player_extra.get("return_x", 0.0)), float(_player_extra.get("return_y", 0.0)))
		if target.is_tile_blocked(_world_to_cell(pos)):
			pos = _arrival_position(target, arrival)
	else:
		pos = _arrival_position(target, arrival)
	if not pos.is_finite() or target.is_tile_blocked(_world_to_cell(pos)):
		return "Não há chegada livre nesta passagem."
	_map_times.validation_us = Time.get_ticks_usec()-started
	var extra := {}
	if not leaving_to_overworld:
		extra = {"return_map": current_map.map_id, "return_x": snappedf(player.global_position.x, 0.5),
				"return_y": snappedf(player.global_position.y, 0.5)}
	if wildlife != null and (wildlife.mount != "" or wildlife.lead != ""):
		return "Desmonte e prenda ou solte o animal antes de viajar."
	_travel(target.map_id, pos, extra)
	return ""


func _travel(map_id: String, pos: Vector2, extra: Dictionary) -> void:
	if wildlife != null:
		wildlife.snapshot()
	_traveling = true
	var started := Time.get_ticks_usec()
	var session := Game.session
	player.call("clear_target")
	var harvester: Node = player.get("harvester")
	if harvester != null:
		harvester.call("clear_interaction_target")
	player.velocity = Vector2.ZERO
	player.process_mode = Node.PROCESS_MODE_DISABLED
	var tw := create_tween()
	tw.tween_property(_fade_rect, "color:a", 1.0, 0.25)
	await tw.finished
	_map_times.fade_out_us = Time.get_ticks_usec()-started
	# A posição de chegada e o ponto de retorno são confirmados antes da troca.
	var dest: MapSource = _sources.get(map_id)
	var saved := false
	# O fade cedeu a execução. Conferir a sessão e a chegada antes de alterar a posição salva.
	if (Game.session == session and session.blocked.is_empty() and dest != null
			and dest.valid_layers() and not dest.is_tile_blocked(_world_to_cell(pos))):
		_world_state.call("set_player_location", map_id, pos, _cell_to_feet(dest.spawn_tile_world()), extra, 0.0)
		saved = bool(_world_state.call("commit_action", "travel"))
		if not saved:
			_save_player_location(true)
	else:
		Game.notice.emit("Viagem cancelada. Destino indisponível.", "warning")
	if saved:
		_travel_count += 1
		_player_extra = extra
		_enter_map(map_id, pos)
	player.process_mode = Node.PROCESS_MODE_INHERIT
	var restoring := Time.get_ticks_usec()
	var tw2 := create_tween()
	tw2.tween_property(_fade_rect, "color:a", 0.0, 0.3)
	await tw2.finished
	_map_times.fade_in_us = Time.get_ticks_usec()-restoring
	_map_times.last_trip_us = Time.get_ticks_usec()-started
	_traveling = false
	var name_text: String = current_map.def.display_name
	if saved and name_text != "":
		Game.notice.emit(name_text, "info")


## Lugar de chegada ao lado do marcador: ao sul de uma entrada (fora do morro), ao norte de uma saída.
func _arrival_position(src: MapSource, m: WorldMarker) -> Vector2:
	var t: Vector2i = src.marker_world_tile(m)
	var first: Vector2i = t + (Vector2i(0, 1) if m.kind == WorldMarker.Kind.CAVE_ENTRANCE else Vector2i(0, -1))
	for radius in 4:
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if maxi(absi(dx), absi(dy)) != radius:
					continue
				var c := first + Vector2i(dx, dy)
				if src.contains_tile(c) and not src.is_tile_blocked(c):
					return _cell_to_feet(c)
	return Vector2.INF


func is_traveling() -> bool:
	return _traveling


## Paredes invisíveis em volta do mapa atual (fora dele também há terreno bloqueado; isto é só uma garantia).
func _rebuild_bounds() -> void:
	if _bounds != null:
		_bounds.queue_free()
	_bounds = StaticBody2D.new()
	_bounds.name = "Bounds"
	_bounds.collision_layer = 1
	_bounds.collision_mask = 0
	# O coletor ignora estas paredes no teste de caminho livre.
	_bounds.add_to_group("world_bounds")
	add_child(_bounds)
	var inner: Rect2 = current_map.bounds_px()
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
		_bounds.add_child(shape)


# ---------------------------------------------------------------- copas transparentes (0.8.0)

## Árvore entre a câmera e o jogador (jogador atrás da copa): a copa fica semitransparente.
func _update_canopy_fade() -> void:
	var p: Vector2 = player.global_position
	var body := Rect2(p - Vector2(7, 30), Vector2(14, 30))
	var now: Dictionary = {}
	for n in chunks.nodes_near(Rect2(p - Vector2(64, 16), Vector2(128, 112))):
		if not n.has_method("uses_canopy_fade") or not bool(n.call("uses_canopy_fade")):
			continue
		# 0.10.0: a saída de caverna ordena por um ponto acima da passagem (get_sort_y)
		var sort_y: float = float(n.call("get_sort_y")) if n.has_method("get_sort_y") else n.global_position.y
		if sort_y <= p.y:
			continue
		var r: Rect2 = n.call("get_visual_rect")
		if r.intersects(body):
			now[n.get_instance_id()] = n
	# 0.9.0: partes altas do avião (são poucas e grandes: conferidas direto, sem o índice dos chunks)
	for lm in _landmark_nodes:
		for part in lm.fade_parts:
			var pn: Node2D = part
			if is_instance_valid(pn) and pn.global_position.y > p.y and (pn.call("get_visual_rect") as Rect2).intersects(body):
				now[pn.get_instance_id()] = pn
	for k in _faded_canopies.keys():
		if not now.has(k) and is_instance_valid(_faded_canopies[k]):
			_faded_canopies[k].call("set_canopy_alpha", 1.0)
	for k in now.keys():
		now[k].call("set_canopy_alpha", config.canopy_fade_alpha)
	_faded_canopies = now


func _clear_canopy_fade() -> void:
	for k in _faded_canopies.keys():
		if is_instance_valid(_faded_canopies[k]):
			_faded_canopies[k].call("set_canopy_alpha", 1.0)
	_faded_canopies.clear()


# ---------------------------------------------------------------- navegação

## Atualiza os obstáculos da navegação (recursos, bancadas e construções). Chamado depois de cada mudança.
func refresh_navigation() -> void:
	_refresh_resource_navigation()


## true se o tile tem obstáculo sólido do mapa (ou não dá para construir nele: água, paredão, fora do mapa).
func is_tile_blocked(cell: Vector2i) -> bool:
	if _is_cell_solid(cell):
		return true
	return current_map != null and not current_map.terrain_buildable(current_map.terrain_at(cell))


## 0.10.1: profundidade da água no tile GLOBAL do mapa atual, para a natação do jogador (0 = seco ou raso fora,
## 1 = rasa, 2 = funda). Fora do mapa e nas partes sólidas dos lugares grandes: 0 (não se nada ali).
func water_depth_at(cell: Vector2i) -> int:
	if current_map == null or not current_map.bounds_tiles.has_point(cell) or current_map.landmark_blocked.has(cell):
		return 0
	return current_map.terrain_water_depth(current_map.terrain_at(cell))


## 0.10.1: cor da água no tile (map_color do terreno), usada para tingir a parte do corpo que está embaixo d'água.
func water_tint_at(cell: Vector2i) -> Color:
	if current_map == null:
		return Color(0.11, 0.31, 0.57)
	var d: Resource = current_map.terrain_def(current_map.terrain_at(cell))
	return d.get("map_color") if d != null else Color(0.11, 0.31, 0.57)


## 0.8.0: o tile pode receber construção (mapa permite, dentro da área do mapa, terreno permite)?
func is_build_area_cell(cell: Vector2i) -> bool:
	if current_map == null or not current_map.def.allows_building:
		return false
	if not current_map.bounds_tiles.grow(-BUILD_EDGE).has_point(cell):
		return false
	if current_map.landmark_blocked.has(cell):
		return false   # 0.9.0: não se constrói em cima do avião
	return current_map.terrain_buildable(current_map.terrain_at(cell))


## 0.8.0: vértice da grade (canto de tile) dentro da área de construção do mapa.
func is_build_area_vertex(v: Vector2i) -> bool:
	if current_map == null or not current_map.def.allows_building:
		return false
	var r: Rect2i = current_map.bounds_tiles.grow(-BUILD_EDGE)
	return v.x >= r.position.x and v.y >= r.position.y and v.x <= r.end.x and v.y <= r.end.y


func building_allowed_here() -> bool:
	return current_map != null and current_map.def.allows_building


func _on_resource_nav_changed(_node: Node) -> void:
	_refresh_resource_navigation()


## Recursos em pé e estruturas (0.6) bloqueiam a grade dos inimigos; árvore cortada (sem colisão) libera as células.
func _refresh_resource_navigation() -> void:
	if navigation == null or current_map == null:
		return
	navigation.refresh_blockers(_blockers_in_window())


func _blockers_in_window() -> Array:
	var rect: Rect2 = navigation.window_px()
	var out: Array = []
	for n in chunks.nodes_near(rect):
		if not n.is_in_group("structures") and n.has_method("get_blocking_rect") and (n as Node2D).is_visible_in_tree():
			out.append(n)
	if building != null:
		out.append_array(building.stream.blockers(rect))
	return out


## Refaz a janela da navegação quando o jogador muda de chunk (ou de mapa).
func _recenter_navigation(force: bool) -> void:
	var c: Vector2i = chunks.chunk_of_pos(player.global_position)
	if force or navigation.needs_rebuild(c, current_map.map_id):
		navigation.center_chunk = c
		navigation.rebuild(current_map, c, config.chunk_tiles, config.nav_radius_chunks, [])
		_refresh_resource_navigation()
	elif chunks.stats.get("loaded", 0) != navigation.get_meta("loaded_seen", -1):
		# chunks novos dentro da janela trazem árvores/rochas novas
		navigation.set_meta("loaded_seen", chunks.stats.get("loaded", 0))
		_nav_dirty = true


# ---------------------------------------------------------------- estruturas colocadas (0.6)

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
	for s in chunks.nodes_near(Rect2(world_pos - Vector2(96, 32), Vector2(192, 128))):
		if not s.is_in_group("structures") or not (s as Node2D).is_visible_in_tree():
			continue
		if not s.call("contains_point", world_pos):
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
	if not building_allowed_here():
		result["reason"] = "Não é possível construir neste lugar."
		return result
	if not is_build_area_cell(cell):
		result["reason"] = "Fora da área do mapa." if not current_map.bounds_tiles.grow(-BUILD_EDGE).has_point(cell) else "Não dá para colocar neste terreno."
		return result
	var fp: Rect2 = def.placeable_footprint
	var foot := Rect2(pos + fp.position, fp.size)
	var ta: Vector2i = _world_to_cell(foot.position)
	var tb: Vector2i = _world_to_cell(foot.end - Vector2(0.01, 0.01))
	for tx in range(ta.x, tb.x + 1):
		for ty in range(ta.y, tb.y + 1):
			var tc := Vector2i(tx, ty)
			if not current_map.bounds_tiles.grow(-BUILD_EDGE).has_point(tc):
				result["reason"] = "Fora da área do mapa."
				return result
			if _is_cell_solid(tc) or not is_build_area_cell(tc):
				result["reason"] = "Há um obstáculo aqui."
				return result
	# 0.7: paredes, pilares e outras construções sólidas
	for bp in building.stream.query(foot.grow(PLACE_CLEARANCE)).values():
		if bp.bench != null:
			continue
		var br: Rect2 = bp.foot
		if br.size != Vector2.ZERO and br.grow(2.0).intersects(foot):
			result["reason"] = "Há uma construção aqui."
			return result
	var near: Array = chunks.nodes_near(foot.grow(96.0))
	for n in near:
		if not n.is_in_group("resource_nodes"):
			continue
		var r: Rect2 = n.call("get_footprint_rect")
		if r.size != Vector2.ZERO and r.grow(PLACE_CLEARANCE).intersects(foot):
			result["reason"] = "Muito perto de uma árvore ou pedra."
			return result
	for s in building.stream.query(foot.grow(PLACE_CLEARANCE)).values():
		if s.bench == null:
			continue
		var sr: Rect2 = s.foot
		if sr.grow(PLACE_CLEARANCE).intersects(foot):
			result["reason"] = "Já existe uma estrutura aqui."
			return result
	var player_rect := Rect2(player.global_position - Vector2(8, 7), Vector2(16, 9))
	if player_rect.intersects(foot.grow(2.0)):
		result["reason"] = "Saia do local para colocar."
		return result
	if wildlife != null and wildlife.occupies(foot.grow(2.0)):
		result["reason"] = "Há uma criatura no local."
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
	if start == NO_CELL:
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


## A bancada e o consumo do item pertencem à mesma geração.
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
	if not Game.begin_inventory():
		_undo_structure(node, id)
		return {"ok": false, "reason": "Não foi possível iniciar a gravação."}
	var registered := bool(_world_state.call("add_structure", id, node.call("to_record")))
	var ok := registered and Game.inventory.remove_item(item_id, 1) and bool(_world_state.call("commit_action", "bench"))
	if not ok:
		_undo_structure(node, id)
	Game.end_inventory(ok)
	if not ok:
		return {"ok": false, "reason": "Não foi possível salvar. O item foi mantido."}
	building.stream.add_bench(id,def,node.global_position)
	building.stream.benches[id] = node
	chunks.index_add(node)
	_refresh_resource_navigation()
	return {"ok": true, "reason": ""}


func _undo_structure(node: Node, id: String) -> void:
	_world_state.call("remove_structure", id)
	if is_instance_valid(node):
		chunks.index_remove(node)
		entities.remove_child(node)
		node.queue_free()


func _cell_to_feet(cell: Vector2i) -> Vector2:
	return Vector2(cell.x * TILE + 16, cell.y * TILE + 24)


## 0.9.0: os slimes nascem nos marcadores ENEMY_SPAWN do mapa de início (antes: posições fixas do mapa de teste).
func _spawn_map_enemies() -> void:
	var src: MapSource = _sources.get(config.start_map_id)
	if src == null:
		return
	for m in src.markers_of_kind(WorldMarker.Kind.ENEMY_SPAWN):
		_spawn_slime(src.marker_world_tile(m))


func _spawn_slime(cell: Vector2i) -> void:
	var slime := SLIME_SCENE.instantiate()
	slime.world = self                  # permite ao slime pedir caminhos (find_path)
	slime.connect("died", _on_enemy_died)
	entities.add_child(slime)
	slime.set_home(_cell_to_feet(cell))
	chunks.register_global(slime)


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


# ---------------------------------------------------------------- navegação (A* em grade)

func _world_to_nav(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / NAV_CELL), floori(p.y / NAV_CELL))


## 0.8.0: o tile bloqueia a passagem? Terreno bloqueado (água funda, paredão), fora do mapa, ou parte sólida de um
## lugar grande (0.9.0: o avião).
func _is_cell_solid(cell: Vector2i) -> bool:
	if current_map == null:
		return true
	return current_map.is_tile_blocked(cell)


## Caminho (lista de pontos de mundo) entre duas posições, desviando de obstáculos sólidos.
## Retorna uma lista vazia se não houver caminho (ou se um dos pontos está fora da janela da navegação).
func find_path(from_world: Vector2, to_world: Vector2) -> PackedVector2Array:
	if _nav == null or current_map == null:
		return PackedVector2Array()
	var from_cell: Vector2i = _nearest_free_cell(_world_to_nav(from_world))
	var to_cell: Vector2i = _nearest_free_cell(_world_to_nav(to_world))
	if from_cell == NO_CELL or to_cell == NO_CELL:
		return PackedVector2Array()
	return _nav.get_point_path(from_cell, to_cell)


func _world_to_cell(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / TILE), floori(p.y / TILE))


## Célula de NAVEGAÇÃO livre mais próxima (raio de até 4 células de 16 px). NO_CELL = nenhuma.
## 0.8.0: o mundo agora tem coordenadas negativas, por isso "nenhuma" deixou de ser (-1, -1).
func _nearest_free_cell(cell: Vector2i) -> Vector2i:
	for radius in 5:
		for dx in range(-radius, radius + 1):
			for dy in range(-radius, radius + 1):
				if maxi(absi(dx), absi(dy)) != radius:
					continue
				var c := Vector2i(cell.x + dx, cell.y + dy)
				if _nav.is_in_boundsv(c) and not _nav.is_point_solid(c):
					return c
	return NO_CELL
