# Estado atual do jogo (a foto de agora)

*Esta página é **reescrita** a cada tarefa. O histórico fica no `DIARIO.md`.*

**Atualizado em:** 2026-12-19, pelo Codex, na continuação da 0.10.7 com streaming de construções.

## Versão
- **0.10.7**: `config/version` em `project.godot` (commit `6cda5d1`).
- Nome do projeto (não muda nunca): `Medieval MMORPG - Prototipo 0.3`.
- Formatos dos arquivos de save (não mudaram na 0.10.7): personagem v2, mundo v4, região v1, índice 1.

## Onde está a versão completa
- A versão completa está na ponta de `codex/dynamic-building-streaming-0.10.7`. A solicitação manteve o número 0.10.7 e pediu entrega apenas nessa nova branch.
- Inclui o histórico de `codex/save-integrity-0.10.5` e `codex/world-streaming-0.10.6` até `9a9ec34`, além de todo o trabalho em `claude/exciting-gates-7vdupq` até `6203ffc` (primeira parte da 0.10.7 e regras da equipe). Esses pontos permanecem disponíveis.
- O último commit do código do jogo é `60e4ae5`. A instrumentação complementar está em `f6b3b56`. O teste de registros desconhecidos está em `e621bb9`. Os commits posteriores registram evidências, documentação e este diário.
- **`main`:** parada no commit inicial (`8cf678e`), por decisão da pessoa responsável (2026-12-18): ela só recebe o jogo
  quando ele estiver 100% concluído (`AGENTS.md`, seção 2; pendência 12). O **PR #1** (`claude/exciting-gates-7vdupq` →
  `main`) fica aberto e **não** é juntado. Conferido pela API REST do GitHub no fechamento: aberto, não juntado.
  **Não propor juntar.**
- Toda tarefa nova, de qualquer uma das IAs, parte desta branch. Se a ferramenta obrigar outro nome (`claude/...` ou
  `codex/...`), a branch de trabalho tem que nascer daqui (`AGENTS.md`, seção 2).

## O que a 0.10.7 trouxe
Detalhes nas duas entradas de entrega e em `docs/0107_RELATORIO.md` e `docs/0107_STREAMING_RELATORIO.md`.

- Casas e bancadas distantes liberam cenas, postes e corpos. Os IDs ocupam a grade e o índice mesmo sem nó. Para consultar existência use o registro ou `building.stream.entries`. `building.pieces` representa somente peças montadas.
- Restam os picos da entrada em áreas densas e o custo de confirmar o arquivo inteiro do mundo. As pendências 15 e 17 são distintas.
- **Save antigo** (0.10.4 ou anterior, pasta sem índice) com arquivo estragado: tenta o `.tmp` e o `.bak` antes de
  travar. **Limite aceito pela pessoa responsável:** a cópia pode não ter a última ação. Revê de propósito a trava da
  0.10.5.
- **Save travado:** painel "PARTIDA PROTEGIDA" com TENTAR DE NOVO e SAIR DO JOGO. Nada é apagado nem gravado.
- **Porta, portão e janela:** gravação no intervalo de 0,6 s, como até a 0.10.4. **Limite:** se o jogo for morto à
  força nos 0,6 s depois do toque, a porta volta ao estado anterior ao reabrir.
- **Teste `cache`:** sem corrida de tempo (só o teste mudou).

## Versão de teste para navegador (HTML)
**Não é uma versão do jogo: é só uma cópia temporária para a pessoa responsável ver como o jogo está. O jogo continua
sendo o projeto da Godot de sempre. Esta cópia não é plataforma do jogo e não conta como teste do jogo nem do Android
(decisão da pessoa responsável, 2026-12-18).**
- **Link:** <https://claude.ai/artifact/SU6GPtL3N4NJnvwqAKhDmb>. É uma página privada da pessoa responsável no
  claude.ai: só ela abre.
- **Origem:** a **0.10.6**, commit `33c1c65`. É uma foto desse commit: **a 0.10.7 não está nela.** O que mudar no jogo
  só chega ao link se alguém exportar de novo.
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

### Construções por proximidade (2026-12-19, Codex)

Na suíte oficial do clone de `60e4ae5` houve 1.169 aprovações e uma falha em `atlas_optimization_f` na saída do lago azul, com 64 pixels diferentes em quatro posições. Na repetição isolada, tanto a 0.10.6 quanto a entrega passaram em 34/34. A pendência 8 continua aberta.

Linux x86-64, AMD EPYC 9V45 com duas CPUs de cota, Godot 4.3. Veja [resultados e limites](../docs/0107_STREAMING_EVIDENCIAS.md). Com 6.000 peças distantes o RSS mediano passou de 334,73 a 251,01 MB. Dentro da cidade sintética, de 337,20 a 287,87 MB. A chegada ainda teve picos de até 131,93 ms. Sem validação Android.

### Jogo, primeira parte da 0.10.7 (2026-12-18, Claude)
**Máquina:** contêiner Linux na nuvem, Intel Xeon @ 2,10 GHz, 4 núcleos visíveis, 16 GB, Godot 4.3 stable sem janela;
fases renderizadas com xvfb e OpenGL (Mesa). Clone novo do commit `6cda5d1` (todo o código da 0.10.7), importado duas
vezes (1ª: os 7 erros de sempre da fonte; 2ª: 0). Pastas XDG isoladas, uma bateria por vez. **Não é celular.**
- Suíte oficial: **93 processos com código 0; 60 fases, 1.170 aprovadas, 0 falhas**. São 13 fases novas (115
  conferências) e 47 antigas (1.055, inclusive `compat0101` e `atlas_optimization_f`). Shader da natação: 0 diferenças.
- Integridade da 0.10.5: **PASS** (202 processos da Godot, 152 linhas PASS).
- Streaming da 0.10.6: **7 fases, 206 conferências, 0 falhas** (o `cache` passou com 16).
- Teste `cache` corrigido, repetido à parte: 10 de 10 rodadas.
- Save gravado pela própria 0.10.4 (código `5012df5`): abriu intacto e, com o mundo, o personagem ou uma região
  cortados ao meio, abriu pelo `.bak`. Não mostra a perda da última ação: nesse save, os `.bak` eram quase iguais ao
  principal.
- Porta com 6.001 peças: toque médio de 54–67 ms (0.10.6) para 11,5–12,5 ms (0.10.7). A gravação do mundo, agora
  adiada 0,6 s, continua em 45–60 ms.
- **Android: nunca testado em aparelho real.** Celular: nada medido.

### Cópia de teste para navegador (2026-12-18, Claude; feita da 0.10.6)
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
- **A pergunta que estava aberta foi respondida** pela pessoa responsável (2026-12-18): a `main` não recebe nada até o
  jogo estar 100% concluído (pendência 12), e as pendências 1 a 4 foram feitas (0.10.7).
- **Próximos passos já combinados:** pendências 5 e 6. As duas precisam de um aparelho de verdade.
- **Pendências novas:** 15 (regionalizar as peças construídas; aberta) e 16 (save travado sem nenhuma cópia boa;
  espera a decisão da pessoa responsável). **Não fazer a 16 sem um "sim" dela.**
- **Esperando decisão da pessoa responsável:** 9 (`ignore_save_on_start`) e 16.
- **Pendência 13: não é próximo passo do jogo.** É só da cópia de teste no navegador (decisão da pessoa responsável,
  2026-12-18). Não mexer no código do jogo por causa dela.
- **Pendência 14: opcional**, só se a pessoa responsável quiser abrir a cópia num aparelho de verdade. Não é teste do
  jogo nem do Android (esses são as pendências 5 e 6).
