# 0.10.0 — Medições no mapa expandido (1280 × 1024 tiles), dados brutos

Gerados por `tools/world_authoring/benchmark_world.gd` no mapa expandido da 0.10.0. **Nenhum número antigo foi
reaproveitado:** a 0.9.0 foi medida de novo, **no mesmo computador e no mesmo dia**, a partir de uma cópia exata do
commit da 0.9.0 (`8c948f8`), para a comparação ser justa.

**Onde foi medido:** computador de desenvolvimento na nuvem (Linux, Intel Xeon 2.10 GHz, 4 núcleos, Godot 4.3
oficial, sem janela, sem placa de vídeo). **NÃO é um celular.** Os números servem para comparar versões e
configurações entre si. No Android os tempos serão maiores; confira no aparelho pelo painel de depuração (F3 / toque
com três dedos).

Como ler os números (iguais aos da 0.9.0):
- **"Trabalho dos chunks por quadro"**: o tempo gasto pelo sistema de chunks em cada quadro (montar, descarregar,
  ligar e desligar nós). Não é o quadro inteiro.
- **"Buraco visível"**: algum pedaço da tela (640 × 360 em volta do jogador) sem o chunk pronto.
- **"Memória"**: a memória estática da Godot sem janela. Não inclui as texturas na placa de vídeo.
- **"--slowdown=4"**: cada passo de montagem demora 4 vezes mais (imita um aparelho mais lento).

Configuração do jogo (**não mudou** na 0.10.0):
- chunk de 16 × 16 tiles;
- limite de 40 chunks;
- carregar a 6 tiles e descarregar a 20 tiles da tela;
- orçamento de 3 ms por quadro.

## Resumo

| Medida (chunk de 16) | 0.9.0 (medida hoje) | 0.10.0 | Diferença |
|---|---|---|---|
| Tamanho do mapa | 1024 × 1024 | 1280 × 1024 | +256 colunas |
| Imagens do mapa na memória | 7,0 MB | 8,8 MB | +1,8 MB (+25 %, igual ao aumento do mapa) |
| Abrir o jogo: 1ª abertura (cena pronta) | 572 ms | 609 ms | +37 ms |
| Abrir o jogo: 2ª e 3ª aberturas | 94 / 63 ms | 85 / 82 ms | dentro da variação |
| Nós na abertura | 1584 | 1739 | +155 (as 68 partes do avião novo, com colisão, no lugar das 7 provisórias) |
| Memória depois de abrir | 229,3 MB | 238,2 MB | +8,9 MB |
| Montar o plano de 1 chunk (média) | 1,14 ms | 1,21 ms | +6 % (o filtro de habitat por espécie) |
| Terreno inteiro de 1 chunk (média / máx.) | 2,08 / 2,75 ms | 2,24 / 3,02 ms | +8 % |
| Andando (1×): pior quadro | 3,70 ms | 3,91 ms | parecido |
| Andando (1×): quadros > 3 ms / > 8 ms | 9 / 0 de 2400 | 6 / 0 de 2400 | parecido |
| Correndo (3×): pior quadro | 4,25 ms | 4,39 ms | parecido |
| Correndo (3×): quadros > 3 ms / > 8 ms | 26 / 0 | 28 / 0 | parecido |
| Buracos visíveis (andando e correndo) | 0 | 0 | igual |
| Aparelho 4× mais lento, andando: pior quadro | 11,23 ms | 18,91 ms (1ª rodada) / 9,21 ms (2ª rodada) | dentro da variação entre rodadas |
| Aparelho 4× mais lento, correndo: quadros > 8 ms | 46 | 41 (1ª) / 26 (2ª) | dentro da variação |
| Rota nova pelo **Bosque das Cerejeiras e rio dourado**, andando e correndo | — | 0 buracos; pior quadro 3,60 / 6,74 ms | — |
| Rota nova, aparelho 4× mais lento | — | 0 buracos; pior quadro 11,65 / 15,70 ms | — |
| Mesmo mundo com qualquer tamanho de chunk | SIM | SIM | igual |

**Conclusão, só para este computador:** a expansão e o bioma novo custam pouco. O plano de cada chunk ficou ~6 %
mais caro (o sorteio agora filtra por espécie), o mapa ocupa 1,8 MB a mais na memória e o avião novo tem 155 nós a
mais. Andando e correndo, tanto na rota antiga quanto na nova, não apareceu nenhum buraco. Os piores quadros com o
aparelho 4× mais lento variam muito de uma rodada para outra (a mesma 0.10.0 deu 18,9 ms e 9,2 ms), por isso as duas
rodadas estão aqui. **No Android nada disso foi medido.**

## 1. 0.10.0 — rota da 0.9.0 (tamanhos 8, 16 e 32 para comparar; o jogo usa 16)

Comando:
`godot --headless --path . --script res://tools/world_authoring/benchmark_world.gd -- --test-saves --sizes=8,16,32 --seconds=40`

```
[Bench] Linux, Intel(R) Xeon(R) Processor @ 2.10GHz, 4 núcleos, 4.3-stable (official)
[Bench] mapa overworld: 1280 x 1024 tiles | trajeto a partir do tile (247, 601)
[Bench] PARTE C — abrir o jogo novo (jogador no local do acidente)
[Bench]   abertura 1: cena pronta em 609 ms, tela pronta em 626 ms (1 quadros) | chunks 9, objetos 213, nós 1739 | memória 238.2 MB (antes de abrir: 184.0 MB)
[Bench]   abertura 2: cena pronta em 85 ms, tela pronta em 95 ms (1 quadros) | chunks 9, objetos 213, nós 1739 | memória 238.2 MB (antes de abrir: 184.0 MB)
[Bench]   abertura 3: cena pronta em 82 ms, tela pronta em 92 ms (1 quadros) | chunks 9, objetos 213, nós 1739 | memória 238.2 MB (antes de abrir: 184.0 MB)
[Bench]   imagens do mapa na memória (terreno, bioma, densidade): 8.8 MB
[Bench] PARTE A — custo por chunk (média / máximo em ms), 24 chunks por tamanho
[Bench]   tam | tiles | bloco | pintura | colisão | plano | objetos/chunk | criar 1 objeto | total terreno
[Bench]     8 |    64 | 0.11 / 0.14 | 0.34 / 1.51 | 0.06 / 0.11 | 0.49 / 2.50 | 3.3 / 9 | 0.10 / 0.17 | 0.99 / 2.84
[Bench]    16 |   256 | 0.30 / 0.97 | 0.60 / 1.47 | 0.13 / 0.37 | 1.21 / 2.10 | 12.2 / 30 | 0.11 / 0.52 | 2.24 / 3.02
[Bench]    32 |  1024 | 0.93 / 1.41 | 1.58 / 2.04 | 0.41 / 0.80 | 4.27 / 6.09 | 50.5 / 115 | 0.07 / 0.11 | 7.20 / 9.39
[Bench] mesmo mundo com qualquer tamanho de chunk: SIM (1189 objetos na área de teste)
[Bench] margens: carregar 6 tiles, descarregar 20 tiles
[Bench] PARTE B — chunk  8 tiles (limite 160 chunks), velocidade 1x, 40 s, 3520 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.17 ms, p95 0.20, p99 2.92, máx 5.57 | quadros >3 ms: 14, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 37.2, máx 45 | objetos máx 428 | nós máx 2851 | memória máx 243.3 MB
[Bench]   montagem: maior passo 5.40 ms, maior chunk inteiro 7.32 ms, chunks montados 100, descarregados 67 | maior descarga num quadro 1.60 ms, maior atualização dos nós globais 0.09 ms
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 1x, 40 s, 3520 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.13 ms, p95 0.11, p99 2.57, máx 3.91 | quadros >3 ms: 6, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 13.3, máx 15 | objetos máx 553 | nós máx 3141 | memória máx 245.7 MB
[Bench]   montagem: maior passo 3.82 ms, maior chunk inteiro 13.34 ms, chunks montados 33, descarregados 22 | maior descarga num quadro 1.79 ms, maior atualização dos nós globais 0.09 ms
[Bench] PARTE B — chunk 32 tiles (limite  10 chunks), velocidade 1x, 40 s, 3520 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.11 ms, p95 0.07, p99 2.74, máx 8.83 | quadros >3 ms: 14, >8 ms: 1 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 5.3, máx 8 | objetos máx 1055 | nós máx 5100 | memória máx 259.3 MB
[Bench]   montagem: maior passo 8.78 ms, maior chunk inteiro 24.45 ms, chunks montados 12, descarregados 8 | maior descarga num quadro 2.84 ms, maior atualização dos nós globais 0.09 ms
[Bench] PARTE B — chunk  8 tiles (limite 160 chunks), velocidade 3x, 40 s, 10560 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.33 ms, p95 2.63, p99 3.10, máx 5.56 | quadros >3 ms: 40, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 39.9, máx 47 | objetos máx 459 | nós máx 2982 | memória máx 245.1 MB
[Bench]   montagem: maior passo 4.04 ms, maior chunk inteiro 5.26 ms, chunks montados 277, descarregados 236 | maior descarga num quadro 1.09 ms, maior atualização dos nós globais 0.12 ms
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 3x, 40 s, 10560 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.26 ms, p95 2.35, p99 3.07, máx 4.39 | quadros >3 ms: 28, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 13.8, máx 16 | objetos máx 615 | nós máx 3408 | memória máx 248.2 MB
[Bench]   montagem: maior passo 3.90 ms, maior chunk inteiro 14.71 ms, chunks montados 88, descarregados 75 | maior descarga num quadro 1.75 ms, maior atualização dos nós globais 0.08 ms
[Bench] PARTE B — chunk 32 tiles (limite  10 chunks), velocidade 3x, 40 s, 10560 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.28 ms, p95 2.38, p99 5.38, máx 9.33 | quadros >3 ms: 48, >8 ms: 4 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 5.5, máx 8 | objetos máx 1133 | nós máx 5422 | memória máx 260.9 MB
[Bench]   montagem: maior passo 9.37 ms, maior chunk inteiro 28.04 ms, chunks montados 30, descarregados 23 | maior descarga num quadro 7.42 ms, maior atualização dos nós globais 0.09 ms
```

O chunk de 16 continua sendo o melhor equilíbrio: o de 32 passa de 8 ms em alguns quadros e o de 8 dobra o número
de chunks carregados.

## 2. 0.10.0 — rota da 0.9.0, aparelho 4× mais lento (duas rodadas)

Comando:
`godot --headless --path . --script res://tools/world_authoring/benchmark_world.gd -- --test-saves --sizes=16 --seconds=40 --only-walk --slowdown=4`

1ª rodada:
```
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 1x, 40 s, 3520 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.35 ms, p95 2.99, p99 7.10, máx 18.91 | quadros >3 ms: 119, >8 ms: 15 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 13.3, máx 15 | objetos máx 553 | nós máx 3141 | memória máx 245.7 MB
[Bench]   montagem: maior passo 18.83 ms, maior chunk inteiro 10.91 ms, chunks montados 33, descarregados 22 | maior descarga num quadro 1.38 ms, maior atualização dos nós globais 0.09 ms
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 3x, 40 s, 10560 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.93 ms, p95 5.57, p99 9.15, máx 21.23 | quadros >3 ms: 374, >8 ms: 41 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 13.6, máx 16 | objetos máx 615 | nós máx 3408 | memória máx 247.2 MB
[Bench]   montagem: maior passo 21.13 ms, maior chunk inteiro 16.21 ms, chunks montados 87, descarregados 75 | maior descarga num quadro 2.18 ms, maior atualização dos nós globais 0.15 ms
```

2ª rodada (mesmo comando, logo depois, para ver a variação):
```
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 1x, 40 s, 3520 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.29 ms, p95 2.57, p99 5.96, máx 9.21 | quadros >3 ms: 112, >8 ms: 4 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 13.3, máx 15 | objetos máx 553 | nós máx 3141 | memória máx 245.7 MB
[Bench]   montagem: maior passo 10.13 ms, maior chunk inteiro 8.42 ms, chunks montados 33, descarregados 22 | maior descarga num quadro 1.64 ms, maior atualização dos nós globais 0.07 ms
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 3x, 40 s, 10560 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.85 ms, p95 5.16, p99 8.16, máx 13.98 | quadros >3 ms: 352, >8 ms: 26 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 13.6, máx 16 | objetos máx 615 | nós máx 3408 | memória máx 247.2 MB
[Bench]   montagem: maior passo 13.90 ms, maior chunk inteiro 9.39 ms, chunks montados 87, descarregados 75 | maior descarga num quadro 5.20 ms, maior atualização dos nós globais 0.10 ms
```

## 3. 0.10.0 — rota OESTE (nova): Bosque das Cerejeiras, rio dourado, vaus e istmo

A rota começa no Bosque das Cerejeiras (tile global (-127, 650)). Ela cruza o rio dourado pelo vau do meio, passa
pela nascente, sobe até o istmo (-20, 384), volta pelo bosque e desce até o rio ao sul, em (-166, 844). Pontos da rota
(tiles globais): (-127, 650), (-143, 597), (-161, 490), (-150, 462), (-60, 420), (-20, 384), (-90, 560), (-152, 746),
(-166, 844).

**O começo da rota fica a ~375 tiles do início do jogo.** O medidor leva o jogador até lá de uma vez, e os primeiros
quadros ficam sem chão até os chunks ficarem prontos, como numa tela de carregamento. Esses quadros de espera são
contados à parte ("início longe do ponto inicial") e não entram como buraco andando. Na primeira versão do medidor
eles entravam na conta (6 e 2 quadros com buraco). A contagem foi separada e as duas rotas oeste foram medidas de novo.

Comando: `... benchmark_world.gd -- --test-saves --sizes=16 --seconds=40 --route=oeste --only-walk`
```
[Bench] mapa overworld: 1280 x 1024 tiles (limites [P: (-256, 128), S: (1280, 1024)]) | trajeto OESTE a partir do tile (-127, 650) (bioma pink_blossom_grove)
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 1x, 40 s, 3520 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.11 ms, p95 0.09, p99 2.68, máx 3.60 | quadros >3 ms: 14, >8 ms: 0 de 2400
[Bench]   início longe do ponto inicial: 7 quadros até a tela ficar pronta (como uma tela de carregamento; fora da contagem abaixo)
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 13.3, máx 15 | objetos máx 277 | nós máx 2050 | memória máx 240.3 MB
[Bench]   montagem: maior passo 2.19 ms, maior chunk inteiro 5.55 ms, chunks montados 32, descarregados 23 | maior descarga num quadro 0.80 ms, maior atualização dos nós globais 0.06 ms
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 3x, 40 s, 10560 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.20 ms, p95 1.65, p99 3.11, máx 6.74 | quadros >3 ms: 30, >8 ms: 0 de 2400
[Bench]   início longe do ponto inicial: 6 quadros até a tela ficar pronta (como uma tela de carregamento; fora da contagem abaixo)
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 13.4, máx 15 | objetos máx 328 | nós máx 2241 | memória máx 241.3 MB
[Bench]   montagem: maior passo 4.86 ms, maior chunk inteiro 8.36 ms, chunks montados 83, descarregados 75 | maior descarga num quadro 0.88 ms, maior atualização dos nós globais 0.15 ms
```

Com o aparelho 4× mais lento (`--slowdown=4`):
```
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 1x, 40 s, 3520 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.29 ms, p95 2.14, p99 5.96, máx 11.65 | quadros >3 ms: 104, >8 ms: 10 de 2400
[Bench]   início longe do ponto inicial: 16 quadros até a tela ficar pronta (como uma tela de carregamento; fora da contagem abaixo)
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 13.3, máx 15 | objetos máx 277 | nós máx 2050 | memória máx 240.3 MB
[Bench]   montagem: maior passo 11.57 ms, maior chunk inteiro 6.28 ms, chunks montados 32, descarregados 23 | maior descarga num quadro 0.85 ms, maior atualização dos nós globais 0.06 ms
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 3x, 40 s, 10560 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.71 ms, p95 5.11, p99 8.09, máx 15.70 | quadros >3 ms: 279, >8 ms: 28 de 2400
[Bench]   início longe do ponto inicial: 16 quadros até a tela ficar pronta (como uma tela de carregamento; fora da contagem abaixo)
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 13.3, máx 15 | objetos máx 328 | nós máx 2241 | memória máx 241.3 MB
[Bench]   montagem: maior passo 15.43 ms, maior chunk inteiro 8.84 ms, chunks montados 83, descarregados 75 | maior descarga num quadro 1.02 ms, maior atualização dos nós globais 0.09 ms
```

O bosque tem menos objetos por tela que a floresta do oeste (máx. 277–328 contra 553–615) porque a densidade de
árvores do bioma rosa é 0,32 e as árvores rosa são largas.

**No jogo** não existe esse salto: o jogador chega ao bosque andando, e os chunks vão ficando prontos no caminho. Nos
saltos de verdade (entrar e sair das cavernas), o jogo monta a área da tela na mesma hora (`load_area_now`, desde a
0.8.0), então a tela não fica sem chão. Isso não mudou.

## 4. 0.9.0 — medida de novo hoje, no mesmo computador

Cópia exata do commit `8c948f8` (`git archive`), importada do zero e medida com o próprio medidor da 0.9.0. Nenhum
outro processo da Godot rodava ao mesmo tempo.

Comando: `... benchmark_world.gd -- --test-saves --sizes=16 --seconds=40`
```
[Bench] mapa overworld: 1024 x 1024 tiles | trajeto a partir do tile (247, 601)
[Bench] PARTE C — abrir o jogo novo (jogador no local do acidente)
[Bench]   abertura 1: cena pronta em 572 ms, tela pronta em 582 ms (1 quadros) | chunks 9, objetos 213, nós 1584 | memória 229.3 MB (antes de abrir: 178.6 MB)
[Bench]   abertura 2: cena pronta em 94 ms, tela pronta em 106 ms (1 quadros) | chunks 9, objetos 213, nós 1584 | memória 229.3 MB (antes de abrir: 178.6 MB)
[Bench]   abertura 3: cena pronta em 63 ms, tela pronta em 74 ms (1 quadros) | chunks 9, objetos 213, nós 1584 | memória 229.3 MB (antes de abrir: 178.6 MB)
[Bench]   imagens do mapa na memória (terreno, bioma, densidade): 7.0 MB
[Bench] PARTE A — custo por chunk (média / máximo em ms), 24 chunks por tamanho
[Bench]   tam | tiles | bloco | pintura | colisão | plano | objetos/chunk | criar 1 objeto | total terreno
[Bench]    16 |   256 | 0.27 / 0.40 | 0.55 / 0.78 | 0.12 / 0.28 | 1.14 / 1.68 | 11.8 / 25 | 0.08 / 0.13 | 2.08 / 2.75
[Bench] mesmo mundo com qualquer tamanho de chunk: SIM (1189 objetos na área de teste)
[Bench] margens: carregar 6 tiles, descarregar 20 tiles
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 1x, 40 s, 3520 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.11 ms, p95 0.09, p99 2.63, máx 3.70 | quadros >3 ms: 9, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 13.3, máx 15 | objetos máx 553 | nós máx 2986 | memória máx 236.8 MB
[Bench]   montagem: maior passo 2.35 ms, maior chunk inteiro 7.73 ms, chunks montados 33, descarregados 22 | maior descarga num quadro 3.14 ms, maior atualização dos nós globais 0.05 ms
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 3x, 40 s, 10560 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.24 ms, p95 2.30, p99 3.09, máx 4.25 | quadros >3 ms: 26, >8 ms: 0 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 13.9, máx 16 | objetos máx 615 | nós máx 3253 | memória máx 238.3 MB
[Bench]   montagem: maior passo 3.11 ms, maior chunk inteiro 8.60 ms, chunks montados 88, descarregados 75 | maior descarga num quadro 2.09 ms, maior atualização dos nós globais 0.06 ms
```

Com o aparelho 4× mais lento:
```
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 1x, 40 s, 3520 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.30 ms, p95 2.92, p99 6.11, máx 11.23 | quadros >3 ms: 116, >8 ms: 6 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 13.3, máx 15 | objetos máx 553 | nós máx 2986 | memória máx 236.8 MB
[Bench]   montagem: maior passo 11.14 ms, maior chunk inteiro 8.17 ms, chunks montados 33, descarregados 22 | maior descarga num quadro 1.52 ms, maior atualização dos nós globais 0.06 ms
[Bench] PARTE B — chunk 16 tiles (limite  40 chunks), velocidade 3x, 40 s, 10560 px andados:
[Bench]   trabalho dos chunks por quadro: média 0.93 ms, p95 5.66, p99 9.43, máx 12.57 | quadros >3 ms: 365, >8 ms: 46 de 2400
[Bench]   quadros com BURACO visível: 0 | chunks carregados: média 13.6, máx 16 | objetos máx 615 | nós máx 3253 | memória máx 238.3 MB
[Bench]   montagem: maior passo 12.51 ms, maior chunk inteiro 9.72 ms, chunks montados 87, descarregados 75 | maior descarga num quadro 2.03 ms, maior atualização dos nós globais 0.45 ms
```

Os números da 0.9.0 medidos hoje são um pouco maiores que os de `docs/090_MEDICOES.md` (por exemplo, plano de
1,14 ms contra 0,86 ms). É o mesmo código em outro momento da máquina na nuvem. Por isso a comparação acima usa só
as medições de hoje.

## 5. O que muda no Android (não medido)

- O mapa ocupa 1,8 MB a mais na memória (imagens de terreno, bioma e densidade de 1280 × 1024).
- O plano de cada chunk ficou ~6 % mais caro neste computador. No celular a montagem continua dividida em passos
  dentro do orçamento de 3 ms por quadro (a mesma fila da 0.8.0).
- O avião passou de 7 partes provisórias para 68 partes. São 26 retângulos de colisão e 49 partes deitadas, desenhadas
  na camada do chão. Isso dá +155 nós quando o avião está na tela.
- As 4 imagens das cavernas têm até 237 × 169 px e só existem perto das 6 passagens.
- A água dourada anima pelo próprio TileSet, como a azul, sem `_process`.
- **Nenhum desses números foi medido num celular.** Roteiro para o aparelho: `docs/010_RELATORIO.md`, item 14.
