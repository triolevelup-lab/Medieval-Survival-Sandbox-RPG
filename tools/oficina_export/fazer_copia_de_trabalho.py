"""Cria a CÓPIA DE TRABALHO da Oficina de personagens para o exportador.

O original não é alterado. A cópia ganha só uma linha, no fim do bloco de script, que expõe o motor da oficina
(renderizador, modelos, estado, biblioteca de animações...) em window.__oficina. Nenhuma função, animação,
modelo ou categoria é removida ou mudada.

Uso: python3 -I fazer_copia_de_trabalho.py <oficina_original.html> <copia_de_trabalho.html>
"""
import hashlib
import sys
from pathlib import Path

src, dst = map(Path, sys.argv[1:3])
if dst.exists() and src.samefile(dst):
    sys.exit('Use outro nome para a cópia. O arquivo de origem foi preservado.')
text = src.read_bytes().decode('utf-8')
nl = '\r\n' if '\r\n' in text else '\n'
end = nl + '}' + nl + '</script>' + nl + nl
# O instalador acrescenta um bloco após o gerador humano. A revisão da
# prévia (3568719) ainda não tinha o atributo data-oficina-fauna.
trailers = ('</body></html>', '<script data-oficina-fauna="2">',
            '<script>(function(){\n/* Módulo da Oficina 2.')
positions = [text.index(end + suffix) for suffix in trailers if text.count(end + suffix) == 1]
if len(positions) != 1 or 'window.__oficina={renderer,models,' in text:
    sys.exit('fim do bloco de script não encontrado: a oficina mudou de formato')
HOOK = ("\n/* EXTENSÃO DE EXPORTAÇÃO (cópia de trabalho; o original não muda): expõe o motor para o exportador */\n"
        "window.__oficina={renderer,models,S,ANIMS,ANIM_CATS,DIRS,GODOT_ROWS,FRAMES,frameSpec,_fsCache,buildOutfit,defaultOutfit,"
        "OUTFIT_PRESETS,SLOTS,HAIR_STYLES,CharacterPresets,SpriteSheetBuilder,animMeta,poseSkeleton,waterLevel,drawFx,A_ARMOR};")
pos, = positions
out = text[:pos] + HOOK.replace('\n', nl) + text[pos:]
dst.write_bytes(out.encode('utf-8'))
print('original sha256', hashlib.sha256(text.encode('utf-8')).hexdigest())
print('cópia    sha256', hashlib.sha256(out.encode('utf-8')).hexdigest(), f'(+{dst.stat().st_size - src.stat().st_size} bytes)')
