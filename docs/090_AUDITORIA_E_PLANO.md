# 0.9.0 — Complete World Redesign: auditoria e plano

Escrito **antes** de qualquer mudança no código, sobre o commit `78a3e71` (0.8.0). O ponto de recuperação da 0.7.1
continua no histórico (commit `108aca6`; a tag `v0.7.1-baseline` existe só na cópia local) e não é carregado pelo jogo.

## 1. Onde o mapa de teste (0.7.1) entra no jogo hoje

| Onde | O que faz | Destino na 0.9.0 |
|---|---|---|
| `scripts/world.gd` `_ready` | `_fill_layer(ground/objects/canopy, MapData...)`: desenha o mapa antigo nas 3 camadas de tiles | **removido** |
| `scripts/world.gd` `_convert_map_trees` | converte as 85 árvores desenhadas no mapa antigo em recursos (`map_trees.gd` + `tree_placements.gd`) | **removido** |
| `scripts/world.gd` `_collect_legacy_solids` + `_legacy_solid` | tiles sólidos do mapa antigo (cercas, placas, pedras) → `MapSource.extra_solid` → colisão da navegação | **removido** |
| `scripts/world.gd` `MapData.SLIME_SPAWNS` | 4 slimes nas posições do mapa antigo | slimes mantidos (combate e XP são da 0.7.1), em **marcadores novos** do mundo novo, longe do avião |
| `scripts/world.gd` `MapData.TILE_SIZE` | conversões tile ↔ pixel | constante própria (32), sem `MapData` |
| `scripts/world.gd` linha 717 | colocação de bancadas consulta a camada `Objects` | **removido** (a camada deixa de existir) |
| `scenes/world.tscn` | camadas `Ground`, `Objects`, `Canopy` (tileset do mapa antigo) + `Oak_01..04` e `Stone_01..03` fixos | camadas e os 7 recursos fixos **removidos** da cena |
| `scripts/building/building_system.gd` | limites de construção de reserva = `MapData.WIDTH/HEIGHT` | **removido** (a área vem sempre do mundo) |
| `scripts/world/map_source.gd` | `legacy_tiles`, `is_legacy_tile`, `extra_solid` | **removidos** |
| `scripts/world/data/map_definition.gd` | `legacy_rect` | **removido** (os `.tres` são regenerados sem ele) |
| `scripts/world/object_scatter.gd` | não espalha nada sobre o mapa antigo | **removido** |
| `scripts/world/terrain_painter.gd` / `chunk_manager.gd` | não pinta terreno sob o mapa antigo | **removido** |
| `scripts/world/world_navigation.gd` | marca `extra_solid` como bloqueado | **removido** |
| `scripts/world/debug/world_debug_overlay.gd` | desenha o retângulo do mapa antigo no minimapa | **removido** |
| `tools/world_authoring/benchmark_world.gd` | passa `legacy_tiles` ao pintor | **removido** |
| `data/world/maps/overworld.tres` | `legacy_rect (0,0,40,28)`, `origin_pixel (172,178)`, `spawn_tile (12,18)`, região "Vale Inicial" | **regenerado** do zero |
| `data/world/biomes/starting_valley.tres` + `world_config.tres` | bioma criado só para cercar o mapa antigo | **retirado** da configuração; o arquivo é apagado |
| `tools/world_authoring/generate_world.py` | `SIZE 384`, `LEGACY`, `ORIGIN`, estradas a partir do mapa antigo, grama forçada, `vale_inicial`, `starting_valley`, início `(12,18)`, `legacy_rect` | **reescrito** (geografia nova) |
| `scripts/map_data.gd`, `scripts/world/map_trees.gd`, `scripts/world/tree_placements.gd` | só existem para o mapa antigo | **apagados** do projeto (continuam no histórico do Git) |

Arquivos que **continuam** porque não são do mapa de teste: `assets/tilesets/medieval_tileset.png` (arte original
usada pelos terrenos grama/terra/areia/estrada e pelas rochas da 0.8.0) e os carvalhos/depósito de pedra originais
(`data/resources/oak_tree*.tres`, `stone_deposit.tres`), que passam a nascer só pelo espalhamento dos biomas.

## 2. O que o save guarda do mapa antigo

| Parte | Conteúdo | Na migração |
|---|---|---|
| `world_save.json` → `nodes` | os 92 registros dos recursos do mapa antigo (85 árvores convertidas + 7 da cena) | **arquivados** (fora do carregamento) |
| `world_save.json` → `structures` | bancadas e peças de construção, em coordenadas do mapa antigo | **arquivadas**: não aparecem no mundo novo |
| `user://world/demo_world/overworld/*.json` | registros da superfície 0.8.0 (`overworld:t_x_y`): a geografia mudou, então o mesmo ID agora seria outra árvore | pasta **arquivada** inteira (renomeada), nada é aplicado ao mundo novo |
| `user://world/demo_world/cave_*/*.json` | rochas mineradas nas cavernas | **mantidas**: as cavernas por dentro não mudam |
| `world_save.json` → `player` | mapa/posição/volta da caverna | **refeito**: o jogador vai para o local do acidente, uma vez |
| `save_game.json` | inventário, XP, nível, atributos, equipamentos, configurações | **intocado** (não guarda posição) |

**Conflito de coordenadas achado:** as cavernas estão montadas nos tiles globais x 800–1088, y 0–72, e os IDs e os
arquivos delas usam essas coordenadas. Um mundo de 1024 tiles começando em (0,0) passaria por cima delas.
Decisão: **as cavernas ficam onde estão** (assim o progresso salvo nelas continua válido) e a superfície nova é
montada a partir do tile global **(0, 128)**. Na superfície, tile global = pixel da imagem + (0, 128).

## 3. As suas imagens (analisadas antes de usar)

| Arquivo enviado | Tamanho | O que é | Achados |
|---|---|---|---|
| 1000057163.png | 2172 × 724 | 1 carvalho, 5 estados | árvore com ~650 px de altura: 13 vezes o personagem na tela |
| 1000054936.jpg | 1290 × 860 | 8 tipos de rocha × 5 tamanhos | JPG: **sem transparência**, fundo cinza-esverdeado (189,198,193) com sombra |
| 1000057165.png | 2172 × 724 | 16 espécies × 5 estados | ~110 × 150 px por árvore |
| 1000057164.png | 2172 × 724 | 4 espécies × 5 estados | **sem transparência real**: o quadriculado do fundo está desenhado na imagem |
| 1000057166.png | 2172 × 724 | 24 espécies × 5 estados | ~95 × 100 px por árvore |
| 1000057167.png | 1672 × 941 | 16 tipos de rocha × 5 tamanhos | rochas encostadas umas nas outras |
| 1000057168.png | 1672 × 941 | 16 tipos de rocha × 5 tamanhos (com grama) | idem |

Medições:
- **Nenhuma** das imagens PNG tem pixel 100% opaco: o "opaco" tem transparência 250–253. Entre 20% e 60% dos pixels
  visíveis são quase invisíveis (alfa < 64): é a névoa/halo colorido ao redor dos desenhos.
- As cores mudam pixel a pixel: **não é pixel art ampliada por um fator inteiro**, então não existe um tamanho
  "original menor" para recuperar.
- O personagem tem 98 px de altura no arquivo, mas aparece em 0,5× (≈ 49 px na tela). As árvores das folhas de 16 e
  de 24 espécies cabem no formato que você definiu na 0.8.0 (células de 128 × 160) **sem redimensionar**.

Decisões (aplicadas só em cópias; **os originais ficam guardados sem mudança** em `source/`):
1. **Tamanho:** 1:1, sem redimensionar. **Exceção:** o carvalho grande (1000057163.png) é reduzido a 1/4 (fator
   inteiro, média de 4 × 4 pixels). Em 1:1 ele teria 20 tiles de altura.
2. **Transparência:** alfa ≥ 128 vira opaco e o resto vira transparente. Isso tira o halo e a névoa e deixa os pixels
   nítidos; as cores dos pixels que ficam não mudam.
3. **1000057164.png:** o quadriculado é retirado a partir das bordas (só as cores do quadriculado ligadas ao fundo).
4. **1000054936.jpg:** o fundo cinza e a sombra dele são retirados a partir das bordas. JPG tem ruído de compressão
   perto do contorno; o resultado é conferido numa imagem antes de usar.
5. **Recorte:** as folhas não seguem uma grade exata (estados encostados, folhas caindo soltas). O recorte acha cada
   desenho pelo canal alfa e separa por colunas vazias. Onde dois desenhos se encostam, separa no ponto mais estreito
   perto da posição esperada, e pedaços soltos (folhas, lascas) vão para o desenho mais próximo.

### Estados (todas as árvores e todas as pedras quebram)
- **Árvores**, 5 imagens: inteira → com corte → sem folhas (muito danificada) → **caindo** (usada na animação da
  queda) → toco. Vida e madeira pelo tamanho, como na 0.8.0 (pequena 2/2, média 3/3, grande 5/5, gigante 8/8).
- **Rochas**, 5 tamanhos = estágios da quebra. Cada golpe diminui a rocha até virar o monte de pedrinhas do fim
  (esgotada, sem colisão). Para ter rochas de vários tamanhos no mundo, cada tipo gera espécies que **começam** em
  tamanhos diferentes: a grande começa no 1º desenho, a média no 2º, a pequena no 3º. Vida e pedra crescem com o
  tamanho; a colisão encolhe junto com o desenho.
- Para isso, `ResourceNodeData` ganha campos **opcionais**: estágios de dano, imagem da queda e colisão por estágio.
  Vazios = comportamento da 0.8.0, então os carvalhos e rochas antigos continuam iguais.

### Árvores antigas
Ficam todas (carvalhos originais e as 4 provisórias da 0.8.0). As suas espécies são **acrescentadas** aos biomas,
sem `"replaces"`.

## 4. Mundo novo (1024 × 1024 tiles)

Geografia nova, sem nada da 0.8.0:
- **Norte:** região fria e montanhas nevadas, com pinheirais logo abaixo.
- **Leste:** uma cordilheira de norte a sul, com terreno rochoso e um lago de montanha.
- **Sudeste:** região seca, com afloramentos de pedra.
- **Sudoeste:** litoral com floresta tropical e praia.
- **Oeste e centro-oeste:** a grande floresta temperada, com miolo de floresta muito densa.
- **Centro:** grandes planícies com árvores esparsas.
- **Água:** um rio principal do norte ao mar do sul, afluentes e 6 lagos.
- **Exploração:** clareiras naturais espalhadas, lugares marcados e um bosque das árvores coloridas.

**Local do acidente:**
- **Onde:** no meio da floresta do oeste (não no centro do mapa).
- **Clareira:** a queda abre uma clareira de forma natural, sem estrada, cerca ou construção.
- **Avião:** com cerca de 22 × 12 tiles, montado por partes. A fuselagem quebrada em duas e a cauda ordenam por Y e
  têm colisão; as asas no chão ficam abaixo do jogador e também têm colisão; destroços espalhados.
- **Arte:** **provisória e marcada como provisória** (feita por mim, no tamanho certo), trocável depois pelo PNG
  final no mesmo caminho, sem refazer a região.
- **Início:** um marcador próprio na clareira, fora de qualquer colisão.

**Cavernas:** as 3 cavernas continuam iguais por dentro. As entradas mudam de lugar: uma na encosta perto da
floresta inicial, uma na cordilheira do leste e uma nas montanhas do norte.

## 5. Save versão 4

1. Ao abrir um save versão 2 (0.7.1) ou 3 (0.8.0), **antes** de qualquer gravação:
   - copia `world_save.json` para `world_save_v<n>_pre090_backup.json`;
   - renomeia a pasta da superfície para `user://world/demo_world/_pre090/overworld`.
2. Os registros do mapa antigo (`nodes`) e as estruturas (`structures`) vão para o arquivo
   `user://world/demo_world/_pre090/archived_world.json` e saem do carregamento.
3. O jogador vai para o ponto de início do local do acidente.
4. Grava a versão 4. Nas próximas aberturas nada disso se repete, e a posição salva vale normalmente.
5. `save_game.json`, `config/name`, `world_id` e os caminhos **não mudam**.

## 6. Testes planejados (Godot 4.3, sem janela, pasta de testes separada)

| Teste | O que confere |
|---|---|
| A | nenhum nó, camada, colisão, região ou bioma do mapa antigo |
| B | 1024 × 1024, biomas, rios e lagos (pelo validador) |
| C | início perto do avião, andável, colisões do avião |
| D | suas espécies nos biomas junto das antigas; recortes sem redimensionar (exceto o 1/4 documentado) |
| E | persistência: cortar, minerar, descarregar, cavernas, reabrir |
| F | migração com saves **gerados pelo código real** da 0.7.1 e da 0.8.0; inventário, equipamentos, construção, telhados |

Desempenho: as medições são refeitas com o mapa novo; as da 0.8.0 não valem para ele. Nada disso substitui o teste no
aparelho Android.

---

## 7. Depois da implementação: o que ficou diferente do plano

Esta seção foi escrita depois. O resto deste documento é o plano original, sem mudanças.

- **Recorte das folhas (seção 3, item 5).** Separar por colunas vazias não bastou. Ficou assim:
  - cada desenho é achado pelo canal alfa;
  - onde dois desenhos se encostam, o corte segue a **costura** mais barata. A costura passa por pixels transparentes
    ou escuros do contorno e desvia 1 px por linha no máximo;
  - nas duas folhas de rochas cinzentas, os 5 tamanhos de cada tipo estão todos encostados. Os 4 cortes são
    escolhidos juntos, e a área de cada tamanho tem que diminuir;
  - cada desenho é copiado, só com os pixels dele, para um **atlas** próprio. Os PNG originais não são lidos pelo jogo.
- **Árvores (seção 3, "Estados").**
  - O desenho "caindo" é usado no efeito de queda, apoiado na ponta da raiz.
  - O toco é o 5º desenho da sua folha.
  - Os estágios seguem a vida: inteira com vida cheia; depois "com corte"; depois "sem folhas".
- **Bioma das cavernas: NÃO mudou.** As suas pedras **não** foram postas nas cavernas. O conteúdo de cada caverna é
  gerado pela posição. Se uma espécie nova entrasse no sorteio, a mesma posição podia virar outra pedra, e as pedras
  mineradas salvas nas cavernas (que a migração mantém) deixariam de bater. As suas pedras estão na superfície.
- **Construções dentro das cavernas.** A migração mantém estruturas que estejam dentro das cavernas. Na 0.8.0, porém,
  não dá para construir nelas: a tentativa com o código real da 0.8.0 foi recusada. Então, na prática, todas as
  construções antigas são arquivadas.
