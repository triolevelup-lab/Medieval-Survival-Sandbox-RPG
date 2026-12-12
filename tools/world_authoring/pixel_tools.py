#!/usr/bin/env python3
"""0.10.0: funções de imagem usadas pelas ferramentas das folhas do dono do projeto (bosque rosa, avião, cavernas).

Regras (iguais às da 0.9.0, docs/090_AUDITORIA_E_PLANO.md): nenhuma cor nova, nenhum filtro, transparência binária.
  - binarize: alfa >= 128 vira opaco, o resto transparente (tira as franjas de alfa 1-2 das folhas novas);
  - half_medoid: redução a 1/2 em que cada pixel novo é UM dos pixels opacos do bloco 2x2 original (o mais perto da
    média dos opacos), opaco se 2 ou mais pixels do bloco forem opacos;
  - components8: grupos ligados de pixels opacos (8 vizinhos), sem grade fixa;
  - seam_*: costura por "corte mínimo" (image quilting sem mistura): onde dois pedaços de textura se encontram, o
    corte passa pelo caminho em que os pixels dos dois lados são mais parecidos. Só copia pixels, nunca mistura.
"""
from collections import deque

import numpy as np


def binarize(a):
    a = a.copy()
    a[..., 3] = np.where(a[..., 3] >= 128, 255, 0).astype(a.dtype)
    a[a[..., 3] == 0] = 0
    return a


def half_medoid(a):
    h, w = a.shape[0] // 2 * 2, a.shape[1] // 2 * 2
    a = a[:h, :w].astype(np.int64)
    b = a.reshape(h // 2, 2, w // 2, 2, 4).transpose(0, 2, 1, 3, 4).reshape(h // 2, w // 2, 4, 4)
    op = b[..., 3] >= 128
    cnt = np.maximum(op.sum(-1, keepdims=True), 1)
    mean = (b[..., :3] * op[..., None]).sum(2) / cnt
    d = ((b[..., :3] - mean[:, :, None, :]) ** 2).sum(-1)
    d = np.where(op, d, 1e18)
    idx = d.argmin(-1)
    out = np.take_along_axis(b, idx[..., None, None].repeat(4, -1), 2)[:, :, 0, :].copy()
    keep = op.sum(-1) >= 2
    out[..., 3] = np.where(keep, 255, 0)
    out[~keep] = 0
    return out.clip(0, 255).astype(np.uint8)


def reduce_medoid(a, k):
    """Redução a 1/k: cada pixel novo é UM dos pixels opacos do bloco k x k original (o mais perto da média dos
    opacos), opaco se metade ou mais do bloco for opaca. Nenhuma cor nova, nenhuma mistura (half_medoid com k = 2)."""
    h, w = a.shape[0] // k * k, a.shape[1] // k * k
    a = a[:h, :w].astype(np.int64)
    n = k * k
    b = a.reshape(h // k, k, w // k, k, 4).transpose(0, 2, 1, 3, 4).reshape(h // k, w // k, n, 4)
    op = b[..., 3] >= 128
    cnt = np.maximum(op.sum(-1, keepdims=True), 1)
    mean = (b[..., :3] * op[..., None]).sum(2) / cnt
    d = ((b[..., :3] - mean[:, :, None, :]) ** 2).sum(-1)
    d = np.where(op, d, 1e18)
    idx = d.argmin(-1)
    out = np.take_along_axis(b, idx[..., None, None].repeat(4, -1), 2)[:, :, 0, :].copy()
    keep = op.sum(-1) * 2 >= n
    out[..., 3] = np.where(keep, 255, 0)
    out[~keep] = 0
    return out.clip(0, 255).astype(np.uint8), idx


def components8(mask):
    """[(n_pixels, (x, y, w, h), label)] e a imagem de rótulos (-1 = vazio)."""
    h, w = mask.shape
    lab = np.full((h, w), -1, np.int32)
    out = []
    for y, x in zip(*np.nonzero(mask)):
        if lab[y, x] >= 0:
            continue
        k = len(out)
        lab[y, x] = k
        q = deque([(y, x)])
        n, x0, x1, y0, y1 = 0, x, x, y, y
        while q:
            cy, cx = q.popleft()
            n += 1
            x0, x1, y0, y1 = min(x0, cx), max(x1, cx), min(y0, cy), max(y1, cy)
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    ny, nx = cy + dy, cx + dx
                    if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and lab[ny, nx] < 0:
                        lab[ny, nx] = k
                        q.append((ny, nx))
        out.append((n, (int(x0), int(y0), int(x1 - x0 + 1), int(y1 - y0 + 1)), k))
    return out, lab


def flood(seed, allowed):
    """Pixels de `allowed` ligados (4 vizinhos) a algum pixel de `seed`."""
    reach = seed & allowed
    while True:
        g = reach.copy()
        g[1:, :] |= reach[:-1, :]
        g[:-1, :] |= reach[1:, :]
        g[:, 1:] |= reach[:, :-1]
        g[:, :-1] |= reach[:, 1:]
        g &= allowed
        if (g == reach).all():
            return reach
        reach = g


def chebyshev_distance(seed):
    """Distância (8 vizinhos, em pixels) de cada pixel até o pixel mais perto de `seed`."""
    h, w = seed.shape
    dist = np.full((h, w), 10 ** 6, np.int64)
    dist[seed] = 0
    cur = seed.copy()
    d = 0
    while not cur.all() and d < max(h, w):
        d += 1
        g = cur.copy()
        g[1:, :] |= cur[:-1, :]
        g[:-1, :] |= cur[1:, :]
        g[:, 1:] |= cur[:, :-1]
        g[:, :-1] |= cur[:, 1:]
        g[1:, 1:] |= cur[:-1, :-1]
        g[:-1, :-1] |= cur[1:, 1:]
        g[1:, :-1] |= cur[:-1, 1:]
        g[:-1, 1:] |= cur[1:, :-1]
        dist[g & ~cur] = d
        cur = g
    return dist


def pix_diff(a, b):
    return np.abs(a[..., :3].astype(np.int64) - b[..., :3].astype(np.int64)).sum(-1)


def seam_vertical(cost):
    """Caminho de cima a baixo (uma coluna por linha, passo de no máximo 1) de menor custo somado."""
    h, w = cost.shape
    acc = cost.astype(np.float64).copy()
    back = np.zeros((h, w), np.int64)
    for y in range(1, h):
        for x in range(w):
            lo, hi = max(0, x - 1), min(w, x + 2)
            j = int(np.argmin(acc[y - 1, lo:hi])) + lo
            back[y, x] = j
            acc[y, x] += acc[y - 1, j]
    path = np.zeros(h, np.int64)
    path[-1] = int(np.argmin(acc[-1]))
    for y in range(h - 1, 0, -1):
        path[y - 1] = back[y, path[y]]
    return path, float(acc[-1].min())


def wrap_horizontal(region, x0, width, ov):
    """Faixa de `width` colunas a partir de x0 (todas as linhas de `region`) que emenda consigo mesma na horizontal:
    as últimas `ov` colunas viram, depois de um corte mínimo, as colunas que vêm logo ANTES de x0 na fonte
    (a coluna final passa a ser a vizinha natural da primeira). Precisa de x0 >= ov."""
    t = region[:, x0:x0 + width].copy()
    alt = region[:, x0 - ov:x0]
    over = t[:, width - ov:]
    path, cost = seam_vertical(pix_diff(over, alt))
    for y in range(t.shape[0]):
        c = path[y]
        t[y, width - ov + c:] = alt[y, c:]
    return t, cost


def wrap_both(region, x0, y0, size, ov):
    """Ladrilho size x size que emenda consigo mesmo nos dois sentidos (ver wrap_horizontal)."""
    tall, c1 = wrap_horizontal(region[y0 - ov:y0 + size], x0, size, ov)
    t = tall[ov:].copy()
    alt = tall[:ov]
    over = t[size - ov:]
    path, c2 = seam_vertical(pix_diff(over, alt).T)
    for x in range(size):
        r = path[x]
        t[size - ov + r:, x] = alt[r:, x]
    return t, c1 + c2


def patch_inside(base, donor, margin, ov):
    """Troca o miolo de `base` pelo de `donor` (mesmo tamanho) com 4 cortes mínimos; as bordas de `base` ficam
    iguais (variantes do tile cheio que encaixam com todas as outras)."""
    n = base.shape[0]
    d = pix_diff(base, donor)
    left, _ = seam_vertical(d[:, margin:margin + ov])
    right, _ = seam_vertical(d[:, n - margin - ov:n - margin])
    top, _ = seam_vertical(d[margin:margin + ov, :].T)
    bot, _ = seam_vertical(d[n - margin - ov:n - margin, :].T)
    out = base.copy()
    for y in range(n):
        for x in range(n):
            if margin + left[y] <= x < n - margin - ov + right[y] and margin + top[x] <= y < n - margin - ov + bot[x]:
                out[y, x] = donor[y, x]
    return out
