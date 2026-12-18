extends RefCounted
## O personagem participa da sessão escolhida pelo mundo antes de Player._ready.
const Generation = preload("res://scripts/systems/save_generation.gd")

var session: Generation


func _init(active: Generation) -> void:
	session = active


func load_data() -> Dictionary:
	return session.checked(Generation.PLAYER)


func save_data(data: Dictionary) -> bool:
	return session.commit({Generation.PLAYER: JSON.stringify(data, "\t").to_utf8_buffer()}, "character")


func backup_before_migration() -> bool:
	var path := session.root + "save_game_v1_backup.json"
	var original := Generation.read(session.path(Generation.PLAYER))
	if FileAccess.file_exists(path):
		return Generation.read(path) == original
	return Generation.replace(path, original)
