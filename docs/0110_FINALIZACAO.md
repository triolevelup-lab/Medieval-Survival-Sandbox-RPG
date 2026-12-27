# 0.11.0 — Vida Selvagem, Monstros e Montarias

A versão do jogo passou para **0.11.0**. É possível jogar com a fauna, construir um cercado e viajar entre os mapas com os animais deixados na propriedade. Os testes foram feitos em Linux. Permanecem duas validações externas importantes, a integração com o original humano da Oficina 2 e o uso em aparelho Android. Guarde uma cópia da pasta inteira da partida e use um mundo de teste separado.

[Guia de jogo](0110_RELATORIO.md) · [Catálogo](0110_ESPECIES.md) · [Medições](0110_MEDICOES.md) · [Testes](0110_TESTES.md) · [Revisões](0110_REVISAO_AGENTES.md) · [Oficina](0110_OFICINA.md) · [Ecologia](0110_EQUILIBRIO_ECOLOGICO.md)

## Origem e recuperação

O trabalho parte da ponta da fauna `ce8bfe44157c66f3aa75cae5076c2999f305b6aa`. É possível [baixar essa revisão](https://github.com/triolevelup-lab/Medieval-Survival-Sandbox-RPG/archive/ce8bfe44157c66f3aa75cae5076c2999f305b6aa.zip) sem recuar a branch. A integração `b154443` preserva a revisão de Claude em `1b11a1106f02b6a2343c6bd28aa6d9ead5595fe8` e os dois diários. A branch de Claude e a main ficaram intactas. O nome histórico do aplicativo, a geografia, os atlas humanos e os recursos da natação foram mantidos. A versão foi identificada em `bd67c3959549c0ffe90c49d916123a8b9aa7974b` após a validação das ações críticas. O [último ajuste jogável validado](https://github.com/triolevelup-lab/Medieval-Survival-Sandbox-RPG/commit/c8210093ca4a413eac5f78d11824f67e5795b635) trata da captura do Ancestral. A entrega fica em [codex/wildlife-ecosystem-0.11.0](https://github.com/triolevelup-lab/Medieval-Survival-Sandbox-RPG/tree/codex/wildlife-ecosystem-0.11.0).

## Cordas e movimento

`scripts/wildlife/tether.gd` mede o caminho no chão entre a âncora e o corpo, mais a projeção externa de uma coleira estável (45% do raio). O desenho sobe até o encaixe animado da criatura. Na outra ponta há uma aproximação da mão do personagem ou uma altura fixa no tronco ou mourão. Assim, balançar a cabeça não empurra o animal. O traço usa fibras claras e escuras e a curvatura responde à folga. O limite vale no chão. A altura desenhada e a curva não entram na medição.

A cada passo, os extremos e as quinas livres formam um pequeno grafo de visibilidade. O caminho curto contorna volumes do terreno, construções, recursos, partes sólidas dos marcos e bocas de cavernas. O cálculo usa até seis dobras e uma busca local limitada. A ligação volta a ser direta quando desobstruída. A projeção remove o excesso radial e admite tangente e retorno. Sem solução, o personagem ou o animal para. O caminho é recalculado, sem guardar voltas permanentes ao redor de um poste. Uma porta que elimine toda rota pode ocultar o traço até a desobstrução. A ordem de desenho acompanha o nó do animal, sem oclusão por membro.

O teste em terreno aberto fez o cavalo chegar ao limite, mudar de direção e voltar. Também tentou puxá-lo pelo jogador. O pico foi **128,000565 px** para um limite de 128 e tolerância de 0,001. A primeira asserção de parada ainda pedia uma componente lateral depois da curva e registrou uma falha. Corrigimos o vetor do teste para puxar radialmente, mantendo o ensaio tangencial e a tolerância. Foram zero violações na repetição.

Uma ponta móvel por jogador e várias fixas por mundo. O registro é identificado pelo mapa e pelo ID do animal. `tie`, `anchor`, `ax/ay`, `post_x/post_y` e a direção do pescoço registram o vínculo. O ponto fica do lado selecionado. Árvores esgotadas, portões e peças incompletas são recusados. O corte parcial mantém a corda. Descarregar o nó de uma âncora não significa derrubá-la. Na condução, o jogador também usa movimento com colisão. A IA local reavalia rotas, velocidade e distância. Não há simulação de massa ou de tração que arraste o personagem.

## Colisão, passagem e montaria

Valores numéricos de máscaras da Godot em decimal.

| Participante | Camada | Máscara de movimento | Função |
|---|---:|---:|---|
| Personagem a pé | 2 | 5 | Cenário e inimigo tradicional |
| Jogador montado | 0 | 0 | O corpo físico do cavalo assume o deslocamento |
| Slime dos marcadores | 4 | 15 | Regras históricas, com área de percepção separada 0/2 |
| Criatura terrestre | 16 | 25 | Sólidos, água impeditiva e demais criaturas |
| Criatura voadora | 16 | 17 | Sólidos e criaturas, sem colisão com a camada de água |
| Paredes, cercas e folhas fechadas, troncos, pedras e chão sólido | 1 | 0 | Obstáculo estático |
| Água bloqueadora para a fauna | 8 | 0 | Complementada pela consulta de profundidade |
| Presa erguida | 0 | — | Suspende movimento e recupera o corpo no cancelamento |

Toque, percepção e impacto usam consultas de posição, alvo, alcance, tempo e visibilidade. A seleção não adiciona corpo sólido. O animal usa `move_and_collide`, até 32 subpassos de 4 px, margem física de 0,04 px e teste do caminho contra o índice lógico das estruturas. A borda de um chunk incompleto bloqueia o avanço. O caminho distante fica congelado. A verificação local de terreno continua conservadora para aves perto de estruturas.

O fechamento do portão e a construção consideram a pegada também antes da chegada do corpo. A revisão independente encontrou uma exceção nas duas bancadas. Ambas passaram a verificar a mesma ocupação, inclusive nas quinas, com tamanho juvenil. Ao confirmar mudanças estruturais são lembradas as posições atuais. Um registro antigo realmente dentro de um obstáculo fica reservado para nova tentativa. Se o obstáculo for permanente, esse animal pode permanecer indisponível. Não há realocação aleatória.

A prioridade passa de **AMARRAR** a **ACALMAR**, **DESAMARRAR**, **MONTAR** e **DESMONTAR** conforme o estado. Sela e rédeas são opcionais. O cavaleiro usa a camada do tronco equipada, pernas sentadas em sprites, arreios orientados e transição de subida e descida. As vistas do tronco usam as quatro orientações humanas disponíveis sobre as oito do cavalo. O joystick controla passo, trote e galope. Sem lugar livre ao lado, a desmontagem é recusada. Não se viaja montado nem conduzindo.

## Segurança da partida

- Permanecem personagem 2, mundo 4, região 1 e índice 1. `wildlife_v1` fica dentro de cada mapa no mestre. Campos opcionais mantêm a leitura da primeira entrega. Não há arquivo de animais gravado à parte.
- Captura, equipamento, soltura, caça, carne e XP usam a geração da partida. A transferência não gasta outra corda. O último golpe na árvore e a demolição incluem a devolução na transação da remoção. Se faltar espaço, a corda aguarda nas recompensas pendentes. O erro restaura o registro, o estado em cena e a bolsa.
- Ao morrer com uma guia, uma falha transitória mantém o débito até ser possível devolver uma vez, inclusive com o animal descarregado. Controlar dois animais, ou controlar no mapa errado, invalida a confirmação. Os extremos da guia são sincronizados sem arredondamento a meio pixel. Desmontar à força na derrota não transporta o cavalo ao renascimento.
- O cache UTF-8 reaproveita apenas entradas validadas e invalida a entrada alterada. A unicidade do controle é verificada mesmo nos acertos. A montagem e a gravação integral do mestre ainda crescem com a quantidade de registros. Não houve regionalização da fauna.
- Um ensaio iniciou no código da revisão de partida e reabriu em dois processos com as mudanças. A primeira fase passou em 82 verificações, as duas seguintes em 14 e 6. Há ensaios separados para o curral, árvores, montaria, filhotes e o Ancestral. Não combinamos todos os estados possíveis num único save histórico. Encerrar um processo deliberadamente testa pontos específicos da publicação de gerações, sem simular falhas físicas do armazenamento.
