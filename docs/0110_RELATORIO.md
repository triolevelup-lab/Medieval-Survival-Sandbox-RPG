# 0.11.0 — Vida Selvagem, Monstros e Montarias

A 0.11.0 está na [branch da fauna](https://github.com/triolevelup-lab/Medieval-Survival-Sandbox-RPG/tree/codex/wildlife-ecosystem-0.11.0). O número da versão mudou e o nome do aplicativo foi preservado. **Faça uma cópia da pasta inteira da partida antes de atualizar e use um mundo separado para os primeiros testes.** A validação foi feita na Godot 4.3 em Linux. Ainda não há APK desta entrega.

[Como funciona e o que mudou](0110_FINALIZACAO.md) · [Espécies](0110_ESPECIES.md) · [90 modelos em imagens](0110_PRANCHAS.md) · [Oficina](0110_OFICINA.md) · [Ecologia](0110_EQUILIBRIO_ECOLOGICO.md) · [Arte e revisão](0110_REVISAO_AGENTES.md) · [Desempenho](0110_MEDICOES.md) · [Testes e roteiro Android](0110_TESTES.md)

## O que entrou no mundo

Há 36 espécies de animais, 36 formas juvenis e 18 monstros, incluindo o Slime verde. Os 90 modelos foram revisados e reexportados. Os 785 conjuntos de movimentos têm oito direções, 6.280 sequências e 44.544 posições de quadro. A soma das imagens distintas por modelo passou para 42.415, distribuídas em 479 páginas PNG. O jogo carrega as páginas conforme a pose. Há 54 itens de carne ou material específico, couro cru, fibra vegetal, corda, sela, rédeas e dois porretes.

O [catálogo](0110_ESPECIES.md) lista cada nome, ID, habitat principal e alternativos, presas, carne, drops, vida, dano, XP e escala. Na área das cavernas são elegíveis o Morcego, a Salamandra-Cega, o Slime Abissal, o Aracnídeo das Profundezas e o Devorador das Cavernas. A área precisa oferecer espaço livre. A lista não garante que todos apareçam em cada visita.

## Onde procurar e como jogar

Aproxime-se do capim com pontas claras nas planícies, florestas temperadas, densas ou tropicais e nos bosques colorido e de cerejeiras. Toque nele e use **COLETAR** a até 57 pixels por caminho livre. Os tufos fornecem de 1 a 2, 2 a 4 ou 4 a 6 fibras conforme o tamanho. O corte é registrado. As cinco novas receitas estão na bancada de trabalho 3 × 3, pela grade ou pelo livro. As receitas antigas mantêm o custo por célula existente.

| Produto | Desenho na grade | Total |
|---|---|---|
| Corda | FFF | 12 fibras, quatro em cada posição |
| Porrete de madeira | W / W / W | 12 madeiras, quatro por posição na vertical |
| Porrete de pedra | SS / SS | 20 pedras, cinco por posição |
| Sela | HHH / RWR | 6 couros crus, 2 cordas, 4 madeiras |
| Rédeas | HRH | 2 couros crus, 1 corda |

A barra separa linhas. F representa fibra, W madeira, S pedra, H couro cru e R corda. Cada produção rende uma unidade.

1. Equipe um porrete como arma. Use o ataque normal contra **Coelho-do-Campo, Ovelha, Cavalo, Vaca, Cervo, Cabra-Montês ou Carneiro-Selvagem**. Ao atingir o limiar de metade da vida, o porrete deixa a criatura inconsciente por 30 segundos ativos. Outras armas podem matá-la.
2. Aproxime-se e toque em **AMARRAR** com uma corda disponível. Conduza um animal por vez. A guia tem 128 pixels de comprimento no chão, quatro tiles. Ao dobrar numa quina, a distância disponível diminui. Se a corda esticar, aproxime-se ou contorne o obstáculo. A tensão não solta o animal.
3. Selecione uma árvore em pé ou uma cerca de madeira comum ou reforçada concluída, no lado do animal. Use **PRENDER AQUI** para transferir a mesma corda. É possível deixar vários animais presos em pontos diferentes. Ao **DESAMARRAR**, derrubar a árvore ou demolir a cerca, a corda volta uma vez. Sem espaço, procure nas recompensas pendentes.
4. Para o cercado, use as cercas e o portão da construção modular. Feche a passagem antes de soltar. O bloqueio vem da geometria da construção. Ao abrir, a passagem volta a ficar livre. Não há comando de pastoreio nem uma simulação distante de cercados.
5. Só o **cavalo adulto** aceita a domesticação. Espere acordar, deixe amarrado e use **ACALMAR** três vezes com cinco segundos entre elas. Solte ou desamarre. Selecione para equipar ou retirar sela e rédeas, opcionais.
6. Use **MONTAR**. A intensidade do controle escolhe passo, trote ou galope. O corpo do cavalo passa a conduzir o deslocamento. A ação bloqueia combate, coleta, trabalho, natação e viagem. **DESMONTAR** procura posições com solo livre, alcance, colisão e visão válidos. Se não houver espaço ou a gravação falhar, o vínculo de montaria continua.

## De volta à fazenda

Deixe o animal dentro do cercado e feche o portão quando a passagem estiver livre. Desmonte e transfira a guia para uma âncora antes de viajar. Ao sair da área, a posição dos animais fica guardada e as cenas distantes são liberadas. O jogo conserva a posição durante a ausência. A volta à superfície e a reabertura da partida foram verificadas com as três cavernas.

O ensaio de dez minutos de curral simulado terminou sem fugas. Houve perseguição e caça na simulação de uma hora. Com caça intensiva do jogador, a planície terminou com metade da população e sem vacas ou cavalos locais. Os ensaios não garantem equilíbrio em todas as condições.

## Limites da entrega

- Em um clone limpo, nove baterias somaram 2.646 verificações aprovadas e nenhuma falha. Um teste longo de jogo durou dez minutos reais. Há ensaios de 30 e 60 minutos simulados. Faltam sessões reais dessas durações.
- Na abertura, o consumo mediano de RAM do processo aumentou 3,695 MB em relação ao início da finalização. O tempo ficou semelhante. A gravação com 3.000 registros alterando o mestre passou de 57,300 para 6,539 ms. O custo segue crescendo com a partida.
- O painel de fauna funciona separadamente. O instalador exige o HTML oficial da Oficina 2 para gerar a cópia conjunta. Falta conferir a versão atual da ferramenta com o arquivo humano original. O gerador humano permanece externo ao jogo.
- O trabalho de validação artística inclui pranchas, inspeções em cena e análise automática. Persistem alertas de continuidade. A equipe não assistiu a cada sequência em tempo real.

[Relatório da primeira etapa preservado no histórico](https://github.com/triolevelup-lab/Medieval-Survival-Sandbox-RPG/blob/ce8bfe44157c66f3aa75cae5076c2999f305b6aa/docs/0110_RELATORIO.md) · [Revisão de Claude](0110_REVISAO_CLAUDE.md)
