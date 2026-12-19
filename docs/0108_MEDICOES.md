# 0.10.8 · Memória, tempos e viagens

## Condições

Linux x86_64 em nuvem, AMD EPYC 9V45, cota de duas CPUs e 8 GiB, Godot 4.3.stable.official.77dcf97d8. Usuário sem privilégios, diretórios XDG separados. As duas versões usaram os mesmos scripts e dados. O primeiro levantamento da base foi feito antes da implementação. Após uma retomada do ambiente repetimos a série inteira de referência no mesmo ambiente da candidata. A tabela usa essa repetição. A abertura mediana de referência variou de 714 para 869 ms entre ambientes. Não misturamos os dois conjuntos.

Cada medição rodou em série, sem outra bateria simultânea. Medianas de cinco processos para `route`, três para `repeat` de 50 transições cada, três para cada partida de 6.000 peças, três para o controle por toque e três para o minimapa. Valores Δ são 0.10.8 menos 0.10.7 antes do arredondamento. Separador decimal é vírgula. Volumes em MB decimais, 1 MB = 1.000.000 bytes. Os tempos são em ms. Medidas de memória não se somam.

- RSS é memória residente do processo lida de `/proc/self/status`. `VmHWM` é o máximo do processo Linux amostrado a cada 25 ms. Multiplicamos os valores de /proc por 1.024. A estática é a leitura de `OS.get_static_memory_usage`. PSS e VRAM física são N/D.
- Sem janela para rota, viagens, passeio, cidade e casas. O cenário de abertura mede de antes de `start_game` até o fim de dez quadros, sem o lançamento do executável. Memória após mais 30 quadros. As paradas de bioma usam coordenadas reproduzíveis, espera da área e mais 15 quadros. Na rota, o primeiro retorno é da gruta pequena. `build` e `unload` acumulam os contadores de chunks da rota toda.
- `request` inclui a chamada inicial, `commit` é o incremento do tempo acumulado do WorldState durante a viagem e `nav` é a última reconstrução da navegação. Nas 150 viagens por versão, mediana de 75 entradas e 75 saídas por direção. Gerações são diferenças de sequência durante a solicitação, sem contar outros intervalos de autosave.
- `far` é uma clareira distante das 200 casas. `city` é o centro da cidade após o percurso entre paredes. A estática e o RSS nesses dois grupos já estão em MB. `logical` conta registros e `views` conta cenas de peças. O passeio usa 320 passos de física com quatro direções e joystick, a cidade usa 420 passos entre paredes. Limite de 60 FPS nos dois. Os percentis usam o posto seguinte inteiro das amostras agrupadas. O limitador inclui espera no intervalo dos quadros. Passar de 16,67 ms por microssegundos pode ser variação de agendamento.
- Só o painel F3 usa renderização nesta tabela. Xvfb 1280 × 720, Compatibility, Mesa 25.0.7 llvmpipe. O contador de texturas é `RENDER_TEXTURE_MEM_USED`. Não representa toda a RAM ou uma placa física.

## Comparação

| Métrica | 0.10.7 | 0.10.8 | Δ |
|---|---:|---:|---:|
| Abertura · RSS MB | 207,761 | 208,007 | 0,246 |
| Floresta comum · RSS MB | 208,069 | 208,318 | 0,250 |
| Floresta densa · RSS MB | 211,075 | 211,317 | 0,242 |
| Neve · RSS MB | 211,333 | 211,481 | 0,147 |
| Montanha · RSS MB | 211,333 | 211,481 | 0,147 |
| Cerejeiras · RSS MB | 211,333 | 211,481 | 0,147 |
| Rio Dourado · RSS MB | 211,333 | 211,481 | 0,147 |
| Gruta pequena · RSS MB | 211,403 | 211,550 | 0,147 |
| Gruta média · RSS MB | 211,481 | 211,743 | 0,262 |
| Gruta grande · RSS MB | 211,481 | 211,743 | 0,262 |
| Primeira volta · RSS MB | 211,481 | 211,743 | 0,262 |
| RSS MB após 50 viagens | 212,079 | 212,042 | -0,037 |
| Maior RSS MB nas 150 viagens | 212,214 | 212,337 | 0,123 |
| Maior VmHWM MB das repetições | 212,410 | 212,337 | -0,074 |
| Estática MB na abertura | 150,362 | 150,396 | 0,034 |
| Estática MB na gruta pequena | 146,376 | 146,413 | 0,037 |
| Nós na abertura | 1739 | 1739 | 0 |
| Objetos na abertura | 8148 | 8148 | 0 |
| Recursos na abertura | 3249 | 3249 | 0 |
| Órfãos na abertura | 0 | 0 | 0 |
| MapSource na abertura | 4 | 4 | 0 |
| Tempo de abertura ms | 869 | 1016 | 147 |
| Entrada ms | 558,534 | 555,564 | -2,970 |
| Saída ms | 551,635 | 552,600 | 0,965 |
| request ms | 0,128 | 0,174 | 0,046 |
| commit ms | 1,476 | 1,947 | 0,472 |
| nav ms | 1,759 | 1,961 | 0,202 |
| Gerações durante 150 viagens | 150 | 150 | 0 |
| terrain_at × 50 mil ms | 43,362 | 57,190 | 13,828 |
| biome_at × 50 mil ms | 42,846 | 47,526 | 4,680 |
| density_at × 50 mil ms | 33,604 | 42,762 | 9,158 |
| Chunks da rota, build ms | 561,448 | 668,387 | 106,939 |
| Chunks da rota, unload ms | 23,764 | 28,822 | 5,058 |
| far · rss | 251,519 | 251,687 | 0,168 |
| far · static | 179,661 | 179,695 | 0,035 |
| far · logical | 6000 | 6000 | 0 |
| far · views | 0 | 0 | 0 |
| far · nodes | 1739 | 1739 | 0 |
| far · objects | 14147 | 14147 | 0 |
| far · orphans | 0 | 0 | 0 |
| city · rss | 287,875 | 287,822 | -0,053 |
| city · static | 210,521 | 210,556 | 0,035 |
| city · logical | 6000 | 6000 | 0 |
| city · views | 2067 | 2067 | 0 |
| city · nodes | 8696 | 8696 | 0 |
| city · objects | 22154 | 22154 | 0 |
| city · orphans | 0 | 0 | 0 |
| Passeio · média ms | 16,663 | 16,669 | 0,005 |
| Passeio · mediana ms | 16,660 | 16,663 | 0,003 |
| Passeio · P95 ms | 17,001 | 16,978 | -0,023 |
| Passeio · P99 ms | 19,279 | 19,185 | -0,094 |
| Passeio · máximo ms | 29,539 | 43,527 | 13,988 |
| Passeio · quadros | 957 | 957 | 0 |
| Passeio · >16,67 ms | 430 | 441 | 11 |
| Passeio · >33,33 ms | 0 | 1 | 1 |
| Cidade · média ms | 16,640 | 16,651 | 0,011 |
| Cidade · mediana ms | 16,665 | 16,669 | 0,004 |
| Cidade · P95 ms | 17,285 | 17,273 | -0,012 |
| Cidade · P99 ms | 21,943 | 20,684 | -1,259 |
| Cidade · máximo ms | 42,872 | 33,640 | -9,232 |
| Cidade · quadros | 1257 | 1257 | 0 |
| Cidade · >16,67 ms | 605 | 623 | 18 |
| Cidade · >33,33 ms | 3 | 1 | -2 |
| Antes do F3 · RSS MB | 358,093 | 358,412 | 0,319 |
| Antes do F3 · texturas MB | 92,477 | 92,477 | 0 |
| F3 ativo · RSS MB | 367,018 | 367,337 | 0,319 |
| F3 ativo · texturas MB | 97,982 | 97,982 | 0 |
| Fechado · RSS MB | 367,108 | 367,391 | 0,283 |
| Fechado · texturas MB | 97,982 | 92,740 | -5,243 |
| Segundo fechamento · RSS MB | 367,108 | 372,457 | 5,349 |
| Segundo fechamento · texturas MB | 97,982 | 92,740 | -5,243 |

## Dentro das 150 transições por versão

Mediana, P95, P99 e máximo da viagem completa na base foram 554,936 / 569,524 / 572,022 / 572,109 ms. Na candidata, 554,452 / 569,858 / 576,162 / 578,081 ms. O maior tempo aumentou 5,972 ms. A mediana variou menos de meio milissegundo. Cada solicitação resultou em uma geração em ambas as séries. Aumento de 0,472 ms na mediana de confirmação, sem alteração no código de armazenamento.

| Instrumentação adicional na 0.10.8, ms | Mediana | P95 | P99 | Máximo |
|---|---:|---:|---:|---:|
| Validação antes da transição | 0,097 | 0,262 | 0,411 | 0,610 |
| Escurecimento observado | 248,188 | 255,119 | 255,577 | 256,518 |
| Troca de fonte e descarga de chunks | 3,541 | 7,150 | 11,367 | 13,415 |
| Montagem inicial de chunks | 17,744 | 42,895 | 50,632 | 60,536 |
| Navegação | 1,961 | 3,502 | 4,543 | 5,066 |
| Retorno da imagem | 271,668 | 293,041 | 300,143 | 312,634 |

As fases internas acima, exceto navegação, são N/D isoladamente na 0.10.7. Elas não devem ser somadas como se os percentis viessem da mesma viagem. Não mudamos a duração configurada dos fades. O controle retorna antes do clareamento final, como antes. A hora exata desse retorno não foi instrumentada separadamente. Não há leitura, preparação ou descarte das imagens lógicas no trajeto. Os quatro MapSource são preparados uma vez e liberados com a cena. Contadores de acerto e falta de cache de mapas não se aplicam.

Nas repetições, o RSS mediano na solicitação, na primeira amostra após a troca e após estabilizar arredonda para 212,07 MB na referência e 212,04 MB na entrega nas quatro direções de destino. O maior RSS observado em frames foi 212,214 e 212,337 MB respectivamente. Picos dentro de chamadas síncronas podem escapar do monitor por quadro. O VmHWM da série inclui também a abertura. Não há indício de outra cópia do mundo a cada transição.

## Sessão longa com casas distantes

Godot sem janela, 29 ciclos completos e 619,865 segundos de trajeto, alternando as três cavernas e esperando dez segundos a cada parada. As 58 viagens geraram 58 confirmações dentro das requisições. A sequência foi de 2 a 74 contando também gravações fora dessas janelas. O tempo mediano de confirmação na viagem foi 26,521 ms, máximo 76,088 ms. Os 6.000 registros ainda tornam o salvamento caro.

O RSS abriu em 250,728 MB, alcançou 264,569 MB e terminou em 240,857 MB. A queda final não permite atribuir uma economia ao código. A memória estática variou de 179,744 a 186,259 MB. As paradas tiveram 785 a 2.050 nós, 12.986 a 14.546 objetos, 3.249 recursos, zero órfãos, 4 a 26 regiões, quatro fontes, os 6.000 registros e nenhuma peça distante montada. O percurso termina numa entrada de caverna diferente do ponto de abertura. É um ensaio de viagens, não uma caminhada contínua nem garantia de estabilidade ilimitada. Não foram executadas sessões de 30 ou 60 minutos.

## Efeito do minimapa

O contador de texturas passou de 97.982.414 para 92.739.539 bytes após fechar o painel. A diferença é **5,243 MB**. O valor continua 0,262 MB acima do observado antes de abrir o diagnóstico. A textura de terreno é recriada integralmente, o painel não altera os arquivos e as referências fracas expiram. Isso não se traduz em redução do RSS nesta máquina.

Como a segunda abertura piorou o RSS, repetimos com 20 aberturas e fechamentos em três processos gráficos novos de cada versão. Após o primeiro fechamento as medianas foram 367,219 e 367,141 MB. Após o segundo, 367,239 e 372,437 MB. Após o vigésimo, 367,342 e 372,453 MB. **O RSS ficou 5,112 MB maior na entrega ao final dessa sequência.** Entre o segundo e o último fechamento a mediana da entrega aumentou apenas 0,016 MB. As 60 observações de fechamento da entrega indicaram textura ausente e o mesmo contador de 92.739.539 bytes. Na base a referência persistiu nas 60.

Mantivemos a liberação da referência que ficava presa enquanto o painel estava invisível, inclusive durante viagens. A recriação tem custo ao usar repetidamente essa ferramenta opcional. O padrão é compatível com reaproveitamento de alocações, mas o ensaio não atribui o RSS ao driver ou ao alocador específico. Não é uma redução comprovada de RAM do processo ou de VRAM física. A partida sem diagnóstico não instancia essa textura.

## Verificação da diferença de tempo

A abertura ficou mais lenta nas cinco rodadas em bloco. Os valores individuais foram 1000, 845, 869, 792, 1077 ms na base e 987, 885, 1016, 1087, 1055 ms na entrega. Na entrega, a preparação dos quatro mapas incluindo validação nesses mesmos processos levou entre 0,602 e 0,857 ms. O medidor envolve bem mais do que essa função. Ele também observa inicialização da cena, carregamento de recursos, montagem inicial e dez quadros.

Como até funções de tile cujo corpo permaneceu idêntico tinham piorado, repetimos em quatro pares, trocando a ordem a cada par. Todos completaram as 20 verificações da rota. Medianas em ms, separadas do primeiro ensaio.

| Etapa | Base | Entrega |
|---|---:|---:|
| Abertura | 888,0 | 957,5 |
| Montagem de chunks na rota | 624,677 | 586,452 |
| 50 mil consultas de terreno | 47,450 | 40,504 |
| 50 mil consultas de bioma | 45,512 | 43,177 |
| 50 mil consultas de densidade | 34,483 | 33,145 |

A diferença de abertura diminuiu, mas não desapareceu nas medianas. Em três dos quatro pares a candidata demorou mais. A direção das diferenças de consulta e montagem se inverteu entre as séries. As somas de controle coincidiram. A variação do ambiente e o número de amostras impedem atribuir os 69,5 ms ao validador. Acompanhar a abertura em hardware estável.

O passeio curto com mudanças rápidas de direção ficou em um único chunk, sem trabalho novo de montagem. O quadro de 43,527 ms ocorreu nesse ensaio, sem troca de mapa. O P99 do passeio variou menos de 0,1 ms. A cidade cruza a fronteira e testa colisão. Os picos de uma etapa do streaming de construções, incluindo a chegada antes da janela de quadros, atingiram 235,708 ms e 241,658 ms respectivamente. O orçamento normal de chunks não limita toda a operação síncrona da chegada. A pendência 17 continua relevante. A travessia aquática por joystick é uma prova funcional separada.

Na sessão longa, o RSS mediano por blocos de dez viagens, com oito no último, foi 264,569 / 259,031 / 258,957 / 258,716 / 254,149 / 246,505 MB. Não há crescimento progressivo nessas leituras. A liberação de páginas pelo sistema e os locais de parada influenciam os números.
