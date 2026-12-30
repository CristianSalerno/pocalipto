# PUERTAS, VENTANAS Y LO QUE SE LES PONE DELANTE. Hojas de 1 x 2,4 m centradas en x; ventanas en un hueco de 1 x 1,35.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from taller_lugares import *


def _tirador(p, x, y, z, t=GRIS):
    for s in (-1, 1):
        caja(p, (x, y, s * z), (.05, .2, .012), "metal", t, .003)
        tubo(p, codo([(x, y + .05, s * z), (x, y + .05, s * (z + .055)), (x - .13 * (1 if x > 0 else -1), y + .05, s * (z + .055))], .02, 3), .011, "metal", t, 6)


# ---------------------------------------------------------------- puertas

def puerta_hierro():
    """De bloque: chapa soldada, mirilla y portero automático que no contesta nadie."""
    p = pieza("puerta_hierro")
    caja(p, (0, 1.2, 0), (.98, 2.39, .06), "pintura", BLANCO, .006, .8)
    for s in (-1, 1):
        for x in (-.44, .44):
            caja(p, (x, 1.2, s * .037), (.07, 2.34, .016), "pintura", varia(BLANCO, .1), .004, .8)
        for y in (.06, .82, 1.58, 2.33):
            caja(p, (0, y, s * .037), (.84, .07, .016), "pintura", varia(BLANCO, .1), .004, .8)
        for y in (.44, 1.2, 1.95):     # estampado en X
            for q in (-1, 1):
                with mover(0, y, s * .033, rz=q * 40):
                    caja(p, (0, 0, 0), (.92, .025, .012), "pintura", varia(BLANCO, .08), .003, .8)
        caja(p, (0, .2, s * .046), (.8, .22, .006), "oxido", OXIDO, .002, 1)
        tubo(p, codo([(.36, .95, s * .03), (.36, .95, s * .1), (.36, 1.4, s * .1), (.36, 1.4, s * .03)], .04, 3), .017, "metal", GRIS, 8)
    # portero automático
    caja(p, (-.24, 1.42, .055), (.2, .36, .035), "metal", "8f8d86", .006)
    for j in range(4):
        for i in range(3):
            disco(p, (-.29 + i * .05, 1.36 - j * .045, .076), "z", .014, .01, "metal", "c9c4b4", 8)
    for k in range(5):
        caja(p, (-.24, 1.55 - k * .018, .074), (.11, .006, .004), "liso", TINTA, 0)
    disco(p, (-.17, 1.42, .076), "z", .01, .006, "neon", "ff3020", 6)
    texto(p, "НЕ РАБОТАЕТ", (.02, 1.78, .046), .07, .006, "liso", "a8261c")


def puerta_vidrio():
    """Media puerta doble con vidrio, la de los edificios del Estado: bisagra a la izquierda."""
    p = pieza("puerta_vidrio")
    for x in (-.43, .43):
        caja(p, (x, 1.2, 0), (.11, 2.39, .05), "madera", "8a5a38", .006, 1.2)
    for (y, h) in ((.13, .26), (.95, .1), (2.33, .13)):
        caja(p, (0, y, 0), (.76, h, .05), "madera", "8a5a38", .006, 1)
    caja(p, (0, .58, 0), (.76, .64, .02), "madera", "754a2e", .003, 1)
    for x in (-.13, .13):
        caja(p, (x, 1.63, 0), (.025, 1.28, .03), "madera", "8a5a38", .003, 1)
    for y in (1.42, 1.85):
        caja(p, (0, y, 0), (.76, .025, .03), "madera", "8a5a38", .003, 1)
    caja(p, (0, 1.63, 0), (.75, 1.28, .008), "vidrio", BLANCO, 0)
    for s in (-1, 1):
        tubo(p, codo([(.41, .95, s * .02), (.41, .95, s * .08), (.41, 1.5, s * .08), (.41, 1.5, s * .02)], .03, 3), .017, "metal", "c9a24a", 8)
        caja(p, (0, .13, s * .028), (.8, .2, .006), "metal", "b09a5a", .002, 1)


def puerta_dermatina_rota():
    """La acolchada, a zarpazos: el hule cuelga y se ve la tabla y la guata."""
    p = pieza("puerta_dermatina_rota")
    caja(p, (0, 1.2, 0), (.96, 2.38, .04), "madera", MADERA2, .006, 1.2)
    t = lin("5d2f22")
    nx, ny = 12, 30
    tajos = [(-.2, 1.55, .5, .09), (.0, 1.45, .55, .08), (.2, 1.38, .45, .09), (.18, .5, .28, .17)]
    for s in (-1, 1):
        g = [[p.vert((-.45 + .9 * i / nx, .04 + 2.32 * j / ny, s * (.024 + .03 * (abs(math.sin(math.pi * ((-.45 + .9 * i / nx) / .3 + j / 5))) * abs(math.sin(math.pi * ((-.45 + .9 * i / nx) / .3 - j / 5)))) ** .5))) for i in range(nx + 1)] for j in range(ny + 1)]
        for j in range(ny):
            for i in range(nx):
                x, y = -.41 + .9 * i / nx, .08 + 2.32 * j / ny
                if any(abs(x - a - (y - b) * .22) < d and abs(y - b) < c for a, b, c, d in tajos):
                    continue
                q = [g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]]
                p.cara(q if s > 0 else q[::-1], "liso", [(0, 0)] * 4, tuple(c * rng.uniform(.9, 1.07) for c in t))
        for a, b, c, d in tajos:           # guata que asoma y tiras que cuelgan
            for k in range(6):
                bola(p, (a + rng.uniform(-d, d), b + rng.uniform(-c, c) * .9, s * .03), rng.uniform(.03, .055), "liso", varia("cfc4a6", .1), 6, 4, .7)
            with mover(a + d * .6, b - c * .7, s * .05, rz=rng.uniform(-12, 12), rx=s * 8):
                extruir(p, [(-.05, .12), (.06, .14), (.05, -.16), (.0, -.24), (-.03, -.12)], 0, .006, "liso", "5d2f22", 0)
    _tirador(p, .4, 1.05, .05, "b09a5a")


def puerta_hermetica():
    """De refugio: acero de cuatro dedos, volante en medio y burletes."""
    p = pieza("puerta_hermetica")
    v = "6d7a62"
    caja(p, (0, 1.2, 0), (.98, 2.38, .12), "liso", v, .03, .8)
    for s in (-1, 1):
        with mover(0, 1.2, s * .06):
            extruir(p, redondeo(.86, 2.2, .14, 5), -.012, .03, "liso", varia(v, .08), .01, hueco=redondeo(.7, 2.04, .1, 5))
        for y in (.55, 1.85):
            caja(p, (0, y, s * .075), (.7, .09, .05), "liso", varia(v, .1), .01)
        # volante
        c = s * .19
        disco(p, (0, 1.2, s * .1), "z", .09, .09, "metal", GRIS, 14)
        aro = [(.21 * math.cos(math.tau * i / 20), 1.2 + .21 * math.sin(math.tau * i / 20), c) for i in range(21)]
        tubo(p, aro, .02, "pintura_roja", BLANCO, 8, False)
        for i in range(4):
            a = math.tau * i / 4 + .4
            tubo(p, [(0, 1.2, c), (.21 * math.cos(a), 1.2 + .21 * math.sin(a), c)], .013, "pintura_roja", BLANCO, 6)
        for x in (-.4, .4):                  # cierres
            for y in (.3, 1.2, 2.1):
                caja(p, (x, y, s * .085), (.13, .06, .05), "metal", GRIS, .008)
        for i in range(16):
            y = .12 + i * .144
            for x in (-.455, .455):
                disco(p, (x, y, s * .064), "z", .013, .014, "metal", "77756e", 6)
    texto(p, "ВХОД №2", (0, 2.0, .078), .1, .008, "liso", "d8cfb6")
    texto(p, "входа №1 нет", (0, 1.62, .078), .055, .006, "liso", "d8cfb6")


def puerta_reja():
    """Reja plegable de tijera, extendida: cierra tiendas, taquillas y celdas."""
    p = pieza("puerta_reja")
    n = 8
    for i in range(n + 1):
        x = -.47 + .94 * i / n
        caja(p, (x, 1.18, 0), (.018, 2.3, .022), "oxido", varia("8a7a6a", .1), .002, 1)
    for s in (-1, 1):
        for j in range(5):
            for i in range(n):
                x0, x1 = -.47 + .94 * i / n, -.47 + .94 * (i + 1) / n
                y0 = .12 + j * .46
                a, b = (y0, y0 + .4) if (i + j) % 2 == 0 else (y0 + .4, y0)
                tubo(p, [(x0, a, s * .015), (x1, b, s * .015)], .006, "oxido", "8a7a6a", 4)
    for y in (.03, 2.36):
        caja(p, (0, y, 0), (.98, .04, .06), "oxido", OXIDO, .004, 1)
    caja(p, (.45, 1.1, 0), (.07, .2, .06), "metal", GRIS, .008)


def puerta_blindada():
    """La del Arsenal: remaches, dos cerrojos y un aviso."""
    p = pieza("puerta_blindada")
    caja(p, (0, 1.2, 0), (.98, 2.39, .11), "liso", "4c5148", .01, .8)
    for s in (-1, 1):
        for y in (.18, .82, 1.46, 2.16):
            caja(p, (0, y, s * .063), (.96, .13, .022), "metal", "6a6a64", .006, 1)
            for i in range(9):
                bola(p, (-.42 + i * .105, y, s * .076), .017, "metal", "8a8880", 6, 3)
        for y in (.98, 1.3):
            caja(p, (.3, y, s * .09), (.34, .07, .05), "metal", GRIS, .008)
            disco(p, (.18, y, s * .12), "z", .03, .03, "metal", "a09c90", 10)
    texto(p, "АРСЕНАЛ", (0, 1.82, .058), .13, .008, "liso", "c98f2b")


def candado():
    """Cadena y candado cruzados sobre la puerta (se quitan al abrir)."""
    p = pieza("candado")
    for (x0, y0, x1, y1) in ((-.5, 1.32, .5, 1.02), (-.5, 1.0, .5, 1.3)):
        n = 15
        for i in range(n):
            x, y = x0 + (x1 - x0) * (i + .5) / n, y0 + (y1 - y0) * (i + .5) / n - .05 * math.sin(math.pi * (i + .5) / n)
            with mover(x, y, .075, rx=0 if i % 2 else 80, rz=math.degrees(math.atan2(y1 - y0, x1 - x0))):
                a = [(.042 * math.cos(math.tau * k / 8), .024 * math.sin(math.tau * k / 8), 0) for k in range(9)]
                tubo(p, a, .009, "oxido", "9a8a78", 5, False)
    with mover(.0, 1.0, .1, rz=6):
        caja(p, (0, 0, 0), (.13, .12, .05), "metal", "b08d3c", .012)
        tubo(p, codo([(-.04, .05, 0), (-.04, .13, 0), (.04, .13, 0), (.04, .05, 0)], .035, 4), .011, "metal", "c9c4b4", 7)
        disco(p, (0, -.01, .026), "z", .014, .006, "liso", TINTA, 8)


def tablas_puerta():
    """Tablones clavados de lado a lado del hueco (se arrancan)."""
    p = pieza("tablas_puerta")
    for (y, a, w) in ((.42, 5, 1.32), (.9, -8, 1.4), (1.34, 3, 1.3), (1.78, -4, 1.38), (2.16, 7, 1.28)):
        with mover(rng.uniform(-.04, .04), y, .16 + rng.uniform(0, .02), rz=a):
            caja(p, (0, 0, 0), (w, .17, .035), "madera", varia("9a7f5e", .2), .008, .8, "x")
            for x in (-w / 2 + .08, w / 2 - .08):
                for dy in (-.04, .04):
                    disco(p, (x, dy, .02), "z", .011, .008, "oxido", OXIDO, 6)
    texto(p, "НЕ ВХОДИ", (0, 1.35, .2), .13, .006, "liso", "a8261c")


# ---------------------------------------------------------------- ventanas

def _marco_simple(p, mat="pintura", t=BLANCO, g=.06):
    for x in (-.5 + g / 2, .5 - g / 2):
        caja(p, (x, .675, 0), (g, 1.35, .2), mat, t, .006, 2)
    for y in (g / 2, 1.35 - g / 2):
        caja(p, (0, y, 0), (1 - 2 * g, g, .2), mat, t, .006, 2)


def _escaparate(p, lleno):
    """Se estira a lo ancho (2,4 m): todo recto y fino."""
    _marco_simple(p, "liso", "7a5a3c", .025)
    if lleno:
        for x in (-.167, .167):
            caja(p, (x, .675, .02), (.012, 1.3, .05), "liso", "7a5a3c", .002, 2)
    caja(p, (0, -.05, .16), (1.02, .09, .14), "hormigon", HORMIGON, .008, 1)
    caja(p, (0, .02, -.2), (.96, .04, .3), "madera", "a58a6a", .004, 1)
    caja(p, (0, 1.39, .15), (1.02, .09, .08), "liso", "7a5a3c", .006, 1)


def ventana_escaparate():
    _escaparate(pieza("ventana_escaparate"), True)


def ventana_escaparate_hueco():
    _escaparate(pieza("ventana_escaparate_hueco"), False)


def _bloques(p, faltan):
    _marco_simple(p, "hormigon", HORMIGON, .03)
    for j in range(7):
        for i in range(5):
            if (i, j) in faltan:
                continue
            x, y = -.376 + i * .188, .125 + j * .183
            caja(p, (x, y, 0), (.172, .168, .1), "vitral", varia("a9c8bf", .1), .02, 1)
    for i in range(6):
        caja(p, (-.47 + i * .188, .675, 0), (.016, 1.29, .085), "hormigon", HORMIGON, 0, 1)
    for j in range(8):
        caja(p, (0, .035 + j * .183, 0), (.94, .016, .085), "hormigon", HORMIGON, 0, 1)


def ventana_bloques():
    _bloques(pieza("ventana_bloques"), ())


def ventana_bloques_hueco():
    _bloques(pieza("ventana_bloques_hueco"), {(1, 2), (2, 2), (2, 3), (1, 3), (3, 3), (2, 4), (3, 4), (0, 6), (2, 5)})


def _vitral(p, vidrio):
    _marco_simple(p, "yeso", CREMA, .05)
    for x in (-.56, .56):
        caja(p, (x, .67, .14), (.13, 1.5, .06), "yeso", CREMA, .012, 1)
    with mover(0, 1.36, .11):
        extruir(p, arco_pts(0, 0, .64, 0, 180, 14), 0, .08, "yeso", CREMA, .01)
        extruir(p, arco_pts(0, .02, .47, 0, 180, 12), .08, .1, "liso", "6a5a44", 0)
    if not vidrio:
        return
    col = ["a8261c", "c98f2b", "3f5b78", "5f7a63", "d8c27a", "8a3a5a"]
    # sol en medio y rayos: tallos de plomo y vidrios de color
    cx, cy = 0, .62
    n = 12
    borde = [(-.45, .05), (.45, .05), (.45, 1.3), (-.45, 1.3)]

    def corte(a):
        dx, dy = math.cos(a), math.sin(a)
        t = min((.45 / abs(dx)) if abs(dx) > 1e-6 else 9, ((1.3 - cy) / dy) if dy > 1e-6 else ((.05 - cy) / dy if dy < -1e-6 else 9))
        return (cx + dx * t, cy + dy * t)
    for i in range(n):
        a0, a1 = math.tau * i / n, math.tau * (i + 1) / n
        r = .17
        q = [(cx + r * math.cos(a0), cy + r * math.sin(a0)), corte(a0)]
        for (bx, by) in borde:
            ab = math.atan2(by - cy, bx - cx) % math.tau
            if a0 < ab < a1:
                q.append((bx, by))
        q += [corte(a1), (cx + r * math.cos(a1), cy + r * math.sin(a1))]
        extruir(p, q, -.006, .006, "vitral", varia(col[i % len(col)], .1), 0)
        tubo(p, [q[0] + (0,), q[1] + (0,)], .011, "metal", NEGRO, 4)
    disco(p, (cx, cy, 0), "z", .165, .016, "vitral", "e0b040", 16)
    tubo(p, [(cx + .17 * math.cos(math.tau * i / 16), cy + .17 * math.sin(math.tau * i / 16), 0) for i in range(17)], .012, "metal", NEGRO, 4, False)


def ventana_vitral():
    _vitral(pieza("ventana_vitral"), True)


def ventana_vitral_hueco():
    _vitral(pieza("ventana_vitral_hueco"), False)


# lo que se le pone a cualquier ventana (mismo hueco de 1 x 1,35)

def reja_sol():
    """Reja de sol naciente: la de todas las plantas bajas, soldada al marco."""
    p = pieza("reja_sol")
    t = "4c463e"
    for x in (-.5, .5):
        caja(p, (x, .675, .19), (.022, 1.36, .022), "oxido", t, .002, 1)
    for y in (0, 1.35):
        caja(p, (0, y, .19), (1.02, .022, .022), "oxido", t, .002, 1)
    for i in range(9):
        a = math.radians(4 + i * 82 / 8)
        dx, dy = math.cos(a), math.sin(a)
        k = min((1.0 - .0) / max(dx, 1e-6), 1.35 / max(dy, 1e-6))
        tubo(p, [(-.5 + .22 * dx, .22 * dy, .19), (-.5 + k * dx, k * dy, .19)], .008, "oxido", t, 5)
    for r in (.22, .62):
        tubo(p, [(-.5 + r * math.cos(math.radians(a)), r * math.sin(math.radians(a)), .19) for a in range(0, 91, 9)], .009, "oxido", t, 5)
    for (x, y) in ((-.5, .1), (.5, .1), (-.5, 1.25), (.5, 1.25)):
        tubo(p, [(x, y, .19), (x, y, .1)], .01, "oxido", t, 5)


def hoja_postigo():
    """Un postigo (medio hueco), con la bisagra en x = 0 y hacia +x."""
    p = pieza("hoja_postigo")
    for x in (.04, .46):
        caja(p, (x, .675, 0), (.075, 1.35, .035), "pintura", BLANCO, .004, 1)
    for y in (.05, .675, 1.3):
        caja(p, (.25, y, 0), (.36, .09, .035), "pintura", BLANCO, .004, 1)
    for (y0, y1) in ((.12, .61), (.74, 1.23)):
        for k in range(7):
            with mover(.25, y0 + (y1 - y0) * (k + .5) / 7, 0, rx=28):
                caja(p, (0, 0, 0), (.36, .06, .01), "pintura", varia(BLANCO, .06), .002, 1)
    with mover(.25, .98, .02):
        extruir(p, estrella(.07), 0, .012, "pintura", BLANCO, .002)


def diarios():
    """Hojas de diario pegadas por dentro del cristal."""
    p = pieza("diarios")
    for (x, y, w, h, a) in ((-.24, .32, .46, .56, 4), (.22, .3, .48, .54, -5), (-.2, .85, .5, .56, -3), (.25, .82, .44, .58, 6), (-.02, 1.14, .8, .34, 2), (.02, .58, .36, .5, 12)):
        with mover(x, y, -.05 - rng.uniform(0, .012), rz=a):
            extruir(p, [(-w / 2, -h / 2), (w / 2, -h / 2 + .02), (w / 2 - .02, h / 2), (-w / 2 + .02, h / 2 - .01)], -.002, .002, "liso", varia("cbbd98", .12), 0)
            for s in (-1, 1):
                caja(p, (0, h / 2 - .06, s * .003), (w * .8, .045, .001), "liso", "4a443c", 0)
                for c in range(3):
                    for k in range(int(h * 18)):
                        if rng.random() < .9:
                            caja(p, (-w * .28 + c * w * .28, h / 2 - .12 - k * .036, s * .003), (w * .22, .012, .001), "liso", "8a8068", 0)


def cortina():
    """Dos paños corridos a medias, con su barral."""
    p = pieza("cortina")
    tubo(p, [(-.62, 1.42, -.19), (.62, 1.42, -.19)], .013, "madera", MADERA2, 7)
    for s in (-1, 1):
        bola(p, (s * .64, 1.42, -.19), .026, "madera", MADERA2, 8, 6)
        n = 16
        a = p
        filas = []
        reves = []                                            # el revés lleva sus propios vértices (si no, Blender lo descarta)
        for j in range(5):
            y = 1.41 - j * .36
            fila = []
            for i in range(n + 1):
                w = .43 + .05 * math.sin(j * 1.3)
                x = s * (.6 - w * i / n)
                fila.append((x, y, -.19 + .028 * math.sin(i * 1.7) * (1 + j * .25)))
            filas.append([a.vert(v) for v in fila])
            reves.append([a.vert((x, y, z - .003)) for x, y, z in fila])
        for j in range(4):
            for i in range(n):
                q = [filas[j][i], filas[j][i + 1], filas[j + 1][i + 1], filas[j + 1][i]]
                t = lin("b9925a" if (i // 2) % 2 else "a9743f")
                p.cara(q, "liso", [(0, 0)] * 4, t)
                q = [reves[j][i], reves[j + 1][i], reves[j + 1][i + 1], reves[j][i + 1]]
                p.cara(q, "liso", [(0, 0)] * 4, t)


VENTANAS = [ventana_escaparate, ventana_escaparate_hueco, ventana_bloques, ventana_bloques_hueco, ventana_vitral, ventana_vitral_hueco]
if __name__ == "__main__":
    hacer([puerta_hierro, puerta_vidrio, puerta_dermatina_rota, puerta_hermetica, puerta_reja, puerta_blindada, candado, tablas_puerta,
           reja_sol, hoja_postigo, diarios, cortina] + VENTANAS, economia=set(VENTANAS[:4]))
