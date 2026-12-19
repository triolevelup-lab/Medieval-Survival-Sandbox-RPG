# 0.10.8 — World Data Streaming

## Em palavras simples

O jogo já monta só os arredores do personagem. As quatro imagens de terreno, junto com a de bioma e a de densidade da superfície, são como mapas de consulta. Somam 9,21 MB de pixels. As três cavernas juntas usam só 0,034 MB desse total. Deixá-las prontas evita leituras na hora de viajar. A superfície é maior. Quando tentamos tirá-la da memória dentro de uma gruta, a Godot liberou espaço para reutilizar. O Linux não mostrou uma redução correspondente na RAM do processo. Trazer as imagens de volta custou entre 37 e 45 ms extras.

Por isso a versão mantém os dados dos quatro mapas disponíveis. **Não houve economia geral de RAM comprovada.** Na abertura foram 207,76 → 208,01 MB. Depois de 50 viagens foram 212,08 → 212,04 MB. A mediana de entrar caiu 2,97 ms e a de sair subiu 0,97 ms. A abertura foi mais lenta nas duas séries. As viagens continuam confirmando a posição e o retorno juntos antes da troca.

A mudança de memória está no minimapa opcional. Fechar o painel devolve 5,24 MB no contador de texturas da Godot. No renderizador por software, repetir a abertura 20 vezes deixou o processo com **5,11 MB a mais** do que na versão anterior. O crescimento se concentrou na segunda abertura. Quem não usa o diagnóstico não cria essa textura. Nenhum desses valores mede um celular.

O ganho de segurança é concreto. Se faltarem dados essenciais, o jogo oferece a tela de partida protegida. Se a passagem estiver inválida ou a gravação falhar, o jogador permanece na origem. O teste com uma partida da 0.10.7 em cada caverna verificou a posição de retorno e os registros da superfície em outro processo. Não trocamos o nome do projeto, a pasta das partidas, os formatos de save ou os arquivos do mundo.

## O que conferir antes da próxima etapa

- As 6.000 peças distantes permaneceram como registros e o teste encontrou zero cenas dessas peças. Os 1.739 nós totais na clareira foram os mesmos nas duas versões. Quando o personagem voltou à cidade, 2.067 peças ficaram montadas na mediana.
- As camadas lógicas continuam referenciadas por `WorldConfig.maps` e `MapSource`. O catálogo de espécies dá suporte a registros históricos, as texturas compartilhadas e o TileSet dão suporte a terrenos e animações. Não criamos um cache novo, outra thread ou outro formato de arquivo.
- Os sistemas de colisão, grade, migração por limites, passagens, terrenos, água e habitat continuam usando as mesmas coordenadas, inclusive negativas. A tela de diagnóstico mede a preparação, os pixels lógicos, o número de viagens e os tempos. O número de bytes não inclui toda a memória gráfica.
- O caminho para prototipar animais já tem consultas de terreno, água, bioma e obstáculos. Começar com poucos animais perto do jogador e medir antes de aumentar a população. Acompanharia primeiro a abertura, a chegada a áreas densas e o salvamento em aparelho real. Não há justificativa nestes testes para mais uma versão dedicada a fatiar os mapas.

## Documentação e código

| Assunto | Referência |
|---|---|
| Memória por mapa e por camada, referências, arquivos e sistemas dependentes | [Auditoria](0108_AUDITORIA.md) |
| Alternativas A a E, proteção dos mapas, política de falhas e gravações | [Ciclo de vida](0108_MAP_DATA_STREAMING.md) |
| Tabela completa antes e depois, percentis, picos, controles e sessão longa | [Medições](0108_MEDICOES.md) |
| Procedimentos, comparação das versões e roteiro de celular | [Testes](0108_TESTES.md) |
| Ambiente, commits, dados e logs | [Evidências](0108_EVIDENCIAS.md) |

A intervenção no jogo se limita a `scripts/world.gd`, `scripts/world/map_source.gd` e `scripts/world/debug/world_debug_overlay.gd`, além do número da versão. As sondas estão em `tests/map_*_0108.gd`, `tests/measure_maps_0108.py`, `tests/report_maps_0108.py` e `tests/run_maps_0108.py`. Foram mantidos os testes históricos e seus limites. Nenhuma alteração de mapa oficial, arte, personagem, shader, natação, economia, receitas, IA ou combate.

## Resultado da validação Linux

Confirmei toda a geografia e os planos de distribuição, 28 pares de imagens idênticos, recuperação transacional, descarte de regiões, construções, casa distante e reabertura de saves gerados pelas cinco versões. A bateria nova teve 157 aprovações incluindo a preparação. Na suíte oficial, 1.169 aprovações e **uma falha** no teste histórico do atlas do personagem saindo da água. O shader passou em todos os 27 casos. A sessão com 6.000 peças durou 619,865 segundos de viagem e espera, com 58 viagens e nenhum nó órfão observado.

Esta é uma entrega de desenvolvimento com ressalvas. Mantivemos a pendência gráfica. A queda de RAM durante o ensaio longo não demonstra economia geral. Não há validação em aparelho Android nem APK desta atualização.
