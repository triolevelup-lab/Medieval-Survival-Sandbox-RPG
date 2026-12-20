# 0.10.7 — Saídas seguras para o save e porta mais leve

O trabalho posterior de [streaming de construções](0107_STREAMING_RELATORIO.md) preserva esta primeira entrega e usa o mesmo número por solicitação da pessoa responsável. Os resultados abaixo se referem à etapa anterior.

Base: `7379027` (0.10.6 com as regras da equipe), na versão completa `claude/exciting-gates-7vdupq`. Feita pelo Claude
a pedido da pessoa responsável ("bora fazer esse negócio de 1 a 4"), a partir das pendências 1 a 4 de
`equipe/PENDENCIAS.md`.

| Pendência | Como era | Como ficou |
|---|---|---|
| 1 | Save da 0.10.4 com um arquivo estragado travava ao atualizar, mesmo com uma cópia boa ao lado | A primeira abertura tenta o `.tmp` e o `.bak` daquele arquivo, com a mesma validação, antes de travar |
| 2 | Com o save travado, o jogador ficava parado, sem saída na tela | Painel "PARTIDA PROTEGIDA" com TENTAR DE NOVO e SAIR DO JOGO, sem apagar nada |
| 3 | Abrir ou fechar uma porta gravava o mundo inteiro na hora | A gravação volta para o intervalo de 0,6 s, como até a 0.10.4 |
| 4 | O teste `cache` falhava às vezes por corrida de tempo | O teste faz o save pendente do personagem antes da janela; o limite não mudou |

Não mudaram:

- os formatos dos arquivos: personagem v2, mundo v4, região v1, índice 1;
- o `config/name`, o `world_id` `demo_world` e os caminhos dos saves;
- a arte;
- a natação;
- a recuperação por gerações dos saves que já passaram pela 0.10.5 ou pela 0.10.6.

## 1. Save antigo com arquivo estragado (pendência 1)

**Como era (0.10.5 e 0.10.6).** O caso é a primeira abertura de uma pasta sem índice de gerações, isto é, um save da
0.10.4 ou anterior. O jogo travava com aviso em duas situações:

- um arquivo principal era inválido;
- um arquivo principal tinha sumido e sobrado o `.bak` ou o `.tmp` dele.

A 0.10.4 se recuperava sozinha pela cópia.

A trava foi uma decisão do Codex na 0.10.5, por coerência. O `docs/0105_ARMAZENAMENTO.md` diz: "Não há como provar
que dois backups independentes da 0.10.4 pertencem à mesma ação". O bug "03. Piso pago perdido" vinha justamente de um
`.bak` do mundo escolhido sem relação com o personagem.

**Como ficou (0.10.7).** A mudança está em `scripts/systems/save_generation.gd`, na função `_adopt`.

1. Para cada arquivo (personagem, mundo e cada região), se o principal for inválido ou não existir, o jogo tenta o
   `.tmp` e depois o `.bak`. A validação é a mesma do `save_schema.gd`: estrutura, ID do mundo e chave da região.
2. Um arquivo ou uma cópia de versão mais nova continua travando, sem mudar nada.
3. Nada é tocado antes de o conjunto inteiro passar na conferência.
4. Depois disso, o principal estragado e as cópias estragadas daquele arquivo são guardados de lado, com o nome
   `<nome>_invalido_<código>.json`. Assim a próxima gravação não escreve por cima deles.
5. A cópia usada continua onde estava, e o conteúdo dela vira o principal. As outras cópias boas também ficam onde
   estavam.
6. A geração inicial (seq 0, operação `legacy`) confirma a cópia pelo SHA-256, como numa adoção normal.
7. Aparece o aviso na tela: "Save antigo com arquivo danificado: foi usada a cópia de segurança dele. A última gravação
   pode ter ficado de fora. Nada foi apagado." Nas regiões aparece também o aviso de região recuperada, que já
   existia.
8. Se nenhuma cópia servir, o jogo trava com as mesmas mensagens de antes, sem mudar nenhum arquivo. Agora o painel da
   pendência 2 aparece.

**O limite.** A 0.10.4 gravava o personagem e o mundo em momentos separados. Uma cópia `.bak` é a gravação anterior
**daquele arquivo**. Por isso a última ação pode ter ficado de fora, e o personagem e o mundo podem ficar uma ação fora
de sincronia. Por exemplo, um piso pago pode já estar descontado no personagem e ainda não existir no mundo.

- É o mesmo risco que a 0.10.4 aceitava.
- A pessoa responsável aprovou a proposta da pendência 1 com esse limite. O aviso na tela diz que a última gravação
  pode ter ficado de fora.
- Saves que já têm índice de gerações (abertos uma vez pela 0.10.5 ou pela 0.10.6) não passam por este caminho.

**Ordem das conferências.** As conferências de "versão mais nova", dos principais e das cópias, agora acontecem antes
das de validade. Quando há mais de um problema ao mesmo tempo, a mensagem da trava pode ser outra da que a 0.10.6
mostraria. Por exemplo, "versão mais nova" em vez de "inválido". Nenhum teste antigo conferia essas mensagens.

## 2. Saída na tela quando o save trava (pendência 2)

**Como era.** Com a sessão travada, o jogo pausava e mostrava um aviso no canto, como "Preserve a pasta para
recuperação". No Android o jogador não acessa a pasta, então ficava parado.

**Como ficou.** Aparece por cima de tudo o painel "PARTIDA PROTEGIDA" (`scripts/ui/save_blocked_panel.gd`). Ele usa a
arte de UI do próprio jogo (`assets/ui/panel_frame.png` e `assets/ui/btn_action.png`), com filtro nearest e sem
redimensionar a arte. O painel mostra:

- o motivo da trava;
- "Nada foi apagado. Os arquivos com problema ficam guardados na pasta do jogo.";
- **TENTAR DE NOVO**: despausa e recarrega a cena. O save é conferido de novo e, se existir, a partida abre pela
  última cópia verificada. Reabrir o jogo já fazia isso desde a 0.10.5; o botão só traz isso para dentro do jogo. Se
  continuar travado, o painel volta.
- **SAIR DO JOGO**: fecha o jogo.

Nenhum dos dois botões apaga ou grava arquivo.

- O painel funciona com o jogo pausado.
- Ele responde ao toque de verdade (`InputEventScreenTouch`), como os outros botões do jogo.
- Aparece quando a partida nem chega a abrir (`scripts/main.gd`).
- Aparece quando trava no meio do jogo (`Game.save_warning`, com o sinal novo `save_blocked`).

A captura `docs/0107_capturas/painel_partida_protegida.png` mostra o painel. Ela foi feita no Linux com xvfb, numa
janela de 1280×720 e com a tela do jogo em 640×360.

## 3. Porta, portão e janela (pendência 3)

**Como era (0.10.5 e 0.10.6).** Cada toque gravava o mundo inteiro na hora (`save_now`) e desfazia a mudança se a
gravação falhasse.

**Como ficou.** O toque muda o estado da peça e marca o mundo como pendente. A gravação vai para o intervalo de 0,6 s
(`_request_save`), como até a 0.10.4.

- Também gravam: outra ação, o autosave, a pausa, a perda de foco, o Voltar e fechar o jogo.
- Se a gravação falhar, o aviso de sempre aparece e a marca continua para a próxima tentativa.
- Porta não gasta nem dá nada, então não existe o risco de cobrar e não gravar. As ações com custo ou recompensa
  continuam confirmando na hora, junto com o personagem.

Muda uma coisa para o jogador: se o jogo for morto à força nos 0,6 s depois do toque, a porta volta ao estado anterior
ao reabrir. Fechar normalmente, pausar ou sair pelo Voltar grava.

**Medição.**

- Máquina: contêiner Linux na nuvem, Intel Xeon @ 2,10 GHz, 4 núcleos visíveis, Godot 4.3 sem janela. **Não é um
  celular.**
- Save: 200 casas (6.001 peças), feito pelo `bp_setup` com o código da 0.10.6.
- Cada rodada usou uma cópia nova da pasta. Rodou uma Godot por vez, alternando as duas versões.

| | 0.10.6 (3 rodadas) | 0.10.7 (3 rodadas) |
|---|---|---|
| Toque na porta (média de 10 toques) | 57,5 / 56,0 / 54,4 ms | 12,4 / 12,1 / 11,5 ms |
| Toque mais lento | 60,4 / 60,5 / 57,3 ms | 14,2 / 14,6 / 13,1 ms |
| Gravações para 10 toques com 0,8 s entre eles | 10 | 10 |
| Gravações para 4 toques seguidos | 4 | 1 |
| Gravação do mundo com a porta mudada (média de 5) | 60,2 / 50,1 / 48,8 ms | 45,2 / 48,5 / 47,3 ms |
| Atualização da navegação (média de 5) | 12,4 / 10,7 / 10,0 ms | 9,8 / 9,8 / 9,6 ms |

Uma primeira bateria, feita antes de acrescentar as duas últimas linhas, deu para o toque 63,5 / 59,3 / 67,0 ms na
0.10.6 e 11,7 / 12,5 / 12,1 ms na 0.10.7.

O que os números dizem:

- O toque ficou cerca de 5 vezes mais leve nesta máquina. O que sobra, cerca de 12 ms, é quase todo a atualização da
  navegação, que o toque já fazia antes.
- **A gravação não sumiu.** Ela custa cerca de 45 a 60 ms nesta máquina com 6.000 peças. Agora acontece 0,6 s depois
  do toque, num quadro só. A diferença é que não fica presa ao toque, e vários toques seguidos viram uma gravação só.
- No celular os números devem ser maiores, e isso **não foi medido** (pendência 5).
- O custo de fundo é o arquivo do mundo com todas as peças. Ele é o assunto do diagnóstico do Codex para regionalizar
  as peças (`docs/0106_RELATORIO.md`, item 39), que **não foi feito nesta versão**.

Como repetir, com `XDG_DATA_HOME`, `XDG_CONFIG_HOME` e `XDG_CACHE_HOME` apontando para uma pasta temporária:

```
godot --headless --path . --script res://tests/world_tests.gd -- --test-saves --phase=clean
godot --headless --path . --script res://tools/world_authoring/benchmark_persistencia.gd -- --test-saves --phase=bp_setup --houses=200
# copie a pasta de dados para cada rodada; em cada cópia:
godot --headless --path . --script res://tools/world_authoring/benchmark_persistencia.gd -- --test-saves --phase=bp_door --out=<arquivo.json>
```

## 4. Teste `cache` (pendência 4)

**Causa.** No começo do jogo, `player._ready` chama `Game.report_health`, que chama `request_save`. Isso agenda o
save do personagem para 0,6 s depois. Às vezes esse save caía dentro da janela em que o teste exige que nenhum arquivo
mude, e criava uma geração `character`. Mudavam `save_game.json`, `index1`, um `save_game.bak` novo e uma réplica nova.
O problema não era o limite do cache.

**Correção, só no teste** (`tests/region_cache_0106.gd`). Antes de cada uma das duas janelas, `_settle_player()` faz
na hora o save do personagem que estiver pendente (`Game.save_now`) e confere que nada ficou pendente.

- Nenhum limite mudou.
- Nenhuma expectativa antiga mudou.
- A fase passa de 14 para 16 conferências.

**Resultado** (Linux, nuvem, cada rodada numa pasta isolada nova):

- o teste antigo falhou em 3 de 3 rodadas nesta sessão (e em 5 de 5 na sessão anterior);
- o corrigido passou em 10 de 10 (16 conferências cada).

## 4a. Ajuste pequeno: as planilhas da 0.10.6

Ao importar o projeto, a Godot transformava `docs/0106_dados/houses.csv` em arquivos de tradução
(`houses.*.translation` e `houses.csv.import`). Esses arquivos ficavam soltos dentro de `docs/`. O problema vinha do
commit `9a9ec34`, da 0.10.6.

- A correção é um `.gdignore` vazio na pasta, igual ao das pastas de capturas. Com ele, a Godot ignora a pasta.
- Conferido numa importação nova: as planilhas ficaram como estavam e nenhum arquivo de tradução apareceu.
- As planilhas continuam abertas pelos links dos documentos. Nada foi apagado.

## 5. Testes

**Onde rodou.**

- Máquina: contêiner Linux na nuvem (Intel Xeon @ 2,10 GHz, 4 núcleos visíveis, 16 GB), Godot 4.3 stable sem janela.
  As fases renderizadas usaram xvfb e OpenGL (Mesa).
- Código: um clone novo do commit `6cda5d1`, que tem todo o código da 0.10.7. Os commits seguintes só mudam
  documentos e o `.gdignore` de `docs/0106_dados`, que foi conferido numa importação à parte (seção 4a).
- Importação: duas vezes. A primeira deu os 7 erros de sempre da fonte; a segunda, 0.
- Pastas XDG isoladas. Nenhum save real foi tocado. Uma bateria por vez.

| Bateria | Resultado |
|---|---|
| Suíte oficial (`tests/run_world_tests.sh`) | 93 processos, todos com código 0. 60 fases com conferências: **1.170 aprovadas, 0 falhas**. Shader da natação renderizado: 0 diferenças. `TOTAL DE FALHAS: 0` |
| Fases novas da 0.10.7 (dentro da suíte oficial) | 13 fases, 115 conferências, 0 falhas |
| Fases antigas (dentro da suíte oficial) | 47 fases, 1.055 conferências, 0 falhas. Inclui `compat0101` e `atlas_optimization_f`, que às vezes oscilam (pendências 7 e 8) e passaram nesta rodada |
| Integridade da 0.10.5 (`tests/run_integrity_0105.py`, sem o privilégio de ignorar permissões) | `PASS integridade 0.10.5`, saída 0. Foram 202 processos da Godot e 152 linhas PASS |
| Streaming da 0.10.6 (`tests/run_streaming_0106.py --suite`) | 7 fases, 206 conferências, 0 falhas: `cache` 16, `chunks` 13, `broken` 4, `pending` 8, `persist0104` 27, `tour` 72, `return` 66 |
| Fase `cache` corrigida, repetida à parte | 10 de 10 rodadas, com 16 conferências cada. A versão antiga do teste falhou em 3 de 3 |

**Fases novas** (`tests/world_tests_0107.gd`). Todas partem do save REAL da 0.10.2, menos `block_midgame`, que parte
de um jogo novo.

| Fase | Conferências | O que prova |
|---|---|---|
| `leg_player` | 11 | Personagem cortado ao meio, `.tmp` bom e `.bak` cortado: abre pelo `.tmp` (XP 37), guarda de lado o principal e o `.bak` estragados, a geração 0 confirma o SHA-256 da cópia e a gravação seguinte funciona |
| `leg_world` | 11 | Mundo sem principal (a 0.10.4 parou entre as duas trocas de nome): abre pelo `.tmp`, mais novo (33 estruturas), e o `.bak` continua onde estava |
| `leg_regions` | 11 | Região cortada com `.tmp` cortado e `.bak` bom, e região sem principal com `.tmp`: abre pelas cópias; cada região avisa uma vez |
| `leg_reopen` | 6, 4 e 6 | Outro processo abre pelo índice, sem recuperar nada de novo; o que foi guardado de lado continua com os mesmos bytes |
| `leg_bad_copy` | 14 | Mundo cortado e `.bak` de outro mundo: trava sem mudar nenhum arquivo nem criar índice. O painel aparece, cabe em 640×360 e responde com o jogo pausado. Com a cópia certa na pasta, TENTAR DE NOVO reabre a partida |
| `leg_future_copy` | 12 | `.bak` de uma versão mais nova: trava sem mudar nada. TENTAR DE NOVO confere de novo, continua travado e o painel volta |
| `leg_bad_orphan` | 12 | Personagem sem principal e só um `.tmp` cortado: trava sem mudar nada. SAIR DO JOGO emite a saída e não mexe em nada |
| `leg_after_quit` | 2 | Outro processo, sem abrir o jogo: nenhum arquivo mudou depois do SAIR DO JOGO |
| `block_midgame` | 16 | Uma região sem nenhuma fonte boa trava a partida no meio do jogo. O painel aparece. TENTAR DE NOVO abre pela última geração verificada, guarda a região estragada de lado e volta a gravar |
| `door_interval` | 7 | O toque na porta não grava na hora; o intervalo grava; fechar o jogo logo depois do toque também grava |
| `door_reopen` | 3 | Outro processo: a porta voltou como ficou |

**Conferência extra com um save gravado pela própria 0.10.4.** O código da 0.10.4 (`5012df5`) gravou um save pela
fase `persist0104`. Ele tem uma casa com 35 estruturas e os `.bak` do personagem, do mundo e de 3 regiões. Em cópias
novas da pasta, a 0.10.7:

- abriu o save intacto sem recuperar nada (3 conferências) e passou na conferência da casa da 0.10.4
  (`persist0104_b`, 9 conferências);
- com o mundo cortado ao meio, abriu pelo `world_save.bak` (9 conferências, 35 estruturas);
- com o personagem cortado, abriu pelo `save_game.bak` (9 conferências);
- com a região `overworld/r_7_20` cortada, abriu pelo `r_7_20.bak` (8 conferências) e passou na conferência da casa
  (`persist0104_b`, 9 conferências).

Nesse save, o `.bak` do mundo e o do personagem eram iguais ao principal. O da região só diferia na hora da gravação
(`saved_at`). Por isso esta conferência **não mostra** a perda da última ação, que continua possível quando o `.bak` é
mais velho. O script dessa conferência foi de uso único e ficou fora do repositório.

Para repetir:

1. Num checkout de `5012df5` (0.10.4), com XDG isolado, rode `world_tests.gd --phase=clean` e depois
   `world_tests_0104.gd --phase=persist0104`.
2. Copie a pasta de dados para cada caso.
3. Corte ao meio o arquivo principal escolhido.
4. Abra com a 0.10.7.

**Não rodaram nesta versão:**

- `soak_0106.gd`: sessão de 10 minutos;
- `traversal_0106.gd`;
- `world_render_0106.gd`;
- o modo de medição do `run_streaming_0106.py`, sem `--suite`.

Nenhum deles faz parte das três baterias oficiais da seção 8 do `AGENTS.md`.

## 6. O que não foi testado

- **Android num aparelho real** (pendência 6): nada desta versão rodou num celular.
- **Medição no celular** (pendência 5).
- **SAIR DO JOGO:** foi testado pelo sinal e pela foto dos arquivos (nenhum mudou). O fechamento do processo não foi
  conferido dentro do teste, porque fecharia o próprio teste.
- **Toque no painel:** os toques foram simulados, entregues ao painel como eventos de toque, no Linux sem janela. Não
  houve toque numa tela de verdade.
- **Save antigo estragado por uma falha de verdade:** os testes partem de saves de verdade (o da 0.10.2 em
  `tests/fixtures/save_0102` e um gravado pela própria 0.10.4) e estragam os arquivos de propósito, só na pasta de
  teste. Nenhum arquivo foi estragado por falta de energia ou por um jogo morto de verdade.

## 7. Arquivos

| Arquivo | O que mudou |
|---|---|
| `scripts/systems/save_generation.gd` | `_adopt` tenta `.tmp` e `.bak`; guarda de lado o principal e as cópias estragadas |
| `scripts/systems/game.gd` | Sinal `save_blocked`; aviso de save antigo aberto pela cópia |
| `scripts/ui/save_blocked_panel.gd` | Novo: painel "PARTIDA PROTEGIDA" |
| `scripts/hud.gd`, `scripts/main.gd` | Mostram o painel |
| `scripts/building/building_system.gd` | `toggle_open` usa `_request_save` |
| `tests/region_cache_0106.gd` | `_settle_player()` antes das duas janelas |
| `tests/world_tests_0107.gd`, `tests/run_world_tests.sh` | Fases novas da 0.10.7 na suíte oficial |
| `tools/world_authoring/benchmark_persistencia.gd` | Fase `bp_door` |
| `docs/0105_ARMAZENAMENTO.md` | Nota da mudança da 0.10.7 na adoção do legado |
| `docs/0106_dados/.gdignore` | A Godot não importa mais as planilhas de medição como traduções |
| `project.godot` | Só `config/version` |
| `README.md`, `CHANGELOG.md`, `CHANGELOG_0107.md`, `docs/0107_RELATORIO.md`, `docs/0107_capturas/` | Documentos da versão |
