# Protótipo 0.7.0 — Building System (sistema de construção)

Atualização feita **em cima da 0.6.1** (a versão que você testou no Godot Android), sem recriar o projeto. Tudo o que existia continua: protagonista Anime HD Pixel Art, paper doll, combate, slimes, XP, coleta, árvores e pedras persistentes, inventário, grade 2×2, Bancada de Trabalho 3×3, Livro de Receitas e saves.

> **Aviso honesto sobre os testes:** a Godot **não foi executada** no ambiente onde preparei este pacote. **Nada desta versão foi testado na Godot nem no Android.** O que foi conferido está na seção 12 e é tudo **fora da engine**. Esta é a maior atualização até agora (≈ 3 000 linhas novas de código), então **a primeira abertura no Godot é o teste mais importante**: qualquer erro no painel Output, me mande o texto ou um print.

---

## 1. O ciclo de construção
1. Colete madeira e pedra; faça tábuas (e gravetos, na bancada de trabalho).
2. Na **Bancada de Trabalho**, faça a **Bancada de Construção** (4 tábuas + 4 pedras).
3. Coloque a Bancada de Construção no chão (inventário → COLOCAR, como a bancada de trabalho).
4. Toque nela de perto: abre a janela **BANCADA DE CONSTRUÇÃO**.
5. Escolha a categoria, o material e a peça; veja o custo e a prévia; toque em **CONSTRUIR**.
6. No mundo: mova a prévia (tocando ou arrastando), gire, espelhe, ajuste com as setas e **CONFIRMAR**.
7. Os materiais são gastos, o personagem dá marteladas e a peça se monta em poucos décimos de segundo.
8. A peça fica permanente (salva no mundo) e pode ser **movida, girada ou demolida** depois.

## 2. Bancada de Construção (nova, separada da Bancada de Trabalho)
- Item `construction_bench` (Estrutura colocável), receita `r08_construction_bench` **só na bancada de trabalho**: desenho `P T P / T · T / P T P` (T = Tábua, P = Pedra) → **4 Tábuas + 4 Pedras**. O desenho do pedido (`T P T / P T P / T P T`) gastaria 5 tábuas; ajustei para manter exatamente os materiais pedidos e um desenho legível (um anel).
- Aparência própria (desenho original, 72 × 60): tampo largo de madeira escura, **bases de blocos de pedra**, **planta azul com o desenho de uma casa**, esquadro, martelo, pranchas encostadas e tábuas na prateleira. Base sólida maior (60 × 12). Arquivos: `assets/world/construction_bench.png`, `construction_bench_preview.png`, `assets/items/construction_bench.png`, `scenes/structures/construction_bench.tscn`, `scripts/world/construction_bench.gd`.
- **Só construção:** não tem grade 3×3, receitas de itens nem livro de fabricação.
- A Bancada de Trabalho **não mudou** (aparência, grade 3×3, Livro de Receitas).

## 3. Arquitetura (orientada a dados)
| Arquivo | Responsabilidade |
|---|---|
| `scripts/data/build_piece_data.gd` | Definição de uma peça (BuildPieceData): ID, nome, descrição, categoria, material, custos, ícone, prévia, SpriteFrames/atlas, modo de posição, base física, colisão, bloqueios, camada, rotações, grupo de encaixe, altura, apoio, interação, mover/girar/demolir/espelhar, devolução, tempo de montagem |
| `data/building_pieces/*.tres` | 51 peças (uma por arquivo) |
| `scripts/building/building_piece_database.gd` | Carrega e confere as peças (em `Game.building_pieces`) |
| `scripts/building/building_grid.gd` | Ocupação de células (piso e telhado separados), bordas e vértices |
| `scripts/building/building_system.gd` | **Autoridade**: conferir, construir, mover, girar, demolir, abrir/fechar, restaurar, salvar |
| `scripts/building/building_placement_controller.gd` | Prévia fantasma, mover, girar, espelhar, ajustar, confirmar, cancelar |
| `scripts/building/build_grid_overlay.gd` | Grade desenhada em volta da prévia |
| `scripts/building/building_autotiler.gd` | Encaixes de pisos e telhados e juntas das paredes (só na região alterada) |
| `scripts/building/building_room_detector.gd` | Cômodos e telhado transparente |
| `scripts/building/building_piece.gd` + `scenes/building/building_piece.tscn` | Cena **genérica** de qualquer peça (visual, colisão, estados, animações) |
| `scripts/building/building_interaction.gd` | Tocar em portas, portões e janelas |
| `scripts/ui/construction_window.gd` + `.tscn` | Janela da bancada |
| `scripts/ui/building_hud.gd` | Barras de posicionamento e de edição, caixa de confirmação |

Nova peça = um `.tres` em `data/building_pieces/` + a arte. O sistema central não precisa mudar.

## 4. A grade de construção (32 px)
- **Célula** (pisos, telhados): ocupa um quadrado. Piso e telhado têm camadas separadas (pode haver os dois na mesma célula).
- **Borda** (paredes, portas, janelas, cercas, muretas, vigas, arcos): ocupa a linha **entre** duas células. A rotação escolhe o lado da célula: 0° sul, 90° oeste, 180° norte, 270° leste. Paredes leste-oeste mostram a face (32 × 56 + tampa); paredes norte-sul mostram a tampa, em perspectiva de cima.
- **Vértice** (pilares e colunas): ocupa o canto entre quatro células.
- Proibido: duas peças na mesma borda, porta e janela no mesmo lugar, piso ou telhado duplicado na mesma célula, peças sólidas se atravessando. **Porta e janela podem substituir uma parede** que já está ali: a parede sai e devolve 50% do material dela.
- Ponto de apoio sempre **na base** (no chão): ordenação por Y correta (passa na frente/atrás das paredes) e colisão só da base física (8 px de espessura nas paredes; 10–12 px nos pilares). Dá para andar colado à parede.

## 5. Peças (51) e variedade visual
Lista completa com IDs, custos, rotações e quadros em **`BUILDING_CATALOG_070.md`**. Resumo:
- **Pisos (12):** madeira — tábuas corridas, tábuas largas, alternadas (cesto), gastas (nós, rachaduras), reforçado (travessas e cravos), parquete; pedra — lajotas quadradas, pedras irregulares, blocos alinhados, blocos alternados, laje reforçada, calçada rústica. Cada um com **16 encaixes** (bordas, cantos e pontas automáticos, com a espessura do piso aparecendo na borda de baixo) e, nos que giram, mais 16 na outra direção.
- **Paredes (10):** madeira — tábuas verticais, tábuas deitadas (lambri), parede com vigas, parede de toras (madeira bruta), meia parede; pedra — cantaria lisa, blocos de pedra, pedra irregular, muralha reforçada, parede baixa.
- **Portas (4):** porta de tábuas, porta reforçada (Z), portão de pedra (folha pesada com cravos, abre mais devagar), porta em arco de pedra.
- **Janelas (4):** de postigo, treliçada, de pedra (peitoril e moldura), em arco. Sem vidro (o jogo ainda não tem vidro).
- **Telhados (8):** telhas de madeira, tábuas sobrepostas, cobertura reta, cumeeira de madeira, telhas de pedra (escama), placas de pedra, telhado reforçado, cumeeira de pedra. Cada um com 16 encaixes (arremate de trás, beirais laterais, **beiral da frente com testeira e sombra**, cantos).
- **Pilares e vigas (8):** pilar de madeira (com base de pedra), suporte de madeira (mãos-francesas), coluna de pedra (capitel e base), pilar quadrado; viga de madeira e lintel de pedra (no alto, não bloqueiam); arco de madeira e arco de pedra (passagens).
- **Cercas e muros (5):** cerca de madeira, cerca reforçada, portão de cerca, mureta de pedra, portão de mureta.
- **Juntas automáticas (12 quadros):** postes de madeira e de pedra para canto (L), T, cruz, ponta exposta e encontro com parede norte-sul; versões de parede inteira, parede baixa, cerca e mureta.
- **Total: 51 peças, 1 046 quadros** (encaixes, orientações, estados e montagem) + 12 juntas. As variações mudam o **desenho** (disposição das tábuas, formato das pedras, desgaste, detalhes), não só a cor. Madeira em tons castanhos com veios, pregos e juntas; pedra em cinzas com blocos, juntas, chanfros e rachaduras.
- Toda a arte foi **gerada por código** neste projeto (nenhuma imagem externa, nada de Minecraft).

## 6. Custos (valores iniciais, configuráveis no `.tres`)
Seguem a tabela pedida: piso de madeira 2 tábuas; piso de pedra 2 pedras; parede de madeira 4 tábuas + 2 gravetos; parede de pedra 5 pedras; porta de madeira 6 + 2; porta de pedra 8; janela de madeira 3 tábuas; janela de pedra 4; telhado de madeira 3 tábuas; telhado de pedra 4; pilar de madeira 2 tábuas; coluna de pedra 3; cerca 1 tábua + 2 gravetos; mureta 3 pedras; viga 2 tábuas; lintel 3 pedras.
Ajustes nas variações (justificados pelo desenho): piso reforçado +1 graveto; laje reforçada 3 pedras; parede com vigas 5 + 3; **parede de toras usa Madeira bruta (3) + 1 graveto** (é a única peça de toras, por isso madeira bruta); meia parede 2 + 1; muralha reforçada 7; parede baixa 3; porta reforçada 7 + 3; porta em arco 9; janela treliçada 3 + 1; janela em arco 5; cumeeiras com +1 graveto (madeira); telhado reforçado 5; suporte de madeira 2 + 2; pilar quadrado 4; arco de madeira 3 + 2; arco de pedra 5; cerca reforçada 2 + 2; portão de cerca 2 + 3; portão de mureta 4 pedras + 2 tábuas (a folha é de madeira).
**Observação de equilíbrio:** com esses custos, as paredes de madeira são caras (uma casa 3 × 3 tem 12 trechos de parede = 48 tábuas + 24 gravetos). Mantive os números pedidos; se no teste ficar pesado, é só baixar no `.tres`.

## 7. Colisão e navegação
- Pisos e telhados **não bloqueiam** nada. Paredes, janelas, pilares, colunas, cercas e muretas **bloqueiam** (só a base). Portas e portões: **fechados bloqueiam, abertos liberam**. Vigas não bloqueiam. Arcos: só as laterais.
- A navegação dos slimes (AStarGrid2D) passou de células de **32 px para 16 px**: uma parede, que fica na borda entre dois tiles, bloqueia só a faixa dela, não os dois tiles. Obstáculos do mapa, árvores, pedras e bancadas continuam marcados como antes (agora com mais precisão). Paredes, pilares, portas fechadas etc. entram em `World._refresh_resource_navigation()`, que é chamado a cada mudança (construir, mover, girar, demolir, abrir, fechar).
- A conferência de alcance da Bancada de Trabalho/Construção continua bloqueando o(s) tile(s) inteiro(s), igual à 0.6.1.

## 8. Posicionamento (prévia)
- Prévia fantasma com o **desenho certo, na orientação atual, alinhada à grade**, **verde** (pode) ou **vermelha** (não pode, com o motivo na barra), e a **grade** desenhada em volta.
- **Tocar ou arrastar** no chão move a prévia. Paredes e cercas: toque perto da **linha da base** onde a parede vai ficar. Telhados: toque onde o telhado aparece na tela. Pilares: o canto mais próximo.
- Barra embaixo (entre o joystick e o ataque): **setas** (ajuste de 1 célula), **girar à esquerda/direita** (90°), **espelhar** (portas e portões: lado da dobradiça), **CONFIRMAR**, **CANCELAR**, mais a situação e o custo ("Custo: 4 Tábua (tem 12), …").
- Depois de CONFIRMAR, continua no modo de construção para colocar a próxima peça igual; CANCELAR sai.
- O joystick continua funcionando para se posicionar. Teclado (testes no PC): **R** gira (Shift+R para o outro lado), **setas** ajustam (WASD continua andando), **F** espelha, **Enter** confirma, **Esc** cancela.
- Recusas: fora da área de construção; obstáculo do mapa; árvore ou pedra; bancada; atravessar outra construção; em cima do jogador; slime no caminho; longe demais (mais de 200 px); **telhado sem apoio**; viga sem apoio nas pontas; **"Você ficaria preso sem saída"** (portas contam como passagem); falta de material ("Faltam 2 Pedra.").

## 9. Construção segura (tudo ou nada)
`BuildingSystem.place_piece()`: confere a peça, o local e os materiais → cria a peça (em construção) e registra no estado do mundo → **grava o mundo** → **consome os materiais** com a troca atômica do inventário (`Inventory.exchange`) → grava o personagem → anima. Se a gravação do mundo falhar, a peça é desfeita e nada é gasto. Cancelar nunca gasta. Nada vai para recompensas pendentes. A interface nunca consome itens; ela só pede.

## 10. Animações
- **Personagem:** nova animação **build** (`build_down`, `build_up`, `build_left`, `build_right`), **6 quadros por direção**, 176 × 152, escala 0,5, mesmo deslocamento, feita com a mesma oficina e os mesmos parâmetros do Player 01: aproxima, prepara, ergue, bate, quica e volta. **O martelo é uma camada própria** (`assets/tools/player01/hammer/`, criada por código no paper doll) que só aparece nessa animação e acompanha a mão. Corpo, túnica acolchoada e peitoral de madeira ganharam os quadros de build; a espada some durante a martelada (como na coleta). Idle, Walk, Run, Attack e coleta **não mudaram** (conferido: as animações antigas apontam para as mesmas imagens e regiões). Andar interrompe só o visual; a peça continua se montando sozinha.
- **Peças:** 4 estágios de montagem para tudo (projeto azul tracejado → 1/3 → 2/3 → pronta): pisos de um lado para o outro, paredes e telhados de baixo para cima. Durações: piso 0,35 s, parede 0,75 s, porta 0,85 s, janela 0,55 s, telhado 0,65 s, pilar 0,55 s, cerca 0,5 s. Poeira de madeira/pedra no início e no fim.
- **Portas e portões:** abrir e fechar (4 quadros; pedra mais lenta). **Janelas:** postigos abrindo/fechando (3 quadros). Nas duas orientações.
- Estados da peça: PREVIEW (nunca salvo), UNDER_CONSTRUCTION, COMPLETED, DESTROYED. Se o jogo fechar no meio da montagem, a peça volta pronta e **não cobra de novo**.

## 11. Edição, cômodos e telhado
- **EDITAR** na janela da bancada → modo de edição: toque numa peça → **MOVER** (prévia na nova posição; a original fica meio transparente e só muda ao confirmar; CANCELAR devolve tudo como estava), **GIRAR** (no lugar; paredes passam para o próximo lado da célula), **DEMOLIR** (pergunta "Tem certeza de que deseja demolir esta estrutura?" e mostra o que volta), **CANCELAR**, **SAIR**. Mover e girar não gastam material. Demolir devolve 50% de cada material, arredondado para baixo; o que não couber vai para os pendentes (não se perde). Não deixa mover/demolir uma peça que segura um telhado ou viga.
- **Cômodos:** regiões cercadas por paredes, portas, janelas e arcos, de qualquer formato (quadrado, retângulo, L, divisões internas). Portas abertas ou fechadas contam como parte do contorno.
- **Telhado transparente:** com o jogador dentro de um cômodo, o telhado daquele cômodo (e o telhado ligado a ele) fica transparente; fora, volta ao normal (transição de 0,25 s). Embaixo de um telhado sem paredes (varanda), o telhado que cobre o jogador fica transparente. Os outros telhados do mapa não são afetados. O telhado é desenhado 56 px acima da célula, em cima das paredes.
- **Apoio do telhado:** precisa de piso, parede/porta/janela/arco/viga numa borda ou pilar num canto da célula; pode avançar 1 célula como beiral a partir de um telhado apoiado.

## 12. Salvamento
- **Personagem:** formato inalterado.
- **Mundo:** continua na **versão 2** (não foi preciso mudar o formato): as peças entram na mesma seção `structures`, com tipo `building_piece`, ID único (`bp_<hora>_<número>`) e só dados simples: `structure_id`, `type`, `piece_id`, `material_type`, `x`, `y`, `cell_x`, `cell_y`, `rotation`, `mirror`, `variant`, `placed_at`, `construction_state`, `door_state`/`window_state`, `room_id` (informativo; os cômodos são recalculados ao abrir). A Bancada de Construção é salva como a bancada de trabalho (tipo `construction_bench`).
- Na primeira abertura da 0.7, uma cópia do arquivo do mundo é guardada **uma vez** em `user://world_save_v2_backup.json`. A cópia v1 da 0.6 continua onde estava.
- Arquivos da 0.6/0.6.1 abrem normalmente (árvores, pedras e bancadas preservadas). Abrir a 0.6.1 depois da 0.7: ela **preserva** os registros novos sem mostrar (tipo desconhecido).
- Ordem ao abrir: mapa → árvores → limites → navegação → estado do mundo → recursos → bancadas → peças (com estado de portas/janelas) → grade → encaixes → colisões → navegação → cômodos → libera a construção.
- Nome interno do projeto e pasta de save iguais. Versão do projeto: **0.7.0**.

## 13. Testes executados (fora da Godot)
- **Estrutura dos scripts** (59 `.gd`) e **referências** `res://` (cenas, recursos, `load_steps`, ids): sem problemas. **Não é o compilador da Godot.**
- **Réplica em Python das regras da construção** (lendo os `.tres` reais): as 4 rotações dão as 4 bordas da célula; borda compartilhada entre vizinhas; encaixe do toque nas linhas da grade; **cômodos**: casa 4×3 (1 cômodo de 12 células), parede com abertura (não é cômodo), divisória interna (2 cômodos), **casa em L** (1 cômodo); telhado transparente dentro / normal longe / outro telhado não afetado; **juntas** em trecho reto, cantos, pontas e T; devolução nunca maior que o custo; **51 peças** com custos de materiais existentes, 7 categorias, madeira e pedra, custos da tabela, pisos/telhados que não bloqueiam e paredes que bloqueiam; todas as SpriteFrames com as animações exigidas, regiões dentro das folhas e `load_steps` certos.
- **Regressão das réplicas anteriores:** 65 casos de receitas, inventário (troca atômica), Livro de Receitas (agora também com a Bancada de Construção, só na bancada de trabalho) e arquivo do mundo v1/v2: passando.
- **Personagem:** as animações antigas do corpo são idênticas (mesmas imagens e regiões); a oficina gera Idle/Walk e a coleta com picareta **pixel por pixel iguais** à 0.6.1; a montagem corpo + peitoral + martelo bate **0 pixels** com a referência da oficina; nenhum quadro novo encosta na borda.
- **Fonte:** todos os textos novos usam letras existentes na fonte pixel.
- **Prévia:** montei por programa uma cena com as peças (`Previa_Construcao_070.png`) usando o mesmo desenho e as mesmas regras de ordem e encaixe. **É a minha montagem, não a Godot.**

**Não testado (depende de você):** abrir e rodar na Godot; toques, arrastos e barras; aparência real das janelas; colisão e navegação reais; desempenho com muitas peças; salvamento no aparelho.

## 14. Roteiro para testar no aparelho
1. Bancada de trabalho: a receita da Bancada de Construção aparece no livro com 4 tábuas + 4 pedras; crie e coloque. Feche e abra o jogo: ela continua lá.
2. Toque nela de perto: janela BANCADA DE CONSTRUÇÃO, com 7 categorias, filtro TODOS/MADEIRA/PEDRA, catálogo com rolagem, detalhes e materiais no rodapé. Peças sem material aparecem apagadas com "Faltam …".
3. Pisos: construa alguns de madeira e de pedra lado a lado; bordas e cantos se ajustam; você anda por cima.
4. Paredes: faça um retângulo com cantos; teste L, T e cruz; não dá para atravessar, dá para andar colado; você passa na frente e atrás delas.
5. Porta: coloque sobre um trecho de parede (substitui e devolve parte); toque perto para abrir/fechar; aberta passa, fechada não; um slime atravessa pela porta aberta.
6. Janelas: abra/feche; continuam bloqueando.
7. Telhado: cubra a casa; entre — fica transparente; saia — volta. Tente telhado longe de qualquer apoio: recusa.
8. Pilares, vigas, arcos, cercas, portões e muretas.
9. Girar, espelhar, setas, arrastar. Cancelar não gasta nada.
10. EDITAR: mover uma parede (confirmar e cancelar), girar, demolir (confere a devolução).
11. O personagem martela em cada construção (4 direções).
12. Feche e abra: todas as peças, rotações, portas abertas/fechadas e telhados como estavam.
13. Regressão: inventário, livro, grades 2×2/3×3, equipamentos, coleta, combate, XP, salvamento.

## 15. Limitações conhecidas
- **Testes na Godot e no Android: nenhum.**
- Paredes norte-sul aparecem pela tampa (vista de cima), por isso portas e janelas nessa orientação são menos detalhadas que na orientação leste-oeste.
- Uma porta/janela substitui só parede inteira (não meia parede).
- Pisos podem ser colocados sobre decorações do mapa (flores etc.), que ficam por baixo; obstáculos sólidos continuam proibidos. Os falsos obstáculos do mapa de teste continuam conhecidos (não alterados).
- Corredores de 1 tile entre duas paredes ficam fechados para os slimes (a navegação marca a faixa de cada parede).
- Muitos custos ainda precisam de equilíbrio no jogo real.
- A animação de construção do personagem foi gerada pela oficina com uma pose de martelada nova; o braço livre fica estendido para a frente (segurando a peça). Se não ficar bom, dá para ajustar a pose na oficina.
