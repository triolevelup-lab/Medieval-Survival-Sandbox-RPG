# 0.10.1: animação da água, natação e estados das árvores e pedras do bioma rosa

Atualização **incremental** sobre a 0.10.0, com as sete imagens enviadas. Continuam iguais:

- o mapa (`terrain.png`, `biome.png`, `density.png`, `overworld.tres`), os rios, as regiões, o avião, as cavernas e o
  ponto de nascimento;
- o personagem `player01`;
- todos os sistemas da 0.10.0;
- as árvores e pedras antigas;
- a economia de recursos;
- o save na **versão 4**, sem migração;
- o nome do projeto, a pasta do save, o `world_id`, o `map_id`, a semente e as coordenadas.

Só `config/version` mudou, para `"0.10.1"`.

Relatório com os 19 itens: **`docs/0101_RELATORIO.md`**. Outros documentos:

- `docs/0101_AUDITORIA_E_PLANO.md`: auditoria e plano;
- `docs/0101_ASSETS.md`: tratamento das imagens e pendências de arte;
- `docs/0101_MEDICOES.md`: medições 0.10.0 × 0.10.1;
- `docs/0101_capturas/`: capturas dentro do jogo.

> **Aviso honesto:** executado na Godot 4.3 num computador Linux: testes automáticos sem janela, ferramentas,
> medições e capturas com renderização por software. **Não foi exportado nem testado num aparelho Android e não foi
> aberto no editor.** O roteiro para o celular está no relatório, item 19.

## O que mudou

### Árvore Rosa Frondosa: 5 estados

Espécie nova do Bosque das Cerejeiras, com intacta, primeiro corte, muito danificada, caída e toco.

- A queda é uma dissolução curta para o desenho "caída" enviado, **sem girar a imagem**. Depois o caído vira o toco.
- O toco fica salvo.
- Classe gigante: 8 golpes, 8 madeiras, a mesma economia da `arvore_rosa_grande`.

### Rocha Rosa Maciça: 5 estágios

Espécie nova, com intacta, rachada, quebrada, muito quebrada e restos.

- A **colisão encolhe a cada golpe**, e os restos não têm colisão.
- Classe média: 4 golpes, 2 pedras, a mesma economia da `rocha_rosa_florida`.

### Águas azul e dourada animadas com as imagens enviadas

Rasa e funda, nas duas cores.

- 4 quadros a 3 por segundo, **todos os tiles juntos**, pela animação do TileSet: nenhum script e nenhum nó por tile.
- Cada quadro virou um bloco de 2 × 2 tiles que se repete, e cada tile usa a peça da sua posição: a água continua
  entre tiles e chunks.
- Id, cor no mapa, profundidade e bloqueio iguais.

### Margens floridas do Rio Dourado

As 10 peças da folha, no mesmo sistema de bordas da grama rosa.

- A água continua animada por baixo; as flores ficam paradas por cima.
- As flores continuam de uma célula para a outra e entre chunks.

### Natação na água funda

- **Estados:** `NORMAL` → `ENTERING_WATER` → `SWIMMING` → `EXITING_WATER`, no próprio `player.gd`.
- **Entrada e saída** graduais, de 0,4 s, decididas pelo tile dos pés.
- **Submersão:** o personagem afunda um pouco e a linha d'água sobe até o peito. A parte submersa fica tingida com a
  cor da água, e a cabeça fica **sempre visível**.
- **Movimento:** nada nas 4 direções a 75 % da velocidade. A braçada usa os quadros de andar; o repouso usa os de
  parado, boiando.
- **Proibido na água:** atacar, coletar e construir, com aviso na tela.
- **O que não existe:** oxigênio, afogamento e atributos novos.
- **Água rasa:** continua sem natação.
- **Save:** a posição salva na água reabre já nadando, e nada da natação é gravado.

### Física

A água funda ganhou um corpo de colisão próprio, na camada 8.

- O jogador entra nela.
- **O slime não entra** (máscara 15).
- Navegação, construção e raios de visão continuam tratando a água funda como bloqueio.

### Testes

| Fase | O que testa |
|---|---|
| `states0101` / `states0101_b` | árvore e pedra |
| `water0101` | águas |
| `shore0101` | margens |
| `swim0101` / `swim0101_b` | natação |
| `compat0100` | **um save real gravado pela 0.10.0** (`tests/fixtures/save_0100/`), aberto pela 0.10.1 sem perda |

Todas as fases antigas continuam aprovadas.

### Ferramentas

| Ferramenta | Faz |
|---|---|
| `user_states_0101.py` | recorta a árvore e a pedra |
| `user_water_0101.py` | recorta as águas |
| `user_shore_0101.py` | recorta as margens |
| `capture_states.gd` / `capture_swim.gd` | captura telas dentro do jogo |
| `benchmark_render.gd` | mede o jogo com tela |

## Desempenho (computador Linux, não Android)

Nós e objetos ficaram iguais em todas as cenas medidas. O tempo por quadro, a abertura e o custo dos chunks ficaram
dentro da variação entre rodadas da mesma versão. A memória subiu o tamanho das texturas novas: +3,5 MB sem janela e
+2,4 MB de vídeo. Detalhes em `docs/0101_MEDICOES.md`.

## Pendências

- **Quadros próprios de natação.** O artefato de referência não tem nenhum.
- **Desenho da transição raso ↔ fundo.** A forma continua a gerada pela 0.10.0.
- **Margem florida em 18 células misturadas.**
- **Pequenos desvios nas emendas da água,** sobretudo na dourada funda.
- **Teste no Android.**
