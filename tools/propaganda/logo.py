#!/usr/bin/env python3
"""EL TÍTULO DEL JUEGO: letras Russo One que crecen hacia la derecha, con fondo de bloque rojo, una O que es
un engranaje roto y otra que es una estrella. Uso: python3 tools/propaganda/logo.py -> assets/propaganda/logo.png"""
import math
import os

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter

from afiches import CREMA, LETRA, NEGRO, OCRE, ROJO, SALIDA, VINO, estrella, rota
from cirilico import mascara

W, H, K = 1400, 520, 2


class Capa:
    """Máscara con las mismas órdenes que Lienzo, para poder usar estrella()."""
    def __init__(self):
        self.m = Image.new("L", (W * K, H * K), 0)
        self.d = ImageDraw.Draw(self.m)

    def pol(self, pts, c):
        self.d.polygon([(x * K, y * K) for x, y in pts], fill=c)

    def cir(self, x, y, r, c):
        self.d.ellipse([(x - r) * K, (y - r) * K, (x + r) * K, (y + r) * K], fill=c)


def techo(x):
    return 118 - 78 * (x / W)            # la línea de arriba sube


def suelo(x):
    return 352 + 6 * (x / W)


def deforma(m, x0, ancho):
    """Mete la letra entre el techo y el suelo inclinados."""
    c = Capa()
    a, b = [(x0, techo(x0)), (x0 + ancho, techo(x0 + ancho))], [(x0, suelo(x0)), (x0 + ancho, suelo(x0 + ancho))]
    y0 = int(min(p[1] for p in a) * K); y1 = int(max(p[1] for p in b) * K); w = int(ancho * K)
    m = np.asarray(m.resize((w, y1 - y0), Image.LANCZOS)).astype(np.float32)
    sal = np.zeros((y1 - y0, w), np.float32)
    filas = np.arange(y1 - y0)
    for i in range(w):
        t = techo(x0 + i / K) * K - y0; s = suelo(x0 + i / K) * K - y0
        sal[:, i] = np.interp((filas - t) / (s - t) * (y1 - y0), filas, m[:, i], left=0, right=0)
    c.m.paste(Image.fromarray(np.clip(sal, 0, 255).astype(np.uint8)), (int(x0 * K), y0))
    return np.asarray(c.m).astype(np.float32) / 255


def main():
    letras, x, piezas = "POCALIPTO", 60, []
    anchos = [146, 176, 138, 150, 126, 56, 142, 132, 190]
    hueco = (W - 120 - sum(anchos)) / 8
    engr = estr = None
    for i, (l, a) in enumerate(zip(letras, anchos)):
        cx = x + a / 2
        if i == 1:                       # engranaje roto con estrella
            c = Capa(); cy, r = (techo(cx) + suelo(cx)) / 2 + 12, 104
            for j in range(10):
                if j in (1, 2):
                    continue
                ang = j * math.pi / 5 + 0.1
                c.pol([(cx + math.cos(ang + d) * q, cy + math.sin(ang + d) * q) for d, q in ((-.2, 78), (-.14, r), (.14, r), (.2, 78))], 255)
            c.cir(cx, cy, 86, 255); c.cir(cx, cy, 50, 0)
            c.pol([(cx + 34, cy - 40), (cx + 120, cy - 96), (cx + 104, cy - 34), (cx + 62, cy - 28)], 0)   # el mordisco
            estrella(c, cx - 2, cy + 2, 40, 255)
            piezas.append(np.asarray(c.m).astype(np.float32) / 255)
        elif i == 8:                     # la última O: aro con estrella que se sale
            m = deforma(mascara("O", LETRA), x, a)
            c = Capa(); estrella(c, cx, (techo(cx) + suelo(cx)) / 2 + 4, 92, 255, -8)
            estr = np.asarray(c.m).astype(np.float32) / 255
            piezas.append(m)
        else:
            piezas.append(deforma(mascara(l, LETRA), x, a))
        x += a + hueco
    cara = np.max(piezas, axis=0)
    todo = np.maximum(cara, estr)

    r = np.random.RandomState(5)
    h, w = cara.shape
    ruido = lambda q: np.asarray(Image.fromarray(r.rand(h // q + 2, w // q + 2).astype(np.float32)).resize((w, h), Image.BICUBIC))
    gasto = np.clip((ruido(10) * .6 + ruido(44) * .55 - .78) * 5 + gaussian_filter(r.normal(0, 1, (h, w)), .8) * .5, 0, 1)

    img, alfa = np.zeros((h, w, 3), np.float32), np.zeros((h, w), np.float32)

    def pinta(mas, color, f=1.0):
        nonlocal img, alfa
        mas = np.clip(mas * f, 0, 1)
        img = img * (1 - mas[..., None]) + np.array(color, np.float32) * mas[..., None]
        alfa = np.maximum(alfa, mas)

    def corre(m, dx, dy):
        return np.roll(np.roll(m, dx, 1), dy, 0)
    bulto = todo.copy()
    for i in range(2, 34, 2):            # canto de bloque hacia abajo a la derecha
        bulto = np.maximum(bulto, corre(todo, int(i * .8), i))
    pinta(np.clip(gaussian_filter(np.maximum(bulto, corre(bulto, 0, 10)), 9) * 1.8, 0, 1), (12, 8, 7), .75)
    pinta(bulto, VINO)
    media = todo.copy()
    for i in range(2, 16, 2):
        media = np.maximum(media, corre(todo, int(i * .8), i))
    pinta(media, ROJO)
    pinta(cara, CREMA)
    pinta(estr, ROJO)
    borde = np.clip(estr - gaussian_filter(estr, 3) * .98, 0, 1)
    pinta(borde, OCRE, 1.4)

    # la faja roja inclinada con el lema
    faja = Image.new("L", (w, h), 0)
    ImageDraw.Draw(faja).polygon([(p * K, q * K) for p, q in [(60, 416), (1352, 398), (1318, 486), (92, 494)]], fill=255)
    f = np.asarray(faja).astype(np.float32) / 255
    pinta(corre(f, 10, 12), (20, 14, 12), .9); pinta(f, ROJO)
    lema = mascara("EL VERDADERO COMUNISMO", LETRA).resize((1000 * K, 48 * K), Image.LANCZOS)
    c = Image.new("L", (w, h), 0); c.paste(lema, (200 * K, 422 * K))
    c = c.transform((w, h), Image.AFFINE, (1, 0, 0, .009, 1, -.009 * 700 * K), Image.BICUBIC)
    pinta(np.asarray(c).astype(np.float32) / 255, CREMA)
    for cx, cy in ((142, 455), (1264, 443)):
        s = Capa(); estrella(s, cx, cy, 27, 255); pinta(np.asarray(s.m).astype(np.float32) / 255, OCRE)

    img = img * (1 - gasto[..., None] * .5 * np.maximum(cara, f)[..., None]) + np.array((70, 44, 34), np.float32) * (gasto * .5 * np.maximum(cara, f))[..., None]
    img *= (0.93 + 0.12 * ruido(60))[..., None]
    sal = np.dstack([np.clip(img, 0, 255), alfa * 255]).astype(np.uint8)
    Image.fromarray(sal, "RGBA").resize((W, H), Image.LANCZOS).save(os.path.join(SALIDA, "logo.png"), optimize=True)


main()
