extends Resource
## Parâmetros do sistema de mundo (0.8.0). Somente dados: data/world/world_config.tres.
## Os valores padrão foram escolhidos a partir das medições descritas em docs/080_RELATORIO.md
## (tempo de montagem de um chunk, número de nós e memória). Ajuste aqui, sem mexer no código.

@export_group("Mundo")
## ID do mapa onde um jogo novo (ou um save antigo, sem posição) começa.
@export var start_map_id: String = "overworld"
## Todos os mapas que existem (o mundo e as cavernas).
@export var maps: Array[Resource] = []
## Todos os terrenos e biomas (a ordem não importa: cada um tem o seu ID).
@export var terrains: Array[Resource] = []
@export var biomes: Array[Resource] = []
## 0.10.0: catálogo de TODAS as espécies de árvore e pedra (escrito por tools/world_authoring/habitats.py). Um registro
## salvo de uma espécie que o mapa não gera mais naquele lugar (habitat novo) continua carregando por aqui.
@export var species_catalog: Array[Resource] = []

@export_group("Chunks")
## Lado de um chunk em tiles (16 tiles = 512 px). Mudar isto NÃO muda nada salvo: o save usa regiões fixas.
@export_range(8, 64, 1) var chunk_tiles: int = 16
## Chunks são carregados quando entram na área visível + esta margem (em tiles).
@export_range(0, 64, 1) var load_margin_tiles: int = 6
## Chunks são descarregados quando saem da área visível + esta margem (em tiles). Maior que a de carga
## (histerese): andar para frente e para trás na borda não fica carregando e descarregando o mesmo chunk.
@export_range(1, 96, 1) var unload_margin_tiles: int = 20
## Limite de segurança de chunks carregados ao mesmo tempo (os mais distantes saem primeiro).
@export_range(4, 200, 1) var max_loaded_chunks: int = 40
## Tempo máximo (milissegundos) gasto por quadro montando chunks. O resto fica para o próximo quadro.
@export_range(0.5, 16.0, 0.5) var build_budget_ms: float = 3.0
## Quantos objetos (árvores/rochas) são criados por passo de montagem.
@export_range(1, 64, 1) var objects_per_step: int = 10

@export_group("Navegação dos inimigos")
## A grade de caminhos cobre (2 * raio + 1) chunks em volta do jogador e é refeita quando ele muda de chunk.
@export_range(1, 4, 1) var nav_radius_chunks: int = 1

@export_group("Persistência")
## A posição do jogador só é marcada para gravar quando ele anda pelo menos isto (pixels).
@export var player_position_min_move: float = 64.0
## Gravação automática da posição (segundos). 0 = só ao sair, pausar, trocar de mapa e nas gravações normais.
@export var player_position_autosave_seconds: float = 45.0

@export_group("Oclusão")
## Transparência da copa das árvores grandes quando o jogador passa por trás.
@export_range(0.2, 1.0, 0.05) var canopy_fade_alpha: float = 0.55
@export var canopy_check_interval: float = 0.1

@export_group("Depuração")
## Liga a sobreposição de depuração ao abrir o jogo (F3 ou toque com 3 dedos alterna).
@export var debug_overlay_on_start: bool = false
## Escreve no log cada chunk carregado/descarregado.
@export var log_chunk_events: bool = false
## SÓ PARA TESTES DE DESEMPENHO (benchmark_world.gd): cada passo de montagem de chunk demora N vezes mais,
## imitando um aparelho mais lento. Deixe 1 no jogo.
@export_range(1.0, 10.0, 0.5) var debug_cpu_slowdown: float = 1.0
