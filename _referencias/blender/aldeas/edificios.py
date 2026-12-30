# FORT MULLET (AL-03): lo que llevan los seis edificios por fuera y por dentro, más la torre de Rhonda y el mástil de Earl.
# Todo hecho por nosotros: los cuadros, las banderas y los carteles son dibujos propios en relieve.
#   blender -b --python _referencias/blender/aldeas/edificios.py -- <carpeta del proyecto> [solo=fm_ciervo,fm_lobo]
import math
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "lugares"))
from taller_lugares import *  # noqa: E402,F401,F403
from taller_lugares import rng  # noqa: E402
from taller_casas import texto as _texto_comun  # noqa: E402


def texto(*a, **k):
    """Aquí todo lo rotula el mismo letrista del pueblo."""
    _texto_comun(*a, **{"fuente": "Pocalipto-Oeste.ttf", **k})


ORO, TABLA, TABLA_O, NEGRO, CROMO, HUESO = "c9992e", "8a5a34", "4a3020", "1c1b1d", "c9ccd0", "e2d8bf"
ROJO_T, AZUL_T, BLANCO_T, AMARILLO = "a3271f", "22396b", "ece6d8", "e0b83a"


# ------------------------------------------------------------------ fachadas del oeste

def _frente(nombre, w, h, t, letra, alto, tl, sub="", luz=False, cuernos=False):
    """Fachada falsa: el tablado que sube por delante del tejado, con el nombre. Origen: borde de arriba de la pared."""
    p = pieza(nombre)
    n = int(w / .42)
    for i in range(n):
        x = -w / 2 + w * (i + .5) / n
        a = h + (.55 if abs(x) < w * .3 else 0)
        caja(p, (x, a / 2 - .35, 0), (w / n - .012, a + .5 + rng.uniform(-.03, .03), .07), "tabla", varia(t, .16), .006, .6)
    for s in (-1, 1):
        caja(p, (s * w * .4, h - .02, .05), (w * .2 + .1, .13, .2), "madera", TABLA_O, .015)
        caja(p, (s * w * .3, h + .27, .05), (.14, .6, .18), "madera", TABLA_O, .015)
        tubo(p, [(s * w * .38, h * .8, -.05), (s * w * .38, -.1, -1.5)], .05, "madera", TABLA_O, 5)
    caja(p, (0, h + .55, .05), (w * .6 + .16, .14, .22), "madera", TABLA_O, .015)
    caja(p, (0, h * .5 + .1, .06), (w * .74, alto * 1.75 + (.3 if sub else 0), .06), "madera", TABLA_O, .02)
    # (el nombre va pintado: lámina de carteles, scripts/3d/rotulos.gd EN_PIEZA)
    if luz:  # marco de neón: las letras se leen de día y el marco brilla de noche
        mw, my, mh = w * .355, h * .5 + .1, (alto * 1.75 + (.3 if sub else 0)) / 2 - .07
        tubo(p, [(-mw, my - mh, .11), (mw, my - mh, .11), (mw, my + mh, .11), (-mw, my + mh, .11), (-mw, my - mh, .11)], .028, "neon", tl, 6)
    for i in range(4):  # brazos con lámpara
        x = w * .74 * (-.42 + i * .28)
        yy = h * .5 + .1 + alto * .9 + .3
        tubo(p, [(x, yy, .05), (x, yy + .16, .3), (x, yy + .06, .45)], .014, "metal", NEGRO, 5)
        rev(p, (x, yy - .06, .45), "y", [(.09, 0), (.06, .06), (.02, .1)], "metal", NEGRO, 8)
        disco(p, (x, yy - .055, .45), "y", .06, .012, "neon", "ffd890", 8)
    if cuernos:
        with mover(0, h + .3, .16, esc=1.7):
            _calavera(p)
    return p


def fm_frente_rancho(): _frente("fm_frente_rancho", 11, 2.0, "9a5a30", "EL RANCHO", .8, "f2c24a", cuernos=True)
def fm_frente_wholestock(): _frente("fm_frente_wholestock", 15, 2.3, "b03028", "WHOLESTOCK", .95, "ffe9c0", "Feed, Ammo & Perms", luz=True)
def fm_frente_bbq(): _frente("fm_frente_bbq", 8.6, 1.8, "7a3a24", "BOONE'S BBQ", .62, "ff7a30", "LOW & SLOW", luz=True)
def fm_frente_garage(): _frente("fm_frente_garage", 12, 1.5, "8e2620", "BERTHA'S GARAGE", .6, "f0e6cc")


def _porche(nombre, w, d=2.4):
    """Galería de madera con postes, baranda a los lados y techo de chapa. Origen: pie de la pared, al centro."""
    p = pieza(nombre)
    n = int(d / .2)
    for i in range(n):
        caja(p, (0, .05, .12 + (i + .5) * d / n), (w, .07, d / n - .012), "tabla", varia(TABLA, .15), .005, .6)
    k = max(2, round(w / 3))
    for i in range(k + 1):
        x = -w / 2 + .12 + (w - .24) * i / k
        caja(p, (x, 1.25, d), (.14, 2.4, .14), "madera", TABLA_O, .015)
        for s in (-1, 1):
            if -w / 2 < x + s * .4 < w / 2:
                tubo(p, [(x, 2.0, d), (x + s * .4, 2.4, d)], .04, "madera", TABLA_O, 5)
    caja(p, (0, 2.45, d), (w + .1, .14, .16), "madera", TABLA_O, .015)
    for i in range(k):  # baranda, salvo en el medio
        x0, x1 = -w / 2 + .12 + (w - .24) * i / k, -w / 2 + .12 + (w - .24) * (i + 1) / k
        if x0 < .7 and x1 > -.7:
            continue
        for y in (.45, .9):
            caja(p, ((x0 + x1) / 2, y, d), (x1 - x0, .07, .06), "madera", TABLA, .008)
    a = math.degrees(math.atan2(.35, d + .3))
    with mover(0, 2.72, (d + .3) / 2, rx=a):
        caja(p, (0, 0, 0), (w + .5, .05, d + .4), "chapa_techo", "7a4a36", .004)
    return p


def fm_porche_13(): _porche("fm_porche_13", 11.4, 2.6)
def fm_porche_9(): _porche("fm_porche_9", 6.4, 2.2)
def fm_porche_6(): _porche("fm_porche_6", 5.0, 2.0)


def fm_letrero_radio():
    p = pieza("fm_letrero_radio")
    texto(p, "PAPAW FM", (0, .62, .06), .72, .07, "neon", "ff4030")
    texto(p, "PAPAW FM", (0, .62, .01), .75, .03, "liso", "3a1a16")
    for y in (.2, 1.05):
        caja(p, (0, y, -.03), (4.9, .05, .05), "oxido", OXIDO, .004)
    for i in range(5):
        x = -2.3 + i * 1.15
        tubo(p, [(x, -.3, -.03), (x, 1.1, -.03)], .022, "oxido", OXIDO, 5)
        tubo(p, [(x, 1.0, -.03), (x, -.1, -.9)], .016, "oxido", OXIDO, 4)


def fm_letrero_rhonda():
    p = pieza("fm_letrero_rhonda")
    for y, w in ((.34, 2.3), (0, 2.5)):
        caja(p, (0, y, 0), (w, .3, .05), "tabla", varia(TABLA, .1), .012)
    for s in (-1, 1):
        caja(p, (s * .95, .17, .03), (.07, .7, .03), "madera", TABLA_O, .006)


# ------------------------------------------------------------------ cabezas y trofeos

def _escudo(p, r=.27):
    extruir(p, [(-r, r * 1.05), (0, r * 1.25), (r, r * 1.05), (r, -r * .3), (r * .55, -r * 1.05), (0, -r * 1.4), (-r * .55, -r * 1.05), (-r, -r * .3)], 0, .035, "madera", "5a3420", .01)


def _ojos(p, x, y, z, r=.02, t="1a120c"):
    for s in (-1, 1):
        bola(p, (s * x, y, z), r, "liso", t, 8, 5)


def fm_ciervo():
    p = pieza("fm_ciervo")
    _escudo(p, .3)
    pelo, claro = "9a6236", "d8b88a"
    tubo(p, [(0, -.16, .02), (0, -.02, .16), (0, .16, .27), (0, .27, .34)], [.2, .17, .12, .105], "liso", pelo, 12)
    tubo(p, [(0, .3, .27), (0, .28, .4), (0, .21, .52), (0, .17, .6)], [.09, .1, .062, .05], "liso", pelo, 12)
    tubo(p, [(0, .185, .5), (0, .155, .61)], [.05, .046], "liso", claro, 10)
    bola(p, (0, .175, .63), .035, "liso", "20160f", 10, 6)
    _ojos(p, .083, .31, .43, .02)
    for s in (-1, 1):
        tubo(p, [(s * .08, .34, .3), (s * .2, .4, .27), (s * .27, .39, .26)], [.02, .05, .008], "liso", pelo, 7)
        asta = [(s * .05, .38, .32), (s * .13, .52, .28), (s * .27, .66, .27), (s * .33, .84, .33), (s * .29, .98, .4)]
        tubo(p, asta, [.026, .022, .02, .015, .006], "liso", HUESO, 7)
        for a, b in (((.13, .52, .28), (.12, .66, .4)), ((.27, .66, .27), (.4, .76, .3)), ((.27, .66, .27), (.22, .84, .34)), ((.33, .84, .33), (.44, .94, .36))):
            tubo(p, [(s * a[0], a[1], a[2]), (s * b[0], b[1], b[2])], [.016, .005], "liso", HUESO, 6)


def fm_lobo():
    p = pieza("fm_lobo")
    _escudo(p, .24)
    g, c = "6d6a66", "b8b0a2"
    tubo(p, [(0, -.08, .02), (0, .0, .14), (0, .06, .24)], [.17, .165, .13], "liso", g, 11)
    bola(p, (0, .09, .27), .125, "liso", g, 12, 8)
    tubo(p, [(0, .06, .34), (0, .035, .46), (0, .03, .5)], [.07, .045, .036], "liso", c, 9)
    tubo(p, [(0, -.005, .33), (0, -.045, .45)], [.045, .022], "liso", c, 8)
    bola(p, (0, .05, .51), .024, "liso", "17130f", 8, 5)
    _ojos(p, .055, .125, .37, .016, "d8a020")
    for s in (-1, 1):
        tubo(p, [(s * .07, .17, .24), (s * .1, .3, .23)], [.05, .006], "liso", g, 6)
        tubo(p, [(s * .025, .02, .47), (s * .025, -.025, .475)], [.009, .001], "liso", "f0ead8", 5)


def fm_jabali():
    p = pieza("fm_jabali")
    _escudo(p, .3)
    t = "4a3a30"
    tubo(p, [(0, -.04, .02), (0, .0, .2), (0, .0, .36), (0, -.05, .56), (0, -.06, .66)], [.25, .24, .19, .1, .085], "liso", t, 13)
    disco(p, (0, -.06, .665), "z", .082, .03, "liso", "8a5a50", 12)
    for s in (-1, 1):
        bola(p, (s * .03, -.055, .685), .014, "liso", "20140f", 6, 4)
        tubo(p, [(s * .13, .16, .28), (s * .2, .32, .24)], [.06, .008], "liso", t, 6)
        tubo(p, [(s * .08, -.12, .54), (s * .15, -.1, .58), (s * .16, .0, .57)], [.022, .018, .004], "liso", HUESO, 7)
    _ojos(p, .105, .075, .46, .018)
    for i in range(7):
        tubo(p, [(0, .2 + .03 * math.sin(i), .06 + i * .045), (0, .3 - i * .012, .02 + i * .045)], [.018, .002], "liso", "251c17", 4)


def _calavera(p):
    """Calavera de vaca con cuernos largos, mirando a +Z."""
    extruir(p, [(-.12, .12), (.12, .12), (.13, .02), (.075, -.12), (.06, -.27), (.035, -.32), (-.035, -.32), (-.06, -.27), (-.075, -.12), (-.13, .02)], 0, .1, "liso", HUESO, .03)
    for s in (-1, 1):
        bola(p, (s * .075, .01, .1), .032, "liso", "2a211a", 8, 5)
        bola(p, (s * .022, -.27, .1), .014, "liso", "2a211a", 6, 4)
        tubo(p, [(s * .1, .09, .05), (s * .3, .12, .06), (s * .5, .16, .09), (s * .62, .3, .1)], [.045, .04, .028, .004], "liso", "cdbb94", 8)


def fm_cuernos():
    p = pieza("fm_cuernos")
    _escudo(p, .24)
    with mover(0, .06, .03):
        _calavera(p)


# ------------------------------------------------------------------ paredes

def _fusil(p, x, y, largo, madera, mira=False, s=1):
    with mover(x, y, .07, esc=largo):
        extruir(p, [(-.5 * s, -.09), (-.5 * s, .02), (-.3 * s, .035), (-.12 * s, .03), (-.12 * s, -.03), (-.24 * s, -.045)][::s], -.018, .018, "madera", madera, .004)
        caja(p, (0, .01, 0), (.3, .055, .036), "metal", NEGRO, .006)
        caja(p, (s * .2, .0, 0), (.24, .045, .04), "madera", madera, .008)
        tubo(p, [(s * .1, .022, 0), (s * .52, .022, 0)], .012, "metal", "33353a", 6)
        extruir(p, [(-.06, -.02), (.02, -.02), (.02, -.12), (-.03, -.12)], -.012, .012, "metal", NEGRO, .003)
        if mira:
            tubo(p, [(-.08, .068, 0), (.12, .068, 0)], [.02, .024], "metal", NEGRO, 8)


def fm_armas_pared():
    """Pared de armas de Rhonda: ocho largas y una cinta de balas."""
    p = pieza("fm_armas_pared")
    for i in range(5):
        caja(p, (0, .16 + i * .32, .015), (2.3, .29, .03), "tabla", varia(TABLA_O, .15), .006, .6)
    for i in range(8):
        x, y = (-.58, .58)[i % 2], 1.48 - (i // 2) * .31
        _fusil(p, x, y, .98, (ROJO_T, "8a5226", "a8642c", "3a3a36")[(i * 3) % 4], i % 3 == 0, -1 if i % 4 > 1 else 1)
        for q in (-.2, .2):
            tubo(p, [(x + q, y - .05, .03), (x + q, y - .05, .1), (x + q, y, .11)], .009, "metal", CROMO, 4)
    for i in range(26):
        x = -1.0 + i * .08
        y = .3 - .2 * math.sin(math.pi * i / 25)
        tubo(p, [(x, y - .055, .06), (x, y + .02, .06), (x, y + .05, .06)], [.02, .02, .005], "metal", "c89a34", 6)
        caja(p, (x, y - .03, .052), (.082, .04, .02), "liso", ROJO_T, 0)


def fm_armas_chica():
    p = pieza("fm_armas_chica")
    for i, (m, s) in enumerate((("3a3a36", 1), ("a8642c", -1))):
        y = .36 - i * .36
        caja(p, (0, y - .02, .015), (1.15, .1, .03), "madera", TABLA_O, .008)
        _fusil(p, 0, y, 1.0, m, i == 0, s)
        for q in (-.22, .22):
            tubo(p, [(q, y - .05, .02), (q, y - .05, .1), (q, y, .11)], .01, "metal", CROMO, 4)


def _caballo(p, x, y, e, t, jinete, z=.02, s=1):
    c = [(-.5, .28), (-.42, .42), (-.2, .46), (.15, .46), (.3, .66), (.42, .72), (.5, .6), (.44, .54), (.36, .5), (.3, .34), (.46, .2), (.56, .04), (.5, .02), (.38, .16), (.2, .26),
         (-.15, .26), (-.34, .16), (-.52, .02), (-.58, .05), (-.42, .24), (-.46, .3), (-.62, .2), (-.64, .24)]
    f = lambda q: ([(x + s * a * e, y + b * e) for a, b in q])[::-s]
    extruir(p, f(c), z, z + .006, "liso", t, 0)
    extruir(p, f([(-.12, .42), (.06, .4), (.12, .76), (-.06, .78)]), z, z + .009, "liso", jinete, 0)
    disco(p, (x + s * .05 * e, y + .85 * e, z + .004), "z", .065 * e, .01, "liso", "c98f68", 7)
    extruir(p, f([(-.1, .88), (.2, .88), (.12, .92), (.1, .99), (0, .99), (-.02, .92)]), z, z + .012, "liso", "4a3524", 0)
    extruir(p, f([(.06, .7), (.08, .66), (.4, .98), (.38, 1.0)]), z, z + .01, "liso", CROMO, 0)


def _cuadro(nombre, w, h, cielo, suelo, titulo, dib):
    """Óleo de época en relieve: marco dorado, cielo en franjas, campo y lo que pinte dib. Origen: centro."""
    p = pieza(nombre)
    a, b, m = w / 2, h / 2, .1
    for s in (-1, 1):
        caja(p, (0, s * (b + m / 2), .035), (w + 2 * m, m, .07), "metal", ORO, .018)
        caja(p, (s * (a + m / 2), 0, .035), (m, h, .07), "metal", ORO, .018)
    n = 6
    for i in range(n):
        q = i / (n - 1)
        c = tuple(x * (1 - q) + y * q for x, y in zip(varia(cielo[0], 0), varia(cielo[1], 0)))
        caja(p, (0, -b * .1 + (b * 1.1) * (i + .5) / n, .008), (w, b * 1.1 / n + .001, .016), "liso", c, 0)
    lomas = [(-a, -b * .15)] + [(-a + w * i / 12, -b * .1 + h * .05 * math.sin(i * 1.7) + h * .03 * math.sin(i * .8)) for i in range(13)] + [(a, -b * .15)]
    extruir(p, [(-a, -b)] + lomas[1:-1] + [(a, -b)], .012, .018, "liso", suelo[0], 0)
    extruir(p, [(-a, -b), (-a, -b * .42), (-a * .4, -b * .34), (a * .2, -b * .5), (a, -b * .38), (a, -b)], .014, .021, "liso", suelo[1], 0)
    dib(p, a, b)
    caja(p, (0, -b - m * .5, .075), (min(w * .62, 1.3), .075, .012), "metal", "e8c65a", .004)
    texto(p, titulo, (0, -b - m * .5, .084), .036, .006, "liso", "2a1c10")


def _humo(p, x, y, r, t="d9cdb4", z=.02):
    for i in range(5):
        disco(p, (x + r * 1.1 * math.cos(i * 1.9), y + r * .6 * math.sin(i * 2.3), z + i * .001), "z", r * (.75 + .1 * (i % 3)), .006, "liso", varia(t, .06), 9)


def _infante(p, x, y, e, t, s=1, z=.022):
    extruir(p, [(x - .06 * e, y), (x + .06 * e, y), (x + .07 * e, y + .62 * e), (x - .07 * e, y + .62 * e)], z, z + .006, "liso", t, 0)
    disco(p, (x, y + .7 * e, z + .004), "z", .075 * e, .008, "liso", "c98f68", 7)
    caja(p, (x, y + .78 * e, z + .006), (.16 * e, .05 * e, .008), "liso", "2c2a30", 0)
    with mover(x + s * .16 * e, y + .5 * e, z + .008, rz=s * 14):
        caja(p, (0, 0, 0), (.55 * e, .03 * e, .006), "liso", "3a2818", 0)


def _canon(p, x, y, e, s=1, z=.024):
    with mover(x, y + .16 * e, z, rz=s * 10):
        caja(p, (s * .14 * e, .06 * e, .004), (.5 * e, .085 * e, .01), "liso", "8a6a2a", 0)
    disco(p, (x, y + .16 * e, z + .008), "z", .17 * e, .008, "liso", "5a3a20", 12)
    disco(p, (x, y + .16 * e, z + .012), "z", .12 * e, .006, "liso", "a5895a", 12)


def fm_cuadro_carga():
    def d(p, a, b):
        for x in (-.2, .5):
            _humo(p, a * x, b * .02, .1)
        for i, x in enumerate((-.78, -.44, -.08, .3, .68)):
            _caballo(p, a * x, -b * (.62 + .1 * (i % 2)), .36, ("5a3622", "2e2420", "a8764a", "d8cdb8", "6a4028")[i], AZUL_T, .022 + i * .001)
    _cuadro("fm_cuadro_carga", 2.2, 1.35, ("e6cf9a", "c8b27c"), ("c9a56a", "a07c48"), "The Charge at Dry Creek, 1876", d)


def fm_cuadro_caravana():
    def d(p, a, b):
        for x in (-.55, 0, .52):
            q, y = a * x, -b * .3
            extruir(p, [(q - .17, y + .1), (q + .17, y + .1), (q + .2, y + .3), (q + .1, y + .37), (q - .1, y + .37), (q - .2, y + .3)], .022, .03, "liso", "efe6cf", 0)
            caja(p, (q, y + .07, .026), (.36, .07, .01), "liso", "6a4224", 0)
            for s in (-1, 1):
                disco(p, (q + s * .12, y + .02, .032), "z", .065, .008, "liso", "4a2e1a", 10)
        for i, x in enumerate((-.75, -.3, .2, .72)):
            _caballo(p, a * x, -b * .86, .36, ("6a4028", "d8cdb8", "2e2420", "a8764a")[i], (ROJO_T, "8a6a3a", "5a6a48", ROJO_T)[i], .034, 1 if i < 2 else -1)
    _cuadro("fm_cuadro_caravana", 2.3, 1.4, ("f0c878", "d8943c"), ("d0914a", "a8682c"), "Wagon Train Under Siege, 1868", d)


def fm_cuadro_loma():
    def d(p, a, b):
        _humo(p, -a * .3, b * .06, .16)
        _humo(p, a * .4, b * .1, .13)
        for i in range(7):
            _infante(p, a * (.12 + i * .125), -b * (.45 + .04 * (i % 3)), .3, AZUL_T, -1)
        for i in range(5):
            _infante(p, -a * (.35 + i * .14), -b * (.72 + .05 * (i % 2)), .33, "8a8578", 1)
        _canon(p, -a * .1, -b * .9, .6)
    _cuadro("fm_cuadro_loma", 2.2, 1.35, ("dfe2c4", "a9bfae"), ("a3ac6a", "7c8a48"), "Cemetery Ridge, July 1863", d)


def fm_cuadro_noche():
    def d(p, a, b):
        disco(p, (a * .55, b * .55, .02), "z", .09, .006, "liso", "f0e6c0", 14)
        for x in (-.55, .15):
            _canon(p, a * x, -b * .7, .62)
            for k in range(5):
                with mover(a * x + .36, -b * .7 + .2, .03, rz=-30 + k * 15):
                    caja(p, (.07, 0, 0), (.15, .022, .006), "liso", ("ffd860", "ff9030")[k % 2], 0)
            _infante(p, a * x - .24, -b * .75, .36, "2c3852", 1)
    _cuadro("fm_cuadro_noche", 1.5, .95, ("3a4a68", "1a2238"), ("3a3a34", "24241f"), "Night Battery, 1864", d)


def fm_cuadro_coronel():
    def d(p, a, b):
        _caballo(p, 0, -b * .75, .85, "e6ddca", "7a7a72", .024)
        with mover(-a * .62, b * .3, .03):
            _pano(p, .3, .2, .006)
        tubo(p, [(-a * .62 - .16, -b * .6, .03), (-a * .62 - .16, b * .52, .03)], .008, "liso", "4a3020", 4)
    _cuadro("fm_cuadro_coronel", 1.05, 1.35, ("e8d8a8", "b8a878"), ("b89a5a", "8a6e3a"), "Col. Buckner at Austin, 1863", d)


def _pano(p, w, h, z=.012):
    """La bandera de Fort Mullet: siete franjas y una sola estrella."""
    for i in range(7):
        caja(p, (0, h * (.5 - (i + .5) / 7), 0), (w, h / 7, z), "liso", ROJO_T if i % 2 == 0 else BLANCO_T, 0)
    caja(p, (-w * .3, h * .5 - h * 2 / 7, z * .5), (w * .4, h * 4 / 7, z), "liso", AZUL_T, 0)
    extruir(p, estrella(h * .2, cx=-w * .3, cy=h * .5 - h * 2 / 7), z, z * 1.5, "liso", BLANCO_T, 0)


def fm_bandera():
    p = pieza("fm_bandera")
    _pano(p, 1.8, 1.1)
    tubo(p, [(-.98, .56, .01), (.98, .56, .01)], .018, "madera", TABLA_O, 6)


def _neon_txt(nombre, frase, alto, t):
    p = pieza(nombre)
    w = alto * .8 * len(frase)
    for y in (-alto * .42, alto * .42):
        caja(p, (0, y, .012), (w, .025, .024), "metal", NEGRO, .003)
    texto(p, frase, (0, 0, .05), alto, .03, "neon", t)


def fm_neon_low(): _neon_txt("fm_neon_low", "LOW & SLOW", .3, "ff6a30")
def fm_neon_bertha(): _neon_txt("fm_neon_bertha", "BIG BERTHA", .62, "ff4038")
def fm_neon_aire(): _neon_txt("fm_neon_aire", "ON AIR", .27, "ff4848")
def fm_neon_queues(): _neon_txt("fm_neon_queues", "NO QUEUES", .32, "ff7a40")


def _chapa(nombre, w, h, fondo, lineas, borde=None):
    p = pieza(nombre)
    caja(p, (0, 0, .012), (w, h, .024), "liso", borde or fondo, .006)
    if borde:
        caja(p, (0, 0, .022), (w - .06, h - .06, .02), "liso", fondo, .004)
    for f, y, alto, t in lineas:
        texto(p, f, (0, y, .038), alto, .012, "liso", t)
    return p


def fm_cartel_mullet(): _chapa("fm_cartel_mullet", 1.35, .85, AZUL_T, [("MULLET", .22, .22, AMARILLO), ("POWERED", -.05, .17, BLANCO_T), ("SINCE 1971", -.27, .11, AMARILLO)], AMARILLO)
def fm_cartel_tostadora(): _chapa("fm_cartel_tostadora", .74, .95, BLANCO_T, [("DO NOT", .3, .13, ROJO_T), ("TRUST", .1, .15, ROJO_T), ("THE TOASTER", -.12, .072, NEGRO)], "8a8578")


def _pasillo(nombre, a, b):
    p = _chapa(nombre, 1.7, .5, AZUL_T, [(a, .09, .19, AMARILLO), (b, -.14, .1, BLANCO_T)], BLANCO_T)
    with mover(0, 0, 0, ry=180):
        caja(p, (0, 0, .012), (1.64, .44, .03), "liso", AZUL_T, .004)
        texto(p, a, (0, .09, .032), .19, .012, "liso", AMARILLO)
        texto(p, b, (0, -.14, .032), .1, .012, "liso", BLANCO_T)
    for s in (-1, 1):
        tubo(p, [(s * .7, .25, 0), (s * .7, .42, 0)], .008, "metal", CROMO, 4)


def fm_pasillo_1(): _pasillo("fm_pasillo_1", "AISLE 1", "AMMO & SNACKS")
def fm_pasillo_2(): _pasillo("fm_pasillo_2", "AISLE 2", "MEAT & GAS")
def fm_pasillo_3(): _pasillo("fm_pasillo_3", "AISLE 3", "MULLET CARE")


def fm_mapa_hilos():
    p = pieza("fm_mapa_hilos")
    caja(p, (0, 0, .015), (2.5, 1.5, .03), "madera", "b98d52", .01)
    caja(p, (0, .0, .032), (1.9, 1.15, .008), "liso", "e4d8b4", 0)
    for c in ([(-.8, .1), (-.5, .45), (-.1, .38), (.1, .1), (-.2, -.2), (-.6, -.15)], [(.2, .3), (.6, .48), (.85, .2), (.6, -.1), (.3, -.05)], [(-.3, -.35), (.2, -.3), (.35, -.48), (-.2, -.5)]):
        extruir(p, c[::-1], .034, .04, "liso", "c4b483", 0)
    pts = [(-1.05, .58), (-.62, .5), (-.1, .56), (.45, .6), (1.0, .5), (1.08, .05), (.78, -.25), (1.0, -.6), (.3, -.58), (-.35, -.6), (-1.02, -.5), (-.9, 0), (-.25, .16), (.35, .22)]
    for i, (x, y) in enumerate(pts):
        with mover(x, y, .042, rz=rng.uniform(-9, 9)):
            caja(p, (0, 0, 0), (.19, .15, .006), "liso", BLANCO_T, 0)
            caja(p, (0, .01, .004), (.15, .1, .006), "liso", (AZUL_T, "5a5048", "7a2f28")[i % 3], 0)
        bola(p, (x, y + .06, .055), .012, "liso", ROJO_T, 6, 4)
    for i in range(len(pts)):
        for k in (3, 5):
            a, b = pts[i], pts[(i + k) % len(pts)]
            if i % 2 == 0 or k == 5 and i % 3 == 0:
                tubo(p, [(a[0], a[1] + .06, .056), (b[0], b[1] + .06, .058)], .004, "liso", "d02820", 3)
    texto(p, "IT WAS NO", (0, .02, .066), .2, .008, "liso", "c01f18")
    texto(p, "ACCIDENT", (0, -.22, .066), .2, .008, "liso", "c01f18")


# ------------------------------------------------------------------ cosas grandes

def fm_ahumador():
    """El ahumador de Brisket: un tanque negro con brasas dentro. La chimenea sube hasta el techo."""
    p = pieza("fm_ahumador")
    y, r = 1.02, .52
    rev(p, (-1.25, y, 0), "x", [(.0, 0), (r * .8, .02), (r, .1), (r, 2.4), (r * .8, 2.48), (.0, 2.5)], "metal", NEGRO, 22)
    for x in (-.02, -1.13, 1.13):
        rev(p, (x - .02, y, 0), "x", [(r + .018, 0), (r + .018, .04)], "metal", "3a3b40", 22)
    for x in (-.85, .85):
        for z in (-.3, .3):
            tubo(p, [(x, y - .4, z), (x * 1.06, 0, z * 1.3)], .045, "metal", NEGRO, 6)
    for x in (-.58, .56):  # tapas con manija
        tubo(p, [(x - .3, y + .12, r + .02), (x - .3, y + .12, r + .1), (x + .3, y + .12, r + .1), (x + .3, y + .12, r + .02)], .016, "metal", CROMO, 6)
        disco(p, (x, y + .3, r * .86), "z", .07, .05, "metal", "e0b040", 12)
    caja(p, (1.5, .72, 0), (.62, .66, .74), "metal", NEGRO, .02)  # hogar
    for i in range(4):
        caja(p, (1.33 + i * .115, .72, .375), (.07, .4, .012), "lampara", "ff6a1c", 0)
    caja(p, (0, y - .28, r + .17), (2.2, .04, .3), "madera", TABLA, .008)
    tubo(p, [(-.95, y + .4, 0), (-.95, 3.0, 0)], .14, "metal", NEGRO, 14)
    rev(p, (-.95, y + .46, 0), "y", [(.2, 0), (.2, .06), (.15, .1)], "metal", "3a3b40", 14)


def fm_chimenea_negra():
    p = pieza("fm_chimenea_negra")
    tubo(p, [(0, -.6, 0), (0, 2.2, 0)], .15, "metal", NEGRO, 14)
    for y in (.5, 1.4):
        rev(p, (0, y, 0), "y", [(.165, 0), (.165, .05)], "metal", "3a3b40", 14)
    rev(p, (0, 2.32, 0), "y", [(.27, 0), (.02, .16)], "metal", NEGRO, 14)
    for a in range(3):
        c, s = math.cos(a * 2.1) * .13, math.sin(a * 2.1) * .13
        tubo(p, [(c, 2.15, s), (c * 1.3, 2.34, s * 1.3)], .012, "metal", NEGRO, 4)


def fm_carne():
    p = pieza("fm_carne")
    tubo(p, [(-1.7, 0, .35), (1.7, 0, .35)], .022, "metal", CROMO, 8)
    for x in (-1.6, 0, 1.6):
        tubo(p, [(x, 0, .35), (x, .1, .0)], .014, "metal", NEGRO, 5)
    for i in range(7):
        x = -1.45 + i * .48
        e = rng.uniform(.88, 1.12)
        tubo(p, [(x, .02, .35), (x, -.12, .35)], .008, "metal", CROMO, 5)
        tubo(p, [(x, -.1, .35), (x, -.2, .35), (x, -.4 * e, .36), (x, -.56 * e, .35), (x, -.66 * e, .35)], [.03, .085, .13, .1, .02], "liso", varia("a3322a", .1), 11)
        tubo(p, [(x + .05, -.18, .4), (x + .075, -.38 * e, .43), (x + .05, -.57 * e, .4)], [.04, .07, .035], "liso", "ecdcc4", 8)


def fm_mesa_salsas():
    p = pieza("fm_mesa_salsas")
    for i in range(4):
        caja(p, (0, .84, -.3 + i * .2), (1.7, .06, .19), "tabla", varia(TABLA, .12), .008, .6)
    for sx in (-1, 1):
        for sz in (-1, 1):
            caja(p, (sx * .75, .4, sz * .3), (.09, .82, .09), "madera", TABLA_O, .01)
    caja(p, (0, .72, .3), (1.5, .1, .04), "madera", TABLA_O, .008)
    caja(p, (-.45, .885, .05), (.62, .03, .36), "madera", "b98d52", .012)
    bola(p, (-.45, .94, .05), .13, "liso", "8a3a20", 12, 7)
    for i, t in enumerate((ROJO_T, "e0a020", "5a2412", ROJO_T, "2c5a30")):
        x = .12 + i * .11
        rev(p, (x, .87, -.08 + .05 * (i % 2)), "y", [(.035, 0), (.035, .12), (.013, .16), (.013, .2)], "liso", t, 8)
        rev(p, (x, 1.07, -.08 + .05 * (i % 2)), "y", [(.017, 0), (.017, .025)], "liso", BLANCO_T, 7)
    with mover(.05, .895, .22, ry=20):
        caja(p, (.12, 0, 0), (.24, .008, .07), "metal", CROMO, .002)
        caja(p, (-.07, .004, .0), (.14, .024, .03), "madera", TABLA_O, .005)


def fm_lena_grande():
    p = pieza("fm_lena_grande")
    for f in range(6):
        for i in range(9 if f % 2 == 0 else 8):
            z = -.72 + i * .18 + (0 if f % 2 == 0 else .09)
            y = .1 + f * .157
            r = rng.uniform(.076, .09)
            tubo(p, [(-.36, y, z), (.36, y, z)], r, "madera", varia("5a3c26", .15), 7, tapas=False)
            for s in (-1, 1):
                disco(p, (s * .362, y, z), "x", r * .97, .01, "liso", varia("d8ac6a", .1), 7)
    for s in (-1, 1):
        caja(p, (0, .55, s * .86), (.7, 1.1, .06), "madera", TABLA_O, .01)
    caja(p, (0, 1.12, 0), (.86, .05, 1.9), "chapa_techo", "8a4a34", .004)


def fm_portico_v8():
    """Pórtico amarillo con el V8 de repuesto colgado de una cadena."""
    p = pieza("fm_portico_v8")
    for sx in (-1, 1):
        tubo(p, [(sx * 1.25, .05, 0), (sx * 1.25, 2.9, 0)], .055, "pintura", AMARILLO, 8)
        caja(p, (sx * 1.25, .06, 0), (.12, .1, 1.3), "pintura", AMARILLO, .012)
        for sz in (-1, 1):
            tubo(p, [(sx * 1.25, .1, sz * .55), (sx * 1.25, 1.0, 0)], .035, "pintura", AMARILLO, 6)
            disco(p, (sx * 1.25, .05, sz * .6), "x", .06, .05, "liso", NEGRO, 10)
    caja(p, (0, 2.95, 0), (2.8, .18, .14), "metal", NEGRO, .012)
    caja(p, (0, 2.75, 0), (.2, .24, .16), "pintura", ROJO_T, .02)
    tubo(p, [(0, 2.65, 0), (0, 1.75, 0)], .016, "metal", CROMO, 5)
    for s in (-1, 1):
        tubo(p, [(0, 1.76, 0), (s * .32, 1.4, 0)], .012, "metal", CROMO, 5)
    with mover(0, 1.02, 0, ry=25):
        caja(p, (0, 0, 0), (.8, .34, .36), "metal", "55585e", .03)
        caja(p, (0, -.22, 0), (.72, .14, .26), "metal", NEGRO, .03)
        for s in (-1, 1):
            with mover(0, .2, s * .2, rx=s * 42):
                caja(p, (0, 0, 0), (.76, .2, .2), "metal", "6a6d74", .02)
                caja(p, (0, .14, 0), (.72, .09, .17), "pintura", ROJO_T, .025)
            for i in range(4):
                x = -.28 + i * .18
                tubo(p, [(x, .12, s * .3), (x + .02, .02, s * .42), (x + .1, -.12, s * .42)], .026, "metal", CROMO, 6)
        rev(p, (0, .26, 0), "y", [(.08, 0), (.08, .1), (.2, .12), (.2, .2), (.05, .22)], "metal", CROMO, 16)
        disco(p, (.44, -.05, 0), "x", .13, .04, "metal", CROMO, 14)
        for k in range(5):
            with mover(.5, .1, 0, rx=k * 72):
                caja(p, (0, .13, 0), (.02, .2, .07), "metal", AMARILLO, .004)


def fm_ruedas_grandes():
    """Dos ruedas de tractor, de repuesto: una tumbada y otra apoyada encima de la pared."""
    p = pieza("fm_ruedas_grandes")

    def rueda():
        rev(p, (0, -.24, 0), "y", [(.3, 0), (.62, .0), (.72, .06), (.72, .42), (.62, .48), (.3, .48)], "liso", "232225", 24)
        rev(p, (0, -.2, 0), "y", [(.02, .1), (.26, .1), (.33, .0), (.33, .4), (.26, .3), (.02, .3)], "pintura", AMARILLO, 18)
        for i in range(18):
            for s in (-1, 1):
                with mover(0, 0, 0, ry=i * 20 + (10 if s > 0 else 0)):
                    with mover(.735, s * .12, 0, rx=s * 28):
                        caja(p, (0, 0, 0), (.06, .26, .07), "liso", "1b1a1c", .008)
    with mover(0, .25, .1):
        rueda()
    with mover(.12, .76, -.02, ry=20):
        rueda()


def fm_marca_suelo():
    p = pieza("fm_marca_suelo")
    for s in (-1, 1):
        caja(p, (s * 2.3, .004, 0), (.12, .008, 7.0), "liso", AMARILLO, 0)
        caja(p, (0, .004, s * 3.45), (4.6, .008, .12), "liso", AMARILLO, 0)


def fm_chimenea_piedra():
    """Hogar de piedra con las brasas encendidas, repisa y los sables cruzados."""
    p = pieza("fm_chimenea_piedra")
    y = 0
    for f in range(11):
        h = .27
        xs = [-.9, -.5, -.05, .4, .9] if f % 2 == 0 else [-.9, -.65, -.25, .2, .62, .9]
        for a, b in zip(xs, xs[1:]):
            if f < 4 and b > -.5 and a < .5:
                continue
            q = rng.uniform(-.03, .03)
            caja(p, ((a + b) / 2, y + h / 2, .3 + q / 2), (b - a - .012, h - .012, .6 + q), "hormigon", varia("b8ae9c", .16), .025)
        y += h
    for s in (-1, 1):
        for f in range(4):
            caja(p, (s * .71, .135 + f * .27, .32), (.4, .258, .64), "hormigon", varia("a99f8e", .16), .025)
    caja(p, (0, .55, .05), (1.1, 1.1, .1), "liso", "17130f", 0)
    caja(p, (0, .03, .62), (2.0, .06, .7), "hormigon", "8f877a", .02)
    caja(p, (0, 1.16, .36), (2.1, .11, .8), "madera", TABLA_O, .02)
    for i in range(4):
        with mover(-.24 + i * .16, .14 + .05 * (i % 2), .32, ry=(-30, 20, -10, 35)[i]):
            tubo(p, [(-.24, 0, 0), (.24, 0, 0)], .05, "liso", "2a1a12", 7)
    for i in range(6):
        x = -.27 + i * .11
        tubo(p, [(x, .14, .32), (x + .02, .3, .33), (x - .01, .44 + .1 * math.sin(i * 2), .32)], [.06, .05, .003], "lampara", ("ff8a28", "ffc050")[i % 2], 6)
    for s in (-1, 1):
        with mover(0, 1.55, .62, rz=s * 32):
            tubo(p, [(-.42, 0, 0), (.0, .03, 0), (.36, 0, 0)], [.004, .014, .014], "metal", CROMO, 5)
            tubo(p, [(.36, 0, 0), (.5, -.01, 0)], .02, "metal", ORO, 6)


def fm_arana():
    """Araña de rueda de carro, colgada: origen en el techo."""
    p = pieza("fm_arana")
    y = -.72
    rev(p, (0, y - .05, 0), "y", [(.66, 0), (.78, 0), (.78, .1), (.66, .1), (.66, 0)], "madera", TABLA_O, 22)
    disco(p, (0, y, 0), "y", .12, .14, "madera", TABLA_O, 10)
    for i in range(8):
        a = i * math.pi / 4
        c, s = math.cos(a), math.sin(a)
        tubo(p, [(c * .1, y, s * .1), (c * .68, y, s * .68)], .026, "madera", TABLA, 5)
        if i % 2 == 0:
            tubo(p, [(c * .72, y + .04, s * .72), (0, 0, 0)], .01, "metal", NEGRO, 4)
        rev(p, (c * .72, y + .05, s * .72), "y", [(.05, 0), (.03, .02), (.025, .12), (.0, .12)], "liso", HUESO, 7)
        bola(p, (c * .72, y + .2, s * .72), .026, "lampara", "ffcf70", 7, 5)


def fm_cuero():
    p = pieza("fm_cuero")
    c = [(-1.25, .62), (-.95, .5), (-.6, .6), (-.1, .5), (.4, .58), (.85, .5), (1.2, .7), (1.32, .5), (1.05, .2), (1.35, .1), (1.38, -.12), (1.05, -.2), (1.28, -.55), (1.1, -.68), (.8, -.45), (.3, -.55), (-.2, -.46),
         (-.65, -.58), (-.98, -.46), (-1.3, -.62), (-1.38, -.42), (-1.12, -.1), (-1.15, .15), (-1.4, .42)]
    with mover(0, 0, 0, rx=-90):
        extruir(p, c, .004, .016, "liso", "e9e2d2", 0)
        for x, y, r, e in ((-.6, .15, .26, 1.4), (.35, -.12, .3, 1.2), (.75, .28, .14, 1.5), (-.15, -.3, .13, 1.3), (-.95, -.28, .12, 1.0), (.05, .32, .12, 1.7)):
            extruir(p, [(x + r * e * math.cos(i * .57) * (1 + .15 * math.sin(i * 2.2)), y + r * .7 * math.sin(i * .57)) for i in range(11)], .016, .02, "liso", "2c2420", 0)


def fm_gondola():
    """Góndola alta de Wholestock, llena. Una cara (contra la pared o espalda con espalda)."""
    p = pieza("fm_gondola")
    for s in (-1, 1):
        for z in (.05, .5):
            caja(p, (s * 1.17, 1.15, z), (.06, 2.3, .05), "pintura", "d8742a", .004)
    caja(p, (0, 1.15, .02), (2.34, 2.2, .02), "metal", "6a6f78", 0)
    tonos = ["c0392b", "2f6db0", "e0a02c", "3f8f4f", "e8e0cc", "7a3f8a", "2aa0a0", "d8602c"]
    for k in range(4):
        y = .22 + k * .55
        caja(p, (0, y, .28), (2.3, .04, .5), "metal", "5a5f68", 0)
        caja(p, (0, y, .535), (2.3, .075, .02), "pintura", "2f4f9a", 0)
        x = -1.1
        while x < 1.0:
            t, an, al, n = rng.choice(tonos), rng.uniform(.13, .19), rng.uniform(.2, .36), rng.randint(2, 3)
            for i in range(n):
                if x + an > 1.13:
                    x = 9
                    break
                caja(p, (x + an / 2, y + .02 + al / 2, .36), (an - .012, al, .26), "liso", varia(t, .06), 0)
                caja(p, (x + an / 2, y + .02 + al * .55, .492), (an - .012, al * .3, .006), "liso", BLANCO_T if t != "e8e0cc" else ROJO_T, 0)
                x += an
            x += .025


def fm_municion():
    p = pieza("fm_municion")
    for x, y, z in ((-.45, 0, 0), (.45, 0, .02), (0, .42, 0)):
        with mover(x, y + .2, z, ry=rng.uniform(-4, 4)):
            caja(p, (0, 0, 0), (.86, .4, .6), "pintura", "4a5230", .015)
            for s in (0, 180):
                with mover(0, 0, 0, ry=s):
                    texto(p, ".44 & MORE", (0, .06, .305), .1, .01, "liso", AMARILLO)
                    texto(p, "AMMO", (0, -.09, .305), .12, .01, "liso", AMARILLO)
            caja(p, (0, .15, 0), (.875, .04, .615), "pintura", "363d22", .006)
    extruir(p, estrella(.1, cy=.98), -.02, .02, "liso", AMARILLO, .004)


def fm_caja_ws():
    p = pieza("fm_caja_ws")
    caja(p, (0, .46, 0), (2.2, .92, .72), "pintura", "6f7a80", .015)
    caja(p, (0, .94, 0), (2.3, .06, .82), "metal", NEGRO, .012)
    with mover(-.25, .55, .37):
        caja(p, (0, 0, 0), (.86, .34, .02), "liso", NEGRO, .006)
        texto(p, "SOLD OUT", (0, .0, .014), .13, .01, "liso", BLANCO_T)
    with mover(.6, .97, -.05):
        caja(p, (0, .1, 0), (.44, .2, .4), "metal", "35302c", .02)
        with mover(0, .22, -.02, rx=-28):
            caja(p, (0, .06, 0), (.4, .22, .1), "metal", ORO, .02)
        for i in range(3):
            for j in range(4):
                disco(p, (-.13 + j * .085, .215, .17 - i * .055), "y", .018, .02, "liso", BLANCO_T, 7)


def fm_mesa_radio():
    """La mesa de Earl: seis equipos apilados, el micrófono y el teléfono rojo."""
    p = pieza("fm_mesa_radio")
    for i in range(3):
        caja(p, (0, .75, -.24 + i * .24), (3.5, .05, .23), "tabla", varia(TABLA_O, .12), .006, .6)
    for x in (-1.6, -.1, 1.6):
        for z in (-.27, .27):
            caja(p, (x, .37, z), (.1, .74, .08), "madera", TABLA_O, .01)

    def equipo(x, y, t, an=.6):
        with mover(x, y, -.05, ry=rng.uniform(-3, 3)):
            caja(p, (0, .18, 0), (an, .35, .42), "pintura", t, .018)
            caja(p, (0, .25, .213), (an * .5, .12, .012), "lampara", "e8d890", 0)
            tubo(p, [(.05, .2, .222), (.09, .3, .222)], .004, "liso", ROJO_T, 3)
            for k in range(4):
                disco(p, (-an * .36 + k * an * .24, .09, .22), "z", .028, .03, "liso", NEGRO, 9)
            for k in (-1, 1):
                disco(p, (k * an * .38, .25, .215), "z", .035, .02, "metal", CROMO, 9)
    for x, y, t, an in ((-1.3, .775, "33483a", .66), (-.6, .775, "4f6638", .6), (-1.2, 1.13, "5a7040", .6), (-.62, 1.13, "2f4448", .56), (1.15, .775, "4a3428", .6)):
        equipo(x, y, t, an)
    rev(p, (.12, .775, .1), "y", [(.08, 0), (.08, .02), (.015, .03)], "metal", NEGRO, 12)
    tubo(p, [(.12, .78, .1), (.12, 1.0, .1), (.12, 1.05, .15)], .01, "metal", CROMO, 6)
    bola(p, (.12, 1.08, .18), .045, "metal", CROMO, 10, 7)
    caja(p, (.52, .81, .08), (.2, .07, .18), "liso", ROJO_T, .02)
    tubo(p, [(.41, .88, .08), (.45, .9, .08), (.59, .9, .08), (.63, .88, .08)], [.03, .018, .018, .03], "liso", ROJO_T, 7)


def fm_sombrero():
    """El sombrero que te ofrece Dwayne: ponérselo es unirse."""
    p = pieza("fm_sombrero")
    t = "ece6d8"
    n = 20
    for i in range(n):  # ala levantada a los lados
        a, b = i * 2 * math.pi / n, (i + 1) * 2 * math.pi / n
        f = lambda q, r: (math.sin(q) * r * .82, .02 + (r - .11) * .55 * abs(math.sin(q)) ** 2, math.cos(q) * r * 1.05)
        tubo(p, [f(a, .2), f(b, .2)], .009, "liso", t, 5)
    rev(p, (0, .012, 0), "y", [(.0, 0), (.17, .0), (.185, .008), (.17, .014), (.0, .014)], "liso", t, 22)
    rev(p, (0, .02, 0), "y", [(.112, 0), (.108, .06), (.095, .12), (.06, .135), (.0, .115)], "liso", t, 16)
    rev(p, (0, .024, 0), "y", [(.116, 0), (.114, .026)], "liso", ROJO_T, 16)
    extruir(p, estrella(.022, cy=.037), .112, .12, "metal", ORO, 0)


# ------------------------------------------------------------------ lo que va suelto en la aldea

def fm_torre():
    """La torre de Rhonda: puesto de caza con techo, a cinco metros."""
    p = pieza("fm_torre")
    h = 4.6
    for sx in (-1, 1):
        for sz in (-1, 1):
            tubo(p, [(sx * 1.45, 0, sz * 1.45), (sx * 1.05, h, sz * 1.05), (sx * 1.05, h + 2.3, sz * 1.05)], .09, "madera", TABLA_O, 7)
    for y0, y1 in ((.3, 2.2), (2.3, 4.3)):
        a, b = 1.45 - .4 * y0 / h, 1.45 - .4 * y1 / h
        for s in (-1, 1):
            tubo(p, [(-a, y0, s * a), (b, y1, s * b)], .045, "madera", TABLA, 5)
            tubo(p, [(s * a, y0, a), (s * b, y1, -b)], .045, "madera", TABLA, 5)
    for i in range(9):
        caja(p, (0, h, -1.12 + i * .28), (2.5, .06, .27), "tabla", varia(TABLA, .15), .006, .6)
    for i in range(3):
        for s in (-1, 1):
            y = h + .2 + i * .3
            caja(p, (0, y, s * 1.1), (2.3, .26, .04), "tabla", varia(TABLA, .15), .006, .6)
            caja(p, (s * 1.1, y, 0), (.04, .26, 2.3), "tabla", varia(TABLA, .15), .006, .6)
    for s in (-1, 1):
        with mover(0, h + 2.55, s * .68, rx=s * 24):
            caja(p, (0, 0, 0), (2.9, .05, 1.55), "chapa_techo", "6a4a38", .004)
    for s in (-1, 1):
        tubo(p, [(s * .26, 0, 2.2), (s * .26, h + .1, 1.2)], .04, "madera", TABLA_O, 5)
    for i in range(13):
        q = (i + 1) / 14
        tubo(p, [(-.27, h * q, 2.2 - q), (.27, h * q, 2.2 - q)], .026, "madera", TABLA, 5)
    with mover(0, h + .75, 1.16, esc=1.3):
        _calavera(p)
    rev(p, (-.8, h + 1.0, -1.0), "z", [(.12, -.25), (.16, .1), (.0, .1)], "metal", NEGRO, 12)
    disco(p, (-.8, h + 1.0, -1.26), "z", .11, .02, "neon", "fff0c0", 12)


def fm_mastil():
    """El mástil de Papaw FM: celosía de 13 m con parabólica, antenas caseras y luz roja."""
    p = pieza("fm_mastil")
    H = 13.0
    q = lambda i, y: (math.cos(i * 2.094 + .52) * (.62 - .42 * y / H), y, math.sin(i * 2.094 + .52) * (.62 - .42 * y / H))
    caja(p, (0, .1, 0), (1.7, .2, 1.7), "hormigon", "9a948a", .03)
    for i in range(3):
        tubo(p, [q(i, .1), q(i, H)], .04, "oxido", "a8483a", 5)
    n = 13
    for k in range(n):
        y0, y1 = .3 + k * (H - .4) / n, .3 + (k + 1) * (H - .4) / n
        t = "c0b8aa" if k % 2 else "b03a2c"
        for i in range(3):
            tubo(p, [q(i, y0), q((i + 1) % 3, y1)], .02, "pintura", t, 4)
            tubo(p, [q(i, y1), q((i + 1) % 3, y1)], .02, "pintura", t, 4)
    tubo(p, [(0, H - .2, 0), (0, H + 1.6, 0)], .025, "metal", CROMO, 5)
    bola(p, (0, H + 1.65, 0), .09, "neon", "ff3020", 8, 6)
    with mover(.1, 8.2, .4, ry=20, rx=-20):  # parabólica
        rev(p, (0, 0, .15), "z", [(.0, 0), (.4, .07), (.75, .24), (.95, .42), (.96, .4), (.75, .2), (.4, .03), (.0, -.04)], "pintura", "d6d2c4", 20)
        for a in range(3):
            tubo(p, [(.85 * math.cos(a * 2.1), .85 * math.sin(a * 2.1), .5), (0, 0, 1.0)], .014, "metal", CROMO, 4)
        bola(p, (0, 0, 1.02), .07, "metal", NEGRO, 8, 5)
    for y, g in ((10.6, 60), (6.0, 200)):  # antenas de tele
        with mover(0, y, 0, ry=g):
            tubo(p, [(0, 0, .2), (0, 0, 1.7)], .018, "metal", CROMO, 5)
            for i in range(6):
                w = .55 - i * .06
                tubo(p, [(-w, 0, .45 + i * .23), (w, 0, .45 + i * .23)], .01, "metal", CROMO, 4)


def fm_molino():
    """Molino de viento de rancho, con la cola en rojo."""
    p = pieza("fm_molino")
    H = 7.5
    e = lambda y: 1.0 - .82 * y / H
    for sx in (-1, 1):
        for sz in (-1, 1):
            tubo(p, [(sx, 0, sz), (sx * .18, H, sz * .18)], .05, "madera", TABLA_O, 5)
    for k in range(5):
        y0, y1 = k * 1.45 + .2, k * 1.45 + 1.6
        a, b = e(y0), e(y1)
        for s in (-1, 1):
            tubo(p, [(-a, y0, s * a), (b, y1, s * b)], .025, "madera", TABLA, 4)
            tubo(p, [(s * a, y0, -a), (s * b, y1, b)], .025, "madera", TABLA, 4)
            tubo(p, [(-b, y1, s * b), (b, y1, s * b)], .025, "madera", TABLA, 4)
            tubo(p, [(s * b, y1, -b), (s * b, y1, b)], .025, "madera", TABLA, 4)
    tubo(p, [(0, H + .15, -.3), (0, H + .15, .5)], .06, "metal", "6a6d74", 8)
    for i in range(16):
        with mover(0, H + .15, .5, rz=i * 22.5):
            with mover(0, .75, 0, ry=28):
                extruir(p, [(-.06, -.45), (.06, -.45), (.15, .45), (-.15, .45)], -.006, .006, "metal", varia("b9bcc0", .1), 0)
    rev(p, (0, H + .15, .49), "z", [(1.16, 0), (1.18, 0), (1.18, .02), (1.16, .02), (1.16, 0)], "metal", "8a8d92", 24)
    tubo(p, [(0, H + .15, -.3), (0, H + .15, -1.3)], .025, "metal", "6a6d74", 5)
    with mover(0, H + .15, -1.7, ry=90):
        extruir(p, [(-.5, -.32), (.4, -.12), (.4, .12), (-.5, .32)], -.01, .01, "pintura", ROJO_T, 0)
    rev(p, (1.9, 0, 0), "y", [(.85, 0), (.88, .6), (.8, .6), (.8, .5), (.0, .5)], "metal", "8a8d92", 20)


def fm_mesa_picnic():
    p = pieza("fm_mesa_picnic")
    for i in range(4):
        caja(p, (0, .76, -.33 + i * .22), (2.0, .05, .2), "tabla", varia(TABLA, .15), .006, .6)
    for s in (-1, 1):
        for k in (0, 1):
            caja(p, (0, .45, s * (.72 + k * .16)), (2.0, .045, .15), "tabla", varia(TABLA, .15), .006, .6)
        caja(p, (s * .75, .42, 0), (.07, .08, 1.7), "madera", TABLA_O, .008)
        for z in (-1, 1):
            tubo(p, [(s * .75, .74, z * .25), (s * .75, 0, z * .62)], .045, "madera", TABLA_O, 5)


TODAS = [v for k, v in list(globals().items()) if k.startswith("fm_") and callable(v)]
if __name__ == "__main__":
    hacer(TODAS, suelo=(fm_torre, fm_molino, fm_mesa_picnic, fm_ruedas_grandes), economia=(fm_gondola,))
