extends RefCounted
## Armazenamento local do save (arquivo JSON em user://). É só esta classe que sabe ONDE e COMO salvar:
## no futuro ela pode ser trocada por outra (por exemplo, um servidor) sem mexer no resto do jogo.
## 0.8.0: os caminhos passam por SavePaths.resolve() (iguais aos de antes no jogo; pasta separada só nos testes).

const SavePaths = preload("res://scripts/systems/save_paths.gd")

enum Status { MISSING, OK, INVALID }

const SAVE_PATH := "user://save_game.json"
const TMP_PATH := "user://save_game.tmp"
const INVALID_COPY_PREFIX := "user://save_game_invalido_"
## Cópia do save no formato antigo (versão 1), feita uma única vez antes da migração para a versão 2.
const V1_BACKUP_PATH := "user://save_game_v1_backup.json"


## Retorna {"status": Status, "data": Dictionary}.
func load_data() -> Dictionary:
	if not FileAccess.file_exists(SavePaths.resolve(SAVE_PATH)):
		return {"status": Status.MISSING, "data": {}}
	var file := FileAccess.open(SavePaths.resolve(SAVE_PATH), FileAccess.READ)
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
func save_data(data: Dictionary) -> bool:
	var text: String = JSON.stringify(data, "\t")
	var tmp := FileAccess.open(SavePaths.resolve(TMP_PATH), FileAccess.WRITE)
	if tmp == null:
		push_error("Save: não foi possível gravar o arquivo temporário (erro %d)." % FileAccess.get_open_error())
		return false
	tmp.store_string(text)
	tmp.close()
	if DirAccess.rename_absolute(SavePaths.resolve(TMP_PATH), SavePaths.resolve(SAVE_PATH)) == OK:
		return true
	# Alguns sistemas não trocam um arquivo existente: grava direto como alternativa.
	var direct := FileAccess.open(SavePaths.resolve(SAVE_PATH), FileAccess.WRITE)
	if direct == null:
		push_error("Save: não foi possível gravar o arquivo de save.")
		return false
	direct.store_string(text)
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
