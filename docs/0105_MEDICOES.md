# Desempenho da persistência

Linux x86-64, Godot 4.3 estável sem janela. Nenhum benchmark foi executado em paralelo com outro ou com as baterias de teste. Duas passagens em ordem inversa de versão, uma começando pela 0.10.4 e outra pela 0.10.5. Cópias independentes dos mesmos mundos 0.10.4 com 20 ou 200 casas, 30 peças por casa. A e B são medições individuais, não intervalos de confiança. Cada tempo está em ms. MB decimal.

Foi usada uma cópia de `tools/world_authoring/benchmark_persistencia.gd`, instrumentada para exigir sucesso das dez gravações e da fria e, na 0.10.5, anotar tempos internos da sessão. O script reinsere o registro de uma peça por vez, sem mudar artificialmente os dados. Hashes iguais podem reutilizar réplicas. Não é um teste de escrita aleatória de todas as peças.

## Gravação e abertura

| Peças | Versão | Rodada | Abertura da cena | Primeira | Média 2–10 | Fria sem cache | P isolado | RSS | Estática |
|---|---|---|---:|---:|---:|---:|---:|---:|---:|
| 600 | 0.10.4 | A | 2113,49 | 37,32 | 2,41 | 18,15 | 1,14 | 219,00 | 159,68 |
| 600 | 0.10.4 | B | 1375,49 | 17,99 | 1,57 | 17,01 | 0,49 | 219,92 | 159,68 |
| 600 | 0.10.5 | A | 1457,45 | 39,93 | 6,46 | 33,51 | 2,02 | 219,89 | 159,84 |
| 600 | 0.10.5 | B | 1379,38 | 41,31 | 6,49 | 30,51 | 1,84 | 219,90 | 159,84 |
| 6000 | 0.10.4 | A | 2696,88 | 262,35 | 21,01 | 184,93 | 0,83 | 332,99 | 249,89 |
| 6000 | 0.10.4 | B | 2930,32 | 243,02 | 17,54 | 192,61 | 0,61 | 332,97 | 249,89 |
| 6000 | 0.10.5 | A | 2733,75 | 385,01 | 49,01 | 333,41 | 1,80 | 332,93 | 250,06 |
| 6000 | 0.10.5 | B | 3085,01 | 352,65 | 51,05 | 299,60 | 1,33 | 332,82 | 250,06 |

## Publicação e recuperação na 0.10.5

| Peças | Rodada | Publicação média | Adoção antiga | Abertura de índices válidos | Reparação do mestre truncado | JSON MB | .bak MB | Índices e réplicas MB | Total MB |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 600 | A | 5,33 | 37,73 | 28,14 | 27,35 | 0,20 | 0,20 | 0,20 | 0,59 |
| 600 | B | 5,14 | 37,38 | 29,75 | 23,93 | 0,20 | 0,20 | 0,20 | 0,59 |
| 6000 | A | 37,65 | 388,45 | 266,85 | 266,82 | 1,98 | 1,98 | 1,98 | 5,94 |
| 6000 | B | 39,91 | 371,14 | 277,31 | 314,27 | 1,98 | 1,98 | 1,98 | 5,94 |

Abertura da cena inclui o jogo e a espera pela região inicial. A adoção está contida nessa abertura. Publicação é a média das dez chamadas da sessão, incluindo intenção, escrita, verificações, rename do índice e descarte, sem montar o JSON. Não há journal nem fase posterior de consolidação. A coluna de reparação mede abrir a sessão em outro processo, com W truncado para um byte, e recuperar os bytes exatos, conferidos pelo executor. A abertura de índices válidos é uma terceira execução. Não inclui inicialização do processo.

Os tamanhos são dos arquivos válidos ao fim da série, antes da corrupção. Não incluem arquivos auxiliares do teste, arredondamento do sistema de arquivos, temporários durante gravação nem quarentenas posteriores. RSS e memória estática são medidas diferentes. Não somar. Os tempos são específicos deste ambiente.

## Custos observados

Para 600 peças, a média das duas passagens nas gravações 2–10 foi de 1,99 ms na 0.10.4 e 6,47 ms na 0.10.5. Diferença de 4,48 ms. Os JSON e backups antigos ocupavam em média 0,39 MB.

Para 6000 peças, a média das duas passagens nas gravações 2–10 foi de 19,28 ms na 0.10.4 e 50,03 ms na 0.10.5. Diferença de 30,76 ms. Os JSON e backups antigos ocupavam em média 3,96 MB.

O cache de UTF-8 continua em uso. Há custo adicional de hash, verificação de disco e cópia recuperável. Um golpe sem mudança do mestre não exige reserializar todas as peças. A primeira gravação de um mundo grande ainda pode interromper a fluidez. Abertura e verificação percorrem as regiões referenciadas. Medir tempo de quadro e armazenamento em aparelho antes de aceitar esse custo para Android. As referências originais da auditoria vieram de outras execuções e não foram agrupadas nestas médias.

[Dados por rodada](0105_EVIDENCIAS.md)
