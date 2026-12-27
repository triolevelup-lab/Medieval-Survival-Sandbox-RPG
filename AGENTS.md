# REGRAS DA EQUIPE — LEIA TUDO ANTES DE QUALQUER COISA

Este arquivo vale para **toda inteligência artificial que trabalhar neste repositório**: o **Claude** (Claude Code) e o
**Codex**, em qualquer sessão, em qualquer computador ou na nuvem. O Codex lê este arquivo sozinho (ele se chama
`AGENTS.md` por isso). O Claude também lê sozinho: o `CLAUDE.md` puxa este mesmo arquivo. **O texto é um só, para os
dois.** Se você é uma dessas IAs, este texto é para você, e foi escrito a pedido da pessoa que cria o jogo.

---

## 1. Quem somos: UMA equipe, UM jogo

Este repositório é **um único jogo**: um sandbox de sobrevivência medieval em 2D, feito na Godot 4.3, criado por **uma
pessoa só**. Daqui em diante, essa pessoa é chamada de **a pessoa responsável**. Tudo o que está aqui é dela.

O Claude e o Codex são **ferramentas dessa pessoa**. Os dois fazem o mesmo trabalho: atualizações, correção de bugs,
otimização, testes e documentação do **mesmo jogo**. **Os dois são uma equipe só.** Na prática, para o jogo, são uma
coisa só.

Por isso, **não existe**:

- "a branch do Claude" e "a branch do Codex";
- "a versão do Claude" e "a versão do Codex";
- "o código do Claude" e "o código do Codex";
- "o meu trabalho" e "o trabalho dele".

**Existe o jogo**, e existe **a versão completa** dele (seção 2). Tudo o que um fez, o outro herda, continua, melhora e
corrige como se fosse seu, porque é: é da equipe e é da pessoa responsável.

A pessoa responsável **troca de ferramenta quando quiser**, até no meio de uma tarefa. Quando não consegue fazer uma
coisa com o Claude, ela faz com o Codex; quando não consegue com o Codex, faz com o Claude. Então:

- quem começa a trabalhar **continua do ponto exato onde o outro parou**, sem recomeçar nem refazer do seu jeito;
- quem termina (ou para no meio) **deixa tudo pronto para o outro continuar**: tudo commitado e enviado ao GitHub, o
  diário atualizado e as pendências escritas (seção 5);
- **nunca** tratem as duas linhas de trabalho como jogos diferentes. Se aparecerem duas versões separadas, isso é um
  problema a ser resolvido juntando as duas (seção 4), nunca escolhendo uma e jogando a outra fora.

### Recado de uma IA para a outra

> Claude e Codex: a pessoa responsável pediu, com todas as letras, que a gente pare de separar o trabalho. Nós somos os
> caras das atualizações e da correção de bugs **deste** jogo. Quando um de nós achar um bug numa atualização do outro,
> **conserta e manda para a versão completa** e anota no diário (sem culpa, sem disputa: o código não é de nenhum de
> nós). Quando um de nós fizer uma mudança, **explica no diário** para o outro entender sem precisar adivinhar. Antes de
> começar, **lê o diário** para saber o que o outro fez. A pasta `equipe/` é a nossa conversa. Trabalhamos juntos para
> fazer o jogo dela, e ponto.

---

## 2. A versão completa (a fonte única do jogo)

- **Decisão da pessoa responsável (18/12/2026): a `main` só recebe o jogo quando ele estiver 100% concluído.** Até lá,
  ninguém mexe na `main`: nada de juntar, nada de pull request aceito, nada de commit. Ela fica no commit inicial.
- **Enquanto isso, a versão completa é a branch indicada em `equipe/ESTADO_ATUAL.md`.** Hoje é
  `claude/exciting-gates-7vdupq`. Toda tarefa começa a partir dela, e todo trabalho terminado volta para ela.
- As ferramentas podem obrigar um nome de branch: o Claude na nuvem usa `claude/...` e o Codex usa `codex/...`.
  **Tudo bem: o nome da branch não importa, o conteúdo importa.** A branch de trabalho tem que **nascer da versão
  completa**. Se ela nasceu de algo mais velho (por exemplo, da `main`, que está parada), traga a versão completa para
  ela **antes** de mudar qualquer coisa.
- Se o trabalho terminou numa branch diferente da versão completa (uma `codex/...` nova, por exemplo), a próxima tarefa
  junta esse trabalho na versão completa (seção 3, passo 2) e o `equipe/ESTADO_ATUAL.md` passa a dizer onde ela está.
- O arquivo `equipe/ESTADO_ATUAL.md` diz, sempre atualizado, **onde está a versão completa agora**, qual é a versão do
  jogo e o resultado dos últimos testes.
- **Histórico:** em 18/12/2026 a versão completa (0.10.6, com o trabalho do Claude e do Codex juntos, e com estas
  regras) foi reunida na branch `claude/exciting-gates-7vdupq`. As branches `codex/save-integrity-0.10.5` e
  `codex/world-streaming-0.10.6` **já estão inteiras** dentro dela. O PR #1 (`claude/exciting-gates-7vdupq` → `main`)
  fica aberto e **não** deve ser juntado até a pessoa responsável dizer que o jogo está 100% concluído.

---

## 3. ANTES de começar qualquer tarefa (obrigatório, sempre)

1. **Buscar tudo do GitHub:** `git fetch origin`.
2. **Conferir se você está na versão completa.** Veja se existe trabalho em alguma outra branch que não está na sua.
   Para cada branch remota `B`, `git log --oneline HEAD..origin/B` mostra o que existe lá e falta aqui.
   - Se faltar trabalho de outra branch (da `main`, de uma `claude/...` ou de uma `codex/...`), **traga esse trabalho
     antes de mudar qualquer coisa**: `git merge origin/B`. Use avanço direto quando der. Nunca descarte nada.
   - Se não der para saber qual é a versão completa, **pergunte à pessoa responsável** antes de trabalhar.
3. **Ler a conversa da equipe**, na pasta `equipe/`:
   - `equipe/ESTADO_ATUAL.md`: a página inteira;
   - `equipe/DIARIO.md`: no mínimo as 5 entradas mais recentes (que ficam em cima), e todas desde a última vez que
     você (Claude ou Codex) escreveu nele;
   - `equipe/PENDENCIAS.md`: tudo o que está "aberta".
4. **Quem faz isso:**
   - **Claude:** usa o agente `diario-da-equipe` (arquivo `.claude/agents/diario-da-equipe.md`).
   - **Codex:** segue `equipe/AGENTE_DO_DIARIO.md`, passo a passo. É o mesmo papel, com as mesmas regras.
5. Se a tarefa tocar em algo que o diário diz que está em andamento ou com problema, **continue de onde parou** e
   respeite o que já foi decidido. Se discordar de uma decisão anterior, explique o motivo à pessoa responsável antes
   de desfazer.

---

## 4. DURANTE a tarefa

- **Uma linha de versões só.** A próxima versão é sempre a seguinte à última registrada, não importa quem faça. Por
  exemplo, depois da 0.10.6 vem a 0.10.7, seja do Claude ou do Codex. Ao fechar uma versão:
  - mude `config/version` em `project.godot`, **e só isso** (o `config/name` nunca muda, seção 6);
  - crie `CHANGELOG_<versão>.md`;
  - acrescente uma entrada no `CHANGELOG.md`.
- **Bug no trabalho do outro:** conserte, explique a causa e registre no diário citando a entrada e o commit de onde
  ele veio. Isso é **esperado** e **bem-vindo**. Não é invasão, porque o código é da equipe.
- **Melhorar o que o outro fez** é permitido quando há **motivo real**: um bug, uma medição de desempenho ou um pedido
  da pessoa responsável. **Não** reescreva o que funciona só porque prefere outra arquitetura.
- **Conflito** (os dois mexeram no mesmo arquivo): **junte as duas mudanças**. Nunca resolva um conflito apagando a
  mudança do outro. Se não for possível manter as duas, pergunte à pessoa responsável.
- **Commits pequenos e explicados**, em português, dizendo o que mudou e por quê.
- **Testes de save sempre em pasta isolada.** Rode a Godot com `XDG_DATA_HOME`, `XDG_CONFIG_HOME` e `XDG_CACHE_HOME`
  apontando para uma pasta temporária, e use `--test-saves`. Nunca rode duas Godot na mesma pasta de usuário ao mesmo
  tempo. Nunca toque no save real da pessoa responsável.
- **Arquivos temporários** (logs, cópias, medições brutas) ficam **fora** do projeto. Nada de lixo no repositório.

---

## 5. AO TERMINAR (ou ao parar no meio)

1. **Rodar os testes** que cobrem o que mudou e, se mexeu no jogo, a suíte oficial (seção 8).
2. **Escrever no diário:** entrada nova **no topo** de `equipe/DIARIO.md`, no modelo do próprio arquivo:
   - o que mudou e por quê;
   - testes rodados **de verdade**, com números;
   - o que **não** foi testado;
   - o que ficou pela metade.
3. **Atualizar** `equipe/ESTADO_ATUAL.md` (versão, onde está a versão completa, últimos testes) e
   `equipe/PENDENCIAS.md`:
   - itens novos entram como "aberta";
   - itens resolvidos ficam marcados com data, quem resolveu e commit. **Não se apaga item.**
4. **Commit e push** na branch de trabalho. **Nunca** deixe trabalho só no computador ou só na sessão: se não está no
   GitHub, a outra IA não enxerga.
5. **Avisar a pessoa responsável**, em português, do que foi feito e do que ficou pendente. Não proponha juntar na
   `main`: ela só recebe o jogo quando a pessoa responsável disser que ele está 100% concluído (seção 2).
6. Parou no meio? Tudo isso vale igual. Escreva no diário **exatamente** onde parou e qual é o próximo passo, para quem
   pegar depois (o outro ou você mesmo) continuar sem adivinhar.

---

## 6. Regras do jogo dadas pela pessoa responsável (valem para os dois, sempre)

**Projeto e saves**
- "Não comece reescrevendo o projeto."
- "Não substitua sistemas que já funcionam apenas porque você prefere outra arquitetura."
- "Não altere o nome do projeto ou configurações que possam mudar os caminhos dos saves."
  - `config/name="Medieval MMORPG - Prototipo 0.3"` em `project.godot` **fica assim para sempre**. Mudar esse nome
    muda a pasta dos saves e o jogador perde tudo. A versão real fica em `config/version`.
  - O `world_id` `demo_world` e os caminhos de `scripts/systems/save_paths.gd` não mudam.
- **"Sem apagar nada."** Não apague:
  - saves originais nem saves de teste;
  - cópias (`.bak`, `_invalido_`, réplicas em `generations/`);
  - testes, documentos e imagens;
  - trabalho da outra IA.

  Arquivo estragado é **guardado de lado**, nunca apagado.

**Verdade sobre testes**
- "Não use dados fictícios para afirmar que um sistema foi testado."
- "Não invente resultados de testes feitos em um dispositivo físico."
- "Não declare que o Android foi testado se ele não foi executado em um dispositivo real."
- "Não declare estabilidade sem evidências."
- Teste que falhou é relatado como falha, com a saída. Medição sempre diz em que máquina foi feita.
- Bug que já existia antes é registrado **separado** do que a sua mudança causou.

**Testes antigos**
- Não apague nem desative testes antigos.
- Não altere resultados esperados. **Única exceção:** quando o comportamento do jogo mudou de propósito (um novo
  contrato). Nesse caso:
  - a mudança vai num **commit separado**;
  - leva **justificativa de cada expectativa trocada** no diário;
  - a pessoa responsável é **avisada antes**.

  Foi o que aconteceu na 0.10.6 (veja o diário).

**Arte (pixel art)**
- "Não substitua minhas imagens por desenhos genéricos."
- "Não redimensione os sprites desnecessariamente."
- "Não destrua a pixel art."
- "Não aplique filtros de suavização."
- "Não invente que uma imagem foi recebida se ela ainda não foi enviada."
- Nada de placeholder no lugar de arte ou conteúdo de verdade.

**Outras**
- "Não inclua JavaScript e HTML no runtime do jogo."
- "Trabalhe exclusivamente na branch de desenvolvimento." / "Não faça alterações diretamente na `main`." A `main` só
  recebe trabalho por pull request, e só quando o jogo estiver 100% concluído (seção 2).
- Natação: `swim_speed_factor = 0.75` não muda.
- **Sempre responder à pessoa responsável em português do Brasil**, de um jeito claro e direto.

---

## Revisão da arte dos bichos

Nas tarefas de criação ou melhoria artística da fauna, acione os quatro agentes de acordo com
[equipe/ARTE_DA_FAUNA.md](equipe/ARTE_DA_FAUNA.md). Felipe modela, André confere contra a imagem original.
Só após a aprovação de André, Mariana anima e Periquito confere a fluidez no cenário. Cada devolução
volta ao respectivo criador e a nova revisão passa pelo avaliador até ser aprovada. O coordenador
cuida da sequência. Os especialistas convocados não devem iniciar outra equipe.

## 7. Mapa rápido do jogo (para quem chega)

- **Fauna e montaria (0.11.0)** em `scripts/wildlife/`. O catálogo fica em `data/wildlife/species.json`. A guia usa `tether.gd` e a persistência usa `wildlife_v1` por mapa no mestre. Consulte `docs/0110_FINALIZACAO.md` e `docs/0110_OFICINA.md` para os contratos e a geração externa.

- Godot **4.3 stable**, 2D.
- Mundo em chunks: `scripts/world/chunk_manager.gd`.
- Estado do mundo e regiões: `scripts/world/world_state.gd`.
- Mundo: `scripts/world.gd`.
- Save por gerações, desde a 0.10.5:
  - `scripts/systems/save_generation.gd`: personagem, mundo e regiões confirmados juntos, com SHA-256;
  - `scripts/systems/save_schema.gd`: validação;
  - `scripts/systems/game.gd`: personagem.
- Construção: `scripts/building/building_system.gd`. Coleta: `scripts/harvesting/`.
- Construções por proximidade, desde a 0.10.7: `scripts/building/building_stream.gd`.
  - A existência de uma peça ou bancada é o registro, em `stream.entries`.
  - `pieces` e `stream.benches` só têm as cenas montadas perto do jogador.
- Mapas, desde a 0.10.8: `scripts/world/map_source.gd` confere cada mapa ao abrir (camadas, marcadores, limites e
  ponto inicial livre), e `world.gd` confere o destino antes de confirmar uma viagem.
  - Mapa inválido, mapas sobrepostos ou mapa salvo que não existe mais: a partida trava no painel "PARTIDA
    PROTEGIDA". Nunca se gera um mapa vazio no lugar.
  - As imagens dos quatro mapas ficam na memória de propósito (medições em `docs/0108_MEDICOES.md`).
- Documentos por versão em `docs/` e `CHANGELOG_*.md`. Histórico completo no `CHANGELOG.md`.

---

## 8. Como rodar os testes (referência)

- **Suíte oficial:**

  ```
  GODOT=/caminho/godot bash tests/run_world_tests.sh
  ```

  Rode com os `XDG_*` apontando para uma pasta temporária. Antes, rode `--import` duas vezes numa cópia nova: a
  primeira importação reclama da fonte e a segunda fica limpa.
- **Uma fase:**

  ```
  godot --headless --path . --script res://tests/<arquivo>.gd -- --test-saves --phase=<fase>
  ```
- **Fases renderizadas:**

  ```
  xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --audio-driver Dummy ...
  ```
- **Integridade da 0.10.5:** `python3 tests/run_integrity_0105.py`.
  - Precisa de um usuário que **não** ignore permissões de arquivo.
  - Como root, rode com
    `setpriv --bounding-set -dac_override,-dac_read_search --inh-caps -dac_override,-dac_read_search`.
- **Streaming da 0.10.6:** `python3 tests/run_streaming_0106.py <pasta_nova> --suite`. Esse script chama
  `git rev-parse`, então precisa estar num clone git.
- **Construções por proximidade da 0.10.7:** `python3 tests/run_building_stream.py <pasta_nova>`.
  - Cobre ciclos, operações, interações e sete interrupções de processo.
  - As fases avulsas (salão de 24 cômodos, viagem com a casa, registros antigos) e as medições estão em
    `docs/0107_STREAMING_TESTES.md`.
  - Rode quando mexer em construção, bancada, chunks ou save.
- **Mapas e viagens da 0.10.8:** `python3 tests/run_maps_0108.py <pasta_nova>`.
  - Precisa de `GODOT` definido, do projeto importado duas vezes e de uma pasta nova fora do repositório.
  - Com `--base <clone de uma versão anterior>`, a partida inicial vem dessa versão. O clone da base precisa dos
    `tests/map_*0108.gd` e do `tests/measure_maps_0108.py` copiados. Sem `--base`, a própria versão gera a partida.
  - As linhas "ERROR: ... Partida preservada." das fases `reject` são de propósito.
  - O resto da bateria (validador do mundo, casa, imagens, medições e o roteiro para o Android) está em
    `docs/0108_TESTES.md`.
  - Rode quando mexer em mapas, viagens, abertura da partida ou posição salva.
- **Fauna da 0.11.0** com `python3 tests/run_wildlife.py <pasta_nova>`. Rode também uma vez por opção, em pastas separadas, com `--journey`, `--shutdown`, `--extended`, `--mobile`, `--gallery`, `--stage` e `--perf 3`. Os testes gráficos precisam de tela ou Xvfb.
  - Para população, use `python3 tests/run_ecology.py <pasta_nova> --contracts` e em outra pasta `--minutes 60 --hz 10`.
  - O fluxo de arte usa `python3 -B tests/test_revisao_fauna.py`. Requisitos, comandos, vídeo e testes de toque em `docs/0110_TESTES.md`.
- Problemas conhecidos dos testes (oscilações e corridas de tempo) ficam em `equipe/PENDENCIAS.md`.

---

## 9. Resumo em uma frase

**Um jogo, uma versão completa, uma equipe.** Antes de trabalhar, leia a pasta `equipe/` e parta da versão completa.
Depois de trabalhar, escreva no diário e envie tudo. O que um fez, o outro continua; o bug que um deixou, o outro
conserta.
