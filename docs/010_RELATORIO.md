# 0.10.0 — Expansão do mundo, Bosque das Cerejeiras, Rio Dourado e sprites definitivos: relatório final

Atualização feita **em cima da 0.9.0**, por etapas, com um commit por etapa na branch `claude/exciting-gates-7vdupq`:

| Etapa | Commit | O quê |
|---|---|---|
| 1 | `9f4761c` | auditoria e plano (`docs/010_AUDITORIA_E_PLANO.md`), escritos antes de qualquer mudança |
| 2 | `fdf6427` | habitat por espécie, resistência por tamanho e "o registro manda" |
| 3–5 | `cc98bd7` | Bosque das Cerejeiras, expansão a oeste e Rio Dourado |
| 6–7 | `410265c` | avião e entradas e saídas das cavernas com as suas folhas |
| 8–9 | `ec3ff68` | persistência na área nova, save real da 0.9.0, baterias e medições |
| 10 | `5e736a3` e o seguinte | teste J completo (livro de receitas, combate e slimes), documentos, versão 0.10.0, zip conferido |

> **Aviso honesto (teste K):**
> - Tudo foi executado na **Godot 4.3**, num computador Linux na nuvem: testes automáticos sem janela, ferramentas,
>   medições e capturas de tela.
> - **Nada foi testado num aparelho Android nem dentro do editor.** Tudo o que depende do celular está no item 14.
> - Nenhum resultado deste relatório foi inventado: cada número vem de um comando que está escrito junto dele.

O que **não mudou**:
- o nome do projeto, a pasta de save e o `world_id`;
- o save do mundo continua na **versão 4** (não foi preciso v5);
- o `map_id`, a semente (9090), as coordenadas e os IDs do mapa da 0.9.0;
- cada pixel antigo das imagens do mapa;
- o interior das cavernas;
- os sistemas de coleta, criação, construção, combate e chunks.

---

## 1. Dimensão final do mundo

| | 0.9.0 | 0.10.0 |
|---|---|---|
| Superfície (tiles) | 1024 × 1024 = 1 048 576 | **1280 × 1024 = 1 310 720** |
| Superfície (pixels, tile de 32 px) | 32 768 × 32 768 | **40 960 × 32 768** |
| Tiles globais da superfície | x 0…1023, y 128…1151 | **x −256…1023**, y 128…1151 |
| Chunks de 16 × 16 na superfície | 64 × 64 = 4096 | 80 × 64 = 5120 |
| Cavernas | 40 × 32, 64 × 48, 96 × 72 | iguais (mesmo lugar, semente, saída e conteúdo) |

As imagens do mapa (`data/world/maps/overworld/terrain.png`, `biome.png`, `density.png`) passaram de 1024 × 1024
para 1280 × 1024. O campo `origin_pixel` passou a **(256, 0)**. Com isso, o tile global (x, y) da 0.9.0 continua no
mesmo lugar: a imagem só ganhou 256 colunas à esquerda.

## 2. Tamanho da expansão

- **+256 colunas × 1024 linhas = 262 144 tiles novos** (+25 % de mapa). O pedido era de pelo menos 256 tiles e de um
  bioma de pelo menos 200 × 200; o bosque tem 227 × 450.
- **Terra nova: 126 233 tiles.** O resto da faixa é mar, que continua o mar da borda antiga.
- Biomas da terra nova:

| Bioma | Tiles |
|---|---|
| `pink_blossom_grove` (Bosque das Cerejeiras) | 80 471 |
| `pine_forest` | 25 061 |
| `temperate_forest` | 10 258 |
| `tropical_forest` | 5 953 |
| `cold` | 4 490 |

- **Nenhum tile antigo mudou.** A ferramenta grava `old_area_changed_tiles = []` em
  `data/world/maps/overworld/expansion_010.json`, e o teste A compara o sha256 da área antiga das três imagens com a
  0.9.0:
  - `terrain`: `c2f5b477…`
  - `biome`: `f826575f…`
  - `density`: `4ee4f8e3…`
- **Ligação:** no norte, a terra nova continua a terra da borda antiga (neve e pinheiral) pelo **Istmo do Oeste**. A
  emenda não tem degrau: o teste B confere as 1024 linhas e acha 83 linhas de terra na emenda. Mais ao sul, um braço
  de mar separa a terra nova do continente, e a costa antiga não foi mexida.
- A faixa nova é alcançável **a pé** a partir do início do jogo: 128 945 tiles, pelo istmo.
- Por que o oeste: é o lado mais perto do início. O bosque fica a ~375 tiles do avião; pelo leste ficaria a ~800.

## 3. Nome do novo bioma

**Bosque das Cerejeiras.**

## 4. Identificador do novo bioma

**`pink_blossom_grove`**, em `data/world/biomes/pink_blossom_grove.tres`. A região do mapa também se chama
`bosque_das_cerejeiras`.

Dados do bioma:
- densidade de árvores 0,32, de pedras 0,025 e de decoração 0,07;
- terreno `pink_grass`;
- atlas de decoração próprio (`assets/world/user_biomes/pink_blossom/decor/pink_decor.png`).

## 5. Coordenadas da nova região

Coordenadas em **tiles globais**, as mesmas do jogo e do save. Na superfície, y global = y da imagem + 128; o x é o
mesmo.

| O quê | Onde |
|---|---|
| Faixa nova (região `terras_do_oeste`) | x −256…−1, toda a altura (y 128…1151) |
| Bosque das Cerejeiras (caixa do bioma) | x −238…−12, y 421…870 (227 × 450 tiles) |
| Região `bosque_das_cerejeiras` | x −227…−28, y 438…861 (`Rect2i(-227, 310, 200, 424)` na imagem) |
| Marcador `bosque_das_cerejeiras` (centro) | (−127, 650) |
| Marcador `istmo_do_oeste` | (−20, 384) |
| Marcador `nascente_dourada` | (−161, 462) |
| Vaus: `vau_dourado_da_nascente`, `_do_meio`, `_da_clareira`, `_do_sul` | (−165, 490), (−143, 597), (−152, 746), (−166, 844) |
| Início do jogo (não mudou) | (247, 601) |

Os arquivos de save das regiões novas usam índices negativos, por exemplo `world/demo_world/overworld/r_-5_20.json`.
O teste I grava, descarrega e lê de volta um desses arquivos.

Mapa inteiro: `docs/010_capturas/00_mapa_1280.png`. A linha escura vertical marca a borda antiga. Os quadradinhos
magenta são os vaus dourados, os roxos as entradas das cavernas e o vermelho o início.

## 6. Tipos de terreno adicionados

Quatro terrenos novos, todos no mesmo pintor de grade dupla da 0.9.0 (sem um segundo sistema de autotile):

| Terreno | Prioridade | Comportamento | Tiles no mapa | Arte |
|---|---|---|---|---|
| `pink_grass` | 13 (por cima de tudo) | chão; borda de 14 máscaras sobre a estrada | 73 336 | **sua folha 1000057175**: 6 tiles cheios + 14 bordas |
| `pink_dirt_path` | −3 (por baixo) | `is_road = true`: nada nasce em cima nem a 1 tile | 3 331 | **sua folha 1000057175**: 5 variações |
| `golden_deep_water` | −2 | água funda: `water_depth` 2, **bloqueia** | 1 657 | **provisória** (água azul com a paleta trocada) |
| `golden_shallow_water` | −1 | água rasa: `water_depth` 1, dá para atravessar (vaus) | 2 062 | **provisória** (idem) |

A estrada rosa forma **uma rede só**, ligada e com 23 pontos de 3 ou mais saídas (cruzamentos e ramificações). Ela
usa as 12 bordas de retas, curvas e cantos, e atravessa o rio pelos 4 vaus.

Na terra nova também foram usados terrenos que já existiam: `deep_water` 131 542, `dark_grass` 18 386, `snow` 12 912,
`grass` 9 508, `shallow_water` 4 369, `sand` 4 192 e `stone_ground` 849 tiles.

## 7. Distribuição das árvores

Plano de objetos do **mapa inteiro**, calculado pelo mesmo código que monta os chunks (validador e fase `habitat`):

- **50 695 árvores, 10 317 pedras e 33 664 decorações** na superfície.
- **Área antiga:** 53 302 árvores e pedras e 27 878 decorações. São exatamente os mesmos objetos que o mapa da 0.9.0
  gera com as regras de habitat da 0.10.0 (teste A: resumo `8c652094…` dos 4096 chunks antigos). A expansão não
  mexeu em nenhum.
- **Faixa nova:** 7 710 árvores e pedras e 5 786 decorações.

Árvores por tile de cada bioma (densidade final):

| Bioma | Árvores por tile |
|---|---|
| dense_forest | 0,117 |
| colorful_grove | 0,080 |
| pine_forest | 0,078 |
| temperate_forest | 0,070 |
| **pink_blossom_grove** | **0,051** |
| tropical_forest | 0,043 |
| mountains, cold | 0,014 |
| dry | 0,011 |
| plains | 0,009 |
| rocky_highlands | 0,009 |

A floresta densa continua a mais densa (densa > temperada > planície; o teste E confere).

Espaçamento:
- 4 023 árvores grandes, com no mínimo 3 tiles entre elas;
- 476 gigantes, com no mínimo 5 tiles entre elas.

**Bosque das Cerejeiras** (4 124 árvores e 131 pedras):

| Espécie | Quantidade | Tamanho |
|---|---|---|
| `cerejeira_pequena` | 1 568 | média |
| `arvore_rosa_pequena` (nova, sua folha) | 1 303 | pequena |
| `macieira_florida` | 556 | média |
| `glicinia_lilas` | 350 | média |
| `cerejeira` | 253 | grande |
| `glicinia` | 55 | grande |
| `arvore_rosa_grande` (nova, sua folha) | 39 | gigante |
| `rocha_rosa_dupla` (nova) | 66 | média |
| `rocha_rosa_florida` (nova) | 65 | média |

As espécies grandes e gigantes aparecem menos porque precisam de mais espaço livre em volta.

Distribuição completa, bioma por bioma (saída da fase `habitat`):

```
cold: pinheiro_nevado 1370, snowy_pine_tree 741, rocha_nevada_pequena 402, quartzo_pequena 313, arvore_de_gelo 304, boulder 245, stone_deposit 207, pinheiro_nevado_alto 192, small_rock 98, rocha_nevada_media 46, rocha_nevada_grande 22, quartzo_media 19, quartzo_grande 15
colorful_grove: glicinia_lilas 73, betula_dourada 53, arvore_roxa 51, arvore_azul 42, bordo_vermelho_pequeno 38, glicinia_escura 38, carvalho_outono 33, arvore_carmesim 27, ipe_amarelo 23, arvore_turquesa 13, glicinia 12, betula_outono 9, bordo_vermelho 8, small_rock 7, mossy_rock 5, pedra_placas_pequena 5, betula_outono_grande 3, rocha_placas_musgo_pequena 1
dense_forest: oak_tree 3201, carvalho 1508, carvalho_oliva 997, carvalho_verde 378, mossy_rock 144, stone_deposit 60, carvalho_grande 58, carvalho_ancestral 35, salgueiro 31, rocha_em_blocos_pequena 5, rocha_musgosa_clara_media 5, rocha_musgosa_redonda_media 5, rocha_blocos_musgo_pequena 4, rocha_musgosa_clara_pequena 4, pedra_musgosa_alta_pequena 3, pedra_musgosa_pequena 3, pedra_musgosa_redonda_pequena 3, rocha_musgosa_alta_pequena 3, pedra_musgosa_media 2, pedra_musgosa_redonda_grande 2, pedra_placas_musgo_grande 2, rocha_blocos_musgo_media 2, rocha_em_blocos_grande 2, rocha_musgosa_alta_grande 2, rocha_musgosa_clara_grande 2, pedra_musgosa_alta_media 1, pedra_musgosa_redonda_media 1, pedra_placas_musgo_pequena 1, rocha_em_blocos_media 1, rocha_musgosa_alta_media 1, rocha_musgosa_redonda_pequena 1
dry: dry_tree 898, rocha_vermelha_pequena 465, oliveira 392, boulder 284, stone_deposit 210, small_rock 206, baoba_pequeno 200, rocha_marrom_pequena 167, calcario_pequena 108, arvore_retorcida 73, ipe_amarelo 55, acacia 54, baoba 39, arenito_pequena 37, arenito_media 29, rocha_vermelha_media 22, arenito_grande 15, rocha_vermelha_grande 15, calcario_media 11, rocha_marrom_media 11, calcario_grande 6, rocha_marrom_grande 6
mountains: abeto 2055, stone_deposit 908, boulder 438, rocha_nevada_pequena 358, quartzo_pequena 333, rocha_rachada_pequena 317, cipreste 295, small_rock 252, pinheiro_nevado 137, abeto_grande 136, rocha_pontiaguda_pequena 40, pedra_agulha_pequena 32, rocha_agulha_pequena 31, rocha_quadrada_pequena 29, pedra_em_colunas_pequena 28, pedra_pontiaguda_pequena 24, pedra_em_blocos_pequena 23, rocha_em_camadas_pequena 23, pedra_pontiaguda_baixa_pequena 21, pedra_agulha_media 19, pedra_pontiaguda_baixa_media 17, rocha_quadrada_media 17, quartzo_media 16, rocha_nevada_media 16, rocha_rachada_media 16, pedra_em_colunas_media 14, rocha_pontiaguda_media 13, pinheiro_nevado_alto 12, rocha_agulha_media 11, rocha_vulcanica_pequena 11, rocha_nevada_grande 9, pedra_pontiaguda_media 8, rocha_pontiaguda_grande 8, pedra_pontiaguda_grande 7, quartzo_grande 7, rocha_quadrada_grande 7, rocha_vulcanica_grande 7, rocha_rachada_grande 6, pedra_em_blocos_media 5, pedra_em_colunas_grande 5, pedra_pontiaguda_baixa_grande 5, rocha_agulha_grande 5, rocha_em_camadas_grande 5, rocha_vulcanica_media 5, pedra_em_blocos_grande 4, pedra_agulha_grande 3, rocha_em_camadas_media 2
pine_forest: pine_tree 5313, abeto 4152, pinheiro_nevado 1217, snowy_pine_tree 865, pinheiro_alto 693, boulder 393, stone_deposit 229, abeto_grande 116, small_rock 112, pinheiro_nevado_alto 111, pedra_arredondada_pequena 100, pedra_placas_pequena 100, rocha_arredondada_pequena 20, rocha_redonda_pequena 16, pedra_arredondada_media 14, pedra_pontiaguda_media 13, pedra_pontiaguda_pequena 13, pedra_pontiaguda_baixa_pequena 11, rocha_redonda_musgosa_media 10, rocha_redonda_media 9, rocha_arredondada_media 8, rocha_em_blocos_pequena 7, pedra_placas_media 6, pedra_pontiaguda_baixa_media 5, rocha_em_blocos_media 5, rocha_redonda_musgosa_pequena 4
pink_blossom_grove: cerejeira_pequena 1568, arvore_rosa_pequena 1303, macieira_florida 556, glicinia_lilas 350, cerejeira 253, rocha_rosa_dupla 66, rocha_rosa_florida 65, glicinia 55, arvore_rosa_grande 39
plains: oak_tree 428, pedra_achatada_pequena 138, mossy_rock 127, small_rock 126, boulder 121, laranjeira_pequena 96, carvalho 78, pedra_arredondada_pequena 67, salgueiro_pequeno 67, salgueiro_claro 47, macieira_florida 35, carvalho_verde 23, laranjeira 17, rocha_arredondada_pequena 14, salgueiro 13, rocha_achatada_rachada_pequena 11, salgueiro_grande 11, pedra_empilhada_pequena 9, pedra_redonda_pequena 8, rocha_achatada_rachada_media 8, pedra_lajes_pequena 7, rocha_redonda_pequena 7, pedra_redonda_media 6, pedra_achatada_media 5, rocha_achatada_media 4, rocha_achatada_pequena 4, pedra_empilhada_media 3, pedra_lajes_media 3, rocha_redonda_media 3, pedra_arredondada_media 2, rocha_arredondada_media 2
rocky_highlands: boulder 169, stone_deposit 162, oliveira 115, dry_tree 108, small_rock 60, pedra_achatada_pequena 54, rocha_marrom_pequena 38, calcario_pequena 33, arvore_retorcida 26, cipreste 9, rocha_agulha_pequena 9, rocha_quadrada_pequena 9, rocha_achatada_rachada_pequena 8, rocha_pontiaguda_pequena 8, pedra_lajes_pequena 7, rocha_achatada_rachada_media 7, pedra_em_colunas_pequena 6, rocha_achatada_pequena 6, rocha_em_camadas_pequena 6, rocha_quadrada_media 6, pedra_em_blocos_pequena 4, pedra_em_colunas_media 4, rocha_agulha_grande 4, rocha_em_colunas_pequena 4, calcario_media 3, pedra_agulha_media 3, pedra_lajes_grande 3, pedra_redonda_media 3, rocha_vulcanica_pequena 3, pedra_agulha_grande 2, pedra_em_blocos_grande 2, pedra_em_colunas_grande 2, pedra_empilhada_grande 2, pedra_empilhada_pequena 2, pedra_lajes_media 2, rocha_achatada_rachada_grande 2, rocha_agulha_media 2, rocha_em_camadas_media 2, rocha_em_colunas_grande 2, rocha_em_colunas_media 2, rocha_pontiaguda_grande 2, rocha_pontiaguda_media 2, rocha_quadrada_grande 2, pedra_achatada_grande 1, pedra_achatada_media 1, pedra_agulha_pequena 1, pedra_redonda_grande 1, pedra_redonda_pequena 1, rocha_achatada_media 1, rocha_em_camadas_grande 1, rocha_marrom_media 1
temperate_forest: oak_tree 4547, carvalho 1615, betula 1427, carvalho_oliva 821, carvalho_verde 471, salgueiro_claro 425, salgueiro_pequeno 384, mossy_rock 352, stone_deposit 162, salgueiro 116, pedra_placas_pequena 95, small_rock 45, carvalho_grande 39, salgueiro_grande 21, carvalho_ancestral 18, rocha_placas_musgo_pequena 15, pedra_musgosa_redonda_pequena 13, pedra_placas_musgo_pequena 10, rocha_blocos_musgo_media 10, rocha_redonda_musgosa_pequena 9, pedra_musgosa_baixa_pequena 8, pedra_musgosa_redonda_media 8, rocha_blocos_musgo_pequena 8, rocha_em_blocos_pequena 8, rocha_musgosa_clara_pequena 7, rocha_placas_musgo_media 7, pedra_musgosa_alta_media 6, rocha_musgosa_alta_media 6, rocha_musgosa_alta_pequena 6, pedra_musgosa_alta_pequena 5, rocha_redonda_musgosa_media 4, pedra_musgosa_baixa_media 3, pedra_placas_musgo_media 3, rocha_musgosa_clara_media 2, pedra_placas_media 1
tropical_forest: tropical_tree 4341, arvore_da_selva_pequena 2273, palmeira 1491, coqueiro 557, arvore_da_selva 500, mossy_rock 419, laranjeira_pequena 338, small_rock 112, laranjeira 63, pedra_musgosa_pequena 17, rocha_musgosa_redonda_pequena 16, pedra_musgosa_redonda_pequena 14, rocha_musgosa_clara_pequena 11, pedra_musgosa_alta_pequena 10, pedra_musgosa_baixa_pequena 10, pedra_musgosa_alta_media 7, pedra_musgosa_baixa_media 7, pedra_musgosa_media 7, pedra_musgosa_redonda_media 6, rocha_musgosa_clara_media 6, rocha_musgosa_redonda_media 5
```

## 8. Matriz de habitats por espécie

Cada espécie tem agora a **sua** lista de biomas e de terrenos (`allowed_biome_ids` e `allowed_terrain_ids` em
`ResourceNodeData`). O sorteio só escolhe entre as espécies que aceitam o bioma **e** o terreno do tile. Se nenhuma
aceitar, nada nasce ali.

A matriz fica num lugar só, `tools/world_authoring/habitats.py`. Essa ferramenta escreve a matriz nas espécies, nas
listas dos biomas e no catálogo do mundo, para os dois lados nunca discordarem.

Resultado (fase `habitat`):
- **0 combinações inválidas em 61 012 posições**, no mapa inteiro;
- nenhuma das 10 regras do pedido quebrada:
  - nevada fora da neve;
  - nevada na floresta tropical;
  - tropical na neve;
  - palmeira na floresta temperada;
  - colorida fora do Bosque Colorido;
  - outono fora do Bosque Colorido;
  - pinheiro verde fora do pinheiral;
  - cerejeira fora da grama rosa;
  - árvore seca fora do seco;
- as árvores temperadas verdes continuam nas florestas verdes;
- o pinheiral é floresta de coníferas: 10 274 de 10 274 árvores na grama dele são pinheiros e abetos.

Resistência e recompensa por tamanho (pedido, item 6). O teste F confere uma árvore de cada classe no jogo, golpe a
golpe:

| Classe | Vida (golpes de machado) | Madeira | Árvores auditadas |
|---|---|---|---|
| Pequena | 2 | 2 | 8 |
| Média | 3 | 3 | 24 |
| Grande | 5 | 5 | 16 |
| Gigante | 8 | 8 | 6 |

As árvores antigas de ~60 px foram reclassificadas como pequenas: os 3 carvalhos originais e as provisórias `pine`,
`snowy_pine` e `tropical_tree`.

As pedras foram auditadas (item 7 do pedido). A resistência e a recompensa são as da 0.9.0, pelo tamanho:
- pequena: 2 golpes e 1 pedra;
- média: 4 golpes e 2 pedras (as rochas antigas `boulder` e `mossy_rock`: 3 golpes e 2 pedras);
- grande e gigante: 6 golpes e 3 pedras.

A mudança é de **lugar**: a variante grande só nasce em ambiente rochoso (montanhas e terras altas; frio para as
nevadas e seco para as desérticas). As 7 variantes grandes das famílias musgosas e arredondadas, que não têm ambiente
rochoso, deixaram de nascer (marcadas com "—" na tabela).

Matriz completa (176 espécies: 51 árvores e 125 pedras, incluindo as das cavernas):

| Espécie | Tipo | Tamanho | Vida | Recompensa | Biomas | Terrenos |
|---|---|---|---|---|---|---|
| `arvore_de_gelo` | árvore | média | 3 | 3 wood | cold | snow |
| `arvore_azul` | árvore | média | 3 | 3 wood | colorful_grove | grass, dark_grass |
| `arvore_carmesim` | árvore | média | 3 | 3 wood | colorful_grove | grass, dark_grass |
| `arvore_roxa` | árvore | média | 3 | 3 wood | colorful_grove | grass, dark_grass |
| `arvore_turquesa` | árvore | grande | 5 | 5 wood | colorful_grove | grass, dark_grass |
| `betula_dourada` | árvore | média | 3 | 3 wood | colorful_grove | grass, dark_grass |
| `betula_outono` | árvore | grande | 5 | 5 wood | colorful_grove | grass, dark_grass |
| `betula_outono_grande` | árvore | gigante | 8 | 8 wood | colorful_grove | grass, dark_grass |
| `bordo_vermelho` | árvore | grande | 5 | 5 wood | colorful_grove | grass, dark_grass |
| `bordo_vermelho_pequeno` | árvore | média | 3 | 3 wood | colorful_grove | grass, dark_grass |
| `carvalho_outono` | árvore | média | 3 | 3 wood | colorful_grove | grass, dark_grass |
| `glicinia_escura` | árvore | média | 3 | 3 wood | colorful_grove | grass, dark_grass |
| `glicinia` | árvore | grande | 5 | 5 wood | colorful_grove, pink_blossom_grove | grass, dark_grass, pink_grass |
| `glicinia_lilas` | árvore | média | 3 | 3 wood | colorful_grove, pink_blossom_grove | grass, dark_grass, pink_grass |
| `acacia` | árvore | grande | 5 | 5 wood | dry | dry_dirt, grass |
| `baoba` | árvore | grande | 5 | 5 wood | dry | dry_dirt, grass |
| `baoba_pequeno` | árvore | média | 3 | 3 wood | dry | dry_dirt, grass |
| `ipe_amarelo` | árvore | média | 3 | 3 wood | dry, colorful_grove | grass, dark_grass, dry_dirt |
| `arvore_retorcida` | árvore | grande | 5 | 5 wood | dry, rocky_highlands | dry_dirt, stone_ground, grass |
| `dry_tree` | árvore | pequena | 2 | 2 wood | dry, rocky_highlands | dry_dirt, sand, stone_ground, grass |
| `oliveira` | árvore | média | 3 | 3 wood | dry, rocky_highlands | dry_dirt, stone_ground, grass |
| `cipreste` | árvore | grande | 5 | 5 wood | mountains, rocky_highlands | grass, stone_ground |
| `pine_tree` | árvore | pequena | 2 | 2 wood | pine_forest | grass, dark_grass |
| `pinheiro_alto` | árvore | grande | 5 | 5 wood | pine_forest | grass, dark_grass |
| `snowy_pine_tree` | árvore | pequena | 2 | 2 wood | pine_forest, cold | snow |
| `pinheiro_nevado` | árvore | média | 3 | 3 wood | pine_forest, cold, mountains | snow |
| `pinheiro_nevado_alto` | árvore | grande | 5 | 5 wood | pine_forest, cold, mountains | snow |
| `abeto` | árvore | média | 3 | 3 wood | pine_forest, mountains | grass, dark_grass, stone_ground |
| `abeto_grande` | árvore | gigante | 8 | 8 wood | pine_forest, mountains | grass, dark_grass, stone_ground |
| `arvore_rosa_grande` | árvore | gigante | 8 | 8 wood | pink_blossom_grove | pink_grass |
| `arvore_rosa_pequena` | árvore | pequena | 2 | 2 wood | pink_blossom_grove | pink_grass |
| `cerejeira` | árvore | grande | 5 | 5 wood | pink_blossom_grove | pink_grass |
| `cerejeira_pequena` | árvore | média | 3 | 3 wood | pink_blossom_grove | pink_grass |
| `macieira_florida` | árvore | média | 3 | 3 wood | plains, pink_blossom_grove | pink_grass, grass |
| `betula` | árvore | média | 3 | 3 wood | temperate_forest | grass, dark_grass |
| `carvalho_ancestral` | árvore | gigante | 8 | 8 wood | temperate_forest, dense_forest | grass, dark_grass |
| `carvalho_grande` | árvore | gigante | 8 | 8 wood | temperate_forest, dense_forest | grass, dark_grass |
| `carvalho_oliva` | árvore | média | 3 | 3 wood | temperate_forest, dense_forest | grass, dark_grass |
| `carvalho` | árvore | média | 3 | 3 wood | temperate_forest, dense_forest, plains | grass, dark_grass |
| `carvalho_verde` | árvore | grande | 5 | 5 wood | temperate_forest, dense_forest, plains | grass, dark_grass |
| `salgueiro` | árvore | grande | 5 | 5 wood | temperate_forest, dense_forest, plains | grass, dark_grass |
| `salgueiro_claro` | árvore | média | 3 | 3 wood | temperate_forest, plains | grass, dark_grass |
| `salgueiro_grande` | árvore | gigante | 8 | 8 wood | temperate_forest, plains | grass, dark_grass |
| `salgueiro_pequeno` | árvore | média | 3 | 3 wood | temperate_forest, plains | grass, dark_grass |
| `arvore_da_selva` | árvore | grande | 5 | 5 wood | tropical_forest | grass, dark_grass |
| `arvore_da_selva_pequena` | árvore | média | 3 | 3 wood | tropical_forest | grass, dark_grass |
| `coqueiro` | árvore | grande | 5 | 5 wood | tropical_forest | grass, dark_grass, sand |
| `palmeira` | árvore | média | 3 | 3 wood | tropical_forest | grass, sand |
| `tropical_tree` | árvore | pequena | 2 | 2 wood | tropical_forest | grass, dark_grass |
| `laranjeira` | árvore | grande | 5 | 5 wood | tropical_forest, plains | grass |
| `laranjeira_pequena` | árvore | média | 3 | 3 wood | tropical_forest, plains | grass |
| `pedra_arredondada_grande` | pedra | grande | 6 | 3 stone | — | stone_ground, grass, dark_grass, dirt |
| `pedra_musgosa_baixa_grande` | pedra | grande | 6 | 3 stone | — | grass, dark_grass |
| `pedra_placas_grande` | pedra | gigante | 6 | 3 stone | — | grass, dark_grass |
| `rocha_arredondada_grande` | pedra | gigante | 6 | 3 stone | — | stone_ground, grass, dark_grass, dirt |
| `rocha_placas_musgo_grande` | pedra | gigante | 6 | 3 stone | — | grass, dark_grass |
| `rocha_redonda_grande` | pedra | gigante | 6 | 3 stone | — | stone_ground, grass, dark_grass, dirt |
| `rocha_redonda_musgosa_grande` | pedra | gigante | 6 | 3 stone | — | grass, dark_grass |
| `quartzo_grande` | pedra | grande | 6 | 3 stone | cold, mountains | snow, stone_ground |
| `quartzo_media` | pedra | média | 4 | 2 stone | cold, mountains | snow, stone_ground |
| `quartzo_pequena` | pedra | pequena | 2 | 1 stone | cold, mountains | snow, stone_ground |
| `rocha_nevada_grande` | pedra | grande | 6 | 3 stone | cold, mountains | snow, stone_ground |
| `rocha_nevada_media` | pedra | média | 4 | 2 stone | cold, mountains | snow, stone_ground |
| `rocha_nevada_pequena` | pedra | pequena | 2 | 1 stone | cold, mountains | snow, stone_ground |
| `pedra_musgosa_alta_grande` | pedra | grande | 6 | 3 stone | dense_forest | grass, dark_grass |
| `pedra_musgosa_grande` | pedra | grande | 6 | 3 stone | dense_forest | grass, dark_grass |
| `pedra_musgosa_redonda_grande` | pedra | gigante | 6 | 3 stone | dense_forest | grass, dark_grass |
| `pedra_placas_musgo_grande` | pedra | gigante | 6 | 3 stone | dense_forest | grass, dark_grass |
| `rocha_blocos_musgo_grande` | pedra | gigante | 6 | 3 stone | dense_forest | grass, dark_grass |
| `rocha_em_blocos_grande` | pedra | gigante | 6 | 3 stone | dense_forest | grass, dark_grass |
| `rocha_musgosa_alta_grande` | pedra | gigante | 6 | 3 stone | dense_forest | grass, dark_grass |
| `rocha_musgosa_clara_grande` | pedra | grande | 6 | 3 stone | dense_forest | grass, dark_grass |
| `rocha_musgosa_redonda_grande` | pedra | gigante | 6 | 3 stone | dense_forest | grass, dark_grass |
| `arenito_grande` | pedra | grande | 6 | 3 stone | dry | dry_dirt, sand, stone_ground, dirt |
| `arenito_media` | pedra | média | 4 | 2 stone | dry | dry_dirt, sand, stone_ground, dirt |
| `arenito_pequena` | pedra | pequena | 2 | 1 stone | dry | dry_dirt, sand, stone_ground, dirt |
| `rocha_vermelha_grande` | pedra | grande | 6 | 3 stone | dry | dry_dirt, sand, stone_ground, dirt |
| `rocha_vermelha_media` | pedra | média | 4 | 2 stone | dry | dry_dirt, sand, stone_ground, dirt |
| `rocha_vermelha_pequena` | pedra | pequena | 2 | 1 stone | dry | dry_dirt, sand, stone_ground, dirt |
| `calcario_grande` | pedra | grande | 6 | 3 stone | dry, rocky_highlands | dry_dirt, sand, stone_ground, dirt |
| `calcario_media` | pedra | média | 4 | 2 stone | dry, rocky_highlands | dry_dirt, sand, stone_ground, dirt |
| `calcario_pequena` | pedra | pequena | 2 | 1 stone | dry, rocky_highlands | dry_dirt, sand, stone_ground, dirt |
| `rocha_marrom_grande` | pedra | grande | 6 | 3 stone | dry, rocky_highlands | dry_dirt, sand, stone_ground, dirt |
| `rocha_marrom_media` | pedra | média | 4 | 2 stone | dry, rocky_highlands | dry_dirt, sand, stone_ground, dirt |
| `rocha_marrom_pequena` | pedra | pequena | 2 | 1 stone | dry, rocky_highlands | dry_dirt, sand, stone_ground, dirt |
| `pedra_pontiaguda_baixa_grande` | pedra | grande | 6 | 3 stone | mountains | stone_ground, grass, dark_grass, dirt |
| `pedra_pontiaguda_grande` | pedra | grande | 6 | 3 stone | mountains | stone_ground, grass, dark_grass, dirt |
| `rocha_rachada_grande` | pedra | gigante | 6 | 3 stone | mountains | stone_ground, grass, dark_grass, dirt |
| `rocha_rachada_media` | pedra | média | 4 | 2 stone | mountains | stone_ground, grass, dark_grass, dirt |
| `rocha_rachada_pequena` | pedra | pequena | 2 | 1 stone | mountains | stone_ground, grass, dark_grass, dirt |
| `pedra_agulha_grande` | pedra | grande | 6 | 3 stone | mountains, rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `pedra_agulha_media` | pedra | média | 4 | 2 stone | mountains, rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `pedra_agulha_pequena` | pedra | pequena | 2 | 1 stone | mountains, rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `pedra_em_blocos_grande` | pedra | grande | 6 | 3 stone | mountains, rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `pedra_em_blocos_media` | pedra | média | 4 | 2 stone | mountains, rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `pedra_em_blocos_pequena` | pedra | pequena | 2 | 1 stone | mountains, rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `pedra_em_colunas_grande` | pedra | grande | 6 | 3 stone | mountains, rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `pedra_em_colunas_media` | pedra | média | 4 | 2 stone | mountains, rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `pedra_em_colunas_pequena` | pedra | pequena | 2 | 1 stone | mountains, rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `rocha_agulha_grande` | pedra | grande | 6 | 3 stone | mountains, rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `rocha_agulha_media` | pedra | média | 4 | 2 stone | mountains, rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `rocha_agulha_pequena` | pedra | pequena | 2 | 1 stone | mountains, rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `rocha_em_camadas_grande` | pedra | gigante | 6 | 3 stone | mountains, rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `rocha_em_camadas_media` | pedra | média | 4 | 2 stone | mountains, rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `rocha_em_camadas_pequena` | pedra | pequena | 2 | 1 stone | mountains, rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `rocha_pontiaguda_grande` | pedra | grande | 6 | 3 stone | mountains, rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `rocha_pontiaguda_media` | pedra | média | 4 | 2 stone | mountains, rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `rocha_pontiaguda_pequena` | pedra | pequena | 2 | 1 stone | mountains, rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `rocha_quadrada_grande` | pedra | gigante | 6 | 3 stone | mountains, rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `rocha_quadrada_media` | pedra | média | 4 | 2 stone | mountains, rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `rocha_quadrada_pequena` | pedra | pequena | 2 | 1 stone | mountains, rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `rocha_vulcanica_grande` | pedra | gigante | 6 | 3 stone | mountains, rocky_highlands | stone_ground |
| `rocha_vulcanica_media` | pedra | média | 4 | 2 stone | mountains, rocky_highlands | stone_ground |
| `rocha_vulcanica_pequena` | pedra | pequena | 2 | 1 stone | mountains, rocky_highlands | stone_ground |
| `boulder` | pedra | média | 3 | 2 stone | pine_forest, cold, plains, dry, mountains, rocky_highlands, cave | stone_ground, grass, dark_grass, dirt, dry_dirt, sand, snow, cave_floor |
| `pedra_pontiaguda_baixa_media` | pedra | média | 4 | 2 stone | pine_forest, mountains | stone_ground, grass, dark_grass, dirt |
| `pedra_pontiaguda_baixa_pequena` | pedra | pequena | 2 | 1 stone | pine_forest, mountains | stone_ground, grass, dark_grass, dirt |
| `pedra_pontiaguda_media` | pedra | média | 4 | 2 stone | pine_forest, mountains | stone_ground, grass, dark_grass, dirt |
| `pedra_pontiaguda_pequena` | pedra | pequena | 2 | 1 stone | pine_forest, mountains | stone_ground, grass, dark_grass, dirt |
| `pedra_arredondada_media` | pedra | média | 4 | 2 stone | pine_forest, plains | stone_ground, grass, dark_grass, dirt |
| `pedra_arredondada_pequena` | pedra | pequena | 2 | 1 stone | pine_forest, plains | stone_ground, grass, dark_grass, dirt |
| `rocha_arredondada_media` | pedra | média | 4 | 2 stone | pine_forest, plains | stone_ground, grass, dark_grass, dirt |
| `rocha_arredondada_pequena` | pedra | pequena | 2 | 1 stone | pine_forest, plains | stone_ground, grass, dark_grass, dirt |
| `rocha_redonda_media` | pedra | média | 4 | 2 stone | pine_forest, plains | stone_ground, grass, dark_grass, dirt |
| `rocha_redonda_pequena` | pedra | pequena | 2 | 1 stone | pine_forest, plains | stone_ground, grass, dark_grass, dirt |
| `rocha_rosa_dupla` | pedra | média | 4 | 2 stone | pink_blossom_grove | pink_grass |
| `rocha_rosa_florida` | pedra | média | 4 | 2 stone | pink_blossom_grove | pink_grass |
| `pedra_achatada_media` | pedra | média | 4 | 2 stone | plains, rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `pedra_achatada_pequena` | pedra | pequena | 2 | 1 stone | plains, rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `pedra_empilhada_media` | pedra | média | 4 | 2 stone | plains, rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `pedra_empilhada_pequena` | pedra | pequena | 2 | 1 stone | plains, rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `pedra_lajes_media` | pedra | média | 4 | 2 stone | plains, rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `pedra_lajes_pequena` | pedra | pequena | 2 | 1 stone | plains, rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `pedra_redonda_media` | pedra | média | 4 | 2 stone | plains, rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `pedra_redonda_pequena` | pedra | pequena | 2 | 1 stone | plains, rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `rocha_achatada_media` | pedra | média | 4 | 2 stone | plains, rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `rocha_achatada_pequena` | pedra | pequena | 2 | 1 stone | plains, rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `rocha_achatada_rachada_media` | pedra | média | 4 | 2 stone | plains, rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `rocha_achatada_rachada_pequena` | pedra | pequena | 2 | 1 stone | plains, rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `pedra_achatada_grande` | pedra | grande | 6 | 3 stone | rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `pedra_empilhada_grande` | pedra | grande | 6 | 3 stone | rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `pedra_lajes_grande` | pedra | grande | 6 | 3 stone | rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `pedra_redonda_grande` | pedra | grande | 6 | 3 stone | rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `rocha_achatada_grande` | pedra | gigante | 6 | 3 stone | rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `rocha_achatada_rachada_grande` | pedra | gigante | 6 | 3 stone | rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `rocha_em_colunas_grande` | pedra | gigante | 6 | 3 stone | rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `rocha_em_colunas_media` | pedra | média | 4 | 2 stone | rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `rocha_em_colunas_pequena` | pedra | pequena | 2 | 1 stone | rocky_highlands | stone_ground, grass, dark_grass, dirt |
| `rocha_placas_musgo_media` | pedra | média | 4 | 2 stone | temperate_forest, colorful_grove | grass, dark_grass |
| `rocha_placas_musgo_pequena` | pedra | pequena | 2 | 1 stone | temperate_forest, colorful_grove | grass, dark_grass |
| `pedra_placas_musgo_media` | pedra | média | 4 | 2 stone | temperate_forest, dense_forest | grass, dark_grass |
| `pedra_placas_musgo_pequena` | pedra | pequena | 2 | 1 stone | temperate_forest, dense_forest | grass, dark_grass |
| `rocha_blocos_musgo_media` | pedra | média | 4 | 2 stone | temperate_forest, dense_forest | grass, dark_grass |
| `rocha_blocos_musgo_pequena` | pedra | pequena | 2 | 1 stone | temperate_forest, dense_forest | grass, dark_grass |
| `rocha_musgosa_alta_media` | pedra | média | 4 | 2 stone | temperate_forest, dense_forest | grass, dark_grass |
| `rocha_musgosa_alta_pequena` | pedra | pequena | 2 | 1 stone | temperate_forest, dense_forest | grass, dark_grass |
| `rocha_em_blocos_media` | pedra | média | 4 | 2 stone | temperate_forest, dense_forest, pine_forest | grass, dark_grass |
| `rocha_em_blocos_pequena` | pedra | pequena | 2 | 1 stone | temperate_forest, dense_forest, pine_forest | grass, dark_grass |
| `rocha_redonda_musgosa_media` | pedra | média | 4 | 2 stone | temperate_forest, pine_forest | grass, dark_grass |
| `rocha_redonda_musgosa_pequena` | pedra | pequena | 2 | 1 stone | temperate_forest, pine_forest | grass, dark_grass |
| `pedra_placas_media` | pedra | média | 4 | 2 stone | temperate_forest, pine_forest, colorful_grove | grass, dark_grass |
| `pedra_placas_pequena` | pedra | pequena | 2 | 1 stone | temperate_forest, pine_forest, colorful_grove | grass, dark_grass |
| `pedra_musgosa_baixa_media` | pedra | média | 4 | 2 stone | temperate_forest, tropical_forest, colorful_grove | grass, dark_grass |
| `pedra_musgosa_baixa_pequena` | pedra | pequena | 2 | 1 stone | temperate_forest, tropical_forest, colorful_grove | grass, dark_grass |
| `pedra_musgosa_alta_media` | pedra | média | 4 | 2 stone | temperate_forest, tropical_forest, dense_forest | grass, dark_grass |
| `pedra_musgosa_alta_pequena` | pedra | pequena | 2 | 1 stone | temperate_forest, tropical_forest, dense_forest | grass, dark_grass |
| `pedra_musgosa_redonda_media` | pedra | média | 4 | 2 stone | temperate_forest, tropical_forest, dense_forest | grass, dark_grass |
| `pedra_musgosa_redonda_pequena` | pedra | pequena | 2 | 1 stone | temperate_forest, tropical_forest, dense_forest | grass, dark_grass |
| `rocha_musgosa_clara_media` | pedra | média | 4 | 2 stone | temperate_forest, tropical_forest, dense_forest | grass, dark_grass |
| `rocha_musgosa_clara_pequena` | pedra | pequena | 2 | 1 stone | temperate_forest, tropical_forest, dense_forest | grass, dark_grass |
| `mossy_rock` | pedra | média | 3 | 2 stone | temperate_forest, tropical_forest, dense_forest, plains, colorful_grove | grass, dark_grass |
| `small_rock` | pedra | pequena | 2 | 1 stone | temperate_forest, tropical_forest, pine_forest, cold, plains, dry, mountains, rocky_highlands, colorful_grove, cave | grass, dark_grass, stone_ground, dirt, dry_dirt, sand, snow, cave_floor |
| `pedra_musgosa_media` | pedra | média | 4 | 2 stone | tropical_forest, dense_forest | grass, dark_grass |
| `pedra_musgosa_pequena` | pedra | pequena | 2 | 1 stone | tropical_forest, dense_forest | grass, dark_grass |
| `rocha_musgosa_redonda_media` | pedra | média | 4 | 2 stone | tropical_forest, dense_forest | grass, dark_grass |
| `rocha_musgosa_redonda_pequena` | pedra | pequena | 2 | 1 stone | tropical_forest, dense_forest | grass, dark_grass |

## 9. Sistema de água amarela (Rio Dourado)

- **Terrenos:** `golden_deep_water` e `golden_shallow_water`, com a mesma arquitetura da água azul:
  - `water_depth` 2 (funda, bloqueia, com colisão no chunk) e 1 (rasa, sem colisão: dá para ficar em pé e atravessar);
  - 4 quadros animados pelo próprio TileSet (sem `_process`).
- **Arquivos próprios:** `assets/world/placeholder/terrain/golden_deep_water.png` e `golden_shallow_water.png`. Os
  arquivos da água azul (`deep_water.png` e `shallow_water.png`) estão iguais aos da 0.9.0 (sha256 conferido).
- **Arte provisória:** foi feita por `tools/world_authoring/golden_water.py`, copiando a água azul e trocando a paleta
  para tons de dourado (`full_placeholder = true`). Só a cor muda: o desenho é o da água azul. A arte definitiva
  continua pendente (item 16).
- **Curso:** o rio nasce numa lagoa no norte do bosque (Nascente Dourada, (−161, 462)), desce para o sul atravessando
  o bosque (473 linhas) e deságua no mar ao sul. A largura cresce da nascente para a foz (11 larguras diferentes), e
  há ramais que levam as estradas até os vaus.
- **Regras de vizinhança** (a ferramenta de expansão recusa o mapa se alguma quebrar; o teste D confere de novo):
  - a água funda sempre tem margem de água rasa;
  - a água dourada nunca encosta na água azul funda;
  - a foz é a água dourada rasa encontrando a água azul rasa (10 encontros);
  - a estrada rosa só encosta na água dourada rasa.
- **4 vaus**, onde as estradas cruzam o rio. Todos dão para atravessar a pé, de margem a margem:

| Vau | Linha | Largura de água rasa |
|---|---|---|
| `vau_dourado_da_nascente` | 488 | 5 tiles |
| `vau_dourado_do_meio` | 595 | 6 tiles |
| `vau_dourado_da_clareira` | 744 | 9 tiles |
| `vau_dourado_do_sul` | 842 | 8 tiles |

O validador avisa que cada vau "é um atalho": dá para contornar o rio pela nascente. É só informação, não problema.

Capturas: `03_nascente_dourada.png`, `04_vau_dourado_do_meio.png` e `05_rio_dourado_ao_sul_do_bosque.png`.

## 10. Integração dos sprites do avião

Folha **1000057173** ("Destroços de Avião em Pixel Art"), guardada sem mudança em
`assets/world/user_aircraft/source/1000057173.png`.

- **Recorte:** `tools/world_authoring/user_aircraft.py`:
  - achou 70 peças pela transparência (componentes ligados), sem grade fixa;
  - transparência binária (alfa ≥ 128);
  - **sem redimensionar**, sem filtro e sem cor nova;
  - 0 pontinhos soltos;
  - o teste G confere que os pixels de cada uma das 70 peças são os da folha.
- **A ilustração completa** (641 × 421 px no canto da folha) foi usada **só como referência** da composição. Ela não
  entra no jogo.
- **Montagem:** `data/world/landmarks/crashed_plane.tres`, com `placeholder = false`:
  - 68 partes montadas, com 66 peças diferentes da folha (algumas peças pequenas aparecem duas vezes);
  - 49 partes **deitadas** (solo de impacto, asas no chão, chapas e pedrinhas), desenhadas na camada do chão na ordem
    de `draw_order`;
  - 19 partes **de pé** (fuselagem, cauda, motores, poltronas e caixas), ordenadas por Y junto com o jogador e as
    árvores;
  - 4 peças sem uso, com o motivo: três trechos alternativos da fuselagem (não cabem na clareira) e uma deriva solta
    (a cauda já tem a sua).
- **Colisão ajustada à arte:**
  - 26 retângulos, cada um no próprio corpo;
  - nenhum é gigante (no máximo 300 × 80 px);
  - cobrem só 15 % da área do desenho, então dá para andar entre os destroços;
  - dá para atravessar pela quebra da fuselagem: 460 px do início ao outro lado, contra mais de 900 px dando a volta.
- **Transparência:** a cabine fica com alfa 0,55 com o jogador atrás e volta a 1,0 com ele na frente.
- **Lugar e início seguro:**
  - o marcador do avião está no mesmo tile da 0.9.0 (239, 589) e o início continua em (247, 601);
  - o tile do início e os 8 vizinhos ficam fora de qualquer colisão;
  - nenhuma árvore ou pedra do mundo fica embaixo das partes.
- **Arte antiga:** as 7 imagens provisórias da 0.9.0 continuam no projeto, mas nada as usa (teste G: "nada do avião
  antigo montado").

Capturas: `07_aviao_visao_ampla.png` e `08_aviao_ponto_inicial.png`.

## 11. Integração das entradas e saídas das cavernas

Folha **1000057174**, guardada sem mudança em `assets/world/user_caves/source/1000057174.png`. A folha tem
exatamente 4 desenhos, sem pontos soltos.

| Caverna | Bioma da entrada | Entrada (fora, **escura**) | Saída (dentro, **iluminada**) |
|---|---|---|---|
| Gruta do Bosque (`cave_small`) | floresta densa | `raizes_escura` | `raizes_iluminada` |
| Caverna da Montanha (`cave_medium`) | montanhas (cordilheira leste) | `rocha_escura` | `rocha_iluminada` |
| Cavernas Profundas (`cave_large`) | montanhas do norte | `rocha_escura` | `rocha_iluminada` |

A arte segue o bioma: raízes na floresta, rocha nas montanhas. Nenhum estilo novo foi inventado para a terceira
caverna.

- **Redução 1/3** (desvio do plano, que previa 1/2):
  - no tamanho original, cada entrada teria ~22 × 16 tiles, mais que a tela inteira (~20 × 11);
  - com 1/2 ainda teria ~11 × 8; com 1/3 fica com ~7,4 × 5,3 tiles (237 × 169 e 235 × 161 px);
  - a folha é uma ilustração reamostrada, sem grade de pixel, então qualquer tamanho menor muda pixels;
  - o método escolhe, para cada pixel novo, **um dos 9 pixels** do bloco 3 × 3 da folha: o mais perto da média do
    bloco. Não há mistura de cores nem filtro, e o teste H confere todos os pixels das 4 imagens.
- **Como entram no jogo** (também diferente do plano, que previa um "landmark"):
  - um recurso novo, `LinkVisual` (`scripts/world/data/link_visual.gd`), é a aparência de uma passagem;
  - o marcador de entrada e o de saída ganharam o campo `link_visual`;
  - as 4 aparências ficam em `data/world/caves/*.tres`;
  - o `WorldLink` desenha a imagem, ordena por Y e cria a colisão das laterais da boca;
  - a área de toque fica na abertura;
  - a imagem fica transparente quando o jogador passa atrás.
- **Tiles livres:** os retângulos sólidos são marcados no mapa, então nada nasce embaixo deles. O tile do marcador e o
  tile de chegada ficam livres, e os lados da boca bloqueiam. Nenhuma árvore saiu de perto das entradas: o plano de
  objetos da área antiga continua idêntico (teste A).
- **Nada das cavernas mudou:** tamanho, posição global, semente, saída, início, imagem do terreno e plano de objetos
  (11, 28 e 76 objetos) são iguais aos da 0.9.0, com sha256 conferido (teste H). O progresso salvo nelas continua
  valendo.
- **Ida e volta:** as 3 cavernas foram percorridas no jogo, entrando e saindo; a chegada e a volta ficam no lugar
  certo. Também foi testado reabrir o jogo dentro da caverna grande.
- **Arte provisória antiga** (`assets/world/placeholder/caves/`): continua só como reserva. Ela só é usada se um
  marcador ficar sem aparência, e hoje nenhum fica.

Capturas: de `09_` a `14_`, as 3 entradas e as 3 saídas.

## 12. Arquivos criados

Criados desde a 0.9.0 (commit `8c948f8`), sem contar os `.import` que a Godot gera:

**Suas imagens, guardadas sem mudança** (com `LEIA-ME.txt` e `.gdignore`):
- `assets/world/user_aircraft/source/1000057173.png`
- `assets/world/user_caves/source/1000057174.png`
- `assets/world/user_biomes/pink_blossom/source/1000057175.png`

**Imagens recortadas das suas folhas e usadas pelo jogo:**
- `assets/world/user_aircraft/parts/` — 70 peças do avião;
- `assets/world/user_caves/parts/` — `rocha_escura`, `rocha_iluminada`, `raizes_escura` e `raizes_iluminada`;
- `assets/world/user_biomes/pink_blossom/terrain/pink_grass.png` e `pink_dirt_path.png`;
- `assets/world/user_biomes/pink_blossom/objects/` — `arvore_rosa_grande`, `arvore_rosa_pequena`,
  `rocha_rosa_dupla` e `rocha_rosa_florida`;
- `assets/world/user_biomes/pink_blossom/decor/pink_decor.png`.

**Manifestos e prévias:**
- `assets/world/user_aircraft/aircraft.json`, `assets/world/user_caves/caves.json` e
  `assets/world/user_biomes/pink_blossom/pink_blossom.json`;
- pastas `previews/` (não importadas pela Godot).

**Arte provisória nova:** `assets/world/placeholder/terrain/golden_deep_water.png` e `golden_shallow_water.png`.

**Dados:**
- `data/world/biomes/pink_blossom_grove.tres`;
- `data/world/terrains/pink_grass.tres`, `pink_dirt_path.tres`, `golden_deep_water.tres` e
  `golden_shallow_water.tres`;
- `data/world/species/user/arvore_rosa_grande.tres`, `arvore_rosa_pequena.tres`, `rocha_rosa_dupla.tres` e
  `rocha_rosa_florida.tres`;
- `data/world/caves/caverna_rocha_entrada.tres`, `caverna_rocha_saida.tres`, `caverna_raizes_entrada.tres` e
  `caverna_raizes_saida.tres`;
- `data/world/maps/overworld/expansion_010.json` (manifesto da expansão).

**Código:** `scripts/world/data/link_visual.gd`.

**Ferramentas** (`tools/world_authoring/`):
- `expand_world_010.py`
- `user_pink_blossom.py`
- `user_aircraft.py`
- `user_caves.py`
- `golden_water.py`
- `habitats.py`
- `pixel_tools.py`
- `capture_world.gd`

**Testes:**
- `tests/world_tests_010.gd`;
- `tests/fixtures/save_090/` (save real gravado pela 0.9.0).

**Documentos:**
- `CHANGELOG_010.md`
- `docs/010_AUDITORIA_E_PLANO.md`
- `docs/010_RELATORIO.md`
- `docs/010_ASSETS_PENDENTES.md`
- `docs/010_MEDICOES.md`
- `docs/010_capturas/` (15 imagens)

## 13. Arquivos alterados

**Código** (15 arquivos, ~450 linhas acrescentadas):

| Arquivo | Mudança |
|---|---|
| `scripts/data/resource_node_data.gd` | `allowed_biome_ids`, `allowed_terrain_ids` e `habitat_weight` |
| `scripts/world/object_scatter.gd` | filtra as espécies pelo bioma e pelo terreno do tile antes de sortear |
| `scripts/world/chunk_manager.gd` | "o registro manda": o registro salvo vale mais que o plano (espécie salva, toco que o plano não gera mais, nada nasce embaixo de construção) |
| `scripts/world/world_state.gd` | `region_records()` (só leitura, para o "registro manda") |
| `scripts/world/data/world_config.gd` | `species_catalog` |
| `scripts/world/data/terrain_definition.gd` | `is_road` |
| `scripts/world/data/biome_definition.gd` | atlas de decoração próprio por bioma |
| `scripts/world/terrain_tileset.gd` | uma fonte de decoração por atlas; terrenos novos |
| `scripts/world/map_source.gd` | `origin_pixel`; os sólidos das passagens marcados no mapa |
| `scripts/world/data/landmark_part.gd`, `scripts/world/landmark.gd` | `draw_order` das partes deitadas |
| `scripts/world/data/world_marker.gd` | campo `link_visual` |
| `scripts/world/world_link.gd` | desenho, colisão, área de toque e transparência da aparência da passagem |
| `scripts/world.gd` | transparência das passagens; procura da passagem mais larga; início num tile livre |

**Dados:**
- `data/world/maps/overworld.tres`: marcadores e regiões novos, `origin_pixel` e aparências das entradas. Foi
  corrigido o bloco `r10_1`, que estava repetido (item 15).
- `data/world/maps/overworld/terrain.png`, `biome.png` e `density.png`: +256 colunas; área antiga idêntica.
- `data/world/maps/cave_small.tres`, `cave_medium.tres` e `cave_large.tres`: só a aparência da saída.
- `data/world/world_config.tres`: terrenos, bioma e catálogo de espécies.
- `data/world/landmarks/crashed_plane.tres`: avião definitivo.
- 11 biomas: listas de espécies pela matriz.
- 172 espécies de árvore e pedra: campos de habitat; as árvores antigas de ~60 px passaram a pequenas.
- `data/resources/oak_tree*.tres` e `stone_deposit.tres`: habitat e classe de tamanho.
- `assets/world/user_sprites.json` e `tools/world_authoring/user_sheets/*.json`: manifestos com o habitat.

**Ferramentas:**
- `tools/world_authoring/user_sprites.py`;
- `tools/world_authoring/generate_world.py`: recusa escrever por cima do mapa expandido;
- `tools/world_authoring/benchmark_world.gd`: rota oeste e espera do salto contada à parte.

**Testes:** `tests/world_tests.gd` (fixture da 0.9.0) e `tests/run_world_tests.sh`.

**Projeto:** `project.godot`, só `config/version="0.10.0"`. O nome e a pasta de save não mudaram.

**Documentos:** `CHANGELOG.md` e `README.md` (entrada da 0.10.0 no topo; o texto antigo continua).

## 14. Resultados dos testes (teste K)

### 14.1 Separação pedida

| Tipo | Foi feito? | Como |
|---|---|---|
| **Godot sem janela (headless)** | **sim** | Godot 4.3 oficial, Linux, `--headless`: a bateria inteira, o validador e o medidor |
| **Testes automáticos** | **sim** | `tests/run_world_tests.sh`: 22 fases, cada uma num processo novo (fechar e abrir o jogo é de verdade), com a pasta de saves de teste separada |
| **Capturas no jogo** | sim | `tools/world_authoring/capture_world.gd`, com desenho OpenGL por software (xvfb): 15 imagens em `docs/010_capturas/` |
| **Editor da Godot** | **não** | O editor não foi aberto (não há tela aqui). A importação foi feita com `--import`, a mesma etapa de importação do editor |
| **Exportação** | **não** (APK) / sim (pacote do projeto) | Nenhum APK foi exportado (não há modelos de exportação aqui). O pacote zip do projeto foi conferido do zero (seção 14.5): 537 ok, 0 falhas. |
| **Aparelho Android** | **não** | Nenhum teste num aparelho real. Nada deste relatório foi conferido num celular |

### 14.2 Bateria automática

Comando: `GODOT=<godot> bash tests/run_world_tests.sh`. As fases da 0.9.0 continuam rodando sem mudança no que
conferem.

| Fase | Teste | O que confere | Resultado |
|---|---|---|---|
| `fresh` | A–F (0.9.0) | jogo novo: mundo, local do acidente, seus sprites, cortar, minerar, descarregar, cavernas, construção, martelo, porta, fabricação, equipar, slimes | 115 ok, 0 falhas |
| `restart` | E (0.9.0) | fechar e abrir: jogador dentro da caverna, inventário, toco, dano, bancada, piso, porta aberta | 16 ok, 0 falhas |
| `migrate071` | F (0.9.0) | save real da 0.7.1 migrado para v4 | 20 ok, 0 falhas |
| `migrate071b` | F (0.9.0) | segunda abertura do save da 0.7.1 | 8 ok, 0 falhas |
| `migrate080` | F (0.9.0) | save real da 0.8.0 migrado para v4 (jogador na caverna) | 24 ok, 0 falhas |
| `migrate080b` | F (0.9.0) | segunda abertura do save da 0.8.0 | 12 ok, 0 falhas |
| `rooms_setup` | F (0.9.0) | 3 casas longe uma da outra | 3 ok, 0 falhas |
| `rooms_check` | F (0.9.0) | telhados das 3 casas depois de reabrir | 8 ok, 0 falhas |
| `map010` | A B C D | mapa antigo preservado, expansão, bosque, rio dourado | 84 ok, 0 falhas |
| `habitat` | E F | habitats no mapa inteiro, densidades, espaçamento, auditoria das 54 árvores | 20 ok, 0 falhas |
| `durability` | F | árvore pequena, média, grande e gigante golpe a golpe | 48 ok, 0 falhas |
| `durability_b` | F | tocos e madeira depois de reabrir | 6 ok, 0 falhas |
| `plane010` | G | avião com as suas peças | 18 ok, 0 falhas |
| `caves010` | H | entradas e saídas das 3 cavernas, ida e volta, nada mudou dentro | 58 ok, 0 falhas |
| `caves010_b` | H | reabrir dentro da caverna grande | 4 ok, 0 falhas |
| `records` | I | "o registro manda" | 8 ok, 0 falhas |
| `records_b` | J | "o registro manda" depois de reabrir | 7 ok, 0 falhas |
| `persist010` | I J | cortar, minerar, construir, caverna, descarregar e voltar na área nova | 21 ok, 0 falhas |
| `persist010_b` | I J | reabrir: tudo igual na área nova | 13 ok, 0 falhas |
| `play010` | J | livro de receitas (2x2 e 3x3), combate, slimes, save do personagem | 22 ok, 0 falhas |
| `restart (save da 0.9.0)` | J | save REAL da 0.9.0 (fixture) aberto pela 0.10.0: sem migração, tudo no lugar | 16 ok, 0 falhas |
| `compat090` | J | save real da 0.9.0 aberto, gravado de novo, continua v4 | 6 ok, 0 falhas |
| **Total** | | | **537 ok, 0 falhas** |

**Validador do mundo** (`tools/world_authoring/validate_world.gd`): **0 problemas**.
- **Superfície:** 50 695 árvores, 10 317 pedras e 33 664 decorações.
- **Cavernas:** alcançáveis a pé 446, 1115 e 2792 tiles; 11, 28 e 76 pedras; as 6 passagens funcionam nos dois
  sentidos.

### 14.3 O que cada teste conferiu

- **A — mapa da 0.9.0 preservado:**
  - mesmo `map_id`, semente 9090 e deslocamento;
  - início no mesmo tile;
  - pixels da área antiga das 3 imagens idênticos (sha256);
  - os 32 marcadores e as 12 regiões da 0.9.0 iguais;
  - plano de objetos e decoração dos 4096 chunks antigos idêntico;
  - nenhum bloco repetido nos arquivos de mapa.
- **B — expansão:**
  - 1280 × 1024;
  - toda cor de terreno e de bioma conhecida;
  - emenda sem degrau;
  - faixa nova alcançável a pé;
  - os 7 marcadores novos alcançáveis;
  - no jogo, chunks de x negativo carregam e pintam o chão;
  - chaves de save com x negativo (`r_-1_12`, `r_-4_20`, `r_-5_18`, `r_-8_20`).
- **C — bosque:**
  - grama rosa com as 16 combinações de cantos e 6 variações;
  - estrada que é estrada (nada nasce nela), em rede ligada, com cruzamentos;
  - as 4 espécies novas nascem só no bosque;
  - decoração em atlas próprio, sem física;
  - pedra rosa minerável no jogo.
- **D — rio dourado:**
  - funda bloqueia, rasa passa, 4 quadros;
  - arquivos azuis intocados;
  - margens certas e foz;
  - atravessa o bosque de norte a sul;
  - 11 larguras;
  - 4 vaus atravessáveis a pé;
  - no jogo, a funda tem colisão e o vau não.
- **E — habitats:** 0 combinações inválidas em 61 012 posições, as 10 regras, espaçamento das grandes e gigantes,
  plano determinístico.
- **F — resistência:**
  - pequena, média, grande e gigante cortadas golpe a golpe: 2, 3, 5 e 8 golpes, com 2, 3, 5 e 8 madeiras entregues
    uma vez;
  - o desenho muda com o dano;
  - toco sem coleta, que continua toco ao descarregar e ao reabrir;
  - 54 árvores auditadas.
- **G — avião:** item 10.
- **H — cavernas:** item 11. Também reabre o jogo dentro da caverna grande.
- **I — persistência na área nova (x negativo):**
  - corta uma árvore rosa pequena (2 golpes, +2 madeiras) e fere outra;
  - minera uma pedra rosa (4 golpes);
  - fere uma pedra dentro da gruta;
  - vai 200 tiles para longe (o bosque descarrega), volta e confere tudo;
  - grava;
  - em outro processo, reabre o jogo no mesmo lugar e confere toco, dano, pedra e a pedra da gruta;
  - "o registro manda": um registro de outra espécie troca a espécie do plano e mantém o dano; um toco que o plano
    não gera mais volta; construção em cima de objeto planejado tira o objeto.
- **J — sistemas do jogo e saves:**
  - **inventário:** itens iguais ao reabrir, sem duplicar nem perder;
  - **equipamentos e ferramentas:** espada, machado, picareta e martelo; o machado não serve para pedra;
  - **criação:** tábuas na bancada colocada no bosque;
  - **livro de receitas, pela interface de verdade (HUD):**
    - aberto pelo inventário (2x2): mostra as tábuas e não mostra os gravetos, que são só da bancada; CRIAR fabrica e
      gasta a madeira; fechar volta ao inventário;
    - aberto pela bancada (3x3): mostra e fabrica os gravetos;
    - fechar tudo destrava o personagem;
  - **bancadas, construção, portas e telhados:**
    - bancada, piso e porta em x negativo, prontos a marteladas;
    - a porta abre e continua aberta ao reabrir;
    - uma casa no bosque vira cômodo: o telhado fica transparente com o jogador dentro e volta ao normal fora;
  - **combate e slimes**, contra um slime do mapa:
    - o slime percebe o jogador e ataca (vida 100 → 96, também no HUD);
    - a espada aumenta o dano (6–10 → 8–12);
    - o golpe tira vida dentro do dano da espada;
    - o slime morre em 3 golpes;
    - XP e gel entregues uma vez só;
    - o slime volta depois de um tempo com a vida cheia;
  - **save do personagem e do mundo:**
    - XP, nível, gel, gravetos e espada equipada gravados;
    - o save do mundo continua versão 4.
- **J — save real da 0.9.0** (`tests/fixtures/save_090/`, gravado pelo código da 0.9.0, commit `8c948f8`):
  - a fase `restart` abre o save sem migração, dentro da caverna média, com inventário, toco, estruturas e porta;
  - a fase `compat090` confere:
    - versão 4 e nenhuma migração;
    - as regiões no mesmo lugar e com o mesmo nome;
    - o toco da 0.9.0 continua toco;
    - gravado de novo pela 0.10.0, continua versão 4 e com o mesmo `world_id`;
    - `save_game.json` com os mesmos campos da 0.9.0.

### 14.4 Save: por que não existe v5

O pedido (item 12) era mudar o save só se fosse necessário, e não foi:
- as chaves das regiões usam as coordenadas do mapa, que não mudaram;
- as regiões novas só ganham índices negativos;
- as espécies que mudaram de lugar pelo habitat são resolvidas na leitura ("o registro manda"): o que você mexeu
  continua como você deixou, sem reescrever o arquivo;
- `save_game.json` (o personagem) não foi tocado.

**Não foi testado:** abrir na 0.9.0 um save que já passou pela 0.10.0 (voltar de versão).

### 14.5 Pacote zip conferido do zero

- O `Projeto_Medieval_Prototipo_010.zip` foi feito com `git archive` a partir do commit da etapa 10 (`5e736a3`). Ele
  foi extraído numa pasta nova, sem a pasta `.godot`, e importado pela Godot com `--import`.
- Na **primeira** importação aparecem os 7 erros já conhecidos desde a 0.7.1 e a 0.8.0: o tema `pixel_theme.tres` é
  lido antes de a fonte `pixel_font.fnt` ser importada. Na **segunda** importação há **0 erros**.
- A bateria inteira rodou **dentro da pasta extraída**: 22 fases, **537 ok, 0 falhas**, o mesmo resultado da cópia de
  trabalho, sem nenhum `SCRIPT ERROR`.
- O zip entregue é feito do commit seguinte. Ele só muda este parágrafo do relatório; o código e os dados são os
  mesmos que foram conferidos.

### 14.6 Roteiro para o aparelho Android (não feito aqui)

1. **Desempenho:**
   - ligar o painel de depuração (três dedos) e andar e correr do avião até o Istmo do Oeste e pelo Bosque das
     Cerejeiras, cruzando os vaus;
   - olhar as linhas "chunks", "montagem" e FPS;
   - no computador, o pior quadro foi 3,9 ms andando e 6,7 ms correndo (rota oeste); com o aparelho imitado 4× mais
     lento, de 9 a 21 ms (item 17).
2. **Memória:** no computador foram ~238–248 MB sem janela, sem contar as texturas da placa de vídeo. Conferir se o
   jogo não fecha em aparelhos com pouca memória.
3. **Primeira abertura:** a Godot importa as imagens novas (70 peças do avião, as 4 das cavernas e as do bosque), o que
   pode demorar. Depois, medir o tempo até a tela aparecer.
4. **Seu save de verdade:**
   - abrir a 0.10.0 sobre o save da 0.9.0 do aparelho;
   - conferir inventário, nível, XP, equipamentos, construções e o lugar do jogador;
   - não deve aparecer nenhum aviso de migração.
5. **Pixel art:**
   - ver a grama rosa, as estradas, as árvores rosa, o avião e as bocas das cavernas em telas de densidades diferentes
     (filtro Nearest);
   - conferir que não aparece borda nem halo e que nada fica borrado;
   - olhar com atenção as 4 imagens das cavernas, que foram reduzidas a 1/3.
6. **Toque:** tocar nas bocas das cavernas (a área de toque é a abertura) e nas pedras rosa, e passar entre os
   destroços do avião.
7. **Transparência:** passar atrás da fuselagem, das cerejeiras grandes e das bocas das cavernas.
8. **Água dourada:** a animação, atravessar os 4 vaus e conferir que a água funda bloqueia.
9. **Construção no bosque:** uma casa completa (piso, paredes, porta, telhado), e fechar e abrir o jogo.

## 15. Problemas restantes

1. **Água dourada provisória:** a arte é a da água azul com a paleta trocada. Funciona e anima, mas não é arte sua.
2. **Árvores e pedras rosa com um desenho só:**
   - o dano não muda o desenho (o estado "com corte" usa a árvore inteira);
   - a queda é a da 0.8.0, em que a imagem inteira gira;
   - a árvore rosa grande usa o toco de uma espécie da 0.9.0, do mesmo estilo.
3. **Pinheiro na frente da Caverna da Montanha:** um pinheiro que já existia, ~4 tiles a sudoeste da boca, é
   desenhado na frente de parte da arte da entrada. Não foi movido: mudaria o plano de objetos da área antiga.
4. **Peças recebidas e sem uso:** 4 do avião e 10 da folha rosa, com os motivos em `docs/010_ASSETS_PENDENTES.md`.
5. **7 pedras grandes musgosas ou arredondadas não nascem mais**, pela regra "grande só em ambiente rochoso". Um
   registro salvo delas ainda volta.
6. **Espécies da área antiga mudaram por causa do habitat** (era o pedido). Num save da 0.9.0, o que você já mexeu
   continua como estava ("o registro manda"). O que você não mexeu passa a nascer com a espécie certa para o lugar.
7. **Correção feita na 0.10.0:** `overworld.tres` tinha o bloco da região `r10_1` repetido 6 vezes, por um erro da
   ferramenta de expansão na etapa 3. A Godot lia o arquivo sem erro, mas ele estava errado. A ferramenta e o arquivo
   foram corrigidos, e um teste novo (A) impede blocos repetidos.
8. **Medições:** os piores quadros com o aparelho imitado 4× mais lento variam muito de uma rodada para outra (9,2 a
   18,9 ms na mesma rota). Por isso o documento traz as duas rodadas.
9. **Voltar para a 0.9.0** com um save que passou pela 0.10.0: não testado.
10. **Editor e Android:** não testados (item 14).

## 16. Pendências de arte

Lista completa em **`docs/010_ASSETS_PENDENTES.md`**. Regra seguida: só aparece como integrado o que foi recebido
**e** está sendo usado pelo jogo.

| O quê | Situação |
|---|---|
| Avião (folha 1000057173) | **integrado**: 66 de 70 peças em uso; 4 sem uso, com o motivo |
| Entradas e saídas das cavernas (folha 1000057174) | **integradas**: as 4 imagens em uso |
| Grama rosa, estrada rosa, árvores, pedras e decoração rosa (folha 1000057175) | **integrados**: 28 peças em uso; 10 sem uso, com o motivo |
| Água dourada (funda e rasa: tile, 4 quadros, 14 bordas) | **pendente**: provisória |
| Árvores rosa: "com corte", "sem folhas", "caindo" e toco | **pendente** |
| Pedras rosa: estágios da quebra | **pendente** |
| 4 árvores provisórias da 0.8.0 (`pine`, `snowy_pine`, `tropical_tree`, `dry_tree`) | continuam como na 0.9.0 |
| Terrenos da 0.8.0 | continuam como na 0.9.0 (aguardando os terrenos que você vai enviar) |

## 17. Resultado das medições

Dados brutos e comandos em **`docs/010_MEDICOES.md`**. Os números são do computador de desenvolvimento (Linux, Xeon
2,1 GHz, 4 núcleos, sem janela), **não de um celular**. A 0.9.0 foi medida de novo, no mesmo computador e no mesmo
dia, para comparar.

| Medida (chunk de 16) | 0.9.0 | 0.10.0 |
|---|---|---|
| Imagens do mapa na memória | 7,0 MB | 8,8 MB |
| Memória depois de abrir | 229,3 MB | 238,2 MB |
| Nós na abertura | 1584 | 1739 (avião novo) |
| Primeira abertura | 572 ms | 609 ms |
| Plano de 1 chunk (média) | 1,14 ms | 1,21 ms |
| Andando: pior quadro / quadros > 3 ms | 3,70 ms / 9 | 3,91 ms / 6 |
| Correndo: pior quadro / quadros > 3 ms | 4,25 ms / 26 | 4,39 ms / 28 |
| Buracos visíveis | 0 | 0 |
| Rota oeste (bosque, rio, vaus, istmo): pior quadro andando / correndo | — | 3,60 / 6,74 ms, 0 buracos |
| Rota oeste, aparelho 4× mais lento | — | 11,65 / 15,70 ms, 0 buracos |

**Conclusão, só para este computador:**
- a expansão e o bioma novo custam pouco: +1,8 MB de mapa, ~6 % a mais no plano de cada chunk (o filtro de habitat)
  e +155 nós do avião novo;
- nenhuma rota teve buraco visível, andando ou correndo;
- o chunk de 16 continua sendo a melhor escolha.

**No Android nada disso foi medido.**
