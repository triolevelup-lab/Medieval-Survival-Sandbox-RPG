"""Prévias das folhas de natação (para olhar fora do jogo): <fontes>/assets/characters/player01/animations/swim/previews/
(0.10.3: <fontes> = tools/texture_sources/player01_original, fora do runtime).

Uso: python3 -I fazer_previas.py <raiz_do_projeto>

Cada prévia mostra as 3 folhas (nadar, boiar, entrar/sair) de uma combinação (corpo sozinho, corpo + Túnica
Acolchoada, corpo + Peitoral de Madeira) sobre a cor da água. A marca do alfa é tratada com a MESMA conta do shader
do jogo (assets/shaders/player_swim.gdshader, valores padrão):
  254 (abaixo da superfície) -> cor misturada 55 % com a cor da água e 25 % de opacidade;
  253 (linha de contato)     -> cor misturada 55 % com a espuma.
Nas folhas de entrada/saída (sem marca) a água sobe por uma linha horizontal no jogo; aqui aparecem secas.
Escala 1 (sem redimensionar, sem suavizar). Não é usada pelo jogo (a pasta tem .gdignore).
"""
import os
import sys

from PIL import Image

root = sys.argv[1]
SWIM = os.path.join(root, 'tools/texture_sources/player01_original/assets/characters/player01/animations/swim')
OUT = os.path.join(SWIM, 'previews')
WATERS = {'lago_azul': (0x1d, 0x4f, 0x91), 'rio_dourado': (0xb8, 0x86, 0x0b)}   # map_color dos terrenos fundos
FOAM = (230, 247, 255)
UNDER_TINT, UNDER_ALPHA, FOAM_MIX = 0.55, 0.25, 0.55
GROUPS = ['swim', 'swim_idle', 'swim_wade']
COMBOS = {
    'corpo': [],
    'acolchoada': ['armor/character_armor_{g}_4dir_176x152.png'],
    'madeira': ['wooden_chestplate/character_wooden_chestplate_{g}_4dir_176x152.png'],
}


def shade(img, water):
    """Aplica a conta do shader a cada pixel e devolve RGBA normal (alfa 0..255)."""
    px = img.load()
    out = Image.new('RGBA', img.size)
    po = out.load()
    for y in range(img.size[1]):
        for x in range(img.size[0]):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            if a == 254:
                r, g, b = (round(c + (w - c) * UNDER_TINT) for c, w in zip((r, g, b), water))
                a = round(255 * UNDER_ALPHA)
            elif a == 253:
                r, g, b = (round(c + (f - c) * FOAM_MIX) for c, f in zip((r, g, b), FOAM))
                a = 255
            po[x, y] = (r, g, b, a)
    return out


os.makedirs(OUT, exist_ok=True)
open(os.path.join(OUT, '.gdignore'), 'w').close()
for combo, layers in COMBOS.items():
    for wname, wcol in WATERS.items():
        if combo != 'corpo' and wname != 'lago_azul':
            continue
        sheets = []
        for g in GROUPS:
            body = Image.open(os.path.join(SWIM, f'character_base_{g}_4dir_176x152.png')).convert('RGBA')
            frame = shade(body, wcol)
            for pat in layers:
                frame.alpha_composite(shade(Image.open(os.path.join(SWIM, pat.format(g=g))).convert('RGBA'), wcol))
            sheets.append(frame)
        w = max(s.size[0] for s in sheets)
        h = sum(s.size[1] for s in sheets)
        canvas = Image.new('RGBA', (w, h), wcol + (255,))
        y = 0
        for s in sheets:
            canvas.alpha_composite(s, (0, y))
            y += s.size[1]
        path = os.path.join(OUT, f'previa_{combo}_{wname}.png')
        canvas.convert('RGB').save(path, optimize=True)
        print(path, canvas.size)
