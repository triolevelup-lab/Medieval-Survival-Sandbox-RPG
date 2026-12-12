extends Resource
## 0.8.0: uma região com nome (para identificação: painel de depuração, futuro mapa do jogador, futuras aldeias).
## Não muda o terreno: é só um retângulo de tiles com nome. Regiões listadas antes têm prioridade.

@export var region_id: String = ""
@export var display_name: String = ""
## Retângulo em tiles LOCAIS do mapa (mesmas coordenadas dos marcadores).
@export var rect: Rect2i = Rect2i()
@export var debug_color: Color = Color(1, 1, 1, 0.25)
