#!/usr/bin/env python3
"""LA PARADA DEL COMIENZO (23/12/2026): el mosaico del refugio (con su relieve) y la lámina de letreros. Todo dibujado por código.
Uso: python3 tools/campana/parada.py  ->  assets/campana/{mosaico,mosaico_relieve,letreros}.jpg"""
import os
import random
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import gaussian_filter, uniform_filter

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, "..", "propaganda"))
from afiches import *  # noqa: E402,F403
from afiches import Lienzo, rayos, estrella, torre, obrero, fila_gente, engranaje, espiga, atomo, humo, mezcla  # noqa: E402

RAIZ = os.path.join(AQUI, "..", "..")
SALIDA = os.path.join(RAIZ, "assets", "campana")
CIELO, NOCHE, ORO = (120, 168, 176), (38, 62, 78), (212, 160, 52)


def autobus(l, x, y, e):
    """Autobús panzón de los 50, de lado, con cara de no llegar nunca."""
    l.pol([(x, y), (x, y - 150 * e), (x + 30 * e, y - 190 * e), (x + 470 * e, y - 190 * e), (x + 510 * e, y - 110 * e), (x + 520 * e, y)], ROJO)
    l.rec(x, y - 70 * e, 520 * e, 26 * e, CREMA)
    for i in range(5):
        l.rec(x + (34 + i * 82) * e, y - 165 * e, 62 * e, 70 * e, (178, 208, 206))
    l.pol([(x + 446 * e, y - 165 * e), (x + 476 * e, y - 165 * e), (x + 498 * e, y - 95 * e), (x + 446 * e, y - 95 * e)], (178, 208, 206))
    for cx in (110, 410):
        l.cir(x + cx * e, y, 44 * e, NEGRO)
        l.cir(x + cx * e, y, 20 * e, GRIS)
    l.cir(x + 512 * e, y - 40 * e, 13 * e, ORO)


def mosaico():
    # 2,0 m de alto por unos 7 m de arco
    l = Lienzo(2800, 800, 2400, CIELO)
    rayos(l, 1400, 560, 22, mezcla(CIELO, CREMA, 0.45), 0.25)
    l.cir(1400, 560, 335, CREMA)
    l.cir(1400, 560, 312, (206, 98, 44))
    l.cir(1400, 560, 215, ORO)
    # colinas y campos
    for (x0, y0, x1, y1, c) in ((0, 560, 1500, 640, VERDE), (1100, 660, 2800, 520, (118, 140, 88))):
        l.pol([(x0, y0), (x1, y1), (x1, 800), (x0, 800)], c)
    for i in range(9):
        l.pol([(1400 + (i - 4.5) * 60, 640), (1400 + (i - 4) * 60, 640), (1400 + (i - 4) * 420, 800), (1400 + (i - 4.5) * 420, 800)], OCRE if i % 2 else (176, 122, 40))
    # la planta, ya con su grieta y su humo bendecido
    torre(l, 1235, 660, 0.72, CREMA, GRIS, None, NEGRO)
    torre(l, 1500, 660, 0.55, mezcla(CREMA, GRIS, 0.3), GRIS, None)
    az = random.Random(4)
    for i in range(26):
        k = i / 25
        l.cir(1240 + 420 * k ** 1.3 + az.uniform(-26, 26) * (0.4 + k), 352 - 330 * k ** 0.75 + az.uniform(-20, 20), 24 + 62 * k + az.uniform(-8, 14), mezcla(NOCHE, (104, 112, 116), min(1, k * 0.7 + az.uniform(0, 0.3))))
    estrella(l, 1400, 95, 74, ROJO)
    # la cola de la izquierda, que mengua hacia el autobús que no llega
    fila_gente(l, 150, 752, 12, 118, 0.62, [NOCHE, VINO, OXIDO, (60, 88, 74)], 0.965, 5)
    autobus(l, 2090, 712, 1.05)
    l.pol([(2660, 715), (2800, 700), (2800, 725), (2660, 730)], CREMA)
    for i in range(4):
        l.lin([(1960 + i * 12, 560 + i * 42), (2060, 560 + i * 42)], 8, CREMA)
    # obrero grande a la derecha y espigas a la izquierda
    obrero(l, 1840, 800, 0.95, (206, 150, 108), (160, 100, 70), (52, 84, 104), VINO, False, -1)
    for x in (52, 1060):
        espiga(l, x, 780, 1.1, ORO)
    engranaje(l, 2660, 160, 120, ROJO, CIELO, 12, 2)
    atomo(l, 180, 160, 110, NOCHE, ROJO)
    im = np.asarray(l.im.resize((2400, 686), Image.LANCZOS)).astype(float)
    h, w = im.shape[:2]

    # --- teselas: rejilla torcida de ~2,4 cm; cada una con el color medio de su sitio
    rng = np.random.default_rng(5)
    T = 8
    ny, nx = h // T + 2, w // T + 2
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    xx += gaussian_filter(rng.standard_normal((h, w)), 26) * 95
    yy += gaussian_filter(rng.standard_normal((h, w)), 26) * 95 + np.sin(xx / 210) * 5
    cy = np.clip(np.floor(yy / T).astype(int), 0, ny - 1)
    corrido = (cy % 2) * T * 0.5
    cx = np.clip(np.floor((xx + corrido) / T).astype(int), 0, nx - 1)
    fy, fx = yy / T - np.floor(yy / T), (xx + corrido) / T - np.floor((xx + corrido) / T)
    k = cy * nx + cx
    cuantos = np.bincount(k.ravel(), minlength=ny * nx).clip(1)
    # color del centro de la tesela (mediana barata: un solo punto), para que los bordes queden limpios
    medio = np.stack([np.bincount(k.ravel(), uniform_filter(im[..., c], 3).ravel(), ny * nx) / cuantos for c in range(3)], 1)
    tono = 1 + rng.normal(0, 0.10, (ny * nx, 1)) + rng.normal(0, 0.03, (ny * nx, 3))
    col = np.clip(medio * tono, 0, 255)
    borde = 0.10 + rng.uniform(-0.03, 0.05, ny * nx)[k]
    dentro = (fx > borde) & (fx < 1 - borde) & (fy > borde) & (fy < 1 - borde)
    # faltan: manchas de teselas caídas, más por abajo y en las esquinas
    ruido = gaussian_filter(rng.standard_normal((ny, nx)), 3.2)
    ruido /= ruido.std()
    gy = np.linspace(0, 1, ny)[:, None]
    falta = (ruido + 0.9 * gy ** 3 > 2.15) | (rng.random((ny, nx)) < 0.006)
    falta = falta.ravel()[k]
    cemento = np.array([150, 143, 128]) + gaussian_filter(rng.standard_normal((h, w)), 1.2)[..., None] * 26
    sal = np.where((dentro & ~falta)[..., None], col[k], cemento * np.where(falta, 0.92, 0.74)[..., None])
    churrete = gaussian_filter(rng.standard_normal((h, w)), (90, 5))
    churrete = np.clip(churrete / churrete.std() - 0.8, 0, 2)[..., None] * 0.16 * np.linspace(1, 0.3, h)[:, None, None]
    sal = sal * (1 - churrete) + np.array([70, 56, 42]) * churrete
    Image.fromarray(np.clip(sal, 0, 255).astype(np.uint8)).resize((2048, 585), Image.LANCZOS).save(os.path.join(SALIDA, "mosaico.jpg"), quality=90)
    alto = np.where(dentro & ~falta, 1.0, 0.0) + np.where(falta, -0.6, 0)
    ladeo = rng.normal(0, 0.35, (ny * nx, 2))[k] * (dentro & ~falta)[..., None]
    alto = gaussian_filter(alto, 0.7)
    dy, dx = np.gradient(alto)
    n = np.stack([-dx * 1.4 + ladeo[..., 0] * 0.35, dy * 1.4 + ladeo[..., 1] * 0.35, np.ones_like(alto)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    Image.fromarray(((n * 0.5 + 0.5) * 255).astype(np.uint8)).resize((2048, 585), Image.LANCZOS).save(os.path.join(SALIDA, "mosaico_relieve.jpg"), quality=92)


# --- letreros: (x, y, ancho, alto) en una lámina de 1024 x 1024 (las mismas cuentas están en scripts/3d/campana/parada_inicio.gd)
def letreros():
    im = Image.new("RGB", (1024, 1024), CREMA)
    d = ImageDraw.Draw(im)
    ruso = lambda t: ImageFont.truetype(os.path.join(RAIZ, "assets/fuentes/RussoOne-Regular.ttf"), t)
    mano = lambda t: ImageFont.truetype(os.path.join(RAIZ, "assets/fuentes/PatrickHand-Regular.ttf"), t)

    def caber(x, y, w, h, texto, c, tam):
        f = ruso(tam)
        while f.getlength(texto) > w - 16:
            tam -= 1
            f = ruso(tam)
        d.text((x + w / 2, y + h / 2), texto, font=f, fill=c, anchor="mm")

    d.rectangle((0, 0, 1024, 96), fill=ROJO)                                  # viga: 6,4 x 0,6
    caber(0, 0, 1024, 98, "EVERYTHING  BELONGS  TO  EVERYONE", CREMA, 62)
    for i, (t, sub, f, c) in enumerate((("PLANT", "volunteers this way", ROJO, CREMA), ("PEOPLE", "or what is left", (62, 88, 74), CREMA), ("BREAD", "since yesterday", CREMA, NEGRO))):
        y = 104 + i * 104                                                    # flechas: 1,28 x 0,32
        d.rectangle((0, y, 400, y + 100), fill=f)
        d.text((16, y + 40), t, font=ruso(64), fill=c, anchor="lm")
        d.text((18, y + 84), sub, font=ruso(20), fill=c, anchor="lm")
        if i == 2:
            d.line((10, y + 46, 250, y + 34), fill=ROJO, width=9)
            d.text((262, y + 48), "cancelled", font=mano(34), fill=ROJO, anchor="lm")
        if i == 0:
            d.text((262, y + 50), "on foot", font=mano(38), fill=CREMA, anchor="lm")
    d.rectangle((410, 104, 510, 104 + 800), fill=ROJO)                        # vertical del mástil: 0,4 x 3,2
    for i, t in enumerate("AUTOBUS"):
        d.text((460, 104 + 62 + i * 112), t, font=ruso(92), fill=CREMA, anchor="mm")
    d.rectangle((520, 104, 1016, 104 + 640), fill=(238, 228, 200))            # horario
    d.rectangle((520, 104, 1016, 190), fill=(62, 88, 104))
    d.text((768, 148), "ROUTE 5", font=ruso(58), fill=CREMA, anchor="mm")
    y = 214
    for dia, h, tachado in (("MON", "06:10", True), ("TUE", "yes", False), ("WED", "see TUE", False), ("THU", "06:10", True), ("FRI", "wait", False),
                            ("SAT", "walk", False), ("SUN", "—", False)):
        d.text((544, y + 26), dia, font=ruso(38), fill=NEGRO, anchor="lm")
        d.text((700, y + 26), h, font=ruso(38), fill=(62, 88, 104), anchor="lm")
        if tachado:
            d.line((692, y + 30, 830, y + 22), fill=ROJO, width=6)
        d.line((536, y + 54, 1000, y + 54), fill=(190, 178, 146), width=3)
        y += 58
    d.text((768, 690), "it is coming", font=mano(52), fill=ROJO, anchor="mm")
    d.rectangle((0, 424, 400, 500), fill=(230, 217, 184))                     # teléfono
    caber(0, 424, 400, 78, "TELEPHONE", ROJO, 58)
    d.rectangle((0, 508, 400, 588), fill=ROJO)                                # buzón
    caber(0, 508, 400, 80, "STATE MAIL", CREMA, 48)
    d.rectangle((0, 600, 200, 740), fill=(240, 230, 204))                     # el número del ciudadano
    d.text((100, 662), "Nº 47", font=ruso(62), fill=ROJO, anchor="mm")
    d.text((100, 716), "please wait", font=ruso(20), fill=NEGRO, anchor="mm")
    d.rectangle((520, 756, 1016, 900), fill=(230, 217, 184))                  # cartel del pueblo en el mosaico
    caber(520, 756, 496, 80, "STOP:  NOWHERE", NEGRO, 50)
    caber(520, 820, 496, 80, "last stop · first stop", ROJO, 34)
    a = np.asarray(im).astype(float)
    rng = np.random.default_rng(3)
    m = gaussian_filter(rng.standard_normal(a.shape[:2]), 7)
    m = np.clip(m / m.std() - 0.7, 0, 2)[..., None] * 0.13
    r = gaussian_filter(rng.standard_normal(a.shape[:2]), 1.6)
    pelado = ((r / r.std()) > 2.5)[..., None]
    a = np.where(pelado, a * 0.35 + np.array([120, 88, 60]) * 0.65, a * (1 - m) + np.array([92, 60, 36]) * m)
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(os.path.join(SALIDA, "letreros.jpg"), quality=92)


if __name__ == "__main__":
    os.makedirs(SALIDA, exist_ok=True)
    mosaico()
    letreros()
