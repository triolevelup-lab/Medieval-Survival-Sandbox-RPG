# 0.10.6 — World Streaming & Memory Management

A exploração extensa terminou com **48 regiões residentes em vez de 540**. São 492 entradas a menos, redução de 91,1% nessa coleção. O cache guarda somente o estado local de recursos, muitas vezes vazio. O RSS do processo permaneceu próximo de 217 MB. O resultado demonstrado é a limitação da retenção durante a exploração. Não há evidência de economia expressiva de RAM total.

## Origem e segurança

1. A base é 1d40eda0447e93f5d6450c48cef25eba2e11bfd4.
2. A origem é codex/save-integrity-0.10.5, à frente de claude/exciting-gates-7vdupq.
3. A entrega usa codex/world-streaming-0.10.6, sem merge ou atualização da main.
4. Partimos de uma árvore limpa. A cópia de auditoria com import local diferente foi preservada. Os dados de teste foram separados por diretórios XDG.
5. Antes do cache, validamos índices alternados, identidade, SHA-256, recuperação, aviso e recusa de sessão.
6. A [auditoria individual](0106_AUDITORIA.md) explica as duas expectativas de temporários, cinco de formato e três de mundos. Uma expectativa adicional de recuperação por nome apareceu intermitentemente durante a regressão e foi substituída por uma conferência prévia do candidato e dos bytes. O escritor permaneceu intacto.
7. As matrizes na base e sob pressão terminaram com PASS. Cada uma usou 202 processos, 23 interrupções deliberadas e 147 checagens de estado depois da abertura. As três contagens descrevem aspectos diferentes do ensaio.

## Arquitetura, retenção e descarte

8. Chunks de 16×16 tiles passam por fila, pintura, planejamento, instanciação incremental e conclusão. A tela continua com prioridade sobre o teto configurado.
9. A partida determina o lado da região de armazenamento. O padrão de 32×32 tiles normalmente agrupa quatro chunks.
10. A função anterior de liberação estava sem integração com o uso normal. Descarregar o nó visual deixava até registros vazios na tabela.
11. O roteiro da auditoria voltou a produzir 66 regiões, 147 descargas, 9 chunks e zero pendências. No ensaio controlado as janelas de câmera puderam variar levemente.
12. Adotamos LRU, com contador de acesso em RAM e manutenção diferida por eventos.
13. A comparação de traços favoreceu o descarte seletivo em retornos recentes. O [contrato do cache](0106_CACHE_REGIOES.md) registra as alternativas e os resultados.
14. O total tende a 48 após a manutenção. O pico momentâneo pode ultrapassar esse valor até o término da operação ou enquanto as entradas estiverem protegidas.
15. A função required_regions enumera a área dos chunks vivos e o estado acrescenta as chaves dos recursos registrados.
16. A fila e os planos parciais já participam da proteção. Um cancelamento deixa de proteger somente o que saiu da tabela de chunks.
17. As regiões alteradas ficam protegidas até a confirmação, mesmo sem nós associados.
18. A falha simulada conservou 55 pendências e 566 registros. A repetição bem-sucedida reduziu o conjunto a 48. Um timer interrompido não inicia um ciclo de escrita por quadro.
19. O leitor continua passando por session.checked. Uma falha irrecuperável interrompeu a montagem do chunk e pausou o jogo no sandbox. Uma ausência legítima não criou arquivo.
20. As três cavernas usam chaves próprias. Os testes modificaram pedras, saíram das cavernas, verificaram o descarte e consultaram os mesmos IDs e HP após reabrir.
21. A viagem confirma a localização antes de descarregar a origem. A injeção de falha manteve o jogador no mapa anterior.
22. A descarga remove o vínculo de persistência do recurso, desconecta o sinal, retira-o do índice e agenda a liberação. Os planos concluídos já liberavam os temporários.
23. O índice dos recursos caiu a zero na descarga completa do cenário vazio de construções. No destino final do ensaio extenso, ambas as versões continham 37 registros no índice.
24. O nó de teste deixou de existir após o processamento de queue_free. Na última janela acelerada havia 1.011 nós e zero órfãos em ambas as versões.

## Medições e validação

25. O teste de dez minutos contabilizou 800 descartes. O contador inclui saídas repetidas da mesma chave.
26. [Medições](0106_MEDICOES.md) separa RSS, pico do processo, memória estática e bytes em disco.
27. Também separa a montagem, o descarregamento, a manutenção, a leitura e os tempos por quadro. O cache menor produziu mais consultas fora da RAM em voltas que excediam sua capacidade.
28. Em 602,724 segundos, o ensaio de teletransportes realizou 211 deslocamentos e cobriu 500 regiões distintas. O RSS amostrado variou de 209,70 a 211,66 MB. Zero órfãos nas amostras. As voltas aceleradas são outro experimento. Sem ensaio real de 30 ou 60 minutos.
29. A manutenção não solicita gravações e a exploração acelerada sem alterações não gravou arquivos regionais. O custo de salvar estruturas foi medido separadamente em 600 e 6.000 peças.
30. Nas cargas comparáveis não houve alteração de formato ou inclusão de campos de cache. Os totais de dados da partida foram 592.325 e 5.936.075 bytes, respectivamente, sem o auxiliar de coordenadas.
31. Compatibilidade confirmada para as cópias de teste da 0.10.3, 0.10.4 e 0.10.5. Este resultado não autoriza escrever com versões antigas sobre uma pasta transacional.
32. Os 14 ambientes renderizados e 38 comparações de geometria coincidiram. Os testes de atlas e shader passaram nos critérios anteriores, com a ressalva histórica nos empates forçados.
33. A última execução sem janela passou nas 1.021 verificações de 46 fases. Os [resultados das suítes](0106_TESTES.md) preservam as falhas iniciais, a repetição de compat0101 e a revisão da expectativa de backup. Os [dados de reprodução](0106_EVIDENCIAS.md) identificam as revisões de código.
34. A suíte de streaming em árvore limpa passou nas sete fases, 204 verificações incluindo a preparação da casa. Houve erro de ordem de importação da fonte e do tema na primeira passagem. A segunda resolveu esses recursos.
35. Android físico, exportação e PSS pendentes. O [roteiro manual](0106_TESTES.md) inclui pausa, salvamento, viagens, retorno e reabertura.

## Arquivos

36. Criados na atualização

|Caminho|Finalidade|
|---|---|
|tests/streaming_0106.gd|Amostras, rota, voltas aceleradas e janelas fixas|
|tests/run_streaming_0106.py|Processos isolados, cenários e repetição|
|tests/replay_cache_0106.py|Simulação das políticas sobre o traço|
|tests/region_cache_0106.gd|Invariantes, falhas, cavernas, casa e reabertura|
|tests/traversal_0106.gd|Travessia física pelo joystick|
|tests/world_render_0106.gd|Capturas controladas de ambiente|
|tests/soak_0106.gd|Sessão prolongada com amostras|
|CHANGELOG_0106.md|Notas da versão|
|docs/0106_AUDITORIA.md|Ciclo de vida e contratos anteriores|
|docs/0106_CACHE_REGIOES.md|Invariantes e limites|
|docs/0106_MEDICOES.md|Comparação quantitativa|
|docs/0106_TESTES.md|Resultados e roteiro Android|
|docs/0106_EVIDENCIAS.md|Comandos e referências|
|docs/0106_RELATORIO.md|Relatório geral|
|docs/0106_dados/stream.csv, houses.csv, soak.csv|Dados de exploração, construções e sessão longa|
|docs/0106_dados/eventos.txt, fases.txt, hashes.txt|Trechos do console, totais por fase e comparações determinísticas|

37. Arquivos existentes alterados

|Caminho|Finalidade|
|---|---|
|scripts/world/world_state.gd|Chaves espaciais, recência, proteção, métricas, memória baixa e avisos|
|scripts/world/chunk_manager.gd|Dependências dos chunks, visibilidade, cancelamento, interrupção de montagem e tempos|
|scripts/world/debug/world_debug_overlay.gd|Contadores de cache e memória estática em MB|
|tests/world_tests_0104.gd|Validação de recuperação, formato e isolamento|
|tests/save_integrity_0105.gd|Pressão opcional antes e depois de construir e coletar|
|tests/operations_0105.gd|Pressão antes e depois dos golpes de mineração|
|project.godot|Somente config/version|
|README.md, CHANGELOG.md|Referências à versão, compatibilidade e histórico|

## Limitações e próxima etapa

38. A meta se aplica à quantidade de regiões e não aos bytes do processo. Uma região densa pode pesar mais que dezenas de regiões vazias. As janelas transitórias, as escritas pendentes, a variação de CPU, o alocador, os recursos compartilhados e o uso de memória de vídeo limitam as conclusões. Não se demonstrou segurança contra falha física de energia nem ausência de travamentos em celulares.

39. **Diagnóstico preliminar para a 0.10.7.** World._setup_world_state restaura bancadas e chama BuildingSystem.restore_from_world_state. A leitura copia a coleção de estruturas, resolve definições, células, slots, rotação, espelhamento, estado de portas e janelas e progresso. _spawn separa pisos, entidades e telhados. A grade mantém células, arestas, vértices e telhados. Conexões, colisões e identificação de cômodos dependem da vizinhança. Peças restauradas entram em register_global. Bancadas entram também em index_add. A busca de peças e a supressão de geração sob elas ainda consultam objetos globais. _drop_under_buildings usa pegadas, área ocupada pelos pisos e exceção para telhados. refresh_globals percorre nós distantes mesmo quando todos estão inativos.

O próximo projeto deve preservar IDs, ocupação, limites da pegada, ligações nas bordas, suporte do teto, portas abertas, obstáculos, interação, progresso, inventário e demolição independentemente do nó visual. Uma casa que cruza chunks não pode reaparecer em duplicidade nem perder sua continuidade. _structures contém o estado autoritativo em memória e _structure_json reaproveita os bytes UTF-8 de registros não substituídos. A segunda coleção custou cerca de 4,76 MB estáticos na carga de 6.000 peças. O custo isolado da primeira não foi medido. Não houve regionalização das peças nesta entrega.

40. **Conclusão.** O cache deixou de acompanhar indefinidamente o conjunto de regiões visitadas. Os casos de persistência, inclusive o retorno à casa, passaram com descarte real. A memória total em mundos construídos continua sujeita ao número de peças. A próxima decisão técnica deve considerar as medições em aparelho e os custos dos nós globais.
