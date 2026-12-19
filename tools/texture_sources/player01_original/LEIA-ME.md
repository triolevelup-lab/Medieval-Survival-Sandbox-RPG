# Folhas originais do player01 (fontes dos atlas da 0.10.3)

Esta pasta guarda, **sem nenhuma mudança**, tudo o que o jogo usava para desenhar o personagem até a 0.10.2:

- as 41 folhas PNG de animação (quadro 176 × 152, 4 direções), com os mesmos bytes. O SHA-256 de cada uma está no
  manifesto;
- os `.import` delas, com os parâmetros de importação da 0.10.2 (sem perdas, sem mipmaps, `fix_alpha_border`);
- os 8 SpriteFrames da 0.10.2 (`*_frames.tres`), que agora são as **origens** dos atlas;
- os metadados (`assets/characters/player01/metadata/`, `animations/swim/metadata/`) e as prévias da natação.

A estrutura repete os caminhos da 0.10.2. Por exemplo,
`assets/characters/player01/base/character_base_walk_4dir_176x152.png` está em
`tools/texture_sources/player01_original/assets/characters/player01/base/character_base_walk_4dir_176x152.png`.

As folhas foram **movidas** com `git mv`, sem cópia nem regravação: o histórico do git continua ligado a elas.

## Fora do jogo

A pasta tem `.gdignore`, assim como `tools/texture_sources/` e `tools/texture_optimization/`. O Godot não importa nada
daqui e nada daqui entra no `.pck` ou no APK. O jogo desenha o personagem só pelos 5 atlas, que ficam em:

- `assets/characters/player01/atlas/`
- `assets/equipment/player01/atlas/`
- `assets/tools/player01/atlas/`

Os 8 SpriteFrames do jogo continuam nos caminhos da 0.10.2.

## geracao/

- `atlas_manifest.json`: o que `otimizar_atlas.py gerar` produziu. Para cada um dos 1012 quadros, registra:
  - folha, célula e recorte;
  - página, região, compensação e margem;
  - animação, direção, índice, FPS, repetição e duração;
  - histograma de alfa (255/254/253 da natação) e origem dos pés.
- `verificacao.json`: o resultado de `otimizar_atlas.py verificar` (0 diferenças de pixel).

Resumo legível: `docs/0103_ATLAS_MANIFEST.md`.

## Regras

- **Não edite estas folhas para mudar o jogo** sem rodar a ferramenta de novo. Elas são a fonte. Depois de mudar
  qualquer coisa aqui:
  1. rode `python3 -I tools/texture_optimization/otimizar_atlas.py gerar tools/texture_optimization/player01.json`;
  2. rode o `verificar`;
  3. importe e rode os testes (`tools/texture_optimization/LEIA-ME.md`).
- **Não apague esta pasta.** Ela é o único lugar com as folhas inteiras e é o ponto de recuperação para refazer os
  atlas ou voltar ao formato da 0.10.2.
