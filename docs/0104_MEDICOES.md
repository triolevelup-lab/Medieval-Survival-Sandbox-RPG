# 0.10.4: medições da 0.10.3 e da 0.10.4 no mesmo computador e no mesmo dia

**Nenhum número antigo foi reaproveitado.** Como a 0.10.3 foi medida:

- a partir de uma cópia exata do commit dela (`08694f3`), feita com `git archive` numa pasta fora do projeto;
- com a mesma ferramenta nas duas versões, copiada para a cópia da 0.10.3:
  - `tools/world_authoring/benchmark_persistencia.gd`, nova nesta versão;
  - `tools/world_authoring/benchmark_world.gd`, já existente e não alterada;
- com a pasta de teste limpa (fase `clean`) antes de cada medição;
- 2 vezes cada tamanho de save na série de construções, e 3 vezes cada versão na medição dos chunks.

> **Onde foi medido.** Computador de desenvolvimento na nuvem:
>
> - Linux, Intel Xeon @ 2,30 GHz, 4 núcleos;
> - Godot 4.3 oficial, **sem janela** (`--headless`);
> - **sem placa de vídeo**, por isso nenhuma medição de VRAM foi feita. A 0.10.4 não muda nenhuma textura.
>
> **Não é um celular. Nenhum número deste documento vem do Android.**

## Unidades

- **MB = megabyte decimal: 1 MB = 1.000.000 bytes.** Todos os números deste documento usam essa unidade.
- A ferramenta antiga `benchmark_world.gd` imprime "MB", mas divide por 1.048.576. Ou seja, o que ela imprime são
  MiB. Os valores dela foram convertidos aqui (MiB × 1,048576 = MB). Exemplo: o log diz 149,1 → 156,3 MB.
- A ferramenta nova `benchmark_persistencia.gd` já grava em MB decimal:
  - RSS = `VmRSS` em KiB × 1024 / 1.000.000;
  - memória estática = `OS.get_static_memory_usage()` / 1.000.000.
- Tamanho de arquivo em bytes, exatamente como no disco.

## O que é cada número

| Número | O que é | Como foi obtido |
|---|---|---|
| **RAM (RSS)** | memória do processo inteiro | `VmRSS` de `/proc/<pid>/status`, depois de abrir o jogo e esperar 30 quadros |
| **Memória estática** | o que a Godot alocou (objetos, textos, dicionários) | `OS.get_static_memory_usage()` |
| **Texto guardado das estruturas** | memória que a 0.10.4 usa para não reconverter as peças que não mudaram | memória estática com o texto guardado − a mesma medida logo depois de soltá-lo |
| **Gravação do arquivo principal** | o que acontece a cada peça colocada, martelada, movida ou demolida | 10 gravações seguidas, cada uma depois de trocar o registro de 1 peça (como a martelada faz) |
| **1ª gravação** | a 1ª das 10, logo depois de abrir o jogo | tempo da 1ª gravação |
| **Gravação seguinte** | média da 2ª à 10ª | média |
| **Gravação fria** | uma gravação sem nenhum texto guardado | o texto guardado é solto e o mundo é gravado de novo |
| **Abertura** | do início de `start_game()` até o jogador estar no ponto inicial | relógio do motor |
| **Disco** | todos os arquivos do save: principal, regiões, personagem e as cópias `.bak` | soma dos tamanhos na pasta de teste |

As construções da série são casas reais: 30 peças cada, montadas pelo mesmo registro que o jogo grava. Foram 0, 20,
50, 100 e 200 casas, ou seja, 0, 600, 1.500, 3.000 e 6.000 peças. 600 peças é um jogador que construiu bastante. 6.000
é um caso extremo, medido para ver como o custo cresce.

## 1. Gravação do arquivo principal (a cada peça colocada, martelada, movida ou demolida)

Média de 2 repetições; entre colchetes, a menor e a maior.

| Peças | 0.10.3: gravação seguinte | **0.10.4: gravação seguinte** | 0.10.3: 1ª depois de abrir | 0.10.4: 1ª depois de abrir |
|---:|---:|---:|---:|---:|
| 0 | 0,22 ms | 0,34 ms | 0,48 ms | 1,08 ms |
| 600 | 15,78 ms [15,64–15,91] | **1,39 ms** [1,21–1,56] | 18,49 ms | 14,69 ms |
| 1.500 | 40,49 ms [39,32–41,67] | **2,59 ms** [2,47–2,71] | 42,50 ms | 28,63 ms |
| 3.000 | 100,64 ms [85,84–115,43] | **4,36 ms** [4,10–4,62] | 101,00 ms | 56,64 ms |
| 6.000 | 170,02 ms [165,98–174,06] | **9,52 ms** [9,43–9,61] | 180,98 ms | 123,83 ms |

Gravação fria, sem texto guardado:

| Peças | 0.10.3 | 0.10.4 |
|---:|---:|---:|
| 600 | 16,26 ms | 14,49 ms |
| 1.500 | 38,58 ms | 27,93 ms |
| 3.000 | 100,51 ms | 55,88 ms |
| 6.000 | 172,46 ms | 113,36 ms |

- **Ganho medido.** A partir da 2ª gravação, a 0.10.4 grava de 11 a 23 vezes mais rápido.
  - Com 600 peças: de 15,78 ms para 1,39 ms.
  - Com 6.000 peças: de 170 ms (cerca de 10 quadros a 60 quadros por segundo, um engasgo visível a cada martelada)
    para 9,5 ms.
- **A 1ª gravação depois de abrir ainda converte todas as peças.** Ela continua crescendo com o número de peças, mas
  é 21 % a 44 % mais rápida que antes, porque não usa tabulação.
- **Com 0 peças a diferença está no ruído:** 0,22 contra 0,34 ms, em gravações abaixo de 1,1 ms.
- Na 0.10.3, a 1ª gravação e as seguintes custam quase o mesmo, porque todas convertem todas as peças.

**Por que melhorou (verificado por teste, fase `format0104`):**

- o arquivo principal sai sem tabulação;
- o texto de cada peça que não mudou é reaproveitado;
- só a peça alterada é convertida de novo.

O conteúdo é o mesmo: o teste compara o JSON novo com o `JSON.stringify(to_dict(), "\t")` antigo, chave por chave.

## 2. Memória

### 2.1 RAM e memória estática depois de abrir

| Peças | RSS 0.10.3 | RSS 0.10.4 | Estática 0.10.3 | Estática 0.10.4 | Nós | Objetos |
|---:|---:|---:|---:|---:|---:|---:|
| 0 | 202,34 MB | 202,58 MB | 149,38 MB | 149,50 MB | 1.739 = 1.739 | 8.140 = 8.140 |
| 600 | 215,06 MB | 215,19 MB | 159,55 MB | 159,68 MB | 3.579 = 3.579 | 10.220 = 10.220 |
| 1.500 | 233,81 MB | 234,25 MB | 174,56 MB | 174,69 MB | 6.339 = 6.339 | 13.340 = 13.340 |
| 3.000 | 265,40 MB | 266,29 MB | 199,85 MB | 199,98 MB | 10.939 = 10.939 | 18.540 = 18.540 |
| 6.000 | 328,16 MB | 328,85 MB | 249,76 MB | 249,89 MB | 20.139 = 20.139 | 28.940 = 28.940 |

- A memória estática da 0.10.4 é 0,12–0,13 MB maior, sempre a mesma diferença: é o código novo.
- A diferença de RSS fica entre +0,13 e +0,89 MB.
- O número de nós e de objetos é idêntico. A 0.10.4 não cria nem remove nenhum nó.

### 2.2 Texto guardado das estruturas (custo novo da 0.10.4)

| Peças | Memória do texto guardado | Tamanho do arquivo principal |
|---:|---:|---:|
| 600 | 0,48 MB | 0,197 MB |
| 1.500 | 1,19 MB | 0,493 MB |
| 3.000 | 2,38 MB | 0,986 MB |
| 6.000 | 4,76 MB | 1,978 MB |

- **Medido também na 1ª forma da mudança.** O texto era guardado como `String`, que na Godot usa 4 bytes por
  caractere:
  - 1,38 MB com 600 peças;
  - 13,78 MB com 6.000.
- Por isso a versão entregue guarda o texto em UTF-8, com 1 byte por caractere: **4,76 MB com 6.000 peças (−65 %)**.
  A gravação ficou um pouco mais rápida, porque não precisa mais converter o texto inteiro para UTF-8 a cada vez.
- O arquivo gravado é o mesmo nas duas formas: 1.977.898 bytes com 6.000 peças.
- O que sobra acima do tamanho do arquivo é o custo de um dicionário com 1 entrada por peça.

### 2.3 Chunks andando pelo mapa

Ferramenta `benchmark_world.gd`, chunk de 16 tiles, 40 s andando a 1× e a 3×. A memória é a estática, convertida para
MB.

| | 0.10.3 | 0.10.4 |
|---|---:|---:|
| Memória antes de abrir | 108,6 MB | 108,7 MB |
| Memória depois de abrir | 148,5 MB | 148,6 MB |
| Máximo andando a 1× | 156,3 MB | 156,4 MB |
| Máximo andando a 3× | 158,0 MB | 158,1 MB |
| Trajeto oeste, máximo a 1× / 3× | 150,8 / 151,8 MB | 150,9 / 151,9 MB |
| Imagens do mapa (terreno, bioma, densidade) | 9,2 MB | 9,2 MB |

Os mesmos +0,1 MB do código novo. Os chunks, os objetos e os nós são os mesmos.

## 3. Processamento dos chunks

3 repetições de cada versão no trajeto padrão e 1 no trajeto oeste.

| | 0.10.3 (rep. 1 / 2 / 3) | 0.10.4 (rep. 1 / 2 / 3) |
|---|---|---|
| Custo de 1 chunk inteiro, só terreno (média) | 1,47 / 1,61 / 1,53 ms | 3,10 / 1,56 / 1,66 ms |
| Trabalho dos chunks por quadro a 1×: média | 0,08 / 0,09 / 0,08 ms | 0,09 / 0,08 / 0,09 ms |
| Trabalho dos chunks por quadro a 1×: p99 | 2,54 / 2,62 / 2,60 ms | 2,64 / 2,63 / 2,73 ms |
| Trabalho dos chunks por quadro a 1×: máx. | 3,38 / 4,29 / 3,47 ms | 4,02 / 5,04 / 3,88 ms |
| Trabalho dos chunks por quadro a 3×: média | 0,18 / 0,19 / 0,18 ms | 0,20 / 0,18 / 0,17 ms |
| Trabalho dos chunks por quadro a 3×: máx. | 3,76 / 4,05 / 3,75 ms | 5,01 / 3,81 / 3,86 ms |
| Quadros acima de 8 ms | 0 em todas | 0 em todas |
| **Quadros com buraco visível** | **0 em todas** | **0 em todas** |
| Chunks carregados a 1× (média / máx.) | 13,3 / 15 | 13,3 / 15 |
| Chunks montados / descarregados a 3× | 88 / 75 | 88 / 75 |
| Trajeto oeste a 1× e 3×: máx. por quadro | 3,60 / 3,58 ms | 3,33 / 3,52 ms |

- **A 1ª repetição da 0.10.4 saiu lenta**, inclusive na parte que só gera terreno e não usa nenhum código alterado.
  Por isso as duas versões foram medidas de novo, mais 2 vezes cada. Nas repetições os números são os mesmos.
- **Conclusão: o código dos chunks não mudou, e o custo deles também não.** Nenhuma otimização de chunk foi feita: o
  sistema já trabalha em média 0,08–0,19 ms por quadro, sem buracos. A medição não mostrou o que ganhar ali (item 22
  do relatório).

**Abertura do jogo novo (cena pronta, ms):**

| | 1ª | 2ª | 3ª |
|---|---:|---:|---:|
| 0.10.3 (rodadas 1 / 2 / 3 / oeste) | 405 / 450 / 442 / 447 | 70 / 72 / 70 / 71 | 67 / 74 / 78 / 81 |
| 0.10.4 (rodadas 1 / 2 / 3 / oeste) | 446 / 439 / 422 / 438 | 78 / 74 / 67 / 94 | 85 / 70 / 69 / 76 |

A 1ª abertura de cada processo leva 405–450 ms nas duas versões; as seguintes, 67–94 ms. Sem diferença.

## 4. Abertura de um save com construções

| Peças | 0.10.3 | 0.10.4 |
|---:|---:|---:|
| 0 | 697 ms [696–698] | 690 ms [671–709] |
| 600 | 728 ms [709–748] | 757 ms [752–762] |
| 1.500 | 930 ms [812–1.047] | 836 ms [828–845] |
| 3.000 | 1.110 ms [923–1.297] | 944 ms [932–956] |
| 6.000 | 1.288 ms [1.263–1.313] | 1.281 ms [1.280–1.282] |

**Sem diferença que se possa afirmar.** As faixas se cruzam, e a variação entre repetições da mesma versão (até
374 ms) é maior que a diferença entre as versões. O arquivo principal menor não mudou a abertura de forma mensurável.

## 5. Tamanho dos saves

| Peças | Arquivo principal 0.10.3 | Arquivo principal 0.10.4 | Disco total 0.10.3 | Disco total 0.10.4 (com `.bak`) |
|---:|---:|---:|---:|---:|
| 0 | 270 B | 208 B | 793 B | 1.462 B |
| 600 | 248.909 B | 196.648 B (−21,0 %) | 249.432 B | 394.342 B (+58,1 %) |
| 1.500 | 623.219 B | 492.658 B (−20,9 %) | 623.742 B | 986.362 B (+58,1 %) |
| 3.000 | 1.246.729 B | 985.668 B (−20,9 %) | 1.247.252 B | 1.972.382 B (+58,1 %) |
| 6.000 | 2.499.959 B | 1.977.898 B (−20,9 %) | 2.500.482 B | 3.956.842 B (+58,2 %) |

- **Cada arquivo ficou 21 % menor**, porque sai sem tabulação.
- **O espaço total no disco aumentou 58 %**, porque cada arquivo agora tem a cópia da gravação anterior (`.bak`).
  Essa foi a troca escolhida: a cópia é o que impede perder o mundo inteiro se o arquivo principal estragar.
- Com 6.000 peças, o total é 3,96 MB.
- Os arquivos de região, das árvores e pedras mexidas, também ganham `.bak`. Não entram nesta série porque ela não
  mexe em recursos.
- No teste de persistência (`persist0104`: casa com 35 estruturas, árvores e pedras mexidas, caverna), medido no fim
  da fase:
  - cada arquivo de região tem de 114 a 720 bytes;
  - o arquivo principal tem 11.716 bytes;
  - o do personagem, 607 bytes.
- Uma região gravada uma vez só ainda não tem `.bak`: a cópia aparece na 2ª gravação dela.

## 6. Outros custos que crescem com as construções (iguais nas duas versões)

| Peças | Ligar/desligar nós globais por chunk (0.10.3 / 0.10.4) | Tocar numa peça (`piece_at`) | "Nada nasce embaixo de construção" por chunk |
|---:|---:|---:|---:|
| 600 | 0,65 / 0,73 ms | 0,52 / 0,54 ms | 0,14 / 0,12 ms |
| 1.500 | 1,78 / 1,81 ms | 1,64 / 1,55 ms | 0,35 / 0,34 ms |
| 3.000 | 4,97 / 3,60 ms | 4,11 / 3,14 ms | 1,09 / 0,75 ms |
| 6.000 | 7,29 / 7,78 ms | 6,51 / 7,34 ms | 1,50 / 1,74 ms |

- Esses custos não foram alterados.
- Com 600 peças, os três ficam abaixo de 1 ms.
- Com 6.000 peças, ligar/desligar os nós globais leva 7–8 ms a cada chunk montado ou descarregado.
- Isso está registrado como limitação no relatório (itens 25 e 29). Mudar exigiria trocar a forma como as construções
  existem no mundo.

## 7. Como repetir

Série de construções, por tamanho:

```
godot --headless --path . --script res://tests/world_tests.gd -- --test-saves --phase=clean
godot --headless --path . --script res://tools/world_authoring/benchmark_persistencia.gd -- --test-saves --phase=bp_setup --houses=20
godot --headless --path . --script res://tools/world_authoring/benchmark_persistencia.gd -- --test-saves --phase=bp_measure --out=/caminho/resultado.json
```

Chunks:

```
godot --headless --path . --script res://tests/world_tests.gd -- --test-saves --phase=clean
godot --headless --path . --script res://tools/world_authoring/benchmark_world.gd -- --test-saves --sizes=16 --seconds=40
godot --headless --path . --script res://tools/world_authoring/benchmark_world.gd -- --test-saves --sizes=16 --seconds=40 --route=oeste --only-walk
```

Tudo roda na pasta de teste `user://test_sandbox/`, nunca no save de verdade.
