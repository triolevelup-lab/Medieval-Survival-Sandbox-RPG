"""Acrescenta as animações de natação aos SpriteFrames do player01 (corpo e as duas armaduras), lendo o manifesto.

Uso: python3 -I adicionar_spriteframes.py <raiz_do_projeto>

Só ACRESCENTA (texturas, quadros e animações novas no fim). As animações de terra ficam byte a byte iguais.
Roda de novo sem duplicar: se a animação swim_down já existe no arquivo, ele é deixado como está.
"""
import json
import os
import re
import sys

root = sys.argv[1]
# 0.10.3: trabalha nos SpriteFrames de ORIGEM (cópias da 0.10.2 junto das folhas originais, caminhos res:// da 0.10.2);
# os do jogo são gerados a partir deles por tools/texture_optimization/otimizar_atlas.py (atlas recortados).
FONTES = 'tools/texture_sources/player01_original'
man = json.load(open(os.path.join(root, FONTES, 'assets/characters/player01/animations/swim/metadata/swim_metadata.json'), encoding='utf-8'))
TARGETS = {
    'Corpo base (corpo, cabelo e roupa)': FONTES + '/assets/characters/player01/player01_base_frames.tres',
    'Armadura: Túnica Acolchoada': FONTES + '/assets/equipment/player01/player01_armor_frames.tres',
    'Armadura: Peitoral de Madeira': FONTES + '/assets/equipment/player01/player01_wooden_chestplate_frames.tres',
}
ORDER = ['swim', 'swim_idle', 'swim_wade']
for camada, tres in TARGETS.items():
    path = os.path.join(root, tres)
    text = open(path, encoding='utf-8').read()
    if '"name": &"swim_down"' in text:
        print('já tem natação:', tres)
        continue
    packs = sorted(((rel, p) for rel, p in man['pacotes'].items() if p['camada'] == camada),
                   key=lambda rp: ORDER.index(next(iter(rp[1]['animacoes'])).rsplit('_', 1)[0]))
    ext_n = max(int(x) for x in re.findall(r'id="(\d+)_sheet"', text))
    sub_n = max(int(x) for x in re.findall(r'id="AtlasTexture_(\d+)"', text))
    ext_lines, sub_blocks, anim_blocks = [], [], []
    for rel, p in packs:
        ext_n += 1
        ext_id = f'{ext_n}_sheet'
        ext_lines.append(f'[ext_resource type="Texture2D" path="res://assets/characters/player01/{rel}" id="{ext_id}"]')
        fw, fh = p['quadro']
        for anim, a in p['animacoes'].items():
            frames = []
            for c in range(a['quadros']):
                sub_n += 1
                sid = f'AtlasTexture_{sub_n}'
                sub_blocks.append(f'[sub_resource type="AtlasTexture" id="{sid}"]\natlas = ExtResource("{ext_id}")\n'
                                  f'region = Rect2({c * fw}, {a["y"]}, {fw}, {fh})\n')
                frames.append('{\n"duration": 1.0,\n"texture": SubResource("%s")\n}' % sid)
            anim_blocks.append('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s",\n"speed": %.1f\n}'
                               % (', '.join(frames), 'true' if a['repete'] else 'false', anim, float(a['fps'])))
    head, rest = text.split('\n', 1)
    steps = int(re.search(r'load_steps=(\d+)', head).group(1)) + len(ext_lines) + len(sub_blocks)
    head = re.sub(r'load_steps=\d+', f'load_steps={steps}', head)
    last_ext = rest.rfind('[ext_resource')
    eol = rest.index('\n', last_ext)
    rest = rest[:eol + 1] + '\n'.join(ext_lines) + '\n' + rest[eol + 1:]
    res_at = rest.index('\n[resource]\n')
    rest = rest[:res_at] + '\n' + '\n'.join(sub_blocks) + rest[res_at:]
    assert rest.endswith('}]\n')
    rest = rest[:-3] + '}, ' + ', '.join(anim_blocks) + ']\n'
    open(path, 'w', encoding='utf-8').write(head + '\n' + rest)
    print(f'{tres}: +{len(ext_lines)} folhas, +{len(sub_blocks)} quadros, +{len(anim_blocks)} animações (load_steps {steps})')
