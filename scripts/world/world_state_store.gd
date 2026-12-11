extends RefCounted
## Armazenamento do estado do MUNDO (recursos já coletados). É um arquivo separado do save do personagem:
## só esta classe sabe ONDE e COMO o arquivo é gravado (no futuro pode virar outro formato ou um servidor).

enum Status { MISSING, OK, INVALID }

const PATH := "user://world_save.json"
const TMP_PATH := "user://world_save.tmp"
const INVALID_COPY_PREFIX := "user://world_save_invalido_"

var _copy_counter: int = 0


## Retorna {"status": Status, "data": Dictionary}.
func load_data() -> Dictionary:
	if not FileAccess.file_exists(PATH):
		return {"status": Status.MISSING, "data": {}}
	var file := FileAccess.open(PATH, FileAccess.READ)
	if file == null:
		push_warning("Mundo: não foi possível abrir o arquivo (erro %d)." % FileAccess.get_open_error())
		return {"status": Status.INVALID, "data": {}}
	var text: String = file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(text) != OK or typeof(json.data) != TYPE_DICTIONARY:
		push_warning("Mundo: arquivo corrompido ou em formato inesperado.")
		return {"status": Status.INVALID, "data": {}}
	var parsed: Dictionary = json.data
	return {"status": Status.OK, "data": parsed}


## Grava o dicionário como JSON (arquivo temporário primeiro, depois troca o oficial).
func save_data(data: Dictionary) -> bool:
	var text: String = JSON.stringify(data, "\t")
	var tmp := FileAccess.open(TMP_PATH, FileAccess.WRITE)
	if tmp == null:
		push_error("Mundo: não foi possível gravar o arquivo temporário (erro %d)." % FileAccess.get_open_error())
		return false
	tmp.store_string(text)
	tmp.close()
	if DirAccess.rename_absolute(TMP_PATH, PATH) == OK:
		return true
	var direct := FileAccess.open(PATH, FileAccess.WRITE)
	if direct == null:
		push_error("Mundo: não foi possível gravar o arquivo do mundo.")
		return false
	direct.store_string(text)
	direct.close()
	return true


## Guarda uma cópia do arquivo que não serviu (para não perder dados por engano).
## O nome tem a hora e um contador, então nenhuma cópia antiga é sobrescrita.
func keep_invalid_copy() -> void:
	if not FileAccess.file_exists(PATH):
		return
	var stamp: int = int(Time.get_unix_time_from_system())
	var target: String = "%s%d.json" % [INVALID_COPY_PREFIX, stamp]
	while FileAccess.file_exists(target):
		_copy_counter += 1
		target = "%s%d_%d.json" % [INVALID_COPY_PREFIX, stamp, _copy_counter]
	DirAccess.copy_absolute(PATH, target)


## 0.6: antes de o arquivo da versão 1 (0.5.1/0.5.2) ser regravado na versão 2, guarda uma cópia dele
## (uma vez só: se a cópia já existe, não é sobrescrita).
const V1_BACKUP_PATH := "user://world_save_v1_backup.json"


func backup_v1() -> bool:
	if not FileAccess.file_exists(PATH):
		return false
	if FileAccess.file_exists(V1_BACKUP_PATH):
		return true
	return DirAccess.copy_absolute(PATH, V1_BACKUP_PATH) == OK


## 0.7: cópia de segurança do arquivo do mundo da 0.6/0.6.1 (versão 2), feita uma vez antes de a 0.7 gravar
## peças de construção nele. O formato continua o mesmo (versão 2); a cópia é só por precaução.
const V2_BACKUP_PATH := "user://world_save_v2_backup.json"


func backup_v2_once() -> bool:
	if not FileAccess.file_exists(PATH):
		return false
	if FileAccess.file_exists(V2_BACKUP_PATH):
		return true
	return DirAccess.copy_absolute(PATH, V2_BACKUP_PATH) == OK
