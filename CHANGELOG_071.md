# 0.7.1 — Construction Interaction & Hammer Tool

Atualização feita em cima da 0.7.0, sem recriar o projeto. As 51 peças, os 1 046 quadros, as 12 juntas, os custos, os IDs, os sprites do personagem, o mapa e o `config/name` continuam iguais.

> **Aviso honesto:** esta versão **não foi executada na Godot nem num aparelho Android**. Não tenho a engine aqui. O que foi feito fora dela está na seção "Testes realizados". O roteiro da seção "Como testar no aparelho" é para você marcar no celular.

## Resumo do novo jeito de construir

1. **Posicionar:** Bancada de Construção → escolha a peça → CONSTRUIR → toque ou arraste no chão → **CONFIRMAR** (barra de baixo). A barra continua aberta para colocar outra peça igual. **CANCELAR** sai.
2. **Selecionar e se aproximar:** toque na peça colocada (ela aparece como andaime, "em construção"). Aparece um painel no canto de cima/esquerda com o progresso.
3. **Construir com o martelo:** com o **Martelo de Construção** equipado (espaço Ferramenta) e perto da peça, toque em **CONSTRUIR** (no lugar do HARVEST). Cada toque = uma martelada. Com todas as marteladas, a peça fica pronta.

A última peça colocada já fica selecionada quando você sai da barra com CANCELAR.

---

## 1. Correção da barra inferior (CONFIRMAR / CANCELAR)

**O que acontecia na 0.7.0 (a sua captura):** a prévia e a grade apareciam, mas a barra de baixo não.

**Causa encontrada no código:** a barra é montada por código dentro de um nó de interface (`BuildingHud`). Esse nó era esticado para a tela inteira com `set_anchors_preset()` **depois** de já estar na tela. Na Godot 4, essa função mantém o tamanho que o nó já tinha, e ele tinha **0 × 0 no canto de cima/esquerda**. A barra fica presa "embaixo" desse nó, ou seja, embaixo de um ponto no topo da tela: ela era desenhada **acima da tela** (y de -86 a -6). Por isso não aparecia e não recebia toques. Os sinais, as conexões e o `CANCELAR` estavam certos; o problema era só o tamanho do nó.

Também conferi os outros 14 pontos pedidos (sinal `started`, `_on_build_started`, `set_building_mode`, ordem na árvore, registro no `ui_touch`, ação ao soltar o dedo, chegada em `BuildingPlacement.cancel()`): estavam ligados corretamente.

**Correção (`scripts/ui/building_hud.gd`):**
- O nó agora ocupa a tela inteira (âncoras **e** margens: `set_anchors_and_offsets_preset` + valores fixos 0..1). Isso é conferido de novo sempre que a barra de posicionamento, a barra de edição ou a caixa de confirmação aparece.
- A caixa "Tem certeza de que deseja demolir…" e a barra de edição tinham o mesmo problema e foram corrigidas junto.
- Posição na tela de 640 × 360: de x = 125 a 525 e de y = 274 a 354. O joystick termina em x = 114 e o botão de ataque começa em x = 540: nada encobre a barra. Os botões têm 28 px de altura (CONFIRMAR 72 px, CANCELAR 66 px de largura).
- Como o projeto usa o modo de tela `expand`, a barra fica presa ao centro de baixo da tela em qualquer formato de celular.

**CANCELAR:** sempre visível e sempre ativo (mesmo com posição inválida). É o último botão registrado na barra, então tem prioridade de toque. Ao cancelar: some a prévia e a grade, nada é gasto, nada é criado, as setas do teclado são liberadas, a interface normal volta (inventário, personagem, bancadas, árvores, pedras e inimigos) e aparece "Construção cancelada. Nada foi gasto.".

**CONFIRMAR:** fica apagado e **não responde** quando a posição é inválida (o motivo aparece em cima, em laranja). Depois de confirmar, a barra continua aberta para a próxima peça.

## 2. Martelo de Construção (novo item)

| Campo | Valor |
|---|---|
| ID | `construction_hammer` |
| Nome | Martelo de Construção |
| Descrição | Martelo utilizado para montar, ajustar e concluir estruturas. |
| Tipo | Ferramenta (`ItemType.TOOL`) |
| Espaço | Ferramenta (`EquipSlot.TOOL`), o mesmo do machado e da picareta |
| Tipo de ferramenta | `ToolType.HAMMER` |
| Ícone | `assets/items/construction_hammer.png` (32 × 32, novo) |
| Visual no personagem | `assets/tools/player01/player01_hammer_frames.tres` (o que já existia) |

- **Tipo HAMMER:** entrou **no fim** do enum (`NONE, AXE, PICKAXE, HAMMER` = 0, 1, 2, 3). Os números antigos não mudaram, então os saves e os `.tres` antigos continuam valendo. Nome na interface: "Martelo de Construção".
- **Espaço Ferramenta:** equipar o martelo devolve o machado ou a picareta ao inventário (e vice-versa), pelo mesmo sistema de equipamentos de antes.
- **Coleta:** o martelo não corta árvores nem quebra pedras. Com ele equipado, o HARVEST responde "Ferramenta necessária: Machado" (ou Picareta) e o recurso não perde vida.

## 3. Receita do martelo

`data/recipes/r09_construction_hammer.tres`, só na **Bancada de Trabalho** (grade 3 × 3):

```
Pedra
Graveto
Graveto
```

(uma coluna, em qualquer posição da grade). Custo: **1 pedra + 2 gravetos** → 1 Martelo de Construção. Usa o sistema de criação de sempre (consumo tudo-ou-nada, inventário cheio, Livro de Receitas). Como precisa de 3 linhas, **não** aparece no Livro do inventário (2 × 2), só no da bancada. Não repete o desenho de nenhuma outra receita.

## 4. Imagens novas

| Arquivo | O que é |
|---|---|
| `assets/items/construction_hammer.png` | Ícone 32 × 32: cabeça de ferro sólida, cabo de madeira, contorno escuro, mesmas cores do machado e da picareta. |
| `assets/ui/btn_build.png` | Botão CONSTRUIR 64 × 64: o mesmo disco do botão HARVEST, com o martelo no lugar do machado/picareta. |

Nenhuma imagem antiga foi alterada. `Previa_Interface_071.png` (entregue fora do ZIP) mostra a barra e o painel montados com as imagens e a fonte do projeto, **fora da Godot** (não é captura da engine).

## 5. Martelo no personagem (animações)

- A camada extra da 0.7.0 (`BuildToolLayer`), que mostrava o martelo em toda animação de construção mesmo sem martelo, foi **removida**.
- Agora o martelo é desenhado pela camada de ferramenta normal (`ToolLayer`), como o machado e a picareta. Os quadros do martelo só têm `build_down/up/left/right`, então ele **só aparece durante a martelada e só se estiver equipado**. Em idle, walk, ataque e coleta ele não aparece. Machado e picareta não têm quadros `build_`, então somem durante a martelada. A espada continua escondida durante `build_`. Armadura e peitoral de madeira acompanham (já tinham os quadros).
- Animação usada: `build_<direção>` do Player 01 (6 quadros, 10 por segundo, 176 × 152, escala 0,5, deslocamento (0, -20)). Nada mudou nos sprites.
- O personagem vira para a peça (`face_towards`) antes de martelar.

## 6. Seleção de construções inacabadas

Ordem do toque no mundo (`scripts/main.gd`):

1. inimigo (alvo de combate);
2. bancada de trabalho ou de construção;
3. **construção inacabada** (paredes, portas, janelas, pilares, vigas, arcos, cercas e também pisos e telhados, achados pela célula da grade);
4. porta, portão ou janela **pronta** (abre/fecha como antes; uma porta inacabada é selecionada para o martelo e não abre);
5. árvore ou pedra;
6. nada: limpa tudo.

A seleção (`selected_building_structure_id`) continua enquanto você anda, até tocar em outra coisa, a peça ficar pronta, ser demolida, ou você entrar no modo de edição. A peça selecionada fica levemente clareada.

## 7. Botão CONSTRUIR e painel da construção

- `BuildActionButton` em `scenes/ui/hud.tscn`: **mesma posição, tamanho e transparência do HARVEST**, com o texto "CONSTRUIR" embaixo. Sinal novo do HUD: `build_action_pressed`. O HUD só mostra e avisa; quem decide é o `BuildingSystem`.
- **Exclusividade:** construção selecionada → só CONSTRUIR; árvore/pedra selecionada → só HARVEST; nada → nenhum dos dois. Durante as barras de posicionamento/edição, os dois somem.
- **Painel** (`ConstructionPanel`, no mesmo lugar e estilo do painel do recurso): nome da peça, material, barra "Construção: x/y", "Faltam N marteladas", "Ferramenta: Martelo" (verde com martelo, laranja sem) e a situação:
  - "Pronta para construir" (botão aceso);
  - "Equipe o Martelo de Construção" (botão apagado);
  - "Aproxime-se da construção" (botão apagado);
  - "Saia de cima da construção" / "Algo está no caminho" (só na última martelada de peças sólidas, veja o item 10).
- O botão apagado continua tocável: o personagem diz o motivo (ex.: "Equipe o Martelo de Construção no espaço Ferramenta.") e nada avança.
- O painel consulta **só a peça selecionada** a cada quadro (não percorre o mapa).
- No computador: tecla **B** = CONSTRUIR.
- O catálogo da Bancada de Construção mostra quantas marteladas cada peça pede.

## 8. Progresso por martelada

**Dados:** `BuildPieceData` ganhou `@export_range(1, 20) var construction_hits_required: int = 3`, definido em cada um dos 51 `.tres` (nada fixo no código da interface):

| Tipo | Marteladas | Peças |
|---|---|---|
| Piso | 2 | 12 |
| Parede inteira | 3 | 8 |
| Meia parede / parede baixa | 2 | 2 |
| Porta (inclui Portão de Pedra) | 4 | 4 |
| Janela | 3 | 4 |
| Telhado | 3 | 8 |
| Pilar / suporte | 2 | 3 |
| Coluna | 3 | 1 |
| Viga / lintel | 2 | 2 |
| Arco | 4 | 2 |
| Cerca / mureta | 2 | 3 |
| Portão de cerca / de mureta | 3 | 2 |

**Peça (`scripts/building/building_piece.gd`):** a montagem automática por Tween acabou. Funções novas: `begin_manual_construction`, `apply_work_progress`, `get_construction_progress`, `get_construction_ratio`, `is_under_construction`, `finish_construction`, `revert_work_progress`, `reopen_construction`. A peça guarda `construction_progress`, `construction_hits_required` e `state`.

**Estágios visuais:** reaproveitam os 4 quadros de montagem que já existiam (projeto/andaime, ~1/3, ~2/3, quase pronta). Quadro mostrado = parte inteira de (marteladas feitas ÷ total × 4). Exemplos: parede de 3 → 0/3 projeto, 1/3 um terço, 2/3 dois terços, 3/3 desenho final; piso de 2 → projeto, dois terços, final; porta de 4 → os 4 quadros e depois o final. Pisos e telhados voltam ao atlas com as conexões certas quando ficam prontos; paredes, portas e pilares voltam para `h`, `v`, `p` (ou `_closed`).

**Fluxo de uma martelada** (`scripts/building/construction_worker.gd`, novo):
1. confere peça existe, está em construção, martelo equipado, perto (56 px da base física da peça), personagem livre (sem atacar, coletar ou outra martelada);
2. o personagem vira e toca `build_<direção>`, **parado**, sem atacar nem coletar;
3. no **quadro de impacto** (quadro 3 de 0 a 5) o `BuildingSystem.apply_work_to_piece` confere **tudo de novo** (inclusive se o item equipado é mesmo `construction_hammer` e se o jogador está vivo) e soma **1**;
4. grava o mundo; atualiza o desenho e o painel.

Proteções: um toque = no máximo uma martelada; toques e segundo dedo durante a martelada são ignorados; se a animação for interrompida antes do impacto (morte, por exemplo), nada é somado; se a animação não existir, a martelada vale na hora (sem travar); se algo der errado, o personagem é liberado em até 1,2 s. Nada é somado no `_process`.

**Conclusão:** estado COMPLETED, desenho final, colisão ligada, navegação dos slimes atualizada, juntas/conexões e cômodos recalculados, mundo gravado, mensagem "Construção concluída: <nome>!", o botão CONSTRUIR some e a seleção é limpa. (A mensagem usa "Construção concluída" para não errar o gênero de nomes como "Pilar de Madeira".)

## 9. Salvamento do progresso

- Mesmo arquivo (`user://world_save.json`), mesma versão (2), mesmo `world_id`. Save do personagem intocado.
- Cada peça ganhou dois campos: `construction_progress` e `construction_hits_required`.
- Depois de cada martelada válida o mundo é gravado. **Se a gravação falhar**, a martelada é desfeita (progresso e desenho voltam; se era a última, a peça volta a ficar em construção) e aparece "Não foi possível salvar o mundo. A martelada foi desfeita.". Nenhum material é cobrado.
- Ao abrir o jogo, peças com `construction_progress` voltam **em construção**, no mesmo estágio, sem cobrar nada.
- **Registros da 0.7.0** (sem `construction_progress`): ficam **prontos**, como antes (peças que estavam no meio da montagem automática não ficam presas). Eles são regravados já com os campos novos.
- Uma peça pronta nunca volta a ficar incompleta ao carregar.

## 10. Colisão e navegação

- Peça em construção **ocupa o lugar na grade** desde o CONFIRMAR (nada pode ser colocado em cima), mas **não bloqueia o jogador** e **não entra** na navegação dos slimes, nas juntas automáticas nem nos cômodos (telhado transparente).
- Ao ficar pronta: colisão ligada e AStarGrid2D atualizado. Portas e portões só bloqueiam prontos e fechados; janelas prontas bloqueiam; pisos e telhados não bloqueiam.
- Como a última martelada liga a colisão, ela só acontece se ninguém estiver em cima da peça ("Saia de cima da construção." / "Algo está no caminho."), para o personagem ou um slime não ficarem presos dentro da parede.
- Peça em construção não pode ser movida nem girada no modo de edição ("Termine a construção primeiro."); pode ser demolida (devolve 50%, como as prontas).

## 11. Arquivos alterados e novos

Novos: `scripts/building/construction_worker.gd`, `data/items/construction_hammer.tres`, `data/recipes/r09_construction_hammer.tres`, `assets/items/construction_hammer.png`, `assets/ui/btn_build.png`, `CHANGELOG_071.md`.

Alterados: `scripts/ui/building_hud.gd` (correção da barra, CONFIRMAR/CANCELAR), `scripts/hud.gd` e `scenes/ui/hud.tscn` (CONSTRUIR e painel), `scripts/main.gd` (seleção, fluxo, tecla B), `scripts/player.gd` (martelada parada, quadro de impacto, segurança), `scripts/player_visuals.gd` (sem camada extra), `scripts/harvesting/harvester.gd` (sem coleta durante a martelada), `scripts/data/item_data.gd` (HAMMER), `scripts/data/build_piece_data.gd` (marteladas), `scripts/building/building_piece.gd`, `scripts/building/building_system.gd`, `scripts/building/building_autotiler.gd`, `scripts/building/building_placement_controller.gd` (mensagem), `scripts/ui/construction_window.gd` (marteladas no catálogo), os 51 `data/building_pieces/*.tres` (só a linha `construction_hits_required`), `project.godot` (versão 0.7.1), `README.md`, `CHANGELOG.md`.

## 12. Testes realizados (fora da Godot)

- **Verificador estrutural dos 60 scripts** (indentação, blocos, `:=` sobre Variant, chamadas a funções estáticas): OK.
- **Referências** de cenas, recursos e imagens (todos os `res://` existem; imagens com o tamanho esperado): OK.
- **Réplicas em Python** das versões anteriores: criação 2 × 2/3 × 3 (65 casos, incluindo a receita nova sem conflito de desenho), Livro de Receitas, mundo, sistema de construção da 0.7: OK.
- **Teste novo da 0.7.1** (réplica + conferência dos arquivos): reprodução da causa da barra (barra em y negativo na 0.7.0); barra dentro da tela e entre joystick e ataque; botões cabem (400 px); toque em CANCELAR com posição inválida chega ao CANCELAR; CONFIRMAR inválido não age; item, enum, receita (1 pedra + 2 gravetos, só 3 × 3); martelo rejeitado na coleta; quadros do martelo só com `build_`; 51 peças com as marteladas da tabela; marteladas de 1 a 20 terminam no número certo, estágios só avançam e cada martelada muda o desenho em peças de 2 a 4; ordem das verificações; revalidação antes de somar; falha de gravação desfaz; restauração 0.7.0 × 0.7.1 (inclusive números do JSON); CONSTRUIR com a mesma posição do HARVEST; ordem do toque; personagem parado e sem ataque/coleta durante a martelada; versão 0.7.1: OK.

**Não foi feito:** abrir o projeto na Godot, rodar o jogo, tirar captura real da barra e testar no Android. Por isso a correção da barra e o fluxo completo precisam ser confirmados no seu aparelho com o roteiro abaixo.

## 13. Como testar no aparelho (marque no celular)

**A. Cancelar o posicionamento:** Bancada de Construção → parede → CONSTRUIR → a prévia e a **barra de baixo** aparecem, com CONFIRMAR e CANCELAR → CANCELAR → a prévia some, o inventário abre, nada foi gasto. Repita com posição inválida (CONFIRMAR apagado), depois de girar e depois de espelhar.

**B. Fabricar o martelo:** Bancada de Trabalho → Livro de Receitas → o Martelo aparece com 1 pedra + 2 gravetos → fabricar → item no inventário, com ícone, como Ferramenta.

**C. Equipar:** machado → martelo (machado volta) → picareta → martelo (picareta volta) → machado (martelo volta). Nada some nem duplica.

**D. Selecionar:** colocar parede → CONFIRMAR → CANCELAR (a parede já fica selecionada) → tocar nela → painel aparece → longe: "Aproxime-se da construção" e botão apagado → perto: botão aceso. Repita com piso, porta e telhado.

**E. Martelar:** com martelo, CONSTRUIR → o personagem levanta e bate o martelo → o progresso sobe 1 → toques rápidos não somam a mais → até terminar → desenho final, a parede bloqueia, os slimes contornam.

**F. Ferramenta errada:** com machado (e depois picareta) → CONSTRUIR não avança e pede o martelo.

**G. Animações:** martelar nas 4 direções; conferir martelo na mão, armadura/peitoral acompanhando, espada escondida, sem martelo duplicado, volta para idle/walk.

**H. Interrupções:** tocar várias vezes, dois dedos, atacar e coletar durante a martelada, morrer, demolir a peça selecionada, terminar a peça, sair do alcance. Nada pode somar em dobro nem travar.

**I. Salvamento:** colocar parede → uma martelada → fechar o jogo → abrir → continua 1/3 → terminar → fechar e abrir → continua pronta.

**J. Regressão:** Livro de Receitas, criação 2 × 2 e 3 × 3, bancadas, inventário, arma, armadura, machado, picareta, coleta, slimes, combate, XP, pisos, paredes, portas, janelas, telhados, edição, demolição, salvamento.

Se aparecer qualquer erro no painel Output da Godot, me mande o texto.

## 14. Limitações conhecidas

- Não testado na Godot nem no Android (veja o item 12).
- A "captura da barra funcionando" pedida no teste A não pôde ser feita aqui. `Previa_Interface_071.png` é uma montagem fora da engine com as mesmas imagens, fonte e posições.
- A ordem de desenho do botão CONSTRUIR (e do HARVEST) é a de antes: se o inventário estiver aberto por cima, o toque no lugar do botão não age (o HUD ignora), como já acontecia com o HARVEST.
- Peça em construção demolida devolve 50% dos materiais, igual às peças prontas.
- O número do cômodo gravado na hora da conclusão pode ser o de antes (é só informativo e é recalculado ao abrir o jogo).
- Os falsos obstáculos conhecidos do mapa provisório não foram mexidos (fora do escopo).
