# TALLER, GARAJE, DEPÓSITO y ALTILLO: bancos, herramientas, bidones, cajones, la bici, los esquíes y el trineo.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from taller_muebles import *

empezar("taller")


def martillo(p, x, y, z, ry=0, rx=0, rz=0):
    with mover(x, y, z, ry, rx, rz):
        tubo(p, [(0, 0, 0), (0, .16, 0), (0, .3, 0)], [.014, .01, .012], "madera", ROBLE, 7)
        caja(p, (0, .31, 0), (.1, .032, .03), "metal", "6a6862", .006)
        caja(p, (-.06, .306, 0), (.04, .016, .028), "metal", "6a6862", .004)


def llave(p, x, y, z, l=.24, ry=0, rx=0, rz=0, tinte="8d8a82"):
    with mover(x, y, z, ry, rx, rz):
        caja(p, (0, l / 2, 0), (.018, l, .007), "metal", tinte, .002)
        for (yy, r) in ((0, .02), (l, .026)):
            extruir(p, [(r * math.cos(math.radians(a)), yy + (1 if yy else -1) * (r * math.sin(math.radians(a)))) for a in range(-250, 71, 32)] + [(r * .35, yy + (1 if yy else -1) * r * .3), (-r * .35, yy + (1 if yy else -1) * r * .3)], -.005, .005, "metal", tinte, 0)


def sierra(p, x, y, z, ry=0, rx=0, rz=0):
    with mover(x, y, z, ry, rx, rz):
        extruir(p, [(0, 0), (.5, .03), (.5, .06), (0, .13)], -.001, .001, "metal", "a8a49a", 0)
        extruir(p, [(-.13, -.005), (.03, -.01), (.03, .13), (-.09, .14), (-.13, .1)], -.012, .012, "madera", ROBLE, .004)
        caja(p, (-.055, .065, .0125), (.06, .05, .001), "goma", NEGRO, 0)


def pinza(p, x, y, z, ry=0, rx=0, rz=0, tinte=ROJO):
    with mover(x, y, z, ry, rx, rz):
        for s in (-1, 1):
            tubo(p, [(s * .004, .1, 0), (s * .026, .05, 0), (s * .02, 0, 0)], .007, "goma", tinte, 6)
            tubo(p, [(-s * .003, .1, 0), (s * .007, .125, 0), (s * .003, .16, 0)], [.01, .009, .005], "metal", "6a6862", 6)


def destorn(p, x, y, z, ry=0, rx=0, rz=0, tinte=OCRE):
    with mover(x, y, z, ry, rx, rz):
        rev(p, (0, 0, 0), "y", [(0, 0), (.012, .003), (.013, .05), (.009, .085), (.004, .09), (.0035, .2), (0, .202)], "plastico", tinte, 8)


def morsa(p, x, y, z):
    with mover(x, y, z):
        caja(p, (0, .02, 0), (.14, .04, .16), "pintura", "3f5a6a", .008)
        caja(p, (0, .08, -.03), (.12, .1, .06), "pintura", "3f5a6a", .012)
        caja(p, (0, .09, .08), (.12, .08, .05), "pintura", "3f5a6a", .012)
        for zz in (.005, .048):
            caja(p, (0, .125, zz), (.11, .02, .012), "metal", "8d8a82", 0)
        tubo(p, [(0, .06, 0), (0, .06, .18)], .013, "metal", "8d8a82", 8)
        tubo(p, [(-.09, .06, .17), (.09, .06, .17)], .006, "metal", "8d8a82", 6)
        for s in (-1, 1):
            bola(p, (s * .09, .06, .17), .011, "metal", "8d8a82", 6, 5)


@mueble("banco_taller")
def _():
    p = P()
    for k in range(3):
        caja(p, (0, .85, -.2 + k * .2), (1.8, .06, .196), "madera", tono(ROBLE, (.8, .95, .85)[k]), .006)
    for sx in (-1, 1):
        for sz in (-1, 1):
            caja(p, (sx * .82, .41, sz * .23), (.08, .82, .08), "madera", ROBLE, .006)
    caja(p, (0, .2, 0), (1.62, .03, .5), "madera", ROBLE, .004)
    caja(p, (0, .77, .25), (1.6, .1, .03), "madera", ROBLE, .004)
    cajon(1, .45, .56, .27, .5, .2, .45, ROBLE, "madera", "barra", tirtinte="6a6862")
    morsa(p, -.6, .88, .14)
    lata(p, .7, .88, -.18, .12, .045, "et_te", "8d8a82")
    for (dx, t) in ((-.01, OCRE), (.015, ROJO)):
        destorn(p, .7 + dx, 1.09, -.18 + dx, rx=180 - dx * 500, tinte=t)
    with detalle(.6):
        caja(p, (.15, .884, .05), (.4, .008, .3), "tela", "5a5040", 0)
        for k in range(4):
            disco(p, (.02 + k * .07, .9, .02 + (k % 2) * .08), "y", (.03, .02, .034, .016)[k], .022, "metal", "6a6862", 12)
    caja(p, (-.4, .32, 0), (.42, .22, .32), "pintura", "4a5a4c", .008)
    for k in range(3):
        lata(p, .2 + k * .17, .215, -.05 + k * .04, .17, .075, None, ("8a3d22", "8d8a82", "4a5a6a")[k])


@mueble("banco_carpintero")
def _():
    p = P()
    caja(p, (0, .82, 0), (1.5, .09, .5), "madera", "a87a48", .008)
    for sx in (-1, 1):
        caja(p, (sx * .55, .4, .16), (.1, .78, .07), "madera", ROBLE, .006); caja(p, (sx * .55, .4, -.16), (.1, .78, .07), "madera", ROBLE, .006)
        caja(p, (sx * .55, .05, 0), (.1, .08, .56), "madera", ROBLE, .008)
    caja(p, (0, .26, 0), (1.12, .09, .04), "madera", ROBLE, .006)
    caja(p, (-.5, .8, .31), (.36, .13, .06), "madera", ROBLE, .01)
    tubo(p, [(-.5, .8, .25), (-.5, .8, .43)], .018, "madera", ROBLE, 8); tubo(p, [(-.6, .8, .42), (-.4, .8, .42)], .01, "madera", ROBLE, 6)
    # cepillo, virutas y serrucho
    caja(p, (.1, .895, .05), (.26, .055, .065), "madera", CEREZO, .008)
    caja(p, (.12, .935, .05), (.05, .05, .04), "metal", "8d8a82", 0); caja(p, (.02, .935, .05), (.035, .05, .03), "madera", CEREZO, .01)
    for k in range(12):
        with mover(rng.uniform(-.3, .6), .87, rng.uniform(-.2, .2), ry=rng.uniform(0, 360)):
            rev(p, (0, .012, 0), "x", [(.012, -.015), (.012, .015)], "madera", "d8b078", 7, 0, 300)
    sierra(p, .45, .87, -.12, ry=12, rx=-88)


@mueble("tablero_herramientas", suelo=False)
def _():
    # cada herramienta tiene su silueta; las que faltan, también
    p = P()
    caja(p, (0, .4, .01), (1.3, .8, .02), "madera", "9a7a4a", .004)
    b = parte("botin", (0, .4, 0))
    for (x, y) in ((-.5, .4), (-.36, .4)):
        martillo(b, x, y - .02, .04)
    for k in range(5):
        llave(b, -.16 + k * .06, .45, .035, .28 - k * .035)
    sierra(b, -.4, .16, .036, rz=0)
    for k in range(4):
        destorn(b, .24 + k * .055, .66, .04, rz=180, tinte=(OCRE, ROJO, VERDE, "3f5a6a")[k])
    pinza(b, .5, .5, .035); pinza(b, .58, .5, .035, tinte="3f5a6a")
    # siluetas pintadas
    with mover(.4, .2, .0205):
        extruir(p, [(0, 0), (.02, 0), (.02, .2), (.06, .2), (.06, .235), (-.05, .235), (-.05, .2), (0, .2)], 0, .001, "pintura", BLANCO, 0)
        cartel(p, (.13, .1, .001), .12, .06, "et_vacio")
    for k in range(12):
        disco(p, (-.6 + k * .11, .735, .03), "z", .005, .025, "metal", "6a6862", 6, 0)


def estante(p, w=1.0, h=1.8, d=.4, n=4, tinte="6a7a72"):
    for sx in (-1, 1):
        for sz in (-1, 1):
            caja(p, (sx * (w / 2 - .018), h / 2, sz * (d / 2 - .018)), (.036, h, .004), "pintura", tinte, 0)
            caja(p, (sx * (w / 2 - .002), h / 2, sz * (d / 2 - .018)), (.004, h, .036), "pintura", tinte, 0)
    ys = [.12 + k * (h - .16) / (n - 1) for k in range(n)]
    for y in ys:
        caja(p, (0, y, 0), (w - .01, .03, d - .01), "pintura", tinte, .003)
    return [y + .015 for y in ys]


@mueble("estante_metal")
def _():
    p = P()
    ys = estante(p)
    b = parte("botin", (0, 1, 0))
    caja(p, (-.25, ys[0] + .13, 0), (.4, .26, .32), "madera", ROBLE, .006); cartel(p, (-.25, ys[0] + .14, .162), .24, .12, "et_cajon")
    lata(b, .15, ys[0], .04, .2, .09, None, "8a3d22"); lata(b, .36, ys[0], -.02, .2, .09, None, "4a5a6a")
    for k in range(4):
        frasco(b, -.38 + k * .11, ys[1], .08, .13, .045, ("et_pepinos", "et_vacio")[k % 2], color="6a6862")
    caja(b, (.25, ys[1] + .08, 0), (.36, .16, .28), "pintura", "a8261c", .01); tubo(b, codo([(.15, ys[1] + .16, 0), (.15, ys[1] + .2, 0), (.35, ys[1] + .2, 0), (.35, ys[1] + .16, 0)], .02, 2), .007, "metal", "8d8a82", 6)
    disco(p, (-.25, ys[2] + .06, 0), "y", .16, .1, "goma", "2a2826", 18)
    for k in range(3):
        botella(b, .1 + k * .12, ys[2], .06 - k * .05, .24, .036, ("3f5a34", "5a3a1a", "3f5a34")[k])
    caja(p, (0, ys[3] + .12, 0), (.5, .24, .32), "loza", "a8855a", .004); cartel(p, (0, ys[3] + .12, .161), .28, .14, "et_cajon2")


@mueble("estante_metal_vacio")
def _():
    p = P()
    ys = estante(p, tinte="8a7a5a")
    cartel(p, (.1, ys[1] + .05, .19), .3, .1, "letrero_agotado")
    with mover(-.3, ys[2], 0, rz=90):
        lata(p, .038, 0, 0)


def bidon(tinte, clave):
    p = P()
    with mover(0, .2, 0, ry=90):
        extruir(p, [(-.17, -.2), (.17, -.2), (.17, .16), (.08, .2), (-.17, .2)], -.075, .075, "pintura", tinte, .02, 2)
        for s in (-1, 1):
            for a in (45, -45):
                with mover(0, -.03, s * .076, rz=a):
                    caja(p, (0, 0, 0), (.32, .02, .008), "pintura", tono(tinte, .85), .003)
    for x in (-.045, 0, .045):
        tubo(p, codo([(x, .39, .1), (x, .455, .08), (x, .455, -.06), (x, .39, -.08)], .02, 2), .009, "pintura", tinte, 6)
    tubo(p, [(0, .37, -.13), (0, .43, -.16)], .025, "metal", "8d8a82", 9)
    with mover(.0765, .2, 0, ry=90):
        cartel(p, (0, -.05, .004), .15, .075, clave)


mueble("bidon")(lambda: bidon("5a6648", "et_nafta"))
mueble("bidon_rojo")(lambda: bidon("a8261c", "et_vacio"))


@mueble("bidon_leche")
def _():
    p = P()
    rev(p, (0, 0, 0), "y", [(0, 0), (.15, 0), (.155, .02), (.155, .38), (.13, .46), (.09, .5), (.09, .55), (.1, .56), (.1, .575)], "metal", "b8b4a8", 18)
    q = parte("ta1", (0, .575, -.1))
    rev(q, (0, .575, 0), "y", [(.105, 0), (.105, .015), (.06, .03), (0, .034)], "metal", "b8b4a8", 16)
    tubo(q, codo([(-.05, .6, 0), (-.05, .635, 0), (.05, .635, 0), (.05, .6, 0)], .015, 2), .006, "metal", "8d8a82", 6)
    for s in (-1, 1):
        tubo(p, codo([(s * .1, .5, 0), (s * .17, .49, 0), (s * .17, .4, 0), (s * .145, .39, 0)], .03, 3), .009, "metal", "8d8a82", 6)
    cartel_curvo(p, (0, .24, 0), .1565, .11, "et_leche", -40, 40, 6)


def barril(tinte, clave):
    p = P()
    rev(p, (0, 0, 0), "y", [(0, .012), (.28, .012), (.285, 0), (.292, .01), (.285, .02), (.285, .28), (.297, .295), (.285, .31), (.285, .57), (.297, .585), (.285, .6), (.285, .86), (.292, .87), (.285, .88), (.278, .865), (0, .865)], "pintura", tinte, 22)
    for (x, z, r) in ((.15, 0, .03), (-.18, .05, .018)):
        disco(p, (x, .872, z), "y", r, .02, "metal", "6a6862", 9)
    cartel_curvo(p, (0, .44, 0), .2865, .2, clave, -40, 40, 8)


mueble("barril_200")(lambda: barril("5f7a63", "et_nafta"))
mueble("barril_peligro")(lambda: barril(OCRE, "et_peligro"))
mueble("barril_azul")(lambda: barril("4a6a8a", "et_vacio"))


def cajon_mad(w, h, d, clave, tinte=ROBLE, tapa=True):
    p = P()
    n = max(2, round(h / .13))
    a = h / n
    for k in range(n):
        for s in (-1, 1):
            caja(p, (0, a * (k + .5), s * (d / 2 - .01)), (w, a - .008, .02), "madera", tono(tinte, rng.uniform(.8, 1.05)), .003)
            caja(p, (s * (w / 2 - .01), a * (k + .5), 0), (.02, a - .008, d - .04), "madera", tono(tinte, rng.uniform(.8, 1.05)), .003)
    for sx in (-1, 1):
        for s in (-1, 1):
            caja(p, (sx * (w / 2 - .04), h / 2, s * (d / 2 + .008)), (.06, h, .016), "madera", tono(tinte, .85), .003)
    caja(p, (0, .012, 0), (w - .04, .02, d - .04), "madera", tono(tinte, .7), 0)
    cartel(p, (0, h * .5, d / 2 + .0015), min(w * .6, h * 1.4), min(w * .3, h * .7), clave)
    if tapa:
        q = parte("ta1", (0, h, -d / 2))
        m = max(2, round(d / .14))
        for k in range(m):
            caja(q, (0, h + .01, -d / 2 + d / m * (k + .5)), (w, .02, d / m - .008), "madera", tono(tinte, rng.uniform(.8, 1.05)), .003)
        for sx in (-1, 1):
            caja(q, (sx * (w / 2 - .06), h + .026, 0), (.06, .014, d), "madera", tono(tinte, .85), .003)
        b = parte("botin", (0, h / 2, 0))
        for k in range(14):
            with mover(rng.uniform(-w * .35, w * .35), h * .8 + rng.uniform(-.02, .03), rng.uniform(-d * .3, d * .3), ry=rng.uniform(0, 360)):
                tubo(b, curva((-.09, 0, 0), (-.03, .03, .03), (.03, -.01, -.03), (.09, .01, 0), 4), .006, "tela", "c9a868", 4)
        caja(b, (0, h * .7, 0), (w * .6, h * .2, d * .5), "tela", "7a6a4a", .02)


mueble("cajon_madera")(lambda: cajon_mad(.6, .42, .42, "et_cajon"))
mueble("cajon_ayuda")(lambda: cajon_mad(.9, .5, .55, "et_cajon2", "8a8a5a"))
mueble("cajon_chico")(lambda: cajon_mad(.42, .26, .3, "et_vacio"))


def carton(p, x, y, z, w, h, d, ry=0, clave="et_cajon2"):
    with mover(x, y, z, ry=ry):
        caja(p, (0, h / 2, 0), (w, h, d), "loza", "a8855a", .004)
        caja(p, (0, h + .0008, 0), (w, .001, .05), "loza", "c9b888", 0)
        caja(p, (0, h - .04, d / 2 + .0008), (.05, .08, .001), "loza", "c9b888", 0)
        cartel(p, (0, h * .42, d / 2 + .001), min(w * .6, h * 1.2), min(w * .3, h * .6), clave)


mueble("caja_carton")(lambda: carton(P(), 0, 0, 0, .46, .32, .34))


@mueble("caja_abierta")
def _():
    p = P()
    hueco_c = .5
    for s in (-1, 1):
        caja(p, (s * .23, .15, 0), (.005, .3, .34), "loza", "a8855a", 0)
        caja(p, (0, .15, s * .17), (.46, .3, .005), "loza", "a8855a", 0)
        with mover(s * .23, .3, 0, rz=-s * 35):
            caja(p, (s * .08, 0, 0), (.16, .005, .33), "loza", "b8956a", 0)
        with mover(0, .3, s * .17, rx=s * 50):
            caja(p, (0, 0, s * .08), (.45, .005, .16), "loza", "b8956a", 0)
    caja(p, (0, .005, 0), (.46, .008, .34), "loza", "8a6a44", 0)
    b = parte("botin", (0, .15, 0))
    libro(b, -.1, .02, 0, .18, .14, .26, "7c241b", 5); libro(b, .1, .02, .02, .17, .1, .25, VERDE, -8)
    bola(b, (.1, .18, .0), .07, "tela", "b8956a", 10, 7)
    papeles(b, -.09, .16, 0, .05, "form_27b", 10)


@mueble("pila_cajas")
def _():
    p = P()
    carton(p, -.2, 0, 0, .5, .4, .4, 4, "et_cajon2"); carton(p, .3, 0, .02, .4, .32, .36, -8, "et_jabon")
    carton(p, -.18, .4, 0, .44, .3, .34, -10, "et_te"); carton(p, .27, .32, .02, .34, .24, .3, 14, "et_vacio")
    carton(p, -.15, .7, 0, .34, .22, .28, 12, "et_carne")


def rueda_bici(p, x, y, r=.33):
    rev(p, (x, y, 0), "z", [(r - .03, -.012), (r - .008, -.016), (r, 0), (r - .008, .016), (r - .03, .012), (r - .03, -.012)], "goma", "2f2c28", 28)
    rev(p, (x, y, 0), "z", [(.016, -.04), (.02, -.03), (.012, 0), (.02, .03), (.016, .04)], "metal", "8d8a82", 8)
    for k in range(14):
        a = 2 * math.pi * k / 14
        tubo(p, [(x + .012 * math.cos(a + 1.2), y + .012 * math.sin(a + 1.2), .02 * (-1) ** k), (x + (r - .028) * math.cos(a), y + (r - .028) * math.sin(a), 0)], .0022, "metal", "a8a49a", 3, False)


@mueble("bici_vieja")
def _():
    p = P()   # larga en X; apoyada en su pie
    c = "3f5a4a"
    rueda_bici(p, -.52, .34); rueda_bici(p, .52, .34)
    A, S, H, T1 = (-.05, .3, 0), (-.18, .8, 0), (.33, .82, 0), (.36, .7, 0)
    tubos(p, [[A, S], [S, H], [A, T1], [(.32, .86, 0), (.37, .66, 0)]], .016, "pintura", c, 8)
    for s in (-1, 1):
        tubos(p, [[(-.52, .34, s * .05), (A[0], A[1], s * .02)], [(-.52, .34, s * .05), (-.165, .76, s * .015)], [(.37, .66, s * .03), (.42, .52, s * .045), (.52, .34, s * .05)]], .009, "pintura", c, 6)
    tubo(p, [(-.18, .8, 0), (-.2, .9, 0)], .012, "metal", "a8a49a", 7)
    cojin(p, (-.21, .93, 0), (.26, .06, .16), "4a2e1c", "goma")
    tubo(p, [(.32, .86, 0), (.3, .97, 0)], .012, "metal", "a8a49a", 7)
    tubo(p, codo([(.12, .97, -.27), (.26, 1.0, -.24), (.32, .98, 0), (.26, 1.0, .24), (.12, .97, .27)], .06, 3), .01, "metal", "a8a49a", 7)
    for s in (-1, 1):
        tubo(p, [(.1, .968, s * .274), (.19, .985, s * .255)], .015, "goma", NEGRO, 7)
        tubo(p, [(A[0], A[1], s * .05), (A[0] + s * .11, A[1] - s * .12, s * .06)], .008, "metal", "8d8a82", 6)
        caja(p, (A[0] + s * .11, A[1] - s * .12, s * .1), (.09, .02, .07), "goma", NEGRO, .004)
    rev(p, (A[0], A[1], .035), "z", [(.06, 0), (.09, 0), (.09, .006), (.06, .006)], "metal", "8d8a82", 18)
    for y in (.09, -.085):
        tubo(p, [(A[0], A[1] + y, .038), (-.52, .34 + y * .35, .038)], .005, "metal", "4a4844", 4)
    for x in (-.52, .52):   # guardabarros
        rev(p, (x, .34, 0), "z", [(.352, -.03), (.362, 0), (.352, .03)], "pintura", c, 20, 20 if x < 0 else 40, 170 if x < 0 else 160)
    rev(p, (.41, .87, 0), "x", [(0, -.05), (.035, -.03), (.045, .02), (.04, .025), (0, .026)], "metal", "c9c7be", 12)
    caja(p, (-.5, .73, 0), (.34, .014, .14), "metal", "8d8a82", 0)
    tubos(p, [[(-.62, .73, s * .06), (-.52, .36, s * .06)] for s in (-1, 1)], .005, "metal", "8d8a82", 5)
    tubo(p, [(-.12, .3, .03), (-.16, .0, .14)], .008, "metal", "8d8a82", 6)
    carton(p, -.5, .737, 0, .24, .18, .2, 3, "et_vacio")


@mueble("esquies")
def _():
    p = P()   # apoyados en la pared (z=-0.1)
    for (x, t, a) in ((-.08, ROJO, 2), (.03, ROJO, -1)):
        with mover(x, 0, .05, rx=-4, rz=a):
            n = 14
            for k in range(n):
                y0, y1 = 1.95 * k / n, 1.95 * (k + 1) / n
                f = lambda y: .0 if y < 1.7 else (y - 1.7) ** 2 * 1.6
                a0, a1 = [(.035 if y < 1.8 else .035 * max(.1, 1 - (y - 1.8) / .16)) for y in (y0, y1)]
                v = [p.vert(q) for q in ((-a0, y0, f(y0)), (a0, y0, f(y0)), (a1, y1, f(y1)), (-a1, y1, f(y1)), (-a0, y0, f(y0) - .012), (a0, y0, f(y0) - .012), (a1, y1, f(y1) - .012), (-a1, y1, f(y1) - .012))]
                for (q, m) in (((0, 1, 2, 3), "pintura"), ((5, 4, 7, 6), "madera"), ((4, 0, 3, 7), "madera"), ((1, 5, 6, 2), "madera")):
                    p.cara([v[i] for i in q], m, [(0, y0), (.05, y0), (.05, y1), (0, y1)], T._t(t if m == "pintura" else ROBLE))
            caja(p, (0, .95, .015), (.07, .16, .014), "goma", NEGRO, .003)
            tubo(p, codo([(-.035, 1.0, 0), (-.035, 1.02, .05), (.035, 1.02, .05), (.035, 1.0, 0)], .02, 2), .006, "metal", "8d8a82", 5)
    for x in (.14, .2):
        with mover(x, 0, .06, rx=-4, rz=-1):
            tubo(p, [(0, 0, 0), (0, 1.3, 0)], .009, "madera", "c9a868", 6)
            rev(p, (0, .09, 0), "y", [(.05, 0), (.055, .004), (.05, .008), (.05, 0)], "goma", NEGRO, 12)
            tubo(p, [(0, 1.2, 0), (0, 1.34, 0)], .014, "goma", "5a2a28", 7)


@mueble("trineo")
def _():
    p = P()   # largo en Z
    for s in (-1, 1):
        tubo(p, curva((s * .17, .015, -.42), (s * .17, .01, .3), (s * .17, .02, .5), (s * .17, .24, .46), 10), .011, "metal", "8d8a82", 6)
        for z in (-.3, 0, .25):
            tubo(p, codo([(s * .17, .02, z), (s * .15, .2, z)], .02, 2), .009, "metal", "8d8a82", 6)
    for k in range(5):
        caja(p, (-.13 + k * .065, .215, -.05), (.05, .018, .8), "madera", (ROJO, OCRE, "4a6a8a", OCRE, ROJO)[k], .005)
    tubo(p, codo([(-.16, .2, -.42), (-.16, .46, -.5), (.16, .46, -.5), (.16, .2, -.42)], .05, 3), .009, "metal", "8d8a82", 6)
    tubo(p, curva((-.15, .22, .46), (-.1, .02, .75), (.2, .0, .8), (.15, .22, .46), 10), .005, "tela", "c9a868", 5)


@mueble("caja_herramientas")
def _():
    p = P()
    hueco_t = "5f7a63"
    for s in (-1, 1):
        caja(p, (s * .2, .09, 0), (.012, .18, .2), "pintura", hueco_t, .003); caja(p, (0, .09, s * .095), (.4, .18, .01), "pintura", hueco_t, .003)
    caja(p, (0, .008, 0), (.4, .012, .19), "pintura", hueco_t, 0)
    b = parte("botin", (0, .1, 0))
    martillo(b, -.15, .13, .04, rz=-88); llave(b, -.1, .15, -.03, .24, rz=-85); pinza(b, .1, .14, .0, rz=60, rx=80); destorn(b, -.12, .16, .0, rz=-95)
    q = parte("ta1", (0, .18, -.095))
    with mover(0, .18, 0, ry=90):
        extruir(q, [(-.1, 0), (.1, 0), (.06, .06), (-.06, .06)], -.205, .205, "pintura", hueco_t, .004)
    tubo(q, codo([(-.09, .235, 0), (-.09, .28, 0), (.09, .28, 0), (.09, .235, 0)], .02, 3), .008, "metal", "8d8a82", 6)
    caja(p, (0, .15, .104), (.04, .05, .008), "metal", LATON, .002)


mueble("martillo")(lambda: martillo(P(), .13, .016, 0, rx=90, ry=70))
mueble("llave_inglesa")(lambda: llave(P(), -.12, .008, 0, .26, rx=90, ry=80, tinte=ROJO))
mueble("serrucho")(lambda: sierra(P(), -.2, .014, .06, rx=-90))


@mueble("escalera_mano")
def _():
    p = P()   # tijera
    for (s, k) in ((1, 1), (-1, .8)):
        with mover(0, 1.62, 0, rx=-s * 15):
            for sx in (-1, 1):
                caja(p, (sx * (.2 if s > 0 else .17), -.82, 0), (.035, 1.68, .055), "madera", "a88a58", .005)
            for j in range(6 if s > 0 else 2):
                caja(p, (0, -1.4 + j * (.25 if s > 0 else .8), 0), (.4 if s > 0 else .34, .025, .09 if s > 0 else .03), "madera", "a88a58", .004)
    caja(p, (0, 1.65, 0), (.46, .03, .2), "madera", "a88a58", .006)
    lata(p, .1, 1.665, 0, .14, .065, None, "4a6a8a")
    tubo(p, [(-.19, .8, .2), (-.19, .75, 0), (-.19, .8, -.2)], .004, "tela", "c9a868", 4)


def goma_auto(p, x, y, z, eje="y", r=.31):
    rev(p, (x, y, z), eje, [(.18, -.07), (.2, -.085), (r - .03, -.09), (r - .004, -.07), (r, 0), (r - .004, .07), (r - .03, .09), (.2, .085), (.18, .07), (.19, 0), (.18, -.07)], "goma", "3a3632", 22)
    for k in range(22):
        a = 2 * math.pi * k / 22
        d = Vector((math.cos(a), 0, math.sin(a))) if eje == "y" else Vector((0, math.cos(a), math.sin(a)))
        if eje == "y":
            with mover(x, y, z, ry=-math.degrees(a)):
                caja(p, (r, 0, 0), (.012, .13, .035), "goma", "2f2c28", 0)


mueble("neumatico")(lambda: goma_auto(P(), 0, .09, 0))
mueble("neumaticos")(lambda: [goma_auto(P(), (.01, -.015, .02, 0)[k], .09 + k * .18, (0, .02, -.01, .01)[k]) for k in range(4)])


def bolsa(p, x, y, z, ry, tinte, clave="et_cajon"):
    with mover(x, y, z, ry=ry):
        cojin(p, (0, .065, 0), (.52, .13, .34), tinte, "tela", .3)
        with mover(0, .1335, 0, rx=-90):
            cartel(p, (0, 0, .002), .26, .13, clave)


mueble("bolsas_cemento")(lambda: [bolsa(P(), (0, .02, -.02)[k], k * .125, 0, (0, 5, -4)[k], ("a8a294", "9a9486", "b0aa9a")[k], "et_vacio") for k in range(3)])


@mueble("estufa_burzhuika")
def _():
    # estufa panzona de hierro con caño: come sillas, libros y formularios
    p = P()
    rev(p, (0, 0, 0), "y", [(.0, .14), (.2, .14), (.24, .18), (.25, .4), (.23, .62), (.25, .64), (.25, .67), (0, .67)], "metal", "4a4640", 18)
    for k in range(4):
        a = math.radians(45 + 90 * k)
        tubo(p, curva((.17 * math.cos(a), .17, .17 * math.sin(a)), (.26 * math.cos(a), .15, .26 * math.sin(a)), (.2 * math.cos(a), .04, .2 * math.sin(a)), (.26 * math.cos(a), .0, .26 * math.sin(a)), 5), .018, "metal", "4a4640", 6)
    q = parte("pi1", (-.11, .4, .24))
    caja(q, (0, .4, .25), (.22, .2, .025), "metal", "3f3b36", .006)
    for k in range(3):
        caja(q, (0, .35 + k * .05, .264), (.14, .012, .006), "metal", "2a2724", 0)
    tirador(q, (.085, .4, .262), "bola", "metal", LATON)
    l = parte("luz", (0, .4, .2))
    caja(l, (0, .4, .232), (.18, .16, .004), "luz", "ff8a3a", 0)
    caja(p, (0, .23, .245), (.2, .07, .03), "metal", "3f3b36", .004)
    disco(p, (0, .676, .03), "y", .13, .014, "metal", "3a3632", 16)
    tubo(p, codo([(0, .66, -.15), (0, 1.75, -.15), (0, 1.75, -.32)], .08, 4), .055, "metal", "5a5046", 12)
    for y in (.95, 1.35):
        disco(p, (0, y, -.15), "y", .06, .03, "metal", "4a4038", 12)
    caja(p, (0, .008, .1), (.7, .012, .75), "metal", "5a5852", 0)
    with mover(.06, .683, .06):
        rev(p, (0, 0, 0), "y", [(0, 0), (.08, 0), (.09, .03), (.075, .09), (.03, .11), (0, .115)], "pintura", "4a6a8a", 12)
        tubo(p, [(.07, .03, 0), (.12, .08, 0)], .012, "pintura", "4a6a8a", 6)


@mueble("lena")
def _():
    p = P()
    for j in range(4):
        for i in range(6 - j % 2):
            x = -.4 + i * .16 + (j % 2) * .08
            r = rng.uniform(.065, .08)
            rev(p, (x, .075 + j * .135, rng.uniform(-.02, .02)), "z", [(0, -.18), (r, -.18), (r, .18), (0, .18)], "madera", rng.choice(("8a6a48", "a88458", "7a5a3e")), 8)
    for s in (-1, 1):
        caja(p, (s * .52, .32, 0), (.04, .64, .05), "madera", ROBLE, .004)


mueble("tronco_hacha")(lambda: (
    rev(P(), (0, 0, 0), "y", [(.23, 0), (.2, .05), (.19, .4), (.18, .42), (0, .42)], "madera", "8a6a48", 14),
    tubo(P(), [(0, .47, -.02), (.02, .72, -.28), (.02, .82, -.42)], .014, "madera", ROBLE, 7),
    caja(P(), (0, .45, .0), (.03, .13, .09), "metal", "6a6862", .008)))


@mueble("herramientas_jardin")
def _():
    p = P()   # apoyadas en la pared
    for (x, a) in ((-.18, 2), (0, -2), (.18, 3)):
        with mover(x, 0, .1, rx=-6, rz=a):
            tubo(p, [(0, .2 if x < .1 else .05, 0), (0, 1.45, 0)], .014, "madera", ROBLE, 7)
            if x < -.1:
                with mover(0, 0, 0):
                    extruir(p, [(-.09, .24), (-.1, .06), (0, 0), (.1, .06), (.09, .24)], -.004, .004, "metal", "7a6a5a", 0)
                tubo(p, [(-.06, 1.45, 0), (.06, 1.45, 0)], .013, "madera", ROBLE, 7)
            elif x < .1:
                for k in range(4):
                    tubo(p, codo([(0, .24, 0), (-.09 + k * .06, .22, 0), (-.09 + k * .06, 0, .03)], .02, 2), .006, "metal", "6a6862", 5)
            else:   # rastrillo hacia arriba
                caja(p, (0, 1.46, 0), (.36, .025, .025), "metal", "6a6862", .004)
                for k in range(9):
                    tubo(p, [(-.16 + k * .04, 1.46, 0), (-.16 + k * .04, 1.455, .07)], .004, "metal", "6a6862", 4)


@mueble("garrafa")
def _():
    p = P()
    rev(p, (0, 0, 0), "y", [(.12, 0), (.125, .02), (.12, .04), (.15, .08), (.155, .12), (.155, .4), (.13, .48), (.05, .51), (0, .51)], "pintura", "a8261c", 18)
    rev(p, (0, .49, 0), "y", [(.09, 0), (.095, .1), (.088, .1)], "pintura", "8a1f18", 14, 30, 330)
    rev(p, (0, .51, 0), "y", [(.02, 0), (.018, .05), (0, .052)], "metal", LATON, 8)
    rev(p, (.0, .56, 0), "y", [(0, 0), (.03, 0), (.03, .015), (0, .016)], "metal", ROJO, 9)
    cartel_curvo(p, (0, .26, 0), .1565, .1, "et_peligro", -38, 38, 6)


@mueble("tractor_oruga_juguete")
def _():
    # maqueta premiada: "tractor que funciona". Es el único
    p = P()
    with detalle(.4):
        caja(p, (0, .02, 0), (.34, .04, .2), "chapa", NOGAL, .006)
        cartel(p, (0, .02, .1015), .08, .027, "letrero_agotado")
        for s in (-1, 1):
            with mover(0, .075, s * .055):
                extruir(p, redondeo(.24, .07, .033, 4), -.018, .018, "goma", NEGRO, .003)
                for k in range(4):
                    disco(p, (-.075 + k * .05, 0, s * .019), "z", .02, .006, "pintura", ROJO, 10)
        caja(p, (.04, .13, 0), (.14, .06, .07), "pintura", ROJO, .008); caja(p, (-.06, .155, 0), (.08, .11, .09), "pintura", ROJO, .008)
        tubo(p, [(.06, .16, 0), (.06, .22, 0)], .006, "metal", "8d8a82", 6)


terminar()
