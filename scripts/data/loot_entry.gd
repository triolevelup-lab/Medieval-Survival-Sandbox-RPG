extends Resource
## Uma linha de uma tabela de loot: qual item, chance de cair (em %) e quantidade.

@export var item_id: String = ""
@export_range(0.0, 100.0, 0.1) var drop_chance: float = 100.0
@export var min_amount: int = 1
@export var max_amount: int = 1
