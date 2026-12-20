# Fauna · trabalho em andamento

Base jogável 0.10.8 em `87aaee113e02562bf2ff704a4c7809c7dcb55299`, incluindo a versão de
`754ddd2` e o registro da Oficina 2. Desenvolvimento em `codex/wildlife-ecosystem-0.11.0`.
O pedido de 20/12 antecipa a fauna. Preservar o player01 e integrar somente à Oficina 2.

## Catálogo inicial

O arquivo `data/wildlife/species.json` reúne 36 espécies de animais e 18 monstros com os
identificadores reais de biomas, presas, escala, drops, perfis de movimento e captura.
Escala de referência pelo primeiro quadro de frente do player01 em repouso. A caixa alfa
[71,34)–[105,132) mede 34 × 98, ou 17 × 49 com escala 0,5. Quadro de 176 × 152,
offset (0, −20), pés em (88, 128). Os 15 ícones atuais medem 32 × 32.
A curva começa com 100 XP e soma 50 por nível. Os valores da fauna são experimentais.

A bancada exige conferência do consumo da grade e do livro. Há wood_fence,
wood_fence_reinforced e wood_fence_gate. O mapa recebe dados extras em WorldState.
As transações que mudam inventário e mundo devem passar por commit_action.
