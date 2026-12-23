# PIEZAS DE CALLE: vallas, bancos, farolas, fuentes, monumentos, juegos de niños y trastos de patio.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from taller_casas import *

PIEDRA = "c4beb2"


def farola():
    p = pieza("farola")
    rev(p, (0, 0, 0), "y", [(.2, 0), (.2, .12), (.15, .16), (.13, .5), (.1, .56), (.075, .62), (.06, 3.4), (.055, 3.9)], "hormigon", HORMIGON, 10)
    tubo(p, curva((0, 3.8, 0), (0, 4.35, 0), (0, 4.42, .4), (0, 4.36, .8), 8), .035, "metal", "7d8784", 8)
    with mover(0, 4.33, .92, rx=8):
        rev(p, (0, 0, 0), "y", [(.07, .1), (.2, .02), (.27, -.05), (.25, -.05), (.0, -.02)], "metal", "7d8784", 14)
        bola(p, (0, -.03, 0), .13, "lampara", "ffe8b0", 12, 6, .7)
    caja(p, (0, 1.1, .085), (.14, .3, .05), "metal", GRIS, .006, .6)
    with mover(0, 1.75, .066, rz=4):
        caja(p, (0, 0, 0), (.13, .19, .004), "liso", "d8cfb6", 0)
        for k in range(4):
            caja(p, (0, .05 - k * .03, .003), (.09, .008, .002), "liso", "4a4640", 0)


def _valla(p, rota):
    for x in (-.98, .98):
        with mover(x, 0, 0, rz=rng.uniform(-3, 3) * (3 if rota else 1)):
            caja(p, (0, .55, -.04), (.09, 1.14, .09), "madera", MADERA2, .012, .8)
    for (y, a) in ((.32, 0), (.82, -5 if rota else 0)):
        with mover(0, y, 0, rz=a):
            caja(p, (0, 0, 0), (1.98, .07, .035), "madera", MADERA2, .008, .8)
    for i in range(13):
        if rota and i in (3, 4, 8, 11):
            continue
        h = 1.02 + rng.uniform(-.03, .04)
        if rota and i in (5, 9):
            h = .55
        with mover(-.92 + i * .153, .06, .03, rz=rng.uniform(-1.6, 1.6) * (4 if rota else 1)):
            w = .055
            pico = [(w, h - .1), (0, h), (-w, h - .1)] if h > .6 else [(w, h - .02), (.02, h + .06), (-.01, h - .05), (-w, h + .03)]
            extruir(p, [(-w, 0), (w, 0)] + pico, 0, .022, "pintura", varia(BLANCO, .14), .004)
    if rota:
        with mover(.4, .04, .35, ry=35, rx=90):
            extruir(p, [(-.055, 0), (.055, 0), (.055, .9), (0, 1), (-.055, .9)], 0, .022, "pintura", varia(BLANCO, .14), .004)


def valla():
    _valla(pieza("valla"), False)


def valla_rota():
    _valla(pieza("valla_rota"), True)


def banco():
    p = pieza("banco")
    for s in (-1, 1):
        with mover(s * .72, 0, 0, ry=90):
            extruir(p, [(-.26, 0), (.3, 0), (.26, .1), (.2, .16), (.2, .4), (-.28, .43), (-.2, .3), (-.12, .14), (-.24, .08)], -.045, .045, "hormigon", HORMIGON, .01)
        with mover(s * .72, .42, -.2, rx=-14):
            caja(p, (0, .2, 0), (.07, .5, .05), "oxido", OXIDO, .006, .8)
    for k in range(4):
        caja(p, (0, .445, -.17 + k * .125), (1.8, .04, .105), "pintura", varia(BLANCO, .12), .01, .8)
    for k in range(3):
        with mover(0, .56 + k * .14, -.21 - k * .035, rx=-14):
            caja(p, (0, 0, 0), (1.8, .1, .035), "pintura", varia(BLANCO, .12), .01, .8)


def buzones():
    p = pieza("buzones")
    for x in (-.68, .68):
        tubo(p, [(x, 0, 0), (x, 1.3, 0)], .025, "oxido", OXIDO, 8)
    with mover(0, 1.38, .02, rx=12):
        caja(p, (0, 0, 0), (1.56, .03, .42), "chapa_techo", GRIS, .004, .6)
    colores = ["4f6f8a", "a8261c", "5f7a63", "4f6f8a", "c98f2b", "5f7a63", "4f6f8a", "a8261c", "8fb0b5", "4f6f8a"]
    for i in range(10):
        x, y = -.56 + (i % 5) * .28, .72 + (i // 5) * .33
        c = varia(colores[i], .1)
        caja(p, (x, y, 0), (.26, .31, .2), "pintura", c, .012, .8)
        caja(p, (x, y + .1, .102), (.18, .022, .01), "liso", "14110f", 0)
        caja(p, (x, y + .135, .11), (.21, .02, .03), "pintura", c, .004)
        disco(p, (x + .07, y - .06, .105), "z", .014, .012, "metal", "c9b27a", 6)
        texto(p, str(i + 1), (x - .04, y - .02, .104), .07, .004, "liso", "f0e6cc")
    with mover(-.28, .82, .12, rx=-20, rz=6):
        caja(p, (0, 0, 0), (.15, .18, .02), "liso", "d8cfb6", .002)
    caja(p, (0, .52, 0), (1.42, .05, .22), "madera", MADERA2, .008, .8)


def tablon():
    p = pieza("tablon")
    for x in (-.88, .88):
        caja(p, (x, 1.0, 0), (.09, 2.0, .09), "madera", MADERA2, .01, .8)
    caja(p, (0, 1.32, 0), (1.72, 1.1, .05), "pintura", "6a8a70", .008, .8)
    for y in (.77, 1.87):
        caja(p, (0, y, .02), (1.76, .07, .07), "madera", MADERA2, .008, .8)
    for s in (-1, 1):
        with mover(0, 2.04, s * .1, rx=s * 32):
            caja(p, (0, 0, 0), (2.05, .03, .3), "pizarra", "a8604a", .004, .8)
    caja(p, (0, 1.75, .03), (1.5, .14, .012), "pintura_roja", BLANCO, .003, .8)
    texto(p, "ОБЪЯВЛЕНИЯ", (0, 1.75, .042), .085, .008, "liso", "f4e9c8")
    for (x, y, w, h, r, t) in ((-.6, 1.4, .3, .42, 3, "e6d9b8"), (-.22, 1.45, .28, .34, -5, "d8b868"), (.16, 1.36, .34, .46, 2, "efe6d2"), (.58, 1.47, .26, .3, -3, "b9c9c0"),
                               (-.5, .98, .36, .24, -4, "efe6d2"), (-.02, .97, .24, .2, 6, "c96a50"), (.46, 1.04, .4, .32, 1, "e6d9b8")):
        with mover(x, y, .032 + rng.uniform(0, .006), rz=r):
            caja(p, (0, 0, 0), (w, h, .004), "liso", t, 0)
            caja(p, (0, h * .32, .003), (w * .7, h * .12, .002), "liso", "7a1c14", 0)
            for k in range(4):
                caja(p, (-w * .05 * (k % 2), h * .1 - k * h * .13, .003), (w * (.7 - .1 * (k % 2)), h * .04, .002), "liso", "5a544a", 0)
            disco(p, (0, h * .45, .006), "z", .01, .008, "metal", "c9b27a", 6)


def bomba():
    """La bomba de agua de la calle: palanca, caño y charco."""
    p = pieza("bomba")
    rev(p, (0, 0, 0), "y", [(.75, 0), (.75, .06), (.6, .07), (.55, .03), (0, .03)], "hormigon", HORMIGON, 18)
    rev(p, (0, .03, 0), "y", [(.14, 0), (.14, .05), (.09, .07), (.08, .75), (.11, .78), (.11, .95), (.085, 1.0), (.05, 1.08), (0, 1.1)], "pintura", "4f7a96", 12)
    tubo(p, curva((0, .78, .06), (0, .8, .3), (0, .8, .42), (0, .6, .43), 7), .035, "pintura", "4f7a96", 8)
    tubo(p, curva((0, 1.05, -.03), (0, 1.12, -.2), (0, .95, -.45), (0, .75, -.6), 7), .02, "oxido", OXIDO, 7)
    bola(p, (0, .75, -.6), .035, "oxido", OXIDO, 8, 6)
    rev(p, (.02, .06, .45), "y", [(0, .01), (.12, 0), (.16, .27), (.17, .27), (.13, -.005)], "metal", "b0b6b4", 14)
    disco(p, (.02, .24, .45), "y", .145, .005, "liso", "3f5a60", 14)


def letrina():
    p = pieza("letrina")
    for s in (-1, 1):
        for i in range(7):
            caja(p, (s * .57, 1.02, -.5 + i * .168), (.03, 2.0 + .0, .16), "madera", varia(MADERA, .18), .006, .8)
    for i in range(7):
        caja(p, (-.5 + i * .168, 1.1, -.57), (.16, 2.2, .03), "madera", varia(MADERA, .18), .006, .8)
    for x in (-.5, .5):
        caja(p, (x, .98, .57), (.15, 1.96, .04), "madera", varia(MADERA2, .1), .006, .8)
    caja(p, (0, 1.98, .57), (1.18, .14, .04), "madera", MADERA2, .006, .8)
    with mover(-.4, .05, .6, ry=-9):       # puerta entornada con corazón
        for i in range(5):
            caja(p, (.08 + i * .16, .93, 0), (.153, 1.84, .03), "madera", varia("b5714f", .15), .005, .8)
        for y in (.35, 1.5):
            caja(p, (.4, y, -.025), (.78, .1, .025), "madera", MADERA2, .005, .8)
        with mover(.4, 1.42, .016):
            c = [(0, -.1), (.09, .0), (.095, .05), (.06, .085), (.02, .075), (0, .045), (-.02, .075), (-.06, .085), (-.095, .05), (-.09, .0)]
            extruir(p, c, 0, .006, "liso", "14110f", 0)
        caja(p, (.72, .95, .03), (.03, .14, .04), "madera", MADERA2, .006)
    with mover(0, 2.15, 0, rx=6):
        caja(p, (0, 0, 0), (1.4, .05, 1.5), "pizarra", BLANCO, .008, .7)
    caja(p, (0, .4, -.28), (1.08, .05, .55), "madera", MADERA2, .008, .8)
    caja(p, (0, .2, -.02), (1.08, .4, .03), "madera", MADERA2, .006, .8)
    disco(p, (0, .43, -.28), "y", .14, .006, "liso", "0c0a09", 16)
    caja(p, (0, .02, 0), (1.14, .04, 1.14), "madera", MADERA2, .006, .8)
    caja(p, (.4, .52, -.35), (.18, .12, .22), "liso", "c9c2ae", .01)


def _pedestal(p, w, h, d, mat="hormigon", t=PIEDRA):
    caja(p, (0, .12, 0), (w, .24, d), mat, t, .02, .6)
    caja(p, (0, .34, 0), (w * .86, .22, d * .86), mat, t, .02, .6)
    caja(p, (0, (h + .44) / 2, 0), (w * .7, h - .44, d * .7), mat, t, .02, .6)
    caja(p, (0, h - .06, 0), (w * .78, .14, d * .78), mat, t, .02, .6)


def _placa(p, frases, y, z, alto, ancho):
    n = len(frases)
    caja(p, (0, y, z), (ancho, alto * 1.7 * n + .12, .05), "bronce", "a8915c", .015, .6)
    for i, f in enumerate(frases):
        texto(p, f, (0, y + (n - 1) * alto * .85 - i * alto * 1.7, z + .03), alto, .02, "bronce", "f0dca0")


def estatua():
    """El camarada que señala el horizonte: gordito, con abrigo al viento... y la mano rota."""
    p = pieza("estatua")
    _pedestal(p, 3.4, 2.0, 3.4)
    _placa(p, ["ТУДА!", "THAT WAY!"], 1.2, 1.2, .2, 1.7)
    for (x, r) in ((-1.0, 12), (.2, -8), (1.05, 20)):
        with mover(x, .24, 1.38, ry=r):     # claveles y una vela
            tubo(p, [(0, .03, 0), (.25, .05, .1)], .008, "liso", "3a5a30", 5)
            bola(p, (.27, .06, .11), .035, "liso", "c03028", 7, 5)

    def cuerpo(q):
        for s in (-1, 1):       # botas, pantalón
            q_x = s * .24
            tubo(q, [(q_x, 2.0, .0 + s * .1), (q_x, 2.12, .02 + s * .1)], [.17, .15], "liso", BLANCO, 10)
            bola(q, (q_x + s * .03, 2.1, .16 + s * .1), .17, "liso", BLANCO, 10, 8, .7)
            tubo(q, [(q_x, 2.1, s * .1), (q_x * .95, 2.7, s * .06), (q_x * .8, 3.3, 0)], [.16, .19, .27], "liso", BLANCO, 12)
        rev(q, (0, 0, 0), "y", [(.0, 2.62), (.62, 2.6), (.6, 2.9), (.56, 3.3), (.62, 3.7), (.6, 4.2), (.5, 4.7), (.36, 4.98), (.17, 5.1), (0, 5.12)], "liso", BLANCO, 20)
        bola(q, (0, 3.65, .2), .55, "liso", BLANCO, 16, 10)                     # la barriga del partido
        with mover(-.42, 2.95, -.42, rz=-24, rx=22):                              # faldón al viento
            caja(q, (0, 0, 0), (.8, 1.0, .12), "liso", BLANCO, .04)
        with mover(.3, 2.85, -.4, rz=8, rx=24):
            caja(q, (0, 0, 0), (.7, .9, .12), "liso", BLANCO, .04)
        for s in (-1, 1):                                                         # solapas
            with mover(s * .2, 4.62, .4, rz=s * 24, rx=-22):
                caja(q, (0, 0, 0), (.2, .7, .1), "liso", BLANCO, .03)
        tubo(q, [(0, 5.0, .0), (0, 5.35, .04)], .19, "liso", BLANCO, 12)
        bola(q, (0, 5.62, .05), .36, "liso", BLANCO, 16, 12, 1.12)               # cabeza, papada y nariz
        bola(q, (0, 5.38, .17), .26, "liso", BLANCO, 12, 8, .8)
        bola(q, (0, 5.58, .42), .085, "liso", BLANCO, 10, 8)
        for s in (-1, 1):
            bola(q, (s * .36, 5.6, .03), .085, "liso", BLANCO, 8, 6)
            tubo(q, [(s * .05, 5.47, .4), (s * .17, 5.45, .36), (s * .25, 5.38, .28)], [.05, .05, .02], "liso", BLANCO, 8)   # bigote
            tubo(q, [(s * .05, 5.74, .37), (s * .22, 5.76, .31)], .04, "liso", BLANCO, 8)
        rev(q, (0, 5.78, .03), "y", [(.38, 0), (.45, .12), (.44, .2), (.2, .28), (0, .29)], "liso", BLANCO, 16)           # gorra
        with mover(0, 5.82, .36, rx=16):
            bola(q, (0, 0, 0), .27, "liso", BLANCO, 12, 6, .22)
        tubo(q, [(.5, 4.62, 0), (.95, 4.95, .35), (1.4, 5.35, .72)], [.25, .2, .15], "liso", BLANCO, 12)                 # brazo que señala
        tubo(q, [(1.3, 5.26, .64), (1.45, 5.4, .76)], [.2, .19], "liso", BLANCO, 12)
        tubo(q, [(-.52, 4.6, 0), (-.8, 4.1, .05), (-.62, 3.6, .3)], [.24, .19, .16], "liso", BLANCO, 12)                 # el otro, a la solapa
        bola(q, (-.5, 3.62, .5), .17, "liso", BLANCO, 10, 8)
    esculpir(p, cuerpo, "bronce", "8f9a80", .045, 3, 9000, .012)
    # la mano rota: muñón con hierros; la mano, en el suelo, sigue señalando
    for k in range(4):
        a = k * 1.6
        o = Vector((1.44 + .06 * math.cos(a), 5.4 + .06 * math.sin(a), .76))
        tubo(p, [tuple(o), tuple(o + Vector((.14, .12 + .03 * k, .1))), tuple(o + Vector((.2 + .03 * k, .16, .2)))], .012, "oxido", OXIDO, 5)

    def mano(q):
        bola(q, (1.25, .4, .95), .2, "liso", BLANCO, 10, 8, .75)
        tubo(q, [(1.3, .42, 1.0), (1.45, .42, 1.25), (1.52, .4, 1.4)], [.07, .06, .045], "liso", BLANCO, 8)
        for k in range(3):
            tubo(q, [(1.2 - k * .08, .42, 1.08), (1.22 - k * .08, .46, 1.2), (1.18 - k * .08, .35, 1.18)], .055, "liso", BLANCO, 8)
        tubo(q, [(1.38, .42, .92), (1.48, .5, 1.04)], .055, "liso", BLANCO, 8)
    esculpir(p, mano, "bronce", "8f9a80", .025, 2, 900)
    for (x, y, z) in ((0, 6.08, .02), (.12, 6.05, .0), (-.4, 4.86, .1), (.95, 5.1, .4)):      # las palomas opinaron
        bola(p, (x, y, z), .06, "liso", "eeeae0", 7, 4, .5)


def cohete():
    p = pieza("cohete")
    _t = HORMIGON
    caja(p, (0, .15, 0), (5, .3, 5), "hormigon", _t, .02, .6)
    caja(p, (0, .45, 0), (4.2, .3, 4.2), "hormigon", _t, .02, .6)
    caja(p, (0, .85, 0), (3.2, .7, 3.2), "hormigon", _t, .03, .6)
    _placa(p, ["ПОЧТИ ДОЛЕТЕЛИ", "WE ALMOST MADE IT"], .84, 1.6, .14, 2.3)
    # estela de titanio que se dobla y el cohete arriba
    for a in range(5):
        an = math.radians(a * 72 + 18)
        c, s = math.cos(an), math.sin(an)
        with mover(0, 0, 0, ry=-math.degrees(an)):
            extruir(p, [(.12, 1.2), (.95, 1.2), (.62, 2.4), (.42, 4.2), (.3, 5.6), (.12, 5.6)], -.04, .04, "metal", "b9c0c0", .01)
    rev(p, (0, 1.2, 0), "y", [(.3, 0), (.24, 1.5), (.2, 4.4)], "metal", "c6cccc", 12)
    rev(p, (0, 5.5, 0), "y", [(.0, 0), (.3, .02), (.36, .2), (.24, .34), (.42, .5), (.56, 1.2), (.58, 1.9), (.5, 2.7), (.34, 3.4), (.14, 3.9), (.03, 4.15), (0, 4.5)], "pintura", "e6e2d6", 24)
    rev(p, (0, 5.5, 0), "y", [(.585, 1.72), (.6, 1.74), (.6, 1.98), (.585, 2.0)], "pintura_roja", BLANCO, 24)
    rev(p, (0, 5.5, 0), "y", [(.36, 3.36), (.15, 3.9), (.035, 4.16), (0, 4.52)], "pintura_roja", BLANCO, 24)
    for a in range(4):
        with mover(0, 5.5, 0, ry=a * 90 + 45):
            extruir(p, [(.42, .5), (.95, -.15), (1.0, .35), (.56, 1.35)], -.03, .03, "pintura_roja", BLANCO, .008)
    for a in (0, 180):
        with mover(0, 7.9, 0, ry=a):
            tubo(p, [(0, 0, .45), (0, 0, .56)], .17, "metal", GRIS, 14)
            tubo(p, [(0, 0, .5), (0, 0, .57)], .13, "liso", "22343c", 14)
    texto(p, "СССР-13", (0, 6.75, .575), .17, .02, "pintura_roja", BLANCO)
    for a in range(4):
        with mover(0, 0, 0, ry=a * 90):
            tubo(p, codo([(-2.0, .6, 2.0), (-2.0, 1.1, 2.0), (2.0, 1.1, 2.0), (2.0, .6, 2.0)], .1, 3), .03, "oxido", OXIDO, 6) if a != 0 else None


def tractor():
    p = pieza("tractor")
    caja(p, (0, .15, 0), (3.2, .3, 4.8), "hormigon", HORMIGON, .02, .6)
    caja(p, (0, .95, 0), (2.8, 1.4, 4.2), "hormigon", HORMIGON, .03, .6)
    caja(p, (0, 1.72, 0), (3.0, .16, 4.4), "hormigon", HORMIGON, .02, .6)
    with mover(0, 0, 0):
        _placa(p, ["ГЕРОЙ ТРУДА", "HERO OF LABOUR. NEVER STARTED."], 1.0, 2.12, .1, 1.9)
    R = "b8402c"
    with mover(0, 1.8, 0):
        for s in (-1, 1):       # ruedas grandes con tacos y chicas
            for (z, r, w, t) in ((-.85, .82, .42, 18), (1.25, .46, .24, 12)):
                x = s * (.78 if r > .6 else .66)
                g = w / 2
                rev(p, (x, r, z), "x", [(r * .62, -g), (r * .95, -g), (r, -g * .7), (r, g * .7), (r * .95, g), (r * .62, g)], "liso", "35322f", 22)
                rev(p, (x, r, z), "x", [(0, -g * .5), (r * .3, -g * .55), (r * .5, -g * .2), (r * .64, -g * .8), (r * .64, g * .8), (r * .5, g * .2), (r * .3, g * .55), (0, g * .5)], "pintura", "d8a83c", 16)
                for k in range(t):
                    with mover(x, r, z, rx=360 * k / t):
                        caja(p, (0, r, 0), (w * .95, .07, .09), "liso", "3a3734", .01)
        caja(p, (0, .85, .75), (.62, .62, 1.7), "pintura", R, .06, .8)          # capó
        caja(p, (0, .85, 1.62), (.56, .56, .06), "metal", GRIS, .02, .8)
        for k in range(7):
            caja(p, (-.21 + k * .07, .85, 1.66), (.02, .46, .02), "liso", "1e1c1a", 0)
        for s in (-1, 1):
            rev(p, (s * .42, .98, 1.5), "z", [(0, -.1), (.09, -.08), (.12, .04), (.1, .05), (0, .02)], "metal", "c0c4c0", 12)
            with mover(s * .78, 1.0, -.85):
                with mover(ry=90):
                    extruir(p, arco_pts(0, -.18, 1.0, 25, 155, 9) + arco_pts(0, -.18, .92, 155, 25, 9), -.24, .24, "pintura", R, 0)
            for k in range(4):
                caja(p, (s * .32, .8, .3 + k * .2), (.012, .3, .08), "liso", "2a2420", 0)
        caja(p, (0, .55, -.6), (.6, .5, 1.3), "metal", "5a5652", .03, .8)
        caja(p, (0, 1.05, -.85), (.55, .1, .5), "liso", "3a2a20", .04)
        with mover(0, 1.35, -1.1, rx=-10):
            caja(p, (0, 0, 0), (.5, .5, .08), "liso", "3a2a20", .03)
        tubo(p, [(0, 1.05, -.1), (0, 1.38, -.35)], .025, "metal", NEGRO, 6)
        with mover(0, 1.4, -.36, rx=52):
            tubo(p, [(.2 * math.cos(a * math.pi / 8), 0, .2 * math.sin(a * math.pi / 8)) for a in range(17)], .016, "liso", "1c1a18", 6, False)
        for x in (-.56, .56):
            for z in (-1.5, -.1):
                tubo(p, [(x, .9, z), (x, 2.3, z)], .028, "pintura", R, 6)
        with mover(0, 2.34, -.8, rx=-2):
            caja(p, (0, 0, 0), (1.35, .06, 1.7), "pintura", "e6d9b8", .02, .8)
        tubo(p, [(.18, 1.1, .7), (.18, 1.85, .7), (.18, 1.95, .62)], .045, "oxido", OXIDO, 8)
        tubo(p, [(-.7, .46, 1.25), (.7, .46, 1.25)], .05, "metal", NEGRO, 8)
        tubo(p, [(-.8, .82, -.85), (.8, .82, -.85)], .09, "metal", NEGRO, 8)


def busto():
    """Líder inventado: papada, bigotazo y medallas hasta en la corbata."""
    p = pieza("busto")
    caja(p, (0, .08, 0), (1.0, .16, 1.0), "hormigon", PIEDRA, .015, .8)
    caja(p, (0, .75, 0), (.62, 1.2, .62), "hormigon", "8f4a40", .015, .8)
    caja(p, (0, 1.38, 0), (.74, .1, .74), "hormigon", PIEDRA, .012, .8)
    _placa(p, ["КТО-ТО ВАЖНЫЙ", "SOMEBODY IMPORTANT"], .85, .32, .045, .56)

    def f(q):
        rev(q, (0, 1.42, 0), "y", [(0, 0), (.16, 0), (.2, .1), (.0, .12)], "liso", BLANCO, 14)
        bola(q, (0, 1.72, -.01), .3, "liso", BLANCO, 16, 10, .72)
        for s in (-1, 1):
            bola(q, (s * .24, 1.74, -.02), .15, "liso", BLANCO, 12, 8, .8)
        tubo(q, [(0, 1.8, 0), (0, 2.0, .02)], .13, "liso", BLANCO, 12)
        bola(q, (0, 2.17, .02), .19, "liso", BLANCO, 16, 12, 1.15)
        bola(q, (0, 2.03, .09), .15, "liso", BLANCO, 12, 8, .75)
        bola(q, (0, 2.15, .22), .05, "liso", BLANCO, 10, 8)
        for s in (-1, 1):
            bola(q, (s * .19, 2.16, 0), .045, "liso", BLANCO, 8, 6)
            tubo(q, [(s * .02, 2.1, .215), (s * .1, 2.09, .19), (s * .17, 2.13, .12)], [.035, .035, .012], "liso", BLANCO, 8)
            tubo(q, [(s * .03, 2.24, .2), (s * .13, 2.25, .15)], .028, "liso", BLANCO, 8)
        for k in range(5):
            bola(q, (-.12 + k * .06, 2.36 + .01 * (k % 2), .06), .07, "liso", BLANCO, 8, 6)
    esculpir(p, f, "bronce", "a8915c", .02, 3, 5000)
    for k in range(9):
        disco(p, (.1 + (k % 3) * .06, 1.8 - (k // 3) * .062, .245 - (k // 3) * .0 - (k % 3) * .018), "z", .022, .03, "metal", "d8b04a", 8)


def fuente():
    p = pieza("fuente")
    rev(p, (0, 0, 0), "y", [(3.3, 0), (3.3, .1), (3.08, .12), (3.05, .5), (3.14, .52), (3.14, .62), (2.74, .62), (2.74, .54), (2.8, .5), (2.8, .12), (0, .12)], "hormigon", PIEDRA, 40)
    for k in range(20):        # azulejos partidos por fuera
        with mover(0, .3, 0, ry=k * 18):
            caja(p, (0, 0, 3.06), (.42, .22, .04), "azulejo", varia(["8fc0cc", "e6d9b8", "c96a50"][k % 3], .12), .006, 1)
    rev(p, (0, .1, 0), "y", [(.75, 0), (.7, .4), (.4, .55), (.3, .9), (.34, 1.05), (.95, 1.22), (1.02, 1.32), (.94, 1.32), (.8, 1.24), (.2, 1.2)], "hormigon", PIEDRA, 24)
    # en medio, tres peces gordos aguantando la estrella
    for k in range(3):
        with mover(0, 1.25, 0, ry=k * 120):
            def pez(q):
                tubo(q, [(0, .12, .5), (0, .2, .42), (0, .42, .28), (0, .75, .2), (0, 1.0, .3)], [.1, .17, .17, .1, .04], "liso", BLANCO, 12)
                with mover(0, 1.05, .32, rx=20):
                    bola(q, (0, .08, 0), .15, "liso", BLANCO, 10, 6, .9)
                for s in (-1, 1):
                    bola(q, (s * .09, .27, .47), .04, "liso", BLANCO, 8, 6)
                    bola(q, (s * .18, .4, .25), .08, "liso", BLANCO, 8, 6)
                tubo(q, [(-.06, .12, .57), (.06, .12, .57)], .035, "liso", BLANCO, 8)
            esculpir(p, pez, "bronce", "8fa08a", .03, 2, 900)
    tubo(p, [(0, 1.2, 0), (0, 2.25, 0)], .07, "bronce", "8fa08a", 10)
    with mover(0, 2.45, 0):
        extruir(p, estrella(.32), -.05, .05, "pintura_roja", BLANCO, .02)


def mosaico():
    """Panel de teselas: sol, cosmonauta que saluda, trigo y la planta que ya explotó."""
    p = pieza("mosaico")
    W, H = 7.6, 3.2
    caja(p, (0, .2, 0), (8.2, .4, .5), "hormigon", HORMIGON, .02, .6)
    caja(p, (0, 2.2, -.03), (8.0, 3.6, .3), "hormigon", HORMIGON, .02, .6)
    nx, ny = 95, 40
    g = W / nx

    def color(x, y):
        # x -3.8..3.8, y 0..3.2
        dx, dy = x + 2.2, y - 2.1
        r = math.hypot(dx, dy)
        if r < .55:
            return "e0a030"
        if r < 1.5 and math.cos(math.atan2(dy, dx) * 14) > .15:
            return "c9502c"
        # cosmonauta en el centro
        cx, cy = x - .1, y - 2.35
        if (cx / .42) ** 2 + (cy / .42) ** 2 < 1:
            if (cx / .28) ** 2 + ((cy + .02) / .24) ** 2 < 1:
                return "2a4450" if (cx + cy) < .12 else "9cc8d0"
            return "ece4d0"
        if abs(cx) < .5 - .1 * max(0, y - 1.5) and .55 < y < 1.98:
            return "c9502c" if abs(cx) < .12 and 1.2 < y < 1.6 else ("d8702c" if (int(y * 5) % 4) else "a8401c")
        for (ax, ay, bx, by, gr) in ((.45, 1.7, 1.15, 2.55, .15), (-.4, 1.7, -.75, 1.0, .15)):
            ux, uy = bx - ax, by - ay
            k = max(0, min(1, ((cx - ax) * ux + (y - ay) * uy) / (ux * ux + uy * uy)))
            if math.hypot(cx - ax - k * ux, y - ay - k * uy) < gr:
                return "ece4d0" if k > .85 else "d8702c"
        # la central con su nube con forma de seta
        if 2.0 < x < 3.5 and y < .95:
            return "8a8478" if int(x * 5) % 2 else "6f6a60"
        if abs(x - 2.75) < .16 + .12 * abs(math.sin(y * 3)) and .95 <= y < 2.0:
            return "d8b868"
        if ((x - 2.75) / .78) ** 2 + ((y - 2.35) / .45) ** 2 < 1:
            return "e6d0a0" if y > 2.3 else "c98a4a"
        # trigo abajo
        if y < .55 + .15 * math.sin(x * 9):
            return "c9982c" if int(x * 12) % 2 else "a87820"
        if (int(x * 7.3) * 31 + int(y * 6.1) * 17) % 29 == 0:
            return "f0e6c0"
        return ["2f6a7a", "35758a", "2a5c70"][(int(x * 9) + int(y * 11)) % 3]
    base = {}
    for j in range(ny):
        for i in range(nx):
            x, y = -W / 2 + (i + .5) * g, (j + .5) * H / ny
            # desconchones
            if math.sin(x * 2.1 + 1) + math.sin(y * 3.3 + x * 1.7) + rng.uniform(-.25, .25) > 1.72:
                continue
            q = g * .46
            z = .125 + rng.uniform(0, .006)
            Y = .6 + y
            v = [p.vert((x - q, Y - q, z)), p.vert((x + q, Y - q, z)), p.vert((x + q, Y + q, z)), p.vert((x - q, Y + q, z))]
            p.cara(v, "liso", [(0, 0)] * 4, varia(color(x, y), .16))
    for (y) in (.52, 3.88):
        caja(p, (0, y, .1), (7.9, .12, .12), "hormigon", PIEDRA, .015, .8)
    for x in (-3.9, 3.9):
        caja(p, (x, 2.2, .1), (.12, 3.4, .12), "hormigon", PIEDRA, .015, .8)


def arco():
    """La entrada al pueblo: dos torres, letrero de hierro y una hoz... digo, una cuchara y un tenedor cruzados."""
    p = pieza("arco")
    for s in (-1, 1):
        x = s * 3.6
        caja(p, (x, .2, 0), (1.0, .4, 1.0), "hormigon", HORMIGON, .02, .6)
        caja(p, (x, 2.4, 0), (.66, 4.2, .66), "revoque", "e0b45c", .02, .6)
        for y in (.8, 2.4, 4.0):
            caja(p, (x, y, 0), (.74, .12, .74), "yeso", CREMA, .015, .8)
        caja(p, (x, 4.56, 0), (.9, .16, .9), "yeso", CREMA, .02, .8)
        rev(p, (x, 4.62, 0), "y", [(.3, 0), (.34, .1), (.14, .2), (.3, .36), (.36, .56), (.3, .76), (.1, .88), (0, .9)], "bronce", "a8915c", 16)
        with mover(x, 3.2, .34):
            extruir(p, estrella(.24), 0, .05, "pintura_roja", BLANCO, .012)
        with mover(x, 3.2, -.34, ry=180):
            extruir(p, estrella(.24), 0, .05, "pintura_roja", BLANCO, .012)
    for y in (4.05, 4.75):
        tubo(p, [(-3.3, y, 0), (3.3, y, 0)], .045, "oxido", OXIDO, 8)
    tubo(p, curva((-3.3, 4.75, 0), (-1.5, 5.7, 0), (1.5, 5.7, 0), (3.3, 4.75, 0), 14), .045, "oxido", OXIDO, 8)
    for i in range(14):
        x = -2.9 + i * 5.8 / 13
        tubo(p, [(x, 4.05, 0), (x, 4.75, 0)], .012, "oxido", OXIDO, 5)
    caja(p, (0, 4.4, 0), (5.6, .56, .05), "pintura_roja", BLANCO, .01, .6)
    texto(p, "СВЕТЛОЕ БУДУЩЕЕ", (0, 4.4, .04), .34, .04, "pintura", "f4e2b0")
    texto(p, "BRIGHT FUTURE (CLOSED)", (0, 4.4, -.04), .28, .04, "pintura", "f4e2b0", 180)
    with mover(0, 5.12, 0):
        disco(p, (0, 0, 0), "z", .42, .06, "pintura_roja", BLANCO, 24)
        for s in (-1, 1):
            for q in (-1, 1):
                with mover(0, 0, q * .05, rz=s * 38):
                    caja(p, (0, -.05, 0), (.05, .55, .03), "bronce", "f0d080", .006)
                    if s < 0:
                        with mover(0, .3, 0):
                            extruir(p, [(.1 * math.cos(a * math.pi / 6), .14 * math.sin(a * math.pi / 6)) for a in range(12)], -.015, .015, "bronce", "f0d080", 0)
                    else:
                        for k in (-1, 0, 1):
                            caja(p, (k * .05, .34, 0), (.022, .2, .03), "bronce", "f0d080", .004)
                        caja(p, (0, .235, 0), (.13, .05, .03), "bronce", "f0d080", .006)


def tendedero():
    p = pieza("tendedero")
    for x in (-2, 2):
        tubo(p, [(x, 0, 0), (x, 1.95, 0)], .035, "oxido", OXIDO, 8)
        tubo(p, [(x, 1.92, -.45), (x, 1.92, .45)], .025, "oxido", OXIDO, 6)
    for z in (-.38, 0, .38):
        tubo(p, [(-2 + 4 * k / 8, 1.92 - .14 * (1 - (k / 4 - 1) ** 2), z) for k in range(9)], .005, "liso", "3a3632", 4)

    def tela(x0, w, h, z, t, forma=None):
        n, m = 8, 6
        g = []
        f0 = rng.uniform(0, 6)
        for j in range(m + 1):
            fila = []
            for i in range(n + 1):
                x = x0 + w * i / n
                y0 = 1.92 - .14 * (1 - (x / 2) ** 2)
                y = y0 - h * j / m
                fila.append(p.vert((x, y, z + .05 * (j / m) * math.sin(f0 + i * .9) + .06 * (j / m) ** 2)))
            g.append(fila)
        for j in range(m):
            for i in range(n):
                if forma and not forma(i / n, j / m):
                    continue
                c = varia(t(i, j) if callable(t) else t, .06)
                q = [g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]]
                p.cara(q[::-1], "liso", [(0, 0)] * 4, c)
                p.cara(q, "liso", [(0, 0)] * 4, c)
        for k in (0, 1):
            caja(p, (x0 + w * (.06 + .88 * k), 1.92 - .14 * (1 - (x0 / 2) ** 2), z), (.02, .07, .03), "madera", MADERA, .003)
    tela(-1.8, 1.1, .95, .38, lambda i, j: "d8d0ba" if (i + j) % 2 else "b8c4c4")       # sábana a cuadros
    tela(-.5, .62, .62, .38, lambda i, j: "e8e4d8" if j % 2 else "3a5a84", lambda u, v: v > .3 and .2 < u < .76 or v <= .3)   # camiseta de marinero
    tela(.4, .8, .7, .38, "8a3a30", lambda u, v: v < .35 or u < .4 or u > .55)                                                # calzones largos
    tela(-1.3, .5, .4, -.38, "c9a04a")
    tela(-.4, 1.5, 1.05, -.38, lambda i, j: "8a2f28" if (i * j) % 3 else "c98f2b")      # alfombra


def alfombrero():
    p = pieza("alfombrero")
    for x in (-1.05, 1.05):
        tubo(p, [(x, 0, 0), (x, 1.75, 0)], .035, "oxido", OXIDO, 8)
    for y in (1.75, 1.1):
        tubo(p, [(-1.05, y, 0), (1.05, y, 0)], .03, "oxido", OXIDO, 8)
    for s in (-1, 1):          # la alfombra de la abuela, colgada
        for i in range(14):
            for j in range(14):
                u, v = abs(i - 6.5) / 6.5, abs(j - 6.5) / 6.5
                d = u + v
                c = "7a1c18" if max(u, v) > .85 else ("c9a04a" if .8 < max(u, v) else ("2a3a4a" if d < .35 else ("c98f5a" if d < .6 else ("8a2620" if int(d * 9) % 2 else "a8402c"))))
                x, y = -.7 + i * .1, 1.76 - j * .1
                z = s * (.035 + .012 * math.sin(i * .8))
                q = [p.vert((x, y - .1, z)), p.vert((x + .1, y - .1, z)), p.vert((x + .1, y, z)), p.vert((x, y, z))]
                p.cara(q if s > 0 else q[::-1], "liso", [(0, 0)] * 4, varia(c, .1))
    caja(p, (0, 1.77, 0), (1.4, .02, .08), "liso", "7a1c18", .004)


def columpio():
    p = pieza("columpio")
    for x in (-1.5, 1.5):
        for z in (-.55, .55):
            tubo(p, [(x, 0, z), (x, 2.0, 0)], .035, "pintura", "4f7a96", 8)
        tubo(p, [(x, .7, -.36), (x, .7, .36)], .02, "oxido", OXIDO, 6)
    tubo(p, [(-1.6, 2.0, 0), (1.6, 2.0, 0)], .04, "pintura", "c96a30", 8)
    for (x, a) in ((-.7, 0), (.7, 13)):
        with mover(x, 2.0, 0, rx=a):
            for s in (-1, 1):
                tubo(p, [(s * .22, 0, 0), (s * .22, -1.5, 0)], .012, "oxido", OXIDO, 5)
            if a == 0:
                caja(p, (0, -1.52, 0), (.54, .04, .22), "madera", MADERA, .008, .8)
            else:
                with mover(-.22, -1.5, 0, rz=-55):
                    caja(p, (.25, 0, 0), (.54, .04, .22), "madera", MADERA, .008, .8)


def cohete_juego():
    """Trepador en forma de cohete, como en todos los patios."""
    p = pieza("cohete_juego")
    col = ["c03a2c", "d8a83c", "4f7a96", "5f8a5a"]
    n = 8
    for k in range(n):
        a = 2 * math.pi * k / n
        c, s = math.cos(a), math.sin(a)
        tubo(p, [(c * .68, 0, s * .68), (c * .7, .9, s * .7), (c * .62, 1.7, s * .62), (c * .36, 2.45, s * .36), (0, 3.0, 0)], .022, "pintura", col[k % 4], 6)
    for (y, r) in ((.45, .69), (.9, .7), (1.35, .67), (1.75, .61), (2.15, .48), (2.5, .33)):
        tubo(p, [(r * math.cos(2 * math.pi * k / 16), y, r * math.sin(2 * math.pi * k / 16)) for k in range(17)], .018, "pintura", col[int(y * 3) % 4], 6, False)
    for k in range(4):
        with mover(0, 0, 0, ry=k * 90 + 22.5):
            extruir(p, [(.68, .1), (1.0, 0), (1.0, .25), (.7, .8)], -.012, .012, "pintura", "c03a2c", .003)
    bola(p, (0, 3.03, 0), .08, "pintura", "c03a2c", 10, 8)


def pacas():
    p = pieza("pacas")
    for (x, y, z, r) in ((-.55, .27, -.3, 2), (.58, .27, -.28, -3), (-.5, .27, .33, -2), (.6, .27, .35, 4), (-.05, .81, -.05, 7), (.0, 1.33, -.1, -5)):
        with mover(x, y, z, ry=r):
            t = varia("d8b45c", .1)
            caja(p, (0, 0, 0), (1.08, .52, .58), "liso", t, .05, .25)
            for q in (-.28, .28):
                caja(p, (q, 0, 0), (.02, .535, .595), "liso", "8a4a2a", .004)
            for k in range(16):
                a = Vector((rng.uniform(-.5, .5), .25, rng.choice((-.29, .29))))
                tubo(p, [tuple(a), tuple(a + Vector((rng.uniform(-.08, .08), rng.uniform(-.02, .08), a.z * .35)))], .005, "liso", "e0c070", 3, False)
    for k in range(40):
        x, z = rng.uniform(-1.2, 1.2), rng.uniform(-.8, .8)
        a = rng.uniform(0, 6)
        tubo(p, [(x, .012, z), (x + .13 * math.cos(a), .02, z + .13 * math.sin(a))], .005, "liso", "d8b860", 3, False)


def lena():
    p = pieza("lena")
    for fila in range(4):
        n = 9 - fila % 2
        for i in range(n):
            r = .105 + rng.uniform(-.015, .012)
            x, y = -.9 + (.11 if fila % 2 else 0) + i * .225, .11 + fila * .195
            q = rng.uniform(-.03, .03)
            tubo(p, [(x, y, -.24 + q), (x, y, .24 + q)], r, "madera", varia("6a5442", .15), 7, False)
            for s in (-1, 1):
                disco(p, (x, y, s * .24 + q), "z", r * .99, .004, "liso", varia("d0a878", .1), 7)
                disco(p, (x, y, s * .243 + q), "z", r * .5, .005, "liso", "b08858", 7)
    for x in (-1.03, 1.03):
        caja(p, (x, .45, 0), (.05, .9, .05), "madera", MADERA2, .008, .8)
    with mover(0, .93, 0, rx=5):
        caja(p, (0, 0, 0), (2.2, .02, .62), "pizarra", "b0705a", .004, .7)


def _surco(p, t):
    n = 12
    g = []
    for i in range(n + 1):
        x = -1 + 2 * i / n
        f = []
        for k in range(7):
            u = -1 + k / 3
            h = .16 * (1 - u * u) * (1 + rng.uniform(-.2, .2)) * (0.35 if i in (0, n) else 1)
            f.append(p.vert((x, h if abs(u) < 1 else 0, u * .34 + rng.uniform(-.015, .015))))
        g.append(f)
    for i in range(n):
        for k in range(6):
            q = [g[i][k], g[i][k + 1], g[i + 1][k + 1], g[i + 1][k]]
            p.cara(q, "tierra", [(p.v[v].x / 2, p.v[v].z / 2) for v in q], varia(t, .08))


def huerta():
    p = pieza("huerta")
    _surco(p, "8a6a4e")
    for i in range(6):
        x = -.83 + i * .333
        if i % 2 == 0:             # repollo
            for (r, h, t) in ((.15, .2, "5f8a4a"), (.115, .235, "7fa85c"), (.07, .26, "a8c880")):
                for k in range(6):
                    a = 2 * math.pi * k / 6 + r * 9
                    with mover(x + r * .75 * math.cos(a), .15, r * .75 * math.sin(a), ry=-math.degrees(a) + 90, rx=30 if r > .1 else 10):
                        bola(p, (0, .07, 0), r * .75, "liso", varia(t, .1), 7, 4, 1.0)
        else:                      # mata de papa con hojas
            for k in range(9):
                a = rng.uniform(0, 6.28)
                l = rng.uniform(.12, .22)
                tubo(p, [(x, .13, 0), (x + l * .5 * math.cos(a), .3, l * .5 * math.sin(a)), (x + l * math.cos(a), .27 + rng.uniform(-.04, .1), l * math.sin(a))], [.01, .035, .004], "liso", varia("4a7038", .2), 5, True, (1.8, .35))
    caja(p, (.98, .25, 0), (.03, .5, .03), "madera", MADERA2, .004)
    with mover(.98, .44, .02, rz=5):
        caja(p, (0, 0, 0), (.2, .13, .01), "madera", MADERA, .003)


def huerta_seca():
    p = pieza("huerta_seca")
    _surco(p, "9a7a5c")
    for i in range(6):
        x = -.83 + i * .333
        for k in range(5):
            a = rng.uniform(0, 6.28)
            l = rng.uniform(.1, .2)
            tubo(p, [(x, .12, 0), (x + l * .4 * math.cos(a), .26, l * .4 * math.sin(a)), (x + l * math.cos(a), .14, l * math.sin(a))], [.008, .014, .004], "liso", varia("8a6a3a", .2), 4)


TODAS = [farola, valla, valla_rota, banco, buzones, tablon, bomba, letrina, estatua, cohete, tractor, busto, fuente, mosaico, arco,
         tendedero, alfombrero, columpio, cohete_juego, pacas, lena, huerta, huerta_seca]
if __name__ == "__main__":
    pide = [a for a in sys.argv if a.startswith("solo=")]
    for f in TODAS:
        if pide and f.__name__ not in pide[0][5:].split(","):
            continue
        reiniciar(11)
        T.ECONOMIA[0] = False
        f()
        armar(f.__name__, alcance=1.0, mugre=.35, fuerza=.65, rayos=12, suelo=True)
