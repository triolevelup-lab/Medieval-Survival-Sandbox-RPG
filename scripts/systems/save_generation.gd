extends RefCounted
## Uma sessão por mundo. Arquivos JSON públicos são projeções da geração confirmada.
## Os dois índices alternados referenciam imagens imutáveis por SHA-256.
const Paths = preload("res://scripts/systems/save_paths.gd")
const Schema = preload("res://scripts/systems/save_schema.gd")
const PLAYER = Schema.PLAYER
const WORLD = Schema.WORLD

var world_id: String
var root: String
var meta: String
var current: Dictionary = {}
var recovered: Dictionary = {}
var blocked := ""
var busy := false
var _tiles := 32
var recovery_usec := 0
var commit_usec := 0
var fault := ""  # apenas em --test-saves, armado explicitamente pelo teste
var stop_at := ""


func _init(id: String) -> void:
	world_id = id
	root = Paths.root() if id == "demo_world" else Paths.root() + "worlds/" + id.sha256_text() + "/"
	meta = root + "generations/"


func path(key: String) -> String:
	if key == PLAYER or key == WORLD:
		return root + key
	return root + "world/" + world_id + "/" + key + ".json"


func _slot(n: int) -> String:
	return meta + "index%d" % (n % 2)


func _blob(hash_id: String) -> String:
	return meta + hash_id + ".data"


static func digest(bytes: PackedByteArray) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	return ctx.finish().hex_encode()


static func read(file: String) -> PackedByteArray:
	if not FileAccess.file_exists(file):
		return PackedByteArray()
	return FileAccess.get_file_as_bytes(file)


func _point(label: String) -> bool:
	if not Paths.is_test_mode():
		return false
	if stop_at == label:
		print("STOP ", label)
		OS.kill(OS.get_process_id())
	return fault == label


func _fail(message: String) -> bool:
	blocked = message
	push_error(message)
	return false


static func write_verified(file: String, bytes: PackedByteArray, cut := false) -> bool:
	if bytes.is_empty() or DirAccess.make_dir_recursive_absolute(file.get_base_dir()) != OK:
		return false
	var f := FileAccess.open(file, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(bytes.slice(0, bytes.size() / 2) if cut else bytes)
	f.flush()
	var ok := f.get_error() == OK and f.get_position() == bytes.size()
	f.close()
	return ok and read(file) == bytes


static func replace(file: String, bytes: PackedByteArray) -> bool:
	var tmp := file + ".writing"
	return write_verified(tmp, bytes) and DirAccess.rename_absolute(tmp, file) == OK


func _preserve(file: String) -> bool:
	if not FileAccess.file_exists(file):
		return true
	var prefix := file.get_basename() + "_invalido_"
	var target := prefix + Crypto.new().generate_random_bytes(12).hex_encode() + ".json"
	return DirAccess.rename_absolute(file, target) == OK


func _decode(file: String) -> Dictionary:
	var envelope := Schema.parse(read(file))
	if not envelope.get("body") is String or envelope.body.sha256_text() != envelope.get("sha256"):
		return {}
	var d := Schema.parse(envelope.body.to_utf8_buffer())
	if Schema.number(d.get("format")) and d.format > 1:
		_fail("Índice de uma versão mais nova. Atualize o jogo.")
		return {}
	if d.get("format") != 1 or d.get("world_id") != world_id or not Schema.integer(d.get("seq")) or d.seq < 0 or not d.get("files") is Dictionary:
		return {}
	if d.seq > 0 and (not d.get("id") is String or d.id.length() != 32 or d.files.is_empty()):
		return {}
	for key in d.files:
		if key not in [PLAYER, WORLD] and not Schema.region_key(key):
			return {}
		var h: Variant = d.files[key]
		if not h is String or h.length() != 64 or not h.is_valid_hex_number(false):
			return {}
	return d


func _encode(d: Dictionary) -> PackedByteArray:
	var body := JSON.stringify(d)
	return JSON.stringify({"body":body,"sha256":body.sha256_text()}).to_utf8_buffer()


func _known_files() -> Array:
	var keys := []
	for key in [PLAYER, WORLD]:
		if FileAccess.file_exists(path(key)):
			keys.append(key)
	var base := root + "world/" + world_id
	if DirAccess.dir_exists_absolute(base):
		for map in DirAccess.get_directories_at(base):
			if map == "_pre090":
				continue
			for file in DirAccess.get_files_at(base + "/" + map):
				var key := map + "/" + file.get_basename()
				if file.ends_with(".json") and Schema.region_key(key):
					keys.append(key)
	return keys


func _snapshot(key: String, expected: String) -> String:
	var file := path(key)
	for source in [file, file.get_basename()+".bak", _blob(expected), file.get_basename()+".tmp"]:
		if FileAccess.file_exists(source) and FileAccess.get_sha256(source) == expected:
			return source
	return ""


func _candidate(d: Dictionary, select := false) -> bool:
	var tiles := 32
	var keys: Array = d.files.keys()
	if d.files.has(WORLD):
		keys.erase(WORLD)
		keys.push_front(WORLD)
	for key in keys:
		var source := _snapshot(key, d.files[key])
		if source.is_empty():
			return false
		var data := Schema.parse(read(source))
		if not Schema.valid(key, data, world_id, tiles):
			return false
		if key == WORLD:
			tiles = int(data.get("storage", {}).get("region_tiles", 32))
	if select:
		_tiles = tiles
	return true


func _store_image(h: String, bytes: PackedByteArray) -> bool:
	var target := _blob(h)
	if FileAccess.file_exists(target):
		if FileAccess.get_sha256(target) == h:
			return true
		if not _preserve(target):
			return false
	return replace(target, bytes)


func _restore(key: String) -> bool:
	var file := path(key)
	if not current.files.has(key):
		return _preserve(file)
	var expected: String = current.files[key]
	var source := _snapshot(key, expected)
	if source.is_empty():
		return false
	var bytes := read(source)
	if bytes.is_empty() or not _store_image(expected, bytes):
		return false
	if source != file:
		if Schema.future(key, Schema.parse(read(file))) or not _preserve(file):
			return false
		_point("recovery")
		if not replace(file, bytes):
			return false
		recovered[key] = source
	return true


## Conferir novamente se um arquivo distante mudou após a abertura.
func checked(key: String) -> Dictionary:
	if blocked != "" or not current.has("files"):
		return {}
	var file := path(key)
	if not current.files.has(key):
		if FileAccess.file_exists(file):
			_fail("Arquivo sem geração confirmada. A partida foi interrompida.")
		return {}
	var bytes := read(file)
	if bytes.is_empty() or digest(bytes) != current.files[key]:
		if not _restore(key):
			_fail("Não foi possível recuperar a partida. Arquivos preservados.")
			return {}
		bytes = read(file)
	var data := Schema.parse(bytes)
	if not Schema.valid(key, data, world_id, _tiles):
		_fail("Dados de salvamento incompatíveis. Arquivos preservados.")
		return {}
	return data


func open() -> bool:
	var start := Time.get_ticks_usec()
	var ok := _open()
	recovery_usec = Time.get_ticks_usec() - start
	return ok


func _open() -> bool:
	if busy or blocked != "":
		return false
	current = {}
	recovered.clear()
	if not Schema.name_ok(world_id):
		return _fail("Identificador de mundo inválido.")
	var keys := _known_files()
	var choices: Array = []
	var initialized := false
	var invalid_index := false
	for n in 2:
		if FileAccess.file_exists(_slot(n)):
			initialized = true
			var d := _decode(_slot(n))
			if not d.is_empty() and int(d.seq) % 2 == n:
				choices.append(d)
			else:
				invalid_index = true
	if blocked != "":
		return false
	if not initialized:
		if world_id != "demo_world" and keys.is_empty():
			# A 0.10.4 tinha um único personagem, sem ID de mundo. Uma pasta
			# regional avulsa não permite saber a qual inventário ela pertence.
			var legacy := Paths.root()
			if DirAccess.dir_exists_absolute(legacy + "world/" + world_id) or Schema.parse(read(legacy + WORLD)).get("world_id") == world_id:
				return _fail("Mundo antigo fora da pasta atual. Arquivos preservados para conferência.")
		return _adopt(keys)
	choices.sort_custom(func(a,b): return a.seq > b.seq)
	for d in choices:
		if d.files.is_empty():
			# Uma instalação interrompida antes do primeiro personagem pode ser retomada.
			var draft := _decode(_slot(1) + ".next")
			if invalid_index or choices.size() > 1 or (not keys.is_empty() and (keys != [PLAYER] or draft.get("files",{}).get(PLAYER) != FileAccess.get_sha256(path(PLAYER)))):
				continue
		if _candidate(d, true):
			current = d
			break
	if blocked != "":
		return false
	if current.is_empty():
		return _fail("Nenhuma geração íntegra encontrada. Os arquivos foram preservados.")
	if invalid_index or current.seq != choices[0].seq:
		recovered["index"] = "geração verificada %d" % int(current.seq)
	# Verificar todos os arquivos desconhecidos antes de tocar no primeiro.
	for key in keys:
		if current.files.get(key, "") != FileAccess.get_sha256(path(key)):
			if Schema.future(key, Schema.parse(read(path(key)))):
				return _fail("Save mais novo que esta versão. Atualize o jogo.")
	for key in current.files:
		if not _restore(key):
			return _fail("Não foi possível restaurar a partida completa.")
	for key in keys:
		if not current.files.has(key):
			if not _restore(key):
				return _fail("Não foi possível isolar uma gravação incompleta.")
			recovered[key] = "geração anterior"
	if not FileAccess.file_exists(meta + "initialized") and not replace(meta + "initialized", world_id.to_utf8_buffer()):
		return _fail("Não foi possível registrar a pasta do mundo.")
	if not recovered.is_empty():
		push_warning("Partida recuperada de uma cópia verificada.")
	_collect()
	return true


## 0.10.7: cópias de um arquivo antigo, da mais nova para a mais antiga, na ordem em que a 0.10.4 as lia. O .tmp só
## sobra de uma gravação interrompida e, completo, é a mais recente; o .bak é a gravação anterior.
func _legacy_copies(key: String) -> Array:
	var base := path(key).get_basename()
	return [base + ".tmp", base + ".bak"]


func _has_legacy_copy(key: String) -> bool:
	for copy in _legacy_copies(key):
		if FileAccess.file_exists(copy):
			return true
	return false


## Primeira abertura de uma pasta sem índices (save da 0.10.4 ou anterior).
## 0.10.7: arquivo principal inválido ou ausente não trava mais de cara. Antes de travar, a adoção tenta as cópias
## do próprio arquivo (.tmp e depois .bak), com a mesma validação do save_schema.gd. Nada é tocado antes de o
## conjunto inteiro passar na conferência. Depois, o principal com problema e as cópias desse arquivo que não passaram
## são guardados de lado (_invalido_), para a próxima gravação não escrever por cima deles. A cópia usada e as outras
## cópias boas ficam onde estavam. A trava continua sendo o último recurso.
## Limite conhecido: uma cópia .bak é a gravação anterior daquele arquivo, e a 0.10.4 gravava personagem e mundo
## separados. A última ação pode ter ficado de fora. O aviso na tela diz isso.
func _adopt(keys: Array) -> bool:
	# Sem índices, só o conjunto principal legado pode ser identificado.
	if DirAccess.dir_exists_absolute(meta):
		for file in DirAccess.get_files_at(meta):
			if file == "initialized":
				return _fail("Índices ausentes. Partida preservada.")
	# Principal ausente com cópia ao lado: a 0.10.4 parou entre as duas trocas de nome.
	var orphans := []
	for key in [PLAYER, WORLD]:
		if not keys.has(key) and _has_legacy_copy(key):
			orphans.append(key)
	var base := root + "world/" + world_id
	if DirAccess.dir_exists_absolute(base):
		for map in DirAccess.get_directories_at(base):
			if map == "_pre090":
				continue
			for file in DirAccess.get_files_at(base + "/" + map):
				var key := map + "/" + file.get_basename()
				if file.get_extension() in ["bak", "tmp"] and Schema.region_key(key) and not keys.has(key) and not orphans.has(key):
					orphans.append(key)
	# Ordem de sempre: personagem, mundo (dá o tamanho das regiões) e regiões.
	var order := []
	for key in [PLAYER, WORLD]:
		if keys.has(key) or orphans.has(key):
			order.append(key)
	for key in keys + orphans:
		if key != PLAYER and key != WORLD:
			order.append(key)
	if not order.has(WORLD) and not order.is_empty() and order != [PLAYER]:
		return _fail("Mundo antigo ausente. Regiões preservadas.")
	if order.has(WORLD) and not order.has(PLAYER):
		return _fail("Personagem ausente. O mundo foi preservado.")
	for key in order:
		for sidecar in _legacy_copies(key):
			if Schema.future(key, Schema.parse(read(sidecar))):
				return _fail("Uma cópia do save pertence a uma versão mais nova.")
		if Schema.future(key, Schema.parse(read(path(key)))):
			return _fail("Save de uma versão mais nova. Atualize o jogo.")
	var files := {}
	var images := {}
	var copies := {}
	var broken := {}
	for key in order:
		var bytes := read(path(key))
		var data := Schema.parse(bytes)
		if not Schema.valid(key, data, world_id, _tiles):
			var source := ""
			broken[key] = []
			for copy in _legacy_copies(key):
				if not FileAccess.file_exists(copy):
					continue
				var alt := read(copy)
				var alt_data := Schema.parse(alt)
				if not Schema.valid(key, alt_data, world_id, _tiles):
					broken[key].append(copy)
				elif source.is_empty():
					source = copy
					bytes = alt
					data = alt_data
			if source.is_empty():
				if keys.has(key):
					return _fail("Save antigo inválido ou de outro mundo. Originais preservados.")
				if key == PLAYER or key == WORLD:
					return _fail("Save antigo incompleto. Preserve a pasta para recuperação.")
				return _fail("Região antiga incompleta. Nenhuma cópia foi substituída.")
			copies[key] = source
		if key == WORLD:
			_tiles = int(data.get("storage", {}).get("region_tiles", 32))
		files[key] = digest(bytes)
		images[key] = bytes
	# Tudo conferido. Só agora a cópia assume o lugar do principal, que é guardado de lado se existir, junto com as
	# cópias estragadas do mesmo arquivo.
	for key in copies:
		for copy in broken[key]:
			if not _preserve(copy):
				return _fail("Falha ao recuperar o save antigo. Arquivos preservados.")
		if not _preserve(path(key)) or not replace(path(key), images[key]):
			return _fail("Falha ao recuperar o save antigo. Arquivos preservados.")
		recovered[key] = copies[key]
	if not copies.is_empty():
		var names := PackedStringArray()
		for key in copies:
			names.append(String(copies[key]).get_file())
		recovered["legacy"] = ", ".join(names)
		push_warning("Save antigo recuperado de cópias: " + ", ".join(names))
	for key in files:
		var bytes := read(path(key))
		if digest(bytes) != files[key] or not _store_image(files[key], bytes):
			return _fail("Falha ao copiar o save antigo.")
	current = {"format":1,"world_id":world_id,"seq":0,"files":files,"operation":"legacy"}
	if not replace(_slot(0), _encode(current)):
		return _fail("Não foi possível proteger a partida inicial.")
	if not replace(meta + "initialized", world_id.to_utf8_buffer()):
		return _fail("Falha ao registrar a pasta da partida.")
	return true


func _collect() -> void:
	var keep := {}
	for n in 2:
		var index := _decode(_slot(n))
		if index.is_empty() and FileAccess.file_exists(_slot(n)):
			return
		for h in index.get("files",{}).values():
			keep[h] = true
	for file in DirAccess.get_files_at(meta):
		if file.ends_with(".data") and file.get_basename().length() == 64 and not keep.has(file.get_basename()):
			if DirAccess.remove_absolute(meta+file) != OK:
				push_warning("Não foi possível limpar uma réplica antiga.")

## changes contém imagens finais serializadas, nunca incrementos a reaplicar.
func commit(changes: Dictionary, operation: String) -> bool:
	if changes.has(WORLD) and not Schema.valid(WORLD, Schema.parse(changes[WORLD]), world_id):
		return false
	return commit_serialized(changes, operation, [])


## Somente para o serializador incremental que já validou o cabeçalho e cada peça.
func commit_serialized(changes: Dictionary, operation: String, retired: Array) -> bool:
	if busy or blocked != "" or current.is_empty():
		return false
	if changes.is_empty() and retired.is_empty():
		return true
	busy = true
	var start := Time.get_ticks_usec()
	var touched := []
	var ok := _publish(changes, operation, retired, touched)
	if not ok:
		for key in touched:
			if not _restore(key):
				_fail("A gravação foi interrompida. Reabra a partida para recuperar a cópia.")
		push_warning("Transação cancelada: " + operation)
	commit_usec = Time.get_ticks_usec() - start
	busy = false
	return ok


func _publish(changes: Dictionary, operation: String, retired: Array, touched: Array) -> bool:
	if _point("before"):
		return false
	var seq := int(current.seq) + 1
	var prior := _decode(_slot(seq - 1))
	if prior.is_empty() or prior.seq != current.seq or prior.files != current.files or prior.get("id") != current.get("id"):
		return _fail("A partida mudou em outra sessão. Reabra o jogo.")
	var files: Dictionary = current.files.duplicate()
	for key in retired:
		files.erase(key)
	var target := _slot(seq)
	var old := _decode(target)
	if blocked != "" or old.get("seq", -1) >= seq and _candidate(old):
		return _fail("Já existe uma gravação posterior. Reabra a partida.")
	for key in changes:
		if key not in [PLAYER, WORLD] and not Schema.region_key(key):
			return false
		var bytes: PackedByteArray = changes[key]
		if bytes.is_empty():
			return false
		# WorldState valida cabeçalho e registros no momento de serializar.
		if key != WORLD and not Schema.valid(key, Schema.parse(bytes), world_id, _tiles):
			return false
		files[key] = digest(bytes)
	var next := {"format":1,"world_id":world_id,"seq":seq,"files":files,"operation":operation,
		"id":Crypto.new().generate_random_bytes(16).hex_encode()}
	var intent := target + ".next"
	if not write_verified(intent, _encode(next)) or _decode(intent).get("id") != next.id or _point("intent"):
		return false
	for key in changes:
		var file := path(key)
		var tmp := file.get_basename()+".tmp"
		if Paths.is_test_mode() and stop_at == "partial":
			write_verified(tmp, changes[key], true)
			_point("partial")
			return false
		if _point("open") or not write_verified(tmp, changes[key], _point("short")):
			return false
		if _point("staged") or not _store_image(files[key], changes[key]):
			return false
		if _point("validate"):  # write_verified já comparou cada byte
			return false
	if _point("verified"):
		return false
	for key in changes:
		var file := path(key)
		if FileAccess.file_exists(file):
			if FileAccess.get_sha256(file) != current.files.get(key,""):
				return _fail("O arquivo da partida mudou. Reabra para recuperar a cópia.")
			if DirAccess.rename_absolute(file, file.get_basename()+".bak") != OK:
				return false
		touched.append(key)
		if _point("rename") or DirAccess.rename_absolute(file.get_basename()+".tmp", file) != OK:
			return false
		if _point("published"):
			return false
	# Único ponto de commit. Até aqui a geração anterior pode ser reposta integralmente.
	if _point("commit") or DirAccess.rename_absolute(intent, target) != OK:
		return false
	current = next
	_point("committed")
	# Só descartar imagens que não pertencem a nenhum dos dois índices.
	var keep := {}
	for h in files.values() + prior.files.values():
		keep[h] = true
	_point("cleanup")
	for h in old.get("files",{}).values():
		if not keep.has(h) and FileAccess.file_exists(_blob(h)):
			if DirAccess.remove_absolute(_blob(h)) != OK:
				push_warning("Réplica antiga mantida em disco.")
	return true
