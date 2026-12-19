# 0.10.1: medições da 0.10.0 e da 0.10.1 no mesmo computador e no mesmo dia

**Nenhum número antigo foi reaproveitado.** A 0.10.0 foi medida de novo a partir de uma cópia exata do commit dela
(`df76b4f`, numa pasta separada), com as mesmas ferramentas, logo antes ou logo depois da 0.10.1. Os números de
`docs/010_MEDICOES.md` são históricos e não entram nesta comparação.

> **Onde foi medido.** Computador de desenvolvimento na nuvem: Linux, Intel Xeon 2,30 GHz, 4 núcleos, 16 GB, Godot
> 4.3 oficial, **sem placa de vídeo**. As medições com tela usam renderização **por software** (Mesa llvmpipe numa
> tela virtual de 1280 × 720).
>
> **Não é um celular. Nenhum número deste documento vem do Android.** Os números servem para comparar a 0.10.0 com a
> 0.10.1 entre si; não servem para prever o desempenho num aparelho. No Android, confira pelo painel de depuração
> (F3 ou toque com três dedos).

## Ferramentas e cenas

| Ferramenta | O que mede |
|---|---|
| `tools/world_authoring/benchmark_world.gd` (sem janela, a mesma da 0.10.0) | abertura do jogo (3 vezes), custo de montar 1 chunk (24 chunks) e um trajeto andando (1×) e correndo (3×) por 40 s cada: trabalho dos chunks por quadro, buracos na tela, chunks, objetos, nós e memória |
| `tools/world_authoring/benchmark_render.gd` (**com tela**, novo na 0.10.1) | 8 s parado ou andando em cada cena: quadros, tempo médio por quadro, FPS, p95, pior quadro, chamadas de desenho, nós, objetos, memória e memória de vídeo |

- **Trajetos sem janela:**
  - principal: a partir do Local do Acidente (tile 247, 601);
  - **oeste**: dentro do Bosque das Cerejeiras (tile −127, 650), passando pelas margens floridas e pelo Rio Dourado.
- **Cenas com tela:** cada cena tem o mesmo lugar e a mesma câmera nas duas versões.
  - início (Local do Acidente);
  - lago azul (tile 120, 568);
  - Rio Dourado (−166, 466);
  - margens floridas (−152, 612);
  - andando junto ao rio (−170, 543);
  - só na 0.10.1, nadando e parado na água funda (33, 576).

  Nos três lugares de água, a 0.10.1 abre com o personagem **nadando**, porque o ponto é de água funda. A 0.10.0 não
  tem natação, então o personagem fica parado no mesmo ponto.

Configuração do jogo, que **não mudou**:

- chunk de 16 × 16 tiles;
- limite de 40 chunks;
- carregar a 6 tiles e descarregar a 20 tiles da tela;
- orçamento de 3 ms por quadro.

## Resumo

| Medida | 0.10.0 | 0.10.1 | Leitura |
|---|---|---|---|
| Abrir o jogo, 1ª abertura (cena pronta, sem janela) | 486 ms (outra rodada: 439) | 478 ms (outra rodada: 495) | igual, dentro da variação |
| Abrir o jogo, 2ª e 3ª aberturas | 79 / 70 ms | 78 / 73 ms | igual |
| Abrir o jogo com tela até a área pronta (2 rodadas) | 1069 / 1221 ms | 1214 / 1059 ms | igual, dentro da variação |
| Nós na abertura / objetos / chunks | 1739 / 213 / 9 | 1739 / 213 / 9 | **iguais** |
| Memória depois de abrir (sem janela) | 238,2 MB | 241,7 MB | **+3,5 MB** (texturas novas; ver abaixo) |
| Memória de vídeo (com tela) | 170,4 MB | 172,8 MB | **+2,4 MB** (águas ~2,1 MB + margens 0,5 MB − provisórias) |
| Memória estática (com tela) | 57,8–60,3 MB | 58,3–60,9 MB | +0,6 a +0,7 MB |
| Pintar 1 chunk (média / máx.) | 0,45 / 0,71 ms | 0,51 / 0,77 ms | **+0,06 ms** (peça por posição e margem) |
| Colisão de 1 chunk (média / máx.) | 0,10 / 0,16 ms | 0,11 / 0,23 ms | +0,01 ms (corpo próprio da água funda) |
| Terreno inteiro de 1 chunk (média / máx.) | 1,75 / 2,99 ms | 1,79 / 2,57 ms | +2 % na média |
| Andando 1× (trajeto principal): pior quadro dos chunks | 5,70 ms | 3,62 ms | variação (veja a rota oeste repetida) |
| Correndo 3× (trajeto principal): quadros > 3 ms / > 8 ms | 23 / 0 de 2400 | 27 / 0 de 2400 | dentro da variação |
| Correndo 3× (rota oeste, 3 rodadas): quadros > 3 ms | 7 / 29 / 13 | 25 / 18 / 17 | dentro da variação |
| Buracos visíveis na tela (todos os trajetos) | 0 | 0 | iguais |
| Tempo médio por quadro com tela (média das cenas comuns, 2 rodadas) | 12,23 ms | 12,21 ms | igual |
| Pior quadro com tela (todas as cenas e rodadas) | 22,09 ms | 26,56 ms (uma vez; na 2ª rodada, 16,95 ms) | variação da renderização por software |

**Conclusão:** neste computador, a 0.10.1 custa o mesmo que a 0.10.0 no tempo por quadro, na abertura e nos chunks:

- as diferenças estão dentro da variação entre duas rodadas da **mesma** versão;
- os números de nós e objetos ficaram **iguais** em todas as cenas;
- a memória subiu **~3,5 MB** (sem janela) e **~2,4 MB** (de vídeo), o tamanho das texturas novas;
- o custo medido da água animada e da natação ficou **abaixo do que estas medições conseguem separar do ruído**.

Isso não garante o mesmo resultado no Android: lá a medição precisa ser repetida.

## 1. Abertura e memória (sem janela)

| | 0.10.0 | 0.10.1 |
|---|---|---|
| Memória antes de abrir a cena | 184,0 MB | 185,9 MB |
| Abertura 1 / 2 / 3 (trajeto principal): cena pronta | 486 / 79 / 70 ms | 478 / 78 / 73 ms |
| Abertura 1 / 2 / 3 (rodada da rota oeste) | 439 / 75 / 83 ms | 495 / 80 / 77 ms |
| Tela pronta depois da cena | +11 a +13 ms (1 quadro) | +13 a +16 ms (1 quadro) |
| Chunks / objetos / nós na abertura | 9 / 213 / 1739 | 9 / 213 / 1739 |
| Memória depois de abrir | 238,2 MB | 241,7 MB |
| Imagens do mapa na memória | 8,8 MB | 8,8 MB (o mapa não mudou) |

Sem janela, a Godot guarda as texturas na memória comum, então a diferença de **+3,5 MB** é o tamanho das imagens
novas:

- águas: 2 × 1 MB + 2 × 64 KB;
- margens: 512 KB;
- árvore: 709 × 187;
- pedra: 339 × 58;

menos as texturas provisórias da água.

## 2. Custo de 1 chunk (24 chunks, chunk de 16)

| Passo (média / máx., ms) | 0.10.0 | 0.10.1 |
|---|---|---|
| Ler o bloco do mapa | 0,23 / 0,34 | 0,23 / 0,32 |
| Pintar (terreno, bordas, margens) | 0,45 / 0,71 | 0,51 / 0,77 |
| Colisão | 0,10 / 0,16 | 0,11 / 0,23 |
| Plano de objetos | 0,98 / 2,28 | 0,95 / 1,37 |
| Objetos por chunk | 12,2 / 30 | 12,2 / 30 |
| Criar 1 objeto | 0,06 / 0,10 | 0,06 / 0,11 |
| **Terreno inteiro** | **1,75 / 2,99** | **1,79 / 2,57** |

O mesmo mundo sai com qualquer tamanho de chunk: **SIM** nas duas versões (1189 objetos na área de teste).

A pintura ficou +0,06 ms por chunk mais cara. Cada tile de água escolhe a peça pela posição (`gx mod 2`, `gy mod 2`), e
a borda da grama rosa confere se é margem dourada.

A água funda tem agora um corpo de colisão próprio (`WaterCollision`, camada 8). Um chunk só ganha um corpo a mais
quando tem, ao mesmo tempo, água funda e outro terreno que bloqueia (paredão). Nas cenas medidas, os nós ficaram
iguais.

## 3. Trajetos andando e correndo (sem janela, 40 s cada, 2400 quadros)

### 3.1 Trajeto principal

| | 0.10.0, 1× | 0.10.1, 1× | 0.10.0, 3× | 0.10.1, 3× |
|---|---|---|---|---|
| Trabalho dos chunks por quadro: média / p95 / p99 / máx. (ms) | 0,09 / 0,07 / 2,64 / 5,70 | 0,08 / 0,07 / 2,60 / 3,62 | 0,19 / 1,75 / 2,99 / 3,48 | 0,19 / 1,84 / 3,05 / 4,75 |
| Quadros > 3 ms / > 8 ms | 9 / 0 | 9 / 0 | 23 / 0 | 27 / 0 |
| Buracos visíveis | 0 | 0 | 0 | 0 |
| Chunks (média / máx.) | 13,3 / 15 | 13,3 / 15 | 13,9 / 16 | 13,9 / 16 |
| Objetos máx. / nós máx. | 553 / 3141 | 553 / 3141 | 615 / 3408 | 615 / 3408 |
| Memória máx. | 245,7 MB | 249,2 MB | 247,2 MB | 250,7 MB |
| Maior passo de montagem / maior chunk inteiro | 4,39 / 8,19 ms | 2,01 / 7,09 ms | 2,31 / 6,96 ms | 2,79 / 7,92 ms |
| Chunks montados / descarregados | 33 / 22 | 33 / 22 | 88 / 75 | 88 / 75 |

### 3.2 Rota oeste: bosque, margens floridas e Rio Dourado, 3 rodadas de cada versão

Na primeira rodada, a 3× deu 7 quadros acima de 3 ms na 0.10.0 e 25 na 0.10.1. Por isso a rota foi repetida mais
duas vezes em cada versão, alternando as versões:

| Correndo (3×) | 0.10.0: rodadas 1 / 2 / 3 | 0.10.1: rodadas 1 / 2 / 3 |
|---|---|---|
| Trabalho dos chunks, média (ms) | 0,15 / 0,17 / 0,15 | 0,16 / 0,16 / 0,15 |
| p99 (ms) | 2,86 / 3,06 / 2,86 | 3,02 / 2,92 / 2,96 |
| Pior quadro (ms) | 3,83 / 3,93 / 5,17 | 4,10 / 3,81 / 3,42 |
| Quadros > 3 ms | 7 / 29 / 13 | 25 / 18 / 17 |
| Quadros > 8 ms | 0 / 0 / 0 | 0 / 0 / 0 |
| Maior chunk inteiro (ms) | 4,92 / 5,68 / 6,32 | 5,42 / 5,41 / 4,88 |

| Andando (1×) | 0.10.0: rodadas 1 / 2 / 3 | 0.10.1: rodadas 1 / 2 / 3 |
|---|---|---|
| Trabalho dos chunks, média (ms) | 0,08 / 0,09 / 0,08 | 0,09 / 0,10 / 0,09 |
| p99 (ms) | 2,58 / 2,54 / 2,56 | 2,63 / 2,58 / 2,69 |
| Pior quadro (ms) | 3,74 / 3,26 / 4,13 | 4,57 / 3,82 / 3,50 |
| Quadros > 3 ms / > 8 ms | 5 / 3 / 6 e 0 | 6 / 6 / 6 e 0 |

Em todas as rodadas das duas versões:

- buracos visíveis: 0;
- chunks: 13,3 a 13,5 em média, 15 no máximo;
- objetos e nós no máximo: iguais (277 e 2050 a 1×; 328 e 2241 a 3×);
- memória máxima: 240,3 / 241,3 MB na 0.10.0 e 243,9 / 244,9 MB na 0.10.1.

**Leitura:** a 3×, a montagem dos chunks fica perto do orçamento de 3 ms, com p99 entre 2,86 e 3,06 ms nas duas
versões. Por isso a contagem "> 3 ms" muda muito de uma rodada para outra: 7 a 29 na **mesma** 0.10.0. As médias das
três rodadas (16,3 na 0.10.0 e 20,0 na 0.10.1) ficam dentro dessa variação, e nenhum quadro passou de 8 ms. A
pintura um pouco mais cara (seção 2) pode somar alguns décimos de milissegundo; isto não aparece separado do ruído.

## 4. Com tela (renderização por software, 8 s por cena, 2 rodadas de cada versão)

Tempo por quadro, com a média das 2 rodadas entre parênteses. Os números de cada rodada estão nos registros brutos
(seção 6).

| Cena | Versão | Tempo médio (ms) | FPS | p95 (ms) | Pior quadro (ms) | Desenhos por quadro | Nós | Objetos |
|---|---|---|---|---|---|---|---|---|
| Início (parado) | 0.10.0 | 12,47 / 12,45 (12,46) | 80 | 15,78 / 15,37 | 17,61 / 22,09 | 153,0 | 1739 | 213 |
| | 0.10.1 | 13,84 / 11,53 (12,69) | 72 / 87 | 17,65 / 13,75 | 20,98 / 19,09 | 153,0 | 1739 | 213 |
| Lago azul (parado) | 0.10.0 | 12,53 / 11,07 (11,80) | 80 / 90 | 15,15 / 13,12 | 17,89 / 21,89 | 260,2 | 1654 | 183 |
| | 0.10.1 | 12,01 / 11,31 (11,66) | 83 / 88 | 15,01 / 14,11 | 26,56 / 16,95 | 258,2 | 1654 | 183 |
| Rio Dourado (parado) | 0.10.0 | 10,63 / 11,67 (11,15) | 94 / 86 | 13,45 / 14,11 | 19,88 / 18,98 | 223,0 | 1172 | 70 |
| | 0.10.1 | 11,29 / 10,54 (10,92) | 89 / 95 | 14,32 / 12,71 | 17,81 / 16,08 | 225,0 | 1172 | 70 |
| Margens floridas (parado) | 0.10.0 | 13,06 / 13,93 (13,50) | 77 / 72 | 16,54 / 17,01 | 20,14 / 20,18 | 299,3 | 1232 | 84 |
| | 0.10.1 | 13,92 / 13,07 (13,50) | 72 / 77 | 17,42 / 15,57 | 19,86 / 17,72 | 305,0 | 1232 | 84 |
| Andando junto ao rio | 0.10.0 | 13,54 / 10,96 (12,25) | 74 / 91 | 17,03 / 13,19 | 21,29 / 16,89 | 160,1 | 1208 | 80 |
| | 0.10.1 | 12,48 / 12,12 (12,30) | 80 / 83 | 15,52 / 15,00 | 18,26 / 17,40 | 162,3 | 1208 | 80 |
| Nadando no lago (4 direções) | 0.10.1 | 10,84 / 10,07 (10,46) | 92 / 99 | 13,39 / 12,09 | 16,26 / 16,06 | 61,0 | 1082 | 50 |
| Parado na água funda | 0.10.1 | 9,48 / 9,91 (9,70) | 106 / 101 | 11,61 / 11,90 | 18,46 / 16,42 | 61,0 | 1082 | 50 |

### Custo da animação da água

A água anima pelo próprio TileSet da Godot: 4 quadros, 3 por segundo, todos os tiles no mesmo relógio. Isso significa:

- **nenhum nó** e **nenhum script** por tile, nas duas versões (a 0.10.0 já animava as texturas provisórias do mesmo
  jeito);
- os nós ficaram **iguais** em todas as cenas;
- as chamadas de desenho ficaram iguais ou quase:
  - lago: 260,2 → 258,2;
  - rio: 223 → 225;
  - andando: 160,1 → 162,3;
  - margens: 299 → 305, porque as flores da margem são uma textura à parte;
- o tempo por quadro perto da água ficou igual na média das rodadas. A variação entre duas rodadas da mesma versão
  chega a 2,6 ms, maior do que qualquer diferença entre as versões;
- quando um chunk descarrega, as camadas de tile dele são liberadas e a animação daquele trecho deixa de existir. O
  teste D (`water0101`) confere isso, e o teste E confere a margem depois de descarregar.

### Custo da natação

- **Por quadro:** só uma conta de distância e um teste de tile.
- **Ao trocar de tile:** a profundidade é consultada de novo só quando o pé muda de tile.
- **Shader:** o shader do personagem faz o corte na linha d'água, sem nós, partículas ou física novas.
- **Medido:** nadando, o quadro levou em média **10,5 ms**, e parado na água **9,7 ms**, num trecho de água aberta com
  poucos objetos. Não há uma cena equivalente na 0.10.0 para comparar, porque lá não se entra na água funda. O pior
  quadro nadando foi 16,3 ms.

### Pior quadro

- O maior pior quadro com tela foi **26,56 ms** na 0.10.1 (lago azul, 1ª rodada, um único quadro). Na 2ª rodada, a
  mesma cena deu 16,95 ms.
- Na 0.10.0, o maior foi **22,09 ms** (início, 2ª rodada).
- Com renderização por software, esses picos isolados variam de rodada para rodada e não indicam diferença entre as
  versões.

O monitor `TIME_PROCESS` da Godot ficou na mesma faixa nas duas versões (13–20 ms). Com renderização por software ele
não separa script de desenho, então não foi usado nas conclusões.

## 5. O que não foi medido

- **Android:** nenhuma medição foi feita num celular, nem a exportação para Android. Os números acima são de um
  computador Linux.
- **Placa de vídeo de verdade:** as medições com tela usam renderização por software. Numa placa de vídeo (ou na GPU
  do celular), o custo de desenho é outro.
- **Editor da Godot:** não foi aberto.

Para medir no aparelho:

1. Abra o painel de depuração (F3 ou toque com três dedos).
2. Anote o FPS e o tempo dos chunks parado no lago azul, no Rio Dourado e nas margens floridas, nadando e correndo
   pela rota oeste.
3. Compare com a 0.10.0 no **mesmo** aparelho.

## 6. Como repetir

```sh
# sem janela (as duas versões; a 0.10.0 numa cópia do commit df76b4f)
godot --headless --path . --script res://tools/world_authoring/benchmark_world.gd -- --test-saves --sizes=16 --seconds=40
godot --headless --path . --script res://tools/world_authoring/benchmark_world.gd -- --test-saves --sizes=16 --seconds=40 --route=oeste --only-walk
# com tela (no Linux sem monitor: xvfb-run)
xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path . \
    --script res://tools/world_authoring/benchmark_render.gd -- --test-saves --seconds=8
```

Antes de cada medição, a pasta de teste foi limpa (`tests/world_tests.gd -- --test-saves --phase=clean`). Nunca
rodaram dois processos da Godot ao mesmo tempo.

`benchmark_render.gd` também roda na 0.10.0 (foi copiado para a pasta da cópia antiga só para medir). Ele pula as cenas
de natação quando a versão não tem natação.

Nas medições com tela, a linha "versão do jogo" dos registros da 0.10.1 mostra "0.10.0": o número em
`project.godot` só foi trocado depois. O código medido é o da 0.10.1, com natação, águas e margens novas.
