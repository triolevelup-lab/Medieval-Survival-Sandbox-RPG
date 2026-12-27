# Changelog

## 0.11.0 — Vida Selvagem, Monstros e Montarias

[Fauna, monstros, captura, cercados e montaria](CHANGELOG_0110.md).

## 0.10.8 — Dados do mundo e segurança nas viagens

[Validação dos mapas, proteção da chegada, ciclo da textura do minimapa e comparação de memória](CHANGELOG_0108.md).

## 0.10.7 — Construções sob demanda, saídas seguras para o save e porta mais leve

[Carregamento de peças e bancadas por proximidade, índice espacial e testes de retorno](docs/0107_STREAMING_RELATORIO.md).

[Save antigo aberto pelas cópias, painel quando o save trava, porta no intervalo de gravação e teste do cache sem corrida de tempo](CHANGELOG_0107.md).

## 0.10.6 — Streaming do mundo e gestão de memória
[Cache regional, proteção das alterações e testes de exploração](CHANGELOG_0106.md).

## 0.10.5 — Integridade dos salvamentos
[Gerações confirmadas e recuperação do conjunto da partida](CHANGELOG_0105.md).

## 0.10.4 — Persistência do mundo à prova de perda de progresso
Auditoria da persistência e dos chunks sobre a 0.10.3. O mapa, a arte, os sistemas e o save (versão 4) continuam
iguais; muda como os arquivos são gravados e lidos.

Novidades:

- Cada arquivo de save (mundo, regiões e personagem) tem uma cópia da gravação anterior (`.bak`). Se o arquivo
  estragar ou sumir, o jogo abre pela cópia, guarda o arquivo com problema e avisa o jogador, em vez de começar do
  zero.
- O botão "voltar" do Android grava o mundo e o personagem antes de o jogo fechar.
- Registros inválidos ficam guardados no próprio arquivo em vez de sumirem.
- Gravar o mundo a cada peça colocada ou martelada ficou 11 a 23 vezes mais rápido (1,39 ms com 600 peças), com o
  arquivo 21 % menor. O disco total cresce 58 % por causa das cópias.
- O sistema de chunks foi medido e não precisou de mudança.

Testado em computador na Godot 4.3: 47 fases, 1.038 verificações, 1.037 aprovadas. A 1 falha é antiga, da 0.10.3, e
se repete no código intacto dela: a comparação de tela do atlas numa cena saindo da água. Não testado no Android. Ver `CHANGELOG_0104.md` e `docs/0104_RELATORIO_PERSISTENCIA_MUNDO.md`.

## 0.10.3 — Compactação das folhas do personagem em atlas
Otimização isolada sobre a 0.10.2. A arte, as animações, o jogo e o save (versão 4) continuam iguais; muda só como as
imagens do personagem ficam na memória.

Novidades:

- As 41 folhas do personagem (corpo, armaduras, armas e ferramentas) viraram 5 páginas de atlas, com cada quadro
  recortado em volta do desenho. Os SpriteFrames são os mesmos arquivos, com as mesmas animações.
- Nenhum pixel do desenho mudou (1012 quadros, 0 diferenças em R, G, B e A). A tela é a mesma da 0.10.2 em 30 cenas e
  93 posições de câmera; a exceção documentada são 2 empates numéricos de câmera.
- As folhas originais foram movidas sem mudança para `tools/texture_sources/player01_original/`, fora do jogo.
- Texturas do personagem carregadas: 103,38 MiB → 11,72 MiB, medido no jogo.

Testado em computador na Godot 4.3 (37 fases, 947 verificações, 0 falhas); não testado no Android nem no editor.
Ver `CHANGELOG_0103.md` e `docs/0103_RELATORIO_OTIMIZACAO.md`.

## 0.10.2 — Natação com animações próprias (Oficina de personagens)
Atualização incremental sobre a 0.10.1. O mapa, os sistemas, o save (versão 4) e a máquina de estados da natação
continuam iguais; muda só o que é desenhado na água.

Novidades:

- Braçada (`swim_crawl`), boiar parado (`swim_tread`) e entrar/sair andando (`swim_wade_deep`) renderizados pela
  Oficina de personagens com os parâmetros do player01, nas 4 direções.
- A Túnica Acolchoada e o Peitoral de Madeira acompanham as animações na água; arma e ferramenta somem.
- A água continua no shader, azul no lago e dourada no rio, com uma linha d'água só.

Testado em computador na Godot 4.3 (33 fases, 854 verificações, 0 falhas); não testado no Android nem no editor.
Ver `CHANGELOG_0102.md` e `docs/NATACAO_OFICINA_RELATORIO.md`.

## 0.10.1 — Animação da água, natação e estados das árvores e pedras do bioma rosa
Atualização pequena sobre a 0.10.0. O mapa, os rios, as regiões, o avião, as cavernas, o personagem, a economia e o
save (versão 4) continuam iguais.

Novidades:

- Árvore Rosa Frondosa com 5 estados: queda por dissolução, sem girar a imagem, e toco salvo.
- Rocha Rosa Maciça com 5 estágios: a colisão encolhe e os restos ficam sem colisão.
- As 4 águas (azul e dourada, rasa e funda) animadas com as imagens enviadas: 4 quadros, todos os tiles juntos, sem
  script por tile.
- Margens floridas do Rio Dourado, no mesmo sistema de bordas.
- Natação na água funda: entrar, nadar, boiar e sair, com transições graduais e a cabeça sempre visível. O slime não
  nada.

Um save real da 0.10.0 foi aberto e gravado pela 0.10.1 sem perda.

Executado na Godot 4.3 (30 fases, 759 verificações, 0 falhas); não testado no Android nem no editor. Ver
`CHANGELOG_0101.md` e `docs/0101_RELATORIO.md`.

## 0.10.0 — Expansão do mundo, Bosque das Cerejeiras, Rio Dourado e sprites definitivos
O mapa da 0.9.0 continua igual, pixel a pixel, com os mesmos IDs e coordenadas. Ele ganhou 256 colunas a oeste e
passou a 1280 × 1024 tiles: uma terra nova ligada pelo Istmo do Oeste.

Novidades:
- Bosque das Cerejeiras (`pink_blossom_grove`), com grama e estradas rosa da folha enviada, árvores e pedras rosa
  novas e decoração própria.
- Rio Dourado: água funda que bloqueia e rasa que se atravessa, 4 vaus, arte provisória.
- Habitat por espécie: 0 combinações inválidas em 61 012 posições.
- Resistência por tamanho: árvores pequena, média, grande e gigante com 2, 3, 5 e 8 golpes e madeiras.
- Avião definitivo: 68 partes da folha enviada, com colisão por parte.
- Entradas e saídas das cavernas da folha enviada: raízes na floresta, rocha nas montanhas; escura fora, iluminada
  dentro.

O save continua na versão 4, sem migração: o registro salvo vale mais que a geração. Um save real da 0.9.0 foi
testado.

Executado na Godot 4.3 (22 fases, 537 verificações, 0 falhas); não testado no Android nem no editor. Ver
`CHANGELOG_010.md` e `docs/010_RELATORIO.md`.

## 0.9.0 — Complete World Redesign
O mapa de teste da 0.7.1 saiu do mundo jogável: camadas, recursos fixos, cercas, colisões, bioma, região e código.
Mapa novo de 1024 × 1024 tiles, com geografia nova, 11 biomas, rio com afluentes, 6 lagos e as 3 cavernas com entradas
novas.

O jogador começa no Local do Acidente, ao lado de um avião caído de 22 × 12 tiles, com arte provisória.

As 7 imagens enviadas viraram 45 espécies de árvore (5 estados, queda com o desenho "caindo") e 40 tipos de pedra (a
pedra diminui a cada golpe). Elas foram acrescentadas aos biomas junto das da 0.8.0.

O save do mundo passa à versão 4 com migração única:
- cópia de segurança antes de qualquer mudança;
- o que era do mapa antigo é arquivado;
- o jogador vai ao Local do Acidente;
- o personagem não é tocado.

Executado na Godot 4.3 (testes A–F sem falha); não testado no Android nem no editor. Terrenos ainda não enviados. Ver
`CHANGELOG_090.md` e `docs/090_RELATORIO.md`.

## 0.8.0 — World & Environment System
Mundo grande planejado "Terras de Valdora" (384 × 384 tiles; o mapa da 0.7.1 continua no mesmo lugar, como "Vale Inicial"). Inclui:
- chunks de 16 × 16 tiles que carregam e descarregam com orçamento de 3 ms por quadro;
- 10 biomas e 13 terrenos em `.tres`, com transições em grade dupla (junções de 3 ou mais terrenos);
- árvores e rochas por espécie, com IDs estáveis pela posição, vida e madeira proporcionais ao tamanho e estado salvo em arquivos por região;
- água funda (bloqueia) e rasa (atravessa), com animação compartilhada;
- 3 cavernas em mapas separados, com volta para a entrada;
- copas transparentes e detector de cômodos por grupos de paredes;
- save do mundo versão 3 no mesmo arquivo (migração automática da 0.7.1, cópia `world_save_v2_pre080_backup.json`, posição do jogador salva);
- painel de depuração (F3 ou 3 dedos);
- ferramentas: gerador, recortador da folha de árvores, validador, medidor de desempenho e testes automáticos.

Executado na Godot 4.3 (110 verificações automáticas sem falha); não testado no Android nem no editor. Ver `CHANGELOG_080.md` e `docs/080_RELATORIO.md`.

## 0.7.1 — Construção manual e Martelo de Construção
Correção da barra inferior do modo de construção (o nó da barra ficava com tamanho 0 × 0 no canto e a barra saía da tela; agora ocupa a tela inteira, CANCELAR sempre ativo e CONFIRMAR apagado quando a posição é inválida). Novo item Martelo de Construção (ferramenta, ToolType.HAMMER no fim do enum, receita r09 na bancada de trabalho: 1 pedra + 2 gravetos) que aparece no personagem só quando equipado e só nas animações build_. Peças colocadas ficam em construção e são terminadas a marteladas (2 a 4 por peça, `construction_hits_required` em cada `.tres`), com seleção da construção, painel de progresso e botão CONSTRUIR no lugar do HARVEST; a martelada vale no quadro de impacto, personagem parado; peça em construção não bloqueia o jogador nem entra na navegação/conexões/cômodos; progresso salvo no mundo (continua na versão 2). Não testado na Godot nem no Android. Ver `CHANGELOG_071.md`.

## 0.7.0 — Building System
Bancada de Construção (nova estação, só para construir), 51 peças de construção orientadas a dados (12 pisos, 10 paredes, 4 portas, 4 janelas, 8 telhados, 8 pilares/vigas/arcos, 5 cercas/muretas) com 1 046 quadros e juntas automáticas, grade de células/bordas/vértices, prévia com grade, rotação, espelhamento e ajuste, modo de edição (mover, girar, demolir com devolução de 50%), portas/janelas/portões animados, cômodos e telhado transparente, animação de construção do personagem com martelo, navegação dos slimes em 16 px e persistência na seção `structures` (mundo continua na versão 2, com cópia de segurança). Não testado na Godot nem no Android. Ver `CHANGELOG_070.md` e `BUILDING_CATALOG_070.md`.

## 0.6.1 — Livro de Receitas e limpeza de recursos antigos
Livro de Receitas no inventário e na bancada (só mostra o que dá para fabricar agora na estação, com ícones e quantidades; CRIAR fabrica um lote direto, respeitando as reservas da grade e o inventário cheio). Remoção de 12 arquivos do personagem antigo de 32 × 32 sem uso. Saves inalterados. Não testado na Godot nem no Android. Ver `CHANGELOG_061.md` e `ASSET_CLEANUP_061.md`.

## 0.6 — Sistema de criação e bancada de trabalho
Grade de criação 2 × 2 no inventário, receitas em arquivos `.tres` (7 receitas), criação tudo-ou-nada (os materiais só são consumidos quando o item é criado e cabe), bancada de trabalho colocável com prévia e conferência do local, bancada salva no arquivo do mundo (versão 2, aceita a versão 1), janela modal da bancada com grade 3 × 3 e inventário embaixo, itens novos (Tábua, Graveto, Bancada, Espada de Madeira +1 de dano, Peitoral de Madeira +5 de vida) com ícones e camadas visuais próprias. Não testado na Godot nem no Android. Ver `CHANGELOG_060.md`.

## 0.5.2 — Character Visual Integration
Novo protagonista Player 01 (Anime HD Pixel Art) no lugar do personagem 32 × 32, com armadura, espada, machado e picareta em camadas, sombra separada e animação de ataque. Mecânicas inalteradas. Ver `CHANGELOG_052.md`.

## 0.5.1 — Harvestable World Integration (todas as árvores do mapa são coletáveis)

Atualização feita **em cima da 0.5**, sem recriar o projeto. Nenhum sistema da 0.5 foi reescrito: a coleta, o estado do mundo, os itens, o inventário, os equipamentos, o combate, os slimes, a câmera e os controles continuam os mesmos.

### Auditoria da 0.5 (antes de mexer em qualquer arquivo)
- O mapa (`scripts/map_data.gd`) foi lido por programa. As árvores eram só desenho: **85 conjuntos de 4 tiles** (tronco de 2 tiles na camada Objects + copa de 2 tiles, uma linha acima, na camada Canopy), identificados **pela coordenada de atlas** (sem olhar pixels): **33 da variante A** (tronco (2,2)+(3,2), copa (0,2)+(1,2)) e **52 da variante B** (tronco (6,2)+(7,2), copa (4,2)+(5,2)). Nenhum tile de árvore órfão, nenhum tile compartilhado, nenhuma caixa de 2 × 2 sobreposta.
- As 4 árvores coletáveis da 0.5 (`oak_01` a `oak_04`) e as 3 pedras já eram nós da cena e **não se sobrepõem** às 85. Total de árvores coletáveis no mundo: **89**.
- **64 das 85 árvores ficam na faixa de floresta da borda do mapa**, atrás das paredes invisíveis do limite do mundo (20 em cima, 20 embaixo, 24 nas laterais); só 21 ficam no interior. Isso exigiu os três ajustes descritos em "Árvores da borda" (abaixo).

### Novo
- **As 85 árvores do mapa viram ResourceNodes independentes**, com a **mesma cena** (`scenes/resource_nodes/oak_tree.tscn`) e o **mesmo script** (`resource_node.gd`) do carvalho. Não há um segundo sistema de coleta. Cada árvore é selecionável, mostra o painel e a resistência, exige o Machado Simples, recebe dano, esgota (tomba), entrega **3 Madeira**, deixa um **toco** e grava o estado.
- **Valores de jogo idênticos aos do carvalho da 0.5:** Resource ID `oak_tree`, resistência 3, Machado Simples (poder 1), recompensa `oak_loot.tres` (3 Madeira), efeito de esgotamento Tombar, renascimento desligado, fração de dano 0,67. O balanceamento da coleta **não mudou**.
- **Duas variantes visuais × três estados** (6 imagens PNG novas de 64 × 64, com transparência, sem suavização, filtro Nearest e a paleta original): `assets/resources/oak_map_{a,b}_{healthy,damaged,stump}.png`. A imagem **saudável é a composição exata dos 4 tiles originais**; a **danificada** e o **toco** foram desenhados na mesma paleta e com o mesmo contorno.
- `data/resources/oak_tree_map_a.tres` e `oak_tree_map_b.tres`: os dados de cada variante (mesmo formato de `oak_tree.tres`; só mudam as imagens, as cores dos fragmentos e a geometria de 64 × 64: colisão do tronco de 18 × 8 px, área de toque de 56 × 58 px e deslocamento da imagem (−32, −62)).
- **`scripts/world/tree_placements.gd`:** lista **estática e determinística** `TREE_PLACEMENTS` com as 85 entradas (ID, coordenada de origem, variante, tipo). Nada é sorteado, nenhum pixel é lido.
- **`scripts/world/map_trees.gd`:** a lógica da conversão: conferir os 4 tiles de cada árvore, remover **só** esses tiles, criar o nó, dar o ID, posicionar na base do tronco e **validar o mapa** (contagem por variante, IDs e posições repetidos, sobreposições, posições erradas, tiles de árvore que sobraram). Uma árvore que não confere **não é convertida** e o log diz a coordenada, a camada, o atlas encontrado e o motivo.
- **Ordem de inicialização:** 1) carregar o mapa; 2) remover os tiles das árvores confirmadas; 3) criar as instâncias; 4) atribuir os `node_id`; 5) colocar na cena (`Entities`, que ordena por Y); 6) iniciar o estado do mundo; 7) registrar todos os nós; 8) restaurar os estados salvos; 9) atualizar a navegação dos inimigos.
- **IDs estáveis `oak_map_XX_YY`**, derivados da coordenada de origem (célula do tronco esquerdo): `oak_map_00_01`, `oak_map_02_01`, `oak_map_04_01`... Escritos na lista; **sem** `randi()`, UUID nem posição em tempo de execução. Os quatro carvalhos antigos mantêm `oak_01` a `oak_04`. Total de IDs no mundo: **92** (89 árvores + 3 pedras), todos únicos.
- **Linha-resumo no log (painel Output) a cada abertura:** `[Árvores do mapa 0.5.1] 85/85 convertidas (A=33, B=52) | ... => OK` (ou `=> ATENÇÃO`, com uma linha por problema).
- **Estado do mundo:** as 85 árvores são registradas pelo **mesmo** `WorldState` da 0.5 (mesmo arquivo `world_save.json`, mesmo formato, mesmo `world_id` `demo_world`, mesma versão). Dano parcial persiste (3 → 2), árvore cortada continua toco, **nada é restaurado sozinho** e carregar não entrega recompensa. Registros ausentes ou inválidos de uma árvore usam o estado original sem afetar as outras.
- **Conflito de ID:** `node_id` repetido ou vazio gera **`push_error` claro** no log (o erro nomeia os dois nós); o segundo recurso **não sobrescreve nem herda** o estado do primeiro e não é salvo. Na conversão do mapa, uma entrada com ID repetido (ou que repita um ID já existente na cena) nem é convertida.
- **Colisão só no tronco:** `StaticBody2D` + `CollisionShape2D` de 18 × 8 px na base do tronco; a copa não bloqueia. Ao esgotar, o toco **não** bloqueia (`exhausted_collision_size` = 0). **Y-Sort** pela base do tronco (origem do nó), no grupo `Entities`.
- **Navegação:** reaproveita `get_blocking_rect()`, `set_point_solid()`, `_refresh_resource_navigation()` e os sinais `became_exhausted` / `restored`. As células bloqueadas por árvore em pé são **exatamente as células do tronco original** (conferidas nas 85); nenhum segundo sistema de caminhos e nenhum recálculo por quadro.

### Árvores da borda (ajustes pequenos e justificados)
Sem nenhum ajuste, com as regras da 0.5, só **21 das 85** árvores poderiam ser cortadas: **44** teriam o golpe barrado por "Caminho bloqueado" (a parede invisível ficava entre o personagem e o tronco) e **20** (a fileira de baixo) ficariam além do alcance de 48 px (o ponto mais próximo onde o personagem consegue ficar é a 57,5 px do tronco; 65 px nos cantos). Os limites do mundo **não foram alterados**. Os ajustes:
1. O teste de caminho livre do coletor **ignora as paredes invisíveis** do limite do mundo (novo grupo `world_bounds`, só para o raio do golpe; o movimento continua travado como antes). Troncos de outras árvores, pedras e cercas continuam impedindo.
2. **Alcance extra por árvore** (`reach_bonus`), só para as 20 árvores da fileira de baixo: 20 px (28 px nos dois cantos). O alcance geral de 48 px não mudou.
3. **Barra de resistência** da fileira de baixo desenhada sobre o tronco (`bar_dy` = −14), porque a posição normal fica fora do mapa e a câmera não a mostraria.
Por simulação geométrica: sem ajustes, 21/85 árvores cortáveis; só com o ajuste 1, 65/85; **com os ajustes 1 e 2, 85/85** (o ajuste 3 só muda onde a barra é desenhada).

### Alterado
- `scripts/world.gd`: chama `_convert_map_trees()` depois de montar as três camadas e antes de criar os limites e a navegação; as paredes do limite entram no grupo `world_bounds`. O restante (limites, navegação, slimes, estado do mundo, toque) é o mesmo da 0.5.
- `scripts/harvesting/harvester.gd`: o raio de "caminho bloqueado" ignora, além do próprio recurso, as paredes do grupo `world_bounds` (função `_ray_exclusions`). Alcance, intervalo, ferramenta, poder, inventário cheio e a regra de um golpe por toque **não mudaram**.
- `scripts/harvesting/resource_node.gd`: três campos opcionais com valores neutros (`reach_bonus` = 0, `marker_on_top` = falso, `bar_dy` = 9, o valor da 0.5): os 4 carvalhos e as 3 pedras se comportam **exatamente como antes**. O material do "pisca" do golpe passou a ser criado **no primeiro golpe** (antes, na abertura), para as árvores paradas serem desenhadas em lote no Android.
- `scripts/world/world_state.gd`: avisos de ID vazio e de ID repetido viraram `push_error`, com o nome dos dois nós envolvidos; o registro guarda o nome do nó que ocupou o ID.
- `project.godot`: versão 0.5.1 e nova descrição. **O nome interno do projeto continua igual ao da 0.3 de propósito** (é ele que define a pasta do save no Godot).
- `README.md` (reescrito para a 0.5.1; corrigida a frase que dizia que as árvores do mapa eram só decorativas) e este `CHANGELOG.md`.

### Não alterado (de propósito)
- `scripts/map_data.gd` e o TileSet: as listas do mapa continuam completas; os 4 tiles de cada árvore convertida são removidos **só em tempo de execução**, depois da conferência. Assim, se alguma árvore não conferir, o desenho dela continua no mapa.
- `scenes/world.tscn`, `oak_tree.tscn`, `oak_tree.tres`, `stone_deposit.*`, loot, itens, `game_config.tres`, jogador, câmera, joystick, multitoque, HUD, janelas, save do personagem (versão 2 e migração), `WorldStateStore`, slimes e combate. As paredes do limite do mundo continuam nos mesmos lugares; a colisão das pedras também.

### Compatibilidade e avisos
- **Um save da 0.5 abre normalmente** (personagem, XP, inventário, equipamentos, ferramenta equipada, e o estado do mundo: `oak_01`... e `stone_01`... continuam cortados ou danificados como estavam). O arquivo do mundo **não é apagado nem renomeado**.
- Importe a 0.5.1 como **projeto separado**. Os dois projetos usam a **mesma** pasta de save. Se você voltar para a 0.5 depois de cortar árvores novas, a 0.5 preserva os registros `oak_map_XX_YY` no arquivo, mas nela essas árvores continuam decorativas.

### Validação (o que foi realmente executado)
- **Executado (fora da Godot):**
  - o mapa foi lido e as árvores achadas pela coordenada de atlas: 85 conjuntos completos (A=33, B=52), nenhum órfão, nenhum tile compartilhado;
  - **simulação da conversão** com a mesma regra do código: 85/85 aceitas, IDs únicos, Objects 325 → 155, Canopy 170 → 0, nenhum tile de árvore sobrando;
  - **comparação visual:** montagem por programa do mapa estático (chão, objetos e árvores) da 0.5 e da 0.5.1, com as mesmas imagens: **0 pixels diferentes** (é uma montagem minha, não o desenho da Godot);
  - **geometria:** nenhuma sobreposição de colisão, área de toque ou imagem entre as árvores, os carvalhos, as pedras e os colisores dos tiles restantes; células do A\* iguais às do tronco original nas 85; nenhuma árvore fora do mundo; **85/85 árvores com posição válida de coleta**;
  - **dados:** os valores de jogo das variantes A e B são iguais aos de `oak_tree.tres`;
  - **imagens:** 6 PNGs 64 × 64 RGBA, 3 níveis de alfa, contornos sem vazamento, revisadas visualmente;
  - **arquivos:** 192 referências `res://` em 72 arquivos de texto, todas resolvidas; ids e `load_steps` dos `.tres` consistentes;
  - **estrutura dos scripts:** verificador próprio (indentação, colchetes, inferência de tipo sobre valores indefinidos, chamadas a outros scripts) nos 34 `.gd`, 0 problemas (o verificador foi testado com erros plantados; **não é a Godot**);
  - **lógica reproduzida em Python (41 verificações, 0 falhas):** IDs, dano parcial, árvore cortada, sem recompensa nova ao reabrir, save da 0.5, registros e arquivos inválidos, ID duplicado, inventário cheio no golpe final, 10 reinicializações seguidas;
  - **comparação com a 0.5:** só `world.gd`, `resource_node.gd`, `harvester.gd`, `world_state.gd` e `project.godot` mudaram (mais README e CHANGELOG); o resto é idêntico ou novo;
  - leitura manual do código novo e alterado.
- **NÃO executado:** o projeto **não foi aberto nem rodado na Godot** (a engine não está disponível no ambiente de preparação). **Nenhum dos 34 testes de aceitação foi feito dentro do jogo**; eles estão no README, com a coluna "Conferido sem a engine", para você marcar no aparelho. Dependem do teste real no Godot Android: abrir o projeto sem erros, a linha de resumo do log, colisão e Y-Sort na tela, tombar, toco, toque nas árvores da borda, salvamento real no aparelho e desempenho.

### Fora do escopo (não implementado)
Crafting, construção, plantação, pesca, caça, IA de animais, ecossistema, novos biomas, geração procedural, seed do mundo, multiplayer em rede local, carregador de mods e durabilidade das ferramentas.

---

## 0.5.0 — Coleta de recursos, ferramentas, objetos do mundo e estado do mundo salvo

Atualização feita **em cima da 0.4**, sem recriar o projeto.

### Auditoria da 0.4 (antes de mexer em qualquer arquivo)
- Jogador, personagem em camadas, interface e despachante de toques, inventário, equipamentos, salvamento, mapa e grade de caminhos dos inimigos foram lidos e mapeados. A coleta entrou como **módulo novo** (um nó filho do jogador e recursos independentes no mapa), sem reescrever o que já funcionava. Movimento, câmera, joystick, multitoque, seleção de inimigos, ataque, IA dos slimes, loot, XP, Força, janelas, mapa e TileSet: **preservados**.

### Novo
- **Resource Nodes independentes:** Carvalho e Depósito de Pedra são **cenas próprias** (`scenes/resource_nodes/`), com corpo de colisão só no tronco (árvore), área de toque separada e estado próprio. Tudo que muda de um tipo para outro vem de um **arquivo de dados** (`data/resources/*.tres`); recurso novo = dado novo.
- **Fluxo de coleta:** tocar para selecionar → painel do recurso e botão HARVEST → distância (48 px) → ferramenta equipada → caminho livre → espaço no inventário (só no golpe final) → personagem vira e toca a animação → **um golpe por toque**, aplicado no quadro de impacto (intervalo mínimo de 0,7 s) → esgotamento → materiais no inventário. A tecla H faz o mesmo no computador.
- **Valores iniciais:** carvalho com resistência 3 (Machado Simples, poder 1, entrega 3 Madeira); depósito de pedra com resistência 4 (Picareta Simples, poder 1, entrega 3 Pedra). Aparência em três estados (saudável, danificada, esgotada). A árvore tomba e deixa o toco (sem colisão); a pedra se desfaz e deixa restos pequenos (com colisão).
- **Espaço de Ferramenta** e tipo de item **Ferramenta** (Machado e Picareta). Sem dano, sem vida, **sem durabilidade**. A espada **não** serve de machado nem de picareta. Trocar devolve a ferramenta anterior à mochila.
- **Itens:** Madeira e Pedra (materiais empilháveis até 99), Machado Simples e Picareta Simples, com ícones de 32 × 32.
- **Inventário cheio:** antes do golpe que esgota, o jogo confere se os materiais cabem (casas vazias e pilhas com espaço). Se não cabem: "Inventário cheio", o golpe não acontece, o recurso continua intacto e **nada é perdido**. A conferência é repetida no instante do impacto.
- **Estado do mundo** (`user://world_save.json`), **arquivo separado** do save do personagem, com versão, identificador do mundo e hora. Cada recurso tem um **ID estável** (`oak_01` a `oak_04`, `stone_01` a `stone_03`) que não depende de posição nem de sorteio. Só recursos **alterados** são gravados (vida restante, esgotado, aparência, hora do esgotamento); recurso que volta ao original tem o registro apagado. IDs vazios ou repetidos geram aviso e o recurso não é salvo. Registros de recursos que não existem no mapa são preservados. Gravação após cada golpe, **imediata ao esgotar** (personagem primeiro, mundo depois) e ao fechar ou minimizar o app. Arquivo ilegível ou de outro mundo: **cópia com nome único**, mundo do zero e aviso na tela; o personagem não é afetado.
- **Renascimento** configurável por recurso (`Respawn Enabled`, `Respawn Seconds`), **desligado por padrão**; usa a hora salva, então também vale com o jogo fechado.
- **Save do personagem versão 2** (inclui a ferramenta equipada) e **migração do save versão 1**: **cópia de segurança** (`save_game_v1_backup.json`, nunca sobrescrita), **um** Machado e **uma** Picareta (só se o personagem ainda não os tiver), nada apagado. Roda uma única vez. Inventário cheio: ferramentas ficam como recompensa **pendente**. Personagem novo já começa com espada, túnica, machado e picareta na mochila.
- **Arte nova (pixel art, PNG transparente, sem suavização):** carvalho (saudável, danificada, toco, 64 × 72), depósito de pedra (saudável, rachado, restos, 48 × 40), machado, picareta, ícones de madeira e pedra, botão HARVEST, lascas de madeira, faíscas e fragmentos. **8 animações de coleta** no corpo e na túnica (`harvest_axe_*` e `harvest_pickaxe_*`, 4 direções, 4 quadros) e **camada de ferramenta** própria, sincronizada com o corpo; a arma fica escondida durante o golpe.
- **Interface:** painel do recurso selecionado (nome, resistência, ferramenta exigida em verde ou laranja, situação), botão HARVEST (apagado quando não dá para coletar), espaço de ferramenta nas janelas do personagem e da mochila, dica nova, avisos curtos sobre a cabeça do personagem e aviso do save do mundo. **Alvo de combate e alvo de coleta são independentes** (prioridade no toque: inimigo, depois recurso, depois limpar).
- **Navegação dos inimigos:** recursos em pé bloqueiam as células da grade de caminhos; tronco cortado libera, restos de pedra ocupam só a parte que sobrou.

### Alterado
- `scripts/data/item_data.gd`: tipo Ferramenta, espaço Ferramenta, camada visual Ferramenta, `tool_type` e `tool_power` (valores novos **no fim** das listas, para não mudar os números de itens antigos).
- `scripts/systems/equipment.gd`: terceiro espaço (ferramenta) e `restore` com o ID da ferramenta. `scripts/systems/inventory.gd`: `can_fit` (simula a entrega sem alterar o inventário). `scripts/systems/loot_system.gd`: quantidade máxima possível de uma tabela.
- `scripts/systems/game.gd`: save versão 2, migração, entrega de materiais de recursos, avisos de início. `scripts/systems/local_save_store.gd`: cópia de segurança antes da migração.
- `scripts/player.gd`, `scripts/player_visuals.gd`, `scenes/player.tscn`: animações de coleta, camada de ferramenta, nó "Harvester". O movimento, o ataque e a caixa de colisão **não foram alterados** (o personagem só fica parado durante o golpe de coleta).
- `scripts/world.gd` / `scenes/world.tscn`: recursos do mapa, estado do mundo e grade de caminhos. `scripts/main.gd`: prioridade de toque e ligação do botão HARVEST. `scripts/hud.gd` / `scenes/ui/hud.tscn`: painel, botão e avisos.
- `scenes/ui/character_window.*` e `inventory_window.*`: espaço de ferramenta. `assets/fx/fx_frames.tres`: efeitos novos.
- `data/game_config.tres`: itens iniciais e ferramentas da migração.
- `project.godot`: versão 0.5.0 e nova descrição. **O nome interno do projeto continua igual ao da 0.3 de propósito** (é ele que define a pasta do save no Godot); assim a 0.5 encontra o save da 0.3 e da 0.4.

### Novo (arquivos)
- `scripts/harvesting/` (`resource_node.gd`, `harvester.gd`, `harvest_rules.gd`, `chip_burst.gd`), `scripts/world/` (`world_state.gd`, `world_state_store.gd`), `scripts/data/resource_node_data.gd`.
- `scenes/resource_nodes/`, `data/resources/`, `data/loot/oak_loot.tres` e `stone_loot.tres`, `data/items/` (madeira, pedra, machado, picareta).
- `assets/resources/`, `assets/tools/`, `assets/effects/`, folhas de coleta em `assets/characters/` e `assets/equipment/`, ícones e botão em `assets/items/` e `assets/ui/`.

### Compatibilidade e avisos
- Um save da 0.3 ou da 0.4 **abre normalmente** na 0.5 (migração única, sem apagar nada).
- **Um save da 0.5 não deve ser aberto na 0.4:** a 0.4 não conhece a versão 2, guarda uma cópia do arquivo e começa um personagem novo. A cópia do save antigo da 0.4 também fica em `save_game_v1_backup.json`.

### Validação (o que foi realmente executado)
- **Executado:** validador de arquivos próprio (126 arquivos, 0 erros, 0 avisos); conferência das imagens e das posições dos recursos por programa; **183 verificações de lógica em Python** (réplicas dos algoritmos com os valores reais dos arquivos); leitura manual do código novo.
- **NÃO executado:** o projeto **não foi aberto nem rodado na Godot** (a engine não está disponível no ambiente de preparação). Nenhum dos 35 testes de aceitação foi feito dentro do jogo; eles estão no README para você marcar no aparelho.

### Fora do escopo (não implementado)
Crafting, construção, fome, sede, plantação, pesca, IA de animais, novos biomas, geração procedural, seed, carregamento por blocos, multiplayer, servidores, mods e durabilidade das ferramentas.

---

## 0.4.0 — Visual do personagem em camadas, equipamentos visíveis e atributo Força

Atualização feita **em cima da 0.3**, sem recriar o projeto.

### Auditoria da 0.3 (antes de mexer em qualquer arquivo)
- O guerreiro era uma única folha de imagens com tudo pintado junto (capacete, capa, escudo e espada); equipar só mudava números. O dano era a faixa base do jogador (6–10) mais o bônus da arma, somados no jogo; o salvamento já guardava os equipamentos por ID.
- Movimento, câmera, joystick, multitoque, seleção de alvo, ataque, IA do slime, loot, XP, inventário, equipamentos, janelas, mapa e TileSet: **conferidos e preservados**.

### Novo
- **Personagem em camadas:** corpo básico (cabelo, rosto, camisa, cinto, calça e botas; sem capacete, armadura, espada ou escudo) + camada de **armadura** + camada de **arma**. Cada equipamento tem a sua própria imagem de animação; nada de aparência genérica. Equipar mostra a peça, desequipar a remove, trocar substitui na mesma camada (nunca duas armas ou duas armaduras). Tudo atualiza na hora, sem reiniciar, inclusive ao carregar o save.
- **Arte nova (32 × 32, PNG transparente, sem suavização):** corpo básico, Túnica Acolchoada e Espada Simples, nas 4 direções, parado (2 quadros) e andando (4 quadros). Alinhamento de pés idêntico nas três folhas. Pernas, botas e sombra **idênticas pixel a pixel** às do guerreiro da 0.3 (1008/1008 pixels conferidos).
- **Sincronização:** as camadas copiam animação, quadro e progresso do corpo a cada atualização; ao parar ou mudar de direção, nada fica fora de compasso.
- **Ordem de desenho por direção:** a armadura fica sempre sobre o corpo; a espada fica na frente ao olhar para baixo e atrás ao olhar para cima, esquerda ou direita. A regra vem do arquivo do item (cada arma pode ter a sua).
- **As camadas acompanham os efeitos do corpo:** piscada de dano, escurecer ao morrer, avanço do golpe e brilho do level up.
- **ItemData ampliado:** camada visual (nenhuma, armadura, arma), animações próprias, deslocamento geral e por direção e direções em que fica atrás do corpo. Equipamento novo = um `.tres` novo, sem código.
- **Ícone de inventário ≠ sprite do corpo.** Inventário e sistema de equipamentos não conhecem o desenho; o visual do personagem apenas consulta o que está equipado.
- **Atributo Força:** Força = nível − 1; cada ponto soma +1 ao dano mínimo e ao máximo (nível 1: 6–10; nível 2: 7–11; nível 3: 8–12; nível 2 com Espada Simples: 9–13). Derivada do nível: **não é salva**, sem distribuição manual. Mantidos +10 de vida máxima e +10 de cura por nível. Valores em `data/game_config.tres` (Strength Per Level e Damage Per Strength).
- **Cálculo de dano único** no jogo: o ataque e a janela do personagem usam a mesma função; o bônus da arma e o da Força não se duplicam.
- **Janela do personagem ampliada:** nível, XP atual/necessário, vida atual/máxima, Força, dano base, bônus de Força, bônus de equipamento, dano final, arma e armadura equipadas. Atualiza ao subir de nível, equipar, desequipar, trocar e ao mudar a vida.
- **Aviso de level up:** além do "NÍVEL N!" e da animação existentes, aparece o texto laranja **FORÇA +N** (total, se subir vários níveis de uma vez).
- **Save não muda para o jogador, mas ficou mais seguro:** se o arquivo não puder ser lido, o jogo guarda uma cópia com **nome único** (sem sobrescrever cópias anteriores) e **avisa na tela** que um personagem novo foi criado, em vez de recomeçar em silêncio.
- **Validador próprio e réplicas da lógica em Python** atualizados para a 0.4 (veja "Validação").

### Alterado
- `scripts/data/item_data.gd`: campos e funções de visual do equipamento. `data/items/simple_sword.tres` e `padded_tunic.tres`: dados visuais.
- `scripts/data/game_config.gd` / `data/game_config.tres`: Strength Per Level e Damage Per Strength.
- `scripts/systems/game.gd`: Força, cálculo único do dano, aviso de save ilegível. Formato do save **inalterado** (`to_dict` igual ao da 0.3; versão do formato continua 1).
- `scripts/systems/local_save_store.gd`: cópia com nome único do save ilegível.
- `scripts/player.gd`: ataque usa o cálculo único; texto FORÇA +N. `scenes/player.tscn`: corpo novo + camadas de armadura e arma. Movimento, ataque, alcance, recarga, seleção de alvo, renascimento e a caixa de colisão **não foram alterados**.
- `scenes/ui/character_window.tscn` / `scripts/ui/character_window.gd`: janela ampliada. `scripts/hud.gd`: mostra o aviso de save ilegível.
- `project.godot`: versão 0.4.0 e nova descrição. **O nome interno do projeto continua igual ao da 0.3 de propósito**, porque o Godot guarda o save numa pasta com o nome do projeto; assim a 0.4 encontra o save da 0.3.

### Novo (arquivos)
- `scripts/player_visuals.gd` (monta e sincroniza as camadas), `assets/characters/base_sheet.png` + `base_frames.tres`, `assets/equipment/` (folhas e animações da túnica e da espada).

### Removido
- `assets/characters/warrior_sheet.png` e `warrior_frames.tres` (folha antiga com tudo pintado junto), substituídos pelo corpo básico e pelas camadas. `slash_fx.png` foi mantido.

### Decisões de design
- A capa e o capacete do guerreiro antigo não fazem parte do corpo básico (a especificação pede só roupas básicas, cabelo, calça e botas). A camisa continua vermelha, como a túnica antiga. O cabelo foi desenhado novo, porque antes ficava escondido pelo capacete.
- Não há escudo, porque não existe espaço de escudo.
- Nenhuma arma, armadura ou inimigo novo foi acrescentado.

### Mantido sem alterações
- Mapa e tiles, TileSet, `map_data.gd`, slime (arte, IA, estados), joystick e botão de ataque, câmera, fonte pixel, números flutuantes, `main.gd`, `world.gd`, `slime.gd`, `touch_controls.gd`, loot, XP, inventário, equipamentos (regras), ícones de itens e shaders.

### Balanceamento
- Nada da 0.3 foi alterado (vida 100, dano base 6–10, recarga 0,6 s, alcance 42 px; slime: vida 30, dano 3–5; XP 100 + (nível − 1) × 50). Novo apenas: +1 de dano mínimo e máximo por ponto de Força, e +1 Força por nível acima do 1.

### Validação
- Feita **sem a engine** (não havia Godot no ambiente): **o projeto NÃO foi executado na Godot.** Validador próprio (89 arquivos, 0 erros, 0 avisos): referências, árvores de nós, animações das três folhas, dados dos itens, Força e dano, higiene de tipos do GDScript, glifos da fonte, nome do projeto (pasta do save).
- **Arte conferida por programa e por prévia visual** (fora da Godot): tamanhos, transparência, alinhamento dos pés, identidade das pernas/botas/sombra com a 0.3.
- **Lógica reproduzida em Python** com os valores reais dos arquivos: 75 verificações passaram (Força, dano, vida, saves da 0.3, camadas visuais, ordem de desenho). Isso valida o desenho dos algoritmos, **não** o GDScript.
- **Não executado na Godot:** abertura do projeto e os 32 testes de aceitação. Veja o roteiro no README.

---

## 0.3.0 — Progressão, loot, inventário e equipamentos

Atualização feita **em cima da 0.2**, sem recriar o projeto.

### Auditoria da 0.2 (antes de mexer em qualquer arquivo)
- Não havia Autoloads. O slime emitia o sinal `died`, mas nada o escutava (não havia recompensas). Vida máxima (100) e dano (6–10) ficavam no próprio jogador.
- Camadas físicas, controles de toque (multitoque), seleção de alvo, ataque, IA e máquina de estados do slime, animações, feedback de combate, números de dano, renascimento, mapa e TileSet: **conferidos e preservados**.

### Novo
- **Sistema de experiência:** o slime dá 20 XP; a HUD mostra nível, barra e texto de XP, atualizados na hora; o XP excedente é preservado; várias subidas de nível numa só recompensa são tratadas; cada morte dá recompensa **uma única vez** (trava por vida do inimigo, reiniciada no renascimento).
- **Níveis:** começa no 1; XP necessário = 100 + (nível − 1) × 50; cada nível dá **+10 de vida máxima** e **recupera +10 de vida**; texto "NÍVEL N!", brilho no guerreiro, animação de Level Up (6 quadros) e piscada do indicador de nível na HUD.
- **Loot por tabelas** (`.tres`): item, chance (%), quantidade mínima e máxima; sorteio independente por item, uma rolagem por morte. Slime: Gelatina de Slime 100% e Cristal de Slime 25%, 1 unidade cada.
- **Itens como dados** (`ItemData`, um `.tres` por item): ID único, nome, descrição, ícone, tipo, empilhável, limite da pilha, espaço de equipamento e bônus. 4 itens: Gelatina de Slime, Cristal de Slime, Espada Simples (+2 Dano de Ataque), Túnica Acolchoada (+10 Vida Máxima). Catálogo carregado automaticamente da pasta `data/items/`.
- **Inventário de 20 espaços** (5 × 4): materiais empilham até 99, equipamentos são individuais; adicionar, remover, consultar, agrupar, dividir pilha, contar espaços livres. **Nenhum item some quando está cheio:** vira recompensa pendente (salva no arquivo), com aviso na tela e entrada automática quando houver espaço.
- **Equipamentos:** espaços Arma e Armadura; equipar, desequipar e substituir (o antigo volta ao inventário, no mesmo espaço); desequipar sem espaço livre é recusado sem perda; o bônus de ataque soma ao cálculo de dano existente; o bônus de vida soma à vida máxima e, ao remover, a vida atual é limitada ao novo máximo. Equipamentos iniciais (espada e túnica) só para **personagem novo**, no inventário e desequipados.
- **Janela do personagem** com valores reais: nível, XP atual/necessário, vida atual/máxima, dano atual, arma e armadura, espaços de equipamento e botão para desequipar.
- **Interface para celular:** botões de inventário e personagem (36 × 36) na HUD; janela do inventário (grade 5 × 4, ícones, quantidades, espaços vazios identificáveis, painel de informações, EQUIPAR/DESEQUIPAR, DIVIDIR, AGRUPAR, contador de pendentes); lista de avisos de recompensas e mensagens (+XP, +itens, inventário cheio…); só toque, sem arrastar e soltar. Atalhos no computador: I, C e Esc.
- **Despachante de toques da interface** (`ui_touch.gd`): acompanha cada dedo; toques na interface não viram joystick, ataque ou seleção no mundo. (Necessário porque o projeto usa toque direto, sem converter toque em clique.)
- **Salvamento local** em `user://save_game.json` (FileAccess + JSON): versão do formato, nível, XP, vida, inventário, pendentes e equipamentos, tudo por ID de item. Salva após mudanças (agrupadas em 0,6 s) e ao minimizar, perder o foco ou fechar. Gravação por arquivo temporário. Arquivo ausente, vazio, corrompido ou de versão futura não trava o jogo (personagem novo e cópia do arquivo inválido). Itens com ID desconhecido são preservados. O armazenamento fica isolado em `local_save_store.gd`, substituível no futuro.
- **Autoload único `Game`** com os sistemas (progressão, inventário, equipamentos, catálogo, salvamento); os sistemas são scripts independentes que não conhecem o `Game`. Sinais para mudanças de XP/nível, inventário e equipamentos.
- **Balanceamento centralizado** em `data/game_config.tres` (XP, vida por nível, recuperação por nível, XP por inimigo, tamanho do inventário, itens iniciais, atraso do salvamento).
- **Opção de teste "Ignore Save On Start"** em `data/game_config.tres` (desligada por padrão): começa um personagem novo ignorando o save.
- **Arte nova em pixel art (32 × 32):** ícones dos 4 itens, silhuetas de arma e armadura, molduras dos espaços, botões (mochila, personagem, fechar, ação), barra de XP e animação de Level Up.
- README em português com roteiro dos **29 testes de aceitação**, explicação dos novos sistemas e este changelog.

### Alterado
- `scripts/slime.gd` / `scenes/slime.tscn`: campos de identificador e tabela de loot, trava de recompensa por vida (reiniciada no renascimento). IA, estados, ataque e animações **não foram alterados**.
- `scripts/world.gd`: escuta a morte dos inimigos, entrega XP e loot e mostra "+N XP".
- `scripts/player.gd`: vida máxima real = base (100) + bônus de nível + bônus de equipamentos; dano = faixa existente (6–10) + bônus de ataque; vida atual restaurada do save; reação ao level up e à troca de equipamentos. Movimento, ataque, alcance, recarga, seleção de alvo e renascimento **não foram alterados**.
- `scripts/touch_controls.gd`: ignora toques que caem sobre a interface (um único teste no início; o restante do código é o mesmo).
- `scenes/ui/hud.tscn` / `scripts/hud.gd`: nível, XP, botões, avisos e janelas; vida do jogador mantida.
- `assets/fx/fx_frames.tres`: nova animação "levelup".
- `project.godot`: nome e versão 0.3.0; Autoload `Game`.

### Mantido sem alterações
- Mapa e tiles, TileSet, `map_data.gd`, arte e animações do guerreiro e do slime, joystick e botão de ataque, câmera, fonte pixel, números flutuantes, `main.gd` e shaders.

### Balanceamento
- Nenhum valor da 0.2 foi alterado (jogador: vida 100, dano 6–10, recarga 0,6 s, alcance 42 px; slime: vida 30, dano 3–5, intervalo 1,4 s, alcance 20 px, respawn 8 s). Os novos valores estão listados no README.

### Validação
- Feita **sem a engine** (não havia Godot no ambiente): referências de arquivos, IDs de recursos, árvores de nós, animações, dados (itens, loot, configuração), uso de `Game` e dos sistemas, sinais, chaves do save, higiene de tipos do GDScript, glifos da fonte, imagens; o próprio validador foi testado com erros plantados.
- **Lógica reproduzida em Python** (réplica dos algoritmos com os valores reais dos arquivos): 42 verificações passaram (XP e níveis, 200 mil sorteios de loot, pilhas de 99, inventário cheio e pendentes, equipar/desequipar/substituir, saves ausentes, corrompidos e de versão futura). Isso valida o desenho dos algoritmos, **não** o GDScript.
- **Não executado na Godot:** abertura do projeto e os 29 testes de aceitação. Veja o roteiro no README.

---

## 0.2.0 — IA dos inimigos, design de combate e game feel

Atualização feita **em cima da 0.1**, sem recriar o projeto.

### Novo
- **IA do slime por estados:** Parado, Vagando, Perseguindo, Aviso (wind-up), Golpe, Recuperação, Voltando, Ferido e Morte.
- **Detecção (aggro)** de 96 px por área de colisão, com **linha de visão** bloqueada por árvores, pedras e cercas.
- **Perseguição com limite (leash):** desiste por distância do jogador (160 px), distância de casa (200 px) ou 2,5 s sem enxergar o jogador; volta para casa e recupera a vida.
- **Movimento físico com contorno de obstáculos** pela grade de tiles do mapa, com detecção de "preso".
- **Ataque em 3 momentos:** aviso de 0,5 s (círculo vermelho e ícone de alerta), golpe de 0,2 s (confere distância no impacto, senão **ERROU!**), recuperação de 0,5 s; intervalo mínimo de 1,4 s.
- **Arte nova do slime** (32 × 32) com 7 animações; efeitos de impacto, poeira e alerta; piscada por shader; tremor de câmera curto.
- **Ajustes pelo Inspetor** para vida, velocidade, detecção, tempos, dano, alcance, empurrão, respawn e vagar.

### Alterado
- `slime.gd` reescrito (máquina de estados); `slime.tscn` reconstruída; `world.gd` monta a grade de navegação; `player.gd` / `player.tscn` ganharam piscada, faísca e tremor de câmera.

## 0.1.0 — Protótipo inicial

- Guerreiro com 4 direções e animações, mapa em pixel art com TileSet e colisões, câmera, joystick virtual e botão de ataque, seleção de alvo, ataque com recarga, slime parado ou vagando, números de dano e renascimento, HUD de vida.
