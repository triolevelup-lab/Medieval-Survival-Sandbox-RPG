# Estado atual do jogo

Atualizado por Codex em 2026-12-31. O histórico completo está no [diário](DIARIO.md). A [foto anterior](https://github.com/triolevelup-lab/Medieval-Survival-Sandbox-RPG/blob/c8210093ca4a413eac5f78d11824f67e5795b635/equipe/ESTADO_ATUAL.md) conserva os detalhes das entregas passadas.

## Onde continuar

Continuar em [codex/mundos-de-semente](https://github.com/triolevelup-lab/Medieval-Survival-Sandbox-RPG/tree/codex/mundos-de-semente), com o histórico da equipe incluído. Após a entrega a93aad4, o comparador e as últimas correções do jogo ficaram em 5817f7a e a demonstração em 3a9d011. A numeração permanece 0.11.0. A main e as branches de recuperação ficaram preservadas.

Ler [Véspera](../docs/BRUMA.md), [materiais e magias](../docs/BRUMA_MATERIAIS.md) e as pendências 31 a 34. As partidas por semente têm oficina, armas e defesa nas mãos, 48 combinações de peça e material, 32 magias e 416 nós arcanos. O protocolo LAN agora é VSP2. Testes nesta etapa em Linux, 34.290 verificações dos mundos por semente no clone local limpo e 1.173 no conjunto histórico, sem falhas. Não há APK desta rodada.

Preservar o player01, botões originais, quadros, avião e fluxos de criação. A Oficina 2 continua sendo a ferramenta humana oficial. A oficina de viagem é o menu de fabricação dos mundos por semente. A cena clássica usa a partida histórica e as sementes têm arquivos próprios.

## Histórico da versão original

**0.11.0 — Vida Selvagem, Monstros e Montarias** está publicada em [codex/wildlife-ecosystem-0.11.0](https://github.com/triolevelup-lab/Medieval-Survival-Sandbox-RPG/tree/codex/wildlife-ecosystem-0.11.0). Essa referência já inclui a revisão de Claude de 1b11a11. A entrega partiu de ce8bfe4. O commit b154443 reuniu os dois históricos. A versão do projeto foi atualizada em bd67c39 e o último ajuste do jogo testado no clone limpo está em c821009. Os commits seguintes tratam das evidências, do roteiro de capturas, do instalador externo e da documentação.

A branch compartilhada de referência `claude/exciting-gates-7vdupq` continua em 1b11a11, com a 0.10.8 e o parecer sobre a primeira etapa. A integração de volta continua registrada no item 29. Não abrir uma linha de trabalho sem a fauna para continuar esta atualização. A main ficou em 8cf678e. O PR para a main permanece fora desta entrega.

## Partida e ferramentas

- Godot 4.3. O nome do aplicativo continua `Medieval MMORPG - Prototipo 0.3`. Mundo `demo_world`. Formatos de personagem 2, mundo 4, região 1 e índice 1. A fauna continua em `wildlife_v1`. Fazer cópia da pasta inteira e testar em ambiente separado.
- [Guia de jogo e receitas](../docs/0110_RELATORIO.md) · [Contratos da guia, portão, montaria e persistência](../docs/0110_FINALIZACAO.md) · [Equilíbrio e sessões](../docs/0110_EQUILIBRIO_ECOLOGICO.md)
- [Galeria de 90 modelos](../docs/0110_PRANCHAS.md) · [Revisão dos agentes](../docs/0110_REVISAO_AGENTES.md) · [Instalador da Oficina 2](../tools/oficina_export/fauna/Integrar-Oficina-2.html)
- Usar somente a [Oficina 2](../docs/REFERENCIA_OFICINA_DE_PERSONAGENS.md). A Oficina 1 é referência histórica da natação. O instalador traz o painel de fauna autônomo e exige a assinatura da 2 para gerar a cópia integrada. Falta conferir o HTML humano original com esta revisão do instalador. [Procedimento](../docs/0110_OFICINA.md).

## Testes na entrega da 0.11.0

No clone do GitHub, 2.646 aprovações e zero falhas nas nove baterias discriminadas em [testes](../docs/0110_TESTES.md). A suíte oficial contou 1.173 verificações. A prova de fauna interrompeu 18 processos. O curral de dez animais com lobo externo e dois vínculos passou por dez minutos simulados, retorno das três cavernas e reabertura. Zero fugas. O teste de toque cobriu três dimensões. Houve uma sessão integrada de dez minutos reais e nove cenários de uma hora simulada. A primeira importação ainda registra problemas com a fonte. A segunda importação terminou sem erros. A divergência intermitente da natação não apareceu nesta rodada.

[Desempenho em Linux](../docs/0110_MEDICOES.md) comparado com ce8bfe4. O RSS de abertura passou de 251,138 para 254,833 MB. O tempo mediano ficou praticamente igual. Gravar o mestre alterado com 3 mil registros passou de 57,300 para 6,539 ms. A floresta densa e o caso de 6 mil registros distantes usaram mais RAM. A gravação continua global.

## Pontos abertos

Ver a [lista](PENDENCIAS.md), em especial 19 a 30. Falta medir em Android real e repetir sessões de 30 e 60 minutos em tempo real. Não há APK desta entrega. Sob caça insistente do jogador, a amostra local terminou sem vacas nem cavalos. A revisão estética por gesto continua parcial. O terminal ficou inacessível durante o fechamento e impediu anexar ao GitHub as saídas completas da rodada. A revisão e a nova galeria já estão no repositório.
