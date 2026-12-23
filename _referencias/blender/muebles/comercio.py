# COMERCIO, SUPERMERCADO, FARMACIA y BAR: mostradores enormes, balanza, ábaco y muy poca mercadería.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from taller_muebles import *

empezar("comercio")


@mueble("mostrador")
def _():
    p = P()   # el público del lado +Z; los cajones miran a -Z (el vendedor)
    caja(p, (0, .48, .22), (1.6, .9, .03), "chapa", CELESTE, .006)
    for k in range(4):
        caja(p, (-.6 + k * .4, .5, .238), (.34, .7, .01), "chapa", tono(CELESTE, .8), .005)
    for s in (-1, 1):
        caja(p, (s * .785, .48, 0), (.03, .9, .46), "chapa", CELESTE, .005)
    caja(p, (0, .04, 0), (1.56, .08, .44), "chapa", "3a3834", 0)
    caja(p, (0, .95, 0), (1.66, .04, .56), "chapa", NOGAL, .008)
    caja(p, (0, .45, -.02), (1.54, .02, .42), "chapa", tono(CELESTE, .7), 0)
    b = parte("botin", (0, .6, 0))
    caja(b, (-.3, .56, -.05), (.4, .2, .24), "loza", "a8855a", .005); lata(b, .2, .46, -.1, .14, .05, "et_carne"); lata(b, .34, .46, -.06, .14, .05, "et_te")
    cartel(p, (0, .72, .245), .5, .165, "letrero_agotado")


@mueble("mostrador_vidrio")
def _():
    p = P()
    caja(p, (0, .16, 0), (1.5, .32, .54), "chapa", NOGAL, .006)
    for s in (-1, 1):
        for z in (-.25, .25):
            caja(p, (s * .735, .63, z), (.025, .64, .025), "metal", "c9c7be", 0)
        caja(p, (s * .735, .62, 0), (.005, .6, .47), "vidrio", None, 0)
    caja(p, (0, .62, .25), (1.44, .6, .005), "vidrio", None, 0); caja(p, (0, .64, 0), (1.44, .01, .44), "vidrio", None, 0)
    caja(p, (0, .955, 0), (1.52, .02, .56), "chapa", NOGAL, .004)
    b = parte("botin", (0, .5, 0))
    # la única mercadería, muy bien presentada
    plato(b, -.4, .325, .05, .12); rev(b, (-.4, .335, .05), "y", [(0, 0), (.05, .01), (.055, .03), (.03, .055), (0, .06)], "loza", "8a5a3a", 9)
    for k in range(4):
        lata(b, .1 + k * .13, .325, .02, .11, .045, ("et_carne", "et_vacio")[k % 2])
    cartel(p, (.35, .75, .254), .3, .1, "letrero_agotado"); cartel(p, (-.4, .5, .254), .15, .11, "blanco")


@mueble("balanza")
def _():
    p = P()   # el dedo del vendedor pesa 200 gramos
    with detalle(.6):
        c = CELESTE
        caja(p, (0, .04, 0), (.42, .07, .26), "pintura", c, .015)
        with mover(0, .07, -.02):
            extruir(p, [(-.09, 0), (.09, 0), (.17, .24), (.13, .32), (-.13, .32), (-.17, .24)], -.045, .045, "pintura", c, .01, 2)
        cartel(p, (0, .28, .0265), .25, .176, "dial_balanza")
        q = parte("aguja", (0, .21, .03))
        tubo(q, [(0, .21, .03), (-.05, .33, .03)], .003, "pintura", ROJO, 4)
        for s in (-1, 1):
            tubo(p, [(s * .15, .07, .06), (s * .15, .125, .06)], .012, "metal", "8d8a82", 8)
        rev(p, (-.15, .125, .06), "y", [(0, 0), (.06, 0), (.11, .02), (.108, .024), (.06, .006), (0, .006)], "metal", "c9c7be", 14)
        rev(p, (.15, .125, .06), "y", [(0, 0), (.09, 0), (.09, .008), (0, .008)], "metal", "c9c7be", 14)
        for (k, r) in enumerate((.022, .017, .012)):
            rev(p, (.12 + k * .04, .133, .07), "y", [(0, 0), (r, 0), (r, r * 2), (r * .4, r * 2.2), (r * .5, r * 2.8), (0, r * 2.9)], "metal", LATON, 9)


@mueble("registradora")
def _():
    p = P()
    with detalle(.6):
        c = "7a6a4a"
        with mover(0, .1, 0, ry=90):
            extruir(p, [(-.2, 0), (.19, 0), (.19, .32), (.08, .34), (.02, .2), (-.18, .08)], -.19, .19, "metal", c, .01, 2)
        caja(p, (0, .05, .0), (.44, .1, .42), "metal", tono(c, .8), .01)
        q = parte("cj1", (0, .05, .21))
        caja(q, (0, .052, .213), (.38, .075, .012), "metal", c, .004); caja(q, (0, .03, .0), (.36, .01, .4), "metal", tono(c, .6), 0)
        tirador(q, (0, .055, .218), "barra")
        for k in range(5):
            caja(q, (-.14 + k * .07, .05, .05), (.004, .04, .28), "metal", tono(c, .6), 0)
        b = parte("botin", (0, .05, .05))
        for k in range(3):
            disco(q, (-.1 + k * .07, .04, .12), "y", .014, .006, "metal", LATON, 9)
        for j in range(4):
            for k in range(7):
                y, z = .215 + j * .032, .14 - j * .036
                rev(p, (-.12 + k * .04, y, z), (0, .7, .7), [(.012, 0), (.012, .016), (0, .018)], "loza", (BLANCO, BLANCO, ROJO, BLANCO)[(k + j) % 4], 8)
        caja(p, (0, .46, -.12), (.34, .09, .08), "metal", c, .01); caja(p, (0, .46, -.077), (.28, .055, .003), "plastico", NEGRO, 0)
        for k in range(4):
            caja(p, (-.09 + k * .06, .46, -.074), (.04, .042, .002), "loza", BLANCO, 0)
            tubo(p, codo([(-.105 + k * .06, .445, -.072), (-.105 + k * .06, .475, -.072), (-.075 + k * .06, .475, -.072), (-.075 + k * .06, .445, -.072), (-.105 + k * .06, .445, -.072)], .006, 2), .003, "plastico", NEGRO, 4)
        tubo(p, codo([(.19, .22, -.02), (.25, .22, -.02), (.25, .34, .1)], .02, 2), .009, "metal", "c9c7be", 6); bola(p, (.25, .35, .11), .018, "plastico", NEGRO, 8, 6)


@mueble("abaco")
def _():
    p = P()
    with detalle(.5), mover(0, .02, 0, rx=-90):
        for s in (-1, 1):
            caja(p, (s * .14, 0, 0), (.018, .4, .035), "madera", NOGAL, .004); caja(p, (0, s * .2, 0), (.3, .018, .035), "madera", NOGAL, .004)
        for k in range(8):
            y = -.16 + k * .046
            tubo(p, [(-.135, y, 0), (.135, y, 0)], .002, "metal", "8d8a82", 4)
            n = (4, 9, 2, 6, 7, 3, 8, 5)[k]
            for j in range(10):
                x = -.12 + j * .0165 if j < n else .12 - (9 - j) * .0165
                rev(p, (x, y, 0), "x", [(0, -.0075), (.014, -.004), (.014, .004), (0, .0075)], "madera", NEGRO if j in (4, 5) else ROBLE, 7)


def gondola(lleno, doble=False, w=1.4, c="c4bda8"):
    p = P()
    caja(p, (0, .07, 0), (w, .14, .5), "pintura", tono(c, .6), .004)
    caja(p, (0, .85, -.23), (w, 1.7, .02), "pintura", c, .003)
    for s in (-1, 1):
        caja(p, (s * (w / 2 - .015), .85, -.2), (.03, 1.7, .06), "pintura", c, .003)
    ys = [(.15, .5), (.55, .4), (.95, .36), (1.33, .32)]
    for (y, d) in ys:
        caja(p, (0, y, -.22 + d / 2), (w - .03, .02, d), "pintura", c, .003)
        caja(p, (0, y, -.22 + d + .004), (w - .03, .045, .008), "pintura", ROJO, 0)
        for k in range(3):
            cartel(p, (-w * .3 + k * w * .3, y, -.22 + d + .009), .08, .04, "et_vacio")
    caja(p, (0, 1.72, -.18), (w, .16, .03), "pintura", ROJO, .004)
    b = parte("botin", (0, .8, 0)) if lleno else None
    if lleno == 1:   # tres mil latas de lo mismo no: una fila, al frente, para la foto
        for (j, (y, d)) in enumerate(ys):
            for k in range(int(w / .13) - 1):
                if rng.random() < (.75, .5, .9, .3)[j]:
                    lata(b, -w / 2 + .12 + k * .13, y + .011, -.22 + d - .07, .12, .046, ("et_remolacha", "et_remolacha", "et_vacio", "et_carne")[j])
    elif lleno == 2:
        for (j, (y, d)) in enumerate(ys):
            for k in range(int(w / .16) - 1):
                if rng.random() < .55:
                    (frasco if j % 2 else botella)(b, -w / 2 + .14 + k * .16, y + .011, -.22 + d - .08, .17 if j % 2 else .27, .045, clave=("et_leche", "et_pepinos", "et_jabon", "et_te")[j])
    else:
        cartel(p, (0, 1.12, -.218), .6, .2, "letrero_agotado")
        with mover(.3, .56, -.05, rz=90):
            lata(p, .04, 0, 0, .12, .04, "et_vacio")
    return p


mueble("gondola_vacia")(lambda: cartel(gondola(0), (0, 1.72, -.163), .4, .133, "letrero_agotado"))
mueble("gondola_latas")(lambda: cartel(gondola(1), (0, 1.72, -.163), .26, .13, "et_remolacha"))
mueble("gondola_frascos")(lambda: cartel(gondola(2, c="a8b8b0"), (0, 1.72, -.163), .26, .13, "et_pepinos"))


def exhibidora(c, algo):
    p = P()
    w = 1.7
    caja(p, (0, .3, 0), (w, .5, .8), "pintura", c, .012); caja(p, (0, .03, -.02), (w - .06, .06, .7), "metal", "3a3834", 0)
    for s in (-1, 1):
        with mover(s * (w / 2 - .015), .5, 0, ry=90):
            extruir(p, [(-.4, 0), (.4, 0), (.4, .72), (-.05, .72), (-.4, .2)], -.015, .015, "pintura", c, .004)
    caja(p, (0, .85, -.385), (w - .06, .7, .03), "pintura", c, .004); caja(p, (0, 1.22, -.18), (w, .04, .46), "pintura", c, .008)
    # vidrio inclinado al frente
    v = [p.vert(q) for q in ((-w / 2 + .03, .7, .39), (w / 2 - .03, .7, .39), (w / 2 - .03, 1.2, .05), (-w / 2 + .03, 1.2, .05))]
    p.cara(v, "vidrio", [(0, 0), (1, 0), (1, 1), (0, 1)], None)
    caja(p, (0, .63, .385), (w - .03, .14, .03), "pintura", c, .006); caja(p, (0, .56, 0), (w - .06, .015, .74), "metal", "c9c7be", 0)
    caja(p, (0, .9, -.2), (w - .06, .01, .3), "vidrio", None, 0)
    for k in range(9):
        caja(p, (-.6 + k * .15, .12, .402), (.1, .015, .003), "plastico", NEGRO, 0)
    q = parte("luz", (0, 1.19, 0)); tubo(q, [(-.75, 1.185, 0), (.75, 1.185, 0)], .014, "luz", "d8f0ff", 6)
    if algo:
        b = parte("botin", (0, .7, 0))
        for k in range(5):
            tubo(b, curva((-.6 + k * .1, .6, -.1), (-.62 + k * .1, .6, .05), (-.56 + k * .1, .62, .1), (-.6 + k * .1, .6, .22), 5), .025, "loza", ("8a3a2a", "a85a48")[k % 2], 7)
        for k in range(3):
            lata(b, .1 + k * .2, .568, 0, .09, .05, "et_carne")
        plato(b, .1, .905, -.2, .12); bola(b, (.1, .93, -.2), .06, "loza", "d8c890", 9, 6, .6)
    else:
        cartel(p, (0, .72, -.368), .7, .233, "letrero_agotado")
        plato(p, -.4, .57, .1, .12); plato(p, .4, .57, .05, .12)
    cartel(p, (0, .4, .402), .5, .165, "letrero_almuerzo")


mueble("heladera_exhibicion")(lambda: exhibidora("c4bda8", True))
mueble("heladera_exhibicion_vacia")(lambda: exhibidora(CELESTE, False))


def pan(p, x, y, z, ry=0, t="8a5a30"):
    with mover(x, y, z, ry=ry):
        extruir(p, redondeo(.24, .11, .045, 3, 0, .055), -.05, .05, "loza", t, .025, 2)
        for k in range(3):
            caja(p, (-.06 + k * .06, .108, 0), (.008, .008, .07), "loza", tono(t, 1.5), 0)


@mueble("estante_pan")
def _():
    p = P()
    for s in (-1, 1):
        caja(p, (s * .68, .9, 0), (.035, 1.8, .4), "madera", ROBLE, .005)
    b = parte("botin", (0, 1, 0))
    for (k, y) in enumerate((.25, .65, 1.05, 1.45)):
        with mover(0, y, 0, rx=12):
            for j in range(5):
                caja(p, (0, 0, -.17 + j * .085), (1.33, .015, .06), "madera", ROBLE, .003)
            caja(p, (0, .03, .2), (1.33, .07, .015), "madera", ROBLE, .003)
            for i in range((0, 1, 3, 0)[k]):
                pan(b, -.4 + i * .3 + rng.uniform(-.03, .03), .01, .02, 90 + rng.uniform(-9, 9), ("8a5a30", "5a3a22")[i % 2])
    caja(p, (0, 1.78, 0), (1.4, .04, .42), "madera", ROBLE, .005); cartel(p, (0, 1.68, .19), .5, .165, "letrero_agotado")


mueble("pan")(lambda: pan(P(), 0, 0, 0))


@mueble("cajon_verdura")
def _():
    p = P()
    for s in (-1, 1):
        for k in range(3):
            caja(p, (0, .05 + k * .09, s * .19), (.6, .07, .012), "madera", ROBLE, .002); caja(p, (s * .29, .05 + k * .09, 0), (.012, .07, .37), "madera", ROBLE, .002)
        for x in (-.28, .28):
            caja(p, (x, .15, s * .178), (.03, .3, .02), "madera", ROBLE, 0)
    caja(p, (0, .01, 0), (.58, .012, .37), "madera", ROBLE, 0)
    b = parte("botin", (0, .15, 0))
    for k in range(26):
        x, z = rng.uniform(-.24, .24), rng.uniform(-.14, .14)
        bola(b, (x, .1 + rng.uniform(0, .1) + (.03 if abs(x) < .12 else 0), z), rng.uniform(.035, .05), "loza", rng.choice(("8a6a44", "7a5a3a", "9a7a50", "6a2a3a")), 7, 5, rng.uniform(.75, .95))
    cartel(p, (0, .14, .1985), .2, .1, "et_vacio")


@mueble("barra_bar")
def _():
    p = P()
    caja(p, (0, .52, .1), (1.8, 1.0, .06), "chapa", CEREZO, .006)
    for k in range(4):
        caja(p, (-.66 + k * .44, .55, .134), (.36, .72, .014), "chapa", tono(CEREZO, .75), .008)
    for s in (-1, 1):
        caja(p, (s * .88, .52, -.1), (.04, 1.0, .4), "chapa", CEREZO, .004)
    caja(p, (0, 1.07, 0), (1.9, .06, .62), "chapa", NOGAL, .014)
    caja(p, (0, .5, -.12), (1.72, .02, .36), "chapa", NOGAL, 0); caja(p, (0, .04, -.05), (1.76, .08, .34), "chapa", "2a2420", 0)
    tubo(p, [(-.86, .2, .24), (.86, .2, .24)], .018, "metal", LATON, 9)
    for x in (-.6, 0, .6):
        tubo(p, [(x, .2, .24), (x, .2, .13)], .01, "metal", LATON, 6)
    b = parte("botin", (0, .7, -.1))
    for k in range(6):
        botella(b, -.6 + k * .16, .51, -.12, .28, .037, ("3f5a34", "5a3a1a", "c9d8d4")[k % 3], ("et_te", None, "et_vacio")[k % 3])
    # surtidor de kvas
    rev(p, (.5, 1.1, 0), "y", [(.06, 0), (.045, .03), (.035, .26), (.05, .3), (0, .34)], "metal", LATON, 12)
    tubo(p, codo([(.5, 1.32, 0), (.5, 1.33, -.13), (.5, 1.24, -.14)], .02, 2), .012, "metal", LATON, 7); tubo(p, [(.5, 1.34, -.06), (.5, 1.46, -.03)], .012, "plastico", NEGRO, 7)


@mueble("estante_bar")
def _():
    p = P()   # contra la pared, detrás de la barra
    c = NOGAL
    hueco(0, 0, .2, 1.8, .85, .4, c, baldas=(.42,), div=(-.3, .3))
    hueco(0, .85, .05, 1.8, 1.15, .25, c, baldas=(.38, .74), fondo=False)
    caja(p, (0, 1.42, -.19), (1.76, 1.1, .01), "metal", "c9d2d0", 0); caja(p, (0, .865, 0), (1.86, .03, .42), "chapa", CEREZO, .006)
    b = parte("botin", (0, 1.2, 0))
    for (y, n) in ((.88, 7), (1.25, 4), (1.61, 5)):
        for k in range(n):
            x = -.78 + k * .22 + rng.uniform(-.03, .03)
            (botella if rng.random() < .75 else frasco)(b, x, y, -.06, .27, .036, clave=rng.choice((None, "et_te", "et_vacio", "et_nafta")))
    for k in range(8):
        taza(p, -.7 + k * .085, .44, .04, .034, .1, "c9d2d0", False, "vidrio")


@mueble("taburete_bar")
def _():
    p = P()
    rev(p, (0, 0, 0), "y", [(0, 0), (.2, 0), (.2, .015), (.04, .04), (.022, .06), (.022, .7), (0, .7)], "metal", "8d8a82", 16)
    rev(p, (0, .7, 0), "y", [(0, 0), (.16, 0), (.18, .02), (.185, .05), (.16, .085), (0, .09)], "goma", "7c241b", 16)
    rev(p, (0, .28, 0), "y", [(.14, 0), (.152, .008), (.14, .016), (.13, .008), (.14, 0)], "metal", "8d8a82", 16)
    tubos(p, [[(0, .288, 0), (.14 * math.cos(a), .288, .14 * math.sin(a))] for a in (0, 2.09, 4.19)], .007)


def letrero_pie(clave, w, h):
    p = P()
    for s in (-1, 1):
        with mover(0, .85, 0, rx=-s * 13):
            caja(p, (0, -.4, 0), (w + .06, .86, .02), "madera", ROBLE, .005)
            with mover(0, -.36, s * .0105, ry=0 if s > 0 else 180):
                cartel(p, (0, 0, .001), w, h, clave)


mueble("cartel_agotado")(lambda: letrero_pie("letrero_agotado", .54, .18))
mueble("cartel_almuerzo")(lambda: letrero_pie("letrero_almuerzo", .54, .18))


@mueble("poste_cola")
def _():
    p = P()   # la cola va primero; el producto, ya se verá
    rev(p, (0, 0, 0), "y", [(0, 0), (.15, 0), (.15, .02), (.03, .045), (.018, .07), (.018, .88), (.03, .9), (.03, .93), (.012, .95), (0, .97)], "metal", LATON, 14)
    tubo(p, curva((0, .88, 0), (.3, .62, 0), (.8, .62, 0), (1.1, .88, 0), 9), .016, "tela", ROJO, 7)
    rev(p, (1.1, 0, 0), "y", [(0, 0), (.15, 0), (.15, .02), (.03, .045), (.018, .07), (.018, .88), (.03, .9), (.03, .93), (.012, .95), (0, .97)], "metal", LATON, 14)


@mueble("maniqui")
def _():
    # el único modelo de la temporada: gris, talle único
    p = P()
    rev(p, (0, 0, 0), "y", [(0, 0), (.16, 0), (.16, .015), (.03, .03), (.018, .05), (.018, .8), (0, .8)], "metal", "6a6862", 14)
    n = 18
    capas = [(.75, .2, .13), (.85, .195, .125), (1.0, .185, .12), (1.15, .19, .125), (1.3, .205, .12), (1.38, .19, .1), (1.43, .1, .075), (1.45, .06, .06)]
    A = [[p.vert((a * math.cos(2 * math.pi * k / n), y, b * math.sin(2 * math.pi * k / n))) for k in range(n)] for (y, a, b) in capas]
    for i in range(len(A) - 1):
        for k in range(n):
            q = (k + 1) % n
            p.cara([A[i][q], A[i][k], A[i + 1][k], A[i + 1][q]], "tela", [(k / n, i * .13), ((k + 1) / n, i * .13), ((k + 1) / n, i * .13 + .13), (k / n, i * .13 + .13)], T._t("6a6a62"))
    for s in (-1, 1):
        tubo(p, [(s * .17, 1.36, 0), (s * .25, 1.18, .01), (s * .26, .95, .04)], [.055, .05, .045], "tela", "6a6a62", 9)
        with mover(0, 0, 0):
            extruir(p, [(s * .005, 1.42), (s * .08, 1.4), (s * .01, 1.2)], .1, .128, "tela", "4a4a44", 0)
    rev(p, (0, 1.44, 0), "y", [(.055, 0), (.05, .06), (0, .065)], "loza", "d8c8a8", 12)
    for k in range(4):
        disco(p, (.02, 1.14 - k * .09, .126), "z", .011, .006, "plastico", NEGRO, 7)
    with mover(-.1, 1.02, .121, rz=4):
        cartel(p, (0, 0, .006), .08, .04, "et_vacio")


@mueble("carrito")
def _():
    p = P()   # carrito de supermercado con una rueda que no quiere
    y0, y1 = .45, .85
    b0 = [(-.2, y0, .32), (.2, y0, .32), (.2, y0, -.3), (-.2, y0, -.3), (-.2, y0, .32)]
    b1 = [(-.24, y1 - .06, .4), (.24, y1 - .06, .4), (.27, y1 + .06, -.36), (-.27, y1 + .06, -.36), (-.24, y1 - .06, .4)]
    mm = "metal"
    for t in (0, .5, 1):
        tubo(p, [tuple(a[i] + (b[i] - a[i]) * t for i in range(3)) for (a, b) in zip(b0, b1)], .007 if t in (0, 1) else .004, mm, "a8a49a", 5)
    for i in range(4):
        for k in range(6):
            f = k / 6
            tubo(p, [tuple(b0[i][j] + (b0[i + 1][j] - b0[i][j]) * f for j in range(3)), tuple(b1[i][j] + (b1[i + 1][j] - b1[i][j]) * f for j in range(3))], .003, mm, "a8a49a", 3, False)
    for k in range(9):
        tubo(p, [(-.18 + k * .045, y0, -.3), (-.18 + k * .045, y0, .32)], .003, mm, "a8a49a", 3, False)
    for s in (-1, 1):
        tubo(p, codo([(s * .21, .08, .34), (s * .22, .14, -.3), (s * .22, .5, -.34), (s * .25, .96, -.46)], .05, 3), .011, mm, "a8a49a", 6)
        for z in (.33, -.28):
            rueda(p, (s * .21, .05, z), .05, .025, "x", mm, "8d8a82", 9)
        tubo(p, [(s * .21, .12, .2), (s * .19, .45, .28)], .009, mm, "a8a49a", 5)
    tubo(p, [(-.25, .96, -.46), (.25, .96, -.46)], .016, "plastico", ROJO, 8)


terminar()
