# Revisão da equipe • 0.11.0

A coordenação trabalhou com oito agentes em lotes, contando duas execuções de Periquito. Foram sete funções especializadas. O [parecer de Claude](0110_REVISAO_CLAUDE.md) foi incorporado separadamente.

| Agente | Trabalho e resultado |
|---|---|
| Felipe | Ajustou a anatomia das famílias. Sua sessão foi interrompida e a coordenação completou os retoques de 22 modelos e a segunda correção de três deles. |
| André | Comparou 90 modelos com referências e protagonista. Aprovou 48, devolveu 35 por problemas importantes e sete por detalhes menores. Aprovou mais 39 na segunda revisão e três na terceira. |
| Mariana | Passadas, recuperação, golpes, captura, controles de montaria, pose sentada e testes de toque. |
| Periquito | Auditoria dos movimentos e investigação de colisões e recuperação de vínculos. Identificou problemas de geometria e de controle após derrota. A primeira sessão foi interrompida. |
| Oficina | Painel, instalador local, cópia aceita pelo exportador, testes no navegador e proteção do original. |
| Ecologia | Saciedade, risco, descanso, crescimento e reposição. Criou ensaios de população, persistência das vagas e fazenda. |
| Revisão final independente | Examinou o código e os testes sem implementá-los. Indicou as bancadas, a pegada nas quinas, a posição antiga na gravação, a geometria dos marcos e o arredondamento da guia. |
| Periquito, etapa final | Conferiu os 90 conjuntos de arquivos, os alertas de continuidade, o cenário e trechos consecutivos. Devolveu a captura a leste do coelho adulto e depois aprovou a correção específica. |

## Modelos e animações

[Galeria de entrega com os 90 modelos](0110_PRANCHAS.md). É uma seleção gerada após a revisão. Os arquivos locais de avaliação e o filme da Godot não acompanham estas pranchas.

As pranchas mostram oito direções em repouso, deslocamento e uma ação. Os ângulos ausentes nas referências foram inferidos. A última conferência de modelos usou o gerador f79bac182a. As imagens do caribu jovem e do coiote jovem mudaram na consolidação e André voltou a examiná-las.

As correções incluem a crina ao pastar, marcações do cavalo, orelhas do potro, volume da lã, cascos, proporções e pelagem juvenis, patas, caudas, focinhos e as mãos do Ancestral. Caribu adulto e guaxinins adulto e jovem precisaram de três rodadas. Alguns detalhes da face dos esquilos e do guaxinim jovem se perdem na redução. Todos os 90 modelos tiveram ao menos uma página modificada.

O lote animado a21093bc82 mudou apoio, articulação de joelho e jarrete, passo, trote, galope, reações, antecipação dos ataques e recuperação. A exportação de 59cc22b substituiu 413 páginas, criou 66 e aposentou 17 folhas geradas. As anteriores estão preservadas na revisão de partida. O Slime original voltou ao acervo.

| Medida | Antes | Agora |
|---|---:|---:|
| Modelos | 90 | 90 |
| Combinações de modelo e movimento | 785 | 785 |
| Sequências direcionais | 6.280 | 6.280 |
| Posições de quadros | 44.544 | 44.544 |
| Imagens distintas por modelo, somadas | 38.812 | 42.415 |
| Páginas PNG | 430 | 479 |
| PNG no projeto em MB | 20,864 | 38,773 |
| Todas decodificadas em RGBA8, estimativa em MB | 774,94 | 895,06 |

A auditoria examinou 42.600 passos, 4.336 retornos de ciclo, 1.224 transições e 92.288 encaixes. Não encontrou erro impeditivo de leitura ou encaixe sem alfa próximo. A primeira inspeção mostrou nove direções congeladas do escorpião jovem e 36 gestos iguais. Após reexportar, nenhum par de movimentos ficou idêntico. Há 378 repetições consecutivas, 60 alertas de salto em 50 sequências e uma transição de ferimento para repouso da cobra tropical a sudeste. Os retornos de ciclo não dispararam alerta. As métricas de variação não distinguem por si só uma pose rápida de um defeito.

## Devorador e controle de qualidade

Na garra, a distância média entre a mão e a boca no quadro 11 caiu de 36,17 para 9,23 pixels do atlas. O maior deslocamento interno de encaixe aumentou de 34,23 para 42,05 pixels. Ao assistir ao jogo, Periquito identificou que o centro do coelho saltava 62,6 pixels de tela entre os quadros 808 e 809. A coordenação corrigiu a subida em c821009, interpolando da pose de origem até a palma sem deslocar o corpo físico do chão.

Na segunda gravação, o maior deslocamento entre quadros enquanto o coelho era erguido foi de 11,926 unidades de jogo, cerca de 23,85 pixels na tela. Dos 850 PNG, só os de número 809 a 812 mudaram. O coelho acompanha a palma no 813, chega à boca no 821 e é consumido no 829. O vídeo de 1.280 × 720 a 24 quadros por segundo tem SHA-256 `234e4f9787eb10d73129499cd2deaab0deaf54904f14b54e6c914400051d443b`.

A aprovação de Periquito se limita à captura revisada, a leste, com coelho adulto. O teste percorreu os 90 modelos no ambiente. Não houve aprovação estética individual em tempo real de todas as 6.280 sequências, nem autorização automática em `art_approved`.

## Revisão independente

| Gravidade | Achado e resposta |
|---|---|
| Alta | Uma bancada sobre o cavalo podia impedir o retorno do corpo. As duas bancadas agora verificam também registros aguardando cena. A validação considera quinas e raio juvenil. A gravação de estrutura sincroniza a posição do animal que já saiu dali. A fase bench cobre nove pontos. |
| Média | A guia ignorava os retângulos do avião e das passagens. Agora usa as formas originais em coordenadas globais. A posição do jogador ao conduzir conserva a precisão da guia. |
| Baixa | O arredondamento ao soltar podia trocar o chunk de um animal na borda. Posições vinculadas, reivindicadas e de montaria preservam a precisão. As falhas induzidas cobrem a devolução, sem ensaio dedicado ao valor 511,97. |
| Acompanhar | O mestre continua global, a primeira importação tem falha de fonte, a Oficina humana exige o original externo e a medição de Android depende de aparelho. |

A revisão estática não indicou defeito crítico de integridade no código examinado. Os resultados de execução estão em [testes](0110_TESTES.md).
