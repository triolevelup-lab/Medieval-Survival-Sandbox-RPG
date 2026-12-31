# Pendências da equipe

Bugs conhecidos, ajustes combinados e decisões em aberto. **Qualquer um da equipe pode pegar qualquer item.**

- Item novo vai **no fim da lista**, com o próximo número livre.
- Item resolvido é **marcado**, nunca apagado: `resolvida em AAAA-MM-DD por <Claude|Codex>, commit <hash>`.
- Estados: `aberta`, `em andamento (quem, data)`, `resolvida ...` ou `decisão da pessoa responsável`.

---

### 1. Save da 0.10.4 com arquivo estragado trava o jogo ao atualizar
- **Estado:** resolvida em 2026-12-18 por Claude, commit `70c9e9c` (testes em `bb5c634`)
- **Onde:** `scripts/systems/save_generation.gd`, função `_adopt`.
- **O problema:** ao abrir pela primeira vez um save antigo, sem índice de gerações, o jogo trava com aviso nestes
  casos:
  - um arquivo antigo é inválido;
  - o arquivo principal sumiu e sobrou um `.bak`/`.tmp` (o jogo morreu na hora errada na 0.10.4).

  A 0.10.4 se recuperava sozinha pelo `.bak`/`.tmp`; a versão atual nem tenta.
- **Proposta:** antes de travar, tentar o `.bak`/`.tmp` antigo, com a mesma validação do `save_schema.gd`, e só travar
  se nada servir.
- **Como ficou (0.10.7):** a proposta, aprovada pela pessoa responsável. Na primeira abertura de uma pasta sem índice,
  cada arquivo (personagem, mundo e cada região) com o principal inválido ou ausente tenta o `.tmp` e depois o `.bak`,
  com a mesma validação; só trava se nada servir. Cópia de versão mais nova continua travando, sem tocar em nada. O
  principal e as cópias estragadas daquele arquivo vão para `_invalido_` (nada é apagado), e o aviso na tela diz que a
  última gravação pode ter ficado de fora.
- **Limite aceito:** a 0.10.4 gravava personagem e mundo separados. A cópia `.bak` pode não ter a última ação, e
  personagem e mundo podem ficar uma ação fora de sincronia (o mesmo risco que a 0.10.4 aceitava). Isso revê de
  propósito a trava da 0.10.5 (`docs/0105_ARMAZENAMENTO.md`). Detalhes: `docs/0107_RELATORIO.md`, seção 1, e o diário
  (entrada da 0.10.7).

### 2. Quando trava, o jogador não tem saída dentro do jogo
- **Estado:** resolvida em 2026-12-18 por Claude, commit `6973460` (testes em `bb5c634`)
- **Onde:** `game.gd` (`save_warning` pausa a árvore) e `world.gd` (`_enter_tree`).
- **O problema:** com `session.blocked`, o jogo pausa com uma mensagem como "preserve a pasta". No Android o jogador não
  acessa a pasta, então fica parado até sair uma atualização.
- **Proposta:** oferecer na tela uma saída que não apague nada, por exemplo "abrir pela última cópia verificada". O
  arquivo problemático continua guardado de lado.
- **Como ficou (0.10.7):** painel "PARTIDA PROTEGIDA" (`scripts/ui/save_blocked_panel.gd`), com o motivo da trava e dois
  botões que não apagam nem gravam nada: TENTAR DE NOVO (recarrega a cena e, se existir, abre pela última cópia
  verificada; se ainda travar, o painel volta) e SAIR DO JOGO. Aparece quando a partida nem abre (`scripts/main.gd`) e
  quando trava no meio do jogo (`scripts/hud.gd`, sinal novo `Game.save_blocked`).
- **O que ficou de fora:** sem nenhuma cópia boa, TENTAR DE NOVO trava de novo e só resta SAIR DO JOGO (pendência 16).

### 3. Abrir ou fechar porta grava o mundo inteiro na hora
- **Estado:** resolvida em 2026-12-18 por Claude, commit `ff804ee` (medição na fase `bp_door`, commit `bb5c634`)
- **Onde:** `scripts/building/building_system.gd`, `toggle_open`.
- **O problema:** desde a 0.10.5, a porta chama `save_now()` na hora. Antes ia para o intervalo de gravação, com
  `_request_save`. Com 6.000 peças isso custa 40–55 ms por porta num PC, e mais no celular.
- **Proposta:** porta e janela não gastam nem dão nada, então podem voltar para o intervalo de gravação sem quebrar a
  coerência.
- **Como ficou (0.10.7):** `toggle_open` voltou para `_request_save()` (intervalo de 0,6 s). Medido no contêiner Linux
  da nuvem (Intel Xeon @ 2,10 GHz, 4 núcleos visíveis, Godot 4.3 sem janela; não é celular), com 6.001 peças: o toque
  caiu de 54–67 ms (0.10.6) para 11,5–12,5 ms (médias), e 4 toques seguidos passaram de 4 gravações para 1. A gravação
  do mundo (45–60 ms) não sumiu: acontece 0,6 s depois do toque.
- **Limite aceito:** se o jogo for morto à força nos 0,6 s depois do toque, a porta volta ao estado anterior ao reabrir.
  Fechar normalmente, pausar ou sair pelo Voltar grava.

### 4. Teste `cache` falha por corrida de tempo (defeito do teste, não do jogo)
- **Estado:** resolvida em 2026-12-18 por Claude, commit `16b9dc8`
- **Onde:** `tests/region_cache_0106.gd`, verificação "hashes das projeções, índices e réplicas preservados".
- **O problema:** o timer de 0,6 s do save do personagem (operação `character`) grava no meio da janela em que o teste
  exige que nenhum arquivo mude.
  - Reproduzido em 5 de 5 rodadas em 2026-12-18 (Claude, Linux).
  - O Codex registrou 14/14 na máquina dele.
- **Proposta:** no teste, parar ou esvaziar o timer do personagem antes da janela, ou tirar a foto dos hashes depois
  dele. **Não** mexer no limite nem desativar a verificação.
- **Como ficou:** a causa era o save do personagem agendado no começo do jogo (`player._ready` → `Game.report_health` →
  `request_save`). Só o teste mudou: `_settle_player()` faz o save pendente do personagem antes das duas janelas e
  confere que nada ficou pendente. Nenhum limite nem expectativa antiga mudou; a fase foi de 14 para 16 conferências.
  No Linux da nuvem, o teste antigo falhou em 3 de 3 rodadas e o corrigido passou em 10 de 10 (16 conferências cada).

### 5. Medir a gravação num celular de verdade
- **Estado:** aberta
- **O que fazer:** construir 3.000–6.000 peças e medir:
  - o tempo de colocar uma peça;
  - a martelada;
  - a abertura do jogo;
  - a primeira gravação.

  No PC: 40–55 ms com 6.000 peças. No celular, **não medido**.
- **Observação (2026-12-18, Claude, 0.10.7):** no contêiner Linux da nuvem (Intel Xeon @ 2,10 GHz, 4 núcleos visíveis,
  Godot 4.3 sem janela; não é celular), com 6.001 peças, o toque na porta ficou em cerca de 12 ms (médias de 11,5 a
  12,5 ms; na 0.10.6 eram 54–67 ms). A gravação do mundo, agora adiada 0,6 s, continua em 45–60 ms. No celular,
  continua **não medido**. Na medição no celular, incluir também o toque na porta (no PC, quem mede isso é a fase
  `bp_door` de `tools/world_authoring/benchmark_persistencia.gd`).
- **Observação (2026-12-19, Claude, 0.10.7 com streaming):** fase `bp_door`, a mesma partida de 6.001 peças, 3
  execuções em cada versão, no contêiner Linux da nuvem (Intel Xeon @ 2,30 GHz, 4 núcleos visíveis, 15 GiB, Godot 4.3;
  não é celular):
  - sem streaming (`6cda5d1`): toque médio 8,54 / 8,88 / 9,13 ms; navegação 5,83 / 7,96 / 7,35 ms; gravação adiada
    34,4 / 36,16 / 36,15 ms;
  - com streaming: toque médio 2,14 / 2,23 / 2,16 ms; navegação 1,97 / 1,72 / 1,89 ms; gravação adiada
    34,22 / 34,13 / 32,87 ms;
  - rajada de 4 toques: 1 gravação nas duas versões.

  A máquina é outra que a da observação de 2026-12-18 (2,10 GHz), então não compare os números das duas. Desde
  `955793e`, o `bp_door` grava à parte as peças da grade (`pieces`, 6.001) e as cenas montadas (`resident`, 1). **Ainda
  falta um celular de verdade:** no celular, nada medido.

- **0.10.8, 19/12/2026, Codex.** No teste de 58 viagens com 6.000 peças distantes, a confirmação mediana levou 26,521 ms e a mais lenta 76,088 ms em Linux. A medição no celular continua aberta.

### 6. Android nunca foi testado em aparelho real
- **Estado:** aberta
- **O que fazer:** seguir o roteiro de `docs/0106_TESTES.md` ("Roteiro Android para uma cópia de teste") num aparelho de
  verdade e registrar no diário: modelo, Android e resultados.
- **Observação (2026-12-18, Claude):** a versão de teste para navegador foi aberta só num celular **emulado** no
  Chromium (pendência 14). Isso **não** conta como teste em aparelho real nem como teste do Android.
- **Observação (2026-12-18, Claude, 0.10.7):** a 0.10.7 também não rodou em aparelho real. Duas coisas dela só foram
  conferidas no Linux sem janela e valem olhar no aparelho: o toque de verdade no painel "PARTIDA PROTEGIDA" e o SAIR
  DO JOGO fechando o aplicativo.

- **0.10.8, 19/12/2026, Codex.** A pessoa responsável informou que a saída da água funciona na prática. Sem validação física desta entrega nem APK aqui. [Roteiro](../docs/0108_TESTES.md#teste-manual-no-android).

### 7. `compat0101` às vezes falha (natação, deslocamento em 600 ms)
- **Estado:** aberta (oscilante)
- **Registro:** o Codex registrou em `docs/0106_TESTES.md`: uma falha em cada versão em três pares de repetições.
  Passou na rodada do Claude de 2026-12-18.
- **Proposta:** investigar a dependência do número de passos de física na janela de 600 ms, **sem** mudar limites.
- **Observação (2026-12-18, Claude):** passou também na rodada da 0.10.7 (suíte oficial, Linux da nuvem).
- **Observação (2026-12-19, Claude, 0.10.8):** passou 7/7 na suíte oficial do Codex (0.10.8, AMD; registrado em
  `docs/0108_TESTES.md`) e na do Claude (clone de `754ddd2`, contêiner Linux da nuvem, Intel Xeon @ 2,30 GHz). Continua
  aberta (oscilante).

### 8. `atlas_optimization_f` às vezes falha (posição sub-pixel da câmera)
- 2026-12-19, Codex. Na suíte oficial do clone de `60e4ae5` houve 1.169 aprovações e uma falha em `atlas_optimization_f` na saída do lago azul, com 64 pixels diferentes em quatro posições. Na repetição isolada, tanto a 0.10.6 quanto a entrega passaram em 34/34. A pendência 8 continua aberta. Ver saída literal em [evidências](../docs/0107_STREAMING_EVIDENCIAS.md).
- **Estado:** aberta (oscilante, anterior à 0.10.4)
- **Registro:** item 25.12 de `docs/0104_RELATORIO_PERSISTENCIA_MUNDO.md`. Passou 34/34 na rodada do Claude de
  2026-12-18.
- **Observação (2026-12-18, Claude):** passou também na rodada da 0.10.7 (suíte oficial, Linux da nuvem, fase
  renderizada com xvfb e OpenGL Mesa).
- **Observação (2026-12-19, Claude, 0.10.7 com streaming):** contêiner Linux da nuvem, Intel Xeon @ 2,30 GHz, 4 núcleos
  visíveis, Xvfb e Mesa. Na suíte oficial do clone de `b6393af`, falhou a mesma cena do Codex: "saindo lago azul tunica
  [swim_wade_up 1]: atlas x 0.10.2 = 64 pixels diferentes (4 posições)". Depois, a fase foi repetida do jeito da suíte
  (`clean` antes), alternando as versões:
  - com streaming (`b6393af`): falhou **5 de 5**;
  - sem streaming (`6cda5d1`, a primeira parte da 0.10.7, mesmo código de jogo que `6203ffc`): falhou **4 de 5** e
    passou 1 (34/34);
  - sempre a mesma cena: 4 posições com fração vertical 1,0, de 52 a 64 pixels diferentes.

  Conclusão: a falha vem de antes do streaming e, nesta máquina, ficou quase constante. Na máquina do Codex (AMD), a
  repetição isolada passou 34/34 nas duas versões; na rodada da 0.10.7 de 2026-12-18 (outro contêiner Intel), ela
  tinha passado. **A decisão é da pessoa responsável**, como diz o item 25.12 de
  `docs/0104_RELATORIO_PERSISTENCIA_MUNDO.md`: tornar a cena determinística ou tratar a fração 1,0 como empate. O teste
  não foi alterado.

- **0.10.8, 19/12/2026, Codex.** A suíte em clone de `c1032e5` encontrou 52 pixels em quatro posições ao sair do lago azul. A fase isolada na base `df06a00` encontrou 64 pixels em quatro posições. A repetição isolada da entrega passou em 34/34. O shader passou nos 27 casos. A pessoa responsável aprovou a saída da água no jogo e pediu preservar o comportamento. Não alteramos o teste.
- **Observação (2026-12-19, Claude, 0.10.8):** contêiner Linux da nuvem, Intel Xeon @ 2,30 GHz, 4 núcleos visíveis,
  Xvfb e Mesa 25.2.8 llvmpipe. A suíte oficial do clone de `754ddd2` falhou na mesma cena: "saindo lago azul tunica
  [swim_wade_up 1]: atlas x 0.10.2 = 52 pixels diferentes (4 posições)". O teste não foi alterado. O Codex registrou
  que a pessoa responsável aprovou a saída da água no jogo e pediu para preservar o comportamento. A decisão sobre o
  teste (tornar a cena determinística ou tratar a fração 1,0 como empate) continua com ela. Continua aberta.
- **Observação (2026-12-20, Claude, prévia 0.11.0):** contêiner Linux, Intel Xeon @ 2,30 GHz, 4 núcleos, Xvfb e Mesa
  llvmpipe. Na suíte oficial de um clone da prévia da fauna (`7d95659`, branch `codex/wildlife-ecosystem-0.11.0`), a
  falha de 52 px não apareceu: 1.173/1.173, "TOTAL DE FALHAS: 0". Foi uma rodada só, numa branch que não é a versão
  completa (lá o `world_tests_atlas.gd` ganhou as duas armas novas em `ba6ffaf`, sem mudar tolerância). O teste não
  foi alterado. Continua aberta (oscilante).

### 9. Opção `ignore_save_on_start` não faz mais nada
- **Estado:** decisão da pessoa responsável
- **Onde:** `scripts/data/game_config.gd` e `data/game_config.tres`.
- **O problema:** desde a 0.10.5 a opção é ignorada. Antes ela sobrescrevia o save, o que era perigoso.
- **Decidir:** documentar a opção como desativada, ou fazê-la abrir um personagem novo **sem** apagar o save antigo.
- **Ligada à pendência 16** (2026-12-18): a 16 pergunta se o painel do save travado deve oferecer "começar de novo
  guardando a partida antiga de lado", uma ideia parecida com abrir um personagem novo sem apagar o save antigo.

### 10. Voltar para uma versão anterior perde progresso
- **Estado:** aberta (documentar para quem testa)
- **O problema:** um save da 0.10.5 ou mais nova aberto numa versão anterior grava sem atualizar o índice. Ao voltar
  para a versão nova, o que foi feito na antiga é descartado, porque volta para a última geração confirmada.
- **Proposta:** avisar claramente no README/CHANGELOG e, se possível, a versão antiga não gravar por cima.

### 11. Gravação mais lenta e mais disco que a 0.10.4 (custo da coerência)
- **Estado:** aberta (melhoria possível, sem pressa)
- **O problema:** cada gravação escreve o arquivo principal **e** uma réplica inteira em `generations/`, mais o índice e
  a conferência. Resultado: 2,5 a 3 vezes mais tempo e cerca de 50% a mais de disco que a 0.10.4.
- **Ideia:** estudar como reduzir o custo **sem** perder a garantia de confirmar tudo junto, e medir antes e depois.

### 12. Juntar a versão completa na `main`
- **Estado:** decisão da pessoa responsável: só quando o jogo estiver 100% concluído (respondida em 2026-12-18)
- **O que é:** a `main` ainda está no commit inicial. A versão completa (0.10.6 + regras da equipe) está em
  `claude/exciting-gates-7vdupq`, com o PR #1 aberto para a `main`.
- **Por que importa:** enquanto isso não for feito, uma sessão nova de qualquer uma das IAs que comece pela `main` não
  encontra o jogo nem estas regras.
- **Situação em 2026-12-18 (Claude):** PR #1 conferido pela API do GitHub: aberto e não juntado; `main` em `8cf678e`.
  A pergunta "juntar o PR #1 na `main` e fazer os ajustes das pendências 1 a 4" foi feita à pessoa responsável e ainda
  não tem resposta. Não fazer sem um "sim".
- **Resposta da pessoa responsável (2026-12-18):** não juntar na `main` agora. A `main` só recebe o jogo quando ele
  estiver 100% concluído. Isso virou regra no `AGENTS.md`, seção 2 (commit `7379027`): até lá, a versão completa é a
  branch indicada em `ESTADO_ATUAL.md` (hoje `claude/exciting-gates-7vdupq`), e o PR #1 fica aberto, sem ser juntado.
  A outra parte da pergunta (pendências 1 a 4) foi feita na 0.10.7.
- **Conferido no fechamento da 0.10.7 (2026-12-18, Claude):** PR #1 pela API REST do GitHub: aberto, não juntado, base
  `main`. `origin/main` continua em `8cf678e`.
- **Atualização (2026-12-19, Claude):** a versão completa ficou um tempo na `codex/dynamic-building-streaming-0.10.7`
  (ponta `b6393af`, entrada do Codex de 2026-12-19). A `claude/exciting-gates-7vdupq` trouxe esse trabalho por avanço
  direto (sem conflito, nada descartado) e **voltou a ser a versão completa**, com `955793e`, `8cc0869`, `0abb8c1` e o
  commit do fechamento em cima. A branch do Codex fica como está. PR #1 conferido pela API REST do GitHub neste
  fechamento: aberto, não juntado, base `main`. `origin/main` continua em `8cf678e`.
- **Atualização (2026-12-19, Claude, 0.10.8):** a versão completa ficou um tempo na `codex/world-data-streaming-0.10.8`
  (ponta `754ddd2`, entrada do Codex de 2026-12-19). A `claude/exciting-gates-7vdupq` trouxe esse trabalho por avanço
  direto (sem conflito, nada descartado) e **voltou a ser a versão completa**, com `7b4328b`, `0b1c705` e o commit do
  fechamento em cima. A branch do Codex fica como está. PR #1 conferido pela API REST do GitHub neste fechamento:
  aberto, não juntado, base `main`, cabeça `claude/exciting-gates-7vdupq`. `origin/main` continua em `8cf678e`.
- **O que fazer:** nada, até a pessoa responsável dizer que o jogo está 100% concluído. Não propor juntar.

### 13. Navegador: o jogo não grava ao fechar ou recarregar a aba nem ao perder o foco
- **Estado:** não é do jogo (só da cópia de teste no navegador), desde 2026-12-18, decisão da pessoa responsável
- **Esclarecimento (2026-12-18, decisão da pessoa responsável):** o jogo não é em HTML; a página no navegador é só uma
  cópia de teste para ela ver como o jogo está. O jogo de verdade grava ao sair pelas notificações de sempre
  (`NOTIFICATION_WM_CLOSE_REQUEST`, `NOTIFICATION_WM_GO_BACK_REQUEST`, `NOTIFICATION_APPLICATION_PAUSED` e
  `NOTIFICATION_APPLICATION_FOCUS_OUT`, em `scripts/systems/game.gd` e `scripts/world/world_state.gd`), e isso não
  muda. **Não** mexer no código do jogo por causa da cópia de navegador. A "Ideia" abaixo fica escrita só para o caso
  de a pessoa responsável um dia pedir o jogo no navegador. Para quem usar a cópia de teste: esperar uns 5 segundos
  depois da última ação antes de fechar a aba.
- **Onde:** `scripts/systems/game.gd` e `scripts/world/world_state.gd`, função `_notification` de cada um.
- **O problema:** na versão para navegador (Godot 4.3, modelo web), o jogo grava só nas ações.
  - Para gravar ao sair, os dois arquivos esperam `NOTIFICATION_WM_CLOSE_REQUEST`, `NOTIFICATION_APPLICATION_PAUSED`,
    `NOTIFICATION_APPLICATION_FOCUS_OUT` ou `NOTIFICATION_WM_GO_BACK_REQUEST`. A Godot 4.3 para navegador não envia as
    três primeiras; a quarta é a do botão Voltar do Android.
  - Além disso, o navegador demora para passar o save da memória para o IndexedDB: equipar a espada gravou na memória
    em 0,62 s e chegou ao IndexedDB em 4,34 s (container da nuvem sem placa de vídeo). Recarregar a página 2,5 s
    depois da ação perdeu a mudança.
  - Não é bug do save por gerações: no nativo (Linux, sem janela, pastas XDG isoladas), a mesma ação gravou em 0,6 s e
    continuou equipada ao reabrir.
- **Ideia (sem JavaScript; ainda não testada):** no navegador, tratar também `NOTIFICATION_WM_WINDOW_FOCUS_OUT` em
  `game.gd` e `world_state.gd`. Conferir antes se a Godot 4.3 para navegador envia essa notificação ao perder o foco;
  depois da mudança, medir de novo quanto tempo o save leva até o IndexedDB.
- **Mexe no código do jogo:** só com o "sim" da pessoa responsável.
- **Registro:** diário, entrada de 2026-12-18 "Versão de teste para navegador (HTML) da 0.10.6".

### 14. Navegador: testar o link num celular de verdade e num computador com placa de vídeo
- **Estado:** opcional, só se a pessoa responsável quiser; não é teste do jogo
- **Esclarecimento (2026-12-18, decisão da pessoa responsável):** abrir a cópia de navegador num celular **não** é teste
  do jogo no celular nem do Android. Esses continuam sendo a pendência 5 (medir a gravação num celular de verdade) e a
  6 (Android em aparelho real). Se ela contar um resultado da cópia, registrar no diário como resultado da cópia de
  teste, não do jogo.
- **O que fazer:** a pessoa responsável abre o link da versão de teste (está em `ESTADO_ATUAL.md`, seção "Versão de
  teste para navegador") num celular de verdade e num computador com placa de vídeo. Quando ela contar o resultado,
  registrar no diário: aparelho, sistema, navegador, se carregou, quadros por segundo, se os controles responderam e se
  o save voltou depois de fechar e abrir de novo (esperar alguns segundos depois da última ação antes de fechar, por
  causa da pendência 13).
- **Ainda não testado:** celular de verdade; computador com placa de vídeo; o link aberto dentro do claude.ai; Safari e
  Firefox; sessões longas; se o IndexedDB fica disponível dentro do quadro do claude.ai (se não ficar, o jogo roda, mas
  sem salvar).
- **Até lá:** não dizer que o jogo foi testado no navegador de um aparelho de verdade, nem no celular. O único teste é
  o do container da nuvem sem placa de vídeo (Chromium sem janela, SwiftShader), com um celular **emulado**.

### 15. Regionalizar as peças construídas (custo de fundo da gravação do mundo)
- **2026-12-19, Codex.** O streaming até `60e4ae5` libera as representações. Os registros e a confirmação continuam no mesmo arquivo global. Esta pendência continua aberta. Ver `docs/0107_STREAMING_MEDICOES.md`.
- **Estado:** aberta
- **Onde:** `scripts/world/world_state.gd` (`_structures` e `_structure_json`: hoje todas as peças ficam no arquivo do
  mundo) e `scripts/building/building_system.gd` (restauração das peças).
- **O problema:** com milhares de peças, cada gravação do mundo custa caro. Medido na 0.10.7 (fase `bp_door`, contêiner
  Linux da nuvem, Intel Xeon @ 2,10 GHz, 4 núcleos visíveis; não é celular): 45–60 ms por gravação com 6.001 peças. No
  celular deve ser mais, **não medido** (pendência 5). Desde a 0.10.7 a porta não grava mais no toque (pendência 3),
  mas cada gravação do mundo continua com esse custo.
- **Ponto de partida:** o diagnóstico do Codex em `docs/0106_RELATORIO.md`, item 39. Ele lista o que precisa continuar
  igual: IDs, ocupação, limites da pegada, ligações nas bordas, suporte do teto, portas abertas, obstáculos, interação,
  progresso, inventário e demolição. Uma casa que cruza chunks não pode reaparecer em dobro nem perder a continuidade.
- **Como fazer:** medir antes e depois, na mesma máquina, com as fases `bp_measure` e `bp_door` de
  `tools/world_authoring/benchmark_persistencia.gd`. Cuidado: isso muda onde as peças ficam no save (hoje no arquivo do
  mundo, formato v4), e os saves que já existem têm que continuar abrindo.
- **Ver também:** pendência 11 (custo da gravação por gerações).
- **Registro:** diário, entrada de 2026-12-18 "0.10.7: saídas seguras para o save e porta mais leve".
- **Observação (2026-12-19, Claude, 0.10.7 com streaming):** com o streaming das construções, as cenas das peças
  distantes saem da memória, mas o registro e a gravação do mundo continuam globais. Com 6.000 peças, o arquivo do save
  tem o mesmo tamanho com e sem streaming (5.940.905 bytes). Fase `bp_door`, 6.001 peças, contêiner Linux da nuvem
  (Intel Xeon @ 2,30 GHz, 4 núcleos visíveis; não é celular): a gravação adiada do mundo ficou em 33–36 ms (sem
  streaming 34,4 / 36,16 / 36,15 ms; com streaming 34,22 / 34,13 / 32,87 ms).

### 16. Save travado sem nenhuma cópia boa: oferecer "começar de novo guardando a partida antiga de lado"?
- **Estado:** decisão da pessoa responsável
- **Onde:** `scripts/ui/save_blocked_panel.gd` (o painel "PARTIDA PROTEGIDA", da 0.10.7).
- **O problema:** na 0.10.7, quando não existe nenhuma cópia boa (por exemplo, save antigo com o principal e as cópias
  estragados), o painel aparece, mas TENTAR DE NOVO trava de novo e só resta SAIR DO JOGO. No Android o jogador não
  acessa a pasta, então fica parado até sair uma atualização.
- **Pergunta para a pessoa responsável:** oferecer no painel "começar de novo guardando a partida antiga de lado"?
- **Ligada à pendência 9** (`ignore_save_on_start`).
- **Não fazer sem o "sim" da pessoa responsável. Nunca apagar o save antigo.**
- **Registro:** diário, entrada de 2026-12-18 "0.10.7: saídas seguras para o save e porta mais leve".

### 17. Reduzir o pico de montagem inicial em áreas densas
- **Estado:** aberta (desde 2026-12-19, Codex; streaming até `60e4ae5`)
- **Onde** em `scripts/building/building_stream.gd` e `ChunkManager.load_area_now`.
- Na cidade sintética com 6.000 peças, o maior passo do gerenciador chegou a 131,93 ms no Linux. A caminhada já estabilizada foi medida separadamente. Medir chegada e retomada em aparelho nas pendências 5 e 6.
- Investigar como deixar somente a entrada segura e imediatamente visível na carga síncrona e preparar a periferia por etapas. Não liberar passagem antes das colisões, ignorar apoios distantes ou reduzir a área da câmera.
- Reproduzir com `tests/building_city.gd`. Ver `docs/0107_STREAMING_MEDICOES.md`, seção da cidade.
- **Observação (2026-12-19, Claude):** a linha de estado foi posta no formato padrão (`aberta`), sem mudar o conteúdo.
  O `building_city` não rodou na conferência numa segunda máquina (Intel). O pico de 131,93 ms só foi medido na máquina
  do Codex (AMD).
- **Observação (2026-12-19, Claude, 0.10.8):** o número da 0.10.8 está em `docs/0108_MEDICOES.md`, seção "Verificação
  da diferença de tempo", no parágrafo que começa com "O passeio curto". Na cidade do Codex, um passo do streaming de
  construções, incluindo a chegada antes da janela de quadros, chegou a 235,708 ms na 0.10.7 e a 241,658 ms na 0.10.8
  (máquina AMD do Codex). O documento diz que o orçamento normal de chunks não limita toda a operação síncrona da
  chegada. **Cuidado ao comparar:** o mesmo código de jogo da 0.10.7 (`60e4ae5`) marcou até 131,93 ms no ensaio da
  0.10.7 (`docs/0107_STREAMING_MEDICOES.md`) e 235,708 ms no ensaio da 0.10.8, os dois no AMD do Codex. Compare só
  dentro de cada ensaio. O `building_city` também não rodou na conferência da 0.10.8 no Intel do Claude. Continua
  aberta.

### 18. Conferir a abertura e a recriação do minimapa em aparelho real
- **Estado:** aberta (desde 2026-12-19, Codex, 0.10.8)
- No Linux, a abertura ficou 147 ms mais lenta na mediana em bloco e 69,5 ms mais lenta nos pares alternados. O preparo das quatro fontes levou menos de 1 ms nas cinco rotas. A causa da diferença total está em aberto.
- Em Mesa llvmpipe, após 20 ciclos do diagnóstico, o RSS da nova versão ficou 5,11 MB acima da base apesar da liberação de 5,24 MB no contador de texturas. A diferença apareceu principalmente ao reabrir pela segunda vez. A partida normal não abre o minimapa sozinha.
- Repetir o controle de [medições](../docs/0108_MEDICOES.md) no mesmo aparelho Android e comparar separadamente abertura, desempenho em jogo e memória com o painel fechado. Não inferir economia geral da contagem de texturas. Não alterar arte ou natação para isso.
- **Observação (2026-12-19, Claude):** a linha de estado foi posta no formato padrão, sem mudar o conteúdo.
- **Observação (2026-12-19, Claude, 0.10.8, conferência numa segunda máquina):** contêiner Linux da nuvem, Intel Xeon
  @ 2,30 GHz, 4 núcleos visíveis, 15 GiB, Godot 4.3, Xvfb e Mesa 25.2.8 llvmpipe. **Não é celular.**
  - **Abertura:** pares alternados contra `df06a00`. O tempo é o `open_ms` da fase `bp_measure`, de antes de
    `start_game` até o jogador no ponto inicial (é outro medidor, não o `map_route_0108` do Codex).
    - Sem casas, 6 pares: mediana 756,1 ms (0.10.7) → 732,2 ms (0.10.8). A 0.10.8 foi mais rápida em 5 de 6 pares
      (mediana das diferenças: −23 ms).
    - Com 6.000 peças, 4 pares: mediana 1.169,3 → 1.260,5 ms, mas as diferenças por par foram −12,3; +31,7; −12,6;
      +269,8 ms (mediana +10 ms): sem diferença consistente.
    - **Nesta máquina, a abertura mais lenta (+69,5 ms nos pares do Codex) não se repetiu.**
  - **Minimapa** (`map_controls_0108 --phase=toggle`, 20 aberturas, 3 processos de cada versão, alternados):
    - RSS final 400,23 / 398,35 / 400,23 MB (0.10.7) contra 404,77 / 405,25 / 405,43 MB (0.10.8): cerca de 5,0 MB a
      mais, como o Codex mediu (+5,11 MB).
    - O aumento aparece uma vez só, na segunda abertura. Nas 18 seguintes, o RSS sobe só +0,02 / +0,06 / +0,16 MB. Não
      parece um vazamento que cresce a cada uso.
    - Contador de texturas 5,24 MB menor. Textura presa depois de fechar: 20 de 20 na 0.10.7, 0 de 20 na 0.10.8.
  - Detalhes em `docs/0108_EVIDENCIAS.md`, seção "Conferência numa segunda máquina (Claude, 2026-12-19)".
  - **Continua aberta:** falta o aparelho real (junto das pendências 5 e 6).

### 19. Escolher o estilo da Oficina e validar a montagem por peças antes de refazer o player01

- **Estado:** aberta (desde 2026-12-19, Codex, aguarda a pessoa responsável).
- **Decisão de 2026-12-20.** Usar exclusivamente a [Oficina de personagens 2 do Claude](../docs/REFERENCIA_OFICINA_DE_PERSONAGENS.md).
  A pedido da pessoa responsável, o Codex retirou em `93eb59a` os estudos de `f3d441c`. Eles usavam as
  mesmas letras A, B e C para outros desenhos. A orientação de criar outra cópia da Oficina 1 foi substituída.
- Falta escolher o visual do player01 na Oficina 2. Preservar os 22 corpos, as 276 animações, as 49 receitas,
  as vistas de diagnóstico e o exportador.
- Validar a fenda, as botas, o rosto, o laço e o cabelo em movimento com ordem por direção, balanço determinístico
  e folha de conferência. Testar a exportação por camadas com os pés em (88, 128) e quadro de 176 × 152.
- Aprovar as capturas no cenário antes da troca do player01 e preservar as fontes antigas e a saída da água.
  Se mudar expectativas de `swimanim`, `compat0101` ou `atlas_optimization`, avisar antes, separar o commit
  e explicar cada troca no diário.
- **Observação (2026-12-19, Claude, Oficina 2):** a pessoa responsável terminou, noutro chat, a **Oficina de
  personagens 2** e disse, nas palavras dela: "Pronto terminamos mandei o link e tudo é esse que a gente vai usar
  agora o super HD kkk." A ferramenta foi aceita por ela, em palavras. Os arquivos ficam fora do repositório; sha256,
  link (só ela abre) e o que ela traz estão em `docs/REFERENCIA_OFICINA_DE_PERSONAGENS.md`. A Oficina 1 continua
  guardada, sem mudança.
  - **O que a Oficina 2 já cobre dos critérios desta pendência, segundo o `.md` dela** (não conferido clicando):
    cópia com nome novo, preservando a Oficina 1; setas ◀ ▶; cabelo e roupa em módulos; cores por região; desfazer e
    refazer; receita JSON (`oficina-de-personagens-receita`, versão 1, `receita.json` no ZIP); referência local; saia
    com fenda; bota ajustável; balanço (pêndulo) determinístico; folha de conferência; quadro de 176 × 152 com os pés
    em (88, 128); as 49 roupas prontas continuam no código.
  - **O que o Claude conferiu** (contêiner Linux na nuvem, Intel Xeon @ 2,30 GHz, 4 núcleos, Chromium 158.0.8127.88
    do Playwright sem janela, Node 22.23.5; **não é celular**):
    - o sha256 do HTML é o escrito no `.md`, e o do artefato do link é o do arquivo;
    - as 9 abas abriram com 0 erros, em 1280 × 900 e numa tela de celular simulada (360 × 800);
    - o exportador `tools/oficina_export/` funciona sem mudança. A natação do player01 saiu idêntica byte a byte à da
      Oficina 1 (19 arquivos crus) e igual às fontes do repositório (9 folhas, pixel a pixel, e o
      `swim_metadata.json` inteiro);
    - o player01 em 276 animações × 8 direções × 2 camadas (corpo e armadura acolchoada): 37.568 quadros em cada
      oficina, 0 diferentes, 0 vazios, as mesmas 276 chaves de animação;
    - os 4 recortes do cenário embutidos são idênticos byte a byte às folhas do jogo
      (`assets/world/user_trees/arvores_16_especies.png` e `assets/world/user_stone/rochas_8_tipos.png`). A
      suavização só liga na imagem de referência do aparelho, que não é exportada.
  - **O que ainda falta para resolver esta pendência:**
    - a escolha de estilo da pessoa responsável, registrada;
    - validar as peças novas e o visual novo em movimento (fenda, botas, rosto, laço e cabelo; ordem por direção,
      buracos, peças atravessando);
    - testar o ZIP por camadas e a receita;
    - aprovar as capturas no cenário antes da troca do player01;
    - se mudarem as expectativas de `swimanim`, `compat0101` ou `atlas_optimization`: avisar antes, separar o commit
      e explicar cada troca no diário.
  - **Estilos na Oficina 2.** A é o padrão, B tem contorno de 2 px e cores mais fortes e C usa metade
    da densidade com ampliação de 2×. "Super HD" não indica qual desses estilos usar.
  - **As duas imagens que faltavam** (a folha da guerreira prateada e o print do celular): a pessoa responsável mandou
    as duas num chat do Claude. O texto do Claude para o outro chat pedia para anexá-las lá, mas não há registro de
    que chegaram ao chat que fez a Oficina 2. **Não estão no repositório.** Se o Codex precisar delas, pedir à pessoa
    responsável.
  - **Pergunta feita, sem resposta:** guardar a Oficina 2 (e a 1) dentro do projeto, numa pasta com `.gdignore`? Hoje,
    fora do repositório; só muda com o "sim" dela. Motivo: o link da Oficina 1 parou de abrir, e o da Oficina 2 só
    abre para ela.
  - **Próximo passo:** perguntar à pessoa responsável (a) qual estilo, (b) como ela quer o protagonista novo e (c) em
    qual chat fazer. **Continua aberta.**
- **Nota (2026-12-20, Claude):** em `87aaee1` o Codex reescreveu o começo deste item, pela decisão de usar só a
  Oficina 2: saíram as provas A, B e C de `f3d441c` e a ideia de outra cópia da Oficina 1, e o aviso "nomes iguais
  para coisas diferentes", da observação de 2026-12-19, virou "Estilos na Oficina 2". O texto anterior ficou só no
  histórico (`git show a65fd3b:equipe/PENDENCIAS.md`). O texto do Codex vale e não foi revertido.
  - Na revisão da prévia da fauna (diário, entrada de 2026-12-20 do Claude), o HTML original da Oficina 2 foi usado
    fora do repositório para testar o instalador da fauna. A pergunta de guardar o HTML no projeto, numa pasta que a
    Godot ignora, foi feita de novo à pessoa responsável; a resposta não foi informada até este fechamento.
    **Continua aberta.**


### 20. Unir o painel de fauna à Oficina de Personagens 2 oficial
- **Estado** aberta.
- **2026-12-27, Codex.** O instalador pronto está em `tools/oficina_export/fauna/Integrar-Oficina-2.html` desde 325990e. O painel pode ser aberto sem o gerador humano. Claude tinha o HTML em outra sessão. Falta rodar o teste com OFICINA2 apontando para o original e comparar o humano exportado na cópia. Ver também 19 e 26.
- **Estado no registro inicial** aberta, registrada por Codex em 2026-12-20 na branch da fauna.
- **Onde** `tools/oficina_export/fauna/install.js` e [guia](../docs/0110_OFICINA.md).
- A pessoa responsável confirmou que vale somente a 2. É necessário o arquivo `Oficina_de_personagens_2.html` original ou ZIP com ele. O anexo contém o projeto escrito. O link privado e o histórico consultado não deram acesso ao HTML.
- O painel trabalha em memória isolada e o instalador local confere o SHA-256 documentado. Quando o arquivo chegar, criar uma cópia, testar criação e exportação humana antes/depois, os controles de fauna e ambos os fluxos no celular. Não substituir o original nem recuperar a Oficina 1. A 19 permanece separada.

### 21. Validar custo, arte e comportamento da fauna antes de fechar 0.11.0
- **Estado** aberta.
- **2026-12-27, Codex.** Revisamos os 90 modelos, reexportados em 59cc22b, os controles por toque e a captura do Ancestral em c821009. O clone limpo passou nas nove baterias. Continuam a avaliação no aparelho, a revisão estética pelo proprietário e os alertas de continuidade em [revisão](../docs/0110_REVISAO_AGENTES.md).
- **Estado no registro inicial** aberta, registrada por Codex em 2026-12-20.
- **Onde** [Medições](../docs/0110_MEDICOES.md), [roteiro](../docs/0110_TESTES.md) e `scripts/wildlife`.
- A prévia mediu +43,47 MB de RSS e +396,30 ms na abertura frente à 0.10.8, em Linux. Confirmar no Android, acompanhar os picos de troca de folhas, gravações com muitos registros e sessões longas. Conferir os toques e a leitura dos botões.
- Revisar proporções, transições montado, subida e descida, vista do Slime, perseguição natural, recuperação populacional e atrito da corda contra obstáculos antes de aprovar. Não há APK nem validação em aparelho. Manter a pendência 8 e a cobertura antiga.
- **2026-12-20, Codex, a7be60a.** Perfis de Felipe, André, Mariana e Periquito configurados na branch da fauna. [Procedimento de revisão](ARTE_DA_FAUNA.md). No ensaio de leitura, o cavalo adulto mostrou diferenças na marca branca, na crina e na testa. Conferir as quatro diagonais além das vistas do bestiário. Nenhum modelo ou movimento foi aprovado nesta tarefa. A 21 continua aberta.

**Números 20 e 21 (nota do Claude, 2026-12-20).** Eles existem só na branch da prévia da fauna,
`codex/wildlife-ecosystem-0.11.0`, abertos pelo Codex: 20, "Unir o painel de fauna à Oficina de Personagens 2
oficial"; 21, "Validar custo, arte e comportamento da fauna antes de fechar 0.11.0". Esta lista pula do 19 para o 22
para não repetir números. Quando a prévia for juntada, os dois entram aqui, antes do 22, com o texto de lá
(pendência 29). A revisão do Claude de 2026-12-20 avançou os dois (diário, entrada de 2026-12-20 do Claude).

(Corrigido em 2026-12-20 na branch da fauna. Os itens 20 e 21 estão acima.)

### 22. Folha original do Slime apagada e trocada por uma folha gerada por código, na prévia 0.11.0
- **Estado** resolvida em 2026-12-27 por Codex, commit `59cc22b`.
- **2026-12-27, Codex.** A folha original e a importação foram recuperadas. O pedido de finalização menciona explicitamente o Slime reformulado. Mantivemos em jogo a arte de fauna e as regras históricas, com o original disponível para a decisão visual do proprietário.
- **Estado no registro inicial:** aberta (registrada por Claude em 2026-12-20, na revisão da prévia). A escolha do desenho é da pessoa
  responsável.
- **Onde:** só na branch da prévia, `codex/wildlife-ecosystem-0.11.0` (ponta `ce8bfe4`). **Na versão completa a folha
  continua no lugar.**
- **O que aconteceu:**
  - o commit `3432b00` apagou `assets/enemies/slime_sheet.png` (192 × 224, 6.069 bytes, sha256
    `7a6404a49cdb60d1704d2d6b8388b9449437fdb41c375c0837c26d24a2fb5a7c`) e o `.import` dela;
  - essa folha veio do projeto da pessoa responsável: entrou em `108aca6`, e o `CHANGELOG.md`, na 0.2.0, diz "Arte
    nova do slime (32 × 32) com 7 animações". Tem expressões de raiva e de dor, olhos em X na morte e respingos;
  - `assets/enemies/slime_frames.tres` passou a apontar para `assets/wildlife/green_slime_0.png`, gerada por código
    (`tools/oficina_export/fauna/rig.js`): olhos de ponto, sem expressões, e a morte é uma elipse com um ponto escuro.
    Os 7 nomes de animação e a ordem são os mesmos.
- **Regras em jogo** (`AGENTS.md`, seção 6): "Sem apagar nada" e "Não substitua minhas imagens por desenhos
  genéricos". Não há autorização registrada para a troca.
- **O que fazer:**
  - ao juntar a prévia, **manter** o arquivo `slime_sheet.png`;
  - perguntar à pessoa responsável qual desenho o Slime usa;
  - para recuperar o arquivo: `git show 87aaee1:assets/enemies/slime_sheet.png > assets/enemies/slime_sheet.png`.
- A comparação lado a lado das duas folhas foi mostrada à pessoa responsável; ela fica fora do repositório. Detalhes
  em `docs/0110_REVISAO_CLAUDE.md`, seção "O Slime".

### 23. Registros da fauna crescem sem limite e ficam todos no arquivo mestre
- **Estado** aberta.
- **2026-12-27, Codex.** O cache de a732614 acelerou a gravação com alteração real, de 57,300 para 6,539 ms em 3.000 registros e de 200,738 para 21,764 ms em 10 mil na mesma máquina. O mestre permanece global. Com 6 mil distantes não havia corpos e houve mais 11,36 MB estáticos. Acompanhar crescimento em partidas longas.
- **Estado no registro inicial:** aberta (registrada por Claude em 2026-12-20, na revisão da prévia).
- **Onde:** só na prévia (`codex/wildlife-ecosystem-0.11.0`): os registros `wildlife_v1` no arquivo mestre do mundo
  (`world_save.json`); código em `scripts/wildlife/` (por exemplo, `despawn()` e `snapshot()` em `wildlife.gd`) e em
  `scripts/world/world_state.gd`.
- **O problema:**
  - os registros não saem nunca: animal morto fica com `hp` 0, capim cortado fica para sempre e quase todo animal que
    se moveu ganha registro ao sair da tela (em `despawn()`, basta estar a mais de 0,5 px de casa);
  - todos ficam no mestre, que é reescrito inteiro sempre que fica sujo (no ensaio parado, as 81 gravações da hora
    reescreveram o mestre; ver a 24). Cada registro ocupa cerca de 187 bytes, e o custo de cada gravação cresce
    junto.
- **Medido** (Claude, `docs/0110_revisao_claude/fauna_mestre.gd`; contêiner Linux, Intel Xeon @ 2,30 GHz, 4 núcleos,
  Godot 4.3; **não é celular**). N registros sintéticos, mediana de 9 gravações por processo, 3 processos:

  | Caso | Tamanho do mestre | Gravação com o mestre |
  |---|---:|---|
  | 0.10.8 | 208 B | 1,11 / 1,18 / 0,90 ms |
  | 0.11.0 com 0 registros | 1.643 B | 1,72 / 1,19 / 1,22 ms |
  | 500 registros | 94.533 B | 13,7 / 13,8 / 18,4 ms |
  | 3.000 registros | 561.533 B | 124,5 / 69,4 / 73,1 ms |
  | 10.000 registros | 1.870.533 B | 283,0 / 242,9 / 239,1 ms, e o RSS sobe cerca de 30 MB |

  A gravação só do personagem fica em cerca de 1 ms em todos os casos. A gravação acontece no quadro do jogo; no
  celular espera-se mais, mas **não foi medido**.
- **Sugestão (da revisão; nada decidido):**
  - guardar os registros da fauna por região, como já se faz com o estado dos recursos desde a 0.10.6 (arquivos de
    região). As construções ainda ficam no arquivo do mundo (pendência 15), então a mesma ideia vale para as duas;
  - não registrar animal comum que só passeou;
  - deixar a área se renovar com o tempo (ligado à 28).
- Medir no Android (pendências 5 e 6). Ver também: 24 (gravações com o jogador parado), 15 e 11.

### 24. Arquivo mestre regravado a cada ~45 s com o jogador parado
- **Estado** aberta.
- **2026-12-27, Codex.** Correções em a5ba678 e 1ba0db4. Na repetição de fauna_longa.gd foram 26 regravações do mestre em uma hora simulada a 60 Hz. A observação de 81 foi em outra máquina. Ainda há mudanças de fauna mesmo com o jogador parado. Medir custo no celular.
- **Estado no registro inicial:** aberta (registrada por Claude em 2026-12-20, na revisão da prévia).
- **Onde:** só na prévia: `scripts/wildlife/wildlife.gd`, `snapshot()`, chamada a cada 1 s.
- **O problema:** com o jogador parado, a prévia gravou o mestre 81 vezes numa hora de jogo, contra 1 vez na 0.10.8
  (`docs/0110_revisao_claude/fauna_longa.gd`, passo fixo de 60 Hz; mesma máquina da 23). Nas 3 horas paradas
  (`fauna_ecologia.gd`) foram 244 gravações na floresta e 239 na planície, cerca de 80 por hora.
- **Causa:** o `snapshot()` marca o mestre como sujo quando um animal registrado se mexe, e cada gravação automática
  reescreve o mestre inteiro. Somado à 23, o custo de cada uma dessas gravações cresce com a partida.
- **Sugestão (da revisão; nada decidido):** só sujar o mestre com mudança que importa.

### 25. Montaria: pernas do cavaleiro desenhadas por código e cavaleiro de costas com o cavalo de lado
- **Estado** resolvida em 2026-12-27 por Codex, commit `a5ba678`.
- **2026-12-27, Codex.** A camada sentada e os arreios seguem a orientação da montaria. Há transições de subida e descida. As quatro vistas de tronco continuam compartilhadas entre as oito direções do cavalo. Avaliação visual pelo proprietário na 21.
- **Estado no registro inicial:** aberta (registrada por Claude em 2026-12-20, na revisão da prévia).
- **Onde:** só na prévia: `scripts/wildlife/animal.gd`, função `_rider()` (linhas 209 a 230 em `ce8bfe4`).
- **O problema:**
  - as pernas do cavaleiro são `draw_line` e `draw_rect` (linhas e retângulos de cor), não arte. Isso vai contra a
    regra "nada de placeholder no lugar de arte" (`AGENTS.md`, seção 6). Precisam virar arte de verdade;
  - o cavaleiro usa a pose "parado" do humano na direção do jogador. Com o cavalo de lado, ele aparece de costas.
- O Codex já anotou, na 21 da branch da fauna, que faltam as transições de montar, subir e descer.
- A aprovação da arte é da pessoa responsável.

### 26. Instalador da fauna na Oficina 2: botão que cobre controles no celular e exportador que recusa a cópia
- **Estado** aberta.
- **2026-12-27, Codex.** 59cc22b atualizou o botão e o reconhecimento da cópia. Cinco dimensões passaram no Chromium com controles simulados. Falta verificar o HTML humano real com a versão atual e um celular. O [guia](../docs/0110_OFICINA.md) traz o comando para o original.
- **Estado no registro inicial:** aberta (registrada por Claude em 2026-12-20, na revisão da prévia). Ligada à 20 da branch da fauna.
- **Onde:** o instalador e o painel só existem na prévia (`tools/oficina_export/fauna/`). O
  `tools/oficina_export/fazer_copia_de_trabalho.py` existe nas duas branches e não mudou.
- **O problema:**
  - no Chromium, numa tela de 390 × 790, o botão flutuante "Fauna e monstros" fica por cima de controles da Oficina:
    "Referência ao lado", o seletor de direção e "Lateral", "Coleta com machado", "Gerar PNG 3×" e o seletor de cena;
  - o `fazer_copia_de_trabalho.py` recusa a cópia com fauna ("fim do bloco de script não encontrado"), porque o fim
    do arquivo mudou.
- **Até consertar:** para exportar o player01, usar a Oficina 2 original (sem a fauna).
- Não testado num celular de verdade: só o Chromium simulando 390 × 790.

### 27. Medições da prévia 0.11.0 a corrigir ou confirmar
- **Estado** resolvida em 2026-12-27 por Codex, commit `1ba0db4` (medição do mestre).
- **2026-12-27, Codex.** O ensaio passou a alterar um registro antes de cada confirmação. A [tabela](../docs/0110_MEDICOES.md) distingue o save antigo da regravação com o mestre alterado. Medição em Android segue nas pendências 5, 6, 18 e 21.
- **Estado no registro inicial:** aberta (registrada por Claude em 2026-12-20, na revisão da prévia). Ligada à 21 da branch da fauna.
- **Onde:** `docs/0110_MEDICOES.md` (só na prévia) e `docs/0110_REVISAO_CLAUDE.md` (nesta branch).
- **O que corrigir ou confirmar:**
  - a linha "3.000 distantes", com save de 0,587 ms, não mede o mestre: o `save_ms` é a mediana de 5 gravações, e só
    a 1ª grava o mestre (aqui deu 1,069 ms, pelo mesmo motivo). O custo real dos registros está na tabela da 23;
  - a abertura mais lenta (+396,30 ms no Codex, AMD com 2 núcleos) não se repetiu no Intel do Claude, com 4 núcleos:
    +34,6 ms (0 casas) e +42,6 ms (200 casas), na mediana das diferenças par a par, com muita variação entre os pares;
  - a memória (+43,47 MB no Codex) se repetiu: +43,55 MB (0 casas) e +41,85 MB (200 casas).
- **O que fazer:** repetir abertura, memória e gravação do mestre num aparelho Android (pendências 5, 6 e 18) e
  corrigir ou explicar a linha do `docs/0110_MEDICOES.md`.

### 28. Equilíbrio da fauna a longo prazo (acompanhar; não é defeito confirmado)
- **Estado** aberta.
- **2026-12-27, Codex.** Nove cenários de 60 minutos simulados com amostras aos 10, 30 e 60. Em oito, todas as espécies iniciais tiveram sobreviventes ou reposição. Na caça intensiva, 30 mortes e 25 chegadas, a população local caiu de 10 para 5 sem cavalos e vacas no fim. Houve dez minutos reais de sessão integrada. Ainda faltam 30 e 60 minutos reais.
- **Estado no registro inicial:** aberta (registrada por Claude em 2026-12-20, na revisão da prévia).
- **Onde:** só na prévia: `scripts/wildlife/`.
- **O que preocupa:** pelo código, animal morto não volta a nascer no mesmo lugar (o registro fica com `hp` 0, como
  diz a 23), cada par só tem 1 cria e capim cortado não volta. Numa partida longa com caça, a região tende a esvaziar.
- **O que foi visto** (simulações do Claude, mesma máquina da 23):
  - em 3 horas paradas, a população não acabou: na floresta, 12 → 13 animais (2 mortes por predadores e
    1 nascimento); na planície, 13 do começo ao fim;
  - numa hora andando, o personagem morreu 3 vezes, atacado por animais (na 0.10.8, nenhuma).
- **O que fazer:** acompanhar numa partida longa de verdade, com caça, e mostrar à pessoa responsável junto com a
  prévia.

### 29. Lista para quando a pessoa responsável decidir juntar a prévia 0.11.0 na versão completa
- **Estado** decisão da pessoa responsável.
- **2026-12-27, Codex.** A solicitação atual fechou a numeração em 0.11.0 na branch da fauna. A integração b154443 trouxe a revisão 1b11a11 para a fauna. As duas listas e os dois diários estão preservados. As crases estão corrigidas, as seções 7 e 8 foram atualizadas e o original do Slime foi recuperado. A branch de referência anterior e a main não foram alteradas. Conferir a decisão antes de integrar de volta.
- **Estado no registro inicial:** aberta (registrada por Claude em 2026-12-20, na revisão da prévia). Só começa com a decisão da pessoa
  responsável.
- **O que fazer ao juntar** (`git merge origin/codex/wildlife-ecosystem-0.11.0`, sem descartar nada):
  - manter `assets/enemies/slime_sheet.png` (pendência 22) e usar o desenho que a pessoa responsável escolher;
  - em `equipe/ARTE_DA_FAUNA.md`, trocar os 60 "§" por crases (por exemplo, "§felipe§" vira `` `felipe` ``);
  - decidir o número da versão: o `ESTADO_ATUAL.md` de `87aaee1` dizia "próxima 0.10.9"; a prévia se chama 0.11.0,
    mas o `config/version` dela continua `0.10.8`. Ao fechar a versão, seguir o `AGENTS.md`, seção 4
    (`config/version`, `CHANGELOG_<versão>.md` e `CHANGELOG.md`);
  - juntar os itens 20 e 21 da branch da fauna com estes 22 em diante, sem perder nenhum, e pôr uma nota "(corrigido
    em ...)" na nota sobre os números 20 e 21, acima do 22;
  - `equipe/DIARIO.md`, `equipe/ESTADO_ATUAL.md` e `equipe/PENDENCIAS.md` mudaram nos dois lados: juntar as duas
    versões, sem apagar entrada nem item (`AGENTS.md`, seção 4);
  - atualizar a linha "Branch de desenvolvimento da fauna" do `README.md`;
  - no `AGENTS.md`, a prévia traz a seção nova "Revisão da arte dos bichos". As seções 7 (mapa do jogo) e 8 (como
    rodar os testes) ainda não falam da fauna; para a 0.10.7 e a 0.10.8 elas foram atualizadas ao juntar;
  - rodar todas as baterias (`AGENTS.md`, seção 8) e as da fauna (`tests/run_wildlife.py`, com `--journey`,
    `--shutdown`, `--gallery` e `--perf`, e `tests/test_revisao_fauna.py`).
- **Observação sobre os agentes de arte no Claude Code:** os perfis André e Periquito só têm Read, Glob e Grep. Eles
  veem imagens paradas, mas não reproduzem animação. Periquito vai precisar de sequências de quadros com os tempos,
  que o fluxo já pede. O pacote externo `Arte-e-Bestiario.zip` (referências `Conceitos/*.png`) não está na sessão do
  Claude; sem ele, o Claude não conduz o fluxo de arte.

### 30. Arquivar a evidência externa da 0.11.0
- **Estado** aberta, registrada por Codex em 2026-12-27.
- O terminal ficou indisponível entre a validação de c821009 e o fechamento da documentação. O código e os testes estão publicados. As pranchas disponibilizadas em 99fb7db vieram do gerador e o instalador em 325990e foi reempacotado.
- Recuperar do ambiente da execução o pacote de vídeo, capturas reais da Godot, saídas brutas e fichas das revisões se ficar acessível. A história das revisões está resumida em [0110_REVISAO_AGENTES.md](../docs/0110_REVISAO_AGENTES.md). Os dados de medições antigos da pasta 0110_dados não representam a rodada final.
- Na falta do pacote, [repetir os ensaios](../docs/0110_TESTES.md) em ambiente isolado. Identificar como uma nova rodada. As fichas individuais do fluxo de arte não devem ser inferidas só das imagens ou da tabela.

### 31. Preservar o alcance do mundo original nos mapas por semente
- **Estado** aberta, Codex, 2026-12-29. A 0.11.0 está acessível pelo menu. Nos mundos novos, construção, captura, fauna e combate têm alcance menor. Avaliar a integração por sistema, sem substituir a cena original nem converter saves do proprietário sem autorização.
- Manter o player01, o avião e os controles originais. Usar a Oficina 2 oficial quando o HTML externo estiver disponível. As ferramentas da fauna permanecem em tools/oficina_export/fauna.
- Em 2026-12-31 (Codex, 5817f7a) avançaram materiais, construção por célula, armas, escudos, magia e visual do personagem. O sistema modular completo e os cercados com domesticação continuam no mundo original. Manter esta pendência aberta.

### 32. Desempenho durante exploração e no celular
- **Estado** aberta, Codex, 2026-12-29. No Linux com janela, o mapa pequeno usou 319,90 MB de RSS no ponto inicial. O quadro mediano levou 22,30 ms, acima dos 11,37 ms do clássico direto. Repetir em aparelho real, incluindo sessão longa, mudanças de bloco, densidade, aquecimento e uso de bateria. Ver [método](../docs/BRUMA_TESTES.md).
- Em 2026-12-31 (Codex), a rodada inicial da oficina acrescentou 1,71 MB de memória estática e 5,02 MB à mediana do RSS. A variação entre processos foi maior. Na rodada de cinco pares com o comparador, o RSS mediano aumentou 6,14 MB e houve um quadro de 114,17 ms. Ver a [comparação com a revisão final](../docs/BRUMA_MATERIAIS.md#validação). Permanecem os testes em aparelho.

### 33. Validar co-op local e gravações por semente
- **Estado** aberta, Codex, 2026-12-29. O ensaio com dois processos locais passou. Faltam celulares distintos, até quatro jogadores, congestionamento, desconexões e uma bateria de interrupção de gravações no formato novo. A equipe compartilha bolsa, vida e progressão. A partida histórica permanece independente.
- Em 2026-12-31 (Codex, 5817f7a), VSP2 passou com dois processos, comandos de mapa ou magia antigos recusados, sincronização de equipamento, guarda e devolução do material. A rede requer a mesma versão em ambos os participantes. Permanecem os testes entre celulares e as falhas induzidas de escrita.

### 34. Balanceamento de itens e progressão arcana
- **Estado** aberta, Codex, 2026-12-31. As 32.832 receitas de equipamento compartilham 18.377 conjuntos de atributos, além dos efeitos por forma e runa. Medir tempo de aquisição por bioma, ganho de XP, escolhas dominantes, tempo para evoluir na árvore e efeitos acumulados em campanhas de sobrevivência. Os testes atuais conferem as regras e o cálculo dos custos.
