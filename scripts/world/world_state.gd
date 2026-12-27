extends Node
## Estado do mundo: guarda o que mudou nos recursos coletáveis (vida restante, esgotado, aparência, hora
## do esgotamento) e grava num arquivo PRÓPRIO (user://world_save.json), separado do save do personagem.
##
## Cada recurso tem um ID estável (node_id). O mundo tem um world_id. Só recursos que mudaram são gravados;
## quando um recurso volta ao estado original, o registro dele é apagado. Registros de recursos que não
## existem mais no mapa (por exemplo, de uma versão futura) são preservados no arquivo.
##
## 0.6: seção própria "structures" para as estruturas colocadas pelo jogador (bancada de trabalho).
## 0.7: a mesma seção guarda a Bancada de Construção e as peças de construção (tipo "building_piece"), sem mudar
## o formato (continua versão 2). A 0.6.1 preserva esses registros sem mostrar (tipo desconhecido).
## Cada estrutura tem um ID único e estável e a posição em pixels de mundo. Arquivo da 0.5.1/0.5.2
## (versão 1, sem estruturas) continua aceito: os recursos são preservados e a lista de estruturas começa vazia.
## Estruturas de um tipo desconhecido (de uma versão futura) são preservadas no arquivo, sem aparecer.
##
## 0.8.0 (versão 3 do arquivo) — mundo grande com chunks:
## - DADOS ORIGINAIS (terreno, árvores e pedras iniciais) nunca são gravados: vêm dos dados do mapa.
## - DADOS DA PARTIDA: os registros dos recursos ficam em arquivos por REGIÃO DE ARMAZENAMENTO (chave
##   "<mapa>/r_<x>_<y>"), carregados só quando aquela região é usada e regravados só quando ela muda.
## - Os registros antigos (seção "nodes" da 0.5 a 0.7.1) continuam valendo. Na primeira mudança de um recurso
##   antigo, o registro passa para o arquivo da região e sai de "nodes" (migração preguiçosa, sem perda).
## - Novas seções: "player" (mapa e posição do jogador) e "maps" (dados de cada mapa, ex.: caverna visitada).
## - Chaves desconhecidas do arquivo (de versões futuras) são preservadas.
## - Descarregar um chunk NÃO apaga nada: o recurso sai da memória e o registro continua aqui.
##
## 0.9.0 (versão 4) — mundo novo: o mapa de teste da 0.7.1 e a superfície da 0.8.0 deixam de existir. Ao abrir um
## arquivo das versões 1 a 3, UMA vez e antes de qualquer outra gravação (_migrate_pre090):
## - cópia do arquivo inteiro em user://world_save_v<n>_pre090_backup.json;
## - os registros antigos ("nodes"), as estruturas fora das cavernas e a posição antiga vão para
##   user://world/<world_id>/_pre090/archived_world.json e saem do carregamento;
## - a pasta das regiões da superfície antiga é movida para user://world/<world_id>/_pre090/<mapa>;
## - as cavernas (que não mudaram) continuam: regiões, estruturas dentro delas e dados dos mapas;
## - sem posição salva, o jogador começa no ponto inicial do mapa novo (local do acidente);
## - o arquivo é gravado na versão 4 na hora, e a seção "migrations" registra o que foi feito.
## O save do personagem (save_game.json: inventário, XP, nível, atributos, equipamentos) não é tocado.

const WorldStateStore = preload("res://scripts/world/world_state_store.gd")

## Versão do formato do arquivo do mundo. 1 = 0.5 a 0.5.2 (só recursos) | 2 = 0.6 a 0.7.1 (+ estruturas)
## | 3 = 0.8.0 (+ regiões de armazenamento, jogador, mapas) | 4 = 0.9.0 (mundo novo; + "migrations").
const WORLD_SAVE_VERSION := 4
## Versão do formato dos arquivos de região.
const REGION_FILE_VERSION := 1
## Tamanho (em tiles) de uma região de armazenamento. Fica gravado no arquivo: se um dia mudar, os arquivos antigos
## continuam sendo lidos com o tamanho com que foram gravados.
const DEFAULT_STORAGE_REGION_TILES := 32
## Chaves do arquivo principal que esta versão entende (o resto é preservado como está).
const KNOWN_KEYS: Array = ["version", "world_id", "saved_at", "nodes", "structures", "player", "maps", "storage", "migrations"]
## Alvo de residência. Chunks, nós e gravações pendentes podem exigir mais.
const REGION_CACHE_LIMIT := 48

## Emitido logo antes de gravar (o mundo atualiza a posição do jogador nessa hora).
signal before_commit
signal before_save

@export var save_delay: float = 0.6

var world_id: String = "demo_world"
## Mensagem para o HUD quando o arquivo do mundo não pôde ser usado ("" = tudo certo).
var load_notice: String = ""
## Tamanho da região de armazenamento em uso (vem do arquivo, ou o padrão num mundo novo).
var storage_region_tiles: int = DEFAULT_STORAGE_REGION_TILES

const Generation = preload("res://scripts/systems/save_generation.gd")
const Schema = preload("res://scripts/systems/save_schema.gd")
var session: Generation
var _retired: Array = []
var _store: WorldStateStore
## Registros antigos (seção "nodes"): node_id -> registro.
var _records: Dictionary = {}
## Estruturas colocadas: structure_id -> {"type", "item_id", "x", "y", "placed_at"}.
var _structures: Dictionary = {}
var structures_changed := false
## 0.8.0: mapa e posição do jogador {"map_id", "x", "y", "spawn_x", "spawn_y", ...}.
var _player: Dictionary = {}
## 0.8.0: dados por mapa (ex.: {"cave_01": {"visited": true, "first_visit_at": 123}}).
var _maps: Dictionary = {}
# Apenas os registros sob controle de wildlife_update são imutáveis no mestre.
# O cache contém bytes, nunca o estado mutável das entidades em cena.
var _animal_json := {}
## Chaves do arquivo que esta versão não conhece (preservadas).
var _extra: Dictionary = {}
## Versão do arquivo carregado (0 = não havia arquivo).
var loaded_version: int = 0
## 0.9.0: aviso (informativo) para o HUD quando um save antigo acabou de ser levado para o mundo novo.
var migration_notice: String = ""
## 0.9.0: o que a migração faz com o mundo antigo: {"archive_maps": [map_id...], "keep_rects": [Rect2 em pixels]}
## (o mundo informa: a superfície é arquivada e as áreas das cavernas são mantidas).
var _migration_cfg: Dictionary = {}
## 0.9.0: migrações já feitas neste arquivo (ex.: {"pre090": {...}}).
var _migrations: Dictionary = {}
var _registered: Dictionary = {}
## node_id -> chave da região de armazenamento ("" = registro antigo/global).
var _node_keys: Dictionary = {}
## Regiões carregadas: chave -> {"nodes": {id: registro}}.
var _regions: Dictionary = {}
var _region_dirty: Dictionary = {}
var _recency := {}
var _clock := 0
var _maintenance_pending := false
var _low_memory := false
var chunk_regions: Callable
var _master_dirty: bool = false
## 0.10.4: texto JSON já pronto (em UTF-8) de cada estrutura gravada: {id: [registro, bytes]}. A gravação do arquivo
## principal (a cada peça colocada, martelada, porta...) reaproveita o texto das estruturas que não mudaram em vez de
## converter tudo de novo. Só vale enquanto o registro guardado é o MESMO objeto (add_structure guarda sempre um
## objeto novo), então um registro trocado nunca usa texto velho. Guardado em UTF-8 (1 byte por letra) e não como
## String (4 bytes por letra na Godot): ocupa cerca de 1/4 da memória.
var _structure_json: Dictionary = {}
## 0.10.4: de onde o mundo foi recuperado nesta abertura ("" = do arquivo principal, normal). Testes/depuração.
var recovered_from: String = ""
var _timer: Timer
## Para os testes e o painel de depuração.
var stats: Dictionary = {"region_loads": 0, "region_writes": 0, "master_writes": 0, "migrated": 0,
	"evictions": 0, "passes": 0, "maintenance_us": 0, "max_maintenance_us": 0,
	"pressure": 0, "dirty_pressure": 0, "hits": 0, "read_us": 0, "peak": 0, "commits": 0, "failed": 0, "commit_us": 0}
## 0.9.0: resultado da migração feita nesta abertura ({} = nenhuma). Para os testes e o painel de depuração.
var last_migration: Dictionary = {}


func _ready() -> void:
	add_to_group("world_state")


## Prepara o estado do mundo (chame antes de registrar os recursos).
## `migration` (0.9.0): veja _migration_cfg. Vazio = a migração arquiva tudo o que é do mundo antigo.
func setup(id: String, migration: Dictionary = {}, active: Generation = null) -> void:
	world_id = id
	_migration_cfg = migration.duplicate()
	session = active if active != null else Generation.new(id)
	if active == null and not session.open():
		load_notice = session.blocked
		return
	_retired.clear()
	_store = WorldStateStore.new(session)
	if _timer == null:
		_timer = Timer.new()
		_timer.one_shot = true
		add_child(_timer)
		_timer.timeout.connect(save_now)
	_records.clear()
	_structures.clear()
	_player.clear()
	_maps.clear()
	_animal_json.clear()
	_extra.clear()
	_migrations.clear()
	last_migration = {}
	migration_notice = ""
	_registered.clear()
	_node_keys.clear()
	_regions.clear()
	_recency.clear()
	_clock = 0
	_low_memory = false
	for metric in stats:
		stats[metric] = 0
	_region_dirty.clear()
	storage_region_tiles = DEFAULT_STORAGE_REGION_TILES
	loaded_version = 0
	_master_dirty = false
	structures_changed = false
	load_notice = ""
	recovered_from = ""
	_structure_json.clear()
	_load()


## Grava o que estiver pendente quando o jogo vai fechar ou sair da frente.
## 0.10.4: também no botão "voltar" do Android (NOTIFICATION_WM_GO_BACK_REQUEST): com quit_on_go_back ligado (o
## padrão do Godot) o jogo fecha logo depois dele SEM passar por WM_CLOSE_REQUEST, e o que ainda estava no intervalo
## de gravação (até save_delay) e a posição do jogador seriam perdidos.
func _notification(what: int) -> void:
	if what == NOTIFICATION_OS_MEMORY_WARNING:
		request_maintenance(true)
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_WM_GO_BACK_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if _store != null:
			before_save.emit()
		if is_dirty():
			save_now()


func is_dirty() -> bool:
	return _master_dirty or not _region_dirty.is_empty()


func _load() -> void:
	var data := session.checked(Generation.WORLD)
	if session.blocked != "":
		load_notice = session.blocked
		return
	if data.is_empty():
		_master_dirty = true
		return
	if not _accept(data):
		session.blocked = "Formato do mundo inválido. Dados preservados."
		load_notice = session.blocked
		return
	recovered_from = session.recovered.get(Generation.WORLD, "")
	if recovered_from != "":
		load_notice = "Mundo recuperado de uma cópia verificada."
	_after_accept()


## O que vem depois de aceitar o arquivo do mundo: cópias das versões antigas e migração (iguais às de antes).
func _after_accept() -> void:
	if loaded_version < 2 and not _store.backup_v1():
		session.blocked = "Falha ao preservar o mundo v1."
		return
	if loaded_version == 2 and (not _store.backup_v2_once() or not _store.backup_v2_pre080_once()):
		session.blocked = "Falha ao preservar o mundo v2."
		return
	if loaded_version < WORLD_SAVE_VERSION:
		_master_dirty = true   # regrava já na versão atual (as cópias acima vieram antes)
	if loaded_version < 4:
		_migrate_pre090()


## Valida o conteúdo carregado. Retorna false se o arquivo inteiro não deve ser usado.
func _accept(data: Dictionary) -> bool:
	var version: int = _as_int(data.get("version", 0), 0)
	if version < 1 or version > WORLD_SAVE_VERSION:
		return false
	if str(data.get("world_id", "")) != world_id:
		return false
	var raw: Variant = data.get("nodes", {})
	if typeof(raw) != TYPE_DICTIONARY:
		return false
	var raw_structures: Variant = data.get("structures", {})
	if version >= 2 and typeof(raw_structures) != TYPE_DICTIONARY:
		return false
	var nodes: Dictionary = raw
	# 0.10.4: o que não serve é ignorado no jogo, mas GUARDADO à parte no próprio arquivo (nunca apagado sozinho)
	var ignored_nodes: Dictionary = {}
	var ignored_structures: Dictionary = {}
	for key in nodes.keys():
		var rec: Variant = nodes[key]
		if typeof(rec) != TYPE_DICTIONARY:
			push_warning("Mundo: registro inválido ignorado (guardado em ignored_nodes): " + str(key))
			ignored_nodes[str(key)] = rec
			continue
		_records[str(key)] = rec
	# Versão 1 (0.5.1/0.5.2) não tem estruturas: a lista começa vazia e o arquivo passa à versão atual no próximo salvamento.
	_structure_json.clear()
	if typeof(raw_structures) == TYPE_DICTIONARY:
		var structures: Dictionary = raw_structures
		for key in structures.keys():
			var srec: Variant = structures[key]
			if typeof(srec) != TYPE_DICTIONARY:
				push_warning("Mundo: estrutura inválida ignorada (guardada em ignored_structures): " + str(key))
				ignored_structures[str(key)] = srec
				continue
			var sd: Dictionary = srec
			if str(key) == "" or str(sd.get("type", "")) == "" or not _is_number(sd.get("x")) or not _is_number(sd.get("y")):
				push_warning("Mundo: estrutura incompleta ignorada (guardada em ignored_structures): " + str(key))
				ignored_structures[str(key)] = srec
				continue
			_structures[str(key)] = sd
	# 0.8.0
	var raw_player: Variant = data.get("player", {})
	if typeof(raw_player) == TYPE_DICTIONARY:
		_player = (raw_player as Dictionary).duplicate(true)
	var raw_maps: Variant = data.get("maps", {})
	if typeof(raw_maps) == TYPE_DICTIONARY:
		_maps = (raw_maps as Dictionary).duplicate(true)
	var raw_migrations: Variant = data.get("migrations", {})
	if typeof(raw_migrations) == TYPE_DICTIONARY:
		_migrations = (raw_migrations as Dictionary).duplicate(true)
	var raw_storage: Variant = data.get("storage", {})
	if typeof(raw_storage) == TYPE_DICTIONARY:
		var rt: int = _as_int((raw_storage as Dictionary).get("region_tiles", DEFAULT_STORAGE_REGION_TILES), DEFAULT_STORAGE_REGION_TILES)
		storage_region_tiles = rt if rt >= 4 else DEFAULT_STORAGE_REGION_TILES
	for key in data.keys():
		if not KNOWN_KEYS.has(str(key)):
			_extra[str(key)] = data[key]
	_keep_ignored(_extra, "ignored_nodes", ignored_nodes)
	_keep_ignored(_extra, "ignored_structures", ignored_structures)
	loaded_version = version
	return true


## 0.10.4: junta os registros ignorados nesta abertura aos que já estavam guardados no arquivo (chave `key`).
## Ficam no arquivo como estavam, para conserto manual; o jogo não usa nem apaga.
static func _keep_ignored(target: Dictionary, key: String, found: Dictionary) -> void:
	if found.is_empty():
		return
	var prev: Variant = target.get(key, {})
	var keep: Dictionary = (prev as Dictionary).duplicate() if typeof(prev) == TYPE_DICTIONARY else {"_anterior": prev}
	keep.merge(found, true)
	target[key] = keep


# ---------------------------------------------------------------- regiões de armazenamento (0.8.0)

## O ID persistido usa o tile de mundo, inclusive na faixa deslocada das cavernas.
func storage_key_for(map_id: String, world_px: Vector2) -> String:
	var cell := (world_px / (storage_region_tiles * 32.0)).floor()
	return _key(map_id, Vector2i(cell))


func _key(map_id: String, cell: Vector2i) -> String:
	return "%s/r_%d_%d" % [map_id, cell.x, cell.y]


## Retângulo de tiles semiaberto. Inclui regiões interiores mesmo se forem menores que o chunk.
func storage_keys_for_rect(map_id: String, rect: Rect2i) -> Dictionary:
	var keys := {}
	if rect.has_area():
		var first := Vector2i((Vector2(rect.position) / storage_region_tiles).floor())
		var last := Vector2i((Vector2(rect.end - Vector2i.ONE) / storage_region_tiles).floor())
		for y in range(first.y, last.y + 1):
			for x in range(first.x, last.x + 1):
				keys[_key(map_id, Vector2i(x,y))] = true
	return keys


func _region(key: String) -> Dictionary:
	_clock += 1
	if _regions.has(key):
		_recency[key] = _clock
		stats.hits += 1
		return _regions[key]
	var start := Time.get_ticks_usec()
	var region: Dictionary = {"nodes": {}}
	if session.blocked != "":
		return region
	stats["region_loads"] = int(stats["region_loads"]) + 1
	var data := session.checked(key)
	stats.read_us += Time.get_ticks_usec() - start
	if not data.is_empty() and not _accept_region(key, data, region):
		session.blocked = "A região está incompatível. Partida preservada."
	if session.blocked != "":
		load_notice = session.blocked
		get_node("/root/Game").save_warning(load_notice)
		return region
	if session.recovered.erase(key):  # consumir o aviso uma vez por restauração
		stats["regions_recovered"] = int(stats.get("regions_recovered", 0)) + 1
		load_notice = "Região recuperada de uma cópia verificada."
		get_node("/root/Game").notice.emit(load_notice, "warning")
	_regions[key] = region
	_recency[key] = _clock
	request_maintenance()
	stats.peak = maxi(stats.peak, _regions.size())
	return region


## Lê o conteúdo de um arquivo de região para `region`. Retorna false se o arquivo não deve ser usado.
func _accept_region(key: String, data: Dictionary, region: Dictionary) -> bool:
	var raw_nodes: Variant = data.get("nodes", {})
	var file_version: int = _as_int(data.get("version", 0), 0)
	if typeof(raw_nodes) != TYPE_DICTIONARY or file_version < 1 or file_version > REGION_FILE_VERSION:
		return false
	var nodes: Dictionary = raw_nodes
	var ignored: Dictionary = {}
	for id in nodes.keys():
		if typeof(nodes[id]) == TYPE_DICTIONARY:
			region["nodes"][str(id)] = nodes[id]
		else:
			push_warning("Mundo: registro inválido ignorado na região %s (guardado em ignored_nodes): %s" % [key, str(id)])
			ignored[str(id)] = nodes[id]
	for extra_key in data.keys():
		if not ["version", "world_id", "key", "nodes", "saved_at"].has(str(extra_key)):
			region[str(extra_key)] = data[extra_key]
	_keep_ignored(region, "ignored_nodes", ignored)
	return true


## Uma passagem ao final do trabalho síncrono, nunca dentro de merge/rollback.
func request_maintenance(low_memory: bool = false) -> void:
	_low_memory = _low_memory or low_memory
	if not _maintenance_pending and (_low_memory or _regions.size() > REGION_CACHE_LIMIT):
		_maintenance_pending = true
		_maintain.call_deferred()


func _maintain() -> void:
	_maintenance_pending = false
	release_regions_except({}, 0 if _low_memory else REGION_CACHE_LIMIT)
	_low_memory = false


func _protected_regions() -> Dictionary:
	var pins: Dictionary = chunk_regions.call() if chunk_regions.is_valid() else {}
	for key in _node_keys.values():
		if key != "":
			pins[key] = true
	return pins


func release_regions_except(keep: Dictionary, target: int = REGION_CACHE_LIMIT) -> void:
	if _regions.size() <= target or session == null or session.busy or session.blocked != "":
		return
	var start := Time.get_ticks_usec()
	var pins := _protected_regions()
	pins.merge(keep)
	var candidates := []
	for key in _regions:
		if not pins.has(key) and not _region_dirty.has(key):
			candidates.append(key)
	candidates.sort_custom(func(a,b): return _recency[a] < _recency[b])
	var count := mini(candidates.size(), _regions.size() - target)
	for i in count:
		var key: String = candidates[i]
		_regions.erase(key)
		_recency.erase(key)
	stats.evictions += count
	stats.passes += 1
	if _regions.size() > REGION_CACHE_LIMIT:
		stats.pressure += 1
		if not _region_dirty.is_empty():
			stats.dirty_pressure += 1
	var elapsed := Time.get_ticks_usec() - start
	stats.maintenance_us += elapsed
	stats.max_maintenance_us = maxi(stats.max_maintenance_us, elapsed)


## Diagnóstico sob demanda. Proteção espacial e alterações podem se sobrepor.
func cache_info() -> Dictionary:
	var pins := _protected_regions()
	var info := {"resident": _regions.size(), "dirty": _region_dirty.size(),
			"protected": 0, "eligible": 0, "records": 0, "empty": 0,
			"clean": _regions.size() - _region_dirty.size(), "blocked": session != null and session.blocked != ""}
	for key in _regions:
		info.protected += int(pins.has(key))
		info.eligible += int(not pins.has(key) and not _region_dirty.has(key))
		info.records += _regions[key].nodes.size()
		info.empty += int(_regions[key].nodes.is_empty())
	var queries: int = stats.hits + stats.region_loads
	info["hit_rate"] = float(stats.hits)/queries if queries else null
	return info


func loaded_region_count() -> int:
	return _regions.size()


# ---------------------------------------------------------------- recursos

## Um recurso do mapa se apresenta ao estado do mundo. Verifica o ID e aplica o que foi salvo.
## `storage_key` (0.8.0): região de armazenamento do recurso ("" = registro global, como na 0.7.1).
## Retorna false se o ID é vazio ou repetido (nesse caso o recurso NÃO é persistido, para não corromper o save).
func register_node(node: Node, storage_key: String = "") -> bool:
	var id: String = str(node.get("node_id"))
	if id == "":
		push_error("Mundo: recurso sem node_id (%s). Ele não será salvo." % node.name)
		node.set("persistence_enabled", false)
		return false
	if _registered.has(id):
		push_error("Mundo: node_id DUPLICADO '%s': '%s' repete o ID de '%s'. O segundo NÃO será salvo nem restaurado (não pega o estado do primeiro)." % [id, node.name, str(_registered[id])])
		node.set("persistence_enabled", false)
		return false
	_registered[id] = str(node.name)
	_node_keys[id] = storage_key
	node.set("persistence_enabled", true)
	var cb: Callable = _on_node_changed.bind(node)
	if not node.is_connected("state_changed", cb):
		node.connect("state_changed", cb)
	var rec: Dictionary = get_record(id)
	if not rec.is_empty():
		var data: Resource = node.get("data") as Resource
		var expected: String = str(data.get("resource_id")) if data != null else ""
		var saved_type: String = str(rec.get("resource_id", ""))
		if saved_type != "" and saved_type != expected:
			push_warning("Mundo: o registro '%s' é de '%s', mas o recurso do mapa é '%s'. Registro ignorado." % [id, saved_type, expected])
		else:
			node.call("apply_saved_state", rec)
	return true


## 0.8.0: o recurso vai sair da memória (chunk descarregado). O registro dele CONTINUA salvo.
func unregister_node(node: Node) -> void:
	var id: String = str(node.get("node_id"))
	if id == "" or not _registered.has(id) or str(_registered[id]) != str(node.name):
		return
	_registered.erase(id)
	_node_keys.erase(id)
	node.set("persistence_enabled", false)
	request_maintenance()
	var cb: Callable = _on_node_changed.bind(node)
	if node.is_connected("state_changed", cb):
		node.disconnect("state_changed", cb)


func is_registered(node_id: String) -> bool:
	return _registered.has(node_id)


func registered_count() -> int:
	return _registered.size()


func _on_node_changed(node: Node) -> void:
	update_node(node)


## Atualiza (ou apaga) o registro de um recurso e agenda a gravação.
func update_node(node: Node) -> void:
	if not bool(node.get("persistence_enabled")):
		return
	var id: String = str(node.get("node_id"))
	if id == "":
		return
	var key: String = str(_node_keys.get(id, ""))
	var pristine: bool = bool(node.call("is_pristine"))
	if key == "":
		if pristine:
			_records.erase(id)
		else:
			_records[id] = node.call("to_record")
		_master_dirty = true
	else:
		var region: Dictionary = _region(key)
		var nodes: Dictionary = region["nodes"]
		if pristine:
			nodes.erase(id)
		else:
			nodes[id] = node.call("to_record")
		_region_dirty[key] = true
		# Migração preguiçosa: o registro antigo sai de "nodes" (o novo já está na região e vai junto na gravação).
		if _records.has(id):
			_records.erase(id)
			_master_dirty = true
			stats["migrated"] = int(stats["migrated"]) + 1
	_schedule_save()


## Registro de um recurso: primeiro o da região (0.8.0), depois o antigo ("nodes").
func get_record(node_id: String) -> Dictionary:
	var key: String = str(_node_keys.get(node_id, ""))
	if key != "":
		var region: Dictionary = _region(key)
		var nodes: Dictionary = region["nodes"]
		if nodes.has(node_id):
			return nodes[node_id]
	if _records.has(node_id):
		return _records[node_id]
	return {}


## 0.10.0: todos os registros de recursos de uma região de armazenamento ({id: registro}). Só leitura: quem monta
## empréstimo síncrono, não guardar após o retorno ao loop. Um chunk usa para que o que o jogador mudou valha mais que o plano gerado ("o registro manda").
func region_records(storage_key: String) -> Dictionary:
	return _region(storage_key)["nodes"]


## Registro de um recurso numa região específica (ferramentas e testes; não precisa estar registrado).
func get_region_record(storage_key: String, node_id: String) -> Dictionary:
	var nodes: Dictionary = _region(storage_key)["nodes"]
	return nodes.get(node_id, {})


## Quantos registros antigos ("nodes") ainda existem.
func record_count() -> int:
	return _records.size()


func _schedule_save() -> void:
	if _timer != null and _timer.is_stopped():
		_timer.start(save_delay)


# ---------------------------------------------------------------- estruturas (0.6)

## Cópia das estruturas salvas: {structure_id: registro}.
func get_structures() -> Dictionary:
	return _structures.duplicate(true)


## O streaming consulta um registro por vez. A cópia impede alterações fora de add_structure.
func structure_ids() -> Array:
	return _structures.keys()


func structure_record(sid: String) -> Dictionary:
	return _structures.get(sid, {}).duplicate(true)


func has_structure(structure_id: String) -> bool:
	return _structures.has(structure_id)


func structure_count() -> int:
	return _structures.size()


## Novo ID único e estável para uma estrutura, ex.: "workbench_1765400000_0412".
func new_structure_id(structure_type: String) -> String:
	var stamp: int = int(Time.get_unix_time_from_system())
	var n: int = randi() % 10000
	var id: String = "%s_%d_%04d" % [structure_type, stamp, n]
	while _structures.has(id) or _registered.has(id):
		n = (n + 1) % 10000
		id = "%s_%d_%04d" % [structure_type, stamp, n]
	return id


## Registra (ou atualiza) uma estrutura. Não grava sozinho: quem coloca chama save_now() logo depois.
func add_structure(structure_id: String, record: Dictionary) -> bool:
	if not Schema.structure(structure_id, record):
		push_error("Registro de estrutura inválido: " + structure_id)
		return false
	structures_changed = true
	_structures[structure_id] = record.duplicate(true)
	_structure_json.erase(structure_id)
	_master_dirty = true
	return true


func remove_structure(structure_id: String) -> bool:
	_structure_json.erase(structure_id)
	if _structures.erase(structure_id):
		structures_changed = true
		_master_dirty = true
		return true
	return false


# ---------------------------------------------------------------- jogador e mapas (0.8.0)

## Onde o jogador estava: {"map_id", "x", "y", "spawn_x", "spawn_y", ...} ({} = nunca gravado).
func get_player_location() -> Dictionary:
	return _player.duplicate(true)


## Atualiza a posição do jogador. Só marca para gravar se mudou de mapa ou andou pelo menos `min_move` pixels
## (a gravação de verdade acontece junto com a próxima, ou ao fechar/minimizar o app).
func set_player_location(map_id: String, pos: Vector2, spawn: Vector2, extra: Dictionary = {}, min_move: float = 32.0, precise := false) -> void:
	var old_map: String = str(_player.get("map_id", ""))
	var old_pos := Vector2(float(_player.get("x", 0.0)), float(_player.get("y", 0.0)))
	var saved := pos if precise else pos.snapped(Vector2(.5,.5))
	var changed: bool = old_map != map_id or (old_pos != saved and old_pos.distance_to(pos) >= min_move)
	changed = changed or float(_player.get("spawn_x", 0.0)) != spawn.x or float(_player.get("spawn_y", 0.0)) != spawn.y
	for k in extra.keys():
		if str(_player.get(k, "")) != str(extra[k]):
			changed = true
	if not changed:
		return
	_player = {"map_id": map_id, "x": saved.x, "y": saved.y, "spawn_x": spawn.x, "spawn_y": spawn.y}
	for k in extra.keys():
		_player[k] = extra[k]
	_master_dirty = true


func get_map_data(map_id: String) -> Dictionary:
	var raw: Variant = _maps.get(map_id, {})
	return (raw as Dictionary).duplicate(true) if typeof(raw) == TYPE_DICTIONARY else {}


## Alteração pontual. A cópia impede que a simulação mude uma transação já preparada.
func wildlife_update(map_id: String, uid: String, row: Dictionary) -> void:
	if not _maps.has(map_id):
		_maps[map_id] = {}
	var info: Dictionary = _maps[map_id]
	if _animal_json.has(map_id):
		_animal_json[map_id].erase(uid)
	if not info.has("wildlife_v1"):
		info["wildlife_v1"] = {}
	var records: Dictionary = info["wildlife_v1"]
	if row.is_empty():
		records.erase(uid)
	else:
		records[uid] = row.duplicate(true)
	_master_dirty = true


func set_map_value(map_id: String, key: String, value: Variant) -> void:
	var raw: Variant = _maps.get(map_id, {})
	var d: Dictionary = raw if typeof(raw) == TYPE_DICTIONARY else {}
	if d.has(key) and d[key] == value:
		return
	if key=="wildlife_v1":
		_animal_json.erase(map_id)
		d[key] = value.duplicate(true) if value is Dictionary else value
	else:
		d[key] = value
	_maps[map_id] = d
	_master_dirty = true


# ---------------------------------------------------------------- migração para o mundo novo (0.9.0)

## Leva um save das versões 1 a 3 para o mundo novo. Veja o cabeçalho. Roda uma vez: depois o arquivo é versão 4.
func _migrate_pre090() -> void:
	var from: int = loaded_version
	var now: int = int(Time.get_unix_time_from_system())
	# 1) cópia do arquivo inteiro, antes de qualquer mudança
	var backup_ok: bool = _store.backup_pre090_once(from)
	if not backup_ok:
		session.blocked = "Não foi possível proteger o mundo antes da migração."
		return
	# 2) separa o que é do mundo antigo; o que está dentro das cavernas (que não mudaram) fica
	var keep_rects: Array = _migration_cfg.get("keep_rects", [])
	var archived_structures: Dictionary = {}
	for sid in _structures.keys():
		var rec: Dictionary = _structures[sid]
		var p := Vector2(float(rec.get("x", 0.0)), float(rec.get("y", 0.0)))
		var keep: bool = false
		for r in keep_rects:
			if (r as Rect2).has_point(p):
				keep = true
				break
		if not keep:
			archived_structures[sid] = rec
	var archive_maps: Array = _migration_cfg.get("archive_maps", [])
	var archived_maps: Dictionary = {}
	for map_id in archive_maps:
		if _maps.has(str(map_id)):
			archived_maps[str(map_id)] = _maps[str(map_id)]
	var archive: Dictionary = {
		"version": 1,
		"world_id": world_id,
		"from_world_save_version": from,
		"archived_at": now,
		"reason": "0.9.0: mundo novo. Estes registros são do mapa antigo e não são carregados.",
		"nodes": _records.duplicate(true),
		"structures": archived_structures.duplicate(true),
		"player": _player.duplicate(true),
		"maps": archived_maps.duplicate(true),
	}
	var archive_path: String = _store.save_pre090_archive(world_id, archive)
	if archive_path == "":
		# sem o arquivo separado, os dados ficam guardados dentro do próprio arquivo do mundo (nada se perde)
		_extra["pre090_archive"] = archive
		push_warning("Mundo: o arquivo do mundo antigo não pôde ser gravado à parte; ficou dentro de world_save.json.")
	# 3) as regiões da superfície antiga saem do carregamento (a pasta é movida inteira)
	var moved: Dictionary = {}
	for map_id in archive_maps:
		var res: Dictionary = _store.archive_map_regions(world_id, str(map_id))
		moved[str(map_id)] = res
		if not bool(res.get("ok", false)):
			session.blocked = "Não foi possível arquivar as regiões antigas."
			return
		for key in session.current.files:
			if key.begins_with(str(map_id) + "/"):
				_retired.append(key)
	# 4) o mundo novo começa sem nada disso; o jogador vai para o ponto inicial
	var info: Dictionary = {
		"at": now,
		"from_version": from,
		"backup": backup_ok,
		"archive": archive_path if archive_path != "" else "world_save.json/pre090_archive",
		"archived_nodes": _records.size(),
		"archived_structures": archived_structures.size(),
		"kept_structures": _structures.size() - archived_structures.size(),
		"archived_region_files": 0,
	}
	for map_id in moved.keys():
		info["archived_region_files"] = int(info["archived_region_files"]) + int((moved[map_id] as Dictionary).get("files", 0))
	_records.clear()
	for sid in archived_structures.keys():
		_structures.erase(sid)
		_structure_json.erase(sid)
	for map_id in archived_maps.keys():
		_maps.erase(map_id)
	_player.clear()
	_migrations["pre090"] = info
	last_migration = info.duplicate()
	migration_notice = "Mundo novo (0.9.0): você está no Local do Acidente. Inventário, nível e equipamentos continuam; o que havia no mapa antigo foi guardado."
	# 5) grava já na versão 4 (se a gravação falhar agora, tenta de novo na próxima)
	_master_dirty = true
	if not save_now():
		session.blocked = "Migração interrompida. Reabra para tentar novamente."


# ---------------------------------------------------------------- gravação

## Dados do arquivo principal: só números, textos e booleanos.
func to_dict() -> Dictionary:
	var out: Dictionary = _extra.duplicate(true)
	out["version"] = WORLD_SAVE_VERSION
	out["world_id"] = world_id
	out["saved_at"] = int(Time.get_unix_time_from_system())
	out["nodes"] = _records.duplicate(true)
	out["structures"] = _structures.duplicate(true)
	out["player"] = _player.duplicate(true)
	out["maps"] = _maps.duplicate(true)
	out["storage"] = {"region_tiles": storage_region_tiles}
	if not _migrations.is_empty():
		out["migrations"] = _migrations.duplicate(true)
	return out


## 0.10.4: o conteúdo de to_dict() já como texto JSON (o que vai para o arquivo principal). Sem tabulação e sem
## copiar os dicionários (só leitura). As estruturas saem na mesma ordem de antes (ids em ordem alfabética, como o
## JSON.stringify fazia) e cada uma reaproveita o texto guardado se o registro não mudou. O arquivo continua um
## JSON com as mesmas chaves e valores: qualquer versão anterior lê do mesmo jeito.
func _append_maps(out: PackedByteArray, descriptors: Dictionary) -> bool:
	var first_map := true
	for id in descriptors:
		if not first_map:
			out.append(44)
		first_map = false
		out.append_array((JSON.stringify(id)+":").to_utf8_buffer())
		var meta: Dictionary = descriptors[id]
		if not _maps[id].has("wildlife_v1"):
			out.append_array(JSON.stringify(meta).to_utf8_buffer())
			continue
		out.append(123)
		if not meta.is_empty():
			var data := JSON.stringify(meta).to_utf8_buffer()
			out.append_array(data.slice(1,data.size()-1))
			out.append(44)
		out.append_array('"wildlife_v1":{'.to_utf8_buffer())
		if not _animal_json.has(id):
			_animal_json[id] = {}
		var cache: Dictionary = _animal_json[id]
		var rows: Dictionary = _maps[id].wildlife_v1
		var controls := 0
		var first := true
		for uid in rows:
			if not cache.has(uid):
				if not Schema.Wildlife.valid({uid:rows[uid]}):
					return false
				cache[uid] = (JSON.stringify(uid)+":"+JSON.stringify(rows[uid])).to_utf8_buffer()
			# A unicidade é uma propriedade do conjunto, inclusive nos acertos de cache.
			var row: Dictionary = rows[uid]
			if row.get("mounted",false) or row.get("tie")=="player":
				controls += 1
				if controls>1 or id!=_player.get("map_id","overworld"):
					return false
			if not first:
				out.append(44)
			first = false
			out.append_array(cache[uid])
		out.append_array("}}".to_utf8_buffer())
	return true


func master_bytes() -> PackedByteArray:
	var head: Dictionary = _extra.duplicate(false)
	head["version"] = WORLD_SAVE_VERSION
	head["world_id"] = world_id
	head["saved_at"] = int(Time.get_unix_time_from_system())
	head["nodes"] = _records
	head["player"] = _player
	var descriptors := {}
	for id in _maps:
		if not _maps[id] is Dictionary:
			return PackedByteArray()
		var meta: Dictionary = _maps[id].duplicate(false)
		if meta.has("wildlife_v1") and not meta.wildlife_v1 is Dictionary:
			return PackedByteArray()
		meta.erase("wildlife_v1")
		descriptors[id] = meta
	head["maps"] = descriptors
	head["storage"] = {"region_tiles": storage_region_tiles}
	if not _migrations.is_empty():
		head["migrations"] = _migrations
	# O cabeçalho é pequeno. Cada registro é validado ao entrar no cache UTF-8.
	head["structures"] = {}
	if not Schema.valid(Generation.WORLD, head, world_id):
		return PackedByteArray()
	head.erase("structures")
	head.erase("maps")
	var ids: Array = _structures.keys()
	ids.sort()
	var head_bytes: PackedByteArray = JSON.stringify(head).to_utf8_buffer()
	# tira o "}" final do cabeçalho e emenda as estruturas: ...,"structures":{"id":{...},"id2":{...}}}
	var out: PackedByteArray = head_bytes.slice(0, head_bytes.size() - 1)
	out.append_array(',"maps":{'.to_utf8_buffer())
	if not _append_maps(out, descriptors):
		return PackedByteArray()
	out.append_array('},"structures":{'.to_utf8_buffer())
	var first: bool = true
	for sid in ids:
		var rec: Dictionary = _structures[sid]
		var cached: Array = _structure_json.get(sid, [])
		if cached.size() != 2 or not is_same(cached[0], rec):
			if not Schema.structure(sid, rec):
				return PackedByteArray()
			cached = [rec, (JSON.stringify(str(sid)) + ":" + JSON.stringify(rec)).to_utf8_buffer()]
			_structure_json[sid] = cached
		if not first:
			out.append(44)   # ","
		first = false
		out.append_array(cached[1])
	out.append_array("}}".to_utf8_buffer())
	return out


## O mesmo de master_bytes(), como texto (testes e depuração).
func master_text() -> String:
	return master_bytes().get_string_from_utf8()


func _region_dict(key: String) -> Dictionary:
	var region: Dictionary = _regions.get(key, {"nodes": {}})
	var out: Dictionary = {}
	for k in region.keys():
		if str(k) != "nodes":
			out[k] = region[k]
	out["version"] = REGION_FILE_VERSION
	out["world_id"] = world_id
	out["key"] = key
	out["saved_at"] = int(Time.get_unix_time_from_system())
	out["nodes"] = (region.get("nodes", {}) as Dictionary).duplicate(true)
	return out


## Ações com custo ou recompensa incluem o personagem no mesmo commit.
func commit_action(operation: String) -> bool:
	var game := get_node("/root/Game")
	if game.session != session:
		return false
	var bytes := JSON.stringify(game.to_dict(), "\t").to_utf8_buffer()
	if not _commit(operation, {Generation.PLAYER: bytes}):
		return false
	game.player_committed()
	return true


func save_now() -> bool:
	return _commit("world", {})


func _commit(operation: String, changes: Dictionary) -> bool:
	if session == null or session.busy or session.blocked != "":
		return false
	before_commit.emit()
	if _timer != null:
		_timer.stop()
	for key in _region_dirty:
		changes[key] = JSON.stringify(_region_dict(key)).to_utf8_buffer()
	if _master_dirty:
		changes[Generation.WORLD] = master_bytes()
	var success := session.commit_serialized(changes, operation, _retired)
	stats.commit_us += session.commit_usec if not changes.is_empty() or not _retired.is_empty() else 0
	if not success:
		stats.failed += 1
		get_node("/root/Game").save_warning("Não foi possível salvar o mundo. Confira o armazenamento.")
		return false
	stats.commits += 1
	stats["region_writes"] = int(stats["region_writes"]) + _region_dirty.size()
	if _master_dirty:
		stats["master_writes"] = int(stats["master_writes"]) + 1
	_region_dirty.clear()
	request_maintenance()
	_retired.clear()
	_master_dirty = false
	structures_changed = false
	return true


## Preparar o último golpe sem exibir a queda nem modificar o nó antes do commit.
func commit_exhaustion(node: Node, when: int) -> bool:
	var id: String = node.get("node_id")
	if not _registered.has(id) or not node.get("persistence_enabled"):
		return false
	var key: String = _node_keys[id]
	var records: Dictionary = _records if key == "" else region_records(key)
	var previous: Variant = records.get(id)
	var dirty := _region_dirty.has(key)
	var master := _master_dirty
	var rec: Dictionary = node.call("to_record")
	rec.merge({"hp":0, "exhausted":true, "exhausted_at":when, "visual":"exhausted"}, true)
	records[id] = rec
	if key == "":
		_master_dirty = true
	else:
		_region_dirty[key] = true
	if commit_action("harvest"):
		return true
	if previous == null:
		records.erase(id)
	else:
		records[id] = previous
	_master_dirty = master
	if not dirty:
		_region_dirty.erase(key)
	return false


func _is_number(value: Variant) -> bool:
	return typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT


func _as_int(value: Variant, fallback: int) -> int:
	if typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT:
		return int(value)
	return fallback
