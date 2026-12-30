"""Villa Consigna: remeras con pecho y espalda (imagen doble de 1536x390: pecho a la izquierda, espalda a la derecha).   python3 consigna_estampas.py"""
import os
import numpy as np
from PIL import Image
import estampas as E
from estampas import Dibujo, SALE

MAR, ROJO, CREMA, NEGRO, AGUA = (30, 42, 92, 255), (208, 44, 38, 255), (246, 240, 224, 255), (28, 28, 32, 255), (96, 224, 200, 255)


def arcos(s, x, y, r, color, ancho=30):
    """el dibujito del wifi: un punto y tres arcos"""
    s.ovalo(x, y, ancho * .75, ancho * .75, color)
    for k in (1, 2, 3):
        t = np.linspace(-.80, .80, 24); s.linea([(x + r * k / 3 * np.sin(q), y - r * k / 3 * np.cos(q)) for q in t], ancho, color)


def corazon(s, x, y, r, color):
    t = np.linspace(0, 2 * np.pi, 80); s.d.polygon([((x + r * np.sin(q) ** 3) * 2, (y - r * (13 * np.cos(q) - 5 * np.cos(2 * q) - 2 * np.cos(3 * q) - np.cos(4 * q)) / 16) * 2) for q in t], fill=color)


def doble(nombre, pecho, espalda, semilla, gasto=.25, medio=None):
    lados = []
    for i, f in enumerate((pecho, espalda)):
        s = Dibujo(); f(s) if f else None
        if f: s.guardar("tmp", semilla + i, gasto); q = Image.open(os.path.join(SALE, "estampa_tmp.png")).resize((512, 390), Image.LANCZOS)
        else: q = Image.new("RGBA", (512, 390), (0, 0, 0, 0))
        lados.append(q)
    im = medio() if medio else Image.new("RGBA", (1536, 390), (0, 0, 0, 0))
    for x, q in zip((0, 1024), lados): im.alpha_composite(q, (x, 0))
    a = np.asarray(im).copy(); lleno = a[..., 3] < 6; a[lleno, :3] = a[a[..., 3] > 128][:, :3].mean(0); Image.fromarray(a, "RGBA").save(os.path.join(SALE, f"estampa_{nombre}.png")); print("doble", nombre)
    if os.path.exists(os.path.join(SALE, "estampa_tmp.png")): os.remove(os.path.join(SALE, "estampa_tmp.png"))


def wifi():
    def p(s): s.texto("WI-FI", 60, 620, 175, MAR); s.texto("BELONGS TO", 262, 620, 84, ROJO); s.texto("THE PEOPLE", 372, 700, 110, MAR); arcos(s, 512, 706, 180, ROJO, 28)
    doble("doble_wifi", p, None, 21, .30)


def vivo():
    fr = [(246, 208, 60, 255), (246, 246, 242, 255), (138, 79, 192, 255), (8, 8, 10, 255)]
    def bandas():
        im = Image.new("RGBA", (1536, 390), (0, 0, 0, 0))
        for i, c in enumerate(fr): im.paste(c, (0, 196 + i * 30, 1536, 226 + i * 30))
        return im
    def p(s): s.ovalo(262, 200, 52, 52, ROJO); s.texto(" LIVE", 118, 470, 165, ROJO)
    doble("doble_vivo", p, None, 23, .12, bandas)


def teo():
    def p(s):
        corazon(s, 512, 330, 250, ROJO); s.caja(180, 262, 664, 118, 16, CREMA); s.texto("TEO + BRUNO", 280, 610, 82, NEGRO)
        g = np.random.default_rng(8)   # salpicado de pintura
        for _ in range(46): x, y = g.uniform(60, 960), g.uniform(20, 750); r = g.uniform(5, 17); s.ovalo(x, y, r, r * g.uniform(.7, 1.2), [(63, 191, 180, 255), (246, 207, 74, 255), (47, 111, 224, 255), (246, 240, 224, 255)][g.integers(4)])
    doble("doble_teo", p, None, 25, .15)


def mb():
    def p(s): s.texto("1000", 90, 600, 220, CREMA); s.texto("MB", 340, 330, 180, AGUA)
    def e(s): arcos(s, 512, 620, 480, AGUA, 62)
    doble("doble_mb", p, e, 27, .22)


if __name__ == "__main__": wifi(); vivo(); teo(); mb()
