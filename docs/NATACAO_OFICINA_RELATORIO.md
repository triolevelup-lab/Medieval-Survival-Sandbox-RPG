# 0.10.2: natação com animações próprias (Oficina de personagens). Relatório

Atualização **incremental** sobre a 0.10.1, versão `0.10.2` em `config/version`. O nome do projeto, a pasta do save,
o mapa, os terrenos, os biomas, os chunks, os rios, os lagos, o avião, as cavernas, as árvores, as pedras, o
inventário, o crafting, a construção, o combate, os slimes, o XP, o save, as coordenadas e os IDs continuam iguais.
A máquina de estados da natação (NORMAL, ENTERING_WATER, SWIMMING, EXITING_WATER) é a mesma da 0.10.1. Não há
controlador novo, e a colisão não mudou. **Mudou só o que é desenhado** na água.

Os 20 itens pedidos:

## 1. Como a oficina foi usada

Como **ferramenta real**, sem redesenhar nada à mão:

- O HTML recebido (`Oficina_de_personagens_1.html`, sha256 `1ec59bf6…7d7c`) e o Markdown (sha256 `aded1bea…4376`)
  foram **preservados** como vieram. Não estão no repositório.
- Uma **cópia de trabalho** recebe uma linha no fim do script. Ela expõe o motor da oficina, que fica dentro de um
  bloco `'use strict'` e por isso não é alcançável de fora (`tools/oficina_export/fazer_copia_de_trabalho.py`).
  Nada da oficina foi mudado.
- Um script Node/Playwright abre a cópia num Chromium sem janela e chama o renderizador da própria oficina
  (`CharacterRenderer2`) com os parâmetros do player01 (`tools/oficina_export/`).
- O código-fonte foi lido para entender e usar o motor: `frameSpec`, o modo de água `clip`, `waterLevel`,
  `SpriteSheetBuilder`, as camadas, `DIRS` e `dirMode`.
- Saem só as **3 animações escolhidas**, nas **4 direções**, para o corpo e as 2 armaduras do jogo. O manifesto usa
  as chaves do pacote da oficina: `quadro`, `origem_dos_pes`, `animacoes` (`linha`, `quadros`, `fps`, `repete`, `y`).
- A exportação é **determinística**: rodando de novo, as folhas de entrada e saída saíram byte a byte iguais.

Não há HTML nem JavaScript no jogo. A pasta `tools/oficina_export/` tem `.gdignore`. Passo a passo em
`tools/oficina_export/LEIA-ME.md`.

## 2. Modelo

- **Modelo 01 da oficina** ("Adulto equilibrado") com os parâmetros do player01: 18 anos, masculino, 1,75 m, cabeça 100 %.
- O tronco foi afinado (ombros 1,04, cintura 0,86, quadril 0,9, barriga 0,8), porque o motor v2 desenha o tronco
  mais largo que as folhas originais do player01 com os mesmos números. Entre 8 variantes comparadas com o
  `idle_down` de terra, esta teve a silhueta mais parecida (sobreposição 0,879).
- O **modelo 12** ("Homem atlético") serviu **só de comparação**, como pedido.

## 3. Aparência

O player01 continua reconhecível:

- cabelo castanho-escuro `#4b3527`, olhos verdes, pele média;
- camiseta cinza-clara de manga curta (`#cdd0d6`), calça azul-escura (`#46629a`), tênis claros;
- a jaqueta bege amarrada na cintura virou uma **faixa bege** (`#d2b17d`), porque a oficina não tem jaqueta amarrada;
- o penteado é o `short`, o mais próximo do cabelo bagunçado, já que a oficina não tem um penteado "bagunçado";
- cabeça, roupa e paleta não foram trocadas.

Comparação lado a lado com a 0.10.1: `docs/natacao_oficina_capturas/06_comparacao_0101.png`.

## 4. Animações escolhidas (as únicas integradas)

| Oficina | No jogo | Estado |
|---|---|---|
| ✅ `swim_crawl` | `swim_down`, `swim_up`, `swim_left`, `swim_right` | SWIMMING com movimento |
| ✅ `swim_tread` | `swim_idle_down/up/left/right` | SWIMMING parado (boiar) |
| ✅ `swim_wade_deep` | `swim_wade_down/up/left/right` | ENTERING_WATER e EXITING_WATER |

São **3 das 25 animações de nado** da oficina (e 3 das 276 no total). As outras **não** foram integradas:

| Oficina | Situação |
|---|---|
| `swim_sprint` | guardada para o futuro (combina com o crawl para "nadar correndo"); não exportada |
| `swim_dog`, `swim_breast` | examinadas e recusadas (motivos no item 5) |
| `swim_float_front`, `swim_float_back` | examinadas e recusadas |
| `swim_wade`, `swim_surface`, `swim_exit` | examinadas e recusadas |
| as outras de nado e as outras 251 da oficina | não usadas |

## 5. Por que essas

Escolhidas **olhando os quadros** renderizados pela oficina sobre água azul e dourada:

- **Nado principal:**
  - `swim_crawl` escolhido: lê bem nas laterais, os braços alternam também para cima e para baixo, e a cabeça fica
    fora d'água em todos os quadros (pior quadro: 23 de 49 pixels secos em volta do centro da cabeça). Combina com
    `swim_sprint` no futuro.
  - `swim_dog` recusado: de frente só aparecem a cabeça e as mãos.
  - `swim_breast` recusado: de frente, as pernas da pernada de rã ficam acima da água.
- **Parado:**
  - `swim_tread` escolhido: de pé na água, cabeça e ombros fora (pior quadro 47 de 49 secos).
  - `swim_float_front` recusado: rosto para baixo.
  - `swim_float_back` recusado: deitado de costas, a cabeça some na vista de cima.
- **Entrada e saída:**
  - `swim_wade_deep` escolhido: andando com a água no peito; a água sobe aos poucos pela linha gradual do shader,
    sem mergulho. A duração de 0,4 s foi mantida, porque a animação acompanha a caminhada e não precisou de ajuste.
  - `swim_wade` recusado: água rasa, é a mesma caminhada.
  - `swim_surface` recusado: é a subida depois de um mergulho, e não há mergulho no jogo.
  - `swim_exit` recusado: é a escalada da borda de uma piscina, parada no lugar, com 1,25 s e subindo 0,62 da
    altura. Não serve para sair andando pela margem.

## 6. Quadros

Braçada 10, boiar 10, entrar e sair 8.

## 7. FPS

Os da oficina, sem mudança: braçada **10**, boiar **7**, entrar e sair **5**.

- O `speed_scale` é sempre 1. A "braçada lenta" da 0.10.1 (caminhada a 0,6) acabou.
- Todas repetem em ciclo: a braçada e o boiar porque são ciclos; a de entrar e sair porque dura enquanto o
  jogador anda na transição.
- Nenhuma animação de "uma vez só" foi posta em ciclo.

## 8. Direções

4 direções: down = S, up = N, left = **W desenhada** (o "Ajuste manual" da oficina, sem espelho), right = E. Não há 8
direções. O teste confere que a esquerda não é a direita espelhada: 65 % dos pixels diferem.

## 9. Dimensões

- **Quadro:** 176 × 152, o mesmo das folhas de terra, na mesma escala (57,23 px/m).
- **Folhas:** 1760 × 608 (10 quadros × 4 direções) para braçada e boiar; 1408 × 608 para entrar e sair.
- São 9 folhas PNG RGBA, importadas sem perdas e sem filtro (nearest), como as de terra.
- Nada foi redimensionado e não há suavização.

## 10. Origem dos pés

- **Âncora (88, 128), a mesma de terra.** No jogo: Sprite em (0, −14), escala 0,5, offset (0, −20). Nada disso
  mudou, então em terra nada se mexe.
- Na braçada e no boiar as pernas ficam penduradas embaixo d'água e passariam da borda de baixo do quadro (medido
  até y 156 e 161). Por isso o corpo é desenhado **12 px mais alto** nessas duas folhas: o manifesto registra
  `corpo_subido_px` = 12, e **nenhum quadro encosta na borda** (testado em todos os quadros das 9 folhas).
- O corpo desce até o plano da água da oficina cair no ponto de apoio: braçada 40, boiar 54, entrar e sair 58 pixels
  locais (2 locais = 1 pixel do mundo). É sempre em degraus inteiros, sem tremer.
- A cabeça nunca é cortada.

## 11. Camadas

O jogo é paper-doll: corpo + armadura + arma + ferramenta, cada um numa camada que segue o corpo quadro a quadro.

| Camada | Natação |
|---|---|
| Corpo (corpo, cabelo, roupa) | 3 folhas |
| Túnica Acolchoada | 3 folhas, a armadura da oficina com a paleta da túnica (a mesma `A_ARMOR` da oficina) |
| Peitoral de Madeira | 3 folhas, a mesma forma com a paleta do peitoral (aproximação: o peitoral de tábuas não existe na oficina) |
| Arma, ferramenta | sem folha de natação: a camada **some na água** (mãos livres) e volta em terra |

**Com armadura equipada, ela aparece na água e faz as mesmas animações** (braçada, boiar, entrar e sair), no mesmo
quadro do corpo e com a parte submersa tingida junto. Isso foi testado e visto nas capturas
(`04_com_armadura.png`). Os ajustes de posição de terra dos itens não foram tocados.

## 12. Arquivos criados

- `assets/characters/player01/animations/swim/`:
  - as 9 folhas PNG (+ `.import`): corpo na raiz, armaduras em `armor/` e `wooden_chestplate/`;
  - `metadata/swim_metadata.json`;
  - `previews/` (4 prévias, com `.gdignore`).
- `tools/oficina_export/` (com `.gdignore`):
  - `LEIA-ME.md`;
  - `fazer_copia_de_trabalho.py`, `oficina_lib.js`, `exportar_natacao.js`;
  - `montar_folhas.py`, `adicionar_spriteframes.py`, `fazer_previas.py`.
- `tools/world_authoring/`:
  - `capture_swim_oficina.gd`;
  - `montar_capturas_natacao.py`;
  - `check_swim_shader_render.gd`.
- `tests/world_tests_swim.gd`, com as fases `swimanim` e `compat0101`.
- `tests/fixtures/save_0101/`: save real da 0.10.1, gravado nadando, com o seu `LEIA-ME.txt`.
- Documentos:
  - `docs/NATACAO_OFICINA_RELATORIO.md` (este);
  - `docs/REFERENCIA_OFICINA_DE_PERSONAGENS.md`;
  - `docs/natacao_oficina_capturas/` (6 folhas + `LEIA-ME.md`);
  - `CHANGELOG_0102.md`.

## 13. Arquivos modificados

- `scripts/player.gd` (item 14).
- `assets/shaders/player_swim.gdshader` (item 15).
- Os SpriteFrames `player01_base_frames.tres`, `player01_armor_frames.tres` e
  `player01_wooden_chestplate_frames.tres`: 12 animações **acrescentadas** em cada um. As 28 de terra ficaram byte a
  byte iguais; só a linha do cabeçalho (`load_steps`) mudou.
- `tests/world_tests_0101.gd`: as 15 checagens que esperavam a caminhada na água agora esperam as animações novas,
  com a mesma intenção. Nenhuma foi apagada.
- `tests/run_world_tests.sh`: as fases novas.
- `project.godot`: só `config/version` = `"0.10.2"`.
- `README.md` e `CHANGELOG.md`.

## 14. Mudanças no `player.gd`

- **Constantes novas:**
  - nomes das animações: `swim_`, `swim_idle_`, `swim_wade_`;
  - afundamento por folha: 40, 54, 58;
  - linha da água: só na entrada e saída, de 60 a 32; desligada (1000) nadando.
- **Constantes que saíram:** `SWIM_SINK_LOCAL` e `SWIM_STROKE_SPEED_SCALE`.
- **`_update_animation`:** em NORMAL é igual. Fora de NORMAL toca `swim_wade_` (entrar ou sair), `swim_` (nadando
  com movimento) ou `swim_idle_` (nadando parado). O `speed_scale` é sempre 1.
- **`_play_swim` (nova):** trocar só a direção dentro do mesmo grupo mantém o quadro e o progresso, então a braçada
  não recomeça. Trocar de grupo começa do quadro 0. Nada reinicia a cada quadro.
- **`_apply_swim_shape` (nova):** afundamento e linha da água por estado e folha. Só roda nas trocas.
- **O que não mudou:**
  - a máquina de estados, a profundidade pelos pés (`_probe_feet`) e as durações (0,4 s);
  - `swim_speed_factor = 0.75` (66 px/s nas 4 direções, medido) e a velocidade em terra;
  - a colisão (jogador camada 2 / máscara 5) e as ações bloqueadas na água (atacar, coletar, construir);
  - nada novo no save.

## 15. Integração com o shader

A água continua no `assets/shaders/player_swim.gdshader`. As folhas trazem o **corpo limpo**: sem água, sem linha,
sem espuma, sem tinta. Só o **alfa** carrega onde a oficina calculou a água:

- 255 = acima;
- 254 = abaixo da superfície;
- 253 = linha de contato.

A marca vem da oficina: o mesmo quadro é renderizado no modo de água `clip` (plano da água em 3D com z-buffer) e
comparado com o quadro limpo.

O que o shader faz com ela:

- Na água (`submerge` > 0), pinta os pixels 254 com a cor da água do tile e 25 % de opacidade, e os pixels 253 com
  espuma.
- A cor vem de `world.water_tint_at`: azul `#1d4f91` no lago e dourada `#b8860b` no rio.
- Em terra (`submerge` = 0) nada muda. As folhas de terra só têm alfa 0 ou 255 (testado em todas).
- **Uma linha d'água só:**
  - nadando e boiando, a linha horizontal fica desligada e vale a marca;
  - na entrada e na saída (folhas sem marca), vale a linha horizontal gradual.
  - Nunca as duas ao mesmo tempo.

O shader lê a marca do `COLOR`, que já traz a textura, dividindo pelo alfa do `modulate`. A primeira versão fazia uma
segunda leitura da textura e custava cerca de 2 ms por quadro na renderização por software (item 17).
`tools/world_authoring/check_swim_shader_render.gd` confere, **renderizando**, que cada pixel sai certo: 27 casos
(3 folhas × 3 quadros × água, água com `modulate` em alfa 0,5 e terra), **0 pixels diferentes**.

## 16. Resultados dos testes

Godot 4.3, Linux, sem janela, usando a pasta de teste (`user://test_sandbox/`):

- **Suíte completa (`tests/run_world_tests.sh`): 33 fases, 854 verificações, 0 falhas.** Antes eram 30 fases e 759
  verificações. Somam-se `swimanim` (85), `compat0101` (7) e a `swim0101_b` da 0.10.1, repetida no save real da
  0.10.1 (3).
- **Validador do mundo:** 0 problemas.
- **Fase `swimanim`** (A a G):
  - **A, exportação:**
    - PNG, nomes, quadro 176 × 152, origem (88, 128), corpo subido 12 px;
    - só alfa 0, 253, 254 e 255, mais de 60 % vazio, nenhum quadro na borda;
    - marca em todos os quadros do corpo;
    - sha256 igual ao do manifesto;
    - os 3 SpriteFrames com 28 + 12 animações, quadros, FPS, repetição e regiões certos;
    - armas e ferramentas sem natação;
    - afundamento do `player.gd` igual ao do manifesto;
    - esquerda desenhada;
    - folhas de terra sem marca.
  - **B, animação:** braçada própria nas 4 direções, os 10 quadros em ordem e voltando ao 0 (nada de `walk_`). Ao
    soltar, para na hora: boiar próprio, sem deriva (0,000 px). O boiar toca a 7 por segundo. Retomar volta à
    braçada. Trocar de direção mantém o quadro (3 → 3). Entrada e saída usam `swim_wade_` com a água subindo e
    descendo.
  - **C, visual:**
    - cabeça fora d'água em todos os quadros: menor 23 de 49 pixels secos nadando e 49 de 49 boiando;
    - corpo visível e opaco;
    - linha desligada nadando (uma linha só);
    - shader ativo e herdado pelas camadas;
    - âncora igual à de terra.
  - **D, controles:** entrar e sair pelos 4 lados (norte, sul, oeste, leste); **teclado** (tecla D de verdade) e
    **joystick virtual** (toque e arrasto no círculo do HUD); soltar sem deriva.
  - **E, águas:**
    - lago azul fundo e rio dourado fundo, cada um com a sua cor;
    - água rasa azul e dourada (profundidade 1) não ativa a natação.
  - **F, equipamentos:**
    - sem armadura, a camada fica escondida;
    - Túnica Acolchoada e Peitoral de Madeira aparecem **nadando e boiando**, no mesmo quadro do corpo, com a folha
      de natação delas, alinhadas e com a marca;
    - espada e picareta somem na água e voltam em terra.
  - **G, regressão:**
    - sem atacar, coletar ou construir na água;
    - colisão igual, e o slime não entra na água;
    - velocidade de natação 66 px/s nas 4 direções;
    - em terra, a caminhada de sempre.
- **Fase `compat0101`** (H, persistência): o save **real** da 0.10.1 (gravado nadando, `tests/fixtures/save_0101`)
  abre sem migração, no mesmo lugar, já nadando com o boiar novo. Gravado de novo, continua versão 4, com as mesmas
  chaves e **nada** de natação ou animação no save. Depois, a própria conferência da 0.10.1 (`swim0101_b`) passa no
  mesmo save.
- **Os testes antigos** continuam todos. A `swim0101` da 0.10.1 passa com 80 de 80.
- **Capturas** (item 17 do pedido, as 15 cenas): `docs/natacao_oficina_capturas/`, 50 fotos do jogo rodando, todas
  no estado esperado.

## 17. Desempenho

O mesmo computador Linux, **renderização por software** (llvmpipe, `xvfb-run`), `benchmark_render.gd`, 8 s por
cena. Rodadas alternadas: 4 da 0.10.1 (uma cópia do commit `fb652a3`) e 2 da versão nova com o shader final. Média
do tempo por quadro, em ms:

| Cena | 0.10.1 | 0.10.2 |
|---|---|---|
| início (parado) | 18,33 | 17,92 |
| lago azul (parado) | 17,46 | 16,49 |
| rio dourado (parado) | 16,73 | 14,71 |
| margens floridas | 18,74 | 17,23 |
| andando junto ao rio | 17,22 | 16,44 |
| nadando no lago | 14,38 | 13,71 |
| parado na água | 13,54 | 13,34 |

As médias da versão nova ficaram dentro da faixa da 0.10.1. A própria 0.10.1 variou de 12,6 a 16,2 ms "nadando"
entre rodadas. Pelos números, **não há custo de tempo perceptível**.

- **Nós e chamadas de desenho:** idênticos (1082 nós e 61 desenhos nadando). Nenhum Sprite2D a mais e nenhuma
  textura gerada ou recarregada durante o jogo.
- **Memória de vídeo:** **+45,7 MB** (172,8 → 218,5 MB). As 9 folhas novas somam 34,3 MiB descomprimidas, mais o
  que o driver reserva. As folhas de terra do player01 somam 69 MiB. É o custo real desta versão, e é o ponto a
  vigiar no Android.
- **Memória estática:** +0,5 MB.
- **Abertura até a área pronta:** igual (≈1,7 s).

**Isto é Linux com renderização por software. Não vale como número de Android** (item 19).

## 18. Pendências e limites conhecidos

- **Peitoral de Madeira na água:** a forma é a da armadura da oficina, com a paleta do peitoral; não são as tábuas
  da folha de terra da 0.6.0. Uma folha de natação desenhada para ele seria a melhoria.
- **Penteado e jaqueta:** são aproximações (`short` e faixa bege), porque a oficina não tem os originais.
- **Espuma no braço:** no boiar, onde um antebraço rema rente à superfície, a linha de contato que a oficina calcula
  cobre o antebraço e ele aparece como um traço claro. É fiel ao modelo 3D da oficina e não foi retocado.
- **Entrar e sair:** usam os braços erguidos da `swim_wade_deep` (andar com a água no peito).
- **Memória de vídeo:** +45,7 MB (item 17). No futuro, dá para reduzir carregando as folhas de armadura só quando a
  armadura estiver equipada ou juntando as folhas num atlas.
- **Não testado:** num aparelho Android, na exportação para Android e no editor (item 19).
- **Voltar para a 0.10.1** depois de jogar a 0.10.2 não foi testado. Não deve haver problema, porque o save não
  mudou, mas não foi conferido.

## 19. Android: situação real

| Tipo de teste | Feito? |
|---|---|
| Testes automáticos sem janela (Godot 4.3, Linux) | **sim**: 33 fases, 854 verificações, 0 falhas |
| Jogo com tela (Linux, OpenGL por software, xvfb): capturas, medições e checagem do shader | **sim** |
| Aberto no editor da Godot | **não** |
| Exportado para Android (APK) | **não** |
| Testado num aparelho físico | **não** |

O renderizador usado no PC é o OpenGL (`opengl3`), o mesmo da compatibilidade móvel. O shader só usa operações
simples, sem leitura extra de textura. Mesmo assim, **nada disso substitui o aparelho**.

Roteiro sugerido no celular:

1. Entrar no lago azul pelas 4 margens e sair.
2. Nadar nas 4 direções pelo joystick; soltar e ver o boiar parado, sem deriva.
3. Nadar no rio dourado e ver a cor dourada embaixo.
4. Equipar a túnica, entrar na água e ver a armadura junto. Repetir com o peitoral de madeira.
5. Equipar a espada e ver que ela some na água e volta em terra.
6. Observar o FPS e a memória com o jogo aberto por alguns minutos.

## 20. Futuro da oficina

Documentado em `docs/REFERENCIA_OFICINA_DE_PERSONAGENS.md`: endereço, para que serve, estrutura da exportação,
possibilidades e limites. Possibilidades:

- `swim_sprint`;
- outras animações do player01 pelo mesmo exportador;
- NPCs a partir dos 22 modelos;
- variações de roupa e novas armaduras na água.

**Nada disso foi integrado.** Não há tela de criação ou personalização, nem os 22 modelos, nem cores livres, nem as
276 animações, nem editor de esqueleto, nem HTML/JS no jogo, nem cópia do código da oficina.
