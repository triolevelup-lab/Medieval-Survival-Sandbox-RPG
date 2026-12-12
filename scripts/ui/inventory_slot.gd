extends Control
## Um slot de item (38x38): moldura, ícone, quantidade e destaque de seleção.

const ItemData = preload("res://scripts/data/item_data.gd")

@onready var icon: TextureRect = $Icon
@onready var count_label: Label = $CountLabel
@onready var highlight: TextureRect = $Highlight

## Ícone mostrado quando o slot está vazio (silhueta de arma/armadura nos slots de equipamento).
var empty_icon: Texture2D = null


## `dim` (0.6): ícone apagado, por exemplo quando todas as unidades estão reservadas na grade de criação.
func show_item(def: ItemData, count: int, dim: bool = false) -> void:
	icon.texture = def.icon
	icon.modulate = Color(1, 1, 1, 0.35) if dim else Color.WHITE
	count_label.text = str(count) if count > 1 or (dim and count == 0) else ""


func show_empty() -> void:
	icon.texture = empty_icon
	icon.modulate = Color.WHITE
	count_label.text = ""


func set_selected(selected: bool) -> void:
	highlight.visible = selected
