extends Node
## Estado global do personagem (Autoload "Game"): progressão, inventário, equipamentos e salvamento.
## É o único Autoload do projeto. Os sistemas em si (progression, inventory, equipment, loot_system,
## local_save_store) são scripts independentes e não conhecem este arquivo.

signal reward_granted(summary: Dictionary)
signal notice(text: String, kind: String)

const GameConfig = preload("res://scripts/data/game_config.gd")
const ItemData = preload("res://scripts/data/item_data.gd")
const LootTable = preload("res://scripts/data/loot_table.gd")
const ItemDatabase = preload("res://scripts/systems/item_database.gd")
const Progression = preload("res://scripts/systems/progression.gd")
const Inventory = preload("res://scripts/systems/inventory.gd")
const Equipment = preload("res://scripts/systems/equipment.gd")
const LootSystem = preload("res://scripts/systems/loot_system.gd")
const LocalSaveStore = preload("res://scripts/systems/local_save_store.gd")
const CraftingSystem = preload("res://scripts/crafting/crafting_system.gd")
const BuildingPieceDatabase = preload("res://scripts/building/building_piece_database.gd")

const CONFIG_PATH := "res://data/game_config.tres"
## Versão do formato do save (aumente ao mudar os dados salvos e trate a migração em _apply_save).
## 1 = protótipos 0.1 a 0.4 | 2 = protótipo 0.5 (slot de ferramenta + ferramentas iniciais).
const SAVE_VERSION := 2

var config: GameConfig
var items: ItemDatabase
var progression: Progression
var inventory: Inventory
var equipment: Equipment
## Criação de itens (0.6): receitas, conferência da grade e criação tudo-ou-nada.
var crafting: CraftingSystem
## Catálogo das peças de construção (0.7). As operações ficam no BuildingSystem do mundo.
var building_pieces: BuildingPieceDatabase

## HP atual salvo/atualizado pelo jogador. -1 = personagem novo (começa com vida cheia).
var current_health: int = -1
var starter_items_granted: bool = false
## Avisos para mostrar na tela ao iniciar: lista de {"text": String, "kind": "info" ou "warning"}
## (por exemplo, save que não pôde ser lido ou ferramentas entregues na migração). O HUD esvazia a lista.
var startup_notices: Array = []
## 0.10.4: de onde o personagem foi recuperado nesta abertura ("" = do save principal, normal). Testes/depuração.
var recovered_from: String = ""

var _store: LocalSaveStore
var _rng := RandomNumberGenerator.new()
var _save_timer: Timer
var _loading: bool = false
var _unknown_items: Array = []


func _ready() -> void:
	_rng.randomize()
	config = _load_config()
	items = ItemDatabase.new()
	items.load_all()
	progression = Progression.new()
	progression.setup(config)
	inventory = Inventory.new()
	inventory.setup(items, config.inventory_slots)
	equipment = Equipment.new()
	equipment.setup(items, inventory)
	crafting = CraftingSystem.new()
	crafting.setup(items, inventory)
	building_pieces = BuildingPieceDatabase.new()
	building_pieces.load_all(items)
	_store = LocalSaveStore.new()
	_save_timer = Timer.new()
	_save_timer.one_shot = true
	add_child(_save_timer)
	_save_timer.timeout.connect(save_now)
	inventory.changed.connect(request_save)
	inventory.overflowed.connect(_on_overflowed)
	inventory.pending_flushed.connect(_on_pending_flushed)
	equipment.changed.connect(_on_equipment_changed)
	progression.xp_changed.connect(_on_xp_changed)
	load_game()


func _load_config() -> GameConfig:
	var res: Resource = load(CONFIG_PATH)
	var cfg := res as GameConfig
	if cfg == null:
		push_warning("Game: game_config.tres não encontrado; usando os valores padrão.")
		cfg = GameConfig.new()
	return cfg


## 0.10.4: também no botão "voltar" do Android (NOTIFICATION_WM_GO_BACK_REQUEST): com quit_on_go_back ligado (o
## padrão) o jogo fecha logo depois dele sem passar por WM_CLOSE_REQUEST.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_WM_GO_BACK_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if _store != null and progression != null:
			save_now()


# ---------------------------------------------------------------- atributos do personagem

## HP máximo real: base do jogador + bônus de nível + bônus de equipamentos.
func total_max_health(base_max_health: int) -> int:
	var level_bonus: int = (progression.level - 1) * config.max_health_per_level
	return base_max_health + level_bonus + equipment.get_bonus(ItemData.STAT_MAX_HEALTH)


func get_attack_bonus() -> int:
	return equipment.get_bonus(ItemData.STAT_ATTACK_DAMAGE)


## Força atual: derivada do nível (não é salva). Nível 1 = 0, nível 2 = 1, nível 3 = 2...
func get_strength() -> int:
	return config.strength_for(progression.level)


## Dano do jogador, passo a passo. É a ÚNICA fonte do cálculo: o ataque real e a janela do
## personagem usam este mesmo resultado (assim o valor exibido é sempre o valor usado).
func get_damage_breakdown(base_min: int, base_max: int) -> Dictionary:
	var strength: int = get_strength()
	var strength_bonus: int = strength * config.damage_per_strength
	var equipment_bonus: int = get_attack_bonus()
	var total_bonus: int = strength_bonus + equipment_bonus
	return {
		"base_min": base_min,
		"base_max": base_max,
		"strength": strength,
		"strength_bonus": strength_bonus,
		"equipment_bonus": equipment_bonus,
		"min": base_min + total_bonus,
		"max": base_max + total_bonus,
	}


## Faixa final de dano (mínimo, máximo) usada no ataque.
func total_damage_range(base_min: int, base_max: int) -> Vector2i:
	var b: Dictionary = get_damage_breakdown(base_min, base_max)
	return Vector2i(int(b["min"]), int(b["max"]))


## O jogador chama isto sempre que o HP muda (o valor entra no próximo salvamento).
func report_health(value: int) -> void:
	current_health = value
	request_save()


# ---------------------------------------------------------------- recompensas

## Entrega XP e loot de um inimigo derrotado. Deve ser chamado UMA vez por morte
## (o inimigo controla isso em claim_reward). Retorna um resumo para a interface.
func grant_enemy_rewards(enemy_id: String, loot_table: Resource) -> Dictionary:
	var xp: int = config.get_enemy_xp(enemy_id)
	var levels_gained: int = 0
	if xp > 0:
		levels_gained = progression.add_xp(xp)
	var delivered: Array = _deliver_drops(LootSystem.roll(loot_table as LootTable, _rng))
	var summary: Dictionary = {"xp": xp, "levels_gained": levels_gained, "drops": delivered}
	reward_granted.emit(summary)
	request_save()
	return summary


## Entrega os materiais de um recurso coletado (árvore, pedra...) que acabou de se esgotar.
## Deve ser chamado UMA vez por esgotamento (o recurso controla isso). Não dá XP na 0.5.
func grant_resource_rewards(resource_id: String, reward_table: Resource) -> Dictionary:
	var delivered: Array = _deliver_drops(LootSystem.roll(reward_table as LootTable, _rng))
	var summary: Dictionary = {"xp": 0, "levels_gained": 0, "drops": delivered, "source": resource_id}
	reward_granted.emit(summary)
	request_save()
	return summary


## Coloca os itens sorteados no inventário (o que não couber vira recompensa pendente: nada se perde).
func _deliver_drops(rolled: Array) -> Array:
	var delivered: Array = []
	for drop in rolled:
		var id: String = str(drop["id"])
		var amount: int = int(drop["amount"])
		if not items.has_item(id):
			push_warning("Game: loot com item inexistente: " + id)
			continue
		var held: int = inventory.add_or_hold(id, amount)
		delivered.append({"id": id, "name": items.get_display_name(id), "amount": amount, "held": held})
	return delivered


## true se o personagem já tem o item (no inventário, equipado ou nas recompensas pendentes).
func owns_item(item_id: String) -> bool:
	if inventory.get_count(item_id) > 0:
		return true
	for slot_name in Equipment.SLOT_NAMES:
		if equipment.get_equipped_id(slot_name) == item_id:
			return true
	for p in inventory.pending:
		if str(p["id"]) == item_id and int(p["count"]) > 0:
			return true
	return false


# ---------------------------------------------------------------- equipar / desequipar (com avisos)

func equip_item(inventory_index: int) -> bool:
	var slot: Variant = inventory.get_slot(inventory_index)
	if slot == null:
		return false
	var item_name: String = items.get_display_name(str(slot["id"]))
	var result := equipment.equip_from_inventory(inventory_index)
	if result == Equipment.Result.OK:
		notice.emit("Equipado: " + item_name, "info")
		return true
	notice.emit("Este item não pode ser equipado.", "warning")
	return false


func unequip_item(slot_name: String) -> bool:
	var item_name: String = items.get_display_name(equipment.get_equipped_id(slot_name))
	var result := equipment.unequip(slot_name)
	if result == Equipment.Result.OK:
		notice.emit("Desequipado: " + item_name, "info")
		return true
	if result == Equipment.Result.INVENTORY_FULL:
		notice.emit("Inventário cheio! Libere espaço para desequipar.", "warning")
	return false


# ---------------------------------------------------------------- criação de itens e estruturas (0.6)

## Cria UMA vez o resultado da grade (a interface só pede). Mostra o aviso do resultado.
func craft_from_grid(grid) -> bool:
	var result: Dictionary = crafting.craft(grid)
	var status: int = int(result["status"])
	if status == CraftingSystem.Status.OK:
		notice.emit("Criado: %dx %s" % [int(result["amount"]), items.get_display_name(str(result["output_id"]))], "info")
		request_save()
		return true
	notice.emit(CraftingSystem.message(status), "warning")
	return false


## 0.6.1: fabrica UMA vez pelo Livro de Receitas (sem a grade). O livro só pede; quem decide é Game.crafting.
## `reserved`: unidades presas na grade manual, que não podem ser usadas.
## Retorna o resultado do sistema de criação com "ok" (bool) e "message" (texto mostrado ao jogador).
func craft_recipe(recipe_id: String, station_type: int, reserved: Dictionary = {}) -> Dictionary:
	var result: Dictionary = crafting.craft_recipe(recipe_id, station_type, reserved)
	var status: int = int(result["status"])
	if status == CraftingSystem.Status.OK:
		result["ok"] = true
		result["message"] = "Fabricado: %dx %s." % [int(result["amount"]), items.get_display_name(str(result["output_id"]))]
		notice.emit(str(result["message"]), "info")
		request_save()
		return result
	result["ok"] = false
	result["message"] = CraftingSystem.message(status)
	notice.emit(str(result["message"]), "warning")
	return result


## Consome 1 unidade de um item colocável DEPOIS que a estrutura já foi registrada e o mundo salvo.
## Grava o personagem na hora (não espera o atraso normal), para não sobrar uma cópia do item.
func consume_placed_item(item_id: String) -> bool:
	if not inventory.remove_item(item_id, 1):
		return false
	save_now()
	return true


# ---------------------------------------------------------------- salvamento

## Pede um salvamento. Várias mudanças seguidas viram uma única gravação (save_delay).
func request_save() -> void:
	if _loading or _save_timer == null:
		return
	if _save_timer.is_stopped():
		_save_timer.start(config.save_delay)


func save_now() -> bool:
	if _loading or _store == null:
		return false
	_save_timer.stop()
	return _store.save_data(to_dict())


## Dados do save: apenas números, textos e IDs de item (nunca referências a objetos).
func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"level": progression.level,
		"xp": progression.xp,
		"hp": current_health,
		"inventory": inventory.to_array(),
		"pending": inventory.pending_to_array(),
		"equipment": {
			"weapon": equipment.get_equipped_id(Equipment.SLOT_WEAPON),
			"armor": equipment.get_equipped_id(Equipment.SLOT_ARMOR),
			"tool": equipment.get_equipped_id(Equipment.SLOT_TOOL),
		},
		"starter_items_granted": starter_items_granted,
		"unknown_items": _unknown_items.duplicate(true),
	}


## Carrega o save. Sem arquivo (ou com arquivo inválido) cria um personagem novo.
func load_game() -> void:
	recovered_from = ""
	if config.ignore_save_on_start:
		push_warning("Game: ignore_save_on_start está ligado; começando um personagem novo (o save antigo será sobrescrito).")
		_start_new_game()
		return
	var result: Dictionary = _store.load_data()
	var status: int = int(result["status"])
	if status == LocalSaveStore.Status.OK:
		var data: Dictionary = result["data"]
		if _apply_save(data):
			return
	# 0.10.4: save ausente ou que não serve: antes de criar um personagem novo, tenta a alternativa mais nova que pode
	# ser lida (o temporário completo de uma gravação interrompida ou a cópia da gravação anterior, .bak).
	for alt in _store.load_fallbacks():
		if _apply_save(alt["data"]):
			recovered_from = str(alt["path"])
			var aside: String = ""
			if status != LocalSaveStore.Status.MISSING:
				aside = _store.set_aside_invalid()
			push_warning("Game: save %s; recuperado de %s (arquivo com problema guardado em: %s)." % ["ausente" if status == LocalSaveStore.Status.MISSING else "inválido", recovered_from, aside if aside != "" else "-"])
			startup_notices.append({"text": "O save do personagem não pôde ser lido; foi usada a cópia da gravação anterior.", "kind": "warning"})
			save_now()   # refaz o save principal já com o que foi recuperado
			return
	if status == LocalSaveStore.Status.MISSING:
		_start_new_game()
		return
	push_warning("Game: save inválido; começando um personagem novo (uma cópia do arquivo foi guardada).")
	_store.keep_invalid_copy()
	startup_notices.append({"text": "Save antigo não pôde ser lido. Uma cópia foi guardada e um personagem novo foi criado.", "kind": "warning"})
	_start_new_game()


func _start_new_game() -> void:
	_loading = true
	progression.reset()
	inventory.setup(items, config.inventory_slots)
	equipment.reset()
	_unknown_items.clear()
	current_health = -1
	# Equipamentos iniciais: somente aqui (personagem novo), sempre desequipados.
	for id in config.starter_items:
		if items.has_item(id):
			inventory.add_or_hold(id, 1)
	starter_items_granted = true
	_loading = false
	save_now()


func _apply_save(data: Dictionary) -> bool:
	var version: int = _to_int(data.get("version", 0), 0)
	if version < 1 or version > SAVE_VERSION:
		return false
	if typeof(data.get("inventory", null)) != TYPE_ARRAY:
		return false
	_loading = true
	_unknown_items.clear()
	inventory.setup(items, config.inventory_slots)
	equipment.reset()
	progression.restore(_to_int(data.get("level", 1), 1), _to_int(data.get("xp", 0), 0))

	var raw_slots: Array = data["inventory"]
	for entry in inventory.load_slots(raw_slots):
		_keep_saved_entry(str(entry["id"]), int(entry["count"]))
	var raw_pending: Variant = data.get("pending", [])
	if typeof(raw_pending) == TYPE_ARRAY:
		for p in raw_pending:
			if typeof(p) == TYPE_DICTIONARY:
				var pd: Dictionary = p
				_keep_saved_entry(str(pd.get("id", "")), _to_int(pd.get("count", 0), 0))
	var raw_unknown: Variant = data.get("unknown_items", [])
	if typeof(raw_unknown) == TYPE_ARRAY:
		for u in raw_unknown:
			if typeof(u) == TYPE_DICTIONARY:
				var ud: Dictionary = u
				_keep_saved_entry(str(ud.get("id", "")), _to_int(ud.get("count", 0), 0))

	var weapon_id: String = ""
	var armor_id: String = ""
	var tool_id: String = ""
	var raw_equipment: Variant = data.get("equipment", {})
	if typeof(raw_equipment) == TYPE_DICTIONARY:
		var ed: Dictionary = raw_equipment
		weapon_id = str(ed.get("weapon", ""))
		armor_id = str(ed.get("armor", ""))
		tool_id = str(ed.get("tool", ""))
	for bad_id in equipment.restore(weapon_id, armor_id, tool_id):
		inventory.add_or_hold(str(bad_id), 1)

	current_health = _to_int(data.get("hp", -1), -1)
	# Um save existente nunca recebe os equipamentos iniciais de novo.
	starter_items_granted = true
	inventory.flush_pending()
	var needs_migration: bool = version < SAVE_VERSION
	if needs_migration:
		_migrate_v1_to_v2()
	_loading = false
	if needs_migration:
		# Grava já no formato novo; a cópia do save antigo foi guardada antes (user://save_game_v1_backup.json).
		save_now()
	return true


## Migração do save versão 1 (0.1 a 0.4) para a versão 2 (0.5).
## Roda UMA vez: depois do primeiro salvamento o arquivo já está na versão 2 e esta função não é chamada de novo.
## Só ACRESCENTA itens: nada é removido e o personagem não é reiniciado.
func _migrate_v1_to_v2() -> void:
	if not _store.backup_before_migration():
		push_warning("Game: não foi possível guardar uma cópia do save antigo antes da migração.")
	var granted: Array = []
	var held_any: bool = false
	for id in config.migration_tools:
		if not items.has_item(id):
			continue
		# Quem já tem a ferramenta (por qualquer motivo) não recebe outra.
		if owns_item(id):
			continue
		if inventory.add_or_hold(id, 1) > 0:
			held_any = true
		granted.append(items.get_display_name(id))
	if granted.is_empty():
		return
	if held_any:
		startup_notices.append({"text": "Ferramentas novas guardadas como pendentes (inventário cheio).", "kind": "warning"})
	else:
		startup_notices.append({"text": "Novo no inventário: %s!" % " e ".join(granted), "kind": "info"})


## Itens de um save: se o ID existe, vai ao inventário/pendentes; se não existe (versão futura), é preservado.
func _keep_saved_entry(item_id: String, count: int) -> void:
	if item_id == "" or count <= 0:
		return
	if items.has_item(item_id):
		inventory.hold_pending(item_id, count)
	else:
		_unknown_items.append({"id": item_id, "count": count})


func _to_int(value: Variant, fallback: int) -> int:
	if typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT:
		return int(value)
	return fallback


# ---------------------------------------------------------------- reações a mudanças

func _on_equipment_changed(_slot_name: String) -> void:
	request_save()


func _on_xp_changed(_level: int, _xp: int, _required: int) -> void:
	request_save()


func _on_overflowed(item_id: String, _amount: int) -> void:
	notice.emit("Inventário cheio! %s guardado como pendente." % items.get_display_name(item_id), "warning")


func _on_pending_flushed(_amount: int) -> void:
	notice.emit("Itens pendentes guardados no inventário.", "info")
