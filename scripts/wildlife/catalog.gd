extends RefCounted
## Os descritores não referenciam atlas. A folha entra no cache da Godot só ao exibir a pose.
static var species: Dictionary = {}


static func all() -> Dictionary:
	if species.is_empty():
		var data = load("res://data/wildlife/species.json")
		if data is JSON and data.data is Dictionary:
			species = data.data
	return species


static func allowed(data: Dictionary, biome: String) -> bool:
	return biome == data.primary_biome or biome in data.secondary_biomes


static func valid(rows: Variant) -> bool:
	if not rows is Dictionary:
		return false
	var leads := 0
	var mounted := 0
	for uid in rows:
		var row = rows[uid]
		if not uid is String or uid.is_empty() or not row is Dictionary:
			return false
		if row.get("type") == "grass":
			if not uid.begins_with("grass_") or row.get("cut") != true:
				return false
			continue
		if not row.get("type") is String or not all().has(row.type):
			return false
		var profile: Dictionary = species[row.type]
		for key in ["x", "y", "hp", "ko", "trust", "ax", "ay", "calm"]:
			var value = row.get(key)
			if not (value is int or value is float) or not is_finite(value):
				return false
		for key in ["young","mounted","saddle","reins"]:
			if not row.get(key) is bool:
				return false
		if not row.get("parent") is String or not row.get("anchor") is String:
			return false
		if row.hp < 0 or row.hp > profile.health or row.ko < 0 or row.trust < 0 or row.trust > 3:
			return false
		if row.has("age") and (not (row.age is float or row.age is int) or not is_finite(row.age) or row.age<0):
			return false
		if row.has("bred") and not row.bred is bool:
			return false
		if row.trust!=floor(row.trust) or row.hp!=floor(row.hp) or (row.young and row.hp>maxi(1,int(profile.health*.5))):
			return false
		if row.young and profile.category != "animal":
			return false
		if (uid == "ancestor") != (row.type == "ancient_devourer"):
			return false
		if row.get("tie") not in ["", "player", "tree", "fence"]:
			return false
		if row.tie in ["tree","fence"] and row.anchor == "":
			return false
		if (row.ko > 0 or row.tie != "") and (not profile.capturable or row.hp <= 0):
			return false
		if row.mounted or row.trust > 0 or row.saddle or row.reins:
			if row.young or not profile.mountable or row.hp <= 0:
				return false
		if row.mounted and (row.ko > 0 or row.trust < 3 or row.tie != ""):
			return false
		leads += int(row.tie == "player")
		mounted += int(row.mounted)
	return leads + mounted <= 1
