# Ecologia e sessões da 0.11.0

## População local

Nos oito ensaios sem caça intensiva do jogador, todos os grupos terminaram com representantes das espécies iniciais. Com 30 mortes provocadas pelo jogador, o grupo da planície caiu de dez para cinco e **ficou sem vacas e cavalos** na última amostra. Não há garantia de repor tudo que o jogador caçar nem proteção absoluta contra extinção local.

Resultados do clone do GitHub em `c821009`. As colunas contam indivíduos vivos na área do ensaio. As chegadas usam IDs novos e não incluem nascimentos.

| Cenário | Inicial | Mínimo | Máximo | Final | Mortes e causa | Chegadas |
|---|---:|---:|---:|---:|---|---:|
| A • planície | 8 | 7 | 9 | 9 | 1, monstro da planície | 1 |
| B • floresta | 9 | 8 | 9 | 9 | 1, lobo | 1 |
| C • mata densa | 9 | 8 | 9 | 9 | 1, lobo | 1 |
| D • neve | 8 | 6 | 8 | 8 | 1, urso polar e 2, raposa ártica | 3 |
| E • caverna grande | 7 | 5 | 7 | 7 | 5, aranha | 5 |
| F • curral | 4 | 4 | 4 | 4 | 0 | 0 |
| G • Ancestral | 8 | 7 | 8 | 8 | 1, Ancestral | 1 |
| H • população natural | 13 | 13 | 13 | 13 | 0 | 0 |
| I • caça insistente | 10 | 5 | 10 | 5 | 30, jogador | 25 |

Houve um nascimento em A e cinco passagens à idade adulta, duas em A, uma em B e duas em H. São grupos pequenos. O ensaio não prova equilíbrio em todas as sementes e durações.

Foram nove processos, cada um com uma hora simulada a 10 passos de física por segundo, amostras aos 10, 30 e 60 minutos. A soma dos períodos de simulação no relógio foi 211,22 s, sem contar abertura e preparação. A bateria usa grupos controlados nos habitats, exceto H, que usa distribuição local. Mantém o herói na região de teste. Não equivale a nove horas em tempo real. O ensaio anterior levou 147,83 s. Em C não houve morte na primeira rodada e em E houve três. A contagem de verificações também varia com os eventos. A execução de confirmação dividiu a máquina com verificações de segurança. Os tempos desta seção não servem para comparar desempenho.

O arquivo `eco.json` gerado pela bateria registra as coordenadas iniciais, espécie, bioma, idades, população por espécie, eventos, causa e instante de morte, nascimentos, capturas e reposições. `active` conta corpos presentes. `records` inclui alterações persistentes e não equivale à população viva. A saída de cena não conta como morte. Não foi feito um censo global dos quatro mapas, uma contagem continuada de corpos visíveis pela câmera ou migração entre biomas para cada espécie.

## Regras e limites

- O predador avalia fome, porte, risco, campo de visão e caminho. Há um limite de perseguição de 5,5 s e descanso de 90 ou 150 s após a alimentação. A presa pode fugir ou ser impedida pela geometria. Ao comer, o predador não dá XP nem carne ao jogador.
- As famílias consideram tempo ativo, saúde, espaço e par compatível. O intervalo básico é de 900 s e a maturidade exige 1.800 s e lugar suficiente. A implementação limita a primeira geração selvagem. Não é uma simulação genética.
- Uma morte confirmada de adulto selvagem comum pode abrir uma vaga. Animais do jogador, filhotes, monstros, a criatura única e a vizinhança imediata de construções são excluídos. A espera básica é de 450 s, ou 1.200 s para predadores, com variação determinística. Sair de um chunk não adianta a contagem. A chegada deve ocorrer fora da vista e em habitat válido.
- Nascimento e reposição consultam vivos próximos e registros sem corpo. Limitam a admissão quando já há 32 corpos ativos ou pelo menos 18 vizinhos em 768 px, quatro da espécie ou três predadores, conforme o caso. Predadores também exigem presas disponíveis. Não são tetos rígidos para todo o mundo. A vizinhança da fazenda usa margem de 160 px.

## Sessões complementares

1. **Jogador parado.** Uma hora simulada a 60 Hz com `fauna_longa.gd` de Claude, 86,49 s de relógio, 26 regravações do mestre, seis registros finais de fauna e 1.446 bytes no mestre. A revisão anterior registrou 81 gravações em outra máquina. A posição parada por si só deixou de marcar o mestre como alterado. Ainda há mudanças legítimas de animais.
2. **Curral.** Dez minutos simulados a 60 Hz. Com IA, duas cordas, 44 estruturas, dez animais e um lobo externo, foram 3.300 impulsos de pressão, inclusive na diagonal. Sem escape, intrusão ou quebra do limite. O portão foi testado fechado, aberto e com o vão ocupado após reabrir. A prova inclui troca de chunks, diferentes biomas, ida e volta nas três cavernas e outro processo. O cenário é montado com os registros reais de construção. Não mede o tempo de construir cada peça à mão.
3. **Sessão integrada.** Antes do último lote de arte e do cache de serialização, 602,609 s reais e 599,28 de jogo, 121 verificações. Incluiu curral, capturas preparadas, controle de montaria, coleta, caça programada, seis transições e gravações. Foram usados deslocamentos dirigidos e reposicionamentos para alcançar as entradas. Terminou com 120 chunks montados e 111 liberados no acumulado, 173 criações e 151 saídas de criaturas, 26 regiões, 2.106 nós e zero órfãos. RSS de 259,85 na primeira amostra e 296,34 MB na última, com pico de 307,28 MB. Não demonstramos que a memória para de crescer. Reabertura e toque têm baterias próprias. Não foram executadas sessões reais de 30 ou 60 minutos nem sessão física Android.
