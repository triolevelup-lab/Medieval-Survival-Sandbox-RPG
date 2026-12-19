# Capturas da natação própria (animações da Oficina de personagens)

Fotos do jogo **rodando com tela** no PC: Linux, Godot 4.3, OpenGL, `xvfb-run`, janela 1280 × 720. O jogador foi
levado pelo joystick (`set_touch_vector`, o mesmo caminho do toque na tela) por
`tools/world_authoring/capture_swim_oficina.gd`. As folhas foram montadas por
`tools/world_authoring/montar_capturas_natacao.py`, com recortes 300 × 280 sem redimensionar, como as capturas da
0.10.1. Na legenda de cada recorte, `[animação qN]` diz a animação e o quadro que o jogo estava desenhando.

Para a foto sair sempre no mesmo ponto da braçada (quadro 3), o movimento é parado por um instante. A animação
continua tocando, e o quadro é exatamente o que o jogo desenha nadando. **Não é um aparelho Android.**

| Item pedido | Onde |
|---|---|
| 1 terra | `01_sequencia_lago_azul.png`, recorte 1 |
| 2 entrando | `01…`, recorte 2 (`swim_wade_down`, 33 % submerso) |
| 3 parcialmente submerso | `01…`, recorte 3 (71 %) |
| 4 nadando para baixo | `01…`, recorte 4 (`swim_down`) |
| 5 nadando para cima | `01…`, recorte 5 (`swim_up`) |
| 6 nadando para a esquerda | `01…`, recorte 6 (`swim_left`, oeste desenhado) |
| 7 nadando para a direita | `01…`, recorte 7 (`swim_right`) |
| 8 boiando (repouso) | `01…`, recorte 8 (`swim_idle_right`) |
| 9 troca de direção | `01…`, recortes 9a e 9b: segurando para a esquerda e logo depois virando para cima, sem soltar. A braçada continua do mesmo quadro (4 → 4) |
| 10 saindo | `01…`, recorte 10 (`swim_wade_up`) |
| 11 terra de novo | `01…`, recorte 11 |
| 12 lago azul | `02_lago_azul_e_rio_dourado_aberto.png` (esquerda, zoom 1) e `03_rio_dourado.png` (último recorte) |
| 13 rio dourado | `02…` (direita, zoom 1) e `03_rio_dourado.png` |
| 14 com armadura | `04_com_armadura.png`: Túnica Acolchoada em terra, entrando, parcialmente submersa, nadando, boiando e saindo; Peitoral de Madeira em terra, nadando e boiando |
| 15 sem equipamento extra | `05_sem_equipamento_extra.png`: espada e picareta equipadas aparecem em terra e somem na água (mãos livres); e sem nada equipado |
| comparação com a 0.10.1 | `06_comparacao_0101.png`: à esquerda, recortes de `docs/0101_capturas/20` e `21` (caminhada + shader); à direita, as mesmas cenas agora |

Notas do que se vê:

- A cor da parte submersa vem do terreno: azul no lago (`#1d4f91`) e dourada no rio (`#b8860b`).
- A espuma branca segue a linha de contato que a oficina calcula. Onde um braço rema rente à superfície (boiar),
  ela acompanha o antebraço.
- Ao entrar e ao sair, o corpo usa a animação `swim_wade_deep` da oficina: andando com a água no peito e os braços
  erguidos. A água sobe e desce por uma linha gradual, sem mergulho.
