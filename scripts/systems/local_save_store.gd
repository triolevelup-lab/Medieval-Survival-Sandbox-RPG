extends RefCounted
## Armazenamento local do save (arquivo JSON em user://). É só esta classe que sabe ONDE e COMO salvar:
## no futuro ela pode ser trocada por outra (por exemplo, um servidor) sem mexer no resto do jogo.
## 0.8.0: os caminhos passam por SavePaths.resolve() (iguais aos de antes no jogo; pasta separada só nos testes).
## 0.10.4: cópia da gravação anterior ao lado do save (user://save_game.bak). A cada gravação o temporário é
## conferido, o save que estava valendo vira o .bak e o novo assume o lugar. Se o save sumir ou não puder ser lido,
## load_fallbacks() devolve as alternativas (temporário completo e .bak) para o personagem não recomeçar do zero.

const SavePaths = preload("res://scripts/systems/save_paths.gd")

enum Status { MISSING, OK, INVALID }

const SAVE_PATH := "user://save_game.json"
const TMP_PATH := "user://save_game.tmp"
const INVALID_COPY_PREFIX := "user://save_game_invalido_"
## 0.10.4: cópia da gravação anterior.
const BAK_PATH := "user://save_game.bak"
## Cópia do save no formato antigo (versão 1), feita uma única vez antes da migração para a versão 2.
const V1_BACKUP_PATH := "user://save_game_v1_backup.json"


## Retorna {"status": Status, "data": Dictionary}.
func load_data() -> Dictionary:
	return _load_file(SavePaths.resolve(SAVE_PATH))


## 0.10.4: alternativas ao save (temporário completo e .bak) que podem ser lidas, da mais nova para a mais antiga:
## o temporário só sobra de uma gravação interrompida (se é um JSON completo, é a mais recente), depois o .bak.
## Cada item: {"path", "data", "saved_at", "order"}.
func load_fallbacks() -> Array:
	var out: Array = []
	var order: int = 0
	for p in [SavePaths.resolve(TMP_PATH), SavePaths.resolve(BAK_PATH)]:
		order += 1
		if not FileAccess.file_exists(p):
			continue
		var r: Dictionary = _load_file(p)
		if int(r["status"]) != Status.OK:
			continue
		var d: Dictionary = r["data"]
		var at: Variant = d.get("saved_at", 0)
		var saved_at: int = int(at) if typeof(at) == TYPE_INT or typeof(at) == TYPE_FLOAT else 0
		out.append({"path": p, "data": d, "saved_at": saved_at, "order": order})
	return out


## 0.10.4: o save que não pôde ser usado sai do caminho (vira user://save_game_invalido_<hora>.json; nada é
## apagado), para a próxima gravação não transformar o arquivo ruim em .bak.
func set_aside_invalid() -> String:
	var path: String = SavePaths.resolve(SAVE_PATH)
	if not FileAccess.file_exists(path):
		return ""
	var stamp: int = int(Time.get_unix_time_from_system())
	var target: String = SavePaths.resolve("%s%d.json" % [INVALID_COPY_PREFIX, stamp])
	var n: int = 0
	while FileAccess.file_exists(target):
		n += 1
		target = SavePaths.resolve("%s%d_%d.json" % [INVALID_COPY_PREFIX, stamp, n])
	if DirAccess.rename_absolute(path, target) == OK:
		return target
	return target if DirAccess.copy_absolute(path, target) == OK else ""


func _load_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"status": Status.MISSING, "data": {}}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("Save: não foi possível abrir o arquivo (erro %d)." % FileAccess.get_open_error())
		return {"status": Status.INVALID, "data": {}}
	var text: String = file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(text) != OK or typeof(json.data) != TYPE_DICTIONARY:
		push_warning("Save: arquivo corrompido ou em formato inesperado.")
		return {"status": Status.INVALID, "data": {}}
	var parsed: Dictionary = json.data
	return {"status": Status.OK, "data": parsed}


## Grava o dicionário como JSON. Escreve num arquivo temporário e só depois troca o arquivo oficial.
## 0.10.4: o temporário é conferido (tamanho completo) antes da troca; o save que estava valendo vira o .bak.
## Se o temporário ficou incompleto (ex.: disco cheio), nada muda e a função retorna false.
func save_data(data: Dictionary) -> bool:
	var bytes: PackedByteArray = JSON.stringify(data, "\t").to_utf8_buffer()
	var tmp := FileAccess.open(SavePaths.resolve(TMP_PATH), FileAccess.WRITE)
	if tmp == null:
		push_error("Save: não foi possível gravar o arquivo temporário (erro %d)." % FileAccess.get_open_error())
		return false
	tmp.store_buffer(bytes)
	tmp.close()
	var check := FileAccess.open(SavePaths.resolve(TMP_PATH), FileAccess.READ)
	var written: int = check.get_length() if check != null else -1
	if check != null:
		check.close()
	if written != bytes.size():
		push_error("Save: o arquivo temporário ficou incompleto (%d de %d bytes); o save atual não foi trocado." % [written, bytes.size()])
		return false
	var rotated: bool = false
	if FileAccess.file_exists(SavePaths.resolve(SAVE_PATH)):
		rotated = DirAccess.rename_absolute(SavePaths.resolve(SAVE_PATH), SavePaths.resolve(BAK_PATH)) == OK
	if DirAccess.rename_absolute(SavePaths.resolve(TMP_PATH), SavePaths.resolve(SAVE_PATH)) == OK:
		return true
	# Alguns sistemas não trocam um arquivo existente: grava direto como alternativa.
	var direct := FileAccess.open(SavePaths.resolve(SAVE_PATH), FileAccess.WRITE)
	if direct == null:
		push_error("Save: não foi possível gravar o arquivo de save.")
		if rotated and not FileAccess.file_exists(SavePaths.resolve(SAVE_PATH)):
			DirAccess.rename_absolute(SavePaths.resolve(BAK_PATH), SavePaths.resolve(SAVE_PATH))   # desfaz a troca
		return false
	direct.store_buffer(bytes)
	direct.close()
	return true


## Guarda uma cópia de um save que não pôde ser lido (para não perder dados por engano).
## Cada cópia tem nome próprio (com a hora), então uma cópia antiga nunca é sobrescrita.
func keep_invalid_copy() -> void:
	if not FileAccess.file_exists(SavePaths.resolve(SAVE_PATH)):
		return
	var stamp: int = int(Time.get_unix_time_from_system())
	DirAccess.copy_absolute(SavePaths.resolve(SAVE_PATH), SavePaths.resolve("%s%d.json" % [INVALID_COPY_PREFIX, stamp]))


## Antes de migrar um save antigo, guarda uma cópia dele (só se ainda não existir uma cópia).
## Retorna true se a cópia existe ao final (já existia ou foi criada agora).
func backup_before_migration() -> bool:
	if FileAccess.file_exists(SavePaths.resolve(V1_BACKUP_PATH)):
		return true
	if not FileAccess.file_exists(SavePaths.resolve(SAVE_PATH)):
		return false
	return DirAccess.copy_absolute(SavePaths.resolve(SAVE_PATH), SavePaths.resolve(V1_BACKUP_PATH)) == OK
