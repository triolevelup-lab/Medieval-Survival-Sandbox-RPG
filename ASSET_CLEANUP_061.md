# Limpeza de recursos antigos — 0.6.1

Relatório da auditoria de dependências feita antes de apagar qualquer arquivo. A auditoria foi feita **por programa, fora da Godot** (busca de texto em todos os arquivos do projeto). A Godot não foi executada.

## Resultado
**12 arquivos removidos** (5 recursos de animação `.tres` e as 7 folhas `.png` que só eles usavam), todos do personagem antigo de 32 × 32 e dos equipamentos dele, que deixaram de ser usados quando o protagonista Player 01 entrou na 0.5.2. **Nenhum recurso ativo foi removido** e **nenhuma referência ficou quebrada**. Cerca de 60 KB a menos.

## Arquivos removidos

| Arquivo | Tamanho | Motivo |
|---|---|---|
| `assets/characters/base_frames.tres` | 11,7 KB | animações do corpo antigo (32 × 32); o jogador usa `player01_base_frames.tres` desde a 0.5.2 |
| `assets/characters/base_sheet.png` | 192 × 128 | usada só por `base_frames.tres` |
| `assets/characters/base_harvest_sheet.png` | 128 × 256 | usada só por `base_frames.tres` |
| `assets/equipment/padded_tunic_frames.tres` | 11,7 KB | camada antiga da túnica; o item `padded_tunic` usa `player01_armor_frames.tres` |
| `assets/equipment/padded_tunic_sheet.png` | 192 × 128 | usada só por `padded_tunic_frames.tres` |
| `assets/equipment/padded_tunic_harvest_sheet.png` | 128 × 256 | usada só por `padded_tunic_frames.tres` |
| `assets/equipment/simple_sword_frames.tres` | 5,1 KB | camada antiga da espada; o item `simple_sword` usa `player01_sword_frames.tres` |
| `assets/equipment/simple_sword_sheet.png` | 192 × 128 | usada só por `simple_sword_frames.tres` |
| `assets/tools/basic_axe_frames.tres` | 3,4 KB | camada antiga do machado; o item `basic_axe` usa `player01_axe_frames.tres` |
| `assets/tools/basic_axe_sheet.png` | 128 × 128 | usada só por `basic_axe_frames.tres` |
| `assets/tools/basic_pickaxe_frames.tres` | 3,4 KB | camada antiga da picareta; o item `basic_pickaxe` usa `player01_pickaxe_frames.tres` |
| `assets/tools/basic_pickaxe_sheet.png` | 128 × 128 | usada só por `basic_pickaxe_frames.tres` |

Nenhuma pasta "old" ou "backup" foi criada no projeto. Os arquivos continuam disponíveis no ZIP da 0.6, se um dia forem necessários para comparação.

## Referências verificadas
- **Busca pelo nome de cada arquivo** (caminho `res://` completo e nome solto) em todos os `.gd`, `.tscn`, `.tres`, `.fnt`, `.json`, `.cfg` e no `project.godot`:
  - os 5 `.tres` antigos: **nenhuma** referência. (A busca pelo nome solto `base_frames.tres` encontrou `scenes/player.tscn` e `player01_integration.json`, mas ali o texto é `player01_base_frames.tres`, o recurso **novo**; não é uma referência ao antigo.)
  - as 7 `.png`: referenciadas **somente** pelos próprios `.tres` antigos.
- **`preload()` e `load()`:** todos os caminhos fixos foram listados; os únicos carregamentos montados durante o jogo são das pastas `data/items/` (itens), `data/recipes/` (receitas) e o arquivo `data/game_config.tres`. Nenhum deles aponta para os arquivos removidos.
- **Banco de itens:** os 13 itens de `data/items/` foram lidos: as camadas visuais (`visual_frames`) apontam só para os SpriteFrames do Player 01 (`assets/equipment/player01/` e `assets/tools/player01/`).
- **Cenas:** nenhuma cena (`.tscn`) usa os recursos removidos; `player.tscn` usa `player01_base_frames.tres`.
- **Importação:** o pacote não traz arquivos `.import` (a Godot gera na primeira abertura); não há configuração de importação que cite esses arquivos.
- **Varredura geral:** depois da remoção, todos os arquivos do projeto foram cruzados com todas as referências `res://`. Os únicos arquivos sem referência direta são os itens e receitas, que são carregados por pasta (ativos de propósito).
- **Depois da limpeza:** verificador de referências `res://` (todas existem, `load_steps` e ids corretos) e verificador de estrutura dos scripts (46 scripts): sem problemas.

## Recursos preservados (confirmados em uso)
- `assets/characters/player01/` (corpo, sombra e metadados/relatórios do protagonista), `assets/equipment/player01/` (túnica, espada, espada de madeira, peitoral de madeira) e `assets/tools/player01/` (machado e picareta).
- `assets/characters/slash_fx.png` (efeito do golpe).
- Todos os ícones de `assets/items/`, inclusive `padded_tunic.png`, `simple_sword.png`, `basic_axe.png` e `basic_pickaxe.png` (são os ícones do inventário, diferentes das folhas antigas do personagem).
- Slimes, efeitos (`assets/fx/`), árvores e pedras (`assets/resources/`), tileset, interface (`assets/ui/`), fonte, shaders e o mundo.

## Conferir na primeira abertura
Abra o projeto e rode o jogo: nenhum aviso de "recurso não encontrado" deve aparecer no painel Output. O personagem, a túnica, as duas espadas, o machado, a picareta e o peitoral devem aparecer como na 0.6.
