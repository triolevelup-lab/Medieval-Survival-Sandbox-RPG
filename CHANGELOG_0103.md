# 0.10.3: compactação das folhas do personagem em atlas

Otimização **isolada** sobre a 0.10.2. Ela muda só **como** as imagens do personagem ficam na memória. O que aparece
na tela é o mesmo.

Continuam iguais:

- **a arte:** o desenho, a resolução, a escala, os quadros, o FPS, as direções e as animações;
- **o jogo:** o mapa, os sistemas, os itens, o inventário, a natação e a sua velocidade;
- **o save:** versão 4 do mundo e 2 do personagem, sem migração. O nome do projeto e a pasta do save também.

Fora do personagem, só `config/version` mudou, para `"0.10.3"`.

## O que mudou

- **5 páginas de atlas no lugar de 41 folhas.** Antes, cada quadro de 176 × 152 ocupava a sua célula inteira na folha,
  e 96 % dos pixels eram transparentes. Agora cada quadro é recortado em volta do desenho e guardado numa página por
  grupo:

  | Grupo | Página |
  |---|---|
  | corpo em terra | 512 × 1622 |
  | corpo na água | 512 × 1562 |
  | armaduras | 1024 × 1124 |
  | armas | 512 × 388 |
  | ferramentas | 512 × 130 |

- **Os SpriteFrames continuam os mesmos arquivos.** Os nomes das animações, a ordem, o FPS e a repetição são byte a
  byte os da 0.10.2. Só cada quadro aponta para a sua região na página, com o deslocamento guardado. O quadro continua
  com 176 × 152 e os pés em (88, 128).
- **Nenhum pixel do desenho mudou.** Os 1012 quadros refeitos a partir das páginas foram comparados com as folhas
  originais em R, G, B e A: 27.073.024 pixels, 0 diferentes. As marcas de alfa 253/254 da natação estão iguais.
- **A tela é a mesma.** O jogo foi desenhado com o atlas e com as texturas da 0.10.2, e as telas foram comparadas:
  - 30 cenas (terra, armaduras, armas, ferramentas, entrar, nadar, boiar, sair, lago azul e Rio Dourado) com 0 pixels
    diferentes;
  - 93 posições fracionárias de câmera com 0 pixels diferentes.
  - **Exceção documentada:** em 2 de 18 posições de câmera forçadas num empate numérico, a camada sai 1 pixel
    deslocada em relação à 0.10.2. Ver o relatório, item 14.4.
- **As folhas originais não foram apagadas.** Foram movidas, sem mudança, para
  `tools/texture_sources/player01_original/`, uma pasta que o Godot não importa nem exporta. A ferramenta
  `tools/texture_optimization/otimizar_atlas.py` gera os atlas a partir delas e confere tudo pixel a pixel.

## Resultado medido

Mesmo computador Linux, renderização por software, 3 medições de cada versão:

| | 0.10.2 | 0.10.3 |
|---|---:|---:|
| Texturas do personagem carregadas (RGBA8) | 103,38 MiB | 11,72 MiB (**−91,66 MiB**) |
| Contador de textura do Godot no jogo* | 210,40 MiB | 88,19 MiB (−122,20 MiB) |
| RAM do processo no jogo | ~430 MiB | ~337 MiB (−93,45 MiB) |
| Arquivos importados (`.ctex`) | 457.238 B | 452.974 B |
| Chamadas de desenho por cena | iguais | iguais |

\* O contador da Godot 4.3 conta toda textura como se tivesse mipmaps (+1/3). Ver `docs/0103_MEDICOES.md`.

## Testes

37 fases e 947 verificações, 0 falhas:

- as 33 fases e 854 verificações da 0.10.2, todas aprovadas;
- 93 verificações novas:
  - `atlas_optimization`: 36;
  - `atlas_optimization_g`, com um save real da 0.10.2: 10;
  - `persist010_b` sobre esse save: 13;
  - `atlas_optimization_f`, com tela: 34.

A checagem do shader da natação (27 casos) também passou e agora roda no `tests/run_world_tests.sh` quando há
`xvfb-run`.

A bateria rodou na cópia de trabalho e de novo num clone novo do repositório, importado do zero, com o mesmo
resultado.

## Documentos

- **`docs/0103_RELATORIO_OTIMIZACAO.md`**: relatório com os 20 itens e os critérios de aprovação.
- `docs/0103_MEDICOES.md`: memória, arquivos e desempenho, separados por tipo.
- `docs/0103_ATLAS_MANIFEST.md`: páginas, regras, SpriteFrames e fontes.
- `tools/texture_optimization/LEIA-ME.md`: a ferramenta e as três regras que deixam a tela idêntica.
- `tools/texture_sources/player01_original/LEIA-ME.md`: as fontes guardadas.

> **Aviso honesto:** executado na Godot 4.3 num computador Linux, sem placa de vídeo (OpenGL por software). **Não foi
> exportado para o Android, não foi testado num aparelho e não foi aberto no editor.** O repositório não tem preset de
> exportação. A memória num celular não foi medida. As pendências estão no relatório, item 20.
