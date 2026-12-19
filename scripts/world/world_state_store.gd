extends RefCounted
## Arquivos históricos de migração. Os arquivos ativos passam por SaveGeneration.
const Generation = preload("res://scripts/systems/save_generation.gd")
var session: Generation


func _init(active: Generation) -> void:
	session = active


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


## 0.9.0: cópia do arquivo do mundo de ANTES da 0.9.0 (versão 1, 2 ou 3), feita uma vez, antes da migração
## que tira o mapa antigo do carregamento. Ex.: user://world_save_v3_pre090_backup.json.
const PRE090_BACKUP_PATTERN := "user://world_save_v%d_pre090_backup.json"
## 0.9.0: pasta onde fica guardado o que o mundo novo não usa mais (dentro de REGION_ROOT/<world_id>/).
const PRE090_DIR := "_pre090"


func pre090_backup_path(from_version: int) -> String:
	return session.root + (PRE090_BACKUP_PATTERN % from_version).trim_prefix("user://")


func backup_pre090_once(from_version: int) -> bool:
	return _backup_once(PRE090_BACKUP_PATTERN % from_version)


## Pasta do arquivo da 0.9.0: user://world/<world_id>/_pre090/
func pre090_dir(world_id: String) -> String:
	return (session.root + "world/") + world_id.validate_filename() + "/" + PRE090_DIR + "/"


## Grava os registros arquivados (archived_world.json; se já existir um, outro nome com a hora: nada é sobrescrito).
## Retorna o caminho gravado, ou "" se não deu para gravar.
func save_pre090_archive(world_id: String, data: Dictionary) -> String:
	var dir: String = pre090_dir(world_id)
	if not DirAccess.dir_exists_absolute(dir) and DirAccess.make_dir_recursive_absolute(dir) != OK:
		push_error("Mundo: não foi possível criar a pasta %s." % dir)
		return ""
	var path: String = dir + "archived_world.json"
	var n: int = 0
	while FileAccess.file_exists(path):
		n += 1
		path = dir + "archived_world_%d_%d.json" % [int(Time.get_unix_time_from_system()), n]
	if Generation.replace(path, JSON.stringify(data).to_utf8_buffer()):
		return path
	return ""


## Tira do carregamento a pasta das regiões de um mapa (a superfície antiga): ela é MOVIDA, inteira, para
## _pre090/<mapa> (se já existir, _pre090/<mapa>_<hora>). Nada é apagado sem estar copiado antes.
## Retorna {"ok": bool, "files": quantos arquivos, "target": pasta de destino ("" = não havia pasta)}.
func archive_map_regions(world_id: String, map_id: String) -> Dictionary:
	var src: String = (session.root + "world/") + world_id.validate_filename() + "/" + map_id
	if not DirAccess.dir_exists_absolute(src):
		return {"ok": true, "files": 0, "target": ""}
	var files: PackedStringArray = DirAccess.get_files_at(src)
	var base: String = pre090_dir(world_id)
	if not DirAccess.dir_exists_absolute(base) and DirAccess.make_dir_recursive_absolute(base) != OK:
		return {"ok": false, "files": 0, "target": ""}
	var dst: String = base + map_id
	if DirAccess.dir_exists_absolute(dst):
		dst = "%s%s_%d" % [base, map_id, int(Time.get_unix_time_from_system())]
	if DirAccess.rename_absolute(src, dst) == OK:
		return {"ok": true, "files": files.size(), "target": dst}
	return {"ok": false, "files": 0, "target": ""}


func _backup_once(backup_user_path: String) -> bool:
	var dst := session.root + backup_user_path.trim_prefix("user://")
	var src := Generation.read(session.path(Generation.WORLD))
	if FileAccess.file_exists(dst):
		return Generation.read(dst) == src
	return Generation.replace(dst, src)
