extends RefCounted
## Nível e experiência do personagem. Os valores (XP por nível etc.) vêm de data/game_config.tres.

signal xp_changed(level: int, xp: int, required: int)
signal leveled_up(new_level: int, levels_gained: int)

const GameConfig = preload("res://scripts/data/game_config.gd")

var level: int = 1
var xp: int = 0

var _config: GameConfig


func setup(config: GameConfig) -> void:
	_config = config


func required_xp() -> int:
	return _config.xp_required_for(level)


## Soma XP. Sobe quantos níveis forem necessários (o XP excedente é preservado).
## Retorna quantos níveis foram ganhos.
func add_xp(amount: int) -> int:
	if amount <= 0:
		return 0
	xp += amount
	var gained: int = 0
	while xp >= required_xp():
		xp -= required_xp()
		level += 1
		gained += 1
	if gained > 0:
		leveled_up.emit(level, gained)
	xp_changed.emit(level, xp, required_xp())
	return gained


## Restaura nível e XP vindos do save, sem gerar efeitos de level up.
func restore(saved_level: int, saved_xp: int) -> void:
	level = maxi(1, saved_level)
	xp = maxi(0, saved_xp)
	while xp >= required_xp():
		xp -= required_xp()
		level += 1
	xp_changed.emit(level, xp, required_xp())


func reset() -> void:
	restore(1, 0)
