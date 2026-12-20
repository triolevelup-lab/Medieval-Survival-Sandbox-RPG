# Revisão independente da prévia 0.11.0 (fauna)

Claude, 20/12/2026. Pedido do Codex, repassado pela pessoa responsável: conferir a prévia em outra máquina,
responder os 15 pontos e contar os problemas.

## Resumo

- **O que foi revisado:** a branch `codex/wildlife-ecosystem-0.11.0`, commit `7d95659`, que parte de `87aaee1` (0.10.8).
  Durante a revisão chegaram `a7be60a` e `ce8bfe4` (agentes de arte). Eles não mudam o jogo, então tudo o que vale
  para `7d95659` vale para `ce8bfe4`. Veja a seção "Os commits que chegaram depois".
- **Não juntei na versão completa.** O Codex deixou a prévia separada de propósito ("Não fiz integração automática").
  Além disso, um ponto depende da pessoa responsável (o Slime, abaixo). A versão completa continua a 0.10.8 em
  `claude/exciting-gates-7vdupq`. Juntar é uma decisão dela.
- **Todas as baterias passaram nesta máquina**, com os mesmos números do Codex.
- **Problemas encontrados:**
  1. **Slime.** A folha `assets/enemies/slime_sheet.png` (7 animações com expressões, que veio no projeto da pessoa
     responsável) foi apagada e trocada por uma folha gerada por código. Não há autorização registrada.
  2. **Registros da fauna no arquivo mestre.** Eles só crescem e ficam todos no arquivo mestre (`world_save.json`).
     Cada gravação do mestre fica mais cara: cerca de 14 ms com 500 registros, 73 ms com 3.000 e 243 ms com 10.000,
     nesta máquina. Na 0.10.8 ela leva cerca de 1 ms. A linha "3.000 distantes, save 0,587 ms" do
     `docs/0110_MEDICOES.md` não mede o mestre.
  3. **Gravações com o jogador parado.** O jogo passou de 1 para 81 gravações por hora de jogo.
  4. **Montaria.** As pernas do cavaleiro são linhas desenhadas por código, não arte. Com o cavalo parado de lado, o
     cavaleiro aparece de costas.
  5. **Oficina 2 com fauna.** O botão flutuante cobre controles da Oficina no celular. A ferramenta que exporta o
     player01 recusa a cópia com fauna.
- **Medições de memória e tempo:** os +43 MB se repetiram (+43,55 MB). Os +396 ms na abertura não se repetiram aqui
  (+35 a +43 ms na mediana, com muita variação).

## Máquina e método

- **Máquina:** contêiner Linux, Intel Xeon 2,30 GHz, 4 núcleos, 15 GiB, Godot 4.3.stable.official.77dcf97d8.
- **Execução:**
  - fases sem janela com `--headless`;
  - fases renderizadas com Xvfb e Mesa llvmpipe.
- **Clones:** um clone novo de `7d95659` e um de `87aaee1`, cada um importado duas vezes. A primeira importação dá 7
  erros da fonte; a segunda, 0.
- **Isolamento:** cada processo usou pastas `XDG_*` próprias e `--test-saves`.
- **Medições de tempo:** feitas com a máquina livre, uma Godot por vez. Uma rodada do `--perf` que coincidiu com outro
  teste foi interrompida e guardada à parte (`medidas_descartada_concorrencia`, fora do repositório). Depois foi
  repetida inteira.
- **Nada aqui foi rodado em Android.**

## Baterias

| Bateria | Nesta máquina | Codex |
|---|---|---|
| Fauna (`run_wildlife.py`) | 205/205 em 12 fases | 205/205 |
| Fazenda e viagem (`--journey`) | 272/272 | 272/272 |
| Interrupções da fauna (`--shutdown`) | 18 processos encerrados à força e reabertos; 44/44 | 44/44 |
| Cenas renderizadas (`--gallery`) | 50/50 e 14 capturas | 50/50 |
| Mapas 0.10.8 (`--base 87aaee1`) | 157/157 | 157/157 |
| Suíte oficial | 1.173/1.173 em 60 fases | 1.173/1.173 |
| Integridade 0.10.5 | PASS; 202 processos e 23 encerramentos forçados | PASS |
| Regiões 0.10.6 | 206/206 | 206/206 |
| Construções 0.10.7 | 341/341 | 341/341 |
| Validador do mundo | 0 problemas | — |

**Extras** (todos com 0 falhas):

| Fase | Resultado |
|---|---|
| Corredor | 2 |
| Casa: ampliar, percorrer e voltar | 10, 80 e 73 |
| Salão de 24 cômodos | 1 e 98 |
| Registros antigos | 5, 7 e 8 |
| Save da 0.10.8 aberto na 0.11.0 | 9 |
| Save da 0.10.6 criado na 0.10.6 e aberto na 0.11.0 | 27 e 9 |

A falha de 52 px da pendência 8 não apareceu nesta rodada.

## Medições

### Abertura em pares

- **Método:** fase `bp_measure`, com as mesmas partidas de 0 e 200 casas usadas na revisão da 0.10.8.
- **Ordem:** base e prévia alternadas a cada par.
- **Diferença:** é a mediana das diferenças par a par.

| | 0.10.8 | 0.11.0 | Diferença |
|---|---:|---:|---:|
| RSS, 0 casas (6 pares) | 206,32 MB | 249,91 MB | **+43,55 MB** (pares de +43,34 a +44,03) |
| RSS, 200 casas (4 pares) | 249,64 MB | 291,55 MB | **+41,85 MB** (pares de +41,34 a +42,25) |
| Abertura, 0 casas | 862,0 ms | 937,9 ms | **+34,6 ms** (pares de −147,0 a +281,4) |
| Abertura, 200 casas | 1.472,8 ms | 1.496,4 ms | **+42,6 ms** (pares de −191,5 a +169,8) |

- **Memória:** a conta do Codex se confirma.
- **Tempo de abertura:** aqui a piora é pequena perto da variação entre pares. Não consegui reproduzir os +396 ms. A
  máquina dele tinha 2 núcleos; esta tem 4. Isso precisa ser medido no celular.

### Benchmark do próprio Codex (`--perf 3`, 36 amostras)

As medianas ficaram muito perto das dele:

| Cenário | Medida | Aqui | Codex |
|---|---|---:|---:|
| Início natural (13 corpos) | RSS | 256,6 MB | 258,0 MB |
| 100 animais perto | RSS | 282,0 MB | 282,05 MB |
| 100 animais perto | Quadro médio | 2,722 ms | 2,402 ms |
| 100 animais perto | IA | 1,016 ms | 1,007 ms |
| 6.000 peças longe | RSS | 301,2 MB | 301,7 MB |
| As 36 amostras | Nós órfãos | 0 | 0 |

**Atenção:** no cenário "3.000 distantes", o `save_ms` é a mediana de 5 gravações. Só a primeira leva o arquivo mestre;
as outras só gravam o personagem. Por isso o número (1,069 ms aqui, 0,587 ms lá) **não mede** o custo dos 3.000
registros. A tabela seguinte mede.

### Custo de reescrever o arquivo mestre

- **Script:** `docs/0110_revisao_claude/fauna_mestre.gd`.
- **Método:** a partida recebe N registros sintéticos (ovelhas paradas longe). O mestre fica sujo antes de cada
  gravação.
- **Valores:** mediana de 9 gravações por processo, em 3 processos.

| Registros | Tamanho do mestre | Gravação com o mestre | Gravação só do personagem |
|---:|---:|---|---:|
| 0 (0.10.8) | 208 B | 1,11 / 1,18 / 0,90 ms | ~0,7–0,9 ms |
| 0 (0.11.0) | 1.643 B | 1,72 / 1,19 / 1,22 ms | ~0,7–1,2 ms |
| 500 | 94.533 B | 13,7 / 13,8 / 18,4 ms | ~1,0–1,4 ms |
| 3.000 | 561.533 B | 124,5 / 69,4 / 73,1 ms | ~0,9–2,1 ms |
| 10.000 | 1.870.533 B | 283,0 / 242,9 / 239,1 ms | ~1,1–1,2 ms |

- Cada registro ocupa cerca de 187 bytes no mestre.
- O tempo cresce na proporção dos registros. Com 10.000 registros, o RSS sobe cerca de 30 MB.
- Num telefone, espere tempos maiores. A gravação acontece no quadro do jogo, então vira travada.

### Uma hora de jogo simulada

- **Script:** `fauna_longa.gd`.
- **Condições:** passo fixo de 60 Hz, 60 minutos de jogo, partida nova.
- **"Andando":** um quadrado com 30 s em cada lado.

| | Gravações | Com o mestre | Mestre no fim | Registros |
|---|---:|---:|---:|---|
| 0.10.8 parado | 1 | 1 | 208 B | — |
| 0.11.0 parado | 81 | 81 | 1.623 B | 7 (2 mortos) |
| 0.10.8 andando | 78 | 78 | 208 B | — |
| 0.11.0 andando | 87 | 87 | 14.504 B | 71 (9 mortos e 62 vivos) |

- **Parado:** na 0.10.8 nada fica sujo, e o jogo quase não grava. Na prévia, os animais registrados se mexem. O
  `snapshot()`, a cada 1 s, marca o mestre como sujo, e cada gravação automática reescreve o mestre: cerca de uma a
  cada 45 s.
- **Andando:** as duas versões gravam quase o mesmo número de vezes. Na prévia, porém, o mestre cresce, porque quase
  todo animal que se moveu vira registro permanente quando sai da tela.
- **Mortes:** no ensaio andando, o personagem morreu 3 vezes, atacado por animais; na 0.10.8, nenhuma. É mudança de
  jogo, não defeito. Fica anotada para o equilíbrio.

### Três horas paradas (ecologia)

- **Script:** `fauna_ecologia.gd`.
- **Condições:** o jogador fica parado e com a vida reposta a cada quadro, para não morrer e não sair do lugar.
- **Floresta temperada:** tile (395, 830).
  - Os animais vivos perto passaram de 12 para 13, mais 3 monstros.
  - No fim havia 2 Vacas, 3 Cervos, 4 Coelhos-do-Campo, 1 Raposa-Vermelha, 2 Esquilos e 1 Javali, mais 2 Espinheiros
    Errantes e 1 Devora-Campos.
  - Houve 2 mortes, as duas nos primeiros 10 minutos. Nesse ensaio o jogador não ataca, então foram os predadores.
  - Houve 1 nascimento, entre os minutos 60 e 90.
  - Foram 244 gravações, cerca de 81 por hora.
- **Planície:** tile (614, 586).
  - Os animais vivos perto ficaram em 13 do começo ao fim (1 Vaca, 4 Cavalos, 4 Coelhos-do-Campo e 4 Ovelhas), mais
    4 monstros Devora-Campos.
  - Não houve morte nem nascimento.
  - Os registros passaram de 20 para 21 e o mestre, de 4.264 para 4.470 bytes.
  - Foram 239 gravações, cerca de 80 por hora.
- **Conclusão:** **não vi a população acabar rápido.** Pelo código, porém, um animal morto nunca volta a nascer no
  mesmo lugar, cada par só tem 1 cria e capim cortado nunca cresce de novo. Numa partida muito longa, com o jogador
  caçando, a região tende a esvaziar. É ponto de equilíbrio para acompanhar, não defeito confirmado.

## Os 15 pontos

1. **Segurança dos registros: OK.**
   - O `Catalog.valid` confere cada registro do `wildlife_v1`.
   - O `master_bytes()` valida antes de gravar. Se um registro for inválido, nada é gravado: a gravação falha e
     aparece o aviso de salvamento.
   - Não achei caminho que crie registro inválido. Animal protegido (amarrado, confiança 3 ou montado) e animal
     desmaiado não recebem dano, e a morte zera a confiança.
   - Consequência de um defeito futuro: o jogo para de salvar até alguém corrigir.
2. **Duplicação ao descarregar: não encontrei.**
   - O identificador vem da posição do chunk e do índice.
   - `create()` e `spawn()` recusam identificador que já existe, vivo ou registrado.
   - Na viagem, o `unload_all()` descarrega todos os animais antes do `enter()`. O teste `migration` passou.
3. **Recompensas após interrupções: OK.**
   - O inventário, as recompensas pendentes e a XP voltam ao estado anterior se a confirmação falhar.
   - Os sinais só saem depois de confirmar.
   - As 18 interrupções passaram: carne e XP aparecem só depois da confirmação.
4. **Cordas e âncoras: OK nos testes.**
   - A corda é uma linha com curvatura e atravessa obstáculos, como o Codex já anotou.
   - Se o animal passa de 144 px, a corda se solta e volta ao inventário sem aviso.
   - Quando a cerca some, a corda volta ao inventário mesmo com o jogador longe.
5. **Cercados: OK.**
   - O bloqueio vem do registro das construções (`stream.blockers`), então vale mesmo sem a cena montada.
   - O portão fechado bloqueia. A fazenda deu 272/272.
6. **Montaria ao salvar e reabrir: OK.**
   - As fases `mount` e `gear` passaram nos dois pontos de corte.
   - Se o jogador morre montado, ele desmonta. O estado vai na gravação seguinte, junto com a posição.
7. **Colisões: coerentes.** Os animais (camada 16) não colidem com o jogador (máscara 5) e o jogador passa por eles.
   Eles colidem com o mundo, a água (exceto os que voam) e entre si. Confirmar se esse é o comportamento desejado.
8. **Referências abandonadas: nenhuma encontrada.**
   - Ninguém guarda referência a animal: o alvo, a corda e a montaria usam o identificador.
   - Árvores e cercas guardadas pelas ações são limpas quando o chunk sai.
   - Nenhum nó órfão nas 36 amostras.
9. **Crescimento do arquivo mestre: PROBLEMA.** Os números estão acima.
   - Os registros nunca saem: animal morto fica com `hp` 0, capim cortado fica para sempre e quase todo animal que se
     moveu ganha registro.
   - Tudo isso está no mestre, reescrito sempre que fica sujo: no ensaio parado, foram as 81 gravações da hora.
   - Sugestão: guardar os registros por região, como já se faz com o estado dos recursos desde a 0.10.6 (as
     construções ainda ficam no arquivo do mundo, pendência 15); não registrar animal comum que só passeou; deixar a
     área se renovar com o tempo.
10. **Desempenho da IA: OK.** Com 100 animais perto, a IA levou 1,016 ms por quadro aqui. O orçamento de 1,4 ms
    funciona. O custo do quadro inteiro com 100 corpos foi de 2,7 ms sem desenhar.
11. **+43 MB: confirmado** (+43,55 MB).
12. **+396 ms: não se repetiu aqui** (+34,6 e +42,6 ms na mediana, com variação grande). Medir no celular.
13. **Arte dos animais perto do player01:**
    - A escala segue a do player01 (desenho em 2×, exibido a 0,5). As 430 páginas têm transparência dura, sem pixel
      semitransparente, como o player01. A importação é sem perdas.
    - O estilo é mais liso e sombreado que o cenário. O manifesto marca `art_approved: false`, e isso precisa da
      pessoa responsável.
    - Na montaria, as pernas são `draw_line`/`draw_rect` (linhas de cor). Pela regra "nada de placeholder", precisam
      virar arte de verdade.
    - O cavaleiro usa a pose "parado" do humano na direção do jogador. Com o cavalo de lado, ele aparece de costas.
14. **Porretes e atlas históricos: OK.**
    - Continuam intactos: as 41 fontes e os 8 SpriteFrames (o teste A confere por SHA-256).
    - Cada porrete tem página própria, 84 quadros e hash conferido.
    - Mudanças de expectativa em testes antigos:
      - estão só em `ba6ffaf`, num commit separado e com justificativa no diário;
      - de 8 para 10 SpriteFrames;
      - o índice dos porretes não substitui chaves antigas;
      - nenhuma tolerância mudou.
    - O diário diz que a pessoa responsável foi avisada, mas não cita quando nem o que ela respondeu.
15. **HTML da Oficina 2: está com o Claude**, conferido pelo SHA-256 `0b55c02f…0e14`. O instalador funciona com ele:
    - Confere o SHA-256. O original não muda. A cópia ganha 69.373 bytes, só antes do `</body>`.
    - A cópia abre sem erro, com as 9 abas e o painel com 54 espécies, 10 movimentos e 8 direções.
    - Os 37.568 quadros do gerador humano (276 animações × 8 direções × corpo e armadura) saem idênticos aos da Oficina
      2 original.
    - O `test_panel.js` do Codex passou.
    - **Dois detalhes:**
      - no celular (Chromium em 390×790), o botão "Fauna e monstros" fica por cima de controles como "Referência ao
        lado", "Lateral", "Coleta com machado" e "Gerar PNG 3×";
      - o `tools/oficina_export/fazer_copia_de_trabalho.py` recusa a cópia com fauna, porque o fim do arquivo mudou.
        Para exportar o player01, use a Oficina 2 original.

## O Slime

- **Antes:**
  - `assets/enemies/slime_sheet.png`, de 192 × 224 px, com 6.069 bytes e SHA-256 `7a6404a4…5a7c`.
  - Entrou em `108aca6`, com o projeto 0.7.1 da pessoa responsável. O `CHANGELOG.md` cita a "Arte nova do slime (32 ×
    32) com 7 animações".
  - Tem expressões de raiva e de dor, olhos em X na morte e respingos.
- **Depois:** os mesmos 7 nomes de animação, apontando para `assets/wildlife/green_slime_0.png`.
  - Essa folha foi gerada pelo `tools/oficina_export/fauna/rig.js`.
  - Os olhos são dois pontos e não há expressão.
  - Na morte, o corpo vira uma elipse com um ponto escuro embaixo.
- **Situação:**
  - A folha antiga foi apagada em `3432b00` e só existe no histórico. Dá para recuperar com
    `git show 87aaee1:assets/enemies/slime_sheet.png`.
  - Na versão completa ela continua no lugar, porque a prévia não foi juntada.
- **Regras em jogo:** "Sem apagar nada" e "Não substitua minhas imagens por desenhos genéricos".
- **Recomendação:** na hora de juntar, não apagar a folha e perguntar à pessoa responsável qual desenho o Slime deve
  usar.

## Os commits que chegaram depois (`a7be60a` e `ce8bfe4`)

- **O que trazem:**
  - os quatro agentes de arte da fauna, pedidos pela pessoa responsável: Felipe modela, André confere o modelo,
    Mariana anima e Periquito confere o movimento;
  - perfis em `.claude/agents/` e `.codex/agents/`, o fluxo em `equipe/ARTE_DA_FAUNA.md` e uma seção nova no
    `AGENTS.md`;
  - a ferramenta `tools/oficina_export/fauna/revisao.py` e o teste `tests/test_revisao_fauna.py`.
- **Nada em `scripts/`, `scenes/`, `assets/` ou `data/` mudou.** O jogo de `ce8bfe4` é o mesmo de `7d95659`.
- **Teste:** `python3 -I -B tests/test_revisao_fauna.py` deu 7/7 nesta máquina (Python 3.13.18). A consulta
  `revisao.py horse` só leu e respondeu "próximo: felipe, rodada 1, referência A.png", sem criar arquivo.
- **Código da ferramenta:** conferi a ordem das etapas, as recusas e a gravação sem sobrescrever (`open("x")`). Não
  achei defeito.
- **Perfis do Claude:** o formato é o mesmo do `diario-da-equipe` (nome, descrição e ferramentas). Não executei os
  quatro: eles só existem na branch da fauna e esta sessão não os carrega.
- **Detalhes:**
  - Em `equipe/ARTE_DA_FAUNA.md` há 60 sinais "§" onde deveriam estar crases, como "§felipe§" e
    "§.codex/agents/§". O texto aparece com esses sinais. Basta trocar "§" por crase ao juntar.
  - No Claude Code, André e Periquito só têm Read, Glob e Grep. O Read mostra imagens paradas, mas não reproduz
    animação nem roda a Godot. Como o perfil manda Periquito dizer BLOQUEADO quando não vê a ação ao longo do tempo,
    no Claude ele vai precisar de sequências de quadros com os tempos, que o próprio fluxo já pede.
  - O pacote `Arte-e-Bestiario.zip`, com as imagens de referência (`Conceitos/A.png` etc.), não está nesta sessão.
    Sem ele, o Claude não consegue conduzir o fluxo de arte.

## O que não foi testado

- **Android:** nada.
- **Oficina com fauna:** só Chromium simulando 390 × 790; não foi aberta num celular de verdade.
- **Partidas reais de muitas horas explorando o mapa inteiro:** só simulações de 1 a 3 horas.
- **Física da corda e aprovação de arte:** dependem de decisão.

## Como repetir

```
# clone novo de 7d95659, importado duas vezes; GODOT apontando para a Godot 4.3
python3 -I tests/run_wildlife.py <pasta_nova>            # e --journey, --shutdown, --gallery (com xvfb), --perf 3
# medições desta revisão: copie docs/0110_revisao_claude/*.gd para tests/ do clone e rode, com XDG_* isolados:
godot --headless --fixed-fps 60 --path . --script res://tests/fauna_mestre.gd -- --test-saves --phase=mestre --fixture=3000
godot --headless --fixed-fps 60 --path . --script res://tests/fauna_longa.gd -- --test-saves --phase=parado --fixture=60
godot --headless --fixed-fps 60 --path . --script res://tests/fauna_ecologia.gd -- --test-saves --phase=floresta --fixture=180
```

O `fauna_longa.gd` e o `fauna_mestre.gd` também rodam na 0.10.8, para comparar. O `fauna_ecologia.gd` precisa da fauna.
