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
