# 0.10.7 · Carregamento dinâmico de construções

Quando o jogador deixa uma casa, o jogo pode liberar as cenas, os desenhos auxiliares e as colisões físicas dela. O arquivo da partida continua guardando as peças. Um índice em memória mantém a ocupação e os apoios enquanto a área está longe. A câmera pode voltar, outra construção pode depender da mesma parede e o gerador continua sabendo onde há um piso.

Nas cinco aberturas do cenário de 6.000 peças distantes, a mediana do RSS no Linux passou de **334,73 MB para 251,01 MB**. A redução foi de **83,72 MB**. A árvore de cenas tinha 20.139 nós e passou a ter 1.739. Os 6.000 registros permanecem. A diferença de 112,98 MB entre duas quantidades de peças da versão antiga não era uma previsão de economia.

- [Auditoria, índice espacial, custo e persistência](0107_ARQUITETURA_STREAMING.md)
- [Medições de memória, tempo e armazenamento](0107_STREAMING_MEDICOES.md)
- [Procedimentos reproduzíveis e roteiro Android](0107_STREAMING_TESTES.md)
- [Resultados e evidências](0107_STREAMING_EVIDENCIAS.md)
- [Primeira parte da 0.10.7, com recuperação de save e portas](0107_RELATORIO.md)

## De onde vem a versão

A referência de desempenho é `codex/world-streaming-0.10.6` no commit `9a9ec34dbfeb5f263df1e7b5f08a79e5fdecc42a`. A branch solicitada `codex/dynamic-building-streaming-0.10.7` nasceu dessa referência. Antes de editar, avançou linearmente pelos 13 commits que já faziam parte da versão completa, até `6203ffcf57da722b9b563a29f26d0da3b8d82dff`. A configuração já dizia 0.10.7. O nome histórico da pasta de saves não mudou. O último commit de código do jogo é `60e4ae553211a88d03e9dc8ba9c467e3ddcf5908`. Os commits seguintes acrescentam a conferência de registros legados, a medição de escrita e documentam a entrega. O SHA da publicação é o da ponta da [branch no GitHub](https://github.com/triolevelup-lab/Medieval-Survival-Sandbox-RPG/tree/codex/dynamic-building-streaming-0.10.7).

## Alterações desta etapa

Todos os caminhos abaixo são relativos à raiz. As mudanças da primeira parte da 0.10.7 estão no relatório anterior.

| Caminho | Mudança |
|---|---|
| `scripts/building/building_stream.gd` | Novo índice, projeção lógica, interesse da câmera e do jogador, filas de IDs e métricas |
| `scripts/building/building_system.gd` | Restauração por ID, suporte, posição, consultas, progresso, portas e reversão |
| `scripts/building/building_piece.gd` | Geometria local compartilhada entre o índice e a física |
| `scripts/building/building_autotiler.gd` | Máscaras independentes das cenas vizinhas e postes limitados às arestas residentes |
| `scripts/building/building_placement_controller.gd` | Conectividade da prévia pelos registros |
| `scripts/building/construction_worker.gd` | Cancela a martelada pendente ao sair a representação |
| `scripts/main.gd` | Limpa seleções, movimentação, confirmação de demolição e interfaces dependentes |
| `scripts/hud.gd` | Observa a distância durante a interação com bancada ou livro e desativa a verificação ao fechar |
| `scripts/ui/construction_window.gd` | Expõe a referência da bancada em uso |
| `scripts/world.gd` | Mapa, montagem do índice, posicionamento de bancadas, validação e consulta de navegação |
| `scripts/world/chunk_manager.gd` | Coordenação de carga gradual, troca de mapa e sobreposição de recursos naturais |
| `scripts/world/world_navigation.gd` | Aceita bloqueadores retangulares sem precisar criar as cenas |
| `scripts/world/world_state.gd` | Consulta dos IDs e leitura de um registro por vez |
| `tools/world_authoring/benchmark_persistencia.gd` | Separa as contagens lógicas das cenas |
| `tests/world_tests.gd`, `tests/world_tests_010.gd`, `tests/world_tests_0101.gd`, `tests/world_tests_0104.gd`, `tests/world_tests_atlas.gd` | Visitas e contratos históricos, com justificativa individual no roteiro |
| `tests/building_route.gd`, `tests/building_city.gd`, `tests/building_soak.gd` | Novas medições de rota, cidade e sessão prolongada |
| `tests/building_scene.gd`, `tests/building_hall.gd` | Novos cenários de imagem e de cômodos contíguos |
| `tests/building_legacy.gd` | Verifica coordenadas negativas, conflitos, metadados e registros desconhecidos |
| `tests/building_io.gd` | Novo controle de escrita por minuto com o personagem parado |
| `tests/building_lifecycle.gd`, `tests/building_journey.gd` | Novas verificações de falhas, interações e viagem com reabertura |
| `tests/run_building_stream.py`, `tests/measure_buildings.py` | Novos executores de processos e medições |
| `README.md`, `CHANGELOG.md`, `CHANGELOG_0107.md`, `docs/0107_RELATORIO.md` | Referências desta continuação sem excluir as evidências anteriores |
| `docs/0107_ARQUITETURA_STREAMING.md`, `docs/0107_STREAMING_RELATORIO.md`, `docs/0107_STREAMING_MEDICOES.md`, `docs/0107_STREAMING_TESTES.md`, `docs/0107_STREAMING_EVIDENCIAS.md` | Novos documentos técnicos |
| `docs/0107_streaming_dados/` | Dados brutos, resumos das fases, hashes gráficos e `.gdignore`. Inventário dos arquivos nas evidências |
| `equipe/ESTADO_ATUAL.md`, `equipe/DIARIO.md`, `equipe/PENDENCIAS.md` | Continuidade do trabalho da equipe |

## Limites e próxima decisão

Na suíte oficial do clone de `60e4ae5` houve 1.169 aprovações e uma falha em `atlas_optimization_f` na saída do lago azul, com 64 pixels diferentes em quatro posições. Na repetição isolada, tanto a 0.10.6 quanto a entrega passaram em 34/34. A pendência 8 continua aberta. Os quatro pares de capturas das construções foram idênticos.

O carregamento inicial e os saltos podem exigir uma quantidade grande de trabalho de uma vez em cidades. Uma casa muito extensa ainda pode exigir percorrer uma grande cobertura. A topologia existente tem limite de 160 células por lado. A gravação do mundo ainda inclui as construções distantes. Registros e o índice continuam crescendo com o tamanho real da partida. Não há uma promessa de memória constante.

A próxima investigação recomendada é medir as pausas de chegada a áreas densas em aparelho real, junto com o custo das gravações. Avaliar a divisão física dos registros somente com orçamento, migração e recuperação transacional próprios. Mapas sob demanda, texturas, animais e rede continuam fora desta entrega.
