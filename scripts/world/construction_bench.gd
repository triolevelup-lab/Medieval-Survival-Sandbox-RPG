extends StaticBody2D
## Bancada de Construção colocada no mundo (0.7). Estação SÓ de construção: não tem grade 3x3 nem receitas de
## itens. Tocar nela perto o suficiente abre a janela BANCADA DE CONSTRUÇÃO (catálogo de peças e modo de edição).
## Mesmo funcionamento físico da bancada de trabalho: base sólida, área de toque, ordenação por Y pela base,
## registro salvo no estado do mundo (seção "structures", tipo "construction_bench").

const STRUCTURE_TYPE := "construction_bench"
## Distância máxima (pixels) entre o jogador e a base da bancada para abrir a janela.
const INTERACT_RANGE := 56.0

## ID estável e único desta bancada (gerado ao colocar; vem do save ao carregar).
var structure_id: String = ""
var item_id: String = "construction_bench"
var placed_at: int = 0

@onready var sprite: Sprite2D = $Sprite
@onready var footprint: CollisionShape2D = $Footprint
@onready var interaction_shape: CollisionShape2D = $InteractionArea/Shape

var _flash_tween: Tween


func _ready() -> void:
	add_to_group("structures")


func get_structure_type() -> String:
	return STRUCTURE_TYPE


func get_display_name() -> String:
	return "Bancada de Construção"


## Retângulo sólido no chão (coordenadas de mundo).
func get_blocking_rect() -> Rect2:
	var rect := footprint.shape as RectangleShape2D
	if rect == null:
		return Rect2(global_position - Vector2(14, 12), Vector2(28, 12))
	return Rect2(global_position + footprint.position - rect.size * 0.5, rect.size)


## true se o toque (posição de mundo) caiu sobre o desenho da bancada.
func contains_point(world_pos: Vector2) -> bool:
	var rect := interaction_shape.shape as RectangleShape2D
	if rect == null:
		return false
	var area := Rect2(global_position + interaction_shape.position - rect.size * 0.5, rect.size)
	return area.grow(2.0).has_point(world_pos)


## Distância do ponto até a base da bancada (0 se estiver encostado/dentro).
func distance_from(world_pos: Vector2) -> float:
	var r: Rect2 = get_blocking_rect()
	var closest := Vector2(clampf(world_pos.x, r.position.x, r.end.x), clampf(world_pos.y, r.position.y, r.end.y))
	return closest.distance_to(world_pos)


func is_in_reach(world_pos: Vector2) -> bool:
	return distance_from(world_pos) <= INTERACT_RANGE


## Pequeno brilho para mostrar qual bancada foi tocada.
func flash() -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	sprite.modulate = Color(1.35, 1.3, 1.1)
	_flash_tween = create_tween()
	_flash_tween.tween_property(sprite, "modulate", Color.WHITE, 0.35)


## Registro salvo no arquivo do mundo: só textos e números (posição em pixels de mundo).
func to_record() -> Dictionary:
	return {
		"type": STRUCTURE_TYPE,
		"item_id": item_id,
		"x": int(round(global_position.x)),
		"y": int(round(global_position.y)),
		"placed_at": placed_at,
	}
