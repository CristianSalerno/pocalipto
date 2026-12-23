# PIEZAS DE LOS PUEBLOS: garages (paredes y techo por separado, para poder esconder el techo), sus portones,
# el armario de guardado y lo que hace que un lugar parezca habitado. Salen en assets/pueblos/.
#   Blender --background --python piezas_pueblos.py [-- <repo> solo=nombre,nombre]
# Los garages tienen el origen en el medio del portón, a ras del suelo; el edificio va hacia -Z.
import os
import sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "casas"))
from taller_casas import *  # noqa: E402,F401,F403

T.SALIDA = os.path.join(REPO, "assets", "pueblos")
G = .16  # grueso de las paredes


def muros(p, an, fo, al, pan, pal, mat, tinte, zocalo=None, g=G):
    """Cuatro paredes con el hueco del portón. an y fo son por dentro."""
    x = an / 2 + g / 2
    y0 = .5 if zocalo else 0
    h = al - y0
    for s in (-1, 1):
        caja(p, (s * x, y0 + h / 2, -fo / 2 - g / 2), (g, h, fo + g * 2), mat, varia(tinte, .06), .01, .9)
        lado = (an - pan) / 2 + g
        cx = s * (pan / 2 + lado / 2)
        caja(p, (cx, y0 + h / 2, -g / 2 + .002), (lado, h, g), mat, varia(tinte, .05), .01, .9)
        if zocalo:
            caja(p, (s * x, y0 / 2, -fo / 2 - g / 2), (g + .06, y0, fo + g * 2 + .04), zocalo, varia(BLANCO, .06), .012, .9)
            caja(p, (cx, y0 / 2, -g / 2 + .02), (lado, y0, g + .04), zocalo, varia(BLANCO, .06), .012, .9)
    caja(p, (0, y0 + h / 2, -fo - g * 1.5 + .002), (an, h, g), mat, varia(tinte, .05), .01, .9)
    if zocalo:
        caja(p, (0, y0 / 2, -fo - g * 1.5), (an, y0, g + .05), zocalo, varia(BLANCO, .06), .012, .9)
    if al - pal > .03:
        caja(p, (0, (al + pal) / 2, -g / 2 + .002), (pan, al - pal, g), mat, varia(tinte, .05), .01, .9)


def marco(p, pan, pal, mat, tinte, w=.1, g=G):
    for s in (-1, 1):
        caja(p, (s * (pan / 2 + w / 2 - .02), pal / 2, .015), (w, pal + .04, .07), mat, varia(tinte, .08), .008, .8)
    caja(p, (0, pal + w / 2 - .02, .015), (pan + w * 2, w, .07), mat, varia(tinte, .08), .008, .8)


def piso(p, an, fo, g=G):
    caja(p, (0, .0, -fo / 2 - g / 2), (an + .02, .06, fo + g), "hormigon", "a5a196", .004, .8)
    for k in range(4):  # manchas de aceite
        disco(p, (rng.uniform(-an * .25, an * .25), .033, -rng.uniform(1.2, fo - 1.2)), "y", rng.uniform(.14, .36), .003, "liso", "35312c", 12)


def rampa(p, pan):
    extruir_x = [(0, .0), (.75, -.02), (.75, .01), (0, .035)]
    with mover(0, 0, 0, ry=-90):
        extruir(p, extruir_x, -pan / 2, pan / 2, "hormigon", HORMIGON, .004)


def dos_aguas(p, an, fo, al, sube, mat_t, tinte_t, mat_f, tinte_f, vuelo=.35, g=G):
    """Techo a dos aguas con la cumbrera a lo largo, y sus frontones."""
    m = an / 2 + g
    for z in (-g, -fo - g * 2 + .002):
        extruir(p, [(-m, al), (m, al), (0, al + sube)], z, z + g, mat_f, tinte_f, .006)
    largo = fo + g * 2 + vuelo * 2
    a = math.degrees(math.atan2(sube, m))
    hip = math.hypot(m, sube) + vuelo
    for s in (-1, 1):
        with mover(0, al + sube, -fo / 2 - g, rz=-s * a):
            with mover(s * hip / 2, .035, 0):
                caja(p, (0, 0, 0), (hip, .035, largo), "madera", varia(MADERA2, .1), .004, .9)
                if mat_t == "chapa":
                    chapa_ondulada(p, hip + .04, largo + .08, "chapa_techo", tinte_t, .15, .02, 0, 2)
                else:
                    for i in range(5):
                        with mover(-hip / 2 * s + s * (i + .5) * hip / 5, .035, 0, rz=s * 2):
                            caja(p, (0, 0, 0), (hip / 5 + .06, .025, largo + .06), mat_t, varia(tinte_t, .1), .005, .8)
        with mover(0, al + sube + .06, -fo / 2 - g, rz=-s * a):
            caja(p, (s * .11, .02, 0), (.24, .02, largo + .1), "oxido", OXIDO, .003, .9)


# ---------------------------------------------------------------- garages

def garage_casa_paredes():
    p = pieza("garage_casa_paredes")
    muros(p, 4.4, 6.6, 2.6, 3.0, 2.3, "revoque", "d9cba6", "ladrillo")
    marco(p, 3.0, 2.3, "pintura", VERDE)
    piso(p, 4.4, 6.6)
    rampa(p, 3.0)
    caja(p, (-2.05, 1.75, .03), (.1, .16, .1), "metal", GRIS, .006)          # farolito
    bola(p, (-2.05, 1.62, .1), .07, "lampara", "ffe8b0", 10, 6)
    for s in (-1, 1):                                                     # ventanas de costado
        x = s * (2.2 + G / 2)
        caja(p, (x, 1.75, -4.6), (G + .05, .62, .92), "pintura", BLANCO, .008)
        caja(p, (x, 1.75, -4.6), (G + .062, .48, .78), "liso", "20262a", .002)
        for d in (-1, 1):
            caja(p, (x + d * (G / 2 + .035), 1.75, -4.6), (.02, .48, .05), "pintura", BLANCO, .003)


def garage_casa_techo():
    p = pieza("garage_casa_techo")
    dos_aguas(p, 4.4, 6.6, 2.6, 1.15, "chapa", "8a5a40", "tabla", varia("c9b98f", .02))
    with mover(0, 3.15, .012):
        extruir(p, estrella(.2), 0, .03, "pintura_roja", ROJO, .004)


def garage_chapa_paredes():
    """Una cochera de chapa soldada, de las que aparecían en cualquier patio."""
    p = pieza("garage_chapa_paredes")
    an, fo, al, pan, pal = 3.6, 6.2, 2.3, 2.9, 2.1
    g = .06
    piso(p, an, fo, G)
    for s in (-1, 1):
        x = s * (an / 2 + G / 2)
        with mover(x, al / 2, -fo / 2 - G, rz=90, ry=0):
            chapa_ondulada(p, al, fo + G * 2, "chapa_techo", varia("8f9a8a" if s > 0 else "9a7a5a", .06), .15, .02, 0, 3)
        for z in (-.05, -fo / 3, -fo * 2 / 3, -fo - G * 1.5):
            caja(p, (x - s * .04, al / 2, z), (g, al, g), "oxido", OXIDO, .004, .8)
        caja(p, (s * (pan / 2 + (an - pan) / 4 + G / 2), al / 2, -.05), ((an - pan) / 2 + G, al, .04), "oxido", varia(OXIDO, .1), .004, .7)
        caja(p, (x - s * .04, al - .04, -fo / 2 - G), (g, g, fo + G * 2), "oxido", OXIDO, .004, .8)
    with mover(0, al / 2, -fo - G * 1.5, rx=90, ry=0):
        with mover(0, 0, 0, ry=90):
            chapa_ondulada(p, al, an + G * 2, "chapa_techo", "7f8f95", .15, .02, 0, 2)
    caja(p, (0, (al + pal) / 2, -.05), (pan, al - pal, .05), "oxido", OXIDO, .004, .8)
    caja(p, (1.62, 1.2, .0), (.26, .5, .012), "chapa_techo", "b98a4a", .002)   # parche
    rampa(p, pan)


def garage_chapa_techo():
    p = pieza("garage_chapa_techo")
    with mover(0, 2.42, -3.26, rx=1.6):
        chapa_ondulada(p, 4.1, 6.9, "chapa_techo", "a06a48", .15, .02, .03, 4)
        for z in (-2.9, -.9, 1.1, 2.9):
            caja(p, (0, -.05, z), (3.9, .05, .05), "oxido", OXIDO, .004, .8)
    with mover(1.1, 2.55, -4.4):
        rev(p, (0, 0, 0), "y", [(.32, .0), (.34, .1), (.2, .14), (.17, .05), (.3, .0)], "brea", "3a3735", 14)  # rueda para que no se vuele
    caja(p, (-.9, 2.52, -2.0), (.4, .1, .2), "ladrillo", BLANCO, .008)


def garage_coop_paredes():
    """Un box de cooperativa: ladrillo, techo plano de losa y el número pintado."""
    p = pieza("garage_coop_paredes")
    muros(p, 3.78, 6.6, 2.7, 3.0, 2.3, "ladrillo", BLANCO)
    marco(p, 3.0, 2.3, "oxido", OXIDO, .08)
    piso(p, 3.78, 6.6)
    rampa(p, 3.0)
    disco(p, (0, 2.51, .012), "z", .15, .016, "pintura", CREMA, 18)
    caja(p, (0, 2.42, -3.0), (.05, .05, 6.4), "metal", GRIS, .004)


def garage_coop_techo():
    p = pieza("garage_coop_techo")
    caja(p, (0, 2.79, -3.4), (4.12, .18, 7.3), "hormigon", HORMIGON, .012, .9)
    caja(p, (0, 2.9, -3.42), (4.1, .05, 7.0), "brea", "4a4643", .008, .8)
    for k in range(4):
        caja(p, (rng.uniform(-1.4, 1.4), 2.932, -rng.uniform(.9, 6)), (rng.uniform(.5, 1.1), .02, rng.uniform(.6, 1.6)), "brea", varia("38342f", .2), .004)
    rev(p, (1.3, 2.9, -5.6), "y", [(.09, 0), (.09, .5), (.15, .52), (.02, .62)], "oxido", OXIDO, 10)


def garage_galpon_paredes():
    p = pieza("garage_galpon_paredes")
    an, fo, al, pan, pal = 7.0, 10.0, 3.4, 4.0, 3.0
    muros(p, an, fo, al, pan, pal, "madera", "9a8468")
    marco(p, pan, pal, "madera", MADERA2, .16)
    caja(p, (0, .0, -fo / 2 - G / 2), (an, .04, fo + G), "tierra", "a08c70", .004, .9)
    for s in (-1, 1):
        for z in (-.1, -3.4, -6.8, -10.2):
            caja(p, (s * (an / 2 + G + .05), al / 2, z), (.12, al, .18), "madera", varia(MADERA2, .1), .01, .8)
            caja(p, (s * (an / 2 - .07), al / 2, z - (.15 if z > -1 else 0)), (.16, al, .16), "madera", varia(MADERA2, .1), .01, .8)
        with mover(s * (an / 2 + G + .02), 1.5, -5, rx=0):
            for k in range(3):
                caja(p, (0, rng.uniform(-1, 1), rng.uniform(-4, 4)), (.05, .9, .2), "tabla", varia("c0ab84", .2), .005)


def garage_galpon_techo():
    p = pieza("garage_galpon_techo")
    dos_aguas(p, 7.0, 10.0, 3.4, 2.1, "chapa", "8f5c42", "madera", "93805f", .5)
    caja(p, (0, 4.35, .02), (1.1, .9, .06), "madera", varia(MADERA2, .1), .008, .8)
    caja(p, (0, 4.35, .055), (.94, .76, .03), "tabla", "a8261c", .005, .8)
    for z in (-2.5, -5, -7.5):
        caja(p, (0, 3.45, z), (7.1, .16, .16), "madera", varia(MADERA2, .1), .01, .9)


def hoja_verde():
    """Hoja de portón de madera pintada: 1 m de ancho, 2,3 de alto; bisagra en x=0."""
    p = pieza("hoja_verde")
    for i in range(6):
        caja(p, (.085 + i * .166, 1.15 + rng.uniform(-.008, .008), 0), (.16, 2.26, .034), "pintura", varia(BLANCO, .1), .006, .7)
    for y in (.28, 1.95):
        caja(p, (.5, y, -.035), (.97, .13, .035), "pintura", varia(BLANCO, .1), .006, .8)
    with mover(.5, 1.12, -.035, rz=60):
        caja(p, (0, 0, 0), (1.8, .11, .03), "pintura", varia(BLANCO, .1), .006, .8)
    for y in (.28, 1.95):
        caja(p, (.24, y, .022), (.48, .06, .012), "oxido", OXIDO, .003)
        tubo(p, [(0, y - .07, .02), (0, y + .07, .02)], .02, "oxido", OXIDO, 8)
    caja(p, (.93, 1.08, .03), (.05, .22, .03), "metal", GRIS, .006)


# ---------------------------------------------------------------- dentro del garage

def armario():
    """El armario de guardado: dos puertas de chapa, candado abierto y una estrella gastada."""
    p = pieza("armario")
    caja(p, (0, .95, 0), (1.1, 1.8, .5), "metal", "7f9a86", .012, .6)
    for s in (-1, 1):
        caja(p, (s * .27, .97, .262), (.515, 1.68, .025), "pintura", varia("6f8b74", .06), .01, .5)
        for k in range(4):
            caja(p, (s * .27, 1.56 + k * .045, .277), (.3, .014, .006), "liso", "2a2e2b", 0)
        caja(p, (s * .055, 1.0, .29), (.025, .18, .03), "metal", "c0beb6", .006)
        for z in (-.18, .18):
            caja(p, (s * .48, .03, z), (.06, .08, .06), "oxido", OXIDO, .004)
    with mover(.27, 1.28, .276):
        extruir(p, estrella(.1), 0, .006, "pintura_roja", ROJO, .001)
    caja(p, (-.27, 1.28, .277), (.24, .12, .004), "liso", "d8cfb6", 0)
    for k in range(3):
        caja(p, (-.27, 1.31 - k * .03, .28), (.17 - k * .03, .009, .002), "liso", "4a4640", 0)
    caja(p, (.3, 1.93, -.02), (.4, .16, .3), "madera", varia(MADERA, .1), .008)
    rev(p, (-.28, 1.85, .02), "y", [(.09, 0), (.1, .02), (.1, .2), (.07, .23), (.02, .24)], "oxido", "a87a50", 12)


def tacos():
    """Cuatro pilas de ladrillo y madera para dejar un auto sin ruedas."""
    p = pieza("tacos")
    for x in (-.72, .72):
        for z in (-1.2, 1.2):
            for k in range(2):
                with mover(x, .05 + k * .1, z, ry=rng.uniform(-8, 8) + 90 * k):
                    for d in (-.07, .07):
                        caja(p, (0, 0, d), (.26, .095, .125), "ladrillo", varia(BLANCO, .1), .006, .5)
            caja(p, (x, .22, z), (.3, .04, .22), "madera", varia(MADERA, .1), .006)


# ---------------------------------------------------------------- calles y patios

def bicicletero():
    p = pieza("bicicletero")
    for s in (-1, 1):
        caja(p, (s * 1.15, .03, 0), (.1, .06, .7), "hormigon", HORMIGON, .01)
        tubo(p, [(s * 1.15, 0, -.25), (s * 1.15, .55, -.25)], .022, "oxido", CELESTE, 8)
    tubo(p, [(-1.15, .55, -.25), (1.15, .55, -.25)], .022, "oxido", CELESTE, 8)
    tubo(p, [(-1.15, .08, .25), (1.15, .08, .25)], .022, "oxido", CELESTE, 8)
    for i in range(10):
        x = -1.0 + i * .222
        tubo(p, curva((x, .08, .25), (x, .5, .3), (x, .62, -.1), (x, .55, -.25), 6), .011, "oxido", CELESTE, 6)


def parada():
    """Parada de ómnibus: hormigón pintado, banco y un mosaico con sol."""
    p = pieza("parada")
    caja(p, (0, .05, 0), (4.4, .1, 2.2), "hormigon", HORMIGON, .02, .9)
    caja(p, (0, 1.3, -.95), (4.2, 2.4, .16), "pintura", CELESTE, .012, .8)
    for s in (-1, 1):
        with mover(s * 2.05, .1, 0, ry=90):
            extruir(p, [(-.9, 0), (1.0, 0), (.95, 2.4), (-.35, 2.4), (-.75, 1.2)], -.08, .08, "pintura", CREMA, .012)
    with mover(0, 2.6, .05, rx=-5):
        caja(p, (0, 0, 0), (4.9, .16, 2.5), "hormigon", HORMIGON, .02, .9)
        caja(p, (0, .0, 1.26), (4.9, .2, .04), "pintura_roja", ROJO, .006, .8)
    for k in range(3):
        caja(p, (0, .53, -.68 + k * .13), (3.2, .04, .11), "pintura", varia("c98f2b", .12), .008, .8)
    for s in (-1, 0, 1):
        caja(p, (s * 1.35, .3, -.55), (.1, .42, .36), "hormigon", HORMIGON, .01)
    extruir(p, arco_pts(0, 1.25, .5, 0, 180, 14), -.875, -.855, "pintura", OCRE, .003)
    for k in range(7):
        a = 15 + k * 25
        with mover(.78 * math.cos(math.radians(a)), 1.25 + .78 * math.sin(math.radians(a)), -.865, rz=a):
            caja(p, (0, 0, 0), (.34, .06, .02), "pintura_roja", ROJO, .003)
    caja(p, (0, 1.2, -.865), (3.4, .06, .02), "pintura", BLANCO, .003)
    texto(p, "АВТОБУС", (0, 2.64, 1.35), .16, .02, "pintura", CREMA)


def poste():
    """Poste de luz de madera con travesaño y aisladores."""
    p = pieza("poste")
    rev(p, (0, 0, 0), "y", [(.15, 0), (.13, 1.0), (.1, 7.4), (.0, 7.45)], "tronco", "9a8468", 10)
    caja(p, (0, 1.0, .0), (.2, 2.0, .16), "hormigon", HORMIGON, .015, .8)
    for y in (6.4, 7.0):
        caja(p, (0, y, .1), (1.7, .1, .1), "madera", MADERA2, .01, .8)
        for x in (-.75, -.35, .35, .75):
            rev(p, (x, y + .05, .1), "y", [(.015, 0), (.015, .06), (.05, .07), (.055, .13), (.03, .16), (.0, .18)], "liso", "e8e6dc", 8)
    caja(p, (0, 1.75, .12), (.24, .18, .01), "liso", OCRE, .002)


def buzon():
    p = pieza("buzon")
    caja(p, (0, .55, 0), (.08, 1.1, .08), "madera", MADERA2, .01, .8)
    with mover(0, 1.14, .03, rz=-4):
        caja(p, (0, 0, 0), (.34, .28, .18), "pintura", CELESTE, .01, .5)
        with mover(0, .16, .02, rx=14):
            caja(p, (0, 0, 0), (.4, .02, .26), "oxido", OXIDO, .004)
        caja(p, (0, .05, .093), (.2, .022, .006), "liso", NEGRO, 0)


def cantero():
    """Rueda pintada hecha maceta, con cisne de caucho incluido: orgullo de cualquier patio."""
    p = pieza("cantero")
    rev(p, (0, 0, 0), "y", [(.42, 0), (.5, .06), (.5, .2), (.42, .26), (.3, .24), (.3, .1)], "liso", "e4e0d4", 18)
    disco(p, (0, .17, 0), "y", .32, .06, "tierra", "6a5540", 16)
    tubo(p, curva((0, .18, .42), (0, .75, .85), (0, 1.05, .2), (0, .86, .62), 12), .05, "liso", "e4e0d4", 8)
    bola(p, (0, .85, .66), .075, "liso", "e4e0d4", 10, 6)
    with mover(0, .83, .74, rx=100):
        rev(p, (0, 0, 0), "y", [(.035, 0), (.0, .13)], "pintura_roja", ROJO, 8)
    for i in range(9):
        a, r = rng.uniform(0, 6.28), rng.uniform(.05, .24)
        x, z, h = r * math.cos(a), r * math.sin(a), rng.uniform(.14, .26)
        tubo(p, [(x, .18, z), (x * 1.2, .18 + h, z * 1.2)], .008, "liso", "5a6a3a", 5)
        bola(p, (x * 1.2, .2 + h, z * 1.2), .04, "liso", rng.choice(["b8483a", "d8a83a", "c9b0b8"]), 7, 5, .6)


def basura():
    """Montón de bolsas, cajas rotas y botellas."""
    p = pieza("basura")
    for (x, z, r) in ((-.35, 0, .3), (.12, -.12, .34), (.45, .15, .25), (.0, .32, .22), (-.1, -.05, .28)):
        y = r * .62 + (.3 if (x, z) == (-.1, -.05) else 0)
        bola(p, (x, y, z), r, "brea", varia(rng.choice(["4a4a4e", "3a4438", "55504a"]), .2), 11, 7, .8)
        tubo(p, [(x, y + r * .7, z), (x + .03, y + r * .7 + .1, z)], .035, "brea", "4a4a4e", 6)
    with mover(.72, .1, -.3, ry=30, rz=8):
        caja(p, (0, 0, 0), (.4, .2, .3), "madera", "b99a70", .004)
    for i in range(5):
        with mover(rng.uniform(-.8, .8), .035, rng.uniform(.35, .7), ry=rng.uniform(0, 180), rz=90):
            rev(p, (0, 0, 0), "y", [(.034, 0), (.034, .15), (.013, .2), (.013, .25)], "liso", rng.choice(["3f5a3a", "6a4a2a", "8fa0a0"]), 8)


def barrera():
    """Barrera de control: caño a rayas con contrapeso (cerrada). El pie en el origen; el caño va hacia +X."""
    p = pieza("barrera")
    caja(p, (0, .5, 0), (.22, 1.0, .22), "hormigon", HORMIGON, .02, .7)
    caja(p, (4.4, .45, 0), (.1, .9, .1), "oxido", OXIDO, .008, .7)
    for i in range(9):
        tubo(p, [(-.2 + i * .52, .98, .16), (.32 + i * .52, .98, .16)], .05, "pintura_roja" if i % 2 else "pintura", ROJO if i % 2 else BLANCO, 10)
    caja(p, (-.45, .95, .16), (.5, .34, .22), "hormigon", HORMIGON, .015)
    disco(p, (2.2, 1.0, .24), "z", .3, .02, "pintura_roja", ROJO, 20)
    caja(p, (2.2, 1.0, .256), (.42, .1, .01), "pintura", BLANCO, .002)


def bloque():
    """Bloque de hormigón de corte de ruta."""
    p = pieza("bloque")
    extruir(p, [(-.3, 0), (.3, 0), (.24, .3), (.12, .45), (.1, .85), (-.1, .85), (-.12, .45), (-.24, .3)], -.75, .75, "hormigon", HORMIGON, .02)
    for z in (-.45, 0, .45):
        for s in (-1, 1):
            caja(p, (s * .115, .66, z), (.02, .2, .22), "pintura_roja", ROJO, .003)


def bolsas_arena():
    p = pieza("bolsas_arena")
    for f, n in ((0, 5), (1, 4), (2, 3)):
        for i in range(n):
            bola(p, ((i - (n - 1) / 2) * .52, .11 + f * .19, rng.uniform(-.04, .04)), .3, "hormigon", varia("b09a72", .1), 11, 6, .42)


def obra():
    """Obra parada por falta de ladrillos desde 1987: pared a medio subir, hierros y mezcladora de mano."""
    p = pieza("obra")
    caja(p, (0, .08, 0), (5.0, .16, 4.0), "hormigon", HORMIGON, .02, .9)
    alt = [11, 11, 9, 8, 6, 5, 5, 3, 2, 2]
    for i, n in enumerate(alt):
        caja(p, (-2.25 + i * .5, .16 + n * .075, -1.85), (.5, n * .15, .25), "ladrillo", varia(BLANCO, .05), .01, .6)
    for i, n in enumerate([10, 8, 7, 5, 3, 1]):
        caja(p, (-2.35, .16 + n * .075, -1.5 + i * .5), (.25, n * .15, .5), "ladrillo", varia(BLANCO, .05), .01, .6)
    for x in (.6, 2.3):
        for z in (-1.8, 1.8):
            caja(p, (x, .5, z), (.3, .7, .3), "hormigon", HORMIGON, .015)
            for a in (-.09, .09):
                for b in (-.09, .09):
                    tubo(p, [(x + a, .8, z + b), (x + a + rng.uniform(-.06, .06), 1.5 + rng.uniform(-.2, .3), z + b)], .008, "oxido", OXIDO, 5)
    caja(p, (.9, .2, .4), (1.4, .1, .8), "madera", MADERA2, .01)
    caja(p, (.9, .42, .4), (1.2, .34, .6), "ladrillo", BLANCO, .012, .5)
    caja(p, (-.9, .26, .9), (1.1, .2, .7), "oxido", OXIDO, .01)
    caja(p, (-.9, .345, .9), (.98, .04, .58), "hormigon", "9c988c", .01)


def tablas():
    p = pieza("tablas")
    for z in (-.9, .9):
        caja(p, (0, .05, z), (1.0, .1, .1), "madera", MADERA2, .01)
    for f in range(4):
        for i in range(5):
            with mover(-.4 + i * .2 + rng.uniform(-.01, .01), .13 + f * .06, rng.uniform(-.12, .12), ry=rng.uniform(-1, 1)):
                caja(p, (0, 0, 0), (.18, .05, 2.8), "madera", varia("b89a72", .14), .005, .9)


def gallinero():
    p = pieza("gallinero")
    for x in (-.8, .8):
        for z in (-.5, .5):
            caja(p, (x, .55, z), (.08, 1.1, .08), "madera", MADERA2, .008)
    caja(p, (0, .82, 0), (1.7, .75, 1.1), "tabla", "b98a5a", .01, .5)
    caja(p, (.35, .75, .56), (.36, .46, .02), "liso", "1e1a16", 0)
    caja(p, (-.4, .85, .565), (.5, .36, .03), "madera", MADERA2, .006)
    with mover(.35, .28, .98, rx=33):
        caja(p, (0, 0, 0), (.3, .03, .95), "madera", MADERA, .004)
        for k in range(5):
            caja(p, (0, .025, -.38 + k * .19), (.3, .025, .03), "madera", MADERA2, .003)
    with mover(0, 1.32, 0, rx=9):
        chapa_ondulada(p, 2.0, 1.5, "chapa_techo", "8f6a50", .15, .02, 0, 1)
    for i in range(12):   # corral de alambre
        x = 1.0 + i * .2
        for z in (-.55, .75):
            tubo(p, [(x, 0, z), (x, .8, z)], .006 if i % 4 else .025, "oxido", GRIS, 5)
    for z in (-.55, .75):
        for y in (.1, .3, .5, .7):
            tubo(p, [(.85, y, z), (3.2, y, z)], .005, "oxido", GRIS, 4)
    for y in (.1, .3, .5, .7):
        tubo(p, [(3.2, y, -.55), (3.2, y, .75)], .005, "oxido", GRIS, 4)
    for i in range(7):
        tubo(p, [(3.2, 0, -.55 + i * .216), (3.2, .8, -.55 + i * .216)], .006, "oxido", GRIS, 5)


def invernadero():
    """Invernadero de ventanas viejas: el verdadero motor de la economía."""
    p = pieza("invernadero")
    for x in (-1.3, 1.3):
        caja(p, (x, .2, 0), (.1, .4, 3.8), "tabla", MADERA, .01, .8)
    for z in (-1.9, 1.9):
        caja(p, (0, .2, z), (2.6, .4, .1), "tabla", MADERA, .01, .8)
    n = 5
    for i in range(n):
        z = -1.9 + i * 3.8 / (n - 1)
        for s in (-1, 1):
            caja(p, (s * 1.3, .95, z), (.07, 1.2, .07), "pintura", BLANCO, .006)
            with mover(s * .65, 1.82, z, rz=-s * 23):
                caja(p, (0, 0, 0), (1.46, .06, .06), "pintura", BLANCO, .006)
    for s in (-1, 1):
        caja(p, (s * 1.3, 1.55, 0), (.08, .06, 3.86), "pintura", BLANCO, .006, .9)
        caja(p, (s * 1.3, .98, 0), (.012, 1.1, 3.7), "vidrio", BLANCO, 0)
        with mover(s * .65, 1.83, 0, rz=-s * 23):
            caja(p, (0, .02, 0), (1.4, .012, 3.7), "vidrio", BLANCO, 0)
    caja(p, (0, 2.12, 0), (.1, .06, 3.9), "pintura", BLANCO, .006, .9)
    for s in (-1, 1):
        caja(p, (s * .75, .25, 0), (.8, .2, 3.5), "tierra", "6a5540", .02, .8)
        for k in range(6):
            z = -1.5 + k * .6
            tubo(p, [(s * .75, .3, z), (s * .75, 1.0 + rng.uniform(-.2, .2), z)], .012, "madera", MADERA, 5)
            for q in range(4):
                bola(p, (s * .75 + rng.uniform(-.12, .12), .5 + q * .13, z + rng.uniform(-.12, .12)), .09, "liso", varia("4f6a34", .2), 6, 4, .6)
            bola(p, (s * .75 + .1, .62, z + .08), .045, "liso", ROJO, 7, 5)


def pozo():
    p = pieza("pozo")
    for f in range(4):
        with mover(0, .1 + f * .2, 0, ry=f * 11):
            for s in (-1, 1):
                caja(p, (0, 0, s * .52), (1.3, .19, .17), "tronco", varia("a89070", .1), .015, .6)
                caja(p, (s * .52, 0, 0), (.17, .19, 1.0), "tronco", varia("a89070", .1), .015, .6)
    disco(p, (0, .3, 0), "y", .5, .02, "liso", "14181a", 14)
    for s in (-1, 1):
        caja(p, (s * .75, 1.05, 0), (.12, 2.1, .12), "madera", MADERA2, .01, .8)
        with mover(0, 2.12, s * .42, rx=s * 38):
            caja(p, (0, 0, 0), (2.0, .04, 1.1), "tabla", "a8503a", .008, .7)
    tubo(p, [(-.8, 1.25, 0), (.95, 1.25, 0)], .08, "tronco", "a89070", 10)
    tubo(p, [(.95, 1.25, 0), (.95, .98, .1), (1.12, .98, .1)], .018, "oxido", OXIDO, 7)
    tubo(p, [(.1, 1.18, .08), (.1, .95, .08)], .008, "metal", GRIS, 5)
    rev(p, (.1, .7, .08), "y", [(.0, .0), (.1, .0), (.13, .24), (.12, .24), (.09, .02)], "metal", "a8aaa8", 12)


def mesa_patio():
    p = pieza("mesa_patio")
    for i in range(5):
        caja(p, (0, .74, -.32 + i * .16), (1.8, .04, .15), "madera", varia("a88a64", .12), .008, .8)
    for s in (-1, 1):
        for d in (-1, 1):
            with mover(s * .65, .37, d * .16, rx=-d * 22):
                caja(p, (0, 0, 0), (.08, .8, .08), "madera", MADERA2, .008)
        caja(p, (0, .44, s * .78), (1.8, .045, .26), "madera", varia("a88a64", .12), .008, .8)
        for x in (-.6, .6):
            caja(p, (x, .21, s * .78), (.07, .42, .2), "madera", MADERA2, .008)
    rev(p, (.2, .76, .05), "y", [(.0, 0), (.13, 0), (.15, .05), (.13, .19), (.08, .23), (.02, .26)], "metal", "b8603a", 12)
    for x, z in ((-.4, .15), (-.1, -.2), (.6, .2)):
        rev(p, (x, .76, z), "y", [(.035, 0), (.04, .08), (.035, .08), (.03, .01)], "liso", "e8e2d2", 8)


def arena():
    p = pieza("arena")
    rev(p, (0, -.02, 0), "y", [(1.15, 0), (.95, .16), (.62, .42), (.3, .66), (.0, .74)], "tierra", "cbb486", 16)
    with mover(.35, .5, .3, rz=-28, rx=20):
        tubo(p, [(0, 0, 0), (0, 1.0, 0)], .018, "madera", MADERA, 7)
        caja(p, (0, -.1, 0), (.22, .28, .02), "metal", GRIS, .004)


# ---------------------------------------------------------------- la feria (los puestos miran a +Z)

def pano(p, f, n, m, tono):
    """Lona de dos caras: f(u, v) da el punto; tono(i, j) el color."""
    for s in (1, -1):          # cada cara con sus vértices: comparten sitio, no normales
        g = [[p.vert(f(i / n, j / m)) for i in range(n + 1)] for j in range(m + 1)]
        for j in range(m):
            for i in range(n):
                t = tono(i, j)
                if t is None:      # un agujero
                    continue
                p.cara([g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]][::s], "liso", [(0, 0)] * 4, varia(t, .05))


def armazon(p, mat, tinte, sin=()):
    """Cuatro parantes y los largueros. El toldo baja hacia el comprador."""
    for k, (x, z, h) in enumerate(((-1.25, -.75, 2.45), (1.25, -.75, 2.45), (-1.25, .75, 2.15), (1.25, .75, 2.15))):
        if k not in sin:
            tubo(p, [(x, 0, z), (x, h, z)], .03, mat, tinte, 7)
    tubo(p, [(-1.35, 2.45, -.75), (1.35, 2.45, -.75)], .025, mat, tinte, 6)
    if not sin:
        tubo(p, [(-1.35, 2.15, .75), (1.35, 2.15, .75)], .025, mat, tinte, 6)
    for x in (-1.25, 1.25):
        if not sin or x < 0:
            tubo(p, [(x, 2.45, -.75), (x, 2.15, .75)], .022, mat, tinte, 6)


def toldo(p, tono, cae=.05, volado=.3, falda=True):
    pano(p, lambda u, v: (-1.42 + 2.84 * u, 2.5 - .36 * v - cae * math.sin(math.pi * u) * (.4 + math.sin(math.pi * v)), -.82 + (1.57 + volado) * v), 14, 6, tono)
    if falda:                  # el fleco de adelante
        z = .75 + volado
        pano(p, lambda u, v: (-1.42 + 2.84 * u, 2.14 - cae * .4 * math.sin(math.pi * u) - v * (.2 + .05 * math.cos(u * 14 * math.pi)), z + .02 * v), 14, 1, lambda i, j: tono(i, 0) or "8a8070")


def mostrador(p, tela_t=None):
    caja(p, (0, .82, .42), (2.4, .05, .8), "tabla", varia("a88a64", .1), .008, .7)
    for x in (-1.08, 1.08):
        for z in (.12, .72):
            caja(p, (x, .4, z), (.07, .8, .07), "madera", MADERA2, .006)
    if tela_t:
        pano(p, lambda u, v: (-1.22 + 2.44 * u, .84 - .5 * v, .83 + .03 * math.sin(u * 22) * v), 12, 2, lambda i, j: tela_t)


def cajoncito(p, x, y, z, que, inclina=0, tinte="b08a5a"):
    """Cajón de feria lleno hasta el borde de una sola cosa."""
    with mover(x, y, z, rx=inclina):
        caja(p, (0, .02, 0), (.52, .03, .36), "madera", tinte, .003)
        for s in (-1, 1):
            for h in (.06, .14):
                caja(p, (0, h, s * .18), (.54, .06, .015), "madera", varia(tinte, .1), .002)
                caja(p, (s * .27, h, 0), (.015, .06, .36), "madera", varia(tinte, .1), .002)
        color, r0, nx, nz, ach = {"papa": ("9a7a4c", .05, 6, 4, .8), "repollo": ("8aa860", .105, 3, 2, .9), "remolacha": ("6a1f35", .055, 5, 4, .9),
                                  "manzana": ("b03a28", .045, 6, 4, .95), "cebolla": ("c08a3c", .045, 6, 4, .85), "tomate": ("c8402a", .048, 6, 4, .8)}[que]
        for i in range(nx):
            for j in range(nz):
                bola(p, (-.25 + .5 * (i + .5) / nx + rng.uniform(-.012, .012), .15 + rng.uniform(0, .03), -.165 + .33 * (j + .5) / nz), r0, "liso", varia(color, .16), 6, 3 if r0 < .1 else 4, ach)


def saco(p, x, z, que="9a7a4c", giro=0):
    with mover(x, 0, z, ry=giro):
        rev(p, (0, 0, 0), "y", [(0, 0), (.2, .01), (.25, .16), (.23, .36), (.2, .46), (.25, .5), (.2, .47), (0, .46)], "liso", varia("b09a70", .08), 11)
        for k in range(9):
            a = k * 2.4
            bola(p, (.045 * math.sqrt(k) * math.cos(a), .48 + rng.uniform(0, .03), .045 * math.sqrt(k) * math.sin(a)), .05, "liso", varia(que, .15), 6, 4, .8)


def balanza_feria(p, x, y, z):
    caja(p, (x, y + .06, z), (.3, .12, .22), "pintura", "6f9aa0", .012)
    caja(p, (x, y + .24, z - .06), (.07, .28, .06), "pintura", "6f9aa0", .008)
    disco(p, (x, y + .36, z - .03), "z", .13, .04, "liso", BLANCO, 16)
    caja(p, (x + .02, y + .39, z - .005), (.012, .1, .006), "liso", ROJO, .001)
    disco(p, (x, y + .15, z + .03), "y", .15, .015, "metal", GRIS, 14)


def puesto_verdura():
    p = pieza("puesto_verdura")
    armazon(p, "madera", MADERA)
    toldo(p, lambda i, j: "a8342a" if i % 2 else "d8cdb0")
    mostrador(p)
    for k, q in enumerate(("papa", "tomate", "repollo")):
        cajoncito(p, -.88 + k * .58, .87, .46, q, 14)
    balanza_feria(p, .92, .845, .42)
    for k, q in enumerate(("cebolla", "manzana", "remolacha")):   # delante, apoyados en el mostrador
        cajoncito(p, -.85 + k * .6, .1, 1.0, q, 24)
        caja(p, (-.85 + k * .6, .06, .9), (.5, .12, .16), "madera", MADERA2, .004)
    saco(p, 1.05, 1.0)
    saco(p, .85, -.5, "8aa860")
    saco(p, 1.15, -.2)
    for k in range(3):
        caja(p, (-.95, .11 + k * .22, -.5), (.56, .2, .38), "madera", varia("b08a5a", .14), .006)


def prenda(p, x, y, z, w, h, tono, mangas=True):
    pano(p, lambda u, v: (x + .03 * math.sin(v * 5 + x * 9), y - h * v, z + (u - .5) * w * (.75 + .25 * v) + .01), 3, 4, lambda i, j: tono)
    if mangas:
        for s in (-1, 1):
            tubo(p, [(x, y - .04, z + s * w * .36), (x + .02, y - h * .4, z + s * w * .62), (x, y - h * .72, z + s * w * .6)], [.045, .05, .045], "liso", varia(tono, .06), 6)


def puesto_ropa():
    p = pieza("puesto_ropa")
    armazon(p, "oxido", OXIDO)
    toldo(p, lambda i, j: "3f6a7c" if i not in (6, 7) else "4d7c8c", .09, .3)
    mostrador(p, "7a3a34")
    colores = ["7a6a4a", "3a4a5e", "8a3a30", "5a6a48", "b8a888", "4a3a48", "a8743a", "34404a", "6a5a50"]
    tubo(p, [(-1.25, 1.85, -.7), (1.25, 1.85, -.7)], .016, "metal", GRIS, 6)
    for k in range(9):        # los abrigos, colgados al fondo
        x = -1.05 + k * .26
        tubo(p, [(x, 1.86, -.7), (x, 1.8, -.7)], .006, "metal", GRIS, 4)
        prenda(p, x, 1.8, -.7, .5, rng.uniform(.75, 1.1), varia(colores[k], .06))
    for k in range(5):        # pilas dobladas
        x = -.95 + k * .42
        for h in range(2 + (k * 3) % 4):
            with mover(x + rng.uniform(-.012, .012), .87 + h * .05, .42, ry=rng.uniform(-5, 5)):
                caja(p, (0, 0, 0), (.32, .046, .4), "liso", varia(colores[(k * 2 + h) % 9], .08), .016)
    for k in range(4):        # ushankas en fila y botas de fieltro delante
        rev(p, (-.95 + k * .42 + .2, .845, .74), "y", [(0, 0), (.09, 0), (.1, .06), (.08, .11), (0, .13)], "liso", varia("5a4030", .15), 9)
    for k in range(5):
        for s in (-.07, .07):
            x = -.95 + k * .42 + s
            tubo(p, [(x, .36, 1.0), (x, .06, 1.0), (x, .055, 1.13)], [.062, .058, .052], "liso", varia("4a4642" if k % 2 else "8a8276", .06), 7)
    for x, z, t in ((1.0, -.35, "7a6a4a"), (-1.0, -.35, "34404a")):   # los bolsos a cuadros
        for i in range(4):
            caja(p, (x - .225 + i * .15, .2, z), (.15, .4, .34), "liso", t if i % 2 else "b8b0a0", .01)


def llanta(p, c, eje, r=.31):
    rev(p, c, eje, [(r * .6, -.08), (r * .94, -.09), (r, -.05), (r, .05), (r * .94, .09), (r * .6, .08), (r * .6, -.08)], "liso", "242220", 16)


def puesto_repuestos():
    p = pieza("puesto_repuestos")
    armazon(p, "madera", MADERA2)
    toldo(p, lambda i, j: "59623f" if (i, j) != (9, 3) else "7a5a3a", .15, .12, False)   # lona del ejército, con un parche
    mostrador(p)
    with mover(-.88, .93, .42, ry=20):                                   # un motorcito
        caja(p, (0, .06, 0), (.34, .24, .26), "metal", "7c7f7a", .02)
        for k in range(3):
            tubo(p, [(-.1 + k * .1, .17, 0), (-.1 + k * .1, .27, 0)], .032, "oxido", OXIDO, 8)
        disco(p, (0, .05, .15), "z", .09, .03, "metal", GRIS, 12)
    for k, (x, z) in enumerate(((-.42, .3), (-.38, .62), (-.12, .42))):  # engranajes y discos
        disco(p, (x, .865, z), "y", .1 + k * .02, .035, "oxido" if k % 2 else "metal", OXIDO if k % 2 else GRIS, 12)
        disco(p, (x, .89, z), "y", .04, .03, "metal", "5a5a58", 8)
    for x in (.2, .52):                                                  # baterías
        caja(p, (x, .94, .36), (.24, .18, .17), "liso", "2c2c2e", .008)
        for s in (-.07, .07):
            tubo(p, [(x + s, 1.02, .36), (x + s, 1.06, .36)], .015, "metal", ROJO if s > 0 else GRIS, 6)
    for k in range(6):                                                   # llaves en fila, de mayor a menor
        caja(p, (.12 + k * .085, .855, .66), (.022, .012, .3 - k * .03), "metal", GRIS, .003)
    balanza_feria(p, .95, .845, .42)
    for x in (-.8, -.3):                                                 # volantes colgados
        rev(p, (x, 1.7, -.72), "z", [(.17, 0), (.185, .015), (.2, 0), (.185, -.015), (.17, 0)], "liso", "2a2624", 16)
        for a in (90, 210, 330):
            q = math.radians(a)
            tubo(p, [(x, 1.7, -.72), (x + .18 * math.cos(q), 1.7 + .18 * math.sin(q), -.72)], .012, "metal", GRIS, 5)
        tubo(p, [(x, 1.88, -.72), (x, 2.44, -.74)], .004, "liso", "3a3632", 3)
    tubo(p, [(.2, 1.75, -.72), (.6, 1.75, -.72), (.75, 1.62, -.72), (1.1, 1.62, -.72)], .03, "oxido", OXIDO, 7)   # un escape
    tubo(p, [(.55, 1.75, -.72), (.66, 1.68, -.72)], .07, "oxido", OXIDO, 8)
    for x in (.3, 1.0):
        tubo(p, [(x, 1.7, -.72), (x, 2.44, -.74)], .004, "liso", "3a3632", 3)
    for k in range(3):
        llanta(p, (-1.0, .1 + k * .19, -.4), "y")
    for k in range(2):
        with mover(.2 + k * .62, .31, .98, rx=-16):
            llanta(p, (0, 0, 0), "z")
    caja(p, (.75, .16, -.4), (.6, .3, .4), "madera", "7a6a4a", .01)
    for k in range(5):
        tubo(p, [(.55 + k * .1, .28, -.4), (.52 + k * .11, .5, -.36 + .03 * (k % 2))], .022, "oxido", OXIDO, 6)


def puesto_trastos():
    """El de los trastos viejos: una sábana atada. Lo que vende va suelto (son muebles que se tocan)."""
    p = pieza("puesto_trastos")
    armazon(p, "madera", "8a7355")
    toldo(p, lambda i, j: None if (i, j) in ((10, 4), (11, 4)) else ("c9b88a" if (i + j) % 3 else "b86a4a"), .2, .05, False)
    mostrador(p, "6a7458")
    caja(p, (0, .3, .42), (2.2, .03, .6), "tabla", MADERA2, .005)
    for x, w, h, t in ((-.8, .5, .3, "a88a5c"), (-.2, .42, .24, "8a6a48"), (.7, .6, .34, "9a8a70")):
        caja(p, (x, .32 + h / 2, .4), (w, h, .4), "liso", t, .008)
    caja(p, (-.95, .2, -.45), (.5, .4, .4), "liso", "a88a5c", .008)
    caja(p, (-.95, .52, -.45), (.4, .24, .32), "liso", "8a6a48", .008)


def puesto_volcado():
    """El que se llevó por delante el auto: patas arriba hacia +Z, el toldo por el piso y la verdura rodando."""
    p = pieza("puesto_volcado")
    with mover(0, .42, .1, rx=82):                                        # el mostrador, de canto
        caja(p, (0, 0, 0), (2.4, .05, .8), "tabla", "a88a64", .008, .7)
        for x in (-1.08, 1.08):
            caja(p, (x, -.35, .3), (.07, .68, .07), "madera", MADERA2, .006)
        caja(p, (-1.08, -.35, -.3), (.07, .68, .07), "madera", MADERA2, .006)
    tubo(p, [(-1.25, 0, -.7), (-1.05, 1.5, -.2)], .03, "madera", MADERA, 7)   # un parante que aguantó, torcido
    tubo(p, [(-1.3, .06, .4), (.9, .1, 1.5)], .03, "madera", MADERA, 7)
    tubo(p, [(1.2, .05, -.7), (1.5, .3, 1.2)], .03, "madera", MADERA, 7)
    tubo(p, [(.6, .05, -.2), (.75, .06, -.7)], .03, "madera", MADERA, 7)

    def cae(u, v):              # la lona cuelga del parante y se desparrama
        x, z = -1.1 + 2.5 * u, -.35 + 2.0 * v
        y = 1.5 * max(0, 1 - 1.5 * u - .9 * v) + .88 * max(0, 1 - abs(z - .1) * 1.5) * min(1, u * 2.2)
        return (x + .12 * math.sin(v * 5), y + .05 + .05 * math.sin(u * 13 + v * 4) + .04 * math.sin(v * 15), z)
    pano(p, cae, 16, 10, lambda i, j: "a8342a" if i % 2 else "d8cdb0")
    with mover(1.0, .3, 1.75, rx=74, ry=25):
        cajoncito(p, 0, 0, 0, "repollo")
    with mover(-.9, .02, 1.6, ry=-30):
        cajoncito(p, 0, 0, 0, "manzana")
    for k in range(34):         # rueda hacia el paso, cada vez más rala
        d = abs(rng.gauss(0, .55))
        c, r0 = rng.choice((("8aa860", .1), ("b03a28", .045), ("b03a28", .045), ("9a7a4c", .05)))
        bola(p, (rng.uniform(-1.0, 1.3), r0 * .85, 1.5 + d), r0, "liso", varia(c, .15), 7, 5, .9)


# ---------------------------------------------------------------- el descampado

def arco_futbol():
    p = pieza("arco_futbol")
    for x in (-1.5, 1.5):
        tubo(p, [(x, 0, 0), (x, 2.0, 0)], .045, "pintura", BLANCO, 8)
        tubo(p, [(x, 2.0, 0), (x, 0, -.9)], .025, "oxido", OXIDO, 6)
    tubo(p, [(-1.54, 2.0, 0), (1.54, 2.0, 0)], .045, "pintura", BLANCO, 8)
    tubo(p, [(-1.5, .03, -.9), (1.5, .03, -.9)], .02, "oxido", OXIDO, 6)
    for i in range(16):         # la red, con un pedazo comido
        x = -1.5 + i * .2
        a = .55 if 9 < i < 13 else 0
        tubo(p, [(x, 2.0 * (1 - a), -.9 * a), (x, .03, -.9)], .005, "liso", "b8b4a4", 3)
    for j in range(1, 9):
        t = j / 9
        tubo(p, [(-1.5, 2 * (1 - t), -.9 * t), (.35 if t < .55 else 1.5, 2 * (1 - t), -.9 * t)], .005, "liso", "b8b4a4", 3)


def alamo():
    """Árbol de plaza: tronco encalado hasta la altura del pecho y copa alta."""
    p = pieza("alamo")
    tubo(p, [(0, -.1, 0), (.03, 1.2, 0)], [.17, .14], "liso", "d8d4c6", 9)
    tubo(p, [(.03, 1.2, 0), (0, 2.6, .05), (.08, 4.6, 0)], [.14, .11, .05], "tronco", "8a8070", 8)
    for a in range(5):
        q = a * 2.5
        tubo(p, [(.02, 2.2 + a * .3, 0), (.6 * math.cos(q), 3.0 + a * .35, .6 * math.sin(q))], [.05, .02], "tronco", "8a8070", 5)
    for k in range(15):
        y = 2.7 + 2.9 * k / 14
        rad = .75 * math.sin(math.pi * min(1, .22 + .78 * k / 14)) + .1
        q = k * 2.4
        bola(p, (rad * math.cos(q) * .75, y, rad * math.sin(q) * .75), rng.uniform(.55, .75) * (1 - .35 * k / 14), "liso", varia("4a5c34" if k % 3 else "5c6a38", .14), 8, 6, .85)


TODAS = [garage_casa_paredes, garage_casa_techo, garage_chapa_paredes, garage_chapa_techo, garage_coop_paredes, garage_coop_techo,
         garage_galpon_paredes, garage_galpon_techo, hoja_verde, armario, tacos, bicicletero, parada, poste, buzon, cantero, basura, barrera,
         bloque, bolsas_arena, obra, tablas, gallinero, invernadero, pozo, mesa_patio, arena,
         puesto_verdura, puesto_ropa, puesto_repuestos, puesto_trastos, puesto_volcado, arco_futbol, alamo]
if __name__ == "__main__":
    pide = [a for a in sys.argv if a.startswith("solo=")]
    for f in TODAS:
        if pide and f.__name__ not in pide[0][5:].split(","):
            continue
        reiniciar(11)
        T.ECONOMIA[0] = False
        f()
        armar(f.__name__, alcance=1.0, mugre=.0 if "techo" in f.__name__ else .35, fuerza=.65, rayos=12, suelo="techo" not in f.__name__)
