# MÁS COSAS DEL PUERTO: monumento, caseta del práctico, farola, bidones, palés y carretilla. Metros, Y arriba.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from taller_mar import *


def monumento(p):
    """Pedestal con dos manos de bronce que levantan una espina de pescado gigante."""
    for (l, h, y) in ((5.2, .3, .15), (4.3, .3, .45), (3.4, .3, .75)):
        caja(p, (0, y, 0), (l, h, l), "hormigon", varia(HORMIGON, .05), .04, 1.0)
    rev(p, (0, 0, 0), "y", [(1.25, .9), (1.25, 1.1), (1.05, 1.2), (.92, 3.0), (1.1, 3.1), (1.1, 3.3), (0, 3.3)], "hormigon", "a8a294", 8)
    for k in range(4):
        with mover(0, 2.05, 0, ry=45 + k * 90):
            extruir(p, estrella(.34), .86, .96, "pintura_roja", "ffffff", .01)
    # Las manos: puño, muñeca y dedos cerrados sobre la espina
    for s in (-1, 1):
        with mover(s * .62, 3.25, 0, rz=s * -9):
            rev(p, (0, 0, 0), "y", [(.36, 0), (.33, .5), (.24, 1.05), (.2, 1.4), (.25, 1.6)], "bronce", BRONCE, 12)
            rev(p, (0, 0, 0), "y", [(.38, -.02), (.4, .12), (.36, .3)], "bronce", "857448", 12)
            caja(p, (0, 1.85, 0), (.5, .56, .36), "bronce", BRONCE, .12, 1.0)
            for d in range(4):
                x = -.19 + d * .127
                tubo(p, [(x, 1.95, .14), (x, 2.2, .24), (x, 2.36, .1), (x, 2.32, -.12), (x, 2.12, -.2)], [.07, .075, .072, .066, .055], "bronce", varia(BRONCE, .06), 8)
            tubo(p, [(-s * .22, 1.7, .1), (-s * .36, 1.95, .16), (-s * .32, 2.2, .2)], [.09, .085, .06], "bronce", BRONCE, 8)
    # El pescado: solo queda la raspa
    with mover(0, 5.62, 0, rz=6):
        L = 2.5
        tubo(p, [(-L + .5, .12, 0), (-1.0, .02, 0), (0, 0, 0), (1.2, .06, 0), (L - .1, .3, 0)], [.1, .11, .1, .08, .05], "bronce", "a8956a", 8)
        for i in range(11):
            x = -1.65 + i * .34
            h = .78 * math.sin(math.pi * min(1, (i + 2.2) / 12.5)) + .1
            for s in (-1, 1):
                tubo(p, [(x, .02, 0), (x + .1, s * h * .6, .05 * s), (x + .3, s * h, 0)], [.045, .038, .014], "bronce", varia("a8956a", .08), 6)
        con = [(-L - .55, -.05), (-L - .25, .34), (-L + .3, .62), (-L + .72, .55), (-L + .8, .1), (-L + .72, -.4), (-L + .2, -.5), (-L - .2, -.3), (-L + .06, -.12)]
        extruir(p, con, -.17, .17, "bronce", BRONCE, .07)
        for s in (-1, 1):
            rev(p, (-L + .16, .2, s * .17), "z", [(0, -.04), (.13, -.04), (.13, .04), (.08, .05), (.07, 0), (0, 0)], "bronce", "5a4c2c", 12)
        for s in (-1, 1):
            extruir(p, [(L - .25, .26), (L + .15, .3 + s * .12), (L + .62, .3 + s * .85), (L + .3, .32 + s * .2)][::s], -.05, .05, "bronce", BRONCE, .015)
    for (s, ry) in ((1, 0), (-1, 180)):
        with mover(0, 1.42, 0, ry=ry):
            caja(p, (0, .02, 1.12), (1.7, .7, .06), "bronce", "7a6a40", .015)
            letras(p, "TO THE UNKNOWN FISHERMAN", (0, .2, 1.16), .13, "liso", "e0cf9a", ancho=1.5)
            letras(p, "HE IS STILL IN THE QUEUE", (0, -.02, 1.16), .11, "liso", "e0cf9a", ancho=1.35)
            letras(p, "НЕИЗВЕСТНОМУ РЫБАКУ", (0, -.2, 1.16), .08, "liso", "c8b780", ancho=1.2)


def caseta(p):
    """Caseta del práctico: 3 x 2.6 m, techo de chapa, ventanas rotas y reloj parado."""
    caja(p, (0, .08, 0), (3.3, .16, 2.9), "hormigon", HORMIGON, .03)
    for i in range(12):
        x = -1.38 + i * .25
        for z in (-1.3, 1.3):
            for (y, h) in ((.62, .92), (2.35, .5)):
                caja(p, (x, y, z), (.24, h, .06), "madera", varia(CELESTE, .12), .006, 1.0)
    for i in range(10):
        z = -1.16 + i * .258
        for x in (-1.5, 1.5):
            abre = x > 0 and 3 <= i <= 6
            if abre:
                caja(p, (x, 2.4, z), (.06, .4, .25), "madera", varia(CELESTE, .12), .006, 1.0)
            else:
                caja(p, (x, 1.38, z), (.06, 2.44, .25), "madera", varia(CELESTE, .12), .006, 1.0)
    for x in (-1.5, 1.5):
        for z in (-1.3, 1.3):
            caja(p, (x, 1.4, z), (.13, 2.5, .13), "madera", CREMA, .01)
    for z in (-1.3, 1.3):
        for y in (1.1, 2.1):
            caja(p, (0, y, z), (3.0, .09, .1), "madera", CREMA, .01)
        for x in (-.75, 0, .75):
            caja(p, (x, 1.6, z), (.07, 1.0, .07), "madera", CREMA, .008)
        for x in (-1.1, .38):
            extruir(p, [(x - .33, 1.14), (x + .33, 1.14), (x + .33, 1.5), (x + .1, 1.38), (x - .05, 1.75), (x - .33, 1.55)], z - .01, z + .01, "vidrio", "9fb4b6", 0)
    with mover(1.52, 0, -.38, ry=62):        # puerta abierta
        caja(p, (0, 1.17, .48), (.05, 2.0, .92), "madera", "a8483a", .01)
        bola(p, (.06, 1.1, .85), .035, "bronce", BRONCE)
    caja(p, (0, .17, 0), (2.9, .04, 2.5), "madera", "7c6c56", .004)
    caja(p, (-.9, .85, 0), (.7, .06, 1.7), "madera", "8a6a48", .01)          # mesa
    for z in (-.75, .75):
        caja(p, (-.9, .5, z), (.6, .68, .06), "madera", "7a5a3c", .01)
    with mover(-.9, .9, .3, ry=20):
        caja(p, (0, .14, 0), (.36, .28, .5), "metal", "5f7a63", .03)         # radio
        rev(p, (.19, .16, .1), "x", [(0, 0), (.08, 0), (.08, .02), (0, .02)], "liso", CREMA, 12)
    for s in (-1, 1):                                                      # techo a dos aguas
        with mover(0, 2.86, s * .82, rx=s * 20):
            caja(p, (0, 0, 0), (3.7, .05, 1.85), "chapa_techo", varia("a86a50"), .01)
    for x in (-1.47, 1.47):
        extruir_x(p, x, [(-1.3, 2.56), (1.3, 2.56), (0, 3.06)], "madera", CELESTE)
    with mover(0, 2.72, 1.52, rx=-6):
        caja(p, (0, 0, 0), (2.7, .5, .05), "pintura", ROJO, .01)
        letras(p, "HARBOUR MASTER", (0, .09, .03), .22, "pintura", CREMA, ancho=2.4)
        letras(p, "BACK IN 5 YEARS", (0, -.14, .03), .13, "pintura", CREMA, ancho=1.6)
    tubo(p, [(-1.3, 2.7, -1.0), (-1.3, 4.6, -1.0)], .035, "oxido", OXIDO, 7)
    extruir(p, [(-1.3, 4.5), (-.4, 4.42), (-.55, 4.2), (-.42, 3.95), (-1.3, 4.0)], -1.01, -.99, "pintura", ROJO, 0)


def extruir_x(p, x, con, mat, tin):
    with mover(x, 0, 0, ry=-90):
        extruir(p, con, -.03, .03, mat, tin, .004)


def farola(p):
    """Farola doble de muelle, 6 m. Las bombillas miran a +X y -X."""
    rev(p, (0, 0, 0), "y", [(.32, 0), (.32, .5), (.24, .62), (0, .62)], "hormigon", HORMIGON, 8)
    tubo(p, [(0, .5, 0), (0, 5.7, 0)], [.1, .065], "oxido", OXIDO, 8)
    rev(p, (0, 1.5, 0), "y", [(.1, 0), (.12, .05), (.1, .5)], "pintura", ROJO, 8)
    for s in (-1, 1):
        tubo(p, codo([(0, 5.2, 0), (0, 5.95, 0), (s * 1.1, 5.95, 0), (s * 1.1, 5.7, 0)], .3, 4), .035, "oxido", OXIDO, 6)
        rev(p, (s * 1.1, 5.45, 0), "y", [(.34, 0), (.3, .1), (.1, .26), (0, .28)], "oxido", "5f7a63", 12)
        rev(p, (s * 1.1, 5.36, 0), "y", [(0, 0), (.11, .04), (.12, .14), (0, .2)], "lampara", "ffd9a0", 10)


def bidones(p):
    for (x, z, tin, echado) in ((0, 0, "a8483a", 0), (.68, .12, "5f7a63", 0), (.3, .66, "8a6a3c", 0), (-.75, .5, "4f6d78", 1)):
        with mover(x, .3 if echado else 0, z, rx=90 if echado else 0, ry=rng.uniform(0, 90)):
            rev(p, (0, -.44 if echado else 0, 0), "y", [(0, .02), (.28, .02), (.3, 0), (.3, .29), (.315, .3), (.3, .31), (.3, .58), (.315, .59), (.3, .6), (.3, .88), (.28, .86), (0, .86)], "oxido", tin, 16)
    rev(p, (-.75, .005, .5), "y", [(0, .006), (.7, .004), (.75, 0)], "liso", "1c1a18", 14)


def pales(p):
    for k in range(4):
        with mover(rng.uniform(-.05, .05), k * .15, rng.uniform(-.04, .04), ry=rng.uniform(-6, 6)):
            for z in (-.42, 0, .42):
                caja(p, (0, .05, z), (1.2, .09, .09), "madera", varia("8a7050"), .005)
            for i in range(6):
                caja(p, (-.52 + i * .208, .115, 0), (.15, .025, 1.0), "madera", varia("a58a6a"), .004)
    with mover(.25, .64, 0, ry=14):
        for i in range(3):                    # sacos
            bola(p, (-.25 + i * .3, .1, .05 * i), .2, "madera", varia("b8a888"), 10, 6)


def carretilla(p):
    """Carretilla elevadora muerta. Mira hacia +Z."""
    A = "c98f2b"
    caja(p, (0, .62, -.35), (1.1, .5, 1.5), "oxido", A, .06)
    caja(p, (0, .95, -.92), (1.06, .42, .55), "oxido", A, .1)
    for s in (-1, 1):
        for (z, r) in ((.45, .33), (-.8, .27)):
            rev(p, (s * .52, r, z), "x", [(0, -.1), (r * .55, -.1), (r, -.08), (r, .08), (r * .55, .1), (0, .1)], "brea", "2b2a28", 16)
            rev(p, (s * .6, r, z), "x", [(0, -.03), (r * .45, -.03), (r * .45, .03), (0, .03)], "oxido", OXIDO, 10)
        tubo(p, codo([(s * .48, .85, .28), (s * .44, 2.0, .1), (s * .44, 2.05, -.95), (s * .46, 1.1, -1.05)], .12, 3), .035, "oxido", "4a4640", 6)
        caja(p, (s * .27, 1.35, .72), (.09, 2.5, .13), "oxido", OXIDO, .01)    # mástil
        caja(p, (s * .25, .1, 1.35), (.12, .045, 1.1), "metal", "5a5650", .008)  # uñas
        caja(p, (s * .25, .4, .84), (.12, .62, .05), "metal", "5a5650", .008)
    for y in (.3, 1.4, 2.55):
        caja(p, (0, y, .72), (.62, .09, .1), "oxido", OXIDO, .01)
    caja(p, (0, 2.08, -.42), (.98, .05, 1.1), "oxido", A, .02)
    caja(p, (0, .92, -.32), (.5, .12, .5), "brea", "3a2a22", .04)
    caja(p, (0, 1.2, -.6), (.48, .5, .1), "brea", "3a2a22", .04)
    tubo(p, [(0, .85, .35), (0, 1.2, .18)], .025, "metal", "4a4640", 6)
    rev(p, (0, 1.21, .17), "y", [(.16, -.015), (.18, 0), (.16, .015)], "brea", "2b2a28", 14)
    letras(p, "№ 1 OF 1", (0, .95, -1.21), .14, "pintura", "2a2826", ry=180, ancho=.8)


hacer("monumento", monumento, alcance=1.2)
hacer("caseta", caseta, alcance=1.0)
hacer("farola", farola, alcance=.5)
hacer("bidones", bidones, alcance=.5)
hacer("pales", pales, alcance=.5)
hacer("carretilla", carretilla, alcance=.6)
