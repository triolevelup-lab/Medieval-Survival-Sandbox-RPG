# 0.10.3: manifesto dos atlas do personagem (resumo)

Resumo legível de `tools/texture_sources/player01_original/geracao/atlas_manifest.json`, que é a fonte completa.
O manifesto foi gerado por `tools/texture_optimization/otimizar_atlas.py` (versão 1.1.0) com a
configuração `tools/texture_optimization/player01.json`.

O JSON tem, para **cada um dos 1012 quadros**:

- `spriteframes` e `sub`: o SpriteFrames do jogo e o id do AtlasTexture;
- `fonte` e `fonte_regiao`: a folha original e a célula 176 × 152 nela;
- `recorte` e `desenho`: o deslocamento e o tamanho do recorte;
- `pagina`, `regiao_atlas` e `compensacao_uv`: a página, a região inteira e a compensação do 1e-5;
  `regiao_tres` é a região como está no `.tres`;
- `margem`: o `margin` do AtlasTexture;
- `alfa`: o histograma do alfa da célula original (255/254/253 da natação);
- `usos`: animação, direção, índice, FPS, repetição e duração;
- `conteudo_sha256`, `tamanho_original` (176 × 152) e `origem_dos_pes` (88, 128).

## Números

| | Folhas da 0.10.2 | Atlas da 0.10.3 |
|---|---:|---:|
| Arquivos de textura | 41 folhas | 5 páginas |
| Pixels | 27.073.024 | 3.046.400 |
| Pixels transparentes (alfa 0) | 26.016.477 (96,1 %) | 1.993.209 (65,4 %) |
| Memória RGBA8 sem compressão (o que a GPU recebe) | 108.292.096 B (103,28 MiB) | 12.185.600 B (11,62 MiB) |
| PNG no disco | 1.509.543 B | 853.689 B |

- 1012 quadros; todos recortados (1012); 1002 conteúdos únicos.
- 10 quadros dividem a região de um quadro idêntico do mesmo grupo. Cada um
  continua com o seu AtlasTexture, e nenhum quadro saiu das animações.
- A sombra do chão (`assets/characters/player01/shadow/character_shadow_1frame_176x152.png`, 1 quadro, `Sprite2D`
  separado) não entrou no atlas e continua igual.

Verificação (`verificacao.json`):

- 27.073.024 pixels comparados em R, G, B e A: **0 diferentes**;
- depois do importador do Godot: 0 visíveis e 0 de alfa 0 diferentes;
- 240 quadros com marca 253/254;
- 0 problemas.

## Regras do recorte

- **Recorte:** o menor retângulo com todo pixel que não é (0, 0, 0, 0).
- **Borda transparente:** 1 pixel em volta.
- **Alinhamento:** coordenadas múltiplas de 2.
- **Compensação do 1e-5:** a origem de cada região leva `1e-5 × (folha − página)`, em
  múltiplos de 1/4096 (menos de 0,02 px).
- **Empacotamento:** 4 px vazios entre regiões; larguras [512, 1024, 2048], máximo 2048.

Os motivos estão em `tools/texture_optimization/LEIA-ME.md`.

- Quadro lógico: 176 × 152.
- Origem dos pés: (88, 128).
- Escala no jogo: 0,5; offset (0, -20). Não mudaram.

## Páginas

Todas as páginas são PNG RGBA sem perdas. Na importação: sem perdas, sem mipmaps, `fix_alpha_border`, sem
pré-multiplicar, filtro nearest do projeto. São os mesmos parâmetros das folhas da 0.10.2.

| Página | Grupo | Tamanho | Regiões | PNG | SHA-256 |
|---|---|---:|---:|---:|---|
| `assets/characters/player01/atlas/player01_body_land_atlas_0.png` | corpo terrestre | 512 × 1622 | 148 | 226.519 B | `c58d41c525f6c04d…` |
| `assets/characters/player01/atlas/player01_body_water_atlas_0.png` | corpo aquático | 512 × 1562 | 112 | 220.773 B | `9529f32c30476552…` |
| `assets/equipment/player01/atlas/player01_armor_atlas_0.png` | armaduras | 1024 × 1124 | 518 | 357.845 B | `65b6149164afbe5b…` |
| `assets/equipment/player01/atlas/player01_weapons_atlas_0.png` | armas | 512 × 388 | 160 | 35.718 B | `c7326262518e3f4d…` |
| `assets/tools/player01/atlas/player01_tools_atlas_0.png` | ferramentas | 512 × 130 | 64 | 12.834 B | `870d2ebf7df13be4…` |

Tentativas de empacotamento. Fica a de menor área; a ordem é a das regiões na entrada.

| Grupo | 512 | 1024 | 2048 |
|---|---|---|---|
| corpo terrestre | 1 pág., altura 1622, área 830.464 | 1 pág., altura 1010, área 1.034.240 | 1 pág., altura 2014, área 4.124.672 |
| corpo aquático | 1 pág., altura 1562, área 799.744 | 1 pág., altura 810, área 829.440 | 1 pág., altura 836, área 1.712.128 |
| armaduras | 2 pág., altura 2048+216, área 1.159.168 | 1 pág., altura 1124, área 1.150.976 | 1 pág., altura 960, área 1.966.080 |
| armas | 1 pág., altura 388, área 198.656 | 1 pág., altura 208, área 212.992 | 1 pág., altura 326, área 667.648 |
| ferramentas | 1 pág., altura 130, área 66.560 | 1 pág., altura 110, área 112.640 | 1 pág., altura 188, área 385.024 |

## SpriteFrames

Os 8 SpriteFrames do jogo continuam nos caminhos da 0.10.2. A parte `[resource]` (nomes, ordem, duração, FPS,
repetição) é idêntica à da 0.10.2, byte a byte. A origem é a cópia da 0.10.2 guardada em
`tools/texture_sources/player01_original/<mesmo caminho>`.

| SpriteFrames do jogo | Quadros | Animações | Páginas |
|---|---:|---:|---|
| `assets/characters/player01/player01_base_frames.tres` | 260 | 40 | `player01_body_land_atlas_0.png`, `player01_body_water_atlas_0.png` |
| `assets/equipment/player01/player01_armor_frames.tres` | 260 | 40 | `player01_armor_atlas_0.png` |
| `assets/equipment/player01/player01_wooden_chestplate_frames.tres` | 260 | 40 | `player01_armor_atlas_0.png` |
| `assets/equipment/player01/player01_sword_frames.tres` | 84 | 16 | `player01_weapons_atlas_0.png` |
| `assets/equipment/player01/player01_wooden_sword_frames.tres` | 84 | 16 | `player01_weapons_atlas_0.png` |
| `assets/tools/player01/player01_axe_frames.tres` | 20 | 4 | `player01_tools_atlas_0.png` |
| `assets/tools/player01/player01_pickaxe_frames.tres` | 20 | 4 | `player01_tools_atlas_0.png` |
| `assets/tools/player01/player01_hammer_frames.tres` | 24 | 4 | `player01_tools_atlas_0.png` |

Animações (as mesmas em cada direção: `_down`, `_up`, `_left` e `_right`, sem espelhamento):

- `player01_base_frames.tres`: `idle` 4 quadros a 5 FPS em ciclo; `walk` 6 quadros a 9 FPS em ciclo; `run` 6 quadros a 13 FPS em ciclo; `attack` 5 quadros a 10 FPS; `harvest_axe` 5 quadros a 7 FPS; `harvest_pickaxe` 5 quadros a 7 FPS; `build` 6 quadros a 10 FPS; `swim` 10 quadros a 10 FPS em ciclo; `swim_idle` 10 quadros a 7 FPS em ciclo; `swim_wade` 8 quadros a 5 FPS em ciclo
- `player01_armor_frames.tres`: `idle` 4 quadros a 5 FPS em ciclo; `walk` 6 quadros a 9 FPS em ciclo; `run` 6 quadros a 13 FPS em ciclo; `attack` 5 quadros a 10 FPS; `harvest_axe` 5 quadros a 7 FPS; `harvest_pickaxe` 5 quadros a 7 FPS; `build` 6 quadros a 10 FPS; `swim` 10 quadros a 10 FPS em ciclo; `swim_idle` 10 quadros a 7 FPS em ciclo; `swim_wade` 8 quadros a 5 FPS em ciclo
- `player01_wooden_chestplate_frames.tres`: `idle` 4 quadros a 5 FPS em ciclo; `walk` 6 quadros a 9 FPS em ciclo; `run` 6 quadros a 13 FPS em ciclo; `attack` 5 quadros a 10 FPS; `harvest_axe` 5 quadros a 7 FPS; `harvest_pickaxe` 5 quadros a 7 FPS; `build` 6 quadros a 10 FPS; `swim` 10 quadros a 10 FPS em ciclo; `swim_idle` 10 quadros a 7 FPS em ciclo; `swim_wade` 8 quadros a 5 FPS em ciclo
- `player01_sword_frames.tres`: `idle` 4 quadros a 5 FPS em ciclo; `walk` 6 quadros a 9 FPS em ciclo; `run` 6 quadros a 13 FPS em ciclo; `attack` 5 quadros a 10 FPS
- `player01_wooden_sword_frames.tres`: `idle` 4 quadros a 5 FPS em ciclo; `walk` 6 quadros a 9 FPS em ciclo; `run` 6 quadros a 13 FPS em ciclo; `attack` 5 quadros a 10 FPS
- `player01_axe_frames.tres`: `harvest_axe` 5 quadros a 7 FPS
- `player01_pickaxe_frames.tres`: `harvest_pickaxe` 5 quadros a 7 FPS
- `player01_hammer_frames.tres`: `build` 6 quadros a 10 FPS

## Folhas originais (fontes)

Todas ficam em `tools/texture_sources/player01_original/`, no mesmo caminho relativo que tinham na 0.10.2. Têm
`.gdignore`: fora da importação e da exportação.

| Folha (caminho na 0.10.2) | Tamanho | Colunas × linhas | Categoria | Quadros usados | Transparentes | SHA-256 |
|---|---:|---:|---|---:|---:|---|
| `assets/characters/player01/animations/swim/armor/character_armor_swim_4dir_176x152.png` | 1760 × 608 | 10 × 4 | armaduras | 40 | 96,7 % | `2d88e666b4acd288…` |
| `assets/characters/player01/animations/swim/armor/character_armor_swim_idle_4dir_176x152.png` | 1760 × 608 | 10 × 4 | armaduras | 40 | 96,6 % | `285ba252a5bf4116…` |
| `assets/characters/player01/animations/swim/armor/character_armor_swim_wade_4dir_176x152.png` | 1408 × 608 | 8 × 4 | armaduras | 32 | 96,7 % | `228d798368156d7c…` |
| `assets/characters/player01/animations/swim/character_base_swim_4dir_176x152.png` | 1760 × 608 | 10 × 4 | corpo aquático | 40 | 92,5 % | `ecb9a7af29248cc3…` |
| `assets/characters/player01/animations/swim/character_base_swim_idle_4dir_176x152.png` | 1760 × 608 | 10 × 4 | corpo aquático | 40 | 92,3 % | `9dce991085ffa021…` |
| `assets/characters/player01/animations/swim/character_base_swim_wade_4dir_176x152.png` | 1408 × 608 | 8 × 4 | corpo aquático | 32 | 92,4 % | `ada01a66b6927d0d…` |
| `assets/characters/player01/animations/swim/wooden_chestplate/character_wooden_chestplate_swim_4dir_176x152.png` | 1760 × 608 | 10 × 4 | armaduras | 40 | 96,7 % | `302fc1f2e394517a…` |
| `assets/characters/player01/animations/swim/wooden_chestplate/character_wooden_chestplate_swim_idle_4dir_176x152.png` | 1760 × 608 | 10 × 4 | armaduras | 40 | 96,6 % | `40a5a4208943c362…` |
| `assets/characters/player01/animations/swim/wooden_chestplate/character_wooden_chestplate_swim_wade_4dir_176x152.png` | 1408 × 608 | 8 × 4 | armaduras | 32 | 96,7 % | `be3022cd36ea1a81…` |
| `assets/characters/player01/base/character_base_attack_unarmed_4dir_176x152.png` | 880 × 608 | 5 × 4 | corpo terrestre | 20 | 92,3 % | `cc961e0695a1fdf1…` |
| `assets/characters/player01/base/character_base_build_body_4dir_176x152.png` | 1056 × 608 | 6 × 4 | corpo terrestre | 24 | 92,3 % | `25d17df97fc176c2…` |
| `assets/characters/player01/base/character_base_harvest_axe_body_4dir_176x152.png` | 880 × 608 | 5 × 4 | corpo terrestre | 20 | 92,3 % | `fc366d3f27e3739a…` |
| `assets/characters/player01/base/character_base_harvest_pickaxe_body_4dir_176x152.png` | 880 × 608 | 5 × 4 | corpo terrestre | 20 | 92,4 % | `be7476b227586551…` |
| `assets/characters/player01/base/character_base_idle_4dir_176x152.png` | 704 × 608 | 4 × 4 | corpo terrestre | 16 | 93,1 % | `d827aec5aaee99e6…` |
| `assets/characters/player01/base/character_base_run_4dir_176x152.png` | 1056 × 608 | 6 × 4 | corpo terrestre | 24 | 92,8 % | `67371050313a8d40…` |
| `assets/characters/player01/base/character_base_walk_4dir_176x152.png` | 1056 × 608 | 6 × 4 | corpo terrestre | 24 | 92,7 % | `33cb16ac6359cae9…` |
| `assets/equipment/player01/armor/character_armor_attack_4dir_176x152.png` | 880 × 608 | 5 × 4 | armaduras | 20 | 95,5 % | `01e357568c7bddb4…` |
| `assets/equipment/player01/armor/character_armor_build_4dir_176x152.png` | 1056 × 608 | 6 × 4 | armaduras | 24 | 95,5 % | `20732fd268ae32c3…` |
| `assets/equipment/player01/armor/character_armor_harvest_axe_4dir_176x152.png` | 880 × 608 | 5 × 4 | armaduras | 20 | 95,6 % | `357f2ae327ba5fcb…` |
| `assets/equipment/player01/armor/character_armor_harvest_pickaxe_4dir_176x152.png` | 880 × 608 | 5 × 4 | armaduras | 20 | 95,6 % | `68b4aa5704af0cde…` |
| `assets/equipment/player01/armor/character_armor_idle_4dir_176x152.png` | 704 × 608 | 4 × 4 | armaduras | 16 | 95,8 % | `0c556fa5ede1ccd2…` |
| `assets/equipment/player01/armor/character_armor_run_4dir_176x152.png` | 1056 × 608 | 6 × 4 | armaduras | 24 | 95,7 % | `9bfb5f8c438420fd…` |
| `assets/equipment/player01/armor/character_armor_walk_4dir_176x152.png` | 1056 × 608 | 6 × 4 | armaduras | 24 | 95,7 % | `a1651c02e7d0d8f7…` |
| `assets/equipment/player01/sword/character_sword_attack_4dir_176x152.png` | 880 × 608 | 5 × 4 | armas | 20 | 99,3 % | `a771cfafc9df9584…` |
| `assets/equipment/player01/sword/character_sword_idle_4dir_176x152.png` | 704 × 608 | 4 × 4 | armas | 16 | 99,3 % | `450e3a31444547a6…` |
| `assets/equipment/player01/sword/character_sword_run_4dir_176x152.png` | 1056 × 608 | 6 × 4 | armas | 24 | 99,3 % | `b2b4732e90518a88…` |
| `assets/equipment/player01/sword/character_sword_walk_4dir_176x152.png` | 1056 × 608 | 6 × 4 | armas | 24 | 99,4 % | `f09a38bced9b341e…` |
| `assets/equipment/player01/wooden_chestplate/character_wooden_chestplate_attack_4dir_176x152.png` | 880 × 608 | 5 × 4 | armaduras | 20 | 97,0 % | `6c18a160eebf3bba…` |
| `assets/equipment/player01/wooden_chestplate/character_wooden_chestplate_build_4dir_176x152.png` | 1056 × 608 | 6 × 4 | armaduras | 24 | 97,0 % | `b08de2d2d1987984…` |
| `assets/equipment/player01/wooden_chestplate/character_wooden_chestplate_harvest_axe_4dir_176x152.png` | 880 × 608 | 5 × 4 | armaduras | 20 | 97,0 % | `ab2cf334d6af9b85…` |
| `assets/equipment/player01/wooden_chestplate/character_wooden_chestplate_harvest_pickaxe_4dir_176x152.png` | 880 × 608 | 5 × 4 | armaduras | 20 | 97,0 % | `11803147191e8857…` |
| `assets/equipment/player01/wooden_chestplate/character_wooden_chestplate_idle_4dir_176x152.png` | 704 × 608 | 4 × 4 | armaduras | 16 | 97,0 % | `05f34eb7bce600fd…` |
| `assets/equipment/player01/wooden_chestplate/character_wooden_chestplate_run_4dir_176x152.png` | 1056 × 608 | 6 × 4 | armaduras | 24 | 97,0 % | `b3ac5513be2d4bb5…` |
| `assets/equipment/player01/wooden_chestplate/character_wooden_chestplate_walk_4dir_176x152.png` | 1056 × 608 | 6 × 4 | armaduras | 24 | 97,0 % | `a0bfe3e79661e6ee…` |
| `assets/equipment/player01/wooden_sword/character_wooden_sword_attack_4dir_176x152.png` | 880 × 608 | 5 × 4 | armas | 20 | 99,3 % | `fded58bbbe696701…` |
| `assets/equipment/player01/wooden_sword/character_wooden_sword_idle_4dir_176x152.png` | 704 × 608 | 4 × 4 | armas | 16 | 99,3 % | `8a300fab387a4853…` |
| `assets/equipment/player01/wooden_sword/character_wooden_sword_run_4dir_176x152.png` | 1056 × 608 | 6 × 4 | armas | 24 | 99,3 % | `8021f960233a236c…` |
| `assets/equipment/player01/wooden_sword/character_wooden_sword_walk_4dir_176x152.png` | 1056 × 608 | 6 × 4 | armas | 24 | 99,4 % | `5464807fe855d833…` |
| `assets/tools/player01/axe/character_axe_harvest_4dir_176x152.png` | 880 × 608 | 5 × 4 | ferramentas | 20 | 99,4 % | `dd4424988c679a95…` |
| `assets/tools/player01/hammer/character_hammer_build_4dir_176x152.png` | 1056 × 608 | 6 × 4 | ferramentas | 24 | 99,5 % | `f84a1ec4829c70b7…` |
| `assets/tools/player01/pickaxe/character_pickaxe_harvest_4dir_176x152.png` | 880 × 608 | 5 × 4 | ferramentas | 20 | 99,3 % | `cbd4303899bf9f03…` |

