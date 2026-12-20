extends Node2D
## Grade de construção desenhada em volta da prévia (0.7): linhas finas a cada 32 px numa área de 9 x 7 tiles,
## mais forte perto do centro. Só aparece no modo de posicionamento. Redesenha apenas quando a célula muda.

const TILE := 32
const HALF_W := 4
const HALF_H := 3
const COLOR_LINE := Color(1.0, 0.95, 0.75, 0.22)
const COLOR_CENTER := Color(1.0, 0.92, 0.6, 0.5)

var center_cell: Vector2i = Vector2i.ZERO


func set_center(c: Vector2i) -> void:
	if c == center_cell and visible:
		return
	center_cell = c
	queue_redraw()


func _draw() -> void:
	var x0: int = (center_cell.x - HALF_W) * TILE
	var x1: int = (center_cell.x + HALF_W + 1) * TILE
	var y0: int = (center_cell.y - HALF_H) * TILE
	var y1: int = (center_cell.y + HALF_H + 1) * TILE
	for gx in range(center_cell.x - HALF_W, center_cell.x + HALF_W + 2):
		var x: float = gx * TILE
		draw_line(Vector2(x, y0), Vector2(x, y1), COLOR_LINE, 1.0)
	for gy in range(center_cell.y - HALF_H, center_cell.y + HALF_H + 2):
		var y: float = gy * TILE
		draw_line(Vector2(x0, y), Vector2(x1, y), COLOR_LINE, 1.0)
	draw_rect(Rect2(center_cell.x * TILE, center_cell.y * TILE, TILE, TILE), COLOR_CENTER, false, 1.0)
