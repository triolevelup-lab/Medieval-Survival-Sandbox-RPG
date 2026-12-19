extends Resource
## Tabela de loot de um tipo de inimigo. `entries` contém recursos do tipo loot_entry.gd.
## Para um novo monstro, basta criar outro arquivo .tres de tabela e apontá-lo no inimigo.

@export var table_id: String = ""
@export var entries: Array = []
