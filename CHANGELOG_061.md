# Protótipo 0.6.1 — Livro de Receitas e limpeza de recursos antigos

Atualização pequena **em cima da 0.6** (que você testou no Godot Android). A interface aprovada da 0.6 foi mantida: só entrou o botão do livro ao lado da criação. A grade manual 2 × 2 e 3 × 3 continua funcionando como antes.

> **Aviso honesto:** a Godot **não foi executada** por mim nesta versão também. Nada foi testado na engine nem no Android. Os testes feitos fora da engine estão na seção 6; o roteiro para o aparelho está na seção 7.

## 1. Livro de Receitas
- **Botão:** um livrinho de 24 × 24 px (desenho original em pixel art: capa de couro, cantos dourados, páginas e marcador), **ao lado do título** "CRIAÇÃO 2x2" no inventário e "CRIAÇÃO 3x3" na bancada. As grades, os 20 slots e o tamanho das janelas **não mudaram**.
- **Janela LIVRO DE RECEITAS** (400 × 300): mesma moldura, fonte, cores, slots e botões da 0.6. Mostra no cabeçalho de onde foi aberta ("Inventário 2x2" ou "Bancada 3x3").
- **Cada receita é um cartão:** ícone real do resultado (com a quantidade), nome e quantidade ("Tábuas de Madeira x4"), ingredientes com **ícone + quantidade + nome** ("x6 Tábua de Madeira", "x3 Graveto") e o botão **CRIAR** (72 × 30).
- **Rolagem:** arraste o dedo na lista (ou use a roda do mouse). Um arrasto não aperta CRIAR por engano; um botão escondido fora da parte visível não recebe toque.
- **Só aparece o que dá para fazer agora:** receitas habilitadas, permitidas na estação e com **todos** os materiais em quantidade suficiente. Nada em cinza, nada bloqueado.
  - **Livro do inventário:** só receitas da grade 2 × 2 (Tábuas e Bancada). Gravetos, Picareta, Machado, Espada e Peitoral **nunca** aparecem nele.
  - **Livro da bancada:** receitas da bancada **e** as simples do inventário.
  - Sem nenhuma receita possível: "Você ainda não possui materiais suficientes para fabricar nenhum item aqui."
- **CRIAR fabrica uma vez por toque** (um lote: 1 Madeira → 4 Tábuas). Mensagem no rodapé do livro, com um brilho rápido: "Fabricado: 1x Peitoral de Madeira." A lista se refaz sozinha: a receita some quando o material acaba e volta quando você consegue o material de novo.
- **Respeita a grade manual:** o que está reservado na grade não conta como livre. Exemplo: 5 tábuas com 3 na grade → o livro só usa 2. Fabricar pelo livro **nunca** mexe nas reservas.
- **Inventário cheio:** "Inventário cheio! Libere espaço para criar.", nada é consumido, nada vai para os pendentes (troca atômica, tudo ou nada, como na grade).
- **Modal:** fundo escuro, toques não atravessam, joystick/ataque/coleta travados. O livro abre **no lugar** da janela de origem (inventário ou bancada ficam escondidos, com a grade intacta) e, ao fechar no **X** (ou Esc), **volta para ela**, sem fechá-la. Nunca há duas janelas uma por cima da outra.

## 2. Código
- `CraftingSystem.get_craftable_recipes(station_type, reserved)` e `CraftingSystem.craft_recipe(recipe_id, station_type, reserved)`: consulta e fabricação direta pelo ID, usando o mesmo banco de receitas (`.tres` reais), os mesmos requisitos e o mesmo `Inventory.exchange` da grade. Confere: receita existe, está habilitada, a estação permite, materiais livres, espaço. Dois resultados novos no fim da lista de status: receita desconhecida e estação errada.
- `missing_for()` passou a aceitar as reservas (sem elas, funciona exatamente como antes).
- `Game.craft_recipe(...)`: a interface só pede; mostra o aviso e pede o salvamento.
- `scripts/crafting/recipe_book_controller.gd`: consulta as receitas da estação, desconta as reservas da grade, pede a fabricação e avisa quando o inventário muda.
- `scripts/ui/recipe_book_window.gd` + `scenes/ui/recipe_book_window.tscn`: monta os cartões (reaproveitados, não são recriados a cada mudança), rolagem e mensagens.
- `crafting_panel.gd`: botão do livro e `get_reservations()`. `inventory_window.gd` e `crafting_table_window.gd`: sinal do livro, `suspend()`/`resume()` (esconder sem esvaziar a grade). `hud.gd`: abrir/fechar o livro, voltar à janela de origem, travas. `main.gd`: toques no mundo ignorados com o livro aberto.
- `ui_touch.gd`: área de recorte opcional por controle (itens de lista com rolagem), cancelar um toque, sinais de "dedo encostou/soltou" e limpeza de controles apagados. O comportamento dos botões existentes não mudou.
- Novo: `assets/ui/recipe_book.png`.

## 3. Limpeza de recursos antigos
12 arquivos do personagem antigo de 32 × 32 (5 animações `.tres` e 7 folhas `.png`) removidos depois de uma auditoria de referências. Nada ativo foi apagado. Detalhes em **`ASSET_CLEANUP_061.md`**.

## 4. Salvamento
**Nada mudou:** save do personagem igual, arquivo do mundo continua na versão 2, mesmo `world_id`, mesma estrutura das bancadas, mesmo nome interno do projeto (mesma pasta de save). Não há migração nova. A versão do projeto passou para **0.6.1**.

## 5. O que NÃO mudou (de propósito)
- **Falsos obstáculos na colocação da bancada** (lugares que parecem vazios mas são recusados): **conhecido e mantido**. O mapa atual é provisório; a validação será revisada quando o mapa oficial for feito. Nenhuma regra de colocação, colisão, navegação, árvore ou pedra foi alterada.
- Grade manual 2 × 2 e 3 × 3, receitas, itens, equipamentos, protagonista, paper doll, slimes, combate, coleta, XP, HUD e saves.

## 6. Testes executados (fora da Godot)
- **Réplica do Livro em Python** lendo as receitas e itens reais (todas passaram): exemplo do pedido (1 Madeira + 4 Pedras → só Tábuas nos dois livros); depois das tábuas, a Bancada aparece no inventário e Bancada + Gravetos na bancada; gravetos recusados no inventário sem consumir; Espada some com 1 tábua; Peitoral some faltando 1 graveto; com 6 tábuas + 3 gravetos a bancada mostra Bancada, Gravetos, Espada e Peitoral; Peitoral consome exatamente 6 + 3 e a lista fica vazia; Picareta e Machado só na bancada (3 Pedras + 2 Gravetos cada); **reservas**: 5 tábuas com 3 na grade → só Gravetos, Bancada recusada, as 3 reservadas continuam; inventário cheio → nada muda; um toque = um lote; receita desconhecida recusada.
- **Regressão da 0.6** (mesma réplica da versão anterior): 65 casos de reconhecimento de receitas e os testes de inventário continuam passando.
- **Referências** `res://`, `load_steps`, ids e **estrutura dos 46 scripts**: sem problemas depois da limpeza.
- **Fonte:** todas as letras dos textos novos existem na fonte pixel.
- **Prévia de layout:** montei por programa uma imagem aproximada da janela do livro com as imagens e a fonte reais do jogo para conferir larguras (nomes e quantidades cabem nos cartões). **É a minha montagem, não o desenho da Godot.**
- Leitura manual do código novo e alterado.

**Não testado (depende de você no Godot Android):** abrir e executar, tudo o que é toque e rolagem, aparência real das janelas, salvamento no aparelho.

## 7. Roteiro para testar no aparelho
1. Inventário: o livrinho aparece ao lado de "CRIAÇÃO 2x2"; nada mais mudou de lugar.
2. Com só Madeira, abra o livro: aparece **Tábuas**. Toque em CRIAR: Madeira −1, Tábuas +4, mensagem "Fabricado: 4x Tábua de Madeira.".
3. Com 4+ tábuas: aparece **Bancada**; crie pelo livro. Gravetos, ferramentas, espada e peitoral **não** aparecem no livro do inventário.
4. Feche no X: você volta para o inventário (aberto).
5. Bancada: toque no livrinho ao lado de "CRIAÇÃO 3x3". Crie Gravetos, Picareta, Machado, Espada de Madeira e Peitoral de Madeira pelo livro. Cada toque faz um lote; a receita some quando o material acaba.
6. Coloque 3 tábuas na grade manual, abra o livro: ele só usa as tábuas livres; feche e confira que as 3 continuam na grade.
7. Encha o inventário e tente criar: "Inventário cheio! Libere espaço para criar." e nada some.
8. Com muitas receitas, arraste a lista para cima e para baixo; um arrasto não deve criar nada.
9. Com o livro aberto: toque fora da janela, no joystick e no ataque: nada acontece.
10. Feche o jogo, abra de novo: inventário, bancada no mundo e itens fabricados continuam certos.
11. Regressão rápida: andar, atacar, cortar, minerar, DIVIDIR, AGRUPAR, equipar/desequipar (o personagem e os equipamentos devem aparecer como na 0.6).

## 8. Limitações
- Sem fabricação contínua (de propósito): um toque, um lote.
- Os ingredientes no cartão aparecem em uma linha; cabem os das receitas atuais (até 2 tipos). Receitas futuras com 4 tipos de ingrediente podem precisar de cartões mais altos.
- Testes na Godot e no Android: nenhum.
