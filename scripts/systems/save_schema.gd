extends RefCounted
## Validação sem efeitos colaterais. A mesma regra vale para o original e para cópias.

const Scatter = preload("res://scripts/world/object_scatter.gd")
const Wildlife = preload("res://scripts/wildlife/catalog.gd")
const PLAYER := "save_game.json"
const WORLD := "world_save.json"


static func parse(bytes: PackedByteArray) -> Dictionary:
	var json := JSON.new()
	if not bytes.is_empty() and json.parse(bytes.get_string_from_utf8()) == OK and json.data is Dictionary:
		return json.data
	return {}


static func number(v: Variant) -> bool:
	return (v is int or v is float) and is_finite(float(v))


static func integer(v: Variant) -> bool:
	return number(v) and float(v) == floorf(float(v))


static func name_ok(v: Variant) -> bool:
	return v is String and not v.is_empty() and v != "." and v != ".." and v.is_valid_filename()


static func region_key(key: String) -> bool:
	var parts := key.split("/")
	if parts.size() != 2 or not name_ok(parts[0]):
		return false
	var xy := parts[1].split("_")
	return xy.size() == 3 and xy[0] == "r" and xy[1].is_valid_int() and xy[2].is_valid_int()


static func future(path: String, data: Dictionary) -> bool:
	var v: Variant = data.get("version")
	return number(v) and v > (2 if path == PLAYER else (4 if path == WORLD else 1))


static func valid(path: String, data: Dictionary, world: String, tiles := 32) -> bool:
	if not integer(data.get("version")) or data.version < 1 or future(path, data):
		return false
	if path == PLAYER:
		return _player(data)
	if data.get("world_id") != world or not data.get("nodes") is Dictionary:
		return false
	if path == WORLD:
		if data.version >= 2 and not data.get("structures") is Dictionary:
			return false
		if data.version >= 3:
			if not data.get("maps") is Dictionary or not data.get("player") is Dictionary or not data.get("storage") is Dictionary:
				return false
			if not integer(data.storage.get("region_tiles")) or data.storage.region_tiles < 4:
				return false
			for map in data.maps:
				if not name_ok(map) or not data.maps[map] is Dictionary:
					return false
				if data.maps[map].has("wildlife_v1") and not Wildlife.valid(data.maps[map].wildlife_v1,map==data.player.get("map_id","overworld")):
					return false
			for k in ["spawn_x", "spawn_y"]:
				if data.player.has(k) and not number(data.player[k]):
					return false
			if not data.player.is_empty() and (not name_ok(data.player.get("map_id")) or not number(data.player.get("x")) or not number(data.player.get("y"))):
				return false
		if not data.get("migrations", {}) is Dictionary:
			return false
		for id in data.get("structures", {}):
			if not structure(id, data.structures[id]):
				return false
	else:
		if not region_key(path) or data.get("key") != path:
			return false
	for id in data.nodes:
		var rec: Variant = data.nodes[id]
		if id.is_empty() or not rec is Dictionary or not name_ok(rec.get("resource_id")):
			return false
		if not integer(rec.get("hp")) or rec.hp < 0 or not rec.get("exhausted") is bool or rec.exhausted != (rec.hp == 0):
			return false
		if not integer(rec.get("exhausted_at", 0)) or not rec.get("visual", "") is String:
			return false
		if path != WORLD:
			var map := path.get_slice("/", 0)
			var parsed := Scatter.parse_object_id(map, id)
			if parsed.is_empty():
				return false
			var tile: Vector2i = parsed.tile
			if path != "%s/r_%d_%d" % [map, floori(float(tile.x) / tiles), floori(float(tile.y) / tiles)]:
				return false
	return true


static func structure(id: String, rec: Variant) -> bool:
	if id.is_empty() or not rec is Dictionary or not name_ok(rec.get("type")):
		return false
	if not number(rec.get("x")) or not number(rec.get("y")) or rec.get("structure_id", id) != id:
		return false
	if rec.type == "building_piece":
		if not name_ok(rec.get("piece_id")) or not integer(rec.get("cell_x")) or not integer(rec.get("cell_y")):
			return false
		if not integer(rec.get("rotation", 0)) or int(rec.get("rotation", 0)) not in [0,1,2,3] or not rec.get("mirror", false) is bool:
			return false
		for field in ["window_state", "door_state"]:
			if rec.get(field, "closed") not in ["closed", "open"]:
				return false
		var progress: Variant = rec.get("construction_progress", 0)
		var hits: Variant = rec.get("construction_hits_required", 1)
		if not integer(progress) or not integer(hits) or hits < 1 or progress < 0 or progress > hits:
			return false
		if rec.get("construction_state", "COMPLETED") not in ["COMPLETED", "UNDER_CONSTRUCTION"]:
			return false
	return true


static func _player(data: Dictionary) -> bool:
	if not data.get("inventory") is Array or not data.get("equipment") is Dictionary:
		return false
	if data.version == 2 and (data.inventory.is_empty() or not data.has_all(["pending","unknown_items","starter_items_granted"]) or not data.starter_items_granted is bool):
		return false
	if not integer(data.get("level")) or data.level < 1 or not integer(data.get("xp")) or data.xp < 0 or not integer(data.get("hp")):
		return false
	for slot in ["weapon", "armor", "tool"]:
		if not data.equipment.get(slot, null if slot != "tool" or data.version == 2 else "") is String:
			return false
		if data.equipment.get(slot, "") != "" and not name_ok(data.equipment[slot]):
			return false
	for field in ["inventory", "pending", "unknown_items"]:
		var entries: Variant = data.get(field, [])
		if not entries is Array:
			return false
		for item in entries:
			if item == null and field == "inventory":
				continue
			if not item is Dictionary or not name_ok(item.get("id")) or not integer(item.get("count")) or item.count <= 0:
				return false
	return true
