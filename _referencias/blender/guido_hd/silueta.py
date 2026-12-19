# Superpone la silueta de la hoja (rojo) y la del render (azul), a la misma altura y centradas.
#   silueta.py <ronda> -> rondas/<n>/silueta.png
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

n = sys.argv[1]
ALTO = 600
VISTAS = [('frente', 'frente'), ('derecha', 'costado'), ('espalda', 'espalda')]


def mascara_ref(nombre):
    lab = np.load(f'trabajo/etiquetas_{nombre}.npy')
    m = ndi.binary_fill_holes(ndi.binary_closing(lab != 0, iterations=2))
    return m


def mascara_render(ruta):
    a = np.asarray(Image.open(ruta).convert('RGBA'))[..., 3] > 30
    return a


def normalizar(m):
    ys, xs = np.nonzero(m)
    c = m[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    k = ALTO / c.shape[0]
    im = Image.fromarray((c * 255).astype(np.uint8)).resize((max(1, int(c.shape[1] * k)), ALTO))
    return np.asarray(im) > 127


tiras = []
for ref, ren in VISTAS:
    a = normalizar(mascara_ref(ref))
    b = normalizar(mascara_render(f'rondas/{n}/r_{ren}.png'))
    w = max(a.shape[1], b.shape[1]) + 20
    out = np.full((ALTO, w, 3), 255, np.uint8)
    oa = (w - a.shape[1]) // 2
    ob = (w - b.shape[1]) // 2
    A = np.zeros((ALTO, w), bool); A[:, oa:oa + a.shape[1]] = a
    Bm = np.zeros((ALTO, w), bool); Bm[:, ob:ob + b.shape[1]] = b
    out[A & ~Bm] = (230, 80, 70)
    out[Bm & ~A] = (70, 110, 230)
    out[A & Bm] = (200, 200, 200)
    for y in range(0, ALTO, 60):
        out[y, :] = (150, 150, 150)
    tiras.append(out)
Image.fromarray(np.concatenate(tiras, 1)).save(f'rondas/{n}/silueta.png')
print('ok')
