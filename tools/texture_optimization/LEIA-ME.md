# Compactação das folhas do personagem em atlas (0.10.3)

Ferramenta que gera os atlas do personagem (player01) a partir das folhas originais **sem mudar nenhum pixel do
desenho**. Pasta com `.gdignore`: o Godot não importa nem exporta nada daqui.

| Arquivo | O que é |
|---|---|
| `otimizar_atlas.py` | gera os atlas e os SpriteFrames do jogo (`gerar`) e confere tudo pixel a pixel (`verificar`) |
| `player01.json` | configuração do player01: fontes, grupos, páginas, recorte, alinhamento, borda, compensação |
| `medir_memoria.gd` | mede a memória de verdade (textura, vídeo, RAM) no jogo rodando, nos cenários da 0.10.3 |

As fontes (folhas da 0.10.2, sem nenhuma mudança) ficam em `tools/texture_sources/player01_original/`, também com
`.gdignore`. Veja o `LEIA-ME.md` de lá.

## Como usar (na raiz do projeto)

```
python3 -I tools/texture_optimization/otimizar_atlas.py gerar     tools/texture_optimization/player01.json
python3 -I tools/texture_optimization/otimizar_atlas.py verificar tools/texture_optimization/player01.json
godot --headless --path . --import
GODOT=godot tests/run_world_tests.sh
```

- `gerar` reescreve as 5 páginas PNG, os 8 SpriteFrames do jogo e o manifesto
  `tools/texture_sources/player01_original/geracao/atlas_manifest.json`.
- `verificar` relê tudo do disco e grava `.../geracao/verificacao.json`. Termina com código 1 se houver qualquer
  diferença ou problema.
- A ferramenta é **determinística**: as mesmas fontes dão os mesmos arquivos, byte a byte. Rodar `gerar` de novo sem
  mudar as fontes não muda nada no git.
- Precisa de Python 3 com `numpy` e `Pillow`.

## O que `gerar` faz

1. Lê os 8 SpriteFrames **de origem**, que são cópias exatas dos da 0.10.2 guardadas junto das folhas. Lê também as
   41 folhas PNG originais (RGBA, quadro 176 × 152).
2. **Recorta** cada quadro no menor retângulo que contém todos os pixels que não são (0, 0, 0, 0): contorno, sombra,
   alfa 253/254 da natação, pixel solto. Depois:
   - acrescenta **1 pixel transparente em volta** (`borda_transparente`), dentro da célula;
   - estende o retângulo até **coordenadas pares** (`alinhamento_recorte`).

   Os dois motivos estão abaixo. Nada é descartado, redimensionado ou recolorido.
3. Quadros com o **mesmo conteúdo recortado** (mesmo tamanho e mesmos bytes RGBA, no mesmo grupo) dividem a mesma
   região do atlas. Cada quadro continua com o seu próprio AtlasTexture.
4. **Empacota** cada grupo numa página. Os grupos são corpo terrestre, corpo aquático, armaduras, armas e ferramentas.
   - Algoritmo: MaxRects, melhor lado curto, 4 ordens de entrada, larguras de 512, 1024 e 2048, no máximo
     2048 × 2048. Fica a tentativa de menor área.
   - Há 4 pixels vazios entre regiões, então uma região nunca encosta em outra.
   - Todas as tentativas ficam registradas no manifesto.
5. Grava as páginas em **PNG RGBA sem perdas**. Reescreve os SpriteFrames do jogo: cada quadro vira um AtlasTexture
   com estes campos:
   - `region` é o retângulo na página, com a compensação descrita abaixo;
   - `margin` é (deslocamento do recorte, 176 − largura, 152 − altura). O quadro continua com 176 × 152 e o desenho
     cai no mesmo lugar, com os pés em (88, 128);
   - a parte `[resource]` (nomes das animações, ordem dos quadros, duração, FPS e repetição) é copiada **byte a
     byte** da origem.
6. Grava o **manifesto JSON** com o seguinte:
   - versão da ferramenta e configuração;
   - fontes, com SHA-256, tamanho e parâmetros de importação da 0.10.2;
   - páginas e SpriteFrames;
   - cada quadro: célula na folha original, recorte, página, região, compensação, margem, histograma de alfa,
     animação, direção, índice, FPS, repetição, duração, conteúdo SHA-256, tamanho original e origem dos pés.

## As três regras que deixam a tela idêntica à da 0.10.2

O personagem é desenhado em **escala 0,5** e o projeto liga `2d/snap/snap_2d_vertices_to_pixel`. O shader 2D da Godot
4.3 (`drivers/gles3/shaders/canvas.glsl`) faz então duas coisas em todo retângulo:

- arredonda os cantos para **pixels inteiros do mundo** (`vertex = floor(vertex + 0.5)`);
- soma **1e-5 à coordenada de textura normalizada** (`uv += 1e-5`).

Cada regra foi achada comparando a tela do jogo com a 0.10.2 (fase `atlas_optimization_f`). Sem ela a comparação
falhava.

1. **Alinhamento 2** (`alinhamento_recorte`). Com escala 0,5, 2 pixels da folha = 1 pixel do mundo. Um recorte que
   começa ou termina em coordenada ímpar teria o canto em meio pixel. O arredondamento o empurraria 1 pixel da tela e
   o desenho sairia deslocado ou esticado. Medido antes da regra: 1.357 de 2.291 pixels diferentes no personagem
   parado.
2. **Compensação do 1e-5** (`compensar_vies_uv`). Em pixels da textura, o 1e-5 vale 1e-5 × tamanho da textura:
   0,00608 px numa folha de altura 608 e 0,01622 px numa página de altura 1622. Quando a câmera para em fração de
   pixel, o ponto lido pode cair a menos de 0,02 px da borda entre dois pixels da textura. Essa diferença então decide
   qual dos dois é lido, e o personagem inteiro sairia 1 pixel deslocado.
   - A origem de cada região leva `1e-5 × (tamanho da folha original − tamanho da página)` pixels, arredondado para
     múltiplos de 1/4096. Assim cabe exato no float de 32 bits do `Rect2`, e o ponto lido fica o da folha original.
   - É sempre menos de 0,02 px. Os pixels da região continuam os da região inteira (arredondada).
   - Medido antes: saindo da água, 1.077 pixels diferentes; numa varredura de 256 posições de câmera, 32 com diferença.
3. **Borda transparente de 1 pixel** (`borda_transparente`). Pelo mesmo 1e-5, um pixel da tela a menos de 0,02 px
   **fora** do retângulo desenhado lê a primeira linha ou coluna dele. Com o quadro inteiro da 0.10.2 esse pixel era
   desenhado; com o recorte, não seria. Com a borda, ele lê transparente nas duas versões. Medido antes da regra (já
   com as regras 1 e 2): 2 pixels diferentes no personagem parado, com o ponto lido a 0,004 px da borda. Com a regra,
   0.

**O que continua podendo diferir:** só o **empate numérico**. Se a 0.10.2 lê a textura a menos de ~0,0002 px da borda
entre dois pixels, quem decide é o arredondamento do float de 32 bits da placa de vídeo. Nenhum atlas reproduz essa
conta. Está medido e explicado em `docs/0103_RELATORIO_OTIMIZACAO.md`.

## O que `verificar` confere

- As fontes e as páginas têm o SHA-256 do manifesto.
- Para cada um dos 1012 quadros, o quadro 176 × 152 é refeito a partir da página e comparado com a folha original em
  R, G, B e A.
- A comparação se repete depois do que o importador do Godot faz (`fix_alpha_border`), nas duas versões.
- A margem completa 176 × 152, o recorte está alinhado e a compensação é a esperada.
- As regiões ficam dentro da página, sem sobreposição e com o espaçamento vazio. Nada fica desenhado fora delas.
- A parte `[resource]` de cada SpriteFrames do jogo é idêntica à da origem.

Os testes do jogo (`tests/world_tests_atlas.gd`, fases `atlas_optimization`, `atlas_optimization_f` e
`atlas_optimization_g`) conferem o mesmo de dentro do motor, mais a tela renderizada e os saves.

## Animações novas no futuro (Oficina de personagens)

Os scripts de `tools/oficina_export/` já gravam as folhas e os SpriteFrames de **origem** em
`tools/texture_sources/player01_original/`. Para uma animação nova:

1. exporte pela oficina (`tools/oficina_export/LEIA-ME.md`);
2. rode `gerar` e `verificar`;
3. importe;
4. rode os testes.

Não ponha folhas novas direto em `assets/`: o runtime só tem os atlas.
