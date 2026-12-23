# APARATOS DE LAS TIENDAS (MS-05): persiana, alarma, cámara frigorífica, ganchos, expendedora de talones, horno de pan,
# olla del comedor, línea de bandejas, caja con cinta y la pirámide de latas que es casi toda de cartón.
# Lo que se mueve va aparte (ver taller_muebles.py); lo mueve scripts/modulos/tiendas.gd.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from taller_muebles import *

empezar("tiendas")
CROMO, CHAPA, HIERRO = "c9c7be", "9a9c98", "4a4642"


def persiana(w):
    p = P()   # el frente a +Z; la hoja sube a la caja de arriba tramo por tramo
    caja(p, (0, 2.42, .02), (w + .12, .3, .3), "pintura", tono(VERDE, .8), .012)
    caja(p, (0, 2.42, .175), (w - .1, .2, .008), "pintura", tono(VERDE, .62), .004)
    for s in (-1, 1):
        caja(p, (s * (w / 2 + .02), 1.14, .02), (.07, 2.28, .1), "metal", CHAPA, .005)
        tornillo(p, (s * (w / 2 + .02), .3, .072), "z", .012) if False else None
    n = 10
    h = 2.26 / n
    for i in range(n):
        y = 2.27 - (i + 1) * h
        q = parte("t%d" % (i + 1), (0, y, .02))
        for k in range(3):   # tablillas curvas: cada una con su panza
            y0 = y + k * h / 3
            with mover(0, y0, .02, ry=90):
                extruir(q, [(-.008, 0), (-.022, .014), (-.026, h / 6), (-.022, h / 3 - .014), (-.008, h / 3 - .002), (.004, h / 3 - .002), (.004, 0)], -w / 2, w / 2, "chapa", tono(CHAPA, rng.uniform(.82, 1.0)), 0, 1)
        if i == n - 1:
            caja(q, (0, y + .03, .03), (w, .06, .05), "metal", HIERRO, .006)
            for s in (-1, 1):
                tubo(q, codo([(s * .3 - .07, y + .03, .05), (s * .3 - .07, y + .03, .1), (s * .3 + .07, y + .03, .1), (s * .3 + .07, y + .03, .05)], .02, 3), .009, "metal", CROMO, 6)
            caja(q, (0, y + .035, .075), (.09, .11, .04), "metal", LATON, .01)
            tubo(q, codo([(-.028, y + .08, .075), (-.028, y + .15, .075), (.028, y + .15, .075), (.028, y + .08, .075)], .026, 4), .007, "metal", CROMO, 6)


mueble("persiana", fuerza=.5)(lambda: persiana(2.0))
mueble("persiana_chica", fuerza=.5)(lambda: persiana(1.0))


@mueble("alarma", suelo=False)
def _():
    p = P()   # caja de la milicia, colgada: espalda en z=0
    with detalle(.6):
        caja(p, (0, .16, .055), (.26, .32, .11), "pintura", ROJO, .012)
        caja(p, (0, .16, .113), (.22, .28, .006), "pintura", tono(ROJO, .75), .004)
        rev(p, (0, .2, .115), "z", [(0, 0), (.075, .0), (.082, .02), (.06, .05), (.02, .062), (0, .062)], "metal", LATON, 18)
        for k in range(4):
            caja(p, (0, .045 + k * .014, .118), (.13, .005, .004), "metal", HIERRO, 0)
        rev(p, (0, .32, .055), "y", [(.05, 0), (.05, .018), (0, .018)], "metal", CROMO, 14)
        tubo(p, [(.1, 0, .03), (.1, -.35, .02)], .008, "metal", HIERRO, 6)
        z = parte("luz", (0, .34, .055))
        rev(z, (0, .338, .055), "y", [(0, 0), (.042, 0), (.044, .05), (.03, .078), (0, .086)], "luz", ROJO, 14)


@mueble("camara_marco")
def _():
    p = P()   # marco de la cámara frigorífica (hueco de 1 m) y su termómetro optimista
    for s in (-1, 1):
        caja(p, (s * .53, 1.1, 0), (.12, 2.2, .3), "pintura", BLANCO, .012); caja(p, (s * .475, 1.05, .05), (.012, 2.05, .06), "goma", NEGRO, 0)
    caja(p, (0, 2.2, 0), (1.18, .16, .3), "pintura", BLANCO, .012)
    caja(p, (0, .012, 0), (.96, .024, .3), "metal", CHAPA, .004)
    rev(p, (.53, 1.75, .15), "z", [(0, 0), (.07, 0), (.07, .02), (.06, .024), (0, .024)], "metal", CROMO, 18)
    disco_impreso(p, (.53, 1.75, .1755), .058, "reloj_pared")
    caja(p, (.53, 1.35, .165), (.085, .16, .03), "metal", HIERRO, .008); caja(p, (.53, 1.36, .182), (.05, .008, .006), "goma", NEGRO, 0)   # ranura del talón


@mueble("camara_puerta")
def _():
    q = parte("hoja", (-.47, 0, .08))
    caja(q, (0, 1.08, .1), (.94, 2.06, .12), "pintura", BLANCO, .02)
    caja(q, (0, 1.08, .163), (.8, 1.9, .012), "metal", CROMO, .008)
    for y in (.5, 1.08, 1.66):
        caja(q, (0, y, .172), (.8, .035, .008), "metal", tono(CROMO, .8), .003)
    for y in (.4, 1.76):
        caja(q, (-.36, y, .185), (.3, .07, .022), "metal", CHAPA, .008); tubo(q, [(-.485, y - .06, .15), (-.485, y + .06, .15)], .022, "metal", HIERRO, 10)
    caja(q, (.36, 1.08, .185), (.14, .2, .03), "metal", CHAPA, .01)
    m = parte("palanca", (.37, 1.08, .21))
    rev(m, (.37, 1.08, .2), "z", [(0, 0), (.03, 0), (.03, .04), (0, .045)], "metal", HIERRO, 12)
    tubo(m, codo([(.37, 1.08, .23), (.2, 1.08, .25), (.02, 1.1, .25)], .05, 3), .016, "metal", CROMO, 8); bola(m, (.02, 1.1, .25), .03, "plastico", ROJO, 10, 8)


@mueble("ganchos")
def _():
    p = P()   # riel con ganchos: 2 m de largo a lo largo de X. Uno solo está ocupado, y no del todo
    for s in (-1, 1):
        tubo(p, [(s * .95, 0, 0), (s * .95, 2.05, 0)], .028, "metal", CHAPA, 8); caja(p, (s * .95, .01, 0), (.2, .02, .2), "metal", CHAPA, .004)
    caja(p, (0, 2.05, 0), (2.0, .06, .035), "metal", CHAPA, .006)
    for k, x in enumerate((-.66, -.36, .1, .42, .72)):
        g = (0, 6, -4, 3, -7)[k]
        with mover(x, 2.02, 0, rz=g):
            tubo(p, curva((0, 0, 0), (0, -.1, 0), (0, -.12, 0), (0, -.17, 0), 4) + curva((0, -.17, 0), (0, -.27, 0), (.09, -.27, 0), (.09, -.18, 0), 7)[1:], .007, "metal", CROMO, 6, False)
    b = parte("botin", (.1, 1.5, 0))   # media res: la cuota de todo el distrito
    with mover(.16, 1.8, 0, rz=3):
        rev(b, (0, 0, 0), "y", [(0, .03), (.05, .0), (.1, -.14), (.13, -.34), (.2, -.55), (.19, -.8), (.13, -.95), (.07, -1.02), (0, -1.04)], "loza", "8e3a30", 14)
        for k in range(6):
            tubo(b, curva((-.15, -.48 - k * .075, .1), (-.06, -.45 - k * .075, .22), (.06, -.45 - k * .075, .22), (.15, -.48 - k * .075, .1), 6), .011, "loza", "e6d3bd", 5)
        for s in (-1, 1):
            tubo(b, [(s * .05, -.98, 0), (s * .1, -1.2, .03)], .03, "loza", "a8584a", 7)
        rev(b, (0, -.02, 0), "y", [(0, .09), (.022, .08), (.026, .02), (.018, -.06), (0, -.06)], "loza", "e6d3bd", 8)


@mueble("expendedora")
def _():
    p = P()   # expendedora de talones: 1 kopeck, y a veces sale
    with detalle(.8):
        caja(p, (0, .85, 0), (.62, 1.7, .46), "pintura", ROJO, .025)
        caja(p, (0, .05, 0), (.66, .1, .5), "metal", HIERRO, .008)
        caja(p, (0, 1.42, .235), (.5, .3, .02), "pintura", CREMA, .008); cartel(p, (0, 1.42, .2465), .4, .26, "tablon")
        caja(p, (0, 1.0, .235), (.5, .42, .014), "metal", CROMO, .008)
        rev(p, (-.12, 1.02, .243), "z", [(0, 0), (.085, 0), (.09, .012), (.08, .02), (0, .02)], "metal", CHAPA, 20)
        caja(p, (.15, 1.12, .25), (.06, .08, .02), "metal", LATON, .005); caja(p, (.15, 1.12, .262), (.006, .045, .004), "goma", NEGRO, 0)
        caja(p, (.15, .95, .25), (.1, .05, .02), "metal", HIERRO, .004)
        caja(p, (0, .62, .24), (.3, .14, .02), "metal", HIERRO, .006); caja(p, (0, .62, .235), (.24, .08, .04), "goma", NEGRO, 0)
        m = parte("manija", (-.12, 1.02, .27))
        tubo(m, [(-.12, 1.02, .262), (-.12, 1.02, .3)], .014, "metal", CROMO, 8); tubo(m, [(-.12, 1.02, .29), (-.045, 1.08, .3)], .01, "metal", CROMO, 7); bola(m, (-.045, 1.08, .31), .022, "plastico", NEGRO, 9, 7)
        z = parte("luz", (0, 1.63, .23))
        caja(z, (0, 1.63, .235), (.36, .06, .012), "luz", "e8c86a", .004)


@mueble("horno_pan")
def _():
    p = P()   # horno de ladrillo de la panadería: 1,8 x 1,1
    for r_ in range(13):
        y = .06 + r_ * .115
        for k in range(8):
            x = -.84 + k * .24 + (.12 if r_ % 2 else 0)
            if abs(x) > .86 or (abs(x) < .42 and .72 < y < 1.18):
                continue
            caja(p, (x, y, .5), (.228, .103, .1), "loza", tono("8a4634", rng.uniform(.72, 1.1)), .008)
    caja(p, (0, .76, 0), (1.72, 1.52, .94), "loza", "7a4a3a", .01)
    caja(p, (0, 1.56, .02), (1.84, .08, 1.12), "metal", HIERRO, .01); caja(p, (0, .95, .46), (.8, .46, .06), "goma", "14100e", 0)
    caja(p, (0, .69, .56), (.92, .05, .16), "metal", CHAPA, .006)
    q = parte("pa1", (0, .73, .555))
    caja(q, (0, .95, .57), (.8, .44, .03), "metal", HIERRO, .012); tubo(q, codo([(-.18, 1.08, .58), (-.18, 1.08, .64), (.18, 1.08, .64), (.18, 1.08, .58)], .03, 3), .012, "metal", CROMO, 7)
    rev(q, (0, .93, .585), "z", [(0, 0), (.06, 0), (.06, .012), (0, .014)], "metal", CHAPA, 14)
    z = parte("luz", (0, .8, .5))
    for k in range(9):
        bola(z, (-.3 + k * .075, .745 + rng.uniform(0, .02), .5 + rng.uniform(-.02, .02)), .032, "luz", ("ff7a24", "e0481a", "ffa040")[k % 3], 6, 5)
    tubo(p, [(.55, 1.58, -.2), (.55, 2.9, -.2)], .11, "metal", HIERRO, 14)
    tubo(p, [(-.78, .02, .62), (-.7, 1.75, .6)], .014, "madera", ROBLE, 7); caja(p, (-.695, 1.85, .6), (.2, .3, .014), "madera", ROBLE, .01)   # pala del panadero
    b = parte("botin", (0, .8, .5))


@mueble("olla_comedor")
def _():
    p = P()   # la olla del comedor popular: 90 litros de lo mismo
    caja(p, (0, .3, 0), (.9, .6, .8), "metal", CHAPA, .02); caja(p, (0, .33, .405), (.5, .3, .012), "metal", HIERRO, .008); caja(p, (0, .04, 0), (.84, .08, .74), "goma", NEGRO, 0)
    for s in (-1, 1):
        perilla(p, s * .34, .42, .4, .024)
    rev(p, (0, .6, 0), "y", [(0, 0), (.33, 0), (.36, .04), (.36, .52), (.38, .54), (.37, .56), (.34, .55), (.335, .42), (0, .42)], "metal", CROMO, 26)
    rev(p, (0, .6, 0), "y", [(0, .43), (.335, .43)], "loza", "8c3b34", 26)
    for (x, z, r) in ((.1, .1, .05), (-.15, .05, .04), (.02, -.16, .045), (-.06, .2, .03)):
        rev(p, (x, 1.03, z), "y", [(0, .012), (r * .7, .008), (r, 0)], "loza", ("c98f2b", "e6d9b8", "b5533a", "7f9a5a")[int(r * 100) % 4], 8)
    for s in (-1, 1):
        tubo(p, curva((s * .36, 1.0, -.09), (s * .46, 1.02, -.09), (s * .46, 1.02, .09), (s * .36, 1.0, .09), 6), .014, "metal", CHAPA, 7)
    q = parte("cucharon", (.1, 1.03, 0))
    tubo(q, curva((.1, 1.0, 0), (.2, 1.3, .05), (.26, 1.46, .08), (.34, 1.42, .1), 8), .011, "metal", CROMO, 7)
    rev(q, (.09, .97, 0), "y", [(0, 0), (.05, .02), (.07, .06), (.064, .06), (.045, .026), (0, .008)], "metal", CROMO, 12)


@mueble("linea_bandejas")
def _():
    p = P()   # donde se empuja la bandeja hasta que alguien te sirve
    caja(p, (0, .45, -.08), (1.8, .9, .5), "pintura", CREMA, .01); caja(p, (0, .06, -.08), (1.76, .12, .46), "goma", NEGRO, 0)
    caja(p, (0, .915, -.08), (1.84, .03, .56), "metal", CROMO, .006)
    for k in range(4):
        tubo(p, [(-.9, .82, .24 + k * .07), (.9, .82, .24 + k * .07)], .011, "metal", CROMO, 7)
    for s in (-1, 0, 1):
        caja(p, (s * .8, .78, .32), (.03, .05, .3), "metal", CHAPA, .004)
    for (x, c) in ((-.6, "b9a46a"), (0, "8a5a3a"), (.6, None)):
        caja(p, (x, .937, -.1), (.5, .016, .36), "metal", CHAPA, .004); caja(p, (x, .94, -.1), (.44, .014, .3), "metal" if c is None else "loza", c or HIERRO, .004)
    for s in (-1, 1):
        tubo(p, [(s * .86, .93, -.28), (s * .86, 1.42, -.28), (s * .86, 1.42, -.02)], .012, "metal", CROMO, 7)
    caja(p, (0, 1.42, -.15), (1.74, .008, .3), "vidrio", None, 0)
    for (x, t) in ((-.3, ROJO), (.28, CELESTE)):
        caja(p, (x, .845, .345), (.4, .018, .3), "plastico", t, .008); plato(p, x, .855, .35, .1)
    b = parte("botin", (0, .95, -.1))
    for k in range(3):
        rev(b, (-.7 + k * .1, .948, -.1), "y", [(0, 0), (.04, .004), (.042, .03), (.02, .045), (0, .046)], "loza", "7a4a30", 8)


@mueble("caja_super")
def _():
    p = P()   # caja del supermercado con la cinta que nunca avanzó. El público pasa por +Z
    caja(p, (0, .4, 0), (1.9, .8, .6), "pintura", CELESTE, .012); caja(p, (0, .05, 0), (1.86, .1, .56), "goma", NEGRO, 0)
    caja(p, (0, .82, 0), (1.94, .05, .66), "metal", CROMO, .008)
    caja(p, (-.35, .85, .02), (1.05, .02, .42), "goma", "2a2826", .004)
    for k in range(9):
        caja(p, (-.83 + k * .12, .861, .02), (.006, .002, .42), "goma", "55504a", 0)
    for s in (-1, 1):
        rev(p, (-.35 + s * .54, .85, .02), "z", [(0, -.21), (.018, -.21), (.018, .21), (0, .21)], "metal", CHAPA, 9)
    caja(p, (.7, .87, .02), (.45, .05, .46), "chapa", NOGAL, .008)
    tubo(p, [(-.95, .84, -.28), (-.95, 1.7, -.28)], .014, "metal", CROMO, 7)
    caja(p, (-.95, 1.78, -.28), (.24, .2, .05), "plastico", CREMA, .01)
    cartel(p, (.2, .5, .306), .55, .18, "letrero_agotado")
    z = parte("luz", (-.95, 1.78, -.25))
    caja(z, (-.95, 1.78, -.253), (.17, .13, .004), "luz", ROJO, 0)


@mueble("piramide_latas")
def _():
    p = P()   # 29 latas de cartón y una de verdad. El que la toque lo sabrá todo el barrio
    caja(p, (0, .09, 0), (.72, .18, .72), "pintura", ROJO, .01); caja(p, (0, .185, 0), (.76, .02, .76), "pintura", CREMA, .006)
    b = parte("pila", (0, .2, 0))
    y = .196
    for n in (4, 3, 2, 1):
        for i in range(n):
            for j in range(n):
                with mover((i - (n - 1) / 2) * .155 + rng.uniform(-.006, .006), y, (j - (n - 1) / 2) * .155 + rng.uniform(-.006, .006), ry=rng.uniform(-40, 40)):
                    if n == 1 or i in (0, n - 1) or j in (0, n - 1):
                        lata(b, 0, 0, 0, .17, .07, ("et_carne", "et_vacio")[(i + j + n) % 2])
        y += .172


@mueble("harina")
def _():
    p = P()   # bolsas de harina, con más tiza que harina
    for (x, y, z, r, k) in ((-.24, 0, 0, 4, 1), (.24, 0, .03, -6, .92), (0, .2, 0, 12, 1.04)):
        with mover(x, y, z, ry=r):
            cojin(p, (0, .1, 0), (.46, .2, .66), tono("d8cbb0", k), "tela", .5, 5); cartel(p, (0, .1, .335), .2, .12, "et_cajon") if y == 0 else None


@mueble("mesa_formica")
def _():
    p = P()   # mesa del comedor: 1,2 x 0,7
    caja(p, (0, .735, 0), (1.2, .03, .7), "plastico", "b8c4b8", .008); caja(p, (0, .735, 0), (1.215, .018, .715), "metal", CROMO, .004)
    for s in (-1, 1):
        tubo(p, codo([(s * .52, 0, -.28), (s * .52, .72, -.28), (s * .52, .72, .28), (s * .52, 0, .28)], .05, 4), .014, "metal", CROMO, 7)
    tubo(p, [(-.52, .2, 0), (.52, .2, 0)], .01, "metal", CROMO, 6)
    for (x, t) in ((-.05, .045), (.05, .045)):
        rev(p, (x, .75, 0), "y", [(0, 0), (.02, 0), (.026, .04), (.018, .06), (0, .064)], "loza", BLANCO, 9)
    caja(p, (0, .79, .06), (.1, .08, .03), "metal", CROMO, .004)


terminar()
