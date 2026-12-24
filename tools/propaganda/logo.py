#!/usr/bin/env python3
"""EL TÍTULO DEL JUEGO: letras propias, geométricas y rectas (nada de fuentes ni deformaciones), con un solo
guiño cada una. Hay cuatro versiones y una es la elegida (ELEGIDA). Uso:
    python3 tools/propaganda/logo.py [hoja.jpg]
La elegida va a assets/propaganda/logo.png y las otras tres a _referencias/logo/ (mismo tamaño: para cambiar de
logo basta con cambiar ELEGIDA, o copiar el PNG encima)."""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import distance_transform_edt, gaussian_filter

from afiches import CREMA, LETRA, RAIZ, SALIDA
from cirilico import mascara

ELEGIDA = "estrella"
W, H, K = 1400, 520, 3
ROJO, NEGRO = (190, 40, 30), (24, 19, 18)
G = 50                                   # grueso de los palos


class Pieza:
    """Una máscara de todo el logo donde se suma y se resta. Coordenadas en píxeles del logo terminado."""
    def __init__(self):
        self.m = Image.new("L", (W * K, H * K), 0)
        self.d = ImageDraw.Draw(self.m)

    def pol(self, pts, c=255):
        self.d.polygon([(x * K, y * K) for x, y in pts], fill=c)

    def rec(self, x0, y0, x1, y1, c=255):
        self.d.rectangle([x0 * K, y0 * K, x1 * K - 1, y1 * K - 1], fill=c)

    def red(self, x0, y0, x1, y1, r, c=255, esq=(True, True, True, True)):
        # esq: qué esquinas van redondas (arriba izquierda, arriba derecha, abajo derecha, abajo izquierda)
        self.rec(x0 + r, y0, x1 - r, y1, c); self.rec(x0, y0 + r, x1, y1 - r, c)
        for si, cx, cy, ex, ey in ((esq[0], x0 + r, y0 + r, x0, y0), (esq[1], x1 - r, y0 + r, x1, y0),
                                   (esq[2], x1 - r, y1 - r, x1, y1), (esq[3], x0 + r, y1 - r, x0, y1)):
            if si:
                self.d.ellipse([(cx - r) * K, (cy - r) * K, (cx + r) * K - 1, (cy + r) * K - 1], fill=c)
            else:
                self.rec(min(cx, ex), min(cy, ey), max(cx, ex), max(cy, ey), c)

    def cir(self, x, y, r, c=255):
        self.d.ellipse([(x - r) * K, (y - r) * K, (x + r) * K, (y + r) * K], fill=c)

    def estrella(self, x, y, r, c=255):
        self.pol([(x + math.cos(math.radians(i * 36 - 90)) * r * (1 if i % 2 == 0 else .4),
                   y + math.sin(math.radians(i * 36 - 90)) * r * (1 if i % 2 == 0 else .4)) for i in range(10)], c)

    def np(self):
        return np.asarray(self.m).astype(np.float32) / 255


# --- Las letras. Todas van de y0 (techo) a y1 (suelo), sin nada inclinado ni torcido.
def letra(p, l, x, y0, y1, an, g=G, r=62, pie=30):
    a = y1 - y0
    f = g * .9                           # las barras, apenas más finas que los palos: así se ven iguales
    if l == "P":
        b = y0 + a * .62; r = min(r, (b - y0) / 2)
        p.red(x, y0, x + an, b, r, esq=(False, True, True, False))
        p.red(x + g, y0 + f, x + an - g, b - f, max(4, min(r - g + 4, (b - y0) / 2 - f)), 0, (False, True, True, False))
        p.rec(x, y0, x + g, y1)
    elif l in "OC":
        p.red(x, y0, x + an, y1, r); p.red(x + g, y0 + f, x + an - g, y1 - f, max(6, r - g + 4), 0)
        if l == "C":
            p.rec(x + an - g - 2, y0 + a * .345, x + an + 2, y1 - a * .345, 0)
    elif l == "L":
        p.rec(x, y0, x + g, y1); p.rec(x, y1 - f, x + an, y1)
    elif l == "I":
        p.rec(x, y0, x + g, y1)
    elif l == "T":
        p.rec(x, y0, x + an, y0 + f); p.rec(x + an / 2 - g / 2, y0, x + an / 2 + g / 2, y1)
    elif l == "Λ":                       # la A sin travesaño
        t = g * .62; m = x + an / 2; q = g * 1.09
        p.pol([(m - t, y0), (m + t, y0), (x + an, y1), (x + an - q, y1), (m, y0 + a * .26), (x + q, y1), (x, y1)])
    elif l == "Д":                       # la A rusa: la D cirílica, con patitas
        b = y1 - f; m = g * .16
        p.pol([(x + an * .27, y0), (x + an - 14, y0), (x + an - 14, b + 2), (x + 10, b + 2)])
        p.pol([(x + an * .27 + g * .72, y0 + f), (x + an - 14 - g, y0 + f), (x + an - 14 - g, b), (x + 10 + g * 1.02, b)], 0)
        p.rec(x - m, b, x + an + m, y1); p.rec(x - m, b, x - m + g * .72, y1 + pie); p.rec(x + an + m - g * .72, b, x + an + m, y1 + pie)


def palabra(texto, x, y0, y1, anchos, huecos, g=G, r=62, salta=(), pie=30):
    """Devuelve (máscara, [(x, ancho) de cada letra])."""
    todo, sitios = np.zeros((H * K, W * K), np.float32), []
    for i, l in enumerate(texto):
        if i not in salta:
            p = Pieza(); letra(p, l, x, y0, y1, anchos[i], g, r, pie); todo = np.maximum(todo, p.np())
        sitios.append((x, anchos[i])); x += anchos[i] + (huecos[i] if i < len(huecos) else 0)
    return todo, sitios


def lema(texto, x0, x1, y, alto, aire=.42):
    """El renglón de abajo, en Russo One, repartido de punta a punta entre x0 y x1."""
    trozos = [None if c == " " else mascara(c, LETRA) for c in texto]
    ref = mascara("H", LETRA).height
    k = alto * K / ref
    trozos = [t if t is None else t.resize((max(1, int(t.width * k)), max(1, int(t.height * k))), Image.LANCZOS) for t in trozos]
    esp = alto * K * aire * 1.5
    libre = (x1 - x0) * K - sum(esp if t is None else t.width for t in trozos)
    paso = libre / (len(trozos) - 1)
    m = Image.new("L", (W * K, H * K), 0); x = x0 * K
    for t in trozos:
        if t is not None:
            m.paste(255, (int(x), int(y * K + (alto * K - t.height) / 2)), t)
        x += (esp if t is None else t.width) + paso
    return np.asarray(m).astype(np.float32) / 255


class Logo:
    def __init__(self):
        self.img = np.zeros((H * K, W * K, 3), np.float32); self.alfa = np.zeros((H * K, W * K), np.float32)

    def pinta(self, m, color):
        m = np.clip(m, 0, 1)
        a = m + self.alfa * (1 - m)
        self.img = (np.array(color, np.float32) * m[..., None] + self.img * (self.alfa * (1 - m))[..., None]) / np.maximum(a, 1e-4)[..., None]
        self.alfa = a

    def borde(self, m, ancho, color=NEGRO):
        """Filo oscuro parejo alrededor: es lo que deja leer el logo sobre fondos claros."""
        self.pinta(np.clip(ancho * K - distance_transform_edt(m < .5) + .5, 0, 1), color)

    def imagen(self, gasto=.05, semilla=5):
        r = np.random.RandomState(semilla)          # desgaste mínimo: tinta apenas despareja
        n = np.asarray(Image.fromarray(r.rand(H // 5, W // 5).astype(np.float32)).resize((W * K, H * K), Image.BICUBIC))
        img = self.img * (1 - gasto + gasto * gaussian_filter(n, 2))[..., None]
        s = np.dstack([np.clip(img, 0, 255), self.alfa * 255]).astype(np.uint8)
        # Se achica con el color multiplicado por la transparencia, para que no queden orillas raras
        s = Image.fromarray(s, "RGBA"); s = s.crop(s.getchannel("A").getbbox()).convert("RGBa")
        # Ocupa todo el ancho y arranca en el borde izquierdo: así queda alineado con los botones del menú
        k = min(W / s.width, H / s.height); s = s.resize((int(s.width * k), int(s.height * k)), Image.LANCZOS)
        o = Image.new("RGBa", (W, H), (0, 0, 0, 0)); o.paste(s, (0, (H - s.height) // 2))
        return o.convert("RGBA")


def centrado(anchos, huecos):
    return (W - sum(anchos) - sum(huecos)) / 2


def estrella():
    """1. La A es una Λ y la estrella roja hace de travesaño."""
    an = [142, 158, 144, 194, 116, G, 142, 138, 158]
    hu = [18, 20, 6, 10, 16, 24, 2, 4]
    x = centrado(an, hu); y0, y1 = 58, 344
    m, s = palabra("POCΛLIPTO", x, y0, y1, an, hu)
    e = Pieza(); ax, aa = s[3]; e.estrella(ax + aa / 2, y1 - 52, 56)
    faja = Pieza(); fin = s[8][0] + s[8][1]; faja.rec(x, 378, fin, 458)
    l = Logo(); todo = np.maximum(np.maximum(m, e.np()), faja.np())
    l.borde(todo, 11); l.pinta(m, CREMA); l.pinta(faja.np(), ROJO)
    l.borde(e.np(), 6); l.pinta(e.np(), ROJO)
    l.pinta(lema("REAL COMMUNISM", x + 250, fin - 250, 396, 44), CREMA)
    p = Pieza()
    for a, b in ((x + 28, x + 216), (fin - 216, fin - 28)):
        p.rec(a, 414, b, 422)
    l.pinta(p.np(), CREMA)
    return l.imagen()


def placa():
    """2. Placa roja de fábrica con la A rusa (Д): las patas bajan y separan REAL de COMMUNISM."""
    an = [128, 140, 128, 164, 104, 46, 128, 126, 140]
    hu = [18, 20, 20, 24, 18, 22, 6, 6]
    x = centrado(an, hu); y0, y1 = 96, 320; ya, alto = 356, 46
    m, s = palabra("POCДLIPTO", x, y0, y1, an, hu, 46, 56, pie=ya + alto - y1)
    fin = s[8][0] + s[8][1]
    f = Pieza(); f.red(x - 50, 46, fin + 50, 452, 18)
    l = Logo(); l.borde(f.np(), 9); l.pinta(f.np(), ROJO)
    c = Pieza(); c.red(x - 37, 59, fin + 37, 439, 9); c.red(x - 31, 65, fin + 31, 433, 5, 0); l.pinta(c.np(), CREMA)
    l.pinta(m, CREMA)
    d0, d1 = s[3][0] - 7, s[3][0] + s[3][1] + 7
    e = Pieza(); e.estrella(x + 25, ya + alto / 2 + 2, 27); e.rec(x + 66, ya + alto / 2 - 4, d0 - 296, ya + alto / 2 + 4); l.pinta(e.np(), CREMA)
    l.pinta(lema("REAL", d0 - 270, d0 - 30, ya, alto), CREMA); l.pinta(lema("COMMUNISM", d1 + 30, fin, ya, alto), CREMA)
    return l.imagen()


def hoz():
    """3. La C es una hoz: filo que se afina arriba y mango abajo."""
    an = [136, 150, 206, 172, 110, G, 136, 132, 150]
    hu = [18, 14, 20, 10, 14, 24, 2, 4]
    x = centrado(an, hu); y0, y1 = 82, 322
    m, s = palabra("POCΛLIPTO", x, y0, y1, an, hu, salta=(2,))
    cx, r = s[2][0] + 118, 120; cy = (y0 + y1) / 2
    h = Pieza(); h.cir(cx, cy, r); h.cir(cx + 27, cy - 15, r - 26, 0)
    h.pol([(cx + 4, cy - 10), (cx + 200, cy - 200), (cx + 200, cy + 62), (cx + 44, cy + 62)], 0)
    mango = Pieza(); mango.pol([(cx + 34, cy + 76), (cx + 62, cy + 54), (cx + 104, cy + 106), (cx + 76, cy + 128)])
    a = Pieza(); ax, aa = s[3]; a.rec(ax + 52, y1 - 84, ax + aa - 52, y1 - 46)
    m = np.maximum(m, a.np()); hz = h.np()
    fin = s[8][0] + s[8][1]
    l = Logo(); t = lema("REAL COMMUNISM", x + 4, fin - 4, 370, 50)
    l.borde(np.maximum.reduce([m, hz, mango.np(), t]), 10)
    l.pinta(m, CREMA); l.pinta(hz, ROJO); l.pinta(mango.np(), ROJO); l.pinta(t, CREMA)
    return l.imagen()


def bloque():
    """4. Escudo en dos pisos: POCA / LIPTO, con la última O hecha sol rojo con estrella."""
    g = 48; y0, y1, y2, y3 = 40, 208, 230, 398
    an1 = [150, 166, 150, 190]; hu1 = [18, 20, 8]
    ancho = sum(an1) + sum(hu1); x = (W - ancho) / 2
    a, _ = palabra("POCΛ", x, y0, y1, an1, hu1, g, 60)
    p = Pieza(); p.rec(x + 512 + 54, y1 - 62, x + ancho - 54, y1 - 30); a = np.maximum(a, p.np())
    an2 = [124, g, 150, 152, 168]; hu2 = [16, 22, 4, 0]; hu2[3] = ancho - sum(an2) - sum(hu2)
    b, s = palabra("LIPTO", x, y2, y3, an2, hu2, g, 60, salta=(4,))
    sol = Pieza(); cx, cy = s[4][0] + 84, (y2 + y3) / 2; sol.cir(cx, cy, 84); st = Pieza(); st.estrella(cx, cy + 3, 56)
    m = np.maximum(a, b); t = lema("REAL COMMUNISM", x, x + ancho, 424, 40)
    l = Logo(); l.borde(np.maximum.reduce([m, sol.np(), t]), 11)
    l.pinta(m, CREMA); l.pinta(sol.np(), ROJO); l.pinta(st.np(), CREMA); l.pinta(t, CREMA)
    return l.imagen()


TODOS = {"estrella": estrella, "placa": placa, "hoz": hoz, "bloque": bloque}


def hoja(logos, archivo):
    """Las cuatro, grandes y chicas, sobre fondo oscuro y claro."""
    o = Image.new("RGB", (1800, 4 * 330), (40, 40, 44))
    for i, (n, im) in enumerate(logos.items()):
        for j, fondo in enumerate(((30, 34, 42), (214, 214, 206))):
            z = Image.new("RGB", (900, 326), fondo)
            for ancho, x, y in ((600, 64, 52), (170, 700, 70), (90, 700, 190)):
                q = im.resize((ancho, ancho * H // W), Image.LANCZOS); z.paste(q, (x, y), q)
            ImageDraw.Draw(z).text((20, 18), str(i + 1), font=ImageFont.truetype(LETRA, 34), fill=(150, 150, 150))
            o.paste(z, (j * 900, i * 330))
    o.resize((1600, o.height * 1600 // o.width), Image.LANCZOS).save(archivo, quality=92)


if __name__ == "__main__":
    logos = {n: f() for n, f in TODOS.items()}
    aparte = os.path.join(RAIZ, "_referencias/logo"); os.makedirs(aparte, exist_ok=True)
    for n, im in logos.items():
        im.save(os.path.join(SALIDA, "logo.png") if n == ELEGIDA else os.path.join(aparte, "logo_%s.png" % n), optimize=True)
    if len(sys.argv) > 1:
        hoja(logos, sys.argv[1])
