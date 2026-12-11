extends Node
## Estado do mundo: guarda o que mudou nos recursos coletáveis (vida restante, esgotado, aparência, hora
## do esgotamento) e grava num arquivo PRÓPRIO (user://world_save.json), separado do save do personagem.
##
## Cada recurso tem um ID estável (node_id). O mundo tem um world_id. Só recursos que mudaram são gravados;
## quando um recurso volta ao estado original, o registro dele é apagado. Registros de recursos que não
## existem mais no mapa (por exemplo, de uma versão futura) são preservados no arquivo.
##
## Preparado para o futuro (seed, chunks, servidor): tudo passa por IDs e por um dicionário simples;
## nada disso está implementado ainda.
##
## 0.6: seção própria "structures" para as estruturas colocadas pelo jogador (bancada de trabalho).
## 0.7: a mesma seção guarda a Bancada de Construção e as peças de construção (tipo "building_piece"), sem mudar
## o formato (continua versão 2). A 0.6.1 preserva esses registros sem mostrar (tipo desconhecido).
## Cada estrutura tem um ID único e estável e a posição em pixels de mundo. Arquivo da 0.5.1/0.5.2
## (versão 1, sem estruturas) continua aceito: os recursos são preservados e a lista de estruturas começa vazia.
## Estruturas de um tipo desconhecido (de uma versão futura) são preservadas no arquivo, sem aparecer.

const WorldStateStore = preload("res://scripts/world/world_state_store.gd")

## Versão do formato do arquivo do mundo. 1 = 0.5 a 0.5.2 (só recursos) | 2 = 0.6 (+ estruturas).
const WORLD_SAVE_VERSION := 2

@export var save_delay: float = 0.6

var world_id: String = "demo_world"
## Mensagem para o HUD quando o arquivo do mundo não pôde ser usado ("" = tudo certo).
var load_notice: String = ""

var _store: WorldStateStore
var _records: Dictionary = {}
## Estruturas colocadas: structure_id -> {"type", "item_id", "x", "y", "placed_at"}.
var _structures: Dictionary = {}
## Versão do arquivo carregado (0 = não havia arquivo).
var loaded_version: int = 0
var _registered: Dictionary = {}
var _timer: Timer
var _dirty: bool = false


func _ready() -> void:
	add_to_group("world_state")


## Prepara o estado do mundo (chame antes de registrar os recursos).
func setup(id: String) -> void:
	world_id = id
	_store = WorldStateStore.new()
	if _timer == null:
		_timer = Timer.new()
		_timer.one_shot = true
		add_child(_timer)
		_timer.timeout.connect(save_now)
	_records.clear()
	_structures.clear()
	_registered.clear()
	loaded_version = 0
	_dirty = false
	load_notice = ""
	_load()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if _dirty:
			save_now()


func _load() -> void:
	var result: Dictionary = _store.load_data()
	var status: int = int(result["status"])
	if status == WorldStateStore.Status.MISSING:
		return
	if status == WorldStateStore.Status.OK:
		var data: Dictionary = result["data"]
		if _accept(data):
			if loaded_version < WORLD_SAVE_VERSION and not _store.backup_v1():
				push_warning("Mundo: não foi possível guardar uma cópia do arquivo da versão anterior.")
			if loaded_version == 2 and not _store.backup_v2_once():
				push_warning("Mundo: não foi possível guardar a cópia de segurança da versão 2.")
			return
	_store.keep_invalid_copy()
	load_notice = "Save do mundo não pôde ser usado. Uma cópia foi guardada e o mundo começou do zero."
	push_warning("Mundo: save do mundo inválido ou de outro mundo; começando do zero (uma cópia foi guardada).")
	_records.clear()
	_structures.clear()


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
	for key in nodes.keys():
		var rec: Variant = nodes[key]
		if typeof(rec) != TYPE_DICTIONARY:
			push_warning("Mundo: registro inválido ignorado: " + str(key))
			continue
		_records[str(key)] = rec
	# Versão 1 (0.5.1/0.5.2) não tem estruturas: a lista começa vazia e o arquivo passa à versão 2 no próximo salvamento.
	if typeof(raw_structures) == TYPE_DICTIONARY:
		var structures: Dictionary = raw_structures
		for key in structures.keys():
			var srec: Variant = structures[key]
			if typeof(srec) != TYPE_DICTIONARY:
				push_warning("Mundo: estrutura inválida ignorada: " + str(key))
				continue
			var sd: Dictionary = srec
			if str(key) == "" or str(sd.get("type", "")) == "" or not _is_number(sd.get("x")) or not _is_number(sd.get("y")):
				push_warning("Mundo: estrutura incompleta ignorada: " + str(key))
				continue
			_structures[str(key)] = sd
	loaded_version = version
	return true


## Um recurso do mapa se apresenta ao estado do mundo. Verifica o ID e aplica o que foi salvo.
## Retorna false se o ID é vazio ou repetido (nesse caso o recurso NÃO é persistido, para não corromper o save).
func register_node(node: Node) -> bool:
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
	node.set("persistence_enabled", true)
	node.connect("state_changed", _on_node_changed.bind(node))
	if _records.has(id):
		var rec: Dictionary = _records[id]
		var data: Resource = node.get("data") as Resource
		var expected: String = str(data.get("resource_id")) if data != null else ""
		var saved_type: String = str(rec.get("resource_id", ""))
		if saved_type != "" and saved_type != expected:
			push_warning("Mundo: o registro '%s' é de '%s', mas o recurso do mapa é '%s'. Registro ignorado." % [id, saved_type, expected])
		else:
			node.call("apply_saved_state", rec)
	return true


func _on_node_changed(node: Node) -> void:
	update_node(node)


## Atualiza (ou apaga) o registro de um recurso e agenda a gravação.
func update_node(node: Node) -> void:
	if not bool(node.get("persistence_enabled")):
		return
	var id: String = str(node.get("node_id"))
	if id == "":
		return
	if bool(node.call("is_pristine")):
		_records.erase(id)
	else:
		_records[id] = node.call("to_record")
	_dirty = true
	if _timer != null and _timer.is_stopped():
		_timer.start(save_delay)


func get_record(node_id: String) -> Dictionary:
	if _records.has(node_id):
		return _records[node_id]
	return {}


func record_count() -> int:
	return _records.size()


# ---------------------------------------------------------------- estruturas (0.6)

## Cópia das estruturas salvas: {structure_id: registro}.
func get_structures() -> Dictionary:
	return _structures.duplicate(true)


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
	if structure_id == "" or str(record.get("type", "")) == "":
		return false
	_structures[structure_id] = record.duplicate(true)
	_dirty = true
	return true


func remove_structure(structure_id: String) -> void:
	if _structures.erase(structure_id):
		_dirty = true


## Dados do arquivo do mundo: só números, textos e booleanos.
func to_dict() -> Dictionary:
	return {
		"version": WORLD_SAVE_VERSION,
		"world_id": world_id,
		"saved_at": int(Time.get_unix_time_from_system()),
		"nodes": _records.duplicate(true),
		"structures": _structures.duplicate(true),
	}


func save_now() -> bool:
	if _store == null:
		return false
	if _timer != null:
		_timer.stop()
	var ok: bool = _store.save_data(to_dict())
	if ok:
		_dirty = false
	return ok


func _is_number(value: Variant) -> bool:
	return typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT


func _as_int(value: Variant, fallback: int) -> int:
	if typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT:
		return int(value)
	return fallback
