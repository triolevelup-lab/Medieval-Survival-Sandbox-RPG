# Estado atual do jogo (a foto de agora)

*Esta página é **reescrita** a cada tarefa. O histórico fica no `DIARIO.md`.*

**Atualizado em 2026-12-20 pelo Claude.** A pedido do Codex, o Claude revisou a **prévia 0.11.0 da fauna** (animais,
monstros, curral e montaria), que está na branch `codex/wildlife-ecosystem-0.11.0`. Todas as baterias passaram, com os
mesmos números do Codex, mas a revisão achou problemas (pendências 22 a 28). **A prévia não foi juntada:** a versão
completa continua a 0.10.8, nesta branch, até a pessoa responsável decidir (pendências 22 e 29). Relatório:
`docs/0110_REVISAO_CLAUDE.md`.

## Versão
- **0.10.8**: `config/version` em `project.godot`. O número foi trocado pelo Codex em `68e2e2b` e não mudou depois.
- Nome do projeto (não muda nunca): `Medieval MMORPG - Prototipo 0.3`. Mundo: `demo_world`.
- Formatos dos arquivos de save (não mudaram na 0.10.8): personagem v2, mundo v4, região v1, índice 1.
- **Android: nunca testado em aparelho real.** Celular: nada medido (pendências 5, 6 e 18).
- **Próxima versão: o número está em aberto** (pendência 29). Na linha normal seria a 0.10.9, como esta página dizia
  até `87aaee1`. A prévia da fauna se chama 0.11.0, mas o `config/version` dela continua `0.10.8`. Confirmar com a
  pessoa responsável ao juntar.
- **Ordem de trabalho.** Em 2026-12-19 a pessoa responsável definiu: Oficina externa → player01 → criador nativo na
  Godot (quando ela decidir) → animais.
  - **A etapa da Oficina foi aceita por ela em 2026-12-19, em palavras:** a equipe usa a Oficina 2. A escolha da
    ferramenta não muda a versão do jogo.
  - **Em 2026-12-20, segundo o diário do Codex na branch da fauna, ela antecipou os animais** (anexo Projeto_0110) e
    reafirmou a Oficina 2. Daí veio a prévia 0.11.0. O player01 novo continua esperando as decisões da pendência 19.

## Onde está a versão completa
- **Na branch `claude/exciting-gates-7vdupq`**, como diz o `AGENTS.md`, seção 2: `87aaee1` mais os dois commits
  deste fechamento. Ela voltou a ser a versão completa em 2026-12-19, depois da 0.10.8, e continua sendo.
- Ela tem tudo de `codex/world-data-streaming-0.10.8` (ponta `754ddd2`: 8 commits do Codex em cima de `df06a00`),
  trazido por avanço direto, sem conflito e sem descartar nada, mais:
  - `7b4328b`: `AGENTS.md` com o mapa da validação dos mapas (seção 7) e a bateria de mapas e viagens (seção 8);
  - `0b1c705`: a conferência numa segunda máquina em `docs/0108_EVIDENCIAS.md` e uma linha no `CHANGELOG_0108.md`;
  - `d8e99f8`: o fechamento da 0.10.8 pelo Claude na pasta `equipe/`;
  - `a65fd3b` (Claude) documentou a Oficina 2 e conferiu o exportador e o player01;
  - `93eb59a` (Codex) retirou os estudos de `f3d441c` da versão completa, e `87aaee1` (Codex) registrou na pasta
    `equipe/` a decisão de usar só a Oficina 2. O histórico continua no diário;
  - os dois commits deste fechamento (Claude): `44cab17`, com o relatório da revisão da prévia
    (`docs/0110_REVISAO_CLAUDE.md`) e os scripts de medição dela (`docs/0110_revisao_claude/`, pasta que a Godot
    ignora), e o desta pasta, com uma correção no relatório. Nenhum código do jogo.
- Também tem, inteiras, `codex/dynamic-building-streaming-0.10.7` (`b6393af`), `codex/world-streaming-0.10.6`
  (`9a9ec34`) e `codex/save-integrity-0.10.5` (`1d40eda`).
- **Neste fechamento (2026-12-20), depois de `git fetch origin`:** só a `codex/wildlife-ecosystem-0.11.0` tem trabalho
  que falta aqui (21 commits, ponta `ce8bfe4`). **É de propósito:** é a prévia da fauna, que não foi juntada (seção
  seguinte). Nenhuma outra branch remota tem trabalho faltando aqui.
- Último commit de código do jogo: `65b01fe` (Codex). Depois dele só mudaram testes, medições, documentos, imagens de
  estudo fora da importação e o número da versão (`68e2e2b`).
- A `codex/world-data-streaming-0.10.8` fica como está: **não apagar**. O `ESTADO_ATUAL.md` dentro dela diz que ela é a
  versão completa, porque é a foto de `754ddd2`. Vale esta página.
- Os commits do Codex aparecem no git com o autor configurado na máquina da pessoa responsável, não "Codex". Para achar
  o trabalho dele, use o diário e os hashes.
- **`main`:** parada no commit inicial (`8cf678e`), por decisão da pessoa responsável (2026-12-18): ela só recebe o jogo
  quando ele estiver 100% concluído (`AGENTS.md`, seção 2; pendência 12). O **PR #1** (`claude/exciting-gates-7vdupq` →
  `main`) fica aberto e **não** é juntado. Conferido pela API REST do GitHub neste fechamento (2026-12-20, Claude):
  aberto, não juntado, base `main`, cabeça `claude/exciting-gates-7vdupq`. **Não propor juntar.**
- Toda tarefa nova, de qualquer uma das IAs, parte desta branch. Comece com `git fetch origin` e confira se alguma
  outra branch tem trabalho faltando aqui (`git log --oneline HEAD..origin/<branch>`). Se a ferramenta obrigar outro
  nome (`claude/...` ou `codex/...`), a branch de trabalho tem que nascer daqui (`AGENTS.md`, seção 2). **A exceção
  de agora é a prévia da fauna:** veja a seção seguinte.

## Prévia 0.11.0 da fauna (NÃO juntada)
- **Onde:** branch `codex/wildlife-ecosystem-0.11.0`, ponta `ce8bfe4`, que parte de `87aaee1`. O código do jogo vai
  até `3432b00`. `a7be60a` e `ce8bfe4` só trazem os quatro agentes de arte (Felipe, André, Mariana e Periquito) e não
  mudam `scripts/`, `scenes/`, `assets/` nem `data/`.
- **O que é** (resumo do diário do Codex): 36 animais, 36 formas juvenis e 18 monstros; população que entra e sai por
  chunk; caça, filhotes, Ancestral, capim, itens, captura, corda, cercas, curral e cavalo; registros `wildlife_v1` no
  arquivo mestre; painel de fauna para a Oficina 2; troca de expectativa de dois testes antigos, separada em
  `ba6ffaf`. Detalhes na própria branch: `equipe/PROGRESSO_0110.md`, `docs/0110_RELATORIO.md`,
  `docs/0110_MEDICOES.md` e `docs/0110_TESTES.md`.
- **Revisada pelo Claude em 2026-12-20:** `docs/0110_REVISAO_CLAUDE.md`, nesta branch. As baterias passaram, com os
  mesmos números do Codex. Os +43 MB de memória se confirmaram; a abertura mais lenta (+396 ms) não se repetiu.
  Problemas: pendências 22 a 28.
- **Por que não foi juntada:** o Codex deixou a prévia separada de propósito (o `ESTADO_ATUAL.md` de lá diz que a
  versão completa fica "sem receber automaticamente a prévia"), e a prévia apagou e trocou a folha original do Slime
  (pendência 22), o que precisa de decisão da pessoa responsável.
- **ATENÇÃO para quem abrir uma tarefa:** o agente do diário vai mostrar a `codex/wildlife-ecosystem-0.11.0` com
  commits faltando aqui. **Não juntar sem a decisão da pessoa responsável.** Quando ela decidir juntar, seguir a
  pendência 29. Para continuar a fauna antes disso, trabalhar na ponta da prévia, como o Codex orienta no
  `equipe/PROGRESSO_0110.md` de lá.
- **Pendências da fauna:** as 20 e 21 existem só na branch da fauna (abertas pelo Codex); as 22 a 29 estão aqui
  (abertas pelo Claude). Ao juntar, as duas listas se juntam sem perder nenhum item.

## O que a 0.10.8 trouxe (dados do mundo e viagens seguras, Codex)
Detalhes no diário (entradas de 2026-12-19), em `docs/0108_RELATORIO.md`, `docs/0108_MAP_DATA_STREAMING.md`
(alternativas e contrato), `docs/0108_MEDICOES.md`, `docs/0108_TESTES.md` (com o roteiro Android) e
`docs/0108_EVIDENCIAS.md`.

- **Decisões do Codex (resumo dele, mantido):**
  - As quatro fontes ficam residentes de propósito. Retirar as fontes com as definições vivas liberou só 59.880 bytes
    internos. Descarregar também as imagens da superfície liberou 10,49 MB internos, sem redução observada de RSS, e
    custou de 37 a 45 ms para reler. Nada de criar um cache de mapas sem evidência nova.
  - Validar camadas, marcadores, limites e posição antes de montar ou confirmar viagens. Se faltar o mapa salvo, usar a
    proteção da partida. Não gerar um mapa vazio. Mantidos os sistemas de chunks, regiões, construções, natação e
    salvamento.
  - O diagnóstico F3 ou três dedos mostra dados e tempos. Ao fechar, a textura do minimapa sai. Acompanhar a recriação
    se o painel for usado repetidamente. A Godot indicou 5,24 MB a menos de texturas no fechamento e o Linux com
    llvmpipe terminou com 5,11 MB a mais no RSS após 20 ciclos.
  - Nenhuma economia de RAM geral demonstrada. Mediana do RSS com 6.000 peças distantes de 251,69 MB, 1.739 nós e zero
    cenas dessas peças. A sessão de 619,865 s fez 58 viagens, sem órfãos nas amostras. Abertura mais lenta nas duas
    séries. Sem Android físico.
- **Contrato novo** (documentado pelo Codex em `docs/0108_MAP_DATA_STREAMING.md`):
  - mapa inválido ou sobreposto trava no painel "PARTIDA PROTEGIDA" (antes virava um mapa fictício de 16 × 16);
  - `map_id` salvo que não existe mais trava (antes voltava ao início);
  - viagem sem chegada livre é recusada, e a origem continua ativa.
  - Saves antigos não caem nessa trava (conferido pelo Claude): as fixtures guardam `map_id` que existem, e os saves de
    antes da 0.9.0 perdem a posição do jogador na migração (`world_state.gd`, `_migrate_pre090`), voltando ao ponto
    inicial como antes.
- **Código do jogo que mudou:** só `scripts/world/map_source.gd` (preparação e validação; `terrain_at`, `biome_at` e
  `density_at` não mudaram), `scripts/world.gd` e `scripts/world/debug/world_debug_overlay.gd`. O `chunk_manager.gd`, os
  formatos de save, a arte, os mapas e a natação não mudaram. Nenhum teste antigo mudou.
- **Conferência no Intel do Claude:** a abertura mais lenta, medida pelo Codex no AMD, **não se repetiu**. O RSS cerca
  de 5 MB maior depois de reabrir o minimapa **se repetiu**, uma vez só, na segunda abertura, sem crescer depois
  (pendência 18).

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
- **Origem:** a **0.10.6**, commit `33c1c65`. É uma foto desse commit: **a 0.10.7 e a 0.10.8 não estão nela.** O que
  mudar no jogo só chega ao link se alguém exportar de novo.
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

### Revisão da prévia 0.11.0 da fauna (2026-12-20, Claude)

**Estes testes rodaram na prévia (`7d95659`; o jogo de `ce8bfe4` é o mesmo), não na versão completa.** O código do jogo
da versão completa não mudou desde `65b01fe`; os últimos testes dela são os da 0.10.8, mais abaixo. Detalhes no diário
e em `docs/0110_REVISAO_CLAUDE.md`.
- **Máquina:** contêiner Linux, Intel Xeon @ 2,30 GHz, 4 núcleos, 15 GiB, Godot 4.3.stable.official.77dcf97d8, Xvfb e
  Mesa llvmpipe. Clone novo de `7d95659` (e um de `87aaee1` para as comparações), importado duas vezes (1ª: 7 erros da
  fonte; 2ª: 0). `XDG_*` próprios e `--test-saves` em cada processo.
- Fauna (`run_wildlife.py`): 205/205 em 12 fases; `--journey` 272/272; `--shutdown` 44/44, com 18 processos
  encerrados à força; `--gallery` 50/50 e 14 capturas.
- Mapas da 0.10.8 com `--base 87aaee1`: 157/157. Suíte oficial: 60 fases, 1.173/1.173, 0 falhas (a falha da
  pendência 8 não apareceu nesta rodada). Integridade da 0.10.5: PASS (202 processos, 23 encerramentos forçados).
  Regiões da 0.10.6: 206/206. Construções da 0.10.7: 341/341. Validador do mundo: 0 problemas. Extras (corredor,
  casa, salão, registros antigos, saves da 0.10.8 e da 0.10.6 abertos na prévia): 0 falhas.
- Em `ce8bfe4`: `tests/test_revisao_fauna.py` 7/7 (Python 3.13.18).
- **Medições, contra a 0.10.8:**
  - memória +43,55 MB (0 casas) e +41,85 MB (200 casas); abertura +34,6 ms e +42,6 ms (mediana das diferenças par a
    par, com muita variação entre os pares);
  - gravação do arquivo mestre: cerca de 1 ms na 0.10.8; 13,7 a 18,4 ms com 500 registros, 69,4 a 124,5 ms com 3.000
    e 239,1 a 283,0 ms com 10.000 (pendência 23);
  - uma hora parado: 81 gravações do mestre (0.10.8: 1) (pendência 24). Três horas paradas: a população não acabou
    (pendência 28).
- **Não testado:** Android; partidas reais de muitas horas explorando o mapa; a física da corda contra obstáculos; a
  aprovação de arte; a Oficina com fauna num celular de verdade (só Chromium simulando 390 × 790); os quatro agentes de
  arte executados no Claude Code.

### Prévia da fauna · 2026-12-20, Codex

- Clone do GitHub, Godot 4.3 em Linux. Oficial 1.173/1.173 em ba6ffaf, shader aprovado, integridade PASS, regiões 206/206, construções 341/341 e mapas 157/157. A falha intermitente da pendência 8 ocorreu em rodada anterior.
- Em 70e5126, fauna 205/205, viagem com casa e curral 272/272, 18 interrupções com 44/44 na reabertura. [Resultados](../docs/0110_TESTES.md) e [custos](../docs/0110_MEDICOES.md).
- Pendências 20 e 21. Obter o HTML original da Oficina 2, verificar a cópia com humanos, revisar acabamento e medir em Android. Não testar sobre a única cópia de uma partida.

### Oficina 2 · conferência (2026-12-19, Claude)

- **Máquina:** contêiner Linux na nuvem, Intel Xeon @ 2,30 GHz, 4 núcleos, Chromium 158.0.8127.88 do Playwright sem
  janela, Node 22.23.5. **Não é celular.** Arquivos temporários fora do projeto. Detalhes no diário.
- **Arquivos:** o sha256 do HTML é o escrito no `.md` dele; o do artefato do link é o do arquivo.
- **Abertura** da Oficina 2 original: cerca de 240 ms, 0 erros de página, 0 erros e 0 avisos no console, as 9 abas
  visíveis e o Criador primeiro. Em 1280 × 900 e numa tela de celular **simulada** (360 × 800, densidade 2).
- **Exportador** (`tools/oficina_export/`), sem nenhuma mudança:
  - `fazer_copia_de_trabalho.py` funcionou nas duas oficinas (+342 bytes, 1 linha);
  - natação: os 19 arquivos crus de `exportar_natacao.js` saíram idênticos byte a byte entre a Oficina 1 e a 2. As
    9 folhas de `montar_folhas.py` saíram iguais pixel a pixel entre as duas e às fontes do repositório, e o
    `swim_metadata.json` ficou igual ao do repositório, inteiro.
- **Player01 em todas as animações:** 276 animações × 8 direções × todos os quadros × 2 camadas (corpo e armadura
  acolchoada) = 37.568 quadros em cada oficina. **0 diferentes**, 0 vazios, 0 erros de página.
- **Arte do jogo embutida:** os 4 recortes (salgueiro, carvalho e duas pedras) são idênticos byte a byte a regiões de
  `assets/world/user_trees/arvores_16_especies.png` e `assets/world/user_stone/rochas_8_tipos.png`, sem redimensionar
  nem suavizar.
- **Suavização:** só na imagem de referência carregada do aparelho, que não é exportada. O personagem é desenhado
  sempre sem suavização e com zoom inteiro.
- **Não testado:** Android real; o Criador clicado de verdade; o visual novo e as peças novas em movimento; o ZIP por
  camadas e a receita; exportar um personagem novo para o jogo. O jogo não mudou: a suíte oficial e as baterias não
  rodaram.

### Conferência da 0.10.8 numa segunda máquina (2026-12-19, Claude)
**Máquina:** contêiner Linux na nuvem, Intel Xeon @ 2,30 GHz, 4 núcleos visíveis, 15 GiB,
Godot 4.3.stable.official.77dcf97d8, fases gráficas com Xvfb e Mesa 25.2.8 llvmpipe. Clone novo de `754ddd2` (e um de
`df06a00` para as comparações), cada um importado duas vezes (1ª: os 7 erros conhecidos da fonte; 2ª: 0). Pastas XDG
isoladas, uma Godot por vez. Detalhes no diário e em `docs/0108_EVIDENCIAS.md` ("Conferência numa segunda máquina").
- Mapas e viagens (`run_maps_0108.py --base`, base `df06a00`): 18 processos, **157/157**.
- Suíte oficial: 93 processos, 92 com código 0; 60 fases, **1.169 aprovações e 1 falha**. A falha é
  `atlas_optimization_f` (saída do lago azul, 52 pixels em 4 posições), a mesma cena e o mesmo número do Codex
  (pendência 8). Shader da natação: `TUDO CERTO`. `compat0101`: 7/7.
- Integridade da 0.10.5: **PASS** (202 processos, 23 interrupções forçadas, 152 linhas PASS, 0 falhas).
- Regiões da 0.10.6 (`--suite`): **206/206** em 7 fases.
- Construções da 0.10.7 (`run_building_stream.py`): **PASS**, 341 verificações, 0 falhas, 7 interrupções forçadas.
- Validador do mundo: 0 problemas, as 6 passagens de caverna ok. Corredor 2/2. Casa 10 + 80 + 73. Salão 1 + 98.
  Registros antigos 5 + 7 + 8.
- Partidas antigas abertas na 0.10.8: a da 0.10.7 (`df06a00`) e a da 0.10.6 (`9a9ec34`) passaram em `persist0104_b`,
  9/9 cada (a da 0.10.6 passou antes em `persist0104` na própria 0.10.6, 27/27).
- Abertura, em pares alternados contra a 0.10.7 (`open_ms` da fase `bp_measure`; outro medidor, não o do Codex): sem
  casas, mediana 756,1 → 732,2 ms (0.10.8 mais rápida em 5 de 6 pares); com 6.000 peças, 1.169,3 → 1.260,5 ms, sem
  diferença consistente (por par: −12,3; +31,7; −12,6; +269,8 ms). **A abertura mais lenta do Codex não se repetiu.**
- Minimapa (20 aberturas, 3 processos de cada versão): RSS final 400,23 / 398,35 / 400,23 MB (0.10.7) contra
  404,77 / 405,25 / 405,43 MB (0.10.8), **cerca de 5,0 MB a mais**, como o Codex mediu. Sobe uma vez só, na segunda
  abertura; nas 18 seguintes, de +0,02 a +0,16 MB. Textura presa ao fechar: 20 de 20 (0.10.7) contra 0 de 20 (0.10.8).
- **Não testado:** Android ou qualquer celular, e APK; sessões de 30 ou 60 minutos e o `soak` de 600 s; os
  experimentos `inventory` / `disk` / `pack`; a série `measure_maps_0108.py` e as fases `walk` e `debug`; as
  comparações `map_digest` / `map_render` (28 capturas); `building_city`; partidas da 0.10.3, 0.10.4 e 0.10.5.

### 0.10.8 · Dados do mundo (2026-12-19, Codex)
**Máquina:** Linux AMD EPYC 9V45, duas CPUs de cota, Godot 4.3, XDG separados, Mesa por software. Primeira importação
com os sete erros conhecidos de fonte e tema e segunda sem erros. Resultados e limites em `docs/0108_EVIDENCIAS.md` e
`docs/0108_TESTES.md`.
- Suíte oficial com 1.169 aprovações e uma falha em `atlas_optimization_f`, saída do lago azul (52 pixels em 4
  posições). A 0.10.7 também falhou no controle. `compat0101` passou (7/7), shader sem diferenças em 27 casos. A pessoa
  responsável aprovou a saída da água em jogo. Não mudar natação nem tolerâncias sem a pessoa responsável (pendência 8).
- Integridade passou em 202 processos, 23 encerramentos forçados e 147 comparações. Regiões passaram 206/206 e
  construções 341/341 com sete interrupções forçadas.
- Mapas e viagens: `python3 tests/run_maps_0108.py /pasta/nova`, em clone importado duas vezes e com `GODOT` definido.
  Na comparação com `--base` foram 157/157, com preparação e reaberturas. Casa de 36 registros: 10 + 80 + 73. Saves de
  0.10.3 a 0.10.7 testados nos cenários documentados.
- Iguais os 1.321.984 tiles e planos dos quatro mapas, assim como 28 capturas RGBA entre a 0.10.7 e a 0.10.8. A falha
  do atlas compara com a 0.10.2, em condições diferentes.
- Sem Android físico, sem APK, sem sessões de 30 ou 60 minutos, sem falha física do armazenamento.

Os testes das versões anteriores (0.10.7 e antes) estão no diário.

## Em andamento

- **Prévia 0.11.0 da fauna: revisada, esperando a pessoa responsável** (seção "Prévia 0.11.0 da fauna", acima).
  - Decisões dela: juntar ou não a prévia (29); qual desenho o Slime usa (22); o número da próxima versão (29); se o
    HTML da Oficina 2 entra no projeto (20 da branch da fauna e 19; pergunta feita de novo em 2026-12-20, resposta não
    informada até este fechamento).
  - Consertos pedidos pela revisão, no código da prévia: 23 e 24 (registros e gravações do arquivo mestre), 25 (pernas
    do cavaleiro e cavaleiro de costas) e 26 (instalador da fauna na Oficina 2).
  - Medições a corrigir ou repetir no Android: 27. Acompanhar: 28 (equilíbrio da fauna).
- **Oficina de personagens: a equipe usa agora a Oficina 2** (pendência 19, aberta).
  - Decisão da pessoa responsável (2026-12-19), nas palavras dela: "Pronto terminamos mandei o link e tudo é esse que
    a gente vai usar agora o super HD kkk."
  - O Claude criou a Oficina 2 a partir da Oficina 1. A primeira fica guardada como referência histórica
    da natação. O trabalho seguinte parte da Oficina 2.
  - `Oficina_de_personagens_2.html`: sha256 `0b55c02f55665ab21009e7e258890a04978fed086672ca240830fb57d2f90e14`,
    1.259.627 bytes. O `.md` que veio junto: sha256 `d9b4e6c5…6dd0`. **Os dois ficam fora do repositório**, como os
    da Oficina 1. O que ela traz e a conferência estão em `docs/REFERENCIA_OFICINA_DE_PERSONAGENS.md`.
  - Link: artefato `8b005d25-979d-4c19-9b6d-82348ee97304`, na conta da pessoa responsável. **Só ela abre** (o Codex
    não abre). O link da Oficina 1 (artefato `82f346e6…`) parou de abrir.
  - O exportador `tools/oficina_export/` funciona com ela sem mudança, e o player01 sai idêntico ao da Oficina 1.
  - A, B e C referem-se apenas aos estilos da Oficina 2. A é o padrão, B usa contorno de 2 px e cores mais
    fortes e C usa metade da densidade com ampliação de 2×.
  - **A escolha de estilo da pessoa responsável não está registrada.** "Super HD" não é escolha de A, B ou C.
  - A folha da guerreira prateada e o print do celular, que a 19 dava como faltando: a pessoa responsável mandou as
    duas num chat do Claude. O texto do Claude para o outro chat pedia para anexá-las lá, mas não há registro de que
    chegaram ao chat que fez a Oficina 2. **Não estão no repositório.** Se precisar, pedir a ela.
  - Em 2026-12-20, na revisão da prévia da fauna, o Claude usou o HTML original (fora do repositório) para testar o
    instalador da fauna: o original não muda, e os 37.568 quadros do player01 gerados na cópia com fauna saem
    idênticos aos da Oficina 2 original. Mas o exportador (`fazer_copia_de_trabalho.py`) recusa a cópia com fauna, e
    o botão da fauna cobre controles no celular (pendência 26). Para exportar o player01, usar a Oficina 2 original.
- **player01: continua esperando a pessoa responsável.** Antes de mudar qualquer coisa, perguntar a ela:
  - (a) qual visual e qual estilo da Oficina 2 usar no player01;
  - (b) como ela quer o protagonista novo;
  - (c) em qual chat fazer.
  - **Pergunta feita, sem resposta registrada:** guardar a Oficina 2 (e a 1) dentro do projeto, numa pasta com
    `.gdignore`? Feita de novo em 2026-12-20, ligada à 20 da branch da fauna (o Codex precisa do HTML para o painel
    de fauna). Hoje a regra é deixar fora do repositório; só muda com o "sim" dela.
  - Na troca do player01 valem as regras da 19: o visual novo e as peças novas validados em movimento; aprovação das
    capturas no cenário antes da troca; fontes antigas e saída da água preservadas. Se mudarem as expectativas de
    `swimanim`, `compat0101` ou `atlas_optimization`: avisar antes, separar o commit e explicar cada troca no diário.
- **Abertas mais importantes:**
  - **18 (junto das 5 e 6, no aparelho):** conferir a abertura e o minimapa num aparelho real. No Intel do Claude, a
    abertura mais lenta não se repetiu; o RSS cerca de 5 MB maior depois de reabrir o minimapa se repetiu, uma vez só.
  - **5 e 6:** medir num celular de verdade e testar o Android em aparelho real. Precisam de um aparelho.
  - **17:** pico na chegada a áreas densas, no AMD do Codex: até 131,93 ms no ensaio da 0.10.7; no ensaio da 0.10.8, um
    passo de 235,708 ms (0.10.7) e 241,658 ms (0.10.8). Compare só dentro de cada ensaio. Reproduzir com
    `tests/building_city.gd` antes de mexer.
  - **15:** o registro e a gravação do mundo continuam globais (33–36 ms por gravação adiada com 6.001 peças no Intel
    do Claude, medido na 0.10.7). A prévia da fauna tem o mesmo tipo de problema com os registros dos animais
    (pendência 23).
  - **8:** `atlas_optimization_f` falhou de novo na suíte da 0.10.8 nas duas máquinas (52 pixels em 4 posições). A
    decisão é da pessoa responsável: tornar a cena determinística ou tratar a fração 1,0 como empate. Não alterar o
    teste sem ela.
- **Também abertas:** 7 (`compat0101`, oscilante; passou 7/7 nas duas suítes da 0.10.8), 10 (voltar para uma versão
  anterior perde progresso) e 11 (custo da gravação por gerações).
- **Recomendação do Codex** (`docs/0107_STREAMING_RELATORIO.md`, último parágrafo): medir as pausas de chegada a áreas
  densas num aparelho real, junto com o custo das gravações; dividir os registros em disco (pendência 15) só com
  orçamento, migração e recuperação transacional próprios. Mapas sob demanda, texturas, animais e rede ficaram fora da
  0.10.7 e não são pendências. (Nota de 2026-12-20: os animais viraram a prévia 0.11.0, acima.)
- **Esperando decisão da pessoa responsável:** 9 (`ignore_save_on_start`), 16, 22 (Slime) e 29 (juntar a prévia e o
  número da versão), além das perguntas do player01 acima. **Não fazer a 16 sem um "sim" dela. Não juntar a prévia
  sem a decisão dela.**
- **Pendência 13: não é próximo passo do jogo.** É só da cópia de teste no navegador (decisão da pessoa responsável,
  2026-12-18). Não mexer no código do jogo por causa dela.
- **Pendência 14: opcional**, só se a pessoa responsável quiser abrir a cópia num aparelho de verdade. Não é teste do
  jogo nem do Android (esses são as pendências 5 e 6).
