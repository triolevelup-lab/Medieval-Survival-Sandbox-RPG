extends Resource
## Definição de um tipo de recurso coletável (árvore, depósito de pedra...). Somente dados.
## Cada tipo é um arquivo .tres em res://data/resources/. Para criar um recurso novo (ex.: minério),
## basta duplicar um destes arquivos, trocar os valores e as imagens, e colocar uma cena de recurso no mapa.

## Estados visuais do recurso (também são os textos gravados no save do mundo).
const STATE_HEALTHY := "healthy"
const STATE_DAMAGED := "damaged"
const STATE_EXHAUSTED := "exhausted"

## Efeito ao esgotar. Os valores novos entram sempre no FIM da lista.
const EXHAUST_NONE := 0
const EXHAUST_FALL := 1
const EXHAUST_CRUMBLE := 2

@export var resource_id: String = ""
@export var display_name: String = ""

@export_group("Resistência")
## Resistência total. Cada golpe tira o "poder" da ferramenta.
@export var max_hp: int = 3
## Visual "danificado" quando a resistência restante fica abaixo desta fração do total (e acima de zero).
@export_range(0.0, 1.0, 0.01) var damaged_below_fraction: float = 0.67

@export_group("Ferramenta exigida")
## 0 = nenhuma, 1 = machado, 2 = picareta (mesmos valores de ItemData.ToolType).
@export_enum("Nenhuma:0", "Machado:1", "Picareta:2") var required_tool: int = 0
## Eficiência mínima (poder da ferramenta) para conseguir causar dano.
@export var min_tool_power: int = 1

@export_group("Recompensa")
## Tabela de loot (mesmo formato dos monstros). Entregue UMA vez, quando o recurso se esgota.
@export var reward_table: Resource

@export_group("Aparência")
@export var texture_healthy: Texture2D
@export var texture_damaged: Texture2D
@export var texture_exhausted: Texture2D
## Posição do canto superior esquerdo da imagem em relação à origem da cena (a base do tronco/pedra).
@export var sprite_offset: Vector2 = Vector2.ZERO
@export_enum("Nenhum:0", "Tombar:1", "Desmanchar:2") var exhaust_effect: int = 0
## Cores dos fragmentos que saltam a cada golpe.
@export var chip_colors: PackedColorArray = PackedColorArray()
## Nome da animação de impacto (em assets/fx/fx_frames.tres): "chop" ou "spark".
@export var hit_fx: String = "chop"

@export_group("Colisão")
## Colisão do recurso esgotado. Vector2.ZERO = sem colisão (o toco da árvore não bloqueia).
@export var exhausted_collision_size: Vector2 = Vector2.ZERO
## Área de seleção (toque), em pixels, relativa à origem do nó: posição do canto e tamanho.
@export var select_rect: Rect2 = Rect2(-16, -40, 32, 44)
## Área ocupada no chão (usada para a distância de interação e para o caminho dos inimigos).
@export var footprint_rect: Rect2 = Rect2(-8, -6, 16, 8)

@export_group("Mundo (0.8.0)")
## Categoria do recurso (os valores novos entram sempre no FIM da lista).
@export_enum("Árvore:0", "Rocha:1", "Depósito:2", "Outro:3") var category: int = 0
## Classe de tamanho: muda só a organização/relatórios; a resistência e a recompensa são os campos acima.
@export_enum("Pequeno:0", "Médio:1", "Grande:2", "Gigante:3") var size_class: int = 1
## Nome do material/madeira para a interface (ex.: "Carvalho", "Pinho", "Granito"). Informativo.
@export var material_label: String = ""
## A copa fica semitransparente quando o jogador passa por trás (árvores grandes).
@export var canopy_fade: bool = false
## Imagem provisória (será trocada pela arte definitiva). Aparece no relatório de assets pendentes.
@export var placeholder: bool = false

@export_group("Renascimento (desligado por padrão)")
## Se ligado, o recurso esgotado volta ao normal depois de respawn_seconds (também vale após reabrir o jogo).
@export var respawn_enabled: bool = false
@export var respawn_seconds: float = 300.0


func texture_for_state(state: String) -> Texture2D:
	match state:
		STATE_EXHAUSTED:
			return texture_exhausted
		STATE_DAMAGED:
			return texture_damaged if texture_damaged != null else texture_healthy
	return texture_healthy


## Estado visual para uma resistência restante.
func state_for_hp(hp: int) -> String:
	if hp <= 0:
		return STATE_EXHAUSTED
	if hp >= max_hp:
		return STATE_HEALTHY
	if float(hp) < float(max_hp) * damaged_below_fraction:
		return STATE_DAMAGED
	return STATE_HEALTHY


func required_tool_name() -> String:
	match required_tool:
		1:
			return "Machado"
		2:
			return "Picareta"
	return ""


## 0.8.0: nome da classe de tamanho (painel e relatórios).
func size_class_name() -> String:
	match size_class:
		0:
			return "Pequeno"
		2:
			return "Grande"
		3:
			return "Gigante"
	return "Médio"
