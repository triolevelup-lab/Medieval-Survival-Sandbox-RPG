extends Resource
## Definição de um item do jogo (somente dados). Cada item é um arquivo .tres em res://data/items/.
## A lógica de inventário, equipamento e combate apenas consulta estes dados.

## Os valores novos entram sempre no FIM de cada lista (os .tres antigos guardam números).
## PLACEABLE (0.6): item que vira uma estrutura no mundo (ex.: bancada de trabalho). Não é equipamento.
enum ItemType { MATERIAL, WEAPON, ARMOR, TOOL, PLACEABLE }
enum EquipSlot { NONE, WEAPON, ARMOR, TOOL }
## Camada visual do personagem em que o equipamento aparece (futuro: capacete, escudo etc.).
## TOOL: a ferramenta só aparece durante as animações de coleta.
enum VisualLayer { NONE, ARMOR, WEAPON, TOOL }
## Tipo de ferramenta de coleta. Cada recurso (árvore, pedra...) pede um tipo.
## HAMMER (0.7.1): Martelo de Construção. Não coleta recursos: só monta construções.
enum ToolType { NONE, AXE, PICKAXE, HAMMER }

const TOOL_TYPE_NAMES := {
	ToolType.AXE: "Machado",
	ToolType.PICKAXE: "Picareta",
	ToolType.HAMMER: "Martelo de Construção",
}

const STAT_ATTACK_DAMAGE := "attack_damage"
const STAT_MAX_HEALTH := "max_health"
const STAT_LABELS := {
	"attack_damage": "Dano de Ataque",
	"max_health": "Vida Máxima",
}

@export var item_id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var icon: Texture2D
@export var item_type: ItemType = ItemType.MATERIAL
@export var stackable: bool = false
@export var max_stack: int = 1
@export var equip_slot: EquipSlot = EquipSlot.NONE
## Bônus de atributos concedidos quando equipado. Ex.: {"attack_damage": 2}
@export var stat_bonuses: Dictionary = {}

@export_group("Ferramenta")
## Só vale para itens do tipo TOOL: qual recurso a ferramenta consegue extrair.
@export var tool_type: ToolType = ToolType.NONE
## Poder de coleta por golpe (também é a "eficiência" comparada com o mínimo exigido pelo recurso).
## Durabilidade NÃO existe na 0.5: a ferramenta nunca se desgasta.
@export var tool_power: int = 0

@export_group("Visual no personagem")
## Em qual camada do personagem este equipamento é desenhado. NONE = não aparece no corpo.
@export var visual_layer: VisualLayer = VisualLayer.NONE
## Animações do equipamento no corpo (mesmos nomes do personagem base: idle_down, walk_left etc.).
## NÃO é o ícone do inventário: são sprites próprios, alinhados quadro a quadro com o corpo.
@export var visual_frames: SpriteFrames
## Ajuste fino de posição (em pixels) aplicado em todas as direções.
@export var visual_offset: Vector2 = Vector2.ZERO
## Ajuste extra por direção, por exemplo {"up": Vector2(0, -1)}. Direções: down, up, left, right.
@export var visual_direction_offsets: Dictionary = {}
## Direções em que a camada é desenhada ATRÁS do corpo (por exemplo, arma carregada às costas).
@export var visual_behind_directions: PackedStringArray = PackedStringArray()

@export_group("Estrutura colocável")
## Cena instanciada no mundo quando o item é colocado (0.6). Vazio = o item não pode ser colocado.
@export var placeable_scene: PackedScene
## Tipo da estrutura gravado no arquivo do mundo (ex.: "workbench"). Precisa ser estável entre versões.
@export var placeable_type: String = ""
## Imagem usada na prévia (fantasma) durante o modo de posicionamento.
@export var placeable_preview: Texture2D
## 0.7: base sólida da estrutura em relação ao ponto de apoio (a bancada de trabalho usa o padrão 32 x 12).
@export var placeable_footprint: Rect2 = Rect2(-16, -12, 32, 12)
## 0.7: deslocamento da imagem da prévia (fantasma) em relação ao ponto de apoio.
@export var placeable_preview_offset: Vector2 = Vector2(0, -19)


func get_stack_limit() -> int:
	if not stackable:
		return 1
	return maxi(1, max_stack)


func is_equipment() -> bool:
	return equip_slot != EquipSlot.NONE


## true se o equipamento tem aparência própria no corpo (camada + animações).
func has_visual() -> bool:
	return visual_layer != VisualLayer.NONE and visual_frames != null


func get_visual_offset(direction: String) -> Vector2:
	var extra: Variant = visual_direction_offsets.get(direction, Vector2.ZERO)
	if typeof(extra) == TYPE_VECTOR2:
		var extra_offset: Vector2 = extra
		return visual_offset + extra_offset
	return visual_offset


func is_visual_behind(direction: String) -> bool:
	return visual_behind_directions.has(direction)


func get_bonus(stat: String) -> int:
	return int(stat_bonuses.get(stat, 0))


## true se o item pode ser colocado no mundo como estrutura (botão COLOCAR).
func is_placeable() -> bool:
	return placeable_scene != null and placeable_type != ""


func is_tool() -> bool:
	return item_type == ItemType.TOOL and tool_type != ToolType.NONE


static func tool_type_name(type: int) -> String:
	return str(TOOL_TYPE_NAMES.get(type, ""))


func get_type_label() -> String:
	match item_type:
		ItemType.WEAPON:
			return "Arma"
		ItemType.ARMOR:
			return "Armadura"
		ItemType.TOOL:
			return "Ferramenta"
		ItemType.PLACEABLE:
			return "Estrutura"
	return "Material"


## Linhas de texto dos bônus, por exemplo "+2 Dano de Ataque".
func get_bonus_lines() -> PackedStringArray:
	var lines := PackedStringArray()
	if is_tool():
		lines.append("%s - Poder %d" % [tool_type_name(tool_type), tool_power])
	for stat in stat_bonuses.keys():
		var value: int = int(stat_bonuses[stat])
		var label: String = str(STAT_LABELS.get(stat, stat))
		var sign_text: String = "+" if value >= 0 else ""
		lines.append(sign_text + str(value) + " " + label)
	return lines
