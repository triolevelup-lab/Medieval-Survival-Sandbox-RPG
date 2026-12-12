# 0.5.2 — Character Visual Integration

O personagem jogável antigo, de 32 × 32, foi trocado pelo **protagonista Player 01 em Anime HD Pixel Art**: cabelo castanho-escuro desarrumado, olhos verdes, camiseta cinza, calça jeans, jaqueta bege amarrada na cintura e tênis claros. **É só uma troca visual**:
- **Não mudaram:** movimento, combate por seleção de alvo, dano, cooldown, coleta, inventário, equipamentos e bônus, Slimes, mundo, árvores, pedras e salvamento.
- **Nome interno:** `config/name` continua igual (mesma pasta de save). Só `config/version` passou para `0.5.2`.

> **Aviso honesto:** a Godot não pôde ser executada no ambiente em que preparei esta versão, porque o download da engine para teste headless foi bloqueado. **Nada foi testado dentro da engine nem no Android.** A seção "Testes" separa o que conferi por programa do que você precisa testar no Godot Android.

---

## 1. Auditoria
- O ZIP `Projeto_Medieval_Prototipo_051.zip` é idêntico, arquivo por arquivo, à 0.5.1 entregue antes.
- `Medieval_Character_Assets_Player_01.zip`: 123 PNGs. `RELATORIO.md` e `character_metadata.json` foram lidos.
- **Ordem das linhas das folhas de 4 direções:** down, up, left, right. Conferida nos metadados e no código da oficina.
- **Quadros e velocidades:** idle 4 a 5 FPS, walk 6 a 9, run 6 a 13, attack 5 a 10, harvest 5 a 7.
- **Corte confirmado nas folhas 96 × 128 do pacote.** Renderizei os mesmos quadros num quadro maior e comparei:
  - **Pés cortados:** em walk, run, attack, harvest_axe e harvest_pickaxe até ~400 pixels por folha ficavam abaixo da borda. Não era só contato visual.
  - **Equipamentos cortados:** a espada (até ±80 px da origem), o machado (±63 px) e a picareta (±65 px) passavam das laterais de 48 px. A espada da corrida passava do topo.

## 2. Solução para o corte: quadro 176 × 152 (mesma escala e mesma origem)
- Todas as camadas foram renderizadas de novo pela **mesma Oficina de personagens**, com os mesmos parâmetros do pacote, num quadro **176 × 152** com origem **(88, 128)**. A escala de 57,23 px/m é a mesma. Na prática é o quadro 96 × 128 com margem: 40 px de cada lado, 6 px em cima e 18 px embaixo.
- **Fidelidade conferida pixel a pixel.** Antes, a mesma oficina gerou de novo as folhas 96 × 128 do pacote e o resultado foi **idêntico** (0 pixels diferentes em todas as folhas usadas). Dentro da janela 96 × 128, as folhas novas têm o mesmo conteúdo do pacote. As únicas diferenças:
  - os pixels que antes eram cortados;
  - até 21 pixels de sombreamento junto à borda antiga, nos pés de walk e run;
  - até ~270 pixels por folha no padrão do acolchoado da armadura, por arredondamento: imperceptível.
- Todas as camadas, inclusive a sombra, têm o **mesmo tamanho de quadro e a mesma origem**.

## 3. Escala e origem na cena
| Nó | position | scale | offset |
|---|---|---|---|
| `Sprite` (corpo) | (0, -14), mantido | (0,5, 0,5) | (0, -20) |
| `ArmorLayer`, `WeaponLayer`, `ToolLayer` (filhos do Sprite) | (0, 0), ajustado pelo ItemData | herdada uma vez (nenhuma escala extra) | (0, -20) |
| `GroundShadow` (novo, irmão do Sprite) | (0, -14) | (0,5, 0,5) | (0, -20) |

- **Pé no mundo:** -14 + 0,5 × (-20 + 128 - 76) = **+2**, o mesmo ponto de apoio da 0.5.1. O cálculo do pedido (offset -26) valia para o quadro 128. Com o quadro 152 (centro 76) e a origem 128, o offset certo é -20.
- **Pés nas animações paradas:** em idle, attack e harvest a linha mais baixa do corpo fica entre 2 e 7 px (da folha) abaixo da origem, e é igual em todas as direções. Esses pixels são o contorno e a ponta do tênis. Em walk e run o pé da frente avança naturalmente.
- **Mantidos:** `CollisionShape2D` 12 × 8 em (0, -4), `Camera2D` em (0, -14), `SlashFx`, `Harvester` e todos os nomes de nós.
- **Tamanho no mundo:** o personagem aparece com cerca de 50 px de altura, contra cerca de 30 px na 0.5.1. A colisão e a ordenação continuam pelos pés.

## 4. Novos arquivos
- **Corpo:** `assets/characters/player01/base/`, com 6 folhas: idle, walk, run, attack_unarmed, harvest_axe_body, harvest_pickaxe_body.
- **Sombra:** `assets/characters/player01/shadow/character_shadow_1frame_176x152.png`.
- **Armadura:** `assets/equipment/player01/armor/`, com 6 folhas. **harvest_axe e harvest_pickaxe são novas.**
- **Espada:** `assets/equipment/player01/sword/`, com 4 folhas: idle, walk, run, attack.
- **Machado:** `assets/tools/player01/axe/character_axe_harvest_4dir_176x152.png`.
- **Picareta:** `assets/tools/player01/pickaxe/character_pickaxe_harvest_4dir_176x152.png`. **É uma camada nova.**
- **SpriteFrames:**
  - `player01_base_frames.tres`: 24 animações, 124 quadros.
  - `player01_armor_frames.tres`: 24 animações.
  - `player01_sword_frames.tres`: 16 animações.
  - `player01_axe_frames.tres`: 4 animações.
  - `player01_pickaxe_frames.tres`: 4 animações.

  Cada quadro é uma `AtlasTexture` com a sua região. Linha 1 = down, 2 = up, 3 = left, 4 = right.
- **Metadados:** `assets/characters/player01/metadata/`. Tem o `RELATORIO.md` e o `character_metadata.json` originais, mais `player01_integration.json` com o quadro, a origem e os offsets.
- **Não copiados de propósito:** as folhas de 8 direções, as de 48 × 64 e 32 × 32, as composições de conferência e as folhas do machado em idle, walk e run. O jogo não usa nenhuma delas: o machado só aparece na coleta.

## 5. Recursos modificados
- **`scenes/player.tscn`:**
  - o corpo agora usa `player01_base_frames.tres`;
  - escala e offset no `Sprite`;
  - offset nas três camadas;
  - nó novo `GroundShadow`, um `Sprite2D` antes do Sprite. Ele fica atrás do corpo e não recebe o hit flash vermelho nem o escurecimento da morte, porque não usa o material do Sprite.
- **`data/items/padded_tunic.tres`, `simple_sword.tres`, `basic_axe.tres` e `basic_pickaxe.tres`:** só mudou `visual_frames`. ID, nome, ícone, slot, bônus, tipo de ferramenta e poder de coleta continuam iguais.
- **Espada:** `visual_behind_directions` passou de `("up", "left", "right")` para **vazio**. Conferi por simulação contra a composição com Z-buffer da oficina:
  - **Na frente do corpo:** 0 pixels diferentes nas 4 direções, em idle, walk e attack.
  - **Atrás do corpo:** de 72 a 397 pixels de espada escondidos por quadro de conferência.

  A camada nova já vem recortada onde o corpo fica na frente, então desenhá-la sempre por cima é o correto.
- **`scripts/player.gd` (só o visual do ataque):**
  - variáveis `_attacking` e `_attack_anim`;
  - funções `_play_attack_animation()` e `_end_attack_visual()`.

  Quando o ataque é válido e o alvo está no alcance, o corpo toca `attack_<direção>`, sem loop. Com espada, a WeaponLayer acompanha; sem espada, é o golpe desarmado. `SlashFx`, dano imediato, alcance, cooldown e seleção de alvo não mudaram. O dano continua sendo aplicado uma única vez, no mesmo momento de antes. Enquanto o ataque toca, idle e walk não o substituem; no fim (`animation_finished`) volta para idle, ou walk se o jogador estiver andando. A coleta, a morte e o fallback para animação ausente encerram o estado de ataque, então nada trava.
- **`scripts/player_visuals.gd`:** só os comentários mudaram. A lógica é a mesma: reconstrução, sincronização de quadro e progresso, arma escondida na coleta e camada escondida sem a animação.
- **`project.godot`:** `config/version="0.5.2"` e a descrição. **`config/name` continua igual.**

## 6. Armadura durante a coleta
O pacote não tinha armadura para harvest_axe e harvest_pickaxe, então eu criei essas folhas **com a mesma oficina**, no mesmo estilo, na pose dos corpos novos, com 5 quadros por direção a 7 FPS. A armadura **continua visível durante a coleta**. Não foi preciso usar a armadura antiga como fallback.

## 7. Picareta
O pacote não tinha camada de picareta, então criei `character_pickaxe_harvest_4dir_176x152.png` com a picareta da oficina, no mesmo estilo e presa à mão direita da pose de mineração, com 5 quadros por direção. `basic_pickaxe.tres` agora aponta para `player01_pickaxe_frames.tres`. O item, o tipo de ferramenta e o poder não mudaram. A picareta não aparece em nenhuma composição de apresentação.

## 8. Preservado
- **Arquivos visuais antigos da 0.5.1:** continuam no projeto, para recuperar e comparar: `base_frames.tres`, `base_sheet.png`, `base_harvest_sheet.png`, `padded_tunic_*`, `simple_sword_*`, `basic_axe_*` e `basic_pickaxe_*`. **(Removidos na 0.6.1: ver `ASSET_CLEANUP_061.md`.)**
- **Sem alterações:** mundo, `world.tscn`, `world.gd`, `map_data.gd`, WorldState, WorldStateStore, árvores, pedras, Slimes, navegação, coletor e regras de coleta (48 px, 0,7 s, impacto em 0,2 s), HUD, inventário, saves.
- **Valores de `player.gd` mantidos:** `ALLOW_DIAGONAL=false`, `move_speed=88`, `attack_range=42`, `attack_cooldown=0,6`, `auto_target_radius=110`, `respawn_time=2,5`.
- **Corrida:** a animação Run existe nos recursos, mas não há mecânica de corrida.

## 9. Testes
**Executados aqui, fora da Godot:**
- **Reprodução:** as folhas 96 × 128 regeradas são idênticas às do pacote.
- **Corte:** o corte foi medido e as folhas 176 × 152 foram comparadas com o pacote.
- **SpriteFrames:** `load_steps` correto, regiões dentro das imagens, nenhum quadro vazio, nomes, quantidade de quadros, FPS e loop conferidos.
- **Referências:** 211 referências `res://` em 77 arquivos, nenhuma quebrada.
- **Scripts:** verificador próprio de GDScript (indentação, blocos, tipos) nos 34 scripts, nenhum problema. **Ele não substitui a Godot.**
- **Paper doll simulado:** as regras do PlayerVisuals (mesmo quadro, arma escondida na coleta, camada só com a animação, tudo na frente) foram aplicadas aos estados A, B, C e D e às combinações armadura + machado, armadura + picareta, espada em idle e walk e espada escondida na coleta. As composições batem com a da oficina (0 pixels diferentes).
- **Pés:** as linhas dos pés foram conferidas em todas as animações e direções. Nenhum quadro encosta na borda nova.

**Precisam ser testados por você no Godot Android:**
- **Abertura:** o projeto abre e importa os PNGs sem erros no painel Output.
- **Aparência:** as 4 direções, a nitidez e o tamanho na tela, a sombra sob os pés.
- **Animações:** idle, walk, ataque com e sem espada, corte de árvore, mineração, volta para idle e transições.
- **Equipamentos:** equipar e desequipar armadura, espada, machado e picareta.
- **Sistemas:** joystick e teclado, saves antigos abrindo com o mesmo personagem e inventário, árvores e pedras salvando.

## 10. Limitações restantes
- **Tempo da coleta:** a animação nova tem 5 quadros a 7 FPS (0,71 s), mas o impacto continua em 0,2 s, que é o 2º quadro (levantando a ferramenta). O golpe visual (4º quadro) chega por volta de 0,43 s. O intervalo efetivo entre golpes sobe de 0,70 s para cerca de 0,71 s, porque o coletor espera a animação terminar.
- **Tempo do ataque:** o dano continua instantâneo, como pedido, e o golpe visual aparece no 4º quadro (0,3 s depois).

  Se quiser, na próxima versão dá para alinhar isso mudando só o FPS das animações ou o `impact_delay`.
- **Densidade de pixel:** com `canvas_items` e escala 0,5, num celular cada pixel da folha vira cerca de 1,5 pixel de tela. O detalhe aparece, mas os pixels do protagonista ficam menores que os do cenário. Numa janela de 640 × 360 sem ampliação, a escala 0,5 descarta metade dos pixels.
- **Rosto:** a cabeça tem cerca de 17 px na folha (cerca de 8 px na tela do jogo). Os olhos verdes aparecem de frente e de lado. Expressões "surpreso" e "determinado" não existem.
- **SlashFx:** continua na mesma posição e tamanho da 0.5.1, pensada para o personagem antigo menor.
- **Folhas grandes:** as folhas ficaram maiores (até 1056 × 608 px). Bem dentro do limite de textura do Android.

## 11. Como abrir no Godot Android
1. Extraia `Projeto_Medieval_Prototipo_052.zip` numa pasta do celular.
2. No Godot 4.3 ou mais novo, toque em **Importar**, escolha o `project.godot` da pasta e depois **Importar e Editar**.
3. Espere a importação das imagens novas (alguns segundos) e confira o painel **Output**: não deve haver erros em vermelho.
4. Toque em **▶ Executar**. Importe a 0.5.2 como projeto separado. O save é o mesmo, então evite alternar com versões antigas depois de jogar.
