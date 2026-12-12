extends RefCounted
## Interação do jogador com peças construídas (0.7): portas, portões e janelas abrem e fecham com um toque.
## Confere a distância, pede a mudança ao BuildingSystem (que atualiza colisão, navegação e save) e devolve
## o texto do aviso ("" = nada a avisar). A cena principal só repassa o toque.

const BuildPieceData = preload("res://scripts/data/build_piece_data.gd")


## true se o toque deve ser tratado como interação com a peça (portas, portões e janelas).
static func is_interactive(piece: Node2D) -> bool:
	if piece == null:
		return false
	var data: BuildPieceData = piece.data
	return data != null and data.is_openable()


## Abre/fecha a peça. Retorna o aviso a mostrar ("" quando deu certo sem precisar avisar).
static func toggle(building: Node, piece: Node2D, player: Node2D) -> String:
	if not bool(building.call("is_in_reach", piece, player.global_position)):
		return "Aproxime-se para abrir ou fechar."
	player.call("face_towards", piece.global_position)
	var result: Dictionary = building.call("toggle_open", piece.structure_id)
	if bool(result["ok"]):
		return ""
	return str(result["reason"])
