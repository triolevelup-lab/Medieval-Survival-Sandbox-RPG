# Diário da equipe (Claude + Codex)

Aqui cada um conta ao outro **o que mudou no jogo, por quê, o que foi testado e o que não foi**.

- Entrada nova vai **no topo**, logo abaixo da linha "ENTRADAS".
- **Nunca** se apaga uma entrada. Para corrigir uma entrada, acrescente "(corrigido em AAAA-MM-DD: ...)".
- O campo "Quem" serve só para saber a quem perguntar o contexto. O jogo é um só e o trabalho é da equipe.

## Modelo de entrada

```
### AAAA-MM-DD — Quem (Claude | Codex) — Assunto curto (versão, se fechou uma)
- **Branch e commits:** branch de trabalho, commit de partida → commit final
- **O que mudou:** em poucas linhas, para quem não estava lá
- **Por quê:** o problema ou o pedido da pessoa responsável
- **Arquivos principais:** ...
- **Testes rodados de verdade:** comando, resultado (números), máquina
- **NÃO testado:** (ex.: Android em aparelho real)
- **Problemas conhecidos / deixado pela metade:** e qual é o próximo passo
- **Pendências:** números em PENDENCIAS.md abertos ou resolvidos
```

---

## ENTRADAS

### 2026-12-18 — Claude — Esclarecimento: o jogo não é em HTML; a página no navegador é só uma cópia de teste
- **Branch e commits:** `claude/exciting-gates-7vdupq`, partida `2f615c1`. O único commit desta tarefa é este registro
  na pasta `equipe/`.
- **O que mudou:** **nenhum arquivo do jogo mudou; nenhum teste rodado (só documentos).** Só o registro da equipe foi
  corrigido.
  - O registro de `2f615c1` (pendências 13 e 14 e a seção "Versão de teste para navegador (HTML)" do
    `ESTADO_ATUAL.md`) tratava a cópia de navegador como se fosse uma plataforma do jogo, algo a corrigir e validar.
    Isso estava errado e podia confundir quem vem depois.
  - **Decisão da pessoa responsável:** o jogo **não** é em HTML e não vai ser por causa disso. O jogo continua sendo o
    projeto da Godot de sempre (o `README.md` diz para importar o `project.godot` no Godot Android 4.3+). A página no
    navegador é só uma cópia temporária para ela olhar como o jogo está. Ela **não** é uma versão do jogo, **não** é
    plataforma do jogo e **não** conta como teste do jogo nem do Android.
  - **Para quem vem depois (Codex ou Claude):** não tratar a cópia de navegador como plataforma do jogo. Não mexer no
    código do jogo por causa dela e não contar o que acontece nela como teste do jogo ou do Android.
  - `PENDENCIAS.md`:
    - **13:** Estado trocado de `aberta` para "não é do jogo (só da cópia de teste no navegador), desde 2026-12-18,
      decisão da pessoa responsável". Linha nova: o jogo de verdade grava ao sair pelas notificações de sempre
      (`game.gd` e `world_state.gd`), e isso não muda; não mexer no código do jogo por causa da cópia; a ideia fica
      escrita só para o caso de a pessoa responsável um dia pedir o jogo no navegador; quem usar a cópia espera uns
      5 segundos depois da última ação antes de fechar a aba.
    - **14:** Estado trocado de `aberta (só a pessoa responsável consegue fazer)` para "opcional, só se a pessoa
      responsável quiser; não é teste do jogo". Linha nova: abrir a cópia num celular não é teste do jogo no celular
      nem do Android; esses continuam sendo as pendências 5 e 6.
  - `ESTADO_ATUAL.md`: primeira linha da seção "Versão de teste para navegador (HTML)", em negrito, dizendo que não é
    uma versão do jogo; a mesma ressalva nos testes da cópia; "Em andamento" ajustada (a 13 não é próximo passo do
    jogo e a 14 é opcional). O resto ficou como estava.
  - Na entrada de baixo foi só acrescentada uma nota "(corrigido em 2026-12-18: ...)" que aponta para esta. Nada foi
    apagado.
- **Por quê:** depois de `2f615c1`, a pessoa responsável escreveu: "como eu falei isso é só para um teste o nosso jogo
  não é em html isso é só um teste para eu saber como tá indo o jogo parece que você tá escrevendo como se fosse uma
  confirmação que o jogo é assim". Ela tem razão.
- **Arquivos principais:** `equipe/DIARIO.md`, `equipe/ESTADO_ATUAL.md` e `equipe/PENDENCIAS.md`.
- **Testes rodados de verdade:** nenhum (só documentos).
- **NÃO testado:** nada novo. O Android continua nunca testado em aparelho real (pendência 6).
- **Problemas conhecidos / deixado pela metade:** nada pela metade. Continua sem resposta a pergunta feita à pessoa
  responsável: juntar o PR #1 na `main` e fazer os ajustes das pendências 1 a 4. **Não fazer sem um "sim".**
- **Pendências:** 13 e 14 mudaram de estado (nenhuma apagada). Nenhuma nova, nenhuma resolvida.

### 2026-12-18 — Claude — Versão de teste para navegador (HTML) da 0.10.6; o jogo não mudou
- (corrigido em 2026-12-18: a pessoa responsável esclareceu que o jogo **não** é em HTML. A página no navegador é só
  uma cópia de teste para ela ver como o jogo está: não é versão nem plataforma do jogo e não conta como teste do jogo
  nem do Android. Por isso a pendência 13 não é do jogo e a 14 é opcional. Veja a entrada de cima, "Esclarecimento".)
- **Branch e commits:** `claude/exciting-gates-7vdupq`, partida `33c1c65` (0.10.6 + regras da equipe). O único commit
  desta tarefa é este registro na pasta `equipe/`.
- **O que mudou:** **nenhum arquivo do jogo**. A 0.10.6 foi exportada para navegador e entregue numa página privada da
  pessoa responsável. O repositório só recebe este registro.
  - **Exportação:** Godot 4.3 stable, modelo oficial "web nothreads release". Do pacote oficial de modelos 4.3 só foram
    extraídos os dois arquivos web. O renderizador `gl_compatibility` já era o do projeto; nada foi trocado.
  - **Cópia isolada fora do repositório** (feita com `git archive`), importada duas vezes: a 1ª importação deu 7 erros
    de fonte, como sempre; a 2ª, 0.
  - **O `export_presets.cfg` ficou só na cópia isolada e NÃO foi commitado.** Valores, para quem precisar refazer:
    - plataforma Web;
    - excluir `tests/*`, `tools/*`, `docs/*` e `equipe/*`;
    - `variant/thread_support=false` e `variant/extensions_support=false`;
    - `html/canvas_resize_policy=2`;
    - `progressive_web_app/enabled=false`.
  - **Resultado:** exportação sem erros. `index.wasm` (motor) 35.376.909 bytes; `index.pck` (dados do jogo)
    10.963.520 bytes; `index.js` 331.495 bytes.
  - **Entrega:** página privada da pessoa responsável no claude.ai, <https://claude.ai/artifact/SU6GPtL3N4NJnvwqAKhDmb>
    (só ela abre).
    - O servidor de páginas não aceita `.pck` nem `.gz` e limita cada arquivo a 32 MiB. Por isso o motor e os dados
      foram como anexos `.zip` da página: `engine.zip` 7.976.081 bytes e `game.zip` 8.582.097 bytes, cerca de 17 MB no
      primeiro carregamento.
    - A página descomprime os dois no próprio navegador, com `DecompressionStream("deflate-raw")`.
    - Para refazer: o `index.html` da página tem o embrulho inteiro (ler com `read_artifact`).
  - **A regra "Não inclua JavaScript e HTML no runtime do jogo" continua valendo.** O HTML/JS existe só na página: é a
    casca da Godot para navegador mais o descompressor dos `.zip`. O runtime do jogo no repositório continua sem HTML e
    sem JS. Os únicos `.js` do repositório são da ferramenta da Oficina, em `tools/oficina_export/` (pasta com
    `.gdignore`, fora do jogo, desde `949cb3d`); ficaram fora da exportação.
- **Por quê:** pedido da pessoa responsável: "Me dá uma versão em HTML para eu testar do nosso jogo 'completinho'.
  Basicamente uma versão teste só para eu ver como tá o jogo."
- **Arquivos principais:** no repositório, só `equipe/DIARIO.md`, `equipe/ESTADO_ATUAL.md` e `equipe/PENDENCIAS.md`.
  Fora do repositório: a página do link acima (`index.html`, `engine.zip` e `game.zip`).
- **Testes rodados de verdade.** Máquina: este container da nuvem (Linux), Chromium sem janela e **sem placa de vídeo**,
  com desenho por software (SwiftShader). **Não é celular de verdade nem computador com placa de vídeo.**
  1. **Computador 1280x720**, versão com os `.zip` servida localmente:
     - iniciou em 4,0 s na primeira abertura e em 2,7 s ao recarregar;
     - console: "[Construção 0.7] Peças carregadas: 51 (0 com problema)", nenhum `SCRIPT ERROR`, nenhum erro de
       página;
     - o personagem andou com a tecla D; o inventário abriu com espada, túnica, machado e picareta; pixel art nítida.
  2. **Celular emulado** no Chromium (Pixel 7 deitado; emulação, **não** aparelho real): iniciou em 3,8 s; arrastar o
     joystick de toque moveu o personagem.
  3. **Quadros por segundo** do navegador neste container: 13,7 (medido por 5 s). É desenho por software: o número
     **não** representa computador nem celular de verdade.
  4. **Onde ficam os saves no navegador:** no IndexedDB, em
     `/userfs/godot/app_userdata/Medieval MMORPG - Prototipo 0.3/`: `generations/index0` e `index1`, imagens `.data`,
     `save_game.json` e `.bak`, `shader_cache`. É o mesmo nome de pasta do jogo nativo.
  5. **Save depois de equipar a espada:**
     - o arquivo foi gravado na memória 0,62 s depois do clique (o intervalo de save é de 0,6 s) e chegou ao IndexedDB
       4,34 s depois do clique;
     - com o navegador fechado e aberto de novo, a espada continuava equipada;
     - numa tentativa anterior, a página foi recarregada 2,5 s depois do clique e a mudança se perdeu: o save ainda não
       tinha chegado ao IndexedDB;
     - conferência nativa (Linux, sem janela, pastas XDG isoladas): equipar gravou depois de 0,6 s e continuou equipado
       ao reabrir;
     - conclusão: não é bug do save; é a demora do navegador para guardar.
  6. **Tirar o foco do jogo (`canvas.blur`) não gravou o mundo.** A Godot 4.3 para navegador não envia
     `NOTIFICATION_APPLICATION_FOCUS_OUT`, `NOTIFICATION_APPLICATION_PAUSED` nem `NOTIFICATION_WM_CLOSE_REQUEST`, que
     são as que `game.gd` e `world_state.gd` usam (na função `_notification`) para salvar ao sair. No navegador, o jogo
     grava só nas ações: o `world_save.json` só aparece depois de uma ação no mundo. Pendência 13.
  7. **Conferência no visualizador de páginas** (o mesmo quadro onde a pessoa abre o link):
     - a página iniciou, mas o verificador não consegue servir anexos `.zip`, então o jogo não carregou **dentro da
       conferência** (erro 404 nos anexos; limitação da conferência);
     - uma página de diagnóstico no mesmo quadro mostrou: WebAssembly (compile e streaming) funciona; WebGL2 sim;
       `DecompressionStream("deflate-raw")` sim; IndexedDB abre; `AudioContext` com `audioWorklet` sim;
       `crossOriginIsolated` false (sem problema: o modelo nothreads não precisa).
  - **Suíte oficial** (`tests/run_world_tests.sh`): não informado nesta tarefa. O código do jogo é o mesmo da rodada
    da entrada abaixo: de `9a9ec34` a `33c1c65` só mudaram documentos da equipe e o `README.md`.
- **NÃO testado:**
  - celular de verdade;
  - computador com placa de vídeo;
  - o link real aberto dentro do claude.ai (só a pessoa responsável consegue);
  - Safari e Firefox;
  - sessões longas;
  - se o IndexedDB fica disponível dentro do quadro do claude.ai. Se não ficar, o jogo roda, mas sem salvar;
  - Android em aparelho real continua nunca testado. O celular emulado do teste 2 **não** conta como teste de Android.
- **Problemas conhecidos / deixado pela metade:**
  - Desta tarefa, nada ficou pela metade.
  - No navegador, a última mudança pode se perder se a aba for fechada ou recarregada poucos segundos depois dela (aqui
    o save levou 4,34 s até o IndexedDB). Pendência 13. Mexe no código do jogo: precisa do "sim" da pessoa
    responsável.
  - Continua sem resposta a pergunta feita à pessoa responsável **antes** desta tarefa: juntar o PR #1 na `main` e
    fazer os ajustes das pendências 1 a 4. **Não fazer sem um "sim".**
  - Próximo passo: esperar a pessoa responsável testar o link (pendência 14) e responder sobre o PR #1 e as pendências
    1 a 4.
- **Pendências:** abertas a 13 (navegador não grava ao fechar, recarregar ou perder o foco) e a 14 (testar o link num
  aparelho de verdade). Nenhuma resolvida. A 12 (PR #1) continua esperando a decisão da pessoa responsável.

### 2026-12-18 — Claude — Equipe unificada: uma versão só e as regras da equipe
- **Branch e commits:** `claude/exciting-gates-7vdupq`. Avanço direto de `fd2c3a0` (0.10.4) até `9a9ec34` (0.10.6 do
  Codex), mais um commit com as regras da equipe.
- **O que mudou:**
  - A linha de trabalho passou a conter a 0.10.5 e a 0.10.6 inteiras. As branches `codex/save-integrity-0.10.5` e
    `codex/world-streaming-0.10.6` estão dentro dela, sem conflito e sem nada descartado.
  - Criados `AGENTS.md` (regras da equipe, lido pelo Codex), `CLAUDE.md` (puxa o `AGENTS.md` para o Claude), esta
    pasta `equipe/` e o agente `.claude/agents/diario-da-equipe.md`.
  - Nenhuma linha de código do jogo mudou neste passo.
- **Por quê:** pedido da pessoa responsável. Claude e Codex são uma equipe só, fazendo o mesmo jogo. Não pode existir
  "branch de um" e "branch do outro"; quem pegar o trabalho continua de onde o outro parou, e quem achar bug no trabalho
  do outro conserta.
- **Testes rodados de verdade** (na 0.10.6, em cópia isolada com XDG próprio, Linux x86-64, Godot 4.3 stable):
  - Suíte oficial `tests/run_world_tests.sh`: **47 fases, 1.055 verificações aprovadas, 0 falhas**, incluindo as duas
    fases renderizadas em Xvfb (atlas_optimization_f 34/34 e shader "TUDO CERTO").
  - `tests/run_integrity_0105.py` (sem privilégio de ignorar permissões, via `setpriv`): **PASS integridade 0.10.5**,
    202 processos e 23 SIGKILL deliberados.
  - Fases de `run_streaming_0106.py --suite` (rodadas uma a uma, porque a cópia não era um clone git):
    - chunks 13/13, broken 4/4, pending 8/8;
    - persist0104 27/27, tour 72/72, return 66/66;
    - **cache 13 ok / 1 falha, em 5 de 5 rodadas** (pendência 4).
  - Medição de gravação, mesmo save feito pela 0.10.4, 2 rodadas por versão, este PC:

    | Medida | 0.10.4 | 0.10.6 |
    |---|---|---|
    | Gravação morna, 600 peças | 2,1 ms | 5,2 ms |
    | Gravação morna, 6.000 peças | 14–15 ms | 40–55 ms |
    | 1ª gravação, 6.000 peças | 160 ms | 257–326 ms |
    | Abertura, 6.000 peças (inclui adotar o save antigo) | 1,80 s | 2,15–2,18 s |
    | Disco, 6.000 peças | 3,96 MB | 5,94 MB |
    | Memória | — | praticamente igual |
- **NÃO testado:** Android, aparelho real.
- **Revisão do código da 0.10.5/0.10.6:**
  - Confirmados no código da 0.10.4 os erros de consistência que a 0.10.5 corrige: piso grátis, piso pago perdido e
    madeira duplicada (detalhes na entrada da 0.10.5).
  - Pontos de atenção registrados como pendências 1 a 3 e 9 a 11.
  - As 11 expectativas trocadas em `tests/world_tests_0104.gd` foram lidas uma a uma. Nenhuma foi afrouxada para
    esconder bug: todas vêm do novo desenho do save.
- **Pendências:** abertas de 1 a 12, inclusive a 12 (aceitar o PR #1).

### 2026-12-18 — Codex — 0.10.6: cache de regiões e streaming do mundo
*(Entrada escrita depois pelo Claude, a partir dos commits e documentos do Codex, para o histórico ficar completo.)*
- **Branch e commits:** `codex/world-streaming-0.10.6`, de `1d40eda` (0.10.5) até `9a9ec34`: `83f03a9`, `4bf95b0`,
  `156e281`, `4462203`, `9630273`, `96cfd40`, `8a4c256`, `9a9ec34`.
- **O que mudou:**
  - Cache de regiões com limite de 48 (as menos usadas saem primeiro). Ficam protegidas as regiões que os chunks
    precisam, as de recursos registrados e as que têm gravação pendente.
  - Limpeza adiada para o fim do quadro; aviso de pouca memória do sistema esvazia mais.
  - `_enforce_limit` não descarrega mais chunk visível.
  - Montagem do chunk é interrompida se a recuperação de uma região falhar.
  - Contadores do cache no painel de depuração.
- **Arquivos principais:** `scripts/world/world_state.gd`, `scripts/world/chunk_manager.gd`,
  `scripts/world/debug/world_debug_overlay.gd`.
  - Testes novos `tests/*_0106.*`.
  - Documentos `docs/0106_*.md` e `CHANGELOG_0106.md`.
- **Testes, segundo o Codex** (`docs/0106_TESTES.md`):
  - suíte sem janela: 1.021 verificações em 46 fases, zero falhas;
  - bateria de streaming: cache 14/14, chunks 13/13, broken 4/4, pending 8/8, persist0104/tour/return 27/72/66;
  - integridade com pressão de streaming: PASS.
- **Resultado medido pelo Codex:**
  - 48 regiões residentes no fim da exploração, em vez de 540;
  - RSS por volta de 217 MB, praticamente igual: sem economia expressiva de RAM total, como o próprio Codex registra.
- **Testes antigos:** commit `83f03a9` trocou 10 expectativas e `8a4c256` trocou mais 1 em `tests/world_tests_0104.gd`.
  Eram contratos da 0.10.4 que mudaram com o save por gerações:
  - recuperar pelo `.tmp`/`.bak` virou "recuperar a última gravação confirmada";
  - peças sem célula agora são recusadas;
  - arquivo estragado vai inteiro para quarentena;
  - cada mundo tem a sua pasta.

  A justificativa de cada uma está em `docs/0106_AUDITORIA.md`.
- **NÃO testado:** Android, aparelho real (roteiro em `docs/0106_TESTES.md`).

### 2026-12-18 — Codex — 0.10.5: save por gerações (personagem, mundo e regiões confirmados juntos)
*(Entrada escrita depois pelo Claude, a partir dos commits e documentos do Codex.)*
- **Branch e commit:** `codex/save-integrity-0.10.5`, `1d40eda`, em cima de `fd2c3a0` (0.10.4).
- **O que mudou:**
  - Cada ação que gasta ou dá alguma coisa grava personagem + mundo + regiões **juntos**, numa "geração":
    - dois índices alternados em `generations/index0|index1`;
    - réplica de cada arquivo por SHA-256 em `generations/<sha>.data`;
    - um único ponto de confirmação.
  - Se o jogo morrer no meio, tudo volta para a última geração confirmada.
  - Validação estrita em `save_schema.gd`.
  - Mundos diferentes de `demo_world` ganharam pasta própria (`user://worlds/<sha256 do id>/`). O `demo_world`
    continua nos caminhos antigos.
- **Por quê:** a 0.10.4 protegia cada arquivo, mas não a coerência entre eles. Os testes do Codex sobre `fd2c3a0`
  mostraram:
  - **piso grátis:** o mundo era gravado antes de gastar o material, e a falha do save do personagem era ignorada;
  - **piso pago perdido:** o `.bak` do mundo era escolhido sem ligação com o personagem;
  - **madeira duplicada:** o personagem com a madeira era gravado antes da região com a árvore caída;
  - JSON incompleto era aceito com valores padrão;
  - um arquivo de região de outro mundo ou de outra posição era aceito.

  O Claude conferiu os três primeiros no código da 0.10.4 e eles procedem. Os dois últimos foram reproduzidos pelo
  Codex.
- **Arquivos principais:**
  - novos: `scripts/systems/save_generation.gd` e `save_schema.gd`;
  - mudados: `game.gd`, `world_state.gd`, `world_state_store.gd`, `local_save_store.gd`, `building_system.gd`,
    `harvester.gd`, `world.gd`.
- **Testes, segundo o Codex** (`docs/0105_TESTES.md`):
  - suíte antiga: 994 ok e 10 falhas em 1.004. As 10 falhas eram expectativas da 0.10.4, revistas depois na 0.10.6;
  - bateria transacional: PASS, 202 processos, 23 SIGKILL e 147 conferências.
- **Custo (medido pelo Codex e confirmado pelo Claude):** gravação 2,5 a 3 vezes mais lenta e cerca de 50% a mais de
  disco que a 0.10.4.
- **NÃO testado:** Android, aparelho real, falta física de espaço, queda de energia.

### 2026-12-18 — Claude — 0.10.4: auditoria de persistência do mundo e dos chunks
- **Branch e commits:** `claude/exciting-gates-7vdupq`: `8dbe261`, `89b7a4f`, `0074353`, `5012df5`, `fd2c3a0`.
- **O que mudou:**
  - cópia `.bak` do arquivo anterior para mundo, regiões e personagem;
  - conferência do tamanho do temporário antes de trocar;
  - recuperação pelo `.tmp`/`.bak`, guardando o arquivo estragado como `_invalido_`;
  - gravação no botão Voltar do Android;
  - registros inválidos preservados em `ignored_structures`/`ignored_nodes`;
  - texto do arquivo do mundo montado com cache UTF-8 por estrutura.
- **Resultado:** gravação morna com 6.000 peças passou de ~170 ms para ~9,5 ms (medido na época); arquivo principal 21%
  menor. Suíte: 47 fases, 1.037 de 1.038. A falha era o `atlas_optimization_f`, oscilante e anterior à 0.10.4.
- **Problemas descobertos depois:** os erros de coerência entre arquivos listados na entrada da 0.10.5, corrigidos pelo
  Codex.
- **Documentos:** `docs/0104_RELATORIO_PERSISTENCIA_MUNDO.md`, `docs/0104_MEDICOES.md`, `CHANGELOG_0104.md`.

### Histórico anterior (0.3 até 0.10.3)
Feito antes desta pasta existir. Está no `CHANGELOG.md`, nos `CHANGELOG_*.md` e em `docs/`. Inclui:
- mundo em chunks;
- construção;
- coleta;
- cavernas;
- bioma rosa;
- natação própria;
- atlas do personagem;
- migrações de save v1 → v5.
