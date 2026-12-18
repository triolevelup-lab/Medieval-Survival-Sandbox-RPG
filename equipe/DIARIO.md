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
