# Protótipo 0.6 — Sistema de criação e bancada de trabalho

Atualização feita **em cima da 0.5.2** (a versão que você testou no Godot Android), sem recriar o projeto. O protagonista Anime HD Pixel Art (quadros de 176 × 152, escala 0,5, deslocamento (0, −20)), a animação de ataque, as camadas do paper doll, a sombra, o combate, os slimes, a coleta, as 89 árvores, as pedras, o mapa e os dois saves continuam como estavam.

> **Aviso honesto sobre os testes:** a Godot **não foi executada** no ambiente onde preparei este pacote (o download da engine foi bloqueado por uma regra de segurança do ambiente). **Nada desta versão foi testado na Godot nem no Android.** O que foi feito está na seção "Testes executados" e é tudo **fora da engine**: conferência dos arquivos, réplicas da lógica em Python, conferência das imagens e leitura do código. **A primeira abertura no Godot é o teste mais importante:** se aparecer qualquer erro, me mande o texto ou um print.

---

## 1. O ciclo completo

Madeira → **Tábuas** (no inventário) → **Bancada de Trabalho** (no inventário) → **COLOCAR** a bancada no chão → tocar nela → grade **3 × 3** → **Gravetos**, **Picareta**, **Machado**, **Espada de Madeira**, **Peitoral de Madeira**.

## 2. Novos sistemas

### Receitas em arquivos (sem programar)
- `scripts/data/crafting_recipe.gd`: o formato de uma receita (ID, nome, estação, largura e altura do desenho, desenho, ingredientes, item e quantidade do resultado, espelhamento permitido, ativa/desativada, categoria). Receitas **sem formato** ficaram preparadas (campo `shapeless`), mas nenhuma receita da 0.6 usa.
- `data/recipes/*.tres`: uma receita por arquivo. Para criar uma receita nova basta acrescentar um arquivo nessa pasta.
- `scripts/crafting/crafting_recipe_database.gd`: carrega e **confere** cada receita ao abrir o jogo (ID vazio ou repetido, item inexistente, desenho que não cabe na estação, linha com tamanho errado, letra sem ingrediente, quantidade maior que a pilha, desenho igual ao de outra receita). Receita com problema **fica de fora** e o motivo aparece no painel Output; o jogo não trava.
- `scripts/crafting/crafting_recipe_matcher.gd`: compara a grade com a receita **célula por célula**. Vale em **qualquer posição** de uma grade maior (o desenho é recortado: linhas e colunas vazias da borda não contam) e **espelhado** quando a receita permite.
- `scripts/crafting/crafting_grid.gd`: a grade (2 × 2 ou 3 × 3).
- `scripts/crafting/crafting_system.gd` (em `Game.crafting`): o **único** lugar que decide e cria. A interface só pede. Preparado para um servidor no futuro (a pergunta usa só IDs e o tamanho da grade).

### Nada se perde (regras de segurança)
- **Os materiais não saem do inventário quando você os coloca na grade.** Cada célula só **reserva** 1 unidade. Se a janela fechar, o jogo for minimizado ou o aplicativo for encerrado no meio, os itens continuam no inventário.
- O inventário mostra a quantidade **livre** (descontando o que está na grade); quando tudo está reservado, o ícone fica apagado com "0".
- **A criação é tudo ou nada** (`Inventory.exchange`): confere a receita, os materiais e o espaço; tira os materiais e coloca o resultado de uma vez. Se o resultado não couber (mesmo depois de tirar os materiais), **o inventário volta exatamente como estava** e aparece **"Inventário cheio! Libere espaço para criar."** O resultado de uma criação **nunca** vai para os pendentes.
- Receita inválida, incompleta, com material errado ou fora de posição: **nada é consumido**.
- Cada toque no resultado cria **uma vez** e consome **1 unidade de cada célula**. A grade continua montada enquanto houver material (dá para tocar várias vezes seguidas); a célula que fica sem material se esvazia sozinha.

### Estruturas colocáveis
- `ItemData` ganhou o tipo **PLACEABLE** (acrescentado no **fim** da lista: os números antigos não mudaram) e o grupo "Estrutura colocável": `placeable_scene`, `placeable_type` e `placeable_preview`, mais `is_placeable()`.
- O botão **COLOCAR** aparece **só** para itens colocáveis (nunca para armas, armaduras, ferramentas ou materiais). A bancada **não** é equipamento.

## 3. Novos itens

| ID | Nome | Tipo | Pilha | Detalhes |
|---|---|---|---|---|
| `wood_plank` | Tábua de Madeira | Material | 99 | ícone próprio |
| `stick` | Graveto | Material | 99 | ícone próprio |
| `workbench` | Bancada de Trabalho | Estrutura (PLACEABLE) | 1 | ícone + desenho no mundo |
| `wooden_sword` | Espada de Madeira | Arma (slot WEAPON) | 1 | **+1 Dano de Ataque**, camada visual própria (parado, andar, correr, ataque × 4 direções) |
| `wooden_chestplate` | Peitoral de Madeira | Armadura (slot ARMOR) | 1 | **+5 Vida Máxima**, camada visual própria (parado, andar, correr, ataque, coleta com machado e com picareta × 4 direções) |

Os itens antigos (IDs, valores, bônus, imagens) **não mudaram**: a Espada Simples continua +2 de dano e a Túnica Acolchoada continua +10 de vida.

## 4. Receitas

| # | Receita | Onde | Desenho | Resultado |
|---|---|---|---|---|
| R01 | Tábuas | inventário (e bancada) | 1 Madeira em qualquer célula | 4 Tábuas |
| R02 | Bancada | inventário (e bancada) | 2 × 2 Tábuas | 1 Bancada |
| R03 | Gravetos | **só bancada** | 2 Tábuas, uma em cima da outra | 4 Gravetos |
| R04 | Picareta Simples | só bancada | `PPP` / ` G ` / ` G ` (P = Pedra, G = Graveto) | 1 Picareta |
| R05 | Machado Simples | só bancada | `PP` / `PG` / ` G` (P = Pedra) — **espelhado também vale** | 1 Machado |
| R06 | Espada de Madeira | só bancada | `T` / `T` / `G` (T = Tábua) | 1 Espada de Madeira |
| R07 | Peitoral de Madeira | só bancada | `TTT` / `TGT` / `GTG` | 1 Peitoral |

- Na grade 2 × 2, as receitas da bancada **não são feitas**: duas tábuas em pé mostram "Esta receita precisa da bancada de trabalho."
- A Picareta e o Machado criados são **os mesmos itens** da 0.5 (`basic_pickaxe`, `basic_axe`): mesmo poder de coleta, tipo, SpriteFrames, slot e regras.
- Não há receita da espada de ferro (não existem metais ainda) nem minério novo.

## 5. Mudanças no inventário (janela)
- A janela ficou mais larga (508 × 260) e ganhou, no meio, a coluna **CRIAÇÃO 2x2**: 4 células, seta, slot do resultado (com a quantidade), texto da situação (verde quando dá para criar) e **LIMPAR**.
- Como usar com o dedo (sem arrastar): **toque no item** do inventário e **toque na célula** para colocar 1 unidade. Tocar de novo na célula com o mesmo item retira; tocar com outro item troca. **Tocar de novo no item selecionado desmarca** e, sem item marcado, tocar numa célula cheia também retira. **Toque no resultado** para criar.
- Ao fechar o inventário a grade é esvaziada (os itens nunca saíram dele).
- O detalhe do item mostra "Na grade: N" quando há unidades reservadas.
- Mantidos: 20 slots em 5 colunas, equipar/desequipar, DIVIDIR, AGRUPAR, pendentes e os 3 espaços de equipamento.

## 6. Bancada no mundo

### Colocar
1. Inventário → toque na **Bancada** → **COLOCAR**. A janela fecha e aparece uma **prévia** da bancada, alinhada aos quadrados do chão (32 px), **verde** quando o local serve e **vermelha** quando não serve, com o motivo escrito na barra de baixo.
2. **Toque** (ou arraste o dedo) no chão para mudar o local. Você pode andar com o joystick enquanto isso.
3. **CONFIRMAR** coloca; **CANCELAR** desiste (nada é gasto).

Locais recusados (com a mensagem): fora da área do mapa; obstáculo do mapa (parede, cerca, objeto); muito perto de árvore ou pedra (inclusive tocos, porque a árvore pode voltar); outra estrutura; em cima do jogador; com slime no caminho; longe demais (mais de ~3,5 quadrados do jogador); local que ficaria sem acesso.

A ordem da colocação é segura: confere o local e o item → cria a bancada e registra no estado do mundo → **grava o mundo** → só então **tira 1 bancada do inventário e grava o personagem**. Se a gravação do mundo falhar, a bancada é desfeita e o item continua com você.

### A bancada
- `scenes/structures/workbench.tscn` + `scripts/world/workbench.gd`: corpo sólido pequeno na base (32 × 12 px), área de toque do tamanho do desenho, ordenação por Y pela base (na cena `Entities`, junto do jogador, árvores e slimes), desenho original `assets/world/workbench.png` (48 × 48).
- Bloqueia o jogador e os slimes; a navegação dos slimes (A*) marca a célula dela como sólida.
- Pode haver **várias bancadas**.
- Não há como recolher uma bancada nesta versão (o pedido não incluía; fica para uma próxima).

### Abrir
- Toque na bancada. Prioridade do toque: **inimigo > bancada > árvore/pedra > limpar**.
- Perto (até 48 px da base): abre a janela. Longe: "Aproxime-se da bancada."

## 7. Janela da bancada
- `scenes/ui/crafting_table_window.tscn` + `scripts/ui/crafting_table_window.gd`.
- Título **BANCADA DE TRABALHO**, grade **3 × 3**, seta, resultado com quantidade e texto da receita; **embaixo**, o **INVENTÁRIO** com os 20 slots em 5 colunas. Os textos ficam numa coluna ao lado das grades para tudo caber na altura de 360 px **sem diminuir os slots** (38 px). Tamanho: 380 × 336.
- **Modal:** o fundo escurecido bloqueia toques no mundo, o joystick, o ataque e a coleta; o personagem para (também no teclado). Fecha no **X** ou **Esc**; a grade é esvaziada ao fechar.
- **Uma janela por vez:** inventário, personagem e bancada nunca ficam abertos juntos. Durante o posicionamento as janelas ficam fechadas.
- Usa as mesmas imagens da interface (moldura, slots, botões, fechar, fonte e tema). O mouse funciona como toque no computador.

## 8. Salvamento

### Personagem (`user://save_game.json`)
**Formato inalterado** (versão 2). Os itens novos são IDs normais no inventário. O nome interno do projeto continua o mesmo (mesma pasta de save).

### Mundo (`user://world_save.json`)
- Versão **1 → 2**. Nova seção **`structures`**, separada dos recursos (`nodes`): `{ "workbench_<hora>_<número>": { "type": "workbench", "item_id": "workbench", "x": ..., "y": ..., "placed_at": ... } }`. IDs **únicos e estáveis**; posição em pixels do mundo; `world_id` continua `demo_world`.
- **Arquivo da 0.5.1/0.5.2 (versão 1) é aceito:** os estados das árvores e pedras são preservados e a lista de estruturas começa vazia. Antes de regravar na versão 2, uma cópia é guardada **uma vez** em `user://world_save_v1_backup.json`.
- Estrutura de tipo desconhecido (de uma versão futura) é **preservada** no arquivo; registro incompleto é ignorado com aviso no Output.
- Ordem ao abrir: mapa → árvores → limites → estado do mundo → recursos → **estruturas** (criar, posicionar, registrar) → navegação → interação.
- **Atenção:** depois de abrir a 0.6, o arquivo do mundo passa para a versão 2. Se você abrir a **0.5.2** de novo no mesmo aparelho, ela **não reconhece** a versão 2: guarda uma cópia do arquivo e começa o mundo do zero (as árvores voltam inteiras **na 0.5.2**). A cópia da versão 1 fica guardada. O save do **personagem** continua compatível nos dois sentidos.

## 9. Arte (original, sem imagens de outros jogos)
- Ícones 32 × 32 no estilo dos existentes (contorno escuro, sombra suave): tábuas, graveto, bancada, espada de madeira, peitoral de madeira. Desenho da bancada no mundo (48 × 48) e a seta da grade.
- **Espada de Madeira e Peitoral de Madeira no personagem:** feitos na **mesma oficina e com os mesmos parâmetros do Player 01** usados na 0.5.2 (176 × 152, mesma origem e escala), como **estilos novos**: lâmina larga e sem fio de madeira clara, guarda de madeira escura e cabo com tira de couro; peitoral de **tábuas com costuras horizontais**, ombreiras curtas de tábua, gola e **cinta de couro**. Cada camada tem o próprio SpriteFrames (`player01_wooden_sword_frames.tres`: 16 animações, 84 quadros; `player01_wooden_chestplate_frames.tres`: 24 animações, 124 quadros), com os mesmos nomes, velocidades e repetição das camadas da 0.5.2.
- A armadura e a espada antigas **não foram tocadas**: a oficina com os estilos padrão gera essas camadas **idênticas, pixel por pixel**, às da 0.5.2 (conferido).

## 10. Arquivos

**Novos:** `scripts/crafting/` (4 scripts), `scripts/data/crafting_recipe.gd`, `scripts/ui/crafting_panel.gd` (a grade reaproveitada pelas duas janelas), `scripts/ui/crafting_table_window.gd`, `scripts/ui/inventory_view.gd`, `scripts/world/workbench.gd`, `scripts/world/placement_controller.gd`, `scenes/structures/workbench.tscn`, `scenes/ui/crafting_table_window.tscn`, `data/recipes/` (7 receitas), `data/items/` (5 itens), `assets/items/` (5 ícones), `assets/world/workbench.png`, `assets/ui/craft_arrow.png`, `assets/equipment/player01/wooden_sword/` e `wooden_chestplate/` (10 folhas) e os 2 SpriteFrames.

**Alterados (só acréscimos ou ajustes pequenos):** `item_data.gd` (tipo PLACEABLE e campos de estrutura), `item_database.gd` (busca do item colocável), `inventory.gd` (troca atômica; `remove_item` igual por fora), `game.gd` (`crafting`, `craft_from_grid`, `consume_placed_item`), `inventory_window.gd/.tscn` (grade 2 × 2, COLOCAR), `inventory_slot.gd` (ícone apagado), `hud.gd/.tscn` (janela da bancada, barra de posicionamento, uma janela por vez), `main.gd` (toque na bancada, posicionamento), `world.gd` (estruturas, conferência do local, navegação), `world_state.gd` e `world_state_store.gd` (versão 2), `resource_node.gd` (função que devolve a base do tronco mesmo com toco), `player.gd` e `harvester.gd` (trava enquanto a bancada está aberta), `touch_controls.gd` (arrasto no mundo, soltar tudo), `project.godot` (versão 0.6.0 e descrição; **nome interno igual**).

**Não alterados:** slimes, combate, regras de coleta, árvores e pedras (dados e cenas), paper doll, sprites do personagem, equipamentos antigos, mapa.

## 11. Testes executados (fora da Godot)

- **Verificador de estrutura dos scripts** (indentação, colchetes, inferência de tipo sobre valores indefinidos, chamadas entre scripts): 44 scripts, sem problemas. **Não é o compilador da Godot.**
- **Referências:** todos os caminhos `res://` das cenas, recursos e scripts existem; `load_steps` e ids conferidos; propriedades dos `.tres` contra os scripts.
- **Réplica da lógica em Python** (mesmas regras do GDScript, lendo as 7 receitas e os itens reais do projeto):
  - **65 casos de reconhecimento:** cada receita em **todas as posições** possíveis da grade 2 × 2 e 3 × 3, o machado espelhado, gravetos recusados na 2 × 2 com o aviso "precisa da bancada", 8 desenhos quase certos recusados (material errado, posição errada, incompleto).
  - **Inventário:** 1 Madeira → 4 Tábuas; inventário cheio em que a última madeira libera o espaço (aceito); cheio sem espaço (recusado, **inventário idêntico**); pilha de 97 tábuas sem slot livre (recusado sem perda); material faltando (nada consumido); bancada duas vezes (2 slots); peitoral consome 6 + 3; sequência de 8 criações com **conservação total** dos itens; o número "livre" mostrado é igual ao resultado depois de criar.
  - **Arquivo do mundo:** versão 1 aceita com os recursos preservados; versão 2 com estrutura válida, tipo desconhecido preservado e registros incompletos ignorados; versão futura e outro mundo recusados; posição sobrevive ao JSON.
  - **Validação das receitas:** IDs, itens, tamanhos, letras e desenhos repetidos.
- **Imagens:** as 10 folhas novas conferidas (tamanho, nenhum quadro vazio, **nenhum quadro encostando na borda**); os 2 SpriteFrames conferidos (animações, quadros, regiões dentro da folha, `load_steps`).
- **Composição do paper doll** (corpo da 0.5.2 + peitoral + espada de madeira, na ordem do jogo): **0 pixels diferentes** da referência da oficina em parado, andar e ataque. É a minha montagem, **não o desenho da Godot**.
- **Fonte:** todos os textos novos usam letras que existem na fonte pixel (acentos e "ç" incluídos); larguras dos textos estimadas pela fonte (6 px por letra).
- **Leitura manual** do código novo e alterado. Não houve revisão por outra pessoa.

**Não foi possível testar aqui (depende de você no Godot Android):** abrir e executar o projeto; qualquer toque, janela, layout real na tela, prévia, colisão, Y-Sort, desenho da espada e do peitoral no jogo, salvamento real no aparelho, desempenho.

## 12. Roteiro para testar no aparelho

**Preparação:** corte uma árvore (Machado) para ter Madeira; quebre pedras (Picareta) para ter Pedra.

1. Abra o inventário: a coluna **CRIAÇÃO 2x2** aparece entre os slots e os detalhes. Nada está cortado.
2. Toque na Madeira e numa célula: o resultado mostra **4 Tábuas**; toque no resultado → "Criado: 4x Tábua de Madeira", Madeira −1, Tábuas +4.
3. Toque na Tábua e nas 4 células → **Bancada de Trabalho**; crie → a bancada aparece no inventário.
4. Duas tábuas em pé na 2 × 2 → "Esta receita precisa da bancada de trabalho." Nada é gasto.
5. Feche o inventário com materiais na grade e abra de novo: nada sumiu.
6. Toque na bancada → **COLOCAR**: a prévia aparece na frente do personagem.
7. Mova a prévia para cima de uma árvore, de uma pedra, do personagem, longe demais: fica **vermelha** com o motivo; CONFIRMAR não coloca e nada é gasto.
8. **CANCELAR**: a bancada continua no inventário.
9. Coloque num lugar livre e **CONFIRMAR**: "Bancada de Trabalho colocada.", a bancada some do inventário e fica no chão.
10. Ande em volta: você passa **na frente e atrás** dela e não atravessa. Um slime desvia dela.
11. Toque na bancada de longe: "Aproxime-se da bancada." De perto: abre a janela **BANCADA DE TRABALHO** com o inventário **embaixo** da grade 3 × 3.
12. Com a janela aberta, o joystick, o ataque e os toques no mundo **não** funcionam.
13. Faça **Gravetos**, **Picareta**, **Machado** (e o machado espelhado), **Espada de Madeira** e **Peitoral de Madeira**. Deixe uma receita incompleta ou com material errado: nada é criado nem gasto.
14. Encha o inventário e tente criar algo que não cabe: "Inventário cheio! Libere espaço para criar." e nada some.
15. Feche (X) e reabra a janela.
16. Equipe a **Espada de Madeira**: aparece na mão nas 4 direções, parado, andando, correndo e atacando; o dano sobe +1 (janela do personagem). Desequipe: volta ao inventário.
17. Equipe o **Peitoral de Madeira**: aparece no corpo (inclusive cortando árvore e minerando); a Vida Máxima sobe +5. Desequipe.
18. Feche o aplicativo, abra de novo: a bancada está **no mesmo lugar**, **uma só** (sem duplicar), o inventário certo e as árvores cortadas continuam tocos.
19. Coloque uma segunda bancada: as duas funcionam e as duas voltam depois de reabrir.
20. Regressão: andar, teclado no PC, atacar slimes, XP, inventário (DIVIDIR, AGRUPAR, equipar), espada e túnica antigas, machado, picareta, cortar, minerar, salvamento e pendentes.

## 13. Limitações e decisões
- **Testes na Godot e no Android: nenhum** (ver aviso no topo).
- Cada célula da grade aceita **1 unidade** (a criação consome 1 por célula, como nos jogos do gênero); para criar várias vezes, toque no resultado várias vezes.
- Não há como recolher ou mover uma bancada já colocada.
- Prévia: alinhada à grade de 32 px; a bancada ocupa 1 quadrado. O alcance para colocar é de 112 px e para abrir é de 48 px da base.
- Os avisos no canto superior direito aparecem por baixo do fundo escuro da janela da bancada (o texto da situação dentro da janela mostra o resultado).
- Arte: a espada de madeira de perfil é fina (a lâmina é vista de lado, como a espada de ferro).
- Abrir a 0.5.2 depois da 0.6 no mesmo aparelho reinicia o mundo **na 0.5.2** (ver "Salvamento").
