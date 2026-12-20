extends AnimatedSprite2D
## Visual do personagem em camadas (paper doll). Este script fica no corpo base (nó "Sprite") e
## controla as camadas filhas (armadura, arma e ferramenta). Ele só CONSULTA o sistema de equipamentos:
## o inventário não participa e o ícone do item nunca é usado como sprite do personagem.
##
## Regras:
## - a camada só aparece quando o item está de fato equipado (e tem visual cadastrado no ItemData);
## - qualquer mudança em Game.equipment.changed reconstrói TODAS as camadas (nada de camada antiga);
## - as camadas copiam animação, quadro e progresso do corpo a cada frame (ficam sempre em sincronia);
## - a ordem de desenho (na frente ou atrás do corpo) e o ajuste de posição vêm do ItemData, por direção;
## - durante as animações de coleta (nome começa com "harvest_") a ARMA fica escondida (o item continua
##   equipado) e a FERRAMENTA aparece; a camada da ferramenta só aparece quando existe a animação atual nela;
## - uma armadura sem animações de coleta some durante o golpe (a túnica acolchoada já tem as 8).
## 0.5.2 (protagonista Player 01): o corpo usa escala 0,5 e offset (0, -20) na cena; as camadas filhas herdam a escala
## uma única vez e têm o MESMO offset configurado no player.tscn (offset não é herdado). Os ajustes de posição do
## ItemData continuam valendo e são somados em coordenadas da camada (pixels da folha 176 × 152).

const ItemData = preload("res://scripts/data/item_data.gd")
const SLOT_NAMES := ["weapon", "armor", "tool"]
const HARVEST_PREFIX := "harvest_"
## 0.7: animação de construção (build_<direção>): a arma some.
## 0.7.1: o martelo é um item de verdade (Martelo de Construção, slot de ferramenta) e aparece pela camada de
## ferramenta normal (ToolLayer), só quando está equipado e só nas animações build_ (que existem nos quadros dele).
## A camada extra da 0.7.0 (BuildToolLayer, que mostrava o martelo sempre) foi removida.
const BUILD_PREFIX := "build_"

@onready var _armor_layer: AnimatedSprite2D = $ArmorLayer
@onready var _weapon_layer: AnimatedSprite2D = $WeaponLayer
@onready var _tool_layer: AnimatedSprite2D = $ToolLayer

## ItemData atualmente exibido em cada camada (ou null).
var _shown: Dictionary = {}
var _layers: Dictionary = {}
var _direction: String = ""


func _ready() -> void:
	_layers = {
		ItemData.VisualLayer.ARMOR: _armor_layer,
		ItemData.VisualLayer.WEAPON: _weapon_layer,
		ItemData.VisualLayer.TOOL: _tool_layer,
	}
	Game.equipment.changed.connect(_on_equipment_changed)
	rebuild_layers()


func _on_equipment_changed(_slot_name: String) -> void:
	rebuild_layers()


## Reconstrói as camadas a partir do que está equipado agora.
func rebuild_layers() -> void:
	# primeiro limpa tudo: assim nenhuma camada antiga pode ficar aparecendo
	_shown.clear()
	for key in _layers.keys():
		var layer: AnimatedSprite2D = _layers[key]
		layer.visible = false
		layer.sprite_frames = null
	# depois aplica o que está equipado
	for slot_name in SLOT_NAMES:
		var def: ItemData = Game.equipment.get_equipped_def(slot_name)
		if def == null or not def.has_visual():
			continue
		if not _layers.has(def.visual_layer):
			push_warning("PlayerVisuals: camada visual desconhecida em '%s'." % def.item_id)
			continue
		var layer: AnimatedSprite2D = _layers[def.visual_layer]
		layer.sprite_frames = def.visual_frames
		layer.visible = true
		_shown[def.visual_layer] = def
	_direction = ""
	_sync_layers()


func _process(_delta: float) -> void:
	_sync_layers()


## Copia animação, quadro e progresso do corpo para cada camada visível.
func _sync_layers() -> void:
	var dir: String = _facing_from_animation(String(animation))
	var dir_changed: bool = dir != _direction
	_direction = dir
	var building_now: bool = String(animation).begins_with(BUILD_PREFIX)
	var harvesting_now: bool = String(animation).begins_with(HARVEST_PREFIX) or building_now
	for key in _shown.keys():
		var layer: AnimatedSprite2D = _layers[key]
		var def: ItemData = _shown[key]
		# Ordem de desenho e posição seguem a direção SEMPRE (mesmo com a camada escondida),
		# para a arma voltar certa quando a coleta terminar.
		if dir_changed:
			layer.show_behind_parent = def.is_visual_behind(dir)
			layer.position = def.get_visual_offset(dir)
		if harvesting_now and key == ItemData.VisualLayer.WEAPON:
			layer.visible = false   # a arma continua equipada; só não aparece durante a coleta
			continue
		if layer.sprite_frames == null or not layer.sprite_frames.has_animation(animation):
			layer.visible = false   # recurso visual ausente: esconde em vez de mostrar o quadro errado
			continue
		layer.visible = true
		if layer.animation != animation:
			layer.animation = animation
		if layer.frame != frame:
			layer.frame = frame
		layer.frame_progress = frame_progress


## "walk_left" -> "left". Se o nome não tiver direção, devolve "down".
func _facing_from_animation(anim_name: String) -> String:
	var idx: int = anim_name.rfind("_")
	if idx < 0:
		return "down"
	return anim_name.substr(idx + 1)
