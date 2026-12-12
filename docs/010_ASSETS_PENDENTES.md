# 0.10.0 — Assets: o que foi integrado e o que está pendente

Regra seguida: **um asset só aparece como integrado se a imagem foi recebida e o jogo está usando.** O que foi
recebido e ficou sem uso está listado com o motivo. O que não foi enviado continua marcado como provisório.

As três imagens enviadas com o pedido da 0.10.0 estão guardadas **sem nenhuma mudança** (mesmo sha256 do arquivo
enviado), em pastas `source/` que a Godot não importa (`.gdignore`):

| Imagem enviada | Guardada em | sha256 (início) |
|---|---|---|
| 1000057173 — Destroços de Avião | `assets/world/user_aircraft/source/1000057173.png` | `05dbf27c…` |
| 1000057174 — Entradas e saídas de cavernas | `assets/world/user_caves/source/1000057174.png` | `4ff729fc…` |
| 1000057175 — Tiles de estrada em grama rosa | `assets/world/user_biomes/pink_blossom/source/1000057175.png` | `a968e286…` |

Cada folha tem uma ferramenta que recorta e gera tudo de novo a partir do original. A ferramenta também grava um
manifesto com o retângulo de origem de cada peça e onde o jogo usa a peça (ou por que não usa).

Regras comuns às três folhas:
- **Transparência binária:** alfa ≥ 128 fica opaco e o resto fica transparente. As franjas coloridas de alfa 1–2 em
  volta dos desenhos somem. A cor dos pixels que ficam não muda.
- **Sem filtro de suavização.**
- **Sem cor nova.**
- **Sem ampliação.**

## 1. Avião (folha 1000057173) — integrado

Ferramenta: `tools/world_authoring/user_aircraft.py`. Manifesto: `assets/world/user_aircraft/aircraft.json`.
Prévias: `assets/world/user_aircraft/previews/` (montagem, montagem com a colisão desenhada, todas as peças com nome).

- **70 peças** foram achadas pela transparência, sem grade fixa (componentes ligados de 8 vizinhos).
- Escala **nativa**: nada foi reduzido nem ampliado. O teste G confere que os pixels de cada peça são iguais aos da
  folha.
- **Sobras:** 0 pontinhos soltos fora de peças. A franja avermelhada que sobrou fica só no `cabo_vermelho`, que é o
  desenho do fio vermelho.
- **A ilustração completa** (canto de cima à esquerda da folha, 641 × 421 px) é **só referência** da composição.
  Ela não vai para o jogo e nada dela fica embaixo das peças.
- **66 das 70 peças estão em uso**, em `data/world/landmarks/crashed_plane.tres` (`placeholder = false`):
  - são 68 partes no total (algumas peças pequenas aparecem duas vezes);
  - 49 partes são deitadas: solo de impacto, asas no chão, chapas e pedrinhas;
  - 19 partes são de pé: fuselagem, cauda, motores, poltronas e caixas.

**Peças recebidas e sem uso (4):**

| Peça | Motivo |
|---|---|
| `fuselagem_meio_aberta` | trecho alternativo da fuselagem. Nariz, cabine aberta, traseira e cauda já dão ~30 tiles; mais um trecho passaria da clareira do local do acidente |
| `fuselagem_meio_musgo` | trecho alternativo da fuselagem (mesmo motivo) |
| `fuselagem_meio_furos` | trecho alternativo da fuselagem (mesmo motivo) |
| `deriva_solta` | a peça `cauda` já tem a deriva e os estabilizadores; duas derivas no mesmo avião ficariam erradas |

**Arte antiga do avião:** as 7 imagens provisórias da 0.9.0 (`assets/world/placeholder/landmarks/crashed_plane/`) e o
gerador delas (`tools/world_authoring/generate_crash_site_placeholder.py`) **continuam no projeto**, mas **nada as
usa**. Nenhum `.tres`, `.tscn` ou `.gd` aponta para elas. Ficaram para não apagar o que a 0.9.0 tinha. O teste G
confere que todas as partes montadas vêm de `assets/world/user_aircraft/parts/`.

## 2. Entradas e saídas das cavernas (folha 1000057174) — integradas

Ferramenta: `tools/world_authoring/user_caves.py`. Manifesto: `assets/world/user_caves/caves.json`.
Prévias com colisão, área de toque e tiles: `assets/world/user_caves/previews/`.

- A folha tem exatamente 4 desenhos, sem nenhum ponto solto.
- **Redução 1/3.** No tamanho original cada entrada teria ~22 × 16 tiles, maior que a tela inteira do jogo
  (~20 × 11 tiles). A folha é uma ilustração reamostrada, sem grade de pixel, então qualquer redução muda pixels.
  - A auditoria previa 1/2, mas com 1/2 a entrada ainda teria ~11 × 8 tiles, mais da metade da tela.
  - Com 1/3 fica com ~7,4 × 5,3 tiles. A boca tem ~40 px de largura e ~70 px de altura, contra 48 px de altura do
    personagem.
  - **Método:** cada pixel novo é **um dos 9 pixels** do bloco 3 × 3 da folha (o mais perto da média do bloco). O
    pixel fica opaco se metade ou mais do bloco for opaco. Assim não há mistura de cores nem filtro.
  - O teste H confere isso em todos os pixels das 4 imagens.

**As 4 imagens estão em uso:**

| Imagem | Tamanho no jogo | Onde |
|---|---|---|
| `rocha_escura` | 237 × 169 | entrada da Caverna da Montanha (montanhas, cordilheira leste) e das Cavernas Profundas (montanhas do norte) |
| `rocha_iluminada` | 237 × 169 | saída de dentro da Caverna da Montanha e das Cavernas Profundas |
| `raizes_escura` | 235 × 161 | entrada da Gruta do Bosque (floresta densa) |
| `raizes_iluminada` | 235 × 161 | saída de dentro da Gruta do Bosque |

A terceira caverna (Cavernas Profundas) fica nas montanhas do norte. Por isso usa a arte de **rocha**; nenhum estilo
novo foi inventado.

**Arte provisória das passagens:** `assets/world/placeholder/caves/cave_entrance.png` e `cave_exit.png` continuam no
projeto só como reserva. O jogo só usa essas imagens se um marcador de passagem não tiver aparência
(`link_visual`), e hoje nenhum fica sem.

## 3. Bosque das Cerejeiras (folha 1000057175) — integrado

Ferramenta: `tools/world_authoring/user_pink_blossom.py`. Manifesto:
`assets/world/user_biomes/pink_blossom/pink_blossom.json`. Prévias em `assets/world/user_biomes/pink_blossom/previews/`.

- 38 peças achadas pela transparência.
- Redução **1/2 pelo medoide**: cada pixel novo é um dos 4 pixels do bloco 2 × 2 da folha; nenhuma cor nova e sem
  suavização.

**Em uso:**

| Peças | O que virou |
|---|---|
| `grama_a`, `grama_b` | tiles cheios do terreno `pink_grass` (6 tiles diferentes, sorteados com pesos) |
| `reta_h_a`, `cruz_a`, `cruz_b`, `tufos_cantos` | tiles cheios do terreno `pink_dirt_path` (estrada de terra rosa, 5 variações) |
| `curva_no_tufo`, `reta_h_b`, `curva_ne_tufo`, `reta_v_a`, `curva_se_tufo`, `reta_v_b`, `cruz_a`, `curva_larga`, `canto_no_reto`, `moldura_b` | as 14 bordas (máscaras 1–14) da grama rosa sobre a estrada |
| `arvore_rosa_grande` | espécie `arvore_rosa_grande` (gigante, vida 8, 8 madeiras) |
| `arvore_rosa_pequena` | espécie `arvore_rosa_pequena` (pequena, vida 2, 2 madeiras) |
| `rocha_rosa_dupla`, `rocha_rosa_florida` | pedras mineráveis (vida 4, 2 pedras) |
| `arbusto_rosa`, `tufo_a/b/c`, `flores_caule`, `flores_maco`, `pedrinha_a/b/c` | decoração do bioma, no atlas `decor/pink_decor.png` (sem colisão, sem nó) |

**Peças recebidas e sem uso (10):** `canto_no`, `borda_o_tufos`, `curva_no_larga`, `reta_h_c`, `reta_h_d`,
`curva_so_larga`, `curva_se_larga`, `t_baixo_a`, `t_baixo_b` e `moldura_a`.

O motivo é o autotile do terreno: ele precisa de **uma** borda para cada uma das 14 máscaras, e essas peças são
outras versões das mesmas bordas:
- retas e curvas a mais;
- os entroncamentos em T, que o autotile monta sozinho juntando as bordas das máscaras.

Usar mais de uma peça para a mesma máscara pediria variações de borda, que o pintor de terreno da 0.9.0 não tem. Elas
ficam na folha original e podem entrar depois.

## 4. Pendente ou provisório

| O quê | Situação | O que falta |
|---|---|---|
| **Água dourada** (`golden_deep_water`, `golden_shallow_water`) | **provisória** (`full_placeholder = true`, `edge_placeholder = true`): cópia das imagens da água azul da 0.8.0 com a paleta trocada para dourado (`tools/world_authoring/golden_water.py`). Os arquivos da água azul não mudaram | arte de água dourada: tile de 32 × 32, 4 quadros, as 14 bordas, no mesmo formato da água azul (`docs/080_ASSETS_PENDENTES.md`, seção 1) |
| **Árvores rosa: dano e queda** | a folha tem **um desenho** de cada árvore rosa. O estado "com corte" usa o mesmo desenho da árvore inteira, e a queda é a da 0.8.0 (a imagem inteira gira) | desenhos "com corte", "sem folhas" e "caindo" de cada árvore rosa |
| **Toco das árvores rosa** | a pequena usa a base do próprio tronco, recortada do desenho dela. A grande usa o toco de uma espécie da 0.9.0 (folha de 16 espécies), que é do mesmo estilo | toco próprio de cada árvore rosa |
| **Pedras rosa: estágios** | um desenho de cada pedra. O dano não muda o desenho, e as pedrinhas rosa da decoração são o estado esgotado | desenhos menores (estágios da quebra), como as pedras da 0.9.0 |
| **Pedras grandes musgosas** | 7 variantes `_grande` de famílias musgosas ou arredondadas não nascem mais: a regra nova é "pedra grande só em ambiente rochoso" e essas famílias não têm bioma rochoso. Um registro salvo delas ainda volta (o registro manda) | nada (é regra de habitat, não falta de arte) |
| **4 árvores provisórias da 0.8.0** (`pine`, `snowy_pine`, `tropical_tree`, `dry_tree`) | continuam, como na 0.9.0 | arte delas, se quiser trocar |
| **Terrenos da 0.8.0** | continuam como na 0.9.0. Só os terrenos rosa são arte sua | os terrenos que você disse que vai enviar |
