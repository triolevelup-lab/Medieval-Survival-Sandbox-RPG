"""Cria a CÓPIA DE TRABALHO da Oficina de personagens para o exportador.

O original não é alterado. A cópia ganha só uma linha, no fim do bloco de script, que expõe o motor da oficina
(renderizador, modelos, estado, biblioteca de animações...) em window.__oficina. Nenhuma função, animação,
modelo ou categoria é removida ou mudada.

Uso: python3 -I fazer_copia_de_trabalho.py <oficina_original.html> <copia_de_trabalho.html>
"""
import hashlib
import sys

src, dst = sys.argv[1], sys.argv[2]
text = open(src, encoding='utf-8').read()
MARKER = "\n}\n</script>\n\n</body></html>"
if text.count(MARKER) != 1:
    sys.exit('fim do bloco de script não encontrado: a oficina mudou de formato')
HOOK = ("\n/* EXTENSÃO DE EXPORTAÇÃO (cópia de trabalho; o original não muda): expõe o motor para o exportador */\n"
        "window.__oficina={renderer,models,S,ANIMS,ANIM_CATS,DIRS,GODOT_ROWS,FRAMES,frameSpec,_fsCache,buildOutfit,defaultOutfit,"
        "OUTFIT_PRESETS,SLOTS,HAIR_STYLES,CharacterPresets,SpriteSheetBuilder,animMeta,poseSkeleton,waterLevel,drawFx,A_ARMOR};")
out = text.replace(MARKER, HOOK + MARKER)
open(dst, 'w', encoding='utf-8').write(out)
print('original sha256', hashlib.sha256(text.encode('utf-8')).hexdigest())
print('cópia    sha256', hashlib.sha256(out.encode('utf-8')).hexdigest(), f'(+{len(out) - len(text)} bytes, 1 linha)')
