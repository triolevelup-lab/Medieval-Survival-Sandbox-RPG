# 0.9.0 — Assets: o que foi integrado e o que está pendente

Regra seguida: **um asset só aparece como integrado se a imagem foi recebida e está sendo usada no jogo.** O que não
foi enviado continua marcado como pendente ou provisório, com o arquivo e o formato exatos para a troca.

## 1. Integrados (imagens recebidas e em uso)

As 7 imagens enviadas com o pedido da 0.9.0 estão guardadas **sem nenhuma mudança** em:
- `assets/world/user_trees/source/`: 1000057163.png, 1000057164.png, 1000057165.png, 1000057166.png;
- `assets/world/user_stone/source/`: 1000054936.jpg, 1000057167.png, 1000057168.png.

O jogo não lê essas pastas (`.gdignore`). Ele usa cópias recortadas, feitas por
`tools/world_authoring/user_sprites.py`:
- cada desenho é copiado **pixel a pixel** para um atlas (`arvores_*.png`, `carvalho_ancestral.png`, `rochas_*.png`);
- não há ampliação nem redução, com uma exceção: o carvalho ancestral (1000057163) foi **reduzido a 1/4**, pela média
  de 4 × 4 px. Em tamanho original ele teria 20 tiles de altura;
- o teste D confere 226 012 pixels: diferença **0** em todos os PNG. No JPG a diferença máxima é **3**, porque
  o JPG é decodificado de forma um pouco diferente pela Godot e pelo Python.

| Imagem | O que virou | Espécies no jogo |
|---|---|---|
| 1000057165.png | `assets/world/user_trees/arvores_16_especies.png` | 16 árvores, 5 estados cada |
| 1000057166.png | `assets/world/user_trees/arvores_24_especies.png` | 24 árvores, 5 estados cada |
| 1000057164.png | `assets/world/user_trees/arvores_4_especies.png` (quadriculado do fundo retirado) | 4 árvores grandes, 5 estados |
| 1000057163.png | `assets/world/user_trees/carvalho_ancestral.png` (1/4) | 1 carvalho gigante, 5 estados |
| 1000054936.jpg | `assets/world/user_stone/rochas_8_tipos.png` (fundo e sombra do JPG retirados) | 8 tipos de pedra × 3 tamanhos iniciais |
| 1000057167.png | `assets/world/user_stone/rochas_cinzentas_a.png` | 16 tipos × 3 tamanhos iniciais |
| 1000057168.png | `assets/world/user_stone/rochas_cinzentas_b.png` | 16 tipos × 3 tamanhos iniciais |

O total é de 45 espécies de árvore e 40 tipos de pedra, que viram 120 espécies de pedra (grande, média e pequena).
São 165 arquivos em `data/world/species/user/`. O mapa de cada recorte (sobre a imagem original e sobre o atlas) está
em `assets/world/user_sprites.json`.

**Árvores:** os 5 desenhos de cada espécie viram os estados do jogo:

| Desenho | Estado | Quando aparece |
|---|---|---|
| 1 | inteira | vida cheia |
| 2 | com corte | primeira metade da vida perdida |
| 3 | sem folhas | segunda metade |
| 4 | caída | usada na animação da queda |
| 5 | toco | depois de cortada |

**Pedras:** os 5 tamanhos de cada tipo são os estágios da quebra. A pedra diminui a cada golpe e a colisão diminui
junto. O 5º desenho (as pedrinhas) é a pedra esgotada, sem colisão.

As árvores da 0.8.0 **continuam todas**. Foram mantidos o carvalho original e as 4 provisórias. As suas espécies
foram **acrescentadas** aos biomas, sem `replaces`.

## 2. Pendentes: TERRENOS (ainda não enviados)

Você disse que vai enviar os terrenos. **Nenhuma imagem de terreno chegou com o pedido da 0.9.0**, então nenhum
terreno seu está no jogo. Os terrenos continuam como na 0.8.0: arte original do tileset (grama, terra, areia e estrada)
e arte provisória no resto.

O formato que o jogo lê está descrito em `docs/080_ASSETS_PENDENTES.md`, seção 1, e não mudou:
- tile de 32 × 32;
- 1 a 16 variações de tile cheio;
- uma linha de 16 transições por terreno (colunas 1 a 14);
- água com 4 quadros.

Para usar o terreno novo, basta apontar o `.tres` do terreno para o seu PNG: o mapa não precisa ser refeito.

| # | Terreno (id) | Tiles cheios | Transições | Situação |
|---|---|---|---|---|
| 1 | Grama (`grass`) | arte original | **pendente** | bordas provisórias |
| 2 | Grama escura (`dark_grass`) | **pendente** | **pendente** | tudo provisório |
| 3 | Terra (`dirt`) | arte original | **pendente** | bordas provisórias |
| 4 | Terra seca (`dry_dirt`) | **pendente** | **pendente** | tudo provisório |
| 5 | Areia (`sand`) | arte original | **pendente** | bordas provisórias |
| 6 | Neve (`snow`) | **pendente** | **pendente** | tudo provisório |
| 7 | Chão de pedra (`stone_ground`) | **pendente** | **pendente** | tudo provisório |
| 8 | Paredão de pedra (`rock_wall`, bloqueia) | **pendente** | **pendente** | tudo provisório |
| 9 | Água funda (`deep_water`) | **pendente** (4 quadros) | **pendente** | tudo provisório |
| 10 | Água rasa (`shallow_water`) | **pendente** (4 quadros) | **pendente** | tudo provisório |
| 11 | Chão de caverna (`cave_floor`) | **pendente** | **pendente** | tudo provisório |
| 12 | Parede de caverna (`cave_wall`) | **pendente** | **pendente** | tudo provisório |

No jogo, o painel de depuração (F3 / três dedos) mostra "(arte provisória)" no terreno onde o jogador está.

## 3. Pendente: AVIÃO CAÍDO (arte provisória feita por mim)

O avião do Local do Acidente usa **arte provisória**. Ela foi desenhada por
`tools/world_authoring/generate_crash_site_placeholder.py` só para montar a região, a colisão e a ordem de desenho, e
**não é arte definitiva**. O lugar está marcado com `placeholder = true` em `data/world/landmarks/crashed_plane.tres`.
A prévia está em `docs/090_capturas/aviao_provisorio_preview.png`.

| Parte (`part_id`) | Arquivo para substituir (mesmo caminho) | Tamanho atual | Como é desenhada |
|---|---|---|---|
| `fuselage_front` | `assets/world/placeholder/landmarks/crashed_plane/fuselage_front.png` | 310 × 90 | em pé, ordena por Y, colisão, fica transparente com o jogador atrás |
| `fuselage_rear` | `.../fuselage_rear.png` (com a cauda) | 320 × 196 | idem |
| `wing_far` | `.../wing_far.png` | 260 × 200 | no chão (abaixo do jogador), colisão |
| `wing_near` | `.../wing_near.png` | 240 × 100 | no chão, colisão |
| `engine` | `.../engine.png` | 96 × 52 | em pé, colisão |
| `suitcase` | `.../suitcase.png` | 30 × 24 | em pé, colisão pequena |
| `debris` | `.../debris.png` (chão revirado e destroços) | 704 × 384 | no chão, sem colisão |

A área toda tem 22 × 12 tiles (704 × 384 px), com o nariz para o oeste.

**A colisão vem dos dados, não da imagem.** Se a arte final tiver outro tamanho, ajuste `sprite_offset` (e, se o
desenho mudar muito, `solid_rects`) da parte no `.tres`. Também dá para enviar o avião inteiro numa imagem só e eu
divido nas partes.

## 4. Provisórios que continuam da 0.8.0

| Item | Arquivo | Situação |
|---|---|---|
| Pinheiro, pinheiro nevado, árvore tropical, árvore seca | `assets/world/placeholder/trees/*.png` | provisórios (`placeholder = true`), **mantidos** a seu pedido, junto das suas espécies |
| Entrada e saída das cavernas | `assets/world/placeholder/caves/*.png` | provisórias |

## 5. Pendente: CARVALHO ANCESTRAL em escala do jogo

O carvalho ancestral (1000057163.png) é a única imagem sua que foi reduzida:
- no tamanho original, a árvore teria cerca de 650 px de altura (20 tiles, 13 vezes o personagem);
- ela foi reduzida a 1/4 pela média de cada bloco de 4 × 4 px;
- o desenho original **não está numa grade de 4 × 4** (medido: só 40% dos blocos de 2 × 2 px são de uma cor só);
- por isso a redução mistura cores vizinhas, e esta árvore pode parecer mais suave que as outras.

Se quiser a pixel art exata, envie uma versão desenhada na escala do jogo (cerca de 110 × 160 px por desenho, os
mesmos 5 estados). Ela entra no lugar de `assets/world/user_trees/carvalho_ancestral.png` sem mudar o resto.

## 6. Nada mais
Não há som, música, interface ou personagem novo nesta versão.
