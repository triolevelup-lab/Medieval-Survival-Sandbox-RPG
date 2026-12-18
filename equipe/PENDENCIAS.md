# Pendências da equipe

Bugs conhecidos, ajustes combinados e decisões em aberto. **Qualquer um da equipe pode pegar qualquer item.**

- Item novo vai **no fim da lista**, com o próximo número livre.
- Item resolvido é **marcado**, nunca apagado: `resolvida em AAAA-MM-DD por <Claude|Codex>, commit <hash>`.
- Estados: `aberta`, `em andamento (quem, data)`, `resolvida ...` ou `decisão da pessoa responsável`.

---

### 1. Save da 0.10.4 com arquivo estragado trava o jogo ao atualizar
- **Estado:** aberta
- **Onde:** `scripts/systems/save_generation.gd`, função `_adopt`.
- **O problema:** ao abrir pela primeira vez um save antigo, sem índice de gerações, o jogo trava com aviso nestes
  casos:
  - um arquivo antigo é inválido;
  - o arquivo principal sumiu e sobrou um `.bak`/`.tmp` (o jogo morreu na hora errada na 0.10.4).

  A 0.10.4 se recuperava sozinha pelo `.bak`/`.tmp`; a versão atual nem tenta.
- **Proposta:** antes de travar, tentar o `.bak`/`.tmp` antigo, com a mesma validação do `save_schema.gd`, e só travar
  se nada servir.

### 2. Quando trava, o jogador não tem saída dentro do jogo
- **Estado:** aberta
- **Onde:** `game.gd` (`save_warning` pausa a árvore) e `world.gd` (`_enter_tree`).
- **O problema:** com `session.blocked`, o jogo pausa com uma mensagem como "preserve a pasta". No Android o jogador não
  acessa a pasta, então fica parado até sair uma atualização.
- **Proposta:** oferecer na tela uma saída que não apague nada, por exemplo "abrir pela última cópia verificada". O
  arquivo problemático continua guardado de lado.

### 3. Abrir ou fechar porta grava o mundo inteiro na hora
- **Estado:** aberta
- **Onde:** `scripts/building/building_system.gd`, `toggle_open`.
- **O problema:** desde a 0.10.5, a porta chama `save_now()` na hora. Antes ia para o intervalo de gravação, com
  `_request_save`. Com 6.000 peças isso custa 40–55 ms por porta num PC, e mais no celular.
- **Proposta:** porta e janela não gastam nem dão nada, então podem voltar para o intervalo de gravação sem quebrar a
  coerência.

### 4. Teste `cache` falha por corrida de tempo (defeito do teste, não do jogo)
- **Estado:** aberta
- **Onde:** `tests/region_cache_0106.gd`, verificação "hashes das projeções, índices e réplicas preservados".
- **O problema:** o timer de 0,6 s do save do personagem (operação `character`) grava no meio da janela em que o teste
  exige que nenhum arquivo mude.
  - Reproduzido em 5 de 5 rodadas em 2026-12-18 (Claude, Linux).
  - O Codex registrou 14/14 na máquina dele.
- **Proposta:** no teste, parar ou esvaziar o timer do personagem antes da janela, ou tirar a foto dos hashes depois
  dele. **Não** mexer no limite nem desativar a verificação.

### 5. Medir a gravação num celular de verdade
- **Estado:** aberta
- **O que fazer:** construir 3.000–6.000 peças e medir:
  - o tempo de colocar uma peça;
  - a martelada;
  - a abertura do jogo;
  - a primeira gravação.

  No PC: 40–55 ms com 6.000 peças. No celular, **não medido**.

### 6. Android nunca foi testado em aparelho real
- **Estado:** aberta
- **O que fazer:** seguir o roteiro de `docs/0106_TESTES.md` ("Roteiro Android para uma cópia de teste") num aparelho de
  verdade e registrar no diário: modelo, Android e resultados.
- **Observação (2026-12-18, Claude):** a versão de teste para navegador foi aberta só num celular **emulado** no
  Chromium (pendência 14). Isso **não** conta como teste em aparelho real nem como teste do Android.

### 7. `compat0101` às vezes falha (natação, deslocamento em 600 ms)
- **Estado:** aberta (oscilante)
- **Registro:** o Codex registrou em `docs/0106_TESTES.md`: uma falha em cada versão em três pares de repetições.
  Passou na rodada do Claude de 2026-12-18.
- **Proposta:** investigar a dependência do número de passos de física na janela de 600 ms, **sem** mudar limites.

### 8. `atlas_optimization_f` às vezes falha (posição sub-pixel da câmera)
- **Estado:** aberta (oscilante, anterior à 0.10.4)
- **Registro:** item 25.12 de `docs/0104_RELATORIO_PERSISTENCIA_MUNDO.md`. Passou 34/34 na rodada do Claude de
  2026-12-18.

### 9. Opção `ignore_save_on_start` não faz mais nada
- **Estado:** decisão da pessoa responsável
- **Onde:** `scripts/data/game_config.gd` e `data/game_config.tres`.
- **O problema:** desde a 0.10.5 a opção é ignorada. Antes ela sobrescrevia o save, o que era perigoso.
- **Decidir:** documentar a opção como desativada, ou fazê-la abrir um personagem novo **sem** apagar o save antigo.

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
- **Estado:** decisão da pessoa responsável
- **O que é:** a `main` ainda está no commit inicial. A versão completa (0.10.6 + regras da equipe) está em
  `claude/exciting-gates-7vdupq`, com o PR #1 aberto para a `main`.
- **Por que importa:** enquanto isso não for feito, uma sessão nova de qualquer uma das IAs que comece pela `main` não
  encontra o jogo nem estas regras.
- **Situação em 2026-12-18 (Claude):** PR #1 conferido pela API do GitHub: aberto e não juntado; `main` em `8cf678e`.
  A pergunta "juntar o PR #1 na `main` e fazer os ajustes das pendências 1 a 4" foi feita à pessoa responsável e ainda
  não tem resposta. Não fazer sem um "sim".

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
