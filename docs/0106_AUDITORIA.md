# Auditoria da 0.10.6

Base limpa em codex/save-integrity-0.10.5, 1d40eda0447e93f5d6450c48cef25eba2e11bfd4. A linha claude/exciting-gates-7vdupq estava em fd2c3a0 (0.10.4), descendente de 08694f3 (atlas). A main continuava em 8cf678e. A árvore separada da auditoria tinha uma alteração local no import da fonte, preservada. A nova branch parte da linha transacional. A auditoria e o ZIP da 0.10.4 foram referências externas, não dependências.

## Contratos históricos

As dez falhas voltaram a ocorrer na base. A revisão 83f03a9 altera apenas tests/world_tests_0104.gd. Os dez processos de persistência passaram com 104 asserções. Os nomes das linhas abaixo identificam os cenários na ordem do log.

|Fase e expectativa anterior|Classificação e garantia verificada agora|
|---|---|
|recover0104_tmp 1, mundo pelo temporário mais novo|Contrato substituído. Um marcador inédito no temporário não pode entrar no mundo. Conferir bytes da geração e casa.|
|recover0104_tmp 2, personagem pelo temporário|Contrato substituído. XP adulterada não pode entrar. Conferir os bytes e o inventário.|
|format0104 1, troca e acréscimo no texto|Fixture inválida. Peças sem cell_x e cell_y impediam publicar. Verificar recusa e repetir a operação com células válidas.|
|format0104 2, rotação do backup|Mesma causa. Conferir o anterior após gravações realmente aceitas.|
|format0104 3, importar a parte boa de r_90_90|Entrada inválida. Região avulsa, registro de outro setor e coleção malformada não podem alimentar o jogo. Conferir ausência.|
|format0104 4, copiar estruturas inválidas para ignored_structures|Contrato substituído. Um principal modificado fora do índice fica preservado byte por byte em cópia de divergência. Conferir o original e a projeção confirmada.|
|format0104 5, publicar ignored_nodes regional|Contrato substituído. Conferir preservação integral do arquivo regional avulso em quarentena.|
|worlds0104 1, B recusa A e avisa|Contrato substituído. B tem raiz própria e abre vazio sem aviso espúrio.|
|worlds0104 2, B escreve na raiz antiga|Contrato substituído. Conferir o caminho da própria sessão de B.|
|worlds0104 3, A depende do backup compartilhado|Contrato substituído. Gravar B duas vezes e conferir o principal de A intacto e os dados de cada um.|

Os ensaios positivos preservam a cobertura de serialização e recuperação. Nenhuma mudança no escritor foi necessária para essa classificação.

## Ciclo de vida observado

|Componente|Responsabilidade e dados|Entrada e saída|Risco|
|---|---|---|---|
|world.gd, câmera e WorldConfig|Janela visível com zoom, posição, mapa e viagem|update por quadro, entrada síncrona após commit de viagem|Desmontar a origem de uma viagem recusada|
|chunk_manager.gd|Chunks de 16 tiles, margem 6/20, teto 40, orçamento 3 ms por padrão|Fila, pintura, plano, objetos, pronto. _unload desregistra, remove do índice e agenda queue_free|Uma região pode atender vários chunks em etapas distintas|
|map_source.gd, map_definition.gd, terrain_painter.gd, object_scatter.gd|Imagens do mapa, biomas, tabelas e espécies compartilhados. Bloco, decoração e plano locais|Tabelas reconstruídas em set_map, bloco e camada auxiliar saem após planejar, plano esvaziado ao concluir|O sorteio não substitui registros de espécie anterior|
|world_state.gd|Regiões naturais inclusive vazias. _registered guarda nomes, _node_keys associa IDs|_region sob demanda. release_regions_except não tinha chamadas normais|Acúmulo confirmado. A rotina antiga expulsaria todas as elegíveis de uma vez|
|save_generation.gd, save_schema.gd, world_state_store.gd, local_save_store.gd, game.gd|Sessão por mundo, índices alternados e SHA-256|checked valida inclusive em leituras tardias, commit_serialized síncrono|Confundir falha com ausência, ou reutilizar uma projeção divergente|
|Recursos e harvester.gd|Sinais, HP e recompensas|Golpe intermediário agenda save em 0,6 s. Último golpe usa commit_exhaustion e rollback|Perder alteração pendente ou duplicar item|
|world_navigation.gd|AStarGrid2D local e células de obstáculos|Reconstrução por mapa/chunk, atualização de obstáculos por sinais|Verificar remoção após o fim do quadro. Colisões de terreno usam retângulos agrupados|
|building_system.gd, world.gd|Peças, bancadas, índices globais e serialização UTF-8|Restauradas na abertura, desativadas à distância|Nós ainda residentes e consultas globais por chunk|
|world_debug_overlay.gd|Contadores e minimapa do mapa atual|F3 ou três dedos, 0,25 s, somente quando visível|Confundir memória estática com RSS|

As imagens de terreno, TileSets, PackedScenes, materiais, shaders, catálogo de espécies e texturas podem permanecer referenciados por outras instâncias. Descarregar um nó não libera necessariamente esses recursos. Nenhuma alteração de arte, de densidade ou de importador.

O roteiro externo route.gd encontrou 66 entradas após 15 destinos, 147 descargas, 9 chunks e zero alterações regionais pendentes. O rodapé 0 ok/0 falhas era apenas observacional. A coleta excedia 48 por falta de integração. Isso demonstra retenção na coleção, sem estabelecer vazamento do processo.
