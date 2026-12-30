# TEXTURAS DE LAS GASOLINERAS Y LA ENERGÍA (22/12/2026): todas propias, hechas con ruido y texto (nada de internet).
#   python3 _referencias/blender/energia/texturas.py <repo>
# Guarda assets/energia/texturas/*.jpg|png y regiones.json (dónde está cada cartel dentro de las láminas).
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

REPO = sys.argv[1] if len(sys.argv) > 1 else os.getcwd()
AQUI = os.path.join(REPO, "_referencias", "blender", "energia")
SALIDA = os.path.join(REPO, "assets", "energia", "texturas")
os.makedirs(SALIDA, exist_ok=True)


# ------------------------------------------------------------------ ruido que se repite sin costura
def ruido(n, beta, semilla, ax=1.0, ay=1.0):
    """Ruido fractal repetible (0..1, repartido parejo). ax/ay grandes: se estira en ese eje."""
    r = np.random.default_rng(semilla)
    f = np.fft.fft2(r.standard_normal((n, n)))
    fy = np.fft.fftfreq(n)[:, None] * n * ay
    fx = np.fft.fftfreq(n)[None, :] * n * ax
    k = np.sqrt(fx * fx + fy * fy)
    k[0, 0] = 1.0
    f *= k ** (-beta / 2.0 * 1.6)
    f[0, 0] = 0
    h = np.real(np.fft.ifft2(f))
    orden = np.argsort(np.argsort(h.ravel()))
    return (orden / (n * n - 1.0)).reshape(n, n)


def paso(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mezcla(a, b, t):
    t = np.asarray(t)
    if t.ndim == 2:
        t = t[..., None]
    return a * (1 - t) + b * t


def C(h):
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)])


def chorrear(m, largo, caida):
    """Chorreado hacia abajo de una máscara (repetible)."""
    out = m.copy()
    act = m.copy()
    for _ in range(largo):
        act = np.roll(act, 1, axis=0) * caida
        out = np.maximum(out, act)
    return out


def relieve(h, fuerza):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * fuerza
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * fuerza
    n = np.stack([-dx, dy, np.ones_like(h)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return n * 0.5 + 0.5


def guardar(nombre, a, calidad=90):
    a = np.clip(a, 0, 1)
    im = Image.fromarray((a * 255 + 0.5).astype(np.uint8))
    if nombre.endswith(".jpg"):
        im.convert("RGB").save(os.path.join(SALIDA, nombre), quality=calidad, subsampling=0 if "relieve" in nombre else 2)
    else:
        im.save(os.path.join(SALIDA, nombre), optimize=True)


def orm(rug, met=0.0, oc=1.0):
    u = np.ones_like(rug)
    return np.stack([u * oc, rug, u * met], -1)


def color_oxido(n, s):
    a, b, c = ruido(n, 1.5, s), ruido(n, 0.9, s + 1), ruido(n, 2.0, s + 2)
    col = mezcla(C("3a2015"), C("7a4022"), a)
    col = mezcla(col, C("98592c"), paso(0.6, 1.0, b * 0.6 + c * 0.4) * 0.8)
    return col * (0.75 + 0.4 * b[..., None])


# ------------------------------------------------------------------ materiales
def pinturas():
    n = 512
    g, m, f = ruido(n, 2.2, 1), ruido(n, 1.3, 2), ruido(n, 0.7, 3)
    v = ruido(n, 1.8, 5, ax=0.6, ay=5)          # vetas verticales de mugre
    campo = g * 0.62 + m * 0.28 + f * 0.10
    ox = paso(0.735, 0.765, campo)
    borde = paso(0.700, 0.735, campo) * (1 - ox)   # pintura levantada alrededor
    pic = paso(0.975, 0.985, ruido(n, 0.55, 8)) * paso(0.35, 0.8, g)
    ox = np.maximum(ox, pic)
    ch = chorrear(ox, 90, 0.965) * (1 - ox) * paso(0.25, 0.75, ruido(n, 1.2, 9, ax=0.4, ay=6))
    # rayones
    ray = Image.new("L", (n, n), 0)
    d = ImageDraw.Draw(ray)
    r = np.random.default_rng(4)
    for _ in range(34):
        x, y, a, l = r.uniform(0, n), r.uniform(0, n), r.normal(0, 0.5), r.uniform(15, 90)
        for ox_ in (-n, 0, n):
            for oy_ in (-n, 0, n):
                d.line([x + ox_, y + oy_, x + ox_ + l * np.cos(a), y + oy_ + l * np.sin(a)], fill=int(r.uniform(60, 190)))
    ray = np.asarray(ray) / 255.0
    oxc = color_oxido(n, 20)
    for nombre, base in (("roja", "a81f17"), ("crema", "d9cba6"), ("turquesa", "2b8a86"), ("amarilla", "d99a1c"),
                         ("blanca", "e2e0d8")):
        b = C(base)
        col = np.ones((n, n, 3)) * b
        col = mezcla(col, b * 0.55 + 0.33, paso(0.45, 1, m) * 0.30)       # descolorida por el sol
        col *= (0.90 + 0.16 * f)[..., None]
        col = mezcla(col, col * C("8a745a"), paso(0.45, 1.0, v) * 0.55)
        col = mezcla(col, C("b9b2a4"), ray * 0.45)
        col = mezcla(col, b * 0.4 + 0.42, borde * 0.55)
        col = mezcla(col, C("6e3a1c"), ch * 0.62)
        col = mezcla(col, oxc, ox)
        guardar("pintura_%s.jpg" % nombre, col)
    rug = 0.42 + 0.16 * f + 0.14 * paso(0.4, 1, v)
    rug = mezcla(rug[..., None], np.array([0.92]), ox)[..., 0]
    guardar("pintura_orm.jpg", orm(rug))
    guardar("pintura_relieve.jpg", relieve(-ox * 0.8 + borde * 0.35 + f * 0.12 * ox, 1.6))


def oxido():
    n = 512
    col = color_oxido(n, 40)
    g, f = ruido(n, 1.7, 43), ruido(n, 0.8, 44)
    v = ruido(n, 1.6, 45, ax=0.5, ay=5)
    col = mezcla(col, C("4a423c"), paso(0.62, 0.9, g) * 0.55)
    col = mezcla(col, C("8c5630"), paso(0.6, 1, v) * 0.35)
    guardar("oxido.jpg", col * 1.12)
    guardar("oxido_orm.jpg", orm(0.72 + 0.22 * f))
    guardar("oxido_relieve.jpg", relieve(g * 0.6 + f * 0.35, 2.2))


def galvanizado():
    n = 512
    g, m, f = ruido(n, 2.0, 61), ruido(n, 1.2, 62), ruido(n, 0.6, 63)
    v = ruido(n, 1.7, 64, ax=0.4, ay=6)
    col = mezcla(C("85898a"), C("aeb1ae"), m) * (0.92 + 0.14 * f)[..., None]
    col = mezcla(col, C("6b5c4c"), paso(0.5, 1, v) * 0.5)
    ox = paso(0.60, 0.80, g * 0.6 + m * 0.25 + v * 0.15)
    col = mezcla(col, color_oxido(n, 66), ox * 0.93)
    guardar("galvanizado.jpg", col)
    guardar("galvanizado_orm.jpg", np.stack([np.ones((n, n)), 0.45 + 0.15 * f + 0.35 * ox, 0.55 * (1 - ox)], -1))


def metal():
    n = 512
    f = ruido(n, 0.9, 71, ax=0.25, ay=3)
    m, g = ruido(n, 1.3, 72), ruido(n, 1.9, 73)
    col = np.ones((n, n, 3)) * 0.74 * (0.86 + 0.2 * f)[..., None]
    col = mezcla(col, C("6a5a48"), paso(0.6, 1, m) * 0.5)
    ox = paso(0.80, 0.86, g * 0.6 + m * 0.4)
    col = mezcla(col, color_oxido(n, 75), ox * 0.9)
    guardar("metal.jpg", col)
    guardar("metal_orm.jpg", np.stack([np.ones((n, n)), 0.34 + 0.2 * m + 0.4 * ox, 0.8 * (1 - ox)], -1))


def grietas(n, celdas, semilla, ancho):
    """Líneas de rotura: bordes de Voronoi torcidos por ruido, solo en algunas zonas."""
    r = np.random.default_rng(semilla)
    pts = r.uniform(0, n, (celdas, 2))
    yy, xx = np.mgrid[0:n, 0:n].astype(float)
    xx += (ruido(n, 1.5, semilla + 1) - 0.5) * n * 0.10
    yy += (ruido(n, 1.5, semilla + 2) - 0.5) * n * 0.10
    d1 = np.full((n, n), 1e9)
    d2 = np.full((n, n), 1e9)
    for (px, py) in pts:
        dx = np.abs(xx - px)
        dx = np.minimum(dx, np.abs(n - dx))
        dy = np.abs(yy - py)
        dy = np.minimum(dy, np.abs(n - dy))
        dd = np.hypot(dx, dy)
        d2 = np.minimum(d2, np.maximum(dd, d1))
        d1 = np.minimum(d1, dd)
    lin = 1 - paso(ancho * 0.3, ancho, d2 - d1)
    return lin * paso(0.42, 0.58, ruido(n, 2.0, semilla + 3))


def hormigon():
    n = 1024
    g, m, f = ruido(n, 2.0, 81), ruido(n, 1.2, 82), ruido(n, 0.5, 83)
    col = mezcla(C("77736a"), C("a09b8f"), m * 0.6 + g * 0.4) * (0.88 + 0.2 * f)[..., None]
    gr = grietas(n, 9, 84, 5.0)
    man = paso(0.66, 0.86, ruido(n, 2.3, 88) * 0.8 + m * 0.2)
    col = mezcla(col, C("38332d"), man * 0.62)                                   # aceite viejo
    col = mezcla(col, C("6d6b47"), paso(0.72, 0.95, ruido(n, 1.8, 89)) * 0.35)   # verdín
    pied = paso(0.965, 0.98, ruido(n, 0.7, 90))
    col = mezcla(col, C("5b564e"), pied * 0.6)
    col = mezcla(col, C("241f1a"), gr * 0.9)
    guardar("hormigon.jpg", col, 88)
    guardar("hormigon_orm.jpg", orm(0.88 - 0.38 * man + 0.06 * f), 85)
    guardar("hormigon_relieve.jpg", relieve(f * 0.22 + m * 0.25 - gr * 1.3 - pied * 0.4, 1.6))


def pared():
    """Bloque pintado: 4,8 m de lado, 12 bloques de 40 cm por 24 hiladas de 20 cm. Pintura saltada."""
    n = 1024
    yy, xx = np.mgrid[0:n, 0:n].astype(float)
    alto, ancho = n / 24.0, n / 12.0
    fila = np.floor(yy / alto)
    dx = ((xx + (fila % 2) * ancho / 2) % ancho)
    dy = yy % alto
    jx = np.minimum(dx, ancho - dx)
    jy = np.minimum(dy, alto - dy)
    junta = 1 - paso(0.9, 3.0, np.minimum(jx, jy))
    g, m, f = ruido(n, 2.1, 101), ruido(n, 1.2, 102), ruido(n, 0.6, 103)
    v = ruido(n, 1.7, 104, ax=0.35, ay=6)
    pel = paso(0.70, 0.725, g * 0.6 + m * 0.3 + f * 0.1)
    bor = paso(0.685, 0.70, g * 0.6 + m * 0.3 + f * 0.1) * (1 - pel)
    col = np.ones((n, n, 3)) * C("dcd8cc") * (0.93 + 0.1 * f)[..., None]
    col = mezcla(col, C("8d7d66"), paso(0.45, 1, v) * 0.50)
    col = mezcla(col, C("b3aa96"), paso(0.5, 1, m) * 0.35)
    bloque = mezcla(C("7d7468"), C("978c7c"), m) * (0.8 + 0.3 * f)[..., None]
    col = mezcla(col, C("f0ece0"), bor * 0.5)
    col = mezcla(col, bloque, pel)
    col *= (1 - junta * (0.22 + 0.25 * pel))[..., None]
    gr = grietas(n, 9, 108, 2.4) * 0.8
    col = mezcla(col, C("3a342c"), gr)
    guardar("pared.jpg", col, 88)
    guardar("pared_orm.jpg", orm(0.72 + 0.2 * pel + 0.05 * f), 85)
    guardar("pared_relieve.jpg", relieve(-junta * 1.1 - pel * 0.5 + f * (0.08 + 0.25 * pel) - gr * 1.2, 1.7))


def madera():
    """Tablas verticales (1,2 m: 8 tablas de 15 cm) con pintura vieja comida."""
    n = 1024
    yy, xx = np.mgrid[0:n, 0:n].astype(float)
    k = 8
    an = n / k
    t = np.floor(xx / an).astype(int)
    r = np.random.default_rng(120)
    tono = r.uniform(0.74, 1.12, k)[t]
    corr = r.integers(0, n, k)
    veta = ruido(n, 1.25, 121, ax=0.7, ay=14)
    fina = ruido(n, 0.7, 122, ax=0.6, ay=20)
    for i in range(k):
        s = t == i
        veta = np.where(s, np.roll(veta, corr[i], 0), veta)
    dx = xx % an
    junta = 1 - paso(1.0, 5.0, np.minimum(dx, an - dx))
    col = mezcla(C("4d3f30"), C("9a8468"), veta * 0.65 + fina * 0.35) * tono[..., None]
    col = mezcla(col, C("8b867c"), paso(0.4, 1, ruido(n, 1.8, 123)) * 0.5)      # gris de intemperie
    pin = paso(0.52, 0.60, ruido(n, 1.7, 125, ax=1.0, ay=3) * 0.65 + fina * 0.35)
    col = mezcla(col, C("cfc7b4") * (0.88 + 0.16 * fina)[..., None], pin * 0.88)
    col = mezcla(col, C("5e4c38"), paso(0.65, 1, ruido(n, 1.7, 126, ax=0.5, ay=5)) * 0.45)
    clavo = np.zeros((n, n))
    for i in range(k):
        for y0 in (90, 602):
            for lado in (0.25, 0.75):
                clavo = np.maximum(clavo, 1 - paso(3, 5.5, np.hypot(xx - (i + lado) * an, yy - y0)))
    col = mezcla(col, C("5a2f18"), np.clip(chorrear(clavo, 80, 0.97) * 0.6, 0, 1))
    col = mezcla(col, C("2c1a10"), clavo)
    col *= (1 - junta * 0.82)[..., None]
    guardar("madera.jpg", col, 88)
    guardar("madera_orm.jpg", orm(0.80 + 0.12 * fina - 0.12 * pin), 85)
    guardar("madera_relieve.jpg", relieve(veta * 0.35 + fina * 0.3 + pin * 0.22 - junta * 2.0, 1.5))


def plastico():
    n = 512
    f, m, v = ruido(n, 0.8, 131), ruido(n, 1.5, 132), ruido(n, 1.7, 133, ax=0.5, ay=5)
    col = np.ones((n, n, 3)) * 0.93 * (0.94 + 0.08 * f)[..., None]
    col = mezcla(col, C("8c7a62"), paso(0.5, 1, m) * 0.42 + paso(0.6, 1, v) * 0.25)
    guardar("plastico.jpg", col)
    guardar("plastico_orm.jpg", orm(0.46 + 0.34 * paso(0.3, 1, m) + 0.06 * f))


def azulejo():
    n = 512
    k = 4
    an = n // k
    yy, xx = np.mgrid[0:n, 0:n]
    dam = ((xx // an + yy // an) % 2).astype(float)
    f, m, g = ruido(n, 0.7, 141), ruido(n, 1.4, 142), ruido(n, 2, 143)
    col = mezcla(C("cfc8b6"), C("7e2a22"), dam) * (0.9 + 0.12 * f)[..., None]
    j = np.minimum(np.minimum(xx % an, an - 1 - xx % an), np.minimum(yy % an, an - 1 - yy % an))
    junta = 1 - paso(0.5, 2.5, j)
    col = mezcla(col, C("5c5040"), paso(0.35, 1, m * 0.6 + g * 0.4) * 0.72)
    gr = grietas(n, 8, 145, 3.0)
    col = mezcla(col, C("2b241d"), np.maximum(junta * 0.8, gr * 0.85))
    guardar("azulejo.jpg", col)
    guardar("azulejo_orm.jpg", orm(0.42 + 0.45 * paso(0.3, 0.9, m)))


def vidrio():
    n = 512
    m, f, v = ruido(n, 1.6, 151), ruido(n, 0.7, 152), ruido(n, 1.7, 153, ax=0.4, ay=6)
    suc = np.clip(paso(0.35, 1, m) * 0.55 + paso(0.55, 1, v) * 0.45 + f * 0.08, 0, 1)
    col = mezcla(C("31423f"), C("a89c84"), suc)
    guardar("vidrio.png", np.concatenate([col, (0.24 + 0.55 * suc)[..., None]], -1))


def celda_solar():
    """Un panel entero: 6 x 10 celdas (u a lo ancho, v a lo alto)."""
    w, h = 512, 860
    S = 2
    im = Image.new("RGB", (w * S, h * S), (188, 190, 190))
    d = ImageDraw.Draw(im)
    r = np.random.default_rng(5)
    mx, my = 14 * S, 14 * S
    cw, ch = (w * S - 2 * mx) / 6, (h * S - 2 * my) / 10
    for i in range(6):
        for j in range(10):
            x, y = mx + i * cw, my + j * ch
            t = r.uniform(0.82, 1.15)
            c = tuple(int(q * t) for q in (17, 33, 74))
            g, e = 3 * S, 11 * S
            x0, y0, x1, y1 = x + g, y + g, x + cw - g, y + ch - g
            d.polygon([(x0 + e, y0), (x1 - e, y0), (x1, y0 + e), (x1, y1 - e), (x1 - e, y1), (x0 + e, y1), (x0, y1 - e), (x0, y0 + e)], fill=c)
            for q in range(1, 12):
                yy = y0 + (y1 - y0) * q / 12
                d.line([x0, yy, x1, yy], fill=tuple(int(k * 1.35 + 8) for k in c), width=1)
            for q in (0.25, 0.5, 0.75):
                xx = x0 + (x1 - x0) * q
                d.line([xx, y0 - g, xx, y1 + g], fill=(150, 156, 160), width=2 * S)
    a = np.asarray(im.resize((512, 1024), Image.LANCZOS)) / 255.0
    n = 1024
    m = ruido(n, 1.6, 161)[:, :512]
    v = ruido(n, 1.7, 162, ax=0.4, ay=5)[:, :512]
    polvo = paso(0.4, 1, m) * 0.34 + paso(0.6, 1, v) * 0.25
    yy = np.mgrid[0:n, 0:512][0] / n
    polvo = np.clip(polvo + paso(0.9, 1.0, yy) * 0.4, 0, 0.8)
    a = mezcla(a, C("9a8a6e"), polvo)
    guardar("celda_solar.jpg", a, 90)
    # vidrio astillado en una esquina (va en una textura aparte)
    gol = Image.new("L", (512, 1024), 0)
    dg = ImageDraw.Draw(gol)
    cx, cy = 390, 250
    for k in range(17):
        an = 2 * np.pi * k / 17 + r.uniform(-0.15, 0.15)
        p, L = np.array([cx, cy], float), r.uniform(50, 170)
        for q in range(6):
            an += r.uniform(-0.2, 0.2)
            p2 = p + L / 6 * np.array([np.cos(an), np.sin(an)])
            dg.line([*p, *p2], fill=190, width=2)
            p = p2
    a = mezcla(a, C("cfd4d4"), np.asarray(gol) / 255.0 * 0.75)
    guardar("celda_rota.jpg", a, 90)
    guardar("celda_solar_orm.jpg", orm(0.16 + 0.75 * polvo))


# ------------------------------------------------------------------ láminas de carteles
FUENTES = {k: os.path.join(REPO, "assets", "fuentes", v) for k, v in
           {"bang": "Pocalipto-Parador.ttf", "bung": "Pocalipto-Papel.ttf", "mano": "Pocalipto-Rotulador.ttf", "oeste": "Pocalipto-Oeste.ttf", "cinta": "Yellowtail-Regular.ttf",
            "ruso": "PTSansNarrow-Bold.ttf", "tec": "ChakraPetch-Bold.ttf", "led": "VT323-Regular.ttf"}.items()}
REG = {}


def fuente(k, t):
    return ImageFont.truetype(FUENTES[k], t)


class Lamina:
    def __init__(self, nombre, n=1024):
        self.nombre, self.n, self.S = nombre, n, 2
        self.im = Image.new("RGB", (n * 2, n * 2), (120, 110, 95))
        self.d = ImageDraw.Draw(self.im)
        self.rug = []

    def region(self, clave, x, y, w, h, fondo):
        REG[clave] = [self.nombre, x / self.n, y / self.n, (x + w) / self.n, (y + h) / self.n, w / h]
        S = self.S
        sub = Image.new("RGB", (w * S, h * S), fondo)
        return Cartel(self, sub, x, y, w, h)


class Cartel:
    def __init__(self, lam, im, x, y, w, h):
        self.lam, self.im, self.x, self.y, self.w, self.h = lam, im, x, y, w, h
        self.d = ImageDraw.Draw(im)

    def __enter__(self):
        return self

    def __exit__(self, *a):
        self.lam.im.paste(self.im, (self.x * 2, self.y * 2))

    def caja(self, x0, y0, x1, y1, c, r=0):
        self.d.rounded_rectangle([x0 * 2, y0 * 2, x1 * 2, y1 * 2], r * 2, fill=c)

    def marco(self, c, g=3, m=4):
        self.d.rectangle([m * 2, m * 2, (self.w - m) * 2, (self.h - m) * 2], outline=c, width=g * 2)

    def texto(self, t, cx, cy, tam, f, c, borde=None, gb=0, ancho=None, giro=0):
        tam = int(tam * {"bang": .84, "mano": .9}.get(f, 1))    # las nuestras son más anchas que las de antes
        ancho = min(ancho or 9999, 2 * min(cx, self.w - cx) * .95)   # nunca se sale de su cartel
        fu = fuente(f, tam * 2)
        l, a, r, b = self.d.textbbox((0, 0), t, font=fu, stroke_width=gb * 2)
        if ancho and r - l > ancho * 2:
            fu = fuente(f, int(tam * 2 * ancho * 2 / (r - l)))
            l, a, r, b = self.d.textbbox((0, 0), t, font=fu, stroke_width=gb * 2)
        capa = Image.new("RGBA", (r - l + 8, b - a + 8), (0, 0, 0, 0))
        ImageDraw.Draw(capa).text((4 - l, 4 - a), t, font=fu, fill=c, stroke_width=gb * 2, stroke_fill=borde)
        if giro:
            capa = capa.rotate(giro, expand=True, resample=Image.BICUBIC)
        self.im.paste(capa, (int(cx * 2 - capa.width / 2), int(cy * 2 - capa.height / 2)), capa)

    def pol(self, pts, c):
        self.d.polygon([(x * 2, y * 2) for x, y in pts], fill=c)

    def ovalo(self, cx, cy, rx, ry, c, borde=None, g=0):
        self.d.ellipse([(cx - rx) * 2, (cy - ry) * 2, (cx + rx) * 2, (cy + ry) * 2], fill=c, outline=borde, width=g * 2)

    def linea(self, pts, c, g):
        self.d.line([(x * 2, y * 2) for x, y in pts], fill=c, width=int(g * 2), joint="curve")

    def gota(self, cx, cy, r, c, borde):
        """Gota de nafta muerta: ojos en cruz y lengua afuera."""
        for k, col in ((1.14, borde), (1.0, c)):
            q = r * k
            pts = []
            for i in range(49):
                a = np.pi * 2 * i / 48
                x = q * np.sin(a)
                y = -q * np.cos(a)
                if y < 0:
                    s = -y / q
                    x *= (1 - s ** 1.6 * 0.55)
                    y *= 1 + 0.75 * s ** 2
                pts.append((cx + x, cy + y))
            self.pol(pts, col)
        for s in (-1, 1):
            e = r * 0.16
            ex, ey = cx + s * r * 0.36, cy - r * 0.05
            self.linea([(ex - e, ey - e), (ex + e, ey + e)], borde, r * 0.10)
            self.linea([(ex - e, ey + e), (ex + e, ey - e)], borde, r * 0.10)
        self.linea([(cx - r * 0.4, cy + r * 0.38), (cx + r * 0.4, cy + r * 0.38)], borde, r * 0.09)
        self.caja(cx + r * 0.05, cy + r * 0.38, cx + r * 0.32, cy + r * 0.72, "#d8584e", r * 0.12)

    def huella(self, cx, cy, r, c):
        """Huella de dinosaurio de tres dedos."""
        for a in (-0.78, 0.0, 0.78):
            ux, uy = np.sin(a), -np.cos(a)
            px, py = -uy, ux
            L, w = r * (1.15 if a == 0 else 1.0), r * 0.15
            b = (cx, cy + r * 0.45)
            self.pol([(b[0] + px * w * .6, b[1] + py * w * .6), (b[0] + ux * L * .6 + px * w, b[1] + uy * L * .6 + py * w),
                      (b[0] + ux * L * 1.15, b[1] + uy * L * 1.15),
                      (b[0] + ux * L * .6 - px * w, b[1] + uy * L * .6 - py * w), (b[0] - px * w * .6, b[1] - py * w * .6)], c)
        self.ovalo(cx, cy + r * 0.5, r * 0.25, r * 0.27, c)


ROJO, CREMA, TURQ, AMAR, NEGRO = "#ab1d15", "#efe3c2", "#1f7f7c", "#f0b020", "#1c1a18"


def carteles():
    L = Lamina("carteles")
    with L.region("lg_tienda", 0, 0, 1024, 112, ROJO) as c:
        c.texto("LAST GASP MART", 512, 56, 98, "bang", CREMA, "#4a0c08", 4, ancho=640)
        for x in (150, 874):
            c.gota(x, 66, 30, AMAR, "#2a1208")
    with L.region("lg_techo", 0, 112, 640, 112, CREMA) as c:
        c.caja(0, 88, 640, 112, ROJO)
        c.texto("LAST GASP", 360, 45, 86, "bang", ROJO, ancho=440)
        c.gota(92, 52, 28, AMAR, "#2a1208")
    with L.region("lg_lema", 640, 112, 384, 112, CREMA) as c:
        c.caja(0, 88, 384, 112, ROJO)
        c.texto("BREATHE DEEP. FILL UP.", 192, 46, 44, "bang", "#3a2a1c", ancho=360)
    with L.region("lg_totem", 0, 224, 384, 256, ROJO) as c:
        c.marco(CREMA, 5, 9)
        c.gota(192, 88, 44, AMAR, "#2a1208")
        c.texto("LAST GASP", 192, 190, 84, "bang", CREMA, "#4a0c08", 4, ancho=340)
    with L.region("lg_precios", 384, 224, 256, 352, "#1d1b1a") as c:
        for i, (a, b, k) in enumerate((("REGULAR", "9.99", "#ffb52e"), ("PREMIUM", "LOL", "#ffb52e"), ("DIESEL", "13.13", "#ffb52e"),
                                       ("HOPE", "SOLD OUT", "#ff5a3c"))):
            y = 8 + i * 86
            c.caja(8, y, 248, y + 24, ROJO if i < 3 else "#3b5b2b")
            c.texto(a, 128, y + 12, 20, "ruso", CREMA)
            c.caja(8, y + 26, 248, y + 78, "#0c0b0a")
            c.texto(b, 128, y + 52, 62, "led", k, ancho=220)
    with L.region("dj_logo", 640, 224, 384, 208, AMAR) as c:
        c.caja(8, 8, 376, 200, TURQ, 20)
        c.huella(72, 96, 46, AMAR)
        c.texto("DINO", 236, 62, 100, "bang", CREMA, "#0b3a39", 4, ancho=210)
        c.texto("JUICE", 236, 146, 100, "bang", AMAR, "#0b3a39", 4, ancho=210)
    with L.region("dj_lema", 640, 432, 384, 72, TURQ) as c:
        c.texto("65 MILLION YEARS IN THE MAKING", 192, 36, 40, "bang", CREMA, ancho=364)
    with L.region("dj_tienda", 0, 576, 640, 96, CREMA) as c:
        c.caja(0, 0, 640, 8, TURQ)
        c.caja(0, 88, 640, 96, TURQ)
        c.texto("JURASSIC SNACKS", 335, 48, 78, "bang", TURQ, "#0b3a39", 2, ancho=460)
        c.huella(66, 46, 28, "#d9721e")
        c.huella(604, 46, 28, "#d9721e")
    with L.region("dj_precios", 640, 504, 256, 176, CREMA) as c:
        c.marco(TURQ, 4, 4)
        for i, (a, b) in enumerate((("REGULAR", "7.65"), ("SUPER-REX", "8.65"), ("EXTINCT", "-.--"))):
            y = 14 + i * 51
            c.texto(a, 74, y + 24, 25, "ruso", "#0b3a39", ancho=112)
            c.caja(138, y, 244, y + 46, "#16110e")
            c.texto(b, 191, y + 23, 54, "led", "#ffb52e")
    with L.region("dj_flecha", 896, 504, 128, 176, "#d9721e") as c:
        c.texto("GAS", 64, 44, 58, "bang", CREMA, "#4a1c04", 3)
        c.pol([(38, 80), (90, 80), (90, 118), (116, 118), (64, 166), (12, 118), (38, 118)], CREMA)
    with L.region("earl", 0, 672, 512, 176, "#cdbf9c") as c:
        c.texto("EARL'S GAS", 256, 66, 104, "oeste", "#8e1f14", "#f3e7c6", 3, ancho=480)
        c.texto("& live bait, since 1961", 256, 146, 50, "cinta", "#2c241c")
    with L.region("earl_lista", 512, 680, 192, 168, "#d8cda9") as c:
        for i, (t, k) in enumerate((("WORMS", "#8e1f14"), ("COLD BEER", "#1f4a6b"), ("AMMO", "#2c241c"), ("ADVICE", "#3f5a24"))):
            c.texto(t, 96 + (i % 2) * 5 - 2, 24 + i * 40, 42, "mano", k, giro=(-2, 1.5, -1, 2)[i])
    with L.region("earl_vacio", 704, 680, 192, 168, "#b9a27a") as c:
        c.texto("NO GAS", 96, 36, 58, "mano", "#8e1f14", giro=2)
        c.texto("NO CREDIT", 96, 84, 44, "mano", "#241c14", giro=-1)
        c.texto("NO BITING", 96, 130, 46, "mano", "#241c14", giro=1.5)
    with L.region("earl_circulo", 896, 680, 128, 128, "#8e1f14") as c:
        c.ovalo(64, 64, 60, 60, "#e9dcb8", "#1c1a18", 4)
        c.texto("EARL'S", 64, 50, 34, "oeste", "#8e1f14")
        c.texto("Ethyl-ish", 64, 88, 26, "cinta", "#1c1a18")
    with L.region("hielo", 0, 848, 256, 88, "#dfe7ea") as c:
        c.texto("ICE", 128, 46, 88, "bang", "#2a6a98", "#ffffff", 3)
    with L.region("tablero_menu", 256, 848, 256, 176, "#232a26") as c:
        c.texto("TODAY'S SPECIALS", 128, 20, 28, "mano", "#f0e6c8")
        for i, t in enumerate(("HOT DOG (WARM) ... 2.50", "HOT DOG (NOT WARM) 1.50", "MYSTERY SANDWICH . 0.99", "COFFEE / MOTOR OIL  1.00", "CLEAN RESTROOM ... HA HA")):
            c.texto(t, 128, 52 + i * 25, 22, "mano", ("#e8dcb8", "#e6b35a")[i % 2], ancho=236)
    with L.region("banos", 512, 848, 160, 88, "#24506b") as c:
        c.texto("RESTROOMS", 80, 28, 28, "ruso", "#e9e4d4", ancho=146)
        c.texto("key at the counter", 80, 62, 24, "cinta", "#e9e4d4")
    with L.region("hombres", 672, 848, 88, 88, "#24506b") as c:
        c.ovalo(44, 20, 9, 9, "#e9e4d4")
        c.caja(30, 32, 58, 58, "#e9e4d4", 5)
        c.caja(33, 50, 43, 82, "#e9e4d4", 2)
        c.caja(45, 50, 55, 82, "#e9e4d4", 2)
    with L.region("mujeres", 760, 848, 88, 88, "#7a2f4c") as c:
        c.ovalo(44, 20, 9, 9, "#e9e4d4")
        c.pol([(38, 32), (50, 32), (66, 64), (22, 64)], "#e9e4d4")
        c.caja(34, 60, 42, 82, "#e9e4d4", 2)
        c.caja(46, 60, 54, 82, "#e9e4d4", 2)
    with L.region("cerrado", 848, 848, 176, 88, "#e8dfc8") as c:
        c.marco(ROJO, 4, 3)
        c.texto("CLOSED", 88, 34, 46, "ruso", ROJO, ancho=150)
        c.texto("back in 10 min.", 88, 67, 27, "cinta", NEGRO)
    with L.region("no_fumar", 512, 936, 176, 88, "#e8dfc8") as c:
        c.ovalo(40, 44, 32, 32, "#e8dfc8", ROJO, 7)
        c.caja(20, 40, 58, 48, NEGRO)
        c.linea([(18, 22), (62, 66)], ROJO, 7)
        c.texto("NO SMOKING", 122, 28, 20, "ruso", ROJO, ancho=94)
        c.texto("unless already", 124, 52, 18, "mano", NEGRO, ancho=88)
        c.texto("on fire", 124, 70, 18, "mano", NEGRO)
    with L.region("propano", 688, 936, 176, 88, "#e8dfc8") as c:
        c.caja(0, 0, 176, 26, "#d9721e")
        c.texto("PROPANE", 88, 14, 24, "ruso", "#fff4dc")
        c.texto("DO NOT LICK", 88, 58, 40, "bang", NEGRO)
    with L.region("franjas", 864, 936, 160, 88, "#e0a51e") as c:
        for i in range(-3, 8):
            c.pol([(i * 40, 88), (i * 40 + 20, 88), (i * 40 + 64, 0), (i * 40 + 44, 0)], "#1c1a18")
    with L.region("salida", 0, 936, 256, 88, "#2f5a34") as c:
        c.texto("AIR & WATER", 128, 30, 40, "bang", CREMA)
        c.texto("free, both of them", 128, 66, 28, "cinta", CREMA, ancho=240)
    with L.region("lg_cartel_chico", 0, 480, 384, 96, AMAR) as c:
        c.texto("BUY 8 GALLONS,", 192, 28, 40, "bang", ROJO)
        c.texto("GET A FREE FUNERAL", 192, 68, 46, "bang", NEGRO, ancho=360)
    envejecer(L, 300)


PRODUCTOS = [("CRUNCHY", "SADNESS", "#c9541e", "#ffe9a8"), ("SOGGY", "FLAKES", "#2a5d9c", "#fff1c9"), ("BEANS?", "MAYBE", "#3d7a34", "#f7efcf"),
             ("SPAMISH", "MEAT-ISH", "#1f3f7a", "#ffcf3e"), ("MOTOR", "MILK", "#e9e2cf", "#24507a"), ("CHIPZ", "95% AIR", "#c8a019", "#7a130e"),
             ("COLA", "ZERO JOY", "#a01a18", "#f5ead0"), ("DOG", "CHOW-ISH", "#6b3f20", "#ffdf9c")]


def etiquetas():
    L = Lamina("etiquetas")
    # frente del surtidor moderno: pantalla + botones
    for i, (cl, c1, marca) in enumerate((("surt_lg", ROJO, "LAST GASP"), ("surt_dj", TURQ, "DINO JUICE"))):
        with L.region(cl + "_pantalla", i * 256, 0, 256, 160, "#2b2a29") as c:
            c.caja(10, 10, 246, 74, "#8f9a78", 3)
            c.texto(("$ 666.00", "$ 0.0?")[i], 126, 30, 40, "led", "#1e2418")
            c.texto(("GAL  00.13", "GAL  --.--")[i], 126, 57, 34, "led", "#1e2418")
            c.caja(10, 82, 120, 150, "#3a3836", 3)
            for a in range(4):
                for b in range(3):
                    c.caja(16 + b * 34, 87 + a * 15.5, 44 + b * 34, 99 + a * 15.5, "#b9b4a6", 2)
            c.caja(130, 82, 246, 112, "#111")
            c.texto("INSERT CARD", 188, 91, 14, "ruso", "#d8d2c0")
            c.caja(142, 100, 234, 104, "#000")
            c.caja(130, 118, 246, 150, "#e6dec6", 2)
            c.texto("PAY INSIDE", 188, 127, 17, "ruso", c1)
            c.texto("(or don't)", 188, 141, 16, "mano", NEGRO)
        with L.region(cl + "_grados", i * 256, 160, 256, 96, "#e4dcc6") as c:
            for k, (t, q, col) in enumerate((("87", "MEH", "#d9b11e"), ("89", "OKAY", "#c96a1c"), ("93", "FANCY", c1))):
                c.caja(8 + k * 82, 8, 84 + k * 82, 88, col, 5)
                c.texto(t, 46 + k * 82, 38, 44, "ruso", "#fff6dd")
                c.texto(q, 46 + k * 82, 72, 18, "ruso", "#fff6dd")
        with L.region(cl + "_marca", i * 256, 256, 256, 256, c1) as c:
            if i == 0:
                c.gota(128, 104, 56, AMAR, "#2a1208")
            else:
                c.huella(128, 88, 74, AMAR)
            c.texto(marca, 128, 212, 62, "bang", CREMA, "#1a0a06", 3, ancho=236)
    with L.region("dial", 512, 0, 256, 256, "#efe6cc") as c:
        c.ovalo(128, 128, 124, 124, "#efe6cc", "#2a2622", 5)
        for k in range(60):
            a = 2 * np.pi * k / 60
            r0 = 96 if k % 5 == 0 else 106
            c.linea([(128 + r0 * np.sin(a), 128 - r0 * np.cos(a)), (128 + 114 * np.sin(a), 128 - 114 * np.cos(a))], NEGRO, 3 if k % 5 == 0 else 1)
        for k in range(12):
            a = 2 * np.pi * k / 12
            c.texto(str(k * 5), 128 + 80 * np.sin(a), 128 - 80 * np.cos(a), 24, "ruso", NEGRO)
        c.texto("GALLONS", 128, 92, 18, "ruso", ROJO)
        c.texto("give or take", 128, 168, 20, "mano", NEGRO)
        c.linea([(128, 128), (182, 66)], ROJO, 5)
        c.linea([(128, 128), (90, 150)], NEGRO, 5)
        c.ovalo(128, 128, 9, 9, NEGRO)
    for i, (a, b, f, t) in enumerate(PRODUCTOS):
        with L.region("prod_%d" % (i + 1), 512 + (i % 4) * 128, 256 + (i // 4) * 128, 128, 128, f) as c:
            c.caja(6, 6, 122, 14, t)
            c.texto(a, 64, 40, 40, "bang", t, "#1a0f08", 2, ancho=112)
            c.ovalo(64, 80, 34, 24, t)
            c.texto(b, 64, 80, 22, "ruso", f, ancho=60)
            c.caja(6, 112, 122, 120, t)
    with L.region("inflamable", 768, 0, 128, 128, "#c8321e") as c:
        c.pol([(64, 4), (124, 64), (64, 124), (4, 64)], "#d63a22")
        c.linea([(64, 8), (120, 64), (64, 120), (8, 64), (64, 8)], "#f4e8cc", 2.5)
        c.pol([(64, 22), (76, 44), (86, 38), (88, 66), (64, 80), (40, 66), (44, 46), (54, 52)], "#f4e8cc")
        c.texto("FLAMMABLE", 64, 90, 16, "ruso", "#f4e8cc", ancho=70)
    with L.region("nafta", 896, 0, 128, 128, "#e8dfc4") as c:
        c.caja(0, 0, 128, 30, ROJO)
        c.texto("GASOLINE", 64, 16, 22, "ruso", "#fff4dc", ancho=116)
        c.texto("NOT A", 64, 56, 34, "bang", NEGRO)
        c.texto("BEVERAGE", 64, 92, 36, "bang", ROJO, ancho=114)
    with L.region("bateria", 768, 128, 128, 128, "#1d1c1c") as c:
        c.caja(0, 0, 128, 40, "#d9a51c")
        c.texto("VOLTZILLA", 64, 21, 30, "bang", NEGRO, ancho=114)
        c.pol([(70, 46), (42, 84), (60, 84), (52, 118), (86, 74), (67, 74)], "#ffd23e")
        c.texto("12V", 106, 108, 22, "ruso", "#e8dfc4")
        c.texto("ouch", 24, 106, 22, "mano", "#e8dfc4")
    with L.region("cargador", 896, 128, 128, 128, "#e9e7de") as c:
        c.texto("ZAPPO", 64, 26, 42, "bang", "#1f7f7c")
        c.pol([(70, 46), (42, 84), (60, 84), (52, 118), (86, 74), (67, 74)], "#e09a18")
        c.texto("FAST-ISH", 64, 119, 12, "ruso", NEGRO)
    with L.region("herramientas", 0, 512, 256, 96, "#a81f17") as c:
        c.caja(0, 70, 256, 78, CREMA)
        c.texto("FIX-O-MATIC", 128, 36, 58, "bang", CREMA, "#2a0a06", 3, ancho=236)
        c.texto("93% OF PARTS INCLUDED", 128, 87, 13, "ruso", CREMA)
    with L.region("aceite", 256, 512, 128, 96, "#1f3f2c") as c:
        c.texto("SLICK", 64, 32, 44, "bang", AMAR)
        c.texto("10W-ISH", 64, 72, 26, "ruso", CREMA)
    with L.region("maquina", 384, 512, 192, 320, "#8c1a16") as c:
        c.caja(10, 10, 182, 200, "#c9271d", 8)
        c.texto("COLA", 96, 60, 96, "bang", "#f5ead0", "#3a0806", 4)
        c.texto("ZERO JOY", 96, 118, 36, "bang", AMAR)
        c.caja(66, 142, 126, 236, "#e4dccb", 8)
        c.caja(66, 166, 126, 208, "#a01a18")
        c.texto("COLA", 96, 188, 28, "bang", "#f5ead0")
        c.caja(12, 262, 120, 310, "#141210", 3)
        c.caja(134, 212, 180, 306, "#2a2624", 3)
        for k in range(4):
            c.caja(140, 218 + k * 14, 174, 228 + k * 14, "#d8d0ba", 2)
        c.caja(148, 280, 166, 284, "#000")
    with L.region("diario", 576, 512, 192, 160, "#d6cdb4") as c:
        c.texto("THE DAILY DOOM", 96, 20, 28, "bang", NEGRO)
        c.linea([(6, 36), (186, 36)], NEGRO, 1.5)
        c.texto("EVERYTHING IS FINE", 96, 50, 24, "ruso", NEGRO, ancho=176)
        c.caja(8, 66, 92, 120, "#8c8676")
        for k in range(15):
            if k < 9:
                c.caja(100, 68 + k * 6, 184 - (k * 37 % 30), 70 + k * 6, "#7a7363")
            if k < 5:
                c.caja(8, 126 + k * 6, 92 - (k * 23 % 20), 128 + k * 6, "#7a7363")
                c.caja(100, 126 + k * 6, 184 - (k * 31 % 24), 128 + k * 6, "#7a7363")
    with L.region("cartel_perdido", 768, 512, 128, 160, "#ddd4bc") as c:
        c.texto("MISSING", 64, 20, 32, "ruso", ROJO, ancho=110)
        c.caja(24, 38, 104, 104, "#8f8a7c")
        c.ovalo(64, 64, 18, 20, "#c4bba4")
        c.caja(38, 86, 90, 104, "#5b564b", 6)
        c.texto("my legs", 64, 120, 26, "mano", NEGRO)
        c.texto("(reward: snacks)", 64, 142, 18, "mano", NEGRO)
    with L.region("cartel_oferta", 896, 512, 128, 160, "#e2b53a") as c:
        c.texto("2 x 1", 64, 40, 60, "bang", ROJO, CREMA, 3)
        c.texto("EXPIRED", 64, 86, 32, "ruso", NEGRO, ancho=114)
        c.texto("HOT DOGS", 64, 112, 34, "bang", NEGRO, ancho=114)
        c.texto("limit: your stomach", 64, 142, 17, "mano", NEGRO)
    with L.region("teclas", 0, 608, 192, 128, "#4a4844") as c:
        for a in range(4):
            for b in range(6):
                c.caja(8 + b * 30, 8 + a * 29, 33 + b * 30, 32 + a * 29, ("#cfc8b4", "#cfc8b4", "#a8a294", "#a3352a")[(a * b + b) % 4], 3)
    with L.region("corriente", 192, 608, 96, 96, "#e6b41e") as c:
        c.pol([(48, 6), (92, 84), (4, 84)], NEGRO)
        c.pol([(48, 16), (84, 79), (12, 79)], "#e6b41e")
        c.pol([(52, 28), (36, 56), (47, 56), (42, 76), (62, 48), (51, 48)], NEGRO)
    with L.region("fluor", 288, 608, 96, 96, "#f2eee0") as c:
        c.caja(0, 0, 96, 6, "#b8b09a")
        c.caja(0, 90, 96, 96, "#b8b09a")
    with L.region("calendario", 0, 736, 160, 160, "#e6dec8") as c:
        c.caja(0, 0, 160, 44, "#8e1f14")
        c.texto("DOOMSDAY", 80, 22, 34, "bang", CREMA)
        for a in range(5):
            for b in range(7):
                c.caja(5 + b * 22, 50 + a * 21, 24 + b * 22, 68 + a * 21, "#cfc5aa")
                if a * 7 + b < 17:
                    c.linea([(7 + b * 22, 52 + a * 21), (22 + b * 22, 66 + a * 21)], ROJO, 2)
    with L.region("carton", 160, 736, 192, 160, "#a57f4e") as c:
        c.caja(86, 0, 106, 160, "#b99763")
        c.texto("FRAGILE", 46, 60, 26, "ruso", "#4b3418", ancho=74)
        c.texto("(was)", 46, 86, 22, "mano", "#4b3418")
    with L.region("motor_placa", 384, 832, 192, 96, "#7c7a74") as c:
        c.marco("#4b4945", 3, 4)
        c.texto("V6-ISH", 96, 34, 44, "ruso", "#d8d4c6")
        c.texto("MADE ON A MONDAY", 96, 70, 17, "ruso", "#d8d4c6")
    envejecer(L, 340, 0.92)


def envejecer(L, s, corte=0.80):
    im = L.im.resize((L.n, L.n), Image.LANCZOS)
    n = L.n
    a = np.asarray(im) / 255.0
    g, m, f = ruido(n, 1.5, s), ruido(n, 1.0, s + 1), ruido(n, 0.5, s + 2)
    v = ruido(n, 1.6, s + 3, ax=0.5, ay=5)
    a = mezcla(a, a * 0.62 + 0.26, 0.25 + 0.35 * m)                    # comido por el sol
    a = mezcla(a, a * C("8c7252"), paso(0.45, 1, v) * 0.6)
    ox = paso(corte - 0.025, corte, g * 0.55 + m * 0.35 + f * 0.10)
    ch = chorrear(ox, 40, 0.94) * (1 - ox)
    a = mezcla(a, C("6e3a1c"), ch * 0.5)
    a = mezcla(a, color_oxido(n, s + 5), ox)
    guardar(L.nombre + ".jpg", a * (0.94 + 0.1 * f)[..., None], 93)
    guardar(L.nombre + "_orm.jpg", orm(0.5 + 0.12 * f + 0.35 * ox + 0.1 * v), 85)


if __name__ == "__main__":
    solo = sys.argv[2:]
    for fn in (pinturas, oxido, galvanizado, metal, hormigon, pared, madera, plastico, azulejo, vidrio, celda_solar, carteles, etiquetas):
        if not solo or fn.__name__ in solo:
            fn()
            print("ok", fn.__name__)
    ruta = os.path.join(AQUI, "regiones.json")
    viejo = json.load(open(ruta)) if os.path.exists(ruta) else {}
    viejo.update(REG)
    json.dump(viejo, open(ruta, "w"), indent=0)
