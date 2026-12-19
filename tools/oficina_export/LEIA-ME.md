# Exportador da natação do player01 (Oficina de personagens)

Ferramenta de desenvolvimento, **fora do jogo**: a pasta tem `.gdignore`, então o Godot não importa nada daqui e
nenhum HTML/JavaScript entra no jogo exportado. O jogo só usa o resultado: PNG + manifesto JSON + SpriteFrames.

**0.10.3:** as folhas que saem daqui são as FONTES e ficam fora do runtime, em
`tools/texture_sources/player01_original/assets/characters/player01/animations/swim/` (pasta com `.gdignore`, mesmo
caminho relativo da 0.10.2), junto com cópias dos SpriteFrames de origem. O jogo desenha pelos atlas recortados que
`tools/texture_optimization/otimizar_atlas.py` gera a partir delas (ver `tools/texture_optimization/LEIA-ME.md`).

## De onde vêm os pixels

Da própria **Oficina de personagens** (artefato `82f346e6-d262-4791-9706-fc41dcaf1799`, versão com 22 modelos e
276 animações, das quais 25 de natação). O renderizador da oficina (`CharacterRenderer2`) desenha os quadros. Aqui
nada é redesenhado: só se escolhem parâmetros, animações e direções e se monta a folha no formato do jogo.

- **Original preservado.** O HTML recebido (sha256 `1ec59bf6…7d7c`) e o Markdown (sha256 `aded1bea…4376`) não são
  alterados e não estão no repositório.
- **Oficina 2 (19/12/2026).** A equipe usa agora a `Oficina_de_personagens_2.html` (sha256 `0b55c02f…0e14`; ver
  `docs/REFERENCIA_OFICINA_DE_PERSONAGENS.md`), que também não está no repositório.
  - Os passos abaixo funcionam com ela sem nenhuma mudança.
  - Com a configuração do player01, a natação sai idêntica byte a byte à da Oficina 1 e às fontes do repositório.
    As 276 animações nas 8 direções também saem iguais.
  - Um personagem novo, com o "visual novo" ou com peças novas, é outra arte. Trocar o player01 por ele segue a
    pendência 19 de `equipe/PENDENCIAS.md`: aprovação, aviso antes e commit separado.
- **Cópia de trabalho.** `fazer_copia_de_trabalho.py` copia o HTML e acrescenta **uma linha** no fim do bloco de
  script. Ela expõe o motor em `window.__oficina` (o script da oficina fica dentro de um bloco `{ 'use strict'; … }`
  e, sem essa linha, o renderizador não é alcançável de fora). Nenhuma função, modelo ou animação é mudada.

## Passo a passo

Requer Node com Playwright (Chromium) e Python 3 com Pillow.

```
python3 -I fazer_copia_de_trabalho.py <Oficina_de_personagens.html> <pasta_temporaria>/oficina_trabalho.html
node exportar_natacao.js <pasta_temporaria>/oficina_trabalho.html <pasta_temporaria>/crua
python3 -I montar_folhas.py <pasta_temporaria>/crua <raiz_do_projeto>
python3 -I adicionar_spriteframes.py <raiz_do_projeto>        # só na primeira vez; roda de novo sem duplicar
# 0.10.3: na raiz do projeto, refaz os atlas e os SpriteFrames do jogo e confere pixel a pixel
python3 -I tools/texture_optimization/otimizar_atlas.py gerar     tools/texture_optimization/player01.json
python3 -I tools/texture_optimization/otimizar_atlas.py verificar tools/texture_optimization/player01.json
godot --headless --path <raiz_do_projeto> --import
```

Depois rode os testes (`tests/run_world_tests.sh`; as fases `swimanim` e `compat0101` são as da natação própria e
`atlas_optimization` a dos atlas).
A pasta temporária deve ficar **fora** do projeto. A exportação é determinística: rodando de novo, as mesmas folhas
saem byte a byte iguais (conferido com as folhas de entrada e saída).

## O que cada arquivo faz

| Arquivo | Papel |
|---|---|
| `fazer_copia_de_trabalho.py` | cópia de trabalho do HTML com a linha de exportação; o original não muda |
| `oficina_lib.js` | abre a cópia num Chromium sem janela; parâmetros do player01 (`P01`), paletas das armaduras, quadro 176 × 152, luz e câmera; quadro limpo + marca de submersão |
| `exportar_natacao.js` | exporta **só** as 3 animações usadas, nas 4 direções, para o corpo e as 2 armaduras |
| `montar_folhas.py` | bytes crus → PNG sem perdas (conferido idêntico) e manifesto `swim_metadata.json` (0.10.3: nas fontes) |
| `adicionar_spriteframes.py` | acrescenta as 12 animações de natação aos 3 SpriteFrames de origem do player01 (as de terra ficam iguais; 0.10.3: os de origem, nas fontes) |

## Escolhas fixas da exportação

- **Modelo:** modelo 01 da oficina com os parâmetros do player01 (18 anos, 1,75 m, cabeça 100 %), tronco afinado
  para a silhueta bater com a de terra. O modelo 12 serviu só de comparação.
- **Aparência:** cabelo castanho-escuro `#4b3527`, penteado `short` (o mais próximo do cabelo bagunçado), olhos
  verdes, pele média; camiseta cinza-clara, calça azul-escura, faixa bege na cintura (a jaqueta amarrada), tênis claros.
- **Câmera e luz:** elevação 35°, luz −37°, contorno `selout`, linhas internas `soft`, limpeza de pixels soltos, sem
  sombra (o jogo tem a própria), sem arma e sem ferramenta.
- **Direções:** down = S, up = N, left = W **desenhada** (`Ajuste manual`, sem espelho), right = E.
- **Quadro:** 176 × 152, âncora (88, 128): o mesmo das folhas de terra, mesma escala (57,23 px/m).
  Na braçada e no boiar as pernas ficam penduradas embaixo d'água. Elas passariam da borda de baixo (medido até
  y 156 e 161), então o corpo é desenhado **12 px mais alto** no quadro e o jogo afunda 12 px a mais. O manifesto
  registra isso em `corpo_subido_px` e `agua.afundar_local`. Nenhum quadro encosta na borda.
- **Armaduras:** a armadura da oficina (camada "Armadura") com a paleta de cada armadura do jogo: Túnica
  Acolchoada (= paleta original da oficina) e Peitoral de Madeira (paleta das folhas de terra dele). A forma é a da
  armadura da oficina. O peitoral de tábuas da 0.6.0 não existe na oficina, então na água ele é uma aproximação com a
  cor certa.
- **Sem água nos pixels:** a cor exportada é a do corpo limpo. Só o **alfa** carrega onde a oficina calculou a água:
  `255` acima, `254` abaixo da superfície, `253` linha de contato. Para isso, o mesmo quadro é renderizado também no
  modo de água `clip` da oficina e os dois são comparados. Quem pinta a água (azul do lago ou dourada do rio) e a
  espuma é o shader do jogo (`assets/shaders/player_swim.gdshader`). As folhas de entrada e saída não têm marca:
  ali vale a linha gradual do shader.

## Animações exportadas (só estas)

| Oficina | No jogo | Quadros | FPS | Repete | Uso |
|---|---|---|---|---|---|
| `swim_crawl` | `swim_<dir>` | 10 | 10 | sim | nadando (SWIMMING com movimento) |
| `swim_tread` | `swim_idle_<dir>` | 10 | 7 | sim | parado na água funda (SWIMMING sem movimento) |
| `swim_wade_deep` | `swim_wade_<dir>` | 8 | 5 | sim | entrar e sair (ENTERING_WATER e EXITING_WATER) |

As outras 22 animações de nado da oficina não foram exportadas (ver `docs/NATACAO_OFICINA_RELATORIO.md`).
