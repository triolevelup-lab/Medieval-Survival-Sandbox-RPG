# Referência: Oficina de personagens

Documento de referência. **Nada disto está integrado ao jogo**, a não ser as 3 animações de natação do player01
descritas em `docs/NATACAO_OFICINA_RELATORIO.md`.

## O que é

- **Endereço:** artefato `https://claude.ai/code/artifact/82f346e6-d262-4791-9706-fc41dcaf1799`. A versão usada foi
  recebida como `Oficina_de_personagens_1.html` (sha256 `1ec59bf66bc87a8c187baa229343b6189451e21e93b5ff30f05cc8385f4e7d7c`)
  e `Oficina_de_personagens_1.md` (sha256 `aded1bea1a6457b26f85a40e41fbeffadf5d840bb38d0f7d5e4f8582e3e34376`).
  Os dois arquivos foram preservados como vieram e **não** estão no repositório.
- **Para que serve:** é um protótipo em HTML/JavaScript que desenha personagens em pixel art HD 2D por código, pixel
  a pixel, a partir de um esqueleto 2D com profundidade. Funciona sem internet depois de aberto.
- **Tem:** 22 modelos de corpo; 276 animações (25 de nado, além de luta, armas, magia, trabalho, gestos, dança e
  exercício); 8 direções (as do lado oeste podem ser espelhadas ou desenhadas: "Ajuste manual"); idade, altura e cerca
  de 20 medidas do corpo; pele, cabelo, olhos, penteado e expressão; roupas em 10 partes, cada uma com cor livre
  (49 roupas prontas); armadura (gambesão), arma e ferramenta; luz, contorno e limpeza de pixels; uma sala de teste com
  lago.
- **Exporta:** PNG com transparência real, sem cenário, em camadas por peça de roupa, e um pacote ZIP com JSON para o
  Godot. O JSON traz o quadro, a origem dos pés (`origem_dos_pes`) e, por animação, linha, quadros, FPS, se repete
  e a posição `y` na folha (`SpriteSheetBuilder`, `PNGExporter`, `buildZip`).

## Como foi usada nesta versão

Só como **ferramenta de produção**, fora do jogo (`tools/oficina_export/`, ver o `LEIA-ME.md` de lá):

1. Uma cópia de trabalho do HTML com uma linha a mais, que expõe o motor. O original não muda.
2. Um script Node/Playwright abre a cópia num Chromium sem janela e chama o renderizador da própria oficina com os
   parâmetros do player01.
3. Saem 9 folhas PNG (corpo, Túnica Acolchoada e Peitoral de Madeira × nadar, boiar, entrar/sair), 4 direções cada,
   no quadro 176 × 152 do jogo, e um manifesto no formato do pacote da oficina.

O jogo carrega só PNG, JSON e SpriteFrames. Não há HTML nem JavaScript no jogo.

## O que fica para o futuro (possibilidades, não compromissos)

- **Natação rápida:** `swim_sprint` combina com o `swim_crawl` já usado, para um "nadar correndo" futuro.
- **Outras animações do player01** pelo mesmo caminho: trabalho (cortar, minerar, martelar), gestos, pulo. Cada uma
  precisa de escolha por quadro, das mesmas 4 direções e das camadas de equipamento alinhadas.
- **NPCs e outros personagens:** os 22 modelos e as roupas servem de base para aldeões, mercadores e inimigos
  humanos, exportados como folhas fixas.
- **Variações de roupa e cor** para equipamentos novos, exportadas como folhas (camada por peça).
- **Novas armaduras na água:** o exportador já aceita outra paleta de armadura (`ARMOR_RAMPS`).

## Limites (o que NÃO fazer sem um pedido próprio)

- Não pôr a oficina dentro do jogo: nada de tela de criação ou de personalização, nem editor de esqueleto.
- Não integrar os 22 modelos, as cores livres ou as 276 animações de uma vez. Cada animação entra só quando for
  escolhida, exportada e testada.
- Não copiar o código da oficina para o projeto. O exportador só chama o renderizador dela numa cópia de trabalho.
- O motor v2 da oficina desenha o tronco um pouco mais largo que o player01 original (folhas v1). Por isso os
  parâmetros foram ajustados (ver `tools/oficina_export/oficina_lib.js`).
- Não há penteado "bagunçado" nem a jaqueta amarrada. Foram usados o `short` e uma faixa bege na cintura.
- O Peitoral de Madeira de tábuas da 0.6.0 não existe na oficina. Na água ele usa a forma da armadura da oficina com
  a paleta do peitoral.
- A própria oficina avisa que não foi testada num Android de verdade. O jogo também não foi testado num aparelho
  nesta versão.
