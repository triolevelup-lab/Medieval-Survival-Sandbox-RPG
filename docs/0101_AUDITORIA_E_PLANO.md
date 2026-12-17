# 0.10.1 — Animação da água, natação e estados das árvores e pedras do bioma rosa: auditoria e plano

Escrito **antes** de qualquer mudança no código, sobre o commit `df76b4f` (fim da 0.10.0, igual ao `origin`, árvore
limpa). Todo o trabalho fica em `claude/exciting-gates-7vdupq`; nada é feito na `main`.

Documentos da 0.10.0 lidos: `docs/010_AUDITORIA_E_PLANO.md`, `docs/010_RELATORIO.md`, `docs/010_ASSETS_PENDENTES.md`,
`docs/010_MEDICOES.md`, `CHANGELOG_010.md`.

## 1. O que a 0.10.0 deixou e que não muda

| Parte | Estado na 0.10.0 | Na 0.10.1 |
|---|---|---|
| Mapa (`terrain.png`, `biome.png`, `density.png`, `overworld.tres`) | 1024 + colunas a oeste, `map_seed 9090` | **intocado**. `generate_world.py` e a ferramenta de expansão **não são executados** |
| Rios, regiões, avião, cavernas, ponto de nascimento | como na 0.10.0 | iguais |
| Personagem | `player01` | o mesmo; a natação usa os quadros que já existem |
| Árvores e pedras antigas (inclusive as do bosque rosa) | 7 árvores e 2 pedras no bosque | **todas ficam**; as novas entram como espécies novas (seção 4) |
| Economia (madeira, pedra, HP) | classes 2/2, 3/3, 5/5, 8/8 | iguais |
| Save | versão 4 + registros por região | **v4 mantida** (seção 8) |
| `config/name`, pasta do save, `world_id`, `map_id`, coordenadas | — | iguais; só `config/version` vai para `"0.10.1"` |

## 2. As sete imagens recebidas

Guardadas sem nenhuma alteração (somente leitura, `.gdignore`, `LEIA-ME.txt`):

| Arquivo | Pasta | Tamanho recebido | Tabela do pedido | Conteúdo | sha256 (início) |
|---|---|---|---|---|---|
| 1000057182.png | `assets/world/user_tree_states/source/` | 2216 × 709, RGB, fundo branco (254,254,254) | 1536 × 491 | árvore rosa, 5 estados | `12e97f1f` |
| 1000057183.png | `assets/world/user_rock_states/source/` | 2172 × 724, RGBA, alfa com 256 níveis | 2172 × 724 | pedra rosa, 5 estágios | `e72c02f0` |
| 1000057184.png | `assets/world/user_water/source/` | 2172 × 724, RGB, fundo preto | 1536 × 512 | água dourada, 4 quadros | `3e5e0445` |
| 1000057185.png | idem | 2172 × 724, RGB, fundo preto | 1536 × 512 | água dourada (2ª), 4 quadros | `dd0f5283` |
| 1000057186.png | idem | 1774 × 887, RGB, fundo (253,253,253) com xadrez claro | 1536 × 768 | bordas floridas, 10 peças | `2ef1ae27` |
| 1000057187.png | idem | 2172 × 724, RGB, fundo preto | 1536 × 512 | água azul (2ª), 4 quadros | `6a4b58df` |
| 1000057188.png | idem | 2172 × 724, RGBA, fundo transparente com brilho ciano | 2172 × 724 | água azul, 4 quadros | `bf7aa6fb` |

**Os tamanhos não batem com a tabela do pedido.** Todas têm ~1,57 megapixel: o envio reescalou as imagens. Por isso
a grade de pixel da arte não é inteira: medida por contagem em zoom, cada "pixel da arte" ocupa **~6,2 a 6,7 px**
da imagem recebida, com bordas borradas. Nenhuma redução reproduz a grade original exatamente; o método escolhido
(seção 3) não inventa cores e não usa filtro.

### 2.1 O artefato de referência da natação

O link `claude.ai/code/artifact/5d9ef1b0-…` **foi aberto e lido inteiro**. É a "Oficina de personagens", um gerador
procedural de personagens em HTML/JS: 10 modelos de corpo, animações parado (4 quadros), andar (6), correr (6),
ataque (5), coleta com machado (5) e com picareta (5), 8 direções com espelhamento, sala de teste com direcional e
exportação PNG.

**Ele não contém natação, água, submersão nem pose de repouso na água.** Não há quadros de natação para importar.
Seguindo o próprio pedido ("crie o estado usando os recursos existentes de animação de maneira conservadora, sem
inventar novos desenhos"), a natação usa os quadros de andar e parado do `player01` já existentes, com corte na linha
d'água e um balanço vertical (seção 7). Os quadros próprios de natação ficam registrados como **asset pendente**.

## 3. Tratamento das imagens (sem filtro, sem cores novas)

- **Fundo:** retirado por **ligação com a borda externa** (inundação a partir da borda com tolerância ~40 sobre a cor
  de fundo medida), nunca por comparação simples de cor. A folha da árvore tem ainda **74 buracos de fundo
  fechados** entre galhos e folhas, sem ligação com a borda (6653 px; o maior com 2833 px em (718,216)). Conferidos em
  zoom: são branco puro do fundo. São retirados como "fundo quase puro (tolerância 12) com área mínima", o que não
  pega os brilhos rosados da copa. A folha das bordas só tem 193 px desses, em grupos minúsculos.
  **Na entrega:** com a regra final (fundo quase puro com tolerância 12, pelo menos 24 px, crescido até a
  tolerância 40) saíram **19** buracos da árvore (6915 px; grupos de fundo menores que 24 px ficam, para a regra não
  pegar brilhos da copa) e **nenhum** da folha das bordas. Números exatos nos manifestos e em `docs/0101_ASSETS.md`.
- **Alfa binário** (≥ 128 opaco), como na 0.9.0 e na 0.10.0, sem halo.
- **Redução por medoide** (`pixel_tools.reduce_medoid`): a cor final de cada bloco é a de um pixel real do bloco.
  - Árvore: **1/3** → estado intacto com ~152 × 184 px, próximo da `arvore_rosa_grande` (178 × 193, gigante).
  - Pedra: **1/6** → ~70 × 54 px, igual à `rocha_rosa_florida` (73 × 58, média).
  - Água e flores das bordas: ~~1/3~~ → **na entrega: 1/5** (cada recorte de quadro com ~87 × 83 px; flores com
    ~10–12 px). O 1/5 foi escolhido medindo a rede de linhas da arte (seção 5.3).
- **Âncora comum:** os 5 estados de cada objeto são alinhados pelo mesmo ponto (base do tronco / base da pedra), para
  a troca de estado não "pular".
- Ferramentas repetíveis em `tools/world_authoring/`: `user_states_0101.py` (árvore e pedra) e
  `user_water_0101.py` (águas e bordas), com manifesto JSON e prévias. Os originais nunca são sobrescritos; as cópias
  processadas vão para pastas separadas.

## 4. Correspondência com o que já existe

### 4.1 Árvore

Comparada com as 7 árvores do bosque: a árvore enviada (copa larga e arredondada, tronco grosso dividido em galhos,
pétalas caindo) **não é igual a nenhuma** (`arvore_rosa_grande` tem tronco inclinado e copa espetada;
`cerejeira` tem os próprios 5 estados com copa chorona; `glicinia`, `macieira_florida` e `arvore_rosa_pequena`
também diferem). Substituir uma delas apagaria uma arte que já foi aprovada.

**Decisão:** espécie nova `arvore_rosa_frondosa` ("Árvore Rosa Frondosa"), classe **gigante (8 golpes / 8 madeiras)**
pelo tamanho, sem mudar nenhuma outra espécie.

| Estado enviado | Campo de `ResourceNodeData` | Uso |
|---|---|---|
| 1 intacta | `stage_textures[0]` | HP cheio |
| 2 primeiro corte | `stage_textures[1]` | após o 1º golpe |
| 3 muito danificada | `stage_textures[2]` | golpes seguintes até o último |
| 4 caída | `falling_texture` | queda, tocada **uma vez** com o desenho enviado |
| 5 toco | `texture_exhausted` | fica no mapa e é salvo |

A queda atual (`_play_fall_drawn`) inclina a última textura 0,35 rad em 0,22 s antes de trocar pelo desenho da queda.
O pedido pede para **evitar girar o sprite inteiro artificialmente** e evitar troca instantânea: para esta espécie a
queda passa a ser uma **transição curta por dissolução** (o estado 3 some enquanto o estado 4 aparece, ~0,2 s), o
desenho caído fica visível e depois some, deixando o toco. As árvores antigas mantêm a queda que já têm.

### 4.2 Pedra

A pedra enviada é um bloco único cinza-arroxeado com tufos rosa, sem o musgo rosa no topo: **não é igual** à
`rocha_rosa_dupla` nem à `rocha_rosa_florida`.

**Decisão:** espécie nova `rocha_rosa_macica` ("Rocha Rosa Maciça"), classe **média (4 golpes / 2 pedras)**, a mesma
da `rocha_rosa_florida`, que tem o mesmo tamanho.

| Estágio enviado | Campo | Colisão |
|---|---|---|
| 1 intacta | `stage_textures[0]` | `stage_footprints[0]`, a maior |
| 2 rachada | `stage_textures[1]` | menor |
| 3 quebrada | `stage_textures[2]` | menor |
| 4 muito quebrada | `stage_textures[3]` | menor |
| 5 restos | `texture_exhausted` | **sem colisão** (`exhausted_collision_size` 0) |

`stage_footprints` e `stage_select_rects` já existem desde a 0.9.0; o recorte gera um retângulo por estágio a partir
da base visível de cada desenho.

### 4.3 Onde as espécies novas aparecem

Só no Bosque das Cerejeiras, pela lista de habitats (`tools/world_authoring/habitats.py`, que já gera
`pink_blossom_grove.tres` e os habitats das espécies). **As posições dos objetos não mudam** (dependem de hash e
densidade, que ficam iguais); muda a espécie sorteada em parte das posições do bosque. Objetos já gravados no save
mantêm a própria espécie ("o registro manda").

## 5. Águas

### 5.1 Qual imagem é qual

As quatro folhas de água têm **o mesmo desenho de linhas** (cáusticas); muda só a cor. A profundidade foi decidida pela
cor média mais próxima das texturas atuais e pelo contraste das linhas (o fundo é mais escuro e mais contrastado):

| Imagem | Cor média | Luminância | Contraste das linhas | Vira |
|---|---|---|---|---|
| 1000057188 | (15,131,202) | 105 | 108 | `shallow_water` (azul raso) — provisória (64,133,196), lum. 119 |
| 1000057187 | (3,58,106) | 47 | 107 | `deep_water` (azul fundo) — provisória (28,74,137), lum. 67 |
| 1000057184 | (238,160,7) | 166 | 59 | `golden_shallow_water` — provisória (196,163,64), lum. 161 |
| 1000057185 | (152,77,3) | 91 | 122 | `golden_deep_water` — provisória (137,110,28), lum. 108 |

Raso e fundo continuam separados (não se misturam profundidades). IDs, profundidade, bloqueio e prioridades dos quatro
terrenos não mudam.

### 5.2 Animação

O jogo **já anima a água** pelo próprio TileSet do Godot (`set_tile_animation_*` em `TerrainTileset`): 4 quadros,
3 FPS (`animation_fps` em cada `.tres`, configurável), modo sincronizado. Isso já atende ao pedido:

- todos os tiles trocam de quadro juntos, sem início aleatório;
- não há script por tile: o custo é do renderizador, igual para 1 ou 1000 tiles;
- quando o chunk descarrega, as camadas de tile são liberadas e a animação daquele chunk deixa de existir (regra 22).

O que muda é a **arte**: as texturas provisórias saem e entram os quadros enviados.

### 5.3 Superfície contínua, sem "imagem gigante repetida"

Plano original: bloco de 128 × 128 px (4 × 4 tiles) a 1/3. **Na entrega** (medido na etapa 4): a rede de linhas da
arte se repete a cada ~318 px na horizontal da imagem recebida; a 1/3 isso dá ~106 px, longe de qualquer múltiplo
de 32, e as emendas apareciam. A **1/5**, dá ~64 px = 2 tiles. Por isso cada quadro virou um **bloco de 64 × 64 px
(2 × 2 tiles)** que se repete, com um corte de custo mínimo em cada sentido (`pixel_tools.wrap_both`); os 4 quadros
são registrados antes (as linhas não tremem) e usam a mesma sobra e o mesmo lugar do bloco. Cada tile do mapa usa a
peça da sua posição (`gx mod 2`, `gy mod 2`): a superfície fica contínua entre tiles e chunks. Campos novos em
`TerrainDefinition`: `pattern_size` (2) e `pattern_edges`. Limite conhecido e alternativas descartadas:
`docs/0101_ASSETS.md`.

As bordas entre raso e fundo (que já existem no pintor de duas grades) passam a usar a mesma posição: a borda do raso
sobre o fundo é a textura do raso recortada pela mesma forma de borda da 0.10.0 (`corner_field`), **sem o contorno
escuro** das provisórias, para não criar cores novas.

Estimativa do plano: ~9 MB. **Na entrega:** ~2,1 MB para as quatro águas (raso e raso dourado com bordas: 512 × 512
= 1 MB cada; fundo e fundo dourado: 64 × 256 = 64 KB cada) + 512 KB das margens floridas (512 × 256), em RGBA8.
Medições em `docs/0101_MEDICOES.md`.

## 6. Bordas floridas do rio dourado

O pintor de terreno já desenha a borda da grama rosa **por cima** da água dourada (grama rosa tem prioridade 13, a
água dourada −1/−2). As flores entram como uma **variação "margem" da borda da grama rosa**, usada só quando um dos
cantos da célula é água dourada:

- tile da margem = borda da grama rosa que já existe + os pixels das **flores** recortados das peças enviadas;
- os pixels de **água** das peças são descartados (separados por matiz: o rosa tem azul alto, o dourado azul baixo),
  então a água animada continua aparecendo embaixo; as flores ficam paradas, porque estão em outra camada;
- máscara → peça: borda reta N → peça 1 (ou 9), S → 2, O → 3, L → 4; cantos → peças 5–8 (10 = variação dos cantos
  da direita); diagonais → combinação das metades das bordas retas;
- ~~variação por posição `gx mod 3`~~ **na entrega:** cada faixa reta tem 64 px (2 células, a mesma escala 1/5 da
  água) e a célula usa o pedaço da sua posição (`gx mod 2` / `gy mod 2`); a variação (peça 1 ou 9, 8 ou 10) é
  sorteada de forma fixa por bloco de 2 células. Cantos: o desenho do canto da peça emendado com as faixas por um
  corte de custo mínimo. Detalhes em `docs/0101_ASSETS.md`.

O mapeamento exato das 10 peças é conferido em recortes na etapa 5 e registrado no manifesto. Teste E cruza pelo
menos **3 chunks** ao longo da margem.

## 7. Natação

### 7.1 Colisão sem mudança global

Hoje toda a colisão do terreno (água funda + paredes) está num único `StaticBody2D` por chunk, na camada 1, que o
jogador (máscara 5) e o slime (máscara 7) enxergam.

Plano:

- a água funda sai desse corpo e vai para um corpo **próprio**, na **camada de física 4 (valor 8)**;
- o jogador continua com máscara 5 → **não colide** com a água funda e pode entrar;
- o slime passa para máscara 15 → **continua bloqueado** pela água funda (regra 21: nada de natação para inimigos);
- navegação, `is_tile_blocked`, construção, nascimento de inimigos e pontos de chegada continuam tratando água funda
  como bloqueada; nada muda para eles.

A água rasa já é andável e **não ativa natação** (regra 17/18).

### 7.2 Estados no controlador atual

Nada de segundo controlador: `scripts/player.gd` ganha uma pequena máquina de estados.

| Estado | Entrada | O que acontece |
|---|---|---|
| `NORMAL` | — | igual à 0.10.0 |
| `ENTERING_WATER` | o pé chega num tile de água **funda** | afunda aos poucos (~0,4 s) até a linha d'água |
| `SWIMMING` | fim da entrada | velocidade = `move_speed × swim_speed_factor` (**0,75**, configurável entre 0,70 e 0,80); quadros de andar com balanço; parado = quadros de parado com balanço lento |
| `EXITING_WATER` | o pé sai da água funda | sobe aos poucos e volta a `NORMAL` |

- O corpo abaixo da linha d'água é **escondido** por um shader próprio do jogador (cópia do `hit_flash` + linha
  d'água). O shader compartilhado com slimes e recursos não muda. **Na entrega:** a linha é medida em coordenadas
  locais do sprite (iguais em todas as camadas da roupa, que usam o material do pai) e a parte de baixo não some
  de todo: fica tingida com a cor da água e alfa 0,25, com uma linha de espuma de 2 px — lê-se como "dentro da água".
- A cabeça **nunca** é coberta e o jogador **nunca** fica invisível (regra 19); a sombra no chão some dentro da água.
- As 4 direções vêm das animações `walk_*`/`idle_*` que já existem.
- Dentro da água: sem ataque, coleta ou construção (documentado).
- **Sem oxigênio, afogamento, estamina, atributos ou itens novos** (regras 13–15).
- Se o save tiver o jogador sobre água funda, o carregamento começa em `SWIMMING` em vez de empurrá-lo para a terra.

## 8. Persistência

- O estágio das árvores e pedras **já é derivado do HP salvo** (`stage_index(hp)`); o registro guarda
  `{resource_id, hp, exhausted, visual, exhausted_at}`. Tocos e pedras quebradas ficam porque `exhausted` já é salvo.
- **Save continua na versão 4**: nenhum campo novo é necessário. Quadros de água e de natação nunca são salvos.
- Teste J: save real da 0.10.0 aberto na 0.10.1 sem perda.

## 9. Desempenho

- Água: o custo da animação é do TileSet (sem nós extras). Mede-se memória de vídeo das texturas novas, tempo de
  abertura, FPS e pior quadro, contra a 0.10.0 na mesma máquina.
- Colisão: um `StaticBody2D` a mais por chunk que tem água funda; contar nós antes e depois.
- Margens floridas: só tiles; nenhum nó novo.

## 10. Riscos

| Risco | Como é tratado |
|---|---|
| Grade da arte borrada pela reescala do envio | medoide (cores reais), alfa binário, prévias em zoom |
| Linhas da água tremendo entre quadros | registro dos 4 quadros antes do corte; o mesmo corte para os 4 |
| Margem florida com cara de "carimbo" | variação por posição ao longo da margem |
| Slime entrando na água | máscara 15 + navegação inalterada; teste específico |
| Jogador preso ao sair da água num canto | saída pelo tile do pé + teste em N/S/L/O |
| Espécie sorteada diferente em parte do bosque | documentado; registros salvos mantêm a espécie |
| Android | **não há dispositivo aqui**: exportação e aparelho real ficam marcados como não testados |

## 11. Etapas e commits

1. Auditoria, originais guardados, este plano.
2. Árvore: recorte, espécie, estados e queda (testes A, I).
3. Pedra: recorte, espécie, estágios e colisão (testes B, I).
4. Águas azul e dourada animadas (testes C, D).
5. Margens floridas (teste E).
6. Natação (testes F, G, H).
7. Save real da 0.10.0 e regressão (testes J, K).
8. Medições 0.10.0 × 0.10.1 e capturas dentro do jogo.
9. Documentos, versão `0.10.1`, push.
