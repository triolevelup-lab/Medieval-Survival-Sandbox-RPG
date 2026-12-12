# 0.8.0 — World & Environment System: relatório final

Atualização feita **em cima da 0.7.1**, no ramo `claude/exciting-gates-7vdupq`. A 0.7.1 estável continua intacta no
primeiro commit do ramo (`Baseline: Projeto Medieval Prototipo 0.7.1`, ponto de recuperação). Nenhum sistema que
funcionava foi substituído, e nenhuma funcionalidade foi removida.

> **Resumo honesto dos testes:** tudo o que está marcado como testado aqui foi testado **no motor Godot 4.3 de
> verdade**, num computador Linux na nuvem: sem janela (testes automáticos) e com desenho por software (capturas de
> tela). **Nada foi testado num aparelho Android nem dentro do editor do Godot.** A seção E separa cada tipo de teste
> e lista o que você precisa conferir no celular.

---

## A. Diagnóstico (Etapa 1)

Detalhes em `docs/080_DIAGNOSTICO_E_ARQUITETURA.md`, escrito antes de qualquer mudança de estrutura.

- A 0.7.1 foi importada e executada na Godot 4.3 antes de qualquer mudança: abre sem erro, converte as 85 árvores do
  mapa e carrega as 51 peças de construção.
- **Confirmado no código:**
  - save do personagem em `user://save_game.json` (versão 2);
  - save do mundo em `user://world_save.json` (versão 2);
  - `world_id = "demo_world"`;
  - nome do projeto `Medieval MMORPG - Prototipo 0.3`. Esse nome define a pasta dos saves e **não foi mudado**.
- **O que já estava bom:**
  - recursos com ID fixo e estado salvo só quando muda;
  - dados em `.tres`;
  - gravação segura (arquivo temporário + troca);
  - cópias de segurança nas migrações.
- **Problemas para um mundo grande:**
  1. tamanho do mapa fixo em vários lugares (câmera, paredes da borda, A\*, áreas de colocação e de construção);
  2. tudo carregado o tempo todo;
  3. detector de cômodos limitado a 160 células para **todas** as paredes do mundo (veja a correção medida no
     documento: com casas longe, os cômodos deixam de ser reconhecidos);
  4. varreduras de todos os nós a cada toque ou arrasto;
  5. o save do mundo inteiro regravado a cada golpe;
  6. A\* do tamanho do mapa;
  7. posição do jogador não era salva.

## B. Sistemas (o que foi feito)

### B1. Mundo, regiões e chunks
- **Mundo planejado** (não aleatório), descrito por imagens onde 1 pixel = 1 tile.
  - Imagens: `terrain.png` (terreno), `biome.png` (bioma) e `density.png` (densidade da vegetação; preto = nada nasce).
  - O mapa de cada lugar é um `MapDefinition` (`data/world/maps/*.tres`) com marcadores (entradas e saídas de
    caverna, pontos de interesse, início) e regiões com nome. Tudo usa IDs, nunca referências de nó.
- **Superfície "Terras de Valdora":** 384 × 384 tiles (12 288 px de lado).
  - Contém 10 biomas, 13 terrenos, 3 lagos, 2 rios com 3 vaus, estradas, 4 lugares marcados e 3 entradas de caverna.
  - **O mapa da 0.7.1 fica exatamente onde estava**, nos tiles (0,0)–(39,27), e virou o "Vale Inicial". Nenhuma
    coordenada salva mudou.
- **Chunks** de 16 × 16 tiles carregam e descarregam sozinhos em volta da câmera.
  - Margens: carrega a 6 tiles da borda da tela; descarrega a 20 tiles (folga para não piscar).
  - A montagem é feita em passos pequenos, sob um orçamento de tempo por quadro: pinta o chão, depois colisão e
    plano de objetos, depois os objetos aos poucos.
- **IDs estáveis:**
  - cada árvore e rocha tem o ID `<mapa>:t_<x>_<y>` ou `<mapa>:r_<x>_<y>`, calculado da posição;
  - o mesmo mundo gera sempre os mesmos objetos, com os mesmos IDs, com **qualquer** tamanho de chunk (medido:
    seção E2).
- **Dados originais × dados do jogador:** o que vem das imagens nunca é gravado. Só se grava o que o jogador mudou
  (árvore danificada ou cortada, rocha minerada, construções, posição e mapa do jogador).
- **Coordenadas:**
  - tile global = tile local + deslocamento do mapa;
  - cada caverna ocupa uma faixa própria de coordenadas, longe da superfície;
  - o painel de depuração mostra tile global, local, chunk e região de gravação.

### B2. Save do mundo (versão 3, compatível)
- **`user://world_save.json` continua sendo o arquivo principal** (mesmo caminho e mesmo `world_id`), agora versão 3.
  - `nodes`: os registros da 0.7.1 continuam aqui, do mesmo jeito.
  - `structures`: igual à 0.7.1.
  - Seções novas: `player` (mapa, posição e posição de volta da caverna), `maps` e `storage`.
- **Registros dos recursos novos** ficam em `user://world/demo_world/<mapa>/r_<x>_<y>.json`.
  - Há um arquivo por região de gravação de 32 × 32 tiles, fixa e independente do tamanho do chunk.
  - Cada arquivo só é gravado quando aquela região muda; a gravação é segura (temporário + troca).
- **Migração 0.7.1 → 0.8.0 automática:**
  - reconhece a versão;
  - preserva tudo;
  - faz **uma** cópia de segurança antes da primeira gravação: `user://world_save_v2_pre080_backup.json`;
  - não duplica nada;
  - nunca recomeça o mundo.
- `user://save_game.json` (personagem) **não mudou de formato** (continua versão 2).
- **Posição do jogador:** anotada a cada segundo quando o jogador andou 64 px ou mais. Vai para o disco:
  - ao viajar entre mapas;
  - quando o jogo vai para segundo plano ou fecha;
  - a cada 45 s se houver mudança;
  - junto com qualquer outra gravação do mundo (corte, construção).
- Os testes automáticos usam a pasta `user://test_sandbox/` (argumento `-- --test-saves`) e **nunca** tocam no save
  de verdade.

### B3. Biomas
Os biomas são dados (`data/world/biomes/*.tres`): vale inicial, planície, floresta temperada, floresta densa,
floresta tropical, floresta de pinheiros, região fria, região seca, montanhas e caverna. Cada um define:
- espécies de árvore e de rocha, com peso;
- densidade;
- terrenos onde cada coisa pode nascer;
- decoração.

### B4. Terrenos e transições
- **13 terrenos** (`data/world/terrains/*.tres`):
  - grama, grama escura, terra, terra seca, areia, neve, chão de pedra, paredão de pedra;
  - água funda, água rasa;
  - estrada de terra;
  - chão e parede de caverna.
- **Transições numa grade dupla** com prioridade: **junções de 3 ou 4 terrenos funcionam**, sem um tile por
  combinação.
- **Continuidade:** o desenho lê o terreno global, então não há emenda visível entre chunks.
- **Estrada:** a estrada de terra usa a **arte original** do tileset. Fora da grama ela vira trilha de terra, porque a
  arte original tem borda de grama.

### B5. Árvores e rochas
- **Espécies por dados.** Vida e madeira são proporcionais ao tamanho: pequena 2/2, média 3/3, grande 5/5,
  gigante 8/8.
- **Corte:**
  - com o machado, pelo mesmo coletor da 0.7.1;
  - o estado (danificada ou toco) fica salvo;
  - a recompensa sai **uma vez só**.
- **Mineração:** com a picareta; o estado fica salvo. Só existe o material **Pedra**: nenhum item novo foi criado.
- **Espaçamento:** árvores grandes ou gigantes só nascem numa grade de 4 × 4 tiles.
- **Folha 512 × 640 (4 × 4 células de 128 × 160):** o recortador `tools/world_authoring/tree_sheet_slicer.gd`
  - acha a base do tronco pelo canal alfa;
  - alinha todos os estados pela base;
  - **não redimensiona nada**;
  - gera as espécies e uma imagem de conferência.

  Com `"replaces"`, a espécie nova toma o lugar de uma provisória em todos os biomas. Testado com uma folha
  sintética: base exata em todas as células, o tronco cai exatamente no ponto do objeto no desenho do jogo, e a troca
  tirou o pinheiro provisório dos 4 biomas. **Sua folha ainda não foi recebida.**

### B6. Água
- **Funda:** bloqueia a passagem. A colisão é feita de poucos retângulos juntados por chunk.
- **Rasa:** dá para andar (margens e vaus).
- **Animação:** a animação nativa do TileSet é compartilhada por todos os tiles, sem custo por tile.
- **Rios e lagos:** têm forma natural, com margens e curvas, e são contínuos entre chunks.
- **Preparado para o futuro:** `water_depth` (0 seco, 1 rasa, 2 funda) para nadar, pescar e barcos. **Nada disso foi
  implementado.**

### B7. Cavernas
- **Três cavernas,** cada uma um mapa separado com ID, imagens e arquivos de gravação próprios:
  - Gruta do Bosque (40 × 32 tiles);
  - Caverna da Montanha (64 × 48);
  - Cavernas Profundas (96 × 72).
- **Entrar e sair:** toque na entrada, de perto.
  - A tela escurece, os chunks da superfície saem da memória e os objetos globais da superfície são desligados
    (bancadas, construções, slimes).
  - A caverna carrega com luz mais escura e o nome dela aparece.
  - Ao sair, o jogador volta **para onde entrou**.
- **Persistência:** cada caverna guarda o estado das rochas.
- **Sem inimigos.**
- **Construção:** não é permitida dentro das cavernas (regra de dados do mapa).

### B8. Desenho (renderização)
- **Ordenação por Y** como na 0.7.1. A origem das árvores é a base do tronco.
- **Copas transparentes:** ficam semitransparentes (55%) quando o jogador passa por trás.
- **Telhados:** a transparência continua funcionando. O detector de cômodos agora separa as casas em grupos ligados
  (antes, um retângulo com todas as paredes do mundo). Teste em E1.

### B9. Desempenho (Etapa 8)
Os parâmetros foram escolhidos **por medição** (dados brutos em `docs/080_MEDICOES.md`, ferramenta
`tools/world_authoring/benchmark_world.gd`):

| Parâmetro | Valor | Por quê (medido, no computador) |
|---|---|---|
| tamanho do chunk | 16 tiles | 24 e 32 têm passos de 2,7–7,5 ms. 8 e 12 dão o mesmo custo por quadro, mas montam 2–3 vezes mais chunks. Nenhum tamanho deixou buraco visível |
| margem para carregar | 6 tiles | nenhuma margem testada (2 a 8) deixou buraco, nem com a montagem 8 vezes mais lenta e o jogador 3 vezes mais rápido. Mas com 2 tiles a folga seria de ~0,7 s andando normal (~0,24 s a 3×), apertada para um celular a 30 FPS |
| margem para descarregar | 20 tiles | reduzir para 12 economiza ~0,2 MB e nenhum nó no pico andando normal (2 358 nós nos dois casos). A folga maior evita carregar e descarregar de novo ao voltar |
| orçamento por quadro | 3 ms | com o passo de terreno dividido e a estimativa do próximo passo, o maior passo andando normal caiu de 2,41 para 1,40 ms e o pior quadro de 4,67 para 4,07 ms. A 3× houve um pico isolado de 3,33 ms (antes 2,76), mas os quadros acima de 3 ms caíram de 55 para 18 |
| limite de chunks | 40 | é só um teto de segurança: com chunk 16 e estas margens, no máximo 16 foram usados |
| navegação (A\*) | janela de 3 × 3 chunks | refeita em ~2,3 ms; antes era o mapa inteiro |

Outras medidas:
- toque, colocação e construção consultam um **índice espacial** em vez de percorrer todos os nós;
- objetos fora dos chunks carregados ficam desligados (sem física, sem processamento, sem desenho);
- a cena das árvores e rochas novas é mais leve (sem o `Area2D` não usado).

### B10. Ferramentas de depuração (desligadas por padrão)
Liga e desliga com **F3** no computador ou **toque com três dedos** no celular. Mostra:
- grade de chunks, com carregados e em montagem;
- coordenadas global e local, chunk e região de gravação;
- região, bioma e terreno, com o aviso "(arte provisória)";
- FPS, memória, nós e chamadas de desenho;
- tempos de montagem e navegação;
- números do save;
- passagens e um minimapa.

Não muda nada no jogo e não grava nada. Para ligar já no início: `data/world/world_config.tres` →
`debug_overlay_on_start`. Para registrar cada chunk no log: `log_chunk_events`.

## C. Arquivos

### Novos (principais)
| Onde | O quê |
|---|---|
| `scripts/world/` | `chunk_manager.gd` (chunks, índice espacial, nós globais), `map_source.gd` (leitura das imagens do mapa), `terrain_tileset.gd` + `terrain_painter.gd` (terrenos e transições), `object_scatter.gd` (o que nasce onde), `world_navigation.gd` (A\* em janela), `world_link.gd` (entradas e saídas), `debug/world_debug_overlay.gd` |
| `scripts/world/data/` | classes de dados: `world_config.gd`, `map_definition.gd`, `terrain_definition.gd`, `biome_definition.gd`, `world_marker.gd`, `world_region.gd` |
| `scripts/systems/save_paths.gd` | pasta de saves (normal = `user://`, testes = `user://test_sandbox/`) |
| `scenes/resource_nodes/world_resource.tscn` | cena leve das árvores e rochas do mundo |
| `data/world/` | `world_config.tres`, `maps/` (4 mapas + imagens), `terrains/` (13), `biomes/` (10), `species/` (7), `loot/` (8 tabelas: madeira 2/3/5/8 e pedra 1/2/3/5) |
| `assets/world/placeholder/` | arte **provisória** (lista em `docs/080_ASSETS_PENDENTES.md`) |
| `tools/world_authoring/` | `generate_world.py` (gera o mundo planejado), `generate_placeholders.py`, `tree_sheet_slicer.gd` + `slice_tree_sheet.gd` + `slice_tree_sheet_editor.gd` + `tree_sheet.example.json`, `validate_world.gd`, `benchmark_world.gd` |
| `tests/` | `world_tests.gd`, `run_world_tests.sh`, `fixtures/save_071/` (save **gerado pela própria 0.7.1**) |
| `docs/` | `080_DIAGNOSTICO_E_ARQUITETURA.md`, `080_MEDICOES.md`, `080_ASSETS_PENDENTES.md`, este relatório |

### Modificados (18 arquivos; 401 arquivos novos)
| Arquivo | O que mudou |
|---|---|
| `scripts/world.gd` | liga o mundo novo (mapas, chunks, navegação em janela, viagens, posição do jogador, transparência das copas). A API antiga continua igual; o preenchimento e a conversão das árvores da 0.7.1 não mudaram |
| `scripts/world/world_state.gd` | save versão 3: regiões, posição do jogador, migração e cópia de segurança |
| `scripts/world/world_state_store.gd`, `scripts/systems/local_save_store.gd` | caminhos passam por `SavePaths` (iguais no jogo normal) |
| `scripts/building/building_system.gd` | área de construção perguntada ao mundo; busca de recursos pelo índice |
| `scripts/building/building_room_detector.gd` | cômodos por grupos de paredes ligadas |
| `scripts/harvesting/resource_node.gd` | área de seleção opcional; transparência da copa |
| `scripts/data/resource_node_data.gd` | campos novos opcionais: categoria, tamanho, material, transparência da copa, provisório |
| `scripts/main.gd` | toque em entrada ou saída de caverna |
| `scripts/player.gd` | `set_spawn_point` (renascer no mapa atual) |
| `data/resources/oak_tree*.tres`, `stone_deposit.tres` | só os campos novos; os valores antigos são iguais |
| `project.godot` | `config/version` 0.8.0 e descrição. **`config/name` não mudou** |
| `.gitignore` | cache do Python das ferramentas |
| `README.md`, `CHANGELOG.md` | seção e entrada da 0.8.0 no topo; o texto das versões anteriores continua |

## D. Compatibilidade

| Item | Situação |
|---|---|
| `user://save_game.json` | mesmo caminho e mesmo formato (versão 2) |
| `user://world_save.json` | mesmo caminho; versão 2 → 3 automática; `world_id = "demo_world"` mantido |
| Nome do projeto / pasta dos saves | `Medieval MMORPG - Prototipo 0.3`, **sem mudança** |
| Coordenadas antigas | o mapa da 0.7.1 está no mesmo lugar: construções, bancadas e as 92 árvores/pedras têm a mesma posição e o mesmo ID |
| Registros antigos (`nodes`) | lidos e gravados como antes; registros desconhecidos são preservados |
| Cópia de segurança | `user://world_save_v2_pre080_backup.json`, uma vez, antes da primeira gravação 0.8.0; não é refeita nas aberturas seguintes |
| Duplicação | testada: reabrir não duplica bancada, peça nem registro |
| Recompensa | testada: cortar, descarregar, recarregar e reabrir não dão madeira ou pedra de novo |
| Sistemas da 0.7.1 | coleta, fabricação, equipamentos, inventário, construção manual com martelo, telhados e portas: o código foi mantido. Coleta, fabricação, equipar e inventário foram testados (E1) |

> **Atenção — voltar para a 0.7.1:** depois de abrir o save com a 0.8.0, **não abra o mesmo save com a 0.7.1.** Ela não
> conhece a versão 3: guarda uma cópia do arquivo e começa o mundo do zero. Se precisar voltar, restaure
> `world_save_v2_pre080_backup.json` como `world_save.json`. O que foi feito na 0.8.0 se perde nesse caso.

## E. Testes

### E1. Testes automáticos no motor (Godot 4.3, sem janela)
Rodar: `GODOT=/caminho/do/godot tests/run_world_tests.sh`. Cada fase é um processo novo do Godot, então "fechar e
reabrir o jogo" é de verdade. **Resultado da última execução: 110 verificações, 0 falhas.**

| Fase | Verificações | O que confere |
|---|---|---|
| `fresh` (jogo novo) | 56 | mapa inicial e ponto de início; 85 árvores convertidas e tiles do mapa antigo; chunk distante descarrega; limite de chunks; **mesmos objetos e IDs ao recarregar**; dano parcial salvo na região e restaurado; corte total com madeira **uma vez**; toco não coleta de novo e continua toco; rocha com picareta; machado não serve para rocha; **água funda tem colisão, rasa não; o jogador anda até a margem e não entra na funda**; construir fora do mapa antigo (bancada e piso), água não é área de construção; **caverna**: entrar, superfície desligada, sem inimigos, sem construção, minerar, sair para onde entrou, entrar de novo e a rocha continua minerada; fabricação, equipar/desequipar, martelo, inventário; termina **dentro de uma caverna** e grava |
| `restart` (reabrir) | 15 | volta dentro da caverna, na posição salva; inventário igual (sem duplicar nem perder); árvores, rocha, bancada e piso restaurados; rocha da caverna continua minerada |
| `migrate` (save **real** da 0.7.1) | 16 | versão 2 lida; cópia de segurança criada; jogador no início antigo; árvore cortada, carvalho com dano e depósito esgotado da 0.7.1 mantidos; bancada (uma só) e piso restaurados; inventário 3 madeira / 7 pedra; vira versão 3 com os 3 registros e as 2 estruturas; `world_id` mantido; save do personagem continua versão 2 |
| `migrate2` (reabrir de novo) | 14 | nada duplicado, nada perdido, cópia de segurança intacta |
| `rooms_setup` + `rooms_check` | 1 + 8 | três casas prontas (duas a 180 células de distância) reabertas do save: cada uma é um cômodo; o telhado da casa onde o jogador entra fica transparente e o das outras não; longe, volta ao normal; telhado parcial de um cômodo fica transparente |

O save da 0.7.1 usado na migração **foi gerado pelo código da 0.7.1** (commit estável, numa cópia separada com pasta
de save própria), não escrito à mão.

Os testes também **falham quando deveriam**:
- com a restauração do estado desligada de propósito, falham 3 + 4 verificações;
- com o detector de cômodos da 0.7.1 de volta, falham as 2 verificações que dependem dele.

### E2. Ferramentas rodadas no motor
| Ferramenta | Resultado |
|---|---|
| `validate_world.gd` | **0 problemas.** <br>• Superfície: 100 530 tiles alcançáveis a pé a partir do início; os 3 lagos têm margem alcançável. <br>• Alcançáveis a pé: todas as entradas de caverna e lugares, e a chegada de todas as 6 passagens. <br>• Cavernas: a saída é alcançável em todas. <br>• Vaus: o vau oeste liga as margens; o leste e o sul são **atalhos**, porque dá para contornar os rios pela nascente nos lagos. <br>• Objetos: 4 574 árvores, 802 rochas e 3 430 decorações na superfície; 11, 28 e 76 rochas nas cavernas |
| `benchmark_world.gd` | números da seção B9 e de `docs/080_MEDICOES.md`. **Mesmo mundo com chunk de 8, 12, 16, 24 e 32 tiles: sim** |
| recortador de árvores (folha **sintética**, numa cópia do projeto) | base do tronco detectada exatamente (64,149), (60,153), (64,139); avisos corretos (desenho na borda, toco ausente, `replaces` sem alvo); desenhado no jogo, o pixel acima da origem é o tronco nos 5 casos; nenhum redimensionamento; `replaces: pine_tree` tirou o pinheiro dos 4 biomas e o validador seguiu com 0 problemas |

### E3. Execução com imagem (desenho por software, sem placa de vídeo)
Capturas de tela do jogo rodando com o renderizador GL Compatibility em Xvfb. O FPS nessas capturas **não vale nada**:
é desenho por software. Foram conferidos visualmente:
- o mapa antigo intacto;
- transições grama/areia/água/pedra/neve;
- rios com vaus, lagos, floresta densa, região fria com pinheiros nevados, região seca, montanhas com trilha de terra;
- entradas de caverna;
- interior de caverna (entrando pela passagem de verdade);
- copas transparentes;
- painel de depuração legível;
- árvore grande gerada pelo recortador no meio da floresta.

### E4. Editor do Godot
**Não testado.** O editor não foi aberto (não há tela aqui).
- O que foi feito sem o editor:
  - importação pelo modo `--import`, a mesma etapa de importação do editor;
  - todos os `.tres` carregados pelo motor sem erro;
  - o zip `Projeto_Medieval_Prototipo_080.zip` (feito com os arquivos do commit) extraído numa pasta nova, importado
    do zero e com a bateria de testes rodada lá dentro: 110 verificações, 0 falhas. Na **primeira** importação do zero
    a Godot mostra erros da fonte `pixel_font.fnt` (o tema é lido antes de a fonte ser importada). O zip da 0.7.1
    mostra os mesmos erros. Na segunda importação há 0 erros.
- O botão do recortador no editor (`slice_tree_sheet_editor.gd`, Arquivo → Executar) **não foi executado**. A mesma
  lógica foi testada pela linha de comando.

### E5. Android
**Nada foi testado num aparelho.** Para conferir no celular (painel de depuração ligado com três dedos):
1. **Importar e abrir:** importe o projeto no Godot Android e abra o jogo com o save da 0.7.1 no aparelho. Confira:
   - o mundo antigo, o inventário e as construções iguais;
   - o arquivo `world_save_v2_pre080_backup.json` criado.
2. **Andar:** ande pela floresta densa e pela floresta temperada. Veja se há travadas e anote estas linhas do painel:
   - "Montagem: passo maior";
   - FPS;
   - memória.
3. **Correr pelas bordas:** corra pelas bordas da tela. Não pode aparecer pedaço de chão vazio.
4. **Cortar e minerar:** corte uma árvore e minere uma rocha longe do início, feche o app pelo multitarefa e reabra.
   - Devem continuar cortada e minerada.
   - Você deve voltar no mesmo lugar.
5. **Cavernas:** entre e saia pelas cavernas. Confira o escurecimento, a volta na entrada e se o toque na passagem
   responde de perto.
6. **Água:** use o joystick contra a água funda (não entra) e atravesse a rasa.
7. **Toque com três dedos:** confira se ele não atrapalha o joystick nem o botão de ataque.
8. **Copas e telhados:** confira a transparência das copas e dos telhados.

Se houver travadas, os primeiros ajustes ficam em `data/world/world_config.tres`: `build_budget_ms` 3 → 2 e
`objects_per_step` 10 → 6.

## F. Assets pendentes

Lista exata, com formato, tamanho e situação de cada item, em **`docs/080_ASSETS_PENDENTES.md`**. Resumo:
- **Terrenos:**
  - transições (14 tiles) de grama, terra e areia; os tiles cheios desses três já são a arte original;
  - tiles cheios + transições de grama escura, terra seca, neve, chão de pedra, paredão, chão e parede de caverna;
  - água funda e rasa com 4 quadros de animação.
- **Árvores:** a folha PNG 512 × 640 e o manifesto, que trocam as 4 espécies provisórias (pinheiro, pinheiro nevado,
  tropical, seca).
- **Cavernas:** imagem da entrada e da saída.
- **Rochas:** nada obrigatório. Já usam arte original do tileset; rochas grandes com arte própria são opcionais.

## G. Próximos passos

1. **Testar no Android** com o roteiro da seção E5 e me mandar os números do painel (passo maior, FPS, memória).
2. **Mandar os terrenos** no formato de `docs/080_ASSETS_PENDENTES.md` (ou no seu formato, e eu ajusto os `.tres`).
3. **Mandar a folha de árvores (PNG)** e rodar o recortador:
   1. copie a folha para `assets/world/trees/` e abra o projeto no editor (ele importa a imagem);
   2. copie `tools/world_authoring/tree_sheet.example.json` para `tree_sheet.json` e diga qual célula é qual árvore.
      Para trocar uma árvore provisória, use `"replaces": "pine_tree"` (ou `snowy_pine_tree`, `tropical_tree`,
      `dry_tree`): a espécie nova entra no lugar dela em todos os biomas, com o mesmo peso;
   3. no editor, abra `tools/world_authoring/slice_tree_sheet_editor.gd` → Arquivo → Executar. Pela linha de comando:
      `godot --headless --path . --script res://tools/world_authoring/slice_tree_sheet.gd -- --test-saves`;
   4. confira a imagem de conferência (o caminho aparece na saída);
   5. rode `validate_world.gd` (comando no cabeçalho do arquivo).

   Trocar as espécies de um bioma muda as árvores que **ainda não foram tocadas**. Uma árvore já cortada cuja espécie
   mudou volta a aparecer: o registro dela é ignorado, com aviso no log. Uma espécie grande ou gigante só nasce na
   grade de 4 × 4 tiles; fora dela nasce a primeira espécie pequena ou média do bioma (testado com a folha sintética:
   o pinheiro provisório sumiu dos 4 biomas e a árvore grande de teste nasceu 219 vezes).
4. **Mudar o mundo:** edite `tools/world_authoring/generate_world.py` (centros de bioma, lagos, rios, vaus, estradas,
   cavernas, lugares) e rode `python3 tools/world_authoring/generate_world.py` (precisa de Python com numpy e Pillow).
   Depois rode `validate_world.gd`. Também dá para pintar as imagens à mão com as cores exatas dos `.tres`, mas rodar o
   gerador depois apaga essas edições.
5. **Antes de exportar o APK:** no preset de exportação, exclua `tests/*` e `tools/*` (não fazem parte do jogo). O
   arquivo de presets não está no repositório, então não pude fazer isso por você.
6. **Fora do escopo desta versão, mas preparado:**
   - nadar, pescar e barcos (`water_depth` dos terrenos);
   - inimigos de caverna (as cavernas são mapas separados, com regras próprias);
   - streaming das construções quando houver muitas (hoje elas são desligadas, não descarregadas).
