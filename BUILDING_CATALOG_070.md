# Catálogo de construção — 0.7.0

Gerado a partir das definições reais (`data/building_pieces/*.tres`). Custos são os valores iniciais de balanceamento; demolir devolve 50% de cada material, arredondado para baixo.

**Rotação:** peças de borda têm 4 posições (o lado da célula: sul, oeste, norte, leste). Pisos e telhados com "2" alternam a direção do desenho (tábuas/blocos/cumeeira). "1" = não gira.

**Animações:** pisos e telhados: atlas de 16 encaixes (bordas e cantos automáticos) por direção + 4 quadros de montagem. Paredes, vigas, arcos, cercas: `h`, `v` + 4 quadros de montagem em cada orientação. Portas, janelas e portões: fechada, aberta, abrindo (3–4 quadros), fechando, montagem — nas duas orientações. Pilares: `p` + montagem.

## Pisos (12)

| ID | Nome | Material | Custo | Posição | Rotação | Bloqueia | Quadros |
|---|---|---|---|---|---|---|---|
| `wood_floor_planks` | Tábuas Corridas | Madeira | 2 Tábua | Célula (32×32) | 2 | não | 36 |
| `wood_floor_wide` | Tábuas Largas | Madeira | 2 Tábua | Célula (32×32) | 2 | não | 36 |
| `wood_floor_alternated` | Tábuas Alternadas | Madeira | 2 Tábua | Célula (32×32) | 1 | não | 20 |
| `wood_floor_worn` | Tábuas Gastas | Madeira | 2 Tábua | Célula (32×32) | 2 | não | 36 |
| `wood_floor_reinforced` | Piso Reforçado | Madeira | 2 Tábua, 1 Graveto | Célula (32×32) | 2 | não | 36 |
| `wood_floor_parquet` | Parquete | Madeira | 2 Tábua | Célula (32×32) | 1 | não | 20 |
| `stone_floor_square` | Lajotas Quadradas | Pedra | 2 Pedra | Célula (32×32) | 1 | não | 20 |
| `stone_floor_irregular` | Pedras Irregulares | Pedra | 2 Pedra | Célula (32×32) | 1 | não | 20 |
| `stone_floor_bricks` | Blocos Alinhados | Pedra | 2 Pedra | Célula (32×32) | 2 | não | 36 |
| `stone_floor_running` | Blocos Alternados | Pedra | 2 Pedra | Célula (32×32) | 2 | não | 36 |
| `stone_floor_reinforced` | Laje Reforçada | Pedra | 3 Pedra | Célula (32×32) | 1 | não | 20 |
| `stone_floor_cobble` | Calçada Rústica | Pedra | 2 Pedra | Célula (32×32) | 1 | não | 20 |

## Paredes (10)

| ID | Nome | Material | Custo | Posição | Rotação | Bloqueia | Quadros |
|---|---|---|---|---|---|---|---|
| `wood_wall_vertical` | Tábuas Verticais | Madeira | 4 Tábua, 2 Graveto | Borda | 4 | sim | 10 |
| `wood_wall_horizontal` | Tábuas Deitadas | Madeira | 4 Tábua, 2 Graveto | Borda | 4 | sim | 10 |
| `wood_wall_timber` | Parede com Vigas | Madeira | 5 Tábua, 3 Graveto | Borda | 4 | sim | 10 |
| `wood_wall_log` | Parede de Toras | Madeira | 3 Madeira, 1 Graveto | Borda | 4 | sim | 10 |
| `wood_wall_half` | Meia Parede | Madeira | 2 Tábua, 1 Graveto | Borda | 4 | sim | 10 |
| `stone_wall_ashlar` | Cantaria Lisa | Pedra | 5 Pedra | Borda | 4 | sim | 10 |
| `stone_wall_blocks` | Blocos de Pedra | Pedra | 5 Pedra | Borda | 4 | sim | 10 |
| `stone_wall_rubble` | Pedra Irregular | Pedra | 5 Pedra | Borda | 4 | sim | 10 |
| `stone_wall_reinforced` | Muralha Reforçada | Pedra | 7 Pedra | Borda | 4 | sim | 10 |
| `stone_wall_low` | Parede Baixa | Pedra | 3 Pedra | Borda | 4 | sim | 10 |

## Portas (4)

| ID | Nome | Material | Custo | Posição | Rotação | Bloqueia | Quadros |
|---|---|---|---|---|---|---|---|
| `wood_door_plank` | Porta de Tábuas | Madeira | 6 Tábua, 2 Graveto | Borda | 4 + espelho | quando fechada | 28 |
| `wood_door_braced` | Porta Reforçada | Madeira | 7 Tábua, 3 Graveto | Borda | 4 + espelho | quando fechada | 28 |
| `stone_door_slab` | Portão de Pedra | Pedra | 8 Pedra | Borda | 4 + espelho | quando fechada | 28 |
| `stone_door_arch` | Porta em Arco | Pedra | 9 Pedra | Borda | 4 + espelho | quando fechada | 28 |

## Janelas (4)

| ID | Nome | Material | Custo | Posição | Rotação | Bloqueia | Quadros |
|---|---|---|---|---|---|---|---|
| `wood_window_shutter` | Janela de Postigo | Madeira | 3 Tábua | Borda | 4 | sim | 24 |
| `wood_window_lattice` | Janela Treliçada | Madeira | 3 Tábua, 1 Graveto | Borda | 4 | sim | 24 |
| `stone_window_square` | Janela de Pedra | Pedra | 4 Pedra | Borda | 4 | sim | 24 |
| `stone_window_arch` | Janela em Arco | Pedra | 5 Pedra | Borda | 4 | sim | 24 |

## Telhados (8)

| ID | Nome | Material | Custo | Posição | Rotação | Bloqueia | Quadros |
|---|---|---|---|---|---|---|---|
| `wood_roof_shingles` | Telhas de Madeira | Madeira | 3 Tábua | Célula (32×32) | 1 | não | 20 |
| `wood_roof_boards` | Tábuas Sobrepostas | Madeira | 3 Tábua | Célula (32×32) | 2 | não | 36 |
| `wood_roof_flat` | Cobertura Reta | Madeira | 3 Tábua | Célula (32×32) | 2 | não | 36 |
| `wood_roof_ridge` | Cumeeira de Madeira | Madeira | 3 Tábua, 1 Graveto | Célula (32×32) | 2 | não | 36 |
| `stone_roof_tiles` | Telhas de Pedra | Pedra | 4 Pedra | Célula (32×32) | 1 | não | 20 |
| `stone_roof_slabs` | Placas de Pedra | Pedra | 4 Pedra | Célula (32×32) | 2 | não | 36 |
| `stone_roof_reinforced` | Telhado Reforçado | Pedra | 5 Pedra | Célula (32×32) | 2 | não | 36 |
| `stone_roof_ridge` | Cumeeira de Pedra | Pedra | 4 Pedra | Célula (32×32) | 2 | não | 36 |

## Pilares e vigas (8)

| ID | Nome | Material | Custo | Posição | Rotação | Bloqueia | Quadros |
|---|---|---|---|---|---|---|---|
| `wood_pillar` | Pilar de Madeira | Madeira | 2 Tábua | Vértice | 1 | sim | 5 |
| `wood_support` | Suporte de Madeira | Madeira | 2 Tábua, 2 Graveto | Vértice | 1 | sim | 5 |
| `stone_column` | Coluna de Pedra | Pedra | 3 Pedra | Vértice | 1 | sim | 5 |
| `stone_pillar` | Pilar Quadrado | Pedra | 4 Pedra | Vértice | 1 | sim | 5 |
| `wood_beam` | Viga de Madeira | Madeira | 2 Tábua | Borda | 4 | não | 10 |
| `stone_lintel` | Lintel de Pedra | Pedra | 3 Pedra | Borda | 4 | não | 10 |
| `wood_arch` | Arco de Madeira | Madeira | 3 Tábua, 2 Graveto | Borda | 4 | nas laterais (passável) | 10 |
| `stone_arch` | Arco de Pedra | Pedra | 5 Pedra | Borda | 4 | nas laterais (passável) | 10 |

## Cercas e muros (5)

| ID | Nome | Material | Custo | Posição | Rotação | Bloqueia | Quadros |
|---|---|---|---|---|---|---|---|
| `wood_fence` | Cerca de Madeira | Madeira | 1 Tábua, 2 Graveto | Borda | 4 | sim | 10 |
| `wood_fence_reinforced` | Cerca Reforçada | Madeira | 2 Tábua, 2 Graveto | Borda | 4 | sim | 10 |
| `wood_fence_gate` | Portão de Cerca | Madeira | 2 Tábua, 3 Graveto | Borda | 4 + espelho | quando fechada | 28 |
| `stone_low_wall` | Mureta de Pedra | Pedra | 3 Pedra | Borda | 4 | sim | 10 |
| `stone_wall_gate` | Portão de Mureta | Pedra | 4 Pedra, 2 Tábua | Borda | 4 + espelho | quando fechada | 28 |

## Juntas automáticas (não são compradas: aparecem sozinhas)

12 quadros em `assets/building/details/wall_joints_sheet.png`: poste de madeira e de pedra (parede inteira e parede baixa), poste de cerca de madeira e de mureta — cada um em versão "inteira" (ponta exposta, canto de baixo) e "só tampa" (quando uma parede norte-sul continua para baixo).

**Total:** 51 peças, 1046 quadros de peças (incluindo encaixes e animações) + 12 juntas.
