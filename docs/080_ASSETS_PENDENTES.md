# 0.8.0 — Assets pendentes (lista exata)

Tudo o que está em `assets/world/placeholder/` é **provisório**: foi gerado a partir da arte que já existia no projeto
(recolorido ou recortado com máscara, por `tools/world_authoring/generate_placeholders.py`) só para o mundo poder ser
testado. **Nada disso é arte definitiva.** Os dados que usam essa arte estão marcados:
`full_placeholder` / `edge_placeholder` nos terrenos e `placeholder = true` nas espécies. No jogo, o painel de
depuração (F3 / três dedos) mostra "(arte provisória)" no terreno onde o jogador está.

As 15 imagens JPG anexadas ao pedido foram usadas **só como referência visual**. Nenhuma delas entrou no jogo.

Regras para a arte nova (as mesmas do jogo atual): pixel art, PNG com transparência, tile de **32 × 32 px**, sem
redimensionar (o jogo usa filtro "Nearest" e escala inteira).

---

## 1. Terrenos (você disse que vai enviar)

### Formato que o jogo lê

Cada terreno pode ter as imagens em qualquer PNG. O `.tres` do terreno (`data/world/terrains/<id>.tres`) diz onde
estão os tiles:

- **Tiles cheios** (`full_texture` + `full_tiles`): o meio do terreno, 32 × 32 cada, de **1 a 16 variações**
  (recomendado 4). O jogo escolhe a variação de forma fixa por posição (sem trocar a cada partida).
- **Transições** (`edge_texture` + `edge_origin`): **uma linha de 16 tiles** de 32 × 32. O tile da coluna *m*
  tem o terreno **só nos cantos marcados** em *m* e é **transparente no resto**:
  NO (noroeste) = 1, NE = 2, SO = 4, SE = 8. São usadas as colunas **1 a 14**; a coluna 0 (nenhum canto) e a
  coluna 15 (todos os cantos) ficam vazias.

  | coluna | cantos com o terreno | coluna | cantos com o terreno |
  |---|---|---|---|
  | 1 | NO | 8 | SE |
  | 2 | NE | 9 | NO + SE (diagonal) |
  | 3 | NO + NE (metade de cima) | 10 | NE + SE (metade direita) |
  | 4 | SO | 11 | tudo menos SO |
  | 5 | NO + SO (metade esquerda) | 12 | SO + SE (metade de baixo) |
  | 6 | NE + SO (diagonal) | 13 | tudo menos NE |
  | 7 | tudo menos SE | 14 | tudo menos NO |

  As transições são desenhadas numa grade deslocada meio tile (grade dupla), por cima do terreno de prioridade menor.
  Por isso **junções de 3 ou 4 terrenos** funcionam sem um tile para cada combinação: cada terreno só precisa das
  14 transições dele.
- **Água animada**: cada quadro da animação tem a sua linha de 16 transições e a sua linha de tiles cheios, na mesma
  imagem. O quadro *f* começa *2 × f* linhas abaixo (`frame_offset = (0, 2)`). Hoje são **4 quadros a 3 por segundo**
  (`animation_frames`, `animation_fps`). Dá para usar outro número de quadros mudando o `.tres`.

Se a sua folha tiver outra organização, não precisa refazer: basta ajustar `full_tiles` e `edge_origin` no `.tres`.
As transições precisam ficar numa linha na ordem da tabela.

### Lista

| # | Terreno (id) | Tiles cheios | Transições (14) | Situação hoje |
|---|---|---|---|---|
| 1 | Grama (`grass`) | **já é arte original** (4 variações do tileset) | **faltam** | bordas provisórias `grass_edges.png` |
| 2 | Grama escura (`dark_grass`) | **faltam** | **faltam** | tudo provisório `dark_grass.png` |
| 3 | Terra (`dirt`) | **já é arte original** | **faltam** | bordas provisórias `dirt_edges.png` |
| 4 | Terra seca (`dry_dirt`) | **faltam** | **faltam** | tudo provisório `dry_dirt.png` |
| 5 | Areia (`sand`) | **já é arte original** | **faltam** | bordas provisórias `sand_edges.png` |
| 6 | Neve (`snow`) | **faltam** | **faltam** | tudo provisório `snow.png` |
| 7 | Pedra / chão de pedra (`stone_ground`, anda-se por cima) | **faltam** | **faltam** | tudo provisório `stone_ground.png` |
| 8 | Piso rochoso / paredão de pedra (`rock_wall`, **bloqueia**: montanhas) | **faltam** | **faltam** | tudo provisório `rock_wall.png` |
| 9 | Água funda (`deep_water`, bloqueia) | **faltam** (4 quadros) | **faltam** (4 quadros) | tudo provisório `deep_water.png` |
| 10 | Água rasa (`shallow_water`, anda-se; margens e vaus) | **faltam** (4 quadros) | **faltam** (4 quadros) | tudo provisório `shallow_water.png` |
| 11 | Chão de caverna (`cave_floor`) | **faltam** | **faltam** | tudo provisório `cave_floor.png` |
| 12 | Parede de caverna (`cave_wall`, bloqueia) | **faltam** | **faltam** | tudo provisório `cave_wall.png` |
| — | Estrada de terra (`path`) | — | — | **arte original** do tileset (linha 1), formato de 16 tiles por lados. Nada pendente |

Observações:
- O paredão (8) e a parede de caverna (12) hoje parecem "chão escuro". Arte com volume (face de rocha) vai ficar
  bem melhor. O tamanho continua 32 × 32 por tile.
- A estrada de terra original tem **bordas de grama desenhadas no próprio tile**: por isso ela só é usada sobre grama.
  Fora da grama (montanha, areia) o caminho vira **terra** (`dirt`) com transições normais. Se quiser estrada também
  nesses lugares, é preciso uma estrada sem borda de grama (16 tiles no mesmo formato da linha 1 do tileset).

## 2. Árvores

### Folha 512 × 640 (4 × 4 células de 128 × 160): integração pronta, imagem ainda não enviada
A ferramenta `tools/world_authoring/tree_sheet_slicer.gd` está pronta e testada com uma folha sintética. A folha
sintética ficou só na pasta temporária e **não está no projeto**. A ferramenta:
1. lê a sua folha;
2. acha a base do tronco em cada célula, pelo canal alfa;
3. gera uma espécie (`.tres`) por árvore, com recortes da folha (sem copiar nem redimensionar a imagem) e com
   vida e madeira proporcionais ao tamanho: pequena 2/2, média 3/3, grande 5/5, gigante 8/8;
4. pode acrescentar a espécie aos biomas, ou pô-la no lugar de uma espécie provisória (`"replaces"`);
5. gera uma imagem de conferência.

Como usar está em `docs/080_RELATORIO.md`, seção G.

O que falta de você: o **PNG** (não JPG) com transparência e um manifesto dizendo qual célula é qual árvore/estado.
Para começar, copie `tools/world_authoring/tree_sheet.example.json` para `tree_sheet.json`.
- Se a folha não tiver **árvore danificada**, a espécie usa a imagem inteira também no estado "danificada": a barra
  de vida mostra o dano.
- Se a folha não tiver **toco**, a espécie usa o toco do carvalho original e fica marcada como provisória.

### Espécies provisórias em uso hoje (trocar pelas da folha)
No manifesto, `"replaces": "<id>"` põe a árvore da folha no lugar da provisória em todos os biomas da tabela.
| Espécie (id) | Onde aparece | Imagens provisórias (saudável / danificada / toco) |
|---|---|---|
| Pinheiro (`pine_tree`) | floresta de pinheiros, floresta densa, montanhas, região fria | `assets/world/placeholder/trees/pine_*.png` (64 × 64) |
| Pinheiro nevado (`snowy_pine_tree`) | região fria, floresta de pinheiros | `snowy_pine_*.png` (64 × 64) |
| Árvore tropical (`tropical_tree`) | floresta tropical | `tropical_tree_*.png` (64 × 64) |
| Árvore seca (`dry_tree`) | região seca | `dry_tree_*.png` (64 × 72) |

Os carvalhos (`oak_tree`, variantes A e B) são a **arte original** da 0.7.1 e continuam iguais.

## 3. Rochas
As rochas novas usam **arte original** do tileset do jogo (não são provisórias), em três tamanhos:

| Rocha (id) | Tamanho | Golpes | Pedra |
|---|---|---|---|
| `small_rock` | pequena | 2 | 1 |
| `boulder` | média | 3 | 2 |
| `mossy_rock` | média, com musgo | 3 | 2 |

O depósito de pedra da 0.7.1 (`stone_deposit`, 4 golpes) também aparece nas montanhas e cavernas.
**Opcional:** rochas grandes/gigantes com arte própria (as referências tinham várias). O formato é o mesmo das árvores
(PNG com transparência). Nenhum minério novo foi criado: a regra era usar só materiais que já existem.

## 4. Cavernas
| Imagem | Uso | Situação |
|---|---|---|
| `assets/world/placeholder/caves/cave_entrance.png` (96 × 56) | entrada na superfície (boca da caverna) | provisória (montada com pedras do tileset) |
| `assets/world/placeholder/caves/cave_exit.png` (64 × 48) | saída dentro da caverna (luz que entra) | provisória |

Para trocar: substitua o PNG **no mesmo caminho** (ou mude o caminho em `scripts/world/world_link.gd`, constante
`LINK_TEXTURES`). Qualquer tamanho funciona: o ponto do chão é o **meio da borda de baixo** da imagem.

## 5. Decoração
As flores, pedrinhas e tufos espalhados pelos biomas são tiles do tileset original (sem colisão). Nada pendente.
Decoração nova (cogumelos, cristais, arbustos das referências) é opcional.

## 6. Nada mais
Não há som, música, interface ou personagem novo nesta versão.
