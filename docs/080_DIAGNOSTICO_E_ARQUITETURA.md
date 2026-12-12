# 0.8.0 — Diagnóstico da 0.7.1 e arquitetura do mundo

Documento das Etapas 1 e 2 (auditoria e arquitetura), escrito **antes** de mexer na estrutura do projeto.
A 0.7.1 original está guardada no repositório no commit `Baseline: Projeto Medieval Prototipo 0.7.1` (ponto de recuperação).

## 1. Diagnóstico da 0.7.1

### 1.1 Primeira execução real na engine
As versões anteriores nunca tinham sido abertas numa Godot por quem as preparou. Nesta auditoria a 0.7.1 foi
**importada e executada na Godot 4.3-stable** (Linux, modo headless e também com renderização GL Compatibility
por software via Xvfb). Resultado: abre sem erro de script, e o log mostra
`[Árvores do mapa 0.5.1] 85/85 convertidas ... => OK` e `[Construção 0.7] Peças carregadas: 51 (0 com problema)`.
Isto confirma a base, mas **não substitui** o teste no Android.

### 1.2 Estrutura
| Parte | Onde | Observação |
|---|---|---|
| Autoload | `Game` (`scripts/systems/game.gd`) | Personagem: progressão, inventário (20), equipamentos, criação, catálogo de peças, save do personagem |
| Cena principal | `main.tscn` → `World` + `HUD` | `main.gd` liga toques, coleta, bancadas, construção, edição |
| Mundo | `world.tscn` + `world.gd` | 3 `TileMapLayer` (Ground, Objects, Canopy) pintadas de `map_data.gd` (40 × 28 tiles de 32 px = 1280 × 896 px), paredes invisíveis na borda, A* (`AStarGrid2D`, células de 16 px) para os slimes |
| Recursos | `resource_node.gd` + `resource_node_data.gd` (.tres) | 4 carvalhos e 3 pedras na cena; 85 árvores convertidas dos tiles (`map_trees.gd` + `tree_placements.gd`) — 92 recursos com `node_id` fixo |
| Coleta | `harvester.gd` + `harvest_rules.gd` | Alvo de interação, ferramenta, alcance, caminho livre (raio), inventário cheio, recompensa única no esgotamento |
| Estado do mundo | `world_state.gd` + `world_state_store.gd` | `user://world_save.json`, versão 2, `world_id = demo_world`, seções `nodes` (recursos alterados) e `structures` (bancadas e peças) |
| Save do personagem | `local_save_store.gd` | `user://save_game.json`, versão 2 |
| Construção | `building_system.gd` + grade + autotiler + detector de cômodos | Peças globais (nós), grade global por célula/borda/vértice, telhado transparente por cômodo |
| Renderização | `Entities` com Y-Sort | Pisos numa camada abaixo, telhados numa camada z = 20 |

Confirmado no código: save do personagem em `user://save_game.json`, mundo em `user://world_save.json`,
`world_id = "demo_world"`, e `config/name = "Medieval MMORPG - Prototipo 0.3"` (define a pasta de save — **não pode mudar**).

### 1.3 O que já estava bem preparado
- Recursos com **ID estável** e estado salvo **só quando muda** (`nodes`), com preservação de registros desconhecidos.
- Dados por `Resource` (.tres) para itens, recursos, loot, peças e receitas — o padrão a seguir.
- Gravação segura (arquivo temporário + troca), cópias de arquivos inválidos e backups de migração.

### 1.4 Limitações e riscos encontrados para um mundo grande
1. **Tamanho fixo em todo lugar:** `MapData.WIDTH/HEIGHT` limita a câmera, as paredes, a grade A*, a área de colocação
   da bancada (`check_placement`) e a área de construção (`BuildingSystem._in_build_area`).
2. **Tudo carregado sempre:** o mapa inteiro é pintado no início; todos os recursos são nós permanentes.
3. **Detector de cômodos:** usa o retângulo que contém **todas** as paredes do mundo (limite 160 células). Num mundo grande,
   duas casas distantes fariam esse retângulo passar do limite e **nenhum telhado ficaria transparente** — quebra a 0.7.1.
   > **Correção (Etapa 9, medido):** o efeito é menor do que escrevi aqui. O teste `rooms_check` rodado com o detector
   > da 0.7.1 mostrou que, com as casas longe, **os cômodos deixam de ser reconhecidos** (room_id 0 no save) e um telhado
   > só fica transparente se estiver **logo acima** do jogador (outra regra da 0.7.1 continua funcionando). Quebra, por
   > exemplo, a casa com telhado parcial. Com o detector da 0.8.0 os 8 itens do teste passam; com o da 0.7.1, 2 falham.
4. **Varreduras globais:** toque, colocação e construção percorrem todos os nós dos grupos (`resource_nodes`, `structures`).
   Com milhares de árvores, isso pesa a cada arrasto da prévia.
5. **`world_state` único:** gravar o arquivo inteiro a cada golpe fica caro quando há milhares de registros.
6. **A\* do tamanho do mapa:** com um mapa grande a grade teria milhões de pontos (memória do Android).
7. **Posição do jogador não é salva** (sempre nasce no ponto fixo).
8. A cena do recurso tem um `Area2D` de seleção que não é usado pela física (o toque usa matemática de retângulo):
   3 nós a mais por árvore.

## 2. Decisões de arquitetura (com o porquê)

### D1. O mapa da 0.7.1 continua na origem do mundo
O mapa antigo vira a **região inicial** ("Vale Inicial") nos tiles (0,0)–(39,27) do mundo grande. Assim **nenhuma
coordenada salva muda**: células das construções, posição das bancadas e IDs das 92 árvores/pedras continuam valendo
sem migração de coordenadas. As paredes invisíveis da borda deixam de existir (a floresta da borda vira floresta normal)
e o mundo continua em todas as direções.

### D2. Geografia planejada em imagens + dados
Cada mapa (superfície e cada caverna) é descrito por um `MapDefinition` (.tres) com imagens PNG em que **1 pixel = 1 tile**:
- `terrain.png` — tipo de terreno por cor (paleta nos `TerrainDefinition`);
- `biomes.png` — bioma por cor (paleta nos `BiomeDefinition`);
- `density.png` (opcional) — concentração da vegetação (preto = sem árvores, branco = máximo do bioma).

É um mundo **planejado e controlado**: você pinta a geografia (rios, lagos, montanhas, biomas, florestas densas e
clareiras). Árvores e pedras são distribuídas **de forma determinística** a partir desses dados (sem sorteio a cada
partida), então cada árvore tem sempre o mesmo lugar e o mesmo ID. Pontos fixos (entradas de cavernas, pontos de
interesse, regiões com nome) ficam listados no `MapDefinition`. Aumentar o mundo = aumentar as imagens.

### D3. Chunks para carregar, regiões de armazenamento para salvar
- **Chunk** (carregamento): 16 × 16 tiles (512 px) por padrão, configurável em `data/world/world_config.tres`.
  Carrega o que cobre a área visível + uma margem; descarrega fora de uma margem maior (histerese, sem pisca-pisca).
  Construção em fatias por quadro (orçamento de tempo), mais próximo primeiro.
- **Região de armazenamento** (save): 32 × 32 tiles, **fixa** e independente do tamanho do chunk. Assim mudar o tamanho
  do chunk depois nunca embaralha o save.
- ID do chunk: `"<mapa>:<cx>_<cy>"`, derivado só das coordenadas (estável entre sessões).

### D4. Dados originais × dados da partida
- **Originais** (nunca gravados): terreno, bioma, densidade, distribuição inicial de árvores/pedras, água, entradas.
- **Da partida** (gravados): só o que mudou — árvore danificada/cortada, pedra quebrada, construções, portas, posição
  e mapa do jogador, cavernas visitadas.

### D5. Save do mundo versão 3 (compatível)
- `user://world_save.json` continua sendo o arquivo principal (mesmo caminho): versão 3, `world_id`, `structures`
  (igual), `player` (mapa e posição), `maps` (metadados), e `nodes` (registros antigos ainda não migrados e
  registros desconhecidos — **preservados**).
- Registros de recursos novos ficam em `user://world/<world_id>/<mapa>/r_<x>_<y>.json` (um por região de armazenamento),
  gravados **só quando aquela região muda** (gravação segura: temporário + troca).
- **Migração preguiçosa:** um registro da 0.7.1 (`oak_map_09_24`, `stone_02`...) é lido de `nodes` normalmente; na primeira
  mudança ele passa para o arquivo da região e sai de `nodes`. Nada é apagado antes de existir no lugar novo.
- Cópia de segurança única antes da primeira gravação v3: `user://world_save_v2_pre080_backup.json`.

### D6. Cavernas são mapas separados
Cada caverna tem seu próprio `MapDefinition`, ID, imagens, bioma subterrâneo e arquivos de registro. Ao entrar:
salva, registra a entrada e a posição de retorno, **descarrega os chunks da superfície**, desativa os objetos globais
da superfície (peças de construção, bancadas, slimes: sem física, sem processamento, sem desenho), carrega a caverna e
posiciona o jogador. Ao sair, o inverso. Internamente cada mapa ocupa uma faixa própria de coordenadas, longe da
superfície (sem geometria compartilhada); isso permite reaproveitar sem alterações a coleta, a construção e a
navegação dentro das cavernas.

### D7. Construções continuam no sistema da 0.7.1
As peças de construção e as bancadas continuam sendo nós globais do `BuildingSystem` (grade, conexões, cômodos e
telhados intactos). Quando o chunk delas não está carregado (ou o jogador está noutro mapa), elas são **desativadas**
(sem física, sem processamento, invisíveis) — nunca apagadas. Streaming completo das peças fica para uma versão futura,
quando houver muitas construções; mexer agora no sistema de cômodos/apoio/autotile seria arriscado.

### D8. Navegação em janela
A grade A* cobre só uma janela em volta do jogador (padrão: 7 × 7 chunks), reconstruída quando o jogador se afasta do
centro. Obstáculos fixos vêm de máscaras por chunk calculadas uma vez (cache); obstáculos dinâmicos (árvores, pedras,
bancadas, peças) são marcados só dentro da janela.

### D9. Terrenos com autotile próprio, contínuo entre chunks
- Modo **CORNER16** (grade dual, 16 tiles por terreno, com transparência): cada terreno tem prioridade; o de prioridade
  maior desenha a borda por cima do menor. Encontro de 3 ou 4 terrenos funciona porque cada canto é tratado.
- Modo **EDGE4** (16 tiles por lados): é o formato do conjunto de **terra/trilha que já existe** no tileset (linha 1),
  reaproveitado como arte real para trilhas.
- Modo **VARIANTS**: tile cheio com variações (a grama existente tem 4).
- Como o autotile lê o terreno global (não o do chunk), não existe costura na divisa entre chunks.
- Colisão da água: retângulos mesclados por chunk (poucas formas), não uma forma por tile.
- Animação da água: animação nativa do TileSet (compartilhada, sem processamento por tile).

### D10. Árvores e rochas por dados
`ResourceNodeData` ganha campos opcionais (categoria, classe de tamanho, material, marcação de arte provisória).
Cada espécie é um .tres; cada bioma lista espécies com peso, densidade e espaçamento. Recompensas por tabelas de loot
existentes (só **Madeira** e **Pedra**, sem itens novos). Cena leve para os recursos do mundo (sem o `Area2D` não usado).
Ferramenta de fatiamento da folha 512 × 640 (4 × 4 células de 128 × 160) que acha a base do tronco e gera as espécies.

### D11. Assets
As imagens anexadas à conversa são **JPG de referência** (sem transparência, com fundo e compressão), não as folhas
PNG prometidas. Elas não são usadas como arte do jogo. Onde falta arte, o projeto usa **substitutos provisórios
marcados** (`placeholder = true`), gerados a partir dos tiles que já existem (recoloridos), numa pasta própria
`assets/world/placeholder/`, listados um a um no relatório para serem substituídos.

### D12. O que fica fora (escopo)
Animais, IA de animais, caça, NPCs, aldeias, cidades, agricultura, pesca, barcos, multiplayer, inimigos de caverna.
