# Medições · 0.10.6 e 0.10.7 com streaming de construções

## Ambiente e amostragem

- 19/12/2026, Linux x86-64, AMD EPYC 9V45, cota de duas CPUs e 8 GiB de memória no contêiner. Godot 4.3.stable.official.77dcf97d8, sem janela. O teste renderizado usa Xvfb e OpenGL por software, em separado. Nenhum número aqui mede um celular.
- O ambiente de execução mudou durante o trabalho. Repetimos toda a comparação nas duas versões no AMD. Os números exploratórios anteriores de outra máquina não compõem as tabelas. Houve cinco processos novos por lado até 6.000 peças, três com 12.000 e um ensaio de estresse com 24.000, limitando o tempo gasto nas séries mais caras. Não trate a rodada única como uma distribuição. As séries foram sequenciais, sem concorrência entre benchmarks ou com as baterias de regressão. A versão nova rodou primeiro nesta repetição. Não houve controle da cache de páginas do sistema operacional.
- Cada processo recebeu uma cópia completa da mesma partida correspondente, preparada na 0.10.6. Casas de 30 peças sem alterações no mapa oficial. Mesmo jogo, seed, ponto inicial e arte. A 0.10.7 incorpora as correções já existentes na branch completa. Não é possível atribuir toda diferença pequena à política espacial.
- RSS em MB decimais, a partir de VmRSS em KiB multiplicado por 0,001024. Amostra após abertura, chegada ao início e 30 quadros. Abertura conta desde a montagem da cena principal até a chegada, exclui a inicialização do executável. O pico é o maior VmHWM lido a cada 50 ms ao longo do processo, incluindo as gravações. A memória estática é a da Godot. PSS, RAM física do Android, texturas e VRAM são N/D neste ensaio. Não se somam os indicadores.
- Valores centrais são medianas entre processos. Na primeira tabela os colchetes mostram mínimo e máximo. Economia é base menos nova. Nas outras tabelas variação é nova menos base. Calculamos antes de arredondar. A consulta de toque é a média de 200 pontos determinísticos por processo, o filtro de recursos usa 25 chunks e a atualização dos globais tem 30 chamadas. Globais agora excluem as construções. O custo de manter as filas é medido à parte.
- A gravação seguinte é a média das gravações de mundo 2 a 10 em cada processo. Cada iteração invalida um registro ou marca o mundo vazio como modificado. É o custo do escritor, não a latência de toque de porta. O tamanho do sandbox inclui arquivos e auxiliares do ensaio. Não é a soma dos bytes escritos ao longo da sessão.
- As cenas, postes, corpos e órfãos na clareira também foram contados diretamente pelo instrumento de rota em três processos de cada versão. Corpos são filhos Body das peças, inclusive aqueles com formas desativadas. Não confundir o número de nós com o de objetos.

## Custo das casas distantes

| Peças | Rodadas por versão | RSS 0.10.6 (MB) | RSS 0.10.7 (MB) | Economia (MB) | Nós antes → depois | Tempo de abertura antes → depois (ms) | Salvar antes → depois (ms) |
|---|---|---|---|---|---|---|---|
| 0 | 5 | 207,37 [207,20 a 208,15] | 208,31 [207,70 a 208,34] | -0,9380 | 1739 → 1739 | 546,52 → 575,68 | 0,4602 → 0,4573 |
| 30 | 5 | 208,15 [207,99 a 208,27] | 208,19 [207,91 a 208,33] | -0,0328 | 1831 → 1739 | 610,08 → 592,61 | 0,6059 → 0,5752 |
| 600 | 5 | 219,93 [219,86 a 220,19] | 212,03 [211,57 a 212,52] | 7,90 | 3579 → 1739 | 621,40 → 606,63 | 2,53 → 2,60 |
| 3000 | 5 | 270,61 [270,13 a 271,07] | 229,14 [228,95 a 229,23] | 41,47 | 10939 → 1739 | 883,81 → 727,88 | 10,72 → 11,17 |
| 6000 | 5 | 334,73 [334,51 a 335,35] | 251,01 [250,63 a 251,61] | 83,72 | 20139 → 1739 | 1372,84 → 920,01 | 21,77 → 20,89 |
| 12000 | 3 | 458,89 [458,86 a 458,90] | 291,73 [291,71 a 291,97] | 167,16 | 38539 → 1739 | 1965,49 → 1247,56 | 41,92 → 41,39 |
| 24000 | 1 | 720,84 [720,84 a 720,84] | 379,28 [379,28 a 379,28] | 341,56 | 75339 → 1739 | 3597,95 → 1909,42 | 87,89 → 82,47 |

## Seis mil peças dispersas, observador na clareira

| Métrica | 0.10.6 | 0.10.7 | Variação |
|---|---:|---:|---:|
| RSS estabilizado (MB) | 334,73 | 251,01 | -83,72 |
| Estática (MB) | 250,24 | 179,60 | -70,64 |
| Pico RSS amostrado até sair (MB) | 356,27 | 273,76 | -82,51 |
| Nós | 20139 | 1739 | -18400 |
| Objetos Godot | 28943 | 14147 | -14796 |
| Globais | 6004 | 4 | -6000 |
| Globais ativos | 0 | 0 | 0 |
| Peças lógicas | 6000 | 6000 | 0 |
| Abertura (ms) | 1372,84 | 920,01 | -452,84 |
| Consulta de toque (ms) | 4,44 | 0,0028 | -4,44 |
| Filtro natural por chunk (ms) | 0,9714 | 0,0084 | -0,9630 |
| Atualizar globais (ms) | 5,90 | 0,0068 | -5,90 |
| Primeira gravação do mundo (ms) | 184,22 | 157,61 | -26,61 |
| Gravações 2 a 10 (ms) | 21,77 | 20,89 | -0,8874 |
| Gravação do personagem (ms) | 0,5108 | 0,5072 | -0,0036 |
| Cache de serialização (MB) | 4,76 | 4,76 | 0,0000 |
| Arquivo central (bytes) | 1977898 | 1977898 | 0 |
| Total medido no sandbox (bytes) | 5940905 | 5940905 | 0 |
| Cenas de peças | 6000 | 0 | -6000 |
| Postes | 1600 | 0 | -1600 |
| Corpos de peças | 2400 | 0 | -2400 |
| Nós órfãos | 0 | 0 | 0 |

## Cidade sintética com seis mil peças

| Métrica | 0.10.6 | 0.10.7 | Variação |
|---|---:|---:|---:|
| RSS (MB) | 337,20 | 287,87 | -49,33 |
| Estática (MB) | 253,35 | 210,52 | -42,83 |
| Nós | 20369 | 8696 | -11673 |
| Objetos | 29254 | 22154 | -7100 |
| Cenas de peças | 6000 | 2067 | -3933 |
| Postes | 1600 | 655 | -945 |
| Corpos de peças | 2400 | 969 | -1431 |
| Órfãos | 0 | 0 | 0 |

### Quadros na cidade, joystick, limite de 60 FPS

| Métrica | 0.10.6 | 0.10.7 | Variação |
|---|---:|---:|---:|
| Amostras | 1257 | 1257 | 0 |
| Média (ms) | 16,65 | 16,65 | 0,0028 |
| Mediana (ms) | 16,66 | 16,66 | 0,0000 |
| P95 (ms) | 16,80 | 16,79 | -0,0170 |
| P99 (ms) | 19,04 | 17,70 | -1,34 |
| Máximo (ms) | 27,45 | 22,59 | -4,86 |
| Acima de 16,67 ms | 483 | 477 | -6 |
| Acima de 33,33 ms | 0 | 0 | 0 |

### Quadros na rota de saltos, sem limite explícito

| Métrica | 0.10.6 | 0.10.7 | Variação |
|---|---:|---:|---:|
| Amostras | 367 | 266 | -101 |
| Média (ms) | 9,23 | 6,77 | -2,46 |
| Mediana (ms) | 10,05 | 6,90 | -3,15 |
| P95 (ms) | 17,04 | 7,09 | -9,95 |
| P99 (ms) | 24,08 | 10,56 | -13,52 |
| Máximo (ms) | 33,35 | 12,91 | -20,44 |
| Acima de 16,67 ms | 23 | 0 | -23 |
| Acima de 33,33 ms | 1 | 0 | -1 |

## Interpretação dos tempos

Foram três processos por cenário e versão. Os intervalos entre sinais de quadro foram agrupados por cenário, com percentis pelo posto superior. Por isso, a quantidade de amostras varia com os quadros necessários para completar cada viagem. A cidade usa 420 passos de física com joystick por rodada após estabilização. O valor de 16,65 ms reflete também o limitador de FPS. A rota salta entre cinco destinos, repete o primeiro e volta ao ponto de partida. O tempo por parada inclui espera pelo terreno e mais seis quadros. A mediana das 21 paradas foi de 158,46 para 81,45 ms. O P95 passou de 186,06 para 95,09 ms.

Na rota da 0.10.7, cada casa observada carregou 30 peças. Cada execução montou 180 representações, removeu 180 e voltou com filas vazias. Nas três execuções a montagem acumulada foi de 8,22 a 8,90 ms e a remoção de 2,27 a 2,79 ms. A mediana por execução dividida pelas 180 operações dá 0,0463 ms por carga e 0,0148 ms por remoção. A liberação posterior no fim do quadro não entra no cronômetro de remoção. O maior passo do gerenciador foi de 1,53 ms. A 0.10.6 não tinha etapas equivalentes de carga e remoção das cenas de casas durante o percurso. A mediana da indexação inicial de peças na rota foi de 29,75 ms e a da reconstrução de cômodos, 28,30 ms.

**A chegada a uma cidade ainda pode causar uma pausa.** A cidade sintética é uma malha compacta de 200 casas. A nova versão manteve 2.020 peças antes do movimento e 2.067 ao terminar, incluindo a margem de retenção. A janela do joystick começou depois da montagem inicial. O contador de maior passo do streaming em toda a execução, que inclui a carga síncrona, marcou 121,69, 104,85 e 131,93 ms. Esses picos não aparecem no P99 durante a caminhada. Não há garantia de 60 FPS na chegada. A medição sustenta separar a preparação da periferia da área crítica em uma próxima etapa.

Com o mundo vazio, a nova versão usou 0,94 MB a mais na mediana e levou cerca de 29 ms a mais para abrir. Com 30 peças, a diferença de RSS ficou em 0,03 MB. Os intervalos se sobrepõem nesses dois casos. A mediana de gravação aumentou 0,07 ms com 600 peças e 0,45 ms com 3.000. A quantidade de estruturas continua determinando o custo de publicação. No teste de 6.000 peças houve uma queda de 0,89 ms, pequena diante da economia observada no carregamento. A abertura ainda lê e valida o conjunto inteiro. Nem o custo de salvar nem a memória de registros foram eliminados.

A rota não atribui automaticamente as mudanças de sequência ao streaming. O jogador se desloca e já havia autosave. A prova isolada é a fase `cycle`, que estabiliza os saves pendentes, interrompe o acompanhamento de posição e verifica que nem a sequência da geração, nem os registros ou os itens mudam com as remontagens. Não medimos amplificação física de escrita ou bytes por minuto por operação. Os dados completos estão em [distância](0107_streaming_dados/distancia.json), [rota](0107_streaming_dados/rota.json) e [cidade](0107_streaming_dados/cidade.json).

## Escrita atribuível ao streaming

No teste Linux `building_io.gd`, após confirmar os saves pendentes e fixar o personagem, mudamos apenas a área de interesse das construções. Em 60.002 ms, com 6.000 peças, houve 121 visitas, 4.890 cargas, 4.890 descargas, **zero gerações novas por minuto** e zero bytes de variação em `wchar` de `/proc/self/io`. A medição não inclui a impressão posterior do resultado.

No controle positivo, depois desse minuto, a atualização explícita de um registro gerou uma confirmação `world`, com variação de 3.956.192 bytes de escrita lógica e tempo de 31,929 ms. O cronômetro da publicação mediu 21,220 ms. A diferença de 10,709 ms inclui serialização e outros custos externos à publicação. Não foi possível separar a serialização pura. O contador do Linux acompanha bytes entregues às chamadas de escrita do processo, inclusive réplicas e índices. Não mede desgaste da memória flash, quantidade de dados persistidos após falta de energia ou bytes físicos de disco. Na repetição em outro clone foram 124 visitas em 60.252 ms, 5.010 cargas e descargas, zero confirmações e zero bytes na mesma janela. O controle marcou 3.956.192 bytes e 31,210 ms, dos quais 21,871 ms na publicação. Os dois ensaios funcionais ocorreram junto de outras suítes, fora da comparação de desempenho.

## Dez minutos na versão de entrega

No AMD, o clone de `60e4ae5` completou 441 deslocamentos em 600,938 s, por reposicionamento automatizado entre a clareira e casas dispersas, com espera de 0,8 s após cada chegada. O ensaio é funcional, com outras verificações em paralelo. Não foi caminhada contínua. O teste conferiu a cada chegada os 6.000 registros, a contagem do grupo de nós, o limite de 48 regiões, a disponibilidade da sessão e a presença da casa ou a ausência de peças e postes, conforme o destino. O máximo observado nas chegadas foi 90 peças.

As [55 amostras na clareira](0107_streaming_dados/sessao_final.json) tiveram 1.739 nós, zero peças montadas e zero órfãos. O cache foi de 8 a 48 regiões. O RSS subiu de 251,92 para 265,71 MB até o deslocamento 162. O máximo amostrado na clareira foi 265,75 MB. A última amostra, no deslocamento 440, marcou 265,40 MB. A memória estática passou de 179,79 a 185,01 MB. A quantidade de objetos variou de 14.143 a 14.148. A série mostra aquecimento e posterior estabilização nessa rota. A sequência de gravações avançou de 3 a 16 com o personagem em movimento. O ensaio com posição fixa acima separa o efeito do streaming. Não executamos sessões de 30 ou 60 minutos.
