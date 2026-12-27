# 0.11.0 — Vida Selvagem, Monstros e Montarias

## Fechamento de 2026-12-27

O projeto identifica 0.11.0 desde bd67c39. A revisão de Claude em 1b11a11 está incorporada nesta linha. O último ajuste do jogo testado em clone limpo foi c821009. O acompanhamento atual está em [estado](ESTADO_ATUAL.md) e nos itens 20 a 30 das [pendências](PENDENCIAS.md).

- [Jogar, capturar e montar](../docs/0110_RELATORIO.md) · [Cordas, colisão e saves](../docs/0110_FINALIZACAO.md)
- [Pranchas](../docs/0110_PRANCHAS.md) · [Revisões dos agentes](../docs/0110_REVISAO_AGENTES.md) · [Oficina 2](../docs/0110_OFICINA.md)
- [Ecologia](../docs/0110_EQUILIBRIO_ECOLOGICO.md) · [Desempenho](../docs/0110_MEDICOES.md) · [Testes](../docs/0110_TESTES.md)

---

## Histórico de 20/12, antes da finalização

Os registros a seguir descrevem a etapa anterior. As indicações de trabalho futuro e os números de atlas pertencem àquela data.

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

## Situação da prévia em 20/12/2026

O jogo de referência continua na 0.10.8. Para continuar a fauna, partir da ponta de `codex/wildlife-ecosystem-0.11.0`. Não substituir o trabalho por uma cópia antiga. A aprovação da arte e do celular está em aberto. [Relatório](../docs/0110_RELATORIO.md) e [reprodução](../docs/0110_TESTES.md).

| Tarefa | Estado e referência | Arquivos | Teste | Dependência e próximo passo |
|---|---|---|---|---|
| Escala e espécies | Integrado, 1eeadb9 e 567c797 | data/wildlife/species.json, docs/0110_ESPECIES.md | Carregamento das 54 fichas, 90 modelos e itens | Revisar tamanhos e distribuição no aparelho |
| Oficina 2 | Parcial, 3568719 | tools/oficina_export/fauna/install.js, panel.js | Chromium 390 × 790 em página de teste, exportação e importação | Falta o HTML da pendência 20 para combinar e validar a parte humana |
| Arte e exportação | Integrado sem aprovação visual, 20dc2b4, 55c6f54, fb42de4, 567c797 | rig.js, export.js, proofs.js, WILDLIFE_ASSET_MANIFEST.json, assets/wildlife | Lote repetido idêntico, 14 capturas de cenas de teste | Guardar as 12 referências fora do jogo. Rever anatomia e poses |
| Artesanato, itens e combate | Integrado, 6083749 e 3432b00 | data/items, recipes, scripts/crafting, tests/wildlife_tests.gd | 38 verificações de receitas, teste de drops e XP | Avaliar custos, acessibilidade e toque |
| Entidades, população e persistência | Integrado, 30c9098, 3a6a973 e c1e618b | scripts/wildlife, world.gd, world_state.gd, save_schema.gd | 205 funcionais e migração de partidas de teste | Medir crescimento do arquivo mestre, longa duração e reposição |
| Cavalo, cordas e cercado | Jogável, c702e6a, c1e618b e 08b04ed | animal.gd, actions.gd, wildlife_journey.gd | 272 verificações em cinco processos, 48 estruturas e quatro moradores | Falta sequência humana completa para subir e descer e conferir giros diagonais |
| Recuperação | Validada no Linux, 9ae8512 e 70e5126 | wildlife_shutdown.gd | 18 SIGKILL, 44 verificações após reabrir | Validar ciclo de suspensão num aparelho |
| Compatibilidade visual | Contrato ampliado, ba6ffaf | world_tests_atlas.gd e world_tests_swim.gd | 1.173/1.173 ao final | Pendência 8 continua intermitente |
| Memória e entrega | Medida, d761d42, 55c6f54, 47d6899 | wildlife_perf.gd, docs/0110_dados e relatórios | 36 cenários/rodadas e três pares contra 0.10.8 | Investigar +43,47 MB e +396,30 ms no aparelho, pendência 21 |

A pasta de entrega da conversa contém os ZIPs e o instalador. Os conceitos e o HTML humano não fazem parte dos arquivos necessários para rodar o jogo. Não marcar a prévia como estável sem as verificações acima.

## Próxima revisão artística

A equipe usa [Felipe, André, Mariana e Periquito](ARTE_DA_FAUNA.md) desde `a7be60a`. Cada modelo tem histórico próprio, com devoluções e reavaliação em sequência. No ensaio de leitura do cavalo adulto, a referência usada foi `Conceitos/A.png` do pacote externo. A correção da faixa branca e das mechas ainda não foi iniciada. As verificações das sete regras passaram em histórico temporário. As fichas de produção continuam no estado inicial.
