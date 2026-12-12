# 0.10.0 — Expansão do mundo, Bosque das Cerejeiras, rio dourado e sprites definitivos: auditoria e plano

Escrito **antes** de qualquer mudança no código, sobre o commit `8c948f8` (fim da 0.9.0, igual ao `origin`, árvore
limpa). A 0.7.1 (commit `108aca6`), a 0.8.0 (`78a3e71`) e a 0.9.0 (`8c948f8`) continuam no histórico. Nada é feito na
`main`; todo o trabalho fica em `claude/exciting-gates-7vdupq`.

Documentos da 0.9.0 lidos: `docs/090_AUDITORIA_E_PLANO.md`, `docs/090_RELATORIO.md`, `docs/090_ASSETS_PENDENTES.md`,
`docs/090_MEDICOES.md`, `CHANGELOG_090.md`.

## 1. O que a 0.9.0 deixou e que não muda

| Parte | Estado na 0.9.0 | Na 0.10.0 |
|---|---|---|
| Mapa | imagens 1024 × 1024 (terreno RGB, bioma RGB, densidade L) em `data/world/maps/overworld/`, `origin_pixel (0,0)`, `world_offset (0,128)`, `map_seed 9090` | os 1024 × 1024 pixels antigos ficam **idênticos**; a imagem cresce para o oeste (seção 4) |
| Coordenadas | tile global = local + `world_offset` | iguais: nenhum tile antigo muda de coordenada |
| Marcadores e regiões | 32 marcadores (`m_0..m_31`), 12 regiões (`r_0..r_11`) | os mesmos, com os mesmos IDs e posições; os novos entram **depois** |
| Cavernas | 3 mapas em x global 800–1088, y 0–72, com IDs e progresso próprios | interior, tamanhos, IDs e coordenadas iguais; muda só a **arte** da entrada e da saída |
| Avião | marco `crashed_plane` com 7 peças provisórias (`placeholder = true`), área 22 × 12 tiles | mesma posição e mesmo ponto de nascimento; peças trocadas pela arte enviada |
| Save | versão 4 (`world_save.json`) + registros por região (`user://world/demo_world/<mapa>/r_x_y.json`) | v4 mantida se nada obrigar a mudar (seção 9) |
| Sistemas de jogo | jogador, inventário 20, XP, equipamentos, ferramentas, coleta, mineração, receitas, bancadas, construção, portas/janelas/portões, telhados, combate, slimes, chunks, persistência | intocados, exceto onde a geração de objetos depende de habitat |

O gerador `tools/world_authoring/generate_world.py` **não é executado de novo**: ele monta o mapa a partir de números
aleatórios e outra versão do numpy poderia mudar pixels. A expansão é feita por uma ferramenta nova que **lê as
imagens já gravadas** e só acrescenta colunas.

## 2. As três imagens novas

| Arquivo enviado | Tamanho | Conteúdo |
|---|---|---|
| Destroços de Avião em Pixel Art(1).png | 1437 × 1095, RGBA | ilustração de referência do avião montado + peças separadas |
| Entradas e Saídas de Cavernas em Pixel Art.png | 1448 × 1086, RGBA | 4 entradas: rocha escura, rocha iluminada, raízes escura, raízes iluminada |
| Conjunto de Tiles de Estrada em Grama Rosa.png | 1672 × 941, RGBA | grama rosa, peças de estrada, árvores, arbusto, tufos, flores, pedras |

### 2.1 Transparência (medida pixel a pixel)

- Os pixels visíveis têm alfa **248 a 252**, nunca 255: o fundo é transparente de verdade.
- As franjas vermelhas, magenta e amarelas que aparecem ao abrir as folhas ficam em pixels de alfa **1 ou 2**:
  são invisíveis no jogo, mas apareceriam como halo com filtro ou escala. Mesmo tratamento da 0.9.0: **alfa binário**,
  com alfa ≥ 128 opaco e o resto transparente. A cor dos pixels que ficam não muda.
- A folha das cavernas tem 322 pixels vermelhos de verdade (alfa 192 a 255): são os **cogumelos** e ficam.

### 2.2 Grade de pixels

As folhas **não têm grade de pixel**. Medido nas três:

- as sequências horizontais de cor igual têm ~1,0 px;
- só 41 % (avião), 59 % (cavernas) e 55 % (rosa) dos blocos 2 × 2 são de uma cor só.

Por isso qualquer redução muda pixels, e a escala de cada folha foi decidida pelo tamanho no jogo, comparado com o
personagem (~55 px de altura na tela de 640 × 360):

| Folha | Tamanho do desenho | Decisão | Por quê |
|---|---|---|---|
| Avião | referência montada ≈ 660 × 430 px | **escala nativa** | cabe na área do acidente da 0.9.0 (22 × 12 tiles = 704 × 384 px); a fuselagem fica com ~2 alturas do personagem |
| Cavernas | cada entrada ≈ 710 × 520 px | **1/2** | nativa é maior que a tela; com 1/2 (~355 × 265, ≈ 11 × 8 tiles) a abertura tem ~2 alturas do personagem |
| Rosa | peças de estrada ≈ 215 px; árvore grande ≈ 330 × 390 | **1/2** | nativa, a estrada teria 4,4 tiles de largura e a árvore seria mais alta que a tela; com 1/2 a estrada fica com ~2,2 tiles, o contorno felpudo com ~18 px (cabe na célula de 32 px do terreno) e a árvore grande com ~165 × 195, como as gigantes da 0.9.0 (158–199) |

**Método da redução 1/2 (medoide):** para cada bloco 2 × 2, a cor final é a do pixel opaco do bloco mais próximo da
média dos pixels opacos. O alfa fica opaco se 2 ou mais pixels do bloco forem opacos. Assim nenhuma cor é inventada,
não há filtro e as bordas ficam nítidas.

Os três métodos (vizinho mais próximo, média de 2 × 2 e medoide) foram comparados lado a lado nas cavernas e na folha
rosa, e o medoide manteve melhor os contornos de 1 px. Os originais ficam guardados sem mudança, em pastas `source/`.

### 2.3 O que tem em cada folha

**Avião (componentes separados, sem grade):**

- a ilustração montada, que serve só de **referência de composição** e não é colocada no jogo;
- 6 segmentos de fuselagem: nariz e cabine, seção aberta, seção com trepadeiras, seção partida, corte do interior
  com poltronas, cauda;
- asas (esquerda com furo e trepadeiras, pedaço partido, direita com trepadeiras), 2 fragmentos pequenos de asa,
  2 chapas de asa e 2 estabilizadores;
- 4 motores (inteiro, danificado com fios, partido, fragmentos);
- poltronas (simples, dupla, tripla), uma almofada caída, um palete, uma mala sobre palete e um caixote pequeno;
- 2 fileiras de destroços (chapas, tábuas, entulho, fios, cano, parafusos, pedras, tufo de grama);
- 5 manchas de impacto no chão, de ~400 × 170 até ~110 × 50.

**Cavernas:** 4 desenhos.
- Entrada de rocha escura: lado de fora, montanha.
- Entrada de rocha iluminada: lado de dentro, a saída.
- Entrada de raízes escura: lado de fora, floresta.
- Entrada de raízes iluminada: lado de dentro.

**Rosa:**
- 2 peças inteiras de grama rosa com flores.
- Peças de estrada de terra com borda rosa:
  - ilha/canto, reta horizontal, reta vertical;
  - curvas, 2 cruzamentos, entroncamentos em T;
  - peça com 4 tufos de canto.
- Árvore rosa grande, árvore rosa pequena, arbusto rosa.
- 3 tufos rosa, um maço de flores, flores com caule.
- Grupo de rochas A (2 pedras + samambaia), 3 pedrinhas, rocha B (pedra grande com musgo rosa).

Toda peça de estrada tem contorno felpudo nos 4 lados: as peças são "adesivos", não tiles contínuos. Isso decide como
viram terreno (seção 5).

## 3. Árvores e pedras: auditoria de habitat, tamanho e recompensa

### 3.1 Como a geração escolhe hoje

`object_scatter.gd` sorteia a espécie pela lista do bioma (`tree_species` / `tree_weights`) e só depois confere o
espaçamento. O terreno só é conferido pela lista do **bioma** (`tree_terrains`), nunca pela **espécie**. Resultado,
medido nos `.tres`:

| Problema | Exemplo encontrado |
|---|---|
| Pinheiro nevado em grama | `pinheiro_nevado_alto` e `snowy_pine` no Pinheiral, que é 78 % `dark_grass` e só 12 % neve |
| Árvores de outono no pinheiral | `betula_outono`, `betula_dourada`, `carvalho_outono`, `bordo_vermelho`, `betula_outono_grande` no Pinheiral |
| Tropicais fora dos trópicos | `arvore_da_selva` e `arvore_da_selva_pequena` na Floresta Densa |
| Secas na planície | `baoba` e `acacia` nas Planícies |
| Pinheiro fora do pinheiral | `pine` na Floresta Densa e nas Terras Altas Rochosas |
| Cerejeira solta | `cerejeira` na Floresta Temperada e nas Planícies |
| Colorida fora do bosque | `arvore_carmesim` e `arvore_retorcida` na Floresta Densa |

Terreno de cada bioma no mapa atual (percentual de tiles):

| Bioma | Terreno |
|---|---|
| dense_forest | dark_grass 86 %, grass 7 % |
| tropical_forest | grass 53 %, dark_grass 31 %, água 13 %, areia 3 % |
| pine_forest | dark_grass 78 %, snow 12 %, grass 7 % |
| temperate_forest | grass 69 %, dark_grass 24 % |
| mountains | stone_ground 64 %, rock_wall 22 %, snow 4 %, grass 3 % |
| rocky_highlands | stone_ground 62 %, grass 28 %, dirt 7 % |
| colorful_grove | dark_grass 84 %, grass 16 % (5278 tiles) |
| plains | grass 90 % |
| dry | dry_dirt 59 %, sand 15 %, stone_ground 7 % |
| cold | snow 68 %, água 27 %, stone_ground 6 % |

### 3.2 Plano: habitat por espécie

Campos novos em `ResourceNodeData` (`scripts/data/resource_node_data.gd`):

- `allowed_biome_ids: PackedStringArray`: biomas onde a espécie pode nascer.
- `allowed_terrain_ids: PackedStringArray`: terrenos onde ela pode nascer.
- `habitat_weight: float`: peso da espécie, multiplicado pelo peso do bioma.
- `size_class` já existe.

`object_scatter.gd` passa a **filtrar antes de sortear**. Em `make_tables` monta, para cada par (bioma, terreno), a
lista das espécies válidas com seus pesos. No tile, sorteia só entre elas; se a lista estiver vazia, **não nasce
árvore** (nem pedra).

A matriz fica num lugar só, em `tools/world_authoring/user_sprites.py`, que hoje guarda os pesos por bioma. Uma
ferramenta aplica a matriz aos `.tres` das espécies e às listas dos biomas, para que os dois lados nunca discordem.
O teste E confere a matriz em milhares de posições.

Matriz proposta (árvores):

| Grupo | Espécies | Biomas | Terrenos |
|---|---|---|---|
| Temperadas verdes | carvalho_verde, carvalho, carvalho_grande, carvalho_ancestral, betula, carvalho_oliva, oak_tree (3 variantes) | temperate_forest, dense_forest (as grandes), plains (poucas) | grass, dark_grass |
| Salgueiros | salgueiro, salgueiro_pequeno, salgueiro_claro, salgueiro_grande | temperate_forest, plains | grass, dark_grass |
| Pomar | laranjeira, laranjeira_pequena | plains, tropical_forest | grass |
| Outono | betula_outono, betula_outono_grande, betula_dourada, carvalho_outono, bordo_vermelho, bordo_vermelho_pequeno | colorful_grove (único bioma coerente que já existe; nenhum bioma de outono novo é inventado) | grass, dark_grass |
| Pinheiros | pinheiro_alto, pine | **só** pine_forest | dark_grass, grass |
| Abetos | abeto, abeto_grande | pine_forest, mountains | grass, dark_grass, stone_ground |
| Cipreste | cipreste | mountains, rocky_highlands | grass, stone_ground |
| Coníferas nevadas | pinheiro_nevado, pinheiro_nevado_alto, snowy_pine | cold, pine_forest, mountains | **só snow** |
| Gelo | arvore_de_gelo | cold | snow |
| Coloridas | arvore_azul, arvore_turquesa, arvore_roxa, arvore_carmesim, glicinia, glicinia_lilas, glicinia_escura | colorful_grove (glicinia e glicinia_lilas também no bosque rosa, peso baixo) | grass, dark_grass (e pink_grass para as glicínias) |
| Floridas | cerejeira, cerejeira_pequena, macieira_florida, árvores rosa novas | pink_blossom_grove | pink_grass |
| Ipê | ipe_amarelo | colorful_grove, dry | grass, dark_grass, dry_dirt |
| Tropicais | coqueiro, palmeira, arvore_da_selva, arvore_da_selva_pequena, tropical_tree | tropical_forest | grass, dark_grass (coqueiro e palmeira também sand) |
| Secas | baoba, baoba_pequeno, acacia, oliveira, arvore_retorcida, dry_tree | dry (oliveira, retorcida e dry_tree também rocky_highlands) | dry_dirt, sand, stone_ground, grass (nas terras altas) |

Pedras, por família:

| Família | Espécies | Biomas | Terrenos |
|---|---|---|---|
| Desérticas | calcario, rocha_vermelha, arenito, rocha_marrom | dry, rocky_highlands | dry_dirt, sand, stone_ground, dirt |
| Nevadas | quartzo, rocha_nevada | cold, mountains | snow, stone_ground |
| Vulcânica | rocha_vulcanica | mountains, rocky_highlands | stone_ground |
| Musgosas | rocha_musgosa_clara, rocha_musgosa_alta, rocha_redonda_musgosa, rocha_blocos_musgo, rocha_musgosa_redonda, rocha_placas_musgo, pedra_musgosa_alta, pedra_placas_musgo, pedra_musgosa, pedra_musgosa_redonda, pedra_musgosa_baixa, rocha_em_blocos | florestas | grass, dark_grass |
| Cinzentas | as demais | mountains, rocky_highlands (as pequenas também plains) | stone_ground, grass, dirt |
| Rosa (novas) | grupo A e rocha B da folha rosa | pink_blossom_grove | pink_grass |

As variantes `_grande` ficam só nos biomas rochosos, mais cold para as nevadas e dry para as desérticas. As pedras
antigas das cavernas (`small_rock`, `boulder`, `stone_deposit`) não mudam.

### 3.3 Tamanho, resistência e recompensa

Referência pedida (resistência / madeira):

| Classe | Resistência | Madeira |
|---|---|---|
| Pequena | 2 | 2 |
| Média | 3 | 3 |
| Grande | 5 | 5 |
| Gigante | 8 | 8 |

Medido nos `.tres` atuais:

| Árvores | Altura visível | Valor atual | Coerente? |
|---|---|---|---|
| folha de 24 espécies | 86–112 px | média (3 / 3) | sim |
| folha de 16 espécies | 105–142 px | grande (5 / 5) | sim |
| 4 gigantes + carvalho ancestral | 158–199 px | gigante (8 / 8) | sim |
| `oak_tree`, `oak_tree_map_a/b` (carvalhos originais) | ~58–66 px (do tamanho do personagem) | média (3 / 3, `oak_loot`) | **não**: são pequenas |
| `pine`, `snowy_pine`, `tropical_tree` (provisórias) | ~58 px | média (3 / 3) | **não**: são pequenas |
| `dry_tree` (provisória) | ~58 px | pequena (2 / 2) | sim |

Plano: as árvores antigas de ~60 px passam a pequenas (2 / 2, loot `wood_2`). Os 5 estados (inteira, cortada, sem
copa, caindo, toco) ficam; o toco continua sem coleta.

Um save com uma dessas árvores machucada (por exemplo com 3 de vida, gravada antes) é limitado à nova vida máxima,
como já faz `apply_saved_state`. Isso fica documentado.

## 4. Expansão do mundo: para o oeste

A terra encosta na borda do mapa nos 4 lados. A distância mínima até o mar é 0:

| Borda | Onde há terra | O que tem |
|---|---|---|
| Norte | x ≈ 146–320 e 576–640 | |
| Sul | x ≈ 177–640 | |
| Leste | y ≈ 562–700 | |
| **Oeste** | **y ≈ 210–300** | neve e `dark_grass` do Pinheiral, ao lado da "Floresta do Oeste" |

Na borda oeste, de y 300 a 330 há areia e água rasa; a partir de y 330 é mar (bioma temperado). Entre y 590 e 720 o
mar é estreito, de 2 a 8 tiles.

**Decisão: expandir 256 colunas para o oeste.** É o lado mais perto do início: o bosque fica a ~280 tiles do avião,
enquanto o leste ficaria a ~800. Ele também encosta numa floresta temperada/pinheiral, uma vizinhança natural para
um bosque florido.

- As imagens passam a **1280 × 1024** e `origin_pixel` passa a **(256, 0)**. Os pixels antigos são colados em
  x = 256 e ficam idênticos (teste A compara pixel a pixel).
- A área nova vai do x local −256 a −1, que também é o x global −256 a −1. Nenhuma coordenada antiga muda. As
  cavernas (y global 0–72) não encostam.
- Coordenadas negativas foram conferidas:
  - a chave da região do save usa `floori`;
  - os chunks usam `floori`;
  - `hash4` mascara para 32 bits sem sinal, então o sorteio é igual para x negativo;
  - a navegação (`AStarGrid2D.region`) aceita origem negativa.
  - A conferir na implementação: o ID `overworld:t_-5_300` e o minimapa de depuração.
- **Ligação:** onde a borda antiga é terra (y ≈ 205–300), a terra nova continua dela, **sem mudar nenhum tile
  antigo**. Onde a borda antiga é mar, a costa nova continua o mar. Se algum tile antigo tiver de mudar para fechar
  uma falha, ele é listado no relatório.
- **Bosque das Cerejeiras** (`pink_blossom_grove`): região de ~240 × 420 tiles, na faixa nova junto à ligação.
  O resto da faixa nova fica com biomas que já existem (costa, floresta temperada, pinheiral), para a transição não
  ficar brusca.

## 5. Terrenos novos (dentro do pintor da 0.9.0, sem segundo autotile)

O pintor é de grade dupla (CORNER16). A prioridade decide quem é desenhado por cima, e cada prioridade é única. Hoje
vão de 0 (`deep_water`) a 12 (`cave_wall`).

| Terreno | Modo | Prioridade | Imagens |
|---|---|---|---|
| `pink_grass` | CORNER16 | **13** (por cima de tudo) | tiles cheios: recortes 32 × 32 do miolo das peças rosa; bordas (máscaras 1–14): recortadas das peças de estrada em 1/2 |
| `pink_dirt_path` | CORNER16 | **−3** (por baixo de tudo, só tiles cheios) | terra das peças de estrada em 1/2 |
| `golden_deep_water` | CORNER16 | **−2** | cópia das 4 imagens de `deep_water` com a paleta trocada para dourado, em arquivo novo |
| `golden_shallow_water` | CORNER16 | **−1** | cópia de `shallow_water` (bordas e 4 quadros) com a paleta dourada, em arquivo novo |

Como as bordas da grama rosa são montadas a partir das peças de estrada:

| Máscaras | Peça de origem |
|---|---|
| 3, 12, 5, 10 | retas |
| 1, 2, 4, 8 | cruzamento e peça de 4 tufos |
| 7, 11, 13, 14 | curvas |
| 6, 9 | montadas a partir de quadrantes de canto único |

O marrom da terra vira transparente: a terra é desenhada pelo `pink_dirt_path`, ou por quem estiver embaixo. O lado
de fora é completado com o miolo rosa, para não ficar falha transparente.

As estradas rosa são terreno `pink_dirt_path`, com 2 a 3 tiles de largura e retas, curvas, entradas, cruzamentos e
ramificações. Um campo novo `is_road` em `TerrainDefinition` faz o espalhamento tratar a estrada rosa como estrada:
nenhum objeto em cima e uma margem dos lados.

A água dourada usa a mesma arquitetura da azul:
- `water_depth` 2 para a funda (bloqueia) e 1 para a rasa (passável, os vaus);
- os mesmos 4 quadros com `frame_offset`;
- `blocks_movement` igual.

Os arquivos da água azul não mudam. A ferramenta de expansão garante duas regras de vizinhança (o teste D confere):
- a água dourada só encosta na água azul rasa, na foz;
- a estrada rosa só encosta na água dourada rasa.

A grama verde dos outros biomas não muda.

**Decoração do bosque.** As pedrinhas, os tufos e as flores vão para um atlas novo
`assets/world/user_biomes/pink_blossom/`. O arbusto entra como tile de várias células. Cada bioma pode ter o próprio
atlas de decoração: um campo novo no bioma diz o atlas, e o `TerrainTileset` cria uma fonte para cada um. Decoração
continua sem colisão e sem nó.

**Árvores e pedras do bosque:**
- A árvore rosa grande é **diferente** da `cerejeira` da 0.9.0: copa de outro desenho e outro tronco, comparados lado
  a lado. Entra como espécie nova, gigante.
- A árvore rosa pequena entra como pequena.
- Cada uma tem um desenho só. Por isso usam a queda da 0.8.0 (a imagem inteira gira) e, como toco, o toco da
  `cerejeira`, que é do mesmo estilo. Isso fica documentado como pendente.
- O grupo de rochas A e a rocha B viram **pedras mineráveis** (picareta, pedra comum, nenhum material novo). As
  pedrinhas são o estado esgotado.

## 6. Avião

A arte enviada substitui o marco provisório inteiro, e `placeholder` passa a `false`.

**Recorte:**
- os componentes são achados pela transparência, sem grade fixa, com alfa binário;
- peças pequenas (parafusos, fios) não são apagadas;
- as bordas coloridas são examinadas antes de qualquer remoção;
- cada peça guarda o retângulo de onde veio na folha;
- o original fica em `assets/world/user_aircraft/source/` e as peças em `assets/world/user_aircraft/parts/`.

**Montagem:**
- em escala nativa, seguindo a ilustração como referência (ela própria não entra no jogo);
- fuselagem partida em segmentos, asas danificadas, cauda, motores, poltronas, destroços e manchas de impacto;
- tudo dentro da clareira de densidade 0 da 0.9.0, ~21 × 15 tiles em volta do tile local (250, 468);
- o ponto de nascimento (247, 473) fica livre;
- cada peça tem a própria colisão (retângulos que seguem o desenho), e as partes abertas deixam o jogador entrar;
- manchas de impacto e pedacinhos no chão são `flat`, sem colisão, desenhados no chão;
- as imagens provisórias e o gerador delas saem do projeto (continuam no histórico) depois de conferidas as
  referências;
- os testes da 0.9.0 que contavam 7 peças provisórias passam a conferir as peças novas.

## 7. Cavernas

| Entrada | Bioma em volta | Arte |
|---|---|---|
| Gruta do Bosque, local (322, 409) | dense_forest, `dark_grass` | **raízes**: escura fora, iluminada na saída de dentro |
| Caverna da Montanha, local (842, 402) | mountains, `stone_ground` e neve | **rocha** |
| Cavernas Profundas, local (412, 168) | mountains | **rocha** (nenhum estilo inventado) |

Cada entrada fica na base de um morro de `rock_wall` com ~17 tiles de largura e ~10 de altura. Cada saída fica na
parede de baixo da sala, com ~12 fileiras de chão acima.

**Plano:**
- o marcador de entrada e o de saída ganham um `landmark` visual (o mundo já monta um marco para qualquer marcador
  que tenha um);
- o `WorldLink` esconde a imagem provisória quando há marco, e a área de toque passa a ser a abertura;
- as massas de rocha dos lados ganham colisão;
- objetos não nascem embaixo da arte. Algumas árvores antigas junto às entradas deixam de nascer, e isso fica listado
  no relatório.

Interior, tamanhos, coordenadas, IDs e progresso salvo das cavernas não mudam.

## 8. Chunks

O bosque, a estrada, o rio, as árvores, as pedras e a decoração usam o sistema de chunks atual: mesmo tamanho
(16 tiles), mesma fila de construção e mesma persistência por região. O teste B percorre a borda de ligação e o
teste D percorre o rio de ponta a ponta, chunk a chunk, procurando buracos, emendas e cortes.

## 9. Save: precisa de v5?

O registro de cada recurso já guarda a espécie (`resource_id`, em `to_record()`). Quando a espécie do mapa muda,
`register_node` hoje **ignora** o registro, com o aviso "Registro ignorado": o estado não vai para a espécie errada,
mas uma árvore cortada ou um toco somem e outra árvore nasce no lugar.

Como os habitats mudam as espécies em muitas posições, isso passaria a acontecer com saves reais. Plano "o registro
manda":

- ao montar um chunk, os registros salvos daquela região valem mais que a geração;
- espécie diferente: nasce a **espécie salva** (um índice de todas as espécies por `resource_id`), com o estado salvo;
- objeto que não nasceria mais: nasce do registro, com a posição tirada do ID e o mesmo deslocamento do sorteio;
- objeto gerado na mesma célula 2 × 2 de um registro: sai;
- objeto gerado embaixo de construção do jogador: não nasce;
- `_start_location`: se o tile salvo estiver bloqueado, procura o tile livre mais próximo antes de voltar ao início.

Com isso, **nenhuma migração de dados é necessária**:
- as chaves das regiões usam coordenadas locais, que não mudam;
- `world_offset` não muda;
- `origin_pixel` só muda a leitura da imagem.

A versão do save continua 4, e a migração da 0.9.0 não roda de novo. Isso é conferido nos testes I e J.
`save_game.json` não é tocado.

## 10. Android

Tudo é medido de novo no fim: objetos por chunk, tempo de montagem, memória, texturas, carga e descarga, e passagem
pelas regiões. Nenhum número antigo é reaproveitado.

- Decoração continua sem corpo físico.
- Árvores grandes e peças do avião usam retângulos de colisão.
- O rio anima pelo próprio TileSet (sem `_process`).

Teste em aparelho Android **não** foi feito e não será declarado.

## 11. Testes previstos

| Teste | O que confere |
|---|---|
| A | o retângulo antigo das 3 imagens é idêntico pixel a pixel; marcadores, regiões, avião, cavernas, rios e lagos iguais |
| B | mundo maior, terra ligada, área nova alcançável a pé, sem buracos |
| C | terreno rosa, estradas e cruzamentos, vegetação, árvores, pedras, decoração |
| D | rio dourado: cor dourada (não azul), animação, margens, curvas, continuidade entre chunks, colisão, vaus, rios antigos iguais |
| E | habitats: milhares de posições determinísticas, zero combinações inválidas |
| F | resistência e recompensa de árvores pequena, média, grande e gigante, estágios, queda, toco, persistência |
| G | avião: peças integradas, sem provisório, colisões, ordem de desenho, nascimento seguro |
| H | cavernas: arte de raízes e de rocha, entrada, saída, volta e progresso salvo |
| I | persistência: cortar, minerar, construir, caverna, descarregar, voltar, fechar e abrir |
| J | compatibilidade com saves da 0.9.0 |

Os 206 testes da 0.9.0 continuam rodando. O relatório separa o que foi medido:
- no Godot sem janela;
- no editor;
- por teste automático;
- na exportação.

Nada de teste em aparelho Android, que não foi feito.

## 12. Etapas e commits

1. Auditoria (este documento).
2. Habitats e auditoria de resistência (testes E e F).
3. Bosque das Cerejeiras: terrenos, decoração, espécies.
4. Expansão do mapa.
5. Rio dourado.
6. Avião.
7. Cavernas.
8. Persistência ("o registro manda"), compatibilidade.
9. Testes A–K e medições.
10. Relatório, versão 0.10.0, pacote zip conferido do zero, envio.

Um commit por etapa, sempre na branch `claude/exciting-gates-7vdupq`.
