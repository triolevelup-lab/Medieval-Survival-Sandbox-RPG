# Estado atual do jogo (a foto de agora)

*Esta página é **reescrita** a cada tarefa. O histórico fica no `DIARIO.md`.*

**Atualizado em:** 2026-12-19, pelo Claude, depois de trazer as construções por proximidade (Codex) para a versão
completa e conferir tudo numa segunda máquina.

## Versão
- **0.10.7, com as construções por proximidade**: `config/version` em `project.godot`. O número foi trocado em
  `6cda5d1` e não mudou depois.
- Nome do projeto (não muda nunca): `Medieval MMORPG - Prototipo 0.3`.
- Formatos dos arquivos de save (não mudaram na 0.10.7): personagem v2, mundo v4, região v1, índice 1.
- **Duas pontas do histórico dizem 0.10.7:** `6203ffc` (primeira parte, sem streaming) e `b6393af` em diante (com
  streaming). O Codex manteve o número por solicitação da pessoa responsável (diário dele e `docs/0107_RELATORIO.md`).
  Nenhuma das duas foi publicada para jogadores. A 0.10.7 que vale é a da versão completa, abaixo.
- **Próxima versão: 0.10.8.**

## Onde está a versão completa
- **Na branch `claude/exciting-gates-7vdupq`**, como diz o `AGENTS.md`, seção 2. Ela voltou a ser a versão completa em
  2026-12-19.
- Ela tem tudo de `codex/dynamic-building-streaming-0.10.7` (ponta `b6393af`: 13 commits do Codex em cima de
  `6203ffc`), trazido por avanço direto, sem conflito e sem descartar nada, mais:
  - `955793e`: a fase `bp_door` conta as peças registradas, não só as montadas;
  - `8cc0869`: `AGENTS.md` com a bateria das construções (seção 8) e o mapa do streaming (seção 7);
  - `0abb8c1`: documentos da conferência numa segunda máquina;
  - o commit deste fechamento (pasta `equipe/`).
- Também tem, inteiras, `codex/save-integrity-0.10.5` e `codex/world-streaming-0.10.6`.
- Último commit de código do jogo: `60e4ae5` (Codex). Depois dele só mudaram testes, ferramentas de medição e
  documentos.
- A `codex/dynamic-building-streaming-0.10.7` fica como está: **não apagar**. O `ESTADO_ATUAL.md` dentro dela ainda diz
  que ela é a versão completa, porque é a foto de `b6393af`. Vale esta página.
- Os commits do Codex aparecem no git com o autor configurado na máquina da pessoa responsável, não "Codex". Para achar
  o trabalho dele, use o diário e os hashes.
- **`main`:** parada no commit inicial (`8cf678e`), por decisão da pessoa responsável (2026-12-18): ela só recebe o jogo
  quando ele estiver 100% concluído (`AGENTS.md`, seção 2; pendência 12). O **PR #1** (`claude/exciting-gates-7vdupq` →
  `main`) fica aberto e **não** é juntado. Conferido pela API REST do GitHub neste fechamento: aberto, não juntado, base
  `main`. **Não propor juntar.**
- Toda tarefa nova, de qualquer uma das IAs, parte desta branch. Se a ferramenta obrigar outro nome (`claude/...` ou
  `codex/...`), a branch de trabalho tem que nascer daqui (`AGENTS.md`, seção 2).

## O que a 0.10.7 trouxe
Detalhes no diário (entradas de 2026-12-18 e 2026-12-19), em `docs/0107_RELATORIO.md` (primeira parte) e em
`docs/0107_STREAMING_RELATORIO.md` (construções por proximidade).

- **Construções por proximidade** (Codex, `scripts/building/building_stream.gd`): casas e bancadas longe do jogador
  liberam cenas, postes e corpos. Quando ele volta, elas são montadas de novo a partir do registro.
  - **Contrato novo:** a existência de uma peça ou bancada é o registro, em `building.stream.entries`. Os IDs ocupam a
    grade e o índice mesmo sem nó. `building.pieces` e `stream.benches` só têm as cenas montadas perto do jogador.
  - Com 6.000 peças distantes: cerca de 84 MB a menos de RAM (83,72 MB no AMD do Codex; 83,86 MB no Intel do Claude)
    e 18.400 nós a menos. O arquivo do save tem o mesmo tamanho.
  - Ainda há picos na chegada a áreas densas (pendência 17). O registro e a gravação do mundo continuam globais
    (pendência 15).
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

**Android: nunca testado em aparelho real.** Celular: nada medido. Nenhum dos testes abaixo é de celular.

### Conferência numa segunda máquina (2026-12-19, Claude)
**Máquina:** contêiner Linux na nuvem, Intel Xeon @ 2,30 GHz, 4 núcleos visíveis, 15 GiB, Godot 4.3. Clone novo de
`b6393af`, importado duas vezes (1ª: os 7 erros conhecidos da fonte; 2ª: 0). Pastas XDG isoladas, uma Godot por vez,
fases gráficas com Xvfb e Mesa. Detalhes no diário e no fim de `docs/0107_STREAMING_EVIDENCIAS.md`.
- Suíte oficial: 93 processos, 92 com código 0; 60 fases, **1.169 aprovações e 1 falha**. A falha é
  `atlas_optimization_f` (saída do lago azul, 64 pixels em 4 posições), a mesma do Codex (pendência 8). Shader da
  natação: `TUDO CERTO`.
- Integridade da 0.10.5: **PASS** (202 processos, 152 linhas PASS, 0 falhas).
- Regiões da 0.10.6 (`--suite`): **206 verificações em 7 fases, 0 falhas**.
- Construções da 0.10.7 (`run_building_stream.py`): **PASS**, 341 verificações, 0 falhas, 7 interrupções por SIGKILL,
  14 reaberturas.
- Fases avulsas: salão 1 + 98; viagem `persist0104` 27, depois 10 + 80 + 73; travessia 2/2; legados 5 + 7 + 8.
- `atlas_optimization_f` repetido do jeito da suíte: falhou 5 de 5 com streaming (`b6393af`) e 4 de 5 sem streaming
  (`6cda5d1`). A falha vem de antes do streaming.
- Memória (mediana de 5 execuções, partidas geradas pela 0.10.6): 0 casas, 205,90 → 206,31 MB; 6.000 peças,
  333,39 → 249,53 MB (**83,86 MB a menos**). Com 6.000 peças: 20.139 → 1.739 nós; abertura de 1.431,8 para 1.043,1 ms;
  save do mesmo tamanho.
- Porta com 6.001 peças (`bp_door`, 3 execuções em cada versão): toque médio de 8,54–9,13 ms (sem streaming) para
  2,14–2,23 ms (com streaming). A gravação adiada do mundo ficou em 33–36 ms nas duas versões.
- **Não testado:** Android ou qualquer celular; sessões de 30 ou 60 minutos; `building_city`, `building_soak`,
  `building_io` e `building_route`; as capturas e comparações de imagem do Codex; as medições de 12.000 e 24.000 peças.

### Construções por proximidade (2026-12-19, Codex)
**Máquina:** Linux x86-64, AMD EPYC 9V45 com duas CPUs de cota, Godot 4.3, XDG isolado, Xvfb e Mesa para os gráficos.
Resultados e limites em `docs/0107_STREAMING_EVIDENCIAS.md`.
- Suíte oficial no clone de `60e4ae5`: 1.169 aprovações e 1 falha em `atlas_optimization_f` (saída do lago azul, 64
  pixels em 4 posições). Na repetição isolada, a 0.10.6 e a entrega passaram 34/34.
- Integridade da 0.10.5: PASS (202 processos, 23 interrupções, 147 comparações). Regiões da 0.10.6: 206/206.
  `run_building_stream.py`: 341 verificações, 7 interrupções, 14 reaberturas. Legados: 20/20.
- Sessão de 600,938 s: 441 deslocamentos automáticos e zero órfãos nas 55 amostras da clareira.
- Memória: com 6.000 peças distantes, RSS mediano de 334,73 para 251,01 MB (83,72 MB a menos). Dentro da cidade
  sintética, de 337,20 para 287,87 MB. A chegada à cidade teve picos de até 131,93 ms (pendência 17).
- Sem validação Android.

### Primeira parte da 0.10.7 (2026-12-18, Claude)
**Máquina:** contêiner Linux na nuvem, Intel Xeon @ 2,10 GHz, 4 núcleos visíveis, 16 GB, Godot 4.3 stable. Clone novo
de `6cda5d1` (todo o código da primeira parte).
- Suíte oficial: 93 processos com código 0; 60 fases, 1.170 aprovadas, 0 falhas (inclusive `atlas_optimization_f`).
- Integridade da 0.10.5: PASS. Regiões da 0.10.6: 206 conferências, 0 falhas. Teste `cache` corrigido: 10 de 10.
- Save gravado pela própria 0.10.4: abriu intacto e, com um arquivo cortado ao meio, abriu pelo `.bak`.
- Porta com 6.001 peças, nessa máquina: toque médio de 54–67 ms (0.10.6) para 11,5–12,5 ms. Gravação do mundo adiada,
  em 45–60 ms. Máquina diferente da de 2026-12-19: não compare os números das duas.

### Cópia de teste para navegador (2026-12-18, Claude; feita da 0.10.6)
Não conta como teste do jogo nem do Android. Resumo na seção "Versão de teste para navegador (HTML)", acima; detalhes
no diário (entrada de 2026-12-18 "Versão de teste para navegador (HTML) da 0.10.6").

## Em andamento
- **Nada pela metade.**
- **Abertas mais importantes:**
  - **17:** pico na montagem inicial em áreas densas (até 131,93 ms no AMD do Codex). Reproduzir com
    `tests/building_city.gd` antes de mexer. Não rodou na conferência do Claude.
  - **8:** `atlas_optimization_f`, anterior ao streaming e quase constante no Intel do Claude. A decisão é da pessoa
    responsável: tornar a cena determinística ou tratar a fração 1,0 como empate. Não alterar o teste sem ela.
  - **5 e 6:** medir num celular de verdade e testar o Android em aparelho real. Precisam de um aparelho.
- **Também aberta:** 15 (o registro e a gravação do mundo continuam globais; 33–36 ms por gravação adiada com 6.001
  peças no Intel do Claude).
- **Recomendação do Codex** (`docs/0107_STREAMING_RELATORIO.md`, último parágrafo): medir as pausas de chegada a áreas
  densas num aparelho real, junto com o custo das gravações; dividir os registros em disco (pendência 15) só com
  orçamento, migração e recuperação transacional próprios. Mapas sob demanda, texturas, animais e rede ficaram fora da
  0.10.7 e não são pendências.
- **Esperando decisão da pessoa responsável:** 9 (`ignore_save_on_start`) e 16. **Não fazer a 16 sem um "sim" dela.**
- **Pendência 13: não é próximo passo do jogo.** É só da cópia de teste no navegador (decisão da pessoa responsável,
  2026-12-18). Não mexer no código do jogo por causa dela.
- **Pendência 14: opcional**, só se a pessoa responsável quiser abrir a cópia num aparelho de verdade. Não é teste do
  jogo nem do Android (esses são as pendências 5 e 6).
- **Próxima versão: 0.10.8.**
