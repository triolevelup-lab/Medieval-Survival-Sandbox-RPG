# Estado atual do jogo (a foto de agora)

*Esta página é **reescrita** a cada tarefa. O histórico fica no `DIARIO.md`.*

**Atualizado em:** 2026-12-18, pelo Claude, depois do esclarecimento da pessoa responsável: o jogo não é em HTML.

## Versão
- **0.10.6**: `config/version` em `project.godot`. As duas últimas tarefas (a cópia de teste para navegador e este
  esclarecimento) não mudaram nada no jogo.
- Nome do projeto (não muda nunca): `Medieval MMORPG - Prototipo 0.3`.

## Onde está a versão completa
- **Branch:** `claude/exciting-gates-7vdupq`, na ponta (o último commit dela).
  - O jogo é o do commit `33c1c65`. Em cima dele vêm só documentos da pasta `equipe/`: o registro da cópia de teste
    para navegador (`2f615c1`) e o esclarecimento de que o jogo não é em HTML.
- **Contém:**
  - todo o histórico até a 0.10.4;
  - a 0.10.5 e a 0.10.6 do Codex, inteiras: as branches `codex/save-integrity-0.10.5` e
    `codex/world-streaming-0.10.6` estão dentro dela;
  - as regras da equipe (`AGENTS.md`, `CLAUDE.md`, `equipe/`, `.claude/agents/diario-da-equipe.md`).
- **Conferido em 2026-12-18** (`git fetch`): nenhuma branch remota tem trabalho que falte nela.
- **`main`:** ainda no commit inicial (`8cf678e`). O **PR #1** (`claude/exciting-gates-7vdupq` → `main`) continua
  aberto e não juntado, esperando a pessoa responsável aceitar (pendência 12).
- **Depois que o PR #1 entrar:** a versão completa passa a ser a `main`. Toda sessão nova, de qualquer uma das IAs,
  começa dela.

## Versão de teste para navegador (HTML)
**Não é uma versão do jogo: é só uma cópia temporária para a pessoa responsável ver como o jogo está. O jogo continua
sendo o projeto da Godot de sempre. Esta cópia não é plataforma do jogo e não conta como teste do jogo nem do Android
(decisão da pessoa responsável, 2026-12-18).**
- **Link:** <https://claude.ai/artifact/SU6GPtL3N4NJnvwqAKhDmb>. É uma página privada da pessoa responsável no
  claude.ai: só ela abre.
- **Origem:** a 0.10.6, commit `33c1c65`. É uma foto desse commit: o que mudar no jogo depois só chega ao link se alguém
  exportar de novo.
- **Como foi feita** (resumo; os detalhes e os valores da exportação estão no diário, entrada de 2026-12-18):
  - Godot 4.3 stable, modelo oficial "web nothreads release", renderizador `gl_compatibility` (o do projeto);
  - exportada de uma cópia isolada fora do repositório (`git archive`, importada duas vezes), sem erros;
  - o `export_presets.cfg` **não** está no repositório;
  - o motor e os dados vão como anexos `.zip` da página (`engine.zip` e `game.zip`, cerca de 17 MB no primeiro
    carregamento), porque o servidor de páginas não aceita `.pck` nem `.gz` e limita 32 MiB por arquivo. A página
    descomprime os dois no navegador. Para refazer, o `index.html` da página tem tudo (ler com `read_artifact`);
  - o HTML/JS existe só na página (casca da Godot para navegador + descompressor). O runtime do jogo no repositório
    continua sem HTML e sem JS.
- **Saves no navegador:** ficam no IndexedDB do navegador, numa pasta com o mesmo nome do jogo nativo
  (`Medieval MMORPG - Prototipo 0.3`). Não tocam no save do jogo instalado.
- **Limitação conhecida:** no navegador o jogo grava só nas ações; não grava ao fechar, recarregar ou perder o foco.
  Depois de uma ação, o save levou 4,34 s até o IndexedDB neste container. Fechar a aba antes disso perde a última
  mudança (pendência 13).
- **Ainda não testado:** celular de verdade, computador com placa de vídeo, o link aberto dentro do claude.ai, Safari,
  Firefox, sessões longas e se o IndexedDB fica disponível dentro do quadro do claude.ai (pendência 14).

## Últimos testes

### Jogo (2026-12-18, Claude, Linux x86-64, Godot 4.3 stable, cópia isolada da 0.10.6)
O código do jogo não mudou depois desta rodada.
- Suíte oficial: **47 fases, 1.055 aprovadas, 0 falhas**, incluindo as fases renderizadas.
- Integridade da 0.10.5: **PASS** (202 processos, 23 SIGKILL deliberados).
- Streaming da 0.10.6: 6 de 7 fases ok. O `cache` falha por corrida de tempo no teste (pendência 4).
- **Android: nunca testado em aparelho real.**

### Versão para navegador (2026-12-18, Claude)
**Máquina:** container da nuvem (Linux), Chromium sem janela e **sem placa de vídeo**, com desenho por software
(SwiftShader). **Não** é celular de verdade nem computador com placa de vídeo. **São testes da cópia de teste, não do
jogo:** não contam como teste do jogo nem do Android.
- **Computador 1280x720** (com os `.zip`, servido localmente): iniciou em 4,0 s na primeira abertura e em 2,7 s ao
  recarregar. "Peças carregadas: 51 (0 com problema)", nenhum `SCRIPT ERROR`, nenhum erro de página. Andar (tecla D),
  inventário (espada, túnica, machado e picareta) e pixel art nítida: ok.
- **Celular emulado** no Chromium (Pixel 7 deitado; não é aparelho real): iniciou em 3,8 s; o joystick de toque moveu o
  personagem.
- **13,7 quadros por segundo** (medido por 5 s). Desenho por software: não representa aparelho real.
- **Save:** equipar a espada gravou na memória em 0,62 s e chegou ao IndexedDB em 4,34 s; continuou equipada depois de
  fechar e abrir o navegador. Recarregar 2,5 s depois da ação perdeu a mudança. No nativo (Linux, sem janela, pastas
  XDG isoladas), gravou em 0,6 s e continuou equipada ao reabrir.
- **Foco:** tirar o foco do jogo (`canvas.blur`) não gravou o mundo. A Godot 4.3 para navegador não envia as
  notificações de saída que o jogo usa para salvar.
- **Visualizador de páginas:** a página iniciou, mas o jogo não carregou dentro da conferência (404 nos anexos `.zip`,
  limitação da conferência). Diagnóstico no mesmo quadro: WebAssembly e WebGL2 funcionam;
  `DecompressionStream("deflate-raw")` sim; IndexedDB abre; `AudioContext` com `audioWorklet` sim;
  `crossOriginIsolated` false (o modelo nothreads não precisa).

## Em andamento
- Nada pela metade.
- **Pergunta sem resposta**, feita à pessoa responsável antes da cópia de teste para navegador: juntar o PR #1 na
  `main` e fazer os ajustes das pendências 1 a 4. **Não fazer sem um "sim".**
- Próximos passos combinados: pendências 1 a 4, depois 5 e 6. Tudo espera o "pode fazer" da pessoa responsável.
- **Pendência 13: não é próximo passo do jogo.** É só da cópia de teste no navegador (decisão da pessoa responsável,
  2026-12-18). Não mexer no código do jogo por causa dela.
- **Pendência 14: opcional**, só se a pessoa responsável quiser abrir a cópia num aparelho de verdade. Não é teste do
  jogo nem do Android (esses são as pendências 5 e 6).
