# 0.10.1 — Assets: o que foi recebido, como foi tratado e o que ficou pendente

Todas as imagens do jogo nesta versão saem **das sete imagens enviadas pelo dono do projeto**, por ferramentas
repetíveis em `tools/world_authoring/`. Nenhum desenho novo foi feito à mão. Nenhuma cor nova foi criada. Nenhum filtro
de suavização foi usado. A transparência continua binária (≥ 128 = opaco), como na 0.9.0 e na 0.10.0.

| Ferramenta | Gera |
|---|---|
| `user_states_0101.py` | árvore rosa (5 estados) e pedra rosa (5 estágios): atlas, manifestos, prévias, espécies `.tres` |
| `user_water_0101.py` | as 4 águas animadas: atlas por posição, bordas, manifesto `user_water.json`, prévias, `.tres` dos terrenos |
| `user_shore_0101.py` | margens floridas do rio dourado: atlas, manifesto `golden_shore.json`, prévias, campos `shore_*` da grama rosa |

Rodar de novo qualquer uma delas gera os mesmos arquivos. Os originais nunca são lidos para escrita.

## 1. Originais recebidos

Guardados **sem nenhuma alteração**: arquivos somente leitura, numa pasta `source/` com `.gdignore` (o Godot não os
importa) e um `LEIA-ME.txt`.

| Arquivo | Pasta | Tamanho e formato recebidos | Tabela do pedido | Conteúdo | sha256 (16 primeiros) |
|---|---|---|---|---|---|
| 1000057182.png | `assets/world/user_tree_states/source/` | 2216 × 709, RGB, fundo branco (254,254,254) | 1536 × 491 | árvore rosa, 5 estados | `12e97f1f6216897b` |
| 1000057183.png | `assets/world/user_rock_states/source/` | 2172 × 724, RGBA, alfa com 256 níveis | 2172 × 724 | pedra rosa, 5 estágios | `e72c02f0f793d4b2` |
| 1000057184.png | `assets/world/user_water/source/` | 2172 × 724, RGB, fundo preto | 1536 × 512 | água dourada rasa, 4 quadros | `3e5e04458a87b4af` |
| 1000057185.png | idem | 2172 × 724, RGB, fundo preto | 1536 × 512 | água dourada funda, 4 quadros | `dd0f528316554fa6` |
| 1000057186.png | idem | 1774 × 887, RGB, fundo (253,253,253) com xadrez claro | 1536 × 768 | margens floridas, 10 peças | `2ef1ae277728a960` |
| 1000057187.png | idem | 2172 × 724, RGB, fundo preto | 1536 × 512 | água azul funda, 4 quadros | `6a4b58df247e2ebd` |
| 1000057188.png | idem | 2172 × 724, RGBA, fundo transparente com brilho ciano | 2172 × 724 | água azul rasa, 4 quadros | `bf7aa6fb307ef1ee` |

Os sha256 completos estão nos manifestos (`source_sha256`).

**Os tamanhos não batem com a tabela do pedido.** Todas as imagens têm ~1,57 megapixel, então o envio as reescalou. Por
isso cada "pixel da arte" ocupa ~6,2–6,7 px da imagem recebida, com bordas borradas, e nenhuma redução reproduz a
grade original de forma exata. O método abaixo (medoide) não inventa cores. Ele escolhe, em cada bloco, o pixel real que
mais se parece com os outros pixels do bloco.

## 2. Remoção dos fundos

| Imagem | Fundo | Como saiu |
|---|---|---|
| Árvore (1000057182) | branco (254,254,254) | inundação a partir da **borda externa** com tolerância 40: 1.072.777 px. Depois, os **buracos fechados** entre galhos (sem ligação com a borda): saem os grupos de fundo quase puro (tolerância 12) com pelo menos 24 px, crescidos até a tolerância 40. Foram **19 buracos, 6915 px**; o maior tem 2833 px, em (718,216). Os brilhos rosados da copa ficam. |
| Pedra (1000057183) | já transparente | alfa de 256 níveis tornado **binário** (≥ 128). Nenhum pixel opaco encosta na borda da imagem. |
| Águas (1000057184/85/87/88) | preto ou transparente, fora dos quadros | não há fundo a tirar: só o **miolo** de cada quadro é usado (seção 5). |
| Margens (1000057186) | (253,253,253) com xadrez claro | inundação a partir da borda com tolerância 40 (o mesmo procedimento da árvore): 633.576 px. Nenhum buraco fechado. A água desenhada dentro das peças **também não é usada** (seção 6). |

Nos dois casos de inundação, a escolha é por **ligação com a borda**, nunca por "cor parecida com branco". Assim, pétalas
e brilhos claros no meio do desenho não somem.

## 3. Escalas

| Asset | Escala | Por quê |
|---|---|---|
| Árvore Rosa Frondosa | **1/3** por medoide | estado intacto com 151 × 183 px, perto da `arvore_rosa_grande` (178 × 193, gigante) |
| Rocha Rosa Maciça | **1/6** por medoide | estado intacto com 69 × 54 px, igual à `rocha_rosa_florida` (73 × 58, média) |
| Águas | **1/5** por medoide | a rede de linhas da arte se repete a cada ~318 px na horizontal. A 1/5, isso dá ~64 px = 2 tiles e as linhas quase se encontram sozinhas na emenda (seção 5) |
| Margens floridas | **1/5** por medoide | a mesma escala da água: cada peça tem ~64 px (2 tiles) e as flores, ~10–12 px |

O medoide é o de `pixel_tools.reduce_medoid`: cada pixel novo é um pixel real do bloco. Grupos opacos com menos de 6 px
depois da redução seriam sujeira e sairiam; na árvore e na pedra, nenhum saiu (`dropped_small_px` 0).

## 4. Árvore e pedra

### 4.1 Árvore Rosa Frondosa (`arvore_rosa_frondosa`)

- **Atlas:** `assets/world/user_tree_states/arvore_rosa_frondosa.png`, 709 × 187, com os 5 desenhos lado a lado.
- **Moldura comum:** 205 × 184, origem (70, 180), que é a base do tronco. Cada estado é um `AtlasTexture` com margem, então
  a troca de estado não "pula".
- **Separação dos estados:** cada grupo de pixels vai para o estado cuja faixa horizontal da folha contém o centro do
  grupo. As pétalas soltas também seguem essa regra.

| # | Estado | Tamanho (px do jogo) | Retângulo na imagem recebida | Uso no jogo |
|---|---|---|---|---|
| 1 | intacta | 151 × 183 | (15, 69, 453, 549) | vida cheia (8) |
| 2 | primeiro_corte | 138 × 180 | (480, 78, 414, 540) | depois do 1º golpe |
| 3 | muito_danificada | 136 × 173 | (900, 99, 408, 519) | golpes seguintes até o último |
| 4 | caida | 173 × 132 | (1296, 222, 519, 396) | queda: dissolução de 0,22 s do estado 3 para este desenho, que fica 0,7 s no chão (espelhado para o lado oposto ao jogador) |
| 5 | toco | 99 × 55 | (1884, 453, 297, 165) | dissolve-se em 0,4 s no lugar do caído e **fica salvo** |

- **Jogo:** classe gigante, 8 golpes, 8 madeiras (`wood_8`). É a mesma economia da `arvore_rosa_grande`.
- **Pegada do tronco:** [-14, -7, 28, 8].
- A queda **não gira a imagem**, como o pedido pede. As outras árvores mantêm a queda que já tinham
  (`fall_blend_seconds` 0).

### 4.2 Rocha Rosa Maciça (`rocha_rosa_macica`)

- **Atlas:** `assets/world/user_rock_states/rocha_rosa_macica.png`, 339 × 58.
- **Moldura comum:** 69 × 54, origem (33, 50).

| # | Estágio | Tamanho | Colisão (pegada) | Retângulo na imagem recebida |
|---|---|---|---|---|
| 1 | intacta | 69 × 54 | [-27, -19, 62, 22] | (36, 216, 414, 324) |
| 2 | rachada | 64 × 51 | [-27, -17, 59, 20] | (486, 228, 384, 306) |
| 3 | quebrada | 65 × 48 | [-27, -16, 59, 19] | (900, 246, 390, 288) |
| 4 | muito_quebrada | 66 × 43 | [-27, -14, 59, 17] | (1320, 276, 396, 258) |
| 5 | restos | 63 × 29 | **sem colisão** (`exhausted_collision_size` 0) | (1740, 360, 378, 174) |

- A colisão de cada estágio é tirada da base visível do próprio desenho.
- **Jogo:** classe média, 4 golpes, 2 pedras (`stone_2`). É a mesma economia da `rocha_rosa_florida`.

### 4.3 Onde aparecem

As duas entram como **espécies novas**, só no Bosque das Cerejeiras:

- `pink_blossom_grove.tres`: a árvore entra com peso 0,6 e a pedra com peso 1;
- `world_config.tres` registra as duas espécies.

Nenhuma espécie antiga saiu, e nenhum peso antigo mudou. As **posições** dos objetos não mudam, porque dependem do
hash e da densidade. O que muda é a espécie sorteada em parte das posições do bosque que ainda não estão no save.
Objetos já gravados mantêm a própria espécie: o registro do save manda.

**Sprites recortados:** 5 estados da árvore e 5 estágios da pedra, ou seja, **10 sprites** de objeto.

## 5. As quatro águas animadas

### 5.1 Qual imagem é qual

As quatro folhas têm **o mesmo desenho de linhas** (cáusticas) e mudam só na cor. A profundidade foi decidida pela cor
média mais próxima das texturas provisórias e pelo contraste: a água funda é mais escura e mais contrastada.

| Terreno | Imagem | Cor média final | Cores distintas | Bordas |
|---|---|---|---|---|
| `shallow_water` | 1000057188 | (13, 126, 198) | 4928 | sim (sobre a água funda e a água dourada rasa) |
| `deep_water` | 1000057187 | (3, 53, 98) | 3232 | não (fica embaixo) |
| `golden_shallow_water` | 1000057184 | (235, 156, 7) | 4128 | sim (sobre a água dourada funda e a estrada rosa) |
| `golden_deep_water` | 1000057185 | (146, 73, 3) | 4374 | não |

IDs, cor no minimapa, prioridade, profundidade e bloqueio dos quatro terrenos **não mudaram**. O teste C confere isso
campo por campo contra os `.tres` da 0.10.0. Água rasa e água funda continuam separadas.

### 5.2 Método

1. **Recorte registrado.** Em cada folha, o miolo de cada um dos 4 quadros (sem os "calombos" da borda) é achado pela
   cobertura das linhas e das colunas. Os 4 centros são ajustados numa reta de espaçamento regular, com resíduo de no
   máximo 1,45 px. Depois, **o mesmo retângulo** é recortado em volta de cada centro, para as linhas não tremerem de
   lugar entre os quadros.
   - Recortes: 435 × 415 px (deep: 435 × 405; golden_deep: 440 × 415).
2. **Redução a 1/5** por medoide, para ~87 × 83 px.
3. **Bloco que se repete.** Os quadros enviados **não se repetem sozinhos**: medido, as bordas opostas não combinam.
   - Cada quadro vira um bloco de **64 × 64 px (2 × 2 tiles)**, com um corte de custo mínimo em cada sentido
     (`pixel_tools.wrap_both`). O corte é próprio de cada quadro, porque os 4 desenhos são bem diferentes.
   - A sobra do corte e o lugar do bloco no recorte são os **mesmos nos 4 quadros**, escolhidos pelo menor custo
     somado.
   - Sobras testadas: 12, 16 e 24 px.
4. **Peça por posição.** Cada tile do mapa usa a peça da sua posição (`gx mod 2`, `gy mod 2`), então a superfície
   continua de um tile para o outro e de um chunk para o outro.
   - Campos novos em `TerrainDefinition`: `pattern_size` = 2 e `pattern_edges`.
5. **Bordas** da grade dupla da 0.8.0: raso sobre fundo, raso dourado sobre fundo dourado e sobre a estrada rosa.
   - Usam a **mesma peça de posição**, recortada pela forma de borda da 0.10.0 (`generate_placeholders.corner_field`).
   - O contorno escuro das provisórias foi tirado, porque seria uma cor nova.
   - Bordas usadas no mapa: raso/fundo 9967, raso dourado/fundo dourado 1367, raso dourado/estrada rosa 38,
     raso azul/raso dourado 11.
6. **Animação:** 4 quadros a **3 por segundo**, todos os tiles no **mesmo relógio**, sem início sorteado.
   - É a animação do próprio TileSet do Godot (`set_tile_animation_*`): nenhum script e nenhum nó por tile.
   - Quando um chunk descarrega, as camadas de tile dele são liberadas e a animação daquele trecho deixa de existir
     (regra 22; o teste D confere).

| Terreno | Atlas | Memória de vídeo (RGBA8) | Custo do corte (soma dos 4 quadros) |
|---|---|---|---|
| `shallow_water` | 512 × 512 (peças + 14 bordas por peça) | 1 MB | 520104 |
| `golden_shallow_water` | 512 × 512 | 1 MB | 196549 |
| `deep_water` | 64 × 256 (só as peças) | 64 KB | 797634 |
| `golden_deep_water` | 64 × 256 | 64 KB | 695345 |
| **Total das águas** | | **~2,1 MB** | |

Prévias em `assets/world/user_water/previews/`:

- `*_4quadros_2x2_2x.png`: os 4 quadros do bloco, ampliados 2×;
- `*_sequencia_animada.png`: a sequência repetida lado a lado.

### 5.3 Limite conhecido

A rede da arte se repete a cada **~29 px na vertical**. Como 64 não é múltiplo disso, a emenda horizontal do bloco
sempre corta algumas linhas com **2–6 px de desvio**. O fundo escuro tem ainda um degradê de 1–3 níveis, que às vezes
aparece como um degrau suave na emenda. O efeito se nota mais na água dourada funda, quando se olha de perto. Não
há como eliminar isso sem redesenhar a arte ou criar cores novas.

### 5.4 Testado e descartado

| Alternativa | Por que saiu |
|---|---|
| Escala 1/3 e bloco 4 × 4 (o plano da auditoria) | a rede ficava com ~106 px, longe de qualquer múltiplo de 32, e as emendas apareciam em todo o lago |
| Corte ponderado pelo gradiente | cria "ganchos" de luz onde o corte segue uma linha clara |
| Variações sorteadas do miolo | quebram a rede de linhas entre tiles vizinhos |
| Bloco de 64 × 32 | deforma as células da rede (a altura não cabe) |

## 6. Margens floridas do rio dourado

### 6.1 Integração

Não há um segundo sistema de bordas. A célula de borda da **grama rosa** cuja parte de baixo é água dourada (rasa ou
funda) usa o tile "margem" da mesma máscara no lugar do tile de borda comum:

- o tile margem é **o mesmo tile de borda da grama rosa**, com as flores da folha por cima, em cima da linha que separa
  a grama da água;
- a água continua sendo a camada de baixo, **animada como no resto do rio**;
- as flores ficam paradas por cima. Assim a margem acompanha a água animada sem que as flores "pisquem" junto.

Campos novos em `TerrainDefinition` (só usados pela grama rosa): `shore_texture`, `shore_next_to`, `shore_variants`.

### 6.2 Método

1. **Flores:** em cada peça, os pixels de flor são os rosados/vinho (azul ≥ verde − 8). O resto é a água desenhada da
   folha, que **não é usada**: a água da margem é a água animada do jogo, por baixo.
2. **Faixas retas.** Cada uma tem 64 px de comprimento (2 células), e a célula usa o pedaço da sua posição: `gx mod 2`
   nas faixas deitadas, `gy mod 2` nas de pé. Duas células vizinhas mostram pixels vizinhos da mesma faixa, então as
   flores continuam de uma célula para a outra e de um chunk para o outro, sem corte.

   | Faixa | Peça |
   |---|---|
   | N (flores em cima da água) | 1 (variação: 9) |
   | S | 2 |
   | O | 3 |
   | L | 4 |

3. **Cantos.** É usado o desenho do canto da peça certa:
   - peça 5 = em cima + esquerda;
   - peça 6 = em cima + direita;
   - peça 7 = esquerda + embaixo;
   - peça 8 = direita + embaixo;
   - peça 10 = variação dos cantos da direita.

   O desenho fica com o encontro das duas faixas no meio do tile. Em cada braço, ele é emendado com o pedaço da faixa
   reta da posição (o mesmo da célula vizinha) por um corte de custo mínimo entre 4 e 15 px do encontro; o corte evita
   atravessar uma flor pela metade. Os custos das emendas ficam no manifesto (`corner_seam_costs`).
4. **Variação:** peça 1 ou 9 na faixa de cima, 8 ou 10 nos cantos da direita. É sorteada de forma fixa por bloco de 2
   células (`hash(seed, gx >> 1, gy)`); dentro do bloco, a faixa é a mesma.

| | |
|---|---|
| Atlas | `pink_grass_golden_shore.png`, **512 × 256**, **512 KB** em RGBA8 (2 variações × 4 posições × 14 máscaras) |
| Células de margem no mapa | 1225 |
| Peças recortadas | **10** (manifesto `golden_shore.json`: caixa na folha, pixels de flor, papel de cada peça) |

### 6.3 Limites conhecidos

- **Cantos "para dentro"** (água em 3 dos 4 cantos da célula) não têm peça própria na folha. Eles usam o desenho do
  canto com o mesmo formato.
- **18 células misturadas.** São células em que a grama rosa encontra, ao mesmo tempo, a água dourada e outro terreno.
  Elas ficam com a borda comum, para não pôr flores sobre um terreno que não é água. Nessas 18 células as flores podem
  terminar de forma seca.
- **Margem azul.** A folha é só da margem dourada. A margem do lago azul continua com a borda comum da grama.

## 7. Natação: não há arte própria

O artefato de referência ("Oficina de personagens", `5d9ef1b0-…`) foi aberto e lido inteiro. Ele tem parado, andar,
correr, ataque e coleta, em 8 direções, mas **nenhum quadro de natação, água, submersão ou repouso na água**.

Seguindo o pedido ("sem inventar novos desenhos"), a natação usa **os quadros que o `player01` já tem**:

- braçada = `walk_<direção>` a 0,6× da velocidade;
- repouso = `idle_<direção>` com um balanço de 1 px.

O resto é feito pelo shader `assets/shaders/player_swim.gdshader`, aplicado no próprio sprite, sem textura nova:

- a linha d'água;
- a parte de baixo tingida com a cor da água, com alfa 0,25;
- a espuma de 2 px.

## 8. Pendências de arte (não foram inventadas)

| Pendência | Situação na 0.10.1 |
|---|---|
| Quadros de natação do personagem (braçada, repouso, entrada e saída), nas 4 direções | usa andar/parado + linha d'água no shader. Quando os quadros chegarem, entram como animações `swim_*`, sem mudar a máquina de estados |
| Desenho da transição raso ↔ fundo | a **forma** da borda continua a gerada pela 0.10.0 (`corner_field`). É **provisória**; só o conteúdo dela é a água enviada |
| Cantos internos da margem florida | combinação do canto externo de mesmo formato (6.3) |
| Margem florida para células misturadas (grama + água + outro terreno) | borda comum em 18 células (6.3) |
| Margem florida do lago azul | não pedida; borda comum |
| Animação da queda da árvore em vários quadros | só há um desenho "caída"; a queda é uma dissolução curta, sem girar a imagem |

## 9. Arquivos gerados

```
assets/world/user_tree_states/arvore_rosa_frondosa.png / .json, previews/estados_3x.png, previews/escala_com_personagem_3x.png
assets/world/user_rock_states/rocha_rosa_macica.png / .json, previews/estados_5x.png, previews/escala_com_personagem_3x.png
assets/world/user_water/{shallow,deep,golden_shallow,golden_deep}_water.png, user_water.json
assets/world/user_water/pink_grass_golden_shore.png, golden_shore.json
assets/world/user_water/previews/*_4quadros_2x2_2x.png, *_sequencia_animada.png, margem_10_pecas.png, margem_tiles_sobre_agua_2x.png
data/world/species/user/arvore_rosa_frondosa.tres, rocha_rosa_macica.tres
data/world/terrains/{shallow,deep,golden_shallow,golden_deep}_water.tres (só textura, pattern_size, pattern_edges, animação)
data/world/terrains/pink_grass.tres (só shore_texture, shore_next_to, shore_variants)
```

As **capturas dentro do jogo** estão em `docs/0101_capturas/` (lista no `docs/0101_RELATORIO.md`).
