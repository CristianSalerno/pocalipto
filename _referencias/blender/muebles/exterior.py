# EXTERIOR: patio de monobloque, plaza, vereda y corral.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from taller_muebles import *

empezar("exterior")


@mueble("tacho")
def _():
    p = P()
    rev(p, (0, 0, 0), "y", [(0, .02), (.2, .02), (.21, 0), (.215, .02), (.25, .62), (.262, .63), (.262, .65), (.245, .65), (.21, .1), (0, .08)], "metal", "8d8a82", 18)
    for y in (.2, .42):
        rev(p, (0, y, 0), "y", [(.22 + y * .05, -.01), (.235 + y * .05, 0), (.22 + y * .05, .01)], "metal", "8d8a82", 18)
    for s in (-1, 1):
        tubo(p, codo([(s * .24, .5, -.06), (s * .3, .5, -.06), (s * .3, .5, .06), (s * .24, .5, .06)], .02, 2), .008, "metal", "6a6862", 6)
    q = parte("ta1", (0, .65, -.26))
    rev(q, (0, .65, 0), "y", [(.27, -.02), (.275, .0), (.2, .05), (.05, .075), (0, .078)], "metal", "8d8a82", 18)
    tubo(q, codo([(-.05, .72, 0), (-.05, .765, 0), (.05, .765, 0), (.05, .72, 0)], .015, 2), .008, "metal", "6a6862", 6)


@mueble("contenedor")
def _():
    p = P()   # basura de los ricos. Pero ya no hay ricos: es de todos
    c = VERDE
    for s in (-1, 1):
        with mover(s * .82, .16, 0, ry=90):
            extruir(p, [(-.42, 0), (.42, 0), (.55, .85), (.55, 1.0), (-.55, 1.0), (-.55, .85)], -.015, .015, "pintura", c, .003)
        with mover(0, .59, s * .487, rx=s * 8.7):
            caja(p, (0, 0, 0), (1.64, .88, .02), "pintura", c, .003, .4)
            for k in range(5):
                caja(p, (-.65 + k * .325, 0, s * .02), (.05, .84, .03), "pintura", tono(c, .9), .006)
        caja(p, (0, 1.09, s * .55), (1.7, .06, .05), "pintura", c, .008)
        for z in (-.33, .33):
            rueda(p, (s * .68, .08, z), .08, .05, "x", "metal", "6a6862", 12)
        tubo(p, [(s * .84, .85, 0), (s * .94, .85, 0)], .025, "metal", "6a6862", 8)
    caja(p, (0, .17, 0), (1.62, .02, .84), "pintura", c, 0)
    q = parte("ta1", (0, 1.13, -.55))
    n = 7
    for k in range(n):
        a0, a1 = math.pi * k / n, math.pi * (k + 1) / n
        z0, z1, y0, y1 = -.56 * math.cos(a0), -.56 * math.cos(a1), 1.13 + .16 * math.sin(a0), 1.13 + .16 * math.sin(a1)
        ang = math.degrees(math.atan2(y1 - y0, z1 - z0))
        with mover(0, (y0 + y1) / 2, (z0 + z1) / 2, rx=-ang):
            caja(q, (0, 0, 0), (1.68, .012, math.hypot(y1 - y0, z1 - z0) + .004), "pintura", tono(c, .92), 0, .5)
    b = parte("botin", (0, .8, 0))
    for (x, z, r, t) in ((-.45, 0, .26, "2a2a28"), (.1, .08, .28, "3a3a34"), (.5, -.05, .24, "2a2a28")):
        bola(b, (x, .84, z), r, "goma", t, 11, 7, .75)
    with mover(-.1, .98, .2, ry=20, rx=15):
        caja(b, (0, 0, 0), (.36, .2, .26), "loza", "a8855a", .004)
    with mover(0, .59, .487, rx=8.7):
        cartel(p, (.163, .2, .013), .24, .12, "et_vacio")


@mueble("cabina_telefono")
def _():
    p = P()
    c = ROJO
    w = .9
    caja(p, (0, .04, 0), (w, .08, w), "pintura", "6a6862", .008)
    for sx in (-1, 1):
        for sz in (-1, 1):
            caja(p, (sx * .42, 1.12, sz * .42), (.055, 2.08, .055), "pintura", c, .006)
    caja(p, (0, 2.24, 0), (w + .04, .2, w + .04), "pintura", c, .012); caja(p, (0, 2.37, 0), (w - .1, .07, w - .1), "pintura", c, .015)
    cartel(p, (0, 2.24, .472), .72, .16, "rotulo_telefono")
    for (a, puerta_) in ((90, 0), (-90, 0), (180, 0)):
        with mover(0, 0, 0, ry=a):
            for y in (.12, .75, 1.4, 2.08):
                caja(p, (0, y, .42), (.79, .05, .035), "pintura", c, .003)
            caja(p, (0, .43, .42), (.79, .6, .012), "pintura", c, .003)
            for y in (1.075, 1.74):
                if (a, y) != (90, 1.74):
                    caja(p, (0, y, .42), (.79, .62, .005), "vidrio", None, 0)
    # la puerta, abierta para siempre
    with mover(-.42, 0, .42, ry=-72):
        for y in (.12, .75, 1.4, 2.06):
            caja(p, (.4, y, 0), (.76, .05, .03), "pintura", c, .003)
        for x in (.02, .78):
            caja(p, (x, 1.09, 0), (.04, 2.0, .03), "pintura", c, .003)
        caja(p, (.4, 1.075, 0), (.72, .62, .004), "vidrio", None, 0); caja(p, (.4, .43, 0), (.72, .6, .01), "pintura", c, 0)
    # el aparato
    caja(p, (0, 1.42, -.36), (.3, .44, .12), "metal", "6a7072", .015)
    q = P()
    disco_impreso(parte("disco", (.02, 1.44, -.297)), (.02, 1.44, -.297), .085, "disco_telefono")
    caja(p, (.09, 1.6, -.298), (.05, .008, .004), "plastico", NEGRO, 0); caja(p, (-.06, 1.6, -.298), (.09, .045, .003), "loza", BLANCO, 0)
    tu = parte("tubo", (-.19, 1.45, -.33))
    tubo(tu, curva((-.19, 1.56, -.32), (-.22, 1.52, -.27), (-.22, 1.38, -.27), (-.19, 1.34, -.32), 6), .015, "plastico", NEGRO, 7)
    for y in (1.56, 1.34):
        bola(tu, (-.19, y, -.325), .03, "plastico", NEGRO, 9, 6)
    tubo(p, curva((-.19, 1.32, -.32), (-.2, .95, -.2), (.0, .95, -.25), (-.05, 1.2, -.34), 9), .006, "metal", "8d8a82", 5)
    caja(p, (0, 1.02, -.32), (.5, .02, .18), "metal", "8d8a82", .003); libro(p, .08, 1.03, -.32, .2, .05, .16, "8a7a4a", 4)


@mueble("maquina_soda")
def _():
    # un vaso para toda la ciudad
    p = P()
    c = "b8b4a8"
    caja(p, (0, .9, -.1), (.82, 1.7, .6), "pintura", c, .03); caja(p, (0, .03, -.1), (.74, .06, .52), "metal", "3a3834", 0)
    cartel(p, (0, 1.02, .2025), .78, 1.26, "frente_soda")
    # nicho del vaso
    caja(p, (0, .32, .205), (.4, .3, .012), "metal", "3a3834", .004)
    caja(p, (0, .19, .25), (.4, .02, .1), "metal", "c9c7be", .004)
    taza(p, 0, .2, .25, .034, .11, "c9d2d0", False, "vidrio")
    tubo(p, curva((.04, .22, .26), (.15, .16, .3), (.2, .2, .26), (.19, .35, .21), 7), .003, "metal", "8d8a82", 4)
    tubo(p, [(0, .44, .21), (0, .42, .25), (0, .37, .25)], .01, "metal", "c9c7be", 7)
    q = parte("luz", (0, 1.7, .2)); caja(q, (0, 1.69, .204), (.7, .05, .006), "luz", "ffd890", 0)


@mueble("kiosco")
def _():
    p = P()   # Союзпечать: todos los diarios, la misma noticia
    c = CELESTE
    W, D = 2.2, 1.6
    caja(p, (0, .06, 0), (W, .12, D), "pintura", "6a6862", .01)
    for s in (-1, 1):
        caja(p, (s * (W / 2 - .02), .55, 0), (.04, .9, D), "pintura", c, .004); caja(p, (s * (W / 2 - .02), 1.62, 0), (.006, 1.2, D - .1), "vidrio", None, 0)
        for z in (-D / 2 + .03, D / 2 - .03):
            caja(p, (s * (W / 2 - .03), 1.2, z), (.06, 2.2, .06), "pintura", c, .005)
        caja(p, (s * (W / 2 - .03), 1.62, 0), (.04, 1.2, .04), "pintura", c, 0)
    caja(p, (0, 1.2, -D / 2 + .02), (W - .1, 2.2, .04), "pintura", c, .004)
    caja(p, (0, .55, D / 2 - .02), (W - .1, .9, .04), "pintura", c, .004); caja(p, (0, 1.02, D / 2 + .1), (W - .2, .035, .34), "chapa", NOGAL, .005)
    for (x, w) in ((-.72, .66), (.72, .66)):
        caja(p, (x, 1.62, D / 2 - .02), (w, 1.16, .005), "vidrio", None, 0)
        for y in (1.25, 1.62, 1.98):
            cartel(p, (x - .16, y, D / 2 - .03), .2, .27, "diario"); cartel(p, (x + .12, y, D / 2 - .03), .2, .27, ("tapa_manual", "tapa_paciencia", "diario")[int(y * 10) % 3])
    for x in (-.36, .36):
        caja(p, (x, 1.62, D / 2 - .03), (.05, 1.2, .05), "pintura", c, 0)
    caja(p, (0, 1.88, D / 2 - .02), (.68, .64, .02), "pintura", c, .003); cartel(p, (0, 1.72, D / 2 - .008), .5, .165, "letrero_almuerzo")
    caja(p, (0, 2.27, 0), (W + .1, .1, D + .1), "pintura", c, .01)
    caja(p, (0, 2.53, D / 2 + .18), (W - .1, .3, .06), "pintura", ROJO, .008); cartel(p, (0, 2.53, D / 2 + .212), 1.45, .26, "rotulo_kiosco")
    with mover(0, 2.35, 0):
        caja(p, (0, 0, .05), (W + .5, .05, D + .6), "pintura", tono(c, .8), .012)
    caja(p, (0, .95, .4), (W - .2, .03, .5), "chapa", NOGAL, 0)
    b = parte("botin", (0, 1, .4))
    for k in range(4):
        papeles(b, -.7 + k * .45, .965, .4, .06 + .05 * (k % 3), "diario", 4 * k, .24, .32, 2)


def tubo_p(p, pts, r=.028, t=ROJO, rd=.05):
    tubo(p, codo(pts, rd, 3), r, "pintura", t, 9)


@mueble("columpio")
def _():
    p = P()
    for s in (-1, 1):
        for z in (-.75, .75):
            tubo_p(p, [(s * 1.35, 0, z), (s * 1.2, 2.2, 0)], .03, "4a6a8a")
        tubo_p(p, [(s * 1.27, .9, -.44), (s * 1.27, .9, .44)], .02, "4a6a8a")
    tubo_p(p, [(-1.25, 2.2, 0), (1.25, 2.2, 0)], .033, "4a6a8a")
    for (n, x) in ((1, -.55), (2, .55)):
        q = parte("ham%d" % n, (x, 2.17, 0))
        for s in (-1, 1):
            for z in (-.1, .1):
                tubo(q, [(x + s * .22, 2.17, 0), (x + s * .22, .5, z)] if n == 1 else [(x + s * .22, 2.17, 0), (x + s * .22, .5 + (.0 if s < 0 else 0), z)], .007, "metal", "6a6862", 5)
        caja(q, (x, .48, 0), (.5, .035, .26), "madera", (OCRE, ROJO)[n - 1], .008)
        tubo(q, [(x - .22, .82, .06), (x + .22, .82, .06)], .008, "metal", "6a6862", 5)


@mueble("tobogan")
def _():
    # cohete-tobogán no: es un tobogán con cabeza de cohete
    p = P()
    for x in (-.28, .28):
        tubo_p(p, [(x, 0, -1.55), (x, 1.7, -.95), (x, 2.4, -.95)], .025, ROJO)
        tubo_p(p, [(x, 0, -.35), (x, 1.7, -.4), (x, 2.4, -.4)], .025, ROJO)
        tubo_p(p, [(x, 2.0, -.95), (x, 2.0, -.4)], .018, ROJO)
    for k in range(6):
        t = (k + 1) / 7
        caja(p, (0, 1.7 * t, -1.55 + .6 * t), (.56, .03, .11), "madera", "a88a58", .005)
    caja(p, (0, 1.68, -.67), (.6, .035, .6), "madera", "a88a58", .005)
    n = 14
    pts = [(1.69 - 1.38 * (t ** 1.0), -.38 + 2.35 * t) for t in [k / n for k in range(n + 1)]]
    pts = [((y if k < n - 3 else max(.3, y)), z) for (k, (y, z)) in enumerate(pts)]
    for k in range(n):
        (y0, z0), (y1, z1) = pts[k], pts[k + 1]
        v = [p.vert(q) for q in ((-.25, y0, z0), (.25, y0, z0), (.25, y1, z1), (-.25, y1, z1))]
        p.cara(v[::-1], "metal", [(0, k * .2), (.5, k * .2), (.5, k * .2 + .2), (0, k * .2 + .2)][::-1], T._t("c9c7be"))
        w = [p.vert(q) for q in ((-.25, y0 - .01, z0), (.25, y0 - .01, z0), (.25, y1 - .01, z1), (-.25, y1 - .01, z1))]
        p.cara(w, "oxido", [(0, k * .2), (.5, k * .2), (.5, k * .2 + .2), (0, k * .2 + .2)], None)
        for s in (-1, 1):
            tubo(p, [(s * .27, y0 + .09, z0), (s * .27, y1 + .09, z1)], .02, "pintura", OCRE, 6, False)
            v = [p.vert(q) for q in ((s * .26, y0 - .02, z0), (s * .26, y1 - .02, z1), (s * .26, y1 + .1, z1), (s * .26, y0 + .1, z0))]
            p.cara(v, "pintura", [(0, 0), (.2, 0), (.2, .1), (0, .1)], T._t(OCRE)); p.cara(v[::-1], "pintura", [(0, 0), (.2, 0), (.2, .1), (0, .1)], T._t(OCRE))
    tubo_p(p, [(-.22, 0, 1.75), (-.22, .28, 1.75), (.22, .28, 1.75), (.22, 0, 1.75)], .02, ROJO)
    rev(p, (0, 2.4, -.67), "y", [(.42, 0), (.4, .05), (.3, .35), (.14, .65), (.02, .82), (0, .83)], "pintura", ROJO, 14)
    rev(p, (0, 2.4, -.67), "y", [(.41, .005), (0, .3)], "pintura", tono(ROJO, .5), 14)


@mueble("calesita")
def _():
    p = P()
    tubo(p, [(0, 0, 0), (0, .85, 0)], .05, "metal", "6a6862", 10)
    q = parte("gira", (0, .3, 0))
    disco(q, (0, .28, 0), "y", 1.0, .05, "pintura", CELESTE, 22)
    for k in range(6):
        a = math.radians(60 * k)
        with mover(0, 0, 0, ry=60 * k):
            tubo(q, codo([(.1, .8, 0), (.85, .85, 0), (.88, .3, 0)], .08, 3), .02, "pintura", (ROJO, OCRE)[k % 2], 7)
            caja(q, (.62, .44, .33), (.42, .03, .2), "madera", (OCRE, ROJO)[k % 2], .008)
    disco(q, (0, .82, 0), "y", .14, .04, "pintura", ROJO, 14)


@mueble("subibaja")
def _():
    p = P()
    for s in (-1, 1):
        tubo_p(p, [(s * .16, 0, -.2), (s * .1, .55, 0)], .022, "4a6a8a"); tubo_p(p, [(s * .16, 0, .2), (s * .1, .55, 0)], .022, "4a6a8a")
    tubo(p, [(-.16, .55, 0), (.16, .55, 0)], .022, "metal", "6a6862", 8)
    q = parte("viga", (0, .57, 0))
    with mover(0, .6, 0, rx=13):
        caja(q, (0, 0, 0), (.16, .05, 2.6), "madera", "a88a58", .008)
        for s in (-1, 1):
            caja(q, (0, .035, s * 1.15), (.26, .03, .26), "madera", ROJO, .01)
            tubo(q, codo([(-.12, .02, s * .92), (-.12, .22, s * .92), (.12, .22, s * .92), (.12, .02, s * .92)], .04, 3), .013, "pintura", OCRE, 7)


@mueble("arenero")
def _():
    p = P()
    for s in (-1, 1):
        caja(p, (0, .13, s * .95), (2.0, .26, .06), "madera", (ROJO, VERDE)[s > 0], .008); caja(p, (s * .95, .13, 0), (.06, .26, 1.84), "madera", (OCRE, CELESTE)[s > 0], .008)
    for sx in (-1, 1):
        for sz in (-1, 1):
            caja(p, (sx * .84, .27, sz * .84), (.3, .025, .3), "madera", "a88a58", .006)
    n = 9
    g = [[p.vert((-.92 + 1.84 * i / n, .12 + .05 * math.sin(i * 1.3) * math.cos(j * 1.1) + (.07 if (i, j) in ((4, 5), (5, 5), (4, 4)) else 0), -.92 + 1.84 * j / n)) for i in range(n + 1)] for j in range(n + 1)]
    for j in range(n):
        for i in range(n):
            p.cara([g[j][i], g[j + 1][i], g[j + 1][i + 1], g[j][i + 1]], "loza", [(i / 3, j / 3), (i / 3, (j + 1) / 3), ((i + 1) / 3, (j + 1) / 3), ((i + 1) / 3, j / 3)], T._t("b89a68"))
    rev(p, (.3, .15, -.2), "y", [(0, .01), (.06, .01), (.075, .13), (.08, .135), (.07, .135), (.05, .02)], "plastico", ROJO, 10)


@mueble("mesa_ajedrez")
def _():
    p = P()
    rev(p, (0, 0, 0), "y", [(.26, 0), (.24, .06), (.1, .12), (.09, .62), (.2, .72)], "loza", "a8a49a", 12)
    caja(p, (0, .75, 0), (.76, .06, .76), "loza", "b8b4a8", .012)
    with mover(0, .7815, 0, rx=-90):
        cartel(p, (0, 0, 0), .5, .5, "tablero")
    for s in (-1, 1):
        rev(p, (0, 0, s * .75), "y", [(.17, 0), (.15, .04), (.13, .4), (.19, .42), (.19, .47), (0, .475)], "loza", "a8a49a", 12)
    b = p
    for (i, j, c, h) in ((0, 0, NEGRO, .07), (3, 0, NEGRO, .09), (2, 2, NEGRO, .04), (5, 3, NEGRO, .04), (4, 7, BLANCO, .09), (6, 5, BLANCO, .04), (3, 4, BLANCO, .04), (7, 7, BLANCO, .06), (1, 5, BLANCO, .04)):
        rev(b, (-.2187 + i * .0625, .782, -.2187 + j * .0625), "y", [(0, 0), (.02, 0), (.02, .006), (.009, .014), (.007, h * .7), (.013, h * .8), (.008, h), (0, h)], "madera", c, 8)


def tendedero(ropa):
    p = P()
    for s in (-1, 1):
        tubo_p(p, [(s * 1.5, 0, 0), (s * 1.5, 1.95, 0)], .032, VERDE); tubo_p(p, [(s * 1.5, 1.92, -.4), (s * 1.5, 1.92, .4)], .024, VERDE)
    for z in (-.36, 0, .36):
        tubo(p, curva((-1.5, 1.93, z), (-.5, 1.82, z), (.5, 1.82, z), (1.5, 1.93, z), 7), .004, "tela", "c9c2a8", 4)
    if not ropa:
        return
    for (x, z, w, h, t) in ((-.95, .36, .75, .8, BLANCO), (.0, .36, .5, .6, "8fb0b5"), (.8, .36, .8, .85, "d8c8a8"), (-.6, -.36, .55, .55, ROJO), (.5, -.36, .9, .9, BLANCO)):
        n = 6
        fila = lambda y, a: [p.vert((x + w * (i / n - .5), y, z + a * math.sin(i * 2.1))) for i in range(n + 1)]
        A, C, D = fila(1.86, .005), fila(1.86 - h / 2, .03), fila(1.86 - h, .05)
        for (P0, P1, v) in ((A, C, 0), (C, D, .5)):
            for i in range(n):
                f = [P1[i], P1[i + 1], P0[i + 1], P0[i]]
                uv = [(i / n * w, v + .5), ((i + 1) / n * w, v + .5), ((i + 1) / n * w, v), (i / n * w, v)]
                p.cara(f, "tela", uv, T._t(t)); p.cara(f[::-1], "tela", uv[::-1], T._t(tono(t, .85)))
        for s in (-1, 1):
            caja(p, (x + s * w * .42, 1.87, z), (.012, .06, .02), "madera", ROBLE, 0)
    # el pantalón del vecino, que nunca lo reclamó
    for s in (-1, 1):
        tubo(p, [(s * .09, 1.84, 0), (s * .1, 1.4, .01), (s * .11, .95, .02)], [.075, .065, .06], "tela", "3f4a52", 8)


mueble("tendedero")(lambda: tendedero(True))
mueble("tendedero_vacio")(lambda: tendedero(False))


@mueble("palomar")
def _():
    p = P()   # palomas mensajeras: el correo rápido
    for sx in (-1, 1):
        for sz in (-1, 1):
            caja(p, (sx * .7, 1.0, sz * .55), (.09, 2.0, .09), "madera", "6a5a44", .008)
    caja(p, (0, 2.0, 0), (1.7, .06, 1.35), "madera", "7a6648", .006)
    for k in range(6):
        for s in (-1, 1):
            caja(p, (0, 2.12 + k * .16, s * .58), (1.6, .15, .03), "madera", tono(CELESTE, rng.uniform(.8, 1)), .004); caja(p, (s * .79, 2.12 + k * .16, 0), (.03, .15, 1.14), "madera", tono(CELESTE, rng.uniform(.8, 1)), .004)
    for j in range(2):
        for i in range(5):
            x, y = -.56 + i * .28, 2.3 + j * .38
            disco(p, (x, y, .592), "z", .07, .012, "goma", "14120f", 12, 0); caja(p, (x, y - .09, .66), (.2, .015, .13), "madera", ROBLE, .003)
    with mover(0, 3.1, 0, rx=0):
        for s in (-1, 1):
            with mover(0, .2, s * .38, rx=s * 28):
                caja(p, (0, 0, 0), (1.9, .03, .92), "metal", "7a5a48", .004, .4)
        for s in (-1, 1):
            with mover(s * .79, 0, 0, ry=90):
                extruir(p, [(-.58, -.03), (.58, -.03), (0, .34)], -.012, .012, "madera", tono(CELESTE, .9), 0)
    for s in (-1, 1):
        tubo(p, [(s * .18 - .4, 0, .95), (s * .18 - .4, 2.0, .64)], .022, "madera", "7a6648", 6)
    for k in range(6):
        t = (k + .6) / 6.4
        tubo(p, [(-.6, 2 * t, .95 - .31 * t), (-.2, 2 * t, .95 - .31 * t)], .014, "madera", "7a6648", 6)
    for (x, y, z, ry) in ((-.28, 2.225, .67, 20), (.56, 2.605, .67, -60), (.2, 3.52, 0, 100)):   # palomas
        with mover(x, y, z, ry=ry):
            rev(p, (0, .065, 0), (0, .35, 1), [(0, -.13), (.018, -.12), (.03, -.05), (.05, .0), (.04, .05), (.02, .08), (0, .09)], "loza", "8a8f98", 8)
            bola(p, (0, .125, .075), .025, "loza", "5f7a78", 7, 5); rev(p, (0, .122, .095), "z", [(.007, 0), (0, .022)], "loza", OCRE, 5)


@mueble("banco_plaza")
def _():
    p = P()
    for x in (-.65, .65):
        caja(p, (x, .2, .02), (.1, .4, .42), "loza", "a8a49a", .012); caja(p, (x, .55, -.2), (.09, .6, .08), "loza", "a8a49a", .012)
    for k in range(4):
        caja(p, (0, .42, .2 - k * .11), (1.7, .035, .095), "madera", tono(VERDE, (1, .9, 1.05, .95)[k]), .008)
    for k in range(3):
        caja(p, (0, .58 + k * .13, -.145), (1.7, .1, .03), "madera", tono(VERDE, (.95, 1.05, .9)[k]), .008)


@mueble("perekladina")
def _():
    p = P()   # barras del patio: tres alturas, una para cada etapa de la vida
    xs = [-1.5, -.4, .7, 1.8]
    hs = [2.3, 1.9, 1.4]
    for (k, x) in enumerate(xs):
        h = max(hs[max(0, k - 1)], hs[min(2, k)])
        tubo_p(p, [(x, 0, 0), (x, h, 0)], .035, "4a6a8a")
    for k in range(3):
        tubo(p, [(xs[k], hs[k] - .03, 0), (xs[k + 1], hs[k] - .03, 0)], .018, "metal", "b8b4a8", 8)


@mueble("sacudidor_alfombras")
def _():
    p = P()   # la barra para sacudir alfombras: también cancha, arco y foro político
    for s in (-1, 1):
        tubo_p(p, [(s * 1.0, 0, 0), (s * 1.0, 1.6, 0)], .035, VERDE); tubo_p(p, [(s * 1.0, 0, -.4), (s * 1.0, .7, 0)], .02, VERDE)
    tubo_p(p, [(-1.0, 1.58, 0), (1.0, 1.58, 0)], .032, VERDE); tubo_p(p, [(-1.0, 1.0, .0), (1.0, 1.0, 0)], .025, VERDE)
    for s in (-1, 1):   # alfombra doblada encima
        with mover(-.2, 1.17, s * .045, rx=s * 1.5, ry=0 if s > 0 else 180):
            cartel(p, (0, 0, .004), 1.25, .84, "alfombra_roja")
    caja(p, (-.2, 1.612, 0), (1.25, .012, .08), "tela", "7c241b", .004)


@mueble("urna")
def _():
    p = P()
    rev(p, (0, 0, 0), "y", [(.14, 0), (.15, .03), (.07, .08), (.06, .12), (.16, .24), (.19, .5), (.21, .54), (.19, .55), (.15, .3), (0, .28)], "loza", "a8a49a", 14)


@mueble("buzon_correo")
def _():
    p = P()
    caja(p, (0, .4, -.03), (.07, .8, .07), "pintura", "4a6a8a", .006)
    caja(p, (0, 1.05, 0), (.42, .5, .28), "pintura", "4a6a8a", .02)
    with mover(0, 1.3, 0, ry=90):
        extruir(p, [(-.17, 0), (.17, 0), (.15, .05), (-.15, .09)], -.225, .225, "pintura", "4a6a8a", .006)
    caja(p, (0, 1.2, .142), (.28, .03, .012), "plastico", NEGRO, 0); caja(p, (0, 1.235, .155), (.3, .03, .035), "pintura", "4a6a8a", .005)
    cartel(p, (0, 1.02, .1415), .26, .13, "et_vacio")


@mueble("bomba_agua")
def _():
    p = P()   # la columna de agua de la calle
    rev(p, (0, 0, 0), "y", [(.14, 0), (.14, .04), (.09, .07), (.085, .75), (.11, .8), (.115, .95), (.08, 1.05), (.03, 1.1), (0, 1.11)], "pintura", "4a6a8a", 14)
    tubo(p, codo([(0, .8, .06), (0, .84, .26), (0, .74, .3)], .04, 3), .028, "metal", "6a6862", 9)
    tubo(p, codo([(.08, .92, 0), (.17, .95, 0), (.2, .95, -.1), (.22, .55, -.2)], .03, 2), .014, "metal", "6a6862", 7)
    caja(p, (0, .02, .3), (.6, .04, .6), "loza", "8d8a82", .012)
    rev(p, (0, .04, .3), "y", [(0, 0), (.11, 0), (.145, .24), (.15, .245), (.14, .25), (.11, .02), (0, .02)], "metal", "9a9a94", 14)


@mueble("tanque_kvas")
def _():
    # el tanque amarillo de kvas con ruedas
    p = P()
    rev(p, (0, 1.05, 0), "x", [(0, -1.12), (.3, -1.1), (.5, -.98), (.55, -.85), (.55, .85), (.5, .98), (.3, 1.1), (0, 1.12)], "pintura", OCRE, 24)
    for x in (-.6, .6):
        rev(p, (x, 1.05, 0), "x", [(.55, -.03), (.565, -.02), (.565, .02), (.55, .03)], "pintura", tono(OCRE, .7), 24)
    caja(p, (0, .5, 0), (2.0, .1, .5), "metal", "4a4844", .008)
    for s in (-1, 1):
        rueda(p, (0, .33, s * .52), .33, .16, "z", "pintura", CREMA, 18)
        rev(p, (0, .33, s * .52), "z", [(.4, -.1), (.42, 0), (.4, .1)], "pintura", tono(OCRE, .8), 14, 190, 350)
    tubo(p, [(1.0, .5, 0), (1.75, .42, 0)], .035, "metal", "4a4844", 8); tubo(p, [(1.55, .44, 0), (1.55, 0, 0)], .025, "metal", "4a4844", 7); tubo(p, [(-.95, .46, 0), (-.95, 0, 0)], .025, "metal", "4a4844", 7)
    rev(p, (0, 1.58, 0), "y", [(.17, 0), (.17, .07), (.19, .08), (.15, .12), (0, .13)], "pintura", OCRE, 14)
    # mostradorcito del costado
    caja(p, (-.3, .9, .62), (.8, .03, .26), "metal", "b8b4a8", .004); tubo(p, codo([(-.3, 1.15, .52), (-.3, 1.15, .66), (-.3, 1.06, .67)], .02, 2), .012, "metal", LATON, 7)
    for k in range(3):
        taza(p, -.62 + k * .1, .915, .64, .04, .11, "c9d2d0", True, "vidrio")
    cartel(p, (.45, 1.05, .562), .5, .167, "letrero_agotado")


@mueble("fardo")
def _():
    p = P()
    caja(p, (0, .23, 0), (.95, .46, .5), "tela", "b8984a", .04, .2)
    for x in (-.25, .25):
        caja(p, (x, .23, 0), (.012, .472, .512), "tela", "6a5a34", .02)
    for k in range(40):
        s = rng.choice((-1, 1))
        a = rng.uniform(-.45, .45)
        with mover(a, rng.uniform(.03, .46), s * .25, ry=rng.uniform(-60, 60) + (0 if s > 0 else 180), rx=rng.uniform(-50, 40)):
            tubo(p, [(0, 0, 0), (0, 0, rng.uniform(.03, .08))], .003, "tela", "c9ac5a", 3, False)


@mueble("pesebre")
def _():
    p = P()
    for s in (-1, 1):
        for z in (-1, 1):
            caja(p, (s * .7, .35, z * .18), (.07, .7, .07), "madera", "6a5238", .008)
        for k in range(7):
            tubo(p, [(-.6 + k * .2, .42, 0), (-.6 + k * .2, .95, s * .28)], .016, "madera", "7a6040", 6)
        tubo(p, [(-.72, .95, s * .28), (.72, .95, s * .28)], .025, "madera", "6a5238", 7)
        with mover(s * .7, .42, 0, ry=90):
            extruir(p, [(-.05, 0), (.05, 0), (.29, .54), (-.29, .54)], -.02, .02, "madera", "6a5238", .003)
    caja(p, (0, .41, 0), (1.4, .04, .1), "madera", "6a5238", .005)
    b = parte("botin", (0, .8, 0))
    for k in range(5):
        bola(b, (-.5 + k * .25, .8 + rng.uniform(-.03, .05), 0), .19, "tela", "b8984a", 9, 6, .8)


@mueble("bebedero")
def _():
    p = P()
    tina_c = "8d8a82"
    for s in (-1, 1):
        caja(p, (0, .3, s * .24), (1.4, .42, .03), "metal", tina_c, .008); caja(p, (s * .69, .3, 0), (.03, .42, .46), "metal", tina_c, .006)
        caja(p, (s * .5, .05, 0), (.1, .1, .5), "madera", "6a5238", .008)
    caja(p, (0, .11, 0), (1.38, .03, .46), "metal", tina_c, 0); caja(p, (0, .4, 0), (1.36, .006, .45), "loza", "4a5a58", 0)


@mueble("cucha")
def _():
    p = P()   # casa del perro, asignada por el Comité: 0,6 m2
    c = "8a6a48"
    for s in (-1, 1):
        for k in range(4):
            caja(p, (s * .32, .1 + k * .14, 0), (.025, .135, .8), "madera", tono(c, rng.uniform(.85, 1.1)), .004)
        with mover(s * .19, .72, 0, rz=-s * 38):
            caja(p, (0, 0, 0), (.54, .03, .96), "madera", ROJO, .006)
    for z in (-.39, .39):
        with mover(0, .03, z):
            if z < 0:
                extruir(p, [(-.31, 0), (.31, 0), (.31, .56), (0, .8), (-.31, .56)], -.012, .012, "madera", c, 0)
            else:
                for s in (-1, 1):
                    extruir(p, [(s * .31, 0), (s * .31, .56), (s * .15, .68), (s * .15, 0)], -.012, .012, "madera", c, 0)
                extruir(p, [(-.15, .4), (.15, .4), (.15, .68), (0, .8), (-.15, .68)], -.012, .012, "madera", c, 0)
                cartel(p, (0, .55, .0135), .2, .1, "et_vacio")
    caja(p, (0, .04, 0), (.62, .04, .76), "madera", tono(c, .6), 0)


terminar()
