#!/usr/bin/env python3
"""Compactação das folhas de animação em atlas (0.10.3), SEM mudar nenhum pixel do desenho.

O que faz (determinístico: as mesmas fontes dão os mesmos arquivos, byte a byte):
  1. lê os SpriteFrames de ORIGEM (cópias exatas dos da 0.10.2, guardadas junto das folhas originais) e as folhas PNG
     originais (fora do runtime, em tools/texture_sources/..., pasta com .gdignore);
  2. recorta cada quadro (176 x 152) no menor retângulo que contém TODOS os pixels que não são (0,0,0,0): contorno,
     sombra, alfa 253/254 da natação, pixel solto; nada é descartado, nada é redimensionado, nenhuma cor muda;
     o retângulo ganha `borda_transparente` (1) pixel transparente da própria célula em volta e é estendido até
     coordenadas múltiplas de `alinhamento_recorte` (2 no player01: escala 0.5 + snap_2d_vertices_to_pixel; ver os
     comentários em coletar());
  3. quadros com o mesmo conteúdo recortado (mesmo tamanho e os mesmos bytes RGBA) dividem a MESMA região do atlas
     (nenhum quadro sai das animações: cada quadro continua com o seu AtlasTexture e o seu deslocamento);
  4. empacota os recortes por grupo (MaxRects, espaçamento transparente entre regiões, páginas de 512, 1024 ou 2048 de
     largura, no máximo 2048 x 2048), escolhendo a largura de menor área;
  5. grava as páginas PNG (RGBA, sem perdas) e reescreve os SpriteFrames do jogo: cada quadro vira um AtlasTexture com
     `region` = retângulo recortado na página e `margin` = (deslocamento do recorte, 176 - largura, 152 - altura), então
     o tamanho lógico do quadro continua 176 x 152 e o desenho cai exatamente no mesmo lugar (pés em (88, 128));
     a origem da `region` leva a compensação do 1e-5 que o shader 2D soma à coordenada de textura (ver
     compensacao_uv(): menos de 0,02 pixel, para o pixel lido ser o mesmo da folha original em qualquer câmera);
     a parte [resource] (nomes das animações, quadros, duração, FPS, repetição) é copiada byte a byte da origem;
  6. grava o manifesto JSON (fontes com SHA-256, cada quadro com recorte, página, região, animação, direção, FPS...).

Verificação (`verificar`): relê tudo do disco, reconstrói cada quadro 176 x 152 a partir da página e compara com a
folha original canal por canal (R, G, B e A): qualquer diferença é listada com arquivo, animação, direção, quadro e
pixel, e o código de saída fica 1. Também confere regiões dentro da página, sem sobreposição, espaçamento vazio entre
elas, a parte [resource] idêntica, e o que o importador do Godot faz (fix_alpha_border) nas duas versões.

Uso (na raiz do projeto):
  python3 -I tools/texture_optimization/otimizar_atlas.py gerar     tools/texture_optimization/player01.json
  python3 -I tools/texture_optimization/otimizar_atlas.py verificar tools/texture_optimization/player01.json
"""
import argparse
import hashlib
import json
import os
import re
import sys

import numpy as np
from PIL import Image

VERSAO = '1.1.0'
DIRECOES = ('down', 'up', 'left', 'right')


# ---------------------------------------------------------------- utilidades

def sha256_arquivo(caminho):
    h = hashlib.sha256()
    with open(caminho, 'rb') as f:
        for bloco in iter(lambda: f.read(1 << 20), b''):
            h.update(bloco)
    return h.hexdigest()


def ler_rgba(caminho):
    """PNG -> matriz (altura, largura, 4) uint8. Só aceita PNG RGBA (nada de conversão escondida de paleta ou cinza)."""
    with Image.open(caminho) as im:
        im.load()
        if im.format != 'PNG' or im.mode != 'RGBA':
            raise SystemExit(f'ERRO: {caminho} não é PNG RGBA ({im.format}, {im.mode})')
        return np.array(im, dtype=np.uint8)


def gravar_png(caminho, matriz):
    os.makedirs(os.path.dirname(caminho), exist_ok=True)
    # sem metadados de data: o mesmo conteúdo grava sempre os mesmos bytes
    Image.fromarray(matriz, 'RGBA').save(caminho, format='PNG', optimize=True)


def fix_alpha_edges(a):
    """Cópia exata do Image::fix_alpha_edges do Godot 4.3 (process/fix_alpha_border=true na importação): cada pixel com
    alfa < 20 recebe o RGB do pixel mais próximo (raio 4) com alfa >= 20; o alfa não muda. Usado só para conferir que a
    textura IMPORTADA do atlas tem os mesmos valores da textura importada da folha original."""
    altura, largura = a.shape[:2]
    saida = a.copy()
    alvo = a[..., 3] < 20
    feito = np.zeros((altura, largura), dtype=bool)
    # o Godot varre y e depois x e só troca com distância ESTRITAMENTE menor: empate fica com o menor (dy, dx)
    deslocamentos = sorted((dy * dy + dx * dx, dy, dx) for dy in range(-4, 5) for dx in range(-4, 5) if dy or dx)
    for _, dy, dx in deslocamentos:
        ty0, ty1 = max(0, -dy), altura - max(0, dy)
        tx0, tx1 = max(0, -dx), largura - max(0, dx)
        if ty1 <= ty0 or tx1 <= tx0:
            continue
        fonte = a[ty0 + dy:ty1 + dy, tx0 + dx:tx1 + dx]
        janela_feito = feito[ty0:ty1, tx0:tx1]
        pega = (fonte[..., 3] >= 20) & alvo[ty0:ty1, tx0:tx1] & ~janela_feito
        if pega.any():
            janela = saida[ty0:ty1, tx0:tx1]
            janela[pega, :3] = fonte[pega, :3]
            janela_feito |= pega
    return saida


# ---------------------------------------------------------------- SpriteFrames (.tres de texto do Godot 4)

EXT_RE = re.compile(r'^\[ext_resource type="([^"]+)" path="([^"]+)" id="([^"]+)"\]$', re.M)
SUB_RE = re.compile(r'^\[sub_resource type="([^"]+)" id="([^"]+)"\]\n((?:[^\[\n][^\n]*\n)*)', re.M)
ANIM_RE = re.compile(r'\{\n"frames": \[(.*?)\],\n"loop": (true|false),\n"name": &"([^"]+)",\n"speed": ([0-9.]+)\n\}', re.S)
QUADRO_RE = re.compile(r'\{\n"duration": ([0-9.]+),\n"texture": SubResource\("([^"]+)"\)\n\}')
RECT_RE = re.compile(r'^Rect2\(([-0-9.]+), ([-0-9.]+), ([-0-9.]+), ([-0-9.]+)\)$')


def _rect(texto, fracao=False):
    m = RECT_RE.match(texto.strip())
    if not m:
        raise SystemExit(f'ERRO: Rect2 inesperado: {texto}')
    valores = [float(v) for v in m.groups()]
    if fracao:
        return tuple(valores)
    if any(v != int(v) for v in valores):
        raise SystemExit(f'ERRO: Rect2 com fração: {texto}')
    return tuple(int(v) for v in valores)


def compensacao_uv(cfg, folha_wh, pagina_wh):
    """Deslocamento (em pixels da textura) somado à origem da `region` de cada quadro.

    Com 2d/snap/snap_2d_vertices_to_pixel ligado, o shader 2D do Godot 4.3 (drivers/gles3/shaders/canvas.glsl) soma
    1e-5 à coordenada de textura NORMALIZADA de todo retângulo (`uv += 1e-5`). Em pixels da textura isso vale
    1e-5 x largura (ou altura): 0,00608 px na folha original (altura 608) e 0,01464 px numa página de altura 1464.
    Quando a câmera para numa posição fracionária, o centro de um pixel da tela pode cair a menos de 0,01 px da borda
    entre dois pixels da textura, e essa diferença decide qual dos dois é lido: o personagem inteiro sairia 1 pixel
    deslocado em relação à 0.10.2. Somando 1e-5 x (tamanho da folha - tamanho da página) à origem da região, o ponto
    lido fica igual ao da folha original. O valor é arredondado para múltiplos de 1/4096 (cabe exato no float de 32
    bits do Rect2: até 2048 x 4096 = 23 bits). |deslocamento| < 0,02 px: nunca muda o pixel lido no caso comum."""
    vies = float(cfg.get('compensar_vies_uv', 0.0))
    return tuple(round(vies * (f - p) * 4096.0) / 4096.0 for f, p in zip(folha_wh, pagina_wh))


def _num(v):
    """Número para o .tres: inteiro sem ponto; fração (múltiplo de 1/4096) com a representação decimal exata."""
    return str(int(v)) if v == int(v) else repr(float(v))


def ler_spriteframes(caminho, fracao=False):
    texto = open(caminho, encoding='utf-8').read()
    if not texto.startswith('[gd_resource type="SpriteFrames"'):
        raise SystemExit(f'ERRO: {caminho} não é SpriteFrames')
    i = texto.index('\n[resource]\n') + 1
    cabeca, recurso = texto[:i], texto[i:]
    ext = {}
    for tipo, path, ident in EXT_RE.findall(cabeca):
        if tipo != 'Texture2D':
            raise SystemExit(f'ERRO: {caminho}: recurso externo inesperado {tipo}')
        ext[ident] = path
    subs = {}
    ordem = []
    for tipo, ident, corpo in SUB_RE.findall(cabeca):
        if tipo != 'AtlasTexture':
            raise SystemExit(f'ERRO: {caminho}: sub-recurso inesperado {tipo}')
        props = {}
        for linha in corpo.strip('\n').split('\n'):
            chave, _, valor = linha.partition(' = ')
            props[chave] = valor
        if set(props) - {'atlas', 'region', 'margin', 'filter_clip'}:
            raise SystemExit(f'ERRO: {caminho} {ident}: propriedade inesperada {sorted(props)}')
        atlas = re.fullmatch(r'ExtResource\("([^"]+)"\)', props['atlas']).group(1)
        subs[ident] = {'atlas': ext[atlas], 'region': _rect(props['region'], fracao),
                       'margin': _rect(props['margin']) if 'margin' in props else (0, 0, 0, 0),
                       'filter_clip': props.get('filter_clip', 'false') == 'true'}
        ordem.append(ident)
    animacoes = []
    for frames, loop, nome, speed in ANIM_RE.findall(recurso):
        quadros = [(float(d), s) for d, s in QUADRO_RE.findall(frames)]
        if len(quadros) != frames.count('"texture"'):
            raise SystemExit(f'ERRO: {caminho} {nome}: quadros ilegíveis')
        animacoes.append({'nome': nome, 'loop': loop == 'true', 'fps': float(speed), 'quadros': quadros})
    if len(animacoes) != recurso.count('"name": &"'):
        raise SystemExit(f'ERRO: {caminho}: animações ilegíveis')
    return {'ext': ext, 'subs': subs, 'ordem': ordem, 'animacoes': animacoes, 'recurso': recurso}


def escrever_spriteframes(caminho, paginas, subs, ordem, recurso):
    """paginas: lista de caminhos res:// na ordem do primeiro uso; subs[id] = (pagina, region, margin)."""
    ids = {p: f'{i + 1}_atlas' for i, p in enumerate(paginas)}
    linhas = [f'[gd_resource type="SpriteFrames" load_steps={len(paginas) + len(ordem) + 1} format=3]', '']
    for p in paginas:
        linhas.append(f'[ext_resource type="Texture2D" path="{p}" id="{ids[p]}"]')
    linhas.append('')
    for ident in ordem:
        pagina, (x, y, w, h), (mx, my, mw, mh) = subs[ident]
        linhas += [f'[sub_resource type="AtlasTexture" id="{ident}"]', f'atlas = ExtResource("{ids[pagina]}")',
                   f'region = Rect2({_num(x)}, {_num(y)}, {w}, {h})', f'margin = Rect2({mx}, {my}, {mw}, {mh})', '']
    texto = '\n'.join(linhas) + '\n' + recurso
    with open(caminho, 'w', encoding='utf-8', newline='\n') as f:
        f.write(texto)


# ---------------------------------------------------------------- empacotamento (MaxRects, melhor lado curto)

class MaxRects:
    def __init__(self, largura, altura):
        self.livres = [(0, 0, largura, altura)]

    def inserir(self, w, h):
        melhor = None
        for (fx, fy, fw, fh) in self.livres:
            if w <= fw and h <= fh:
                sobra_x, sobra_y = fw - w, fh - h
                chave = (min(sobra_x, sobra_y), max(sobra_x, sobra_y), fy, fx)
                if melhor is None or chave < melhor[0]:
                    melhor = (chave, fx, fy)
        if melhor is None:
            return None
        x, y = melhor[1], melhor[2]
        self._ocupar((x, y, w, h))
        return x, y

    def _ocupar(self, r):
        rx, ry, rw, rh = r
        novos = []
        for f in self.livres:
            fx, fy, fw, fh = f
            if rx >= fx + fw or rx + rw <= fx or ry >= fy + fh or ry + rh <= fy:
                novos.append(f)
                continue
            if rx > fx:
                novos.append((fx, fy, rx - fx, fh))
            if rx + rw < fx + fw:
                novos.append((rx + rw, fy, fx + fw - rx - rw, fh))
            if ry > fy:
                novos.append((fx, fy, fw, ry - fy))
            if ry + rh < fy + fh:
                novos.append((fx, ry + rh, fw, fy + fh - ry - rh))
        # tira os livres contidos em outro (e repetidos)
        novos = sorted(set(novos), key=lambda q: (-(q[2] * q[3]), q))
        final = []
        for q in novos:
            if not any(q[0] >= o[0] and q[1] >= o[1] and q[0] + q[2] <= o[0] + o[2] and q[1] + q[3] <= o[1] + o[3]
                       for o in final):
                final.append(q)
        self.livres = final


ORDENS = {
    'altura': lambda it: (-it['h'], -it['w'], it['chave']),
    'area': lambda it: (-it['w'] * it['h'], -it['h'], it['chave']),
    'lado_maior': lambda it: (-max(it['w'], it['h']), -it['w'] * it['h'], it['chave']),
    'largura': lambda it: (-it['w'], -it['h'], it['chave']),
}


def empacotar(itens, largura, maximo, espaco):
    """Empacota (com `espaco` px vazios à direita e abaixo de cada recorte; a última coluna/linha da página não precisa)
    em páginas de `largura` x até `maximo`. Devolve (paginas, ordem) com paginas = [{'altura', 'pos': {chave: (x, y)}}]."""
    melhor = None
    for nome_ordem in sorted(ORDENS):
        resto = sorted(itens, key=ORDENS[nome_ordem])
        paginas = []
        while resto:
            mr = MaxRects(largura + espaco, maximo + espaco)
            pos = {}
            sobra = []
            for it in resto:
                p = mr.inserir(it['w'] + espaco, it['h'] + espaco)
                if p is None:
                    sobra.append(it)
                else:
                    pos[it['chave']] = p
            if not pos:
                raise SystemExit(f'ERRO: recorte maior que a página {largura} x {maximo}')
            altura = max(pos[it['chave']][1] + it['h'] for it in resto if it['chave'] in pos)
            paginas.append({'altura': altura, 'pos': pos})
            resto = sobra
        area = sum(largura * p['altura'] for p in paginas)
        chave = (area, len(paginas), nome_ordem)
        if melhor is None or chave < melhor[0]:
            melhor = (chave, paginas, nome_ordem)
    return melhor[1], melhor[2]


# ---------------------------------------------------------------- configuração e coleta

def carregar_config(caminho_config):
    cfg = json.load(open(caminho_config, encoding='utf-8'))
    cfg['_raiz'] = os.getcwd()
    return cfg


def caminho_fonte(cfg, res_path):
    """res://assets/... da 0.10.2 -> cópia original guardada em <raiz_fontes>/assets/..."""
    if not res_path.startswith('res://'):
        raise SystemExit(f'ERRO: caminho estranho {res_path}')
    return os.path.join(cfg['raiz_fontes'], res_path[len('res://'):])


def direcao_de(nome):
    for d in DIRECOES:
        if nome.endswith('_' + d):
            return d
    return ''


def grupo_de(entrada, nome_anim):
    for prefixo, grupo in sorted(entrada.get('grupo_por_prefixo', {}).items(), key=lambda kv: -len(kv[0])):
        if nome_anim.startswith(prefixo):
            return grupo
    return entrada['grupo']


def ler_import_params(caminho_png):
    caminho = caminho_png + '.import'
    if not os.path.exists(caminho):
        return None
    texto = open(caminho, encoding='utf-8').read()
    params = texto.split('[params]', 1)[1] if '[params]' in texto else ''
    return dict(linha.split('=', 1) for linha in params.strip().split('\n') if '=' in linha)


def coletar(cfg):
    """Lê as fontes e devolve a lista de quadros (um por AtlasTexture de cada SpriteFrames de origem)."""
    fw, fh = cfg['quadro']
    folhas = {}
    quadros = []
    spriteframes = []
    for entrada in cfg['spriteframes']:
        origem = os.path.join(cfg['raiz_fontes'], entrada['runtime'])
        sf = ler_spriteframes(origem)
        usos = {}
        for anim in sf['animacoes']:
            for indice, (duracao, sid) in enumerate(anim['quadros']):
                usos.setdefault(sid, []).append((anim, indice, duracao))
        spriteframes.append({'entrada': entrada, 'origem': origem, 'sf': sf})
        for sid in sf['ordem']:
            sub = sf['subs'][sid]
            if sub['margin'] != (0, 0, 0, 0) or sub['filter_clip']:
                raise SystemExit(f'ERRO: {origem} {sid} já tem margin/filter_clip (a origem deve ser a folha inteira)')
            if sid not in usos:
                raise SystemExit(f'ERRO: {origem} {sid} não é usado por nenhuma animação')
            grupos = {grupo_de(entrada, u[0]['nome']) for u in usos[sid]}
            if len(grupos) != 1:
                raise SystemExit(f'ERRO: {origem} {sid} usado em grupos diferentes {grupos}')
            png = caminho_fonte(cfg, sub['atlas'])
            if png not in folhas:
                folhas[png] = {'matriz': ler_rgba(png), 'res_original': sub['atlas'], 'sha256': sha256_arquivo(png)}
            x, y, w, h = sub['region']
            if (w, h) != (fw, fh):
                raise SystemExit(f'ERRO: {origem} {sid}: quadro {w} x {h}, esperado {fw} x {fh}')
            celula = folhas[png]['matriz'][y:y + h, x:x + w]
            if celula.shape[:2] != (fh, fw):
                raise SystemExit(f'ERRO: {origem} {sid}: região fora da folha')
            desenho = np.nonzero(celula.reshape(fh, fw, 4).any(axis=2))
            if desenho[0].size == 0:
                tx, ty, tw, th = 0, 0, 1, 1   # quadro vazio: 1 pixel transparente (desenha nada, igual ao original)
            else:
                ty, tx = int(desenho[0].min()), int(desenho[1].min())
                th, tw = int(desenho[0].max()) - ty + 1, int(desenho[1].max()) - tx + 1
            # alinhamento: no jogo o quadro é desenhado em escala 0.5 com snap_2d_vertices_to_pixel, então os cantos do
            # retângulo desenhado são arredondados para pixels inteiros da tela base; um recorte que começa ou termina em
            # coordenada ímpar cairia em meio pixel e seria arredondado (desenho deslocado/esticado 1 pixel na tela).
            # O recorte é estendido (só com pixels transparentes da própria célula) até múltiplos de `alinhamento`,
            # assim os cantos caem nos mesmos pixels do quadro inteiro de 176 x 152 e a tela fica idêntica à da 0.10.2.
            # borda: o mesmo 1e-5 (ver compensacao_uv) faz o centro de um pixel da tela que fica a menos de 0,02 px FORA
            # do retângulo desenhado ler a primeira linha/coluna dele; com o quadro inteiro da 0.10.2 esse pixel era
            # desenhado, com o recorte não seria. Uma linha/coluna transparente em volta do desenho (dentro da célula)
            # faz esse pixel ser transparente nas duas versões.
            al = int(cfg.get('alinhamento_recorte', 1))
            borda = int(cfg.get('borda_transparente', 0))
            if desenho[0].size:
                x0, y0 = max(0, tx - borda), max(0, ty - borda)
                x1, y1 = min(fw, tx + tw + borda), min(fh, ty + th + borda)
                tx, ty, tw, th = x0, y0, x1 - x0, y1 - y0
            x1, y1 = tx + tw, ty + th
            tx, ty = tx - tx % al, ty - ty % al
            x1, y1 = min(fw, x1 + (-x1) % al), min(fh, y1 + (-y1) % al)
            tw, th = x1 - tx, y1 - ty
            recorte = np.ascontiguousarray(celula[ty:ty + th, tx:tx + tw])
            chave = hashlib.sha256(f'{tw}x{th}:'.encode() + recorte.tobytes()).hexdigest()
            valores, contagem = np.unique(celula[..., 3], return_counts=True)
            alfa = {str(int(v)): int(c) for v, c in zip(valores, contagem)}
            quadros.append({
                'spriteframes': entrada['runtime'], 'sub': sid, 'grupo': next(iter(grupos)),
                'fonte': png, 'fonte_regiao': [x, y, w, h], 'recorte': [tx, ty], 'desenho': [tw, th],
                'chave': chave, 'imagem': recorte, 'alfa': alfa,
                'usos': [{'animacao': a['nome'], 'direcao': direcao_de(a['nome']), 'indice': i, 'fps': a['fps'],
                          'repete': a['loop'], 'duracao': d} for a, i, d in usos[sid]],
            })
    return folhas, quadros, spriteframes


# ---------------------------------------------------------------- gerar

def gerar(cfg):
    fw, fh = cfg['quadro']
    folhas, quadros, spriteframes = coletar(cfg)
    espaco = int(cfg['espacamento'])
    maximo = int(cfg['maximo'])
    regioes = {}     # (grupo, chave) -> (pagina, x, y, w, h)
    dims_pagina = {}  # res:// -> (largura, altura)
    paginas_info = []
    for grupo, gcfg in cfg['grupos'].items():
        unicos = {}
        for q in quadros:
            if q['grupo'] == grupo and q['chave'] not in unicos:
                unicos[q['chave']] = {'chave': q['chave'], 'w': q['desenho'][0], 'h': q['desenho'][1], 'imagem': q['imagem']}
        if not unicos:
            continue
        itens = list(unicos.values())
        tentativas = []
        for largura in cfg['larguras']:
            paginas, ordem = empacotar(itens, int(largura), maximo, espaco)
            area = sum(int(largura) * p['altura'] for p in paginas)
            tentativas.append({'largura': int(largura), 'paginas': len(paginas), 'alturas': [p['altura'] for p in paginas],
                               'area': area, 'ordem': ordem, '_paginas': paginas})
        escolha = min(tentativas, key=lambda t: (t['area'], t['paginas'], t['largura']))
        for n, pg in enumerate(escolha['_paginas']):
            rel = os.path.join(gcfg['pasta'], gcfg['arquivo'].format(n=n))
            res = 'res://' + rel
            matriz = np.zeros((pg['altura'], escolha['largura'], 4), dtype=np.uint8)
            for chave, (x, y) in pg['pos'].items():
                it = unicos[chave]
                matriz[y:y + it['h'], x:x + it['w']] = it['imagem']
                regioes[(grupo, chave)] = (res, x, y, it['w'], it['h'])
            gravar_png(rel, matriz)
            dims_pagina[res] = (escolha['largura'], pg['altura'])
            paginas_info.append({'grupo': grupo, 'categoria': gcfg['categoria'], 'caminho': rel,
                                 'largura': escolha['largura'], 'altura': pg['altura'], 'regioes': len(pg['pos']),
                                 'sha256': sha256_arquivo(rel)})
        gcfg['_tentativas'] = [{k: v for k, v in t.items() if k != '_paginas'} for t in tentativas]
    # SpriteFrames do jogo
    por_sf = {}
    for q in quadros:
        res, x, y, w, h = regioes[(q['grupo'], q['chave'])]
        tx, ty = q['recorte']
        folha = folhas[q['fonte']]['matriz']
        dx, dy = compensacao_uv(cfg, (folha.shape[1], folha.shape[0]), dims_pagina[res])
        q['pagina'] = res
        q['regiao_atlas'] = [x, y, w, h]
        q['compensacao_uv'] = [dx, dy]
        q['regiao_tres'] = [x + dx, y + dy, w, h]
        q['margem'] = [tx, ty, fw - w, fh - h]
        por_sf.setdefault(q['spriteframes'], {})[q['sub']] = (res, (x + dx, y + dy, w, h), (tx, ty, fw - w, fh - h))
    saida_sf = []
    for item in spriteframes:
        sf = item['sf']
        subs = por_sf[item['entrada']['runtime']]
        paginas = []
        for sid in sf['ordem']:
            if subs[sid][0] not in paginas:
                paginas.append(subs[sid][0])
        escrever_spriteframes(item['entrada']['runtime'], paginas, subs, sf['ordem'], sf['recurso'])
        saida_sf.append({'runtime': item['entrada']['runtime'], 'origem': item['origem'],
                         'origem_sha256': sha256_arquivo(item['origem']), 'runtime_sha256': sha256_arquivo(item['entrada']['runtime']),
                         'paginas': [p[len('res://'):] for p in paginas], 'quadros': len(sf['ordem']),
                         'animacoes': [{'nome': a['nome'], 'quadros': len(a['quadros']), 'fps': a['fps'], 'repete': a['loop']}
                                       for a in sf['animacoes']]})
    manifesto = montar_manifesto(cfg, folhas, quadros, paginas_info, saida_sf)
    os.makedirs(os.path.dirname(cfg['manifesto']), exist_ok=True)
    with open(cfg['manifesto'], 'w', encoding='utf-8', newline='\n') as f:
        json.dump(manifesto, f, ensure_ascii=False, indent=1)
        f.write('\n')
    r = manifesto['resumo']
    dims = ', '.join('%dx%d' % (p['largura'], p['altura']) for p in paginas_info)
    print(f"[atlas] {r['folhas']} folhas, {r['quadros']} quadros ({r['conteudos_unicos']} conteúdos únicos), "
          f"{r['paginas']} páginas: {dims}")
    print(f"[atlas] RGBA8 sem compressão: folhas {r['bytes_rgba8_folhas'] / 1048576:.2f} MiB -> atlas "
          f"{r['bytes_rgba8_atlas'] / 1048576:.2f} MiB; manifesto em {cfg['manifesto']}")


def montar_manifesto(cfg, folhas, quadros, paginas_info, saida_sf):
    fw, fh = cfg['quadro']
    fontes = []
    for png in sorted(folhas):
        m = folhas[png]['matriz']
        fontes.append({'arquivo': png, 'caminho_na_0102': folhas[png]['res_original'], 'sha256': folhas[png]['sha256'],
                       'largura': int(m.shape[1]), 'altura': int(m.shape[0]),
                       'colunas': int(m.shape[1]) // fw, 'linhas': int(m.shape[0]) // fh,
                       'categoria': next(cfg['grupos'][q['grupo']]['categoria'] for q in quadros if q['fonte'] == png),
                       'pixels_transparentes': int((m[..., 3] == 0).sum()),
                       'importacao_0102': ler_import_params(png)})
    lista = []
    for q in quadros:
        lista.append({k: q[k] for k in ('spriteframes', 'sub', 'grupo', 'fonte', 'fonte_regiao', 'recorte', 'desenho',
                                        'pagina', 'regiao_atlas', 'compensacao_uv', 'regiao_tres', 'margem', 'alfa', 'usos')}
                     | {'conteudo_sha256': q['chave'], 'tamanho_original': [fw, fh], 'origem_dos_pes': cfg['origem_dos_pes']})
    bytes_folhas = sum(int(f['matriz'].shape[0]) * int(f['matriz'].shape[1]) * 4 for f in folhas.values())
    bytes_atlas = sum(p['largura'] * p['altura'] * 4 for p in paginas_info)
    transp_atlas = 0
    for p in paginas_info:
        transp_atlas += int((ler_rgba(p['caminho'])[..., 3] == 0).sum())
    return {
        'ferramenta': 'tools/texture_optimization/otimizar_atlas.py', 'versao_ferramenta': VERSAO,
        'config': {k: v for k, v in cfg.items() if not k.startswith('_')} | {
            'grupos': {g: {k: v for k, v in gc.items() if not k.startswith('_')} | {'tentativas': gc.get('_tentativas', [])}
                       for g, gc in cfg['grupos'].items()}},
        'quadro_logico': [fw, fh], 'origem_dos_pes': cfg['origem_dos_pes'], 'escala_no_jogo': cfg['escala_no_jogo'],
        'offset_no_jogo': cfg['offset_no_jogo'],
        'resumo': {
            'folhas': len(folhas), 'quadros': len(quadros), 'conteudos_unicos': len({(q['grupo'], q['chave']) for q in quadros}),
            'quadros_recortados': sum(1 for q in quadros if q['desenho'] != [fw, fh]),
            'paginas': len(paginas_info), 'bytes_rgba8_folhas': bytes_folhas, 'bytes_rgba8_atlas': bytes_atlas,
            'pixels_folhas': bytes_folhas // 4, 'pixels_transparentes_folhas': sum(f['pixels_transparentes'] for f in fontes),
            'pixels_atlas': bytes_atlas // 4, 'pixels_transparentes_atlas': transp_atlas,
            'bytes_png_folhas': sum(os.path.getsize(p) for p in folhas),
            'bytes_png_atlas': sum(os.path.getsize(p['caminho']) for p in paginas_info),
        },
        'fontes': fontes, 'paginas': paginas_info, 'spriteframes': saida_sf, 'quadros': lista,
    }


# ---------------------------------------------------------------- verificar

def verificar(cfg):
    fw, fh = cfg['quadro']
    espaco = int(cfg['espacamento'])
    man = json.load(open(cfg['manifesto'], encoding='utf-8'))
    problemas = []
    rel = {'pixels_comparados': 0, 'diferencas_rgba': 0, 'diferencas_importadas_visiveis': 0,
           'diferencas_importadas_alfa0': 0, 'quadros': 0, 'quadros_natacao_com_marca': 0, 'compensacoes': {}}
    # fontes e páginas intactas (SHA-256 do manifesto)
    for f in man['fontes']:
        if sha256_arquivo(f['arquivo']) != f['sha256']:
            problemas.append(f"fonte mudou: {f['arquivo']}")
    paginas = {}
    for p in man['paginas']:
        if sha256_arquivo(p['caminho']) != p['sha256']:
            problemas.append(f"página mudou: {p['caminho']}")
        m = ler_rgba(p['caminho'])
        if m.shape[1] not in cfg['larguras'] or m.shape[0] > cfg['maximo'] or m.shape[1] > cfg['maximo']:
            problemas.append(f"página fora do limite: {p['caminho']} {m.shape[1]} x {m.shape[0]}")
        paginas['res://' + p['caminho']] = {'m': m, 'imp': fix_alpha_edges(m), 'regioes': set()}
    folhas = {}
    # SpriteFrames do jogo: lidos do disco (não do manifesto) e comparados com a origem
    for item in man['spriteframes']:
        origem = ler_spriteframes(item['origem'])
        jogo = ler_spriteframes(item['runtime'], fracao=True)
        if jogo['recurso'] != origem['recurso']:
            problemas.append(f"{item['runtime']}: parte [resource] diferente da origem")
        if jogo['ordem'] != origem['ordem']:
            problemas.append(f"{item['runtime']}: sub-recursos diferentes da origem")
        usos = {}
        for anim in origem['animacoes']:
            for i, (_, sid) in enumerate(anim['quadros']):
                usos.setdefault(sid, []).append((anim['nome'], i))
        for sid in origem['ordem']:
            o, j = origem['subs'][sid], jogo['subs'].get(sid)
            onde = f"{item['runtime']} {sid} ({', '.join(f'{a} quadro {i}' for a, i in usos.get(sid, []))})"
            if j is None or j['atlas'] not in paginas:
                problemas.append(f'{onde}: sem página do atlas')
                continue
            rx, ry, w, h = j['region']
            mx, my, mw, mh = j['margin']
            x, y, w, h = int(round(rx)), int(round(ry)), int(w), int(h)
            png = caminho_fonte(cfg, o['atlas'])
            if png not in folhas:
                m = ler_rgba(png)
                folhas[png] = {'m': m, 'imp': fix_alpha_edges(m)}
            pg_hw = paginas[j['atlas']]['m'].shape
            esperado = compensacao_uv(cfg, (folhas[png]['m'].shape[1], folhas[png]['m'].shape[0]), (pg_hw[1], pg_hw[0]))
            if (rx - x, ry - y) != esperado:
                problemas.append(f'{onde}: origem da região {rx}, {ry} != {x} + {esperado[0]}, {y} + {esperado[1]} (compensação do 1e-5)')
            else:
                rel['compensacoes'][str(list(esperado))] = rel['compensacoes'].get(str(list(esperado)), 0) + 1
            if (mw, mh) != (fw - w, fh - h) or mx < 0 or my < 0 or mx + w > fw or my + h > fh or j['filter_clip']:
                problemas.append(f'{onde}: margin {j["margin"]} não completa {fw} x {fh}')
                continue
            al = int(cfg.get('alinhamento_recorte', 1))
            if mx % al or my % al or (mx + w) % al or (my + h) % al:
                problemas.append(f'{onde}: recorte ({mx}, {my}, {w}, {h}) fora do alinhamento de {al} pixels')
            pg = paginas[j['atlas']]
            if x < 0 or y < 0 or x + w > pg['m'].shape[1] or y + h > pg['m'].shape[0]:
                problemas.append(f'{onde}: região fora da página')
                continue
            pg['regioes'].add((x, y, w, h))
            ox, oy = o['region'][:2]
            original = folhas[png]['m'][oy:oy + fh, ox:ox + fw]
            refeito = np.zeros((fh, fw, 4), dtype=np.uint8)
            refeito[my:my + h, mx:mx + w] = pg['m'][y:y + h, x:x + w]
            dif = np.argwhere((refeito != original).any(axis=2))
            rel['quadros'] += 1
            rel['pixels_comparados'] += fw * fh
            if len(dif):
                rel['diferencas_rgba'] += len(dif)
                py, px = dif[0]
                problemas.append(f'{onde}: {len(dif)} pixels diferentes, o primeiro em ({px}, {py}) da folha '
                                 f'{os.path.basename(png)}: original {original[py, px].tolist()} atlas {refeito[py, px].tolist()}')
            if (original[..., 3] == 254).any() or (original[..., 3] == 253).any():
                rel['quadros_natacao_com_marca'] += 1
            # o que o importador do Godot entrega (fix_alpha_border) nas duas versões
            imp_orig = folhas[png]['imp'][oy:oy + fh, ox:ox + fw]
            imp_novo = paginas[j['atlas']]['imp'][y:y + h, x:x + w]
            dentro = imp_orig[my:my + h, mx:mx + w]
            d_vis = (dentro != imp_novo).any(axis=2) & (dentro[..., 3] > 0)
            d_inv = (dentro != imp_novo).any(axis=2) & (dentro[..., 3] == 0)
            rel['diferencas_importadas_visiveis'] += int(d_vis.sum())
            rel['diferencas_importadas_alfa0'] += int(d_inv.sum())
            fora = imp_orig[..., 3].copy()
            fora[my:my + h, mx:mx + w] = 0
            if fora.any():
                problemas.append(f'{onde}: pixel visível fora do recorte')
    # regiões sem sobreposição, com o espaçamento vazio entre elas, e nada desenhado fora das regiões
    for caminho, pg in paginas.items():
        regs = sorted(pg['regioes'])
        for i, a in enumerate(regs):
            for b in regs[i + 1:]:
                if b[1] >= a[1] + a[3] + espaco:
                    continue
                if (a[0] < b[0] + b[2] + espaco and b[0] < a[0] + a[2] + espaco and
                        a[1] < b[1] + b[3] + espaco and b[1] < a[1] + a[3] + espaco):
                    problemas.append(f'{caminho}: regiões {a} e {b} encostadas ou sobrepostas (espaço < {espaco})')
        usado = np.zeros(pg['m'].shape[:2], dtype=bool)
        for (x, y, w, h) in regs:
            usado[y:y + h, x:x + w] = True
        if pg['m'][~usado].any():
            problemas.append(f'{caminho}: pixel não vazio fora das regiões (vazamento)')
    rel['problemas'] = problemas
    rel['folhas_lidas'] = len(folhas)
    rel['paginas'] = len(paginas)
    rel['versao_ferramenta'] = VERSAO
    os.makedirs(os.path.dirname(cfg['relatorio']), exist_ok=True)
    with open(cfg['relatorio'], 'w', encoding='utf-8', newline='\n') as f:
        json.dump(rel, f, ensure_ascii=False, indent=1)
        f.write('\n')
    print(f"[verificar] {rel['quadros']} quadros, {rel['pixels_comparados']} pixels comparados (R, G, B, A): "
          f"{rel['diferencas_rgba']} diferentes; importado (fix_alpha_border): {rel['diferencas_importadas_visiveis']} "
          f"visíveis e {rel['diferencas_importadas_alfa0']} invisíveis (alfa 0) diferentes; "
          f"{rel['quadros_natacao_com_marca']} quadros com marca 253/254; problemas: {len(problemas)}")
    for p in problemas[:40]:
        print('  -', p)
    return 0 if not problemas else 1


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('acao', choices=['gerar', 'verificar'])
    ap.add_argument('config')
    args = ap.parse_args()
    cfg = carregar_config(args.config)
    if args.acao == 'gerar':
        gerar(cfg)
        return 0
    return verificar(cfg)


if __name__ == '__main__':
    sys.exit(main())
