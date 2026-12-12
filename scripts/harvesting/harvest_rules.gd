extends RefCounted
## Regras da coleta (lógica pura, sem nós nem física): ordem das verificações e textos dos avisos.
## O coletor (harvester.gd) só junta as informações do jogo e chama estas funções.

const ItemData = preload("res://scripts/data/item_data.gd")

enum Check {
	OK,
	DEAD,
	NO_TARGET,
	EXHAUSTED,
	OUT_OF_RANGE,
	NO_TOOL,
	WRONG_TOOL,
	WEAK_TOOL,
	BLOCKED,
	INVENTORY_FULL,
}

const MSG_NO_TARGET := "Selecione um objeto"
const MSG_OUT_OF_RANGE := "Aproxime-se do objeto"
const MSG_WEAK_TOOL := "Ferramenta fraca demais"
const MSG_BLOCKED := "Caminho bloqueado"
const MSG_INVENTORY_FULL := "Inventário cheio"


## Tipo de ferramenta (0 nenhuma, 1 machado, 2 picareta) -> nome para a interface.
static func tool_name(tool_type: int) -> String:
	return ItemData.tool_type_name(tool_type)


## Compara a ferramenta equipada com o que o recurso exige.
## Retorna OK, NO_TOOL (nada equipado no slot de ferramenta), WRONG_TOOL (tipo errado) ou WEAK_TOOL (poder baixo).
static func check_tool(required_tool: int, min_power: int, equipped_type: int, equipped_power: int) -> int:
	if required_tool == ItemData.ToolType.NONE:
		return Check.OK   # recurso que se colhe com as mãos
	if equipped_type == ItemData.ToolType.NONE:
		return Check.NO_TOOL
	if equipped_type != required_tool:
		return Check.WRONG_TOOL
	if equipped_power < min_power:
		return Check.WEAK_TOOL
	return Check.OK


## Dano de UM golpe. Sem ferramenta exigida, as mãos fazem 1 de dano.
static func hit_power(required_tool: int, equipped_type: int, equipped_power: int) -> int:
	if required_tool == ItemData.ToolType.NONE:
		return maxi(1, equipped_power if equipped_type != ItemData.ToolType.NONE else 1)
	return maxi(0, equipped_power)


static func would_exhaust(hp: int, power: int) -> bool:
	return power > 0 and hp - power <= 0


## Ordem das verificações ao apertar COLETAR. `ctx` tem:
## dead, has_target, exhausted, distance, range, required_tool, min_power, equipped_type, equipped_power,
## blocked, hp, has_space.
## Retorna o primeiro Check que falha (OK se pode golpear).
## "Inventário cheio" só vale para o golpe que ESGOTA o recurso: os outros golpes não entregam nada.
static func evaluate(ctx: Dictionary) -> int:
	if bool(ctx.get("dead", false)):
		return Check.DEAD
	if not bool(ctx.get("has_target", false)):
		return Check.NO_TARGET
	if bool(ctx.get("exhausted", false)):
		return Check.EXHAUSTED
	if float(ctx.get("distance", 0.0)) > float(ctx.get("range", 0.0)):
		return Check.OUT_OF_RANGE
	var required: int = int(ctx.get("required_tool", 0))
	var tool_result: int = check_tool(required, int(ctx.get("min_power", 0)), int(ctx.get("equipped_type", 0)), int(ctx.get("equipped_power", 0)))
	if tool_result != Check.OK:
		return tool_result
	if bool(ctx.get("blocked", false)):
		return Check.BLOCKED
	var power: int = hit_power(required, int(ctx.get("equipped_type", 0)), int(ctx.get("equipped_power", 0)))
	if would_exhaust(int(ctx.get("hp", 1)), power) and not bool(ctx.get("has_space", true)):
		return Check.INVENTORY_FULL
	return Check.OK


## Texto do aviso para o jogador ("" = nenhum aviso).
static func message_for(check: int, required_tool: int) -> String:
	match check:
		Check.NO_TARGET:
			return MSG_NO_TARGET
		Check.OUT_OF_RANGE:
			return MSG_OUT_OF_RANGE
		Check.NO_TOOL, Check.WRONG_TOOL:
			return "Ferramenta necessária: " + tool_name(required_tool)
		Check.WEAK_TOOL:
			return MSG_WEAK_TOOL
		Check.BLOCKED:
			return MSG_BLOCKED
		Check.INVENTORY_FULL:
			return MSG_INVENTORY_FULL
	return ""


## Distância de um ponto a um retângulo (0 se estiver dentro). Usada na distância de interação.
static func distance_to_rect(point: Vector2, rect: Rect2) -> float:
	var closest := Vector2(clampf(point.x, rect.position.x, rect.end.x), clampf(point.y, rect.position.y, rect.end.y))
	return point.distance_to(closest)
