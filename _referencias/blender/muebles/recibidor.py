# RECIBIDOR: percheros, zapatos de toda la familia, el teléfono de disco y los buzones del edificio.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from taller_muebles import *

empezar("recibidor")


def abrigo(p, x, y, z, tinte, largo=0.85, ry=0):
    """Abrigo colgado de un gancho: hombros caídos, mangas y pliegues."""
    with mover(x, y, z, ry=ry):
        capas = [(0, .05, .04), (-.05, .13, .06), (-.12, .19, .075), (-.35, .18, .08), (-largo * .7, .2, .085), (-largo, .22, .09)]
        n = 16
        aros = []
        for (i, (yy, a, b)) in enumerate(capas):
            aro = []
            for k in range(n):
                t = 2 * math.pi * k / n
                o = 1 + (0.09 * math.sin(t * 5 + i * .4) * (i / 5))
                aro.append(p.vert((a * math.cos(t) * o, yy, b * math.sin(t) * o + 0.02)))
            aros.append(aro)
        for i in range(len(aros) - 1):
            for k in range(n):
                q = (k + 1) % n
                p.cara([aros[i][k], aros[i][q], aros[i + 1][q], aros[i + 1][k]], "tela", [(k / n, i * .25), ((k + 1) / n, i * .25), ((k + 1) / n, (i + 1) * .25), (k / n, (i + 1) * .25)], T._t(tinte))
        p.cara(aros[-1][:], "tela", [(0, 0)] * n, T._t(tono(tinte, .4)))
        for s in (-1, 1):
            tubo(p, [(s * .13, -.07, .02), (s * .22, -.25, .03), (s * .235, -.42, .05), (s * .23, -.6, .06)], [.055, .06, .052, .046], "tela", tono(tinte, .92), 8)
            extruir_solapa = [(s * .01, -.05), (s * .09, -.06), (s * .015, -.3)]
            with mover(0, 0, .088):
                extruir(p, extruir_solapa, 0, .008, "tela", tono(tinte, .75), 0)
        for k in range(3):
            disco(p, (.025, -.34 - k * .12, .104), "z", .012, .006, "plastico", NEGRO, 8)


def gorra(p, x, y, z, tinte="4b4a3a", oreja=True):
    bola(p, (x, y, z), 0.1, "tela", tinte, 12, 6, .7)
    if oreja:   # ushanka
        rev(p, (x, y - .03, z), "y", [(.1, 0), (.118, .01), (.118, .06), (.1, .07)], "tela", "6a5038", 12)
        caja(p, (x, y + .005, z + .105), (.1, .06, .02), "tela", "6a5038", .01)
        with mover(x, y + .01, z + .118):
            extruir(p, [((.014 if k % 2 else .032) * .8 * math.sin(k * math.pi / 5), (.014 if k % 2 else .032) * .8 * math.cos(k * math.pi / 5)) for k in range(10)], 0, .004, "metal", ROJO, 0)


def gancho(p, x, y, z):
    tubo(p, codo([(x, y, z), (x, y, z + .06), (x, y + .05, z + .08)], .02, 3), .006, "metal", LATON, 6)
    bola(p, (x, y + .055, z + .082), .01, "metal", LATON, 7, 5)


@mueble("perchero_pared", suelo=False)
def _():
    p = P()   # origen: espalda en la pared, base = ruedo de los abrigos
    caja(p, (0, .55, .01), (1.0, 1.1, .018), "madera", ROBLE, .004)
    for k in range(9):
        caja(p, (-.44 + k * .11, .55, .022), (.012, 1.08, .008), "madera", tono(ROBLE, .7), 0)
    caja(p, (0, .93, .03), (1.0, .1, .024), "chapa", NOGAL, .005)
    caja(p, (0, 1.12, .13), (1.04, .022, .26), "chapa", NOGAL, .005)
    for x in (-.4, -.2, 0, .2, .4):
        gancho(p, x, .92, .04)
    abrigo(p, -.32, .95, .12, "4a4f3a", .88)
    abrigo(p, .3, .95, .12, "5a2a28", .8, 6)
    gorra(p, -.25, 1.2, .14)
    gorra(p, .2, 1.18, .13, "3a3f48", False)
    tubo(p, curva((0, .95, .12), (.02, .7, .14), (-.03, .5, .1), (.0, .3, .12), 6), .022, "tela", ROJO, 6)


@mueble("perchero_vacio", suelo=False)
def _():
    p = P()
    caja(p, (0, .06, .012), (.8, .12, .024), "chapa", ROBLE, .005)
    for x in (-.32, -.16, 0, .16, .32):
        gancho(p, x, .05, .024)
    tubo(p, curva((.16, .08, .09), (.18, -.1, .1), (.14, -.2, .08), (.17, -.35, .09), 6), .02, "tela", VERDE, 6)


@mueble("perchero_pie")
def _():
    p = P()
    rev(p, (0, 0, 0), "y", [(.02, .1), (.024, .4), (.018, .9), (.026, 1.4), (.018, 1.7), (.03, 1.78), (0, 1.83)], "chapa", NOGAL, 10)
    for k in range(4):
        with mover(0, 0, 0, ry=90 * k + 45):
            tubo(p, curva((0, .28, .01), (0, .22, .16), (0, .02, .16), (0, .015, .3), 7), .015, "chapa", NOGAL, 7)
            tubo(p, curva((0, 1.55, .01), (0, 1.52, .16), (0, 1.62, .2), (0, 1.74, .2), 6), .011, "chapa", NOGAL, 6)
            bola(p, (0, 1.745, .2), .017, "chapa", NOGAL, 7, 5)
    abrigo(p, .1, 1.62, .15, "3f4a52", .95, 40)
    gorra(p, -.14, 1.78, .13)


def zapato(p, x, y, z, tinte, cana=0.0, ry=0):
    with mover(x, y, z, ry=ry):
        n = 12
        def aro(yy, a, l0, l1):
            return [p.vert((a * math.cos(2 * math.pi * k / n), yy, (l1 if math.sin(2 * math.pi * k / n) > 0 else l0) * math.sin(2 * math.pi * k / n))) for k in range(n)]
        capas = [(0, .036, .1, .13), (.02, .038, .102, .134), (.045, .036, .1, .12), (.065, .031, .096, .05), (.09, .03, .094, .01)]
        if cana:
            capas += [(.12, .036, .096, .0), (.1 + cana, .048, .1, .0 + .0)]
            capas = [(yy, a, b, c if c > .001 else -.0) for (yy, a, b, c) in capas]
        aros = []
        for (yy, a, l0, l1) in capas:
            if l1 <= .012:   # la caña: tubo alrededor del talón
                aros.append([p.vert((a * math.cos(2 * math.pi * k / n), yy, -.052 + .046 * math.sin(2 * math.pi * k / n))) for k in range(n)])
            else:
                aros.append(aro(yy, a, l0, l1))
        for i in range(len(aros) - 1):
            for k in range(n):
                q = (k + 1) % n
                p.cara([aros[i][q], aros[i][k], aros[i + 1][k], aros[i + 1][q]], "goma" if i == 0 else "tela", [(k / n * .4, i * .1), ((k + 1) / n * .4, i * .1), ((k + 1) / n * .4, i * .1 + .1), (k / n * .4, i * .1 + .1)], T._t(NEGRO if i == 0 else tinte))
        p.cara(aros[-1][::-1], "tela", [(0, 0)] * n, T._t("0c0a08"))
        p.cara(aros[0][:], "goma", [(0, 0)] * n, T._t(NEGRO))


mueble("zapatero")(lambda: (
    hueco(0, .04, .15, .8, .42, .3, ROBLE, baldas=(.21,)),
    [[zapato(parte("botin", (0, .2, 0)), x + s * .045, y, .02, t) for s in (-1, 1)] for (x, y, t) in ((-.25, .06, "2a2420"), (.0, .06, "5a3a22"), (.24, .06, "3a3a3c"), (-.2, .27, "6a4a2a"), (.12, .27, "7c241b"))],
    cojin(P(), (0, .5, 0), (.78, .07, .28), "7c241b")))
mueble("zapatos")(lambda: (zapato(P(), -.05, 0, 0, "3a2a20", ry=8), zapato(P(), .06, 0, .02, "3a2a20", ry=-14)))
mueble("botas")(lambda: (zapato(P(), -.06, 0, 0, "26241f", .26, 5), zapato(P(), .07, 0, .01, "26241f", .24, -12)))
mueble("valenki")(lambda: (zapato(P(), -.06, 0, 0, "8a8378", .3, 6), zapato(P(), .07, 0, .02, "8a8378", .3, -6)))


def telefono(tinte):
    p = P()
    with detalle(.5):
        n = 14
        capas = [(0, .1, .085), (.02, .102, .088), (.05, .085, .066), (.075, .062, .04)]
        for i in range(len(capas) - 1):
            (y0, a0, b0), (y1, a1, b1) = capas[i], capas[i + 1]
            c0, c1 = redondeo(a0 * 2, b0 * 2, .025, 3), redondeo(a1 * 2, b1 * 2, .025, 3)
            A = [p.vert((q[0], y0, q[1])) for q in c0]
            B_ = [p.vert((q[0], y1, q[1] - .012 * (i + 1))) for q in c1]
            m = len(A)
            ini = len(p.f)
            for k in range(m):
                j = (k + 1) % m
                p.cara([A[j], A[k], B_[k], B_[j]], "plastico", [(k / m, 0), ((k + 1) / m, 0), ((k + 1) / m, .1), (k / m, .1)], T._t(tinte))
            if i == 2:
                p.cara(B_[::-1], "plastico", [(0, 0)] * m, T._t(tinte))
        for s in (-1, 1):
            caja(p, (s * .045, .088, -.03), (.012, .03, .045), "plastico", tinte, .004)
        q = parte("tubo", (0, .1, -.03))
        tubo(q, curva((-.085, .1, -.03), (-.05, .13, -.03), (.05, .13, -.03), (.085, .1, -.03), 7), .012, "plastico", tono(tinte, .8), 8)
        for s in (-1, 1):
            rev(q, (s * .09, .085, -.03), "y", [(0, 0), (.026, 0), (.028, .012), (.014, .03), (0, .034)], "plastico", tono(tinte, .8), 12)
        with mover(0, .045, .058, rx=-52):
            d = parte("disco", (0, 0, .012))
            disco(p, (0, 0, .002), "z", .046, .012, "metal", "b8b4a8", 18)
            disco_impreso(d, (0, 0, .0105), .043, "disco_telefono")
        tubo(p, curva((-.09, .015, -.05), (-.16, .0, -.05), (-.15, .01, .06), (-.1, .012, .05), 9), .004, "goma", NEGRO, 5)


mueble("telefono_disco")(lambda: telefono("1f1d1b"))
mueble("telefono_rojo")(lambda: telefono(ROJO))
mueble("telefono_verde")(lambda: telefono("6f8a70"))


@mueble("mesa_telefono")
def _():
    # con asiento: las esperas son largas
    p = P()
    patas(.8, .28, .34, .018, NOGAL)
    caja(p, (0, .355, 0), (.92, .03, .36), "chapa", NOGAL, .006)
    cojin(p, (.2, .4, 0), (.5, .08, .34), VERDE)
    hueco(-.27, .37, .18, .36, .3, .36, NOGAL, baldas=())
    cajon(1, -.27, .5, .18, .34, .15, .3, NOGAL)
    libro(p, -.27, .39, 0, .2, .05, .26, "8a7a4a", 6)
    papeles(p, -.17, .67, .06, .012, "lista_cola", 14, .1, .14, 1)


@mueble("paraguero")
def _():
    p = P()
    rev(p, (0, 0, 0), "y", [(0, 0), (.12, 0), (.13, .02), (.115, .25), (.13, .5), (.122, .5), (.108, .25), (0, .03)], "pintura", "4a5a4c", 14)
    for (a, t) in ((0, "1f1d1b"), (140, "5a2a28")):
        with mover(0, 0, 0, ry=a):
            tubo(p, [(0, .05, .02), (0, .5, .07), (.0, .82, .1)], [.012, .035, .012], "tela", t, 8)
            tubo(p, codo([(0, .82, .1), (0, .94, .112), (0, .96, .17), (0, .9, .18)], .03, 3), .01, "chapa", NOGAL, 6)
    tubo(p, codo([(-.03, .05, -.02), (-.06, .85, -.05), (-.06, .9, .04)], .03, 3), .012, "madera", ROBLE, 7)


@mueble("espejo_recibidor", suelo=False)
def _():
    p = P()
    with mover(0, .4, 0):
        extruir(p, redondeo(.46, .8, .2, 6), 0, .02, "chapa", CEREZO, .006, 2)
        extruir(p, redondeo(.4, .74, .17, 6), .018, .024, "metal", "dfe6e6", 0)
        cartel(p, (.09, -.22, .0255), .1, .13, "lista_cola")
    caja(p, (0, .01, .07), (.44, .018, .14), "chapa", CEREZO, .004)
    caja(p, (-.1, .035, .07), (.09, .03, .03), "madera", ROBLE, .008)


@mueble("felpudo", fuerza=.4)
def _():
    p = P()
    caja(p, (0, .008, 0), (.7, .016, .42), "tela", "6a5638", .006)
    for s in (-1, 1):
        caja(p, (0, .014, s * .19), (.68, .008, .02), "tela", "3a3022", 0)
    with mover(0, .0175, 0, rx=-90):
        cartel(p, (0, 0, 0), .5, .165, "letrero_agotado", "b8a070")


@mueble("radiador")
def _():
    p = P()   # hierro fundido: hirviendo o helado, nunca otra cosa
    for k in range(8):
        x = -.28 + k * .08
        for z in (-.045, .045):
            tubo(p, codo([(x, .13, z), (x, .62, z)], .02, 2), .017, "pintura", CREMA, 7)
        for y in (.13, .62):
            caja(p, (x, y, 0), (.066, .07, .15), "pintura", CREMA, .024)
    tubo(p, [(-.36, .13, 0), (-.28, .13, 0)], .014, "pintura", CREMA, 7)
    tubo(p, codo([(-.36, 0, 0), (-.36, .13, 0), (-.3, .13, 0)], .02, 3), .014, "pintura", CREMA, 7)
    tubo(p, codo([(-.28, .62, 0), (-.36, .62, 0), (-.36, 1.0, 0)], .02, 3), .014, "pintura", CREMA, 7)
    rev(p, (-.36, .28, .01), "z", [(.02, 0), (.026, .02), (.026, .03), (0, .034)], "metal", ROJO, 9)
    caja(p, (.12, .665, .02), (.24, .03, .18), "tela", "8a4a3a", .01)
    for x in (-.2, .2):
        caja(p, (x, .05, 0), (.03, .1, .12), "pintura", CREMA, .006)


@mueble("medidor_luz", suelo=False)
def _():
    p = P()
    caja(p, (0, .2, .012), (.32, .4, .024), "madera", ROBLE, .004)
    rev(p, (0, .24, .024), "z", [(.085, 0), (.085, .05), (.075, .07)], "plastico", NEGRO, 18)
    rev(p, (0, .24, .024), "z", [(.076, .06), (.06, .095), (0, .105)], "vidrio", None, 16)
    caja(p, (0, .265, .085), (.09, .024, .006), "loza", BLANCO, 0)
    for k in range(5):
        caja(p, (-.032 + k * .016, .265, .089), (.012, .018, .002), "plastico", NEGRO if k < 4 else ROJO, 0)
    disco(parte("disco", (0, .225, .07)), (0, .225, .07), "y", .045, .003, "metal", "c9c7be", 18)
    for s in (-1, 1):
        rev(p, (s * .07, .08, .024), "z", [(.03, 0), (.03, .03), (.022, .05), (0, .052)], "loza", BLANCO, 12)
    tubos(p, [[(-.03, .38, .03), (-.03, .4, .03)], [(.03, .38, .03), (.03, .4, .03)]], .008, "goma", NEGRO)
    cartel(p, (0, .15, .0255), .15, .075, "et_peligro")


@mueble("buzones", suelo=False)
def _():
    p = P()   # doce buzones: once dicen que no hay nada
    hueco(0, 0, .16, 1.0, .72, .16, "4a6a8a", "pintura", baldas=(.24, .48), div=(-.24, 0, .24))
    b = parte("botin", (0, .36, 0))
    n = 0
    for j in range(3):
        for i in range(4):
            x, y = -.365 + i * .2433, .012 + j * .236
            n += 1
            if n in (6, 11):
                puerta(n, x, y, .16, .235, .225, "i", "4a6a8a", "pintura", tir=None, marco=False, g=.006)
                papeles(b, x, y + .012, .07, .02, "carta", 0, .16, .1, 2)
            elif n == 3:
                with mover(x - .11, y, .16, ry=-70):
                    caja(p, (.11, .11, .003), (.228, .218, .006), "pintura", "4a6a8a", 0)
            else:
                caja(p, (x, y + .112, .163), (.228, .218, .006), "pintura", "4a6a8a", .002)
            if n != 3:
                caja(p if n not in (6, 11) else parte("pi%d" % n, (0, 0, 0)), (x, y + .175, .1672), (.13, .014, .003), "plastico", NEGRO, 0)
                q = p if n not in (6, 11) else parte("pi%d" % n, (0, 0, 0))
                cartel(q, (x, y + .08, .1672), .07, .035, "et_vacio")


terminar()
