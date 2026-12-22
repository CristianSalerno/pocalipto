"""Texturas de la ropa: tejido, costuras, dobladillos, desgaste, transpiración y mugre. Todo dibujado por código.
Salen PNG (color casi blanco, normal, orm, zonas) para tools/personajes/texturas.gd."""
import os, sys
import numpy as np
from scipy import ndimage as nd
from PIL import Image, ImageDraw, ImageFont

SALE = os.environ.get("ROPA_PNG", "/private/tmp/ropa_png"); os.makedirs(SALE, exist_ok=True)


def suave(a, b, x): t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def ruido(S, escala, semilla, octavas=4, forma=None):
    """0..1, manchas de «escala» píxeles."""
    r = np.random.RandomState(semilla); out = np.zeros((S, S)); a = 1.; t = 0.
    for k in range(octavas):
        e = max(escala / 2 ** k, 1.); n = int(np.ceil(S / e)) + 4; q = r.rand(n, n); z = nd.zoom(q, e, order=3)
        out += a * z[int(e):int(e) + S, int(e):int(e) + S]; t += a; a *= .5
    out /= t; return np.clip((out - .5) * 1.7 + .5, 0, 1)


class Lienzo:
    def __init__(s, S, semilla=1):
        s.S = S; s.sem = semilla; s.color = np.full((S, S, 3), .93); s.alto = np.zeros((S, S)); s.zonas = np.zeros((S, S, 3)); s.rug = np.full((S, S), .92); s.metal = np.zeros((S, S)); s.ao = np.ones((S, S)); s.y, s.x = np.mgrid[0:S, 0:S].astype(float)
    # ---- distancias
    def lejos(s, *lineas):
        """Distancia (px) a una o varias líneas [(n, 2)]"""
        k = 2; im = Image.new("L", (s.S * k, s.S * k), 0); d = ImageDraw.Draw(im)
        for l in lineas: d.line([tuple(q) for q in np.asarray(l) * k], fill=255, width=1)
        return nd.distance_transform_edt(np.asarray(im) == 0)[::k, ::k] / k
    def dentro(s, pol, borde=1.):
        k = 2; im = Image.new("L", (s.S * k, s.S * k), 0); ImageDraw.Draw(im).polygon([tuple(q) for q in np.asarray(pol) * k], fill=255); return nd.gaussian_filter(np.asarray(im) / 255., borde)[::k, ::k]
    def caja(s, x, y, w, h, borde=.6): return s.dentro([(x, y), (x + w, y), (x + w, y + h), (x, y + h)], borde)
    # ---- pintura
    def mezclar(s, m, c): m = np.clip(m, 0, 1)[..., None]; s.color = s.color * (1 - m) + np.asarray(c, float) * m
    def multiplicar(s, m, c): m = np.clip(m, 0, 1)[..., None]; s.color *= 1 - m * (1 - np.asarray(c, float))
    def zona(s, m, k): m = np.clip(m, 0, 1); s.zonas *= (1 - m)[..., None]; s.zonas[..., k] = np.maximum(s.zonas[..., k], m)
    # ---- tejidos
    def punto(s, f=1.):
        """Tejido de remera, chico."""
        t = np.sin(s.x * 2 * np.pi / 3.0) * .5 + np.sin(s.y * 2 * np.pi / 4. + np.sin(s.x * 2 * np.pi / 3.) * 1.2) * .5; r = ruido(s.S, 2.5, s.sem + 5, 1); s.alto += f * (.10 * t + .25 * (r - .5)); s.color *= (1 + .025 * t + .06 * (r - .5))[..., None]
    def sarga(s, f=1., paso=5.):
        """Tejido cruzado (jean, gabardina)."""
        t = np.sin((s.x + s.y * 1.6) * 2 * np.pi / paso); r = ruido(s.S, 3., s.sem + 6, 2); h = ruido(s.S, 2., s.sem + 7, 1); s.alto += f * (.22 * t + .3 * (r - .5)); s.color *= (1 + .05 * f * t + .16 * f * (r - .5) + .08 * f * (h - .5))[..., None]
    def costura(s, lineas, hondo=1.2, ancho=1.6, frunce=1.0):
        """Unión de dos paños: surco y fruncidos chicos a los costados."""
        d = s.lejos(*lineas); r = ruido(s.S, 9, s.sem + 11, 2); s.alto -= hondo * np.exp(-(d / ancho) ** 2); s.alto += frunce * .9 * (r - .5) * np.exp(-(d / 9) ** 2); s.multiplicar(.42 * np.exp(-(d / ancho) ** 2), (.35, .32, .30)); s.multiplicar(.16 * np.exp(-(d / 7) ** 2), (.6, .56, .52)); return d
    def puntadas(s, linea, largo=5., hueco=2.6, ancho=1.1, color=(1., .98, .94), zona=None, alto=.9):
        """Hilo: rayitas a lo largo de la línea."""
        l = np.asarray(linea, float); seg = np.r_[0, np.cumsum(np.linalg.norm(np.diff(l, axis=0), axis=1))]; k = 3; im = Image.new("L", (s.S * k, s.S * k), 0); d = ImageDraw.Draw(im); t = 0.
        while t < seg[-1]:
            a, b = ([np.interp(z, seg, l[:, j]) * k for j in (0, 1)] for z in (t, min(t + largo, seg[-1]))); d.line([tuple(a), tuple(b)], fill=255, width=max(1, int(ancho * k))); t += largo + hueco
        m = np.asarray(im.resize((s.S, s.S), Image.BOX)) / 255.; som = nd.gaussian_filter(m, 1.4); s.multiplicar(som * .7, (.55, .52, .5)); s.alto += alto * m - som * .8; s.mezclar(m * .85, color)
        if zona is not None: s.zona(m, zona)
    def dobladillo(s, linea, hacia, ancho=13., dobles=True, zona=None):
        """linea: el borde; hacia (dx, dy): hacia adentro de la tela."""
        l = np.asarray(linea, float); n = np.asarray(hacia, float); d = s.lejos(l); s.alto += .8 * suave(ancho + 1.5, ancho - 1, d); s.multiplicar(.35 * np.exp(-((d - ancho - 1) / 2.) ** 2), (.4, .37, .35)); s.puntadas(l + n * (ancho - 3), zona=zona)
        if dobles: s.puntadas(l + n * (ancho - 7), zona=zona)
        r = ruido(s.S, 7, s.sem + 21, 2); s.alto += 1.1 * (r - .5) * suave(ancho + 3, 2, d); return d
    # ---- uso
    def manchas(s, n, tam, fuerza, color, semilla, donde=None):
        r = np.random.RandomState(semilla); m = np.zeros((s.S, s.S)); q = ruido(s.S, 40, semilla + 1, 4)
        for _ in range(n):
            x, y = r.rand(2) * s.S if donde is None else np.asarray(donde[r.randint(len(donde))]) + r.randn(2) * tam * .6; t = tam * r.uniform(.4, 1.2); d = np.hypot((s.x - x) * r.uniform(.7, 1.3), (s.y - y) * r.uniform(.7, 1.3)) / t + (q - .5) * 1.3
            m = np.maximum(m, suave(1., .75, d) * r.uniform(.4, 1.) * (.65 + .35 * suave(.5, .95, d)))
        s.multiplicar(m * fuerza, color); return m
    def transpirar(s, x, y, rx, ry, fuerza=.5):
        q = ruido(s.S, 46, s.sem + int(x) % 97, 4); d = np.hypot((s.x - x) / rx, (s.y - y) / ry) + (q - .5) * .55; s.multiplicar(suave(1.05, .55, d) * fuerza, (.72, .68, .56)); s.multiplicar(np.exp(-((d - 1) / .05) ** 2) * fuerza * .55, (.70, .62, .46)); s.rug -= .12 * suave(1.05, .6, d) * fuerza
    def salpicar(s, n, semilla, color=(.35, .27, .2), tam=(1, 4), fuerza=.7):
        r = np.random.RandomState(semilla); k = 2; im = Image.new("L", (s.S * k, s.S * k), 0); d = ImageDraw.Draw(im)
        for _ in range(n):
            c = r.rand(2) * s.S
            for _ in range(r.randint(1, 7)): x, y = (c + r.randn(2) * 14) * k; t = r.uniform(*tam) * k * .5 * r.rand(); d.ellipse([x - t, y - t * r.uniform(.6, 1.6), x + t, y + t], fill=int(255 * r.uniform(.4, 1)))
        s.multiplicar(nd.gaussian_filter(np.asarray(im) / 255., .8)[::k, ::k] * fuerza, color)
    def usar(s, mugre=.5, color=(.62, .54, .44)):
        a, b = ruido(s.S, 210, s.sem + 31, 5), ruido(s.S, 70, s.sem + 32, 4); s.multiplicar(suave(.42, .85, a * .6 + b * .4) * mugre, color); s.multiplicar(suave(.5, .2, b) * mugre * .25, (.8, .78, .76))
    def arrugar(s, fuerza, escala=(60, 16), giro=0., semilla=0, mascara=1.):
        """Arrugas esculpidas finas, alargadas."""
        c, q = np.cos(giro), np.sin(giro); u, v = (s.x * c + s.y * q) / escala[0], (-s.x * q + s.y * c) / escala[1]; r = np.random.RandomState(s.sem * 7 + semilla).rand(300, 300); w = ruido(s.S, 80, s.sem + semilla, 2) * 1.5; h = nd.map_coordinates(r, [v + w + 150, u + w + 150], order=3, mode="nearest"); h = 1 - np.abs(h - .5) * 2.4; h = np.clip(h, 0, 1) ** 2
        h = nd.gaussian_filter(h, 1.2); s.alto += fuerza * h * mascara; s.color *= (1 - .10 * np.clip(fuerza / 4, 0, 1) * (.5 - h) * mascara)[..., None]
    def bandas(s, k=.35): s.color = np.clip(s.color, 0, 1)
    def guardar(s, nombre, fuerza=1.6, carpeta=None):
        h = nd.gaussian_filter(s.alto, .5); gx, gy = nd.sobel(h, 1) / 8 * fuerza, nd.sobel(h, 0) / 8 * fuerza; n = np.stack([-gx, gy, np.ones_like(h)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
        cav = np.clip((nd.gaussian_filter(s.alto, 6) - s.alto) * .12, 0, .5); ao = np.clip(s.ao - cav, 0, 1); c = carpeta or SALE
        g = lambda q, t: Image.fromarray((np.clip(q, 0, 1) * 255 + .5).astype(np.uint8)).save(os.path.join(c, f"{nombre}_{t}.png"))
        g(s.color, "color"); g(n * .5 + .5, "normal"); g(np.stack([ao, np.clip(s.rug, .05, 1), s.metal], -1), "orm"); g(s.zonas, "zonas"); print("textura", nombre, s.S, flush=True)
