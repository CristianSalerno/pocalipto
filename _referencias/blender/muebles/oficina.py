# OFICINA, ESCUELA, CONSULTORIO y CUARTEL: el reino del formulario 27-B.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from taller_muebles import *

empezar("oficina")
HIERRO = "6a7a72"


@mueble("pupitre")
def _():
    p = P()   # doble, con banco pegado; el alumno mira a -Z
    for s in (-1, 1):
        caja(p, (s * .5, .04, .1), (.05, .05, .9), "madera", ROBLE, .008)
        caja(p, (s * .5, .36, -.12), (.045, .62, .07), "madera", ROBLE, .006)
        caja(p, (s * .5, .24, .36), (.045, .38, .07), "madera", ROBLE, .006)
        caja(p, (s * .5, .62, .52), (.04, .4, .04), "madera", ROBLE, .006)
    with mover(0, .7, -.14, rx=8):
        caja(p, (0, 0, 0), (1.12, .025, .42), "pintura", VERDE, .006)
        caja(p, (0, .016, -.19), (1.1, .012, .03), "madera", ROBLE, .003)
        for s in (-1, 1):
            disco(p, (s * .4, .014, -.15), "y", .022, .006, "loza", BLANCO, 10)
    caja(p, (0, .58, -.14), (1.0, .012, .36), "madera", ROBLE, .003)
    caja(p, (0, .44, .37), (1.12, .025, .28), "madera", ROBLE, .006)
    for y in (.68, .78):
        caja(p, (0, y, .54), (1.12, .07, .02), "madera", ROBLE, .005)
    papeles(p, .22, .722, -.12, .006, "form_27b", 6, .15, .2, 1)
    with mover(-.1, .585, 0):
        libro(p, 0, 0, -.12, .15, .03, .2, ROJO, 4, "tapa_manual")


@mueble("silla_escolar")
def _():
    p = P()
    for s in (-1, 1):
        tubo(p, codo([(s * .17, .01, .2), (s * .17, .44, .17), (s * .17, .44, -.16), (s * .17, .8, -.22)], .04, 3), .011, "pintura", HIERRO, 7)
        tubo(p, [(s * .17, .42, -.12), (s * .18, .01, -.2)], .011, "pintura", HIERRO, 7)
    caja(p, (0, .455, 0), (.38, .016, .37), "chapa", ROBLE, .006)
    with mover(0, .72, -.215, rx=-9):
        caja(p, (0, 0, .018), (.38, .16, .014), "chapa", ROBLE, .006)


@mueble("pizarron", suelo=False)
def _():
    p = P()
    marco_cuadro(p, 2.4, 1.28, "pizarra", ROBLE, .03, .05)
    caja(p, (0, .0, .06), (2.3, .025, .09), "chapa", ROBLE, .004)
    for k in range(4):
        tubo(p, [(-.6 + k * .1, .02, .06), (-.54 + k * .1, .02, .07)], .006, "loza", (BLANCO, BLANCO, "d8a8a0", BLANCO)[k], 6)
    caja(p, (.5, .035, .06), (.14, .045, .06), "tela", "4a4a4a", .008)


@mueble("escritorio_maestro")
def _():
    p = P()
    caja(p, (0, .76, 0), (1.35, .035, .65), "chapa", CEREZO, .006)
    for s in (-1, 1):
        caja(p, (s * .64, .37, 0), (.03, .74, .58), "chapa", CEREZO, .004)
    caja(p, (0, .5, .27), (1.25, .48, .02), "chapa", CEREZO, .004)   # el frente (+Z) da a la clase
    caja(p, (0, .779, 0), (1.1, .002, .42), "pintura", VERDE, 0)
    libros(p, -.45, .78, .1, .3, .23, .16, "lomos_iguales")
    papeles(p, .3, .78, .02, .06, "form_27b", 8)
    disco(p, (.52, .8, .18), "y", .05, .04, "metal", LATON, 14); rev(p, (.52, .82, .18), "y", [(.045, 0), (.03, .03), (0, .04)], "metal", LATON, 12)


@mueble("globo_terraqueo")
def _():
    p = P()   # un solo país: el resto está pintado de "pendiente"
    with detalle(.5):
        rev(p, (0, 0, 0), "y", [(0, 0), (.09, 0), (.095, .012), (.03, .03), (.014, .06), (0, .07)], "chapa", NOGAL, 14)
        tubo(p, [(.128 * math.sin(math.radians(a)), .2 - .128 * math.cos(math.radians(a)), 0) for a in range(-20, 165, 20)], .005, "metal", LATON, 6)
        rev(p, (0, .2, 0), (.38, .92, 0), [(.115 * math.sin(math.pi * i / 10) if 0 < i < 10 else 0, -.115 * math.cos(math.pi * i / 10)) for i in range(11)], "loza", CELESTE, 20)
        for (a, b, r) in ((20, 30, .05), (60, 10, .035), (-40, -10, .045), (110, 25, .04), (170, 5, .05), (-90, 35, .03)):
            with mover(0, .2, 0, ry=a, rx=-b):
                rev(p, (0, 0, .1165), "z", [(r, -.0135), (r * .75, -.0045), (0, .0008)], "loza", ROJO, 8)


mueble("mapa_pared", suelo=False)(lambda: marco_cuadro(P(), 1.5, 1.0, "mapa", ROBLE, .02, .03))
mueble("tablon_anuncios", suelo=False)(lambda: marco_cuadro(P(), 1.24, .9, "tablon", ROBLE, .025, .035))
mueble("carta_ojos", suelo=False)(lambda: papel_pared("carta_ojos", .48, .7))
mueble("lamina_cuerpo", suelo=False)(lambda: papel_pared("lamina_cuerpo", .6, .8))


@mueble("abaco_pie")
def _():
    # la calculadora central
    p = P()
    for s in (-1, 1):
        caja(p, (s * .4, .7, 0), (.04, 1.4, .04), "madera", ROBLE, .006); caja(p, (s * .4, .02, 0), (.05, .04, .44), "madera", ROBLE, .008)
    for y in (.55, 1.38):
        caja(p, (0, y, 0), (.78, .04, .04), "madera", ROBLE, .006)
    for k in range(6):
        y = .67 + k * .12
        tubo(p, [(-.38, y, 0), (.38, y, 0)], .004, "metal", "8d8a82", 5)
        n = (3, 7, 1, 5, 9, 4)[k]
        for j in range(10):
            x = -.35 + j * .048 if j < n else .35 - (9 - j) * .048
            rev(p, (x, y, 0), "x", [(0, -.021), (.03, -.01), (.03, .01), (0, .021)], "pintura", NEGRO if j in (4, 5) else (ROJO, OCRE)[k % 2], 9)


@mueble("banco_gimnasia")
def _():
    p = P()
    caja(p, (0, .3, 0), (2.2, .04, .26), "madera", "b8905a", .008)
    for x in (-.85, 0, .85):
        caja(p, (x, .15, 0), (.05, .28, .2), "madera", ROBLE, .006); caja(p, (x, .02, 0), (.07, .04, .34), "madera", ROBLE, .008)
    caja(p, (0, .1, 0), (1.75, .06, .035), "madera", ROBLE, .005)


@mueble("potro")
def _():
    p = P()
    for x in (-.35, .35):
        for s in (-1, 1):
            tubo(p, [(x * 1.15, 0, s * .26), (x, .9, s * .08)], .022, "pintura", HIERRO, 8)
    cojin(p, (0, .99, 0), (1.15, .24, .3), "7a4a2e", "goma", .5)


def escritorio(c, metal=False):
    p = P()
    m = "pintura" if metal else "chapa"
    caja(p, (0, .75, 0), (1.4, .035, .7), "chapa" if not metal else "plastico", tono(c, .9) if not metal else "5a5a50", .006)
    # cajoneras: los cajones miran a -Z (donde se sienta el funcionario) -> aquí +Z es el lado de quien se sienta
    for (s, n0) in ((-1, 1), (1, 4)):
        hueco(s * .48, .06, .32, .4, .67, .6, c, m)
        for k in range(3):
            cajon(n0 + k, s * .48, .07 + k * .218, .32, .385, .214, .5, c, m, "barra", tirtinte="8d8a82")
        caja(p, (s * .48, .03, 0), (.36, .06, .5), m, tono(c, .5), 0)
    caja(p, (0, .48, -.27), (.58, .5, .02), m, c, .003)
    return p


@mueble("escritorio_oficina")
def _():
    p = escritorio(CEREZO)
    caja(p, (0, .769, .05), (.6, .003, .42), "tela", "3f5a4a", 0)
    papeles(p, -.5, .769, -.05, .22, "form_27b", 3, capas=7)
    papeles(p, -.24, .769, -.12, .1, "form_cuota", -12, capas=4)
    papeles(p, .02, .772, .1, .006, "form_muerte", 5, capas=1)
    papeles(p, .52, .769, -.14, .3, "form_27b", -4, capas=9)


@mueble("escritorio_metal")
def _():
    p = escritorio(HIERRO, True)
    papeles(p, .45, .769, -.1, .14, "form_cuota", 6, capas=5)


@mueble("escritorio_vacio")
def _():
    escritorio(NOGAL)


@mueble("silla_oficina")
def _():
    p = P()
    for k in range(5):
        a = math.radians(72 * k + 18)
        caja_ = [(0, .1, 0), (.24 * math.cos(a), .06, .24 * math.sin(a))]
        tubo(p, caja_, [.02, .014], "metal", "6a6862", 7)
        rueda(p, (.24 * math.cos(a), .028, .24 * math.sin(a)), .028, .02, "x", "metal", "6a6862", 8)
    tubo(p, [(0, .08, 0), (0, .44, 0)], .024, "metal", "8d8a82", 9)
    cojin(p, (0, .49, 0), (.46, .09, .44), "5a2a28")
    tubo(p, codo([(0, .44, -.1), (0, .44, -.26), (0, .8, -.27)], .05, 3), .014, "metal", "8d8a82", 7)
    with mover(0, .82, -.24, rx=90):
        cojin(p, (0, 0, 0), (.4, .06, .26), "5a2a28")


def archivador(n, c, lleno=True):
    p = P()
    h = .33 * n + .06
    caja(p, (0, .02, 0), (.42, .04, .54), "pintura", tono(c, .4), 0)
    hueco(0, .03, .27, .46, h - .03, .58, c, "pintura", .012)

    def carpetas(q, x, y, z, w, d):
        for k in range(9):
            caja(q, (x, y + .11 + rng.uniform(-.012, .012), z - d / 2 + d * (k + .5) / 9), (w * .92, .2, .012), "loza", ("c9b27a", "b8956a", "a8a07a")[k % 3], 0)
    for k in range(n):
        q = cajon(k + 1, 0, .045 + k * .33, .27, .44, .325, .5, c, "pintura", "barra", tirtinte="8d8a82", lleno=carpetas if lleno else None)
        caja(q, (0, .045 + k * .33 + .235, .2895), (.12, .05, .003), "metal", "8d8a82", 0)
        cartel(q, (0, .045 + k * .33 + .235, .2915), .09, .042, ("et_vacio", "et_cajon", "et_vacio", "et_cajon2")[k % 4])
    return p, h


mueble("archivador")(lambda: papeles(archivador(4, HIERRO)[0], .02, 1.38, 0, .16, "form_27b", 5, capas=5))
mueble("archivador_verde")(lambda: archivador(3, VERDE))
mueble("archivador_bajo")(lambda: archivador(2, "8a8468"))


def pila(tandas):
    p = P()
    for (x, z, h, c, r) in tandas:
        papeles(p, x, 0, z, h, c, r, capas=max(2, int(h / .035)))


mueble("pila_formularios")(lambda: pila([(0, 0, .42, "form_27b", 4)]))
mueble("pila_formularios_alta")(lambda: pila([(-.13, 0, .95, "form_27b", 3), (.13, .02, .62, "form_cuota", -6), (.0, .3, .34, "form_muerte", 40)]))
mueble("pila_chica")(lambda: pila([(0, 0, .07, "form_cuota", 0)]))


@mueble("maquina_escribir")
def _():
    p = P()
    with detalle(.5):
        c = "3f4a44"
        with mover(0, 0, 0, ry=90):
            extruir(p, [(-.17, 0), (.15, 0), (.15, .13), (.02, .14), (-.02, .075), (-.17, .035)], -.15, .15, "pintura", c, .01, 2)
        for j in range(4):
            for k in range(10):
                disco(p, (-.117 + k * .025 + j * .004, .052 + j * .012, .155 - j * .028), "y", .0095, .008, "plastico", BLANCO if (k + j) % 7 else ROJO, 7, 0)
        caja(p, (0, .046, .175), (.14, .01, .014), "plastico", NEGRO, .003)
        tubo(p, [(-.2, .165, -.07), (.2, .165, -.07)], .021, "goma", NEGRO, 10)
        for s in (-1, 1):
            disco(p, (s * .205, .165, -.07), "x", .024, .02, "plastico", NEGRO, 10)
        tubo(p, [(-.2, .175, -.04), (-.23, .2, .0)], .004, "metal", "c9c7be", 5)
        with mover(0, .27, -.085, rx=-8):
            cartel(p, (0, 0, 0), .2, .2, "form_27b"); caja(p, (0, 0, -.002), (.2, .2, .001), "loza", BLANCO, 0)


@mueble("caja_fuerte")
def _():
    p = P()
    hueco(0, .04, .26, .56, .7, .52, "4a5a52", "pintura", .05, baldas=(.35,))
    q = puerta(1, 0, .09, .22, .46, .6, "i", "4a5a52", "pintura", None, False, .06)
    rev(q, (.02, .42, .28), "z", [(.05, 0), (.05, .02), (.035, .03), (.03, .05), (0, .052)], "metal", LATON, 16)
    for k in range(3):
        a = math.radians(120 * k + 90)
        tubo(q, [(.02, .24, .3), (.02 + .07 * math.cos(a), .24 + .07 * math.sin(a), .305)], .009, "metal", "c9c7be", 6)
    disco(q, (.02, .24, .295), "z", .02, .03, "metal", "c9c7be", 10)
    b = parte("botin", (0, .3, 0))
    papeles(b, 0, .1, .0, .12, "form_27b", 0, .24, .3, 3); caja(b, (0, .46, 0), (.3, .12, .2), "metal", LATON, .01)
    for s in (-1, 1):
        caja(p, (s * .22, .02, 0), (.08, .04, .4), "metal", "3a3834", 0)


@mueble("ventanilla")
def _():
    # la única ventanilla. Siempre está cerrada
    p = P()
    c = NOGAL
    caja(p, (0, .5, 0), (1.6, 1.0, .4), "chapa", c, .006)
    for k in range(3):
        caja(p, (-.5 + k * .5, .5, .203), (.42, .78, .012), "chapa", tono(c, .8), .006)
    caja(p, (0, 1.02, .04), (1.7, .04, .56), "chapa", CEREZO, .008)
    for x in (-.78, -.3, .3, .78):
        caja(p, (x, 1.55, 0), (.05, 1.02, .05), "chapa", c, .005)
    caja(p, (0, 2.08, 0), (1.64, .08, .08), "chapa", c, .006)
    for s in (-1, 1):
        caja(p, (s * .54, 1.54, 0), (.44, .98, .005), "vidrio", None, 0)
    caja(p, (0, 1.68, 0), (.56, .72, .02), "chapa", tono(c, .8), .004)   # postigo cerrado
    cartel(p, (0, 1.62, .012), .5, .165, "letrero_ventanilla"); cartel(p, (.0, 1.85, .012), .4, .133, "letrero_almuerzo")
    for k in range(5):
        tubo(p, [(-.24 + k * .12, 1.04, .0), (-.24 + k * .12, 1.32, 0)], .008, "metal", LATON, 6)
    cartel(p, (-.54, 1.45, .004), .22, .3, "form_27b")
    papeles(p, .5, 1.04, .08, .05, "form_27b", 8)
    tubo(p, curva((-.3, 1.05, .2), (-.2, 1.0, .33), (-.1, .98, .33), (-.05, 1.05, .22), 6), .003, "metal", LATON, 4)


@mueble("banco_espera")
def _():
    p = P()
    for k in range(4):
        x = -.78 + k * .52
        cojin(p, (x, .45, .02), (.48, .05, .42), ("7c241b", "7c241b", "6a6a5a", "7c241b")[k], "goma", .2)
        with mover(x, .72, -.2, rx=80):
            cojin(p, (0, 0, 0), (.48, .04, .32), ("7c241b", "7c241b", "6a6a5a", "7c241b")[k], "goma", .2)
    for x in (-.8, 0, .8):
        tubo(p, codo([(x, .0, .2), (x, .42, .18), (x, .42, -.18), (x, .88, -.25)], .03, 3), .015, "metal", "6a6862", 7)
        tubo(p, [(x, .4, -.14), (x, 0, -.22)], .015, "metal", "6a6862", 7)
    tubo(p, [(-1.02, .41, 0), (1.02, .41, 0)], .014, "metal", "6a6862", 7)


@mueble("lampara_escritorio")
def _():
    p = P()   # la verde de los despachos importantes
    rev(p, (0, 0, 0), "y", [(0, 0), (.08, 0), (.085, .012), (.03, .03), (.01, .05), (.01, .3), (0, .3)], "metal", LATON, 14)
    tubo(p, codo([(0, .29, 0), (0, .34, 0), (0, .34, .05)], .02, 3), .007, "metal", LATON, 6)
    with mover(0, .29, .05):
        n = 9
        for (r, inv) in ((.08, False), (.077, True)):
            A = [[p.vert((x, r * .75 * math.sin(math.pi * k / n), r * math.cos(math.pi * k / n))) for k in range(n + 1)] for x in (-.14, .14)]
            for k in range(n):
                f = [A[0][k], A[1][k], A[1][k + 1], A[0][k + 1]]
                p.cara(f[::-1] if inv else f, "loza", [(0, 0), (.3, 0), (.3, .1), (0, .1)], T._t("d8e0c8" if inv else "2f7a4a"))
        for x in (-.14, .14):
            extruir_c = [(.08 * math.cos(math.pi * k / n), .06 * math.sin(math.pi * k / n)) for k in range(n + 1)]
            with mover(x, 0, 0, ry=90):
                extruir(p, extruir_c, -.001, .001, "loza", "2f7a4a", 0)
        q = parte("luz", (0, .29, .05))
        tubo(q, [(-.09, .02, 0), (.09, .02, 0)], .018, "luz", "ffd890", 8)
    tubo(p, [(.05, .3, .06), (.05, .22, .06)], .0015, "metal", LATON, 4)


@mueble("sellos")
def _():
    p = P()   # sello, tampón y tintero
    with detalle(.4):
        caja(p, (0, .012, 0), (.14, .024, .09), "metal", "4a4a48", .004); caja(p, (0, .025, 0), (.12, .004, .07), "tela", "3a2a5a", 0)
        for (x, t) in ((-.14, CEREZO), (.13, NEGRO)):
            caja(p, (x, .015, 0), (.06, .03, .035), "madera", t, .004)
            rev(p, (x, .03, 0), "y", [(.012, 0), (.008, .02), (.016, .05), (.01, .065), (0, .068)], "madera", t, 9)
        rev(p, (.02, 0, -.1), "y", [(0, 0), (.028, 0), (.028, .035), (.012, .04), (.014, .05), (0, .05)], "vidrio", "2a2a4a", 10)


@mueble("camilla")
def _():
    p = P()   # larga en Z, cabecera en -Z
    for sx in (-1, 1):
        for z in (-.75, .75):
            tubo(p, [(sx * .3, .0, z), (sx * .3, .6, z)], .016, "pintura", CREMA, 7)
        tubo(p, [(sx * .3, .58, -.92), (sx * .3, .58, .92)], .016, "pintura", CREMA, 7)
    for z in (-.75, .75):
        tubo(p, [(-.3, .2, z), (.3, .2, z)], .012, "pintura", CREMA, 6)
    cojin(p, (0, .64, .15), (.66, .08, 1.55), "7a4a2e", "goma", .15)
    with mover(0, .73, -.76, rx=22):
        cojin(p, (0, 0, 0), (.66, .08, .42), "7a4a2e", "goma", .15)
    caja(p, (0, .688, .2), (.5, .004, 1.3), "tela", BLANCO, 0)


@mueble("vitrina_medica")
def _():
    p = P()
    c = CREMA
    hueco(0, .12, .19, .8, 1.6, .38, c, "pintura", .015, baldas=(.5, .85, 1.2))
    for sx in (-1, 1):
        for sz in (-1, 1):
            caja(p, (sx * .37, .06, sz * .16), (.03, .12, .03), "pintura", c, 0)
    for (n, s, b) in ((1, -1, "i"), (2, 1, "d")):
        puerta(n, s * .195, .62, .19, .39, 1.09, b, c, "pintura", "vertical", vidrio=True, g=.014)
        puerta(n + 2, s * .195, .13, .19, .39, .48, b, c, "pintura", "bola", True, .014)
    b = parte("botin", (0, 1, 0))
    for k in range(5):
        frasco(b, -.3 + k * .13, .628, .04, .14, .04, "et_pastillas" if k % 2 else None, color=("c9c2a8", "8a5a3a", "d8d2c0")[k % 3])
        botella(b, -.3 + k * .14, .978, .02, .2, .03, ("5a3a1a", "e0e8e4", "5a3a1a")[k % 3], None)
    caja(b, (-.15, 1.4, 0), (.28, .14, .18), "pintura", BLANCO, .01); caja(b, (-.15, 1.4, .091), (.09, .025, .002), "plastico", ROJO, 0); caja(b, (-.15, 1.4, .091), (.025, .09, .002), "plastico", ROJO, 0)
    lata(b, .2, 1.33, 0, .1, .05, "et_vacio")


@mueble("biombo")
def _():
    p = P()
    for (k, a) in ((-1, 16), (0, -16), (1, 16)):
        with mover(k * .56, 0, 0, ry=a):
            tubo(p, codo([(-.28, 0, 0), (-.28, 1.65, 0), (.28, 1.65, 0), (.28, 0, 0)], .06, 4), .012, "pintura", CREMA, 7)
            tubo(p, [(-.28, .22, 0), (.28, .22, 0)], .008, "pintura", CREMA, 6)
            for j in range(8):
                x0, x1 = -.26 + j * .065, -.26 + (j + 1) * .065
                z = .012 * (-1) ** j
                v = [p.vert(q) for q in ((x0, .24, z), (x1, .24, -z), (x1, 1.62, -z), (x0, 1.62, z))]
                u = [(x0, 0), (x1, 0), (x1, 1.4), (x0, 1.4)]
                p.cara(v, "tela", u, T._t("d8d8c8"))
                w = [p.vert(q) for q in ((x0, .24, z - .003), (x1, .24, -z - .003), (x1, 1.62, -z - .003), (x0, 1.62, z - .003))]
                p.cara(w[::-1], "tela", u[::-1], T._t("d8d8c8"))


@mueble("balanza_medica")
def _():
    p = P()
    caja(p, (0, .05, .05), (.36, .08, .5), "pintura", CREMA, .012); caja(p, (0, .094, .08), (.3, .01, .38), "goma", NEGRO, .003)
    tubo(p, [(0, .08, -.17), (0, 1.35, -.17)], .024, "pintura", CREMA, 9)
    caja(p, (0, 1.38, -.17), (.44, .035, .03), "metal", "c9c7be", .004); caja(p, (.05, 1.32, -.17), (.44, .02, .02), "metal", "c9c7be", 0)
    caja(p, (.08, 1.4, -.17), (.03, .07, .045), "metal", "6a6862", .004); caja(p, (-.1, 1.325, -.165), (.03, .05, .045), "metal", LATON, .004)
    tubo(p, codo([(0, 1.35, -.2), (0, 1.9, -.2), (0, 1.9, .05)], .02, 2), .007, "metal", "c9c7be", 6)


@mueble("suero")
def _():
    p = P()
    for k in range(4):
        with mover(0, 0, 0, ry=90 * k):
            tubo(p, codo([(0, .2, 0), (.05, .05, 0), (.24, .03, 0)], .04, 3), .01, "metal", "c9c7be", 6)
    tubo(p, codo([(0, .1, 0), (0, 1.8, 0), (.12, 1.8, 0), (.12, 1.74, 0)], .03, 3), .009, "metal", "c9c7be", 7)
    with mover(.12, 1.74, 0, rx=180):
        botella(p, 0, .02, 0, .22, .045, "e0e8e4", "et_vacio")
    tubo(p, curva((.12, 1.5, 0), (.12, 1.1, .05), (.3, .9, .1), (.05, .95, .04), 9), .0035, "goma", "c9b888", 5)


def bandeja(p, x, y, z):
    caja(p, (x, y, z), (.26, .015, .2), "metal", "c9c7be", .004)
    tubo(p, [(x - .1, y - .02, z - .15), (x, y - .01, z)], .01, "metal", "8d8a82", 6)
    for k in range(4):
        tubo(p, [(x - .08 + k * .05, y + .013, z - .06), (x - .07 + k * .05, y + .013, z + .07)], .004, "metal", "e0ded6", 5)


@mueble("sillon_dentista")
def _():
    p = P()   # "abra grande, la cuota es de dos muelas"
    disco(p, (0, .03, 0), "y", .3, .06, "pintura", CREMA, 18)
    tubo(p, [(0, .05, 0), (0, .45, 0)], .06, "pintura", CREMA, 12)
    cojin(p, (0, .52, .05), (.5, .11, .55), "7c241b", "goma")
    with mover(0, .9, -.34, rx=68):
        cojin(p, (0, 0, 0), (.48, .1, .75), "7c241b", "goma")
    with mover(0, 1.36, -.52, rx=68):
        cojin(p, (0, 0, 0), (.24, .08, .18), "7c241b", "goma")
    with mover(0, .3, .48, rx=42):
        cojin(p, (0, 0, 0), (.44, .07, .5), "7c241b", "goma", .2)
    for s in (-1, 1):
        tubo(p, codo([(s * .27, .5, -.15), (s * .29, .74, -.15), (s * .29, .74, .2)], .04, 3), .016, "metal", "c9c7be", 7)
        cojin(p, (s * .29, .77, .05), (.07, .04, .3), "7c241b", "goma", .1)
    tubo(p, codo([(-.3, .05, -.2), (-.45, 1.75, -.3), (-.1, 1.9, .15), (0, 1.72, .3)], .08, 3), .014, "pintura", CREMA, 7)
    rev(p, (0, 1.7, .31), (0, -1, -.15), [(.03, -.04), (.13, .06), (.125, .06), (.03, -.03)], "pintura", CREMA, 14)
    q = parte("luz", (0, 1.66, .31))
    disco(q, (0, 1.665, .305), (0, -1, -.15), .09, .01, "luz", "ffe8c0", 12)
    tubo(p, codo([(.3, .05, -.1), (.46, 1.0, -.1), (.46, 1.35, -.1), (.36, 1.3, .1)], .04, 3), .012, "metal", "8d8a82", 6)
    bandeja(p, .5, .92, .1)


@mueble("busto")
def _():
    # el Líder, sin cara todavía: el comité no se puso de acuerdo
    p = P()
    caja(p, (0, .5, 0), (.36, 1.0, .36), "pintura", ROJO, .01); caja(p, (0, .03, 0), (.42, .06, .42), "pintura", tono(ROJO, .7), .008); caja(p, (0, 1.0, 0), (.42, .05, .42), "pintura", ROJO, .008)
    cartel(p, (0, .7, .182), .24, .08, "letrero_agotado")
    yeso = "d8d2c0"
    rev(p, (0, 1.025, 0), "y", [(0, 0), (.09, 0), (.095, .02), (.06, .05), (.05, .08)], "loza", yeso, 14)
    n = 18
    capas = [(1.09, .06, .05, 0), (1.14, .2, .1, 0), (1.24, .235, .115, -.005), (1.31, .2, .1, -.01), (1.35, .1, .075, -.01), (1.38, .062, .062, 0), (1.42, .06, .064, .005), (1.45, .075, .085, .015), (1.5, .086, .1, .015), (1.57, .092, .106, .01), (1.64, .086, .1, 0), (1.69, .06, .075, -.005), (1.71, .02, .03, -.005)]
    aros = [[p.vert((a * math.cos(2 * math.pi * k / n), y, b * math.sin(2 * math.pi * k / n) + dz)) for k in range(n)] for (y, a, b, dz) in capas]
    for i in range(len(aros) - 1):
        for k in range(n):
            q = (k + 1) % n
            p.cara([aros[i][q], aros[i][k], aros[i + 1][k], aros[i + 1][q]], "loza", [(k / n, i * .1), ((k + 1) / n, i * .1), ((k + 1) / n, i * .1 + .1), (k / n, i * .1 + .1)], T._t(yeso))
    p.cara(aros[-1][::-1], "loza", [(0, 0)] * n, T._t(yeso))
    bola(p, (0, 1.53, .118), .02, "loza", yeso, 8, 6, 1.5)


def taquilla(n, c):
    p = P()
    w = .32
    for k in range(n):
        x = (k - (n - 1) / 2) * w
        hueco(x, .08, .2, w, 1.72, .42, c, "pintura", .01, baldas=(1.4,))
        q = puerta(k + 1, x, .09, .2, w - .01, 1.7, "i", c, "pintura", "vertical", False, .012, tirtinte="8d8a82")
        for j in range(4):
            caja(q, (x, 1.6 - j * .03, .2125), (.14, .01, .003), "plastico", NEGRO, 0)
        cartel(q, (x, 1.42, .2135), .1, .05, ("et_vacio", "et_cajon2", "et_vacio")[k % 3])
        caja(parte("botin", (0, 1, 0)), (x, .95, 0), (.2, .7, .1), "tela", ("4b4a3a", "3f4a52", "5a5040")[k % 3], .03)
    caja(p, (0, .04, 0), (w * n - .04, .08, .36), "pintura", tono(c, .5), 0)


mueble("taquilla")(lambda: taquilla(1, HIERRO))
mueble("taquillas")(lambda: taquilla(3, VERDE))


@mueble("armero")
def _():
    p = P()   # soporte de fusiles: quedan los lugares y un vale
    caja(p, (0, .08, 0), (1.1, .16, .34), "pintura", "5a6648", .008); caja(p, (0, .75, -.13), (1.1, 1.5, .03), "pintura", "5a6648", .005)
    caja(p, (0, 1.05, -.03), (1.1, .06, .16), "madera", ROBLE, .008)
    for k in range(6):
        caja(p, (-.42 + k * .17, 1.085, .02), (.05, .02, .07), "tela", "2a2826", 0); caja(p, (-.42 + k * .17, .165, .06), (.07, .015, .13), "tela", "2a2826", 0)
    # uno de madera, de instrucción
    with mover(-.42, .17, .04, rx=-6):
        caja(p, (0, .14, 0), (.03, .28, .1), "madera", CEREZO, .01); caja(p, (0, .45, -.01), (.03, .4, .05), "madera", CEREZO, .01)
        tubo(p, [(0, .55, -.01), (0, 1.12, -.01)], .012, "madera", tono(CEREZO, .6), 7)
    cartel(p, (.2, .72, -.113), .3, .4, "form_27b")
    cartel(p, (0, 1.33, -.113), .6, .2, "letrero_agotado")


@mueble("mesa_mapa")
def _():
    p = P()
    caja(p, (0, .78, 0), (1.7, .05, 1.1), "chapa", NOGAL, .006)
    for sx in (-1, 1):
        for sz in (-1, 1):
            caja(p, (sx * .74, .38, sz * .44), (.08, .76, .08), "chapa", NOGAL, .008)
    caja(p, (0, .7, 0), (1.5, .1, .92), "chapa", NOGAL, .004)
    with mover(0, .8065, 0, rx=-90):
        cartel(p, (0, 0, 0), 1.45, .96, "mapa")
    for (x, z, t) in ((-.3, -.1, ROJO), (-.2, .12, ROJO), (.1, .05, ROJO), (.35, -.2, "3f5a6a"), (.42, .1, "3f5a6a")):
        caja(p, (x, .82, z), (.05, .025, .03), "pintura", t, .004)
        tubo(p, [(x, .83, z), (x, .9, z)], .002, "metal", LATON, 4); caja(p, (x + .02, .888, z), (.04, .025, .002), "pintura", t, 0)
    taza(p, .62, .806, -.35, tinte="d8d2c0"); papeles(p, -.62, .806, .3, .02, "form_muerte", 20, capas=1)


def nota(clave, w=.21, h=.285):
    p = P()
    with mover(0, .003, 0, rx=-90):
        lam, u0, v0, u1, v1, _ = T.REG[clave]
        n, m = 3, 4
        g = [[p.vert((w * (i / n - .5), h * (j / m - .5), .001 + .012 * (abs(i / n - .5) * 2) ** 2 * (abs(j / m - .5) * 2))) for i in range(n + 1)] for j in range(m + 1)]
        for j in range(m):
            for i in range(n):
                f = [g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]]
                p.cara(f, lam, [(u0 + (u1 - u0) * a / n, 1 - v1 + (v1 - v0) * b / m) for (a, b) in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))])


for (k, c) in {"nota_carta": "carta", "nota_27b": "form_27b", "nota_muerte": "form_muerte", "nota_cuota": "form_cuota", "nota_receta": "receta", "nota_cola": "lista_cola"}.items():
    mueble(k)(lambda c=c: nota(c))
mueble("diario")(lambda: (nota("diario", .3, .4), caja(P(), (0, .001, 0), (.3, .003, .4), "loza", "c9c2a8", 0)))
mueble("libro_manual")(lambda: libro(P(), 0, 0, 0, .16, .04, .22, ROJO, 0, "tapa_manual"))
mueble("libro_cocina")(lambda: libro(P(), 0, 0, 0, .16, .035, .22, VERDE, 0, "tapa_cocina"))
mueble("libro_paciencia")(lambda: libro(P(), 0, 0, 0, .16, .05, .22, "3f5a6a", 0, "tapa_paciencia"))

terminar()
