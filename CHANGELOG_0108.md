# 0.10.8 — Dados do mundo e segurança nas viagens

- O minimapa de diagnóstico libera sua textura ao fechar. F3 ou o gesto de três dedos recria a textura em resolução integral e mostra fontes residentes, bytes de pixels e tempos de preparação e viagem.
- A inicialização valida definições, camadas, marcadores e limites. Se o mapa salvo estiver indisponível, a tela de partida protegida oferece nova tentativa e saída.
- A viagem verifica a chegada antes do fade e novamente antes de confirmar a posição. Se os dados ou a gravação falharem, a origem continua ativa.
- Os quatro mapas permanecem disponíveis para consulta. A medição mostrou que desmontar as fontes isoladamente liberava apenas 0,060 MB internos. A releitura da superfície exigia 37 a 45 ms adicionais nos ensaios em Linux.
- O formato dos saves, as gerações, as construções por proximidade, o cache de regiões, a arte, o avião, a água, a natação e os mapas oficiais permanecem inalterados.
- Conferida numa segunda máquina Linux (Intel) em 19/12/2026. As mesmas baterias passaram, com a mesma falha antiga do atlas. A abertura mais lenta não se repetiu. O aumento de cerca de 5 MB na memória do processo ao reabrir o minimapa se repetiu, uma vez só, sem crescer depois. Ver [evidências](docs/0108_EVIDENCIAS.md).

[Relatório](docs/0108_RELATORIO.md) · [Medições](docs/0108_MEDICOES.md) · [Procedimentos e roteiro Android](docs/0108_TESTES.md) · [Evidências](docs/0108_EVIDENCIAS.md)
