# 0.9.0 — Complete World Redesign: relatório final

Feito em cima do commit `78a3e71` (0.8.0), na branch `claude/exciting-gates-7vdupq`.

Ordem do trabalho:
1. auditoria e plano, **antes** de mudar qualquer arquivo: `docs/090_AUDITORIA_E_PLANO.md`;
2. remoção do mapa antigo;
3. mundo novo;
4. as suas imagens;
5. migração do save;
6. testes.

O ponto de recuperação da 0.7.1 continua no histórico do Git: commit `108aca6` ("Baseline: Projeto Medieval Prototipo
0.7.1"), presente na branch `claude/exciting-gates-7vdupq` no GitHub. A tag `v0.7.1-baseline` existe só na cópia local
do repositório neste ambiente; ela não foi enviada, porque só envio a branch de trabalho. O ponto da 0.8.0 também
continua: commit `78a3e71`.

> **Onde foi testado:**
> - **Na Godot 4.3** (Linux na nuvem, sem janela) rodaram os testes automáticos, o validador do mundo, o medidor de
>   desempenho e as capturas de tela.
> - **Nada foi testado num aparelho Android nem dentro do editor.** Tudo o que depende do celular está no item 14.

Capturas de tela: `docs/090_capturas/` (o mapa inteiro, o início, o avião, florestas, estágios da árvore e da pedra).

---

## 1. Como o mapa antigo foi removido

O mapa de teste da 0.7.1 saiu **do jogo**. Não foi só escondido nem coberto. O que foi removido:

| O que era | Onde estava | Destino |
|---|---|---|
| 3 camadas de tiles: `Ground` (1120 tiles), `Objects` (cercas, placas, pedras, troncos) e `Canopy` (copas) | `scenes/world.tscn` | **removidas da cena** |
| 7 recursos fixos (`Oak_01..04`, `Stone_01..03`) | `scenes/world.tscn` | **removidos da cena** |
| 85 árvores desenhadas no mapa, convertidas em recursos (`oak_map_*`) | `scripts/world.gd` + `map_trees.gd` + `tree_placements.gd` | conversão **removida**; os 2 arquivos **apagados** |
| Colisões do mapa antigo: cercas, placas e pedras sólidas (`extra_solid`) | `world.gd` → `map_source.gd` → `world_navigation.gd` | **removidas** |
| Os dados do mapa (`MapData`: tamanho, tiles, 4 posições de slime) | `scripts/map_data.gd` | arquivo **apagado** |
| Área reservada `legacy_rect` (40 × 28): sem terreno novo, sem árvores, retângulo no minimapa | `map_definition.gd`, `map_source.gd`, `object_scatter.gd`, `terrain_painter.gd`, `chunk_manager.gd`, painel de depuração, medidor | **removida** em todos |
| Bioma `starting_valley` (cercava o mapa antigo) | `data/world/biomes/starting_valley.tres` + `world_config.tres` | retirado da configuração; arquivo **apagado** |
| Região "Vale Inicial", origem e início antigos | `data/world/maps/overworld.tres` | mapa **regenerado do zero** |
| Reserva de construção com o tamanho do mapa antigo | `scripts/building/building_system.gd` | **removida** |

**Como foi conferido** (teste A, automático, no jogo de verdade):
- os 4 arquivos não existem mais;
- a cena do mundo não tem nenhuma camada de tiles nem recurso fixo;
- a única camada de tiles do mundo é a dos chunks do terreno novo;
- nenhum recurso com ID do mapa antigo é criado;
- o bioma `starting_valley`, a região e o marcador "Vale Inicial" e o campo `legacy_rect` não existem;
- o código do mundo não cita mais `MapData`, `legacy_*`, `extra_solid`, `map_trees` nem `tree_placements`.

Não existe uma camada do mapa antigo por baixo do terreno novo.

## 2. Quais arquivos ainda continham referências ao mapa antigo

A auditoria (feita antes das mudanças) achou referências em:
- `scripts/world.gd`, `scenes/world.tscn`, `scripts/map_data.gd`;
- `scripts/world/map_trees.gd`, `scripts/world/tree_placements.gd`, `scripts/world/map_source.gd`;
- `scripts/world/data/map_definition.gd`, `scripts/world/object_scatter.gd`, `scripts/world/terrain_painter.gd`;
- `scripts/world/chunk_manager.gd`, `scripts/world/world_navigation.gd`, `scripts/world/debug/world_debug_overlay.gd`;
- `scripts/building/building_system.gd`, `scripts/building/building_grid.gd`;
- `tools/world_authoring/benchmark_world.gd`, `tools/world_authoring/generate_world.py`;
- `data/world/maps/overworld.tres` (e as 3 cavernas, que tinham o campo `legacy_rect` vazio);
- `data/world/biomes/starting_valley.tres` e `data/world/world_config.tres`;
- os saves: a seção `nodes` do mundo e as construções em coordenadas do mapa antigo.

**Depois da 0.9.0**, a busca por `MapData`, `legacy_rect`, `legacy_tiles`, `extra_solid`, `starting_valley`,
`Vale Inicial`, `map_trees`, `tree_placements` e `oak_map_` no código, nas cenas e nos dados só encontra:
- **o teste A**, que procura essas palavras para provar que sumiram;
- **`data/resources/oak_tree_map_a.tres` e `oak_tree_map_b.tres`**: são as duas espécies de carvalho com a arte
  **original** do jogo. O "map" é só o nome dos arquivos de imagem (`oak_map_a_*.png`). Não são dados do mapa
  antigo: são as árvores que você pediu para manter, e nascem pelos biomas;
- **`tools/world_authoring/generate_placeholders.py`**, ferramenta da 0.8.0 que usa essas imagens originais como base
  das 4 árvores provisórias.

Os documentos e changelogs antigos continuam citando o mapa antigo, como registro histórico.

## 3. Quais referências foram removidas do sistema ativo

- Código:
  - em `world.gd`: `_fill_layer`, `_convert_map_trees`, `_collect_legacy_solids`, `_legacy_solid`, `MapData.SLIME_SPAWNS`,
    `MapData.TILE_SIZE` e a consulta à camada `Objects` na colocação da bancada;
  - em `MapSource`: `legacy_tiles`, `is_legacy_tile`, `extra_solid`;
  - `legacy_rect` em `MapDefinition`;
  - os desvios do mapa antigo no espalhamento, na pintura do terreno, nos chunks, na navegação, no painel de depuração
    e no medidor;
  - o limite de construção de reserva (`MapData.WIDTH/HEIGHT`).
- Cena: as 3 camadas e os 7 recursos. `scenes/world.tscn` ficou só com `World → Entities → Player`.
- Dados: o bioma `starting_valley` e o mapa `overworld.tres` antigo (regenerado).
- O que entrou no lugar, quando era preciso:
  - os slimes nascem em marcadores `ENEMY_SPAWN` do mapa novo;
  - o avião é um marcador `LANDMARK`;
  - a conversão tile ↔ pixel tem a constante própria do mundo (32).

## 4. Dimensão final do mundo

- **Superfície:** **1024 × 1024 tiles** = 32 768 × 32 768 px (tile de 32 px, mesma escala da 0.8.0).
  - Tiles globais x de 0 a 1023, y de 128 a 1151; em pixels, x de 0 a 32 767 e y de 4 096 a 36 863.
  - A superfície começa no tile global y = 128 para **não passar por cima das cavernas**, que continuam nos mesmos
    tiles da 0.8.0 (x 800–1088, y 0–72). Assim os IDs e os arquivos salvos delas continuam valendo.
- **Cavernas** (mapas separados, iguais por dentro):

  | Caverna | Tamanho | Tile global |
  |---|---|---|
  | Gruta do Bosque | 64 × 40 | (800, 0) |
  | Caverna da Montanha | 80 × 56 | (896, 0) |
  | Cavernas Profundas | 96 × 72 | (992, 0) |

O mapa **não** foi reduzido. O sistema de chunks continua o mesmo: 16 × 16 tiles, 4 096 chunks na superfície, só os
próximos ficam carregados.

## 5. Nova organização geográfica

Mapa inteiro: `docs/090_capturas/00_mapa_1024.png`. O círculo vermelho é o local do acidente; os pretos são as
entradas das cavernas.

Regiões, em tiles **do mapa** (0–1023; tile global = tile do mapa + (0, 128)):

| Região | Retângulo (x, y, largura, altura) | Biomas principais |
|---|---|---|
| Terras Geladas | 0, 0, 1024, 150 | região fria, neve |
| Montanhas do Norte | 300, 140, 400, 90 | montanhas |
| Pinheiral do Norte | 0, 150, 820, 190 | floresta de pinheiros |
| Cordilheira do Leste | 820, 150, 204, 650 | montanhas, paredões de pedra |
| Planalto Rochoso | 640, 330, 180, 110 | **planalto rochoso (bioma novo)** |
| Floresta do Oeste | 0, 340, 400, 360 | floresta temperada, miolo de floresta densa |
| **Local do Acidente** | 222, 446, 60, 46 | clareira dentro da floresta do oeste |
| Planícies Centrais | 400, 340, 420, 340 | planícies com árvores esparsas |
| Bosque Colorido | 585, 680, 80, 70 | **bosque colorido (bioma novo)** |
| Vale do Rio | 380, 680, 180, 344 | margens do rio |
| Costa Tropical | 0, 700, 380, 324 | floresta tropical e praia |
| Terras Secas | 560, 760, 464, 264 | região seca, afloramentos |

**Água:**
- um rio principal do norte ao mar do sul, com afluentes;
- 8 vaus para atravessar: Norte, do Meio, do Sul, da Costa, do Bosque, Oeste, da Cordilheira e do Lago;
- 6 lagos: do Norte, Azul, da Clareira, Grande, Congelado e o Oásis;
- mar em volta da ilha.

**Lugares marcados**, espalhados pelos 4 quartos do mapa e não no centro (o teste B confere):
- Coração da Floresta, Clareira Antiga, Mirante da Cordilheira, Pico Gelado;
- Planalto Rochoso, Bosque Colorido, Praia do Sul, Desfiladeiro Seco.

**Entradas das cavernas** (tiles globais):
- Gruta do Bosque (322, 537), na encosta perto da floresta inicial;
- Caverna da Montanha (842, 530), na cordilheira do leste;
- Cavernas Profundas (412, 296), nas montanhas do norte.

**Biomas:** são 11, contando 10 na superfície e o das cavernas. Os 2 novos são o **Planalto Rochoso** e o **Bosque
Colorido**; o `starting_valley` saiu.

**Florestas:**
- florestas densas com espécies misturadas e falhas naturais;
- árvores grandes e gigantes e pedras grandes só nascem onde cabem, numa grade própria, para não se amontoarem;
- clareiras desenhadas no mapa de densidade.

O validador (`tools/world_authoring/validate_world.gd`) confere que todos os lugares, entradas e vaus são alcançáveis
a pé a partir do início: 908 403 tiles alcançáveis. Ele também confere que as passagens das cavernas funcionam.

## 6. Coordenadas do avião

- **Marcador** `crashed_plane` (tipo LANDMARK): tile do mapa (239, 461) = **tile global (239, 589)**.
  - A origem do lugar fica no canto de cima/esquerda desse tile: **pixel (7648, 18848)**.
- **Área:** 22 × 12 tiles = 704 × 384 px, de (7648, 18848) a (8352, 19232).
  - Nos tiles globais, vai de x 239 a 260 e de y 589 a 600.
- **Disposição:** o nariz aponta para o oeste; o avião veio do leste. Há um rastro de terra revirada a leste e uma
  clareira aberta pela queda (centro no tile do mapa (250, 468), raios de 21 × 15 tiles).
- **Partes:** cada uma tem um PNG e a colisão nos dados (`data/world/landmarks/crashed_plane.tres`).
  - Fuselagem quebrada em 2 (com a cauda): ordenam por Y, têm colisão e ficam transparentes com o jogador atrás.
  - 2 asas no chão, com colisão.
  - Motor solto e mala, com colisão.
  - Chão revirado com destroços, sem colisão.
- **Arte provisória**, marcada como provisória: veja `docs/090_ASSETS_PENDENTES.md`, seção 3.
- **Bloqueio:** 65 células ficam bloqueadas para a navegação dos inimigos e para construção.
- **Região:** "Local do Acidente".

## 7. Coordenadas do novo ponto de nascimento

- Marcador `spawn`: tile do mapa (247, 473) = **tile global (247, 601)**.
- Pés do jogador no **pixel (7920, 19256)**.
- Fica na clareira, ao sul da fuselagem e fora de qualquer colisão, a 7,2 tiles do centro visual do avião (medido no teste C).
- O ponto de renascer também é este, e fica gravado no save (`player.spawn_x/spawn_y`).

## 8. Como foi feita a migração do save

O save do mundo passa da versão 3 (0.8.0) ou 2 (0.6–0.7.1) para a **versão 4**. Saves da 0.5 (versão 1) também
são migrados. Tudo acontece **uma vez**, ao abrir o jogo, **antes de qualquer outra gravação**
(`scripts/world/world_state.gd`, `_migrate_pre090`):

1. **Cópia de segurança** do arquivo inteiro: `user://world_save_v3_pre090_backup.json`, ou `_v2_` vindo da 0.7.1.
   Se a cópia já existe, ela não é sobrescrita.
2. **Arquivamento** em `user://world/demo_world/_pre090/archived_world.json`. Vão para esse arquivo:
   - os registros antigos de árvores e pedras (seção `nodes`);
   - as construções que não estão dentro das cavernas: bancadas e peças;
   - a posição antiga do jogador;
   - os dados da superfície antiga.

   Se esse arquivo não puder ser gravado, os dados ficam dentro do próprio `world_save.json` (chave
   `pre090_archive`): nada se perde.
3. **As regiões salvas da superfície antiga** (`user://world/demo_world/overworld/`) são **movidas inteiras** para
   `_pre090/overworld`. Assim, nenhum registro de árvore ou pedra do mapa antigo é aplicado a um objeto diferente no
   mapa novo.
4. **As cavernas ficam:** as regiões delas não são tocadas, e as pedras mineradas continuam mineradas. Construções
   dentro das cavernas também ficariam, mas a 0.8.0 não permite construir nelas.
5. **O jogador vai para o Local do Acidente**, mesmo que estivesse no mapa antigo ou dentro de uma caverna.
6. O arquivo é **gravado na versão 4 na hora**. A seção `migrations.pre090` registra:
   - de qual versão veio;
   - quantos registros e construções foram arquivados;
   - onde ficou o arquivo.

   O jogador vê o aviso: "Mundo novo (0.9.0): você está no Local do Acidente...".
7. **Nas próximas aberturas nada disso se repete**, e a posição salva vale normalmente. Os testes F confirmam: na
   segunda abertura o jogador está onde parou, há um só arquivo arquivado e o que foi feito no mundo novo continua.

**O que NÃO mudou:**
- `save_game.json` (inventário, XP, nível, vida, equipamentos, itens pendentes) não é aberto pela migração. Os
  atributos (força e vida máxima) vêm do nível;
- configurações do jogador;
- `config/name`;
- `world_id = "demo_world"`;
- os caminhos dos saves.

Também não foi criado nenhum sistema de save paralelo: é o mesmo `WorldState`, com uma versão a mais.

**Como foi testado:** com saves **reais**, gerados pelo código daquelas versões (nada escrito à mão):
- `tests/fixtures/save_071`: o save da 0.7.1, já usado na 0.8.0. Tem 3 registros do mapa antigo, uma bancada e um
  piso;
- `tests/fixtures/save_080`: novo, gerado pelo código da 0.8.0 (commit `78a3e71`). Veja o `LEIA-ME.txt` da pasta.
  Contém:
  - uma árvore danificada e uma pedra minerada na superfície;
  - uma pedra minerada na Gruta do Bosque;
  - bancada e piso;
  - nível 2 com 20 XP, espada e picareta equipadas;
  - o jogador **dentro da Caverna da Montanha**.

## 9. Como os chunks foram testados

**Testes automáticos** (fase `fresh`, no jogo de verdade):
- um chunk perto do início é descarregado quando o jogador vai para longe;
- o limite de 40 chunks é respeitado;
- ao voltar, o chunk tem os mesmos objetos com os mesmos IDs;
- uma árvore danificada **sai da memória** ao descarregar, mas o registro dela fica na região salva. Ao recarregar,
  a vida e o desenho do estágio voltam iguais;
- o mesmo vale para a pedra (vida, desenho e colisão do tamanho atual), para o toco e para as pedrinhas.

**Medição de desempenho refeita no mapa novo** (`docs/090_MEDICOES.md`, dados brutos). Os números da 0.8.0 não foram
reaproveitados. Resumo com a configuração do jogo (chunk de 16):

| Situação | Buracos na tela | Trabalho dos chunks por quadro | Quadros > 8 ms |
|---|---|---|---|
| Andando | 0 | média 0,08 ms, máx 3,59 ms | 0 de 2400 |
| Correndo (3×) | 0 | média 0,19 ms, máx 4,19 ms | 0 de 2400 |
| Aparelho 4× mais lento, andando | 0 | máx 8,22 ms | 1 de 2400 |
| Aparelho 4× mais lento, correndo | 0 | máx 11,21 ms | 2 de 2400 |

- **Abertura do jogo:** tela pronta em 488 ms na primeira vez e entre 77 e 87 ms nas seguintes (9 chunks, 213 objetos,
  1584 nós).
- **Memória:** cerca de 229 MB ao abrir e até 239 MB andando. As imagens do mapa ocupam 7 MB.
- **Comparação de tamanhos de chunk:**
  - 8 e 16 ficaram praticamente empatados: máximo de 3,35 contra 3,59 ms andando e 4,09 contra 4,19 ms correndo;
  - o chunk de 8 mantém até 47 chunks carregados, contra 16;
  - o chunk de 32 foi pior: até 6,17 ms e mais memória;
  - o tamanho continua 16, o da 0.8.0, porque o de 8 não foi melhor de forma clara;
  - o mundo é o mesmo com qualquer tamanho (1189 objetos iguais).

Esses tempos são de um computador, não de um celular.

## 10. Quais assets seus foram integrados

As **7 imagens** enviadas com o pedido da 0.9.0 foram todas usadas. Os originais estão guardados sem mudança em
`assets/world/user_trees/source/` e `assets/world/user_stone/source/`.

| Imagem | Virou |
|---|---|
| 1000057165.png | 16 espécies de árvore |
| 1000057166.png | 24 espécies de árvore |
| 1000057164.png | 4 árvores grandes (quadriculado desenhado no fundo retirado) |
| 1000057163.png | carvalho ancestral, gigante (reduzido a 1/4: em tamanho original teria 20 tiles de altura) |
| 1000054936.jpg | 8 tipos de pedra (fundo e sombra do JPG retirados) |
| 1000057167.png | 16 tipos de pedra cinzenta |
| 1000057168.png | 16 tipos de pedra com grama |

**Árvores:**
- 45 espécies, cada uma com os 5 desenhos da sua folha: inteira → com corte → sem folhas → caindo (no efeito de
  queda) → toco;
- vida e madeira pelo tamanho, como na 0.8.0: média 3/3, grande 5/5, gigante 8/8.

**Pedras:**
- 40 tipos, cada um em 3 espécies que nascem grandes, médias ou pequenas;
- a cada golpe a pedra passa para o desenho menor, e a colisão diminui junto. O último desenho (pedrinhas) não tem
  colisão;
- a quebra exige picareta;
- dão pedra conforme o tamanho: grande 3, média 2, pequena 1.

**Onde aparecem:** acrescentadas aos biomas da superfície, **junto** das árvores e rochas da 0.8.0, que continuam
todas e não foram trocadas por `replaces`. Cada espécie tem pesos por bioma: árvores coloridas no Bosque Colorido,
pinheiros nevados no frio, palmeiras na costa, etc. Perto do início há árvores suas e antigas misturadas: 149 suas,
de 10 espécies, e 171 antigas na área conferida pelo teste D.

**Sem distorção:**
- o teste D confere que cada recorte tem o tamanho do desenho na sua imagem;
- também compara 226 012 pixels com os originais: diferença 0 nos PNG e no máximo 3 no JPG, por causa do decodificador;
- a única mudança de cor é a transparência: o que tinha alfa ≥ 128 ficou opaco e o resto ficou transparente, para
  tirar o halo e manter a pixel art nítida.

## 11. Quais assets ainda estão pendentes

Lista completa em `docs/090_ASSETS_PENDENTES.md`:
- **Terrenos:** nenhum terreno seu chegou. Estão pendentes as transições de grama, terra e areia, e tudo de grama
  escura, terra seca, neve, chão de pedra, paredão, água funda e rasa (4 quadros) e chão e parede de caverna. Os
  terrenos continuam como na 0.8.0;
- **Avião:** arte provisória feita por mim, com 7 partes, cada uma com caminho e tamanho para a troca;
- **Carvalho ancestral em escala do jogo:**
  - a sua imagem foi reduzida a 1/4 para caber no jogo;
  - como o desenho original não está numa grade de 4 × 4 px, a redução mistura cores vizinhas;
  - uma versão desenhada na escala do jogo deixaria a pixel art exata (detalhes na seção 5 do documento de assets);
- **Da 0.8.0, ainda provisórios:**
  - pinheiro, pinheiro nevado, árvore tropical e árvore seca (mantidos a seu pedido, junto das suas espécies);
  - imagens da entrada e da saída das cavernas.

## 12. Quais sistemas antigos foram preservados

- **Da 0.8.0:**
  - chunks (mesmo tamanho, limite, margens e orçamento) e montagem em passos;
  - terrenos com transições em grade dupla;
  - biomas por dados;
  - IDs estáveis pela posição e regiões de armazenamento;
  - água funda e rasa;
  - cavernas e viagem com volta à entrada;
  - copas transparentes;
  - painel de depuração (agora mostra a versão do projeto);
  - validador, gerador e o recortador da folha 512 × 640 (o modo de grade não mudou).
- **Da 0.7.1:**
  - coleta com machado e picareta;
  - fabricação e Livro de Receitas;
  - bancada de trabalho e bancada de construção;
  - construção manual com martelo;
  - portas, janelas e portões;
  - cômodos e telhados transparentes;
  - modo de edição;
  - inventário, equipamentos e ferramentas;
  - combate e slimes (agora nos marcadores do mapa novo, longe do avião, para o começo ser calmo).
- **Saves:** os mesmos arquivos e caminhos, `world_id`, nome do projeto e escala.
- **Árvores e rochas antigas:** os carvalhos originais, as 4 árvores provisórias da 0.8.0, as 3 rochas e o depósito
  de pedra.

## 13. Resultados dos testes

**Testes executados no motor Godot 4.3** (Linux, sem janela, pasta de saves de teste separada). Comando:
`GODOT=<godot> tests/run_world_tests.sh`, com 12 fases e cada fase num processo novo, de modo que "fechar e abrir o
jogo" é de verdade.

| Fase | O que confere | Resultado |
|---|---|---|
| fresh | **A** remoção · **B** mundo novo · **C** local do acidente · **D** seus sprites · **E** cortar, minerar, descarregar, cavernas · **F** construção, martelo, porta, fabricação, equipar | 115 ok, 0 falhas |
| restart | **E** depois de fechar o jogo: jogador dentro da caverna, inventário, toco, árvore danificada, pedra, bancada, piso pronto, porta aberta | 16 ok, 0 falhas |
| migrate071 | **F** save real da 0.7.1 | 20 ok, 0 falhas |
| migrate071b | **F** segunda abertura | 8 ok, 0 falhas |
| migrate080 | **F** save real da 0.8.0 (jogador na caverna) | 24 ok, 0 falhas |
| migrate080b | **F** segunda abertura | 12 ok, 0 falhas |
| rooms_setup / rooms_check | **F** telhados de 3 casas longe uma da outra no mundo novo | 11 ok, 0 falhas |
| **Total** | | **206 ok, 0 falhas** |

**Validador do mundo:** 0 problemas.
- **Superfície:** 1024 × 1024 tiles, 908 403 alcançáveis a pé. Todos os lugares, vaus, entradas e o avião são
  alcançáveis. Objetos: 43 057 árvores, 9 526 pedras e 27 871 decorações.
- **Cavernas:** 11, 28 e 76 pedras. As passagens funcionam.

**Detalhes de cada teste:**

- **A:**
  - sem arquivos, camadas, recursos, colisões, bioma, região ou código do mapa antigo;
  - a única camada de tiles é a do terreno novo;
  - a região do início é o Local do Acidente.
- **B:**
  - 1024 × 1024;
  - cavernas no lugar de antes;
  - todos os 10 biomas da superfície aparecem;
  - água entre 3% e 35% do mapa;
  - 6 lagos, 8 vaus e 3 entradas de caverna;
  - lugares nos 4 quartos, sem concentração no centro;
  - 12 regiões.
- **C:**
  - o jogador nasce no ponto inicial, a menos de 12 tiles do centro do avião, num tile livre;
  - o avião tem 22 × 12 tiles e está marcado como provisório;
  - 7 partes montadas, e todos os retângulos sólidos têm colisão;
  - a navegação dos inimigos desvia do avião;
  - nenhuma estrada ou pista num raio de 40 tiles;
  - o jogador anda nas 4 direções e não atravessa a fuselagem;
  - há caminho a pé saindo da clareira;
  - o ponto inicial fica gravado no save.
- **D:**
  - 85 espécies recortadas e 165 recursos;
  - espécies antigas continuam nos biomas;
  - todos os biomas com árvores têm as suas;
  - o bioma das cavernas não mudou;
  - perto do início, as suas e as antigas aparecem misturadas;
  - tamanhos originais, 5 estados ou tamanhos, e pixels iguais aos originais.
- **E:**
  - descarregar e recarregar chunks;
  - árvore sua: 2 golpes trocam o desenho para "com corte", o estado volta depois de descarregar, o 3º desenho aparece,
    ela cai, vira o seu toco sem colisão e dá a madeira uma vez só;
  - pedra sua: o desenho e a colisão diminuem, o estado volta depois de descarregar, ela vira pedrinhas sem colisão e
    dá a pedra uma vez só;
  - o machado não serve para pedra;
  - Gruta do Bosque: entrar pela entrada nova, minerar, sair, voltar e a pedra continua minerada;
  - o avião é desmontado dentro da caverna e volta ao sair;
  - fechar e abrir o jogo: o jogador continua dentro da caverna onde parou.
- **F:**
  - inventário, nível, XP, vida e equipamentos preservados na migração;
  - ferramentas (machado, picareta, martelo);
  - coleta e fabricação de tábuas;
  - bancada colocada na clareira;
  - não é possível construir em cima do avião nem na água;
  - piso e porta terminados a marteladas;
  - a porta fechada tem colisão e a aberta não, e ela volta aberta depois de fechar e abrir o jogo;
  - telhados transparentes em casas a mais de 160 células uma da outra;
  - colisões e salvamento.

**Capturas e conferência visual** (Godot com desenho por software):
- início e avião;
- florestas do oeste, pinheiral, costa e bosque colorido;
- entrada da Gruta do Bosque;
- sequência real da árvore (inteira → com corte → sem folhas → queda → toco);
- sequência real da pedra (grande → menor → menor → pedrinhas).

Estão em `docs/090_capturas/`.

**Zip conferido do zero:**
- o `Projeto_Medieval_Prototipo_090.zip` (feito com `git archive` a partir do commit) foi extraído numa pasta nova e
  importado pela Godot com `--import`, sem a pasta `.godot`;
- na **primeira** importação aparecem os mesmos erros da fonte `pixel_font.fnt` da 0.7.1 e da 0.8.0: o tema é lido
  antes de a fonte ser importada. Na segunda importação há 0 erros;
- a bateria inteira rodou dentro da pasta extraída: 12 fases, **206 ok, 0 falhas**, o mesmo resultado da cópia de
  trabalho.

**Editor da Godot: não testado.** O editor não foi aberto (não há tela aqui). A importação foi feita pelo modo
`--import`, que é a mesma etapa de importação do editor.

**Testes realizados num aparelho Android: nenhum.** Não tenho acesso a um aparelho. Nada deste relatório foi
conferido num celular.

**Limitações conhecidas:**
- **Pedras que se tocam:** uma pedra grande pode encostar numa pedra pequena vizinha. A regra de espaçamento só põe
  as grandes numa grade própria, e parece um amontoado de pedras.
- **Dica sem slime à vista:** a dica fixa "Toque no slime para mirar" (da 0.5) aparece no início, mas os slimes
  ficam a 45–60 tiles do avião.

## 14. Problemas que ainda precisam de teste no Android

1. **Desempenho real:**
   - andar e correr da clareira do avião para a floresta densa do oeste e para o Bosque Colorido, com o painel de
     depuração ligado (três dedos), olhando as linhas "chunks", "montagem" e FPS;
   - no computador, o maior trabalho por quadro foi 4,2 ms (11,2 ms imitando um aparelho 4× mais lento). O celular
     pode ser mais lento que isso;
   - as florestas novas têm até 553 objetos carregados andando e 615 correndo, contra 267 e 376 na medição da 0.8.0.
2. **Memória:** no computador sem janela foram cerca de 230–240 MB, sem contar as texturas na placa de vídeo. No
   celular entram os 7 atlas novos, de até 2048 × 483 px cada. Conferir se o jogo não fecha em aparelhos com pouca
   memória.
3. **Primeira abertura:** a Godot importa as 7 imagens novas e as partes do avião, o que pode demorar. Depois disso,
   medir o tempo até a tela aparecer.
4. **Migração com o seu save de verdade:**
   - abrir a 0.9.0 sobre o save da 0.8.0 do aparelho e conferir o aviso "Mundo novo (0.9.0)...";
   - conferir que inventário, nível, XP e equipamentos estão iguais;
   - conferir que o jogador está no avião;
   - conferir que existem `world_save_v3_pre090_backup.json` e a pasta `world/demo_world/_pre090/`;
   - fechar e abrir de novo: o jogador deve continuar onde parou.
5. **Toque:**
   - selecionar árvores grandes e gigantes (a área de toque é o desenho inteiro) e pedras que diminuem (a área diminui
     junto);
   - tocar nas partes do avião: elas não são selecionáveis e não devem atrapalhar o toque no chão.
6. **Transparência:** ao passar atrás da fuselagem e das copas grandes, conferir se fica transparente na hora certa.
7. **Efeito de queda:** a inclinação e a troca para o desenho "caindo", com a árvore virada para o lado oposto ao
   jogador.
8. **Cavernas:** entrar e sair pelas 3 entradas novas, e confirmar que as pedras mineradas antes continuam mineradas.
9. **Pixel art:**
   - ver os sprites novos em telas de densidades diferentes (filtro Nearest);
   - conferir que não aparece borda ou halo e que nada fica borrado;
   - olhar com atenção o carvalho ancestral, o único reduzido.
10. **Sistemas da 0.7.1 no mundo novo:**
    - construir uma casa completa na clareira (piso, paredes, porta, telhado) e testar a transparência do telhado;
    - fazer a mesma casa longe dali;
    - o martelo, o modo de edição e a demolição com devolução.
