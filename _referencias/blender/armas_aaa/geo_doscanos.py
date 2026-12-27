"""Escopeta de caza de dos caños paralelos con martillos a la vista, inspirada en las TOZ soviéticas (calibre 12, 1120 mm, caños de 710).
Medidas en mm. El eje de los caños está a y = EJE; Y(d) = distancia a ese eje. La bisagra es PF, PY."""
import math
from formas_largas import *

EJE = 48.0
PF, PY, PR = 160.0, 22.0, 11.5         # perno de la bisagra y radio de la rodilla
CARA = 110.0                            # plano de los culotes
NITIDEZ = {"canos": 1.0}
def Y(d): return EJE + d

TECHO = pchip([(-300, -50), (-285, -48), (-200, -38), (-105, -27.5), (-86, -27.2), (-68, -31), (-48, -34), (-20, -31), (0, -27), (25, -19), (52, -10.5), (70, -3), (88, 6.5), (100, 11.8), (112, 14)])
PISO = pchip([(-300, -172), (-285, -174), (-200, -138), (-120, -104), (-86, -91), (-66, -86), (-44, -84.5), (-22, -78), (0, -67), (25, -56), (52, -47.5), (88, -40), (112, -37.6), (175, -37.5)])
ANCHO = pchip([(-300, 20.5), (-285, 21.5), (-160, 20.5), (-95, 17.5), (-55, 16.8), (-20, 17), (0, 17.6), (25, 20), (52, 23.4), (80, 25.6), (112, 26.6), (175, 26.2)])
CUAD = pchip([(-300, 2.6), (-100, 2.3), (-40, 2.05), (0, 2.2), (40, 2.9), (70, 3.6), (175, 4.6)])
HUEVO = pchip([(-300, .14), (-100, .22), (-40, .08), (0, .0), (175, .0)])
RC = pchip([(110, 14.0), (175, 13.5), (250, 12.2), (400, 11.2), (600, 10.7), (800, 10.5), (820, 10.5)])
def XC(f): return 13.6 - 2.7 * (f - 110) / 710           # los dos caños se juntan hacia la boca


# dónde se gasta: crestas de los martillos, palanca, seguro, canto de los culotes, picado, guardamanos bajo la mano, boca, gatillos, guardamonte y cantonera
ROCES = [(56, 64, 24, 12, 7, 8, 1), (56, 64, -24, 12, 7, 8, 1), (38, 43, 0, 14, 6, 9, .9), (24, 28, 0, 9, 7, 8, .8), (112, 60, 0, 5, 16, 28, .9), (100, 58, 0, 14, 12, 28, .5), (160, 22, 27, 14, 14, 4, .7), (160, 22, -27, 14, 14, 4, .7),
         (-30, -5, 0, 50, 34, 20, .6), (290, 26, 26, 70, 18, 8, .7), (290, 26, -26, 70, 18, 8, .8), (290, 20, 0, 80, 8, 24, .5), (819, 48, 0, 6, 14, 26, 1), (62, -28, 0, 28, 6, 9, .8), (52, -14, 0, 26, 14, 5, .5),
         (-303, -60, 0, 7, 64, 24, .6), (-190, 8, 0, 90, 10, 20, .5), (480, 48, 0, 120, 16, 26, .35), (72, 24, 29, 24, 14, 4, .4), (72, 24, -29, 24, 14, 4, .4)]


def corte(f, crece=0.0, seg=36):
    return seccion(f, Y(TECHO(f)), Y(PISO(f)), ANCHO(f), CUAD(f), HUEVO(f), seg, crece)


def inclinar(o, s):
    """Lleva una pieza hecha a x = 13.6 a la línea del caño (s = +1 derecho, -1 izquierdo)."""
    for v in o.data.vertices: v.co.x = s * (v.co.x + (XC(v.co.y / MM) - 13.6) * MM)
    if s < 0: o.data.flip_normals()
    return o


def cartucho(f, y, x, seg=32):
    """Calibre 12: culote de latón con fulminante, cuerpo de cartón rojo y cierre rebordeado con su disco."""
    lat = torno([(1.1, 0), (1.1, 2.7), (0, 2.8), (0, 3.4), (.35, 3.5), (.35, 4.6), (0, 4.8), (0, 10.7), (.4, 11.1), (1.6, 11.1), (1.9, 10.3), (15.6, 10.25), (16, 10.05)], y, x, "laton_vaina", seg)
    car = torno([(15.9, 10.12), (67.6, 10.1), (69.4, 9.4), (69.6, 8.5), (68.6, 7.9), (66.6, 7.8), (66.4, 0)], y, x, "carton", seg)
    return [mueve(lat, f), mueve(car, f)]


def suave(pts, n):
    """Pasa una curva suave por los puntos (o por las medidas de la sección) y la devuelve con n muestras."""
    k = [pchip([(i, p[j]) for i, p in enumerate(pts)]) for j in range(len(pts[0]))]
    return [tuple(q(i * (len(pts) - 1) / (n - 1)) for q in k) for i in range(n)]


def grueso(o, s):
    """Refleja al lado izquierdo si s < 0."""
    if s < 0:
        for v in o.data.vertices: v.co.x = -v.co.x
        o.data.flip_normals()
    return o


def hacer():
    A = nodo("arma")
    # ------------------------------------------------------------ culata de nogal
    fs = [-300, -297, -288, -274, -260, -240, -220, -195, -170, -150, -130, -118, -108, -94, -82, -70, -58, -45, -30, -15, 0, 15, 32, 56]
    m = loft([corte(f, -2 if f == -300 else (-.6 if f == -297 else 0)) for f in fs], "nogal"); pon(A, m)
    # cantonera de baquelita negra, con su filete
    pon(A, bisel(loft([corte(-309, -2.2), corte(-307.5, .1), corte(-301.5, .3), corte(-299.5, .2)], "baquelita_oscura"), .6, 1, 40))
    for y in (-72, -146): pon(A, mueve(gira(tornillo(0, 0, 0, 4.2, "acero_oscuro", 1, .5, 35, 14, "y"), 90, (0, 0, 0), "x"), -309, Y(y)))
    # anilla de la correa
    pon(A, torno([(0, 0), (0, 4.6), (1.2, 4.4), (5, 2.4), (7, 2.4), (7, 0)], 0, 0, "acero_gastado", 12, "y")); q = NODOS[A]["mallas"][-1]; gira(q, 180, (0, 0, 0)); mueve(q, -215, Y(PISO(-215)) + 1)
    pon(A, barra([(-215 + 9 * math.cos(t) * .55, Y(PISO(-215)) - 12 + 8 * math.sin(t), 15 * math.sin(t) * 0) for t in [math.tau * k / 24 for k in range(24)]], (1.5, 1.5), "acero_gastado", 10, cerrado=True))

    # ------------------------------------------------------------ báscula
    b = loft([corte(f, .45 if f < 112 else 0) for f in (50, 60, 70, 80, 90, 100, 112, 130, 150, 173)], "bascula")
    # plano de asiento, cara de los culotes y rodilla redonda de la bisagra
    corta(b, prisma([(CARA, 33.5), (190, 33.5), (190, 90), (CARA, 90)], -40, 40, "fy", "acero_gastado"))
    ro = prisma([(PF, -10), (200, -10), (200, 60), (PF, 60)], -40, 40, "fy", "bascula")
    corta(ro, torno([(-41, PR), (41, PR)], PF, PY, "acero_gastado", 40, "x")); corta(b, ro)
    # ranuras de verdad para los ganchos de los caños
    corta(b, prisma([(112.6, 13.2), (153, 13.2), (153, 40), (112.6, 40)], -5.3, 5.3, "fy", "acero_oscuro"))
    pon(A, bisel(b, .7, 1, 34))
    pon(A, torno([(-26.8, 0), (-26.8, 4.6), (-26.2, 5.2), (26.2, 5.2), (26.8, 4.6), (26.8, 0)], PF, PY, "acero_gastado", 18, "x"))
    # orejas de tambor detrás de cada recámara (fondo plano), con el tapón ranurado y la aguja percutora
    for s in (-1, 1):
        o = torno([(84.6, 0), (84.6, 9.6), (85.2, 11.0), (86.8, 12.6), (89.4, 13.8), (93, 14.5), (100, 14.7), (114, 14.7), (114, 0)], Y(0), 13.6, "bascula", 40)
        corta(o, prisma([(CARA, 0), (CARA + 20, 0), (CARA + 20, 90), (CARA, 90)], -20, 60, "fy", "acero_gastado"), prisma([(60, 0), (130, 0), (130, 33), (60, 33)], -20, 60, "fy", "bascula"))
        pon(A, grueso(bisel(o, .5, 1, 34), s))
        g = mueve(gira(tornillo(0, 0, 0, 5.6, "bascula", 1, .5, 35, 24, "y"), 90, (0, 0, 0), "x"), 84.7, Y(3), 15); pon(A, grueso(g, s))
        g = torno([(78.8, 0), (78.8, 1.1), (79.3, 1.6), (85, 1.6), (85, 0)], Y(5), 16.2, "acero_oscuro", 14); pon(A, grueso(g, s))
        pon(A, torno([(109, 3.3), (110.1, 3.3), (110.1, 2.4), (109.7, 1.5), (110.35, 1.2), (110.35, 0)], Y(0), s * 13.6, "acero_oscuro", 14))
        # platina lateral con su filete
        pl = [(36, Y(-27)), (44, Y(-18)), (62, Y(-13.5)), (84, Y(-13)), (101, Y(-13)), (106, Y(-19)), (106, Y(-33)), (98, Y(-38.5)), (70, Y(-41)), (50, Y(-42)), (39, Y(-37))]
        p = prisma(redondear(pl, [4, 8, 8, 3, 3, 3, 4, 6, 8, 5, 4]), 15, 27.6, "fy", "bascula")
        for v in p.data.vertices:
            if v.co.x > .02: v.co.x = (ANCHO(v.co.y / MM) + 1.5) * MM
        pon(A, grueso(bisel(p, .6, 1, 34), s))
        for f, y in ((47, -32), (99, -25)): pon(A, tornillo(f, Y(y), s * (ANCHO(f) + 1.4), 2.7, "acero_oscuro", s, .5, 30 + f, 12))
    # rabera de arriba, a ras de la madera
    ts = [(-42, .2), (-30, .5), (-10, .5), (10, .5), (30, .6), (54, .8)]
    r = prisma([(f, Y(TECHO(f) + d)) for f, d in ts] + [(f, Y(TECHO(f) - 4)) for f, d in reversed(ts)], -5, 5, "fy", "bascula"); pon(A, bisel(r, .5, 1, 50))
    pon(A, gira(tornillo(-28, Y(TECHO(-28) + .4), 0, 3.3, "acero_oscuro", 1, .4, 70, 12, "y"), 6, (-28, Y(TECHO(-28)), 0)))
    # seguro deslizante
    pon(A, bisel(caja(24, Y(TECHO(24) + 1.4), 0, 10, 3, 6.4, "acero_gastado"), .8, 1)); gira(NODOS[A]["mallas"][-1], 17, (24, Y(TECHO(24)), 0))

    # ------------------------------------------------------------ palanca de arriba
    P = nodo("palanca", (88, Y(9), 0), "arma")
    pon(P, barra([(97, Y(12.6), 0), (92, Y(12), 0), (84, Y(9.4), 0), (72, Y(3.2), 0), (60, Y(-1.8), 0), (50, Y(-4.6), 0), (42, Y(-5.2), 0), (36, Y(-4.4), 0), (34, Y(-4.4), 0)],
                 [(3, 1), (6.4, 2.2), (6.2, 2.8), (4.4, 2.8), (3.8, 2.4), (4.6, 2.2), (6.4, 2.0), (5.6, 1.8), (3, 1)], "acero_gastado", 18, 2.6))
    # ------------------------------------------------------------ martillos (montados hacia atrás)
    for i, s in ((1, 1), (2, -1)):
        H = nodo("martillo_%d" % i, (70, Y(-20), s * 28), "arma")
        c = [(70, Y(-24), 28.8), (70, Y(-14), 29.4), (69, Y(-4), 29.2), (71, Y(4), 26.4), (76, Y(7.5), 21.6), (80.4, Y(5), 16.4)]
        cu = barra(suave(c, 16), suave([(2.6, 5.8), (2.6, 6.2), (2.7, 4.6), (3.2, 4.4), (4.0, 4.2), (3.7, 3.5)], 16), "acero_pavonado", 16, 2.8, (0, 0, 1))
        cr = barra(curva((72, Y(4), 26), (68, Y(13), 25.4), (62, Y(15), 24.6), (53, Y(17.5), 24), 12), suave([(2.6, 3.4), (2.6, 2.9), (2.8, 2.4), (3.2, 2.0), (3.8, 1.7), (4.0, 1.4), (3.0, .9)], 13), "acero_pavonado", 16, 2.6, (0, 0, 1))
        disco = torno([(25, 0), (25, 6.8), (30.6, 6.8), (31.4, 6.0), (31.4, 0)], 70, Y(-20), "acero_pavonado", 32, "x"); tr = tornillo(70, Y(-20), 31.2, 3.2, "acero_oscuro", 1, .7, 55, 12)
        pon(H, *[grueso(gira(o, 38, (70, Y(-20), 0)), s) for o in (cu, cr, bisel(disco, .3, 1), tr)])

    # ------------------------------------------------------------ guardamonte y dos gatillos
    pon(A, barra([(104, Y(-38.4), 0), (92, Y(-40), 0)] + curva((86, Y(-41.4), 0), (78, Y(-46), 0), (80, Y(-76), 0), (56, Y(-76.5), 0), 12) + curva((56, Y(-76.5), 0), (24, Y(-77), 0), (26, Y(-68), 0), (9, Y(-65.6), 0), 12)[1:] + [(-8, Y(PISO(-8) - 1.0), 0), (-30, Y(PISO(-30) - .8), 0), (-52, Y(PISO(-52) - .4), 0), (-60, Y(PISO(-60) + .8), 0)],
                 [(5, 1.2), (6, 1.5)] + [(5.6, 1.5)] * 5 + [(6.8, 1.5)] * 15 + [(6.2, 1.5)] * 5 + [(5.8, 1.5), (5.4, 1.4), (4.4, 1.2), (3, .8)], "acero_pavonado", 8, 3))
    pon(A, tornillo(-40, Y(PISO(-40) - 2.0), 0, 2.9, "acero_oscuro", -1, .5, 15, 12, "y"))
    pon(A, bisel(caja(48, Y(-49.6), 0, 74, 5, 13, "acero_pavonado"), .6, 1)); gira(NODOS[A]["mallas"][-1], 13, (48, Y(-49.6), 0))
    for n, f in (("gatillo", 63), ("gatillo_2", 39)):
        y0 = -48 if f > 50 else -53
        G = nodo(n, (f, Y(y0), 0), "arma")
        pon(G, barra(curva((f + 1, Y(y0 + 3), 0), (f + 5, Y(y0 - 11), 0), (f - 8, Y(y0 - 13), 0), (f + 1, Y(-73.4), 0), 9), [(2.7, 3.4), (2.7, 3.2), (2.8, 2.9), (3, 2.5), (3.2, 2.1), (3.2, 1.9), (3.2, 1.7), (3.1, 1.6), (2.8, 1.4), (2, .9)], "acero_gastado", 8, 2.8))

    # ------------------------------------------------------------ CAÑOS (giran en la bisagra)
    C = nodo("canos", (PF, PY, 0), "arma")
    ganchos = prisma([(111, 33.4), (111, 46), (175, 46), (175, 33.4)], -25.2, 25.2, "fy", "acero_gastado")
    ex = [(110, RC(110)), (140, 13.8), (175, 13.5), (215, 12.8), (250, 12.2), (320, 11.65), (400, 11.2), (600, 10.7), (819, 10.5), (820, 10.0)]
    bo = [(820, 9.5), (819, 9.1), (640, 9.1), (420, 9.2), (184, 9.25), (180, 10.35), (112.2, 10.45), (112.1, 11.4), (110, 11.45)]
    hueco = lambda k=0.0: torno([(100, 11.45), (112.1, 11.45), (112.2, 10.45), (180, 10.35), (190, 9.3)], Y(0), 13.6, "acero_gastado", 40)
    # hueco del extractor en la cara de atrás
    mold = lambda c, f1: torno([(109, 11.6 + c), (f1, 11.6 + c)], Y(-3.4), 0, "acero_gastado", 40)
    for s in (-1, 1):
        t = inclinar(cano_hueco(ex, bo, Y(0), 13.6, "acero_pavonado", 44), s)
        corta(t, prisma([(100, Y(-40)), (300, Y(-40)), (300, Y(40)), (100, Y(40))], -s * 30, 0, "fy", "acero_pavonado"))
        corta(t, mold(.25, 114.4)); pon(C, t)
    for s in (-1, 1): corta(ganchos, inclinar(torno([(100, 13.7), (190, 13.2)], Y(0), 13.6, "acero_gastado", 44), s))
    corta(ganchos, mold(.25, 114.4)); pon(C, ganchos)
    g1 = prisma(redondear([(114, 38), (114, 19), (117, 16), (127, 16), (127, 21), (131, 21), (131, 38)], [0, 2, 3, 1, 1, 1, 0]), -4.8, 4.8, "fy", "acero_gastado")
    g2 = prisma(redondear([(137, 38), (137, 17), (148, 15), (152, 16.5), (152.6, 22), (154, 27), (158, 29.6), (158, 38)], [0, 2, 3, 2, 2, 2, 2, 0]), -4.8, 4.8, "fy", "acero_gastado")
    pon(C, bisel(g1, .5, 1), bisel(g2, .5, 1))
    # cinta de arriba (con canal mate), cinta de abajo y punto de latón
    def cinta(fs, y0, y1, w, mat="acero_pavonado"):
        return loft([[V(f, y0(f), -w(f)), V(f, y1(f), -w(f)), V(f, y1(f) - .5, -w(f) * .45), V(f, y1(f) - .5, w(f) * .45), V(f, y1(f), w(f)), V(f, y0(f), w(f))] for f in fs], mat)
    alto = pchip([(110, 15.4), (250, 13.8), (500, 12.7), (818, 12.4)])
    pon(C, cinta([110.2, 180, 260, 400, 600, 818], lambda f: Y(4), lambda f: Y(alto(f)), lambda f: 5.4 - 1.8 * (f - 110) / 710))
    pon(C, cinta([818, 600, 395], lambda f: Y(-4), lambda f: Y(-RC(f) + 2.2), lambda f: 4.2))
    pon(C, bola(811, Y(13.4), 0, 1.7, "laton_vaina", 10, 6))
    # anilla delantera
    pon(C, torno([(-2.6, 0), (-2.6, 2.8), (2.6, 2.8), (2.6, 0)], 0, 0, "acero_gastado", 10, "x")); mueve(NODOS[C]["mallas"][-1], 470, Y(-12))
    pon(C, bisel(caja(470, Y(-9.4), 0, 16, 4, 8, "acero_pavonado"), .8, 1), barra([(470 + 5 * math.cos(t), Y(-20) + 8 * math.sin(t), 0) for t in [math.tau * k / 24 for k in range(24)]], (1.5, 1.5), "acero_gastado", 10, cerrado=True))
    # guardamanos de nogal con su herraje, que abraza la rodilla
    alt = pchip([(150, 26.3), (180, 25.5), (240, 24), (300, 22.5), (350, 21), (385, 18.5), (398, 15.5), (404, 11)])
    an = pchip([(150, 26.4), (180, 27.8), (240, 27), (300, 26), (350, 24.8), (385, 23.6), (398, 21.6), (404, 18)])
    def gm(fs, mat, c=0): return loft([seccion(f, Y(-6 + alt(f)), Y(-6 - alt(f)), an(f), 2.5, 0, 38, c) for f in fs], mat)
    ma = gm([178, 200, 240, 290, 340, 370, 386, 396, 402, 404], "nogal")
    hi = gm([158, 168, 178.4], "bascula", .3)
    for o, mt in ((ma, "nogal"), (hi, "bascula")):
        corta(o, prisma([(140, Y(-5)), (420, Y(-5)), (420, Y(50)), (140, Y(50))], -50, 50, "fy", mt))
        for s in (-1, 1): corta(o, inclinar(torno([(150, 13.7), (175, 13.6), (250, 12.3), (320, 11.75), (420, 11.2)], Y(0), 13.6, mt, 44), s))
    corta(hi, torno([(-41, PR + .25), (41, PR + .25)], PF, PY, "acero_gastado", 40, "x"), prisma([(140, 0), (PF, 0), (PF, 60), (140, 60)], -50, 50, "fy", "bascula"))
    pon(C, bisel(ma, .7, 1, 40), bisel(hi, .5, 1, 40))
    # placa y botón de desarme, abajo del guardamanos
    yb = Y(-6 - alt(300)); pon(C, bisel(prisma(ranura(300, 0, 46, 14, 6), yb - .7, yb + 4, "fx", "bascula"), .5, 1), bisel(prisma(ranura(306, 0, 18, 6, 5), yb - 1.6, yb + 1, "fx", "acero_oscuro"), .5, 1))

    # ------------------------------------------------------------ extractor y cartuchos
    X = nodo("extractor", (CARA, Y(-3.4), 0), "canos")
    e = mold(0, 114); corta(e, prisma([(100, 0), (110.05, 0), (110.05, 90), (100, 90)], -40, 40, "fy", "acero_gastado"))
    for s in (-1, 1): corta(e, inclinar(hueco(), s))
    pon(X, bisel(e, .25, 1, 40), torno([(113.5, 0), (113.5, 2.6), (138, 2.6), (138, 0)], Y(-10.4), 0, "acero_gastado", 12))
    corta(NODOS[C]["mallas"][2], torno([(110, 3), (142, 3)], Y(-10.4), 0, "acero_oscuro", 14))
    for i, s in ((1, 1), (2, -1)):
        n = nodo("cartucho_%d" % i, (CARA, Y(0), s * 13.6), "canos"); pon(n, *cartucho(CARA + .15, Y(0), s * 13.6))

    # ------------------------------------------------------------ vacíos
    marca("boca", 821, Y(0), 0, "canos"); marca("expulsion", 104, Y(4), 0, "canos")
    marca("mira_atras", 104, Y(16.2)); marca("mira_delante", 811, Y(15.0), 0, "canos")
    marca("agarre_der", 0, 0); [marca(n, 240, Y(-6 - alt(240)), 0, p) for n, p in (("agarre_izq", "canos"), ("mano_izq", "arma"))]      # mano_izq: nombre viejo, lo usa la tercera persona
    marca("mano_palanca", 40, Y(-3), 0, "palanca")
