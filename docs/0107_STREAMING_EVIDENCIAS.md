# Evidências · construção por proximidade

## Proveniência

- Referência 0.10.6, `9a9ec34dbfeb5f263df1e7b5f08a79e5fdecc42a`.
- Última entrega anterior preservada, `6203ffcf57da722b9b563a29f26d0da3b8d82dff`.
- Código do jogo e bateria principal validados em clone novo, `60e4ae553211a88d03e9dc8ba9c467e3ddcf5908`. Os commits de documentação e testes adicionais de escrita e legado não mudam o runtime. Reproduzir com os [comandos de teste](0107_STREAMING_TESTES.md).
- A troca de ambiente interrompeu uma repetição intermediária. Nenhum resultado parcial daquela repetição foi somado. A referência de desempenho e a versão nova foram medidas novamente no mesmo contêiner Linux AMD, Godot 4.3, em processos isolados. Os testes funcionais puderam rodar em paralelo com pastas diferentes, fora do intervalo dos benchmarks comparativos.
- Os ensaios de mesa usam `--test-saves` e um conjunto de pastas XDG por partida. Os originais das versões antigas só foram utilizados para gerar partidas novas de teste. A pasta inteira de cada partida foi copiada, incluindo os índices quando existentes. Nenhuma partida pessoal foi necessária.

## Resultados

| Caso | Esperado | Observado |
|---|---|---|
| Suíte oficial no clone do código final | Manter todas as fases e tolerâncias | **1.169 aprovações, uma falha em `atlas_optimization_f`**. As outras 1.136 verificações e 33 das 34 do atlas passaram. Os 27 casos do shader, separados, terminaram com `TUDO CERTO` |
| Legado sintético | Não converter um tipo ausente em outro nem descartar posições disputadas | 5 + 7 + 8 verificações em `e621bb9`. Quatro registros preservados e uma única cena montada na posição negativa |
| Primeira e segunda importações do clone | Identificar erros novos | Sete mensagens da dependência conhecida `pixel_font.fnt` / `pixel_theme.tres` na primeira, zero na segunda. O importador reescreveu o metadado local da fonte. Esse diff não faz parte da entrega |
| Bateria de construção | Exigir asserções e o código de saída esperado de cada processo | 341 verificações positivas nas 19 fases que terminam normalmente. As sete interrupções são contadas à parte. O executor conferiu o sinal do processo e o ponto exato da interrupção |
| Preparação | 64 peças, duas bancadas e commit | 67 verificações positivas |
| Ciclos | Liberação posterior a `queue_free`, ocupação lógica, sem nova cobrança ou gravação | 79 verificações positivas. 120 oscilações sem remontar a casa e 20 descargas com referências fracas invalidadas |
| Recusas e reversões | Não perder itens, registro, colisão ou ocupação | 30 verificações positivas, inclusive substituição por porta, parede parcial e final, porta pendente, movimento, devolução e inventário cheio |
| Reabrir depois de demolir | Piso ausente, uma única devolução | Duas verificações positivas, 65 estruturas restantes |
| Interação | A* e fechamento sobre slime, livro 3 × 3, catálogo e afastamento | Nove verificações positivas após a correção da HUD |
| Interrupção e retorno | Dois processos novos para cada interrupção | 14 reaberturas com 11 verificações cada. Estados de estruturas, mapa, inventário e equipamentos comparados externamente em cada repetição |
| Salão | Nenhum cômodo ou parede perdido no recorte | 1 verificação de preparação e 98 no percurso de 24 cômodos. Pico observado de 435 peças em 651. Portas alternadas e máscaras preservadas até a borda |
| Casa distante com as duas bancadas | Preservar peças completas e parciais, árvores, pedras e itens, sem casas nas cavernas | 10 verificações de ampliação, 80 no percurso e 73 no retorno em outro processo. 36 registros iguais ao final de cada percurso |
| Escritas na troca das cenas | Nenhuma nova confirmação, controle positivo detectável | 6/6 em duas execuções do instrumento de `f6b3b56`, com 4.890 e 5.010 cargas e descargas em um minuto. Saída em `fases.json` |
| Regiões e viagem | Continuar protegendo registros confirmados ou pendentes | 206/206 nas sete fases da 0.10.6 |
| Travessia por joystick | Duas fronteiras sem terreno visível pendente | 2/2, três chunks e nenhuma lacuna, fila máxima de dois |
| Integridade por gerações | Geração inteira anterior ou posterior | 202 processos, 23 SIGKILL e 147 comparações de estado e hashes, executor concluído com `PASS integridade 0.10.5` |
| Imagens | Mesmos pixels RGBA | Quatro pares idênticos e arquivos PNG também iguais por `cmp`. Três enquadramentos distintos, mais a repetição do primeiro |
| Dez minutos no clone final | Cache limitado e clareira sem peças montadas | `[TESTE] OK      residência, registros e cache [441, 90, 600938]` e `[TESTE] FASE soak: 1 ok, 0 falhas`. 55 amostras com zero órfãos |
| Casas espalhadas | Contagem preservada na distância, casas inteiras ao chegar | Três execuções de 13 verificações por versão. Cada parada em uma casa confirmou todas as 30 peças do destino |
| Cidade | Parede sólida e sem duplicação | Três execuções de três verificações por versão, cruzamento com joystick em ambos os sentidos. Não foi feito um ensaio separado com corrida contínua por todos os biomas |

Não somar verificações, execuções, interrupções, imagens e medidas. Os 154 testes de reabertura por SIGKILL de construção, por exemplo, já integram os 341. O instrumento `bp_measure` não executa uma suíte de gameplay. O executor externo exige a contagem esperada e rejeita erros do processo.

## Compatibilidade de partidas

| Origem real | Preparação | Reabertura pelo código da entrega |
|---|---|---|
| 0.10.3 `08694f3a1577007bb52b2e5818717b0bb16ad86d` | `rooms_setup` | `rooms_check`, 8/8, 84 peças e comportamento dos telhados de casas distantes |
| 0.10.4 `fd2c3a0aa9094a505ae6d0a813f577476d7e1cc5` | `persist0104` | `persist0104_b`, 9/9 |
| 0.10.5 `1d40eda0447e93f5d6450c48cef25eba2e11bfd4` | `persist0104` | `persist0104_b`, 9/9 |
| 0.10.6 `9a9ec34dbfeb5f263df1e7b5f08a79e5fdecc42a` | `persist0104` | `persist0104_b`, 9/9. Outra cópia serviu de ponto de partida de `building_journey` |

As fases `persist0104_b` comparam posição, casa de 30 peças e estruturas adjacentes, itens, estágios de recursos, dano na gruta e ausência de duplicação. A partida 0.10.3 tem cobertura específica de construções, sem promessa de verificação de cada campo do personagem nessa versão.

## Problemas detectados no desenvolvimento

1. Ao comparar uma orientação antiga de pilar, a cena normalizava a rotação pelos passos permitidos e o índice retinha o valor bruto. O índice agora usa a mesma normalização e preserva o arquivo. A verificação confere o cálculo, a cena e a base física.
2. A primeira medição de oscilação incluía uma descarga da preparação da partida. A janela agora compara os dois contadores antes e depois das 120 oscilações. O teste de inventário cheio passou a preencher a própria pilha do item devolvido. Uma pilha de outro item não impedia que coubesse mais uma tábua.
3. A primeira execução de `interaction` teve oito aprovações e uma falha, `afastamento fecha livro e grade`. O monitor de alcance da bancada dependia de a HUD processar um alvo de coleta ou martelo. `60e4ae5` também mantém o processamento enquanto há uma janela de bancada aberta, inclusive com a grade suspensa pelo livro. A fase voltou a rodar com o mesmo critério.
4. A sessão de dez minutos da primeira máquina, com o código de `306c146`, teve 282 deslocamentos em 601,52 s e pico observado de 90 cenas de peças. Nas amostras na clareira, 1.739 nós e zero órfãos. RSS de 250,93 a 264,83 MB, final amostrado de 264,77 MB. Intel Xeon Platinum 8573C, duas CPUs de cota. Foi um ensaio de desenvolvimento com outros testes em paralelo. Ele fica separado do comparativo no AMD.

5. No teste de legados, comparar os dicionários literais com os recuperados gerou falsos negativos por diferenças de tipo numérico. A inspeção do JSON confirmou todos os campos. O teste passa a expectativa pelo mesmo ciclo JSON e compara o registro todo. Na segunda reabertura o jogador já estava junto do piso visitado, pois a posição também foi salva. A fase agora exige primeiro a cena próxima e então se desloca para verificar o estado distante.

## Repetição gráfica

Na suíte oficial do clone de `60e4ae5` houve 1.169 aprovações e uma falha em `atlas_optimization_f` na saída do lago azul, com 64 pixels diferentes em quatro posições. Na repetição isolada, tanto a 0.10.6 quanto a entrega passaram em 34/34. A pendência 8 continua aberta. A comparação deste teste é com os quadros históricos da 0.10.2. A fase F e as tolerâncias foram mantidas. A repetição não determina a causa e não substitui o resultado da suíte. A mudança de preparação da visita em `world_tests_atlas.gd` só afeta a fase G. A saída da execução da suíte foi

```text
[INFO] diferença saindo lago azul tunica: e = (0.50000, 1.00000) atlas x 0.10.2 = 16 pixels
[INFO] diferença saindo lago azul tunica: e = (0.00586, 1.00000) atlas x 0.10.2 = 16 pixels
[INFO] diferença saindo lago azul tunica: e = (0.01221, 1.00000) atlas x 0.10.2 = 16 pixels
[INFO] diferença saindo lago azul tunica: e = (0.01562, 1.00000) atlas x 0.10.2 = 16 pixels
[TESTE] FALHOU  F câmera em 31 posições fracionárias fora de empate (14 com o ponto lido a menos de 0,02 px da borda do pixel da textura), saindo lago azul tunica [swim_wade_up 1]: atlas x 0.10.2 = 64 pixels diferentes (4 posições); controle sem a compensação do 1e-5: 14 posições diferentes
```

## Leitura do console

Nove mensagens `ERROR` na suíte foram esperadas pelas injeções de estruturas inválidas, mundo errado, save incompleto, versão futura e partida bloqueada. Esses casos foram conferidos pelas asserções. Os avisos de recuperação e de transação recusada também foram intencionais. Não houve erro de script na execução oficial. O teste de tipos desconhecidos espera avisos para uma peça, uma bancada sem definição e uma ocupação em conflito.

## Arquivos de evidência

Em [0107_streaming_dados](0107_streaming_dados/), `distancia.json` contém os processos de abertura, `cidade.json` e `rota.json` os intervalos de quadro e contadores, `sessao.json` a série preliminar de dez minutos e `sessao_final.json` a série do clone de `60e4ae5` no AMD. `imagens.json` reúne hashes dos pixels e dos PNGs, `fases.json` reúne as saídas relevantes de testes e as mensagens negativas. `.gdignore` exclui os dados e capturas da importação da Godot. Os saves e as cópias completas do projeto ficam fora do repositório.

| Exterior | Interior |
|---|---|
| ![Casas de madeira e pedra e bancadas](0107_streaming_dados/scene1.png) | ![Cobertura na posição interna](0107_streaming_dados/scene2.png) |

As capturas são de partidas sintéticas. A comparação estática não exclui transientes de animação ou atraso de montagem em outras configurações de câmera.

## Conferência numa segunda máquina (Claude, 2026-12-19)

Clone novo de `b6393af`, importado duas vezes: 7 erros conhecidos da fonte na primeira importação e 0 na segunda.

- Pastas XDG isoladas e uma Godot por vez.
- Contêiner Linux na nuvem: Intel Xeon @ 2,30 GHz, 4 núcleos visíveis e 15 GiB.
- Godot 4.3. As fases gráficas rodaram com Xvfb e Mesa.

| Bateria | Resultado |
|---|---|
| Suíte oficial | 93 processos e 60 fases: 1.169 aprovações e 1 falha. É a mesma falha de `atlas_optimization_f` (saída do lago azul, 64 pixels em 4 posições). Shader `TUDO CERTO` |
| Integridade 0.10.5 | `PASS integridade 0.10.5`: 202 processos e 152 linhas PASS |
| Regiões 0.10.6 (`--suite`) | 206/206 |
| `run_building_stream.py` | PASS: 341 verificações, 7 interrupções e 14 reaberturas |
| Salão | 1 + 98 |
| Viagem com a casa | `persist0104` 27, depois 10 + 80 + 73 |
| Travessia (natação) | 2/2 |
| Legados | 5 + 7 + 8 |

**Repetição de `atlas_optimization_f`**

- Rodou do jeito da suíte (`clean` antes), alternando as versões.
- Com o streaming (`b6393af`), falhou 5 de 5 vezes.
- Sem o streaming (`6cda5d1`, a primeira parte da 0.10.7), falhou 4 de 5 vezes.
- Foi sempre a mesma cena (`swim_wade_up 1`): 4 posições com fração vertical 1,0 e de 52 a 64 pixels diferentes.
- É a falha da pendência 8, que vem de antes do streaming. Nesta máquina ela ficou quase constante.

**Memória**

Medida com `measure_buildings.py`, em partidas geradas pela 0.10.6. Foram 5 execuções de cada; a tabela mostra a
mediana em MB decimais.

| Casas (peças) | 0.10.6 | Com streaming | Diferença |
|---|---|---|---|
| 0 (0) | 205,90 MB | 206,31 MB | 0,41 MB a mais |
| 200 (6.000) | 333,39 MB | 249,53 MB | 83,86 MB a menos |

Com 6.000 peças, nas mesmas execuções:

| Medida | 0.10.6 | Com streaming |
|---|---|---|
| Pico de memória | 354,88 MB | 272,24 MB |
| Nós | 20.139 | 1.739 |
| Objetos | 28.943 | 14.147 |
| Abertura | 1.431,8 ms | 1.043,1 ms |
| Tamanho do save | 5.940.905 bytes | 5.940.905 bytes |

**Porta com 6.001 peças**

Medida com `bp_door`, na mesma partida, 3 execuções em cada versão.

| Medida | Sem streaming (`6cda5d1`) | Com streaming |
|---|---|---|
| Toque médio | 8,54–9,13 ms | 2,14–2,23 ms |
| Atualização da navegação | 5,8–8,0 ms | 1,7–2,0 ms |
| Gravação adiada do mundo | 34–36 ms | 33–34 ms |

- A gravação adiada não mudou porque o arquivo do mundo continua global.
- Uma rajada de 4 toques continua dando 1 gravação.
- O `bp_door` passou a registrar à parte as peças da grade (`pieces`, 6.001) e as cenas montadas (`resident`, 1).

**Não testado aqui:**

- Android ou qualquer celular.
- Sessões de 30 ou 60 minutos.
- `building_city`, `building_soak` e `building_io`.
- As capturas.
