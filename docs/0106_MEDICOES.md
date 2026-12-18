# Medições de exploração e salvamento

## Método

Linux x86-64, CPU virtual Intel Xeon Platinum 8573C com cota de dois núcleos. Godot 4.3 stable 77dcf97d8, sem janela, viewport de referência 640×360 com expansão. Execuções gráficas à parte com GL Compatibility e Mesa llvmpipe. Medições de desempenho feitas em processos separados, um ensaio por vez, com diretórios XDG novos. Não houve controle do cache de páginas do sistema ou da carga externa ao contêiner.

As células mostram a mediana e, quando variam, os extremos entre colchetes. A diferença é a mediana da 0.10.6 menos a da 0.10.5. Foram três execuções por versão, seguidas de duas adicionais devido à variabilidade, alternando a ordem (base, nova, nova, base). A campanha inicial permanece nos dados. Repetições numeradas de 0 a 4. Mesma rota, mapa e parâmetros nas duas versões.

- Base original para RSS, amostras de memória estática, quadros e cargas de construção. Uma revisão intermediária acrescentou contadores sem mudar a política. As linhas † usam três execuções dessa revisão para o lado 0.10.5, com cinco da implementação nova. Onde não havia rotina de manutenção, o trabalho executado foi zero e o tempo médio por execução é indefinido.
- RSS vem de VmRSS e o pico de VmHWM em /proc/PID/status, multiplicando o valor em KiB por 1.024 e dividindo por 1.000.000. O pico é acumulado pelo processo. Memória estática vem de OS.get_static_memory_usage. Nenhuma dessas métricas é somada à memória de vídeo. Memória gráfica na bateria sem janela e PSS Android são N/D.
- Abertura mede desde o começo do script até a cena inicial mais dez quadros. Não inclui a inicialização do executável. O teste observa 90 quadros parado, 15 destinos da rota antiga com retorno, 180 quadros de joystick, 40 trocas de lado numa fronteira e três voltas aceleradas de 125 janelas que atravessam quatro regiões cada. O percurso extenso usa load_area_now, descarregamento completo entre janelas e dois quadros para destruição diferida. A câmera do jogo não comanda o trecho acelerado.
- Tempos entre process_frame na CPU, em ms, não equivalem ao tempo de GPU ou FPS em celular. O custo da captura de cada amostra é excluído. A rota de destinos inclui sincronização, preparação e hash da geometria. mean é a média por execução, p50 a mediana, p95 e p99 percentis por ordem, max o pior intervalo. over16 e over33 contam intervalos acima de 16,667 e 33,333 ms. As durações de etapas são cumulativas até o fim da terceira volta, exceto máximos e custos unitários. As etapas se sobrepõem. A leitura verificada faz parte da montagem quando o plano pede uma região.
- Pico de regiões é anterior à manutenção. Protegidas e sujas podem se sobrepor. Remontagens regionais são faltas menos chaves distintas observadas no traço com a grade padrão alinhada. São novas consultas da sessão, sem garantia de leitura física. Nessa rota as regiões estavam vazias. Não há registro de acessos históricos na implementação.
- Os mundos de 600 e 6.000 peças são cópias independentes dos mesmos dados da 0.10.4. bp_measure abre a cena, aguarda estabilização, grava dez vezes alterando uma peça por vez e mede separadamente uma gravação sem cache de serialização. first é a primeira. rest é a média das nove seguintes em cada processo. files_bytes inclui índices e réplicas, sem o arquivo auxiliar do gerador de casas. O custo do texto é a diferença de memória estática ao soltar _structure_json no teste. Os valores dos contadores e da pasta completa estão nos [dados originais](0106_dados/houses.csv).

## Comparação

|Métrica|0.10.5|0.10.6|Diferença|
|---|---:|---:|---:|

|RSS em MB, abertura|208,8305 [208,6748 a 208,9533]|209,068 [208,896 a 209,1786]|+0,2376|
|Estática em MB, abertura|151,4378 [151,4378 a 151,448]|151,6284 [151,6284 a 151,6318]|+0,1906|
|RSS em MB, parado|208,8591 [208,7035 a 208,9738]|209,0926 [208,9165 a 209,1991]|+0,2335|
|Estática em MB, parado|151,4631 [151,4631 a 151,4733]|151,6537 [151,6537 a 151,6571]|+0,1906|
|RSS em MB, 15 destinos|211,5133 [211,4273 a 211,6403]|211,8328 [211,6076 a 211,9311]|+0,3195|
|Estática em MB, 15 destinos|151,8826 [151,8795 a 151,8934]|152,0683 [152,0649 a 152,0765]|+0,1857|
|RSS em MB, fim da exploração|216,9897 [216,8381 a 217,1208]|217,2191 [217,1085 a 217,3215]|+0,2294|
|Estática em MB, fim da exploração|149,5575 [149,5567 a 149,5674]|149,4146 [149,4116 a 149,4179]|-0,1429|
|Abertura em ms|1047,745 [987,692 a 1248,53]|1072,45 [1002,602 a 1533,784]|+24,705|
|Ensaio integrado e três voltas em ms|13466,342 [12635,158 a 13976,754]|13911,507 [12549,107 a 18071,24]|+445,165|
|Pico RSS em MB|216,9897 [216,8381 a 217,1208]|217,2191 [217,1085 a 217,3215]|+0,2294|
|Residentes, 15 destinos|66 [64 a 66]|48|-18|
|Protegidas, 15 destinos|4|4|0|
|Limpas inativas, 15 destinos|62 [60 a 62]|44|-18|
|Pendentes, 15 destinos|0|0|0|
|Chunks ativos, 15 destinos|9|9|0|
|Descargas, 15 destinos|147 [144 a 147]|147|0|
|Nós, 15 destinos|1739|1739|0|
|Órfãos, 15 destinos|0|0|0|
|Índice, 15 destinos|213|213|0|
|Recursos registrados, 15 destinos|213|213|0|
|Descartes, 15 destinos|0|22|+22|
|Residentes, fim|540|48|-492|
|Protegidas, fim|4|4|0|
|Limpas inativas, fim|536|44|-492|
|Pendentes, fim|0|0|0|
|Chunks ativos, fim|4|4|0|
|Descargas, fim|1658 [1655 a 1658]|1658|0|
|Nós, fim|1011|1011|0|
|Órfãos, fim|0|0|0|
|Índice, fim|37|37|0|
|Recursos registrados, fim|37|37|0|
|Descartes, fim|0|1526|+1526|
|parado mean|6,9006 [6,8996 a 7,2878]|6,8999 [6,8278 a 6,902]|-0,0007|
|parado p50|6,902 [6,902 a 6,907]|6,907 [6,902 a 6,908]|+0,005|
|parado p95|7,035 [6,991 a 7,351]|7,078 [7,008 a 7,518]|+0,043|
|parado p99|9,836 [8,973 a 35,556]|8,358 [7,414 a 12,358]|-1,478|
|parado max|9,836 [8,973 a 35,556]|8,358 [7,414 a 12,358]|-1,478|
|parado over16|0 [0 a 2]|0|0|
|parado over33|0 [0 a 1]|0|0|
|joystick mean|6,8882 [6,8724 a 6,9259]|6,9268 [6,8719 a 6,9586]|+0,0385|
|joystick p50|6,896 [6,893 a 6,901]|6,896 [6,894 a 6,906]|0|
|joystick p95|7,155 [7,029 a 7,322]|7,142 [7,001 a 7,547]|-0,013|
|joystick p99|9,218 [7,533 a 13,186]|11,992 [7,427 a 14,638]|+2,774|
|joystick max|11,342 [7,604 a 24,966]|17,965 [7,822 a 30,772]|+6,623|
|joystick over16|0 [0 a 1]|1 [0 a 1]|+1|
|joystick over33|0|0|0|
|15 destinos mean|7,0324 [6,9596 a 7,1011]|7,3985 [7,0355 a 7,7504]|+0,3662|
|15 destinos p50|6,89 [6,875 a 6,893]|6,897 [6,88 a 6,9]|+0,007|
|15 destinos p95|11,584 [10,938 a 12,947]|11,182 [9,958 a 13,928]|-0,402|
|15 destinos p99|17,822 [17,288 a 22,311]|24,731 [18,409 a 43,163]|+6,909|
|15 destinos max|26,259 [20,526 a 28,283]|69,023 [22,558 a 99,488]|+42,764|
|15 destinos over16|6 [3 a 9]|8 [6 a 16]|+2|
|15 destinos over33|0|2 [0 a 5]|+2|
|fronteira mean|6,845 [6,8431 a 7,7971]|6,8982 [6,8446 a 6,9766]|+0,0532|
|fronteira p50|6,903 [6,895 a 6,907]|6,902 [6,889 a 6,908]|-0,001|
|fronteira p95|7,997 [7,057 a 9,16]|8,756 [7,221 a 9,702]|+0,759|
|fronteira p99|8,852 [7,101 a 58,152]|11,3 [7,886 a 14,853]|+2,448|
|fronteira max|9,006 [7,296 a 81,359]|11,535 [7,896 a 18,433]|+2,529|
|fronteira over16|0 [0 a 2]|0 [0 a 1]|0|
|fronteira over33|0 [0 a 2]|0|0|
|Faltas †|540|1574|+1034|
|Acertos †|21485 [21450 a 21485]|20451|-1034|
|Chunks prontos †|1662 [1659 a 1662]|1662|0|
|Pico de regiões †|540|52|-488|
|Taxa de acertos, % †|97,5482 [97,5443 a 97,5482]|92,8536|-4,6947|
|Remontagens regionais †|0|1034|+1034|
|Montagem em ms †|5505,234 [5474,514 a 5551,873]|6411,166 [5567,966 a 8663,91]|+905,932|
|Descarregamento em ms †|144,342 [143,85 a 147,866]|166,699 [152,978 a 235,49]|+22,357|
|Leitura verificada em ms †|33,381 [30,498 a 34,247]|101,618 [85,061 a 121,454]|+68,237|
|Manutenção em ms †|0|58,853 [48,071 a 73,444]|+58,853|
|Maior manutenção em ms †|0|1,291 [0,62 a 2,174]|+1,291|
|Publicação em ms †|1,759 [1,52 a 2,106]|0,922 [0,796 a 1,812]|-0,837|
|Montagem por chunk em ms †|3,3124 [3,2999 a 3,3405]|3,8575 [3,3502 a 5,2129]|+0,5451|
|Descarga por chunk em ms †|0,0871 [0,0869 a 0,0892]|0,1005 [0,0923 a 0,142]|+0,0135|
|Por manutenção em ms †|N/D|0,1468 [0,1199 a 0,1832]|N/D|
|600 rss_mb|219,7668 [219,6685 a 219,9716]|220,0822 [219,9839 a 220,5614]|+0,3154|
|600 static_mb|159,841|160,0141|+0,1731|
|600 structure_text_mb|0,4793|0,4793|0|
|600 nodes|3579|3579|0|
|600 globals|604|604|0|
|600 active_globals|0|0|0|
|600 refresh_globals_ms|0,9141 [0,856 a 1,1089]|1,08 [0,9199 a 1,9342]|+0,1658|
|600 drop_under_buildings_ms|0,195 [0,1688 a 0,2195]|0,2233 [0,1763 a 0,2574]|+0,0283|
|600 piece_at_ms|0,7369 [0,7228 a 0,8724]|1,0103 [0,7415 a 1,1001]|+0,2734|
|600 open_ms|1367,323 [1216,311 a 1537,073]|1466,025 [1242,139 a 1672,129]|+98,702|
|600 master_save_first_ms|34,538 [27,379 a 34,937]|40,124 [30,072 a 47,269]|+5,586|
|600 master_save_rest_ms|5,5212 [5,3099 a 6,7889]|7,6324 [5,2837 a 24,7909]|+2,1112|
|600 files_bytes|592325|592325|0|
|6000 rss_mb|332,8778 [332,6853 a 334,7415]|333,0621 [332,9966 a 333,2178]|+0,1843|
|6000 static_mb|250,0568|250,2299|+0,1731|
|6000 structure_text_mb|4,7554|4,7554|0|
|6000 nodes|20139|20139|0|
|6000 globals|6004|6004|0|
|6000 active_globals|0|0|0|
|6000 refresh_globals_ms|11,8214 [10,7548 a 12,6432]|13,011 [11,4566 a 14,8652]|+1,1896|
|6000 drop_under_buildings_ms|2,172 [2,0067 a 3,1664]|2,4999 [2,2311 a 2,7411]|+0,3279|
|6000 piece_at_ms|9,9451 [8,8908 a 12,4192]|9,3581 [9,0238 a 10,7647]|-0,587|
|6000 open_ms|2837,839 [2412,084 a 3169,835]|2952,136 [2681,91 a 3726,535]|+114,297|
|6000 master_save_first_ms|375,236 [327,585 a 403,866]|418,836 [330,547 a 461,604]|+43,6|
|6000 master_save_rest_ms|48,1726 [45,6681 a 52,2597]|50,4674 [42,4107 a 58,0168]|+2,2949|
|6000 files_bytes|5936075|5936075|0|

## Leitura dos resultados

**Residência e RAM.** A última janela de cada uma das três voltas mostrou 540 entradas na base e 48 depois. Foram 540 chaves distintas contando o percurso inicial. A política descartou 1.526 entradas e fez 1.034 consultas repetidas fora do cache. O pico transitório foi de 52 antes do processamento diferido. Em repouso não houve manutenção. A tabela de registros e os metadados terminaram com o mesmo tamanho. Os nós, índice e órfãos no fim das voltas não sugerem acúmulo de objetos vivos. O RSS final subiu 0,23 MB, enquanto o contador estático caiu 0,14 MB. Esses dados não provam redução de RAM total. Há recursos compartilhados, páginas retidas pelo alocador e instrumentação do próprio ensaio (inclusive o traço de visitação).

**Tempo.** Nos 15 destinos, o p95 mediano caiu 0,40 ms, mas o p99 subiu 6,91 ms. Em duas das cinco execuções novas, houve máximos de 66,96 e 98,81 ms em um passo da montagem. Nessas mesmas execuções, o maior descarte até aquele ponto ficou em 0,425 e 0,378 ms. A soma de todos os tempos de consulta verificada até aquela etapa ficou abaixo de 10 ms nas duas. Esses contadores não identificam qual subetapa ou interrupção do sistema explica cada pico. O custo direto medido de seleção e descarte não explica sozinho a diferença. A execução com joystick teve p95 próximo de 7,15 ms nas duas versões, mas p99 superior na nova. Não se comprovou melhoria da fluidez. Vale medir separadamente pintura, plano e criação de nós no aparelho antes de alterar o orçamento de 3 ms, pois um passo iniciado é indivisível.

**Sessão longa.** A série [soak.csv](0106_dados/soak.csv) cobre 602,724 s de relógio com teletransportes, limite de 20 FPS e amostras a cada dez deslocamentos e no fim. A sessão rodou ao lado de testes funcionais, fora da medição comparativa sequencial. Foram 211 deslocamentos, 500 regiões distintas após conectar o observador, 1.938 chunks concluídos e 1.929 descarregados. Ao fim havia 48 entradas vazias, quatro protegidas, 44 elegíveis e zero pendentes. Foram 800 descartes, zero gravações regionais e 13 confirmações do mundo. As amostras tiveram entre 905 e 1.991 nós conforme o ambiente, zero órfãos, 148,86 a 153,49 MB estáticos e RSS de 209,70 a 211,66 MB. A manutenção chegou a 180,235 ms e um passo de construção de chunk a 300,217 ms sob carga concorrente. Os contadores são de tempo decorrido, sujeitos a interrupção da CPU. Nos cinco ensaios isolados o maior tempo de manutenção observado foi 2,174 ms. Não se deve extrapolar esses números para um telefone ou para uma hora real de jogo.

**Dados modificados.** Em um ensaio separado, 55 regiões sujas continham 566 registros. Uma única tinha 512 e as outras, um cada. Após confirmação houve vinte leituras efetivas da mais densa com verificação de HP e hashes. Não se mediu um custo exato de memória por dicionário ou por entrada persistida.

**Gravações e construções.** As medianas das gravações seguintes aumentaram em 2,11 ms para 600 peças e 2,29 ms para 6.000. Houve dispersão de 5,28 a 24,79 ms na primeira carga da versão nova. O gerenciador não percorre o cache durante a gravação, apenas agenda manutenção se houver excesso. O cenário abriu com nove chunks, longe das casas. Permaneceram 604 ou 6.004 objetos globais, nenhum ativo no ponto da medição. A versão nova com 6.000 peças usou 333,06 MB de RSS, contra 220,08 MB com 600. A diferença inclui nós, índices e dados de estruturas, sem atribuição causal a uma única coleção. O custo de refresh_globals e da busca por peça justifica investigar a representação de estruturas fora da tela. Não houve alteração no escritor nem na quantidade de bytes da partida.
