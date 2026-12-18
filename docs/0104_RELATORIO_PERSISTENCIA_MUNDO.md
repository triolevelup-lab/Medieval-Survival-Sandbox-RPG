# 0.10.4: auditoria da persistência do mundo e do sistema de chunks (relatório)

**Prioridade desta versão: nenhuma otimização pode fazer o jogador perder progresso.** Um chunk descarregado não é um
chunk apagado.

Como ler os resultados deste relatório. Cada um tem uma das quatro marcas:

| Marca | Significa |
|---|---|
| **[medido]** | número tirado do jogo rodando, com o método em `docs/0104_MEDICOES.md` |
| **[teste]** | verificado por um teste automático que roda o jogo de verdade (Godot 4.3, Linux, sem janela) |
| **[esperado]** | conclusão tirada da leitura do código, sem teste que prove |
| **[não testado]** | não foi possível testar aqui; o motivo é dito |

Unidades: **MB decimal (1 MB = 1.000.000 bytes)**. A conversão está em `docs/0104_MEDICOES.md`, "Unidades".

## Resumo em números

| | 0.10.3 | 0.10.4 | Marca |
|---|---:|---:|---|
| Casa longe do início depois de 10 idas e voltas | — | 30 de 30 peças, nada duplicado | [teste] |
| Mundo com o arquivo principal estragado | começa do zero (0 de 30 peças) | abre pela cópia `.bak`, com aviso | [teste] |
| Botão "voltar" do Android | perde o último golpe, a posição e o item | grava tudo antes de fechar | [teste] (no motor, Linux) |
| Gravação a cada peça, 600 peças | 15,78 ms | 1,39 ms | [medido] |
| Gravação a cada peça, 6.000 peças | 170,02 ms | 9,52 ms | [medido] |
| Arquivo principal, 6.000 peças | 2.499.959 B | 1.977.898 B (−20,9 %) | [medido] |
| Disco total com as cópias, 6.000 peças | 2.500.482 B | 3.956.842 B (+58,2 %) | [medido] |
| Memória nova (texto guardado), 6.000 peças | — | 4,76 MB | [medido] |
| Chunks: trabalho por quadro a 1× / buracos | 0,08–0,09 ms / 0 | 0,08–0,09 ms / 0 | [medido] |
| Suíte de testes | 37 fases, 947 verificações | 47 fases, 1.038 verificações, 1.037 aprovadas; 1 falha antiga da 0.10.3 (item 25) | [teste] |

## 1. Versão inicial analisada

- **0.10.3**, a otimização do atlas do personagem.
- `config/version="0.10.3"`.
- O nome do projeto, que define a pasta dos saves, é **"Medieval MMORPG - Prototipo 0.3"**. Não foi alterado.
- `world_id` = **`demo_world`**, também não alterado.

## 2. Branch e commit utilizados

- Branch: **`claude/exciting-gates-7vdupq`**. Nada foi feito na `main`.
- Commit inicial: **`08694f3`** ("0.10.3: relatório registra a bateria no clone novo do repositório"). Ele era igual
  ao `origin`.
- Commits desta versão, na ordem:
  - `8dbe261`: as correções de persistência;
  - `89b7a4f`: os testes 1–12 e a ferramenta de medição;
  - `0074353`: o texto guardado das estruturas em UTF-8;
  - por fim, o commit com a versão e esta documentação.

## 3. Estado inicial do repositório

- Árvore limpa, sem alterações locais, branch igual ao `origin`.
- Suíte da 0.10.3: 947 verificações, 0 falhas, registrada no relatório da 0.10.3.
- Não existe `export_presets.cfg`, ou seja, **não há preset de Android** (ver item 26).
- Não existem baús, contêineres nem itens no chão no jogo (ver item 16).

## 4. Arquitetura de chunks encontrada

Arquivos: `scripts/world/chunk_manager.gd` e `scripts/world/data/world_config.gd`.

**Tamanho e margens:**

- chunk de **16 × 16 tiles** (512 px);
- carrega o que entra na tela + **6 tiles** de margem;
- descarrega o que sai da tela + **20 tiles**. A diferença entre as margens evita que um chunk fique carregando e
  descarregando na borda.

**Montagem:**

- dividida em passos: terreno, pintura, colisão, plano dos objetos e objetos;
- limitada a **3 ms por quadro**, para o jogo não travar ao andar.

**Objetos naturais (árvores, pedras):**

- não ficam guardados: o plano de cada chunk é **gerado de novo, sempre igual**, a partir da semente do mapa;
- cada objeto tem um **id estável** que vem do tile dele: `overworld:t_123_456` para uma árvore,
  `overworld:r_123_456` para uma pedra;
- ao montar um chunk, `merge_saved_records` aplica por cima do plano o que o jogador mudou: árvore danificada, toco,
  pedra minerada;
- ao descarregar, os nós são liberados (`queue_free`) e saem do índice. Nada de estado fica só no nó: o registro já
  foi atualizado no momento da mudança.

**Construções e bancadas:**

- são **nós globais**: existem desde a abertura do jogo e nunca são liberados pelos chunks;
- o gerenciador só liga e desliga o processamento delas conforme a distância (`refresh_globals`, 1 vez por quadro no
  máximo).

**Cavernas:**

- são mapas separados, deslocados no mesmo espaço de coordenadas;
- cada uma tem seu próprio `map_id` e sua pasta de regiões.

**Medido na 0.10.3** [medido]:

- 0,08 ms por quadro em média;
- 13,3 chunks carregados em média (máximo 15);
- 0 quadros com buraco visível.

**Conclusão da auditoria:** o sistema de chunks já é enxuto. O custo que cresce com o jogo está nas construções do
jogador (item 7).

## 5. Arquitetura de persistência encontrada

Arquivos:

- `scripts/world/world_state.gd` e `scripts/world/world_state_store.gd`;
- `scripts/systems/game.gd`, `scripts/systems/local_save_store.gd` e `scripts/systems/save_paths.gd`.

**O que é guardado: só o que mudou.** O mundo gerado é sempre igual. O save guarda as diferenças: registros de
recursos mexidos, construções, posição do jogador.

**Três tipos de arquivo:**

| Arquivo | Conteúdo | Versão |
|---|---|---|
| `user://world_save.json` (arquivo principal) | construções (com x, y globais), jogador, mapas, migrações | 4 |
| `user://world/<world_id>/<mapa>/r_<x>_<y>.json` (região de 32 × 32 tiles) | registros dos recursos mexidos daquela região | 1 |
| `user://save_game.json` | personagem: inventário, equipamento, XP, níveis, receitas | 2 |

**Quando grava:**

- **Recurso mexido:** o nó avisa (`state_changed`), o registro é atualizado na hora e a gravação é agendada para
  0,6 s depois. Várias marteladas seguidas viram uma gravação só.
- **Construção:** colocar, martelar, mover e demolir gravam **na hora**, de forma transacional. Se a gravação falha,
  a ação é desfeita e nada é gasto. Abrir e fechar porta ou janela grava com atraso de 0,6 s.
- **Posição do jogador:** gravada a cada 45 s.
- **Ao fechar o jogo, perder o foco ou ir para segundo plano:** tudo o que está pendente é gravado
  (`_notification`).

**Gravação segura:**

1. escreve num arquivo temporário (`.tmp`);
2. troca o temporário pelo arquivo oficial;
3. se o sistema não deixa trocar, grava direto.

**Na abertura:**

- arquivo ilegível ou de outro mundo → guarda uma cópia (`_invalido_<hora>.json`) e **começa o mundo do zero**;
- região ilegível → guarda uma cópia e **a região volta ao estado original**.

**Memória:** no máximo 48 regiões limpas ficam na memória. As que saem da área do jogador são soltas
(`release_regions_except`). As que têm mudança pendente ficam até serem gravadas.

## 6. Arquivos e scripts investigados

| Área | Arquivos |
|---|---|
| Estado do mundo e gravação | `scripts/world/world_state.gd`, `scripts/world/world_state_store.gd` |
| Chunks e geração | `scripts/world/chunk_manager.gd`, `scripts/world/object_scatter.gd`, `scripts/world/map_source.gd`, `scripts/world/terrain_painter.gd`, `scripts/world/data/world_config.gd`, `scripts/world/data/map_definition.gd` |
| Mundo e autosave | `scripts/world.gd` |
| Recursos (árvores e pedras) | `scripts/harvesting/resource_node.gd`, `scripts/data/resource_node_data.gd`, os 178 arquivos de espécie em `data/world/species/` |
| Construção | `scripts/building/building_system.gd`, `scripts/building/building_piece.gd`, `scripts/building/building_grid.gd` |
| Objetos colocados | `scripts/world/workbench.gd`, `scripts/world/construction_bench.gd`, `scripts/world/placement_controller.gd` |
| Personagem e save | `scripts/systems/game.gd`, `scripts/systems/local_save_store.gd`, `scripts/systems/save_paths.gd`, `scripts/systems/inventory.gd` |
| Transições de mapa | `scripts/world/world_link.gd` |
| Testes e ferramentas existentes | `tests/world_tests*.gd`, `tests/run_world_tests.sh`, `tools/world_authoring/benchmark_world.gd` |
| Motor | código-fonte da Godot 4.3: tratamento do botão "voltar" do Android (`quit_on_go_back`) |

## 7. Problemas encontrados

Como cada problema foi confirmado:

- **P1 a P4:** rodando os testes novos no **código da 0.10.3** (cópia do commit `08694f3`). Eles falham lá e passam
  na 0.10.4 [teste].
- **P5 e P6:** lidos no código da 0.10.3. A correção de P6 é provada pelo teste novo na 0.10.4.
- **P7:** medido nas duas versões.

| # | Problema | Prova na 0.10.3 |
|---|---|---|
| P1 | **Arquivo principal do mundo estragado ou ausente = mundo do zero.** Sem nenhuma cópia, todas as construções, árvores cortadas e pedras mineradas somem da vista do jogador. A cópia `_invalido_` fica guardada, mas o jogo não a usa. | `recover0104`: 8 falhas (mundo do zero, 0 de 30 peças da casa) |
| P2 | **Arquivo de região estragado = a região volta ao original:** tocos voltam a ser árvores e pedras mineradas voltam inteiras. | `recover0104`: o toco voltou a ser árvore |
| P3 | **Save do personagem estragado = personagem novo:** inventário, XP e níveis perdidos. | `recover0104`: itens perdidos |
| P4 | **Botão "voltar" do Android.** Na Godot 4.3, com `quit_on_go_back` ligado (o padrão), o jogo fecha logo depois de `NOTIFICATION_WM_GO_BACK_REQUEST`, **sem** passar por `WM_CLOSE_REQUEST`, que era o único aviso tratado. O que estava no intervalo de 0,6 s, a posição do jogador (até 45 s) e o save do personagem se perdiam. | `goback0104`: 3 falhas (golpe, posição e item não gravados) |
| P5 | **Temporário não conferido.** Se o disco enchesse no meio da escrita, um temporário incompleto trocaria o arquivo bom. Na abertura seguinte: mundo do zero (P1). | lido no código; o disco cheio não foi simulado (item 19) |
| P6 | **Registro inválido apagado na gravação seguinte.** Um registro ruim dentro de um arquivo bom era ignorado com aviso, mas sumia na próxima gravação. A §16 manda não apagar dados inválidos automaticamente. | lido no código; a correção é provada por `format0104`, parte "inválidos" |
| P7 | **Gravar o arquivo principal custa proporcional a todas as construções**, a cada peça colocada ou martelada. O arquivo inteiro é convertido de novo e com tabulação: 15,8 ms com 600 peças, 170 ms com 6.000 (um engasgo de cerca de 10 quadros). | [medido], item 22 |

Achados que **não são** desta versão, registrados à parte no item 25:

- save de versão futura;
- um arquivo principal só para todos os mundos;
- custo das construções nos chunks;
- progresso de construção na memória;
- primeira gravação depois de abrir.

## 8. Riscos de perda de progresso identificados

| Risco | Antes (0.10.3) | Agora (0.10.4) | Marca |
|---|---|---|---|
| Descarregar o chunk da casa e voltar | seguro | seguro, 10 ciclos | [teste] |
| Árvore danificada, toco, pedra em estágio ao descarregar | seguro | seguro | [teste] |
| Fechar e reabrir | seguro | seguro | [teste] |
| Arquivo principal estragado (energia cortada, disco, edição manual) | **perde o mundo inteiro** | usa a cópia da gravação anterior | [teste] |
| Arquivo de região estragado | **a região volta ao original** | usa a cópia da região | [teste] |
| Save do personagem estragado | **personagem novo** | usa a cópia | [teste] |
| Troca de arquivos interrompida (sem principal, temporário completo) | **mundo do zero** | usa o temporário, que é o mais novo | [teste] |
| Botão "voltar" do Android | **perde até 0,6 s de mudanças, a posição e o item** | grava antes de fechar | [teste] no motor; [não testado] no aparelho |
| Disco cheio durante a gravação | **pode trocar o bom pelo incompleto** | o arquivo atual não é trocado | [esperado] |
| Gravação que falha ao colocar uma peça | transacional (já era) | igual, e o `.bak` não muda | [teste] |
| Registro inválido dentro de um arquivo bom | **apagado na próxima gravação** | guardado no próprio arquivo | [teste] |
| Processo morto dentro dos 0,6 s de espera | perde o último golpe | **igual** (item 29) | [esperado] |
| Abrir outro mundo e voltar | **o primeiro volta sem as construções** | volta pela cópia, se o outro gravou uma vez só (item 25.2) | [teste] |

## 9. Correções implementadas

**C1. Cópia da gravação anterior (`.bak`), para P1, P2 e P3** [teste].

Em cada gravação, nos três tipos de arquivo:

1. o temporário é escrito;
2. o temporário é conferido: o tamanho no disco tem que ser igual ao que devia ser escrito;
3. o arquivo que estava valendo passa a ser o `.bak`;
4. o temporário assume o lugar do arquivo oficial.

Os nomes:

- `user://world_save.bak`;
- `user://world/<world_id>/<mapa>/r_<x>_<y>.bak`;
- `user://save_game.bak`.

Os caminhos e o formato dos arquivos oficiais não mudam.

**C2. Recuperação na abertura, para P1, P2 e P3** [teste].

Se o arquivo oficial sumiu ou não pode ser usado, a abertura tenta, nesta ordem:

1. **o temporário completo:** só existe se a troca foi interrompida, e é a gravação mais nova;
2. **o `.bak`.**

A ordem não depende do relógio, que o jogador pode mudar.

Quando encontra uma alternativa que serve:

- o arquivo com problema **é guardado**: renomeado para `_invalido_<hora>.json`, nunca apagado;
- o mundo abre com o que foi recuperado;
- o jogador vê um aviso: "O save do mundo não pôde ser lido; foi usada a cópia da gravação anterior. O arquivo com
  problema foi guardado." Há avisos equivalentes para região e personagem;
- o arquivo oficial é refeito na gravação seguinte.

Se nenhuma alternativa serve, o comportamento é o de antes: cópia guardada e mundo do zero, com aviso.

**C3. Botão "voltar" do Android, para P4** [teste no motor].

`world_state.gd` e `game.gd` passam a gravar tudo o que está pendente também em `NOTIFICATION_WM_GO_BACK_REQUEST`.
`quit_on_go_back` continua com o padrão da Godot: o botão fecha o jogo como antes, mas agora grava primeiro.

**C4. Temporário conferido, para P5** [esperado].

Se o temporário não ficou completo:

- nada é trocado;
- o arquivo atual e o `.bak` continuam como estavam;
- a gravação retorna "falhou", e a construção desfaz a ação como já fazia.

Há um caso raro: o arquivo atual virou `.bak`, mas o novo não pôde ser instalado de nenhum jeito. Nesse caso o
`.bak` volta a ser o arquivo oficial.

**C5. Registros inválidos guardados, para P6** [teste].

O que não serve continua fora do jogo, mas fica no próprio arquivo:

- `ignored_structures` e `ignored_nodes` no arquivo principal;
- `ignored_nodes` na região.

O jogo não usa nem apaga esses registros.

**C6. Gravação do arquivo principal mais barata, para P7** [teste] e [medido].

- O arquivo principal sai **sem tabulação**.
- O texto JSON de cada construção fica guardado (em UTF-8) e é **reaproveitado** enquanto o registro não muda. Só a
  peça alterada é convertida de novo.

Como o texto velho nunca é usado:

- o reaproveitamento só vale se o registro guardado é o **mesmo objeto** (`is_same`);
- `add_structure` sempre guarda uma cópia nova;
- `remove_structure` apaga o texto guardado;
- ninguém de fora recebe o objeto: `get_structures()` devolve uma cópia profunda.

O conteúdo do arquivo é o mesmo de antes, chave por chave, com as estruturas na mesma ordem. O teste `format0104`
compara com a gravação antiga.

**O que não foi alterado, de propósito:**

- o código dos chunks (item 22);
- o sistema de construção;
- os recursos e a geração;
- a arte, o mapa, a densidade, o número de recursos e o limite de construções;
- `swim_speed_factor = 0.75`.

## 10. Estrutura final de persistência

```
user://
  world_save.json            arquivo principal (versão 4, mesmo formato; agora sem tabulação)
  world_save.bak             0.10.4: a gravação anterior do arquivo principal
  world_save_invalido_*.json arquivo com problema guardado (já existia; agora também quando a cópia é usada)
  save_game.json             personagem (versão 2, igual)
  save_game.bak              0.10.4: a gravação anterior do personagem
  world/demo_world/<mapa>/
    r_<x>_<y>.json           região de 32 × 32 tiles (versão 1, igual)
    r_<x>_<y>.bak            0.10.4: a gravação anterior da região
```

- Os temporários (`*.tmp`) só existem durante a gravação [teste: "nenhum temporário sobra depois de gravar"].
- Versões dos arquivos: mundo 4, região 1, personagem 2. **Nenhuma mudou e nenhuma migração foi criada.**

## 11. Comportamento do carregamento

**Abertura do jogo** [teste: `persist0104_b`, `recover0104`, `recover0104_tmp`]:

1. lê o arquivo principal; se serve, abre normalmente;
2. se não serve: tenta o temporário completo e depois o `.bak` (C2);
3. se nada serve: comportamento antigo, com aviso.

**Montagem de um chunk:**

1. o plano gerado é sempre igual;
2. `merge_saved_records` aplica os registros das regiões daquele chunk. "O registro manda": se o plano mudou, o objeto
   salvo volta com a espécie salva;
3. cada nó é registrado (`register_node`), recebe o estado salvo (`apply_saved_state`) e passa a avisar mudanças.

**Id repetido:** o segundo não é registrado nem gravado e não pega o estado do primeiro, como antes.

**Região:** é lida do disco na primeira vez que um chunk precisa dela. Se estiver estragada, usa o temporário completo
ou o `.bak` [teste].

## 12. Comportamento do descarregamento

1. Um chunk sai quando fica a mais de 20 tiles da tela.
2. Os nós dele são desregistrados (`unregister_node`), saem do índice e são liberados (`queue_free`).
3. **Nada é gravado no descarregamento porque nada precisa ser:** o registro de cada recurso já foi atualizado na hora
   da mudança, e a gravação no disco já foi agendada.
4. As regiões limpas que saem da área são soltas da memória (acima de 48). As que têm mudança pendente ficam até
   serem gravadas.

**Construções e bancadas não são descarregadas** (item 4).

**Prova** [teste: `persist0104`, "9 ciclos"]:

- o lugar da casa descarrega e volta 10 vezes;
- depois de cada volta, árvores, pedras, borda, peças, bancada e itens são iguais;
- nenhum recurso aparece duplicado.

**Memória liberada** [medido]:

- andando 40 s a 3×, 88 chunks montados e 75 descarregados;
- nunca mais de 16 chunks ao mesmo tempo;
- memória estática máxima de 158 MB.

## 13. Tratamento das árvores

- **Estado:** vida restante, derrubada ou toco, e a hora em que se esgotou. Fica no registro da região, com o id
  estável do tile.
- **Renascimento:** desligado nos dados de **todas as 178 espécies** (`respawn_enabled = false`). A 0.10.4 não mudou
  isso.

Testes [teste: `persist0104`, `persist0104_b`]:

- "2 árvore: golpe parcial deixa a árvore danificada" e "derrubada, caída e toco": depois de 10 ciclos e depois de
  reabrir, a vida e o estado são os mesmos.
- **"12 regeneração"**, com avanço de tempo controlado:
  - o toco não volta a ser árvore depois das voltas;
  - nenhum dado de espécie liga o renascimento;
  - um registro esgotado há **100.000 s** continua toco com a espécie de verdade;
  - numa cópia da espécie com renascimento **ligado**, ele volta. Ou seja, o mecanismo existe e só age se for ligado
    nos dados;
  - o toco de verdade e o registro dele não mudaram com o teste.

## 14. Tratamento das pedras

Mesmo registro das árvores: vida e estágio. A pedra mostra o estágio pelo dano.

Testes [teste]:

- "3 pedra: estágio intermediário (dano, ainda de pé)" e "outra minerada até o fim";
- iguais depois de 10 ciclos, de reabrir e de recuperar pela cópia.

## 15. Tratamento das construções

- Cada peça é uma estrutura no arquivo principal, com tipo, peça, célula, rotação, espelho, estado (em construção ou
  pronta), progresso, aberta ou fechada, e data.
- Uma casa de verdade **a mais de 90 tiles do início** (testes 1 e 7) tem:
  - 30 peças de registro, de uma casa 3 × 3;
  - piso, parede, porta e janela colocados pelo sistema de construção de verdade;
  - porta e janela prontas a marteladas e abertas;
  - a parede deixada **em construção, com progresso 1**.

Testes [teste: `persist0104`, `persist0104_b`, `recover0104`]:

- **30 de 30 peças** depois de 10 ciclos, de reabrir e de recuperar pela cópia;
- estado, porta aberta e progresso iguais;
- nenhuma peça duplicada.

Gravação que falha [teste: `savefail0104`]:

- a peça não é colocada e o motivo aparece;
- nada é gasto;
- o arquivo do mundo e o `.bak` não mudam;
- com a gravação de volta, a mesma peça é colocada, e o arquivo anterior vira o `.bak`.

**Nota.** Na memória, o progresso de uma peça **pronta** fica 0 depois de abrir. O arquivo grava o valor completo
(`to_record`), e a peça pronta não usa esse número. Por isso é inofensivo, e não foi mudado (item 25).

## 16. Tratamento dos baús e objetos

- **Baús e contêineres não existem no jogo.** Não há script, cena nem item de baú: a única ocorrência de "chest" é o
  Peitoral de Madeira (`wooden_chestplate`).
- **Itens no chão não existem.** Coletar põe o item direto no inventário. Não há item solto no mundo.
- **Por isso os testes 4 e 6 da especificação não foram feitos** [não testado: o sistema não existe]. Nenhum teste
  fictício foi criado no lugar.
- **Objetos colocados: a bancada de trabalho e a bancada de construção.** As duas são estruturas no arquivo
  principal (`type = "workbench"` e `"construction_bench"`), como as peças. As duas são colocadas pelo mesmo caminho
  (`World.place_structure`): registro, gravação imediata e desfazer se a gravação falhar.

Teste 5 [teste], feito com a bancada de trabalho:

- "5 objeto colocado: bancada registrada";
- "9 ciclos: bancada uma vez só";
- igual depois de reabrir.

A bancada de construção não entrou no teste. Ela usa o mesmo caminho, então deve se comportar igual [esperado].

**Para o futuro:** um baú pode seguir o mesmo caminho da bancada. Seria uma estrutura com um campo de conteúdo, e o
formato aceita chaves novas sem mudar a versão. Isso **não foi implementado**.

## 17. Tratamento das cavernas

- Cada caverna é um mapa com `map_id` próprio e regiões numa pasta própria (`world/demo_world/<caverna>/`).
- As construções no arquivo principal não têm `map_id`: elas valem pela posição. Isso é seguro **porque os mapas não
  se sobrepõem** [teste: "mapas: 4 mapas, nenhum se sobrepõe a outro"]. O mesmo ponto local em mapas diferentes vai
  para arquivos de região diferentes [teste].

Teste 8 [teste]:

- "8 caverna: pedra da gruta com dano";
- "8 superfície: depois da caverna, tudo perto da casa igual";
- "o registro da pedra da gruta está só num arquivo da caverna";
- depois de reabrir: "a pedra da gruta continua com o mesmo dano".

## 18. Compatibilidade com saves anteriores

**Abrir um save da 0.10.3 na 0.10.4** [teste]:

- **save gravado pela própria 0.10.3:**
  - a fase `persist0104` rodou no código da 0.10.3 (27 / 0), gravando a casa, as árvores, as pedras, a bancada, a
    caverna e os itens no formato antigo, com tabulação e sem `.bak`;
  - a fase `persist0104_b` rodou na 0.10.4: **9 de 9**, com a casa inteira (30 de 30) e a abertura pelo arquivo
    principal, sem recuperação;
  - depois de abrir, a 0.10.4 gravou e criou os `.bak`;
- todas as fases de compatibilidade das versões anteriores continuam na suíte e passam (item 19);
- os caminhos, as versões e o formato dos arquivos são os mesmos;
- o primeiro save sem `.bak` abre normalmente: o `.bak` só é criado na primeira gravação.

**Voltar para a 0.10.3 depois de jogar a 0.10.4** [teste]:

- a fase `persist0104` gravou com a 0.10.4;
- a fase `persist0104_b` foi rodada **no código da 0.10.3**;
- resultado: 8 verificações OK e 1 falha esperada. A casa abriu inteira (30 de 30), com as mesmas árvores, pedras,
  peças, bancada, itens e caverna;
- a falha é só a checagem da propriedade nova `recovered_from`, que não existe na 0.10.3.

Ressalvas:

- a 0.10.3 lê o arquivo sem tabulação normalmente, porque é o mesmo JSON;
- ela ignora os `.bak` e não os atualiza. Ao voltar para a 0.10.4, o `.bak` estará parado na última gravação feita
  pela 0.10.4 (item 29).

**Mundos diferentes** [teste: `worlds0104`, teste 10]:

- o mundo B não recebe nada do A e grava na pasta dele;
- o arquivo de região do A não é tocado;
- o A reabre com as estruturas e o dano dele, pela cópia da gravação anterior;
- na 0.10.3, o A voltava sem as construções: o arquivo principal já era do B. O dano das árvores ficava, porque as
  regiões são por mundo.

## 19. Testes executados e seus resultados

Suíte oficial: `GODOT=… bash tests/run_world_tests.sh`. Cada fase é um processo novo da Godot, então "fechar e
reabrir" é de verdade.

| Onde | Fases | Verificações | Falhas |
|---|---:|---:|---:|
| Cópia de trabalho | 47 | 1.038 | 1 (antiga, abaixo) |
| Clone novo do repositório, importado do zero | 47 | 1.038 | 1 (a mesma antiga) |

- O clone novo prova que os testes **não dependem de caches locais antigos**: a pasta `.godot` é criada do zero.
- A checagem do shader da natação, com tela (27 casos), deu "TUDO CERTO".
- **Nenhum teste antigo foi alterado, desligado ou teve o resultado esperado mudado.** Só foram acrescentadas fases.
- **Das 947 verificações antigas, 946 passam.** A que falha é da 0.10.3, e falha igual no código intacto dela:
  - fase `atlas_optimization_f`, que compara a tela do atlas com as texturas da 0.10.2;
  - na cena "saindo lago azul tunica", a câmera é varrida em posições fracionárias, e 4 delas dão 13–16 pixels
    diferentes. As 4 têm a fração vertical exatamente 1,0, a borda do pixel;
  - a posição em que a cena é montada muda de rodada para rodada. A fração da cena "nadando" foi 0,05 na suíte da
    0.10.3, 0,66 no clone da 0.10.3 e 0,86 hoje. Nas rodadas antigas, a varredura não caiu nesse caso;
  - rodada **2 vezes no código intacto da 0.10.3** (commit `08694f3`), falha do mesmo jeito, com os mesmos 13 pixels;
  - nenhum arquivo de arte, personagem, câmera ou tela mudou na 0.10.4;
  - o teste não foi alterado. Está registrado como defeito antigo no item 25.

**Fases novas** (`tests/world_tests_0104.gd`, 91 verificações):

| Fase | Teste da especificação | Verificações |
|---|---|---:|
| `persist0104` | 1 casa, 2 árvores, 3 pedras, 5 objeto colocado, 8 caverna, 9 ciclos, 11 borda, 12 regeneração | 27 |
| `persist0104_b` | 7 fechar e reabrir | 9 |
| `recover0104_break` + `recover0104` | arquivo principal, região e personagem estragados | 2 + 13 |
| `recover0104_tmp_break` + `recover0104_tmp` | troca interrompida: só o temporário completo e o `.bak` | 1 + 9 |
| `goback0104` | botão "voltar" do Android | 5 |
| `savefail0104` | gravação que falha ao colocar peça | 5 |
| `format0104` | formato do arquivo, mapas sem sobreposição, registros inválidos guardados | 13 |
| `worlds0104` | 10 mundos diferentes | 7 |

**Os testes pegam os problemas de verdade.** O mesmo arquivo de teste foi rodado no código da 0.10.3 (cópia do
commit `08694f3`), na mesma ordem da suíte:

| Fase | 0.10.3 (ok / falhas) | O que falhou na 0.10.3 | 0.10.4 |
|---|---|---|---|
| `persist0104` | 27 / 0 | nada: o caso normal já era correto | 27 / 0 |
| `persist0104_b` | 8 / 1 | só a checagem de `recovered_from`, que não existe lá | 9 / 0 |
| `recover0104_break` | 1 / 1 | não há cópias `.bak` | 2 / 0 |
| `recover0104` | 5 / 8 | mundo do zero (0 de 30 peças), itens perdidos, o toco voltou a ser árvore | 13 / 0 |
| `recover0104_tmp_break` | 1 / 0 | — | 1 / 0 |
| `recover0104_tmp` | 3 / 6 | mundo do zero (0 de 30 peças), itens perdidos | 9 / 0 |
| `goback0104` | 2 / 3 | golpe, posição e item não gravados | 5 / 0 |
| `savefail0104` | 4 / 1 | só a cópia `.bak`. A colocação transacional já existia | 5 / 0 |
| `format0104` | não roda | usa `master_text`, que não existe na 0.10.3. A fase travou e o processo foi encerrado | 13 / 0 |
| `worlds0104` | 6 / 1 | o mundo A volta sem as construções. O dano das árvores fica, porque as regiões são por mundo | 7 / 0 |

**O que não foi testado, e por quê:**

- **Testes 4 e 6 (baús, itens no chão):** os sistemas não existem (item 16).
- **Disco cheio:** não dá para encher o disco de forma controlada nesta máquina. A conferência do tamanho do
  temporário foi lida no código, mas não exercitada [esperado]. O caso "não dá para abrir o temporário" foi testado
  (`savefail0104`, com uma pasta no lugar do temporário).
- **Processo morto de repente:** não foi simulado matando o processo. O caso equivalente foi testado: sem arquivo
  principal, só o temporário completo e o `.bak` (`recover0104_tmp`).
- **Android:** nada foi rodado num aparelho (item 26).

## 20. Medições de memória

[medido]; detalhes em `docs/0104_MEDICOES.md`, seção 2.

| Peças | RSS 0.10.3 | RSS 0.10.4 | Texto guardado (custo novo) |
|---:|---:|---:|---:|
| 0 | 202,34 MB | 202,58 MB | 0 |
| 600 | 215,06 MB | 215,19 MB | 0,48 MB |
| 6.000 | 328,16 MB | 328,85 MB | 4,76 MB |

- A memória estática fica +0,12 MB maior: é o código novo.
- Nós e objetos: idênticos.
- Chunks andando: memória estática máxima de 156,3 MB contra 156,4 MB (1×).
- **VRAM:** não medida (não há placa de vídeo). Nenhuma textura mudou.
- O texto guardado começou como `String` e custava **13,78 MB com 6.000 peças**. Foi trocado por UTF-8 antes da
  entrega: **4,76 MB (−65 %)**, com o mesmo arquivo gravado.

## 21. Medições de processamento

[medido]; detalhes em `docs/0104_MEDICOES.md`, seções 1, 3 e 6.

**Gravação a cada peça colocada, martelada, movida ou demolida:**

| Peças | 0.10.3 | 0.10.4 |
|---:|---:|---:|
| 600 | 15,78 ms | 1,39 ms |
| 1.500 | 40,49 ms | 2,59 ms |
| 3.000 | 100,64 ms | 4,36 ms |
| 6.000 | 170,02 ms | 9,52 ms |

**Chunks**, 3 repetições de cada versão:

- 0,08–0,09 ms por quadro em média a 1×;
- máximo de 3,4–5,0 ms nas duas versões;
- 0 quadros acima de 8 ms;
- 0 buracos.

**Nós globais (construções)**, iguais nas duas versões:

- 0,65–0,73 ms por chunk com 600 peças;
- 7,3–7,8 ms com 6.000 peças.

## 22. Comparação antes e depois

| Aspecto | Resultado | Marca |
|---|---|---|
| Persistência da casa, árvores, pedras, caverna e borda | igual: já era correta, agora com prova | [teste] |
| Perda por arquivo estragado | eliminada quando a cópia existe | [teste] |
| Perda pelo botão "voltar" | eliminada no motor | [teste], aparelho [não testado] |
| Gravação a cada ação de construção | 11 a 23 vezes mais rápida | [medido] |
| Primeira gravação depois de abrir | 21 % a 44 % mais rápida, mas ainda proporcional às peças | [medido] |
| Arquivo principal | −21 % | [medido] |
| Disco total | +58 % (por causa das cópias) | [medido] |
| RAM | +0,1 a +0,9 MB depois de abrir; +0,5 MB (600 peças) a +4,8 MB (6.000) de texto guardado depois da 1ª gravação | [medido] |
| Chunks | sem mudança | [medido] |
| Abertura | sem diferença que se possa afirmar | [medido] |

**Otimização dos chunks: avaliada e não feita.**

- A medição mostrou 0,08 ms por quadro em média e 0 buracos.
- A margem de descarga já evita montagem repetida.
- O que cresce com o jogo são as construções, que são nós globais. Mexer nisso seria trocar a arquitetura do sistema
  de construção, o que a especificação manda não fazer sem necessidade.
- Sem ganho medido, a regra da especificação é não mudar.

## 23. Impacto no tamanho dos saves

[medido]

| Peças | Arquivo principal 0.10.3 → 0.10.4 | Disco total 0.10.3 → 0.10.4 |
|---:|---|---|
| 600 | 248.909 → 196.648 B (−21,0 %) | 249.432 → 394.342 B (+58,1 %) |
| 6.000 | 2.499.959 → 1.977.898 B (−20,9 %) | 2.500.482 → 3.956.842 B (+58,2 %) |

O espaço total cresce porque cada arquivo tem a sua cópia `.bak`. É a troca que permite não perder o mundo.

## 24. Impacto no tempo de carregamento

[medido]

| Peças | 0.10.3 | 0.10.4 |
|---:|---:|---:|
| 0 | 697 ms | 690 ms |
| 600 | 728 ms | 757 ms |
| 6.000 | 1.288 ms | 1.281 ms |

- **Sem diferença que se possa afirmar.** A variação entre repetições da mesma versão chegou a 374 ms.
- A recuperação pela cópia só acontece quando o arquivo oficial não serve. Nesse caso, a abertura lê também o
  temporário e o `.bak`. Não foi medido à parte, porque é um caso de erro.

## 25. Limitações encontradas

Achados que já existiam na 0.10.3 e **não** foram corrigidos nesta versão. Estão registrados aqui para decisão
futura.

1. **Save de versão futura:** o mundo começa do zero. Uma cópia é guardada e o jogador é avisado. A cópia `.bak`
   também seria da versão futura.
2. **Um arquivo principal só para todos os `world_id`:**
   - as regiões ficam em pastas separadas;
   - abrir outro mundo guarda o arquivo do primeiro como `_invalido_` e grava por cima;
   - o primeiro volta pela cópia `.bak` só se o outro gravou uma vez. Depois disso, a recuperação seria manual, pela
     cópia `_invalido_`;
   - hoje o jogo tem um mundo só (`demo_world`).
3. **As construções são sempre instanciadas (nós globais).** Ligar e desligar, tocar numa peça e "nada nasce embaixo
   de construção" crescem com o número de peças:
   - abaixo de 1 ms com 600 peças;
   - 7–8 ms por chunk com 6.000.
4. **A primeira gravação depois de abrir converte todas as peças:** 14,7 ms com 600 e 124 ms com 6.000.
5. **Região gravada uma vez só não tem `.bak`.** A cópia só aparece na segunda gravação daquela região.
6. **O save do personagem não tem `saved_at`.** Não é necessário para a recuperação, que não usa o relógio.
7. **Processo morto dentro dos 0,6 s de espera** perde o último golpe num recurso. As construções gravam na hora.
8. **Progresso de construção na memória:** 0 nas peças prontas depois de abrir. Inofensivo (item 15).
9. **Baús e itens no chão não existem.**
10. **Não há preset de Android** (`export_presets.cfg` não existe).
11. **Clone novo:** na primeira importação de um clone novo, a Godot imprime erros de carregamento de
    `pixel_font.fnt` e `pixel_theme.tres`. O tema do projeto é lido antes de a fonte ser importada. Isso já acontecia
    na 0.10.3, some a partir da segunda abertura e não afeta os testes.
12. **Teste renderizado da 0.10.3 que muda de rodada para rodada** (`atlas_optimization_f`, item 19).
    - A cena "saindo lago azul tunica" é montada andando por um tempo medido no relógio. A posição sub-pixel do
      personagem, e com ela a da câmera, muda de uma rodada para outra.
    - Na rodada desta versão, a varredura da câmera caiu em 4 posições com a fração vertical exatamente 1,0, que dão
      13–16 pixels diferentes entre o atlas e as texturas da 0.10.2.
    - Reproduzido 2 vezes no código intacto da 0.10.3.
    - Pode ser o mesmo efeito dos empates numéricos que o relatório da 0.10.3 registrou no item 14.4. Não foi
      investigado a fundo, porque é da 0.10.3 e não da persistência.
    - **Decisão sua:** tornar a cena determinística ou tratar a fração 1,0 como empate. O teste não foi alterado.

## 26. Itens que ainda precisam de teste no Android

**Nada foi exportado nem rodado num celular.**

1. **Botão "voltar":** apertar com uma árvore recém-golpeada, abrir de novo e conferir:
   - o golpe;
   - a posição;
   - o item ganho.

   No motor, isso foi testado mandando a mesma notificação. No aparelho, depende de o Android entregar o aviso antes
   de fechar.
2. **Mandar para segundo plano e o sistema matar o jogo** (`APPLICATION_PAUSED`): conferir que nada se perde. Esse
   caminho já existia e não mudou, mas nunca foi testado num aparelho.
3. **Recuperação pela cópia:** a troca de nomes (`rename`) e a gravação direta no armazenamento interno do Android.
4. **Espaço em disco:** o save ocupa cerca de 1,6 vez o de antes (`.bak`). Conferir com pouco espaço livre.
5. **Gravação ao martelar com muitas construções:** medir o tempo num celular. O computador de teste não representa
   a CPU de um aparelho.
6. **Memória:** o texto guardado (0,5 MB com 600 peças) num aparelho com pouca RAM.
7. **Criar o preset de exportação.** Ele não existe e não foi criado nesta versão.

## 27. Arquivos modificados

| Arquivo | O que mudou |
|---|---|
| `scripts/world/world_state_store.gd` | `.bak`, conferência do temporário, alternativas na abertura, arquivo com problema guardado, gravação de bytes prontos |
| `scripts/world/world_state.gd` | recuperação na abertura (mundo e regiões), botão "voltar", registros inválidos guardados, texto guardado das estruturas (`master_bytes`) |
| `scripts/systems/local_save_store.gd` | `.bak`, conferência do temporário e alternativas do save do personagem |
| `scripts/systems/game.gd` | recuperação do personagem e botão "voltar" |
| `tests/run_world_tests.sh` | 10 fases novas no fim (nenhuma fase antiga mexida) |
| `project.godot` | `config/version="0.10.4"`; o nome do projeto não mudou |
| `README.md`, `CHANGELOG.md` | seção e entrada da 0.10.4 |

## 28. Arquivos criados

| Arquivo | Para quê |
|---|---|
| `tests/world_tests_0104.gd` | testes de persistência 1–12, recuperação, botão "voltar", falha de gravação, formato, mundos |
| `tools/world_authoring/benchmark_persistencia.gd` | medição com N casas reais: abertura, memória, nós, gravação e disco |
| `docs/0104_RELATORIO_PERSISTENCIA_MUNDO.md` | este relatório |
| `docs/0104_MEDICOES.md` | medições 0.10.3 × 0.10.4 |
| `CHANGELOG_0104.md` | mudanças da versão |

**Nada foi apagado do projeto.** Nenhum arquivo temporário ficou no projeto. As cópias da 0.10.3 usadas para medir
ficaram fora dele.

## 29. Riscos que ainda permanecem

| Risco | Situação | Marca |
|---|---|---|
| Arquivo principal **e** `.bak` estragados ao mesmo tempo | mundo do zero, com cópia guardada e aviso, como antes | [esperado] |
| Processo morto dentro dos 0,6 s de espera | perde o último golpe num recurso | [esperado] |
| Voltar para a 0.10.3 e depois para a 0.10.4 | o `.bak` fica parado na última gravação da 0.10.4. Se o arquivo oficial estragar logo depois, a cópia estará velha | [esperado] |
| Disco cheio | o arquivo atual não é trocado; a ação de construção é desfeita | [esperado], não simulado |
| Comportamento do Android ao fechar ou matar o jogo | depende do sistema entregar o aviso | [não testado] |
| Muitas construções (milhares de peças) | a 1ª gravação depois de abrir e os nós globais crescem com o número de peças | [medido], não corrigido |
| Abrir outro `world_id` duas vezes | a recuperação do primeiro passa a ser manual | [esperado] |

## 30. Conclusão técnica

- **A persistência do mundo já era correta no caso normal.** Isso agora está provado por teste:
  - casa longe do início, árvores em todos os estados, pedras em estágios, bancada, borda de chunk e caverna;
  - 10 ciclos de descarregar e voltar, e fechar e reabrir;
  - sem duplicação e sem regeneração indevida.
- **O progresso podia ser perdido em quatro situações reais.** As quatro foram corrigidas e cada correção tem um teste
  que falha no código antigo:
  - arquivo principal estragado;
  - região estragada;
  - save do personagem estragado;
  - botão "voltar" do Android.
- **A gravação a cada ação de construção ficou 11 a 23 vezes mais rápida.** O arquivo ficou 21 % menor, com o mesmo
  conteúdo. O custo é 58 % mais espaço em disco (a cópia `.bak`) e até 4,8 MB de RAM com 6.000 peças.
- **O sistema de chunks foi medido e não precisou de mudança:** 0,08 ms por quadro, 0 buracos, memória liberada ao
  andar.
- **Não testado no Android.** Os itens do item 26 continuam pendentes.

## Situação dos critérios de aprovação (§20)

Cada item tem a evidência ao lado. "N/A" é usado quando o sistema não existe no jogo.

**Persistência**

- [x] Uma casa em região distante sobrevive ao descarregamento: `persist0104`, "9 ciclos", 30 de 30 peças.
- [x] Construções não desaparecem: `persist0104`, `persist0104_b`, `recover0104`.
- [x] Peças de construção não são duplicadas: "9 ciclos: … montado uma vez só", "nenhum recurso duplicado".
- [x] Árvores cortadas continuam cortadas: "2 árvore: derrubada, caída e toco", "12 regeneração".
- [x] Árvores parcialmente danificadas preservam seu estado: "2 árvore: golpe parcial".
- [x] Pedras mineradas preservam seus estados: "3 pedra", 2 estágios.
- [ ] **N/A**: baús mantêm seus conteúdos. Baús não existem no jogo (item 16).
- [x] Objetos colocados continuam no lugar: "5 objeto colocado: bancada", "bancada uma vez só".
- [ ] **N/A**: itens no chão não desaparecem indevidamente. Itens no chão não existem (item 16).
- [x] As alterações sobrevivem ao fechamento do jogo: `persist0104_b`, e `goback0104` para o botão "voltar" no motor.
- [x] Superfície e cavernas mantêm seus estados independentes: "8 caverna", "8 superfície", "mapas".
- [x] Mundos diferentes não compartilham dados indevidamente: `worlds0104`, com a ressalva do item 25.2.

**Sistema de chunks**

- [x] Chunks distantes podem ser descarregados: medição (75 descarregados) e "9 ciclos: o lugar da casa descarregou".
- [x] Chunks próximos são carregados corretamente: suítes antigas de chunks e "9 ciclos".
- [x] As transições são visualmente contínuas: medição, 0 quadros com buraco visível.
- [x] Não existem buracos entre regiões: medição, 0 buracos nos dois trajetos; "11 borda".
- [x] Não existem objetos duplicados: "nenhum recurso duplicado" em todas as fases.
- [x] A memória é efetivamente liberada: medição, no máximo 16 chunks carregados depois de 88 montados.
- [x] O descarregamento não remove dados persistentes: "9 ciclos", "11 borda".
- [x] O carregamento não regenera recursos indevidamente: "12 regeneração".

**Desempenho**

- [x] Existe medição de referência: 0.10.3, mesma ferramenta, mesmo dia.
- [x] Existe medição após as alterações.
- [x] Os resultados são comparáveis: mesma máquina, mesma ferramenta, pasta limpa, repetições.
- [x] O custo de carregamento foi avaliado: abertura e montagem de chunk.
- [x] O custo de descarregamento foi avaliado: maior descarga num quadro 0,75–1,75 ms; regiões soltas.
- [x] A memória foi medida: RSS, estática e texto guardado.
- [x] O processamento foi medido: gravação, chunks e nós globais.
- [x] Possíveis regressões foram documentadas: disco +58 %, RAM do texto guardado, ruído na 1ª rodada de chunks.

**Compatibilidade**

- [x] Os sistemas antigos continuam funcionais: 946 de 947 verificações antigas. A 1 falha é da 0.10.3 e se repete no código intacto dela (itens 19 e 25).
- [x] Os saves antigos continuam sendo tratados corretamente: save gravado pela 0.10.3 aberto na 0.10.4 (9 de 9),
  fases de compatibilidade antigas e volta para a 0.10.3.
- [x] O mapa original continua preservado: nenhuma mudança de geração; testes de mapa antigos aprovados.
- [x] A identidade visual continua preservada: nenhuma arte, textura ou cena visual mudou (`git diff` desde
  `08694f3` só tem scripts de save, testes, ferramenta, documentos e a versão). Dos testes de tela da 0.10.3, 33 de
  34 passaram. A falha se repete no código intacto da 0.10.3 (item 25.12).
- [x] O projeto não depende de caches locais antigos para passar nos testes: no clone novo, importado do zero, o
  resultado foi o mesmo da cópia de trabalho (1.038 verificações, a mesma 1 falha antiga).
