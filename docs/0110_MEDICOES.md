# Custo da fauna em Linux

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
