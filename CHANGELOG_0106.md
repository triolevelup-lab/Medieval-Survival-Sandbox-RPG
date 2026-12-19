# 0.10.6 — World Streaming & Memory Management

- O cache mantém até 48 regiões quando houver entradas removíveis suficientes. Chunks em montagem, recursos ativos e dados pendentes têm prioridade.
- A manutenção diferida descarta primeiro as entradas limpas menos recentes. O aviso de memória baixa amplia o descarte de entradas elegíveis.
- A montagem e a proteção compartilham a enumeração de regiões, inclusive em coordenadas negativas. A área visível tem prioridade se o teto de chunks for insuficiente.
- Falhas de recuperação interrompem a montagem. Uma recuperação regional avisa o jogador sem repetir o mesmo aviso a cada retorno.
- O painel de depuração mostra uso do cache e memória estática da Godot em MB decimais. As medições de RSS ficam no ensaio Linux.
- Permanecem os formatos e as gerações da 0.10.5. Preserve a pasta completa de dados. Construções distantes continuam instanciadas.

[Relatório](docs/0106_RELATORIO.md) · [Contrato](docs/0106_CACHE_REGIOES.md) · [Testes](docs/0106_TESTES.md)
