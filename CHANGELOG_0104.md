# 0.10.4: persistência do mundo à prova de perda de progresso

Auditoria da persistência do mundo e do sistema de chunks sobre a 0.10.3. **Nenhuma otimização pode fazer o jogador
perder progresso.**

Continuam iguais:

- **o jogo:** o mapa, a geração, os biomas, as árvores, as pedras, a construção, o martelo, a bancada, o inventário, a
  natação e a velocidade dela, a arte e o atlas do personagem;
- **o save:** versão 4 do mundo, 1 das regiões e 2 do personagem, sem migração. Os caminhos, o nome do projeto e o
  `world_id` também.

Fora da persistência, só `config/version` mudou, para `"0.10.4"`.

## O que mudou

- **Cópia da gravação anterior (`.bak`)** ao lado de cada arquivo de save:
  - `world_save.bak`;
  - `save_game.bak`;
  - `r_<x>_<y>.bak` em cada região.

  Antes de trocar o arquivo, o temporário é conferido: o tamanho tem que estar completo. Se não estiver, nada muda.
- **Recuperação ao abrir.** Se o arquivo do mundo, de uma região ou do personagem sumir ou não puder ser lido, o jogo
  usa:
  - o temporário completo de uma gravação interrompida;
  - ou a cópia da gravação anterior.

  Antes, o mundo começava do zero, a região voltava ao original e o personagem era criado de novo. O arquivo com
  problema é **guardado** (`_invalido_<hora>.json`), nunca apagado, e o jogador vê um aviso.
- **Botão "voltar" do Android.** O mundo e o personagem são gravados antes de o jogo fechar. Na Godot 4.3 esse botão
  fecha o jogo sem o aviso de fechamento que o jogo esperava. Assim se perdiam o último golpe, a posição e os itens
  ganhos.
- **Registros inválidos guardados.** Um registro ruim continua fora do jogo, mas agora fica guardado no próprio
  arquivo (`ignored_structures`, `ignored_nodes`) em vez de sumir na gravação seguinte.
- **Gravação mais rápida ao construir.** A cada peça colocada, martelada, movida ou demolida, o arquivo do mundo é
  gravado.
  - O arquivo sai sem tabulação e com o mesmo conteúdo.
  - Só a peça que mudou é convertida de novo. O texto das outras fica guardado em UTF-8.

## Resultado medido

Mesmo computador Linux, mesma ferramenta, mesmo dia. A 0.10.3 foi medida numa cópia exata do commit dela. MB decimal
(1 MB = 1.000.000 bytes).

| | 0.10.3 | 0.10.4 |
|---|---:|---:|
| Gravação a cada peça, 600 peças | 15,78 ms | **1,39 ms** |
| Gravação a cada peça, 6.000 peças | 170,02 ms | **9,52 ms** |
| Arquivo do mundo, 6.000 peças | 2.499.959 B | 1.977.898 B (−20,9 %) |
| Disco total com as cópias, 6.000 peças | 2.500.482 B | 3.956.842 B (**+58,2 %**) |
| RAM do texto guardado | — | 0,48 MB (600 peças), 4,76 MB (6.000) |
| Chunks: trabalho por quadro / buracos | 0,08 ms / 0 | 0,08 ms / 0 |
| Abertura | sem diferença que se possa afirmar | |

O sistema de chunks foi medido e **não foi alterado**. Ele já gasta 0,08 ms por quadro, sem buracos. O custo que
cresce com o jogo está nas construções.

## Testes

47 fases e 1.038 verificações, 1.037 aprovadas:

- as 37 fases e 947 verificações da 0.10.3, sem nenhuma alteração: 946 aprovadas e 1 falha antiga (abaixo);
- 91 verificações novas em `tests/world_tests_0104.gd`:

| Fase | Verificações |
|---|---:|
| `persist0104`: casa longe do início, árvores, pedras, bancada, caverna, borda, 10 ciclos, regeneração | 27 |
| `persist0104_b`: fechar e reabrir | 9 |
| `recover0104_break` + `recover0104`: arquivos estragados | 15 |
| `recover0104_tmp_break` + `recover0104_tmp`: troca interrompida | 10 |
| `goback0104`: botão "voltar" | 5 |
| `savefail0104`: gravação que falha ao colocar uma peça | 5 |
| `format0104`: formato, mapas e registros inválidos | 13 |
| `worlds0104`: mundos diferentes | 7 |

- O mesmo arquivo de teste rodado no código da 0.10.3:
  - o caso normal passa: 27 de 27 em `persist0104`;
  - a recuperação falha: 8 falhas em `recover0104` e 6 na troca interrompida;
  - o botão "voltar" falha: 3 falhas;
  - com dois mundos, o primeiro volta sem as construções.

  Ou seja, os testes pegam os problemas corrigidos.
- A bateria rodou na cópia de trabalho e de novo num clone novo do repositório, importado do zero.
- Save gravado pela própria 0.10.3 aberto na 0.10.4: 9 de 9, com a casa inteira.
- Voltar para a 0.10.3 depois de jogar a 0.10.4: a 0.10.3 abriu a casa inteira, as árvores, as pedras, a caverna e os
  itens. A única falha foi a checagem da propriedade nova `recovered_from`, que não existe lá.

**A falha antiga.** É uma comparação de tela da 0.10.3 (`atlas_optimization_f`). A câmera é varrida em posições
fracionárias na cena "saindo lago azul tunica":

- 4 posições, todas com a fração vertical exatamente 1,0 (a borda do pixel), dão 13–16 pixels diferentes entre o
  atlas e as texturas da 0.10.2;
- a posição em que essa cena é montada muda de rodada para rodada já na 0.10.3. Nas rodadas antigas, a varredura não
  caía nesse caso;
- rodada 2 vezes no código intacto da 0.10.3 (commit `08694f3`), ela falha do mesmo jeito, com os mesmos 13 pixels;
- nenhum arquivo de arte, personagem ou tela mudou na 0.10.4;
- o teste não foi alterado. Ver o relatório, item 25.

**Não testados, porque não existem no jogo:**

- baús;
- itens no chão.

## Documentos

- **`docs/0104_RELATORIO_PERSISTENCIA_MUNDO.md`**: relatório com os 30 itens e os critérios de aprovação.
- `docs/0104_MEDICOES.md`: memória, processamento, gravação, disco e abertura, com o método.

> **Aviso honesto:** executado na Godot 4.3 num computador Linux, sem janela e sem placa de vídeo. **Não foi
> exportado para o Android e não foi testado num aparelho.** O botão "voltar" foi testado mandando a mesma
> notificação dentro do motor. O repositório não tem preset de exportação. As pendências estão no relatório, item 26.
