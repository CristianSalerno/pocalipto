# LO QUE CAMBIA UNA FACHADA: hollín, esquina caída, mosaico, hiedra, pintadas, toldos y los carteles de cada comercio.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from taller_lugares import *


def _mancha(p, con, z, mat, t):
    extruir(p, con, z, z + .004, mat, t, 0)


def hollin():
    """Lengua de humo que salió por una ventana: se pone con el borde de arriba del hueco en y = 0."""
    p = pieza("hollin")
    for (k, z, t) in ((1.0, 0, "4a443d"), (.8, .004, "332e29"), (.55, .008, HOLLIN)):
        con = [(-.52 * k, 0), (.52 * k, 0)]
        n = 9
        for i in range(n + 1):
            x = .62 * k * (1 - 2 * i / n)
            con.append((x, k * (.35 + .85 * math.cos(x * 2.2) * rng.uniform(.7, 1.1))))
        _mancha(p, con, z, "liso", t)


def viga_quemada():
    """Un par de cabios carbonizados (tejado a dos aguas de 1 m de medio ancho y 1 m de alto; se estira)."""
    p = pieza("viga_quemada")
    for s in (-1, 1):
        largo = math.sqrt(2) * (1.0 if s < 0 else .8)
        with mover(s * (.5 if s < 0 else .6), .5 if s < 0 else .4, 0, rz=-s * 45):
            caja(p, (0, 0, 0), (largo, .09, .11), "liso", varia(HOLLIN, .3), .01, .5)
    caja(p, (0, .35, 0), (1.2, .06, .08), "liso", varia("26211d", .3), .01, .5)


def derrumbe():
    """Montaña de escombro de una esquina: losas partidas, hierros y ladrillos (unos 5 x 5 m, 1,9 de alto)."""
    p = pieza("derrumbe")
    esculpir(p, lambda q: [bola(q, (rng.uniform(-1.3, 1.3), rng.uniform(-.5, .1), rng.uniform(-1.3, 1.3)), rng.uniform(.7, 1.15), "tierra", None, 10, 7) for _ in range(9)], "hormigon", "8d877b", .16, 2, 700, .12)
    for i in range(11):
        a, r = rng.uniform(0, math.tau), rng.uniform(.4, 2.2)
        with mover(r * math.cos(a), max(.15, 1.0 - r * .38), r * math.sin(a), ry=rng.uniform(0, 360), rx=rng.uniform(-38, 38), rz=rng.uniform(-30, 30)):
            w, d = rng.uniform(.7, 1.9), rng.uniform(.5, 1.3)
            caja(p, (0, 0, 0), (w, .2, d), "panel" if i % 2 else "hormigon", varia(HORMIGON, .12), .02, .5)
            for k in range(4):
                z = -d / 2 + d * (k + .5) / 4
                tubo(p, [(w / 2, 0, z), (w / 2 + .25, rng.uniform(-.05, .1), z), (w / 2 + rng.uniform(.35, .7), rng.uniform(-.2, .3), z + rng.uniform(-.1, .1))], .012, "oxido", OXIDO, 4)
    for i in range(46):
        a, r = rng.uniform(0, math.tau), rng.uniform(.8, 2.9)
        with mover(r * math.cos(a), max(.05, .95 - r * .38), r * math.sin(a), ry=rng.uniform(0, 360), rx=rng.uniform(-25, 25)):
            caja(p, (0, 0, 0), (.26, .12, .13), "ladrillo", varia("a5735a", .2), 0, 1)


def canto_roto():
    """Borde de forjado partido (1 m a lo largo de x, sale hacia +z): hierros doblados y hormigón mordido."""
    p = pieza("canto_roto")
    for i in range(5):
        x = -.4 + i * .2
        f = rng.uniform(.08, .42)
        with mover(x, -.12, f / 2, ry=rng.uniform(-14, 14)):
            caja(p, (0, 0, 0), (.22, .2, f), "hormigon", varia(HORMIGON, .12), .02, .6)
        tubo(p, [(x, -.12, f), (x + rng.uniform(-.05, .05), -.16, f + .25), (x + rng.uniform(-.1, .1), -.16 - rng.uniform(.05, .5), f + rng.uniform(.3, .6))], .011, "oxido", OXIDO, 4)


# ---------------------------------------------------------------- mosaico de 6 x 9 m para la pared ciega de un bloque

def mosaico_bloque():
    """Teselas: una cosmonauta con una espiga en la mano, el sol detrás. Mira a +Z; abajo en y = 0."""
    p = pieza("mosaico_bloque")
    w, h, t = 6.0, 9.0, .2
    caja(p, (0, h / 2, .02), (w + .2, h + .2, .04), "yeso", "b8ad94", .01, .3)

    def color(x, y):
        # x -3..3, y 0..9
        d = math.hypot(x, y - 6.7)
        if math.hypot(x, y - 6.65) < .95:                      # visor y casco
            if math.hypot(x, y - 6.55) < .62:
                if math.hypot(x + .2, y - 6.6) < .08 or math.hypot(x - .2, y - 6.6) < .08:
                    return TINTA
                if abs(x) < .2 and abs(y - 6.28) < .06:
                    return "a8261c"
                return "e0b48c"
            return "e8e4d8"
        if abs(x) < 1.25 - abs(y - 4.6) * .12 and 3.1 < y < 5.85:  # torso
            if abs(x) < .28 and 4.7 < y < 5.1:
                return "a8261c"
            return "c9682f" if (int(y * 5) % 5) else "a8521f"
        if 1.0 < x < 1.75 and 4.6 < y < 7.9 and abs(x - 1.1 - (y - 4.6) * .14) < .3:
            return "c9682f"                                   # brazo en alto
        if -2.0 < x < -1.0 and 3.4 < y < 5.6 and abs(x + 1.25 + (5.6 - y) * .2) < .3:
            return "c9682f"
        if 7.8 < y < 8.75 and abs(x - 1.72) < .32 - abs(y - 8.2) * .4:
            return "e0b040"                                   # espiga
        if abs(abs(x) - .55) < .42 and 1.0 < y <= 3.1:
            return "c9682f" if y > 1.5 else "4a4640"
        if y < 1.0 + .25 * math.sin(x * 2.1):
            return "5f7a63" if (int(x * 5 + 40) + int(y * 5)) % 3 else "7f8a55"
        a = math.atan2(y - 6.7, x)
        if d < 1.6:
            return "e0b040"
        return "a8261c" if int((a + math.pi) / math.tau * 28) % 2 else ("3f5b78" if d > 3.4 else "8fb0b5")
    nx, ny = int(w / t), int(h / t)
    for j in range(ny):
        for i in range(nx):
            if rng.random() < .045 or (i < 5 and j > ny - 7 and rng.random() < .75):
                continue                                      # teselas caídas
            x, y = -w / 2 + (i + .5) * t, (j + .5) * t
            k = .092
            c = varia(color(x, y), .16)
            z = .046 + rng.uniform(0, .008)
            b = [p.vert(v) for v in ((x - k, y - k, z), (x + k, y - k, z), (x + k, y + k, z), (x - k, y + k, z))]
            p.cara(b, "liso", [(0, 0), (1, 0), (1, 1), (0, 1)], c)


# ---------------------------------------------------------------- hiedra, musgo y pintadas

def _hojas(p, puntos, r):
    for (x, y) in puntos:
        for _ in range(2):
            with mover(x + rng.uniform(-.1, .1), y + rng.uniform(-.1, .1), rng.uniform(.03, .11), rz=rng.uniform(-60, 60), rx=rng.uniform(-35, 15), ry=rng.uniform(-35, 35)):
                k = r * rng.uniform(.7, 1.25)
                v = [(0, -k), (.8 * k, -.3 * k), (.55 * k, .5 * k), (0, k), (-.55 * k, .5 * k), (-.8 * k, -.3 * k)]
                b = [p.vert((a, c, 0)) for a, c in v]
                p.cara(b, "hierba", [(0, 0)] * 6, lin(rng.choice(["4d6334", "5b7038", "3f5630", "6f6a35", "7a4a2a"])))


def hiedra():
    """Trepadora de 3 m de ancho por 3,4 de alto, pegada a una pared que mira a +Z."""
    p = pieza("hiedra")
    pts = []
    for k in range(9):
        x, y = -1.3 + k * .32, 0
        rama = [(x, 0, .02)]
        while y < rng.uniform(2.2, 3.5):
            y += .16
            x += rng.uniform(-.12, .12)
            rama.append((x, y, .03))
            pts += [(x + rng.uniform(-.2, .2), y) for _ in range(3)]
        tubo(p, rama, .014, "madera", "5a4a38", 4, False)
    _hojas(p, pts, .085)


def musgo():
    """Mancha de musgo del pie de una pared (2 m de ancho)."""
    p = pieza("musgo")
    for (k, z, t) in ((1, 0, "56643a"), (.72, .006, "6b7a42"), (.45, .012, "4a5a30")):
        con = [(-1.0 * k, 0), (1.0 * k, 0)]
        for i in range(13):
            x = 1.0 * k * (1 - 2 * i / 12)
            con.append((x, .02 + k * rng.uniform(.12, .5) * (1 - abs(x / k) ** 3 * .8)))
        _mancha(p, con, z, "liso", t)


def _pintada(nombre, lineas, t, alto=.34, giro=-3):
    p = pieza(nombre)
    for i, l in enumerate(lineas):
        with mover(0, 1.55 - i * alto * 1.45, .012, rz=giro):
            texto(p, l, (0, 0, 0), alto, 0, "liso", t, fuente="Pocalipto-Garra.ttf")
            for k in range(4):                                # chorretones
                x = rng.uniform(-alto * len(l) * .3, alto * len(l) * .3)
                b = rng.uniform(.12, .4)
                caja(p, (x, -alto * .4 - b / 2, 0), (.018, b, .006), "liso", t, 0)


def pintada_1(): _pintada("pintada_1", ["ЗДЕСЬ НИКОГО", "nobody here (3 of us)"], "a8261c", .3)
def pintada_2(): _pintada("pintada_2", ["ОЧЕРЕДЬ →", "the queue is that way"], "3f5b78", .32, 2)
def pintada_3(): _pintada("pintada_3", ["ОНИ ГОЛОСУЮТ", "they vote too"], "d8cfb6", .3, -5)
def pintada_4(): _pintada("pintada_4", ["ГДЕ ХЛЕБ?", "where's the bread"], "2b2724", .4, 3)
def pintada_5(): _pintada("pintada_5", ["ЦОЙ... ушёл", "back after lunch"], "5f7a63", .32, -2)


# ---------------------------------------------------------------- toldo y vidriera

def toldo():
    """Toldo de rayas de 2,6 m, desteñido y con un desgarrón: arriba en y = 0, sale 1,1 m."""
    p = pieza("toldo")
    n, cai = 13, .55
    for i in range(n):
        x0, x1 = -1.3 + 2.6 * i / n, -1.3 + 2.6 * (i + 1) / n
        t = lin("b04a38" if i % 2 else "e6d9b8")
        roto = i in (9, 10)
        f = .55 if roto else 1.0
        comba = .05 * math.sin(i * 1.4)
        q = [(x0, 0, 0), (x1, 0, 0), (x1, -cai * f - comba, 1.1 * f), (x0, -cai * f - comba, 1.1 * f)]
        b = [p.vert(v) for v in q]
        p.cara(b, "liso", [(0, 0)] * 4, t)
        p.cara([p.vert(v) for v in q][::-1], "liso", [(0, 0)] * 4, tuple(c * .6 for c in t))
        if not roto:                                          # faldón de ondas
            y = -cai - comba
            con = [(x0, y, 1.1), (x1, y, 1.1), (x1, y - .16, 1.11), ((x0 + x1) / 2, y - .22, 1.11), (x0, y - .16, 1.11)]
            p.cara([p.vert(v) for v in con], "liso", [(0, 0)] * 5, t)
            p.cara([p.vert(v) for v in con][::-1], "liso", [(0, 0)] * 5, t)
    tubo(p, [(-1.32, 0, .02), (1.32, 0, .02)], .025, "oxido", OXIDO, 6)
    tubo(p, [(-1.3, -cai, 1.08), (1.3, -cai, 1.08)], .016, "oxido", OXIDO, 6)
    for x in (-1.3, 1.3):
        tubo(p, [(x, -cai, 1.08), (x, -.75, .02)], .014, "oxido", OXIDO, 5)


# ---------------------------------------------------------------- un cartel propio por comercio (cuelgan de la pared: atrás en z = 0)

def _brazo(p, y=.75, l=1.05):
    tubo(p, [(0, y, 0), (0, y, l)], .022, "oxido", OXIDO, 6)
    tubo(p, codo([(0, y - .42, 0), (0, y - .3, .3), (0, y, .42)], .2, 5), .013, "oxido", OXIDO, 5)
    disco(p, (0, y, .012), "z", .09, .024, "oxido", OXIDO, 10)


def _neon(p, puntos, t, r=.016):
    tubo(p, puntos, r, "neon", t, 6)


def _bandera(p, w, h, dib, t):
    """Cartel de canto a la pared: se ve al caminar por la calle, por los dos lados."""
    _brazo(p, h / 2 + .12, w + .2)
    for s in (-1, 1):
        with mover(s * .055, 0, w / 2 + .15, ry=90 * s):
            dib(s)
    caja(p, (0, 0, w / 2 + .15), (.1, h, w), "liso", t, .012, 1)
    for z in (.3, w):
        tubo(p, [(0, h / 2, z), (0, h / 2 + .12, z)], .008, "oxido", OXIDO, 4)


def cartel_pan():
    p = pieza("cartel_pan")

    def dib(s):
        extruir(p, [(-.42, -.16), (.42, -.16), (.48, .0), (.4, .16), (.2, .22), (-.2, .22), (-.4, .16), (-.48, 0)], 0, .05, "liso", "a8703a", .02)
        for x in (-.24, 0, .24):
            with mover(x, .06, .05, rz=-24):
                caja(p, (0, 0, 0), (.05, .24, .02), "liso", "d8ac6a", .006)
        texto(p, "ХЛЕБ", (0, -.34, .01), .16, .02, "neon", "ffb040")
    _bandera(p, 1.1, 1.0, dib, "4a3324")


def cartel_farmacia():
    p = pieza("cartel_farmacia")

    def dib(s):
        c = [(-.12, -.36), (.12, -.36), (.12, -.12), (.36, -.12), (.36, .12), (.12, .12), (.12, .36), (-.12, .36), (-.12, .12), (-.36, .12), (-.36, -.12), (-.12, -.12)]
        extruir(p, c, 0, .02, "liso", "2f5a44", .004)
        _neon(p, [(x * .82, y * .82, .04) for x, y in c + c[:1]], "40ff80")
    _bandera(p, .95, .95, dib, "d8d2c2")


def cartel_bar():
    p = pieza("cartel_bar")

    def dib(s):
        _neon(p, [(-.18, .2, .03), (-.12, -.2, .03), (.12, -.2, .03), (.18, .2, .03), (-.18, .2, .03)], "ff5040")
        _neon(p, [(-.15, .05, .03), (.15, .05, .03)], "ff5040")
        for k in range(3):
            _neon(p, [(-.12 + k * .12, .28, .03), (-.15 + k * .15, .4, .03)], "ffd060", .012)
        texto(p, "100 g", (0, -.34, .02), .14, .02, "neon", "ffd060")
    _bandera(p, .9, 1.05, dib, "2c2a30")


def cartel_comedor():
    p = pieza("cartel_comedor")

    def dib(s):
        disco(p, (0, .02, .02), "z", .32, .03, "liso", "e6e0d0", 22)
        disco(p, (0, .02, .036), "z", .22, .012, "liso", "a8261c", 18)
        for (x, q) in ((-.42, 0), (.42, 1)):
            caja(p, (x, -.04, .02), (.035, .5, .02), "metal", "b8b4a8", .004)
            if q:
                extruir(p, [(x - .05, .1), (x + .05, .1), (x + .05, .34), (x - .05, .34)], .01, .03, "metal", "b8b4a8", .004)
            else:
                for k in (-1, 0, 1):
                    caja(p, (x + k * .035, .25, .02), (.014, .18, .02), "metal", "b8b4a8", 0)
        texto(p, "СУП", (0, -.4, .01), .14, .02, "neon", "ffb040")
    _bandera(p, 1.1, 1.05, dib, "5f7a63")


def cartel_kiosco():
    p = pieza("cartel_kiosco")

    def dib(s):
        extruir(p, estrella(.3, cy=.08), 0, .03, "pintura_roja", BLANCO, .01)
        texto(p, "ПРЕССА", (0, -.3, .01), .13, .02, "neon", "8fd0ff")
    _bandera(p, .85, .9, dib, "3f5b78")


def _letras(nombre, frase, alto, t, sub=None):
    """Letras grandes de tubo sobre bastidor, para el borde de la azotea o encima de la puerta."""
    p = pieza(nombre)
    w = alto * .66 * len(frase)
    texto(p, frase, (0, alto * .75, .1), alto, .07, "neon", t)
    texto(p, frase, (0, alto * .75, .055), alto * 1.04, .03, "liso", "5a2a22")
    for y in (alto * .2, alto * 1.25):
        caja(p, (0, y, .0), (w, .04, .04), "oxido", OXIDO, .004, 1)
    n = max(2, int(w / 1.2))
    for i in range(n + 1):
        x = -w / 2 + w * i / n
        tubo(p, [(x, 0, 0), (x, alto * 1.3, 0)], .02, "oxido", OXIDO, 5)
    if sub:
        texto(p, sub, (0, -.1, .06), .2, .03, "liso", "3a332a")


def letras_super(): _letras("letras_super", "ИЗОБИЛИЕ", .95, "ff5a40")
def letras_productos(): _letras("letras_productos", "ПРОДУКТЫ", .5, "ffb040")
def letras_cine(): _letras("letras_cine", "ОКТЯБРЬ", 1.1, "ff4030")
def letras_mercado(): _letras("letras_mercado", "РЫНОК", 1.0, "60e0a0")
def letras_metro():
    p = pieza("letras_metro")
    for s in (-1, 1):
        with mover(0, 2.6, 0, ry=0 if s > 0 else 180):
            extruir(p, [(-.75, -.6), (-.45, -.6), (-.33, -.05), (0, -.6), (.33, -.05), (.45, -.6), (.75, -.6), (.42, .65), (.3, .65), (0, .05), (-.3, .65), (-.42, .65)], .03, .12, "neon", "ff3020", .01)
    tubo(p, [(0, 0, 0), (0, 2.1, 0)], .07, "metal", GRIS, 10)
    rev(p, (0, 0, 0), "y", [(.35, 0), (.35, .12), (.1, .2)], "hormigon", HORMIGON, 14)


TODAS = [hollin, viga_quemada, derrumbe, canto_roto, mosaico_bloque, hiedra, musgo, pintada_1, pintada_2, pintada_3, pintada_4, pintada_5, toldo,
         cartel_pan, cartel_farmacia, cartel_bar, cartel_comedor, cartel_kiosco, letras_super, letras_productos, letras_cine, letras_mercado, letras_metro]
if __name__ == "__main__":
    hacer(TODAS, suelo={derrumbe})
