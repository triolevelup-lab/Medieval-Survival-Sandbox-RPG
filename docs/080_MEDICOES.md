# 0.8.0 — Medições dos chunks (dados brutos)

Gerados por `tools/world_authoring/benchmark_world.gd` (veja o cabeçalho do arquivo para rodar de novo).

**Onde foi medido:** computador de desenvolvimento na nuvem (Linux, Intel Xeon 2.10 GHz, 4 núcleos, Godot 4.3, sem
janela). **NÃO é um celular.** Servem para comparar configurações entre si. No Android os tempos serão maiores:
confira no aparelho pelo painel de depuração (F3 / toque com três dedos), linhas "chunks" e "montagem".

"Trabalho dos chunks por quadro" = tempo gasto pelo sistema de chunks em cada quadro (montar, descarregar, ligar/desligar
nós), não o quadro inteiro (desenho, física e o resto do jogo não entram).
"Buraco visível" = algum pedaço da tela (640x360) sem o chunk pronto.
"--slowdown=N" = cada passo de montagem demora N vezes mais (imita um aparelho mais lento).

## 1. Antes da otimização (passo de terreno inteiro, orçamento verificado só depois de cada passo)

```
[Bench] Linux, Intel(R) Xeon(R) Processor @ 2.10GHz, 4 núcleos, 4.3-stable (official)
[Bench] PARTE A — custo por chunk (média / máximo em ms), 24 chunks por tamanho
[Bench]   tam | tiles | bloco | pintura | colisão | plano | objetos/chunk | criar 1 objeto | total terreno
[Bench]     8 |    64 | 0.08 / 0.09 | 0.23 / 0.33 | 0.04 / 0.13 | 0.25 / 0.34 | 3.3 / 8 | 0.07 / 0.10 | 0.60 / 0.72
[Bench]    12 |   144 | 0.15 / 0.19 | 0.36 / 0.63 | 0.07 / 0.16 | 0.50 / 0.61 | 8.2 / 18 | 0.06 / 0.10 | 1.08 / 1.41
[Bench]    16 |   256 | 0.23 / 0.33 | 0.52 / 0.81 | 0.10 / 0.25 | 0.85 / 1.03 | 13.8 / 29 | 0.06 / 0.13 | 1.71 / 2.13
[Bench]    24 |   576 | 0.47 / 0.67 | 0.84 / 1.11 | 0.19 / 0.46 | 1.67 / 2.20 | 28.1 / 60 | 0.05 / 0.06 | 3.17 / 3.70
[Bench]    32 |  1024 | 0.77 / 0.92 | 1.50 / 2.05 | 0.35 / 0.88 | 3.10 / 3.52 | 53.6 / 109 | 0.05 / 0.07 | 5.71 / 6.66
[Bench] mesmo mundo com qualquer tamanho de chunk: SIM (671 objetos na área de teste)
[Bench] PARTE B — chunk  8 tiles (limite 160 chunks), velocidade 1x, 40 s, 3520 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.10 ms, p95 0.10, p99 2.34, máx 4.14 | quadros >3 ms: 15, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 34.8, máx 40 | objetos máx 225 | nós máx 2389 | memória máx 199.2 MB
[Bench]   montagem: maior passo 1.42 ms, maior chunk inteiro 2.65 ms, chunks montados 95, descarregados 60
[Bench] PARTE B — chunk 12 tiles (limite  72 chunks), velocidade 1x, 40 s, 3520 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.08 ms, p95 0.07, p99 1.25, máx 4.31 | quadros >3 ms: 18, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 19.0, máx 24 | objetos máx 265 | nós máx 2400 | memória máx 199.7 MB
[Bench]   montagem: maior passo 1.61 ms, maior chunk inteiro 2.50 ms, chunks montados 50, descarregados 30
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 1x, 40 s, 3520 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.07 ms, p95 0.06, p99 0.87, máx 4.67 | quadros >3 ms: 18, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 12.2, máx 15 | objetos máx 267 | nós máx 2358 | memória máx 199.9 MB
[Bench]   montagem: maior passo 2.41 ms, maior chunk inteiro 4.50 ms, chunks montados 30, descarregados 18
[Bench] PARTE B — chunk 24 tiles (limite  18 chunks), velocidade 1x, 40 s, 3520 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.07 ms, p95 0.05, p99 1.45, máx 6.40 | quadros >3 ms: 20, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 7.3, máx 9 | objetos máx 432 | nós máx 2994 | memória máx 205.3 MB
[Bench]   montagem: maior passo 4.51 ms, maior chunk inteiro 8.19 ms, chunks montados 19, descarregados 10
[Bench] PARTE B — chunk 32 tiles (limite  10 chunks), velocidade 1x, 40 s, 3520 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.06 ms, p95 0.04, p99 0.09, máx 10.68 | quadros >3 ms: 13, >8 ms: 1 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 4.8, máx 6 | objetos máx 467 | nós máx 3116 | memória máx 206.9 MB
[Bench]   montagem: maior passo 7.46 ms, maior chunk inteiro 13.44 ms, chunks montados 10, descarregados 6
[Bench] PARTE B — chunk  8 tiles (limite 160 chunks), velocidade 3x, 40 s, 10560 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.19 ms, p95 0.55, p99 3.59, máx 4.48 | quadros >3 ms: 52, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 38.9, máx 47 | objetos máx 263 | nós máx 2590 | memória máx 200.7 MB
[Bench]   montagem: maior passo 2.26 ms, maior chunk inteiro 2.66 ms, chunks montados 266, descarregados 226
[Bench] PARTE B — chunk 12 tiles (limite  72 chunks), velocidade 3x, 40 s, 10560 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.15 ms, p95 0.10, p99 3.62, máx 4.43 | quadros >3 ms: 53, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 20.3, máx 24 | objetos máx 319 | nós máx 2640 | memória máx 201.4 MB
[Bench]   montagem: maior passo 2.24 ms, maior chunk inteiro 3.21 ms, chunks montados 131, descarregados 108
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 3x, 40 s, 10560 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.14 ms, p95 0.08, p99 3.63, máx 4.67 | quadros >3 ms: 55, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 13.3, máx 16 | objetos máx 376 | nós máx 2812 | memória máx 202.4 MB
[Bench]   montagem: maior passo 2.76 ms, maior chunk inteiro 5.32 ms, chunks montados 80, descarregados 68
[Bench] PARTE B — chunk 24 tiles (limite  18 chunks), velocidade 3x, 40 s, 10560 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.14 ms, p95 0.07, p99 3.88, máx 6.72 | quadros >3 ms: 53, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 7.8, máx 9 | objetos máx 460 | nós máx 3099 | memória máx 205.7 MB
[Bench]   montagem: maior passo 5.17 ms, maior chunk inteiro 9.61 ms, chunks montados 43, descarregados 35
[Bench] PARTE B — chunk 32 tiles (limite  10 chunks), velocidade 3x, 40 s, 10560 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.13 ms, p95 0.06, p99 3.60, máx 9.30 | quadros >3 ms: 41, >8 ms: 7 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 5.3, máx 8 | objetos máx 703 | nós máx 4074 | memória máx 212.1 MB
[Bench]   montagem: maior passo 7.08 ms, maior chunk inteiro 15.38 ms, chunks montados 26, descarregados 20
```

## 2. Depois: passo de terreno dividido em dois + orçamento que estima o próximo passo

```
[Bench] Linux, Intel(R) Xeon(R) Processor @ 2.10GHz, 4 núcleos, 4.3-stable (official)
[Bench] PARTE A — custo por chunk (média / máximo em ms), 24 chunks por tamanho
[Bench]   tam | tiles | bloco | pintura | colisão | plano | objetos/chunk | criar 1 objeto | total terreno
[Bench]     8 |    64 | 0.08 / 0.11 | 0.25 / 0.69 | 0.05 / 0.14 | 0.24 / 0.36 | 3.3 / 8 | 0.07 / 0.14 | 0.62 / 1.07
[Bench]    12 |   144 | 0.14 / 0.18 | 0.33 / 0.46 | 0.06 / 0.14 | 0.47 / 0.60 | 8.2 / 18 | 0.06 / 0.09 | 1.00 / 1.22
[Bench]    16 |   256 | 0.21 / 0.23 | 0.48 / 0.82 | 0.10 / 0.22 | 0.79 / 0.92 | 13.8 / 29 | 0.05 / 0.10 | 1.58 / 1.95
[Bench]    24 |   576 | 0.48 / 0.59 | 0.86 / 1.12 | 0.19 / 0.45 | 1.70 / 2.06 | 28.1 / 60 | 0.05 / 0.07 | 3.24 / 3.71
[Bench] mesmo mundo com qualquer tamanho de chunk: SIM (671 objetos na área de teste)
[Bench] PARTE B — chunk  8 tiles (limite 160 chunks), velocidade 1x, 40 s, 3520 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.10 ms, p95 0.11, p99 2.17, máx 3.56 | quadros >3 ms: 17, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 34.8, máx 40 | objetos máx 225 | nós máx 2389 | memória máx 199.3 MB
[Bench]   montagem: maior passo 0.86 ms, maior chunk inteiro 1.87 ms, chunks montados 95, descarregados 60
[Bench] PARTE B — chunk 12 tiles (limite  72 chunks), velocidade 1x, 40 s, 3520 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.08 ms, p95 0.08, p99 2.72, máx 3.52 | quadros >3 ms: 10, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 19.0, máx 24 | objetos máx 265 | nós máx 2400 | memória máx 199.8 MB
[Bench]   montagem: maior passo 1.69 ms, maior chunk inteiro 3.85 ms, chunks montados 50, descarregados 30
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 1x, 40 s, 3520 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.07 ms, p95 0.06, p99 1.93, máx 4.07 | quadros >3 ms: 12, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 12.2, máx 15 | objetos máx 267 | nós máx 2358 | memória máx 200.0 MB
[Bench]   montagem: maior passo 1.40 ms, maior chunk inteiro 4.28 ms, chunks montados 30, descarregados 18
[Bench] PARTE B — chunk 24 tiles (limite  18 chunks), velocidade 1x, 40 s, 3520 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.07 ms, p95 0.05, p99 2.13, máx 4.00 | quadros >3 ms: 6, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 7.3, máx 9 | objetos máx 432 | nós máx 2994 | memória máx 205.4 MB
[Bench]   montagem: maior passo 2.88 ms, maior chunk inteiro 7.84 ms, chunks montados 19, descarregados 10
[Bench] PARTE B — chunk  8 tiles (limite 160 chunks), velocidade 3x, 40 s, 10560 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.19 ms, p95 0.66, p99 3.24, máx 3.88 | quadros >3 ms: 52, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 38.9, máx 47 | objetos máx 263 | nós máx 2590 | memória máx 200.7 MB
[Bench]   montagem: maior passo 1.19 ms, maior chunk inteiro 2.25 ms, chunks montados 266, descarregados 226
[Bench] PARTE B — chunk 12 tiles (limite  72 chunks), velocidade 3x, 40 s, 10560 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.15 ms, p95 0.21, p99 3.11, máx 3.43 | quadros >3 ms: 37, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 20.3, máx 24 | objetos máx 319 | nós máx 2640 | memória máx 201.4 MB
[Bench]   montagem: maior passo 1.65 ms, maior chunk inteiro 3.23 ms, chunks montados 131, descarregados 108
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 3x, 40 s, 10560 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.14 ms, p95 0.12, p99 2.94, máx 4.47 | quadros >3 ms: 18, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 13.2, máx 16 | objetos máx 376 | nós máx 2812 | memória máx 202.5 MB
[Bench]   montagem: maior passo 3.33 ms, maior chunk inteiro 10.76 ms, chunks montados 80, descarregados 68
[Bench] PARTE B — chunk 24 tiles (limite  18 chunks), velocidade 3x, 40 s, 10560 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.13 ms, p95 0.12, p99 2.85, máx 3.50 | quadros >3 ms: 15, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 7.8, máx 9 | objetos máx 460 | nós máx 3099 | memória máx 205.8 MB
[Bench]   montagem: maior passo 2.73 ms, maior chunk inteiro 9.07 ms, chunks montados 43, descarregados 35
```

## 3. Margens de carregar/descarregar (chunk de 16 tiles)

```
[Bench] margens: carregar 2 tiles, descarregar 8 tiles
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 1x, 40 s, 3520 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.06 ms, p95 0.05, p99 2.45, máx 3.38 | quadros >3 ms: 7, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 7.8, máx 9 | objetos máx 202 | nós máx 2077 | memória máx 198.2 MB
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 3x, 40 s, 10560 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.12 ms, p95 0.09, p99 2.93, máx 3.53 | quadros >3 ms: 17, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 7.9, máx 9 | objetos máx 215 | nós máx 2119 | memória máx 198.4 MB
[Bench] margens: carregar 3 tiles, descarregar 10 tiles
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 1x, 40 s, 3520 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.06 ms, p95 0.05, p99 2.32, máx 3.45 | quadros >3 ms: 9, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 8.8, máx 12 | objetos máx 267 | nós máx 2358 | memória máx 199.8 MB
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 3x, 40 s, 10560 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.13 ms, p95 0.10, p99 2.95, máx 3.48 | quadros >3 ms: 15, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 9.0, máx 14 | objetos máx 285 | nós máx 2358 | memória máx 199.7 MB
[Bench] margens: carregar 4 tiles, descarregar 12 tiles
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 1x, 40 s, 3520 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.06 ms, p95 0.05, p99 1.55, máx 3.36 | quadros >3 ms: 10, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 10.1, máx 15 | objetos máx 267 | nós máx 2358 | memória máx 199.9 MB
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 3x, 40 s, 10560 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.12 ms, p95 0.08, p99 2.95, máx 3.97 | quadros >3 ms: 21, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 10.1, máx 15 | objetos máx 337 | nós máx 2649 | memória máx 201.3 MB
[Bench] margens: carregar 6 tiles, descarregar 20 tiles
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 1x, 40 s, 3520 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.07 ms, p95 0.06, p99 1.98, máx 3.35 | quadros >3 ms: 8, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 12.2, máx 15 | objetos máx 267 | nós máx 2358 | memória máx 200.0 MB
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 3x, 40 s, 10560 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.14 ms, p95 0.10, p99 3.02, máx 3.44 | quadros >3 ms: 25, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 13.2, máx 16 | objetos máx 376 | nós máx 2812 | memória máx 202.2 MB
[Bench] margens: carregar 8 tiles, descarregar 24 tiles
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 1x, 40 s, 3520 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.07 ms, p95 0.06, p99 2.24, máx 3.78 | quadros >3 ms: 5, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 13.2, máx 18 | objetos máx 326 | nós máx 2622 | memória máx 201.6 MB
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 3x, 40 s, 10560 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.15 ms, p95 0.12, p99 3.06, máx 4.12 | quadros >3 ms: 26, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 15.1, máx 22 | objetos máx 463 | nós máx 3173 | memória máx 204.3 MB
```

## 4. Margens com a montagem 4x e 8x mais lenta (imitando aparelho lento)

```
[Bench] montagem de chunks 4.0x mais lenta (imitando um aparelho mais lento)
[Bench] margens: carregar 2 tiles, descarregar 8 tiles
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 1x, 40 s, 3520 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.17 ms, p95 0.11, p99 4.06, máx 4.92 | quadros >3 ms: 62, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 7.8, máx 9 | objetos máx 202 | nós máx 2077 | memória máx 198.2 MB
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 3x, 40 s, 10560 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.41 ms, p95 3.34, p99 4.46, máx 7.77 | quadros >3 ms: 161, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 7.8, máx 9 | objetos máx 215 | nós máx 2119 | memória máx 198.4 MB
[Bench] margens: carregar 4 tiles, descarregar 12 tiles
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 1x, 40 s, 3520 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.18 ms, p95 0.09, p99 4.10, máx 10.27 | quadros >3 ms: 62, >8 ms: 2 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 10.0, máx 15 | objetos máx 267 | nós máx 2358 | memória máx 199.9 MB
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 3x, 40 s, 10560 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.41 ms, p95 3.31, p99 4.37, máx 7.35 | quadros >3 ms: 166, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 10.0, máx 15 | objetos máx 337 | nós máx 2649 | memória máx 201.3 MB
[Bench] margens: carregar 6 tiles, descarregar 20 tiles
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 1x, 40 s, 3520 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.16 ms, p95 0.09, p99 3.84, máx 5.62 | quadros >3 ms: 54, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 12.1, máx 15 | objetos máx 267 | nós máx 2358 | memória máx 200.0 MB
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 3x, 40 s, 10560 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.43 ms, p95 3.22, p99 4.39, máx 6.20 | quadros >3 ms: 161, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 13.1, máx 16 | objetos máx 376 | nós máx 2812 | memória máx 202.2 MB
[Bench] montagem de chunks 8.0x mais lenta (imitando um aparelho mais lento)
[Bench] margens: carregar 2 tiles, descarregar 8 tiles
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 1x, 40 s, 3520 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.31 ms, p95 0.08, p99 7.74, máx 11.64 | quadros >3 ms: 97, >8 ms: 17 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 7.8, máx 9 | objetos máx 202 | nós máx 2077 | memória máx 198.2 MB
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 3x, 40 s, 10560 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.73 ms, p95 6.18, p99 8.56, máx 15.13 | quadros >3 ms: 257, >8 ms: 45 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 7.8, máx 9 | objetos máx 215 | nós máx 2119 | memória máx 198.4 MB
[Bench] margens: carregar 4 tiles, descarregar 12 tiles
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 1x, 40 s, 3520 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.28 ms, p95 0.07, p99 7.63, máx 9.72 | quadros >3 ms: 90, >8 ms: 17 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 10.0, máx 15 | objetos máx 267 | nós máx 2358 | memória máx 199.9 MB
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 3x, 40 s, 10560 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.74 ms, p95 6.32, p99 8.44, máx 20.37 | quadros >3 ms: 258, >8 ms: 44 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 10.0, máx 15 | objetos máx 337 | nós máx 2649 | memória máx 201.3 MB
[Bench] margens: carregar 6 tiles, descarregar 20 tiles
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 1x, 40 s, 3520 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.28 ms, p95 0.07, p99 7.24, máx 15.50 | quadros >3 ms: 88, >8 ms: 12 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 12.1, máx 15 | objetos máx 267 | nós máx 2358 | memória máx 200.0 MB
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 3x, 40 s, 10560 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.79 ms, p95 6.46, p99 8.54, máx 11.54 | quadros >3 ms: 277, >8 ms: 47 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 13.1, máx 16 | objetos máx 376 | nós máx 2812 | memória máx 202.2 MB
```
