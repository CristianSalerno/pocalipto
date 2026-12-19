# Clasifica cada píxel de las vistas de la hoja en zonas (piel, remera, short, mochila...) para medir siluetas.
import numpy as np, colorsys, sys
from PIL import Image
from scipy import ndimage as ndi
HOJA = 'referencias/hoja.webp'
CAJAS = {'frente': (40, 77, 370, 705), 'tres_cuartos': (400, 78, 693, 707),
         'derecha': (723, 79, 950, 706), 'espalda': (978, 78, 1305, 706)}
CLASES = ['fondo', 'linea', 'piel', 'remera', 'short', 'media', 'zapa', 'pelo', 'mochila', 'rojo']
COLOR = {'fondo': (255, 255, 255), 'linea': (0, 0, 0), 'piel': (230, 170, 140), 'remera': (235, 225, 200),
         'short': (80, 78, 68), 'media': (60, 60, 60), 'zapa': (140, 120, 100), 'pelo': (70, 50, 40),
         'mochila': (110, 110, 60), 'rojo': (170, 60, 60)}

def etiquetar(nombre):
    im = Image.open(HOJA).convert('RGB').crop(CAJAS[nombre])
    a = np.asarray(im).astype(float) / 255
    h, w, _ = a.shape
    mx, mn = a.max(2), a.min(2)
    v = mx; s = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    hue = np.zeros_like(v)
    for i in range(h):
        for j in range(w):
            hue[i, j] = colorsys.rgb_to_hsv(r[i, j], g[i, j], b[i, j])[0] * 360
    lab = np.zeros((h, w), int)
    fondo = (v > 0.80) & (s < 0.10) & ((b >= r - 0.02))  # blanco y gris azulado de las rayas
    lab[:] = 1  # linea por defecto
    lab[(v > 0.70) & (s < 0.22) & (hue < 60) & ~fondo] = 3                 # remera crema
    lab[(s >= 0.22) & (v > 0.55) & ((hue < 32) | (hue > 340))] = 2          # piel
    lab[(s >= 0.35) & (v > 0.35) & ((hue < 12) | (hue > 340)) & (r > 0.5)] = 9  # rojo del d20
    lab[(hue >= 32) & (hue < 75) & (s >= 0.22) & (v > 0.28) & (v <= 0.75)] = 8  # mochila oliva
    lab[(v <= 0.45) & (v > 0.22) & (s < 0.22)] = 4                          # short / gris oscuro
    lab[fondo] = 0
    return a, lab

if __name__ == '__main__':
    for n in CAJAS:
        a, lab = etiquetar(n)
        out = np.zeros(lab.shape + (3,), np.uint8)
        for i, c in enumerate(CLASES):
            out[lab == i] = COLOR[c]
        Image.fromarray(out).resize((lab.shape[1] * 2, lab.shape[0] * 2), Image.NEAREST).save(f'trabajo/etiquetas_{n}.png')
        np.save(f'trabajo/etiquetas_{n}.npy', lab)
        print(n, lab.shape)
