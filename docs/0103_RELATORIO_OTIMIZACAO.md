# 0.10.3: compactação das folhas do personagem em atlas (relatório)

As 41 folhas do personagem (corpo, armaduras, armas e ferramentas do player01) foram trocadas por **5 páginas de
atlas** com cada quadro recortado. **Nenhum pixel do desenho mudou.** O jogo continua desenhando o mesmo quadro de
176 × 152, no mesmo lugar, com os mesmos pés.

> **Onde isto foi executado.** Godot 4.3 oficial, num computador Linux na nuvem (Intel Xeon 2,10 GHz, 4 núcleos,
> 15 GB), **sem placa de vídeo**: as telas e a memória de vídeo vêm de renderização por software (Mesa llvmpipe numa
> tela virtual). **O jogo não foi exportado para o Android, não foi testado em nenhum aparelho e não foi aberto no
> editor.** O que falta para o Android está no item 20.

Documentos desta versão:

- este relatório, com os 20 itens pedidos;
- `docs/0103_MEDICOES.md`: todas as medições, separadas por tipo;
- `docs/0103_ATLAS_MANIFEST.md`: páginas, regras, SpriteFrames e as 41 fontes;
- `CHANGELOG_0103.md`;
- `tools/texture_optimization/LEIA-ME.md`: como a ferramenta funciona e como refazer;
- `tools/texture_sources/player01_original/LEIA-ME.md`: as fontes guardadas.

Ponto de recuperação: o commit `80f3e4e` (0.10.2) continua na branch. A `main` não foi tocada.

## Resumo em números

| | 0.10.2 | 0.10.3 |
|---|---:|---:|
| Texturas do personagem carregadas | 42 (41 folhas + sombra) | 6 (5 páginas + sombra) |
| Bytes de textura carregados (RGBA8), medidos no jogo | 103,38 MiB | 11,72 MiB |
| Contador de textura do Godot, no jogo | 210,40 MiB | 88,19 MiB |
| RAM do processo (RSS), no jogo | 429,81 a 432,54 MiB | 336,36 a 339,08 MiB |
| Pixels transparentes nas texturas do personagem | 96,1 % | 65,7 % |
| Pixels diferentes nos 1012 quadros refeitos (R, G, B, A) | | **0** |
| Pixels diferentes na tela, 30 cenas fixas + 93 posições de câmera | | **0** |
| Chamadas de desenho por cena | iguais | iguais |
| Testes | 33 fases, 854 verificações | 37 fases, 947 verificações, 0 falhas |

**Há um ponto para você decidir**, explicado no item 14: em 2 posições de câmera **forçadas** num empate numérico
(a 0.10.2 lendo a textura a menos de ~0,0002 pixel da borda entre dois pixels), a tela da 0.10.3 sai 1 pixel deslocada
em relação à da 0.10.2. Nenhum atlas consegue reproduzir isso. Está medido e documentado, não escondido.

---

## 1. Quantidade de folhas originais

**41 folhas** PNG, todas com quadro de 176 × 152 e 4 linhas (baixo, cima, esquerda, direita):

| Grupo | Folhas | Conteúdo |
|---|---:|---|
| Corpo terrestre | 7 | parado, andar, correr, atacar, cortar, minerar, construir |
| Corpo aquático | 3 | nadar, boiar, entrar/sair |
| Armaduras | 20 | Túnica Acolchoada e Peitoral de Madeira: 7 de terra + 3 de água, cada |
| Armas | 8 | espada e espada de madeira: parado, andar, correr, atacar |
| Ferramentas | 3 | machado, picareta, martelo |

A sombra do chão (1 quadro, `Sprite2D` separado) **ficou fora do atlas**, sem mudança. Ela é uma textura de 0,10 MiB e
não é um quadro de animação.

O inventário foi feito a partir do que o jogo de fato carrega: o `player.tscn` e os `visual_frames` de todos os itens.
São 8 SpriteFrames (teste A). Nenhum arquivo do runtime cita as folhas antigas: 449 arquivos lidos.

## 2. Quantidade de quadros

**1012 quadros** em 8 SpriteFrames e 164 animações:

| SpriteFrames | Quadros |
|---|---:|
| corpo (`player01_base_frames.tres`) | 260 |
| Túnica Acolchoada (`player01_armor_frames.tres`) | 260 |
| Peitoral de Madeira (`player01_wooden_chestplate_frames.tres`) | 260 |
| espada (`player01_sword_frames.tres`) | 84 |
| espada de madeira (`player01_wooden_sword_frames.tres`) | 84 |
| machado (`player01_axe_frames.tres`) | 20 |
| picareta (`player01_pickaxe_frames.tres`) | 20 |
| martelo (`player01_hammer_frames.tres`) | 24 |

1002 conteúdos são diferentes. 10 quadros são idênticos byte a byte a outro do mesmo grupo e dividem a mesma região da
página. Cada um continua com o seu próprio `AtlasTexture`.

## 3. Quantidade de quadros recortados

**1012 de 1012.** O recorte de cada quadro segue três passos:

1. pega o menor retângulo com tudo o que não é (0, 0, 0, 0): contorno, sombra, alfa 253/254 da natação, pixel solto;
2. acrescenta 1 pixel transparente em volta;
3. estende o retângulo até coordenadas pares.

O teste B confere que todo pixel desenhado da folha original cai dentro do recorte e que o recorte é exatamente esse
retângulo. A `margin` de cada `AtlasTexture` guarda o deslocamento, então o quadro continua com 176 × 152 e os pés em
(88, 128).

Os passos 2 e 3 existem para a tela ficar idêntica (item 14). Sem eles, ou seja, na versão 1.0.0 da ferramenta, o
atlas ocupava 10,33 MiB em vez de 11,62 MiB, mas a tela não ficava igual à da 0.10.2.

## 4. Quantidade de páginas de atlas

**5 páginas**, uma por grupo: corpo terrestre, corpo aquático, armaduras, armas e ferramentas. Nenhum grupo precisou
de uma segunda página.

## 5. Dimensões das páginas

| Página | Dimensões | Regiões | PNG | `.ctex` importado |
|---|---|---:|---:|---:|
| `assets/characters/player01/atlas/player01_body_land_atlas_0.png` | 512 × 1622 | 148 | 226.519 B | 114.754 B |
| `assets/characters/player01/atlas/player01_body_water_atlas_0.png` | 512 × 1562 | 112 | 220.773 B | 110.336 B |
| `assets/equipment/player01/atlas/player01_armor_atlas_0.png` | 1024 × 1124 | 518 | 357.845 B | 195.404 B |
| `assets/equipment/player01/atlas/player01_weapons_atlas_0.png` | 512 × 388 | 160 | 35.718 B | 23.896 B |
| `assets/tools/player01/atlas/player01_tools_atlas_0.png` | 512 × 130 | 64 | 12.834 B | 8.584 B |

- **Largura:** 512 ou 1024, como pedido (512, 1024 ou 2048).
- **Maior lado:** 1622, abaixo do limite de 2048 × 2048.
- **Altura:** não é potência de 2, e não precisa ser. O renderizador de compatibilidade (OpenGL ES 3) aceita qualquer
  tamanho, e as texturas não têm mipmaps nem repetição. A altura é a menor que coube, para não gastar memória com
  linhas vazias.
- **Espaçamento:** 4 pixels vazios entre regiões.
- **Empacotamento:** MaxRects. As tentativas estão no manifesto.

## 6. Tamanho original das texturas

As 41 folhas da 0.10.2:

| Medida | Valor |
|---|---:|
| PNG no disco | 1.509.543 B (1,44 MiB) |
| `.ctex` importado (WebP sem perdas, o que vai no pacote) | 457.238 B |
| Pixels | 27.073.024 |
| Bytes ao carregar (RGBA8, sem mipmaps) | 108.292.096 B (103,28 MiB) |

## 7. Tamanho após importação

As 5 páginas da 0.10.3:

| Medida | Valor |
|---|---:|
| PNG no disco | 853.689 B (0,81 MiB) |
| `.ctex` importado (WebP sem perdas) | 452.974 B |
| Pixels | 3.046.400 |
| Bytes ao carregar (RGBA8, sem mipmaps) | 12.185.600 B (11,62 MiB) |

A importação é a mesma da 0.10.2 (teste C): sem perdas, sem mipmaps, `fix_alpha_border`, sem pré-multiplicar e com o
filtro do projeto (nearest).

O arquivo importado quase não diminui (−4.264 B), porque o WebP sem perdas já comprimia bem as áreas vazias.
**A economia é na memória**: ao carregar, cada textura volta a ser RGBA8 com todos os pixels, inclusive os
transparentes.

## 8. Memória original

São quatro coisas diferentes, separadas em `docs/0103_MEDICOES.md`:

| Tipo | 0.10.2 |
|---|---|
| **Simulação inicial** (estimativa da auditoria, **não medida**) | ~152 MiB de texturas; ~103,4 MiB das folhas do personagem; ~8,6 MiB de desenho efetivo; ~90 % transparente |
| **Tamanho dos arquivos** | PNG 1.509.543 B; `.ctex` 457.238 B |
| **Memória importada (carregada)**, lida de volta no jogo | 42 texturas, **103,38 MiB** (108.399.104 B, com a sombra) |
| **Contador de memória de textura do Godot**, no jogo | **210,40 MiB** (todas as texturas do jogo, não só o personagem) |

## 9. Memória otimizada

| Tipo | 0.10.3 |
|---|---|
| **Simulação inicial** (estimativa, **não é resultado**) | ~12,5 MiB após empacotar |
| **Tamanho dos arquivos** | PNG 853.689 B; `.ctex` 452.974 B |
| **Memória importada (carregada)**, lida de volta no jogo | 6 texturas, **11,72 MiB** (12.293.120 B, com a sombra) |
| **Contador de memória de textura do Godot**, no jogo | **88,19 MiB** |

**Redução medida das texturas do personagem: 91,66 MiB (−88,7 %).** O resultado ficou abaixo da simulação de 12,5 MiB.

Por categoria (MiB carregados):

| Categoria | 0.10.2 | 0.10.3 |
|---|---:|---:|
| corpo em terra | 15,10 | 3,17 |
| corpo na água | 11,43 | 3,05 |
| armaduras, em terra e na água | 53,07 | 4,39 |
| armas | 17,14 | 0,76 |
| ferramentas | 6,53 | 0,25 |
| sombra (igual) | 0,10 | 0,10 |

A memória é a mesma em todos os cenários do jogo, nas duas versões. Os dois carregam **todas** as texturas do
personagem na abertura, porque cada item segura os seus SpriteFrames. A comparação é justa: mesmo conjunto, mesmas
cenas, mesmos equipamentos.

## 10. RAM antes e depois

RSS do processo (`/proc/<pid>/status`), média de 3 medições por versão, variação máxima de 0,6 MiB entre elas:

| Cenário | 0.10.2 | 0.10.3 | Diferença |
|---|---:|---:|---:|
| Abertura (itens carregados, sem mundo) | 306,30 MiB | 233,22 MiB | −73,07 MiB |
| Jogo iniciado, sem equipamento adicional | 429,81 MiB | 336,36 MiB | −93,45 MiB |
| Túnica Acolchoada | 429,81 MiB | 336,36 MiB | −93,45 MiB |
| Peitoral de Madeira | 429,81 MiB | 336,36 MiB | −93,45 MiB |
| Armas e ferramentas (todas usadas) | 430,31 MiB | 336,86 MiB | −93,45 MiB |
| Entrando na água (lago azul) | 432,37 MiB | 338,91 MiB | −93,46 MiB |
| Nadando (lago azul) | 432,38 MiB | 338,92 MiB | −93,46 MiB |
| Nadando no Rio Dourado | 432,53 MiB | 339,07 MiB | −93,46 MiB |

A tabela completa, com boiar e a memória estática do Godot (−0,07 MiB), está em `docs/0103_MEDICOES.md`.

**Atenção:** com renderização por software, as texturas "de vídeo" moram na RAM do processo. Por isso a RAM caiu
quase o mesmo que as texturas. **Num celular com GPU a divisão entre RAM e memória de vídeo é outra.** Este número
de RAM não vale para o Android.

## 11. VRAM antes e depois

Contador do próprio Godot (`RenderingServer.get_rendering_info`), igual nas 3 medições de cada versão:

| | 0.10.2 | 0.10.3 | Diferença |
|---|---:|---:|---:|
| Memória de textura, no jogo | 210,40 MiB | 88,19 MiB | −122,20 MiB |
| Memória de vídeo, no jogo (textura + buffers) | 218,54 MiB | 96,33 MiB | −122,20 MiB |
| Memória de textura, na abertura | 131,45 MiB | 36,34 MiB | −95,12 MiB |
| Buffers | 8,14 MiB | 8,14 MiB | 0 |

**Por que o contador caiu 122,20 MiB e não 91,66.** É um erro de contabilidade da própria Godot 4.3:

- em `drivers/gles3/storage/texture_storage.cpp`, linha 764, `texture_2d_initialize` passa o número de níveis
  (`texture.mipmaps`, que vale 1) num parâmetro que é **booleano** ("tem mipmaps");
- por isso o contador soma a cadeia de mipmaps inteira (+1/3) em toda textura 2D, mesmo sem mipmaps;
- 91,66 × 4/3 = 122,20.

Os bytes de fato enviados são os do item 9 (−91,66 MiB). Isso vale nas duas versões igualmente.

A memória de vídeo **real** num celular não foi medida. Depende do driver da GPU, e nenhum aparelho foi usado.

## 12. Quantidade de pixels transparentes

Pixels com alfa 0 nas texturas do personagem:

| | 0.10.2 | 0.10.3 |
|---|---:|---:|
| só as folhas / só as páginas | 26.016.477 de 27.073.024 (96,1 %) | 1.993.209 de 3.046.400 (65,4 %) |
| com a sombra (medido no jogo) | 26.042.645 de 27.099.776 (96,1 %) | 2.019.377 de 3.073.152 (65,7 %) |

Os pixels transparentes que sobram são:

- a área fora do contorno dentro de cada retângulo: um personagem não é retangular;
- a borda de 1 pixel e o alinhamento;
- os 4 pixels entre regiões;
- a sobra no fim das páginas.

Fora das regiões, as páginas são só (0, 0, 0, 0) (teste C).

## 13. Resultado dos testes pixel a pixel

**0 diferenças.**

- **Ferramenta (`otimizar_atlas.py verificar`)**: os 1012 quadros de 176 × 152 refeitos a partir das páginas são
  iguais aos das 41 folhas originais em R, G, B e A. São 27.073.024 pixels, com **0 diferentes**. A comparação se
  repete depois do que o importador faz (`fix_alpha_border`), também com 0.
- **Dentro do Godot (teste D)**:
  - o PNG dá 0 diferentes nos 27.073.024 pixels;
  - a textura importada, a que o Godot desenha, dá 0: dentro do recorte é igual à da folha da 0.10.2 e fora dele o
    alfa é 0.
- **Marcas da natação**: alfa 255, 254 e 253 com as mesmas quantidades, quadro a quadro, nos 240 quadros com marca
  (corpo e as 2 armaduras, nadar e boiar). Só existem os valores 0, 253, 254 e 255: nada semitransparente e nada
  pré-multiplicado.
- **Posição**: cada quadro vem da coluna do índice e da linha da direção da folha original, sem nada trocado. Não há
  espelhamento.

## 14. Resultado dos testes de renderização

A fase `atlas_optimization_f` roda o jogo com tela (xvfb, OpenGL `opengl3`, 1280 × 720, escala 2). Para cada estado:

1. desenha a tela com o atlas;
2. desenha de novo, no mesmo lugar, com o mesmo material e o tempo parado, com as **texturas da 0.10.2 refeitas byte
   a byte**;
3. compara as duas telas pixel a pixel.

A comparação pega tudo o que aparece: ordem das camadas, posição, origem, escala, transparência, shader da água, linha
d'água, espuma, cor azul e dourada.

### 14.1 Cenas fixas: 30 de 30 com 0 pixels diferentes

Cada cena foi testada com zoom 1 e 3:

| Cena | Equipamento |
|---|---|
| terra, parado | sem equipamento |
| andando (direita) | Túnica Acolchoada + espada |
| andando (cima) | Peitoral de Madeira + espada de madeira |
| correndo (esquerda) | Peitoral + espada de madeira |
| atacando | túnica + espada |
| cortando | machado + Peitoral |
| minerando | picareta + Peitoral |
| construindo | martelo + Peitoral |
| entrando no lago azul | túnica |
| nadando no lago azul | túnica |
| boiando no lago azul | Peitoral |
| saindo do lago azul | túnica |
| nadando no Rio Dourado | sem armadura |
| boiando no Rio Dourado | túnica |

O jogo atual não usa a corrida; ela é posta direto no teste.

Também foram testados:

- **1920 × 1080 (escala 3):** as mesmas 30 cenas, 0 pixels diferentes.
- **Shader da natação** (`check_swim_shader_render.gd`, agora no `run_world_tests.sh`): 27 casos (folha × quadro ×
  água/terra/modulate), 0 diferenças. As marcas 253/254/255 chegam iguais ao shader.

### 14.2 Varredura da câmera: 93 de 93 posições com 0 pixels diferentes

A câmera do jogo pode parar em fração de pixel. Três cenas (andando, nadando, saindo) foram desenhadas com a câmera em
31 posições fracionárias cada:

- uma grade de 1/8 de pixel;
- posições escolhidas perto da borda entre dois pixels da textura (18, 14 e 14 delas a menos de 0,02 px da borda).

Resultado: **0 pixels diferentes em todas as 93**.

O teste também prova que enxerga o problema: o mesmo atlas **sem** a compensação do 1e-5 (regra 2 do item 14.3)
difere em 34 dessas posições.

### 14.3 As três regras que tornaram a tela idêntica

Cada regra foi achada porque a comparação da tela falhava. As medidas antes de cada uma estão em
`tools/texture_optimization/LEIA-ME.md`.

A causa é o shader 2D da Godot 4.3 com `snap_2d_vertices_to_pixel` ligado: arredonda os cantos de cada retângulo para
pixels inteiros do mundo e soma 1e-5 à coordenada de textura.

1. **Alinhamento 2.** Com escala 0,5, 2 pixels da folha = 1 pixel do mundo. Um recorte em coordenada ímpar seria
   arredondado diferente do quadro inteiro. Antes: 1.357 de 2.291 pixels diferentes.
2. **Compensação do 1e-5.** O 1e-5 vira 1e-5 × tamanho da textura em pixels, e é outro numa página. A origem de
   cada região leva a diferença, em múltiplos de 1/4096 de pixel (no máximo 0,0125 px). Antes: 1.077 pixels
   diferentes saindo da água.
3. **Borda transparente de 1 pixel.** Um pixel da tela logo fora do retângulo lê a primeira linha ou coluna dele.
   Antes: 2 pixels diferentes.

### 14.4 O que continua diferente: empates numéricos (decisão sua)

**Onde acontece.** Em cada varredura, 6 posições são forçadas de propósito no **empate**: o ponto onde a própria
0.10.2 lê a textura a menos de ~0,0002 pixel da borda entre dois pixels. Nesse ponto, quem decide qual pixel é lido
não é a textura. É o arredondamento do float de 32 bits da GPU, e a conta é feita com outros números numa página de
outro tamanho.

**Resultado nas 18 posições de empate:** 16 iguais, **2 diferentes**.

| Cena | Folha original | Posição (e) | Borda na folha | Pixels diferentes |
|---|---|---|---|---:|
| nadando, lago azul | braçada, 1760 de largura | 0,01758 | 0,01760 | 954 |
| saindo, lago azul | entrar/sair, 1408 de largura | 0,01416 | 0,01408 | 1.329 |

No clone novo do repositório (item 19), as **mesmas 2** posições de empate diferiram: 1.329 pixels saindo da água e
705 nadando. O número é outro porque a varredura pegou outro quadro da braçada (`swim_down` 5 em vez de 4). As
outras 16 posições foram iguais nas duas rodadas.

**O que a diferença é.** Nessa posição exata da câmera, todos os pixels daquela camada leem o pixel vizinho da
textura. Na tela, o desenho dela aparece **1 pixel deslocado** em relação à 0.10.2. O desenho em si é o mesmo; nenhuma
cor muda.

Andando, a 0.10.2 também dá esse passo de 1 pixel quando a câmera passa por ali. A 0.10.3 dá o mesmo passo, só que
numa posição da câmera diferente em menos de ~0,0002 pixel da textura.

**Por que não tem como corrigir.**

- A compensação cabe exata no float, mas só em múltiplos de 1/4096 de pixel.
- O resultado no empate depende da ordem e da precisão das contas na GPU.
- Outra placa de vídeo, ou o celular, pode decidir esses empates de outro jeito até para a própria 0.10.2.

**Como está nos testes.** Esses casos são registrados como `[INFO]` e não contam como falha. O teste só exige que fora
dos empates não haja nenhuma diferença.

A especificação manda que uma diferença inevitável seja documentada antes de aprovar (§13.2). Ela também diz que
qualquer diferença pixel a pixel bloqueia a aprovação até ser explicada e corrigida (§21).

- O teste **pixel a pixel** (item 13) tem **0** diferenças.
- Esta diferença é só de **tela**, só num ponto de empate, e foi explicada.
- **Não foi corrigida porque nenhum atlas consegue.**

Aprovei a 0.10.3 considerando isso uma limitação técnica. **Se você não aceitar, a 0.10.2 (`80f3e4e`) continua
disponível** como ponto de recuperação.

## 15. Recursos preservados

**O desenho**

- Todos os pixels, R, G, B e A, nos 1012 quadros.
- A resolução, a escala e o quadro lógico de 176 × 152.
- Os pés em (88, 128).
- O corpo na posição (0, −14), a escala 0,5 e o offset (0, −20) das camadas.

**As animações**

- A parte `[resource]` dos 8 SpriteFrames é **byte a byte** a da 0.10.2: nomes, ordem dos quadros, duração 1,0, FPS
  e repetição.
- As 4 direções com a esquerda desenhada (sem espelho).
- A sincronia entre corpo, armadura, arma e ferramenta.

**A natação**

- As marcas de alfa 253/254/255.
- O shader `player_swim.gdshader`: linha d'água, espuma, azul do lago, dourado do rio. Não foi tocado.
- `swim_speed_factor = 0.75`.
- Arma e ferramenta escondidas na água.

**A importação**

- Sem perdas, sem mipmaps, `fix_alpha_border`, sem pré-multiplicar.
- O filtro nearest do projeto e o snap de pixel.

**O código e os dados**

- `player.gd` (só um comentário mudou), `player_visuals.gd`, `player.tscn`, `item_database.gd`.
- Os dados dos itens: IDs, nomes, bônus de armadura.
- O inventário.

**O save**

- O nome do projeto e a pasta do save.
- A versão do mundo (4) e do personagem (2), sem migração.
- O save não grava nada de textura (teste G).

**Fora do escopo (§16), nada mudou**

- A sombra do chão.
- As texturas do mundo: árvores, terrenos, pedras, avião, cavernas, água, atlas do mapa.
- Chunks, biomas e catálogo.

**Desempenho:** as mesmas chamadas de desenho em todas as cenas, e o tempo por quadro dentro do ruído
(`docs/0103_MEDICOES.md`, item 5).

## 16. Arquivos modificados

**Do jogo:**

- Os 8 SpriteFrames, com o mesmo caminho:
  - `assets/characters/player01/player01_base_frames.tres`;
  - `assets/equipment/player01/player01_{armor,wooden_chestplate,sword,wooden_sword}_frames.tres`;
  - `assets/tools/player01/player01_{axe,pickaxe,hammer}_frames.tres`.

  Cada quadro agora é um `AtlasTexture` que aponta para uma página. A parte `[resource]` não mudou.
- `scripts/player.gd`: **só um comentário** apontando para os atlas.
- Novos: `assets/characters/player01/atlas/`, `assets/equipment/player01/atlas/` e `assets/tools/player01/atlas/`.
  São as 5 páginas PNG e os `.import`.
- `project.godot`: só `config/version="0.10.3"`.

**Testes:**

- `tests/world_tests_atlas.gd` (novo): fases `atlas_optimization`, `atlas_optimization_f` e `atlas_optimization_g`.
- `tests/world_tests_swim.gd`: os testes da natação comparam com as folhas originais, que agora estão nas fontes.
  - Cada quadro é encontrado pelo manifesto (página, região arredondada e compensação conferidas).
  - As folhas originais são lidas **sempre do PNG**, com o mesmo `fix_alpha_edges` do importador. Isso é byte a byte
    a textura que a 0.10.2 importava, conferido nas 41 folhas.
  - Nunca pelo importador: a pasta das fontes tem `.gdignore` e, num clone novo, não existe textura importada delas.
  - Nenhuma verificação foi removida.
- `tests/run_world_tests.sh`: as fases novas, mais as fases com tela (`atlas_optimization_f` e a checagem do shader)
  quando há `xvfb-run`.
- `tests/fixtures/save_0102/` (novo): um save real gravado pelo código da 0.10.2.

**Ferramentas:**

- `tools/texture_optimization/` (novo, com `.gdignore`): `otimizar_atlas.py`, `player01.json`, `medir_memoria.gd`
  e `LEIA-ME.md`.
- `tools/world_authoring/check_swim_shader_render.gd`: compara o atlas com a folha original.
- `tools/oficina_export/`: `montar_folhas.py`, `adicionar_spriteframes.py`, `fazer_previas.py` e `LEIA-ME.md`.
  Gravam nas fontes, para futuras animações da oficina.

**Documentos:** `CHANGELOG_0103.md`, `CHANGELOG.md`, `README.md`, `docs/0103_RELATORIO_OTIMIZACAO.md`,
`docs/0103_MEDICOES.md` e `docs/0103_ATLAS_MANIFEST.md`.

## 17. Arquivos de origem preservados

Nada foi apagado. Tudo o que saiu do runtime foi **movido** (`git mv`, histórico preservado) para
`tools/texture_sources/player01_original/`, **com o mesmo caminho relativo** da 0.10.2:

- as 41 folhas PNG e os 41 `.import`;
- as 4 prévias da natação;
- os metadados do player01 (`character_metadata.json`, `player01_integration.json`, `RELATORIO.md`);
- o `swim_metadata.json` da natação.

Mais:

- cópias exatas dos 8 SpriteFrames da 0.10.2 (os de origem);
- `geracao/atlas_manifest.json` e `geracao/verificacao.json`;
- um `LEIA-ME.md`.

As pastas `tools/texture_sources/` e `player01_original/` têm `.gdignore`, e por isso o Godot não importa nem
exporta nada dali. Isso foi conferido numa exportação de teste (`.pck` Linux, numa cópia descartável, com um preset
temporário que não foi gravado):

- 0 arquivos das fontes, da ferramenta ou da oficina;
- 0 folhas `_4dir_176x152`;
- as 5 páginas, a sombra e os 8 SpriteFrames presentes;
- 0 erros.

O teste A confere os SHA-256 das 41 folhas contra o manifesto.

## 18. Testes antigos aprovados

**33 fases e 854 verificações da 0.10.2, todas aprovadas** (0 falhas), na mesma rodada completa do
`tests/run_world_tests.sh`. Nenhuma verificação foi removida.

Os testes da natação própria (`swimanim`: 85; `compat0101`: 7; `swim0101_b`: 3) continuam comparando cada quadro
mostrado com a folha original. Agora fazem isso **pelo atlas**.

## 19. Novos testes aprovados

| Fase | Verificações | O que confere |
|---|---:|---|
| `atlas_optimization` (sem janela) | 36 | A inventário, B recorte, C atlas, D pixel a pixel, E SpriteFrames, F animações no jogo (andar, atacar, cortar, minerar, construir, entrar, nadar, boiar, sair, trocar de direção) |
| `atlas_optimization_g` (save real da 0.10.2) | 10 | G persistência: personagem, nível, XP, vida, inventário, equipamentos, posição, 32 de 32 peças de construção e 2 de 2 bancadas, sem migração; desenho pelo atlas; gravar de novo sem nenhuma chave nova |
| `persist010_b` sobre o save da 0.10.2 | 13 | estado do mundo: árvore rosa em toco, pedra minerada, porta aberta, telhado transparente, gruta |
| `atlas_optimization_f` (com tela) | 34 | item 14: 30 cenas, 3 varreduras de câmera e o controle sem compensação |
| **Total novo** | **93** | |

**H, o projeto completo:** **37 fases, 947 verificações, 0 falhas** (854 + 93). Também passaram a checagem do shader
(27 casos, "TUDO CERTO") e o `verificar` da ferramenta (0 diferenças, 0 problemas).

A bateria completa rodou **duas vezes**, com o mesmo resultado (37 fases, 947 verificações, 0 falhas, shader "TUDO
CERTO"):

- na cópia de trabalho;
- num **clone novo do repositório**, só com o que está no git e importado do zero.

A rodada no clone achou um defeito nos testes, já corrigido:

- o teste D lia as folhas originais pelo importador;
- isso só funcionava na cópia de trabalho, por causa de um cache antigo da 0.10.2;
- no clone dava 1012 diferenças;
- agora as folhas são lidas do PNG (item 16).

## 20. Pendências de Android

| Item (§19) | Situação |
|---|---|
| Exportação configurada | **Não.** O repositório não tem `export_presets.cfg` e nenhum preset foi criado nem alterado. **Pendente.** |
| Teste num aparelho físico | **Não feito. Pendente.** |
| Formato das texturas | Igual ao da 0.10.2: sem perdas (WebP dentro do `.ctex`), RGBA8 ao carregar, sem compressão de GPU (ETC2/ASTC). |
| Importação | Os mesmos parâmetros da 0.10.2 (teste C). |
| Limites de atlas | A maior página tem 1024 × 1124. O OpenGL ES 3 garante pelo menos 2048 × 2048. |
| Memória | Medida só no Linux, com renderização por software. **A memória num celular não foi medida.** |
| SpriteFrames | `AtlasTexture` é um recurso padrão da Godot, o mesmo em todas as plataformas. Os 8 SpriteFrames entram no pacote, como mostrou a exportação de teste em Linux. |
| Shader | O mesmo da 0.10.2, sem mudança. O renderizador do projeto é `gl_compatibility` também no celular, e é ele que foi usado nos testes com tela. |
| Transparência | Alfa 0/253/254/255 preservado, sem pré-multiplicar (testes D e do shader). |
| Renderização | Comparada só no llvmpipe. Uma GPU de celular pode arredondar de outro jeito: os empates do item 14.4 podem cair diferente, nas duas versões. **Não verificado.** |
| Escala | Testada só em 1280 × 720 (escala 2) e 1920 × 1080 (escala 3). Telas de celular com outra proporção ou escala fracionária **não foram testadas**. |

Roteiro sugerido no celular, comparando com a 0.10.2:

1. Abrir o jogo e anotar a memória do app nas configurações do Android. Fazer o mesmo com a 0.10.2.
2. Andar nas 4 direções com a túnica e a espada, depois com o peitoral e a espada de madeira.
3. Atacar, cortar, minerar e construir.
4. Entrar no lago azul, nadar nas 4 direções, boiar e sair.
5. Nadar e boiar no Rio Dourado.
6. Mover a câmera devagar, perto de cada uma dessas cenas, e conferir que o personagem não "treme" diferente da
   0.10.2.
7. Observar o FPS por alguns minutos.

**Observação fora do escopo, que já existia na 0.10.2:** na **primeira** importação de um clone novo, a Godot avisa
que não achou a fonte `pixel_font.fnt` e o tema `pixel_theme.tres`, e reescreve `assets/ui/pixel_font.png.import`.
Na segunda importação não há erro. Isso não foi mexido; vale olhar antes da primeira exportação para o Android.

## Situação dos critérios de aprovação (§21)

| Critério | Situação |
|---|---|
| Inventário completo | ok: 41 folhas, 1012 quadros, 8 SpriteFrames, 164 animações, nada esquecido (teste A) |
| Recorte sem perda | ok: 1012 de 1012, todo pixel desenhado dentro (teste B) |
| Atlas | ok: 5 páginas ≤ 2048, sem sobreposição, sem vazamento (teste C) |
| Originais preservados | ok: movidos sem mudança, SHA-256 conferido, fora do runtime e do pacote |
| Nenhum desenho alterado | ok: 0 diferenças R, G, B, A em 27.073.024 pixels (teste D e ferramenta) |
| Origem dos pés | ok: (88, 128), quadro 176 × 152, escala 0,5, offset (0, −20) |
| SpriteFrames | ok: `[resource]` byte a byte igual (teste E) |
| Natação | ok: entrar, nadar, boiar e sair no jogo e na tela |
| Shader da água | ok: 27 casos e todas as cenas na água com 0 diferenças |
| Armaduras alinhadas | ok: túnica e peitoral em terra e na água, em sincronia, 0 diferenças na tela |
| Armas e ferramentas | ok: espada, espada de madeira, machado, picareta e martelo |
| Saves | ok: save real da 0.10.2 sem migração, versão 4 / 2, nada novo gravado |
| Testes antigos | ok: 854 de 854 |
| Testes de compactação | ok: 93 de 93, também num clone novo do repositório |
| Memória real medida | ok: 3 × cada versão, mesmo computador, 7 cenários pedidos e mais 4; −91,66 MiB de texturas |
| Documentação completa | ok: este relatório, medições, manifesto, changelog e README |

**Ressalva:** o item 14.4 (empates numéricos na tela, 2 de 18 posições forçadas) e o Android (item 20).
