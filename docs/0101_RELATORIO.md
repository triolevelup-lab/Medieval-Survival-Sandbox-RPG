# 0.10.1 — Relatório: animação da água, natação e estados das árvores e pedras do bioma rosa

Atualização **incremental** sobre a 0.10.0 (`df76b4f`), feita na branch `claude/exciting-gates-7vdupq`, por etapas e
com um commit por etapa.

**Não mudaram:**

- o mapa (`terrain.png`, `biome.png`, `density.png`, `overworld.tres`), os rios, as regiões, o avião, as cavernas e o
  ponto de nascimento;
- o personagem `player01`;
- o nome do projeto, a pasta do save, o `world_id`, o `map_id`, a semente e as coordenadas.

`generate_world.py` e a ferramenta de expansão **não foram executados**. Só `config/version` passou para `"0.10.1"`.

Outros documentos:

| Documento | Conteúdo |
|---|---|
| `docs/0101_AUDITORIA_E_PLANO.md` | auditoria, escrita antes das mudanças; os números do plano que mudaram na entrega estão marcados |
| `docs/0101_ASSETS.md` | tratamento de cada imagem, método das águas e das margens, limites e pendências de arte |
| `docs/0101_MEDICOES.md` | 0.10.0 × 0.10.1 no mesmo computador e no mesmo dia |
| `docs/0101_capturas/` | capturas **dentro do jogo** (lista no fim deste relatório) |
| `CHANGELOG_0101.md` | resumo das mudanças |

> **Aviso honesto:** tudo foi executado na Godot 4.3 oficial, num computador Linux na nuvem:
>
> - testes automáticos sem janela;
> - ferramentas;
> - medições e capturas com tela virtual e renderização por software.
>
> **Não foi exportado para Android, não rodou num aparelho Android e não foi aberto no editor.** O que falta testar
> no celular está no item 19.

---

## 1. Arquivos originais recebidos

Sete imagens, guardadas sem nenhuma alteração: somente leitura, com `.gdignore` e `LEIA-ME.txt`.

| Arquivo | Conteúdo | Guardado em |
|---|---|---|
| 1000057182.png | árvore rosa, 5 estados | `assets/world/user_tree_states/source/` |
| 1000057183.png | pedra rosa, 5 estágios | `assets/world/user_rock_states/source/` |
| 1000057184.png | água dourada rasa, 4 quadros | `assets/world/user_water/source/` |
| 1000057185.png | água dourada funda, 4 quadros | idem |
| 1000057186.png | margens floridas, 10 peças | idem |
| 1000057187.png | água azul funda, 4 quadros | idem |
| 1000057188.png | água azul rasa, 4 quadros | idem |

Também foi usado o artefato de referência da natação ("Oficina de personagens", `5d9ef1b0-…`). Ele foi aberto e lido
inteiro e **não tem quadros de natação** (item 11).

## 2. Dimensões das imagens

| Arquivo | Recebido | Tabela do pedido |
|---|---|---|
| 1000057182 | 2216 × 709, RGB, fundo branco | 1536 × 491 |
| 1000057183 | 2172 × 724, RGBA (256 níveis de alfa) | 2172 × 724 |
| 1000057184 / 85 / 87 | 2172 × 724, RGB, fundo preto | 1536 × 512 |
| 1000057186 | 1774 × 887, RGB, fundo (253,253,253) com xadrez claro | 1536 × 768 |
| 1000057188 | 2172 × 724, RGBA, fundo transparente com brilho | 2172 × 724 |

As imagens têm todas ~1,57 megapixel: o envio as reescalou. Cada "pixel da arte" ocupa ~6,2–6,7 px, com bordas
borradas. Por isso a redução é por **medoide**: cada pixel novo é um pixel real da imagem, sem cor nova e sem filtro.
Os sha256 estão em `docs/0101_ASSETS.md` e nos manifestos.

## 3. Remoção dos fundos

- **Árvore:** inundação a partir da **borda externa** (tolerância 40), nunca por "cor parecida com branco". Depois saem
  os **buracos fechados** entre os galhos (fundo quase puro, com pelo menos 24 px): 19 buracos, 6915 px. Os brilhos
  da copa ficam.
- **Pedra:** já vinha transparente. O alfa de 256 níveis virou binário (≥ 128).
- **Águas:** não há fundo a tirar; só o miolo de cada quadro é usado.
- **Margens:** o mesmo procedimento da árvore (nenhum buraco fechado). Além disso, a água desenhada dentro das peças é
  descartada: fica só a flor.

Em todos os casos a transparência é binária e não há halo. Detalhes: `docs/0101_ASSETS.md`, seção 2.

## 4. Quantidade de sprites recortados

| Origem | Recortes | Resultado no jogo |
|---|---|---|
| Árvore | 5 estados | 1 atlas 709 × 187 |
| Pedra | 5 estágios | 1 atlas 339 × 58 |
| Águas | 4 folhas × 4 quadros = **16 quadros** | 4 blocos de 2 × 2 tiles por água; com as bordas por posição, 2 atlas de 512 × 512 e 2 de 64 × 256 |
| Margens | **10 peças** | 1 atlas 512 × 256 (2 variações × 4 posições × 14 máscaras) |
| **Total** | **36 recortes** das imagens enviadas | |

## 5. Manifestos gerados

| Manifesto | Conteúdo |
|---|---|
| `assets/world/user_tree_states/arvore_rosa_frondosa.json` | sha256 e tamanho do original, regra do fundo e buracos tirados, escala, moldura e origem, retângulo de cada estado no original e no atlas, pegada, cores das lascas, dados de jogo |
| `assets/world/user_rock_states/rocha_rosa_macica.json` | o mesmo para a pedra, com a **pegada de colisão de cada estágio** |
| `assets/world/user_water/user_water.json` | método; por água: original e sha256, caixas dos 4 quadros, espaçamento e resíduos do registro, recorte, redução, sobra e custo do corte por quadro, atlas, memória, cor média, cores distintas; bordas usadas no mapa |
| `assets/world/user_water/golden_shore.json` | método; as 10 peças (caixa, pixels de flor, papel); faixas; cantos; custos das emendas; máscara → braços; atlas e memória |

As prévias (sem uso no jogo, com `.gdignore`) ficam nas pastas `previews/` de cada asset.

## 6. Estados da árvore

**Árvore Rosa Frondosa** (`arvore_rosa_frondosa`) é uma espécie **nova**, porque a arte enviada não é igual a nenhuma
das 7 árvores do bosque. As antigas ficam.

- Classe gigante: 8 golpes, 8 madeiras (`wood_8`). É a mesma economia da `arvore_rosa_grande`.
- Escala 1/3.
- Moldura comum de 205 × 184, com origem na base do tronco: a troca de desenho não "pula".

| Vida | Desenho |
|---|---|
| 8 | 1 intacta (151 × 183) |
| 7 a 5 | 2 primeiro corte (138 × 180) |
| 4 a 1 | 3 muito danificada (136 × 173) |
| último golpe | 4 caída (173 × 132): o estado 3 se **dissolve** no desenho caído em 0,22 s, **sem girar a imagem** e sem troca seca; o caído fica 0,7 s no chão, espelhado para o lado oposto ao jogador |
| 0 | 5 toco (99 × 55): aparece no lugar do caído em 0,4 s e **fica salvo** |

- A queda nova vale só para essa espécie (`fall_blend_seconds` > 0). As outras árvores mantêm a queda da 0.9.0.
- A madeira é dada **uma vez só**.
- O toco continua depois de descarregar o chunk e depois de fechar e abrir o jogo.
- O dano parcial também fica salvo, com a vida e o desenho certos.

Captura: `docs/0101_capturas/01_arvore_rosa_estados.png`.

## 7. Estados da pedra

**Rocha Rosa Maciça** (`rocha_rosa_macica`) também é uma espécie **nova**. As duas pedras rosa antigas ficam.

- Classe média: 4 golpes, 2 pedras (`stone_2`). É a mesma economia da `rocha_rosa_florida`.
- Escala 1/6, moldura 69 × 54.

| Vida | Desenho | Colisão |
|---|---|---|
| 4 | 1 intacta (69 × 54) | [-27, -19, 62, 22] |
| 3 | 2 rachada (64 × 51) | [-27, -17, 59, 20] |
| 2 | 3 quebrada (65 × 48) | [-27, -16, 59, 19] |
| 1 | 4 muito quebrada (66 × 43) | [-27, -14, 59, 17] |
| 0 | 5 restos (63 × 29) | **nenhuma**: o jogador passa por cima |

A colisão **encolhe a cada golpe**, junto com o desenho. Os restos ficam salvos.

Captura: `docs/0101_capturas/02_rocha_rosa_estagios.png`.

## 8. As quatro sequências de água

| Terreno (id não mudou) | Imagem | Bordas |
|---|---|---|
| `shallow_water` (azul rasa) | 1000057188 | sobre a azul funda e a dourada rasa |
| `deep_water` (azul funda) | 1000057187 | — |
| `golden_shallow_water` | 1000057184 | sobre a dourada funda e a estrada rosa |
| `golden_deep_water` | 1000057185 | — |

- **4 quadros a 3 por segundo, em loop.** Todos os tiles trocam de quadro **juntos**, sem início sorteado. É a
  animação do próprio TileSet da Godot: nenhum script e nenhum nó por tile.
- **Bloco que se repete.** Cada quadro virou um bloco de **2 × 2 tiles** que se repete sem emenda (corte de custo
  mínimo), a **1/5**. A escala foi medida pela rede de linhas da arte: ~318 px na imagem recebida, ~64 px = 2 tiles
  no jogo.
- **Peça por posição.** Cada tile usa a peça da sua posição (`gx mod 2`, `gy mod 2`), e a superfície continua entre
  tiles e entre chunks.
- **Dados que não mudaram:** cor no mapa, prioridade, profundidade e bloqueio das 4 águas são **os mesmos** da
  0.10.0. Raso e fundo continuam separados.
- **Memória de vídeo:** ~2,1 MB para as quatro águas. O plano estimava ~9 MB.
- **Chunks descarregados:** as camadas de tile do chunk são liberadas, e a animação daquele trecho deixa de existir
  (regra 22).
- **Limite conhecido:** na emenda horizontal do bloco, algumas linhas desviam 2–6 px, e às vezes aparece um degrau
  suave de 1–3 níveis no fundo escuro. Nota-se mais de perto na dourada funda. Explicação e alternativas
  descartadas: `docs/0101_ASSETS.md`, seção 5.

Capturas (4 quadros seguidos, em 0, 0,333, 0,666 e 0,999 s, os quatro diferentes entre si):

- `03_agua_azul_4quadros.png` e `03_agua_azul_animada.png` (PNG animado);
- `04_agua_dourada_4quadros.png` e `04_agua_dourada_animada.png`.

## 9. Integração das bordas

As margens floridas entram **no sistema de bordas que já existia**, sem um segundo sistema. Quando a célula de borda
da grama rosa tem água dourada (rasa ou funda) nos outros cantos, ela usa o tile **margem** da mesma máscara:

- o tile margem é **o mesmo tile de borda da grama rosa**, com as flores recortadas da folha por cima;
- a água continua na camada de baixo, **animada como no resto do rio**. As flores ficam paradas: a margem acompanha a
  água animada sem as flores piscarem junto.

| Faixa reta | Peça | Canto | Peça |
|---|---|---|---|
| N | 1 (variação: 9) | em cima + esquerda | 5 |
| S | 2 | em cima + direita | 6 (variação: 10) |
| O | 3 | esquerda + embaixo | 7 |
| L | 4 | direita + embaixo | 8 (variação: 10) |

- **Faixas:** cada uma tem 64 px, e a célula usa o pedaço da sua posição. As flores continuam de uma célula para a
  outra e **de um chunk para o outro**; o teste E atravessa 3 chunks seguidos.
- **Cantos:** o desenho do canto da peça, emendado com as faixas por um corte de custo mínimo.
- **Variação:** sorteio fixo por bloco de 2 células.
- **No mapa:** 1225 células de margem.
- **Exceção:** 18 células misturadas (grama + água dourada + outro terreno) ficam com a borda comum (item 17).

Captura: `05_margens_floridas_4quadros.png` e `05_margens_floridas_animada.png`.

## 10. Entrada na água

Não existe um segundo controlador: é uma pequena máquina de estados no próprio `scripts/player.gd`, com os estados
`NORMAL` → `ENTERING_WATER` → `SWIMMING` → `EXITING_WATER` → `NORMAL`.

- **O que dispara a entrada:** o tile do **ponto de apoio (pés)** entra em água **funda**, ou seja, profundidade ≥ 2,
  consultada no mundo (`water_depth_at`). O tile só é consultado de novo quando o pé muda de tile.
- **Água rasa:** **não** ativa natação. Anda-se nela normalmente (regras 17 e 18).
- **Transição gradual de 0,4 s.** O personagem não "aparece nadando": entra, afunda aos poucos e só então nada.
  - O corpo desce 10 px.
  - A **linha d'água** sobe das pernas até o peito.
  - Abaixo da linha, o corpo fica **tingido com a cor daquela água** (azul ou dourada) e quase transparente (alfa
    0,25), com uma espuma de 2 px na linha.
  - A sombra no chão some aos poucos.
- **Sempre visível:** cabeça e peito ficam **sempre visíveis**. O jogador nunca fica invisível (regra 19); o teste
  confere a cabeça acima da linha em cada quadro.
- **Meia-volta:** se o jogador volta para a margem no meio da entrada, a entrada vira saída, sem salto.

Captura: `20_natacao_lago_azul.png` e `21_natacao_rio_dourado.png`. Cada folha tem 9 fotos: margem, entrando ×2,
nadando, parado, de lado, saindo ×2 e em terra.

## 11. Natação

- **Velocidade:** `move_speed × swim_speed_factor`, com fator **0,75**, configurável entre 0,70 e 0,80. Dá 66 px/s
  contra 88 px/s em terra.
- **Quatro direções** pelo mesmo joystick virtual (`set_touch_vector`) e pelo teclado.
- **Braçada:** como o artefato de referência não tem quadros de natação (item 1), a braçada usa os quadros de andar da
  direção (`walk_<dir>`) a 0,6× da velocidade. Ficam por baixo da linha d'água.
- **Repouso:** ao soltar o controle, os quadros de parado (`idle_<dir>`) com um balanço de 1 px. O personagem não
  deriva (0 px medidos).
- **Proibido dentro da água:** atacar, coletar e construir, com aviso na tela ("Saia da água para atacar", "… para
  coletar", "… para construir").
- **Sem oxigênio, afogamento, estamina, atributos ou itens novos** (regras 13 a 15).
- **Save:** a posição salva **na água** é aceita. O jogo reabre no mesmo lugar, **já nadando**, sem transição. O
  estado da natação **não é gravado**: o save continua na versão 4.
- **Teleporte, viagem e renascimento:** ajustam o estado ao lugar novo sem transição.

## 12. Saída

- **O que dispara a saída:** o pé sai da água funda, seja para a terra, seja para a água rasa.
- **Transição de 0,4 s:** o personagem sobe, a linha desce e a sombra volta. Depois volta ao estado `NORMAL`, com a
  animação e a velocidade de terra (88 px/s medidos).
- **Volta para a água no meio da saída:** a saída vira entrada de novo.
- **Testes:** a saída **nunca** acontece com o pé ainda na água funda. Foi testada pelos 4 lados (N, S, L, O) e
  atravessando o Rio Dourado: entrar, nadar 2 tiles fundos e sair do outro lado.

## 13. Alterações na física

**Plano:** nenhuma mudança global de colisão (regra 21).

| Antes (0.10.0) | 0.10.1 |
|---|---|
| Água funda e paredões no mesmo corpo `Collision` de cada chunk, camada 1 | Água funda num corpo **próprio**, `WaterCollision` (grupo `water_collision`), na **camada de física 4 (valor 8)**; paredões continuam em `Collision`, camada 1 |
| Jogador: máscara 5 | **igual** (5): não enxerga a camada 8, então entra na água funda |
| Slime: máscara 7 | **15**: continua bloqueado pela água funda, ou seja, **não nada** |
| Raio de visão do slime e raio do coletor: máscara 1 | **9**: a água funda continua tapando como antes |
| Navegação, `is_tile_blocked`, construção, nascimento de inimigos, pontos de chegada | **iguais**: a água funda continua bloqueada para todos eles |

- A posição de início aceita um tile de água funda (`MapSource.is_tile_swimmable`); fora do mapa e sobre partes
  sólidas, não.
- **O limite do mapa continua barrando.** O corpo `Bounds` é outro corpo, na camada 1. O teste nada até a beira do
  mundo e para em x = −8185,9.

## 14. Arquivos criados

**Ferramentas:**

- `tools/world_authoring/user_states_0101.py` (árvore e pedra);
- `user_water_0101.py` (águas);
- `user_shore_0101.py` (margens);
- `capture_swim.gd` (fotos da natação em jogo);
- `capture_states.gd` (fotos dos estados e dos quadros de água em jogo);
- `benchmark_render.gd` (medição com tela).

**Assets:**

- `assets/world/user_tree_states/arvore_rosa_frondosa.png` e `.json`;
- `assets/world/user_rock_states/rocha_rosa_macica.png` e `.json`;
- `assets/world/user_water/{shallow,deep,golden_shallow,golden_deep}_water.png`, `user_water.json`;
- `pink_grass_golden_shore.png`, `golden_shore.json`;
- as pastas `source/` (os 7 originais, com `LEIA-ME.txt` e `.gdignore`) e `previews/` (14 prévias);
- `assets/shaders/player_swim.gdshader`.

**Dados:** `data/world/species/user/arvore_rosa_frondosa.tres`, `rocha_rosa_macica.tres`.

**Testes:**

- `tests/world_tests_0101.gd`, com as fases `states0101`, `states0101_b`, `water0101`, `shore0101`, `swim0101`,
  `swim0101_b` e `compat0100`;
- `tests/fixtures/save_0100/`: um **save real gravado pela 0.10.0**. Ele tem `world_save.json`, `save_game.json`, 3
  arquivos de região, `expect_persist010.json` e `LEIA-ME.txt`.

**Documentos:**

- `docs/0101_AUDITORIA_E_PLANO.md`, `0101_ASSETS.md`, `0101_MEDICOES.md`, este relatório;
- `CHANGELOG_0101.md`;
- `docs/0101_capturas/` (10 imagens + `.gdignore`).

## 15. Arquivos alterados

| Arquivo | Mudança |
|---|---|
| `scripts/player.gd` | máquina de estados da natação, velocidade na água, guarda de ataque e construção, `_reset_swim` no teleporte e no renascimento |
| `scenes/player.tscn` | material com `player_swim.gdshader` (o `hit_flash` continua dentro dele) |
| `scenes/slime.tscn`, `scripts/slime.gd` | máscara 15; raio de visão com máscara 9 |
| `scripts/harvesting/harvester.gd` | raio com máscara 9; não coleta nadando |
| `scripts/building/construction_worker.gd` | não constrói nadando |
| `scripts/harvesting/resource_node.gd`, `scripts/data/resource_node_data.gd` | queda por dissolução (`fall_blend_seconds`) |
| `scripts/world/chunk_manager.gd` | corpo `WaterCollision` (camada 8) separado de `Collision` |
| `scripts/world/map_source.gd` | `is_tile_swimmable` |
| `scripts/world.gd` | início aceita água funda; `water_depth_at` e `water_tint_at` para o jogador |
| `scripts/world/data/terrain_definition.gd` | `pattern_size`, `pattern_edges`, `shore_texture`, `shore_next_to`, `shore_variants` |
| `scripts/world/terrain_tileset.gd` | `full_tile_at`, `edge_tile_at` e `shore_tile` por posição |
| `scripts/world/terrain_painter.gd` | usa a peça de posição e o tile margem |
| `data/world/terrains/{shallow,deep,golden_shallow,golden_deep}_water.tres` | só textura, `pattern_size` e `pattern_edges`; id, cor, prioridade, profundidade e bloqueio iguais |
| `data/world/terrains/pink_grass.tres` | só `shore_*` |
| `data/world/biomes/pink_blossom_grove.tres`, `data/world/world_config.tres`, `tools/world_authoring/habitats.py` | as 2 espécies novas no bosque; nenhum peso antigo mudou |
| `tests/world_tests_010.gd` | a checagem de colisão da água olha `Collision` **e** `WaterCollision` |
| `tests/run_world_tests.sh` | fases da 0.10.1 e o save real da 0.10.0 |
| `project.godot` | só `config/version="0.10.1"` |

Também ganharam notas da entrega: `docs/0101_AUDITORIA_E_PLANO.md`, `README.md` e `CHANGELOG.md`.

## 16. Testes aprovados

**Bateria completa** (`tests/run_world_tests.sh`, Godot 4.3 sem janela, cada fase num processo novo, ou seja,
fechar e abrir o jogo de verdade): **30 fases, 759 verificações, 0 falhas**, nenhum erro de script. O validador do
mundo (`validate_world.gd`) deu **0 problemas**.

**Integridade:** os arquivos do mapa (`terrain.png`, `biome.png`, `density.png`, `overworld.tres` e os mapas das 3
cavernas) **não mudaram**: a diferença para a 0.10.0 tem 0 linhas. Os arquivos do avião e das cavernas também não.

### 16.1 Fases novas da 0.10.1 (`tests/world_tests_0101.gd`)

| Fase | Teste do pedido | Verificações | O que confere |
|---|---|---|---|
| `states0101` | A, B, I | 46 ok | **Árvore** (pelo coletor de verdade): os 5 desenhos na ordem, a queda sem girar a imagem, cada quadro da queda olhado, o toco, a madeira **uma vez só** e a moldura sem pulo. **Pedra:** um desenho por golpe, a colisão encolhendo, os restos sem colisão e as pedras uma vez só. **Ambas:** continuam iguais depois de descarregar o chunk |
| `states0101_b` | I | 7 ok | reabre o jogo: o toco, os restos e o dano parcial (vida, desenho e colisão) iguais; itens iguais |
| `water0101` | C, D | 44 ok | **Dados:** as 4 águas com id, cor, prioridade, profundidade e bloqueio iguais aos da 0.10.0. **Animação:** 4 quadros a 3 por segundo, todos no mesmo relógio. **Desenho:** peça por posição dentro e entre chunks, emenda do bloco sem salto, bordas recortadas da mesma peça e nenhuma borda faltando no mapa. **Chunks:** animação só nos chunks carregados |
| `shore0101` | E | 14 ok | **Peças:** as 10 peças e a orientação de cada uma. **Continuidade:** faixas contínuas, cantos emendados e uma margem atravessando 3 chunks seguidos. **Animação:** água animada por baixo e flores paradas. **Descarga:** igual depois de descarregar |
| `swim0101` | F, G, H | 80 ok | **Entrada e saída** pelos 4 lados (N, S, O, L): pelos pés, com transições de 400 ms e 25 valores sem voltar atrás, a cabeça sempre acima da linha, a braçada a 0,6× e a velocidade de 66 px/s (esperado 66); a saída nunca dentro da água funda; a volta a 88,8 px/s em terra; a meia-volta. **Água aberta:** 4 direções, ~69 px cada, 6 quadros de braçada; soltar (0 px de deriva, boiando); retomar; 24 trocas rápidas de direção sem trocar de estado. **Ações** bloqueadas na água. **Colisão:** camada 8 e não 1; navegação e construção iguais; o slime (máscara 15) é barrado e o jogador (máscara 5) passa. **Rio Dourado** atravessado. **Água rasa:** 88 px/s e nenhuma natação. **Limite do mapa:** barra. **Save:** v4, sem texto de natação |
| `swim0101_b` | F | 3 ok | reabre no mesmo lugar, já nadando, sem transição |
| `compat0100` | J | 15 ok | **Save real da 0.10.0** (`tests/fixtures/save_0100/`, gravado pela própria 0.10.0): abre sem migração. **Iguais:** nível 1, XP 20, vida 95, equipamentos, inventário, posição, as 34 construções (32 peças + 2 bancadas) e cada registro de região. **Gravado de novo:** continua versão 4, igual, sem nada da natação |
| `persist010_b` (no save da 0.10.0) | J | 13 ok | as verificações de persistência da própria 0.10.0 rodadas pela 0.10.1 sobre o mesmo save |

### 16.2 Fases antigas (K), todas aprovadas

| Fase | Verificações | Fase | Verificações |
|---|---|---|---|
| fresh | 115 ok | map010 | 84 ok |
| restart (×2) | 16 ok + 16 ok | habitat | 20 ok |
| migrate071 / 071b | 20 / 8 ok | durability / _b | 48 / 6 ok |
| migrate080 / 080b | 24 / 12 ok | plane010 | 18 ok |
| rooms_setup / rooms_check | 3 / 8 ok | caves010 / _b | 58 / 4 ok |
| records / records_b | 8 / 7 ok | persist010 / _b | 21 / 13 ok |
| play010 | 22 ok | compat090 (save real da 0.9.0) | 6 ok |

Mudança num teste antigo: `world_tests_010.gd` conferia a colisão da água funda só no corpo `Collision`. Agora ele
confere em `Collision` **ou** em `WaterCollision`. O que se exige continua igual: água funda e paredões bloqueados.

### 16.3 Separação pedida (teste L)

| Onde | Feito? |
|---|---|
| Testes automáticos sem janela (Godot 4.3, Linux) | **sim**: o que está acima |
| Medições e capturas com tela (Linux, tela virtual, renderização por software) | **sim**: `docs/0101_MEDICOES.md` e `docs/0101_capturas/` |
| Editor da Godot | **não** foi aberto |
| Exportação para Android | **não** foi feita |
| Aparelho Android real | **não** foi testado (roteiro no item 19) |

## 17. Problemas encontrados

| Problema | Como ficou |
|---|---|
| As imagens chegaram com tamanhos diferentes da tabela do pedido (reescaladas pelo envio) | os originais foram guardados como chegaram; redução por medoide, sem cor nova (item 2) |
| A árvore tinha buracos de fundo **fechados** entre os galhos, que a inundação pela borda não alcança | regra própria para os buracos (fundo quase puro, ≥ 24 px); os brilhos da copa ficam |
| Água a 1/3 (o plano da auditoria): a rede de linhas não fechava em 4 tiles e as emendas apareciam em todo o lago | a escala foi medida na arte: 1/5, bloco 2 × 2 |
| Mesmo a 1/5, a rede se repete a cada ~29 px na vertical | desvio de 2–6 px em algumas linhas na emenda horizontal; **limite conhecido**, documentado |
| Corte ponderado pelo gradiente, variações sorteadas do miolo e bloco 64 × 32 | testados e **descartados** (ganchos de luz, rede quebrada, células deformadas) |
| A folha das margens não tem peça para os cantos "para dentro" | usam o desenho do canto de mesmo formato |
| 18 células de margem misturadas (grama + água dourada + outro terreno) | borda comum; as flores podem terminar de forma seca ali |
| O artefato de referência não tem quadros de natação | natação com os quadros de andar e parado + linha d'água no shader; quadros próprios ficam pendentes |
| A primeira versão da parte submersa ficava visível demais | alfa de 0,3 para 0,25, conferido nas capturas |
| Um erro de formatação de texto num teste travava a fase até o tempo limite | corrigido; todos os comandos de teste rodam com tempo limite |
| A procura de água aberta de 11 × 11 tiles não achava lugar (o lago é pequeno) | 9 × 9, achada em (33, 576) |
| No teste, o jogador colidia com o slime de teste posto no mesmo lugar | o teste do jogador roda antes de pôr o slime |
| O texto do método dos cantos (ferramenta e manifesto das margens) descrevia um método anterior | corrigido para o método usado de fato (só texto; as imagens não mudaram) |
| Na rota oeste a 3×, uma rodada deu 7 quadros > 3 ms na 0.10.0 e 25 na 0.10.1 | repetida 3× em cada versão: 7/29/13 contra 25/18/17. É variação da medição; nenhum quadro passou de 8 ms |
| As espécies novas mudam a espécie **sorteada** em parte das posições do bosque | as posições não mudam; o que já está no save mantém a própria espécie; documentado |

## 18. Resultados de desempenho

Medido em `docs/0101_MEDICOES.md`, com as duas versões no mesmo computador e no mesmo dia, sem janela e com tela
(renderização por software). Nenhum número é do Android.

| | 0.10.0 | 0.10.1 |
|---|---|---|
| Abertura (cena pronta, sem janela) | 486 / 79 / 70 ms | 478 / 78 / 73 ms |
| Nós e objetos na abertura | 1739 / 213 | 1739 / 213 |
| Memória depois de abrir (sem janela) | 238,2 MB | 241,7 MB (+3,5 MB) |
| Memória de vídeo (com tela) | 170,4 MB | 172,8 MB (+2,4 MB) |
| Terreno de 1 chunk (média) | 1,75 ms | 1,79 ms |
| Pintura de 1 chunk (média) | 0,45 ms | 0,51 ms |
| Quadros > 8 ms em todos os trajetos | 0 | 0 |
| Buracos na tela | 0 | 0 |
| Tempo médio por quadro com tela (5 cenas, 2 rodadas) | 12,23 ms | 12,21 ms |
| Nadando / parado na água (só 0.10.1) | — | 10,5 / 9,7 ms por quadro; pior 16,3 ms |

**Leitura:**

- a água animada não tem nós nem scripts por tile; os nós e os objetos ficaram iguais em todas as cenas;
- as diferenças de tempo ficaram dentro da variação entre duas rodadas da mesma versão;
- a memória subiu o tamanho das texturas novas.

## 19. Pendências de Android

**Nada disto foi feito: não houve exportação para Android nem teste num aparelho.** Os testes automáticos rodam no
motor, sem janela; eles **não substituem** o aparelho. O controle por toque foi exercitado pela mesma função do
joystick virtual (`set_touch_vector`), não por um dedo numa tela.

Roteiro para o celular:

1. **Importar:** abrir o `project.godot` no Godot Android (4.3+), como nas versões anteriores.
   - O nome interno é o mesmo, então a pasta do save é a mesma.
   - Na primeira abertura a Godot importa as imagens novas (atlas da árvore, da pedra, das águas e das margens).
2. **Seu save da 0.10.0:**
   - abrir sobre o save do aparelho;
   - conferir nível, XP, equipamentos, inventário, construções, o lugar do personagem e as árvores e pedras já
     cortadas;
   - não deve aparecer nenhum aviso de migração.
   - Aqui isso foi testado com um save real da 0.10.0 gravado pela própria 0.10.0, no computador.
3. **Natação pelo joystick na tela:**
   - entrar no lago azul e no Rio Dourado pelos 4 lados;
   - nadar nas 4 direções;
   - soltar o joystick (o personagem deve ficar boiando parado);
   - trocar de direção rápido;
   - sair pela margem;
   - ver que a cabeça nunca some;
   - ver que o botão de atacar, coletar e construir mostra o aviso na água.
4. **Água rasa:** andar normalmente, sem natação. **Slime:** não deve entrar na água funda.
5. **Animação da água:**
   - as 4 águas trocando de quadro juntas;
   - sem emendas fortes entre os tiles;
   - as flores das margens paradas sobre a água animada;
   - olhar a água dourada funda de perto (limite do item 8).
6. **Pixel art:** em telas de densidades diferentes (filtro Nearest), ver a árvore e a pedra rosa em todos os estados,
   sem halo e sem borrão.
7. **Árvore e pedra:**
   - cortar uma Árvore Rosa Frondosa até o toco (a queda não gira a imagem);
   - minerar uma Rocha Rosa Maciça até os restos (andar por cima dos restos);
   - fechar e abrir o jogo e conferir o toco e os restos.
8. **Desempenho:** ligar o painel de depuração (três dedos) e anotar o FPS e o tempo dos chunks:
   - parado no lago azul, no Rio Dourado e nas margens;
   - nadando;
   - correndo pela rota oeste.

   Comparar com a 0.10.0 **no mesmo aparelho**.
9. **Memória:** conferir se o jogo não fecha em aparelhos com pouca memória. Aqui foram +3,5 MB (sem janela) e +2,4 MB
   (de vídeo) em relação à 0.10.0.

---

### Capturas dentro do jogo (`docs/0101_capturas/`)

| Arquivo | Mostra |
|---|---|
| `01_arvore_rosa_estados.png` | árvore intacta, primeiro corte, muito danificada, caída e toco |
| `02_rocha_rosa_estagios.png` | pedra intacta, rachada, quebrada, muito quebrada e restos |
| `03_agua_azul_4quadros.png`, `03_agua_azul_animada.png` | água azul rasa e funda animada: 4 quadros seguidos, e a mesma sequência em PNG animado |
| `04_agua_dourada_4quadros.png`, `04_agua_dourada_animada.png` | água dourada rasa e funda animada |
| `05_margens_floridas_4quadros.png`, `05_margens_floridas_animada.png` | margens floridas: a água anima por baixo, as flores ficam paradas |
| `20_natacao_lago_azul.png` | entrando, nadando, parado e saindo do lago azul |
| `21_natacao_rio_dourado.png` | o mesmo no Rio Dourado |

Todas são telas do jogo rodando, feitas pelas ferramentas `capture_states.gd` e `capture_swim.gd` com a pasta de save
**de teste**. As folhas são só recorte e colagem das telas, com legenda: nenhuma ampliação, redução ou filtro. As
prévias isoladas dos sprites estão em `previews/` e não contam como captura.
