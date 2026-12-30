#!/usr/bin/env python3
"""AFICHES DE PROPAGANDA (23/12/2026): 24 verticales, 12 vallas y 4 pancartas, dibujados por código.
Todo es nuestro: figuras geométricas de aire constructivista + nuestra letra Pocalipto Plan (tools/letras).
Uso: python3 tools/propaganda/afiches.py   ->  assets/propaganda/{afiches,vallas,pancartas}.jpg
Las roturas, la mugre y el mojado los pone el juego (scripts/3d/propaganda/afiche.gdshader)."""
import math
import os
import random

import numpy as np
from scipy.ndimage import gaussian_filter
from PIL import Image, ImageDraw, ImageFont

from cirilico import mascara

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.join(AQUI, "..", "..")
LETRA = os.path.join(RAIZ, "assets/fuentes/Pocalipto-Plan.ttf")
SALIDA = os.path.join(RAIZ, "assets/propaganda")

ROJO, CREMA, OCRE = (168, 38, 28), (230, 217, 184), (201, 143, 43)
VERDE, CELESTE, GRIS = (95, 122, 99), (143, 176, 181), (141, 138, 130)
OXIDO, NEGRO, VINO = (122, 68, 38), (30, 26, 23), (108, 22, 18)
BRILLO = (178, 214, 92)


class Lienzo:
    """Mide siempre `ancho` x `alto` unidades; se dibuja a doble tamaño y se reduce."""

    def __init__(self, ancho, alto, px, fondo):
        self.w, self.h = ancho, alto
        self.k = px * 2.0 / ancho
        self.im = Image.new("RGB", (int(px * 2), int(round(alto * self.k))), fondo)
        self.d = ImageDraw.Draw(self.im)

    def p(self, pts):
        return [(x * self.k, y * self.k) for x, y in pts]

    def pol(self, pts, c):
        self.d.polygon(self.p(pts), fill=c)

    def rec(self, x, y, w, h, c, giro=0.0):
        self.pol(rota([(x, y), (x + w, y), (x + w, y + h), (x, y + h)], giro, x + w / 2, y + h / 2), c)

    def cir(self, x, y, r, c, ry=None):
        ry = ry or r
        self.d.ellipse([(x - r) * self.k, (y - ry) * self.k, (x + r) * self.k, (y + ry) * self.k], fill=c)

    def aro(self, x, y, r, g, c):
        self.d.ellipse([(x - r) * self.k, (y - r) * self.k, (x + r) * self.k, (y + r) * self.k], outline=c, width=int(g * self.k))

    def lin(self, pts, g, c):
        self.d.line(self.p(pts), fill=c, width=max(1, int(g * self.k)), joint="curve")
        for x, y in (pts[0], pts[-1]):
            self.cir(x, y, g / 2, c)

    # --- letra: cada renglón se estira hasta llenar el ancho (como los carteles de tipos móviles)
    def renglon(self, texto, x, y, ancho, alto, c, sombra=None, inclina=0.0, centrado=False):
        m = mascara(texto, LETRA)
        w = min(ancho, alto * m.width / m.height * 1.7)   # se deja estirar, no aplastar del todo
        if centrado:
            x += (ancho - w) / 2
        m = m.resize((max(1, int(w * self.k)), max(1, int(alto * self.k))), Image.LANCZOS)
        if inclina:
            t = math.tan(math.radians(inclina))
            extra = int(abs(t) * m.width)
            m = m.transform((m.width, m.height + extra), Image.AFFINE,
                            (1, 0, 0, t, 1, -extra if t > 0 else 0), Image.BICUBIC)
            y -= extra / self.k if t > 0 else 0
        px, py = int(x * self.k), int(y * self.k)
        if sombra:
            s = int(max(3, alto * 0.05) * self.k)
            for i in range(1, s, 2):
                self.im.paste(sombra, (px + i, py + i), m)
        self.im.paste(c, (px, py), m)

    def bloque(self, lineas, x, y, ancho, alto, c, sombra=None, inclina=0.0, hueco=0.12, centrado=False):
        """Reparte el alto entre las líneas según lo largas que son (la corta, más alta)."""
        f = ImageFont.truetype(LETRA, 100)
        altos = [min(1.25, 9.0 / max(3, f.getlength(t) / 50.0)) for t in lineas]
        total = sum(altos) * (1 + hueco)
        for t, a in zip(lineas, altos):
            h = alto * a / total
            self.renglon(t, x, y, ancho, h, c, sombra, inclina, centrado)
            y += h * (1 + hueco)


def rota(pts, g, cx, cy):
    if not g:
        return pts
    a = math.radians(g)
    return [(cx + (x - cx) * math.cos(a) - (y - cy) * math.sin(a), cy + (x - cx) * math.sin(a) + (y - cy) * math.cos(a)) for x, y in pts]


def mezcla(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


# ------------------------------------------------------------------ figuras

def rayos(l, cx, cy, n, c, giro=0.0, r=3000):
    for i in range(n):
        a = (i + giro) * 2 * math.pi / n
        b = a + math.pi / n
        l.pol([(cx, cy), (cx + math.cos(a) * r, cy + math.sin(a) * r), (cx + math.cos(b) * r, cy + math.sin(b) * r)], c)


def estrella(l, x, y, r, c, giro=0.0, r2=0.4):
    pts = []
    for i in range(10):
        a = math.radians(giro - 90 + i * 36)
        q = r if i % 2 == 0 else r * r2
        pts.append((x + math.cos(a) * q, y + math.sin(a) * q))
    l.pol(pts, c)


def engranaje(l, x, y, r, c, hueco, dientes=12, roto=0):
    pts = []
    for i in range(dientes):
        a = i * 2 * math.pi / dientes
        s = math.pi / dientes
        q = r * 0.8 if i < roto else r
        for da, rr in ((-0.55, 0.8), (-0.38, q / r), (0.38, q / r), (0.55, 0.8)):
            pts.append((x + math.cos(a + da * s) * r * rr, y + math.sin(a + da * s) * r * rr))
    l.pol(pts, c)
    l.cir(x, y, r * 0.42, hueco)


def fabrica(l, x, y, e, c, humo=None, ventanas=None):
    """Tejado en sierra y tres chimeneas. (x, y) = esquina de abajo a la izquierda."""
    for i, h in enumerate((420, 520, 360)):
        cx = x + (40 + i * 90) * e
        l.pol([(cx, y), (cx + 12 * e, y - h * e), (cx + 42 * e, y - h * e), (cx + 54 * e, y)], c)
        if humo:
            for j in range(6):
                l.cir(cx + (30 + j * 38 + j * j * 4) * e, y - (h + 22 + j * 34) * e, (20 + j * 11) * e, humo)
    for i in range(4):
        a = x + (290 + i * 105) * e
        l.pol([(a, y), (a, y - 230 * e), (a + 105 * e, y - 150 * e), (a + 105 * e, y)], c)
        if ventanas:
            for j in range(2):
                l.rec(a + (20 + j * 40) * e, y - 105 * e, 24 * e, 42 * e, ventanas)


def torre(l, x, y, e, c, sombra, vapor=None, grieta=None):
    """Torre de enfriamiento de la planta. (x, y) = centro de la base."""
    def borde(t):
        return 150 - 118 * t + 84 * t * t if t < 0.75 else 150 - 118 * t + 84 * t * t + (t - 0.75) * 30
    iz, de, med = [], [], []
    for i in range(21):
        t = i / 20
        w = borde(t) * e
        iz.append((x - w, y - 400 * t * e))
        de.append((x + w, y - 400 * t * e))
        med.append((x + w * 0.25, y - 400 * t * e))
    if vapor:
        for j in range(8):
            l.cir(x + (math.sin(j * 1.9) * 60 + j * 16) * e, y - (430 + j * 48) * e, (90 + j * 15) * e, vapor)
    l.pol(iz + de[::-1], c)
    l.pol(med + de[::-1], sombra)
    l.cir(x, y - 400 * e, borde(1) * e, sombra, 13 * e)
    if grieta:
        l.pol([(x - 20 * e, y - 400 * e), (x + 34 * e, y - 400 * e), (x + 4 * e, y - 300 * e), (x + 26 * e, y - 280 * e),
               (x - 30 * e, y - 130 * e), (x - 8 * e, y - 270 * e), (x - 34 * e, y - 290 * e)], grieta)


def espiga(l, x, y, e, c, giro=0.0):
    pts = lambda q: rota(q, giro, x, y)
    l.pol(pts([(x - 5 * e, y), (x + 5 * e, y), (x + 3 * e, y - 400 * e), (x - 3 * e, y - 400 * e)]), c)
    for i in range(8):
        yy = y - (190 + i * 30) * e
        for s in (-1, 1):
            l.pol(pts([(x, yy), (x + s * 30 * e, yy - 26 * e), (x + s * 36 * e, yy - 62 * e), (x + s * 6 * e, yy - 30 * e)]), c)
    l.pol(pts([(x, y - 400 * e), (x + 15 * e, y - 440 * e), (x, y - 490 * e), (x - 15 * e, y - 440 * e)]), c)


def puno(l, x, y, e, piel, sombra, manga, giro=0.0):
    """Puño en alto. (x, y) = base de la manga."""
    q = lambda pts: rota([(x + a * e, y - b * e) for a, b in pts], giro, x, y)
    l.pol(q([(-95, 0), (95, 0), (80, 250), (-80, 250)]), manga)
    l.pol(q([(-100, 225), (100, 225), (96, 285), (-96, 285)]), mezcla(manga, NEGRO, 0.35))
    l.pol(q([(-62, 270), (62, 270), (92, 380), (-86, 380)]), sombra)
    l.pol(q([(-118, 370), (112, 350), (122, 560), (96, 590), (-104, 590), (-124, 560)]), piel)
    for i in range(4):
        a = -112 + i * 57
        l.pol(q([(a, 585), (a + 4, 470), (a + 48, 470), (a + 52, 585), (a + 38, 612), (a + 14, 612)]), mezcla(piel, (255, 255, 255), 0.12))
        l.pol(q([(a + 50, 590), (a + 46, 470), (a + 53, 470), (a + 57, 590)]), sombra)
    l.pol(q([(-124, 470), (-118, 400), (30, 390), (62, 430), (48, 468), (-60, 480)]), piel)
    l.pol(q([(-124, 474), (48, 466), (52, 455), (-60, 462), (-122, 455)]), sombra)


def mano_pide(l, x, y, e, piel, sombra, manga, giro=0.0):
    """Mano abierta, palma arriba, que entra desde la derecha."""
    q = lambda pts: rota([(x + a * e, y + b * e) for a, b in pts], giro, x, y)
    l.pol(q([(330, -40), (900, -90), (900, 200), (340, 130)]), manga)
    l.pol(q([(300, -40), (360, -46), (372, 134), (310, 124)]), mezcla(manga, NEGRO, 0.35))
    l.pol(q([(-10, 40), (120, 0), (310, -20), (310, 110), (150, 140), (20, 110)]), piel)
    for i, (la, b) in enumerate(((-215, -6), (-270, 34), (-250, 78), (-175, 118))):
        l.pol(q([(40, b - 16), (la + 30, b - 24), (la, b - 12), (la, b + 6), (la + 30, b + 14), (60, b + 14)]), mezcla(piel, sombra, i * 0.22))
    l.pol(q([(150, 0), (90, -84), (110, -104), (150, -96), (240, -10)]), piel)
    l.pol(q([(20, 110), (150, 140), (310, 110), (310, 84), (150, 112), (30, 90)]), sombra)


def obrero(l, x, y, e, piel, sombra, ropa, gorra, zombi=False, mira=1):
    """Busto geométrico de perfil tres cuartos con gorra. (x, y) = centro de la base del pecho."""
    s = mira
    q = lambda pts: [(x + a * e * s, y - b * e) for a, b in pts]
    l.pol(q([(-260, 0), (-230, 150), (-110, 215), (100, 215), (225, 140), (260, 0)]), ropa)
    l.pol(q([(20, 215), (100, 215), (225, 140), (260, 0), (60, 0)]), mezcla(ropa, NEGRO, 0.35))
    l.pol(q([(-65, 180), (60, 180), (55, 300), (-70, 300)]), sombra)
    l.pol(q([(-65, 215), (0, 130), (60, 215), (30, 225), (0, 180), (-35, 230)]), mezcla(ropa, CREMA, 0.35))
    l.pol(q([(-112, 300), (-60, 232), (40, 226), (92, 268), (104, 340), (140, 372), (104, 402), (100, 470), (-112, 480)]), piel)
    l.pol(q([(-112, 300), (-60, 232), (-10, 229), (-34, 330), (-40, 474), (-112, 480)]), sombra)
    l.pol(q([(-140, 455), (120, 440), (196, 420), (200, 438), (124, 480), (110, 560), (-60, 590), (-136, 540)]), gorra)
    l.pol(q([(-140, 455), (-40, 450), (-46, 588), (-60, 590), (-136, 540)]), mezcla(gorra, NEGRO, 0.35))
    estrella(l, x + 50 * e * s, y - 515 * e, 30 * e, OCRE)
    if zombi:
        l.cir(x + 58 * e * s, y - 392 * e, 25 * e, CREMA)
        l.cir(x + 64 * e * s, y - 390 * e, 8 * e, NEGRO)
        l.pol(q([(30, 300), (100, 306), (98, 268), (40, 262)]), NEGRO)
        for i in range(4):
            l.pol(q([(36 + i * 16, 302), (48 + i * 16, 302), (42 + i * 16, 286)]), CREMA)
        l.lin(q([(-90, 420), (-50, 350)]), 7 * e, VINO)
        for i in range(3):
            l.lin(q([(-92 + i * 14, 392 - i * 22), (-66 + i * 14, 402 - i * 22)]), 5 * e, VINO)
    else:
        l.pol(q([(36, 404), (92, 410), (92, 422), (30, 424)]), NEGRO)
        l.pol(q([(50, 388), (84, 390), (80, 402), (54, 402)]), NEGRO)
        l.pol(q([(44, 292), (98, 300), (96, 310), (44, 304)]), NEGRO)


def personita(l, x, y, e, c, sombrero=0, encorva=0.0):
    k = encorva * 60
    l.pol([(x - 46 * e, y), (x - 58 * e, y - 170 * e), (x - 34 * e + k * e, y - 225 * e), (x + 34 * e + k * e, y - 225 * e),
           (x + 56 * e, y - 170 * e), (x + 46 * e, y)], c)
    l.rec(x - 36 * e, y - 10 * e, 26 * e, 60 * e, c)
    l.rec(x + 10 * e, y - 10 * e, 26 * e, 60 * e, c)
    cx = x + k * 1.3 * e
    l.cir(cx, y - 262 * e, 34 * e, c, 40 * e)
    if sombrero == 1:
        l.rec(cx - 44 * e, y - 300 * e, 88 * e, 14 * e, c)
        l.rec(cx - 28 * e, y - 336 * e, 56 * e, 40 * e, c)
    elif sombrero == 2:
        l.cir(cx, y - 278 * e, 46 * e, c, 36 * e)
        l.rec(cx - 50 * e, y - 282 * e, 16 * e, 50 * e, c)
        l.rec(cx + 34 * e, y - 282 * e, 16 * e, 50 * e, c)
    elif sombrero == 3:
        l.pol([(cx - 44 * e, y - 236 * e), (cx, y - 318 * e), (cx + 44 * e, y - 236 * e)], c)


def fila_gente(l, x, y, n, paso, e, colores, mengua=1.0, sube=0.0):
    r = random.Random(n * 7 + int(x))
    datos = []
    for i in range(n):
        datos.append((x, y, e, colores[i % len(colores)], r.randrange(4), r.random() * 0.5))
        x += paso * e
        y -= sube * e
        e *= mengua
    for q in datos[::-1]:
        personita(l, *q)


def moneda(l, x, y, r, c=OCRE, letra=True, hueso=None):
    l.cir(x + r * 0.1, y + r * 0.1, r, mezcla(c, NEGRO, 0.55))
    l.cir(x, y, r, c)
    l.aro(x, y, r * 0.88, r * 0.06, mezcla(c, NEGRO, 0.35))
    if letra:
        estrella(l, x, y - r * 0.05, r * 0.55, mezcla(c, NEGRO, 0.4))


def lata_auto(l, x, y, e):
    """Auto Lata: una lata de conserva con ruedas. (x, y) = suelo, a la izquierda."""
    l.pol([(x + 40 * e, y - 70 * e), (x + 30 * e, y - 230 * e), (x + 170 * e, y - 250 * e), (x + 250 * e, y - 370 * e),
           (x + 520 * e, y - 370 * e), (x + 620 * e, y - 240 * e), (x + 740 * e, y - 220 * e), (x + 740 * e, y - 70 * e)], GRIS)
    l.pol([(x + 40 * e, y - 70 * e), (x + 34 * e, y - 160 * e), (x + 740 * e, y - 150 * e), (x + 740 * e, y - 70 * e)], ROJO)
    for i in range(9):
        l.rec(x + (70 + i * 76) * e, y - 146 * e, 8 * e, 74 * e, VINO)
    l.pol([(x + 205 * e, y - 252 * e), (x + 268 * e, y - 346 * e), (x + 370 * e, y - 346 * e), (x + 370 * e, y - 246 * e)], CELESTE)
    l.pol([(x + 392 * e, y - 246 * e), (x + 392 * e, y - 346 * e), (x + 506 * e, y - 346 * e), (x + 580 * e, y - 244 * e)], CELESTE)
    # la tapa abierta de la lata, arriba
    l.cir(x + 540 * e, y - 410 * e, 92 * e, mezcla(GRIS, NEGRO, 0.3), 34 * e)
    l.cir(x + 534 * e, y - 418 * e, 92 * e, CREMA, 34 * e)
    l.aro(x + 470 * e, y - 418 * e, 22 * e, 7 * e, NEGRO)
    for cx in (190, 600):
        l.cir(x + cx * e, y - 66 * e, 70 * e, NEGRO)
        l.cir(x + cx * e, y - 66 * e, 34 * e, GRIS)
    l.cir(x + 66 * e, y - 200 * e, 26 * e, CREMA)
    l.rec(x + 10 * e, y - 100 * e, 40 * e, 24 * e, NEGRO)


def botella(l, x, y, e, c, etiqueta, texto="40%"):
    l.pol([(x - 80 * e, y), (x - 80 * e, y - 330 * e), (x - 30 * e, y - 430 * e), (x - 30 * e, y - 570 * e), (x + 30 * e, y - 570 * e),
           (x + 30 * e, y - 430 * e), (x + 80 * e, y - 330 * e), (x + 80 * e, y)], c)
    l.pol([(x + 36 * e, y - 6 * e), (x + 36 * e, y - 320 * e), (x + 10 * e, y - 430 * e), (x + 30 * e, y - 430 * e), (x + 80 * e, y - 330 * e), (x + 80 * e, y)], mezcla(c, NEGRO, 0.3))
    l.rec(x - 36 * e, y - 620 * e, 72 * e, 60 * e, ROJO)
    l.rec(x - 80 * e, y - 280 * e, 160 * e, 200 * e, etiqueta)
    estrella(l, x, y - 215 * e, 46 * e, ROJO)
    l.renglon(texto, x - 60 * e, y - 145 * e, 120 * e, 46 * e, NEGRO, centrado=True)


def megafono(l, x, y, e, c, giro=0.0, ondas=None):
    q = lambda pts: rota([(x + a * e, y + b * e) for a, b in pts], giro, x, y)
    l.pol(q([(-60, -40), (40, -50), (300, -170), (300, 170), (40, 50), (-60, 40)]), c)
    l.pol(q([(-60, 4), (300, 60), (300, 170), (40, 50), (-60, 40)]), mezcla(c, NEGRO, 0.35))
    l.pol(q([(296, -186), (336, -186), (336, 186), (296, 186)]), mezcla(c, CREMA, 0.4))
    l.pol(q([(-20, 40), (40, 50), (20, 190), (-30, 190)]), mezcla(c, NEGRO, 0.5))
    if ondas:
        for i in range(3):
            a = 380 + i * 80
            l.pol(q([(a, -110 - i * 50), (a + 34, -120 - i * 50), (a + 34, 120 + i * 50), (a, 110 + i * 50)]), ondas)


def atomo(l, x, y, r, c, nucleo):
    for g in (0, 60, 120):
        pts = []
        for i in range(61):
            a = i * math.pi / 30
            pts.append((x + math.cos(a) * r, y + math.sin(a) * r * 0.34))
        l.lin(rota(pts, g, x, y), r * 0.055, c)
        ex = rota([(x + r * 0.8, y + r * 0.2)], g, x, y)[0]
        l.cir(ex[0], ex[1], r * 0.1, nucleo)
    l.cir(x, y, r * 0.17, nucleo)


def tractor(l, x, y, e, c):
    l.rec(x + 40 * e, y - 250 * e, 330 * e, 130 * e, c)
    l.rec(x + 300 * e, y - 400 * e, 200 * e, 260 * e, c)
    l.rec(x + 325 * e, y - 375 * e, 150 * e, 110 * e, CELESTE)
    l.rec(x + 280 * e, y - 425 * e, 240 * e, 28 * e, NEGRO)
    l.rec(x + 110 * e, y - 370 * e, 26 * e, 130 * e, NEGRO)
    for i in range(5):
        l.rec(x + 40 * e, y - (236 - i * 22) * e, 60 * e, 9 * e, NEGRO)
    for cx, r in ((120, 82), (430, 145)):
        engranaje(l, x + cx * e, y - r * e, r * e, NEGRO, OCRE, 16)
        l.cir(x + cx * e, y - r * e, r * 0.2 * e, NEGRO)


def humo(l, x, y, e, c, n=7):
    for j in range(n):
        l.cir(x + (j * 30 + math.sin(j * 2.1) * 26) * e, y - j * 52 * e, (28 + j * 13) * e, c)


# ------------------------------------------------------------------ composición y papel

def papel(l, semilla):
    """Tinta que no cubre pareja, trama de imprenta, dobleces y bordes tostados."""
    im = l.im.resize((l.im.width // 2, l.im.height // 2), Image.LANCZOS)
    a = np.asarray(im).astype(np.float32)
    r = np.random.RandomState(semilla)
    h, w, _ = a.shape
    g = r.normal(0, 1, (h, w)).astype(np.float32)
    fino = gaussian_filter(g, 0.7)
    man = np.asarray(Image.fromarray(r.rand(h // 32 + 2, w // 32 + 2).astype(np.float32)).resize((w, h), Image.BICUBIC))
    yy, xx = np.mgrid[0:h, 0:w]
    man2 = np.asarray(Image.fromarray(r.rand(h // 9 + 2, w // 9 + 2).astype(np.float32)).resize((w, h), Image.BICUBIC))
    pliegue = np.zeros((h, w), np.float32)
    for q, eje in ((0.5, 0), (0.5, 1), (0.25, 1), (0.75, 1)):
        d = (xx - w * q) if eje == 0 else (yy - h * q)
        pliegue = np.maximum(pliegue, np.exp(-np.abs(d) / 5.0))
    orilla = np.exp(-np.minimum(np.minimum(xx, w - xx), np.minimum(yy, h - yy)) / 14.0)
    trama = np.sin((xx + yy) * 0.9) * np.sin((xx - yy) * 0.9)
    luz = a.mean(axis=2, keepdims=True)
    falta = np.clip((man2 * 0.62 + man * 0.5 + pliegue * 0.34 + orilla * 0.3 - 0.86) * 4.0 + fino * 0.5, 0, 1)[..., None] * 0.6   # se come la tinta
    a = a * (1 - falta) + np.array(CREMA, np.float32) * falta * 0.95
    a += fino[..., None] * 9 + trama[..., None] * np.where(luz < 170, 5, 2)
    a *= (0.88 + 0.2 * man)[..., None]
    borde = np.minimum(np.minimum(xx, w - xx), np.minimum(yy, h - yy)) / 26.0
    a *= np.clip(0.72 + 0.28 * borde, 0.72, 1.0)[..., None]
    for q, eje in ((0.5, 0), (0.5, 1), (0.25, 1)):   # dobleces
        d = (xx - w * q) if eje == 0 else (yy - h * q)
        a *= (1 - 0.16 * np.exp(-np.abs(d + 1.0) / 1.2) + 0.12 * np.exp(-np.abs(d - 2.0) / 1.2))[..., None]
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


V = []   # verticales
H = []   # vallas


def vertical(fondo):
    def deco(f):
        V.append((fondo, f))
        return f
    return deco


def valla(fondo):
    def deco(f):
        H.append((fondo, f))
        return f
    return deco


def pie(l, texto, c=NEGRO, letra=CREMA, alto=96, tam=46):
    l.rec(0, l.h - alto, l.w, alto, c)
    l.renglon(texto, 50, l.h - alto / 2 - tam / 2, l.w - 100, tam, letra, centrado=True)


# ---- 24 verticales (1000 x 1414)

@vertical(CREMA)
def _(l):
    rayos(l, 500, 760, 22, mezcla(CREMA, OCRE, 0.45))
    for i in range(3):
        y = 560 + i * 180
        l.rec(130, y, 740, 26, OXIDO)
        l.rec(130, y + 26, 740, 12, NEGRO)
    l.rec(110, 420, 30, 640, OXIDO); l.rec(860, 420, 30, 640, OXIDO)
    l.lin([(640, 740), (700, 790), (690, 850)], 4, NEGRO); l.cir(700, 772, 16, NEGRO)
    l.rec(330, 440, 130, 120, GRIS); l.rec(330, 480, 130, 46, ROJO); l.cir(395, 440, 65, mezcla(GRIS, NEGRO, .5), 15)
    l.pol([(0, 0), (1000, 0), (1000, 300), (0, 400)], ROJO)
    l.bloque(["EVERYTHING BELONGS", "TO EVERYONE"], 50, 60, 900, 270, CREMA, VINO, -3)
    l.pol([(0, 1130), (1000, 1050), (1000, 1414), (0, 1414)], NEGRO)
    l.bloque(["THAT'S WHY", "THERE'S NOTHING LEFT"], 60, 1140, 880, 170, OCRE, None, 0)
    l.renglon("ВСЁ ОБЩЕЕ", 60, 1340, 880, 40, CREMA, centrado=True)


@vertical(ROJO)
def _(l):
    rayos(l, 620, 480, 18, mezcla(ROJO, OCRE, 0.28))
    obrero(l, 380, 1090, 1.45, (214, 160, 120), (160, 98, 70), (70, 92, 104), NEGRO)
    for i in range(5):
        l.pol([(560 + i * 26, 520 + i * 60), (575 + i * 26, 555 + i * 60), (560 + i * 26, 575 + i * 60), (545 + i * 26, 555 + i * 60)], CELESTE)
    l.pol([(720, 380), (800, 380), (850, 620), (770, 620)], CREMA); l.pol([(750, 380), (775, 380), (825, 620), (800, 620)], VINO)
    estrella(l, 810, 730, 130, OCRE); l.cir(810, 735, 46, ROJO)
    l.rec(0, 1070, 1000, 344, CREMA)
    l.bloque(["YOUR SWEAT", "OUR MEDAL"], 50, 1095, 900, 210, ROJO, NEGRO)
    l.renglon("ПОТ НАРОДНЫЙ. МЕДАЛЬ НАЧАЛЬНИКА.", 50, 1345, 900, 38, NEGRO, centrado=True)
    l.renglon("WORK HARDER!", 60, 50, 640, 110, CREMA, VINO, -4)


@vertical(OCRE)
def _(l):
    l.pol([(0, 0), (1000, 0), (1000, 560), (0, 860)], CREMA)
    l.cir(805, 530, 150, OCRE)
    fila_gente(l, 120, 1130, 11, 128, 1.45, [NEGRO, VINO, (60, 72, 76), OXIDO], 0.86, 42)
    l.rec(760, 470, 90, 120, NEGRO); l.rec(772, 482, 66, 40, GRIS)
    l.renglon("CLOSED", 776, 492, 58, 18, ROJO)
    l.bloque(["THE QUEUE", "IS THE DESTINATION"], 50, 50, 900, 270, ROJO, VINO, -3)
    l.rec(0, 1180, 1000, 234, NEGRO)
    l.bloque(["ARRIVE EARLY.", "LEAVE NEVER."], 60, 1200, 880, 140, CREMA)
    l.renglon("ОЧЕРЕДЬ — ЭТО ЖИЗНЬ", 60, 1355, 880, 36, OCRE, centrado=True)


@vertical(ROJO)
def _(l):
    rayos(l, 330, 660, 26, mezcla(ROJO, NEGRO, 0.35))
    mano_pide(l, 400, 930, 1.25, (150, 160, 118), (92, 104, 74), NEGRO, -6)
    moneda(l, 370, 690, 190)
    l.bloque(["MONEY BELONGS", "TO EVERYONE"], 50, 60, 900, 330, CREMA, NEGRO, -3)
    l.rec(0, 1160, 1000, 254, CREMA)
    l.bloque(["HAND OVER THE COIN, COMRADE.", "IT WAS NEVER YOURS."], 50, 1185, 900, 130, ROJO)
    l.renglon("ДЕНЬГИ ОБЩИЕ!", 50, 1340, 900, 46, NEGRO, centrado=True)


@vertical(CELESTE)
def _(l):
    rayos(l, 500, 700, 20, mezcla(CELESTE, CREMA, 0.5))
    l.rec(0, 860, 1000, 554, VERDE)
    l.pol([(0, 940), (1000, 880), (1000, 1080), (0, 1120)], NEGRO)
    lata_auto(l, 60, 1040, 1.15)
    l.renglon("AUTO LATA", 50, 60, 900, 210, ROJO, NEGRO, -3)
    l.renglon("THE PEOPLE'S CAR. ONE CAR. ALL THE PEOPLE.", 55, 330, 890, 52, NEGRO)
    l.rec(0, 1170, 1000, 244, CREMA)
    l.bloque(["DELIVERY IN 11 YEARS.", "BRING A SPOON."], 50, 1190, 900, 140, ROJO)
    l.renglon("ЛАТА: МАШИНА ИЛИ УЖИН", 50, 1350, 900, 38, NEGRO, centrado=True)


@vertical(NEGRO)
def _(l):
    rayos(l, 500, 720, 24, (52, 40, 34))
    l.cir(500, 760, 330, ROJO)
    botella(l, 500, 1080, 1.15, (190, 208, 200), CREMA)
    espiga(l, 230, 1090, 1.15, OCRE, -14); espiga(l, 770, 1090, 1.15, OCRE, 14)
    l.renglon("VODKA PUEBLO", 50, 60, 900, 200, CREMA, ROJO)
    l.renglon("НАРОДНАЯ", 250, 290, 500, 60, OCRE, centrado=True)
    l.rec(0, 1100, 1000, 314, ROJO)
    l.bloque(["WARMS THE HEART.", "STRIPS THE PAINT."], 50, 1130, 900, 190, CREMA, VINO)
    l.renglon("ALSO SUITABLE FOR TRACTORS", 50, 1350, 900, 36, NEGRO, centrado=True)


@vertical(VERDE)
def _(l):
    l.pol([(0, 380), (1000, 260), (1000, 1100), (0, 1100)], CREMA)
    l.pol([(90, 760), (910, 700), (950, 960), (60, 1010)], CELESTE)
    l.pol([(60, 1010), (950, 960), (950, 1040), (60, 1090)], mezcla(CELESTE, NEGRO, .4))
    for i in range(6):   # una fila de cabezas y, abajo, los pies
        x = 150 + i * 140
        c = [(214, 160, 120), (150, 160, 118)][i % 2]
        l.cir(x, 700 - i * 8, 52, c); l.pol([(x - 54, 690 - i * 8), (x - 30, 636 - i * 8), (x + 36, 634 - i * 8), (x + 54, 686 - i * 8)], [NEGRO, OXIDO, GRIS][i % 3])
        l.lin([(x - 28, 706 - i * 8), (x - 8, 706 - i * 8)], 5, NEGRO); l.lin([(x + 10, 706 - i * 8), (x + 28, 706 - i * 8)], 5, NEGRO)
        l.rec(x - 26, 990 - i * 8, 22, 54, c); l.rec(x + 6, 990 - i * 8, 22, 54, c)
    l.pol([(80, 780), (930, 720), (940, 950), (70, 1000)], ROJO)
    for i in range(5):
        l.pol([(80 + i * 175, 768 - i * 12), (130 + i * 175, 764 - i * 12), (125 + i * 175, 984 - i * 10), (72 + i * 175, 988 - i * 10)], VINO)
    l.bloque(["COLLECTIVE", "MATTRESS"], 50, 60, 900, 340, CREMA, NEGRO, -4)
    l.rec(0, 1120, 1000, 294, NEGRO)
    l.bloque(["YOU ARE NEVER ALONE.", "UNFORTUNATELY."], 50, 1145, 900, 180, OCRE)
    l.renglon("МАТРАС НА ДЕВЯТЬ ТОВАРИЩЕЙ", 50, 1350, 900, 36, CREMA, centrado=True)


@vertical(CELESTE)
def _(l):
    rayos(l, 500, 760, 30, mezcla(CELESTE, CREMA, 0.6))
    l.pol([(300, 700), (720, 700), (720, 1190), (640, 1150), (560, 1200), (470, 1150), (380, 1200), (300, 1160)], CREMA)
    for i in range(9):
        l.rec(330, 860 + i * 32, 360 - (i % 3) * 60, 10, GRIS)
    l.renglon("NEWS", 330, 790, 360, 50, NEGRO)
    l.cir(510, 660, 230, CREMA, 215); l.cir(510, 660, 75, OXIDO, 70); l.cir(510, 660, 52, NEGRO, 48)
    for r in (110, 150, 190):
        l.aro(510, 660, r, 3, mezcla(CREMA, GRIS, 0.6))
    l.bloque(["TRUTH", "TOILET PAPER"], 50, 50, 900, 340, ROJO, NEGRO)
    l.rec(0, 1180, 1000, 234, ROJO)
    l.bloque(["YESTERDAY'S NEWS,", "TODAY'S COMFORT."], 50, 1200, 900, 140, CREMA)
    l.renglon("ОДИН РУЛОН — ОДИН ПОДЪЕЗД", 50, 1355, 900, 36, NEGRO, centrado=True)


@vertical((44, 66, 58))
def _(l):
    rayos(l, 500, 800, 26, mezcla((44, 66, 58), BRILLO, 0.3))
    torre(l, 300, 1130, 1.25, CREMA, GRIS, mezcla(BRILLO, CREMA, 0.4))
    torre(l, 720, 1130, 1.25, CREMA, GRIS, BRILLO, BRILLO)
    l.rec(0, 0, 1000, 420, NEGRO)
    l.bloque(["THE PLANT", "IS FINE"], 50, 55, 900, 330, CREMA, ROJO)
    l.rec(0, 1120, 1000, 294, ROJO)
    l.bloque(["THE GLOW", "IS ENTHUSIASM."], 50, 1145, 900, 180, CREMA, VINO)
    l.renglon("АТОМ НАМ КАК РОДНЯ", 50, 1352, 900, 38, NEGRO, centrado=True)


@vertical(OCRE)
def _(l):
    l.cir(500, 800, 400, NEGRO); l.cir(500, 800, 366, CREMA)
    for i in range(27):
        a = math.radians(200 + i * 140 / 26)
        g = 14 if i % 5 == 0 else 6
        l.lin([(500 + math.cos(a) * 340, 860 + math.sin(a) * 340), (500 + math.cos(a) * 290, 860 + math.sin(a) * 290)], g, ROJO if i > 18 else NEGRO)
    a = math.radians(342)
    l.lin([(500, 860), (500 + math.cos(a) * 330, 860 + math.sin(a) * 330)], 16, ROJO)
    l.cir(500, 860, 44, NEGRO)
    l.renglon("5.2", 390, 930, 220, 110, NEGRO)
    l.bloque(["5.2:", "BARELY A TICKLE"], 50, 50, 900, 320, ROJO, NEGRO, -3)
    l.rec(0, 1200, 1000, 214, NEGRO)
    l.bloque(["THE NEEDLE STOPS THERE.", "SO DO THE QUESTIONS."], 50, 1220, 900, 120, CREMA)
    l.renglon("НЕ ПАНИКОВАТЬ", 50, 1358, 900, 36, OCRE, centrado=True)


@vertical(NEGRO)
def _(l):
    rayos(l, 500, 700, 16, (58, 30, 26))
    l.pol([(60, 700), (300, 500), (500, 440), (700, 500), (940, 700), (700, 890), (500, 940), (300, 890)], CREMA)
    l.cir(500, 690, 205, ROJO); l.cir(500, 690, 110, NEGRO); estrella(l, 500, 690, 90, CREMA)
    l.pol([(40, 640), (300, 420), (500, 360), (700, 420), (960, 640), (700, 500), (500, 440), (300, 500)], ROJO)
    personita(l, 180, 1090, 0.7, GRIS, 1); personita(l, 820, 1090, 0.7, GRIS, 2)
    l.lin([(225, 960), (775, 960)], 5, ROJO)
    l.bloque(["REPORT YOUR", "NEIGHBOUR"], 50, 55, 900, 290, CREMA, ROJO, -3)
    l.rec(0, 1130, 1000, 284, ROJO)
    l.bloque(["BEFORE HE", "REPORTS YOU."], 50, 1150, 900, 180, CREMA, VINO)
    l.renglon("БДИ!", 50, 1350, 900, 44, NEGRO, centrado=True)


@vertical(CREMA)
def _(l):
    rayos(l, 420, 720, 20, mezcla(CREMA, VERDE, 0.5))
    fabrica(l, 520, 1110, 0.8, VINO, mezcla(CREMA, GRIS, 0.7), OCRE)
    obrero(l, 380, 1110, 1.4, (150, 164, 116), (96, 110, 76), OXIDO, NEGRO, True)
    l.bloque(["THE DEAD WORK", "DOUBLE SHIFTS"], 50, 55, 900, 270, ROJO, NEGRO, -3)
    l.rec(0, 1100, 1000, 314, NEGRO)
    l.bloque(["WHAT IS", "YOUR EXCUSE?"], 50, 1125, 900, 200, CREMA, ROJO)
    l.renglon("СМЕРТЬ — НЕ БОЛЬНИЧНЫЙ", 50, 1352, 900, 38, OCRE, centrado=True)


@vertical(ROJO)
def _(l):
    l.cir(500, 760, 350, OCRE)
    l.pol([(500, 410), (850, 760), (500, 1110)], mezcla(OCRE, NEGRO, .2))
    l.cir(500, 760, 300, OCRE)
    for x in (390, 610):
        l.cir(x, 680, 40, NEGRO)
    l.pol([(300, 800), (700, 800), (660, 920), (500, 970), (340, 920)], NEGRO)
    for i in range(7):
        l.rec(325 + i * 52, 806, 42, 44, CREMA)
    for x, s in ((300, -1), (700, 1)):   # los ganchos que sostienen la sonrisa
        l.lin([(x, 805), (x + s * 90, 740), (x + s * 230, 700)], 12, GRIS); l.cir(x, 805, 18, GRIS)
    l.lin([(330, 600), (430, 640)], 18, NEGRO); l.lin([(670, 600), (570, 640)], 18, NEGRO)
    l.renglon("SMILE!", 50, 60, 900, 260, CREMA, NEGRO)
    l.rec(0, 1150, 1000, 264, CREMA)
    l.bloque(["IT IS MANDATORY.", "INSPECTION AT NOON."], 50, 1175, 900, 150, ROJO)
    l.renglon("УЛЫБКА ПО РАСПИСАНИЮ", 50, 1350, 900, 38, NEGRO, centrado=True)


@vertical(VERDE)
def _(l):
    for i in range(5):
        l.rec(210 + i * 22, 440 - i * 16, 560, 660, mezcla(CREMA, NEGRO, 0.4 - i * 0.1), -7 + i * 3)
    l.rec(290, 390, 560, 690, CREMA, 3)
    l.renglon("FORM 12-G", 350, 440, 430, 70, NEGRO)
    for i in range(9):
        l.rec(350, 550 + i * 46, 420 - (i * 71) % 160, 12, GRIS); 
    for i in range(5):
        l.rec(700, 640 + i * 64, 34, 34, NEGRO); l.rec(706, 646 + i * 64, 22, 22, CREMA)
    l.aro(560, 900, 130, 16, ROJO); l.renglon("DENIED", 440, 868, 240, 66, ROJO, None, -8)
    l.bloque(["REQUEST A FORM", "TO REQUEST FORMS"], 50, 50, 900, 260, CREMA, NEGRO)
    l.rec(0, 1150, 1000, 264, ROJO)
    l.bloque(["FORM 12-G", "IS OUT OF FORMS."], 50, 1170, 900, 160, CREMA)
    l.renglon("БЕЗ БУМАЖКИ ТЫ КАРТОШКА", 50, 1352, 900, 38, NEGRO, centrado=True)


@vertical(CREMA)
def _(l):
    rayos(l, 500, 740, 24, mezcla(CREMA, ROJO, 0.55))
    l.cir(500, 720, 215, OXIDO, 165); l.cir(470, 690, 180, (160, 104, 62), 130)
    for x, y in ((400, 660), (520, 640), (590, 740), (450, 770), (620, 670)):
        l.cir(x, y, 12, NEGRO, 8)
    for i in range(5):   # cinco cucharas
        a = math.radians(-160 + i * 35 + 180)
        x, y = 500 + math.cos(a) * 250, 760 + math.sin(a) * 210
        x2, y2 = 500 + math.cos(a) * 480, 760 + math.sin(a) * 400
        l.lin([(x, y), (x2, y2)], 22, GRIS); l.cir(x, y, 42, GRIS)
    l.bloque(["ONE POTATO.", "FIVE FAMILIES."], 50, 55, 900, 330, ROJO, NEGRO)
    l.rec(0, 1150, 1000, 264, NEGRO)
    l.bloque(["BRING", "YOUR OWN PEEL."], 50, 1170, 900, 160, CREMA)
    l.renglon("КАРТОШКА ДЛЯ ВСЕХ", 50, 1352, 900, 38, OCRE, centrado=True)


@vertical(OCRE)
def _(l):
    rayos(l, 500, 900, 22, mezcla(OCRE, CREMA, 0.45))
    l.pol([(0, 1010), (1000, 960), (1000, 1200), (0, 1200)], OXIDO)
    humo(l, 330, 560, 0.9, (90, 84, 78), 5)
    tractor(l, 210, 1070, 1.2, ROJO)
    for i in range(3):
        personita(l, 800 + i * 70, 1090, 0.62, NEGRO, i)
    l.bloque(["OUR TRACTOR", "DOES NOT START"], 50, 55, 900, 290, ROJO, NEGRO, -3)
    l.rec(0, 1130, 1000, 284, NEGRO)
    l.renglon("BUT IT IS OURS.", 50, 1165, 900, 150, CREMA, ROJO)
    l.renglon("ТРАКТОР НАШ. ТОЛКАЙ!", 50, 1350, 900, 40, OCRE, centrado=True)


@vertical(CELESTE)
def _(l):
    l.pol([(0, 420), (1000, 300), (1000, 1120), (0, 1120)], CREMA)
    q = lambda pts: rota(pts, -28, 500, 760)
    l.pol(q([(120, 730), (880, 740), (880, 800), (120, 790)]), ROJO)
    l.pol(q([(120, 640), (400, 640), (400, 735), (120, 735)]), GRIS)
    for i in range(9):
        l.pol(q([(126 + i * 31, 620 - (i * 37) % 50), (150 + i * 31, 612 + (i * 23) % 40), (148 + i * 31, 735), (128 + i * 31, 735)]), [CREMA, OCRE, VERDE][i % 3])
    for i in range(4):
        x = 180 + i * 215
        personita(l, x, 1080, 0.75, [NEGRO, VINO, OXIDO, VERDE][i], i)
    l.bloque(["SHARE YOUR", "TOOTHBRUSH"], 50, 60, 900, 310, ROJO, NEGRO, -3)
    l.rec(0, 1130, 1000, 284, ROJO)
    l.bloque(["SHARING", "IS CARING."], 50, 1150, 900, 180, CREMA, VINO)
    l.renglon("ОДНА ЩЁТКА НА ЭТАЖ", 50, 1352, 900, 38, NEGRO, centrado=True)


@vertical(NEGRO)
def _(l):
    for i in range(5):
        l.cir(500, 690, 420 - i * 60, mezcla(NEGRO, OCRE, 0.06 + i * 0.06))
    l.cir(500, 660, 190, CREMA); l.pol([(380, 800), (620, 800), (580, 910), (420, 910)], CREMA)
    for i in range(4):
        l.rec(425, 915 + i * 32, 150, 22, GRIS)
    l.lin([(430, 800), (450, 660), (480, 710)], 9, NEGRO); l.lin([(570, 800), (550, 660), (530, 700)], 9, NEGRO)
    l.pol([(260, 440), (330, 420), (780, 940), (720, 970)], ROJO)
    l.bloque(["LIGHTS OUT", "AT EIGHT"], 50, 55, 900, 310, CREMA, ROJO)
    l.rec(0, 1120, 1000, 294, OCRE)
    l.bloque(["ALSO AT NINE,", "TEN AND ELEVEN."], 50, 1145, 900, 180, NEGRO)
    l.renglon("ТЕМНОТА ЭКОНОМНА", 50, 1352, 900, 38, ROJO, centrado=True)


@vertical(ROJO)
def _(l):
    rayos(l, 500, 740, 28, mezcla(ROJO, CREMA, 0.2))
    l.cir(500, 740, 330, CREMA); l.aro(500, 740, 300, 10, ROJO)
    l.pol([(330, 640), (670, 640), (670, 960), (330, 960)], OXIDO); l.rec(310, 560, 380, 90, NEGRO)
    l.rec(330, 700, 340, 190, CREMA); l.renglon("IODINE", 350, 730, 300, 70, NEGRO); l.renglon("1 PILL", 400, 820, 200, 44, ROJO)
    l.cir(780, 960, 60, CREMA, 40); l.rec(724, 956, 112, 6, GRIS)
    l.bloque(["ALL FOR ONE.", "ONE FOR ALL."], 50, 55, 900, 300, CREMA, NEGRO)
    l.rec(0, 1140, 1000, 274, NEGRO)
    l.bloque(["ONE PILL. FOR ALL.", "LICK AND PASS IT ON."], 50, 1165, 900, 160, OCRE)
    l.renglon("ЙОД НАРОДУ", 50, 1352, 900, 38, CREMA, centrado=True)


@vertical(CREMA)
def _(l):
    for i in range(9):
        l.rec(90, 480 + i * 75, 820, 4, mezcla(CREMA, GRIS, .6))
    for i, h in enumerate((520, 470, 380, 300, 240, 150, 90)):
        l.rec(120 + i * 112, 1090 - h, 84, h, [ROJO, OXIDO][i % 2])
    l.pol([(90, 560), (110, 520), (780, 880), (800, 840), (900, 990), (740, 960), (760, 920)], NEGRO)
    obrero(l, 800, 720, 0.55, (214, 160, 120), (160, 98, 70), VERDE, ROJO, False, -1)
    l.bloque(["FIVE-YEAR PLAN", "IN NINE YEARS!"], 50, 55, 900, 300, ROJO, NEGRO, -3)
    l.rec(0, 1130, 1000, 284, ROJO)
    l.bloque(["TURN THE CHART", "UPSIDE DOWN."], 50, 1150, 900, 180, CREMA, VINO)
    l.renglon("ПЛАН ПЕРЕВЫПОЛНЕН НАОБОРОТ", 50, 1354, 900, 36, NEGRO, centrado=True)


@vertical((36, 58, 66))
def _(l):
    for i in range(7):
        l.cir(500, 720, 430 - i * 45, mezcla((36, 58, 66), BRILLO, 0.05 + i * 0.05))
    l.pol([(180, 720), (330, 560), (560, 540), (740, 690), (880, 560), (860, 720), (900, 880), (740, 760), (560, 890), (330, 870)], BRILLO)
    l.pol([(400, 548), (470, 450), (600, 545)], VERDE); l.pol([(420, 880), (480, 960), (560, 888)], VERDE)
    for x, y, r in ((290, 670, 36), (300, 750, 27), (365, 640, 22)):
        l.cir(x, y, r, CREMA); l.cir(x - 5, y, r * .45, NEGRO)
    l.lin([(190, 760), (260, 800), (320, 790)], 8, NEGRO)
    for i in range(3):
        l.lin([(480 + i * 70, 640), (510 + i * 70, 715), (480 + i * 70, 790)], 8, VERDE)
    l.bloque(["EAT THE FISH.", "READ AT NIGHT."], 50, 55, 900, 310, CREMA, ROJO)
    l.rec(0, 1120, 1000, 294, OCRE)
    l.bloque(["LAKE FISH:", "NOW WITH MORE EYES."], 50, 1145, 900, 180, NEGRO)
    l.renglon("РЫБА СВЕТИТ КАЖДОМУ", 50, 1352, 900, 38, ROJO, centrado=True)


@vertical(OCRE)
def _(l):
    rayos(l, 500, 780, 18, mezcla(OCRE, NEGRO, 0.3))
    l.pol([(390, 1130), (330, 700), (430, 610), (570, 610), (680, 700), (620, 1130)], NEGRO)
    l.pol([(450, 612), (500, 700), (550, 612)], CREMA); l.pol([(488, 640), (512, 640), (522, 800), (500, 830), (478, 800)], ROJO)
    l.cir(500, 530, 82, (150, 164, 116), 96)
    l.rec(396, 430, 208, 24, NEGRO); l.rec(432, 330, 136, 110, NEGRO); l.rec(432, 410, 136, 20, ROJO)
    for x in (468, 532):
        l.aro(x, 526, 26, 6, NEGRO); l.cir(x, 526, 8, ROJO)
    l.pol([(465, 575), (535, 575), (525, 600), (475, 600)], NEGRO)
    l.lin([(650, 730), (740, 860), (760, 930)], 56, NEGRO); l.lin([(350, 730), (240, 800), (170, 730)], 56, NEGRO); l.cir(165, 715, 34, (150, 164, 116))
    l.rec(650, 930, 230, 160, OXIDO); l.rec(735, 900, 60, 34, NEGRO); l.renglon("40%", 690, 975, 150, 70, OCRE)
    l.bloque(["DO NOT RUN FROM", "THE TAXMAN"], 50, 50, 900, 260, ROJO, NEGRO)
    l.rec(0, 1130, 1000, 284, ROJO)
    l.bloque(["HE ONLY WANTS", "TO SHARE."], 50, 1150, 900, 180, CREMA, VINO)
    l.renglon("НАЛОГ НА ДЫХАНИЕ", 50, 1352, 900, 38, NEGRO, centrado=True)


@vertical(ROJO)
def _(l):
    rayos(l, 260, 760, 20, mezcla(ROJO, NEGRO, 0.3))
    megafono(l, 260, 760, 1.15, CREMA, -10, OCRE)
    puno(l, 250, 1240, 0.62, (214, 160, 120), (160, 98, 70), NEGRO)
    l.bloque(["RADIO", "UNANIMITY"], 50, 55, 900, 360, CREMA, NEGRO, -3)
    l.rec(0, 1130, 1000, 284, CREMA)
    l.bloque(["EVERYONE AGREES.", "WE CHECKED."], 50, 1155, 900, 180, ROJO)
    l.renglon("РАДИО «ЕДИНОГЛАСИЕ»", 50, 1354, 900, 38, NEGRO, centrado=True)


@vertical(CREMA)
def _(l):
    rayos(l, 500, 820, 24, mezcla(CREMA, OCRE, 0.6))
    l.pol([(170, 1100), (170, 640), (500, 500), (830, 640), (830, 1100)], OXIDO)
    l.rec(230, 740, 240, 250, NEGRO); l.rec(560, 740, 200, 360, VINO); l.rec(150, 690, 700, 44, ROJO)
    l.renglon("BAKERY", 330, 600, 340, 70, CREMA)
    for a in (((230, 740), (470, 990)), ((470, 740), (230, 990))):
        l.lin(list(a), 24, GRIS)
    l.renglon("ЗАКРЫТО", 575, 850, 170, 44, CREMA)
    espiga(l, 90, 1120, 1.1, OCRE, -6); espiga(l, 910, 1120, 1.1, OCRE, 6)
    l.bloque(["TODAY NO BREAD.", "TOMORROW NO BAKERY."], 50, 60, 900, 290, ROJO, NEGRO, -3)
    l.rec(0, 1120, 1000, 294, NEGRO)
    l.renglon("PROGRESS!", 50, 1155, 900, 160, CREMA, ROJO)
    l.renglon("ХЛЕБ БЫЛ ВЧЕРА", 50, 1352, 900, 38, OCRE, centrado=True)


# ---- 12 vallas (2000 x 1000)

@valla(CREMA)
def _(l):
    rayos(l, 1450, 800, 26, mezcla(CREMA, OCRE, 0.5))
    torre(l, 1300, 1000, 1.7, GRIS, mezcla(GRIS, NEGRO, .4), CREMA)
    torre(l, 1700, 1000, 1.7, GRIS, mezcla(GRIS, NEGRO, .4), mezcla(BRILLO, CREMA, .3), BRILLO)
    l.pol([(0, 0), (1180, 0), (940, 1000), (0, 1000)], ROJO)
    l.bloque(["WELCOME TO", "THE FUTURE"], 80, 90, 940, 480, CREMA, VINO, -3)
    l.bloque(["CLOSED FOR REPAIRS"], 80, 690, 820, 130, OCRE)
    l.renglon("БУДУЩЕЕ ЗАКРЫТО НА РЕМОНТ", 80, 870, 800, 54, CREMA)


@valla(CELESTE)
def _(l):
    rayos(l, 1450, 700, 22, mezcla(CELESTE, CREMA, .5))
    l.pol([(0, 760), (2000, 700), (2000, 1000), (0, 1000)], NEGRO)
    lata_auto(l, 1020, 890, 1.25)
    l.renglon("AUTO LATA", 70, 80, 1000, 280, ROJO, NEGRO, -3)
    l.bloque(["IT IS A CAR", "IF YOU BELIEVE."], 75, 410, 860, 280, NEGRO)
    l.renglon("0 TO 60: TALK TO YOUR UNION", 75, 850, 860, 70, OCRE)


@valla(NEGRO)
def _(l):
    rayos(l, 1600, 560, 26, (62, 34, 28))
    l.cir(1600, 540, 400, ROJO)
    botella(l, 1600, 960, 1.45, (190, 208, 200), CREMA)
    botella(l, 1340, 980, 1.0, (150, 172, 164), OCRE); botella(l, 1860, 980, 1.0, (150, 172, 164), OCRE)
    l.renglon("VODKA PUEBLO", 70, 90, 1100, 260, CREMA, ROJO)
    l.bloque(["40% ALCOHOL.", "60% HOPE."], 75, 430, 1000, 340, OCRE)
    l.renglon("ЗАВТРАК ЧЕМПИОНА ОЧЕРЕДИ", 75, 840, 1000, 70, CREMA)


@valla(OCRE)
def _(l):
    l.pol([(0, 0), (2000, 0), (2000, 420), (0, 620)], CREMA)
    l.rec(1080, 380, 820, 420, ROJO); l.rec(1080, 640, 820, 40, CREMA)
    for i in range(6):
        l.rec(1110 + i * 130, 430, 112, 150, NEGRO)
        l.cir(1166 + i * 130, 530, 38, (150, 164, 116)); l.rec(1130 + i * 130, 552, 72, 28, OXIDO)
    for x in (1260, 1720):
        l.cir(x, 810, 86, NEGRO); l.cir(x, 810, 40, GRIS)
    l.rec(0, 890, 2000, 110, NEGRO)
    l.bloque(["EVERYONE EQUAL.", "EQUALLY LATE."], 70, 80, 960, 480, ROJO, NEGRO, -3)
    l.renglon("PEOPLE'S BUS. LINE 0.", 75, 690, 860, 110, NEGRO)
    l.renglon("АВТОБУС БУДЕТ. КОГДА-НИБУДЬ.", 75, 915, 1850, 56, CREMA, centrado=True)


@valla((44, 66, 58))
def _(l):
    rayos(l, 500, 900, 26, mezcla((44, 66, 58), BRILLO, .3))
    atomo(l, 420, 480, 380, CREMA, BRILLO)
    torre(l, 420, 1000, 1.15, CREMA, GRIS, None, BRILLO)
    l.bloque(["ATOMIC SAFETY", "SINCE YESTERDAY"], 880, 90, 1040, 460, CREMA, ROJO)
    l.rec(860, 660, 1140, 340, ROJO)
    l.bloque(["DAYS WITHOUT ACCIDENT:"], 900, 690, 700, 80, CREMA)
    l.renglon("NO NUMBERS LEFT", 900, 800, 1000, 130, OCRE)


@valla(ROJO)
def _(l):
    l.pol([(0, 640), (2000, 420), (2000, 1000), (0, 1000)], OCRE)
    fila_gente(l, 90, 900, 17, 120, 1.0, [NEGRO, VINO, (60, 72, 76), OXIDO], 0.985, 8)
    l.bloque(["THANK YOU FOR", "YOUR WAITING"], 80, 60, 1500, 440, CREMA, VINO, -3)
    l.rec(1660, 80, 270, 210, CREMA); l.renglon("NOW SERVING", 1680, 105, 230, 36, NEGRO); l.renglon("0004", 1690, 160, 210, 100, ROJO)
    l.rec(0, 920, 2000, 80, NEGRO); l.renglon("ВАШ НОМЕР: 88 416", 80, 935, 1840, 50, CREMA, centrado=True)


@valla(NEGRO)
def _(l):
    l.pol([(0, 0), (1040, 0), (900, 1000), (0, 1000)], ROJO)
    l.bloque(["WHAT'S YOURS", "IS OURS."], 60, 140, 830, 420, CREMA, VINO)
    l.bloque(["WHAT'S OURS", "IS CLOSED."], 1080, 140, 860, 420, OCRE)
    puno(l, 450, 1100, 0.8, (214, 160, 120), (160, 98, 70), NEGRO)
    l.rec(1290, 700, 400, 240, GRIS); l.lin([(1390, 700), (1390, 620), (1590, 620), (1590, 700)], 40, GRIS)
    l.cir(1490, 800, 36, NEGRO); l.rec(1476, 800, 28, 80, NEGRO)


@valla(VERDE)
def _(l):
    l.pol([(700, 430), (2000, 330), (2000, 900), (700, 960)], CREMA)
    for i in range(9):
        x = 800 + i * 130
        c = [(214, 160, 120), (150, 160, 118), (190, 130, 96)][i % 3]
        l.cir(x, 500 - i * 8, 48, c); l.lin([(x - 24, 504 - i * 8), (x - 6, 504 - i * 8)], 5, NEGRO); l.lin([(x + 8, 504 - i * 8), (x + 26, 504 - i * 8)], 5, NEGRO)
        l.rec(x - 24, 850 - i * 8, 20, 60, c); l.rec(x + 4, 850 - i * 8, 20, 60, c)
    l.pol([(720, 560), (1980, 480), (1980, 790), (720, 870)], ROJO)
    for i in range(9):
        l.rec(760 + i * 140, 540 - i * 9, 40, 316, VINO)
    l.bloque(["COLLECTIVE", "MATTRESS"], 70, 80, 1000, 300, CREMA, NEGRO, -2)
    l.bloque(["SLEEPS", "NINE.", "SNORES", "NINE."], 75, 440, 560, 500, OCRE)


@valla(CREMA)
def _(l):
    rayos(l, 1000, 1200, 40, mezcla(CREMA, ROJO, .5))
    for i in range(3):
        obrero(l, 320 + i * 680, 880, 0.95, (150, 164, 116), (96, 110, 76), [OXIDO, (70, 92, 104), VERDE][i], NEGRO, True)
    l.rec(0, 0, 2000, 270, ROJO)
    l.renglon("HE WORKED. HE DIED. HE CLOCKED IN.", 60, 70, 1880, 140, CREMA, VINO)
    l.rec(0, 840, 2000, 160, NEGRO)
    l.renglon("PRODUCTIVITY NEVER RESTS IN PEACE", 60, 885, 1880, 78, OCRE, centrado=True)


@valla(ROJO)
def _(l):
    rayos(l, 1420, 480, 30, mezcla(ROJO, NEGRO, .35))
    mano_pide(l, 1420, 720, 1.2, (150, 160, 118), (92, 104, 74), NEGRO, -6)
    moneda(l, 1390, 440, 210)
    l.bloque(["MONEY BELONGS", "TO EVERYONE"], 70, 110, 1000, 470, CREMA, NEGRO, -2)
    l.bloque(["YOU HAVE TWO. WE HAVE NONE. MATH."], 75, 700, 960, 100, OCRE)
    l.renglon("ТВОЙ КАРМАН — НАРОДНЫЙ КАРМАН", 75, 870, 960, 58, CREMA)


@valla(CELESTE)
def _(l):
    l.cir(1560, 500, 400, CREMA, 380); l.cir(1560, 500, 130, OXIDO, 122); l.cir(1560, 500, 94, NEGRO, 88)
    for r in (190, 250, 310):
        l.aro(1560, 500, r, 5, GRIS)
    l.pol([(1180, 520), (1420, 860), (1300, 1000), (1060, 1000)], CREMA)
    l.bloque(["SOFT ON YOU.", "HARD ON FACTS."], 70, 90, 1000, 440, ROJO, NEGRO)
    l.renglon("TRUTH TOILET PAPER", 75, 640, 940, 120, NEGRO)
    l.renglon("БУМАГА С ВЧЕРАШНЕЙ ПРАВДОЙ", 75, 850, 900, 56, ROJO)


@valla(OCRE)
def _(l):
    l.cir(1500, 420, 260, ROJO)
    l.rec(0, 600, 2000, 400, (62, 104, 92))
    for i in range(8):
        for j in range(4):
            l.rec(900 + i * 150 + j * 50, 640 + j * 85, 90, 14, BRILLO)
    torre(l, 1760, 610, 0.75, GRIS, mezcla(GRIS, NEGRO, .4), CREMA, BRILLO)
    l.cir(1300, 640, 60, (214, 160, 120)); l.cir(1300, 640, 96, ROJO, 30); l.cir(1300, 610, 50, (214, 160, 120)); l.cir(1275, 600, 9, NEGRO); l.cir(1300, 592, 9, NEGRO); l.cir(1326, 600, 9, NEGRO)
    l.bloque(["PEOPLE'S BEACH", "WARM ALL YEAR"], 70, 70, 1050, 440, ROJO, NEGRO, -2)
    l.renglon("ASK THE PLANT WHY.", 75, 730, 800, 110, CREMA)
    l.renglon("(PLEASE DON'T.)", 75, 880, 480, 64, BRILLO)


PANCARTAS = [
    (ROJO, CREMA, "GLORY TO THE LAST SHIFT!", "СЛАВА ПОСЛЕДНЕЙ СМЕНЕ"),
    (ROJO, CREMA, "TOGETHER WE QUEUE. DIVIDED WE EAT.", "ВМЕСТЕ СТОИМ"),
    (CREMA, ROJO, "FORWARD! (DETOUR)", "ВПЕРЁД! (В ОБХОД)"),
    (ROJO, OCRE, "THE PEOPLE'S POCKET HAS NO BOTTOM", "КАРМАН ОБЩИЙ"),
]


def main():
    os.makedirs(SALIDA, exist_ok=True)
    hoja = Image.new("RGB", (6 * 512, 4 * 724))
    for i, (fondo, f) in enumerate(V):
        l = Lienzo(1000, 1414, 512, fondo)
        f(l)
        hoja.paste(papel(l, i).resize((512, 724)), (i % 6 * 512, i // 6 * 724))
    hoja.save(os.path.join(SALIDA, "afiches.jpg"), quality=88)
    hoja = Image.new("RGB", (3 * 1024, 4 * 512))
    for i, (fondo, f) in enumerate(H):
        l = Lienzo(2000, 1000, 1024, fondo)
        f(l)
        hoja.paste(papel(l, 50 + i).resize((1024, 512)), (i % 3 * 1024, i // 3 * 512))
    hoja.save(os.path.join(SALIDA, "vallas.jpg"), quality=88)
    hoja = Image.new("RGB", (1536, 4 * 256))
    for i, (fondo, c, texto, ruso) in enumerate(PANCARTAS):
        l = Lienzo(3000, 500, 1536, fondo)
        l.rec(0, 24, 3000, 10, c); l.rec(0, 466, 3000, 10, c)
        for x in (150, 2850):
            estrella(l, x, 250, 100, c)
        l.renglon(texto, 300, 80, 2400, 240, c, mezcla(fondo, NEGRO, .5), centrado=True)
        l.renglon(ruso, 300, 372, 2400, 66, mezcla(c, fondo, .15), centrado=True)
        hoja.paste(papel(l, 90 + i).resize((1536, 256)), (0, i * 256))
    hoja.save(os.path.join(SALIDA, "pancartas.jpg"), quality=88)
    print(len(V), "afiches,", len(H), "vallas,", len(PANCARTAS), "pancartas")


if __name__ == "__main__":
    main()
