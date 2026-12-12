extends Resource
## 0.9.0: um lugar grande montado por partes (ex.: o avião caído no local do acidente). Fica num marcador LANDMARK
## do MapDefinition e é montado quando o mapa é montado (não depende de chunk: as partes atravessam vários chunks).
## A colisão vem dos dados (não da imagem), então a arte final pode ser trocada sem refazer a região.

@export var landmark_id: String = ""
@export var display_name: String = ""
## true = a arte ainda é provisória (aparece no painel de depuração e em docs/090_ASSETS_PENDENTES.md).
@export var placeholder: bool = true
@export var parts: Array[Resource] = []


## Retângulos sólidos de todas as partes, relativos à origem do lugar.
func solid_rects() -> Array:
	var out: Array = []
	for p in parts:
		if p == null:
			continue
		var base: Vector2 = p.get("position")
		for r in p.get("solid_rects"):
			var rr: Rect2 = r
			out.append(Rect2(base + rr.position, rr.size))
	return out


## Retângulo que contém todas as imagens, relativo à origem do lugar.
func visual_rect() -> Rect2:
	var out := Rect2()
	var first := true
	for p in parts:
		if p == null or p.get("texture") == null:
			continue
		var tex: Texture2D = p.get("texture")
		var r := Rect2(Vector2(p.get("position")) + Vector2(p.get("sprite_offset")), tex.get_size())
		out = r if first else out.merge(r)
		first = false
	return out
