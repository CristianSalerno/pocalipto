# PIEZAS DEL PUERTO, EL RÍO Y LOS PUENTES. Metros, Y arriba. En las que tocan agua, y=0 es lo que se pisa.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from taller_mar import *


# ------------------------------------------------------------------ puentes (y=0: calzada; el agua queda a -3.7)
def puente_tramo(p, roto=False):
    """4 m de puente a lo largo de Z, 10 m de ancho."""
    caja(p, (0, -.26, 0), (9.0, .48, 4.0), "asfalto", "ffffff", 0, 1.0)
    for s in (-1, 1):
        caja(p, (s * 4.72, -.2, 0), (.62, .62, 4.0), "hormigon", HORMIGON, .02, 1.0)          # bordillo
        caja(p, (s * 5.02, -.42, 0), (.16, .5, 4.0), "hormigon", "9c978a", .015, 1.0)          # canto
        for x in (1.1, 3.5):
            caja(p, (s * x, -.85, 0), (.5, .75, 4.0), "hormigon", "9a958a", .03, 1.0)          # vigas de abajo
        # Baranda: postes de hormigón y caños oxidados
        for z in (-1.98, 0):
            caja(p, (s * 4.78, .62, z), (.24, 1.05, .26), "hormigon", varia(HORMIGON, .08), .03, .6)
            caja(p, (s * 4.78, 1.17, z), (.32, .08, .34), "hormigon", HORMIGON, .02, .6)
        for y in (.42, .72, 1.0):
            if roto and s > 0:
                tubo(p, [(s * 4.78, y, -2), (s * 4.8, y, -1.2), (s * (5.0 + y * .3), y - .12, -.7), (s * (5.25 + y * .4), y - .4, -.35)], .035, "oxido", OXIDO, 6)
                tubo(p, [(s * 4.78, y, 2), (s * 4.78, y, .7), (s * (4.95), y + .05, .25)], .035, "oxido", OXIDO, 6)
            else:
                tubo(p, [(s * 4.78, y, -2), (s * 4.78, y, 2)], .035, "oxido", varia(OXIDO), 6, False)
        # Estrella en un medallón, por fuera y por dentro
        if not (roto and s > 0):
            with mover(s * 4.78, .7, 1.0, ry=90):
                rev(p, (0, 0, 0), "z", [(0, -.03), (.3, -.03), (.33, 0), (.3, .03), (0, .03)], "pintura", CREMA, 16)
                for k in (-1, 1):
                    with mover(0, 0, k * .032, ry=0 if k > 0 else 180):
                        extruir(p, estrella(.24), 0, .02, "pintura_roja", "ffffff", .004)
        caja(p, (s * 4.4, -.62, -1), (.1, .3, .1), "oxido", OXIDO, 0)                         # desagüe
    # Rayas gastadas del medio
    for z in (-1.0, 1.05):
        caja(p, (rng.uniform(-.02, .02), -.018, z), (.14, .01, .95), "pintura", "cfc8b4", 0, .5)


def puente_pila(p):
    caja(p, (0, -1.42, 0), (9.4, .5, 1.1), "hormigon", HORMIGON, .05, 1.0)
    for x in (-3.3, 0, 3.3):
        rev(p, (x, 0, 0), "y", [(.48, -7.6), (.48, -4.2)], "hormigon", "55584a", 14)
        rev(p, (x, 0, 0), "y", [(.48, -4.2), (.48, -3.55)], "hormigon", ALGA, 14)
        rev(p, (x, 0, 0), "y", [(.48, -3.55), (.48, -2.9)], "hormigon", MOJADO, 14)
        rev(p, (x, 0, 0), "y", [(.48, -2.9), (.48, -1.95), (.62, -1.7)], "hormigon", HORMIGON, 14)
        goma(p, (x, -3.4, .62), .34)
    caja(p, (0, -4.6, 0), (7.6, .5, .7), "hormigon", "55584a", .04, 1.2)


def puente_estribo(p):
    """Cabecera: el muro que aguanta la tierra. Va detrás de z=0 (hacia +Z es tierra)."""
    caja(p, (0, -2.9, .45), (10.6, 5.2, .9), "hormigon", HORMIGON, .04, 1.0)
    caja(p, (0, -3.35, -.02), (10.62, .5, .1), "hormigon", ALGA, .02, 1.2)
    caja(p, (0, -.16, 1.7), (9.0, .28, 2.7), "asfalto", "ffffff", 0, 1.0)
    for s in (-1, 1):
        with mover(s * 5.15, 0, .2, ry=s * 14):
            extruir_lado(p, [(0, -5.4), (4.2, -5.4), (4.2, -.9), (1.4, .1), (0, .1)], .32)
        # Pilón con placa y farol muerto
        caja(p, (s * 4.95, .75, .5), (.72, 1.9, .72), "hormigon", HORMIGON, .05, .8)
        caja(p, (s * 4.95, 1.75, .5), (.9, .14, .9), "hormigon", HORMIGON, .04, .8)
        with mover(s * 4.95, 2.12, .5):
            extruir(p, estrella(.34), -.05, .05, "pintura_roja", "ffffff", .01)
            caja(p, (0, -.3, 0), (.1, .16, .1), "oxido", OXIDO, .01)
    with mover(-4.95, 1.0, .87):
        caja(p, (0, 0, 0), (.6, .52, .03), "bronce", BRONCE, .008)
        letras(p, "BRIDGE OF THE", (0, .13, .02), .06, "liso", "2a2620", ancho=.5)
        letras(p, "FIVE-YEAR PLAN", (0, .02, .02), .06, "liso", "2a2620", ancho=.5)
        letras(p, "(YEAR 11)", (0, -.11, .02), .055, "liso", "2a2620", ancho=.4)


def extruir_lado(p, con, g, mat="hormigon", tinte=HORMIGON, b=.02):
    """Contorno en el plano ZY (z hacia tierra), con grosor en X centrado."""
    with mover(0, 0, 0, ry=-90):
        extruir(p, con, -g / 2, g / 2, mat, tinte, b)


# ------------------------------------------------------------------ hormigón del muelle (y=0: lo que se pisa)
def losa(p):
    """Placa de 4x4 m; en el juego se estira un poco para cuadrar."""
    tin = varia("aaa598", .05)
    caja(p, (0, -.09, 0), (3.97, .18, 3.97), "hormigon", tin, .03, 1.0)


def muro(p, gomas=True):
    """4 m de borde del muelle a lo largo de X; el agua está hacia +Z (cara en z=0)."""
    caja(p, (0, -.1, -.3), (4.0, .44, .66), "hormigon", "b8b2a4", .05, 1.0)           # remate
    caja(p, (0, -.62, -.3), (4.0, .7, .56), "hormigon", HORMIGON, .02, 1.0)
    caja(p, (0, -1.12, -.3), (4.0, .5, .58), "hormigon", ALGA, .02, .8)
    caja(p, (0, -3.7, -.3), (4.0, 4.7, .54), "hormigon", "4c4f44", .02, 2.0)
    caja(p, (0, .125, -.08), (4.0, .02, .18), "pintura", "c98f2b", 0, 1.0)            # raya amarilla gastada
    if gomas:
        for x in (-1.0, 1.1):
            y = -.55 + rng.uniform(-.08, .08)
            goma(p, (x, y, .12), .38)
            for q in (-.1, .1):
                tubo(p, [(x + q * .3, .1, -.2), (x + q * .4, .02, .04), (x + q, y + .25, .1)], .014, "oxido", OXIDO, 5)


def bolardo(p):
    rev(p, (0, 0, 0), "y", [(.3, 0), (.3, .05), (.17, .09), (.15, .38), (.25, .46), (.26, .55), (.2, .62), (0, .64)], "oxido", "7d5a44", 14)
    for k in range(3):
        rev(p, (0, .14 + k * .05, 0), "y", [(.155, -.026), (.205, 0), (.155, .026)], "madera", SOGA, 14)
    soga(p, [(.15, .16, .1), (.3, .04, .3), (.5, .02, .2), (.62, .02, -.05), (.5, .02, -.25), (.25, .02, -.35), (.1, .03, -.5), (.35, .02, -.62)], .024)


def escalera(p):
    """Escalera de hierro del agua al muelle. y=0: lo que se pisa. Sale hacia +Z."""
    for s in (-1, 1):
        tubo(p, codo([(s * .27, 0, -.75), (s * .27, .95, -.75), (s * .27, .95, .1), (s * .27, .4, .16), (s * .27, -3.2, .16)], .2, 4), .03, "oxido", varia(OXIDO), 7)
    for k in range(9):
        tubo(p, [(-.27, -.12 - k * .32, .16), (.27, -.12 - k * .32, .16)], .021, "oxido", OXIDO if k < 3 else ALGA, 6)
    for s in (-1, 1):
        for y in (-.25, -1.2):
            tubo(p, [(s * .27, y, .16), (s * .27, y, -.05)], .022, "oxido", OXIDO, 6)


# ------------------------------------------------------------------ madera (y=0: lo que se pisa)
def _tabla(p, z, ancho, w=.22):
    if rng.random() < .05:
        return
    corta = rng.uniform(.0, .12)
    with mover(rng.uniform(-.03, .03), -.03 + rng.uniform(-.008, .006), z, ry=rng.uniform(-.8, .8), rz=rng.uniform(-.3, .3)):
        caja(p, (0, 0, 0), (ancho - corta, .055, w - .022), "madera", varia("a39880", .16), .007, 1.4)


def _pilote(p, x, z, arriba, r=.15, abajo=-8.5):
    tubo(p, [(x, abajo, z), (x + .02, -1.9, z)], r, "madera", "3a3a2c", 9, False)
    tubo(p, [(x + .02, -1.9, z), (x + .02, -.75, z)], r * 1.04, "madera", ALGA, 9, False)
    tubo(p, [(x + .02, -.75, z), (x + .03, arriba, z)], r, "madera", "8a7a62", 9)


def muelle(p):
    """4 m de muelle ancho (4 m), a lo largo de Z."""
    for i in range(18):
        _tabla(p, -2 + (i + .5) * 4 / 18, 4.0)
    for x in (-1.7, 0, 1.7):
        caja(p, (x, -.2, 0), (.18, .26, 4.0), "madera", "7c6c56", .012, 1.4)
    for x in (-1.85, 1.85):
        caja(p, (x, .06, 0), (.2, .14, 3.96), "madera", "8f8068", .02, 1.4)       # bordillo
        _pilote(p, x, -1.2, .62 if x > 0 else .02, .17)
    caja(p, (0, -.42, -1.2), (4.2, .24, .24), "madera", "6e6050", .015, 1.4)
    tubo(p, [(-1.8, -.5, -1.35), (1.8, -1.9, -1.35)], .06, "madera", "5c5446", 7)
    for q in range(3):
        rev(p, (1.88, .4 + q * .045, -1.2), "y", [(.165, -.022), (.2, 0), (.165, .022)], "madera", SOGA, 10)


def embarcadero(p):
    """2 m de embarcadero angosto (2 m), a lo largo de Z."""
    for i in range(9):
        _tabla(p, -1 + (i + .5) * 2 / 9, 2.0)
    for x in (-.78, .78):
        caja(p, (x, -.16, 0), (.13, .2, 2.0), "madera", "7c6c56", .01, 1.4)
        _pilote(p, x * 1.2, 0, .55 if x > 0 else -.02, .11)
    caja(p, (0, -.32, 0), (2.1, .16, .16), "madera", "6e6050", .012, 1.4)
    tubo(p, [(-.8, -.4, .1), (.8, -1.5, .1)], .04, "madera", "5c5446", 6)


# ------------------------------------------------------------------ la grúa
def grua_base(p):
    P2 = "b8892c"
    for x in (-3, 3):
        for z in (-2.6, 2.6):
            with mover(x, 0, z):
                tubo(p, [(0, .5, 0), (-x * .22, 7.2, -z * .22)], [.26, .2], "pintura", P2, 6)
                caja(p, (0, .4, 0), (.6, .5, 1.1), "oxido", OXIDO, .04)
                for q in (-.32, .32):
                    rev(p, (0, .19, q), "x", [(0, -.1), (.19, -.1), (.19, .1), (0, .1)], "oxido", "6a4a38", 12)
        caja(p, (x, .75, 0), (.4, .45, 5.6), "pintura", P2, .03, 1.2)
        for a, b in (((x * .97, 1.2, -2.4), (x * .85, 5, 2.1)), ((x * .97, 1.2, 2.4), (x * .85, 5, -2.1))):
            tubo(p, [a, b], .07, "oxido", OXIDO, 6)
    for z in (-2.05, 2.05):
        caja(p, (0, 7.1, z), (5.2, .45, .35), "pintura", P2, .03, 1.2)
    for x in (-2.3, 2.3):
        caja(p, (x, 7.1, 0), (.35, .45, 4.2), "pintura", P2, .03, 1.2)
    caja(p, (0, 7.42, 0), (5.4, .12, 4.8), "oxido", "8a6a52", .01, 1.0)
    rev(p, (0, 7.48, 0), "y", [(1.35, 0), (1.35, .4), (1.15, .5), (0, .5)], "oxido", OXIDO, 20)
    for s in (-1, 1):                                                          # baranda
        for z in (-2.3, 0, 2.3):
            tubo(p, [(s * 2.65, 7.45, z), (s * 2.65, 8.4, z)], .025, "oxido", OXIDO, 5)
        tubo(p, [(s * 2.65, 8.4, -2.3), (s * 2.65, 8.4, 2.3)], .025, "oxido", OXIDO, 5)
    for k in range(18):                                                        # escalera de mano
        tubo(p, [(2.5, .9 + k * .37, -2.75 + k * .03), (3.0, .9 + k * .37, -2.75 + k * .03)], .02, "oxido", OXIDO, 5)
    for x in (2.5, 3.0):
        tubo(p, [(x, .6, -2.78), (x, 7.5, -2.2)], .028, "oxido", OXIDO, 5)
    for x in (-3, 3):                                                          # rieles
        caja(p, (x, .04, 0), (.12, .1, 12), "oxido", "6a4a38", .01, 2)
    caja(p, (0, 6.2, 2.28), (4.4, 1.1, .06), "pintura", CREMA, .01, 1.0)
    letras(p, "НОРМА: 0 / DAY", (0, 6.42, 2.32), .34, "pintura", ROJO, ancho=4)
    letras(p, "QUOTA EXCEEDED BY 0%", (0, 5.93, 2.32), .22, "liso", "2a2826", ancho=4)


def grua_giro(p):
    """Gira sobre su origen (encima de la base, a 7.98 m). La pluma apunta a -Z."""
    P2, V = "b8892c", "5f7a63"
    caja(p, (0, .2, .9), (2.6, .3, 5.0), "oxido", OXIDO, .02, 1.2)
    caja(p, (0, 1.35, 2.2), (2.4, 2.0, 2.3), "pintura", V, .06, 1.0)            # sala de máquinas
    caja(p, (0, 2.42, 2.2), (2.7, .1, 2.6), "oxido", OXIDO, .01, 1.0)
    for k in range(5):
        caja(p, (1.215, 1.5 + k * .13, 2.2), (.03, .05, 1.2), "oxido", OXIDO, 0)
    caja(p, (0, .9, 3.75), (2.2, 1.2, .8), "hormigon", HORMIGON, .05)            # contrapeso
    with mover(-1.75, 1.35, -.55):                                              # cabina
        caja(p, (0, -.85, 0), (1.3, .5, 1.5), "pintura", P2, .04)
        caja(p, (0, .95, 0), (1.4, .1, 1.6), "oxido", OXIDO, .02)
        for x in (-.6, .6):
            for z in (-.7, .7):
                caja(p, (x, .15, z), (.09, 1.6, .09), "pintura", P2, .01)
        caja(p, (0, .15, .7), (1.2, 1.55, .04), "pintura", P2, .01)
        caja(p, (0, .15, -.7), (1.12, 1.5, .015), "liso", "2c363a", 0)
        caja(p, (-.62, .15, 0), (.015, 1.5, 1.3), "liso", "2c363a", 0)
        caja(p, (0, -.35, .2), (.5, .1, .5), "liso", "4a2f28", .03)
    # Pluma de celosía
    L = 17.0
    alza = 5.5
    d = Vector((0, alza, -L)).normalized()
    up = Vector((0, d.z * -1, d.y * -1)) * 1
    n = 12
    base = Vector((0, .6, -1.2))
    def esq(i, sx, sy):
        k = i / n
        w = .62 * (1 - .55 * k)
        h = (.25 + .75 * math.sin(math.pi * min(1, k * 1.15 + .08)) ** .6) * .62
        c = base + Vector((0, alza, -L)) * k
        return c + Vector((sx * w, 0, 0)) + Vector((0, L, alza)).normalized() * (sy * h)
    for sx in (-1, 1):
        for sy in (-1, 1):
            tubo(p, [esq(i, sx, sy) for i in range(n + 1)], .055, "pintura", P2, 5)
    for i in range(n):
        for sx in (-1, 1):
            tubo(p, [esq(i, sx, -1), esq(i + 1, sx, 1)], .03, "oxido", OXIDO, 4, False)
        for sy in (-1, 1):
            tubo(p, [esq(i, -1, sy), esq(i + 1, 1, sy)], .03, "oxido", OXIDO, 4, False)
    punta = base + Vector((0, alza, -L))
    rev(p, punta + Vector((0, 0, -.1)), "x", [(0, -.14), (.32, -.14), (.24, 0), (.32, .14), (0, .14)], "oxido", "6a4a38", 14)
    mastil = Vector((0, 5.2, 1.4))
    for s in (-1, 1):
        tubo(p, [(s * 1.0, .4, .2), (s * .2, 5.2, 1.4)], .09, "pintura", P2, 6)
        tubo(p, [(s * 1.0, .4, 3.0), (s * .2, 5.2, 1.4)], .07, "pintura", P2, 6)
        tubo(p, [mastil + Vector((s * .15, 0, 0)), punta + Vector((s * .15, .2, 0))], .022, "metal", "4c4846", 4)
    marca("punta", tuple(punta + Vector((0, -.2, -.35))))


def grua_gancho(p):
    """Cuelga del origen (la punta de la pluma)."""
    for s in (-1, 1):
        tubo(p, [(s * .1, 0, 0), (s * .1, -7.2, 0)], .018, "metal", "4c4846", 4)
    caja(p, (0, -7.4, 0), (.42, .6, .28), "pintura", "c98f2b", .05)
    rev(p, (0, -7.35, 0), "x", [(0, -.24), (.2, -.24), (.2, .24), (0, .24)], "oxido", "6a4a38", 12)
    tubo(p, [(0, -7.7, 0), (0, -7.95, 0), (.18, -8.1, 0), (.22, -8.32, 0), (.05, -8.5, 0), (-.16, -8.42, 0), (-.2, -8.25, 0)], [.06, .06, .075, .08, .075, .06, .02], "oxido", "6a4a38", 8)
    # Una red con la carga del día: una bota
    soga(p, [(0, -8.42, 0), (.12, -9.0, .05)], .015)
    with mover(.12, -9.25, .05, rz=-12):
        caja(p, (0, .08, 0), (.11, .3, .13), "liso", "3a2c22", .03)
        caja(p, (.09, -.08, 0), (.28, .1, .12), "liso", "3a2c22", .03)


# ------------------------------------------------------------------ contenedores y galpón
def _contenedor(p, tin, lema, abierto=False):
    L, W, H = 6.06, 2.44, 2.6
    def chapa(largo, alto, n):
        """Chapa plegada en el plano XY, mirando a +Z."""
        q = []
        d = largo / n
        for i in range(n):
            x = -largo / 2 + i * d
            q += [(x, 0), (x + d * .35, 0), (x + d * .5, -.04), (x + d * .85, -.04)]
        q.append((largo / 2, 0))
        for i in range(len(q) - 1):
            a, b = q[i], q[i + 1]
            for (y0, y1) in ((0, alto * .33), (alto * .33, alto * .7), (alto * .7, alto)):
                v = [p.vert(c) for c in ((a[0], y0, a[1]), (b[0], y0, b[1]), (b[0], y1, b[1]), (a[0], y1, a[1]))]
                uv = [(a[0] / 1.5, y0 / 1.5), (b[0] / 1.5, y0 / 1.5), (b[0] / 1.5, y1 / 1.5), (a[0] / 1.5, y1 / 1.5)]
                p.cara(v, "pintura", uv, T.lin(tin))
                w = [p.vert(Vector(c) - Vector((0, 0, .02))) for c in ((a[0], y0, a[1]), (a[0], y1, a[1]), (b[0], y1, b[1]), (b[0], y0, b[1]))]
                p.cara(w, "oxido", [uv[0], uv[3], uv[2], uv[1]], T.lin("8a7060"))
    for s in (-1, 1):
        with mover(0, .16, s * (W / 2 - .03), ry=0 if s > 0 else 180):
            chapa(L - .2, H - .3, 20)
            letras(p, lema[0], (-.2, 1.5, .012), .5, "liso", CREMA, ancho=4.6)
            letras(p, lema[1], (-.2, .88, .012), .22, "liso", CREMA, ancho=4.4)
    with mover(-L / 2 + .05, .16, 0, ry=-90):
        chapa(W - .2, H - .3, 8)
    caja(p, (0, H - .04, 0), (L - .1, .05, W - .1), "oxido", tin, 0, 1.0)
    caja(p, (0, .15, 0), (L - .1, .06, W - .1), "madera", "7c6c56", 0, 1.0)
    for x in (-1, 1):
        for z in (-1, 1):
            caja(p, (x * (L / 2 - .08), H / 2, z * (W / 2 - .08)), (.16, H, .16), "pintura", tin, .015, 1.2)
        for y in (.08, H - .08):
            caja(p, (x * (L / 2 - .08), y, 0), (.14, .16, W - .3), "pintura", tin, .01, 1.2)
    for z in (-1, 1):
        for y in (.08, H - .08):
            caja(p, (0, y, z * (W / 2 - .07)), (L - .3, .16, .12), "pintura", tin, .01, 1.2)
    for s in (-1, 1):
        with mover(L / 2 - .02, .16, s * (W / 2 - .12), ry=(s * 118 if abierto else 0)):
            caja(p, (.0, 1.13, -s * .56), (.07, 2.2, 1.1), "pintura", tin, .01, .8)
            for q in (.25, .85):
                tubo(p, [(.07, .05, -s * q), (.07, 2.25, -s * q)], .02, "metal", GRIS, 6)
                caja(p, (.09, 1.0, -s * (q - .08)), (.03, .05, .28), "metal", GRIS, .005)
    if abierto:
        for i in range(5):
            with mover(-2.3 + rng.uniform(0, 1.8), .18, rng.uniform(-.6, .6), ry=rng.uniform(0, 90)):
                caja(p, (0, .22, 0), (.6, .44, .5), "madera", varia("a58a6a"), .01)


def galpon(p):
    """18 (x) x 12 (z). El portón, de 5 m, en +Z y otro igual en -Z. Suelo en y=0."""
    AN, FO, AL = 18.0, 12.0, 5.2
    CH = "9fb0ac"
    def panel(x0, x1, y0, y1, z, giro=0):
        """Pared de chapa vieja, a tramos de distinta edad."""
        x = x0
        while x < x1 - .01:
            w = min(1.5, x1 - x)
            with mover(x + w / 2, (y0 + y1) / 2, z, rx=90):
                chapa_ondulada(p, w, y1 - y0, "chapa_techo", varia(rng.choice([CH, CH, "a8a08c", "8a5a40"]), .12), .15, .02, 0, 2)
            x += w
    for s in (1, -1):
        with mover(0, 0, 0, ry=0 if s > 0 else 180):
            panel(-AN / 2, -2.5, .5, AL, FO / 2)
            panel(2.5, AN / 2, .5, AL, FO / 2)
            panel(-2.5, 2.5, 4.0, AL, FO / 2)
            for (a, b) in ((-AN / 2, -2.5), (2.5, AN / 2)):
                caja(p, ((a + b) / 2, .28, FO / 2), (b - a, .56, .25), "hormigon", HORMIGON, .02, 1.0)
            for x in (-2.55, 2.55):
                caja(p, (x, 2.0, FO / 2), (.18, 4.0, .22), "oxido", OXIDO, .01, 1.0)
            caja(p, (0, 4.0, FO / 2 + .06), (10.6, .14, .14), "oxido", OXIDO, .01, 1.0)
    for s in (-1, 1):
        with mover(s * AN / 2, 0, 0, ry=s * 90):
            panel(-FO / 2, FO / 2, .5, AL, 0)
            caja(p, (0, .28, 0), (FO, .56, .25), "hormigon", HORMIGON, .02, 1.0)
            for k in range(-1, 2):                                                 # hastial
                extruir(p, [(-FO / 6 + k * FO / 3 * 0 + 0, 0), (FO / 6, 0), (0, .01)], -.01, .01, "oxido", OXIDO, 0) if False else None
            extruir(p, [(-FO / 2, AL), (FO / 2, AL), (0, AL + 1.9)], -.03, .03, "chapa_techo", "93836c", 0)
            rev(p, (0, AL + .8, .05), "z", [(0, 0), (.45, 0), (.45, .04), (0, .04)], "liso", "2c363a", 14)
    # Hoja del portón corrida a un lado y descolgada
    with mover(4.6, 2.0, FO / 2 + .16, rz=-3):
        caja(p, (0, 0, 0), (2.6, 3.9, .07), "pintura", VERDE, .01, .8)
        with mover(0, 0, .04, rz=33):
            caja(p, (0, 0, 0), (.14, 4.1, .04), "oxido", OXIDO, .005, 1)
    # Cerchas, columnas y techo con agujeros
    for i in range(5):
        x = -AN / 2 + i * AN / 4
        for s in (-1, 1):
            caja(p, (x, AL / 2, s * (FO / 2 - .14)), (.18, AL, .16), "oxido", OXIDO, .01, 1.2)
            tubo(p, [(x, AL, s * FO / 2), (x, AL + 1.86, 0)], .07, "oxido", OXIDO, 5)
            tubo(p, [(x, AL, s * FO / 4), (x, AL + .95, s * FO / 4)], .045, "oxido", OXIDO, 5)
            tubo(p, [(x, AL, 0), (x, AL + .95, s * FO / 4)], .045, "oxido", OXIDO, 5)
        tubo(p, [(x, AL, -FO / 2), (x, AL, FO / 2)], .06, "oxido", OXIDO, 5)
    inc = math.degrees(math.atan2(1.9, FO / 2))
    largo = math.hypot(1.9, FO / 2) + .5
    huecos = {(1, 3), (1, 4), (-1, 8), (1, 9), (-1, 1)}
    for s in (-1, 1):
        with mover(0, AL + .95 + .08, s * (FO / 4 + .08), rx=s * inc):
            for k in range(12):
                x = -AN / 2 + (k + .5) * AN / 12
                if (s, k) in huecos:
                    with mover(x, 0, 0):
                        with mover(0, 0, s * 1.7):
                            chapa_ondulada(p, 1.5, largo - 3.4, "chapa_techo", varia("a08a78", .15), .15, .02, 0, 2)
                    continue
                with mover(x, 0, 0):
                    chapa_ondulada(p, 1.52, largo, "chapa_techo", varia(rng.choice([CH, "a08a78", "8a5a40", CH]), .14), .15, .02, 0, 3)
    # El cartel
    with mover(0, 5.05, FO / 2 + .25):
        caja(p, (0, 0, 0), (12.6, 1.5, .1), "pintura", ROJO, .02, 1.0)
        letras(p, "ALL FISH BELONG TO THE PEOPLE", (0, .34, .06), .5, "pintura", CREMA, ancho=11.8)
        letras(p, "THE PEOPLE HAVE NO FISH", (0, -.34, .06), .4, "pintura", CREMA, ancho=9)
        for x in (-5.9, 5.9):
            extruir_en(p, estrella(.3), (x, -.35, .06))
    with mover(0, 4.7, -FO / 2 - .2, ry=180):
        caja(p, (0, 0, 0), (7, .9, .08), "pintura", CREMA, .02, 1.0)
        letras(p, "РЫБЗАВОД No. 1", (0, .16, .05), .36, "pintura", ROJO, ancho=6)
        letras(p, "(there is no No. 2)", (0, -.24, .05), .18, "liso", "2a2826", ancho=4)
    # Adentro: mesas de limpiar pescado y ganchos
    for x in (-6, -3.2):
        caja(p, (x, .85, -2.2), (2.2, .08, 1.1), "metal", GRIS, .01, .8)
        for a in (-1, 1):
            for b in (-.45, .45):
                caja(p, (x + a, .42, -2.2 + b), (.07, .84, .07), "oxido", OXIDO, .005)
    for i in range(7):
        x = 3.5 + i * .75
        tubo(p, [(x, 4.0, -2.0), (x, 3.0, -2.0), (x + .08, 2.86, -2.0), (x + .13, 2.98, -2.0)], .013, "metal", GRIS, 5)
    tubo(p, [(3, 4.0, -2.0), (8.5, 4.0, -2.0)], .04, "oxido", OXIDO, 6)


def extruir_en(p, con, c, g=.02, mat="pintura", tin=CREMA):
    with mover(*c):
        extruir(p, con, 0, g, mat, tin, .003)


# ------------------------------------------------------------------ faro
def faro(p):
    rev(p, (0, 0, 0), "y", [(4.2, -.6), (4.2, .5), (4.0, .62), (0, .62)], "hormigon", HORMIGON, 20)
    H = 15.0
    r = lambda y: 2.3 - .95 * (y / H) ** .8
    franja = [0, 3, 6, 9, 12, 15]
    for i in range(5):
        a, b = franja[i], franja[i + 1]
        rev(p, (0, .6, 0), "y", [(r(y), y) for y in [a + (b - a) * k / 3 for k in range(4)]], "pintura", ROJO if i % 2 == 0 else CREMA, 24)
    rev(p, (0, .6, 0), "y", [(1.35, H - .4), (1.9, H - .05), (2.15, H), (2.15, H + .16), (0, H + .16)], "hormigon", HORMIGON, 24)
    for k in range(14):
        a = 2 * math.pi * k / 14
        tubo(p, [(2.05 * math.cos(a), H + .7, 2.05 * math.sin(a)), (2.05 * math.cos(a), H + 1.75, 2.05 * math.sin(a))], .025, "oxido", OXIDO, 5)
    for y in (1.2, 1.72):
        tubo(p, [(2.05 * math.cos(2 * math.pi * k / 28), H + y, 2.05 * math.sin(2 * math.pi * k / 28)) for k in range(29)], .025, "oxido", OXIDO, 5, False)
    rev(p, (0, .6, 0), "y", [(1.15, H + .16), (1.15, H + .75), (0, H + .75)], "pintura", CREMA, 16)
    for k in range(8):
        a = 2 * math.pi * k / 8
        tubo(p, [(1.1 * math.cos(a), H + 1.3, 1.1 * math.sin(a)), (1.1 * math.cos(a), H + 3.0, 1.1 * math.sin(a))], .035, "oxido", "4a4a44", 5)
    rev(p, (0, .6, 0), "y", [(1.35, H + 2.4), (1.4, H + 2.5), (.75, H + 3.1), (.2, H + 3.4), (.14, H + 3.7), (0, H + 3.75)], "pintura_roja", "ffffff", 16)
    with mover(0, H + 4.9, 0):
        extruir(p, estrella(.55), -.06, .06, "pintura_roja", "ffffff", .015)
        tubo(p, [(0, -.8, 0), (0, -.2, 0)], .035, "oxido", OXIDO, 6)
    rev(p, (0, .6, 0), "y", [(.2, H + .8), (.42, H + 1.1), (.5, H + 1.5), (.42, H + 1.9), (.2, H + 2.2)], "lampara", "fff0c0", 12)
    # Puerta, ventanas y cartel
    with mover(0, .62, 2.2, rx=-3):
        caja(p, (0, 1.1, 0), (1.3, 2.3, .3), "hormigon", HORMIGON, .03)
        caja(p, (0, 1.05, .13), (.95, 2.0, .1), "madera", "6a5040", .02)
        caja(p, (0, 1.2, .19), (.85, .12, .02), "oxido", OXIDO, .004)
        disco(p, (.33, 1.0, .2), "z", .05, .04, "metal", GRIS, 10)
    for (y, a) in ((6, 0), (10.2, 0), (4, 150), (8.3, 150), (12.4, 150)):
        with mover(0, 0, 0, ry=a):
            caja(p, (0, y + .6, r(y) - .05), (.5, .85, .2), "hormigon", HORMIGON, .02)
            caja(p, (0, y + .6, r(y) + .06), (.34, .68, .02), "liso", "20282c", 0)
    with mover(0, 3.75, 2.22, rx=-3):
        caja(p, (0, 0, 0), (2.3, .7, .06), "madera", "a58a6a", .01)
        letras(p, "LIGHT BY RATION CARD ONLY", (0, .12, .035), .16, "liso", ROJO, ancho=2.1)
        letras(p, "СВЕТ ПО ТАЛОНАМ", (0, -.16, .035), .13, "liso", "2a2826", ancho=1.7)
    choque("cuerpo", (0, 2.5, 0), (4.0, 5, 4.0))


# ------------------------------------------------------------------ el barco varado
def barco_varado(p):
    """Carguero de 36 m a lo largo de Z (proa a -Z). y=0: la línea de quilla."""
    L = 36.0
    n = 22
    def medio(k):  # manga (media) en cada cuaderna, 0 = proa
        return 4.3 * min(1, (math.sin(min(1, k / .34) * math.pi / 2)) ** .75) * (1 - .22 * max(0, (k - .82) / .18) ** 2)
    def cubierta(k):
        return 5.6 + 1.9 * max(0, 1 - k / .22) ** 1.6 + .5 * max(0, (k - .85) / .15)
    filas = []
    def color(y, alto):
        return "6a3a2c" if y < 2.4 else ("cfc6b0" if y < 2.65 else "3c4a50")
    for i in range(n + 1):
        k = i / n
        z = -L / 2 + L * k
        b, h = medio(k), cubierta(k)
        fil = []
        for q in (0, .12, .3, .45, .5, .62, .8, 1.0):
            y = q * h
            if q == .45: y = 2.4
            if q == .5: y = 2.65
            lleno = min(1, (y / 2.0)) ** .5 if y < 2.0 else 1
            aguza = 1 + .12 * (y / h) * max(0, 1 - k / .3)
            adel = -1.8 * (y / h) * max(0, 1 - k / .16)
            fil.append((b * (0.12 + .88 * lleno) * aguza, y, z + adel))
        filas.append(fil)
    m = len(filas[0])
    roto = {(9, 1), (9, 2), (10, 1), (10, 2), (11, 2), (10, 3), (11, 1)}         # el boquete, a estribor
    for s in (-1, 1):
        for i in range(n):
            for j in range(m - 1):
                if s > 0 and (i, j) in roto:
                    continue
                c = [filas[i][j], filas[i + 1][j], filas[i + 1][j + 1], filas[i][j + 1]]
                v = [p.vert((s * x, y, z)) for (x, y, z) in c]
                uv = [(z / 2.4, y / 2.4) for (x, y, z) in c]
                ym = (c[0][1] + c[2][1]) / 2
                oxid = rng.random() < (.55 if ym < 2.4 else .3)
                tin = varia("8a5a44" if oxid else color(ym, 0), .14)
                mat = "oxido" if oxid else "pintura"
                if s < 0:
                    v.reverse(); uv.reverse()
                p.cara(list(reversed(v)), mat, list(reversed(uv)), tin)
                if 6 <= i <= 14:                                                   # cara de adentro (por el boquete)
                    w = [p.vert((s * (x - .06), y, z)) for (x, y, z) in c]
                    if s < 0:
                        w.reverse()
                    p.cara(w, "oxido", uv, T.lin("5a4438"))
    # popa plana
    f = filas[-1]
    for j in range(m - 1):
        v = [p.vert(c) for c in ((-f[j][0], f[j][1], f[j][2]), (f[j][0], f[j][1], f[j][2]), (f[j + 1][0], f[j + 1][1], f[j + 1][2]), (-f[j + 1][0], f[j + 1][1], f[j + 1][2]))]
        p.cara(v, "oxido", [(q % 2, q / 2) for q in range(4)], T.lin("7a5a48"))
    # Cubierta (hundida respecto a la borda) y regala
    for i in range(1, n):
        a, b = filas[i][-1], filas[i + 1][-1]
        y0, y1 = a[1] - .9, b[1] - .9
        v = [p.vert(c) for c in ((-a[0] + .1, y0, a[2]), (-b[0] + .1, y1, b[2]), (b[0] - .1, y1, b[2]), (a[0] - .1, y0, a[2]))]
        p.cara(v, "madera", [(c[0] / 1.2, c[1] / 1.2) for c in ((-a[0], a[2]), (-b[0], b[2]), (b[0], b[2]), (a[0], a[2]))], varia("8a7c66", .1))
    for s in (-1, 1):
        for i in range(n):                                                         # borda por dentro
            a, b = filas[i][-1], filas[i + 1][-1]
            v = [p.vert(c) for c in ((s * (a[0] - .08), a[1], a[2]), (s * (b[0] - .08), b[1], b[2]), (s * (b[0] - .08), b[1] - .95, b[2]), (s * (a[0] - .08), a[1] - .95, a[2]))]
            uv = [(0, 1), (1, 1), (1, 0), (0, 0)]
            if s < 0:
                v.reverse(); uv.reverse()
            p.cara(v, "oxido", uv, T.lin("7a6656"))
        tubo(p, [(s * (q[-1][0] - .02), q[-1][1] + .02, q[-1][2]) for q in filas], .09, "pintura", "3c4a50", 6)
    # Escotillas de bodega
    for z in (-7, -1.5):
        caja(p, (0, 5.05, z), (4.2, .9, 4.2), "oxido", "7a5a48", .05, 1.0)
        for k in range(5):
            if z == -1.5 and k in (2, 3):
                continue
            caja(p, (0, 5.56, z - 1.7 + k * .85), (4.3, .14, .8), "pintura", varia("8a8f7a"), .02, 1.0)
    # Palo de carga
    tubo(p, [(0, 4.7, -4.2), (0, 12.5, -4.2)], [.22, .12], "pintura", "c98f2b", 8)
    for s in (-1, 1):
        tubo(p, [(0, 5.6, -4.2), (s * 1.2, 10.8, -4.2 + s * 5.2)], [.1, .07], "pintura", "c98f2b", 6)
        tubo(p, [(0, 12.3, -4.2), (s * 1.2, 10.8, -4.2 + s * 5.2)], .015, "metal", "4c4846", 4)
        tubo(p, [(0, 12.3, -4.2), (s * 4.0, 5.6, -4.2 - s * 1.5)], .015, "metal", "4c4846", 4)
    # Castillo de popa: tres cubiertas
    for (y, w, z0, z1, t) in ((4.7, 7.0, 4.8, 15.5, CREMA), (7.1, 6.2, 5.6, 14, CREMA), (9.5, 7.4, 6.0, 10.5, CREMA)):
        caja(p, (0, y + 1.2, (z0 + z1) / 2), (w, 2.4, z1 - z0), "pintura", t, .06, 1.0)
        caja(p, (0, y + 2.42, (z0 + z1) / 2), (w + .7, .1, z1 - z0 + .7), "oxido", "8a6a56", .01, 1.2)
        for s in (-1, 1):
            tubo(p, [(s * (w / 2 + .3), y + 3.3, z0 - .3), (s * (w / 2 + .3), y + 3.3, z1 + .3)], .025, "oxido", OXIDO, 5)
            z = z0
            while z < z1:
                tubo(p, [(s * (w / 2 + .3), y + 2.4, z), (s * (w / 2 + .3), y + 3.3, z)], .02, "oxido", OXIDO, 4, False)
                if y < 9:
                    rev(p, (s * (w / 2 + .0), y + 1.45, z + .8), "x", [(.0, -.04), (.27, -.04), (.27, .04), (0, .04)], "metal", GRIS, 12)
                    rev(p, (s * (w / 2 + .01), y + 1.45, z + .8), "x", [(.0, -.045), (.2, -.045), (.2, .045), (0, .045)], "liso", "1c2428", 12)
                z += 1.6
    for k in range(7):                                                             # ventanas del puente de mando
        caja(p, (-3.0 + k * 1.0, 11.2, 5.98), (.8, .8, .04), "liso", "1c2428", 0)
        caja(p, (-3.0 + k * 1.0, 11.65, 5.96), (.9, .06, .06), "oxido", OXIDO, 0)
    # Chimenea con la estrella
    rev(p, (0, 9.6, 12.4), "y", [(1.25, 0), (1.2, 2.2)], "pintura", "2c2a28", 16)
    rev(p, (0, 11.8, 12.4), "y", [(1.2, 0), (1.18, 1.1)], "pintura", ROJO, 16)
    rev(p, (0, 12.9, 12.4), "y", [(1.18, 0), (1.15, .7), (.95, .7), (.95, .1), (0, .1)], "pintura", "2c2a28", 16)
    for s in (-1, 1):
        with mover(s * 1.19, 12.35, 12.4, ry=s * 90):
            extruir(p, estrella(.45), 0, .03, "pintura", "d9b64a", .004)
    # Nombre
    for s in (-1, 1):
        with mover(s * 4.38, 4.9, 9.5, ry=s * 90):
            letras(p, "UNSINKABLE COMRADE", (0, 0, .0), .62, "liso", CREMA, ancho=9.5, grosor=.1)
    with mover(0, 4.4, L / 2 + .02):
        letras(p, "НЕПОТОПЛЯЕМЫЙ", (0, .3, 0), .45, "liso", CREMA, ancho=6, grosor=.06)
        letras(p, "PORT OF NOWHERE", (0, -.4, 0), .32, "liso", CREMA, ancho=4.5, grosor=.06)
    # Ancla y cadena
    with mover(3.3, 4.0, -15.2, ry=60):
        tubo(p, [(0, .8, 0), (0, -.7, 0)], .08, "oxido", OXIDO, 6)
        tubo(p, [(-.6, -.3, 0), (-.35, -.7, 0), (0, -.8, 0), (.35, -.7, 0), (.6, -.3, 0)], .08, "oxido", OXIDO, 6)
    # Hélice y timón
    for k in range(4):
        with mover(0, 1.4, L / 2 + .5, rz=k * 90 + 20):
            with mover(0, .75, 0, ry=35):
                extruir(p, redondeo(.6, 1.3, .28, 3), -.04, .04, "bronce", BRONCE, .02)
    rev(p, (0, 1.4, L / 2 + .3), "z", [(.22, -.6), (.24, .1), (.1, .5), (0, .55)], "bronce", BRONCE, 10)
    caja(p, (0, 1.7, L / 2 + 1.5), (.16, 2.8, 1.2), "oxido", OXIDO, .04)


# ------------------------------------------------------------------ chico: redes, cajas, boyas, carteles
def _malla(p, puntos, nx, ny, r=.008, tin="6a7a60"):
    """Red: puntos(u, v) da la posición; hilos finos de sección triangular."""
    for i in range(nx + 1):
        tubo(p, [puntos(i / nx, j / ny) for j in range(ny + 1)], r, "madera", tin, 3, False)
    for j in range(ny + 1):
        tubo(p, [puntos(i / nx, j / ny) for i in range(nx + 1)], r, "madera", tin, 3, False)


def tendal_redes(p):
    for x in (-1.9, 1.9):
        with mover(x, 0, 0):
            tubo(p, [(0, 0, -.5), (0, 2.1, 0)], .05, "madera", "8a7a62", 6)
            tubo(p, [(0, 0, .5), (0, 2.1, 0)], .05, "madera", "8a7a62", 6)
    tubo(p, [(-2.2, 2.05, 0), (2.2, 2.05, 0)], .045, "madera", "8a7a62", 6)
    for s in (-1, 1):
        _malla(p, lambda u, v: (-1.8 + 3.6 * u, 2.08 - (1.45 + .25 * math.sin(u * 7 + s)) * v, s * (.06 + .5 * v + .06 * math.sin(u * 11))), 16, 8, .007, "5f7a63" if s > 0 else "7a6a50")
        for k in range(6):
            bola(p, (-1.7 + k * .68, .58 - .25 * math.sin((k * .68 + .1) / 3.6 * 7 + s), s * .58), .07, "pintura", ROJO if k % 2 else "c98f2b", 8, 5)


def redes(p):
    """Montón de red en el suelo con boyas de corcho."""
    esculpir(p, lambda q: [bola(q, (0, .1, 0), .7, "liso", None, 14, 8, .45), bola(q, (.55, .06, .2), .5, "liso", None, 12, 6, .4), bola(q, (-.45, .08, -.25), .5, "liso", None, 12, 6, .5)], "hierba", "4a5a48", .07, 2, 700, .12)
    _malla(p, lambda u, v: (1.35 * (u - .5) * 1.7, .06 + .36 * math.sin(math.pi * u) * math.sin(math.pi * v) + .05 * math.sin(u * 23 + v * 17), 1.7 * (v - .5)), 13, 10, .012, "7a8a68")
    for k in range(9):
        a = k * .8
        bola(p, (.85 * math.cos(a) * rng.uniform(.6, 1.1), .12 + rng.uniform(0, .14), .75 * math.sin(a) * rng.uniform(.6, 1.1)), .085, "pintura", rng.choice([ROJO, "c98f2b", CREMA]), 8, 5)
    soga(p, [(.9 * math.cos(k * .7) + .1, .04, .8 * math.sin(k * .7)) for k in range(10)], .018)


def _pez(p, x, y, z, ry, k=1.0, tin="8f9a9c"):
    with mover(x, y, z, ry=ry, esc=k):
        tubo(p, [(-.17, 0, 0), (-.12, 0, 0), (-.03, 0, 0), (.07, 0, 0), (.13, 0, 0)], [.004, .03, .042, .025, .012], "liso", tin, 7, True, (.6, 1.25))
        extruir(p, [(.12, 0), (.2, .055), (.18, 0), (.2, -.055)], -.004, .004, "liso", "6f7a7c", 0)


def caja_pescado(p):
    """Se registra. Cajón de madera con hielo derretido y casi nada."""
    for s in (-1, 1):
        for y in (.07, .18, .29):
            caja(p, (0, y, s * .24), (.8, .095, .018), "madera", varia("a58a6a"), .003, .5)
            caja(p, (s * .39, y, 0), (.018, .095, .48), "madera", varia("a58a6a"), .003, .5)
        for x in (-.37, .37):
            caja(p, (x, .18, s * .22), (.04, .33, .03), "madera", "8a7050", .003)
    caja(p, (0, .02, 0), (.78, .02, .46), "madera", "8a7050", 0)
    caja(p, (0, .15, 0), (.74, .1, .43), "liso", "9fb0b2", .03, .15)
    for i in range(5):
        _pez(p, rng.uniform(-.2, .15), .22, -.16 + i * .08, rng.uniform(-15, 15), 1.0, rng.choice(["8f9a9c", "7a868c", "a09a88"]))
    letras(p, "PEOPLE'S FISH", (0, .18, .252), .07, "liso", ROJO, ancho=.6, grosor=.004)


def cajas_pila(p):
    for (x, y, z, r) in ((0, 0, 0, 4), (.02, .36, .03, -6), (.9, 0, .1, 12), (0, .72, 0, 18)):
        with mover(x, y, z, ry=r):
            for s in (-1, 1):
                for q in (.07, .18, .29):
                    caja(p, (0, q, s * .24), (.8, .095, .018), "madera", varia("a58a6a"), .003, .5)
                    caja(p, (s * .39, q, 0), (.018, .095, .48), "madera", varia("a58a6a"), .003, .5)
            caja(p, (0, .04, 0), (.77, .03, .46), "madera", "6a5844", 0)


def nasa(p):
    """Trampa de cangrejos."""
    for x in (-.45, -.15, .15, .45):
        tubo(p, [(x, 0, .28)] + [(x, .28 + .28 * math.sin(a), .28 * math.cos(a)) for a in [math.pi * k / 8 for k in range(9)]] + [(x, 0, -.28), (x, 0, .28)], .013, "madera", "8a7050", 5, False)
    _malla(p, lambda u, v: (-.45 + .9 * u, .28 + .28 * math.sin(math.pi * v), .28 * math.cos(math.pi * v)), 9, 9, .005, "5a6a50")
    for s in (-1, 1):
        _malla(p, lambda u, v: (s * .45, .03 + .5 * v * (1 - .3 * abs(2 * u - 1)), -.27 + .54 * u), 5, 4, .005, "5a6a50")
    caja(p, (0, .02, 0), (.95, .03, .56), "madera", "7a6a54", .004)


def boya(p):
    """Boya del Estado: 4 m. y=0: la línea del agua."""
    rev(p, (0, 0, 0), "y", [(0, -.9), (.7, -.8), (1.15, -.3), (1.2, .25), (1.0, .5), (0, .55)], "pintura_roja", "ffffff", 18)
    rev(p, (0, 0, 0), "y", [(1.21, -.12), (1.24, 0), (1.21, .1)], "pintura", ALGA, 18)
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        tubo(p, [(.8 * math.cos(a), .5, .8 * math.sin(a)), (.26 * math.cos(a), 3.0, .26 * math.sin(a))], .045, "pintura", ROJO, 6)
    for (y, r) in ((1.3, .62), (2.2, .42)):
        tubo(p, [(r * math.cos(math.pi / 4 + k * math.pi / 2), y, r * math.sin(math.pi / 4 + k * math.pi / 2)) for k in range(5)], .03, "oxido", OXIDO, 5)
    rev(p, (0, 3.0, 0), "y", [(.32, 0), (.32, .07), (.14, .1), (.14, .16), (0, .16)], "oxido", OXIDO, 12)
    rev(p, (0, 3.1, 0), "y", [(.12, .05), (.13, .3), (.07, .38), (0, .4)], "lampara", "ff5040", 10)
    for s in (-1, 1):
        with mover(0, 1.75, s * .56, rx=s * -12, ry=0 if s > 0 else 180):
            caja(p, (0, 0, 0), (1.5, .85, .04), "pintura", CREMA, .01, .6)
            letras(p, "СТОЙ", (0, .22, .025), .24, "liso", ROJO, ancho=1.0)
            letras(p, "THE STATE ENDS HERE", (0, -.05, .025), .13, "liso", "2a2826", ancho=1.35)
            letras(p, "(SO DO YOU)", (0, -.26, .025), .11, "liso", "2a2826", ancho=.8)
    for k in range(3):
        bola(p, (1.05 * math.cos(k * 2.3), .47, 1.05 * math.sin(k * 2.3)), .05, "liso", "d8d4c4", 6, 4)


def boya_chica(p):
    """Flotador de la línea que une las boyas."""
    rev(p, (0, 0, 0), "y", [(0, -.22), (.2, -.12), (.24, .02), (.18, .16), (.06, .22), (.05, .34), (0, .35)], "pintura", "c98f2b", 10)
    rev(p, (0, 0, 0), "y", [(.243, -.03), (.25, .02), (.24, .06)], "pintura", ROJO, 10)


def arco_puerto(p):
    """Portada de la entrada: 11 m de luz, con letras grandes. Se entra por debajo (mira a +Z)."""
    for x in (-6, 6):
        caja(p, (x, .35, 0), (1.5, .7, 1.5), "hormigon", HORMIGON, .05, .8)
        for (a, b) in ((-.4, -.4), (.4, -.4), (-.4, .4), (.4, .4)):
            tubo(p, [(x + a, .6, b), (x + a * .8, 6.4, b * .8)], .06, "oxido", OXIDO, 6)
        for k in range(6):
            y = .8 + k * .95
            s = 1 if k % 2 else -1
            for b in (-.38, .38):
                tubo(p, [(x - s * .38, y, b), (x + s * .38, y + .9, b)], .03, "oxido", OXIDO, 4, False)
    for y in (5.6, 6.6):
        for z in (-.3, .3):
            tubo(p, [(-6.5, y, z), (6.5, y, z)], .06, "oxido", OXIDO, 6)
    for k in range(13):
        x = -6 + k
        tubo(p, [(x, 5.6, .3), (x + (1 if k % 2 else 0) * .0, 6.6, .3)], .03, "oxido", OXIDO, 4, False)
    letras(p, "PORT OF ETERNAL ARRIVALS", (0, 7.2, .3), .85, "pintura", ROJO, ancho=12.2, grosor=.12)
    with mover(0, 6.1, .4):
        caja(p, (0, 0, 0), (9.4, .7, .05), "pintura", CREMA, .01, 1.0)
        letras(p, "ПОРТ", (-3.9, 0, .03), .34, "liso", ROJO)
        letras(p, "NOBODY LEAVES. NOBODY WANTS TO. ASK ANYONE.", (.75, 0, .03), .24, "liso", "2a2826", ancho=7.4)
    with mover(0, 8.5, .3):
        extruir(p, estrella(.8), -.08, .08, "pintura_roja", "ffffff", .02)
    tubo(p, [(0, 6.6, .3), (0, 8.0, .3)], .05, "oxido", OXIDO, 6)
    for x in (-6, 6):
        with mover(x, 2.4, .5):
            caja(p, (0, 0, 0), (1.15, 1.5, .05), "madera", "a58a6a", .01)


def cartel_playa(p):
    for x in (-.85, .85):
        tubo(p, [(x, -.4, 0), (x * 1.02, 2.2, 0)], .05, "madera", "8a7a62", 7)
    with mover(0, 1.6, .06, rz=-2):
        for k in range(4):
            caja(p, (0, -.42 + k * .28, 0), (2.2, .265, .035), "madera", varia("d8ceb8", .1), .006, .8)
        letras(p, "ПЛЯЖ No. 1", (0, .36, .022), .22, "liso", ROJO, ancho=1.5)
        letras(p, "SMILING IS MANDATORY", (0, .06, .022), .16, "liso", "2a2826", ancho=1.95)
        letras(p, "SWIMMING IS TREASON", (0, -.2, .022), .16, "liso", "2a2826", ancho=1.95)
        letras(p, "BEYOND THE FIRST BUOY", (0, -.42, .022), .1, "liso", ROJO, ancho=1.5)


def cartel_frontera(p):
    for x in (-.7, .7):
        caja(p, (x, 1.1, 0), (.09, 2.5, .09), "hormigon", HORMIGON, .01)
    caja(p, (0, 1.75, .07), (1.9, 1.05, .04), "pintura", CREMA, .01, .6)
    caja(p, (0, 2.12, .093), (1.86, .28, .01), "pintura", ROJO, 0, .6)
    letras(p, "ГРАНИЦА  BORDER", (0, 2.12, .1), .17, "liso", CREMA, ancho=1.7, grosor=.006)
    letras(p, "BEYOND: CAPITALISM", (0, 1.82, .095), .15, "liso", "2a2826", ancho=1.65, grosor=.006)
    letras(p, "IT IS EXACTLY THE SAME", (0, 1.6, .095), .11, "liso", "2a2826", ancho=1.55, grosor=.006)
    letras(p, "BUT WITH MORE YOGURT", (0, 1.42, .095), .11, "liso", "2a2826", ancho=1.5, grosor=.006)


def alambrada(p):
    """8 m de frontera a lo largo de X: postes de hormigón, alambre de púas en dos alturas y rollos arriba."""
    for x in (-4, -1.33, 1.33):
        with mover(x, 0, 0, rz=rng.uniform(-2, 2)):
            caja(p, (0, 1.2, 0), (.15, 2.9, .15), "hormigon", varia(HORMIGON, .1), .015, 1.0)
            with mover(0, 2.62, .16, rx=38):
                caja(p, (0, .2, 0), (.11, .6, .11), "hormigon", HORMIGON, .012)
    for k in range(9):
        y = .2 + k * .29
        tubo(p, [(-4, y, 0), (-1.33, y - rng.uniform(0, .04), 0), (1.33, y, 0), (4, y, 0)], .008, "metal", "5a5048", 3, False)
        for i in range(16):
            x = -3.8 + i * .5 + rng.uniform(-.05, .05)
            tubo(p, [(x - .025, y + .03, .02), (x + .025, y - .03, -.02)], .005, "metal", "5a5048", 3, False)
    for t in range(2):                                                         # rollo de púas arriba
        tubo(p, [(-4 + 8 * k / 60, 2.95 + .3 * math.sin(k * math.pi / 3 + t), .35 + .3 * math.cos(k * math.pi / 3 + t)) for k in range(61)], .009, "metal", "6a5a4c", 3, False)


def basura(p, cual):
    """Trozos que flotan. y=0: el agua."""
    if cual == 0:
        for (x, z, r, l) in ((0, 0, 10, 1.6), (.35, .1, -14, 1.2)):
            with mover(x, .02, z, ry=r + 90, rx=2):
                caja(p, (0, 0, 0), (l, .05, .2), "madera", varia("8a7a62"), .008)
        with mover(-.4, .07, .3, rz=80, ry=40):
            rev(p, (0, 0, 0), "y", [(0, -.13), (.04, -.13), (.042, .04), (.016, .09), (.016, .15), (0, .15)], "liso", "4a6a48", 8)
    elif cual == 1:
        goma(p, (0, .02, 0), .34, .13, "y")
        with mover(.7, .05, .2, rx=88, ry=20):
            rev(p, (0, 0, 0), "y", [(0, -.1), (.045, -.1), (.045, .1), (0, .1)], "pintura", ROJO, 9)
    else:
        with mover(0, .06, 0, ry=25, rz=12):
            caja(p, (0, 0, 0), (.6, .4, .45), "madera", varia("a58a6a"), .01)
            letras(p, "YOGURT", (0, 0, .23), .1, "liso", ROJO, ancho=.45, grosor=.004)
        for k in range(3):
            with mover(.7 + k * .22, .02, .1 * k, ry=k * 50, rx=90):
                rev(p, (0, 0, 0), "y", [(0, -.09), (.03, -.09), (.032, .03), (.012, .07), (.012, .11), (0, .11)], "liso", "5a7a80", 7)


hacer("puente_tramo", puente_tramo, False)
hacer("puente_tramo_roto", lambda p: puente_tramo(p, True), False)
hacer("puente_pila", puente_pila, False)
hacer("puente_estribo", puente_estribo, False)
hacer("losa", losa, False)
hacer("muro", muro, False)
hacer("muro_liso", lambda p: muro(p, False), False)
hacer("bolardo", bolardo)
hacer("escalera", escalera, False)
hacer("muelle", muelle, False)
hacer("embarcadero", embarcadero, False)
hacer("grua_base", grua_base, alcance=1.0)
hacer("grua_giro", grua_giro, False)
hacer("grua_gancho", grua_gancho, False)
hacer("contenedor_rojo", lambda p: _contenedor(p, "9c3a2c", ("COMRADE CARGO", "CONTENTS: HOPE (EXPIRED)")))
hacer("contenedor_verde", lambda p: _contenedor(p, "5f7a63", ("ПУСТО / EMPTY", "PLEASE DO NOT STEAL THE EMPTINESS")))
hacer("contenedor_ocre", lambda p: _contenedor(p, "b8822c", ("SURPLUS", "LEFT BOOTS ONLY"), True))
hacer("galpon", galpon, alcance=1.0, mugre=.3)
hacer("faro", faro, alcance=1.2, mugre=.3)
hacer("barco_varado", barco_varado, alcance=1.4)
hacer("tendal_redes", tendal_redes)
hacer("redes", redes, alcance=.5)
hacer("caja_pescado", caja_pescado, alcance=.4)
hacer("cajas_pila", cajas_pila, alcance=.5)
hacer("nasa", nasa, alcance=.4)
hacer("boya", boya, False)
hacer("boya_chica", boya_chica, False)
hacer("arco_puerto", arco_puerto)
hacer("cartel_playa", cartel_playa)
hacer("cartel_frontera", cartel_frontera)
hacer("alambrada", alambrada)
for i in range(3):
    hacer("basura_%d" % i, lambda p: basura(p, i), False)
