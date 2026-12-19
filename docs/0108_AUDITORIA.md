# 0.10.8 · Auditoria dos dados do mundo

A base solicitada, `codex/dynamic-building-streaming-0.10.7` em `b6393afbe4d04341b16f26f5c5519b02a6361186`, é ancestral de `df06a00ba96723ec11aeadf21873760e139d23d3` em `claude/exciting-gates-7vdupq`. Usamos esta última como referência e ponto de partida. Os quatro commits adicionais preservam a contagem lógica em `bp_door`, as instruções e os registros da equipe. Nenhuma diferença de runtime entre essas duas pontas. Árvore inicial limpa, trabalho em árvore separada. A `main` ficou em `8cf678e`.

## O que fica em memória

| Dono e código | Dependência | Quando muda |
|---|---|---|
| `scripts/world.gd`, `data/world/world_config.tres`, `world/data/{world_config,map_definition}.gd` | `WorldConfig.maps` referencia os quatro `.tres`, cada qual referencia imagens, regiões, marcadores e dados de marcos. Terrenos, biomas e catálogo de espécies também partem da configuração. | Configuração carregada na abertura. Soltar só `_sources` deixa as imagens alcançáveis. |
| `world/map_source.gd` | Cada fonte referencia a definição, as tabelas comuns, índices de cores, propriedades, limites e máscara de marcos. `_t/_b/_d` contêm largura, altura, bytes por pixel e `Image.get_data()`. | Quatro fontes montadas uma vez. As imagens atuais são recursos Image já no formato de consulta. Os bytes são compartilháveis até uma escrita. Conversão de outro formato, descompressão ou leitura de Texture2D pode ter custo diferente. |
| `world/data/{terrain_definition,biome_definition,world_marker,world_region}.gd`, `data/world/{terrains,biomes,species}` e `data/resources` | Cores, habitats, estatísticas, referências de sprites, passagens e retângulos. | O catálogo global resolve espécies de registros antigos mesmo fora do habitat atual. |
| `world/terrain_tileset.gd` e `terrain_painter.gd` | TileSet global, fontes de atlas por textura, decoração, animações da água. Terrenos de caverna e superfície compartilham o proprietário. | Construído uma vez. Os TileMapLayer de cada chunk usam as fontes. Recriar o conjunto nas viagens alteraria custo e poderia afetar os IDs. |
| `world/chunk_manager.gd` e `object_scatter.gd` | `src` ativo, tabelas de pintura e dispersão, planos em montagem, camadas, passagens e colisões. `terrain_block` inclui vizinhança. `merge_saved_records` aplica as mudanças e `_drop_under_buildings` consulta a ocupação lógica. | `set_map` troca a origem e desmonta a área anterior. Tile de 32 px, chunk de 16 × 16, margens de 6 e 20 tiles, limite operacional 40 e orçamento de montagem 3 ms. |
| `world/{world_link,landmark,landmark_part_node}.gd` e cenas | Marcadores e máscaras ficam disponíveis mesmo sem seus nós. `_build_landmarks` limpa as partes anteriores. | As cenas, colisões e passagens acompanham a área. A máscara do avião continua bloqueando 212 tiles. |
| `world/world_navigation.gd`, `player.gd` e `slime.gd` | Janela de navegação recentrada para a fonte ativa, bloqueios, profundidade da água, câmera, spawn e inimigos. | O slime é criado uma vez pelos marcadores do mapa inicial. Viagens não recriam sua recompensa. |
| `building/{building_stream,building_system}.gd` | Grade, índice e suporte lógicos permanecem mesmo sem cenas. | Só há representações próximas. A troca de fonte não demole nada. |
| `world/{world_state,world_state_store}.gd`, `systems/{save_generation,save_schema,save_paths}.gd` | Registros e gerações. Chaves dependem do mapa e da região de armazenamento do save, tipicamente 32 × 32. | Limite operacional de 48, respeitando alterações e dependências. Desmontar chunks não autoriza apagar arquivos ou descartar regiões sujas. |
| `world/debug/world_debug_overlay.gd` | O TextureRect mantinha a ImageTexture do último minimapa mesmo oculto. | A 0.10.8 limpa textura e identificador ao fechar. A próxima abertura recria a imagem integral. |

Os scripts nessa tabela estão sob `scripts/`. Conferimos também os executores de `tests/` e os instrumentos de `tools/world_authoring/`. Não foi necessário reexportar nenhum mapa nem mudar as cenas, o autor de mapas ou o importador.

## Inventário medido na 0.10.7

Uma unidade da imagem equivale a um tile nestes arquivos. RGB8 ocupa 3 bytes por pixel e L8 ocupa 1. PNG corresponde ao arquivo fonte no repositório, sem contar empacotamento para Android.

| Mapa e origem global | Dimensões | Tiles | Terreno RGB8 em bytes | Bioma RGB8 | Densidade L8 | Total de pixels em MB | PNG em bytes, na ordem das camadas | Marcadores / regiões / tiles bloqueados por marcos | Mediana de setup em ms |
|---|---:|---:|---:|---:|---:|---:|---|---|---:|
| overworld (−256,128) | 1280 × 1024 | 1.310.720 | 3.932.160 | 3.932.160 | 1.310.720 | 9,175040 | 74.607 / 16.985 / 321.120 | 39 / 14 / 212 | 0,282 |
| cave_small (800,0) | 40 × 32 | 1.280 | 3.840 | ausente | ausente | 0,003840 | 251 | 1 / 0 / 12 | 0,058 |
| cave_medium (896,0) | 64 × 48 | 3.072 | 9.216 | ausente | ausente | 0,009216 | 377 | 1 / 0 / 12 | 0,070 |
| cave_large (992,0) | 96 × 72 | 6.912 | 20.736 | ausente | ausente | 0,020736 | 718 | 1 / 0 / 12 | 0,044 |

Cada camada existente tem a resolução da linha. A soma dos terrenos é 3,965952 MB. As seis imagens somam **9,208832 MB** de dados úteis consultados. A carga da configuração completa no ensaio isolado aumentou a memória estática em 49,228 MB e o RSS em cerca de 42 MB, incluindo dependências. A mediana de tempo para essa carga foi 277,212 ms. O monitor da Godot inclui arredondamentos de alocação. Não se pode atribuir todo esse aumento aos mapas.

As quatro fontes juntas liberaram **59.880 bytes** de memória estática quando removidas do experimento com a configuração viva. O RSS não baixou em nenhuma das três rodadas. As tabelas numéricas de propriedades têm 119 bytes úteis por fonte, fora índices, dicionários, referências e máscaras. Liberar isoladamente cada Image, depois das fontes, invalidou o WeakRef e a entrada de ResourceLoader. O custo observado é incompatível com a hipótese de uma segunda cópia integral exclusiva de cada MapSource. A parte exclusiva do RSS de cada mapa é indeterminada devido ao compartilhamento e à reutilização de páginas.

Veja [decisão e medições dos protótipos](0108_MAP_DATA_STREAMING.md) e [dados da comparação](0108_MEDICOES.md).
