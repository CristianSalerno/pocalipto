# PIEZAS PEGADAS A LOS EDIFICIOS: ventanas, puertas, porches, balcones, chimeneas... (origen y medidas en obra_casa.gd)
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from taller_casas import *


def _bastidor(p, mat="pintura", t=BLANCO, travesano=.92, centro=True):
    """Marco y hojas dentro del hueco de 1 x 1,35 (pared de -0,12 a +0,12)."""
    for x in (-.47, .47):
        caja(p, (x, .675, 0), (.06, 1.35, .2), mat, t, .006, 2)
    caja(p, (0, 1.32, 0), (.88, .06, .2), mat, t, .006, 2)
    caja(p, (0, .03, 0), (.88, .06, .2), mat, t, .006, 2)
    if centro:
        caja(p, (0, .675, .0), (.055, 1.24, .07), mat, t, .008, 2)
    caja(p, (0, travesano, .0), (.88, .045, .06), mat, t, .008, 2)
    caja(p, (0, .045, -.17), (1.06, .035, .16), mat, t, .01, 2)      # repisa de dentro


def ventana_simple():
    p = pieza("ventana_simple")
    _bastidor(p)
    for x in (-.55, .55):
        caja(p, (x, .67, .135), (.11, 1.5, .03), "pintura", BLANCO, .006, 2)
    caja(p, (0, 1.41, .14), (1.3, .13, .035), "pintura", BLANCO, .006, 2)
    caja(p, (0, 1.485, .16), (1.36, .03, .09), "pintura", BLANCO, .006, 2)
    caja(p, (0, -.03, .17), (1.3, .05, .12), "pintura", BLANCO, .01, 2)
    caja(p, (0, -.1, .135), (1.2, .09, .025), "pintura", BLANCO, .006, 2)


def ventana_tallada():
    p = pieza("ventana_tallada")
    _bastidor(p)
    t2 = "f4efe0"
    for s in (-1, 1):
        x = s * .57
        caja(p, (x, .66, .14), (.14, 1.44, .035), "pintura", BLANCO, .006, 2)
        for y in (.12, .4, .68, .96, 1.22):      # rombos y botones tallados
            with mover(x, y, .157):
                extruir(p, [(0, .085), (.045, 0), (0, -.085), (-.045, 0)], 0, .018, "pintura", t2, .006)
        for y in (.26, .54, .82, 1.09):
            disco(p, (x, y, .165), "z", .02, .02, "pintura", t2, 8)
        with mover(x, 0, .125):                  # orejas de abajo
            extruir(p, [(-.075, -.05), (.075, -.05), (.06, -.2), (.03, -.24), (0, -.34), (-.03, -.24), (-.06, -.2)], 0, .03, "pintura", BLANCO, .005)
    # copete: volutas y sol naciente
    con = [(-.72, 1.38), (.72, 1.38), (.72, 1.46)]
    con += [(.66, 1.5), (.6, 1.58), (.5, 1.6), (.42, 1.56), (.36, 1.62)] + arco_pts(0, 1.6, .27, 10, 170, 10) + [(-.36, 1.62), (-.42, 1.56), (-.5, 1.6), (-.6, 1.58), (-.66, 1.5), (-.72, 1.46)]
    with mover(0, 0, .12):
        extruir(p, con, 0, .035, "pintura", BLANCO, .006)
    caja(p, (0, 1.405, .18), (1.5, .045, .13), "pintura", BLANCO, .008, 2)
    with mover(0, 1.5, .155):
        extruir(p, arco_pts(0, 0, .1, 0, 180, 10), 0, .025, "pintura", t2, .006)
        for i in range(7):
            a = math.radians(i * 180 / 6)
            q = Vector((math.cos(a), math.sin(a)))
            n = Vector((-q.y, q.x)) * .016
            extruir(p, [tuple(q * .125 - n), tuple(q * .235 - n * 1.3), tuple(q * .25), tuple(q * .235 + n * 1.3), tuple(q * .125 + n)], 0, .02, "pintura", t2, .004)
    for s in (-1, 1):
        disco(p, (s * .5, 1.51, .165), "z", .045, .025, "pintura", t2, 10)
        with mover(s * .72, 1.72 - .12, .12):
            extruir(p, [(-.03, -.2), (.03, -.2), (.03, -.02), (0, .06), (-.03, -.02)], 0, .04, "pintura", BLANCO, .005)
    # delantal de ondas
    caja(p, (0, -.035, .175), (1.36, .05, .13), "pintura", BLANCO, .01, 2)
    con = [(.5, -.06), (-.5, -.06)]
    for i in range(5):
        con += arco_pts(-.4 + i * .2, -.13, .098, 180, 360, 5)
    with mover(0, 0, .12):
        extruir(p, con, 0, .028, "pintura", BLANCO, 0)
    for i in range(5):
        disco(p, (-.4 + i * .2, -.14, .153), "z", .03, .02, "pintura", t2, 8)


def ventana_moldura():
    p = pieza("ventana_moldura")
    _bastidor(p)
    for x in (-.58, .58):
        caja(p, (x, .67, .14), (.16, 1.44, .05), "yeso", CREMA, .012, 2)
        caja(p, (x, 1.3, .17), (.19, .14, .06), "yeso", CREMA, .012, 2)
    caja(p, (0, 1.44, .15), (1.36, .14, .07), "yeso", CREMA, .012, 2)
    caja(p, (0, 1.53, .19), (1.48, .05, .16), "yeso", CREMA, .015, 2)
    with mover(0, 1.4, .17):
        extruir(p, [(-.06, -.07), (.06, -.07), (.1, .13), (-.1, .13)], 0, .06, "yeso", CREMA, .01)
    caja(p, (0, -.05, .2), (1.46, .08, .2), "yeso", CREMA, .015, 2)
    for x in (-.55, .55):
        caja(p, (x, -.15, .16), (.12, .13, .09), "yeso", CREMA, .015, 2)


def ventana_panel():
    p = pieza("ventana_panel")
    _bastidor(p, travesano=1.0)
    # fortochka (ventanita) con su tirador, alféizar de chapa y un marco fino
    for x in (.05, .43):
        caja(p, (x, 1.15, .035), (.035, .28, .04), "pintura", BLANCO, .005, 2)
    for y in (1.02, 1.28):
        caja(p, (.24, y, .035), (.41, .035, .04), "pintura", BLANCO, .005, 2)
    caja(p, (.08, .7, -.06), (.02, .12, .03), "metal", GRIS, .004)
    with mover(0, -.01, .2, rx=14):
        caja(p, (0, 0, 0), (1.12, .015, .2), "metal", "9aa0a0", .003, 2)
        caja(p, (0, -.03, .1), (1.12, .06, .008), "metal", "9aa0a0", .002, 2)
    for x in (-.53, .53):
        caja(p, (x, .68, .125), (.05, 1.42, .02), "hormigon", HORMIGON, .004, 2)
    caja(p, (0, 1.39, .125), (1.1, .05, .02), "hormigon", HORMIGON, .004, 2)


def _tirador(p, x, y, z, mat="metal", t="c9b27a"):
    for s in (-1, 1):
        caja(p, (x, y + .02, s * z), (.045, .17, .008), mat, t, .003)
        tubo(p, codo([(x, y + .05, s * z), (x, y + .05, s * (z + .05)), (x + .12, y + .045, s * (z + .05))], .02, 3), .009, mat, t, 6)
        disco(p, (x, y - .03, s * (z + .004)), "z", .01, .012, mat, "4a4238", 6)


def puerta_madera():
    p = pieza("puerta_madera")
    for i in range(6):          # tablas a lo largo
        caja(p, (-.4 + i * .16, 1.19, 0), (.154, 2.36, .045), "pintura", varia(BLANCO, .1), .006, 1.2)
    for s in (-1, 1):
        for y in (.3, 1.12, 2.05):
            caja(p, (0, y, s * .032), (.9, .13, .025), "pintura", varia(BLANCO, .08), .006, 1.2)
        with mover(0, .71, s * .032, rz=39.5):
            caja(p, (0, 0, 0), (1.05, .11, .022), "pintura", varia(BLANCO, .08), .006, 1.2)
        with mover(0, 1.585, s * .032):    # rombo tallado
            extruir(p, [(0, .3), (.22, 0), (0, -.3), (-.22, 0)], -.012, .012, "pintura", "efe6d0", .006)
            extruir(p, [(0, .16), (.11, 0), (0, -.16), (-.11, 0)], -.022, .022, "pintura", BLANCO, .006)
    for y in (.32, 2.03):
        caja(p, (-.27, y, .05), (.42, .045, .008), "oxido", OXIDO, .003)
        tubo(p, [(-.49, y - .05, .045), (-.49, y + .05, .045)], .014, "oxido", OXIDO, 6)
    _tirador(p, .4, 1.05, .05, "metal", GRIS)


def puerta_dermatina():
    """La puerta acolchada de toda la vida: hule con tachuelas y alambre en rombos."""
    p = pieza("puerta_dermatina")
    caja(p, (0, 1.2, 0), (.96, 2.38, .04), "madera", MADERA2, .006, 1.2)
    t = lin("6a3324")
    nx, ny = 12, 30
    for s in (-1, 1):
        g = []
        for j in range(ny + 1):
            f = []
            for i in range(nx + 1):
                x, y = -.45 + .9 * i / nx, .04 + 2.32 * j / ny
                u, v = (x / .3 + y / .387), (x / .3 - y / .387)
                a = abs(math.sin(math.pi * u)) * abs(math.sin(math.pi * v))
                b = min(1, min(.45 - abs(x), y - .04, 2.36 - y) / .05)
                f.append(p.vert((x, y, s * (.024 + (.012 + .03 * a ** .5) * b))))
            g.append(f)
        for j in range(ny):
            for i in range(nx):
                q = [g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]]
                p.cara(q if s > 0 else q[::-1], "liso", [(0, 0)] * 4, tuple(c * rng.uniform(.93, 1.07) for c in t))
        for i in range(-4, 5):
            for j in range(0, 13):
                x, y = i * .15, .04 + .0 + j * .1935
                if (i + j) % 2 == 0 and abs(x) < .44 and .08 < y < 2.34:
                    disco(p, (x, y, s * .037), "z", .011, .012, "metal", "d8b868", 6)
    _tirador(p, .4, 1.05, .06)
    for (x, y, ang) in ((-.02, 1.72, 0),):
        disco(p, (x, y, .06), "z", .022, .03, "metal", "c9b27a", 10)
    texto(p, "13", (0, 1.9, .062), .1, .014, "metal", "d8b868")


def puerta_portal():
    p = pieza("puerta_portal")
    caja(p, (0, 1.2, 0), (.98, 2.39, .05), "pintura", BLANCO, .006, .8)
    for s in (-1, 1):
        for i in range(9):
            caja(p, (-.32 + i * .08, .62, s * .03), (.066, .9, .014), "pintura", varia(BLANCO, .1), .004, 1)
        caja(p, (0, .1, s * .029), (.9, .17, .01), "metal", GRIS, .003, 1)
        for (x, w) in ((-.2, .3), (.2, .3)):
            caja(p, (x, 1.75, s * .027), (w + .06, .82, .012), "pintura", varia(BLANCO, .06), .004, 1)
            caja(p, (x, 1.75, s * .031), (w, .74, .01), "liso", "20262a", .002, 1)
        tubo(p, codo([(.42, .85, s * .02), (.42, .85, s * .085), (.42, 1.4, s * .085), (.42, 1.4, s * .02)], .04, 3), .014, "metal", GRIS, 8)
    with mover(.05, 1.78, .04, rz=-8):      # avisos pegados
        caja(p, (0, 0, 0), (.17, .24, .003), "liso", "d8cfb6", 0)
        for k in range(5):
            caja(p, (-.01, .07 - k * .035, .002), (.12 - .02 * (k % 2), .008, .002), "liso", "4a4640", 0)
    with mover(-.25, 1.55, .04, rz=5):
        caja(p, (0, 0, 0), (.13, .17, .003), "liso", "c9a03a", 0)
        for k in range(3):
            caja(p, (0, .04 - k * .035, .002), (.09, .01, .002), "liso", "7a1c14", 0)


def puerta_interior():
    p = pieza("puerta_interior")
    for x in (-.41, .41):
        caja(p, (x, 1.2, 0), (.15, 2.38, .042), "pintura", BLANCO, .005, 1.2)
    for (y, h) in ((.12, .24), (.95, .14), (2.3, .16)):
        caja(p, (0, y, 0), (.67, h, .042), "pintura", BLANCO, .005, 1)
    caja(p, (0, .56, 0), (.67, .64, .014), "pintura", "ece4d0", 0, 1)
    for s in (-1, 1):
        caja(p, (0, .56, s * .012), (.5, .47, .014), "pintura", BLANCO, .01, 1)
    for x in (-.17, .17):
        caja(p, (x * 0, 1.62, 0), (.04, 1.2, .034), "pintura", BLANCO, .004, 1) if x > 0 else None
        caja(p, (x, 1.62, 0), (.3, 1.2, .008), "liso", "8fa09a", 0, 1)     # cristal con dibujo
    caja(p, (0, 1.6, 0), (.67, .04, .034), "pintura", BLANCO, .004, 1)
    _tirador(p, .41, 1.03, .022)


def _tejadillo(p, ancho, fondo, cumbre, alero, tinte="b9b4a8", mat="pizarra", z0=0.):
    """Dos aguas mirando a la calle, con frontón de tablas."""
    m = ancho / 2
    ang = math.degrees(math.atan2(cumbre - alero, m))
    largo = math.hypot(m, cumbre - alero) + .06
    for s in (-1, 1):
        with mover(s * m / 2, (cumbre + alero) / 2, z0 + fondo / 2, rz=-s * ang):
            caja(p, (0, .03, 0), (largo, .04, fondo + .1), mat, tinte, .006, .7, "x")
            caja(p, (0, -.01, fondo / 2 + .055), (largo, .13, .03), "pintura", BLANCO, .005, 1)


def porche():
    p = pieza("porche")
    # tarima, dos escalones bajos, postes torneados, barandilla y frontón con sol
    for i in range(6):
        caja(p, (0, .035, .13 + i * .205), (1.8, .05, .195), "madera", varia(MADERA, .15), .008, 1)
    caja(p, (0, .018, 1.42), (1.1, .035, .24), "madera", MADERA2, .008, 1)
    for x in (-.84, .84):
        caja(p, (x, .55, 1.18), (.11, 1.1, .11), "pintura", BLANCO, .012, 1)
        rev(p, (x, 1.1, 1.18), "y", [(.05, 0), (.07, .05), (.045, .12), (.06, .5), (.05, .95), (.075, 1.02), (.05, 1.08), (.05, 1.12)], "pintura", BLANCO, 10)
        caja(p, (x, 2.38, 1.18), (.12, .32, .12), "pintura", BLANCO, .012, 1)
        with mover(x * .8, 2.3, 1.18, rz=45 * (1 if x > 0 else -1)):
            caja(p, (0, 0, 0), (.05, .4, .06), "pintura", BLANCO, .008, 1)
        caja(p, (x, .92, .6), (.07, .06, 1.1), "pintura", BLANCO, .01, 1)
        for k in range(6):
            caja(p, (x, .48, .1 + k * .18), (.03, .84, .09), "pintura", varia(BLANCO, .06), .006, 1)
        caja(p, (x, 2.52, .6), (.1, .1, 1.24), "pintura", BLANCO, .01, 1)
    caja(p, (0, 2.52, 1.18), (1.9, .12, .1), "pintura", BLANCO, .01, 1)
    _tejadillo(p, 2.3, 1.45, 3.14, 2.55)
    with mover(0, 0, 1.2):
        extruir(p, [(-.98, 2.58), (.98, 2.58), (0, 3.08)], -.02, .02, "tabla", BLANCO, 0)
        with mover(0, 2.64, .02):
            extruir(p, arco_pts(0, 0, .11, 0, 180, 8), 0, .03, "pintura", "f0c860", .006)
            for i in range(1, 8):
                a = math.radians(i * 180 / 8)
                q, w = Vector((math.cos(a), math.sin(a))), .2 + .12 * math.sin(a)
                n = Vector((-q.y, q.x)) * .014
                extruir(p, [tuple(q * .14 - n), tuple(q * w), tuple(q * .14 + n)], 0, .02, "pintura", BLANCO, 0)
    con = [(.92, 2.47), (-.92, 2.47)]
    for i in range(9):
        con += arco_pts(-.818 + i * .2045, 2.42, .1, 180, 360, 4)
    with mover(0, 0, 1.235):
        extruir(p, con, -.012, .012, "pintura", BLANCO, 0)
    # farolito y felpudo
    tubo(p, [(0, 2.46, .7), (0, 2.3, .7)], .008, "metal", NEGRO, 5)
    rev(p, (0, 2.16, .7), "y", [(0, .16), (.12, .1), (.13, .08), (.03, .1)], "pintura", "5f7a63", 12)
    bola(p, (0, 2.2, .7), .045, "lampara", "ffe8b0", 8, 6)
    caja(p, (0, .068, .35), (.62, .014, .36), "liso", "4a4034", .004, .4)


def portal():
    p = pieza("portal")
    # losa y escalón, marquesina de hormigón con tablero para el letrero, tubos y banco lateral
    caja(p, (0, .03, .7), (2.9, .06, 1.4), "hormigon", HORMIGON, .012, .7)
    caja(p, (0, .018, 1.53), (2.2, .035, .26), "hormigon", HORMIGON, .01, .7)
    caja(p, (0, 2.62, .66), (3.0, .16, 1.32), "hormigon", HORMIGON, .015, .6)
    caja(p, (0, 2.715, .64), (3.04, .03, 1.38), "oxido", OXIDO, .004, .7)
    caja(p, (0, 3.04, 1.24), (3.0, .74, .07), "pintura", CREMA, .01, .5)
    for y in (2.68, 3.4):
        caja(p, (0, y, 1.255), (3.06, .05, .11), "pintura_roja", BLANCO, .008, .7)
    for x in (-1.5, 1.5):
        caja(p, (x, 3.04, 1.255), (.06, .74, .11), "pintura_roja", BLANCO, .008, .7)
        tubo(p, [(x * .9, 3.3, 1.2), (x * .9, 2.74, .35)], .02, "oxido", OXIDO, 6)
    for x in (-1.32, 1.32):
        tubo(p, [(x, .05, 1.2), (x, 2.55, 1.2)], .045, "pintura", VERDE, 10)
        rev(p, (x, .05, 1.2), "y", [(.09, 0), (.09, .03), (.045, .05)], "metal", GRIS, 10)
        tubo(p, codo([(x, .9, .08), (x, .9, 1.2)], .02), .02, "pintura", VERDE, 8)
        tubo(p, [(x, .5, .08), (x, .5, 1.2)], .014, "pintura", VERDE, 6)
    disco(p, (0, 2.5, .7), "y", .13, .06, "metal", GRIS, 14)
    bola(p, (0, 2.47, .7), .1, "lampara", "ffe8b0", 12, 6, .6)
    for y in (2.67,):       # hierros a la vista donde se rompió el hormigón
        for k in range(4):
            tubo(p, [(-1.1 + k * .1, 2.56, 1.3), (-1.1 + k * .1 + rng.uniform(-.02, .02), 2.535, 1.36 + rng.uniform(0, .05))], .006, "oxido", OXIDO, 5)


def portico():
    p = pieza("portico")
    caja(p, (0, .04, 1.1), (7.8, .08, 2.3), "hormigon", HORMIGON, .015, .8)
    caja(p, (0, .02, 2.42), (7.0, .04, .36), "hormigon", HORMIGON, .01, .8)
    for x in (-3.4, -1.5, 1.5, 3.4):
        caja(p, (x, .2, 1.65), (.72, .26, .72), "yeso", CREMA, .02, 1)
        rev(p, (x, .33, 1.65), "y", [(.34, 0), (.35, .05), (.31, .1), (.285, .16), (.29, 1.6), (.245, 4.0), (.25, 4.06), (.29, 4.1), (.33, 4.22), (.33, 4.28)], "yeso", CREMA, 20)
        for k in range(10):        # estrías
            a = 2 * math.pi * k / 10
            tubo(p, [(x + .286 * math.cos(a), .52, 1.65 + .286 * math.sin(a)), (x + .29 * math.cos(a), 1.9, 1.65 + .29 * math.sin(a)), (x + .25 * math.cos(a), 4.28, 1.65 + .25 * math.sin(a))], .022, "yeso", "d8caa6", 5, False)
        caja(p, (x, 4.69, 1.65), (.74, .16, .74), "yeso", CREMA, .02, 1)
        with mover(x, 4.5, 2.02):
            extruir(p, estrella(.13), 0, .04, "pintura_roja", BLANCO, .008)
    caja(p, (0, 5.0, 1.05), (7.9, .46, 2.0), "yeso", CREMA, .02, .8)
    caja(p, (0, 5.42, 1.0), (7.7, .82, 1.96), "revoque", "e0b45c", .02, .8)
    caja(p, (0, 5.86, 1.05), (8.2, .1, 2.24), "yeso", CREMA, .02, .8)
    for i in range(27):
        caja(p, (-3.9 + i * .3, 5.77, 2.04), (.14, .1, .1), "yeso", CREMA, .01, 1)
    with mover(0, 0, 0):
        extruir(p, [(-4.1, 5.91), (4.1, 5.91), (0, 7.35)], .1, 2.0, "revoque", "e0b45c", 0)
    for s in (-1, 1):
        ang = math.degrees(math.atan2(1.44, 4.1))
        with mover(s * 2.05, 6.68, 1.1, rz=-s * ang):
            caja(p, (0, 0, 0), (4.5, .13, 2.24), "yeso", CREMA, .02, .8)
    # escudo inventado: libro, trigo y una cuchara
    with mover(0, 6.42, 2.0):
        disco(p, (0, 0, .02), "z", .44, .06, "yeso", "f4ead0", 28)
        extruir(p, estrella(.16, cy=.17), .05, .1, "pintura_roja", BLANCO, .01)
        for s in (-1, 1):
            extruir(p, [(0, -.24), (s * .24, -.18), (s * .24, .0), (0, -.06)], .05, .085, "yeso", "c98f2b", .006)
            for k in range(7):
                a = math.radians(-65 + k * 20)
                with mover(s * .36 * math.cos(a), .36 * math.sin(a), .05, rz=s * (k * 20 - 25)):
                    bola(p, (0, 0, .01), .035, "yeso", "c98f2b", 6, 4, 1.8)
    # puertas de hierro forjado de adorno a los lados y macetones
    for x in (-2.45, 2.45):
        rev(p, (x, .08, 1.9), "y", [(.2, 0), (.24, .04), (.2, .1), (.34, .5), (.38, .54), (.38, .6), (.32, .6), (.3, .5), (0, .5)], "hormigon", HORMIGON, 14)
        mata(p, (x, .56, 1.9), .5, 16, .25)


def _balcon_base(p, w, d):
    caja(p, (0, -.09, d / 2), (w, .16, d), "hormigon", HORMIGON, .012, .7)
    for x in (-w * .35, w * .35):
        with mover(x, -.17, 0):
            with mover(ry=-90):
                extruir(p, [(0, 0), (.6, 0), (0, -.35)], -.06, .06, "hormigon", HORMIGON, .008)


def balcon_abierto():
    p = pieza("balcon_abierto")
    w, d = 2.6, .95
    _balcon_base(p, w, d)
    for x in (-w / 2 + .04, 0, w / 2 - .04):
        tubo(p, [(x, 0, d - .05), (x, 1.05, d - .05)], .02, "oxido", OXIDO, 6)
    tubo(p, codo([(-w / 2 + .04, 1.05, 0), (-w / 2 + .04, 1.05, d - .05), (w / 2 - .04, 1.05, d - .05), (w / 2 - .04, 1.05, 0)], .05), .025, "oxido", OXIDO, 8)
    for i in range(9):
        if i == 6:
            continue
        with mover(-w / 2 + .17 + i * .283, .53, d - .02, rz=rng.uniform(-1.5, 1.5)):
            caja(p, (0, 0, 0), (.27, .85, .012), "pintura", varia("8fb0b5", .15), .003, .5)
    for s in (-1, 1):
        caja(p, (s * (w / 2 - .02), .53, d / 2), (.012, .85, d - .16), "pintura", varia("8fb0b5", .15), .003, .5)
    # trastos: esquís, un barreño colgado y cuerdas con trapos
    tubo(p, [(-1.0, .02, .25), (-1.05, 1.9, .1), (-1.03, 2.0, .16)], .025, "madera", "b0683a", 6, True, (1.6, .4))
    tubo(p, [(-.9, .02, .28), (-.93, 1.9, .1), (-.91, 2.0, .16)], .025, "madera", "b0683a", 6, True, (1.6, .4))
    rev(p, (.9, .02, .4), "y", [(0, 0), (.2, 0), (.27, .28), (.29, .28), (.21, -.01)], "metal", "b8bcbc", 14)
    for k in range(3):
        tubo(p, [(-w / 2 + .05, 1.75, .35 + k * .2), (0, 1.69, .35 + k * .2), (w / 2 - .05, 1.75, .35 + k * .2)], .005, "metal", NEGRO, 4)
    for (x, t, h) in ((-.3, "c9c2ae", .6), (.25, "8a3a30", .45), (.6, "5f7a93", .7)):
        caja(p, (x, 1.7 - h / 2, .55), (.34, h, .012), "liso", t, .003, .3)
    for x in (-w / 2 + .05, w / 2 - .05):
        tubo(p, [(x, 1.05, d - .1), (x, 1.75, d - .1), (x, 1.75, 0)], .012, "oxido", OXIDO, 5)


def balcon_cerrado():
    """Balcón cerrado por el dueño con ventanas viejas, tablas y chapa: cada uno el suyo."""
    p = pieza("balcon_cerrado")
    w, d = 2.6, .95
    _balcon_base(p, w, d)
    for i in range(13):
        caja(p, (-w / 2 + .1 + i * .2, .52, d - .03), (.194, 1.04, .03), "pintura", varia("c98f5a" if i < 7 else "7f9a86", .16), .005, .6)
    for s in (-1, 1):
        for k in range(4):
            caja(p, (s * (w / 2 - .02), .52, .12 + k * .21), (.03, 1.04, .2), "pintura", varia("7f9a86", .16), .005, .6)
    for x in (-w / 2 + .03, -.42, .45, w / 2 - .03):
        caja(p, (x, 1.76, d - .04), (.06, 1.42, .06), "pintura", CREMA, .006, .7)
    for y in (1.07, 2.02, 2.46):
        caja(p, (0, y, d - .04), (w, .06, .07), "pintura", CREMA, .006, .7)
    for (x0, x1) in ((-w / 2 + .06, -.45), (-.39, .42), (.48, w / 2 - .06)):
        caja(p, ((x0 + x1) / 2, 1.76, d - .04), (x1 - x0, 1.4, .008), "liso", "28343a", 0, 1)
    for s in (-1, 1):
        caja(p, (s * (w / 2 - .03), 1.76, d / 2), (.008, 1.4, d - .1), "liso", "28343a", 0, 1)
        caja(p, (s * (w / 2 - .03), 2.46, d / 2), (.06, .06, d), "pintura", CREMA, .006, .7)
        caja(p, (s * (w / 2 - .03), 1.07, d / 2), (.06, .06, d), "pintura", CREMA, .006, .7)
    # cortinas viejas por dentro del cristal, cartones y botes en la repisa
    caja(p, (-.85, 1.8, d - .032), (.4, 1.2, .004), "liso", "a8604a", 0, .3)
    caja(p, (.02, 1.42, d - .032), (.76, .6, .004), "liso", "8a7350", 0, .3)
    caja(p, (.85, 2.2, d - .032), (.7, .45, .004), "liso", "c9c2ae", 0, .3)
    with mover(0, 2.56, d / 2, rx=7):
        caja(p, (0, 0, .03), (w + .24, .03, d + .22), "chapa_techo", "9aa4a2", .004, .6)


def balcon_madera():
    p = pieza("balcon_madera")
    w, d = 2.2, .95
    for i in range(5):
        caja(p, (0, -.03, .1 + i * .19), (w, .045, .18), "madera", varia(MADERA, .15), .008, 1)
    for x in (-.9, 0, .9):
        caja(p, (x, -.11, d / 2), (.11, .12, d), "madera", MADERA2, .01, 1)
        with mover(x, -.38, .3, rx=-48):
            caja(p, (0, 0, 0), (.08, .85, .08), "madera", MADERA2, .01, 1)
    for x in (-w / 2 + .05, w / 2 - .05):
        caja(p, (x, .55, d - .05), (.09, 1.14, .09), "pintura", BLANCO, .01, 1)
        bola(p, (x, 1.18, d - .05), .065, "pintura", BLANCO, 10, 6)
        caja(p, (x, .98, d / 2 - .05), (.06, .06, d - .1), "pintura", BLANCO, .01, 1)
        for k in range(4):
            caja(p, (x, .48, .1 + k * .2), (.025, .9, .11), "pintura", varia(BLANCO, .06), .006, 1)
    caja(p, (0, .98, d - .05), (w - .14, .06, .08), "pintura", BLANCO, .01, 1)
    caja(p, (0, .1, d - .05), (w - .14, .05, .05), "pintura", BLANCO, .01, 1)
    for i in range(11):       # balaústres planos recortados
        with mover(-w / 2 + .2 + i * .18, .13, d - .05):
            extruir(p, [(-.055, 0), (.055, 0), (.055, .22), (.022, .3), (.06, .42), (.022, .54), (.055, .62), (.055, .82), (-.055, .82), (-.055, .62), (-.022, .54), (-.06, .42), (-.022, .3), (-.055, .22)], -.012, .012, "pintura", varia(BLANCO, .06), 0)


def caseta_techo():
    p = pieza("caseta_techo")
    caja(p, (0, 1.05, 0), (2.4, 2.1, 2.0), "panel", BLANCO, .015, .7)
    with mover(0, 2.2, 0, rx=5):
        caja(p, (0, 0, 0), (2.8, .1, 2.4), "brea", GRIS, .01, 1)
    caja(p, (.4, .95, 1.01), (.8, 1.8, .05), "oxido", OXIDO, .006, .6)
    caja(p, (.72, .95, 1.045), (.03, .14, .03), "metal", NEGRO, .005)
    for (x, z) in ((-2.4, .3), (-3.2, .3), (2.6, -.4)):     # respiraderos
        caja(p, (x, .55, z), (.5, 1.1, .5), "ladrillo", BLANCO, .01, .6)
        caja(p, (x, 1.18, z), (.66, .06, .66), "hormigon", HORMIGON, .01, 1)
        for q in (-.18, .18):
            caja(p, (x + q, 1.12, z), (.05, .12, .4), "ladrillo", GRIS, .005, 1)
    # bosque de antenas
    for (x, z, h, a) in ((2.2, .8, 3.0, 20), (-1.9, -.7, 2.4, -35), (3.0, .3, 2.0, 70)):
        with mover(x, 0, z, ry=a):
            _antena(p, h)


def _antena(p, h):
    tubo(p, [(0, 0, 0), (.02, h * .5, 0), (0, h, .02)], .018, "oxido", OXIDO, 6)
    for (y, n, largo) in ((h - .08, 6, .5), (h - .55, 4, .8)):
        tubo(p, [(-largo * .7, y, 0), (largo * .7, y, 0)], .01, "metal", GRIS, 5)
        for k in range(n):
            x = -largo * .65 + largo * 1.3 * k / (n - 1)
            q = .26 - .1 * k / n
            tubo(p, [(x, y + rng.uniform(-.03, .03), -q), (x, y, q)], .005, "metal", GRIS, 4)
    for a in (0, 120, 240):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        tubo(p, [(0, h * .62, 0), (c * h * .32, .02, s * h * .32)], .003, "metal", NEGRO, 3, False)


def antena():
    p = pieza("antena")
    _antena(p, 2.4)


def chimenea():
    p = pieza("chimenea")
    caja(p, (0, .8, 0), (.56, 2.4, .56), "ladrillo", "e8cdb8", .012, .6)
    caja(p, (0, 1.9, 0), (.68, .12, .68), "ladrillo", "e0c0a8", .012, 1)
    caja(p, (0, 2.03, 0), (.78, .12, .78), "ladrillo", "d8b8a0", .012, 1)
    caja(p, (0, 2.11, 0), (.7, .05, .7), "hormigon", HORMIGON, .01, 1)
    caja(p, (0, 2.14, 0), (.34, .03, .34), "liso", "14110f", 0)
    for x in (-.24, .24):
        for z in (-.24, .24):
            tubo(p, [(x, 2.1, z), (x, 2.42, z)], .012, "oxido", OXIDO, 5)
    for s in (-1, 1):
        with mover(s * .19, 2.5, 0, rz=-s * 28):
            caja(p, (0, 0, 0), (.46, .015, .8), "oxido", OXIDO, .002, 1)


def adorno_fronton():
    """Gallito de madera en la punta del tejado y faldón calado."""
    p = pieza("adorno_fronton")
    con = [(0, -.05), (.1, -.12), (.13, -.3), (.07, -.42), (.09, -.55), (0, -.78), (-.09, -.55), (-.07, -.42), (-.13, -.3), (-.1, -.12)]
    extruir(p, con, 0, .03, "pintura", BLANCO, .006)
    disco(p, (0, -.27, .035), "z", .06, .03, "pintura", "f0c860", 12)
    extruir(p, [(-.04, -.02), (.05, -.02), (.05, .16), (.16, .24), (.26, .42), (.14, .36), (.06, .34), (.02, .42), (.03, .52), (-.02, .56), (-.05, .62), (-.09, .57), (-.13, .6), (-.13, .54), (-.2, .5), (-.13, .47), (-.13, .34), (-.08, .22), (-.04, .14)],
            0, .03, "pintura", "e8d9b0", .005)


def hoja_porton():
    """Hoja de portón de garaje (chapa): 1 m de ancho, 2,4 de alto; bisagra en x=0."""
    p = pieza("hoja_porton")
    with mover(.5, 0, 0):
        caja(p, (0, 1.2, 0), (.98, 2.34, .02), "chapa_techo", BLANCO, .004, .6)
        for x in (-.46, .46):
            caja(p, (x, 1.2, .025), (.05, 2.34, .04), "oxido", OXIDO, .004, .8)
        for y in (.06, 1.2, 2.33):
            caja(p, (0, y, .025), (.94, .05, .04), "oxido", OXIDO, .004, .8)
        with mover(0, .63, .025, rz=49):
            caja(p, (0, 0, 0), (1.4, .04, .03), "oxido", OXIDO, .003, .8)
        caja(p, (.36, 1.15, -.03), (.12, .16, .03), "metal", GRIS, .005)


def hoja_granero():
    """Hoja de granero de tablas con Z: 1 m de ancho, 2,5 de alto; bisagra en x=0."""
    p = pieza("hoja_granero")
    for i in range(6):
        caja(p, (.085 + i * .166, 1.24 + rng.uniform(-.02, .02), 0), (.158, 2.46, .035), "madera", varia("a07a5a", .18), .006, .8)
    for y in (.3, 2.15):
        caja(p, (.5, y, .035), (.98, .16, .035), "madera", varia(MADERA2, .1), .006, .8)
    with mover(.5, 1.22, .035, rz=62):
        caja(p, (0, 0, 0), (1.95, .14, .03), "madera", varia(MADERA2, .1), .006, .8)
    for y in (.3, 2.15):
        caja(p, (.25, y, .06), (.5, .05, .01), "oxido", OXIDO, .003)


TODAS = [ventana_simple, ventana_tallada, ventana_moldura, ventana_panel, puerta_madera, puerta_dermatina, puerta_portal, puerta_interior,
         porche, portal, portico, balcon_abierto, balcon_cerrado, balcon_madera, caseta_techo, antena, chimenea, adorno_fronton, hoja_porton, hoja_granero]
SUELO = {porche, portal, portico, hoja_porton, hoja_granero}
if __name__ == "__main__":
    pide = [a for a in sys.argv if a.startswith("solo=")]
    for f in TODAS:
        if pide and f.__name__ not in pide[0][5:].split(","):
            continue
        reiniciar(7)
        T.ECONOMIA[0] = f in (ventana_simple, ventana_tallada, ventana_moldura, ventana_panel)
        f()
        armar(f.__name__, alcance=.8, mugre=.4 if f in SUELO else 0, fuerza=.6, rayos=14, suelo=f in SUELO)
