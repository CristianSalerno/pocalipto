"""Lienzos de grabados y huellas (Python normal con PIL, fuera de Blender). Ver TALLER.md.

Todo en milímetros. lado 'der': u=f, v=y · 'izq': igual, pero el texto se lee bien desde la izquierda ·
'sup': u=x, v=f (visto de arriba, boca hacia arriba) · 'tras': u=x, v=y.
Capas: altura (mm, negativo = hundido), huella, blanco y rojo (pintura en el fondo del grabado).
"""
import math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

LETRA = "/System/Library/Fonts/Supplemental/DIN Condensed Bold.ttf"
LETRA2 = "/System/Library/Fonts/Supplemental/Arial Bold.ttf"


class Lienzo:
    def __init__(s, lado, u0, u1, v0, v1, ppmm=10):
        s.lado, s.u0, s.u1, s.v0, s.v1, s.k = lado, u0, u1, v0, v1, ppmm
        s.w, s.h = int((u1 - u0) * ppmm), int((v1 - v0) * ppmm)
        s.pix = np.zeros((s.h, s.w, 4), np.float32)

    def _p(s, u, v):
        x = (u - s.u0) * s.k
        return (s.w - x if s.lado == "izq" else x, (s.v1 - v) * s.k)

    def _capa(s): return Image.new("L", (s.w, s.h), 0)

    def _suma(s, im, hondo=0.0, blanco=0.0, rojo=0.0, borroso=.04, huella=0.0):
        if borroso: im = im.filter(ImageFilter.GaussianBlur(borroso * s.k))
        a = np.asarray(im, np.float32) / 255
        if s.lado == "izq": a = a[:, ::-1]
        for i, c in ((0, -hondo), (1, huella)): s.pix[..., i] += a * c
        for i, c in ((2, blanco), (3, rojo)):
            if c: s.pix[..., i] = np.maximum(s.pix[..., i], a * c)

    def texto(s, t, u, v, alto, hondo=.12, blanco=0, rojo=0, letra=LETRA, giro=0, **k):
        """Centrado en (u, v); alto de la letra en mm."""
        f = ImageFont.truetype(letra, max(8, int(alto * s.k * 1.38))); im = s._capa()
        c = f.getbbox(t); tm = Image.new("L", (c[2] - c[0] + 8, c[3] - c[1] + 8), 0)
        ImageDraw.Draw(tm).text((4 - c[0], 4 - c[1]), t, 255, font=f)
        if giro: tm = tm.rotate(giro, expand=True, resample=Image.BICUBIC)
        x, y = s._p(u, v); im.paste(tm, (int(x - tm.width / 2), int(y - tm.height / 2)))
        s._suma(im, hondo, blanco, rojo, **k)

    def poligono(s, pts, hondo=.12, **k):
        im = s._capa(); ImageDraw.Draw(im).polygon([s._p(*p) for p in pts], fill=255); s._suma(im, hondo, **k)

    def linea(s, pts, ancho=.3, hondo=.12, cerrada=False, **k):
        im = s._capa(); q = [s._p(*p) for p in pts]; q += q[:2] if cerrada else []
        ImageDraw.Draw(im).line(q, fill=255, width=max(1, round(ancho * s.k)), joint="curve"); s._suma(im, hondo, **k)

    def circulo(s, u, v, r, ancho=None, hondo=.12, **k):
        im = s._capa(); x, y = s._p(u, v); R = r * s.k; c = [x - R, y - R, x + R, y + R]; d = ImageDraw.Draw(im)
        d.ellipse(c, fill=255) if ancho is None else d.ellipse(c, outline=255, width=max(1, round(ancho * s.k)))
        s._suma(im, hondo, **k)

    def estrella(s, u, v, r, hondo=.15, dentro=.40, **k):
        s.poligono([(u + (r if i % 2 == 0 else r * dentro) * math.sin(math.pi * i / 5), v + (r if i % 2 == 0 else r * dentro) * math.cos(math.pi * i / 5)) for i in range(10)], hondo, **k)

    def cuadricula(s, zona, paso=1.2, hondo=.35, angulo=30, fuera=None):
        """Zigrinado en rombos dentro de un polígono [(u, v)]. Pirámides de verdad, no rayas. fuera = polígono que queda liso."""
        im = s._capa(); d = ImageDraw.Draw(im); d.polygon([s._p(*p) for p in zona], fill=255)
        if fuera: d.polygon([s._p(*p) for p in fuera], fill=0)
        m = np.asarray(im.filter(ImageFilter.GaussianBlur(.15 * s.k)), np.float32) / 255
        if s.lado == "izq": m = m[:, ::-1]
        yy, xx = np.mgrid[0:s.h, 0:s.w] / s.k; w = math.radians(angulo)
        def dientes(t): return np.abs((t / paso) % 1.0 - .5) * 2          # 0 en el surco, 1 en la cresta
        a = np.minimum(1, 1.5 * dientes(xx * math.sin(w) + yy * math.cos(w))); b = np.minimum(1, 1.5 * dientes(xx * math.sin(w) - yy * math.cos(w)))
        s.pix[..., 0] -= m * hondo * (1 - np.minimum(a, b))

    def rayas(s, zona, paso=1.0, hondo=.3, angulo=90):
        """Estrías paralelas dentro de un polígono. angulo 90 = verticales."""
        im = s._capa(); ImageDraw.Draw(im).polygon([s._p(*p) for p in zona], fill=255)
        m = np.asarray(im, np.float32) / 255
        if s.lado == "izq": m = m[:, ::-1]
        yy, xx = np.mgrid[0:s.h, 0:s.w] / s.k; w = math.radians(angulo)
        t = xx * math.sin(w) + yy * math.cos(w)
        s.pix[..., 0] -= m * hondo * (1 - np.minimum(1, 1.6 * np.abs((t / paso) % 1.0 - .5) * 2))

    def huella(s, u, v, r=8, giro=0, fuerza=1.0, semilla=1):
        """Una huella dactilar que sólo se nota en el brillo."""
        rnd = np.random.default_rng(semilla); yy, xx = np.mgrid[0:s.h, 0:s.w] / s.k
        X = xx + s.u0 - u; Y = s.v1 - yy - v; w = math.radians(giro); X, Y = X * math.cos(w) + Y * math.sin(w), -X * math.sin(w) + Y * math.cos(w)
        d = np.sqrt((X / .72) ** 2 + Y ** 2); f = rnd.uniform(0, 6, 4)
        t = np.sqrt((X * 1.25) ** 2 + (Y + 1.5 + .06 * X * X) ** 2) + .5 * np.sin(X * .5 + f[0]) + .4 * np.sin(Y * .6 + f[1])
        cresta = .5 + .5 * np.sin(t * math.tau / .55); roto = .55 + .45 * np.sin(X * .9 + f[2]) * np.sin(Y * .7 + f[3])
        s.pix[..., 1] = np.maximum(s.pix[..., 1], np.clip((r - d) / (r * .35), 0, 1) * cresta * roto * fuerza)

    def guardar(s, ruta, vista=None):
        np.save(ruta, dict(pix=s.pix, u0=s.u0, u1=s.u1, v0=s.v0, v1=s.v1))
        if vista:
            a = s.pix[..., 0]; im = Image.fromarray(np.uint8(np.clip(128 + a * 250, 0, 255)))
            (im.transpose(Image.FLIP_LEFT_RIGHT) if s.lado == "izq" else im).save(vista)
