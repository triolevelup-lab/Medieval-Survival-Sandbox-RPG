# Referência: Oficina de personagens

Documento de referência. **Nada disto está integrado ao jogo**, a não ser as 3 animações de natação do player01
descritas em `docs/NATACAO_OFICINA_RELATORIO.md`.

## Versão em uso: Oficina 2 (desde 19/12/2026)

- **Decisão da pessoa responsável (19/12/2026):** a equipe usa agora a **Oficina de personagens 2**. Ela foi feita
  noutro chat a partir da Oficina 1, que continua guardada sem mudança. O resto deste documento descreve a Oficina 1,
  que gerou as folhas de natação do player01 de hoje.
- **Arquivos recebidos:**
  - `Oficina_de_personagens_2.html`: sha256 `0b55c02f55665ab21009e7e258890a04978fed086672ca240830fb57d2f90e14`,
    1.259.627 bytes;
  - `Oficina_de_personagens_2.md`: sha256 `d9b4e6c5cf06e4afbfc5b9e423216926bbf7f08c517cf78452b49392c6b56dd0`.

  Como os da Oficina 1, **não** estão no repositório.
- [**Abrir a Oficina de personagens 2**](https://claude.ai/code/artifact/8b005d25-979d-4c19-9b6d-82348ee97304)
  na conta da pessoa responsável. Só ela abre o link. O Claude conferiu que a página tem o mesmo SHA-256 do HTML.
- **Para o próximo player01, usar somente esta Oficina.** A, B e C são os estilos disponíveis nela.
  A pessoa responsável escolheu a ferramenta e ainda vai escolher o estilo.
- **O que ela acrescenta**, segundo o `.md` que veio junto:
  - aba **Criador**, que abre primeiro: setas ◀ ▶ em cada categoria, miniaturas da própria peça, cor livre por região,
    medidas de cada peça, aleatório, desfazer e refazer;
  - **cabelo em módulos**: franja, laterais, parte de trás, preso, textura e acessórios, com balanço determinístico;
  - **peças novas**:
    - saia em painéis com fenda e forro, bota ajustável e sapato de salto;
    - ombreiras com pontas, manoplas, corpete com decote e emblema e top curto;
    - meias, numa camada nova `L_SOCKS = 8192`;
  - **receita JSON** do personagem (`oficina-de-personagens-receita`, versão 1), que vai no ZIP como `receita.json`;
  - **referência**: uma imagem do aparelho por cima ou ao lado do personagem. Ela não sai do aparelho;
  - **vista no tamanho do jogo**, com o salgueiro, o carvalho e duas pedras do jogo;
  - **estilos de prova A, B e C**:
    - A: o padrão de hoje;
    - B: contorno de 2 px e cores mais fortes;
    - C: metade da densidade, ampliado 2× sem suavização.
  - **visual novo**: rosto para a câmera, olhos de anime, cabeça 8% maior, mais contraste e pregas.
    - Liga sozinho quando um personagem é mexido no Criador, e fica na receita como `visual.v2`.
    - O player01 não o usa.
- **Conferência do Claude (19/12/2026):**
  - **Máquina:** Linux na nuvem, Intel Xeon, Chromium 158 sem janela. Não foi num celular.
  - **Exportador:** `tools/oficina_export/` funciona com a Oficina 2 sem nenhuma mudança.
    - `fazer_copia_de_trabalho.py` acha a mesma marca no fim do script.
    - Com `exportar_natacao.js`, os 19 arquivos crus saíram idênticos byte a byte aos da Oficina 1.
    - Com `montar_folhas.py`, numa raiz temporária, as 9 folhas saíram idênticas pixel a pixel às fontes do
      repositório. O manifesto também ficou igual.
  - **Player01 em todas as animações:** com a configuração de `oficina_lib.js`, as 276 animações nas 8 direções, corpo
    e camada de armadura, deram 37.568 quadros.
    - Nenhum saiu diferente da Oficina 1, pelo hash de 64 bits de cada quadro mais a contagem de pixels.
    - Nenhum saiu vazio, e a página não deu erro.
  - **Arte do jogo:** as 4 imagens do cenário embutidas são recortes idênticos byte a byte de
    `assets/world/user_trees/arvores_16_especies.png` e de `assets/world/user_stone/rochas_8_tipos.png`.
  - **Sem suavização:** o personagem é desenhado sempre sem suavização e com zoom inteiro. A suavização só liga para a
    imagem de referência carregada do aparelho, que não é exportada.
  - **Página:** as 9 abas abriram sem erro, em 1280 × 900 e numa tela de celular simulada (360 × 800).
  - **Ainda não conferido:**
    - o Criador clicado de verdade (setas, receita, desfazer);
    - o visual novo e as peças novas em movimento;
    - o ZIP por camadas;
    - um Android de verdade.

## Histórico da Oficina 1 e origem das animações de natação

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
