# Estado atual do jogo

Atualizado em 2026-12-19 pelo Codex. O histórico das duas ferramentas permanece em [DIARIO.md](DIARIO.md).

## Versão e ponto de partida

- **Versão completa de desenvolvimento na branch `codex/world-data-streaming-0.10.8`**, com `config/version="0.10.8"` a partir de `68e2e2b`. Essa branch reúne todo o histórico até `claude/exciting-gates-7vdupq` em `df06a00`, inclusive a integração de `b6393af` e as quatro contribuições posteriores do Claude. O nome é da ferramenta, o trabalho é da equipe.
- A nova tarefa começa conferindo esta ponta e as demais com `git fetch origin`. Se for trabalhar em outra branch, incorpore esta entrega antes de editar. A branch de integração anterior, a 0.10.7 de construções, a 0.10.6 e a 0.10.5 foram preservadas.
- **`main` parada em `8cf678e`** por decisão da pessoa responsável em 18/12/2026. PR #1 continua separado deste trabalho. Não juntar ou propor integração na main.
- Nome do projeto continua `Medieval MMORPG - Prototipo 0.3`. Mundo `demo_world`. Personagem v2, mundo v4, região v1, índice 1. Nunca mudar o nome para versionar.
- A próxima etapa ficará a critério da pessoa responsável. Uma versão intermediária de otimização não está decidida. A intenção é estudar animais na 0.11.0.

## 0.10.8 · Dados do mundo

Ver [relatório](../docs/0108_RELATORIO.md), [medições](../docs/0108_MEDICOES.md), [testes e roteiro Android](../docs/0108_TESTES.md) e [evidências](../docs/0108_EVIDENCIAS.md).

- As quatro fontes ficam residentes de propósito. Retirar as fontes com as definições vivas liberou só 59.880 bytes internos. Descarregar também as imagens da superfície liberou 10,49 MB internos, sem redução observada de RSS, e custou de 37 a 45 ms para reler. Nada de criar um cache de mapas sem evidência nova.
- Validar camadas, marcadores, limites e posição antes de montar ou confirmar viagens. Se faltar o mapa salvo, usar a proteção da partida. Não gerar um mapa vazio. Mantidos os sistemas de chunks, regiões, construções, natação e salvamento.
- O diagnóstico F3 ou três dedos mostra dados e tempos. Ao fechar, a textura do minimapa sai. Acompanhar a recriação se o painel for usado repetidamente. A Godot indicou 5,24 MB a menos de texturas no fechamento e o Linux com llvmpipe terminou com 5,11 MB a mais no RSS após 20 ciclos.
- Nenhuma economia de RAM geral demonstrada. Mediana do RSS com 6.000 peças distantes de 251,69 MB, 1.739 nós e zero cenas dessas peças. A sessão de 619,865 s fez 58 viagens, sem órfãos nas amostras. Abertura mais lenta nas duas séries. Sem Android físico.

## Últimas verificações da 0.10.8

Linux AMD EPYC 9V45, duas CPUs de cota, Godot 4.3, XDG separados, Mesa por software. Primeira importação com os sete erros conhecidos de fonte e tema e segunda sem erros.

- Suíte oficial com 1.169 aprovações e uma falha em `atlas_optimization_f`, saída do lago azul. A 0.10.7 também falhou no controle. `compat0101` passou, shader sem diferenças em 27 casos. A pessoa responsável aprovou a saída da água em jogo. Não mudar natação ou tolerâncias nesta tarefa.
- Integridade passou em 202 processos, 23 encerramentos forçados e 147 comparações. Regiões passaram 206/206 e construções 341/341 com sete interrupções forçadas.
- Para a segurança das viagens, executar `python3 tests/run_maps_0108.py /pasta/nova` em clone importado duas vezes e com GODOT definido. Na comparação com `--base` foram 157/157 com preparação e reaberturas. Casa de 36 registros passou em 10 + 80 + 73. Saves de 0.10.3 a 0.10.7 testados nos cenários documentados.
- Iguais os 1.321.984 tiles e planos dos quatro mapas, assim como 28 capturas RGBA entre a 0.10.7 e a 0.10.8. A falha do atlas compara com a 0.10.2, em condições diferentes.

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

## Em andamento
- **Nada pela metade.**
- **Abertas mais importantes:**
  - **17:** pico na montagem inicial em áreas densas (até 131,93 ms no AMD do Codex). Reproduzir com
    `tests/building_city.gd` antes de mexer. Na 0.10.8 houve passo de até 241,658 ms na chegada durante o ensaio da cidade.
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
- **18** acompanha a abertura e o uso repetido do diagnóstico. Comparar no aparelho junto das pendências 5 e 6.
