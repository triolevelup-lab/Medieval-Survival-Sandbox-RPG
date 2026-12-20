# Evidências da 0.10.8

## Referências e instrumentos

- `git fetch origin`, `git branch -avv`, `git log`, `git merge-base`, `git diff` e `git ls-remote --heads origin` para conferir a origem. Branch nova `codex/world-data-streaming-0.10.8` sobre `df06a00ba96723ec11aeadf21873760e139d23d3`. Ponta da 0.10.7 de construções `b6393afbe4d04341b16f26f5c5519b02a6361186` incorporada, nenhuma base paralela descartada.
- `2aca00bfaa66422c0ab5a12b9d94e1d68101b6a6` introduziu sondas, sem mudança no jogo. Para a referência, os mesmos scripts de medição foram copiados para uma árvore descartável de `df06a00`. Nenhuma alteração nos scripts de produção da referência.
- `7eb072c5c3954e018ff306b3c3750114e85408d3` introduziu proteção, diagnóstico e ciclo da textura. Ensaio de dez minutos nesse commit. `65b01fe` reforçou camadas inválidas e restringiu a reposição da origem à tentativa de publicação recusada. `c1032e5` adicionou as provas de erro e a vista tropical em terra.
- [Roteiro de reprodução](0108_TESTES.md). O executável era Godot 4.3.stable.official.77dcf97d8. O comando isolado `--check-only --script res://scripts/world.gd` não inicializa o autoload Game e acusou `Identifier not found: Game`. O teste válido desse nó é com o projeto importado e o jogo aberto pela suíte.
- [Dados brutos comprimidos](0108_dados/amostras.json.gz). JSON em UTF-8, sem partidas, credenciais ou caminhos de máquina. Para extrair, usar `gzip -dc docs/0108_dados/amostras.json.gz`. Para reproduzir a tabela, `python3 tests/report_maps_0108.py`.

## Dicionário de dados

| Chave | Interpretação |
|---|---|
| `inventory` | Três processos. CONFIG dá [antes, depois, µs] e pares [estática, RSS] em bytes. MAP inclui dimensões, formato Godot, bytes, tempos e propriedades. ALL e NO_SOURCES isolam o custo das fontes. DROP inclui as mesmas leituras, confirmação da liberação e µs de releitura. |
| `disk`, `pack` | Três entradas e saídas por estratégia. `drop` após liberar referências e `reloaded` depois de reconstituí-las. |
| `ref`, `new` | Séries comparáveis, uma chave por versão. `route` e `repeat` guardam POINT em bytes e tempos com sufixos. `peak` externo em bytes é o maior VmHWM amostrado. QUERY lista método, µs para 50 mil chamadas e soma de controle. |
| `stages` | Mapa, tempo desde o início em ms, RSS e estática em bytes, na solicitação e no primeiro frame observado no outro mapa. A linha da viagem informa o pico entre frames e o valor depois de oito quadros. |
| `city`, `far` | `CITY` ou `ROUTE` com RSS e estática já em MB, quadros em ms, instâncias, registros e contadores de streaming. |
| `walk`, `min` | Quadros do joystick em ms. Para o painel, [aberto, RSS, estática, monitor de textura, tem textura], todas as memórias em bytes. |
| `soak` | Leituras da sessão longa com 6.000 peças. `seq` é a geração, `writes` é sua variação no intervalo de viagem, `regions` a quantidade de regiões residentes. |

## Partidas de origem

| Versão | Commit que escreveu a partida | Preparação |
|---|---|---|
| 0.10.3 | `08694f3a1577007bb52b2e5818717b0bb16ad86d` | rooms_setup |
| 0.10.4 | `fd2c3a0aa9094a505ae6d0a813f577476d7e1cc5` | persist0104 |
| 0.10.5 | `1d40eda0447e93f5d6450c48cef25eba2e11bfd4` | persist0104 |
| 0.10.6 | `9a9ec34dbfeb5f263df1e7b5f08a79e5fdecc42a` | persist0104 |
| 0.10.7 | `df06a00ba96723ec11aeadf21873760e139d23d3` | persist0104, swim0101 e três partidas em cavernas |

São partidas produzidas pelo código das versões de origem em usuários de teste. A cobertura varia por fixture. O cenário de cômodos da 0.10.3 não verifica todos os atributos de todas as classes de personagem.

## Controles adicionais

As chaves `pairs` e `toggles` do JSON guardam os controles por ordem e por reabertura. Para `pairs`, repetir a fase `route` do mesmo `map_route_0108.gd` em oito usuários novos na ordem nova, base, base, nova, nova, base, base, nova. Para `toggles`, executar o comando do painel de [testes](0108_TESTES.md) com `--phase=toggle` em três pares alternados, base primeiro, sempre em diretórios novos. O instrumento estendido está em `9a2659630238026141ea4f884dd72a20e2717fd2` e aguarda quatro quadros por mudança de visibilidade mais o desenho. O controle curto de duas aberturas aguarda 12 mais o desenho.

## Fechamento

[Resumos de fases e mensagens](0108_dados/testes.txt) e [hashes de geografia, planos e capturas](0108_dados/geografia.txt). São extratos dos logs, sem arquivos de partida. A compilação do jogo em `65b01fe42e02f3a05b649e738fe9c38b51a987c6` foi exercitada pelas baterias completas em clone local limpo de `c1032e5f3104409cd8230d975230c8188c4a14bc`. A bateria de segurança também foi executada na árvore de trabalho desse commit.

O controle isolado usou Xvfb da mesma forma que a fase renderizada de `tests/run_world_tests.sh`, em diretórios XDG novos, com `--script res://tests/world_tests_atlas.gd -- --test-saves --phase=atlas_optimization_f`. Em `df06a00`, 33 aprovações e uma falha na mesma animação em quatro posições (64 pixels). Em `c1032e5`, 34 aprovações. Isso confirma que o problema pode ocorrer sem as mudanças de mapas. A falha da execução oficial permanece contabilizada.

O segundo clone local limpo com o número de versão em `68e2e2b1e1434be5c3eaba3f99f5ec64f390571f` confirmou 0.10.8, sete erros preexistentes na primeira importação e nenhum na segunda, tabela reproduzida dos dados arquivados, 157/157 em `run_maps_0108.py --base` e 20/20 na rota. Nenhuma alteração de runtime após esse ponto. Para identificar a revisão que contém o fechamento de documentação, consultar `git log -1 --format=%H -- docs/0108_EVIDENCIAS.md` na entrega.

## Conferência numa segunda máquina (Claude, 2026-12-19)

**Máquina:** contêiner Linux na nuvem, Intel Xeon @ 2,30 GHz, 4 núcleos visíveis, 15 GiB, Godot
4.3.stable.official.77dcf97d8. Fases gráficas com Xvfb e Mesa 25.2.8 llvmpipe. Não é a máquina AMD do Codex: compare
os números de cada máquina só entre si.

Clone novo de `754ddd2` e clone de `df06a00` com os `tests/map_*0108.gd` e o `tests/measure_maps_0108.py` copiados.
Cada um foi importado duas vezes: na primeira, os 7 erros conhecidos da fonte; na segunda, nenhum. Pastas XDG isoladas
e uma Godot por vez.

### Baterias

| Bateria | Resultado |
|---|---|
| `run_maps_0108.py --base` (base `df06a00`) | 18 processos, **157/157** |
| Suíte oficial | 93 processos, 92 com código 0; 60 fases, **1.169 aprovações e 1 falha** |
| Integridade da 0.10.5 | **PASS**: 202 processos, 23 interrupções forçadas, 152 linhas PASS, 0 falhas |
| Regiões da 0.10.6 (`--suite`) | **206/206** em 7 fases |
| Construções da 0.10.7 (`run_building_stream.py`) | **PASS**: 341 verificações, 0 falhas, 7 interrupções forçadas |
| Validador do mundo | **0 problemas**; as 6 passagens de caverna ok |
| Corredor (`traversal_0106 cross`) | 2/2 |
| Casa (cópia da partida feita pela `df06a00`) | `extend` 10, `tour` 80, `return` 73 |
| Salão / registros antigos | 1 + 98 / 5 + 7 + 8 |
| Partida da 0.10.7 (`df06a00`) aberta na 0.10.8 | `persist0104_b` 9/9 |
| Partida da 0.10.6 (`9a9ec34`) aberta na 0.10.8 | `persist0104` na 0.10.6, 27/27; `persist0104_b` na 0.10.8, 9/9 |

- **A falha da suíte** é `atlas_optimization_f`, a mesma cena do Codex. Saída literal: "saindo lago azul tunica
  [swim_wade_up 1]: atlas x 0.10.2 = 52 pixels diferentes (4 posições)".
  - Shader da natação: `TUDO CERTO`. `compat0101`: 7/7.
  - A falha vem de antes da 0.10.8 (pendência 8).

### Abertura do jogo

Pares alternados, a ordem trocando a cada par. As partidas são cópias das de `bp_setup` feitas pela 0.10.6. O tempo é o
`open_ms` da fase `bp_measure`: de antes de `start_game` até o jogador no ponto inicial. **É outro medidor, não o
`map_route_0108` do Codex.**

| Partida | Pares | 0.10.7 (`df06a00`), mediana | 0.10.8 (`754ddd2`), mediana | Diferenças por par (0.10.8 − 0.10.7) |
|---|---:|---:|---:|---|
| 0 casas | 6 | 756,1 ms (730,6–914,2) | 732,2 ms (704,3–761,4) | −31,6; +30,8; −16,2; −30,1; −12,8; −187,7 |
| 200 casas (6.000 peças) | 4 | 1.169,3 ms (1.164,5–1.331,6) | 1.260,5 ms (1.152,3–1.438,1) | −12,3; +31,7; −12,6; +269,8 |

- **Sem casas:** a 0.10.8 foi mais rápida em 5 dos 6 pares (mediana das diferenças: −23 ms).
- **Com 6.000 peças:** dois pares para cada lado; a mediana das diferenças dá +10 ms, puxada por um par de +270 ms.
- **Conclusão:** nesta máquina, a abertura mais lenta (+69,5 ms nos pares do Codex) **não se repetiu**. Nada indica
  piora causada pela validação.
- RSS mediano depois de abrir: 206,50 / 206,49 MB (0 casas) e 249,73 / 249,65 MB (6.000 peças).

### Minimapa (`map_controls_0108 --phase=toggle`)

Os 41 estados do painel dão 20 aberturas. Três processos gráficos de cada versão, em pares alternados.

| | 0.10.7 (`df06a00`) | 0.10.8 (`754ddd2`) |
|---|---|---|
| RSS no fim | 400,23 / 398,35 / 400,23 MB | 404,77 / 405,25 / 405,43 MB |
| Textura presa depois de fechar | 20 de 20, nos três processos | 0 de 20, nos três processos |
| Contador de texturas no fim | 97.982.414 bytes | 92.739.539 bytes (5,24 MB a menos) |

- **Resultado:** o RSS final ficou **cerca de 5,0 MB maior** na 0.10.8 (medianas 400,23 → 405,25 MB). É o mesmo efeito
  que o Codex mediu (+5,11 MB).
- **Quando o aumento aparece:** uma vez só, na segunda abertura do painel. Nas 18 aberturas seguintes, o RSS quase
  não muda: +0,02, +0,06 e +0,16 MB nos três processos (por exemplo, de 405,27 para 405,43 MB).
- **O que isso indica:** que não há vazamento que cresce a cada uso. Até o primeiro fechamento, as duas versões ficam
  iguais (de 398,3 a 400,1 MB).
- Fica na pendência 18 para conferir num aparelho real.

### Não executado nesta conferência

- Android ou qualquer celular, e APK.
- Sessões de 30 ou 60 minutos e a sessão de 600 s (`soak`).
- Os experimentos `inventory` / `disk` / `pack`.
- A série `measure_maps_0108.py`, as fases `walk` e `debug`.
- As comparações `map_digest` / `map_render` (28 capturas) e a cidade (`building_city`).
- As partidas da 0.10.3, 0.10.4 e 0.10.5. Destas versões antigas, só as da 0.10.6 e da 0.10.7 foram abertas aqui.
