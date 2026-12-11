extends Resource
## Parâmetros de balanceamento da progressão, do inventário e do salvamento (todos num só lugar).
## O arquivo res://data/game_config.tres sobrescreve estes valores padrão.

@export_group("Progressão")
## XP necessário no nível 1. Fórmula: base + (nível - 1) * incremento.
@export var base_xp_required: int = 100
@export var xp_required_step: int = 50
@export var max_health_per_level: int = 10
@export var heal_per_level: int = 10
## Força: bônus = (nível - 1) * strength_per_level. Cada ponto soma damage_per_strength ao dano mínimo e máximo.
@export var strength_per_level: int = 1
@export var damage_per_strength: int = 1
## XP concedido por inimigo, pelo identificador do inimigo.
@export var enemy_xp: Dictionary = {"slime": 20}

@export_group("Inventário")
@export var inventory_slots: int = 20
@export var inventory_columns: int = 5
## Itens entregues somente na criação de um personagem novo (ficam desequipados).
@export var starter_items: PackedStringArray = PackedStringArray(["simple_sword", "padded_tunic", "basic_axe", "basic_pickaxe"])
## Itens entregues UMA vez a personagens de um save antigo (0.4), na migração para o save versão 2.
## Só são entregues se o personagem ainda não tiver o item (no inventário, equipado ou pendente).
@export var migration_tools: PackedStringArray = PackedStringArray(["basic_axe", "basic_pickaxe"])

@export_group("Salvamento")
## Espera (s) para agrupar várias mudanças seguidas em um único salvamento.
@export var save_delay: float = 0.6
## SÓ PARA TESTES: se ligado, o jogo ignora o save e começa um personagem novo (com os equipamentos iniciais).
## Atenção: o save antigo é sobrescrito. Desligue de novo depois de testar.
@export var ignore_save_on_start: bool = false


func xp_required_for(level: int) -> int:
	return base_xp_required + (maxi(1, level) - 1) * xp_required_step


## Pontos de Força de um nível (derivado do nível, não é salvo).
func strength_for(level: int) -> int:
	return (maxi(1, level) - 1) * strength_per_level


func get_enemy_xp(enemy_id: String) -> int:
	return int(enemy_xp.get(enemy_id, 0))
