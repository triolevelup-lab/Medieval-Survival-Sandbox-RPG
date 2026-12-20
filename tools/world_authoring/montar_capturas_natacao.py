"""Monta as folhas de capturas da natação própria (docs/natacao_oficina_capturas/) a partir das fotos do jogo feitas
por capture_swim_oficina.gd (PNG + JSON com onde estão os pés do jogador na imagem).

Uso: python3 -I montar_capturas_natacao.py <pasta_das_fotos> <raiz_do_projeto>

Recortes 300 x 280 em volta do jogador (na água, centrados no corpo afundado) (o mesmo formato das capturas da 0.10.1, docs/0101_capturas/20 e 21), sem
redimensionar e sem suavizar; legenda numa faixa escura em cima. As fotos abertas (zoom 1) são recortes 600 x 340.
"""
import glob
import json
import os
import sys

from PIL import Image, ImageDraw, ImageFont

src, root = sys.argv[1], sys.argv[2]
OUT = os.path.join(root, 'docs/natacao_oficina_capturas')
REF = os.path.join(root, 'docs/0101_capturas')
LABEL_H = 18
FONT_PATH = '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'   # tem os acentos; sem ela, a fonte padrão do Pillow
FONT = ImageFont.truetype(FONT_PATH, 11) if os.path.exists(FONT_PATH) else ImageFont.load_default(size=12)


def shot(run, label):
    hits = sorted(glob.glob(os.path.join(src, f'{run}_[0-9][0-9]_{label}.png')))
    if len(hits) != 1:
        raise SystemExit(f'foto não encontrada (ou repetida): {run} {label}: {hits}')
    info = json.load(open(hits[0][:-4] + '.json', encoding='utf-8'))
    return Image.open(hits[0]).convert('RGB'), info


def tile(run, label, caption, w=300, h=280):
    img, info = shot(run, label)
    fx, fy = info['pes_na_imagem']
    # na água o corpo desce (afundamento do shader, em pixels locais: 1 local = zoom pixels da imagem); o recorte desce junto
    fy += round(float(info.get('afundar_local', 0.0)) * float(info['submerso']) * float(info['zoom']) * 0.8)
    if w == 300:
        box = (fx - 150, fy - 250, fx + 150, fy + 30)
    else:
        box = (fx - w // 2, fy - h // 2 - 40, fx + w // 2, fy + h // 2 - 40)
    t = Image.new('RGB', (w, h + LABEL_H), (22, 22, 28))
    t.paste(img.crop(box), (0, LABEL_H))
    d = ImageDraw.Draw(t)
    extra = f"  [{info['animacao']} q{info['quadro']}]"
    d.text((5, 2), caption + extra, fill=(235, 235, 235), font=FONT)
    return t


def sheet(tiles, cols, name, header=None):
    tw = max(t.size[0] for t in tiles)
    th = max(t.size[1] for t in tiles)
    rows = (len(tiles) + cols - 1) // cols
    top = 22 if header else 0
    out = Image.new('RGB', (tw * cols, th * rows + top), (22, 22, 28))
    if header:
        d = ImageDraw.Draw(out)
        for i, text in enumerate(header):
            d.text((i * tw + 6, 4), text, fill=(255, 220, 120), font=FONT)
    for i, t in enumerate(tiles):
        out.paste(t, ((i % cols) * tw, (i // cols) * th + top))
    path = os.path.join(OUT, name)
    out.save(path, optimize=True)
    print(path, out.size)


os.makedirs(OUT, exist_ok=True)
open(os.path.join(OUT, '.gdignore'), 'w').close()

# 1-11: sequência completa no lago azul, sem nenhum equipamento
sheet([
    tile('lago', 'terra', '1 terra (NORMAL)'),
    tile('lago', 'entrando', '2 entrando'),
    tile('lago', 'parcialmente_submerso', '3 parcialmente submerso'),
    tile('lago', 'nadando_baixo', '4 nadando para baixo'),
    tile('lago', 'nadando_cima', '5 nadando para cima'),
    tile('lago', 'nadando_esquerda', '6 nadando para a esquerda'),
    tile('lago', 'nadando_direita', '7 nadando para a direita'),
    tile('lago', 'boiando', '8 boiando (solto)'),
    tile('lago', 'troca_antes_esquerda', '9a troca: segurando esquerda'),
    tile('lago', 'troca_depois_cima', '9b troca: virou para cima'),
    tile('lago', 'saindo', '10 saindo'),
    tile('lago', 'terra_de_novo', '11 terra de novo'),
], 4, '01_sequencia_lago_azul.png')

# 12-13: lago azul e rio dourado (fotos abertas e de perto)
sheet([
    tile('lago', 'aberta', '12 lago azul (zoom 1)', 600, 340),
    tile('rio', 'aberta', '13 rio dourado (zoom 1)', 600, 340),
], 2, '02_lago_azul_e_rio_dourado_aberto.png')
sheet([
    tile('rio', 'terra', '13 rio: margem'),
    tile('rio', 'nadando_baixo', '13 rio: nadando para baixo'),
    tile('rio', 'nadando_direita', '13 rio: nadando para a direita'),
    tile('rio', 'nadando_cima', '13 rio: nadando para cima'),
    tile('rio', 'boiando', '13 rio: boiando'),
    tile('lago', 'boiando', '12 lago: boiando'),
], 3, '03_rio_dourado.png')

# 14: com armadura (Túnica Acolchoada e Peitoral de Madeira)
sheet([
    tile('acolchoada_margem', 'terra', '14 túnica: terra'),
    tile('acolchoada_margem', 'entrando', '14 túnica: entrando'),
    tile('acolchoada_margem', 'parcialmente_submerso', '14 túnica: parcialmente submersa'),
    tile('acolchoada_margem', 'nadando_baixo', '14 túnica: nadando para baixo'),
    tile('acolchoada_margem', 'nadando_esquerda', '14 túnica: nadando para a esquerda'),
    tile('acolchoada_margem', 'boiando', '14 túnica: boiando'),
    tile('acolchoada_margem', 'saindo', '14 túnica: saindo'),
    tile('acolchoada', 'nadando_direita', '14 túnica: nadando para a direita'),
    tile('madeira', 'terra', '14 madeira: terra'),
    tile('madeira', 'nadando_baixo', '14 madeira: nadando para baixo'),
    tile('madeira', 'nadando_direita', '14 madeira: nadando para a direita'),
    tile('madeira', 'boiando', '14 madeira: boiando'),
], 4, '04_com_armadura.png')

# 15: sem equipamento extra na água (arma e ferramenta equipadas somem; nada nas mãos)
sheet([
    tile('armas', 'terra', '15 espada + picareta em terra'),
    tile('armas', 'nadando_baixo', '15 equipadas, nadando: mãos livres'),
    tile('armas', 'boiando', '15 equipadas, boiando: mãos livres'),
    tile('lago', 'nadando_baixo', '15 nada equipado, nadando'),
], 4, '05_sem_equipamento_extra.png')


# comparação com a 0.10.1 (as mesmas cenas das folhas 20 e 21 de docs/0101_capturas)
def ref_tile(name, idx):
    im = Image.open(os.path.join(REF, name)).convert('RGB')
    return im.crop(((idx % 3) * 300, (idx // 3) * 298, (idx % 3) * 300 + 300, (idx // 3) * 298 + 298))


sheet([
    ref_tile('20_natacao_lago_azul.png', 2), tile('lago', 'parcialmente_submerso', 'entrando (parcialmente submerso)'),
    ref_tile('20_natacao_lago_azul.png', 3), tile('lago', 'nadando_baixo', 'nadando (braçada)'),
    ref_tile('20_natacao_lago_azul.png', 4), tile('lago', 'boiando', 'parado (boiando)'),
    ref_tile('20_natacao_lago_azul.png', 5), tile('lago', 'nadando_direita', 'nadando de lado'),
    ref_tile('21_natacao_rio_dourado.png', 3), tile('rio', 'nadando_baixo', 'rio dourado: nadando'),
    ref_tile('21_natacao_rio_dourado.png', 4), tile('rio', 'boiando', 'rio dourado: parado'),
], 2, '06_comparacao_0101.png', header=['0.10.1 (caminhada + shader)', 'agora (animações da oficina + shader)'])
