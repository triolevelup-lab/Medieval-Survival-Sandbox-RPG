# 0.9.0 — Medições no mapa novo (1024 × 1024 tiles), dados brutos

Gerados por `tools/world_authoring/benchmark_world.gd` **no mapa novo**. O trajeto começa no Local do Acidente e
passa pela floresta do oeste, pela floresta densa e pelas planícies. **Os números da 0.8.0 (`docs/080_MEDICOES.md`)
eram do mapa antigo de 384 × 384 e não valem para este.**

**Onde foi medido:** computador de desenvolvimento na nuvem (Linux, Intel Xeon 2.10 GHz, 4 núcleos, Godot 4.3, sem
janela, sem placa de vídeo). **NÃO é um celular.** Servem para comparar configurações entre si. No Android os tempos
serão maiores: confira no aparelho pelo painel de depuração (F3 / toque com três dedos).

Como ler os números:
- **"Trabalho dos chunks por quadro"** é o tempo gasto pelo sistema de chunks em cada quadro: montar, descarregar,
  ligar e desligar nós. Não é o quadro inteiro.
- **"Buraco visível"** é algum pedaço da tela (640 × 360) sem o chunk pronto.
- **"Memória"** é a memória estática da Godot sem janela, que não inclui as texturas na placa de vídeo.
- **"--slowdown=4"**: cada passo de montagem demora 4 vezes mais (imita um aparelho mais lento).

Configuração do jogo (não mudou):
- chunk de 16 × 16 tiles;
- limite de 40 chunks;
- carregar a 6 tiles e descarregar a 20 tiles da tela;
- orçamento de 3 ms por quadro.

## 1. Rodada normal (tamanhos 8, 16 e 32 para comparar; o jogo usa 16)

Comando:
`godot --headless --path . --script res://tools/world_authoring/benchmark_world.gd -- --test-saves --sizes=8,16,32 --seconds=40`

```
[Bench] Linux, Intel(R) Xeon(R) Processor @ 2.10GHz, 4 núcleos, 4.3-stable (official)
[Bench] mapa overworld: 1024 x 1024 tiles | trajeto a partir do tile (247, 601)
[Bench] PARTE C — abrir o jogo novo (jogador no local do acidente)
[Bench]   abertura 1: cena pronta em 480 ms, tela pronta em 488 ms (1 quadros) | chunks 9, objetos 213, nós 1584 | memória 229.3 MB (antes de abrir: 178.6 MB)
[Bench]   abertura 2: cena pronta em 78 ms, tela pronta em 87 ms (1 quadros) | chunks 9, objetos 213, nós 1584 | memória 229.3 MB (antes de abrir: 178.6 MB)
[Bench]   abertura 3: cena pronta em 69 ms, tela pronta em 77 ms (1 quadros) | chunks 9, objetos 213, nós 1584 | memória 229.3 MB (antes de abrir: 178.6 MB)
[Bench]   imagens do mapa na memória (terreno, bioma, densidade): 7.0 MB
[Bench] PARTE A — custo por chunk (média / máximo em ms), 24 chunks por tamanho
[Bench]   tam | tiles | bloco | pintura | colisão | plano | objetos/chunk | criar 1 objeto | total terreno
[Bench]     8 |    64 | 0.09 / 0.28 | 0.21 / 0.39 | 0.04 / 0.09 | 0.29 / 0.52 | 2.9 / 7 | 0.07 / 0.12 | 0.63 / 0.92
[Bench]    16 |   256 | 0.21 / 0.28 | 0.41 / 0.65 | 0.09 / 0.17 | 0.86 / 1.08 | 11.8 / 25 | 0.05 / 0.11 | 1.57 / 2.04
[Bench]    32 |  1024 | 0.71 / 0.90 | 1.21 / 1.62 | 0.27 / 0.43 | 3.26 / 4.13 | 52.5 / 106 | 0.05 / 0.06 | 5.45 / 6.60
[Bench] mesmo mundo com qualquer tamanho de chunk: SIM (1189 objetos na área de teste)
[Bench] margens: carregar 6 tiles, descarregar 20 tiles
[Bench] PARTE B — chunk  8 tiles (limite 160 chunks), velocidade 1x, 40 s, 3520 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.11 ms, p95 0.11, p99 2.73, máx 3.35 | quadros >3 ms: 8, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 37.2, máx 45 | objetos máx 428 | nós máx 2696 | memória máx 234.4 MB
[Bench]   montagem: maior passo 1.37 ms, maior chunk inteiro 2.35 ms, chunks montados 100, descarregados 67 | maior descarga num quadro 0.69 ms, maior atualização dos nós globais 0.06 ms
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 1x, 40 s, 3520 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.08 ms, p95 0.06, p99 2.53, máx 3.59 | quadros >3 ms: 6, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 13.3, máx 15 | objetos máx 553 | nós máx 2986 | memória máx 236.8 MB
[Bench]   montagem: maior passo 1.71 ms, maior chunk inteiro 6.80 ms, chunks montados 33, descarregados 22 | maior descarga num quadro 1.09 ms, maior atualização dos nós globais 0.04 ms
[Bench] PARTE B — chunk 32 tiles (limite  10 chunks), velocidade 1x, 40 s, 3520 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.08 ms, p95 0.05, p99 2.60, máx 5.75 | quadros >3 ms: 10, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 5.3, máx 8 | objetos máx 1055 | nós máx 4945 | memória máx 250.4 MB
[Bench]   montagem: maior passo 5.71 ms, maior chunk inteiro 21.12 ms, chunks montados 12, descarregados 8 | maior descarga num quadro 2.33 ms, maior atualização dos nós globais 0.07 ms
[Bench] PARTE B — chunk  8 tiles (limite 160 chunks), velocidade 3x, 40 s, 10560 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.22 ms, p95 1.53, p99 2.98, máx 4.09 | quadros >3 ms: 21, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 40.0, máx 47 | objetos máx 459 | nós máx 2827 | memória máx 236.2 MB
[Bench]   montagem: maior passo 2.55 ms, maior chunk inteiro 3.67 ms, chunks montados 277, descarregados 236 | maior descarga num quadro 0.88 ms, maior atualização dos nós globais 0.07 ms
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 3x, 40 s, 10560 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.19 ms, p95 1.74, p99 2.97, máx 4.19 | quadros >3 ms: 22, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 13.9, máx 16 | objetos máx 615 | nós máx 3253 | memória máx 239.2 MB
[Bench]   montagem: maior passo 2.77 ms, maior chunk inteiro 10.24 ms, chunks montados 88, descarregados 75 | maior descarga num quadro 1.41 ms, maior atualização dos nós globais 0.08 ms
[Bench] PARTE B — chunk 32 tiles (limite  10 chunks), velocidade 3x, 40 s, 10560 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.19 ms, p95 1.98, p99 4.07, máx 6.17 | quadros >3 ms: 32, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 5.5, máx 8 | objetos máx 1133 | nós máx 5267 | memória máx 252.0 MB
[Bench]   montagem: maior passo 6.13 ms, maior chunk inteiro 18.97 ms, chunks montados 30, descarregados 23 | maior descarga num quadro 3.83 ms, maior atualização dos nós globais 0.05 ms
```

## 2. Imitando um aparelho 4 vezes mais lento (só o tamanho do jogo, 16)

Comando:
`godot --headless --path . --script res://tools/world_authoring/benchmark_world.gd -- --test-saves --sizes=16 --seconds=40 --only-walk --slowdown=4`

```
[Bench] Linux, Intel(R) Xeon(R) Processor @ 2.10GHz, 4 núcleos, 4.3-stable (official)
[Bench] mapa overworld: 1024 x 1024 tiles | trajeto a partir do tile (247, 601)
[Bench] PARTE C — abrir o jogo novo (jogador no local do acidente)
[Bench]   abertura 1: cena pronta em 482 ms, tela pronta em 490 ms (1 quadros) | chunks 9, objetos 213, nós 1584 | memória 229.3 MB (antes de abrir: 178.6 MB)
[Bench]   abertura 2: cena pronta em 73 ms, tela pronta em 82 ms (1 quadros) | chunks 9, objetos 213, nós 1584 | memória 229.3 MB (antes de abrir: 178.6 MB)
[Bench]   abertura 3: cena pronta em 70 ms, tela pronta em 78 ms (1 quadros) | chunks 9, objetos 213, nós 1584 | memória 229.3 MB (antes de abrir: 178.6 MB)
[Bench]   imagens do mapa na memória (terreno, bioma, densidade): 7.0 MB
[Bench] montagem de chunks 4.0x mais lenta (imitando um aparelho mais lento)
[Bench] margens: carregar 6 tiles, descarregar 20 tiles
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 1x, 40 s, 3520 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.25 ms, p95 2.50, p99 4.98, máx 8.22 | quadros >3 ms: 87, >8 ms: 1 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 13.3, máx 15 | objetos máx 553 | nós máx 2986 | memória máx 236.8 MB
[Bench]   montagem: maior passo 8.16 ms, maior chunk inteiro 6.61 ms, chunks montados 33, descarregados 22 | maior descarga num quadro 1.09 ms, maior atualização dos nós globais 0.05 ms
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 3x, 40 s, 10560 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.68 ms, p95 3.86, p99 6.01, máx 11.21 | quadros >3 ms: 275, >8 ms: 2 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 13.6, máx 16 | objetos máx 615 | nós máx 3253 | memória máx 238.3 MB
[Bench]   montagem: maior passo 11.14 ms, maior chunk inteiro 7.78 ms, chunks montados 87, descarregados 75 | maior descarga num quadro 1.88 ms, maior atualização dos nós globais 0.07 ms
```

## 3. Leitura

**Abertura.** A primeira abertura leva 488 ms até a tela pronta (480 ms até a cena): a cena é carregada do disco e os 9 chunks em volta
do avião são montados de uma vez. As outras duas levam 77 a 87 ms até a tela pronta, com os recursos já na memória. Não inclui a
inicialização do motor nem a importação das imagens na primeira vez.

**Memória.** Com o jogo aberto:
- cerca de 229 MB logo após a abertura;
- até 237–239 MB andando e correndo, com o chunk de 16.

As três imagens do mapa de 1024 × 1024 (terreno, bioma, densidade) ocupam 7,0 MB. O mundo grande não carrega mais
do que a área perto do jogador.

**Chunk de 16, andando** (velocidade normal):

| Medida | Resultado |
|---|---|
| Buracos visíveis | 0 |
| Trabalho dos chunks por quadro | média 0,08 ms, máximo 3,59 ms |
| Quadros acima de 3 ms | 6 de 2400 |
| Quadros acima de 8 ms | 0 |
| Objetos carregados | até 553 |

**Chunk de 16, correndo** (3×):

| Medida | Resultado |
|---|---|
| Buracos visíveis | 0 |
| Trabalho dos chunks por quadro | máximo 4,19 ms |
| Quadros acima de 3 ms | 22 de 2400 |
| Quadros acima de 8 ms | 0 |

As florestas novas são mais densas: até 615 objetos carregados, contra 267–376 no mapa antigo. Mesmo assim, o custo
por quadro continua dentro do orçamento, porque a montagem é dividida em passos de até 2,8 ms.

**Aparelho 4 vezes mais lento.**

| Medida | Andando | Correndo |
|---|---|---|
| Buracos visíveis | 0 | 0 |
| Máximo por quadro | 8,22 ms | 11,21 ms |
| Quadros acima de 8 ms | 1 de 2400 | 2 de 2400 |

**Por que o tamanho continua 16:**
- o chunk de 32 monta um chunk inteiro em até 21 ms e tem passos de até 6 ms: foi o pior;
- 8 e 16 ficaram praticamente empatados:
  - o máximo do 8 foi um pouco menor (3,35 contra 3,59 ms andando; 4,09 contra 4,19 ms correndo);
  - o trabalho médio do 8 foi um pouco maior correndo (0,22 contra 0,19 ms), com até 47 chunks carregados contra 16;
- como o 8 não foi melhor de forma clara, ficou o tamanho da 0.8.0 (16).

O tamanho do chunk não muda o mundo: os mesmos 1189 objetos aparecem, com os mesmos IDs, em qualquer tamanho.
