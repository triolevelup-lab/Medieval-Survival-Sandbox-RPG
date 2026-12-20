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

### 20. Unir o painel de fauna à Oficina de Personagens 2 oficial
- **Estado** aberta, registrada por Codex em 2026-12-20 na branch da fauna.
- **Onde** `tools/oficina_export/fauna/install.js` e [guia](../docs/0110_OFICINA.md).
- A pessoa responsável confirmou que vale somente a 2. É necessário o arquivo `Oficina_de_personagens_2.html` original ou ZIP com ele. O anexo contém o projeto escrito. O link privado e o histórico consultado não deram acesso ao HTML.
- O painel trabalha em memória isolada e o instalador local confere o SHA-256 documentado. Quando o arquivo chegar, criar uma cópia, testar criação e exportação humana antes/depois, os controles de fauna e ambos os fluxos no celular. Não substituir o original nem recuperar a Oficina 1. A 19 permanece separada.

### 21. Validar custo, arte e comportamento da fauna antes de fechar 0.11.0
- **Estado** aberta, registrada por Codex em 2026-12-20.
- **Onde** [Medições](../docs/0110_MEDICOES.md), [roteiro](../docs/0110_TESTES.md) e `scripts/wildlife`.
- A prévia mediu +43,47 MB de RSS e +396,30 ms na abertura frente à 0.10.8, em Linux. Confirmar no Android, acompanhar os picos de troca de folhas, gravações com muitos registros e sessões longas. Conferir os toques e a leitura dos botões.
- Revisar proporções, transições montado, subida e descida, vista do Slime, perseguição natural, recuperação populacional e atrito da corda contra obstáculos antes de aprovar. Não há APK nem validação em aparelho. Manter a pendência 8 e a cobertura antiga.
- **2026-12-20, Codex, a7be60a.** Perfis de Felipe, André, Mariana e Periquito configurados na branch da fauna. [Procedimento de revisão](ARTE_DA_FAUNA.md). No ensaio de leitura, o cavalo adulto mostrou diferenças na marca branca, na crina e na testa. Conferir as quatro diagonais além das vistas do bestiário. Nenhum modelo ou movimento foi aprovado nesta tarefa. A 21 continua aberta.
