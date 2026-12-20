"""Monta as folhas PNG da natação (corpo e armaduras), o manifesto e as prévias, a partir da saída crua do exportador.

Uso: python3 -I montar_folhas.py <pasta_crua> <raiz_do_projeto>

- PNG RGBA sem perdas, transparência real, sem fundo, sem água, sem espuma, sem texto, sem grade.
- O alfa 254/253 é a marca de submersão calculada pela oficina (ver o manifesto): a cor do pixel não muda.
- Manifesto no formato do pacote da oficina (quadro, origem_dos_pes, animacoes: linha, quadros, fps, repete, y),
  mais o que o jogo precisa: nível da água no quadro, quanto afundar, cabeça por quadro.
"""
import hashlib
import json
import os
import sys

from PIL import Image

raw, root = sys.argv[1], sys.argv[2]
# 0.10.3: as folhas originais ficam fora do runtime (tools/texture_sources/..., pasta com .gdignore, mesmo caminho
# relativo da 0.10.2); o jogo usa os atlas gerados por tools/texture_optimization/otimizar_atlas.py.
SWIM = os.path.join(root, 'tools/texture_sources/player01_original/assets/characters/player01/animations/swim')
FILES = {
    'corpo': ('', 'character_base_{a}_4dir_176x152.png'),
    'acolchoada': ('armor', 'character_armor_{a}_4dir_176x152.png'),
    'madeira': ('wooden_chestplate', 'character_wooden_chestplate_{a}_4dir_176x152.png'),
}
CAMADA = {'corpo': 'Corpo base (corpo, cabelo e roupa)', 'acolchoada': 'Armadura: Túnica Acolchoada',
          'madeira': 'Armadura: Peitoral de Madeira'}
PAPEL = {'swim': 'nadando (SWIMMING com movimento)', 'swim_idle': 'parado na água funda (SWIMMING sem movimento)',
         'swim_wade': 'entrar e sair (ENTERING_WATER e EXITING_WATER)'}
info = json.load(open(os.path.join(raw, 'oficina_info.json')))
manifest = {
    'projeto': 'Medieval Survival Sandbox RPG',
    'gerado_por': 'Oficina de personagens (artefato 82f346e6-d262-4791-9706-fc41dcaf1799), cópia de trabalho com extensão '
                  'de exportação (tools/oficina_export). O renderizador é o da oficina; nada foi redesenhado à mão.',
    'oficina': {'modelos': info['modelos'], 'animacoes': info['animacoes'], 'animacoes_de_natacao': info['natacao'],
                'exportadas': 3, 'camera': {'elevacao_graus': info['elev'], 'luz_graus': info['luz'], 'projecao': '3/4 (padrão da oficina)'}},
    'modelo': 'Modelo 01 da oficina com os parâmetros do player01 (tronco afinado para a mesma silhueta de terra)',
    'parametros': info['parametros']['p'], 'aparencia': info['parametros']['look'], 'roupa': info['parametros']['outfit'],
    'paletas_das_armaduras': info['armaduras'],
    'linhas': ['down', 'up', 'left', 'right'],
    'direcoes_da_oficina': {'down': 'S', 'up': 'N', 'left': 'W desenhada (sem espelho)', 'right': 'E'},
    'marca_de_agua_no_alfa': {'255': 'acima da água', '254': 'abaixo da superfície (o shader tinge com a cor da água)',
                              '253': 'linha de contato com a superfície (o shader faz a espuma)',
                              'como': 'a oficina renderiza o mesmo quadro no modo de água "clip" (plano da água em 3D com '
                                      'z-buffer); a cor do pixel exportado é a do quadro limpo'},
    'pacotes': {},
}
os.makedirs(os.path.join(SWIM, 'metadata'), exist_ok=True)
for name in sorted(os.listdir(raw)):
    if not name.endswith('.json') or name == 'oficina_info.json':
        continue
    base = os.path.join(raw, name[:-5])
    m = json.load(open(base + '.json'))
    im = Image.frombytes('RGBA', (m['w'], m['h']), open(base + '.rgba', 'rb').read())
    sub, pattern = FILES[m['camada']]
    rel = os.path.join(sub, pattern.format(a=m['jogo'])) if sub else pattern.format(a=m['jogo'])
    path = os.path.join(SWIM, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path, optimize=True)
    back = Image.open(path)
    assert back.mode == 'RGBA' and back.tobytes() == im.tobytes(), 'PNG não ficou idêntico'
    anchor = m.get('ancora_y', m['oy'])   # âncora no jogo (a mesma de terra); o corpo pode estar mais alto no quadro
    sink = None if m['waterY'] is None else int(round((anchor - m['waterY']) / 2.0)) * 2
    anims = {}
    for r, rn in enumerate(m['linhas']):
        anims[f"{m['jogo']}_{rn}"] = {'linha': r, 'quadros': m['cols'], 'fps': m['fps'], 'repete': not m['once'], 'y': r * m['fh']}
    manifest['pacotes'][os.path.join('animations/swim', rel)] = {
        'camada': CAMADA[m['camada']], 'animacao_da_oficina': m['oficina'], 'rotulo_na_oficina': m['label'],
        'uso_no_jogo': PAPEL[m['jogo']],
        'quadro': [m['fw'], m['fh']], 'origem_dos_pes': [m['ox'], anchor], 'folha': [m['w'], m['h']],
        'corpo_subido_px': anchor - m['oy'],   # o corpo foi desenhado tantos px acima da âncora (pernas embaixo d'água cabem)
        'animacoes': anims,
        'agua': {'marca_no_alfa': m['mask'], 'nivel_da_agua_y': None if m['waterY'] is None else round(m['waterY'], 2),
                 'afundar_local': sink, 'pixels': m['st']},
        'cabeca': m['heads'],   # [linha][quadro] = [[x, y] da cabeça, [x, y] do topo da cabeça], pixels do quadro
        'sha256': hashlib.sha256(open(path, 'rb').read()).hexdigest(),
    }
    print(f"{rel:62s} {m['w']}x{m['h']}  afundar {sink}  {m['st']}")
with open(os.path.join(SWIM, 'metadata', 'swim_metadata.json'), 'w', encoding='utf-8') as f:
    json.dump(manifest, f, ensure_ascii=False, indent=1)
print('manifesto:', os.path.join(SWIM, 'metadata', 'swim_metadata.json'))
