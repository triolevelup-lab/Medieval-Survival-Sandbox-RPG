extends Resource
## 0.8.0: parâmetros do sistema de mundo (chunks, carregamento, navegação, depuração), todos num só lugar.
## O arquivo res://data/world/world_config.tres sobrescreve estes valores padrão.
## Os valores iniciais vêm das medições descritas em CHANGELOG_080.md (feitas no computador, não no Android).

@export_group("Chunks")
## Lado do chunk em tiles de 32 px (16 = 512 px). Pode mudar sem estragar o save (o save usa regiões fixas).
@export_range(8, 64, 1) var chunk_tiles: int = 16
## Margem (em chunks) carregada além da área que a câmera mostra. 1 = um chunk inteiro de folga em cada lado.
@export_range(0, 4, 1) var load_margin_chunks: int = 1
## Margem (em chunks) a partir da qual um chunk é descarregado. Maior que a de carregamento (evita carregar e
## descarregar o mesmo chunk quando o jogador anda perto da divisa).
@export_range(1, 6, 1) var unload_margin_chunks: int = 2
## Limite de chunks carregados ao mesmo tempo (segurança para telas muito grandes ou zoom).
@export_range(4, 200, 1) var max_loaded_chunks: int = 48
## Tempo máximo (milissegundos) por quadro gasto montando chunks em segundo plano. O resto fica para o próximo quadro.
@export_range(0.5, 16.0, 0.5) var build_budget_ms: float = 4.0
## Objetos (árvores, pedras) criados por passo de montagem antes de conferir o orçamento de tempo.
@export_range(1, 64, 1) var objects_per_step: int = 12

@export_group("Navegação dos inimigos")
## Raio da janela da grade A* em chunks, em volta do jogador (3 = 7 x 7 chunks).
@export_range(1, 6, 1) var nav_radius_chunks: int = 3
## A janela é refeita quando o jogador se afasta este número de chunks do centro dela.
@export_range(1, 6, 1) var nav_recenter_chunks: int = 2

@export_group("Persistência")
## A posição do jogador só é marcada para gravar quando ele anda pelo menos isto (pixels) ou troca de chunk/mapa.
@export var player_position_min_move: float = 64.0

@export_group("Oclusão")
## Copas de árvore na frente do jogador ficam semitransparentes (este é o alfa). 1 = desligado.
@export_range(0.2, 1.0, 0.05) var canopy_fade_alpha: float = 0.55
## Intervalo (segundos) entre as conferências de oclusão (não roda a cada quadro).
@export var canopy_check_interval: float = 0.1

@export_group("Depuração")
## Mostra o painel de depuração do mundo ao iniciar (no computador, F3 liga e desliga).
@export var debug_overlay_on_start: bool = false
## Imprime no Output cada chunk carregado/descarregado (só para investigar problemas).
@export var log_chunk_events: bool = false
