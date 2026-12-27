"""Fusil de cerrojo inspirado en el Mosin-Nagant 91/30 (1232 mm, caño de 730 mm). Medidas en mm (ver formas_largas.py).
El eje del caño está a y = EJE; todo lo demás se escribe respecto a ese eje con Y(...)."""
import math
from formas_largas import *

EJE = 48.0
def Y(d): return EJE + d

# siluetas tomadas de medidas reales: f -> distancia al eje del caño
TECHO = pchip([(-279, -49), (-262, -46.5), (-180, -40), (-92, -34), (-74, -35.2), (-56, -39.5), (-40, -40), (-20, -34), (0, -23), (18, -12), (36, -4), (52, 1), (75, 3), (190, 3), (230, 4), (292, 5), (387, 5), (392, 14), (600, 13), (768, 12.4), (840, 12), (851, 11.4)])
PISO = pchip([(-279, -152), (-262, -154), (-150, -118), (-40, -82), (-10, -74), (20, -65), (40, -60), (98, -54), (214, -51.5), (252, -48.5), (330, -39), (422, -29.5), (560, -25.5), (768, -21.5), (851, -19.5)])
ANCHO = pchip([(-279, 20), (-262, 20.8), (-150, 19.8), (-80, 17), (-40, 16.8), (0, 18.4), (40, 22), (80, 23.8), (214, 23.8), (296, 22.4), (422, 18.4), (600, 17), (768, 15.8), (851, 14.6)])
CUAD = pchip([(-279, 2.7), (-90, 2.4), (-40, 2.1), (10, 2.3), (60, 2.9), (230, 3.0), (330, 2.6), (430, 2.3), (851, 2.15)])
HUEVO = pchip([(-279, .10), (-100, .16), (-30, .05), (20, .0), (851, .0)])


# dónde se gasta: bola y raíz de la manija, botón de amartillar, guías del peine, puente, garganta, caña bajo la mano, panza del cargador, boca, punto y cantonera
ROCES = [(125, 48, 47, 12, 12, 14, .9), (125, 48, 20, 14, 10, 14, .6), (51, 48, 0, 9, 14, 14, .8), (107, 62, 0, 9, 9, 15, .9), (88, 58, 0, 18, 9, 18, .55), (150, 62, -14, 45, 8, 6, .8), (212, 64, 0, 8, 4, 12, .15),
         (-30, 0, 0, 55, 30, 24, .7), (275, 22, 24, 75, 20, 10, .7), (275, 22, -24, 75, 20, 10, .8), (165, -14, 0, 60, 16, 14, .6), (62, -44, 0, 26, 6, 9, .8), (951, 48, 0, 7, 12, 12, 1), (918, 71, 0, 14, 10, 11, .9),
         (316, 67, 0, 12, 8, 14, .8), (422, 48, 0, 9, 34, 26, .5), (768, 48, 0, 9, 34, 22, .5), (-281, -50, 0, 7, 62, 24, .9), (-170, 6, 0, 80, 10, 20, .55), (560, 24, 0, 60, 16, 20, .4)]


def corte(f, crece=0.0, seg=26):
    return seccion(f, Y(TECHO(f)), Y(PISO(f)), ANCHO(f), CUAD(f), HUEVO(f), seg, crece)


def bala_762r(f, y, x=0.0, seg=14):
    """7.62x54R entera, con la punta hacia delante. f = culote. Devuelve [vaina, punta]."""
    vaina = torno([(0, 0), (0, 2.6), (.35, 2.7), (.35, 3.1), (0, 3.2), (0, 7.0), (1.4, 7.2), (1.7, 6.3), (2.6, 6.05), (38, 5.75), (43.5, 4.3), (53.7, 4.2)], Y(y), x, "laton_vaina", seg)
    punta = torno([(53, 3.9), (62, 3.7), (70, 2.35), (75, 1.0), (77, .35), (77.2, 0)], Y(y), x, "cobre", seg)
    return [mueve(vaina, f), mueve(punta, f)]


def hacer():
    A = nodo("arma")
    # ------------------------------------------------------------ madera: culata y caña
    fs = [-279, -276, -268, -245, -225, -205, -182, -160, -140, -120, -106, -95, -82, -70, -58, -46, -32, -16, 0, 14, 28, 42, 58, 80, 125, 192, 235, 275, 320, 360, 396]
    madera = loft([corte(f, -2.2 if f == -279 else (-.7 if f == -276 else 0)) for f in fs], "nogal")
    # cama del cajón y del caño, y ranura donde corre la cola del cerrojo
    corta(madera,
          torno([(-6, 12.2), (74, 12.2), (74.01, 16.8), (238, 16.8), (238.01, 15.5), (300, 13.5), (400, 11.6)], Y(0), 0, "nogal", 20),
          prisma([(-12.2, Y(0)), (12.2, Y(0)), (12.2, Y(40)), (-12.2, Y(40))], -6, 74, "xy", "nogal"),
          prisma([(-16.8, Y(0)), (16.8, Y(0)), (16.8, Y(40)), (-16.8, Y(40))], 74, 238, "xy", "nogal"),
          prisma([(-14, Y(0)), (14, Y(0)), (12, Y(40)), (-12, Y(40))], 237, 400, "xy", "nogal"))
    # rebaje del lado derecho para la manija y para meter el pulgar al cargar
    corta(madera, prisma(redondear([(100, Y(-7)), (196, Y(-7)), (212, Y(8)), (212, Y(40)), (84, Y(40)), (84, Y(6))], [6, 8, 0, 0, 0, 5]), 5, 40, "fy", "nogal"))
    # hueco del cargador
    corta(madera, prisma([(98, Y(-70)), (222, Y(-70)), (222, Y(-8)), (98, Y(-8))], -10.4, 10.4, "fy", "nogal"))
    # rebajes para los dedos a los dos lados, y ojales de la correa
    for s in (-1, 1):
        g = torno([(-62, 0), (-61, 3), (-55, 6.2), (-40, 7.6), (0, 8), (40, 7.6), (55, 6.2), (61, 3), (62, 0)], 0, 0, "nogal", 14)
        for v_ in g.data.vertices: v_.co.x = v_.co.x * .75 + s * (ANCHO(275 + v_.co.y / MM) - ANCHO(275)) * MM
        corta(madera, mueve(g, 275, Y(-9), s * (ANCHO(275) + 2.4)))
    corta(madera, prisma(ranura(-111, Y(-77), 27, 10), -30, 30, "fy", "nogal"))

    # cañas delanteras: la de abajo sigue hasta la punta; la de arriba (guardamanos) tapa el caño
    fs2 = [396, 430, 500, 600, 700, 790, 846, 850]
    todo = lambda: loft([corte(f, -.8 if f == 850 else 0) for f in fs2], "nogal")
    canal = lambda: torno([(380, 11.2), (600, 9.9), (860, 8.6)], Y(0), 0, "nogal", 18)
    abajo = corta(todo(), prisma([(-30, Y(-.35)), (30, Y(-.35)), (30, Y(30)), (-30, Y(30))], 380, 860, "xy", "nogal"), canal())
    corta(abajo, prisma(ranura(664, Y(-10.5), 27, 8.5), -30, 30, "fy", "nogal"), prisma([(-3.2, Y(-40)), (3.2, Y(-40)), (3.2, Y(-15.2)), (-3.2, Y(-15.2))], 440, 870, "xy", "nogal"))
    arriba = corta(todo(), prisma([(-30, Y(.15)), (30, Y(.15)), (30, Y(-60)), (-30, Y(-60))], 380, 860, "xy", "nogal"), canal())
    une(madera, abajo); pon(A, bisel(madera, .6, 1, 40), bisel(arriba, .6, 1, 40))
    # casquillo de latón en la punta del guardamanos y tapa de la caña
    for f0, f1, c in ((388, 399, .5), (838, 849.5, .5)):
        t = loft([corte(f0, c), corte((f0 + f1) / 2, c), corte(f1, c)], "acero_pavonado")
        corta(t, prisma([(-30, Y(.6)), (30, Y(.6)), (30, Y(-60)), (-30, Y(-60))], 370, 870, "xy", "acero_pavonado"), torno([(370, 11.0), (600, 9.9), (870, 8.5)], Y(0), 0, "acero_pavonado", 24))
        pon(A, bisel(t, .3, 1, 40))
    punta = loft([corte(850, .3), corte(852, .5), corte(858, .2), corte(860, -1)], "acero_pavonado")
    corta(punta, torno([(840, 8.3), (870, 8.3)], Y(0), 0, "acero_pavonado", 24))
    pon(A, bisel(punta, .4, 1, 40))

    # ojales de acero de la correa
    for f, y, w, l, an in ((-111, -77, ANCHO(-111) - .3, 34, 16), (664, -10.5, ANCHO(664) - 1.2, 33, 14)):
        for s in (-1, 1):
            p = prisma(ranura(f, Y(y), l, an, 7), s * (w - 3), s * (w + 1.0), "fy", "acero_gastado")
            corta(p, prisma(ranura(f, Y(y), l - 8, an - 7.5, 6), s * (w - 9), s * (w + 9), "fy", "acero_oscuro"))
            for v_ in p.data.vertices:
                if abs(v_.co.x) > w * MM: v_.co.x = s * (ANCHO(v_.co.y / MM) + 1.0) * MM
            pon(A, bisel(p, .5, 1, 40))
        pon(A, prisma(ranura(f, Y(y), l - 7.5, an - 7, 5), -w * .3, w * .3, "fy", "hueco"))

    # cantonera de acero
    can = loft([corte(-283, -1.6), corte(-282, .2), corte(-279, .5), corte(-277.2, .4)], "acero_gastado")
    lengua = prisma(redondear([(-282, -6), (-254, -5), (-248, 0), (-254, 5), (-282, 6)], [0, 4, 4, 4, 0]), Y(-60), Y(TECHO(-262) + .7), "fx", "acero_gastado")
    for v_ in lengua.data.vertices:
        if v_.co.z > Y(-55) * MM: v_.co.z = Y(TECHO(v_.co.y / MM) + .2) * MM
    pon(A, bisel(can, .4, 1, 40), bisel(lengua, .4, 1, 40))
    pon(A, tornillo(-258, Y(TECHO(-258) + .2), 0, 4.2, "acero_oscuro", 1, .7, 12, 14, "y"))
    t = tornillo(0, 0, 0, 4.4, "acero_oscuro", -1, .7, 40, 14, "y"); gira(t, 90, (0, 0, 0), "x")
    # tornillo de abajo de la cantonera, mirando atrás
    t2 = mueve(gira(tornillo(0, 0, 0, 4.4, "acero_oscuro", 1, .7, 30, 14, "y"), 90, (0, 0, 0), "x"), -282.8, Y(-135)); bpy.data.objects.remove(t)
    pon(A, t2)

    # ------------------------------------------------------------ abrazaderas con su muelle
    for f, l in ((422, 11), (768, 10)):
        z = loft([corte(f - l / 2, .9), corte(f - l / 2 + .8, 1.7), corte(f + l / 2 - .8, 1.7), corte(f + l / 2, .9)], "acero_pavonado")
        pon(A, z)
        yb = Y(PISO(f))
        pon(A, bisel(prisma(redondear([(-5.5, yb + 1), (5.5, yb + 1), (4.2, yb - 5), (-4.2, yb - 5)], [0, 0, 2, 2]), f - l / 2 + .6, f + l / 2 - .6, "xy", "acero_pavonado"), .5, 1))
        tr = torno([(-7.2, 0), (-7.2, 2.6), (-5.6, 3), (5.6, 3), (6.2, 1.9), (6.4, 0)], f, yb - 2.2, "acero_oscuro", 12, "x"); pon(A, tr)
        m = prisma(redondear([(f + 4, Y(-6.6)), (f + 42, Y(-5.9)), (f + 45, Y(-4.6)), (f + 42, Y(-3.2)), (f + 4, Y(-2.4))], [0, 1, 1, 1, 0]), 10, ANCHO(f + 22) + .5, "fy", "acero_gastado")
        for v_ in m.data.vertices:
            if v_.co.x > .012: v_.co.x = (ANCHO(v_.co.y / MM) + .75) * MM
        pon(A, bisel(m, .3, 1))

    # ------------------------------------------------------------ caño (con recámara de verdad) y baqueta
    pon(A, cano_hueco([(220, 11), (220, 15.6), (238, 15.6), (240, 14.9), (262, 14.4), (300, 12.7), (387, 10.8), (600, 9.5), (849, 8.2), (951.2, 7.75), (952.6, 7.2), (953, 6.2)],
                      [(953, 5.1), (952.2, 4.0), (905, 3.9), (904.9, .3), (262, .3), (262, 5.9), (221.5, 6.6), (220, 7.6)], Y(0), 0, "acero_pavonado", 24))
    baq = torno([(440, 2.6), (905, 2.6), (906, 3.6), (926, 3.6), (928, 3.0), (928, 1.4), (924, 1.4), (924, 0)], Y(-14.6), 0, "acero_gastado", 12)
    corta(baq, caja(917, Y(-14.6), 0, 11, 2.0, 12, "acero_oscuro")); pon(A, baq)

    # ------------------------------------------------------------ cajón de mecanismos
    caj = torno([(74, 14.6), (75.5, 16.3), (240, 16.3), (242, 15.4)], Y(0), 0, "acero_pavonado", 44)
    une(caj, prisma(redondear([(100, Y(-22)), (228, Y(-22)), (228, Y(-6)), (100, Y(-6))], 2), -11.5, 11.5, "fy", "acero_pavonado"))
    corta(caj, torno([(60, 9.75), (222, 9.75)], Y(0), 0, "acero_gastado", 44))
    corta(caj, torno([(215, 13.2), (222.5, 13.2)], Y(0), 0, "acero_gastado", 44))
    corta(caj, torno([(221, 15.0), (250, 15.0)], Y(0), 0, "acero_pavonado", 24))
    # ventana de carga: pared izquierda alta, derecha baja, con rampa en la parte de adelante
    corta(caj, prisma([(-30, Y(5.5)), (3, Y(5.5)), (3, Y(-6.8)), (30, Y(-6.8)), (30, Y(30)), (-30, Y(30))], 112, 193, "xy", "acero_pavonado"))
    # frente del puente: un solo plano fresado de lado a lado, así la boca de la recámara queda como un óvalo limpio
    frente = lambda d: 193 + (d + 6.8) * .5
    corta(caj, prisma([(190, Y(5.5)), (frente(5.5), Y(5.5)), (frente(18), Y(18)), (190, Y(18))], -30, 30, "fy", "acero_frente"))
    corta(caj, prisma([(190, Y(-6.8)), (193, Y(-6.8)), (frente(5.5), Y(5.5)), (190, Y(5.5))], 3, 30, "fy", "acero_frente"))
    # ranura del puente (por ahí pasa el nervio del cerrojo) y pozo del cargador
    corta(caj, prisma([(-6.9, Y(0)), (6.9, Y(0)), (6.9, Y(30)), (-6.9, Y(30))], 60, 120, "xy", "acero_gastado"))
    corta(caj, prisma([(112, Y(-40)), (197, Y(-40)), (197, Y(0)), (112, Y(0))], -7.6, 7.6, "fy", "acero_gastado"))
    pon(A, bisel(caj, .5, 1, 40))
    # guías del peine, a los dos lados de la ranura
    for s in (-1, 1):
        g = prisma(redondear([(100, Y(11)), (112.4, Y(11)), (112.4, Y(19.5)), (107, Y(19.5)), (103, Y(17))], [0, 0, 1, 2, 2]), s * 7.0, s * 12.2, "fy", "acero_pavonado")
        corta(g, caja(110, Y(16), s * 7.2, 2.2, 12, 2.6, "acero_gastado")); pon(A, bisel(g, .4, 1))
    # cola del cajón: sigue la caída de la garganta, a ras de la madera
    tc = [(-7, TECHO(-7) + .3), (0, TECHO(0) + .5), (8, TECHO(8) + .5), (15, TECHO(15) + .3), (19, -11.6), (78, -11.6)]
    cola = prisma([(f, Y(y)) for f, y in tc] + [(f, Y(y - 4)) for f, y in reversed(tc)], -5.6, 5.6, "fy", "acero_gastado")
    corta(cola, torno([(-40, 11.0), (90, 11.0)], Y(0), 0, "acero_gastado", 22)); pon(A, bisel(cola, .5, 1, 60))
    pon(A, gira(tornillo(2, Y(TECHO(2) + .5), 0, 3.6, "acero_oscuro", 1, .5, 65, 14, "y"), 31, (2, Y(TECHO(2) + .5), 0)))
    # tornillo pasante de la caña
    for s in (-1, 1):
        pon(A, tornillo(224, Y(-14), s * (ANCHO(224) - .35), 6.0 if s > 0 else 4.6, "acero_oscuro", s, .9, 35, 16))

    # ------------------------------------------------------------ cargador, guardamonte y gatillo
    lado_c = [(97, Y(-30)), (97, Y(-84)), (100, Y(-87)), (118, Y(-86.5)), (208, Y(-60)), (214, Y(-57)), (218, Y(-30))]
    cg = prisma(redondear(lado_c, [0, 2, 2, 8, 6, 3, 0]), -10.1, 10.1, "fy", "acero_pavonado")
    corta(cg, prisma([(108, Y(0)), (108, Y(-74)), (122, Y(-76)), (200, Y(-54)), (204, Y(-40)), (204, Y(0))], -7.6, 7.6, "fy", "acero_gastado"))
    for s in (-1, 1):      # panel hundido de la chapa
        corta(cg, prisma(redondear([(121, Y(-58)), (196, Y(-58)), (190, Y(-61.8)), (121, Y(-81.4))], 2.2), s * 9.4, s * 14, "fy", "acero_pavonado"))
    pon(A, bisel(cg, .8, 1, 40))
    # tapa de abajo con bisagra delante
    tapa = prisma(redondear([(101, Y(-87.6)), (118, Y(-87.4)), (210, Y(-60.4)), (232, Y(-55)), (252, Y(-50.6)), (252, Y(-47.6)), (228, Y(-51.4)), (208, Y(-58)), (118, Y(-84)), (101, Y(-85))], [1, 8, 8, 6, 1, 1, 6, 6, 8, 1]), -8.2, 8.2, "fy", "acero_gastado")
    pon(A, bisel(tapa, .6, 1, 40))
    pon(A, torno([(-9, 2.4), (9, 2.4)], 214, Y(-57.5), "acero_oscuro", 12, "x"))
    pon(A, tornillo(243, Y(-52.4), 0, 4.2, "acero_oscuro", -1, .8, 20, 14, "y"))
    pon(A, torno([(-3.6, 0), (-3.6, 3.4), (0, 3.4), (0, 0)], 105, 0, "acero_oscuro", 12, "y")); mueve(NODOS[A]["mallas"][-1], 0, Y(-86.5))
    # guardamonte
    gm = barra(curva((99, Y(-82), 0), (88, Y(-92), 0), (62, Y(-92), 0), (50, Y(-86), 0), 8) + curva((50, Y(-86), 0), (40, Y(-80), 0), (41, Y(-68), 0), (34, Y(-60.5), 0), 7)[1:] + [(26, Y(PISO(26) - .9), 0), (10, Y(PISO(10) - .9), 0)],
               [(6.6, 1.5)] * 9 + [(6.8, 1.6)] * 7 + [(6.4, 1.5), (5.2, 1.3)], "acero_pavonado", 8, 3.2)
    pon(A, gm); pon(A, tornillo(20, Y(-65.4), 0, 3.6, "acero_oscuro", -1, .7, 20, 14, "y"))
    G = nodo("gatillo", (74, Y(-50), 0), "arma")
    pon(G, barra(curva((74, Y(-46), 0), (78, Y(-62), 0), (62, Y(-70), 0), (72, Y(-83), 0), 12), [(3.2, 3.2), (3.2, 3.2), (3.2, 3.0), (3.2, 2.7), (3.2, 2.4), (3.2, 2.2), (3.2, 2.0), (3.2, 1.9), (3.2, 1.8), (3.2, 1.7), (3.1, 1.6), (2.8, 1.5), (2.2, 1.1)], "acero_gastado", 8, 2.8))

    # elevador del depósito y dos balas a la vista
    el = prisma(redondear([(112, Y(-37)), (150, Y(-35)), (196, Y(-29)), (196, Y(-31)), (150, Y(-37.4)), (112, Y(-39.4))], .5), -6.6, 6.6, "fy", "acero_gastado"); pon(A, bisel(el, .4, 1))
    for i, (y, x) in enumerate(((-16.6, 0), (-29.8, 0))):
        n = nodo("bala_%d" % (i + 1), (150, Y(y), 0), "arma"); o = bala_762r(115.5, y, x)
        pon(n, *[gira(q, 1.2 + 2.2 * i, (115, Y(y), 0)) for q in o])

    # ------------------------------------------------------------ alza de corredera y punto con túnel
    base = prisma(redondear([(292, Y(8)), (292, Y(14)), (299, Y(16.5)), (322, Y(14.6)), (352, Y(14.2)), (374, Y(18.4)), (386, Y(18)), (388, Y(8))], [0, 2, 3, 6, 10, 4, 3, 0]), -9, 9, "fy", "acero_pavonado")
    corta(base, caja(340, Y(20), 0, 86, 11.5, 11.4, "acero_pavonado"), torno([(280, 12.95), (300, 12.65), (400, 10.55)], Y(0), 0, "acero_pavonado", 24))
    pon(A, bisel(base, .5, 1, 40))
    hoja = prisma([(300, Y(17.4)), (378, Y(16.4)), (382, Y(18.2)), (378, Y(19.2)), (300, Y(20.2))], -5.3, 5.3, "fy", "acero_pavonado")
    pon(A, bisel(hoja, .4, 1))
    al = prisma(redondear([(-8.6, Y(18)), (8.6, Y(18)), (8.6, Y(25.4)), (1.3, Y(25.4)), (.75, Y(23.0)), (-.75, Y(23.0)), (-1.3, Y(25.4)), (-8.6, Y(25.4))], [1, 1, 1, 0, .4, .4, 0, 1], 3), 297, 302, "xy", "acero_pavonado"); pon(A, bisel(al, .3, 1))
    corr = caja(316, Y(18.6), 0, 10, 6.4, 15.6, "acero_pavonado"); pon(A, bisel(corr, .7, 1))
    for s in (-1, 1): pon(A, torno([(s * 6, 3), (s * 10.2, 3), (s * 11, 2.2), (s * 11, 0)], 316, Y(18.4), "acero_gastado", 12, "x"))
    pon(A, torno([(-9.8, 1.9), (9.8, 1.9)], 380, Y(17), "acero_oscuro", 10, "x"))
    # punto: rampa, espiga y túnel
    ra = prisma(redondear([(899, Y(4)), (904, Y(10.4)), (912, Y(14.4)), (926, Y(14.4)), (934, Y(10)), (937, Y(4))], [0, 3, 2, 2, 3, 0]), -5.2, 5.2, "fy", "acero_pavonado")
    corta(ra, torno([(880, 7.75), (950, 7.7)], Y(0), 0, "acero_pavonado", 24)); pon(A, bisel(ra, .6, 1))
    pon(A, torno([(898, 7.8), (898.6, 9.2), (937, 9.0), (937.6, 7.6)], Y(0), 0, "acero_pavonado", 24))
    pon(A, torno_abierto([(911, 6.4), (911, 7.7), (912, 8.1), (926, 8.1), (927, 7.7), (927, 6.4)], Y(21.6), 0, "acero_pavonado", 24))
    pon(A, torno([(13.5, 1.5), (17, 1.0), (23.0, .95), (23.0, 0)], 918, 0, "acero_pavonado", 10, "y")); mueve(NODOS[A]["mallas"][-1], 0, EJE)

    # ------------------------------------------------------------ CERROJO completo (pivote en el eje del caño)
    C = nodo("cerrojo", (125, Y(0), 0), "arma")
    cu = torno([(100, 6), (100, 9.0), (100.8, 9.4), (196, 9.4), (196.6, 8.7), (198, 8.7), (198.6, 9.4), (217.4, 9.4), (218.2, 8.6), (218.2, 7.1), (216.4, 7.1), (216.4, .9), (217.5, .7), (217.5, 0)], Y(0), 0, "acero_gastado", 22)
    # nervio con la raíz de la manija
    ne = prisma(redondear([(117, 0), (190, 0), (190, 13.2), (186, 15.2), (137, 15.2), (133, 17), (117, 17)], [0, 0, 1.5, 3, 3, 3, 1]), Y(-4.6), Y(4.6), "fx", "acero_gastado")
    une(cu, bisel(ne, 1.4, 1)); corta(cu, torno([(222, 7.1), (216.4, 7.1)], Y(0), 0, "acero_gastado", 24))
    pon(C, bisel(cu, .45, 1, 42))
    pon(C, torno([(12, 4.9), (18, 4.8), (22, 4.3), (30, 3.9), (37, 4.0), (40.5, 4.6)], 125, Y(0), "acero_gastado", 16, "x"))
    b = torno([(-8.4 * math.cos(math.pi * k / 12), 8.4 * math.sin(math.pi * k / 12) if 0 < k < 12 else 0) for k in range(13)], 125, Y(0), "acero_gastado", 18, "x"); mueve(b, 0, 0, 47.5); pon(C, b)
    for s in (-1, 1):          # tetones de cierre
        pon(C, bisel(prisma([(203, Y(-3.2)), (214, Y(-3.2)), (214, Y(3.2)), (203, Y(3.2))], s * 7, s * 12.6, "fy", "acero_gastado"), .7, 1))
    # pieza de amartillar: cuerpo, cuello y botón moleteado
    pon(C, torno([(99.6, 5), (99.6, 8.9), (98.8, 9.2), (76, 9.2), (75, 8.6), (62, 8.6), (61, 7.4), (58.6, 7.4), (57.6, 10.8), (56.4, 11.6), (46.6, 11.6), (45.2, 10.6), (44.4, 7.6), (45.2, 6.4), (45.2, 3.2), (44.0, 2.8), (43.8, 0)], Y(0), 0, "moleteado", 22))
    # uña extractora sobre la cabeza
    E = nodo("extractor", (200, Y(8.6), 0), "cerrojo")
    pon(E, bisel(prisma(redondear([(182, Y(8.4)), (218.4, Y(8.4)), (218.8, Y(7.2)), (219.8, Y(7.2)), (219.6, Y(9.8)), (216, Y(10.4)), (184, Y(9.9))], [0, 0, 0, 0, .6, 1, 1]), -2.2, 2.2, "fy", "acero_oscuro"), .3, 1))

    # ------------------------------------------------------------ peine con cinco balas, puesto en sus guías
    K = nodo("peine", (109, Y(14), 0), "arma")
    ch = prisma([(-7.6, 0), (7.6, 0), (7.6, 4.6), (6.4, 4.6), (6.4, 1.1), (-6.4, 1.1), (-6.4, 4.6), (-7.6, 4.6)], Y(13), Y(80), "xy", "acero_gastado")
    # (se dibuja de frente y se acuesta: la chapa mira a la boca del caño)
    for v_ in ch.data.vertices:
        x, f, z = v_.co; v_.co = Vector((x, z + 107.6 * MM, f))
    bm = bmesh.new(); bm.from_mesh(ch.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(ch.data); bm.free()
    pon(K, bisel(ch, .25, 1))
    for i in range(5):
        n = nodo("peine_bala_%d" % (i + 1), (109, Y(20 + i * 13.2), 0), "peine")
        pon(n, *bala_762r(108.9, 20 + i * 13.2))

    # ------------------------------------------------------------ vacíos
    marca("boca", 954, Y(0)); marca("expulsion", 152, Y(8), 6)
    marca("mira_atras", 299, Y(23.6)); marca("mira_delante", 918, Y(23.0))
    marca("agarre_der", 0, 0); [marca(n, 275, Y(PISO(275))) for n in ("agarre_izq", "mano_izq")]      # mano_izq: nombre viejo, lo usa la tercera persona
    marca("mano_cerrojo", 125, Y(0), 47.5, "cerrojo"); marca("mano_peine", 109, Y(86), 0, "peine")
