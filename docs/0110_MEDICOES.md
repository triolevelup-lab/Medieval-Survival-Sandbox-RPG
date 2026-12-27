# Medições da 0.11.0 — Vida Selvagem, Monstros e Montarias

Três execuções por versão e cenário, processos novos. Linux x86_64, AMD EPYC 9V45, cota de duas CPUs, Godot 4.3.stable.official.77dcf97d8, sem janela, `--fixed-fps 60`. Cada valor é a mediana das três medidas, salvo indicação contrária. 1 MB representa 1.000.000 de bytes. RSS é o espaço residente do processo segundo /proc/self/status. O pico é VmHWM. A memória estática da Godot inclui alocações já refletidas no RSS. Não some as colunas. PSS, GPU, APK e aparelho físico ficaram sem medição.

## Abertura de partida nova

Três pares em ordem anterior/atual, atual/anterior e anterior/atual. O ensaio `bp_measure` manteve o mesmo código nos dois lados. As amostras de abertura em ms foram 647,965, 833,381 e 645,566 na base e 647,428, 719,023 e 642,888 na entrega.

| Métrica | ce8bfe4 | 0.11.0 | Diferença |
|---|---:|---:|---:|
| RSS (MB) | 251,138 | 254,833 | +3,695 |
| Estática (MB) | 210,294 | 210,926 | +0,632 |
| Tempo (ms) | 647,965 | 647,428 | −0,537 |
| Nós | 1.815 | 1.815 | 0 |
| Objetos | 8.652 | 8.675 | +23 |

A variação entre rodadas é maior que a diferença das medianas de tempo. A abertura custou mais RAM. As comparações antigas contra a 0.10.8 usam outra base e outra sessão.

## Depois de estabilizar

Foram 54 processos de medição por lado. O mesmo `wildlife_perf.gd` ampliado rodou contra a base e o jogo corrigido, primeiro um conjunto e depois o outro, em série. Medimos 240 quadros após a preparação, seguidos por cinco confirmações. A coleta de memória ocorre após essas gravações. Por isso a linha Início tem outra janela de observação. A seta indica a mudança da base para a entrega. As diferenças foram calculadas antes do arredondamento.

O caso de 100 força o número de corpos. O combate inicia cinco duplas e mede também o tempo após os ataques. A floresta usa a célula 323,651 e a caverna usa o spawn da grande. O caso de casas possui 200 casas distantes de 30 peças. Os vínculos usam 20 pontos sintéticos para isolar custo. Há uma prova separada com curral, árvore e cerca reais. O custo de IA é o tempo das decisões, com a navegação dentro dele. O laço sem janela roda sem esperar a exibição e não estima os FPS de um telefone.

| Cenário selecionado | Corpos finais | RSS antes (MB) | RSS depois (MB) | Δ MB | Pico MB | Estática MB | Nós |
|---|---:|---:|---:|---:|---|---|---|
| Início | 13 | 258,46 | 258,25 | −0,21 | 258,46 → 262,20 | 210,54 → 214,32 | 1.815 → 1.815 |
| 100 | 100 | 282,01 | 282,82 | +0,81 | 282,01 → 282,82 | 229,85 → 240,06 | 1.991 → 1.991 |
| 6.000 distantes | 0 | 245,44 | 257,68 | +12,25 | 258,10 → 257,68 | 181,59 → 192,95 | 1.789 → 1.789 |
| Floresta densa | 20 | 271,49 | 284,66 | +13,18 | 271,49 → 284,66 | 222,92 → 223,57 | 2.311 → 2.311 |
| Caverna grande | 14 | 237,14 | 240,50 | +3,36 | 251,65 → 255,24 | 175,75 → 176,39 | 939 → 939 |
| 20 vínculos | 20 | 235,01 | 236,86 | +1,86 | 251,79 → 254,91 | 170,14 → 175,02 | 1.829 → 1.829 |
| Galope | 1 | 236,71 | 237,69 | +0,98 | 251,84 → 255,01 | 169,76 → 174,59 | 1.791 → 1.791 |
| 6.000 peças | 13 | 301,67 | 302,75 | +1,08 | 301,67 → 302,75 | 244,51 → 243,54 | 1.815 → 1.815 |

## Custo de quadro em ms

| Cenário | Média | Mediana | P95 | P99 | Máximo | IA | Maior montagem de chunk |
|---|---|---|---|---|---|---|---|
| Início | 0,314 → 0,359 | 0,263 → 0,270 | 0,877 → 0,415 | 1,617 → 3,393 | 1,910 → 5,069 | 0,015 → 0,013 | 3,100 → 2,878 |
| Floresta densa | 0,467 → 0,492 | 0,303 → 0,347 | 1,598 → 1,616 | 2,323 → 3,160 | 4,971 → 3,992 | 0,022 → 0,020 | 6,113 → 3,224 |
| 100 | 1,888 → 2,112 | 1,840 → 1,989 | 2,579 → 3,175 | 3,349 → 4,578 | 4,004 → 5,555 | 0,832 → 0,660 | 3,009 → 4,308 |
| 20 vínculos | 0,109 → 0,538 | 0,093 → 0,477 | 0,205 → 0,782 | 0,233 → 1,739 | 0,343 → 1,817 | 0,009 → 0,029 | 3,103 → 2,976 |
| Galope | 0,077 → 0,087 | 0,071 → 0,063 | 0,114 → 0,128 | 0,134 → 0,260 | 0,176 → 1,353 | 0,002 → 0,001 | N/D |

N/D indica que não foi possível conferir novamente o pico de montagem durante o galope.

## Gravações com alteração em cada amostra

A antiga mediana `save_ms` pode incluir quatro confirmações de personagem com o mestre limpo. Conservamos esse dado bruto. Para medir a fauna, agora movemos um registro antes de cada gravação. Também usamos o [controle de Claude](0110_revisao_claude/fauna_mestre.gd), nove alternâncias por tamanho em um processo.

| Registros | Mestre antes, ms | Mestre depois, ms | Diferença |
|---|---:|---:|---:|
| 3.000 | 57,300 | 6,539 | −50,761 |
| 10.000 | 200,738 | 21,764 | −178,974 |

O arquivo continua inteiro. Com 10 mil registros ainda passamos de um quadro a 60 Hz. O custo de manter os bytes validados em cache aparece mais claramente em 6 mil registros, com mais 11,36 MB estáticos e nenhum corpo distante.

## Custos observados e limites

- A guia consumiu em média 0,209 ms por quadro para as 20 ovelhas juntas, mediana das rodadas, somando os tempos de restrição e atualização da rota. Antes não havia instrumentação equivalente da guia. No curral, dois vínculos reais somaram 8,177 segundos de processamento acumulado até o fim dos 36 mil passos, incluindo a preparação, cerca de 0,227 ms por passo para o par.
- Houve regressões de RSS na floresta densa e de P99 no início e com muitos corpos. O maior pico das 54 execuções atuais foi 302,924 MB. Nenhum nó órfão nas 54 amostras. Não atribuímos toda a diferença de RSS às texturas.
- No início estabilizado, o cache registrou medianas de 14 acertos e 54 chamadas de carregamento, com 52,286 ms acumulados nessas chamadas. `load` também consulta o cache do motor. Não são necessariamente 54 leituras de disco. O cache compartilhado da fauna mantém até 6 MB de páginas estimadas em RGBA8 e descarta por uso recente. As poses ativas podem manter referências adicionais.
- A sessão integrada de dez minutos em tempo real chegou a 307,278 MB antes da última reexportação. Não comparar diretamente com os processos curtos acima. [Ecologia e sessões](0110_EQUILIBRIO_ECOLOGICO.md).

Os [comandos de reprodução](0110_TESTES.md) geram as amostras. A desconexão do terminal durante a documentação impediu anexar à branch todos os JSON e capturas da execução. Os números aqui foram transcritos dos resultados conferidos. Os arquivos da fase histórica abaixo correspondem à primeira entrega.

---

## Registro histórico da primeira entrega

## Partida nova nas duas versões

Três pares na mesma máquina, sem janela. Ordem base/fauna, fauna/base, base/fauna. Base 754ddd2, mesmo jogo da 87aaee1, e fauna em 567c797. Cada processo usou uma pasta XDG nova. A fase bp_measure sem casas usa o mesmo marco de abertura nas duas versões. [Amostras](0110_dados/pairs.json). As diferenças são entre medianas, calculadas antes do arredondamento.

| Métrica | 0.10.8 | Prévia da fauna | Diferença |
|---|---:|---:|---:|
| RAM residente (MB) | 207,770 | 251,240 | 43,471 |
| Estática Godot (MB) | 150,282 | 210,294 | 60,011 |
| Abertura (ms) | 783,158 | 1179,459 | 396,301 |
| Nós | 1.739 | 1.815 | 76 |
| Objetos | 8.147 | 8.652 | 505 |
| Gravação média (ms) | 0,653 | 0,919 | 0,265 |

A fauna aumenta o custo de entrada. Os três pares tiveram maior RSS e maior tempo de abertura com ela. Não dá para atribuir toda a diferença aos animais individuais. Inclui capim, recursos de interface, camadas de armas, catálogo e criação das entidades iniciais. O primeiro acesso aos atlas e a procura de uma área livre pelo gigante ocorrem na preparação do mundo. Ainda falta isolar os tempos de cada componente em telefone.

## Quantidade de criaturas e distância

AMD EPYC 9V45, contêiner Linux x86_64 limitado a dois núcleos e 8 GiB, Godot 4.3.stable.official.77dcf97d8. Três processos por linha, código c1e618b, sem janela, passo de 60 Hz simulado. Dados de [36 execuções](0110_dados/metrics.json). As colunas são medianas entre execuções. RSS vem de VmRSS, pico de VmHWM e estática de OS.get_static_memory_usage. MB decimais, com conversão dos KiB do Linux por 1024/1.000.000. Não somar as colunas. A estimativa RGBA corresponde a largura × altura × 4 das páginas únicas referidas pelos animais naquele instante. Não mede VRAM, PSS nem os buffers internos do driver.

| Cenário | Corpos | RSS MB | Pico MB | Estática MB | RGBA MB | Nós | Objetos | Save ms |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Início natural | 13 | 257,978 | 257,978 | 210,446 | 27,918 | 1815 | 8653 | 0,707 |
| Sem corpos | 0 | 234,074 | 251,711 | 163,272 | 0,000 | 1789 | 8579 | 0,703 |
| 10 próximos | 10 | 254,837 | 254,837 | 206,982 | 24,765 | 1809 | 8643 | 0,608 |
| 25 próximos | 25 | 266,531 | 266,531 | 224,068 | 35,532 | 1840 | 8701 | 0,533 |
| 50 próximos | 50 | 272,744 | 272,744 | 228,815 | 37,867 | 1891 | 8779 | 0,956 |
| 100 próximos | 100 | 282,051 | 282,051 | 229,757 | 37,867 | 1991 | 8929 | 0,706 |
| 500 distantes | 0 | 234,750 | 251,892 | 164,786 | 0,000 | 1789 | 8579 | 0,863 |
| 3.000 distantes | 0 | 240,509 | 251,752 | 172,385 | 0,000 | 1789 | 8579 | 0,587 |
| 20 ovelhas | 20 | 235,094 | 251,884 | 167,896 | 2,307 | 1829 | 8642 | 0,643 |
| 20 vínculos | 20 | 235,135 | 252,015 | 170,053 | 4,198 | 1829 | 8644 | 0,627 |
| Galope | 1 | 236,622 | 252,047 | 169,673 | 3,857 | 1791 | 8587 | 0,686 |
| 6.000 peças longe | 13 | 301,732 | 301,732 | 244,419 | 27,918 | 1815 | 14653 | 0,943 |

## Tempo de relógio por quadro, em ms

| Cenário | Média | Mediana | P95 | P99 | Máximo | IA | Navegação |
|---|---:|---:|---:|---:|---:|---:|---:|
| Início natural | 0,458 | 0,299 | 1,707 | 3,701 | 4,080 | 0,021 | 0,000 |
| Sem corpos | 0,038 | 0,034 | 0,050 | 0,084 | 0,135 | 0,000 | 0,000 |
| 10 próximos | 0,189 | 0,118 | 0,290 | 1,733 | 4,391 | 0,024 | 0,000 |
| 25 próximos | 0,535 | 0,307 | 1,878 | 3,417 | 8,014 | 0,104 | 0,000 |
| 50 próximos | 1,140 | 0,901 | 2,518 | 3,894 | 4,931 | 0,349 | 0,001 |
| 100 próximos | 2,402 | 2,278 | 3,915 | 4,916 | 5,776 | 1,007 | 0,001 |
| 500 distantes | 0,039 | 0,034 | 0,060 | 0,162 | 0,179 | 0,000 | 0,000 |
| 3.000 distantes | 0,037 | 0,034 | 0,048 | 0,082 | 0,210 | 0,000 | 0,000 |
| 20 ovelhas | 0,420 | 0,358 | 0,782 | 1,714 | 2,246 | 0,086 | 0,000 |
| 20 vínculos | 0,135 | 0,107 | 0,272 | 0,353 | 0,547 | 0,011 | 0,000 |
| Galope | 0,092 | 0,079 | 0,165 | 0,251 | 0,305 | 0,002 | 0,000 |
| 6.000 peças longe | 0,402 | 0,241 | 1,570 | 3,360 | 3,760 | 0,016 | 0,000 |

Abertura natural de 917,794 ms pelo segundo roteiro, que inclui 20 quadros após entrar. O cenário de 6.000 peças abre uma partida já construída com bp_setup, em 1366,166 ms. Nos outros ensaios a população sintética só é instalada depois de abrir. Zero órfãos nas 36 amostras finais. Maior quadro individual de 16,883 ms. P95 e P99 usam as posições 228 e 238 de 240 intervalos ordenados após 24 quadros de aquecimento. A coluna máximo mostra a mediana dos três máximos. Os tempos medem o processo sem espera e sem desenhar a cena. Não representam FPS reais no celular.

IA mede decisões por quadro com orçamento flexível de 1,4 ms. Navegação é só o trecho cronometrado da direção de rota e já participa da decisão. Movimento e física têm outros custos. Valores 0,000 podem ficar abaixo do arredondamento. Save é a mediana de cinco confirmações consecutivas após preparar o estado. O primeiro save sujo pode custar mais. Testar também com várias construções mudando.

O ensaio sem corpos ainda mantém capim e iniciou a fauna antes da descarga. Os grupos mistos usam dez espécies. As ovelhas têm vinte vínculos simulados com pontos de árvore no ensaio de cordas. A diferença para o rebanho livre inclui mudanças de comportamento, sem custo gráfico da linha. Galope aplica o comando do jogador e pode encontrar obstáculos. Os registros distantes são sintéticos. Não simulam 3.000 cérebros. Nenhum destes ensaios curtos demonstra equilíbrio populacional prolongado.

## Mudança das folhas durante o desenvolvimento

[Antes](0110_dados/before.json), d761d42, três processos de início natural. Depois, c1e618b com empacotamento de 55c6f54. Em ambos, 13 criaturas. RSS mediano de 297,374 para 257,978 MB, redução de 39,395 MB **entre duas prévias com fauna**. A estimativa das páginas em uso passou de 66,658 a 27,918 MB. Aumentar a quantidade de páginas menores permite carregar menos pixels por animação, mantendo a resolução. A primeira série coincidiu com outros testes, portanto não isola ganhos de CPU. A comparação com o jogo anterior está na primeira tabela.
