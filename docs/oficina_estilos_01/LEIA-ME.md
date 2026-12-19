# Oficina de personagens · estudo de estilo 01

**19 de dezembro de 2026 · jogo 0.10.8 · aguardando escolha da pessoa responsável.**

As provas foram desenhadas em grades de pixels fora da Oficina. Mostram o alvo visual para uma futura cópia.
A pasta contém documentação e está excluída da importação da Godot. O jogo continua usando o player01 original.

## O que comparar

- [A, B e C na clareira](Provas_da_guerreira.png). A tem traço fino e tons de vinho. B destaca olhos, mechas e
  metal com mais contraste. C simplifica a silhueta e usa um ponto de desenho por pixel do mundo.
- [Frente, perfil e costas](Vistas_da_guerreira.png). Observar o contorno dos ombros, a abertura dos painéis, a
  altura da bota e o espaço atrás do corpo que o cabelo ocupa.
- [Captura da Godot em 640 × 360](Clareira_640x360.png). Da esquerda para a direita aparecem o player01 atual,
  A, B e C. Abrir a imagem original sem ampliar para avaliar a leitura na tela base.
- [Oficina 1 e as três propostas em 1280 × 720](Oficina_e_provas_1280x720.png). À esquerda está uma combinação
  montada no renderizador original a partir do relato, com o modelo 18, 22 anos e 1,71 m. O print do celular
  e a folha específica da guerreira prateada ainda faltam. A guerreira foi desenhada a partir da descrição.
- [Vinho e ouro, inverno e casaco aberto](Personagens_das_folhas.png). Três estudos frontais baseados nas folhas
  recebidas. A referência masculina fica para quando a pessoa responsável definir o protagonista.

![Comparação das três versões](Provas_da_guerreira.png)

## Medidas das provas

As folhas transparentes têm uma coluna e quatro linhas, na ordem baixo, cima, esquerda e direita. O perfil
esquerdo espelha o direito. Cada quadro tem 176 × 152 px com origem dos pés em (88, 128). As medidas abaixo
incluem cabelo e roupa e excluem a sombra.

| Referência | Frente | Costas | Perfil | Frente em 640 × 360 |
| --- | --- | --- | --- | --- |
| player01, quadro inicial de idle | 34 × 98 | 34 × 94 | 20 × 96 | 17 × 49 |
| [A](guerreira_a.png) | 34 × 98 | 34 × 96 | 32 × 97 | 17 × 49 |
| [B](guerreira_b.png) | 34 × 98 | 34 × 96 | 32 × 97 | 17 × 49 |
| [C](guerreira_c.png) | 34 × 98 | 34 × 98 | 32 × 96 | 17 × 49 |

O rabo de cavalo aumenta a largura de perfil. Não se alteraram colisões, posição, pés nem câmera.
A e B usam a densidade da arte atual. C foi desenhada em grade própria de 17 × 49 e cada ponto ocupa 2 × 2
pixels no quadro. Na captura de 1280 × 720 a altura frontal é 98 pixels para os três estilos.
No mundo em execução, o personagem tem escala 0,5, posição (0, −14), deslocamento (0, −20) e câmera com zoom 1.
Nas 12 áreas observadas, 55 recursos de nomes distintos, incluindo árvores e pedras, usaram escala 1.
Essa diferença de densidade é real. Ainda cabe à pessoa responsável escolher qual combinação fica melhor.

## O que a Oficina 1 permite e onde a referência se perde

Base conferida em `Oficina_de_personagens_1.html`, 1.050.400 bytes. SHA-256
`1ec59bf66bc87a8c187baa229343b6189451e21e93b5ff30f05cc8385f4e7d7c`.
O HTML e o texto que o acompanha ficaram fora do projeto.

- **Corpo e movimento.** 22 modelos, idade, altura e medidas individuais. O esqueleto articulado e
  a projeção com profundidade atendem a 276 animações distintas, 25 de natação, e oito direções.
  Preservar `CharacterSkeleton`, `poseSkeleton`, as vistas de diagnóstico e o renderizador `CharacterRenderer2`.
- **Rosto e cabelo.** Há cinco expressões e 12 penteados inteiros. No modelo ensaiado, a 35°, cada olho usa
  3 × 4 pixels antes da redução na tela base. A franja ainda disputa esses pontos. O rabo de cavalo tem
  três mechas com seis segmentos e a central mede 0,2 da altura do corpo. Faltam controles independentes
  para as mechas, o comprimento da cauda, a posição do laço e os detalhes da expressão.
- **Roupa.** O código lista nove grupos em `SLOTS` (cabeça, tronco, mangas, pernas, pés, mãos, costas, cintura
  e pescoço), com duas cores por grupo e 49 receitas. Apesar da indicação de dez partes na interface,
  mangas e tronco compartilham a camada `L_TOP`. Gola e ombreiras disputam o mesmo grupo. Manter as receitas
  como exemplos editáveis e permitir troca direta de cada peça por setas.
- **Saia e botas.** Em `gLegs`, `skirt_long` chama `skirt(1.86, …)` sem ângulos de abertura. A superfície
  fechada envolve as duas pernas. Mesmo trocando a parte de baixo, `dress` pode acrescentar outra saia fechada.
  O casaco já usa arcos abertos. Aproveitar esse recurso para recortar painéis, forro e fenda. Em `gFeet`,
  a bota `high` começa em 1,08, abaixo do joelho, sem ajuste independente de salto e bico.
- **Exportação.** `SpriteSheetBuilder`, `PNGExporter` e `buildZip` já produzem PNGs transparentes e metadados
  de grade, origem, quadros, FPS e repetição. A ferramenta de produção em `tools/oficina_export/` usa uma
  cópia instrumentada. Falta uma receita JSON completa de personagem, com cores por região e camadas independentes.

## Conferência do estudo

Em Linux na nuvem, AMD EPYC 9V74, Chrome for Testing 151.0.7922.34, Godot 4.3 oficial e Mesa llvmpipe, em cópia isolada
do jogo de `d8e99f8` com saves de teste separados.

1. A Oficina 1 renderizou 64 quadros de parado, andar e correr em quatro direções. O ZIP de parado passou
   na verificação de integridade dos 12 arquivos. Com o exportador de natação do projeto, nove folhas do
   **player01 antigo** (336 quadros, corpo e duas armaduras) tiveram zero pixels RGBA diferentes das fontes.
2. O ensaio adicionou sprites temporários à cena em execução usando a escala, a sombra e os deslocamentos do
   jogador. O personagem de comparação vem do atlas do jogo. A interface foi ocultada e o movimento ficou
   pausado. Três locais, oito composições e duas resoluções deram 48 capturas. Das 249.402 amostras opacas
   verificadas contra os desenhos, nenhuma diferiu. As três folhas têm alfa 0 ou 255 e bordas livres.
3. O comparador externo abriu sem rede no Chrome. Foram 96 combinações em cada uma de quatro janelas
   simuladas, com larguras de 320, 360, 412 e 1280 pixels CSS. Todas passaram. Não houve teste em aparelho Android.

## Próxima decisão

Aguardar a escolha de A, B, C ou combinação. Depois, trabalhar numa cópia com nome novo. Validar as peças sobre
os ossos em parado, andar e correr nas oito direções antes de estender a conferência às 276 animações. Conferir
ordem de profundidade, balanço determinístico, recortes, camadas, controles de celular e exportação reproduzível.
As provas são estáticas. Ainda não atestam movimento nem combinações de equipamento.

Após aprovação da Oficina, perguntar como deve ser o protagonista. Exigir aprovação das capturas no jogo antes
da troca dos sprites e avisar antes de mudar expectativas de testes. Preservar os arquivos antigos, a saída da
água e o fator de natação 0,75. A prioridade do personagem vem antes dos animais.
