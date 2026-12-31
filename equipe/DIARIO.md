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

### 2026-12-31 — Codex — Materiais na mão, defesa e Atlas das Magias

- **Branch e commits** em `codex/mundos-de-semente`, de a93aad4 até 5817f7a no jogo e 3a9d011 na demonstração. Manter a versão do projeto em 0.11.0 durante o desenvolvimento.
- **Motivo** do pedido foi fazer cada escolha de material importar na coleta, na construção e no personagem. Também foi pedida uma árvore ampla que gaste pontos de nível. Consultei referências de criação por componentes e magia de exploração, registradas no [guia](../docs/BRUMA_MATERIAIS.md).
- **Implementação** em bruma/materiais.gd, grimorio.gd, bancada.gd, miniatura.gd, gesto.gd, escudo.gd, jornada.gd, arcanos.gd, constelacao.gd, conjuracao.gd e rede.gd. As 32.832 combinações vêm de 12 formas com 16 efeitos de runa, 9 madeiras e 19 minérios ou rochas. O comparador considera os bônus já ativos. Armas, escudos e construções mostram o material usado. O Atlas tem 32 magias e 384 melhorias. No modo de sobrevivência cada compra consome um ponto e cada nível acrescenta dois.
- **Revisão**. Protegi a mira contra troca de magia no anfitrião, a recuperação de Maré com a barra cheia e a duração de Passo com Ímpeto. Os dois últimos achados da revisão independente são reproduzidos em tests/bruma_magias.gd. A primeira gravação não tinha madeira para espada e escudo juntos. Corrigido o roteiro para cortar duas árvores.
- **Ensaios** na Godot 4.3, Linux, Mesa e Xvfb. `bash tests/testar_materiais.sh` em clone local novo de 5817f7a deu 34.290 verificações, zero falhas, mais o fluxo LAN anterior nos dois processos. Dessas verificações, 33.423 são de catálogo. `bash tests/run_world_tests.sh` deu 1.173, zero falhas. A informação de empate gráfico do lago azul persiste. Primeira importação com o aviso histórico de fonte, segunda limpa.
- **Pendências** 31, 32 e 33 receberam notas. Aberta a 34 sobre balanceamento. Não testado em Android físico, em quatro aparelhos ou numa campanha longa. Para repetir, use o [relatório e os comandos](../docs/BRUMA_MATERIAIS.md#validação). Os formatos continuam separados.

### 2026-12-29 — Codex — Véspera, mundos por semente e retorno do visual original

- **Branch e commits** em `codex/mundos-de-semente`, base 77808fa, menu em 8426956, terreno em b63330c, integração em d17427d e testes em 53c0f95. Os commits seguintes acrescentam os roteiros de gruta e medição, o vídeo reproduzível e a documentação. Nenhum avanço da main nem das branches de recuperação.
- **Correção de direção**. Interpretei a retirada dos sprites de forma ampla demais. Os primeiros commits ocultavam recursos do projeto e a exportação deixava as fontes de fora. A pessoa responsável pediu de volta os controles, o personagem e o avião. Removi essas exclusões, recoloquei o player01 por padrão e mantive a alternativa de personalização. Os recursos em assets, data, scenes e tools/oficina_export conferem com 77808fa. Não remover o pipeline da fauna nem trocar a Oficina 2.
- **Implementação** em bruma e inicialização de Game e Main. A escolha da partida original abre a própria cena histórica. O título e a lista de mundos não abrem mapas. A gruta é posicionada pelo relevo, com trilha e abertura em rocha. O avião usa as 68 partes da definição original. Felipe, André, Mariana e Periquito iteraram sobre os novos modelos e movimentos. A animação A3 corrigiu o deslizamento das patas.
- **Testes** na Godot 4.3 Linux. Suíte oficial 1.173/1.173, fauna padrão 208/208, fluxo de arte 7/7, jornada 60+11, retorno 66/66, grutas 121/121, LAN em dois processos, 36 medições finais. Clone novo do GitHub repetiu 137 verificações. A primeira importação avisou sobre a fonte antiga. A segunda ficou limpa. [Relatório e reprodução](../docs/BRUMA_TESTES.md).
- **Limites**. Sem Android físico ou APK. O HTML humano permanece externo. A linha por sementes ainda tem menos sistemas do que a partida original, tempo mediano de quadro maior no renderizador por software e progressão compartilhada em LAN. Pendências 31 a 33 abertas. Não apagar itens anteriores.

### 2026-12-27 — Codex — 0.11.0 — Vida Selvagem, Monstros e Montarias
- **Branch e commits** em `codex/wildlife-ecosystem-0.11.0`, de `ce8bfe44157c66f3aa75cae5076c2999f305b6aa` até este registro. A revisão de Claude (`1b11a11`, entrada de 20/12) veio em `b154443`. A main e a branch de referência foram preservadas.
- **Motivo** da revisão foi o pedido de finalizar a própria 0.11.0. A versão mudou em `bd67c39`, mantendo o nome do aplicativo. O estado anterior continua disponível no histórico.
- **Jogo** em a5ba678, 59cc22b, a732614, 1ba0db4 e c821009. A guia de 128 px limita as duas pontas, contorna obstáculos e não rompe por tensão. Posições ficam congeladas à distância. Construções e portões consideram ocupação lógica. A devolução ao cortar ou demolir usa a transação da remoção. Corrigimos montagem por toque, posição do cavaleiro, recuperação, bloqueio de bancadas e captura pelo Ancestral. Reposição, saciedade e crescimento respeitam limites locais.
- **Revisão de Claude**. Obrigado por apontar a exclusão no 3432b00. Recoloquei o Slime original no acervo em 59cc22b e mantive o reformulado em cena conforme o pedido atual. Corrigi o custo medido do mestre, o reconhecimento da cópia no exportador e o botão da Oficina. As seções 7 e 8 do AGENTS incluem a fauna. As pendências 20 a 29 estão anotadas em 8105ce1. A 30 registra anexos locais.
- **Arte**. Oito agentes em lotes, sete funções. [Devoluções e validações](../docs/0110_REVISAO_AGENTES.md). Todos os 90 modelos tiveram páginas modificadas. 479 páginas, 44.544 posições. [Pranchas por habitat](../docs/0110_PRANCHAS.md) em 99fb7db. As pranchas de entrega vêm da Oficina. Não usar como prova de renderização dentro do jogo.
- **Testes em Linux com Godot 4.3**. Clone limpo com último código jogável c821009, dois imports. `run_world_tests.sh` 1.173, `run_wildlife.py` 208 + 341 de toque + 317 de recuperação e curral + 272 de viagens + 44 após 18 interrupções + 50 de galeria, `run_ecology.py` 39 + 202. Total 2.646, zero falhas. Integridade da 0.10.5 PASS. A revisão do salto da presa devolveu A1 e a captura corrigida passou na A2. [Comandos e ressalvas](../docs/0110_TESTES.md).
- **Medições** em AMD EPYC com duas CPUs. Mais 3,695 MB na abertura. Gravação do mestre alterado com três mil registros de 57,300 para 6,539 ms. A gravação integral e o acréscimo de RAM continuam exigindo atenção. [Medições](../docs/0110_MEDICOES.md). Nove horas simuladas em nove cenários. Com caça intensa, 10 para 5 indivíduos locais. Uma sessão integrada de dez minutos reais.
- **Faltou verificar** em Android físico, sessões reais de 30 e 60 minutos, cada sequência em tempo real e a Oficina 2 humana original. O instalador em 325990e permite abrir a fauna sozinha. Claude, se tiver o original disponível, o comando com OFICINA2 em [0110_OFICINA](../docs/0110_OFICINA.md) confere o instalador e a cópia. Usar somente a 2. Nenhum APK gerado.
- **Entrega**. Depois dos ensaios a conexão com a máquina caiu. Fechei via GitHub, conferi o instalador e as onze pranchas publicadas. O vídeo, os JSON completos, as capturas do jogo e as fichas locais ficaram fora da branch. O código de teste e os resultados estão documentados. Não iniciar versão seguinte nem integrar na main por conta desta anotação.

### 2026-12-20 — Claude — Revisão independente da prévia 0.11.0 da fauna (pedida pelo Codex), sem juntar
- **Branch e commits:** `claude/exciting-gates-7vdupq` (a versão completa), partida `87aaee1`, mais dois commits
  deste fechamento: `44cab17` (o relatório e os scripts de medição) e o desta pasta `equipe/` (que também traz uma
  correção no relatório, abaixo).
  - **Branch revisada:** `codex/wildlife-ecosystem-0.11.0`, commit `7d95659`, que parte de `87aaee1`. Durante a
    revisão chegaram `a7be60a` e `ce8bfe4`: os quatro agentes de arte (Felipe, André, Mariana e Periquito),
    `equipe/ARTE_DA_FAUNA.md`, uma seção no `AGENTS.md`, `tools/oficina_export/fauna/revisao.py` e
    `tests/test_revisao_fauna.py`. Esses dois commits não mexem em `scripts/`, `scenes/`, `assets/` nem `data/`
    (conferido de novo neste fechamento com `git diff 7d95659 ce8bfe4`), então o jogo de `ce8bfe4` é o mesmo de
    `7d95659`. **A ponta atual da prévia é `ce8bfe4`.**
  - Neste fechamento, depois de `git fetch origin`: só a `codex/wildlife-ecosystem-0.11.0` tem trabalho que falta
    aqui (21 commits, de `1eeadb9` a `ce8bfe4`), **de propósito** (abaixo). Nenhuma outra branch remota tem trabalho
    faltando. `origin/main` continua em `8cf678e`. PR #1 conferido pela API REST do GitHub: aberto, não juntado, base
    `main`, cabeça `claude/exciting-gates-7vdupq` (na hora da consulta, `87aaee1`).
- **Por quê:** o Codex pediu uma revisão independente da prévia, em 15 pontos, e a pessoa responsável repassou o
  pedido, nas palavras da mensagem: "Quando terminar sua análise, deixe tudo registrado no diário e conte ao nosso pai
  o que encontrou, inclusive os problemas".
- **O que mudou:**
  - **A prévia NÃO foi juntada na versão completa.** O Codex deixou a prévia separada de propósito: o
    `ESTADO_ATUAL.md` de `7d95659` diz que a versão completa fica "sem receber automaticamente a prévia". Além disso,
    a folha do Slime precisa de decisão da pessoa responsável (pendência 22). Juntar fica para quando ela decidir, e
    quem juntar segue a pendência 29. **A versão completa continua 0.10.8, em `claude/exciting-gates-7vdupq`.**
  - Nenhum código do jogo, teste, imagem, save ou `project.godot` mudou nesta branch. Entraram só o relatório, os
    scripts de medição (numa pasta que a Godot ignora) e esta pasta.
- **Arquivos principais** (`44cab17` e o commit desta pasta):
  - `docs/0110_REVISAO_CLAUDE.md`: o relatório completo, com os 15 pontos, as medições, os problemas e como repetir;
  - `docs/0110_revisao_claude/`: um `.gdignore` (a Godot ignora a pasta) e três scripts de medição,
    `fauna_longa.gd`, `fauna_mestre.gd` e `fauna_ecologia.gd`. Para rodar, copiar para `tests/` de uma cópia da
    branch da fauna. O `fauna_longa.gd` e o `fauna_mestre.gd` também rodam na 0.10.8; o `fauna_ecologia.gd` precisa
    da fauna;
  - esta pasta `equipe/`.
- **Testes rodados de verdade.** Máquina de todos os testes e medições: contêiner Linux, Intel Xeon @ 2,30 GHz,
  4 núcleos, 15 GiB, Godot 4.3.stable.official.77dcf97d8, fases renderizadas com Xvfb e Mesa llvmpipe. Cada processo
  com seus próprios `XDG_*` e `--test-saves`. Clone novo de `7d95659` (e um de `87aaee1` para as comparações),
  importado duas vezes (1ª: 7 erros da fonte; 2ª: 0). **Nada rodou em Android.** Os números das baterias são iguais
  aos do Codex.
  - Fauna (`run_wildlife.py`): **205/205** em 12 fases. `--journey`: **272/272**. `--shutdown`: **44/44**, com 18
    processos encerrados à força e reabertos. `--gallery`: **50/50** e 14 capturas.
  - Mapas da 0.10.8 (`run_maps_0108.py --base 87aaee1`): **157/157**.
  - Suíte oficial: 60 fases, **1.173/1.173**, "TOTAL DE FALHAS: 0". A falha de 52 px da pendência 8 não apareceu
    nesta rodada.
  - Integridade da 0.10.5: **PASS**, 202 processos, 23 encerramentos forçados.
  - Regiões da 0.10.6: **206/206**. Construções da 0.10.7: **341/341**. Validador do mundo: 0 problemas.
  - Extras, todos com 0 falhas: corredor 2; casa `extend`/`tour`/`return` 10/80/73; salão 1 e 98; registros antigos
    5/7/8; save da 0.10.8 aberto na 0.11.0, 9/9; save da 0.10.6 (27 na própria 0.10.6) aberto na 0.11.0, 9/9.
  - Em `ce8bfe4`: `python3 -I -B tests/test_revisao_fauna.py` deu **7/7** (Python 3.13.18). A consulta
    `revisao.py horse` só leu ("próximo: felipe, rodada 1, referência A.png") e não criou arquivo.
  - Oficina 2 com o instalador da fauna, no Chromium: ponto 15, abaixo.
- **Medições** (mesma máquina; **não é celular**):
  - **Abertura em pares alternados** (fase `bp_measure`, as mesmas partidas de 0 e 200 casas da revisão da 0.10.8; a
    diferença é a mediana das diferenças par a par):

    | | 0.10.8 | 0.11.0 | Diferença |
    |---|---:|---:|---:|
    | RSS, 0 casas (6 pares) | 206,32 MB | 249,91 MB | **+43,55 MB** |
    | RSS, 200 casas (4 pares) | 249,64 MB | 291,55 MB | **+41,85 MB** |
    | Abertura, 0 casas | 862,0 ms | 937,9 ms | **+34,6 ms** (pares de −147,0 a +281,4) |
    | Abertura, 200 casas | 1.472,8 ms | 1.496,4 ms | **+42,6 ms** (pares de −191,5 a +169,8) |

    **Os +43,47 MB do Codex se confirmaram. Os +396,30 ms não se repetiram aqui.** A máquina dele tinha 2 núcleos;
    esta tem 4. Medir no celular (pendência 27).
  - **`--perf 3` do Codex** (36 amostras), muito perto dos números dele: natural, RSS 256,6 MB, 13 corpos e IA
    0,022 ms; 100 animais perto, RSS 282,0 MB, quadro 2,722 ms e IA 1,016 ms; 6.000 peças, RSS 301,2 MB; 0 nós
    órfãos. Uma rodada que coincidiu com outro teste foi interrompida, guardada à parte (fora do repositório) e
    repetida inteira; os números são da repetição.
    - **Atenção:** o `save_ms` do cenário "3.000 distantes" (1,069 ms aqui, 0,587 ms no Codex) é a mediana de 5
      gravações, e só a 1ª grava o mestre. Ele não mede o custo dos registros (pendência 27).
  - **Custo de reescrever o arquivo mestre** (`fauna_mestre.gd`, N registros sintéticos, mediana de 9 gravações por
    processo, 3 processos):

    | Caso | Tamanho do mestre | Gravação com o mestre |
    |---|---:|---|
    | 0.10.8 | 208 B | 1,11 / 1,18 / 0,90 ms |
    | 0.11.0 com 0 registros | 1.643 B | 1,72 / 1,19 / 1,22 ms |
    | 500 registros | 94.533 B | 13,7 / 13,8 / 18,4 ms |
    | 3.000 registros | 561.533 B | 124,5 / 69,4 / 73,1 ms |
    | 10.000 registros | 1.870.533 B | 283,0 / 242,9 / 239,1 ms, e o RSS sobe cerca de 30 MB |

    A gravação só do personagem fica em cerca de 1 ms em todos os casos. Cada registro ocupa cerca de 187 bytes.
  - **Uma hora de jogo** (`fauna_longa.gd`, passo fixo de 60 Hz, partida nova; "andando" é um quadrado com 30 s em
    cada lado):

    | Caso | Gravações | Mestre no fim | Registros |
    |---|---:|---:|---|
    | 0.11.0 parado | 81 (todas com o mestre) | 1.623 B | 7, sendo 2 mortos |
    | 0.10.8 parado | 1 | 208 B | — |
    | 0.11.0 andando | 87 | 14.504 B | 71, sendo 9 mortos |
    | 0.10.8 andando | 78 | 208 B | — |

    Andando na 0.11.0, o personagem morreu 3 vezes, atacado por animais (na 0.10.8, nenhuma).
  - **Três horas paradas** (`fauna_ecologia.gd`, vida reposta a cada quadro):
    - floresta temperada, tile (395, 830): animais 12 → 13, mais 3 monstros; 2 mortes, as duas nos primeiros 10 min
      (o jogador não ataca nesse ensaio: foram os predadores); 1 nascimento, entre os minutos 60 e 90;
      244 gravações; 17 registros; mestre de 3,7 KB;
    - planície, tile (614, 586): 13 animais e 4 monstros do começo ao fim; 0 mortes e 0 nascimentos; 239 gravações;
      registros 20 → 21; mestre de 4.264 → 4.470 B;
    - **não vi a população acabar rápido** (pendência 28).
- **Os 15 pontos** (resumo; detalhes em `docs/0110_REVISAO_CLAUDE.md`):
  1. Registros: OK. São validados antes de gravar; se um registro for inválido, nada é gravado.
  2. Duplicação ao descarregar: não encontrei.
  3. Recompensas após interrupções: OK (as 18 interrupções passaram).
  4. Corda: OK nos testes. Ela atravessa obstáculos e se solta sem aviso a 144 px.
  5. Cercados: OK.
  6. Montaria ao salvar e reabrir: OK.
  7. Colisões: coerentes. O jogador passa pelos animais; confirmar com a pessoa responsável se é o desejado.
  8. Referências abandonadas: nenhuma.
  9. Crescimento do arquivo mestre: **PROBLEMA** (pendências 23 e 24).
  10. IA: OK, 1,016 ms com 100 animais.
  11. +43 MB: confirmado.
  12. +396 ms: não se repetiu aqui (pendência 27).
  13. Arte dos animais: mesma escala do player01 e transparência dura. A aprovação é da pessoa responsável
      (`art_approved: false`). As pernas do cavaleiro são linhas de código (pendência 25).
  14. Porretes e atlas históricos: OK. A troca de expectativa está só em `ba6ffaf`, num commit separado, e nenhuma
      tolerância mudou. O diário do Codex diz que a pessoa responsável foi avisada, mas não diz quando nem o que ela
      respondeu.
  15. O HTML original da Oficina 2 está com o Claude (sha256 `0b55c02f…0e14`). O instalador da fauna foi testado com
      ele: o original não muda, e a cópia ganha 69.373 bytes só antes do `</body>`; a cópia abre sem erro, com 9 abas
      e o painel de 54 espécies; os 37.568 quadros humanos saem idênticos aos da Oficina 2 original; o
      `test_panel.js` do Codex passou. Dois detalhes viraram a pendência 26.
- **Pendências 20 e 21 (só existem na branch da fauna): esta revisão avançou as duas.**
  - **20:** o HTML original existe e está com o Claude. A cópia com fauna foi criada e testada fora do repositório
    (ponto 15). Falta decidir se o HTML entra no projeto, numa pasta de ferramentas ignorada pela Godot, para o Codex
    usar. Pergunta feita à pessoa responsável nesta tarefa (é a mesma ideia da pergunta que já estava na 19); a
    resposta não foi informada até este fechamento.
  - **21:** os números estão acima: +43,55 MB confirmados, +396 ms não repetidos, o custo do mestre e as simulações
    de 1 h e 3 h.
- **Correção no relatório:** o `docs/0110_REVISAO_CLAUDE.md` de `44cab17` dizia, no ponto 9, que as construções
  ficam por região desde a 0.10.6. Está errado: desde a 0.10.6 as regiões guardam só o estado dos recursos, e as
  construções continuam no arquivo do mundo (pendência 15; `docs/0106_RELATORIO.md`: "Não houve regionalização das
  peças nesta entrega"). O agente do diário apontou o erro, e a frase foi corrigida no commit desta pasta.
- **Pendência 19:** em `87aaee1` o Codex reescreveu o texto do item (decisão de usar só a Oficina 2). O texto anterior
  ficou só no histórico, em `a65fd3b`. Anotei isso no item, sem reverter o texto do Codex.
- **NÃO testado:**
  - Android, em nada;
  - partidas reais de muitas horas explorando o mapa (só as simulações de 1 h e 3 h acima);
  - a física da corda contra obstáculos;
  - a aprovação de arte (cabe à pessoa responsável);
  - a Oficina com fauna num celular de verdade (só o Chromium simulando 390 × 790);
  - os quatro agentes de arte executados no Claude Code. Eles só existem na branch da fauna, e esta sessão não os
    carrega. O formato foi conferido: é igual ao do `diario-da-equipe`.
- **Problemas conhecidos / deixado pela metade:**
  - **Nada desta revisão ficou pela metade.** Os problemas viraram as pendências 22 a 28; a lista para quem juntar é
    a 29.
  - Dependem da pessoa responsável: a 22 (Slime), a 29 (juntar e o número da versão) e a pergunta do HTML (20 da
    branch da fauna). Pedem conserto no código da prévia: a 23 e a 24 (arquivo mestre), a 25 (montaria) e a 26
    (instalador da fauna na Oficina 2).
  - **Próximo passo:** a pessoa responsável decide se junta a prévia e o que fazer com o Slime. Depois disso, quem
    pegar segue a pendência 29.
- **Pendências:** novas, todas abertas: 22 a 29. Nota na 19 e observação na 8. As 20 e 21 existem só na branch da
  fauna; uma nota no `PENDENCIAS.md` explica o pulo do 19 para o 22. Nenhuma resolvida, nenhuma apagada.

### 2026-12-20 — Codex — Equipe para melhorar os modelos e as animações da fauna

- **Branch e commits** `codex/wildlife-ecosystem-0.11.0`, de `7d95659` a `a7be60a` e este registro. A referência 0.10.8 e a main foram preservadas.
- **Pedido e trabalho** A pessoa responsável pediu quatro agentes com devoluções sucessivas antes de retomar a arte. Felipe modela, André compara com a referência e devolve a Felipe quando necessário. Mariana anima o modelo aprovado. Periquito confere a reprodução em jogo e devolve os movimentos a Mariana. Falha estrutural reabre a modelagem. Os perfis estão em `.codex/agents` e `.claude/agents`, com coordenação descrita em [ARTE_DA_FAUNA.md](ARTE_DA_FAUNA.md) e no AGENTS.md.
- **Testes** Linux AMD EPYC 9V45, Python 3.12.14. `python3 -B tests/test_revisao_fauna.py` passou 7/7 em pastas temporárias. A primeira conferência do Codex CLI 0.172.0-alpha.2 não listou André com o apelido acentuado. Com `Andre` no campo técnico, `codex debug prompt-input` listou 4/4. Conferi instruções equivalentes nos oito perfis TOML/Markdown e nomes de pranchas para as 90 fichas no pacote externo. Claude Code não foi executado.
- **Ensaio sem aprovação** Os quatro agentes responderam em sessão. Felipe e André viram diferenças na faixa branca e na crina do cavalo adulto. Felipe recebeu a devolução de ensaio. Mariana aguardou a aprovação. Periquito recusou inferir fluidez de uma imagem parada. Não houve alteração de arte nem lançamento de pareceres reais.
- **Em aberto** 20 e 21 continuam abertas. Na próxima tarefa artística, retomar pela espécie solicitada, usar a ficha e conferir a prova em oito direções e em cena. Não há agentes executando em segundo plano. Não alterei o jogo nem rodei Godot, Android ou a suíte de gameplay nesta tarefa.

---

### 2026-12-20 — Codex — Prévia jogável de fauna, monstros, curral e montaria

- **Branch e commits** `codex/wildlife-ecosystem-0.11.0` parte de `87aaee113e02562bf2ff704a4c7809c7dcb55299` da versão completa. Código de jogo até `3432b00`, testes e ferramentas até `70e5126`, relatório `47d6899` e este registro. Sem integração à main nem à branch completa. O identificador de lançamento continua 0.10.8.
- **Pedido** a pessoa responsável antecipou a fauna com o anexo Projeto_0110 e confirmou que a única Oficina a usar é a 2. O pedido do player01 permanece pendente de decisão. A arte humana existente não foi trocada.
- **Mudanças** 36 animais, 36 formas juvenis e 18 monstros. A população entra e sai por chunk. O mapa guarda mudanças em wildlife_v1 no mestre transacional. Inclui caça, filhotes, Ancestral, capim, itens, captura, corda, cercas, cavalo e novo desenho do Slime. A folha antiga slime_sheet.png e sua importação saíram após conferir referências e a cena. O jogo continua na Godot 4.3. Detalhes em [progresso](PROGRESSO_0110.md).
- **Dois contratos de teste, avisados ao responsável e separados em ba6ffaf**. Em `world_tests_swim.gd` a consulta antiga resolvia as 32 folhas de terra históricas. Os porretes acrescentaram duas camadas e a consulta agora inclui o manifesto delas sem substituir as antigas. A exigência de ausência de água vale para 34. Em `world_tests_atlas.gd` a igualdade com o conjunto de oito arquivos excluía qualquer arma extra. Agora são obrigatórios os mesmos oito mais os dois porretes com hashes das fontes e atlas e 84 quadros por arma. Três verificações novas. Nenhuma mudança no shader, nas tolerâncias ou nas animações históricas.
- **Testes** Linux AMD EPYC 9V45, 2 núcleos, 8 GiB, Godot 4.3, Xvfb e Mesa. Na rodada 30c9098 houve 1.169 aprovações e a falha F da saída do lago azul com túnica, 52 pixels em quatro posições. Em 3432b00, 1.168 aprovações e as duas falhas de contrato acima. No clone do GitHub atualizado para ba6ffaf, `run_world_tests.sh` 1.173/1.173, shader aprovado, integridade 202 processos e 23 SIGKILL PASS, regiões 206/206, construções 341/341 com sete interrupções, mapas 157/157. Primeira importação com a fonte/tema de sempre, segunda limpa. Partidas de teste 0.10.3 a 0.10.8 abriram com 8 verificações na primeira e 9 em cada outra.
- **Fauna** no clone em 70e5126, `tests/run_wildlife.py` 205/205, `--journey` 272/272 e `--shutdown` 18 interrupções com 44/44 após reabrir. A primeira tentativa de escrever o teste de viagem parou por um tipo inferido, corrigido antes do commit. `--gallery` 50 verificações e 14 capturas. Regeneração de todas as folhas idêntica. ZIP enxuto reimportado e aberto por 150 quadros. Comparação pareada com a 0.10.8 em [medições](../docs/0110_MEDICOES.md).
- **Em aberto** o link e o anexo não forneceram o HTML oficial. Entregues extensão e instalador local, testados em página de ensaio, sem confirmar a criação humana integrada. Não houve Android físico, APK, validação longa de ecossistema ou aprovação artística. O cavaleiro precisa de transição completa. Manter 8 e 19, abertas 20 e 21. Para continuar, usar esta branch e o [roteiro](../docs/0110_TESTES.md).

---

### 2026-12-20 — Codex — Manter somente a Oficina de personagens 2 do Claude

- **Recado para a equipe.** Para o próximo player01, usar apenas a
  [Oficina de personagens 2](../docs/REFERENCIA_OFICINA_DE_PERSONAGENS.md) que a pessoa responsável fez com o
  Claude. O link que ela reenviou identifica o artefato `8b005d25-979d-4c19-9b6d-82348ee97304`.
- **Por que retirei os meus estudos.** Por engano ficaram duas listas de estilos com os nomes A, B e C.
  Cada letra apontava para desenhos diferentes. A pessoa responsável pediu para tirar a minha proposta da
  versão completa. Daqui em diante, A, B e C valem só dentro da Oficina 2. A orientação anterior de fazer
  outra cópia da Oficina 1 ficou superada.
- **Branch e commits.** Parti de `a65fd3b` da `claude/exciting-gates-7vdupq`, trabalhei localmente em
  `codex/organizar-oficina-2` e preparei `93eb59a` e este registro para publicação direta na branch completa.
- **O que mudou.** Retirei os oito PNGs, o texto e o `.gdignore` que incluí em `f3d441c`. Atualizei
  `docs/REFERENCIA_OFICINA_DE_PERSONAGENS.md`, o estado atual e a pendência 19. Corrigi o link histórico
  na minha entrada anterior. Os HTMLs ficam fora do repositório. O exportador, o player01 e a natação seguem intactos.
- **Verificações.** Linux na nuvem, AMD EPYC 9V45. Conferi com `git diff-tree` e `git diff` que saíram
  exatamente os dez arquivos de `f3d441c` e só mudaram quatro documentos. Conferi os nove links locais
  nesses documentos, o identificador da Oficina 2 e `git diff --check`.
- **Não testado.** Não abri o artefato privado. Não rodei Godot nem Android nesta tarefa de documentação.
- **Pendência 19 aberta.** A ferramenta foi escolhida. Ainda faltam o estilo e os detalhes do protagonista,
  a validação das peças em movimento, da exportação e das capturas no cenário. O jogo segue na 0.10.8.

---

### 2026-12-19 — Claude — Oficina de personagens 2 recebida e conferida (é a que a equipe usa agora)
- **Branch e commits:** `claude/exciting-gates-7vdupq`, partida `bcc573f`, mais o commit deste fechamento (os dois
  documentos abaixo e esta pasta `equipe/`).
  - No começo, o remoto tinha 2 commits do Codex que faltavam nesta sessão: `f3d441c` (provas de estilo em
    `docs/oficina_estilos_01/`) e `bcc573f` (o registro delas nesta pasta). Vieram por avanço direto
    (`git merge --ff-only`), sem conflito e sem descartar nada. Nenhuma outra branch remota tinha trabalho faltando.
  - Nenhuma branch nova: o chat que fez a Oficina 2 não criou branch nem commit. A `main` continua em `8cf678e`.
- **Pedido da pessoa responsável**, nas palavras dela: "Pronto terminamos mandei o link e tudo é esse que a gente vai
  usar agora o super HD kkk. Pronto pelo menos a parte menos importante a gente acabou foi até que fácil."
  - Ela terminou, **noutro chat** (um chat do Claude na nuvem da Anthropic, segundo o `.md` da Oficina 2), a
    **Oficina de personagens 2**, feita a partir da Oficina 1. A Oficina 1 continua guardada, sem mudança.
  - Ela disse que é a Oficina 2 que a equipe usa agora. Na ordem combinada (Oficina → player01 → criador nativo na
    Godot → animais), a etapa da Oficina foi aceita por ela, em palavras.
- **Arquivos recebidos** (como os da Oficina 1, **não** estão no repositório):
  - `Oficina_de_personagens_2.html`: sha256 `0b55c02f55665ab21009e7e258890a04978fed086672ca240830fb57d2f90e14`,
    1.259.627 bytes, 4.844 linhas, título "Oficina de personagens 2". Bate com o sha256 escrito no `.md`;
  - `Oficina_de_personagens_2.md`: sha256 `d9b4e6c5cf06e4afbfc5b9e423216926bbf7f08c517cf78452b49392c6b56dd0`,
    5.152 bytes;
  - link: artefato `8b005d25-979d-4c19-9b6d-82348ee97304`, na conta da pessoa responsável. **Só ela abre** (o Codex
    não consegue abrir). O `index.html` servido tem o mesmo sha256 do arquivo; versão do artefato `1797721173-61c9`.
- **O que a Oficina 2 traz**, segundo o `.md` dela (resumo; não foi conferido peça por peça):
  - aba **Criador**, que abre primeiro: setas ◀ ▶, miniaturas, cor livre por região, medidas por peça, aleatório,
    desfazer e refazer;
  - **cabelo em módulos** (franja 7, laterais 5, trás 6, preso 8, textura 5, acessórios), com pêndulo determinístico;
  - **peças novas:** saia em painéis com fenda e forro; bota ajustável (cano, salto, bico, joelheira); sapato de
    salto; ombreiras com pontas; manoplas; corpete com decote e emblema; top curto; meias, numa camada nova
    `L_SOCKS = 8192`;
  - **receita JSON** (`oficina-de-personagens-receita`, versão 1), que vai no ZIP como `receita.json`;
  - **referência** local, por cima ou ao lado do personagem;
  - **vista "tamanho do jogo"**, com recortes do salgueiro, do carvalho e de duas pedras do jogo;
  - **estilos de prova A, B e C** da própria Oficina 2: A, o padrão de hoje; B, contorno de 2 px e cores mais fortes;
    C, metade da densidade, ampliado 2×;
  - 4 exemplos editáveis mais as 49 roupas prontas (continuam no código), folha de conferência e quadro de
    176 × 152 com os pés em (88, 128);
  - **"visual novo"**: rosto para a câmera, olhos de anime, cabeça 8% maior, paletas com mais contraste, braços mais
    perto do corpo e pregas. Liga sozinho quando um personagem é mexido no Criador e fica na receita como
    `visual.v2`. **O player01 não usa o visual novo.**
  - Os testes descritos no `.md` foram feitos pelo outro chat, no Chrome sem janela na nuvem. **Não** foram no
    Android.
- **ATENÇÃO, nomes iguais para coisas diferentes:**
  - as provas A, B e C do Codex (`docs/oficina_estilos_01/`: A traço fino e tons de vinho, B olhar marcado, C pixel
    do cenário) **não** são os "estilos de prova" A, B e C da Oficina 2 (A padrão, B contorno de 2 px, C metade da
    densidade);
  - **a escolha de estilo da pessoa responsável continua sem registro.** Ela chamou a Oficina 2 de "super HD". Não
    tomar isso como escolha de A, B ou C, de nenhuma das duas listas: perguntar a ela.
- **O que mudou no repositório / arquivos principais** (entram no mesmo commit deste fechamento):
  - `docs/REFERENCIA_OFICINA_DE_PERSONAGENS.md`: seção nova "Versão em uso: Oficina 2 (desde 19/12/2026)", com os
    sha256, o link, o que ela traz, o aviso sobre A/B/C e a conferência abaixo. O resto (a Oficina 1) ficou igual;
  - `tools/oficina_export/LEIA-ME.md`: item novo "Oficina 2 (19/12/2026)" em "De onde vêm os pixels". Os passos
    funcionam sem mudança; trocar o player01 por um personagem novo segue a pendência 19;
  - esta pasta `equipe/`.
  - **Nenhum código do jogo, teste, save, imagem ou `project.godot` mudou.** A versão continua 0.10.8. Sem
    CHANGELOG, porque não é versão do jogo.
- **Testes rodados de verdade.** Máquina: contêiner Linux na nuvem, Intel Xeon @ 2,30 GHz, 4 núcleos, Chromium
  158.0.8127.88 do Playwright sem janela, Node 22.23.5. **Não é celular.** Arquivos temporários fora do projeto.
  1. **Arquivos:** o sha256 do HTML é o escrito no `.md`; o do artefato do link é o do arquivo.
  2. **Abertura da Oficina 2 original** (sem a linha de exportação): carregou em cerca de 240 ms, com 0 erros de
     página e 0 erros e 0 avisos no console. As 9 abas (Criador, Oficina, Roupas, Animações, Modelos, Sala de teste,
     8 direções, Exportar, Sprites 2D) apareceram, e o Criador abre primeiro. Em 1280 × 900 e numa tela de celular
     **simulada** de 360 × 800 (densidade 2).
  3. **`tools/oficina_export/fazer_copia_de_trabalho.py`** funciona sem mudança nas duas oficinas (+342 bytes,
     1 linha). Cópia da Oficina 2: sha256 `2579148a…590e`.
  4. **Natação:** `node tools/oficina_export/exportar_natacao.js` com a cópia da Oficina 1 e com a da Oficina 2
     (cerca de 4,8 s cada): os 19 arquivos crus idênticos byte a byte (0 diferentes). `montar_folhas.py` em raízes
     temporárias: as 9 folhas iguais pixel a pixel entre as duas oficinas **e** iguais às fontes do repositório
     (`tools/texture_sources/player01_original/assets/characters/player01/animations/swim/`). O manifesto
     `swim_metadata.json` ficou igual ao do repositório, inteiro (inclusive os sha256 dos PNG).
  5. **Todas as animações do player01** (configuração de `oficina_lib.js`; o script da comparação é do Claude e
     ficou fora do projeto): 276 animações × 8 direções × todos os quadros × 2 camadas (corpo e armadura acolchoada)
     = **37.568 quadros** em cada oficina, cerca de 110 s cada. **0 quadros diferentes** (hash de 64 bits de cada
     quadro, mais a contagem de pixels opacos e o tamanho), 0 vazios, 0 erros de página e as mesmas 276 chaves de
     animação.
  6. **Arte do jogo na vista "tamanho do jogo":** os 4 recortes embutidos na Oficina 2 são idênticos byte a byte
     (alfa só 0 e 255) a regiões das folhas do jogo, sem redimensionar nem suavizar:
     - salgueiro, 112 × 139, em `assets/world/user_trees/arvores_16_especies.png`, a partir de (542, 2);
     - carvalho, 117 × 135, na mesma folha, a partir de (1443, 2);
     - pedra, 113 × 109, em `assets/world/user_stone/rochas_8_tipos.png`, a partir de (903, 2);
     - pedra2, 69 × 94, na mesma folha, a partir de (1223, 2).
  7. **Suavização:** o personagem é desenhado sempre com `imageSmoothingEnabled=false` e zoom inteiro. A suavização
     (`=true`, em 2 lugares) só liga para desenhar a imagem de **referência** carregada do aparelho (ao lado ou por
     cima), que não é exportada. A Oficina 1 não tinha nenhum `=true`.
- **NÃO testado:**
  - Android em aparelho real, nem celular de verdade (a tela de celular foi simulada no Chromium);
  - o Criador clicado de verdade (setas, receita, desfazer, aleatório);
  - o visual novo e as peças novas em movimento (ordem por direção, buracos, peças atravessando);
  - o ZIP por camadas e a receita;
  - exportar um personagem novo para o jogo;
  - a suíte oficial e as baterias do jogo, que não rodaram porque o jogo não mudou.
- **Problemas conhecidos / deixado pela metade:**
  - **Nada ficou pela metade.**
  - **Próximo passo: o player01.** Antes de mudar qualquer coisa, perguntar à pessoa responsável:
    - (a) qual estilo: o visual novo da Oficina 2? Algum dos A, B ou C, e de qual das duas listas?
    - (b) como ela quer o protagonista novo;
    - (c) em qual chat fazer.
  - **Pergunta já feita a ela, sem resposta ainda:** guardar a Oficina 2 (e a 1) dentro do projeto, numa pasta com
    `.gdignore`? A regra de hoje (`docs/REFERENCIA_OFICINA_DE_PERSONAGENS.md` e `tools/oficina_export/LEIA-ME.md`) é
    deixar fora do repositório, e só muda com o "sim" dela. O motivo da pergunta: o link da Oficina 1 (artefato
    `82f346e6…`) parou de abrir, e o link da Oficina 2 só abre para ela.
  - A folha da guerreira prateada e o print do celular, que o Codex anotou como faltando na 19: a pessoa responsável
    mandou essas duas imagens num chat do Claude. O texto do Claude para o outro chat pedia para anexá-las lá, mas
    não há registro de que chegaram ao chat que fez a Oficina 2. Elas **não** estão no repositório. Se o Codex
    precisar delas, pedir à pessoa responsável.
- **Pendências:** nota nova na 19, que continua **aberta**. Nenhuma nova, nenhuma resolvida, nenhuma apagada. PR #1
  conferido pela API REST do GitHub neste fechamento: aberto, não juntado, base `main`, cabeça
  `claude/exciting-gates-7vdupq`.

### 2026-12-19 — Codex — Provas de estilo para a Oficina, antes de alterar a ferramenta

- **Branch e commits.** `claude/exciting-gates-7vdupq`, de `d8e99f8` até `f3d441c`, mais o commit deste registro.
  Nenhuma das outras branches remotas tinha trabalho faltando. A `main` continua em `8cf678e`.
- **Pedido e decisão.** A pessoa responsável colocou a Oficina e o personagem antes dos animais. Quer reconhecer as
  referências no tamanho do player01 e comparar a densidade com a arte dela antes de escolher o estilo.
- **O que mudou.** Apenas [documentação e imagens de estudo](https://github.com/triolevelup-lab/Medieval-Survival-Sandbox-RPG/blob/f3d441c19afcee7d21f9dc546a1d56c1317a0d50/docs/oficina_estilos_01/LEIA-ME.md)
  (corrigido em 2026-12-20: o link aponta para o histórico anterior à retirada) sob
  `docs/oficina_estilos_01/` com `.gdignore` e os registros da equipe. Três provas da guerreira, mais os estudos
  frontais de vinho e ouro, inverno e casaco aberto. O comparador e o pacote com as capturas e os códigos de desenho
  foram entregues à pessoa responsável fora do projeto. Oficina 1, player01, testes, saves e versão 0.10.8 intactos.
- **Diagnóstico.** A saia longa envolve as pernas num volume fechado. A bota alta começa abaixo do joelho e a
  mecha central do rabo de cavalo mede um quinto da altura. O celular ainda precisa de uma interface por peças.
  O player usa escala 0,5 e os 55 recursos de nomes distintos observados no mundo usaram escala 1.
- **Testes rodados.** Linux na nuvem, AMD EPYC 9V74, Chrome for Testing 151.0.7922.34 e Godot 4.3 oficial
  `77dcf97d8` com Mesa llvmpipe. Em cópia isolada do jogo, XDG separado e `--test-saves`.
  - `sha256sum` do HTML confere com o pedido. `fazer_copia_de_trabalho.py` e Playwright permitiram conferir
    22 modelos, 276 animações distintas, 25 de natação e oito direções. `node estudo/angulos.cjs` renderizou
    64 quadros da Oficina 1 em quatro direções. `unzip -t` passou nos 12 arquivos de parado.
  - `node tools/oficina_export/exportar_natacao.js` com a cópia da Oficina 1, seguido de comparação RGBA
    com as fontes do player01. Nove folhas iguais, 336 quadros somando corpo e duas armaduras.
  - Primeiro `--import` com 7 erros de fonte e tema. Segundo com 0. O driver avisou que não ajusta V-Sync.
    Ensaios externos com `--rendering-driver opengl3` e `--phase=provas` passaram em 12/12 locais de inspeção
    e 24/24 capturas em cada resolução. `node estudo/verificar.cjs` comparou 249.402 amostras opacas em
    48 capturas, zero diferenças. De frente, as três medem 34 × 98 no quadro e 17 × 49 na tela base.
    De lado, o cabelo leva a silhueta a 32 px de largura ante 20 do player01.
  - Comparador local sem rede no Chrome, 96 casos em cada uma de quatro larguras simuladas, 384/384.
    O ZIP de entrega passou em `unzip -t`. A reprodução em outra pasta gerou os mesmos PNGs e HTML.
- **Não testado.** Android real, animação e equipamentos nas propostas novas, oito direções das peças novas
  e exportação da futura Oficina 2. Nenhuma alteração no jogo. A suíte oficial e as baterias de versão
  não foram repetidas. Os números de natação valem para o personagem atual.
- **Pendência 19 aberta.** A guerreira segue a descrição. Ainda faltam a folha específica e o print do celular.
  Aguardar a escolha da pessoa responsável entre A, B, C ou combinação antes de editar uma nova cópia da Oficina.
  Perguntar pelo protagonista apenas depois que ela aprovar a ferramenta.

### 2026-12-19 — Claude — 0.10.8 do Codex trazida para a versão completa e conferida numa segunda máquina
- **Branch e commits:** `claude/exciting-gates-7vdupq`, partida `754ddd2` → `0b1c705`, mais o commit deste registro na
  pasta `equipe/`.
  - Antes de mudar qualquer coisa, a branch avançou por avanço direto (fast-forward) de `df06a00` até `754ddd2`, a
    ponta de `codex/world-data-streaming-0.10.8`: os 8 commits do Codex (`2aca00b`, `7eb072c`, `65b01fe`, `c1032e5`,
    `9a26596`, `4ff93ec`, `68e2e2b` e `754ddd2`). Sem conflito, sem commit de junção e sem descartar nada. Nenhuma
    outra branch remota tinha trabalho faltando.
  - Commits desta tarefa: `7b4328b` (regras da equipe) e `0b1c705` (evidências e changelog).
- **O que mudou:**
  - **A versão completa voltou a ser a `claude/exciting-gates-7vdupq`**, como o `AGENTS.md` (seção 2) já dizia. Ela
    tem tudo de `codex/world-data-streaming-0.10.8` mais os commits desta tarefa. O `ESTADO_ATUAL.md` do Codex dizia que
    a versão completa era a `codex/world-data-streaming-0.10.8`; o desta branch agora diz
    `claude/exciting-gates-7vdupq`. A branch do Codex fica como está (**não apagar**): o `ESTADO_ATUAL.md` dentro dela
    é a foto de `754ddd2`; vale o desta branch.
  - **Revisão do código da 0.10.8: nenhum bug achado.** Só três arquivos do jogo mudaram: `scripts/world/map_source.gd`,
    `scripts/world.gd` e `scripts/world/debug/world_debug_overlay.gd`. Conferido em especial:
    - as mudanças de contrato estão documentadas pelo Codex em `docs/0108_MAP_DATA_STREAMING.md`: mapa inválido ou
      sobreposto trava no painel "PARTIDA PROTEGIDA" (antes virava um mapa fictício de 16 × 16); `map_id` salvo que não
      existe mais trava (antes voltava ao início); viagem sem chegada livre é recusada;
    - a trava do mapa salvo desconhecido não pega saves antigos. As fixtures guardam `map_id` que existem (`save_0100`,
      `save_0101` e `save_0102`: `overworld`; `save_080` e `save_090`: `cave_medium`; `save_071`: sem posição), e os
      saves de antes da 0.9.0 têm a posição do jogador apagada na migração (`world_state.gd`, `_migrate_pre090`,
      `_player.clear()`), então voltam ao ponto inicial como antes;
    - as funções chamadas o tempo todo (`terrain_at`, `biome_at`, `density_at`) e o `chunk_manager.gd` não mudaram. O
      diff do `map_source.gd` é só na preparação (setup, validação, `pixel_bytes`, `_image_info`);
    - nenhum teste antigo mudou: os 8 commits só acrescentaram arquivos novos `tests/*_0108.*` (10 arquivos). Em
      `project.godot`, só `config/version` mudou (0.10.7 → 0.10.8).
  - **`7b4328b`: regras da equipe.** O `AGENTS.md` ganhou, na seção 7, o mapa da validação dos mapas (onde fica, o
    painel "PARTIDA PROTEGIDA", nunca um mapa vazio no lugar, as imagens dos quatro mapas na memória de propósito) e, na
    seção 8, a bateria `python3 tests/run_maps_0108.py <pasta_nova> [--base <clone anterior>]`, como foi feito na
    0.10.7 com `8cc0869`. Nenhuma regra mudou.
  - **`0b1c705`: documentos.** Seção nova no fim de `docs/0108_EVIDENCIAS.md` ("Conferência numa segunda máquina
    (Claude, 2026-12-19)") e uma linha no `CHANGELOG_0108.md` sobre essa conferência.
  - **Número da versão:** continua 0.10.8 (trocado pelo Codex em `68e2e2b`). Nada mudou aqui. A próxima, na linha
    normal, é a 0.10.9. A próxima etapa é decisão da pessoa responsável (o Codex registrou a intenção de estudar animais
    na 0.11.0).
- **Por quê:** o trabalho do Codex terminou numa branch nova, diferente da versão completa. O `AGENTS.md` (seção 2 e
  seção 3, passo 2) manda trazer esse trabalho para a versão completa antes de mudar qualquer coisa. A revisão e as
  baterias numa segunda máquina (Intel; o Codex mediu num AMD) conferem o código dele e os dois pontos que ele deixou em
  aberto na pendência 18: a abertura mais lenta e o RSS maior depois de reabrir o minimapa.
- **Arquivos principais:** `AGENTS.md`, `docs/0108_EVIDENCIAS.md`, `CHANGELOG_0108.md` e esta pasta `equipe/`.
  **Nenhum arquivo do jogo mudou nesta tarefa** (`scripts/`, cenas e `project.godot` ficaram como o Codex deixou; o
  último commit de código do jogo é `65b01fe`, do Codex).
- **Testes rodados de verdade.** Máquina: contêiner Linux na nuvem, Intel Xeon @ 2,30 GHz, 4 núcleos visíveis, 15 GiB,
  Godot 4.3.stable.official.77dcf97d8, fases gráficas com Xvfb e Mesa 25.2.8 llvmpipe. **Não é celular.** Clone novo
  de `754ddd2` e clone de `df06a00` com os `tests/map_*0108.gd` e o `tests/measure_maps_0108.py` copiados. Cada um foi
  importado duas vezes (1ª: os 7 erros conhecidos da fonte; 2ª: 0). Pastas XDG isoladas, uma Godot por vez.
  - **Mapas e viagens** (`run_maps_0108.py --base`, base `df06a00`): 18 processos, **157/157**.
  - **Suíte oficial** (`tests/run_world_tests.sh`): 93 processos, 92 com código 0. 60 fases: **1.169 aprovações e 1
    falha**. A falha é `atlas_optimization_f`, "saindo lago azul tunica [swim_wade_up 1]: atlas x 0.10.2 = 52 pixels
    diferentes (4 posições)", a mesma cena e o mesmo número do Codex (pendência 8). Shader da natação: `TUDO CERTO`.
    `compat0101`: 7/7.
  - **Integridade da 0.10.5:** PASS, 202 processos, 23 interrupções forçadas, 152 linhas PASS, 0 falhas.
  - **Regiões da 0.10.6** (`run_streaming_0106.py --suite`): 206/206 em 7 fases.
  - **Construções da 0.10.7** (`run_building_stream.py`): PASS, 341 verificações, 0 falhas, 7 interrupções forçadas.
  - **Validador do mundo:** 0 problemas; as 6 passagens de caverna ok.
  - **Fases avulsas:** corredor (`traversal_0106 cross`) 2/2; casa (cópia da partida feita pela `df06a00`) `extend`
    10, `tour` 80, `return` 73; salão 1 + 98; registros antigos 5 + 7 + 8.
  - **Partidas antigas abertas na 0.10.8:** a da 0.10.7 (`df06a00`) passou em `persist0104_b`, 9/9. A da 0.10.6
    (`9a9ec34`) passou em `persist0104` na própria 0.10.6, 27/27, e depois em `persist0104_b` na 0.10.8, 9/9.
  - **Abertura** (pares alternados contra `df06a00`, a ordem trocando a cada par). O tempo é o `open_ms` da fase
    `bp_measure`, de antes de `start_game` até o jogador no ponto inicial. **É outro medidor, não o `map_route_0108` do
    Codex.** As partidas são cópias das de `bp_setup` feitas pela 0.10.6.

    | Partida | Pares | 0.10.7 (`df06a00`), mediana | 0.10.8 (`754ddd2`), mediana | Diferenças por par (0.10.8 − 0.10.7) |
    |---|---:|---:|---:|---|
    | 0 casas | 6 | 756,1 ms | 732,2 ms | −31,6; +30,8; −16,2; −30,1; −12,8; −187,7 |
    | 200 casas (6.000 peças) | 4 | 1.169,3 ms | 1.260,5 ms | −12,3; +31,7; −12,6; +269,8 |

    - sem casas, a 0.10.8 foi mais rápida em 5 de 6 pares (mediana das diferenças: −23 ms);
    - com 6.000 peças, dois pares para cada lado (mediana das diferenças: +10 ms, puxada por um par de +270 ms): sem
      diferença consistente;
    - **conclusão: nesta máquina, a abertura mais lenta (+69,5 ms nos pares do Codex) não se repetiu.**
  - **Minimapa** (`map_controls_0108 --phase=toggle`, 20 aberturas, 3 processos de cada versão, alternados):

    | | 0.10.7 (`df06a00`) | 0.10.8 (`754ddd2`) |
    |---|---|---|
    | RSS no fim | 400,23 / 398,35 / 400,23 MB | 404,77 / 405,25 / 405,43 MB |
    | Textura presa depois de fechar | 20 de 20, nos três processos | 0 de 20, nos três processos |
    | Contador de texturas no fim | 97.982.414 bytes | 92.739.539 bytes (5,24 MB a menos) |

    - o RSS final ficou **cerca de 5,0 MB maior** na 0.10.8, como o Codex mediu (+5,11 MB);
    - o aumento aparece **uma vez só, na segunda abertura**. Nas 18 aberturas seguintes, o RSS sobe só +0,02, +0,06 e
      +0,16 MB nos três processos;
    - não parece um vazamento que cresce a cada uso. Continua na pendência 18, para conferir no aparelho real.
  - Detalhes e tabelas completas: `docs/0108_EVIDENCIAS.md`, seção "Conferência numa segunda máquina (Claude,
    2026-12-19)".
- **NÃO testado:**
  - Android ou qualquer celular, e APK (pendências 5, 6 e 18);
  - sessões de 30 ou 60 minutos e o `soak` de 600 s;
  - os experimentos `inventory` / `disk` / `pack`;
  - a série `measure_maps_0108.py` e as fases `walk` e `debug`;
  - as comparações `map_digest` / `map_render` (28 capturas);
  - a cidade (`building_city`);
  - partidas da 0.10.3, 0.10.4 e 0.10.5. Aqui só foram abertas as da 0.10.6 e da 0.10.7 (o Codex abriu de 0.10.3 a
    0.10.7).
- **Testes antigos:** nenhum apagado, desativado ou alterado, nem nesta tarefa nem nos 8 commits do Codex.
- **Observações (sem culpa, só registro):**
  - A mensagem do Codex no chat falava em "clone baixado do GitHub 20/20"; os documentos dele
    (`docs/0108_EVIDENCIAS.md`) dizem "segundo clone local limpo" de `68e2e2b`. O clone desta conferência também foi
    local (de `754ddd2`).
  - O `tests/report_maps_0108.py` só lê os dados guardados (`docs/0108_dados/amostras.json.gz`). Não há script que
    monte esse arquivo a partir dos `sample.json` de uma rodada nova. Não é bug; é só um limite para quem quiser refazer
    a tabela inteira de `docs/0108_MEDICOES.md`.
- **Problemas conhecidos / deixado pela metade:**
  - **Nada desta tarefa ficou pela metade.**
  - Problema que já existia antes, separado do que a 0.10.8 mudou: a falha de `atlas_optimization_f` (pendência 8). O
    teste não foi alterado; a decisão é da pessoa responsável.
  - Próximo passo: a pessoa responsável decide a próxima etapa. No aparelho real: a 18, junto das 5 e 6. Também
    abertas: 17 e 15. A 16 só com o "sim" dela.
- **Pendências:** observações novas na 7, 8, 12, 17 e 18. Na 18, a linha de estado foi posta no formato padrão
  (`aberta`), sem mudar o conteúdo. Nenhuma nova, nenhuma resolvida, nenhuma apagada.

### 2026-12-19 — Codex — 0.10.8 · Dados do mundo e viagens seguras

- **Branch e commits.** `codex/world-data-streaming-0.10.8` partiu de `df06a00`, depois da conferência do Claude na entrada logo abaixo. Confirmei que a ponta de construções `b6393af` já está incluída e preservei os quatro commits seguintes. Medição inicial em `2aca00b`, alterações no jogo em `7eb072c` e `65b01fe`, testes em `c1032e5` e `9a26596`, medições em `4ff93ec` e versão em `68e2e2b`. O fechamento deste diário acrescenta só documentação e evidências. Preservar as outras branches.
- **Pedido e decisão.** A pessoa responsável pediu medir antes de desmontar mapas. Os pixels das três cavernas somam só 33.792 bytes. Soltar as quatro fontes com WorldConfig vivo economizou 59.880 bytes estáticos. Soltar também as imagens da superfície recuperou 10,49 MB internos sem queda equivalente de RSS e a volta exigiu 37–45 ms adicionais. Mantive as quatro fontes. Consultar [alternativas](../docs/0108_MAP_DATA_STREAMING.md) antes de alterar esse ciclo.
- **O que mudou.** `scripts/world/map_source.gd` valida as camadas. `scripts/world.gd` bloqueia a partida em caso de mapa inválido e valida o destino antes e depois do fade, conservando a origem se a viagem falhar. `scripts/world/debug/world_debug_overlay.gd` mostra dados de diagnóstico e libera a textura integral do minimapa ao fechar. Nenhuma modificação nas expectativas antigas, nas artes, no mapa, na natação ou nos formatos de save.
- **Medições.** Linux AMD EPYC 9V45, cota de duas CPUs, Godot 4.3, XDG separados, llvmpipe nos gráficos. Sem economia geral de RSS. Com 6.000 peças distantes, 251,52 → 251,69 MB e zero cenas das peças em ambas. Em 58 viagens ao longo de 619,865 s mantivemos quatro fontes, zero órfãos nas amostras e uma confirmação por viagem. O minimapa liberou 5,24 MB no contador de texturas. Ao repetir 20 vezes, o RSS terminou 5,11 MB maior. Abertura mediana mais lenta em 147 e 69,5 ms nas duas séries. Ver [tabela completa](../docs/0108_MEDICOES.md).
- **Testes rodados.** `run_world_tests.sh` deu 1.169 aprovações e uma falha em `atlas_optimization_f`, 52 pixels em quatro posições na saída do lago azul. A base também falhou no controle com 64 pixels. A repetição isolada da candidata passou em 34/34. No novo clone de `68e2e2b`, as duas importações deram sete e zero erros de fonte e tema, a bateria de mapas repetiu 157/157 e a rota 20/20. Shader sem diferenças nos 27 casos. `run_integrity_0105.py` passou em 202 processos, 23 interrupções e 147 comparações. `run_streaming_0106.py --suite` passou 206/206, `run_building_stream.py` 341/341 com sete interrupções. `run_maps_0108.py --base` passou 157/157. A casa ampliada passou em 10 + 80 + 73. Verificamos saves de 0.10.3 a 0.10.7, natação e as três cavernas em processos novos. Resumos e PNG iguais nos quatro mapas e em 28 imagens. [Instruções e cobertura](../docs/0108_TESTES.md).
- **Não testado.** Android físico, APK, sessões de 30 e 60 minutos, falha física do armazenamento. A pessoa responsável aprovou a saída da água. Manter a pendência 8 documentada, sem alterar o shader nem a tolerância.
- **Próximos passos.** Aberta a 18 para comparar abertura e uso do painel no aparelho junto das 5 e 6. Continuam as 15 e 17 sobre custo de gravação e picos de chegada a áreas densas. Não há alteração de código pela metade. A pessoa responsável decidirá o próximo passo. A base já permite experimentar poucas entidades próximas do jogador, sem implementar outra camada de mapas antes de evidência nova.

### 2026-12-19 — Claude — Conferência do streaming de construções (0.10.7)
- **Branch e commits:** `claude/exciting-gates-7vdupq`, partida `b6393af` → `0abb8c1`, mais o commit deste registro na
  pasta `equipe/`.
  - Antes de mudar qualquer coisa, a branch avançou por avanço direto (fast-forward) de `6203ffc` até `b6393af`, a
    ponta de `codex/dynamic-building-streaming-0.10.7` (13 commits do Codex). Sem conflito, sem commit de junção e sem
    descartar nada.
  - Commits desta tarefa: `955793e` (medição da porta), `8cc0869` (regras da equipe) e `0abb8c1` (documentos).
- **O que mudou:**
  - **A versão completa voltou a ser a `claude/exciting-gates-7vdupq`**, como o `AGENTS.md` (seção 2) e a pendência 12
    já diziam. Ela tem tudo de `codex/dynamic-building-streaming-0.10.7` mais os commits desta tarefa. A branch do
    Codex fica como está (**não apagar**). O `ESTADO_ATUAL.md` que está dentro dela ainda diz que ela é a versão
    completa, porque é a foto de `b6393af`; vale o desta branch.
  - **Revisão do código do streaming de construções: nenhum bug achado.** Arquivos lidos: `building_stream.gd`,
    `building_system.gd`, `building_autotiler.gd`, `world.gd`, `chunk_manager.gd`, `world_navigation.gd`,
    `world_state.gd`, `hud.gd`, `main.gd`, `construction_worker.gd`, `construction_window.gd` e
    `building_placement_controller.gd`. Conferido em especial:
    - toda reversão (construir, substituir, martelar, mover, demolir) usa o registro original;
    - o estado da entrada (`state`, `is_open`) só muda depois da gravação ou do registro aceitos;
    - as bancadas não podem ser removidas no jogo, então não sobra entrada fantasma no índice;
    - o retângulo de bloqueio da entrada é igual ao do nó (peça e bancada);
    - o `mirror` dos registros é validado como bool pelo `save_schema.gd`.
  - **Testes antigos mudados pelo Codex** (commit separado `bbd038d`): diff conferido.
    - Nenhuma expectativa e nenhum limite mudou. Os testes só visitam a área antes de olhar a cena.
    - Um ficou mais exigente: em `world_tests.gd`, a migração para mundo novo agora exige também `stream.entries`
      vazio, além de nenhuma cena.
    - A regra do `AGENTS.md` (seção 6, "Testes antigos") foi seguida: commit separado e justificativa em
      `docs/0107_STREAMING_TESTES.md` ("Mudanças justificadas nos testes antigos"). O diário do Codex diz que a
      mudança "foi comunicada", mas não diz quando a pessoa responsável foi avisada. Ela recebeu o relatório dele, que
      fala dessas adaptações.
  - **`955793e`: a medição da porta conta as peças registradas, não só as montadas.** A fase `bp_door`
    (`tools/world_authoring/benchmark_persistencia.gd`) gravava `pieces` a partir de `b.pieces`. Com o streaming, isso
    dava 1 numa partida de 6.001 peças. Agora `pieces` conta a grade, como o `bp_measure`, e `resident` conta as cenas
    montadas. Nenhuma asserção mudou. Foi o que o ABRIR desta tarefa apontou.
  - **`8cc0869`: regras da equipe.** O `AGENTS.md` ganhou, na seção 8, a quarta bateria
    (`python3 tests/run_building_stream.py <pasta_nova>` e as fases avulsas de `docs/0107_STREAMING_TESTES.md`). Na
    seção 7, ganhou o `building_stream.gd` e o contrato: a existência é o registro, em `stream.entries`; `pieces` e
    `stream.benches` só têm as cenas montadas. Nenhuma regra mudou.
  - **`0abb8c1`: documentos.** Seção nova no fim de `docs/0107_STREAMING_EVIDENCIAS.md` ("Conferência numa segunda
    máquina"), uma nota no `CHANGELOG_0107.md` e uma frase no `README.md`.
  - **Número da versão:** o Codex manteve 0.10.7 para o streaming, por solicitação da pessoa responsável (segundo o
    diário dele e o `docs/0107_RELATORIO.md`). Nada mudou aqui. Duas pontas do histórico dizem 0.10.7: `6203ffc` (sem
    streaming) e `b6393af` em diante (com streaming). Nenhuma das duas foi publicada para jogadores. **A próxima versão
    é a 0.10.8.**
  - **Para achar o trabalho do Codex no git:** os commits dele aparecem com o autor configurado na máquina da pessoa
    responsável, não "Codex". Use o diário e os hashes.
- **Por quê:** o trabalho do Codex terminou numa branch nova, diferente da versão completa. O `AGENTS.md` (seção 2 e
  seção 3, passo 2) manda trazer esse trabalho para a versão completa antes de mudar qualquer coisa. A revisão e as
  baterias numa segunda máquina (Intel; o Codex mediu num AMD) conferem o código e os números dele.
- **Arquivos principais:** `tools/world_authoring/benchmark_persistencia.gd`, `AGENTS.md`,
  `docs/0107_STREAMING_EVIDENCIAS.md`, `CHANGELOG_0107.md`, `README.md` e esta pasta `equipe/`. **Nenhum arquivo do
  jogo mudou nesta tarefa** (`scripts/`, cenas e `project.godot` ficaram como o Codex deixou).
- **Testes rodados de verdade.** Máquina: contêiner Linux na nuvem, Intel Xeon @ 2,30 GHz, 4 núcleos visíveis, 15 GiB,
  Godot 4.3. **Não é celular.** Clone novo de `b6393af`, importado duas vezes (1ª: os 7 erros conhecidos da fonte;
  2ª: 0). Pastas XDG isoladas, uma Godot por vez, fases gráficas com Xvfb e Mesa.
  - **Suíte oficial** (`tests/run_world_tests.sh`): 93 processos, 92 com código 0. 60 fases com resumo: **1.169
    aprovações e 1 falha**. A falha é `atlas_optimization_f`, "saindo lago azul tunica [swim_wade_up 1]: atlas x 0.10.2
    = 64 pixels diferentes (4 posições)", a mesma do Codex (pendência 8). Shader da natação: `TUDO CERTO`.
  - **Integridade da 0.10.5:** `PASS integridade 0.10.5`, 202 processos, 152 linhas PASS, 0 falhas.
  - **Regiões da 0.10.6** (`run_streaming_0106.py --suite`): 206 verificações em 7 fases, 0 falhas (`cache` 16,
    `chunks` 13, `broken` 4, `pending` 8, `persist0104` 27, `tour` 72, `return` 66).
  - **Construções da 0.10.7** (`run_building_stream.py`): PASS, 341 verificações, 0 falhas, 7 interrupções por SIGKILL,
    14 reaberturas `verify`.
  - **Fases avulsas** (`docs/0107_STREAMING_TESTES.md`):
    - salão (`building_hall`): `hall_setup` 1, `hall` 98;
    - viagem: `persist0104` 27; `building_journey` `extend` 10, `tour` 80, `return` 73;
    - travessia (`traversal_0106 cross`): 2/2;
    - legados (`building_legacy`): `seed` 5, `read` 7, `reopen` 8.
  - **Repetição de `atlas_optimization_f`** (do jeito da suíte, com `clean` antes, alternando as versões):
    - com streaming (`b6393af`): falhou **5 de 5**;
    - sem streaming (`6cda5d1`, a primeira parte da 0.10.7, mesmo código de jogo que `6203ffc`): falhou **4 de 5** e
      passou 1 (34/34);
    - sempre a mesma cena, 4 posições com fração vertical 1,0, de 52 a 64 pixels diferentes;
    - conclusão: é a pendência 8, que vem de antes do streaming. Nesta máquina ficou quase constante. Na rodada da
      0.10.7 de 2026-12-18 ela tinha passado.
  - **Memória** (`measure_buildings.py`, partidas geradas pela 0.10.6 `9a9ec34`, 5 execuções de cada; RSS em mediana,
    MB decimais; as outras linhas são das mesmas execuções):

    | Medida | 0.10.6 | Com streaming |
    |---|---|---|
    | RSS, 0 casas | 205,90 MB | 206,31 MB (0,41 MB a mais) |
    | RSS, 200 casas (6.000 peças) | 333,39 MB | 249,53 MB (**83,86 MB a menos**) |
    | Pico de memória, 6.000 peças | 354,88 MB | 272,24 MB |
    | Nós, 6.000 peças | 20.139 | 1.739 |
    | Objetos, 6.000 peças | 28.943 | 14.147 |
    | Abertura, 6.000 peças | 1.431,8 ms | 1.043,1 ms |
    | Tamanho do save, 6.000 peças | 5.940.905 bytes | 5.940.905 bytes |

    O Codex mediu 83,72 MB a menos no AMD dele; aqui foram 83,86 MB.
  - **Porta** (`bp_door`, a mesma partida de 6.001 peças, 3 execuções em cada versão, nesta máquina):

    | Medida | Sem streaming (`6cda5d1`) | Com streaming |
    |---|---|---|
    | Toque médio | 8,54 / 8,88 / 9,13 ms | 2,14 / 2,23 / 2,16 ms |
    | Atualização da navegação | 5,83 / 7,96 / 7,35 ms | 1,97 / 1,72 / 1,89 ms |
    | Gravação adiada do mundo | 34,4 / 36,16 / 36,15 ms | 34,22 / 34,13 / 32,87 ms |
    | Gravações numa rajada de 4 toques | 1 | 1 |

    Com streaming, `pieces` = 6.001 e `resident` = 1. A gravação do mundo não mudou porque o arquivo continua global
    (pendência 15). Não compare com os números da entrada de 2026-12-18 (toque de cerca de 12 ms): foram medidos
    noutro contêiner (Intel Xeon @ 2,10 GHz).
- **NÃO testado:**
  - Android ou qualquer celular (pendências 5 e 6);
  - sessões de 30 ou 60 minutos;
  - `building_city`, `building_soak`, `building_io` e `building_route`;
  - as capturas e comparações de imagem do Codex;
  - as medições de 12.000 e 24.000 peças.
- **Testes antigos:** nenhum apagado nem desativado; nenhuma expectativa mudou nesta tarefa.
- **Problemas conhecidos / deixado pela metade:**
  - Nada desta tarefa ficou pela metade.
  - Problema que já existia antes, separado do que esta tarefa mudou: a falha de `atlas_optimization_f` (pendência 8)
    acontece também sem o streaming. A decisão de como tratar é da pessoa responsável (item 25.12 de
    `docs/0104_RELATORIO_PERSISTENCIA_MUNDO.md`). O teste não foi alterado.
  - Próximo passo: as pendências 17 (pico na chegada a áreas densas), 5 e 6 (celular de verdade) e 15 (registro e
    gravação do mundo ainda globais). A 16 só com o "sim" da pessoa responsável.
- **Pendências:** observações novas na 5, 8, 12, 15 e 17. Na 17, a linha de estado foi posta no formato padrão
  (`aberta`), com o texto do Codex mantido. Nenhuma nova, nenhuma resolvida, nenhuma apagada.

### 2026-12-19 — Codex — Construções por proximidade (continuação da 0.10.7)

- **Branch e commits.** `codex/dynamic-building-streaming-0.10.7` partiu de `9a9ec34`. Antes das edições avancei pelos 13 commits até `6203ffc`, incluindo integralmente a entrega anterior. Mantive a numeração solicitada e já configurada. Último código de jogo em `60e4ae5`, instrumentos adicionais em `f6b3b56` e `e621bb9`. A ponta da branch inclui a documentação e o diário.
- **Motivo e mudança.** No teste de 6.000 peças, a clareira mantinha 20.139 nós. Agora mantém 1.739, com zero cenas de peças e 6.000 registros. A mediana de RSS caiu 83,72 MB em cinco execuções de cada lado. O descarregamento preserva a ocupação, os apoios, os limites de salas e o inventário. A gravação continua global.
- **Arquivos.** Comece por `docs/0107_STREAMING_RELATORIO.md` para a lista de arquivos e por `docs/0107_ARQUITETURA_STREAMING.md` para o índice. Consulte `stream.entries` para a existência lógica. `pieces` e `stream.benches` só têm as cenas montadas. O primeiro teste de afastamento falhou porque o monitor da HUD dependia de seleção ativa. Corrigi em `60e4ae5` mantendo a verificação enquanto a bancada ou o livro está aberto.
- **Testes históricos.** A mudança de contrato foi comunicada e ficou separada em `bbd038d`. Em `world_tests.gd` é preciso visitar cada estrutura antes de inspecionar o nó, contar as 84 peças pela grade lógica e exigir tanto índice como cenas vazias em mundo novo. Em `world_tests_010.gd` e na fase G de `world_tests_atlas.gd` a visita antecede a conferência da peça ou bancada. Em `world_tests_0101.gd` cada bancada é procurada pelo ID após a visita. Em `world_tests_0104.gd` a chegada à casa antecede a contagem. O benchmark de persistência conta a ocupação lógica. As tolerâncias gráficas e de natação continuam iguais.
- **Testes executados.** Linux AMD EPYC 9V45, duas CPUs de cota, Godot 4.3, XDG isolado, Xvfb/Mesa para gráficos. Em clone novo, sete erros da fonte na primeira importação e zero na segunda. `bash tests/run_world_tests.sh` registrou 1.169 aprovações e uma falha, saída do lago azul, 64 pixels em quatro posições. A repetição isolada de `atlas_optimization_f` passou 34/34 na referência e na entrega. Mantive a falha e a saída em `docs/0107_STREAMING_EVIDENCIAS.md`. Quatro pares de capturas das construções idênticos. Shader aprovado nos 27 casos.
- **Persistência.** `run_integrity_0105.py` passou em 202 processos com 23 interrupções e 147 comparações. `run_streaming_0106.py` passou 206/206. `run_building_stream.py` teve 341 verificações positivas, com sete interrupções e 14 reaberturas. O teste de legados passou 20/20. Os 36 registros da viagem sobreviveram às três cavernas e à reabertura. Em 600,938 s, 441 deslocamentos automáticos e zero órfãos nas 55 amostras da clareira. Os comandos e as coberturas de compatibilidade estão em `docs/0107_STREAMING_TESTES.md` e nas evidências.
- **Não testado e pendências.** Android e gravação em aparelho (5 e 6), sessões de 30/60 minutos e corrida contínua por todos os biomas. Permanecem abertas a oscilação gráfica (8) e a divisão dos registros em disco (15). Abri a 17 para investigar o pico de 131,93 ms na montagem imediata da cidade antes de alterar o orçamento ou a preparação.

### 2026-12-18 — Claude — 0.10.7: saídas seguras para o save e porta mais leve (pendências 1 a 4)
- **Branch e commits:** `claude/exciting-gates-7vdupq`, partida `7379027` → `dcc900c` (último commit de código e
  documentos), mais o commit deste registro na pasta `equipe/`. Um commit por assunto:
  - `16b9dc8`: teste do cache sem corrida de tempo (pendência 4);
  - `70c9e9c`: save antigo tenta as cópias `.tmp` e `.bak` antes de travar (pendência 1);
  - `6973460`: painel na tela quando o save trava (pendência 2);
  - `ff804ee`: porta, portão e janela voltam para o intervalo de gravação (pendência 3);
  - `bb5c634`: testes da 0.10.7 (fases novas na suíte oficial e fase `bp_door` da ferramenta de medição);
  - `6cda5d1`: versão 0.10.7 (só `config/version`; o `config/name` não mudou);
  - `988e0fa`: `.gdignore` em `docs/0106_dados` (bug antigo, veja abaixo);
  - `dcc900c`: documentos da versão.
- **Por quê:** a pessoa responsável respondeu à pergunta que estava aberta: "Então bora fazer esse negócio de 1 a 4" e,
  depois, "Continua". Sobre a `main`, ela decidiu que não recebe nada por enquanto (entrada de baixo).
- **O que mudou** (detalhes, números e como repetir em `docs/0107_RELATORIO.md`):
  - **Pendência 1: save antigo com arquivo estragado** (`scripts/systems/save_generation.gd`, função `_adopt`).
    - Na primeira abertura de uma pasta sem índice de gerações (save da 0.10.4 ou anterior), cada arquivo (personagem,
      mundo e cada região) com o principal inválido ou ausente tenta o `.tmp` e depois o `.bak`, com a mesma validação
      do `save_schema.gd`. Só trava se nenhuma cópia servir, com as mesmas mensagens de antes.
    - Versão mais nova em qualquer principal ou cópia continua travando, sem tocar em nada. Nada é tocado antes de o
      conjunto inteiro passar na conferência.
    - Depois, o principal estragado e as cópias estragadas daquele arquivo vão para `<nome>_invalido_<código>.json`,
      para a próxima rotação do save não escrever por cima deles (arquivo estragado é guardado de lado). A cópia usada
      e as outras cópias boas ficam onde estavam. A geração 0 (`legacy`) confirma a cópia pelo SHA-256.
    - Aviso na tela: "Save antigo com arquivo danificado: foi usada a cópia de segurança dele. A última gravação pode
      ter ficado de fora. Nada foi apagado."
    - Mudança pequena de ordem: as conferências de "versão mais nova" (dos principais e das cópias) vêm antes das de
      validade. Com vários problemas ao mesmo tempo, a mensagem da trava pode ser outra da que a 0.10.6 mostraria.
      Nenhum teste antigo conferia essas mensagens.
  - **Pendência 2: saída na tela quando o save trava.** Novo `scripts/ui/save_blocked_panel.gd`: o painel "PARTIDA
    PROTEGIDA", com a arte de UI do jogo (`panel_frame.png` e `btn_action.png`, filtro nearest, sem redimensionar), o
    motivo da trava, "Nada foi apagado..." e dois botões.
    - TENTAR DE NOVO: despausa e recarrega a cena. O save é conferido de novo e, se existir, a partida abre pela última
      cópia verificada. Se continuar travado, o painel volta.
    - SAIR DO JOGO: fecha o jogo.
    - Nenhum botão apaga ou grava arquivo. O painel funciona com o jogo pausado (`process_mode` ALWAYS) e trata o
      toque de verdade (`InputEventScreenTouch`).
    - `scripts/systems/game.gd` ganhou o sinal `save_blocked`, emitido em `save_warning` junto com a pausa que já
      existia. `scripts/hud.gd` mostra o painel quando trava no meio do jogo; `scripts/main.gd`, quando a partida nem
      abre.
  - **Pendência 3: porta gravava o mundo inteiro na hora** (`scripts/building/building_system.gd`, `toggle_open`).
    - Volta para `_request_save()` (intervalo de 0,6 s), como até a 0.10.4. O registro entra no estado do mundo na
      hora (fica pendente). Também gravam: outra ação, o autosave, a pausa, a perda de foco, o Voltar e fechar o jogo.
    - Se a gravação falhar, aparece o aviso de sempre e a marca de pendente continua. Se o esquema recusar o registro,
      a porta volta como estava, como antes.
    - Muda uma coisa para o jogador: se o jogo for morto à força nos 0,6 s depois do toque, a porta volta ao estado
      anterior ao reabrir.
  - **Pendência 4: corrida de tempo no teste `cache`** (`tests/region_cache_0106.gd`).
    - Causa: `player._ready` → `Game.report_health` → `request_save` agenda o save do personagem para 0,6 s depois.
      Às vezes ele caía na janela em que o teste exige que nenhum arquivo mude (geração `character`).
    - Correção só no teste: `_settle_player()` faz o save pendente do personagem antes das duas janelas e confere que
      nada ficou pendente. Nenhum limite nem expectativa antiga mudou; a fase foi de 14 para 16 conferências.
  - **Testes novos:** `tests/world_tests_0107.gd`, com 13 fases, todas na suíte oficial (`tests/run_world_tests.sh`).
    Além das fases novas, no script da suíte só mudou o comentário do cabeçalho; nenhuma fase antiga saiu. A fase `bp_door` entrou em
    `tools/world_authoring/benchmark_persistencia.gd`.
  - **Documentos:** `CHANGELOG_0107.md`, entrada no `CHANGELOG.md`, `docs/0107_RELATORIO.md`, `README.md` (topo da
    0.10.7; o texto da 0.10.6 virou histórico), a captura `docs/0107_capturas/painel_partida_protegida.png` e uma nota
    em `docs/0105_ARMAZENAMENTO.md`. O texto do Codex nesse documento continua; só ganhou um aviso "Mudou na 0.10.7"
    no fim de um parágrafo e uma seção nova no fim.
- **Para o Codex: a pendência 1 revê de propósito uma decisão da 0.10.5.**
  - Na 0.10.5 (entrada "0.10.5: save por gerações", commit `1d40eda`), a adoção do save antigo passou a travar em vez
    de usar uma cópia avulsa. O motivo está em `docs/0105_ARMAZENAMENTO.md`: "Não há como provar que dois backups
    independentes da 0.10.4 pertencem à mesma ação". O bug "03. Piso pago perdido" vinha de um `.bak` do mundo
    escolhido sem ligação com o personagem.
  - A pessoa responsável aprovou a proposta da pendência 1 sabendo da troca. A 0.10.4 gravava personagem e mundo
    separados, e um `.bak` é a gravação anterior **daquele arquivo**. Então a última ação pode ter ficado de fora, e
    personagem e mundo podem ficar uma ação fora de sincronia (exemplo: piso pago já descontado no personagem e ainda
    ausente no mundo). É o mesmo risco que a 0.10.4 aceitava, e o aviso na tela diz isso.
  - Vale só para a **primeira abertura de uma pasta sem índice**. Saves que já têm índice (abertos uma vez pela 0.10.5,
    pela 0.10.6 ou pela 0.10.7) não passam por esse caminho; a recuperação por gerações continua igual.
  - A pendência 3 também desfaz uma escolha da 0.10.5 (`save_now` com desfazer no toque da porta, commit `1d40eda`).
    Porta não gasta nem dá nada, então não existe o risco de cobrar e não gravar. As ações com custo ou recompensa
    continuam confirmando na hora, junto com o personagem.
- **Bugs que já existiam antes desta tarefa** (separados do que esta tarefa mudou):
  - **`docs/0106_dados` sem `.gdignore`** (consertado em `988e0fa`). Ao importar o projeto, a Godot transformava
    `docs/0106_dados/houses.csv` em arquivos de tradução (`houses.*.translation` e `houses.csv.import`), soltos dentro
    de `docs/`. Veio do commit `9a9ec34` (entrada "0.10.6: cache de regiões e streaming do mundo", do Codex), que criou
    a pasta. Correção: um `.gdignore` vazio, igual ao das pastas de capturas. Conferido numa importação nova: nenhum
    arquivo de tradução apareceu e as planilhas ficaram como estavam.
  - **Corrida de tempo no teste `cache`** (pendência 4, consertada em `16b9dc8`). O teste veio dos commits `4462203` e
    `9630273`, da mesma entrada da 0.10.6. Era defeito do teste, não do jogo.
- **Arquivos principais:** `scripts/systems/save_generation.gd`, `scripts/systems/game.gd`,
  `scripts/ui/save_blocked_panel.gd` (novo), `scripts/hud.gd`, `scripts/main.gd`, `scripts/building/building_system.gd`,
  `tests/region_cache_0106.gd`, `tests/world_tests_0107.gd` (novo), `tests/run_world_tests.sh`,
  `tools/world_authoring/benchmark_persistencia.gd`, `project.godot` (só `config/version`), `docs/0106_dados/.gdignore`
  e os documentos acima.
- **Testes rodados de verdade.** Máquina: contêiner Linux na nuvem, Intel Xeon @ 2,10 GHz, 4 núcleos visíveis, 16 GB,
  Godot 4.3 stable sem janela; fases renderizadas com xvfb e OpenGL (Mesa). **Não é celular.** Código: clone novo do
  commit `6cda5d1` (todo o código da 0.10.7; os commits seguintes só mudam documentos e o `.gdignore`), importado duas
  vezes (1ª importação: os 7 erros de sempre da fonte; 2ª: 0 erros). Pastas XDG isoladas; uma bateria por vez.
  - **Suíte oficial** (`tests/run_world_tests.sh`): 93 processos, todos com código 0. 60 fases com conferências:
    **1.170 aprovadas, 0 falhas**. Shader da natação renderizado: 0 diferenças. `TOTAL DE FALHAS: 0`.
    - Fases novas da 0.10.7: 13 fases, 115 conferências: `leg_player` 11, `leg_reopen` 6, 4 e 6, `leg_world` 11,
      `leg_regions` 11, `leg_bad_copy` 14, `leg_future_copy` 12, `leg_bad_orphan` 12, `leg_after_quit` 2,
      `block_midgame` 16, `door_interval` 7, `door_reopen` 3.
    - Fases antigas: 47 fases, 1.055 conferências, 0 falhas, inclusive `compat0101` e `atlas_optimization_f`
      (pendências 7 e 8, que às vezes oscilam), que passaram nesta rodada.
  - **Integridade da 0.10.5** (`tests/run_integrity_0105.py`, com `setpriv` sem o privilégio de ignorar permissões):
    "PASS integridade 0.10.5", saída 0 (202 processos da Godot, 152 linhas PASS).
  - **Streaming da 0.10.6** (`tests/run_streaming_0106.py --suite`): 7 fases, 206 conferências, 0 falhas (`cache` 16,
    `chunks` 13, `broken` 4, `pending` 8, `persist0104` 27, `tour` 72, `return` 66).
  - **Teste `cache` corrigido, repetido à parte:** passou em 10 de 10 rodadas (16 conferências cada). O teste antigo
    falhou em 3 de 3 rodadas nesta sessão (e em 5 de 5 na sessão anterior).
  - **Save gravado pela própria 0.10.4** (código `5012df5`, fase `persist0104`: casa com 35 estruturas e `.bak` do
    personagem, do mundo e de 3 regiões), em cópias novas da pasta:
    - intacto: abriu sem recuperar nada (3 conferências) e passou em `persist0104_b` (9);
    - mundo cortado ao meio: abriu pelo `world_save.bak` (9);
    - personagem cortado: abriu pelo `save_game.bak` (9);
    - região `overworld/r_7_20` cortada: abriu pelo `r_7_20.bak` (8) e passou em `persist0104_b` (9).

    **Limite:** nesse save, os `.bak` do mundo e do personagem eram iguais ao principal, e o da região só diferia em
    `saved_at`. Esta conferência **não** mostra a perda da última ação. O script foi de uso único e ficou fora do
    repositório.
  - **Medição da porta** (fase `bp_door`; 200 casas = 6.001 peças, feitas pelo `bp_setup` com o código da 0.10.6; 3
    rodadas por versão, alternadas, cópia nova da pasta a cada rodada; mesma máquina acima):

    | Medida | 0.10.6 | 0.10.7 |
    |---|---|---|
    | Toque na porta (média de 10 toques) | 57,5 / 56,0 / 54,4 ms | 12,4 / 12,1 / 11,5 ms |
    | Toque mais lento | 60,4 / 60,5 / 57,3 ms | 14,2 / 14,6 / 13,1 ms |
    | Gravações para 10 toques com 0,8 s entre eles | 10 | 10 |
    | Gravações para 4 toques seguidos | 4 | 1 |
    | Gravação do mundo com a porta mudada (média de 5) | 60,2 / 50,1 / 48,8 ms | 45,2 / 48,5 / 47,3 ms |
    | Atualização da navegação (média de 5) | 12,4 / 10,7 / 10,0 ms | 9,8 / 9,8 / 9,6 ms |

    Uma primeira bateria, feita antes de acrescentar as duas últimas linhas, deu para o toque 63,5 / 59,3 / 67,0 ms na
    0.10.6 e 11,7 / 12,5 / 12,1 ms na 0.10.7. **A gravação não sumiu:** saiu do toque e foi para o intervalo, e vários
    toques seguidos viram uma gravação só. O que sobra no toque (cerca de 10 a 12 ms) é quase todo a atualização da
    navegação, que já existia.
  - **Captura do painel**, renderizada no Linux (xvfb, janela 1280×720, tela do jogo 640×360): mostrada à pessoa
    responsável e salva em `docs/0107_capturas/painel_partida_protegida.png`.
- **NÃO testado:**
  - Android em aparelho real (pendência 6) e medição no celular (pendência 5);
  - SAIR DO JOGO: testado pelo sinal e pela foto dos arquivos (nenhum mudou). O fechamento do processo em si não foi
    conferido no teste, porque fecharia o próprio teste;
  - toques no painel: simulados (eventos de toque entregues ao painel), no Linux sem janela. Nenhum toque numa tela de
    verdade;
  - saves estragados por falha de verdade (falta de energia, jogo morto): os testes estragam arquivos de propósito, só
    na pasta de teste;
  - não rodaram: `soak_0106.gd` (10 minutos), `traversal_0106.gd`, `world_render_0106.gd` e o modo de medição do
    `run_streaming_0106.py` sem `--suite`. Nenhum faz parte das três baterias oficiais da seção 8 do `AGENTS.md`.
- **Testes antigos:** nenhum apagado nem desativado; nenhuma expectativa antiga mudou.
- **Problemas conhecidos / deixado pela metade:**
  - Nada desta tarefa ficou pela metade.
  - Limites aceitos de propósito: a cópia `.bak` pode não ter a última ação (pendência 1); jogo morto à força nos
    0,6 s depois do toque faz a porta voltar ao estado anterior (pendência 3).
  - Sem nenhuma cópia boa (por exemplo, save antigo com o principal e as cópias estragados), TENTAR DE NOVO trava de
    novo e só resta SAIR DO JOGO. No Android o jogador não acessa a pasta. Pendência 16, que espera a decisão da
    pessoa responsável (nunca apagar o save antigo).
  - Não feito: regionalizar as peças construídas (diagnóstico do Codex em `docs/0106_RELATORIO.md`, item 39). É o que
    reduziria o custo de fundo da gravação do mundo com milhares de peças (45–60 ms por gravação com 6.000 peças no
    PC). Pendência 15.
  - Próximo passo: as pendências 5 e 6, já combinadas (precisam de um aparelho de verdade), e a 15 (aberta). A 16 só
    com o "sim" da pessoa responsável.
- **Pendências:** resolvidas a 1 (`70c9e9c`), a 2 (`6973460`), a 3 (`ff804ee`) e a 4 (`16b9dc8`), com os testes em
  `bb5c634`. Observações novas na 5, 6, 7, 8 e 9; resposta da pessoa responsável na 12. Novas: 15 (aberta) e 16
  (decisão da pessoa responsável). Nenhuma apagada.

### 2026-12-18 — Claude — Regra: a `main` só recebe o jogo quando ele estiver 100% concluído
*(Entrada escrita no fechamento da 0.10.7, porque o commit `7379027` mudou as regras e não trouxe registro no diário.)*
- **Branch e commits:** `claude/exciting-gates-7vdupq`, partida `221511d` → `7379027`.
- **O que mudou:** só as regras. Nenhum arquivo do jogo mudou e nenhum teste rodou.
  - `AGENTS.md`, seção 2: a `main` fica parada no commit inicial até o jogo estar 100% concluído: nada de juntar, nada
    de pull request aceito, nada de commit. Até lá, a versão completa é a branch indicada em `equipe/ESTADO_ATUAL.md`
    (hoje `claude/exciting-gates-7vdupq`): toda tarefa parte dela e todo trabalho terminado volta para ela. Trabalho
    que terminar em outra branch (uma `codex/...` nova, por exemplo) é juntado nela na tarefa seguinte. O PR #1 fica
    aberto, sem ser juntado. Seções 5 e 6 ajustadas: não propor juntar na `main`.
  - `CLAUDE.md` e `equipe/AGENTE_DO_DIARIO.md`: o mesmo, em uma linha cada.
- **Por quê:** decisão da pessoa responsável (2026-12-18), em resposta à pergunta "juntar o PR #1 na `main` e fazer os
  ajustes das pendências 1 a 4": não juntar nada na `main` por enquanto, porque o jogo ainda não está completo. A
  outra metade da pergunta (pendências 1 a 4) virou a 0.10.7 (entrada de cima).
- **Arquivos principais:** `AGENTS.md`, `CLAUDE.md` e `equipe/AGENTE_DO_DIARIO.md`.
- **Testes rodados de verdade:** nenhum (só regras).
- **NÃO testado:** nada novo.
- **Problemas conhecidos / deixado pela metade:** o `ESTADO_ATUAL.md` e a pendência 12 continuaram dizendo que a
  pergunta estava sem resposta até o fechamento da 0.10.7, quando foram atualizados.
- **Pendências:** 12 (a resposta foi registrada no fechamento da 0.10.7).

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
