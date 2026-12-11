extends RefCounted
## Armazenamento do estado do MUNDO (recursos já coletados). É um arquivo separado do save do personagem:
## só esta classe sabe ONDE e COMO o arquivo é gravado (no futuro pode virar outro formato ou um servidor).
##
## 0.8.0: além do arquivo principal (mesmo caminho de antes, user://world_save.json), os registros dos recursos do
## mundo grande ficam em arquivos pequenos, um por REGIÃO DE ARMAZENAMENTO:
##   user://world/<world_id>/<mapa>/r_<x>_<y>.json
## Só a região que mudou é regravada. Todos os arquivos usam a mesma gravação segura (temporário + troca).

const SavePaths = preload("res://scripts/systems/save_paths.gd")

enum Status { MISSING, OK, INVALID }

const PATH := "user://world_save.json"
const TMP_PATH := "user://world_save.tmp"
const INVALID_COPY_PREFIX := "user://world_save_invalido_"
## 0.8.0: pasta dos arquivos por região (dentro dela: <world_id>/<mapa>/r_<x>_<y>.json).
const REGION_ROOT := "user://world/"

var _copy_counter: int = 0


## Retorna {"status": Status, "data": Dictionary}.
func load_data() -> Dictionary:
	return _load_json(SavePaths.resolve(PATH), "Mundo")


## Grava o dicionário como JSON (arquivo temporário primeiro, depois troca o oficial).
func save_data(data: Dictionary) -> bool:
	return _save_json(SavePaths.resolve(PATH), SavePaths.resolve(TMP_PATH), data, "Mundo")


## Guarda uma cópia do arquivo que não serviu (para não perder dados por engano).
## O nome tem a hora e um contador, então nenhuma cópia antiga é sobrescrita.
func keep_invalid_copy() -> void:
	_keep_copy(SavePaths.resolve(PATH), SavePaths.resolve(INVALID_COPY_PREFIX))


## 0.6: antes de o arquivo da versão 1 (0.5.1/0.5.2) ser regravado na versão 2, guarda uma cópia dele
## (uma vez só: se a cópia já existe, não é sobrescrita).
const V1_BACKUP_PATH := "user://world_save_v1_backup.json"


func backup_v1() -> bool:
	return _backup_once(V1_BACKUP_PATH)


## 0.7: cópia de segurança do arquivo do mundo da 0.6/0.6.1 (versão 2), feita uma vez antes de a 0.7 gravar
## peças de construção nele. O formato continua o mesmo (versão 2); a cópia é só por precaução.
const V2_BACKUP_PATH := "user://world_save_v2_backup.json"


func backup_v2_once() -> bool:
	return _backup_once(V2_BACKUP_PATH)


## 0.8.0: cópia do arquivo da 0.7.x (versão 2) feita UMA vez, antes da primeira gravação na versão 3.
const V2_PRE080_BACKUP_PATH := "user://world_save_v2_pre080_backup.json"


func backup_v2_pre080_once() -> bool:
	return _backup_once(V2_PRE080_BACKUP_PATH)


# ---------------------------------------------------------------- regiões de armazenamento (0.8.0)

## Caminho do arquivo de uma região. `key` = "<mapa>/r_<x>_<y>" (montado pelo WorldState).
func region_path(world_id: String, key: String) -> String:
	return SavePaths.resolve(REGION_ROOT) + world_id.validate_filename() + "/" + key + ".json"


func region_exists(world_id: String, key: String) -> bool:
	return FileAccess.file_exists(region_path(world_id, key))


## Retorna {"status": Status, "data": Dictionary}.
func load_region(world_id: String, key: String) -> Dictionary:
	return _load_json(region_path(world_id, key), "Região " + key)


func save_region(world_id: String, key: String, data: Dictionary) -> bool:
	var path: String = region_path(world_id, key)
	var dir: String = path.get_base_dir()
	if not DirAccess.dir_exists_absolute(dir):
		var err: int = DirAccess.make_dir_recursive_absolute(dir)
		if err != OK:
			push_error("Mundo: não foi possível criar a pasta %s (erro %d)." % [dir, err])
			return false
	return _save_json(path, path.get_basename() + ".tmp", data, "Região " + key)


## Guarda uma cópia de um arquivo de região ilegível (o conteúdo nunca é apagado sem cópia).
func keep_invalid_region_copy(world_id: String, key: String) -> void:
	var path: String = region_path(world_id, key)
	_keep_copy(path, path.get_basename() + "_invalido_")


## Lista as chaves de região gravadas de um mapa (ex.: ["overworld/r_0_0", ...]). Usado pelas ferramentas e testes.
func list_regions(world_id: String, map_id: String) -> PackedStringArray:
	var out := PackedStringArray()
	var dir_path: String = SavePaths.resolve(REGION_ROOT) + world_id.validate_filename() + "/" + map_id
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return out
	for f in dir.get_files():
		if f.begins_with("r_") and f.ends_with(".json"):
			out.append(map_id + "/" + f.get_basename())
	return out


# ---------------------------------------------------------------- utilitários

func _load_json(path: String, label: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"status": Status.MISSING, "data": {}}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("%s: não foi possível abrir o arquivo (erro %d)." % [label, FileAccess.get_open_error()])
		return {"status": Status.INVALID, "data": {}}
	var text: String = file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(text) != OK or typeof(json.data) != TYPE_DICTIONARY:
		push_warning("%s: arquivo corrompido ou em formato inesperado." % label)
		return {"status": Status.INVALID, "data": {}}
	var parsed: Dictionary = json.data
	return {"status": Status.OK, "data": parsed}


func _save_json(path: String, tmp_path: String, data: Dictionary, label: String) -> bool:
	var text: String = JSON.stringify(data, "\t")
	var tmp := FileAccess.open(tmp_path, FileAccess.WRITE)
	if tmp == null:
		push_error("%s: não foi possível gravar o arquivo temporário (erro %d)." % [label, FileAccess.get_open_error()])
		return false
	tmp.store_string(text)
	tmp.close()
	if DirAccess.rename_absolute(tmp_path, path) == OK:
		return true
	var direct := FileAccess.open(path, FileAccess.WRITE)
	if direct == null:
		push_error("%s: não foi possível gravar o arquivo." % label)
		return false
	direct.store_string(text)
	direct.close()
	return true


func _keep_copy(path: String, prefix: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var stamp: int = int(Time.get_unix_time_from_system())
	var target: String = "%s%d.json" % [prefix, stamp]
	while FileAccess.file_exists(target):
		_copy_counter += 1
		target = "%s%d_%d.json" % [prefix, stamp, _copy_counter]
	DirAccess.copy_absolute(path, target)


func _backup_once(backup_user_path: String) -> bool:
	var src: String = SavePaths.resolve(PATH)
	var dst: String = SavePaths.resolve(backup_user_path)
	if not FileAccess.file_exists(src):
		return false
	if FileAccess.file_exists(dst):
		return true
	return DirAccess.copy_absolute(src, dst) == OK
