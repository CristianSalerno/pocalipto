#!/usr/bin/env python3
"""Dibuja (mal, a propósito) los tatuajes y las estampas de las remeras.
Uso: python3 tools/personajes/dibujar_tatuajes.py CARPETA_ESTAMPAS
Los tatuajes van derecho a assets/personajes/tatuajes/ (PNG). Las estampas salen en PNG y se pasan a webp con Godot."""
import math, os, random, sys
from PIL import Image, ImageDraw, ImageFont

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
FUENTES = os.path.join(RAIZ, "assets", "fuentes")
TINTA = (24, 34, 46, 255)
ROJO = (150, 34, 34, 255)


def fuente(nombre, alto):
    return ImageFont.truetype(os.path.join(FUENTES, nombre), alto)


class Lienzo:
    """Todo se dibuja con pulso tembloroso. Coordenadas de 0 a 100."""

    def __init__(self, semilla, lado=1152):
        self.r = random.Random(semilla)
        self.k = lado / 100.0
        self.img = Image.new("RGBA", (lado, lado), (24, 34, 46, 0))
        self.d = ImageDraw.Draw(self.img)

    def linea(self, puntos, color=TINTA, g=2.2, temblor=0.5):
        fino = []
        for (x0, y0), (x1, y1) in zip(puntos, puntos[1:]):
            n = max(2, int(math.hypot(x1 - x0, y1 - y0) / 1.2))
            fino += [(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n) for i in range(n)]
        fino.append(puntos[-1])
        f1, f2 = self.r.uniform(0, 6), self.r.uniform(0, 6)
        for i, (x, y) in enumerate(fino):
            x += temblor * math.sin(i * 0.45 + f1)
            y += temblor * math.sin(i * 0.37 + f2)
            a = g * (0.42 + 0.12 * math.sin(i * 0.8 + f2))
            self.d.ellipse([(x - a) * self.k, (y - a) * self.k, (x + a) * self.k, (y + a) * self.k], fill=color)

    def curva(self, cx, cy, rx, ry, a0=0, a1=360, **k):
        n = max(8, int(abs(a1 - a0) / 9))
        self.linea([(cx + rx * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + ry * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)], **k)

    def relleno(self, puntos, color):
        self.d.polygon([(x * self.k, y * self.k) for x, y in puntos], fill=color)

    def punto(self, x, y, a, color=TINTA):
        self.d.ellipse([(x - a) * self.k, (y - a) * self.k, (x + a) * self.k, (y + a) * self.k], fill=color)

    def corazon(self, cx, cy, t, color=ROJO, borde=TINTA):
        p = []
        for i in range(41):
            a = math.pi * 2 * i / 40
            p.append((cx + t * 16 * math.sin(a) ** 3 / 16, cy - t * (13 * math.cos(a) - 5 * math.cos(2 * a) - 2 * math.cos(3 * a) - math.cos(4 * a)) / 16))
        self.relleno(p, color)
        self.linea(p, borde, 1.8, 0.7)

    def letras(self, texto, cx, cy, alto, letra="PatrickHand-Regular.ttf", color=TINTA, torcido=7, salto=1.6, grosor=0.35):
        f = fuente(letra, int(alto * self.k))
        anchos = [f.getlength(c) for c in texto]
        x = cx * self.k - sum(anchos) / 2
        for c, w in zip(texto, anchos):
            m = int(alto * self.k * 1.8)
            t = Image.new("RGBA", (m, m), color[:3] + (0,))
            ImageDraw.Draw(t).text((m / 2, m / 2), c, font=f, fill=color, anchor="mm", stroke_width=int(grosor * self.k), stroke_fill=color)
            t = t.rotate(self.r.uniform(-torcido, torcido), Image.BICUBIC)
            self.img.alpha_composite(t, (max(0, int(x + w / 2 - m / 2)), max(0, int((cy + self.r.uniform(-salto, salto)) * self.k - m / 2))))
            x += w

    def guardar(self, archivo, tam=384):
        self.img.resize((tam, tam), Image.LANCZOS).save(archivo)


def mama(l):
    l.corazon(50, 40, 34)
    l.relleno([(8, 42), (92, 36), (94, 58), (10, 64)], (214, 196, 160, 255))
    l.linea([(8, 42), (92, 36), (94, 58), (10, 64), (8, 42)], g=2)
    l.letras("MAMÁ", 50, 50, 25, "Bangers.ttf", torcido=10)
    l.letras("(la mejor)", 52, 85, 13)


def beso(l):
    # Dos señores dándose un beso, de perfil, dibujados por alguien que nunca vio un perfil.
    for s, cx in ((1, 27), (-1, 73)):
        X = lambda v: cx + s * v
        l.linea([(X(12), 24), (X(15), 34), (X(24), 41), (X(16), 45), (X(23), 50), (X(23), 54), (X(15), 58), (X(12), 67), (X(-4), 70)], g=2.3)
        l.curva(X(-3), 42, 19 * s, 27, 95, 305, g=2.3)
        l.linea([(X(3), 36), (X(6), 34.5), (X(10), 36)], g=1.8)
        l.linea([(X(1), 30), (X(10), 28)], g=2.6)
        l.curva(X(-8), 45, 4, 6, g=1.8)
        l.linea([(X(-2), 70), (X(-2), 80), (X(-20), 88)], g=2.3)
        l.linea([(X(10), 69), (X(11), 80), (X(18), 90)], g=2.3)
    for i in range(9):      # uno con barba
        l.linea([(24 + i * 1.8, 60 + (i % 2)), (23 + i * 1.8, 68 + (i % 3))], g=1.2, temblor=0.2)
    for i in range(7):      # el otro con cuatro pelos
        l.linea([(66 + i * 3, 17 + abs(i - 3) * 0.8), (67 + i * 3.4, 9 + abs(i - 3))], g=1.4)
    l.linea([(12, 22), (20, 11), (38, 14), (41, 23), (12, 22)], g=2.2)   # y el de la barba con gorrito
    l.punto(27, 9, 2.5)
    l.corazon(50, 17, 8)
    l.corazon(50, 80, 5)


def no_regerts(l):
    l.letras("NO", 50, 25, 36, "Bangers.ttf")
    l.letras("REGERTS", 50, 62, 25, "Bangers.ttf")
    l.linea([(8, 84), (92, 81)], g=2.6, temblor=1.0)


def leon(l):
    for i in range(26):
        a = i / 26 * 6.283
        r = 40 + l.r.uniform(-4, 6)
        l.linea([(50 + 24 * math.cos(a), 50 + 24 * math.sin(a)), (50 + r * math.cos(a + 0.12), 50 + r * math.sin(a + 0.12))], g=2)
    l.curva(50, 50, 25, 24)
    l.curva(41, 43, 5, 6, g=1.8); l.punto(43, 44, 2)
    l.curva(61, 41, 7, 7, g=1.8); l.punto(59, 39, 2)
    l.relleno([(45, 52), (56, 51), (50, 58)], TINTA)
    l.linea([(50, 57), (50, 62), (42, 66), (37, 62)], g=2)
    l.linea([(50, 62), (58, 66), (64, 61)], g=2)
    l.relleno([(44, 65), (47, 65), (45, 71)], TINTA)
    for y in (55, 58, 61):
        l.linea([(38, y), (22, y - 3)], g=1); l.linea([(62, y), (79, y - 4)], g=1)


def ancla(l):
    l.curva(50, 17, 7, 7, g=3)
    l.linea([(50, 24), (53, 55), (50, 82)], g=4.5)
    l.linea([(31, 34), (70, 30)], g=4)
    l.curva(50, 58, 31, 26, 10, 165, g=4.5)
    l.linea([(75, 66), (83, 60), (86, 70)], g=3); l.linea([(24, 69), (17, 62), (13, 71)], g=3)
    l.relleno([(14, 44), (88, 40), (87, 55), (15, 59)], (206, 190, 160, 255))
    l.linea([(14, 44), (88, 40), (87, 55), (15, 59), (14, 44)], g=1.8)
    l.letras("CAN'T SWIM", 51, 49.5, 13.5, "Bangers.ttf", torcido=4, salto=0.6, grosor=0.1)


def alambre(l):
    for f in (0, math.pi):
        l.linea([(2 + i * 1.6, 50 + 5 * math.sin(i * 0.42 + f)) for i in range(61)], g=2.2, temblor=0.3)
    for x in (14, 37, 63, 86):
        l.linea([(x - 6, 38), (x + 5, 63)], g=2); l.linea([(x + 6, 39), (x - 4, 61)], g=2)
    l.letras("tuff", 50, 80, 18)


def retrato(l):
    l.curva(50, 44, 24, 32)
    l.curva(39, 38, 6, 3.5, g=1.8); l.punto(39, 38, 2)
    l.curva(63, 42, 4, 5.5, g=1.8); l.punto(65, 42, 2)
    l.linea([(33, 30), (45, 33)], g=2.4); l.linea([(57, 34), (70, 29)], g=2.4)
    l.linea([(52, 36), (57, 52), (48, 53)], g=2)
    l.curva(50, 62, 12, 5, 0, 180, g=2)
    l.linea([(38, 62), (62, 62)], g=1.8)
    for x in (43, 47, 51, 55, 59):
        l.linea([(x, 62), (x, 66)], g=1)
    for i in range(16):
        a = math.pi + i / 15 * math.pi
        l.curva(50 + 25 * math.cos(a), 40 + 31 * math.sin(a), 6, 5, g=1.8)
    l.letras("grandma?", 50, 88, 17)


def delfin(l):
    l.linea([(8, 62), (16, 44), (34, 28), (58, 24), (74, 34), (92, 38), (93, 43), (76, 46), (58, 46), (36, 52), (20, 66), (8, 62)], g=2.6)
    l.linea([(8, 62), (2, 76), (15, 70), (24, 80), (20, 66)], g=2.6)
    l.linea([(48, 25), (44, 11), (60, 24)], g=2.6)
    l.linea([(52, 47), (50, 62), (61, 47)], g=2.6)
    l.punto(74, 38, 2.2)
    l.linea([(70, 32), (78, 34)], g=1.8)
    l.linea([(80, 43), (88, 41), (90, 36)], g=1.6)
    for x in (52, 66, 80):
        l.curva(x, 80, 7, 6, 180, 360, g=2)


def sopa(l):
    l.linea([(12, 48), (88, 46)], g=3)
    l.curva(50, 47, 37, 34, 2, 178, g=3)
    l.linea([(38, 81), (36, 88), (64, 88), (62, 81)], g=2.6)
    for x in (34, 50, 66):
        l.linea([(x + 4 * math.sin(i * 0.8), 38 - i * 2.6) for i in range(11)], g=2)
    l.letras("SOUP", 50, 62, 22, "Bangers.ttf", torcido=6)


def tinta_gastada(l):
    """La tinta vieja: corrida y con partes que no agarraron."""
    a = l.img.getchannel("A")
    chico = Image.new("L", (36, 36))
    chico.putdata([l.r.randint(165, 255) for _ in range(36 * 36)])
    from PIL import ImageChops, ImageFilter
    l.img.putalpha(ImageChops.multiply(a.filter(ImageFilter.GaussianBlur(3)), chico.resize(a.size, Image.BICUBIC)))


TATUAJES = [mama, beso, no_regerts, leon, ancla, alambre, retrato, delfin, sopa]


# ---------------------------------------------------------------- estampas (1024x768)
def cartel(renglones, color, letra, archivo, extra=None):
    img = Image.new("RGBA", (1024, 768), color[:3] + (0,))
    d = ImageDraw.Draw(img)
    alto = 700 / len(renglones)
    y = 34
    for r in renglones:
        t = int(alto)
        while fuente(letra, t).getlength(r) > 940 or fuente(letra, t).getbbox(r)[3] - fuente(letra, t).getbbox(r)[1] > alto * 0.86:
            t -= 4
        d.text((512, y + alto / 2), r, font=fuente(letra, t), fill=color, anchor="mm")
        y += alto
    if extra:
        extra(d, color)
    # Estampa lavada mil veces: le faltan pedacitos
    r = random.Random(archivo)
    for _ in range(420):
        x, yy, a = r.uniform(0, 1024), r.uniform(0, 768), r.uniform(1, 4.5)
        d.ellipse([x - a, yy - a, x + a, yy + a], fill=color[:3] + (0,))
    img.save(archivo)


def gato(archivo):
    l = Lienzo(5)
    c = (236, 228, 208, 255)
    l.curva(50, 46, 26, 22, color=c, g=2.6)
    l.linea([(27, 36), (22, 12), (40, 25)], color=c, g=2.6); l.linea([(61, 26), (80, 14), (74, 37)], color=c, g=2.6)
    l.curva(40, 42, 6, 7, color=c, g=2); l.curva(61, 43, 8, 8, color=c, g=2)
    l.punto(42, 44, 2.4, c); l.punto(57, 41, 2.4, c)
    l.linea([(47, 52), (54, 52), (50, 56), (47, 52)], color=c, g=2)
    l.linea([(50, 56), (44, 61), (39, 58)], color=c, g=2); l.linea([(50, 56), (57, 61), (62, 57)], color=c, g=2)
    for y in (50, 54, 58):
        l.linea([(34, y), (14, y - 3)], color=c, g=1.4); l.linea([(67, y), (88, y - 5)], color=c, g=1.4)
    l.letras("dog", 50, 82, 24, color=c)
    img = Image.new("RGBA", (1024, 768), c[:3] + (0,))
    img.alpha_composite(l.img.resize((760, 760), Image.LANCZOS), (132, 4))
    img.save(archivo)


def estampas(a):
    n = lambda i: os.path.join(a, "estampa_%s.png" % i)
    def tachado(d, c):
        d.line([(60, 660), (970, 110)], fill=(176, 32, 28, 255), width=44)
        d.line([(70, 120), (950, 670)], fill=(176, 32, 28, 255), width=44)
    cartel(["I      ", "NAPS"], (232, 226, 210, 255), RUSSO, n("siestas"),
        lambda d, c: d.polygon([(610 + 13 * 16 * math.sin(t / 40 * 6.283) ** 3, 190 - 13 * (13 * math.cos(t / 40 * 6.283) - 5 * math.cos(t / 20 * 6.283) - 2 * math.cos(t / 40 * 3 * 6.283) - math.cos(t / 10 * 6.283)) * 0.8) for t in range(40)], fill=(186, 34, 34, 255)))
    cartel(["WORLD'S", "OKAYEST", "DAD"], (240, 196, 84, 255), "Bangers.ttf", n("papa"))
    cartel(["ERROR 404", "ABS", "NOT FOUND"], (118, 226, 128, 255), PIXEL, n("abs"))
    cartel(["I PAUSED", "MY GAME", "FOR THIS"], (235, 235, 235, 255), PIXEL, n("pausa"))
    cartel(["TEAM BUILDING", "2019", "mandatory fun"], (236, 232, 220, 255), RUSSO, n("equipo"))
    cartel(["FREE", "HUGS"], (236, 232, 220, 255), "Bangers.ttf", n("abrazos"), tachado)
    cartel(["BARELY", "SURVIVING"], (226, 98, 62, 255), "Bangers.ttf", n("apenas"))
    gato(n("gato"))


def _buscar(pista):
    return next(f for f in sorted(os.listdir(FUENTES)) if pista in f.lower() and f.lower().endswith((".ttf", ".otf")))


RUSSO = _buscar("russo")
PIXEL = _buscar("press")

if __name__ == "__main__":
    for i, f in enumerate(TATUAJES):
        l = Lienzo(i + 3)
        f(l)
        tinta_gastada(l)
        l.guardar(os.path.join(RAIZ, "assets", "personajes", "tatuajes", f.__name__ + ".png"))
    estampas(sys.argv[1])
