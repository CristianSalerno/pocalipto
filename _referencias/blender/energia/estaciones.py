# LAS TRES GASOLINERAS (22/12/2026). Uso: Blender -b --python estaciones.py -- <repo> [grande media chica]
# Frente a +Z, origen en el suelo al centro del predio. Nodos: gasolinera_X (fijo), marquesina (techo de los surtidores),
# techo_tienda (el juego lo esconde al entrar), vidrios. Marcadores vacíos y colisiones en caja (-colonly).
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import objetos as O
import taller_energia as T
from partes import *
from taller_energia import chapa_ondulada, pieza, tornillo


def celosia(pz, x0, x1, y0, y1, z, n, r=0.03):
    """Viga reticulada a lo largo de X."""
    for y in (y0, y1):
        caja(pz, ((x0 + x1) / 2, y, z), (x1 - x0, 0.07, 0.07), "oxido", None, 0, 4)
    for k in range(n):
        a, b = x0 + (x1 - x0) * k / n, x0 + (x1 - x0) * (k + 1) / n
        tubo(pz, [(a, y0 if k % 2 else y1, z), (b, y1 if k % 2 else y0, z)], r * 0.7, "oxido", None, 5, False)


def frontal(pz, x0, x1, y, alto, z, mats, paso=2.4, faltan=(), cuelgan=(), ry=0):
    """Franja de paneles del borde de un techo: banda ancha + banda fina, panel por panel (alguno falta o cuelga)."""
    n = max(1, round((x1 - x0) / paso))
    d = (x1 - x0) / n
    for k in range(n):
        if k in faltan:
            continue
        x = x0 + d * (k + 0.5)
        cu = k in cuelgan
        with mover(x - d / 2, y + alto / 2, z, rz=-24 if cu else U(-0.25, 0.25), rx=5 if cu else U(-0.6, 0.6)):
            caja(pz, (d / 2, -alto * 0.36, 0), (d - 0.012, alto * 0.72, 0.05), mats[0], None, 0.008, 0.8)
            caja(pz, (d / 2, -alto * 0.86, 0.004), (d - 0.012, alto * 0.27, 0.055), mats[1], None, 0.008, 0.8)


# =================================================================== GRANDE: LAST GASP
def grande():
    T.MARCA = "lg"
    p, vd = pieza("gasolinera_grande"), pieza("vidrios")
    mq, tt = pieza("marquesina", (0, 4.6, 5.0)), pieza("techo_tienda", (-1, 3.2, -8))
    # ---- playa
    losa(p, -13, 13, -12.3, 12.7, 3.2)
    for (x, z, r) in ((-6.2, 3.9, 0.9), (-3.0, 0.6, 0.7), (4.2, 4.6, 1.1), (6.6, 6.5, 0.6), (3.0, 10.0, 0.8), (-5, 9.9, 0.9), (0.3, 5.2, 0.7), (10.6, 0.5, 0.9), (11.0, -3, 0.5)):
        mancha(p, x, z, r)
    for k in range(5):
        raya(p, -11.9 + k * 2.6 if k < 3 else 6.4 + (k - 3) * 2.8, -2.0, -11.9 + k * 2.6 if k < 3 else 6.4 + (k - 3) * 2.8, 0.6)
    for z in (0.95, 3.45, 6.95, 9.45):
        for s in (-1, 1):
            raya(p, s * 4.6 - 2.6, z, s * 4.6 + 2.6, z, 0.09, "pintura_blanca")
    # ---- islas, surtidores y columnas
    n = 0
    for z in (2.2, 8.2):
        for x in (-4.6, 4.6):
            with mover(x, 0.03, z):
                isla(p)
                for s in (-1, 1):
                    arco(p, s * 2.32, 0.16, doblado=(-13 if (n == 3) else 0))
                    with mover(s * 1.25, 0.17, 0, ry=U(-1.5, 1.5), rz=(3.5 if n == 6 else 0)):
                        surtidor(p, "lg", caido=n in (0, 5), sin_pico=n in (2, 7))
                    n += 1
                # columna revestida
                caja(p, (0, 2.35, 0), (0.42, 4.5, 0.42), "pintura_crema", None, 0.03, 0.9)
                caja(p, (0, 0.75, 0), (0.46, 1.1, 0.46), "pintura_roja", None, 0.02, 0.6)
                caja(p, (0, 0.20, 0), (0.56, 0.10, 0.56), "oxido", None, 0.01)
                choque("columna_%d" % n, (0, 2.3, 0), (0.44, 4.6, 0.44))
                if x > 0:
                    with mover(0, 1.65, 0.212):
                        cartel(p, (0, 0, 0.003), 0.36, 0.45, "cartel_perdido" if z < 5 else "cartel_oferta")
                # balde y secavidrios
                with mover(0.42, 0.17, 0.05):
                    rev(p, (0, 0, 0), "y", [(0, 0.01), (0.10, 0), (0.13, 0.27), (0.12, 0.27), (0.10, 0.18), (0, 0.18)], "plastico", "3a62a0", 12)
                    tubo(p, [(0.02, 0.1, 0), (0.10, 0.62, 0.03)], 0.010, "madera", None, 5)
                    caja(p, (0.105, 0.64, 0.03), (0.03, 0.05, 0.22), "goma", None, 0)
    for z in (3.15, 9.15):
        for x in (-5.85, -3.35, 3.35, 5.85):
            marcador("surtidor", (x, 0.03, z))
    # ---- marquesina
    x0, x1, z0, z1, y0 = -9.5, 9.5, -1.2, 11.2, 4.62
    for i in range(10):                    # cielorraso de chapas
        for j in range(6):
            if (i, j) in ((2, 2), (3, 2), (7, 4), (8, 0), (5, 5)):
                continue
            cx, cz = x0 + 1.9 * (i + 0.5), z0 + (z1 - z0) / 6 * (j + 0.5)
            cu = (i, j) in ((4, 2), (7, 3))
            with mover(cx - 0.95, y0 + 0.03, cz, rz=-21 if cu else 0):
                k = U(0.8, 1.0)
                caja(mq, (0.95, 0, 0), (1.88, 0.03, (z1 - z0) / 6 - 0.02), "pintura_blanca", (k, k, k * 0.96), 0.005, 2.1)
    for z in (2.2, 8.2):
        celosia(mq, x0 + 0.1, x1 - 0.1, y0 + 0.12, y0 + 0.75, z, 18)
    for x in (-7.6, -4.6, 0, 4.6, 7.6):
        caja(mq, (x, y0 + 0.45, (z0 + z1) / 2), (0.10, 0.18, z1 - z0 - 0.2), "oxido", None, 0, 4)
    m = ("pintura_roja", "pintura_crema")
    with mover(0, 0, z1):
        frontal(mq, x0, x1, y0 - 0.03, 1.0, 0, m, faltan=(1,), cuelgan=(6,))
    with mover(0, 0, z0, ry=180):
        frontal(mq, x0, x1, y0 - 0.03, 1.0, 0, m, faltan=(5,))
    for (x, a) in ((x1, 90), (x0, -90)):
        with mover(x, 0, (z0 + z1) / 2, ry=a):
            frontal(mq, -(z1 - z0) / 2, (z1 - z0) / 2, y0 - 0.03, 1.0, 0, m, faltan=(3,) if a < 0 else ())
    # letreros iluminados sobre el frente y los costados
    for (x, z, a, rz) in ((0.6, z1, 0, -2.2), (x1, 5.0, 90, 0), (x0, 5.0, -90, 1.2)):
        with mover(x, y0 + 0.52, z, ry=a, rz=rz):
            caja(mq, (0, 0, 0.09), (5.3, 0.94, 0.16), "metal", "77736b", 0.02, 2)
            cartel(mq, (0, 0, 0.172), 5.2, 0.86, "lg_techo", None, 1)
    for i in range(4):                     # chapa de arriba, por tramos, con uno corrido
        with mover(x0 + 4.75 * (i + 0.5), y0 + 0.90 + (0.03 if i == 2 else 0), 5.0, ry=1.6 if i == 2 else 0):
            chapa_ondulada(mq, 4.72, 12.2, "galvanizado", (U(0.8, 1), U(0.78, 0.95), U(0.75, 0.9)), 0.42, 0.045, 0, 4, False)
    for k in range(9):
        with mover(U(-8, 8), y0 + 0.935, U(0, 10), ry=U(0, 180)):
            caja(mq, (0, 0, 0), (U(0.5, 1.3), 0.02, U(0.4, 0.9)), rng.choice(["oxido", "galvanizado", "oxido"]), None, 0.004)
    neumatico(mq, -6.5, y0 + 0.93, 8.6, 0.36)
    for z in (2.2, 8.2):
        for x in (-7.2, -2.0, 2.0, 7.2):
            roto = (x, z) == (2.0, 8.2)
            with mover(x, y0 + 0.01, z, rz=-28 if roto else 0):
                caja(mq, (0, -0.05, 0), (0.55, 0.12, 0.55), "metal", "8a867e", 0.015)
                caja(mq, (0, -0.115, 0), (0.44, 0.012, 0.44), "lampara", None, 0.004)
            marcador("luz", (x, y0 - 0.2, z))
    tubo(mq, curva((-4.9, y0 + 0.3, 5.4), (-4.9, 3.2, 5.4), (-4.4, 3.6, 5.5), (-4.5, 3.0, 5.6), 8), 0.012, "goma", None, 5)

    # ---- tienda: x -8..6, z -11.5..-4.5
    X0, X1, Z0, Z1, H = -8.0, 6.0, -11.5, -4.5, 3.2
    caja(p, ((X0 + X1) / 2, 0.03, (Z0 + Z1) / 2), (X1 - X0, 0.10, Z1 - Z0), "azulejo", "c8c2b0", 0.004, 1.2)
    caja(p, (0.8, 0.02, -4.1), (2.4, 0.09, 0.9), "hormigon", "b8b2a6", 0.02, 1)
    ext, inn = ("pared", "e8dcc0"), ("pared", "c4ccb4")
    zoc = ("pintura_roja", 0.55)
    with mover(0, 0, Z1 - 0.1):
        muro(p, X0, X1, H + 0.95, [(-7.4, -0.6, 0.62, 2.75), (0.0, 1.6, 0.0, 2.45), (2.2, 5.4, 0.62, 2.75)], ext, inn, nombre="muro", zocalo=zoc)
        vidriera(p, vd, -7.4, -0.6, 0.62, 2.75, "srtsn", 0)
        vidriera(p, vd, 2.2, 5.4, 0.62, 2.75, "str", 0)
        for x in (0.03, 1.57):
            caja(p, (x, 1.25, 0), (0.06, 2.4, 0.14), "metal", "b9b5ab", 0.006, 3)
        caja(p, (0.8, 2.42, 0), (1.6, 0.06, 0.14), "metal", "b9b5ab", 0.006, 3)
        with mover(0.07, 0.09, -0.02, ry=78):
            hoja_vidrio(p, vd, 0.73, 2.28, "r")
        with mover(1.1, 0.13, -1.9, ry=205, rx=-89):
            hoja_vidrio(p, vd, 0.73, 2.28, "r")
        # cartel del frente
        for k in range(8):
            caja(p, (-6.6 + 1.6 * k, 3.62, 0.17), (0.06, 0.8, 0.14), "oxido", None, 0)
        with mover(-0.7, 3.62, 0.27, rz=-0.9):
            caja(p, (0, 0, 0), (9.3, 1.08, 0.10), "metal", "77736b", 0.02, 1.2)
            cartel(p, (0, 0, 0.053), 9.15, 1.0, "lg_tienda", None, 1)
        for x in (-4.4, -0.7, 3.0):
            reflector(p, (x, 4.22, 0.10))
        with mover(-6.9, 3.62, 0.115):
            cartel(p, (0, 0, 0.0), 1.7, 0.5, "lg_lema")
        with mover(5.0, 3.5, 0.13, rz=-11):
            caja(p, (0, 0, 0), (1.15, 0.58, 0.02), "metal", None, 0.003)
            cartel(p, (0, 0, 0.012), 1.12, 0.55, "cerrado")
        # afiches pegados en el vidrio
        for (x, y, w, h, c) in ((-6.7, 1.9, 0.42, 0.52, "cartel_oferta"), (-3.2, 1.4, 0.34, 0.42, "cartel_perdido"), (2.7, 1.9, 0.42, 0.52, "cartel_oferta"), (1.85, 1.6, 0.30, 0.38, "cartel_perdido"), (-0.3, 1.7, 0.36, 0.18, "no_fumar")):
            with mover(x, y, 0.108 if x in (1.85, -0.3) else 0.012, rz=U(-6, 6)):
                cartel(p, (0, 0, 0), w, h, c)
    with mover(0, 0, Z0 + 0.1, ry=180):
        muro(p, -X1, -X0, H + 0.6, [(1.0, 2.0, 0.0, 2.15)], ext, inn, nombre="muro", zocalo=zoc)
        with mover(1.0, 0.03, 0.02):
            puerta_chapa(p, 1.0, 2.1, "pintura_roja", "b0b0b0")
        choque("puerta_trasera", (1.5, 1.1, 0), (1.0, 2.2, 0.15))
        cartel(p, (1.5, 1.5, 0.075), 0.7, 0.35, "cerrado")
    with mover(X0 + 0.1, 0, (Z0 + Z1) / 2, ry=-90):
        muro(p, -3.3, 3.3, H + 0.6, [(0.6, 2.4, 1.5, 2.6)], ext, inn, nombre="muro", zocalo=zoc)
        vidriera(p, vd, 0.6, 2.4, 1.5, 2.6, "tr", 0)
        caja(p, (-1.6, 1.3, 0.2), (0.7, 1.0, 0.22), "metal", "a8a69c", 0.015, 0.6)
        cartel(p, (-1.6, 1.5, 0.312), 0.3, 0.3, "corriente")
        tubo(p, [(-1.6, 1.8, 0.2), (-1.6, 3.6, 0.2)], 0.03, "galvanizado", None, 6)
    with mover(X1 - 0.1, 0, (Z0 + Z1) / 2, ry=90):
        muro(p, -3.3, 3.3, H + 0.6, [], ext, inn, nombre="muro")
    canaleta(p, -8.08, 0.05, 3.6, -11.3)
    canaleta(p, -8.08, 0.05, 3.6, -4.9)
    # techo de la tienda
    caja(tt, (-1, H + 0.06, -8.05), (13.58, 0.10, 6.72), "pintura_blanca", "c8c6ba", 0, 1.2)
    caja(tt, (-1, H + 0.22, -8.05), (13.58, 0.20, 6.72), "hormigon", "8a8378", 0, 1.6)
    for (x, z, w, d) in ((-1, -4.60, 14.2, 0.42), (-1, -11.4, 14.2, 0.34), (-7.9, -8, 0.34, 6.6), (5.9, -8, 0.34, 6.6)):
        caja(tt, (x, H + (0.99 if z == -4.60 else 0.64), z), (w, 0.08, d), "galvanizado", None, 0.012, 1.6)
    for x in range(8):
        caja(tt, (-6.8 + 1.7 * x, H + 0.03, -8.05), (0.035, 0.05, 6.7), "metal", "a8a69c", 0, 4)
    for z in range(3):
        caja(tt, (-1, H + 0.03, -9.9 + 1.7 * z), (13.5, 0.05, 0.035), "metal", "a8a69c", 0, 4)
    aire(tt, -4.6, H + 0.32, -9.4, 0)
    aire(tt, -2.2, H + 0.32, -9.2, 7)
    for (x, z) in ((2.2, -10), (3.4, -7.4)):
        rev(tt, (x, H + 0.3, z), "y", [(0.13, 0), (0.13, 0.55), (0.26, 0.62), (0.22, 0.74), (0, 0.84)], "galvanizado", None, 14)
    mancha(tt, -0.4, -7.2, 1.2, H + 0.324)
    mancha(tt, 3.8, -9.6, 0.9, H + 0.324)
    yuyos(tt, [(-7.4, -5.2), (5.3, -10.9), (0.5, -5.1), (-6.8, -10.8)], 0.3, H + 0.3)
    tubo(tt, codo([(-4.0, H + 0.45, -9.0), (-3.2, H + 0.36, -7.6), (3.4, H + 0.36, -7.9)], 0.2, 3), 0.04, "oxido", None, 6)
    for (i, (x, z)) in enumerate(((-5.6, -6.4), (-5.6, -9.4), (-1.4, -6.4), (-1.4, -9.4), (3.4, -6.4), (3.4, -9.4))):
        fluorescente(tt, x, H - 0.0, z, 1.4, 0, 17 if i == 3 else 0)
    # interior
    piso = 0.08
    with mover(-4.4, piso, -11.28):
        heladera(p, vd, 4, 0.45, 2)
    with mover(-1.35, piso, -11.28):
        heladera(p, vd, 3, 0.3)
    for (x, giro, lleno) in ((-5.9, 90, 0.55), (-3.7, 90, 0.5)):
        with mover(x, piso, -7.6, ry=giro):
            gondola(p, 3.1, 1.5, True, lleno)
    with mover(-1.35, piso + 0.36, -7.9, ry=90):             # la que se cayó
        with mover(0, 0, 0.1, rx=68):
            with mover(0, -0.75, 0):
                gondola(p, 3.1, 1.5, True, 0.16, choca=False)
        choque("gondola_caida", (0, 0.05, 0.1), (3.1, 0.85, 1.35))
    with mover(-7.76, piso, -8.6, ry=90):
        gondola(p, 3.6, 1.9, False, 0.45, 5)
    # zona de caja
    with mover(3.55, piso, -8.1, ry=-90):
        mostrador(p, 3.2)
        with mover(0.75, 1.02, -0.02, ry=4):
            caja_registradora(p)
        for k in range(3):
            producto(p, -0.95 + 0.15 * k, 1.02, 0.12, 0.13, 0.17, 0.09, (5, 0, 6)[k], U(-15, 15), k == 2)
        caja(p, (-0.45, 1.05, 0.1), (0.36, 0.06, 0.28), "plastico", "b02a1c", 0.006)
        papeles(p, [(0.15, 0.08), (0.28, -0.1)], 1.022)
    with mover(5.76, piso, -8.1, ry=-90):
        gondola(p, 3.0, 2.1, False, 0.5, 5)
    with mover(5.79, 2.62, -8.1, ry=-90):
        caja(p, (0, 0, 0.015), (1.3, 0.9, 0.03), "madera", None, 0.006)
        cartel(p, (0, 0, 0.033), 1.24, 0.84, "tablero_menu")
    with mover(4.4, piso, -11.1):                           # café y calendario
        caja(p, (0, 0.45, 0), (1.9, 0.9, 0.6), "pintura_crema", None, 0.01, 0.8)
        caja(p, (0, 0.92, 0.02), (2.0, 0.05, 0.68), "madera", None, 0.008)
        choque("mesada", (0, 0.47, 0), (2, 0.94, 0.66))
        caja(p, (-0.4, 1.17, -0.05), (0.34, 0.45, 0.36), "plastico", "3b3a38", 0.02)
        rev(p, (-0.4, 0.97, 0.06), "y", [(0.06, 0), (0.085, 0.05), (0.07, 0.15), (0, 0.15)], "vidrio", None, 10)
        for k in range(4):
            rev(p, (0.15 + 0.1 * k, 0.945, U(-0.1, 0.1)), "y", [(0.028, 0), (0.038, 0.1), (0.033, 0.1), (0, 0.02)], "plastico", "e0dcd0", 9)
        with mover(0.5, 1.65, -0.285):
            cartel(p, (0, 0, 0), 0.42, 0.42, "calendario")
    caja_carton(p, 1.7, piso, -10.9, 0.5, 0.36, 0.4, 12)
    caja_carton(p, 1.75, piso + 0.36, -10.9, 0.42, 0.3, 0.36, -9)
    caja_carton(p, 2.4, piso, -10.7, 0.42, 0.3, 0.36, 40, True)
    caja_carton(p, -7.3, piso, -5.3, 0.45, 0.32, 0.38, 25, True)
    papeles(p, [(0.4, -6.2), (1.4, -7.0), (-0.2, -9.6), (-4.8, -5.4), (2.4, -8.8), (-2.4, -5.6), (1.0, -9.2)], piso + 0.002)
    for k in range(9):
        i = rng.randrange(8)
        if k % 2:
            producto(p, U(-2.6, 0.6), piso, U(-9.8, -5.4), 0.15, 0.2, 0.08, i, U(0, 360), True)
        else:
            lata(p, U(-2.8, 1.2), piso, U(-9.8, -5.4), i, True)
    vidrios_rotos(vd, 1.0, -5.3, 0.8, 14, piso + 0.004)
    vidrios_rotos(vd, -5.2, -4.2, 0.6, 12)
    vidrios_rotos(vd, 4.8, -4.2, 0.5, 9)
    # ---- baños: x 6..10, z -9..-5
    caja(p, (8, 0.03, -7), (4, 0.10, 4), "azulejo", "a8a69a", 0.004, 1.2)
    blk = ("pared", "d8ccb0")
    with mover(0, 0, -5.1):
        muro(p, 6, 10, 3.0, [(6.6, 7.5, 0, 2.15), (8.5, 9.4, 0, 2.15)], blk, ("azulejo", "c8ccc0"), nombre="muro", zocalo=zoc)
        for (x, a, c) in ((6.6, 0, "hombres"), (8.5, 62, "mujeres")):
            with mover(x, 0.08, 0.0, ry=a):
                puerta_chapa(p, 0.9, 2.06, "pintura_crema", "b8c4c4")
                cartel(p, (0.45, 1.55, 0.032), 0.30, 0.30, c)
        choque("puerta_banos", (7.05, 1.1, 0), (0.9, 2.1, 0.12))
        with mover(8.0, 2.58, 0.13, rz=2.5):
            caja(p, (0, 0, 0), (1.3, 0.72, 0.03), "metal", None, 0.006)
            cartel(p, (0, 0, 0.017), 1.26, 0.68, "banos")
    with mover(9.9, 0, -7, ry=90):
        muro(p, -1.9, 1.9, 3.0, [(-0.5, 0.5, 2.0, 2.5)], blk, ("azulejo", "c8ccc0"), nombre="muro", zocalo=zoc)
        vidriera(p, vd, -0.5, 0.5, 2.0, 2.5, "rs", 0)
    with mover(0, 0, -8.9, ry=180):
        muro(p, -10, -6, 3.0, [], blk, ("azulejo", "c8ccc0"), nombre="muro", zocalo=zoc)
    caja(p, (8, 1.5, -7), (0.12, 2.9, 3.7), "azulejo", "c8ccc0", 0, 1.2)
    choque("muro_banos", (8, 1.5, -7), (0.12, 3, 3.7))
    for (x, s) in ((7.0, 0), (9.0, 1)):
        with mover(x, 0.08, -8.78):
            inodoro(p)
        with mover(x + 0.82, 0.08, -6.9, ry=-90):
            lavabo(p)
    papeles(p, [(9.2, -7.4), (8.7, -6.2)], 0.082)
    caja(tt, (8, 3.06, -7), (4.0, 0.14, 4.0), "hormigon", "8a8378", 0.01, 1.4)
    caja(tt, (8, 3.10, -4.94), (4.16, 0.22, 0.10), "pintura_roja", None, 0.01, 1)
    caja(tt, (10.06, 3.10, -7), (0.10, 0.22, 4.2), "pintura_roja", None, 0.01, 1)
    rev(tt, (9, 3.1, -8), "y", [(0.09, 0), (0.09, 0.45), (0.18, 0.5), (0, 0.6)], "galvanizado", None, 12)
    yuyos(tt, [(6.8, -8.4), (9.5, -5.4)], 0.25, 3.12)
    fluorescente(tt, 9.0, 2.98, -6.6, 0.9)
    # ---- exterior
    with mover(-6.9, 0.03, -4.48):
        hielera(p)
    with mover(3.9, 0.03, -4.48):
        jaula_propano(p)
    with mover(5.35, 0.03, -4.45, ry=-3):
        maquina_cola(p)
    with mover(11.6, 0.03, -1.6, ry=-35):
        compresor(p)
    basurero(p, -0.9, -3.95)
    basurero(p, 1.9, 4.6, ry=130, tumbado=True)
    for x in (-5.4, -3.6, -1.8):
        bolardo(p, x, -3.3, doblado=9 if x == -3.6 else 0)
    for x in (2.4, 4.6):
        bolardo(p, x, -3.1)
    for (k, (x, z)) in enumerate(((10.9, -5.6), (10.9, -5.6), (10.95, -5.55), (11.5, -6.0))):
        neumatico(p, x + U(-0.03, 0.03), 0.03 + (0.2 * k if k < 3 else 0), z, ry=U(0, 90))
    neumatico(p, 10.32, 0.3, -6.6, rz=74)
    for (x, z) in ((-9.4, -10.2), (-10.2, -10.5)):
        with mover(x, 0.03, z, ry=U(0, 360)):
            O.barril(p, rng.choice(["pintura_turquesa", "oxido"]), "nafta", 2, 14)
            marcador("barril", (0, 0, 0))
        choque("barril_%d" % len(T.CHOQUES), (x, 0.45, z), (0.58, 0.9, 0.58))
    marcador("barril", (-9.6, 0.03, -9.2))
    marcador("barril", (10.9, 0.03, -8.2))
    marcador("barril", (7.4, 0.03, 0.4))
    marcador("barril", (-11.4, 0.03, 4.6))
    caja_carton(p, -10.6, 0.03, -8.9, ry=30, abierta=True)
    papeles(p, [(-2.2, -0.4), (1.2, 0.2), (7.8, 5.0), (-8.6, 6.8), (3.2, -2.4), (-0.6, 10.4)], 0.036)
    # ---- tótem de precios en (11, 11)
    with mover(11, 0, 11, ry=12):
        with mover(0, 0.03, 0, rx=-90):
            extruir(p, redondeo(3.4, 1.1, 0.3, 4), 0, 0.35, "hormigon", None, 0.03)
        for s in (-1, 1):
            caja(p, (s * 1.18, 4.1, 0), (0.26, 7.6, 0.26), "pintura_crema", None, 0.02, 0.9)
        caja(p, (0, 6.75, 0), (3.3, 2.25, 0.46), "pintura_roja", None, 0.04, 1)
        caja(p, (0, 4.05, 0), (2.1, 2.85, 0.36), "metal", "55524d", 0.03, 1)
        for a in (0, 180):
            with mover(ry=a):
                cartel(p, (0, 6.75, 0.236), 3.15, 2.1, "lg_totem", None, 1)
                cartel(p, (0, 4.05, 0.186), 1.96, 2.7, "lg_precios", None, 1)
                with mover(0, 2.25, 0.04, rz=-7 if a == 0 else 0):
                    caja(p, (0, 0, 0.02), (2.1, 0.55, 0.05), "metal", None, 0.008)
                    cartel(p, (0, 0, 0.048), 2.05, 0.50, "lg_cartel_chico")
        caja(p, (0, 7.93, 0), (3.5, 0.10, 0.6), "oxido", None, 0.02, 1)
        choque("totem", (0, 1.5, 0), (2.8, 3.0, 0.5))
        yuyos(p, [(-1.6, 0.5), (1.5, 0.6), (0.3, 0.75), (1.9, -0.3), (-1.9, -0.2)], 0.5)
    pts = [(-13 + 3.25 * i + U(-0.08, 0.08), U(-12, 12.5)) for i in range(9) for _ in range(3)] + [(U(-12.8, 12.8), -12.3 + 3.125 * j) for j in range(9) for _ in range(3)]
    yuyos(p, [q for q in pts if not (-8.3 < q[0] < 10.2 and -11.8 < q[1] < -4.2) and not any(abs(q[0] - sx) < 2.8 and abs(q[1] - sz) < 0.7 for sx in (-4.6, 4.6) for sz in (2.2, 8.2))])
    yuyos(p, [(-8.3, -6 - k) for k in range(5)] + [(-6 + 2 * k, -11.75) for k in range(7)] + [(10.2, -8.5), (10.2, -7)], 0.4)
    # ---- marcadores
    T.marca("puerta", (0.8, 0.08, -4.6))
    for q in ((-5.55, 0.98, -7.0), (-3.35, 0.98, -8.3), (-4.05, 0.62, -6.9), (3.5, 1.11, -7.6), (5.5, 0.92, -8.6), (-7.5, 0.95, -9.2), (3.7, 1.03, -11.0), (5.1, 1.03, -11.0),
              (0.6, 0.09, -9.9), (-4.8, 0.09, -6.0), (2.6, 0.09, -5.6), (7.1, 0.09, -7.0), (8.8, 0.09, -7.9), (1.2, 0.09, -10.4), (-8.9, 0.03, -10.9), (11.3, 0.03, -4.4)):
        marcador("objeto", q)


# =================================================================== MEDIA: DINO JUICE
def dino(pz):
    """Estatua de fibra de vidrio: cuellilargo contento, mira a +X. Unos 3,2 m de alto."""
    t = "pintura_turquesa"
    tubo(pz, curva((-2.7, 0.75, 0), (-1.4, 0.9, 0), (-1.0, 1.5, 0), (0, 1.42, 0), 7) + curva((0, 1.42, 0), (0.95, 1.35, 0), (0.75, 2.3, 0), (1.25, 2.95, 0), 7)[1:],
         [0.03, 0.10, 0.18, 0.30, 0.44, 0.57, 0.63, 0.62, 0.56, 0.44, 0.31, 0.23, 0.19, 0.17, 0.17], t, None, 14)
    tubo(pz, [(1.12, 2.93, 0), (1.22, 3.0, 0), (1.42, 2.98, 0), (1.62, 2.90, 0), (1.72, 2.86, 0)], [0.13, 0.21, 0.20, 0.15, 0.08], t, None, 12)
    for s in (-1, 1):
        for x in (-0.45, 0.42):
            tubo(pz, [(x, 1.25, s * 0.34), (x - 0.03, 0.65, s * 0.42), (x, 0.12, s * 0.42), (x + 0.02, 0, s * 0.42)], [0.27, 0.19, 0.18, 0.22], t, None, 10)
            for k in (-1, 0, 1):
                bola(pz, (x + 0.2, 0.07, s * 0.42 + k * 0.10), 0.055, "pintura_crema", None, 7, 4)
        bola(pz, (1.36, 3.10, s * 0.15), 0.075, "pintura_blanca", None, 10, 6)
        bola(pz, (1.41, 3.12, s * 0.20), 0.035, "goma", None, 7, 4)
    for k in range(7):
        q = [(-1.35, 1.16), (-0.95, 1.52), (-0.5, 1.90), (0.0, 2.02), (0.45, 1.98), (0.62, 2.22), (0.82, 2.60)][k]
        with mover(q[0], q[1], 0, rz=(38, 34, 16, 0, -8, 60, 62)[k]):
            extruir(pz, [(-0.13, -0.08), (0.13, -0.08), (0.02, 0.2)], -0.025, 0.025, "pintura_amarilla", None, 0.008)


def estrella(pz, r=0.55):
    """Estrella atómica de los años 50."""
    bola(pz, (0, 0, 0), r * 0.28, "pintura_amarilla", None, 12, 8)
    for i, d in enumerate([(1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)] + [(a, b, c) for a in (-.58, .58) for b in (-.58, .58) for c in (-.58, .58)]):
        L = r * (1.25 if i < 6 else 0.9)
        rev(pz, (0, 0, 0), d, [(r * 0.10, r * 0.2), (0, L)], "pintura_roja" if i % 2 else "pintura_crema", None, 6)
        if i >= 6:
            bola(pz, tuple(q * L for q in d), r * 0.07, "pintura_amarilla", None, 7, 4)


def media():
    T.MARCA = "dj"
    p, vd = pieza("gasolinera_media"), pieza("vidrios")
    mq, tt = pieza("marquesina", (0, 4.2, 3.4)), pieza("techo_tienda", (-0.5, 3.2, -4.75))
    losa(p, -9, 9, -8, 8, 3.0, tinte=(1.02, 0.98, 0.92))
    for (x, z, r) in ((-3.8, 5.3, 0.8), (2.4, 5.0, 0.9), (-2.2, 1.6, 0.6), (4.4, 1.5, 0.7), (6.6, -3.2, 0.9), (0.2, 6.9, 0.5)):
        mancha(p, x, z, r)
    for k in range(3):
        raya(p, 4.6 + k * 2.1, -6.6, 4.6 + k * 2.1, -3.2)
    for z in (2.1, 4.7):
        for s in (-1, 1):
            raya(p, s * 3.2 - 2.3, z, s * 3.2 + 2.3, z, 0.09)
    n = 0
    for x in (-3.2, 3.2):
        with mover(x, 0.03, 3.4):
            isla(p, 4.9, 1.15)
            for s in (-1, 1):
                arco(p, s * 2.12, 0.16, doblado=11 if n == 1 else 0)
                with mover(s * 1.22, 0.17, 0, ry=U(-2, 2), rz=-4 if n == 2 else 0):
                    surtidor(p, "dj", caido=n == 1, sin_pico=n == 3)
                n += 1
            # columnas en V
            for s in (-1, 1):
                tubo(p, [(s * 0.10, 0.15, 0), (s * 1.0, 4.42, s * 0.05)], 0.095, "pintura_crema", None, 10)
            rev(p, (0, 0.17, 0), "y", [(0.30, 0), (0.30, 0.04), (0.24, 0.10), (0.20, 0.34), (0, 0.36)], "pintura_turquesa", None, 14)
            choque("columna_%d" % n, (0, 2.2, 0), (0.55, 4.4, 0.35))
    for x in (-4.42, -1.98, 1.98, 4.42):
        marcador("surtidor", (x, 0.03, 4.35))
    # ---- marquesina "mariposa": dos alas que suben desde el valle
    for s in (-1, 1):
        ang = -13.5
        with mover(0, 4.30, 3.4, rx=ang * s):
            L = 3.5
            zc = s * L / 2
            with mover(0, 0.20, zc):
                chapa_ondulada(mq, 12.6, L, "galvanizado", "d8d0c0", 0.35, 0.03, 0, 2)
            with mover(0, 0.02, zc):
                for i in range(6):
                    if (i, s) in ((1, 1), (4, -1)):
                        continue
                    k = U(0.82, 1)
                    caja(mq, (-5.25 + 2.1 * i, 0, 0), (2.07, 0.03, L - 0.05), "pintura_crema", (k, k, k), 0.005, 1)
            for x in (-6.2, -4.2, -2.2, 0, 2.2, 4.2, 6.2):
                caja(mq, (x, 0.10, zc), (0.08, 0.14, L), "oxido", None, 0, 4)
            for x in (-6.33, 6.33):
                caja(mq, (x, 0.12, zc), (0.06, 0.34, L + 0.02), "pintura_turquesa", None, 0.01, 0.8)
            for i in range(6):
                if (i, s) == (4, 1):
                    continue
                with mover(-5.25 + 2.1 * i - 1.05, 0.29, s * (L + 0.02), rz=-19 if (i, s) == (3, 1) else 0):
                    caja(mq, (1.05, -0.17, 0), (2.09, 0.34, 0.06), "pintura_turquesa", None, 0.01, 0.8)
                    caja(mq, (1.05, -0.32, s * 0.02), (2.09, 0.08, 0.08), "pintura_amarilla", None, 0.01, 1)
    caja(mq, (0, 4.32, 3.4), (12.6, 0.22, 0.30), "oxido", None, 0.02, 1.4)
    for s in (-1, 1):
        for x in (-4.6, -1.8, 1.8, 4.6):
            roto = (x, s) == (1.8, 1)
            z = 3.4 + s * 1.75
            with mover(x, 4.64, z, rx=-13.5 * s, rz=26 if roto else 0):
                caja(mq, (0, -0.01, 0), (1.2, 0.07, 0.24), "metal", "a8a69c", 0.01)
                for q in (-0.055, 0.055):
                    tubo(mq, [(-0.55, -0.06, q), (0.55, -0.06, q)], 0.017, "lampara", None, 6)
            if s > 0 or abs(x) > 2:
                marcador("luz", (x, 4.45, z))
    with mover(-3.6, 5.62, 6.55, ry=0, rz=4):
        for x in (-1.0, 1.0):
            tubo(mq, [(x, -0.62, 0), (x, 0.4, 0)], 0.03, "oxido", None, 6)
        extruir(mq, redondeo(2.9, 1.0, 0.25, 5), -0.06, 0.06, "metal", None, 0.015)
        cartel(mq, (0, 0, 0.062), 2.6, 0.9 * 0.55 + 0.1, "dj_lema")
    # ---- tienda x -4.5..3.5, z -7.5..-2
    X0, X1, Z0, Z1, H = -4.5, 3.5, -7.5, -2.0, 3.0
    caja(p, (-0.5, 0.03, -4.75), (8, 0.10, 5.5), "azulejo", "c0c8bc", 0.004, 1.2)
    ext, inn, zoc = ("pared", "e4e0cc"), ("pared", "b8ccc4"), ("pintura_turquesa", 0.6)
    with mover(0, 0, Z1 - 0.1):
        muro(p, X0, X1, H, [(-4.1, -0.9, 0.6, 2.6), (-0.5, 0.8, 0, 2.4), (1.2, 3.1, 0.6, 2.6)], ext, inn, nombre="muro", zocalo=zoc)
        vidriera(p, vd, -4.1, -0.9, 0.6, 2.6, "srt", 0, "metal", "c0b8a4")
        vidriera(p, vd, 1.2, 3.1, 0.6, 2.6, "rs", 0, "metal", "c0b8a4")
        for x in (-0.47, 0.77):
            caja(p, (x, 1.22, 0), (0.06, 2.36, 0.24), "pintura_amarilla", None, 0.006, 3)
        caja(p, (0.15, 2.37, 0), (1.3, 0.06, 0.24), "pintura_amarilla", None, 0.006, 3)
        with mover(-0.43, 0.09, -0.04, ry=96):
            puerta_chapa(p, 1.14, 2.22, "pintura_turquesa")
        for (x, y, c, w, h) in ((-3.6, 1.8, "cartel_oferta", 0.44, 0.55), (2.7, 1.5, "cartel_perdido", 0.36, 0.45), (1.0, 1.7, "no_fumar", 0.34, 0.17), (-0.7, 1.5, "cartel_perdido", 0.28, 0.35)):
            with mover(x, y, 0.108 if x in (1.0, -0.7) else 0.015, rz=U(-7, 7)):
                cartel(p, (0, 0, 0), w, h, c)
        # paños altos hasta el techo inclinado
        vidriera(p, vd, X0, X1, H, H + 0.72, "srsnsr", 0, "metal", "c0b8a4")
    with mover(0, 0, Z0 + 0.1, ry=180):
        muro(p, -X1, -X0, H - 0.35, [(-2.6, -1.4, 1.5, 2.2)], ext, inn, nombre="muro", zocalo=zoc)
        vidriera(p, vd, -2.6, -1.4, 1.5, 2.2, "tr", 0)
        caja(p, (0.5, H - 0.275, 0), (7.6, 0.16, 0.14), "madera", "a08868", 0, 1.4)   # solera: tapa la rendija bajo el techo
    for (x, a) in ((X0 + 0.1, -90), (X1 - 0.1, 90)):
        with mover(x, 0, -4.75, ry=a):
            muro(p, -2.55, 2.55, H - 0.35, [], ext, inn, nombre="muro", zocalo=zoc)
        with mover(x, 0, 0, ry=-90):          # triángulo que sigue la pendiente
            extruir(p, [(-7.4, H - 0.36), (-2.1, H - 0.36), (-2.1, H + 0.68), (-7.4, H - 0.24)], -0.10, 0.10, "pared", "e4e0cc", 0.004)
    # techo inclinado, con alero grande adelante y aleta
    ang = math.degrees(math.atan2(0.95, 5.5))
    with mover(-0.5, H + 0.28, -4.75, rx=-ang):
        L = 7.4
        with mover(0, 0, 0.55):
            caja(tt, (0, 0.02, 0), (8.9, 0.05, L), "madera", "c8b89a", 0, 1.4)
            for k in range(9):
                caja(tt, (-4.2 + 1.05 * k, -0.06, 0), (0.07, 0.13, L - 0.1), "madera", "a08868", 0, 4)
            for i in range(3):
                with mover(-2.97 + 2.97 * i, 0.10 + 0.02 * (i == 1), 0, ry=1.2 if i == 1 else 0):
                    chapa_ondulada(tt, 2.99, L + 0.1, "galvanizado", (U(0.8, 0.95), U(0.72, 0.88), U(0.66, 0.8)), 0.30, 0.03, 0, 2, False)
            caja(tt, (0, 0.04, L / 2 + 0.02), (9.0, 0.30, 0.06), "pintura_turquesa", None, 0.012, 0.9)
            caja(tt, (0, -0.10, L / 2 + 0.04), (9.0, 0.07, 0.07), "pintura_amarilla", None, 0.01, 1.2)
            for s in (-1, 1):
                caja(tt, (s * 4.49, 0.04, 0), (0.06, 0.30, L), "pintura_turquesa", None, 0.012, 0.9)
            neumatico(tt, 2.6, 0.14, -1.4, 0.34)
            for (x, z) in ((-3, 1.2), (0.6, -2.2)):
                with mover(x, 0.145, z, ry=U(0, 90)):
                    caja(tt, (0, 0, 0), (1.1, 0.015, 0.8), "oxido", None, 0.004)
    with mover(-2.6, 0, 0):
        rev(tt, (0, 3.0, -6.2), "y", [(0.12, 0), (0.12, 0.75), (0.24, 0.80), (0.20, 0.92), (0, 1.0)], "galvanizado", None, 14)
    # cartel de la tienda sobre el alero
    with mover(-0.5, 4.62, -0.42, rz=1.6):
        for x in (-2.4, 0, 2.4):
            tubo(tt, [(x, -0.72, 0), (x, 0.2, 0)], 0.035, "oxido", None, 6)
            tubo(tt, [(x, 0.1, -0.05), (x, -0.62, -0.75)], 0.022, "oxido", None, 5)
        caja(tt, (0, 0, 0.02), (5.9, 0.95, 0.12), "metal", "77736b", 0.025, 1.2)
        cartel(tt, (0, 0, 0.083), 5.8, 0.87, "dj_tienda", None, 1)
    for (i, (x, z)) in enumerate(((-2.8, -3.4), (-2.8, -5.9), (1.6, -3.4), (1.6, -5.9))):
        y = H + 0.18 + (z + 4.75) * math.tan(math.radians(ang)) - 0.06
        with mover(0, 0, 0):
            fluorescente(tt, x, y, z, 1.3, 0, 14 if i == 1 else 0)
    # interior
    piso = 0.08
    with mover(-2.9, piso, -7.28):
        heladera(p, vd, 3, 0.4, 1)
    for (x, l) in ((-2.7, 0.55),):
        with mover(x, piso, -4.6, ry=0):
            gondola(p, 2.4, 1.45, True, l)
    with mover(-0.35, piso, -7.26):
        gondola(p, 1.9, 1.9, False, 0.4, 5)
    with mover(1.9, piso, -4.7, ry=-90):
        mostrador(p, 2.4, 0.66, 1.0, "pintura_turquesa")
        with mover(0.5, 1.0, 0, ry=-6):
            caja_registradora(p)
        for k in range(2):
            producto(p, -0.8 + 0.16 * k, 1.0, 0.1, 0.13, 0.17, 0.09, (5, 3)[k], U(-15, 15))
        papeles(p, [(-0.2, 0.05)], 1.002)
    with mover(3.28, piso, -5.0, ry=-90):
        gondola(p, 2.4, 2.0, False, 0.45, 5)
    with mover(-4.28, 1.75, -4.6, ry=90):
        cartel(p, (0, 0, 0), 1.1, 0.75, "tablero_menu")
    caja_carton(p, 1.3, piso, -7.0, ry=10)
    caja_carton(p, 1.35, piso + 0.32, -7.0, 0.38, 0.28, 0.32, -14, True)
    caja_carton(p, -3.9, piso, -2.6, ry=20)
    papeles(p, [(0.2, -3.2), (-0.7, -5.6), (0.9, -4.6), (-1.9, -3.0)], piso + 0.002)
    for k in range(6):
        i = rng.randrange(8)
        if k % 2:
            producto(p, U(-1.2, 1.0), piso, U(-6.4, -2.8), 0.15, 0.2, 0.08, i, U(0, 360), True)
        else:
            lata(p, U(-3.6, 1.0), piso, U(-3.6, -2.7), i, True)
    vidrios_rotos(vd, -2.4, -1.6, 0.6, 12)
    vidrios_rotos(vd, 1.7, -1.7, 0.4, 8)
    # ---- exterior
    with mover(-5.35, 0.03, -2.35, ry=-8):
        maquina_cola(p)
    with mover(7.9, 0.03, 1.0, ry=-60):
        compresor(p)
    basurero(p, 1.0, -1.45)
    basurero(p, -0.3, 4.9, ry=60, tumbado=True)
    for x in (-3.4, -1.9, 2.4):
        bolardo(p, x, -0.85, doblado=-8 if x == 2.4 else 0)
    for k in range(3):
        neumatico(p, 4.1 + U(-0.03, 0.03), 0.03 + 0.2 * k, -2.6)
    neumatico(p, 3.86, 0.33, -3.9, rz=76)
    for (x, z, m) in ((4.1, -6.6, "pintura_amarilla"), (4.6, -7.1, "oxido")):
        with mover(x, 0.03, z, ry=U(0, 360)):
            O.barril(p, m, "nafta", 2, 18)
            marcador("barril", (0, 0, 0))
        choque("barril_%d" % len(T.CHOQUES), (x, 0.45, z), (0.58, 0.9, 0.58))
    marcador("barril", (4.2, 0.03, -5.6))
    marcador("barril", (-7.6, 0.03, -3.0))
    papeles(p, [(-0.8, 0.4), (5.4, 4.8), (-6.4, 5.8), (1.4, 6.4)], 0.036)
    # dinosaurio sobre su pedestal
    with mover(-7.0, 0.03, -5.6, ry=-38):
        with mover(rx=-90):
            extruir(p, redondeo(3.2, 1.7, 0.4, 5), 0, 0.45, "hormigon", None, 0.04)
        for a in (0, 180):
            with mover(ry=a):
                cartel(p, (0, 0.23, 0.852), 1.5, 0.28, "dj_lema")
        with mover(0, 0.45, 0, rz=0):
            dino(p)
        choque("dino", (0, 1.1, 0), (3.2, 2.2, 1.7))
        yuyos(p, [(-1.5, 1.0), (0.4, 1.05), (1.7, 0.4), (-0.6, -1.0), (1.2, -1.0)], 0.5)
    # cartel alto en (7.2, 6.6)
    with mover(7.3, 0, 6.6, ry=14):
        with mover(0, 0.03, 0, rx=-90):
            extruir(p, redondeo(2.2, 1.0, 0.3, 4), 0, 0.30, "hormigon", None, 0.03)
        for (x, h) in ((-0.7, 6.9), (0.55, 5.4)):
            tubo(p, [(x, 0.2, 0), (x, h, 0)], 0.10, "pintura_crema", None, 10)
        with mover(0.1, 5.25, 0):
            extruir(p, redondeo(3.3, 1.85, 0.3, 5), -0.16, 0.16, "pintura_amarilla", None, 0.03)
        with mover(0.15, 3.4, 0, rz=-3):
            caja(p, (0, 0, 0), (2.05, 1.5, 0.22), "metal", "77736b", 0.02, 1)
        for a in (0, 180):
            with mover(ry=a):
                cartel(p, (0.1 if a == 0 else -0.1, 5.25, 0.163), 3.05, 1.65, "dj_logo", None, 1)
                with mover(0.15 if a == 0 else -0.15, 3.4, 0, rz=-3 if a == 0 else 3):
                    cartel(p, (0, 0, 0.113), 1.95, 1.38, "dj_precios", None, 1)
        with mover(-0.7, 7.25, 0, rz=12):
            estrella(p, 0.75)
        # flecha con lamparitas
        with mover(1.65, 3.95, 0, rz=9):
            extruir(p, [(-0.30, 0.65), (0.30, 0.65), (0.30, -0.25), (0.58, -0.25), (0, -0.95), (-0.58, -0.25), (-0.30, -0.25)], -0.09, 0.09, "pintura_roja", None, 0.02)
            for (x, y) in ((-0.22, 0.5), (0.22, 0.5), (-0.22, 0.2), (0.22, 0.2), (-0.22, -0.1), (0.22, -0.1), (-0.42, -0.34), (0.42, -0.34), (-0.21, -0.58), (0.21, -0.58), (0, -0.80)):
                for s in (-1, 1):
                    bola(p, (x, y, s * 0.095), 0.045, "lampara" if rng.random() < 0.75 else "goma", None, 7, 4)
        choque("totem", (-0.05, 1.5, 0), (1.7, 3.0, 0.4))
        yuyos(p, [(-1.1, 0.5), (1.0, 0.6), (0.2, 0.65), (1.3, -0.2)], 0.45)
    pts = [(-9 + 3 * i + U(-0.08, 0.08), U(-7.8, 7.8)) for i in range(7) for _ in range(3)] + [(U(-8.8, 8.8), -8 + 3.2 * j) for j in range(6) for _ in range(3)]
    yuyos(p, [q for q in pts if not (-4.8 < q[0] < 3.8 and -7.8 < q[1] < -1.7) and not (abs(abs(q[0]) - 3.2) < 2.6 and abs(q[1] - 3.4) < 0.7)])
    yuyos(p, [(-4.7, -3 - k) for k in range(4)] + [(-3 + 1.6 * k, -7.7) for k in range(4)], 0.4)
    T.marca("puerta", (0.15, 0.08, -2.1))
    for q in ((-3.2, 0.95, -4.42), (-2.2, 0.6, -4.78), (1.85, 1.09, -4.2), (3.05, 0.9, -5.2), (-0.3, 0.9, -7.05), (0.5, 0.09, -6.2), (-3.9, 0.09, -3.4), (2.7, 0.09, -2.7), (-5.4, 0.03, -4.0), (5.2, 0.03, -7.2)):
        marcador("objeto", q)


# =================================================================== CHICA: EARL'S
def silla(pz, tinte=None):
    """Silla de madera de porche, mira a +Z."""
    for s in (-1, 1):
        caja(pz, (s * 0.20, 0.22, 0.18), (0.04, 0.44, 0.04), "madera", tinte, 0.004)
        with mover(s * 0.20, 0, -0.20, rx=-7):
            caja(pz, (0, 0.50, 0), (0.04, 1.0, 0.035), "madera", tinte, 0.004)
        caja(pz, (s * 0.20, 0.20, 0), (0.025, 0.03, 0.36), "madera", tinte, 0)
    for k in range(4):
        caja(pz, (0, 0.45, -0.15 + 0.11 * k), (0.46, 0.022, 0.10), "madera", tinte, 0.004)
    with mover(0, 0, -0.20, rx=-7):
        for y in (0.62, 0.76, 0.90):
            caja(pz, (0, y, 0.022), (0.42, 0.09, 0.015), "madera", tinte, 0.004)


def mecedora(pz):
    with mover(0, 0.10, 0, rx=-6):
        silla(pz, "a89070")
        for s in (-1, 1):
            caja(pz, (s * 0.23, 0.66, 0.02), (0.06, 0.025, 0.44), "madera", "a89070", 0.004)
            caja(pz, (s * 0.23, 0.55, 0.2), (0.03, 0.22, 0.03), "madera", "a89070", 0.004)
    for s in (-1, 1):
        tubo(pz, [(s * 0.20, 0.16, -0.48), (s * 0.20, 0.06, -0.25), (s * 0.20, 0.03, 0), (s * 0.20, 0.06, 0.25), (s * 0.20, 0.15, 0.42)], 0.02, "madera", "a89070", 5)


def cajon(pz, x, y, z, w=0.5, h=0.32, d=0.36, ry=0, tinte="b89a70"):
    with mover(x, y, z, ry=ry):
        for s in (-1, 1):
            for k in range(3):
                caja(pz, (0, h * (k + 0.5) / 3, s * (d / 2 - 0.008)), (w, h / 3 - 0.012, 0.016), "madera", tinte, 0.002)
                caja(pz, (s * (w / 2 - 0.008), h * (k + 0.5) / 3, 0), (0.016, h / 3 - 0.012, d - 0.034), "madera", tinte, 0.002)
        caja(pz, (0, 0.012, 0), (w - 0.03, 0.02, d - 0.03), "madera", "6a5a48", 0)


def tablones(pz, x0, x1, y0, y1, z, huecos=(), ancho=0.17, adentro=False, tinte=None):
    """Pared de tablas verticales con la punta despareja, alguna corrida."""
    n = round((x1 - x0) / ancho)
    d = (x1 - x0) / n
    for k in range(n):
        x = x0 + d * (k + 0.5)
        tr = [(y0 + (0 if adentro else U(-0.02, 0.03)), y1)]
        for (a, b, c, e) in huecos:
            if a < x < b:
                tr = [(y0, c), (e, y1)] if c > y0 else [(e, y1)]
        t = U(0.62, 1.0)
        tt = tuple(q * t for q in (tinte or (1.0, 0.94, 0.86)))
        for (c, e) in tr:
            with mover(x, (c + e) / 2, z + U(-0.004, 0.004), rz=U(-0.4, 0.4) if e - c > 1 else 0):
                caja(pz, (0, 0, 0), (d - 0.006, e - c, 0.028), "madera", tt, 0.003, 1.4)


def chica():
    T.MARCA = "lg"
    p, vd, tt = pieza("gasolinera_chica"), pieza("vidrios"), pieza("techo_tienda", (-1.1, 3.0, -2.5))
    # suelo: ripio de cemento partido alrededor del surtidor
    losa(p, -1.6, 4.6, 1.1, 4.4, 1.6, tinte=(1.0, 0.92, 0.80), hundidas=0.6)
    mancha(p, 2.4, 3.4, 0.7)
    mancha(p, 0.0, 3.0, 0.5)
    # ---- casilla x -3.6..1.4, z -4.5..-0.5, piso de tablas a 0.18
    X0, X1, Z0, Z1, P, H = -3.6, 1.4, -4.5, -0.5, 0.16, 2.95
    caja(p, (-1.1, 0.05, -2.5), (4.9, 0.12, 3.9), "goma", None, 0)
    for k in range(24):                                   # piso de adentro
        t = U(0.6, 0.95)
        caja(p, (X0 + 0.104 + 0.2083 * k, P - 0.015, -2.5), (0.2, 0.03, 4.0), "madera", (t, t * 0.95, t * 0.9), 0.003, 1.4)
    for k in range(11):                                   # galería
        t = U(0.6, 1.0)
        with mover(-1.1, P - 0.018, Z1 + 0.1 + 0.182 * k, ry=U(-0.3, 0.3)):
            caja(p, (0, 0, 0), (5.3 + U(-0.06, 0.06), 0.032, 0.172), "madera", (t, t * 0.95, t * 0.88), 0.004, 1.4)
    for x in (-3.5, -1.9, -0.3, 1.3):
        caja(p, (x, 0.05, 0.5), (0.14, 0.12, 2.0), "madera", "6a5a48", 0.004, 2)
    caja(p, (-0.55, 0.05, 1.62), (1.5, 0.08, 0.32), "madera", "a08868", 0.006)
    choque("piso", (-1.1, P / 2, -1.5), (5.2, P, 6.0))
    hz = [(-3.1, -1.7, 1.0, 2.0), (-1.2, 0.05, P, 2.3), (0.45, 1.1, 1.1, 2.0)]
    tb, ti = (1.0, 0.95, 0.86), (0.80, 0.70, 0.56)
    with mover(0, 0, Z1):
        tablones(p, X0, X1, P, H + 0.05, 0.02, hz, tinte=tb)
        tablones(p, X0 + 0.05, X1 - 0.05, P, H, -0.05, hz, 0.3, True, ti)
        for (a, b, c, d) in ((X0, -3.1, P, H), (-1.7, -1.2, P, H), (0.05, 0.45, P, H), (1.1, X1, P, H), (-3.1, -1.7, P, 1.0), (0.45, 1.1, P, 1.1)):
            choque("muro_%d" % len(T.CHOQUES), ((a + b) / 2, (c + d) / 2, 0), (b - a, d - c, 0.12))
        for (a, b, c, d) in hz:                            # marcos blancos descascarados
            for x in (a, b):
                caja(p, (x, (c + d) / 2, 0.0), (0.09, d - c + 0.09, 0.15), "pintura_blanca", None, 0.006, 1)
            caja(p, ((a + b) / 2, d, 0.0), (b - a + 0.16, 0.10, 0.17), "pintura_blanca", None, 0.006, 1)
            if c > 0.5:
                caja(p, ((a + b) / 2, c, 0.03), (b - a + 0.16, 0.05, 0.24), "pintura_blanca", None, 0.006, 1)
        for (a, b, c, d, e) in ((-3.1, -1.7, 1.0, 2.0, "srrs"), (0.45, 1.1, 1.1, 2.0, "rs")):
            n = len(e) // 2
            for i in range(n + 1):
                caja(p, (a + (b - a) * i / n, (c + d) / 2, 0), (0.035, d - c, 0.04), "pintura_blanca", None, 0, 2)
            caja(p, ((a + b) / 2, (c + d) / 2, 0), (b - a, 0.035, 0.04), "pintura_blanca", None, 0, 2)
            for i in range(n):
                for j in (0, 1):
                    panel_vidrio(vd, a + (b - a) * i / n + 0.02, a + (b - a) * (i + 1) / n - 0.02, c + (d - c) * j / 2 + 0.02, c + (d - c) * (j + 1) / 2 - 0.02, 0, e[i * 2 + j if i * 2 + j < len(e) else 0] == "r")
        tabla(p, -3.25, 1.75, -1.55, 1.35, 0.10, 0.18)
        # puerta mosquitero abierta y torcida
        with mover(-1.15, P + 0.02, 0.09, ry=-128, rz=-2.5):
            for x in (0.05, 1.05):
                caja(p, (x, 1.03, 0), (0.09, 2.06, 0.03), "madera", "90a898", 0.004, 1.2)
            for y in (0.09, 0.95, 2.01):
                caja(p, (0.55, y, 0), (0.92, 0.13, 0.028), "madera", "90a898", 0.004, 1.2)
            tabla(p, 0.10, 0.2, 1.0, 0.85, 0.0, 0.08, 0.02, "90a898")
            caja(p, (0.55, 0.52, -0.005), (0.92, 0.75, 0.004), "galvanizado", "6a665e", 0)
        # lista pintada junto a la puerta
    with mover(0, 0, Z0, ry=180):
        tablones(p, -X1, -X0, P, H - 0.45, 0.02, [(-0.6, 0.6, 1.2, 1.9)], tinte=tb)
        tablones(p, -X1 + 0.05, -X0 - 0.05, P, H - 0.45, -0.05, [(-0.6, 0.6, 1.2, 1.9)], 0.3, True, ti)
        for i in range(3):
            tabla(p, -0.8, 1.3 + 0.24 * i + U(-0.05, 0.05), 0.8, 1.3 + 0.24 * i + U(-0.05, 0.05), 0.06, 0.18)
        choque("muro_fondo", (1.1, 1.4, 0), (5, 2.6, 0.12))
    for (x, a) in ((X0, -90), (X1, 90)):
        with mover(x, 0, -2.5, ry=a):
            tablones(p, -2, 2, P, H - 0.42, 0.02, tinte=tb)
            tablones(p, -1.95, 1.95, P, H - 0.42, -0.05, [], 0.3, True, ti)
            caja(p, (0, 2.0, 0.045), (4.0, 0.09, 0.03), "madera", "a08868", 0.004, 1.2)
            choque("muro_%d" % len(T.CHOQUES), (0, 1.4, 0), (4, 2.6, 0.12))
        with mover(x, 0, 0, ry=-90):
            extruir(p, [(-4.5, H - 0.44), (-0.5, H - 0.44), (-0.5, H + 0.05), (-4.5, H - 0.40)], -0.02, 0.02, "madera", "a89878", 0.003)
    for (x, z) in ((X0, Z0), (X1, Z0), (X0, Z1), (X1, Z1)):
        h = H if z == Z1 else H - 0.42
        caja(p, (x, (h + 0.05) / 2, z), (0.14, h, 0.14), "madera", "c8bca4", 0.008, 1.2)
    # frente falso con el cartel grande
    with mover(-1.1, 3.55, Z1 + 0.03, rz=-1.4):
        for k in range(5):
            caja(p, (0, -0.52 + 0.26 * k, -0.03), (5.3 + U(-0.1, 0.1), 0.25, 0.03), "madera", (U(0.7, 1), U(0.7, 0.92), U(0.6, 0.8)), 0.004, 1.4)
        caja(p, (0, 0.02, 0.01), (3.75, 1.28, 0.03), "metal", "8a867e", 0.006, 1)
        cartel(p, (0, 0.02, 0.028), 3.65, 1.22, "earl", None, 0.8)
        for x in (-2.3, 2.3):
            caja(p, (x, -0.1, -0.09), (0.09, 1.5, 0.09), "madera", None, 0.004, 2)
        reflector(p, (-1.0, 0.70, 0.0))
        reflector(p, (1.0, 0.70, 0.0))
    # techo de la casilla
    ang = math.degrees(math.atan2(0.45, 4.0))
    with mover(-1.1, H - 0.13, -2.5, rx=-ang):
        for k in range(6):
            caja(tt, (0, 0.0, -2.0 + 0.8 * k), (5.3, 0.09, 0.05), "madera", "a08868", 0, 1.6)
        for i in range(5):
            if i == 3:
                with mover(-2.12 + 1.08 * i, 0.10, -0.75, ry=5):
                    chapa_ondulada(tt, 1.1, 3.0, "oxido", None, 0.16, 0.022, 0, 3)
                continue
            with mover(-2.2 + 1.08 * i, 0.075 + 0.012 * (i % 2), -0.1, ry=U(-1, 1)):
                chapa_ondulada(tt, 1.14, 4.5, "oxido" if i in (0, 4) else "galvanizado", (U(0.8, 1), U(0.72, 0.9), U(0.62, 0.8)), 0.16, 0.022, 0, 4)
        neumatico(tt, -1.3, 0.11, -0.9, 0.34)
        neumatico(tt, 1.5, 0.11, 0.6, 0.31)
        rev(tt, (0.55, 0.05, -1.4), "y", [(0.09, 0), (0.09, 0.7), (0.19, 0.76), (0.02, 0.9), (0, 0.9)], "oxido", None, 12)
    # galería: postes, viga y chapas propias (quedan siempre)
    for x in (-3.65, -1.95, 0.0, 1.45):
        with mover(x, P, 1.42, rz=2.2 if x == 1.45 else 0):
            caja(p, (0, 1.15, 0), (0.11, 2.3, 0.11), "madera", "c8bca4", 0.008, 1)
        choque("poste_%d" % len(T.CHOQUES), (x, 1.3, 1.42), (0.12, 2.4, 0.12))
    caja(p, (-1.1, 2.50, 1.42), (5.5, 0.13, 0.09), "madera", "a89878", 0.006, 1.2)
    with mover(-1.1, 2.70, 0.52, rx=9.5):
        for i in range(5):
            caido = i == 4
            with mover(-2.2 + 1.1 * i, 0.012 * (i % 2) + (-0.05 if caido else 0), 0.02, rz=-7 if caido else 0, ry=2 if caido else 0):
                chapa_ondulada(p, 1.16, 2.25, "oxido" if i in (1, 4) else "galvanizado", (U(0.8, 1), U(0.7, 0.88), U(0.6, 0.78)), 0.16, 0.022, 0.0, 3)
    # cosas de la galería
    with mover(-2.75, P, 0.45, ry=14):
        mecedora(p)
    with mover(-1.75, P, 0.30, ry=-20):
        silla(p, "a0b0a8")
    with mover(0.75, P, 0.35, ry=30):
        with mover(0, 0.22, 0, rz=88):
            silla(p)
    cajon(p, -2.25, P, 0.15, ry=8)
    cajon(p, -2.25, P + 0.32, 0.15, 0.46, 0.05, 0.34, -10)
    for k in range(3):
        rev(p, (-2.35 + 0.1 * k, P + 0.38, 0.12 + 0.04 * (k % 2)), "y", [(0.032, 0), (0.032, 0.14), (0.012, 0.19), (0.012, 0.23), (0, 0.23)], "vidrio" if k == 1 else "plastico", "5a3a18", 8)
    with mover(0.98, P, -0.02, ry=-4):                       # heladera de carnada
        caja(p, (0, 0.42, 0), (0.85, 0.76, 0.55), "pintura_blanca", None, 0.03, 0.5)
        caja(p, (0, 0.83, 0.005), (0.88, 0.07, 0.58), "pintura_blanca", "c8c4b8", 0.02)
        caja(p, (0, 0.78, 0.30), (0.10, 0.05, 0.03), "metal", None, 0.006)
        cartel(p, (0, 0.44, 0.278), 0.70, 0.24, "hielo")
        for x in (-0.36, 0.36):
            caja(p, (x, 0.03, 0), (0.05, 0.06, 0.45), "goma", None, 0)
        choque("carnada", (0, 0.45, 0), (0.88, 0.88, 0.58))
    with mover(1.47, 0, -1.9, ry=90):                        # carteles del costado
        with mover(0, 1.65, 0.05, rz=-4):
            caja(p, (0, 0, 0), (1.25, 1.10, 0.03), "madera", None, 0.006, 0.6)
            cartel(p, (0, 0, 0.018), 1.19, 1.04, "earl_lista", None, 0.6)
    # ---- interior
    with mover(-2.35, P, -3.0, ry=90):
        with mover(0, 0, 0):
            for k in range(4):
                caja(p, (0, 0.13 + 0.24 * k, 0.24), (1.9, 0.22, 0.03), "madera", (U(0.7, 1), U(0.6, 0.85), U(0.5, 0.7)), 0.004, 1)
            for x in (-0.93, 0.93):
                caja(p, (x, 0.48, 0), (0.05, 0.94, 0.5), "madera", "8a7a66", 0.004, 1)
            caja(p, (0, 0.97, 0), (2.05, 0.05, 0.62), "madera", "c8a880", 0.01, 1)
            choque("mostrador", (0, 0.5, 0), (2.0, 1.0, 0.55))
        with mover(0.45, 0.995, -0.02, ry=8):
            caja_registradora(p)
        lata(p, -0.3, 0.995, 0.1, 3)
        lata(p, -0.4, 0.995, 0.02, 2)
        papeles(p, [(-0.65, 0.05)], 0.997)
    for (k, y) in enumerate((0.75, 1.25, 1.75)):             # estantes de pared, detrás del mostrador
        with mover(-3.50, P + y - 0.1, -3.0, ry=90, rz=2.5 if k == 1 else 0):
            caja(p, (0, 0, 0.15), (2.1, 0.03, 0.28), "madera", "a08868", 0.004, 1)
            for x in (-0.8, 0.8):
                caja(p, (x, -0.09, 0.12), (0.03, 0.16, 0.2), "madera", "8a7a66", 0.002)
            fila(p, -1.0, 1.0, 0.017, 0.15, 0.28, 0.6, 0.26)
    with mover(0.2, P, -4.18):                                # estantería del fondo
        for x in (-0.95, 0.95):
            caja(p, (x, 0.85, 0), (0.05, 1.7, 0.34), "madera", "8a7a66", 0.004, 1)
        for k in range(4):
            caja(p, (0, 0.12 + 0.46 * k, 0), (1.86, 0.03, 0.34), "madera", "a08868", 0.004, 1)
            if k < 3:
                fila(p, -0.88, 0.88, 0.137 + 0.46 * k, 0.03, 0.3, 0.55, 0.28)
        choque("estante", (0, 0.85, 0), (2.0, 1.7, 0.36))
    cajon(p, 1.0, P, -3.2, ry=12)
    cajon(p, 1.0, P + 0.33, -3.2, ry=-8)
    caja_carton(p, 0.95, P, -1.3, ry=22, abierta=True)
    with mover(1.30, 1.75, -2.4, ry=-90):
        cartel(p, (0, 0, 0), 0.45, 0.45, "calendario")
        cartel(p, (-0.8, 0.0, 0), 0.36, 0.45, "cartel_perdido")
    papeles(p, [(-0.7, -1.5), (0.2, -2.6), (-1.4, -3.6)], P + 0.002)
    vidrios_rotos(vd, -2.4, -0.2, 0.4, 8, P + 0.004)
    for (x, z) in ((-0.9, -2.4),):                            # lámpara colgada
        tubo(tt, [(x, 2.75, z), (x + 0.02, 2.25, z)], 0.006, "goma", None, 4)
        rev(tt, (x + 0.02, 2.25, z), "y", [(0.03, 0.03), (0.06, 0.0), (0.19, -0.10), (0.18, -0.10), (0.05, -0.01)], "pintura_turquesa", None, 14)
        bola(tt, (x + 0.02, 2.18, z), 0.045, "lampara", None, 8, 5)
        marcador("luz", (x, 2.10, z))
    tubo(p, [(-1.1, 2.55, 0.6), (-1.1, 2.38, 0.6)], 0.006, "goma", None, 4)
    rev(p, (-1.1, 2.38, 0.6), "y", [(0.03, 0.03), (0.05, 0.0), (0.15, -0.08), (0.14, -0.08), (0.04, -0.01)], "pintura_blanca", None, 12)
    bola(p, (-1.1, 2.32, 0.6), 0.04, "lampara", None, 8, 5)
    marcador("luz", (-1.1, 2.26, 0.6))
    # ---- surtidor antiguo en su isla
    with mover(1.4, 0.03, 2.1):
        with mover(rx=-90):
            extruir(p, redondeo(2.4, 1.1, 0.4, 5), 0, 0.16, "hormigon", "c4b8a4", 0.03)
        choque("isla", (0, 0.08, 0), (2.4, 0.16, 1.1))
        with mover(0, 0.16, 0, rz=1.8):
            O.surtidor_antiguo(p)
        choque("surtidor", (0, 1.1, 0), (0.62, 2.2, 0.5))
        for s in (-1, 1):
            arco(p, s * 1.02, 0.15, 0.7, 0.6, 14 * (s > 0))
        rev(p, (-0.62, 0.16, 0.15), "y", [(0, 0.01), (0.10, 0), (0.13, 0.27), (0.12, 0.27), (0.10, 0.18), (0, 0.18)], "galvanizado", None, 12)
    marcador("surtidor", (1.4, 0.03, 3.1))
    # ---- tanque elevado a lo largo de Z, en x 4
    with mover(4.1, 0, -2.2):
        Y = 3.35
        for x in (-0.62, 0.62):
            for z in (-1.15, 1.15):
                with mover(x * 1.18, 0, z * 1.08, rz=3.2 * (1 if x > 0 else -1)):
                    caja(p, (0, 1.38, 0), (0.12, 2.8, 0.12), "oxido", None, 0.008, 1)
                caja(p, (x * 1.22, 0.05, z * 1.08), (0.36, 0.14, 0.36), "hormigon", None, 0.02)
        for z in (-1.15, 1.15):
            caja(p, (0, 2.72, z), (1.6, 0.14, 0.14), "oxido", None, 0.008, 1)
            for s in (-1, 1):
                tubo(p, [(s * 0.72, 0.35, z * 1.08), (-s * 0.64, 2.6, z * 1.03)], 0.022, "oxido", None, 5)
            with mover(0, Y, z):
                extruir(p, [(0.72, -0.60), (0.66, -0.22), (0.45, -0.50), (0.2, -0.64), (-0.2, -0.64), (-0.45, -0.50), (-0.66, -0.22), (-0.72, -0.60)], -0.05, 0.05, "oxido", None, 0.006)
        for s in (-1, 1):
            tubo(p, [(s * 0.74, 0.4, -1.2), (s * 0.66, 2.6, 1.2)], 0.022, "oxido", None, 5)
            caja(p, (s * 0.62, 2.72, 0), (0.12, 0.12, 2.6), "oxido", None, 0.006, 1)
        perf = [(0, -1.95), (0.35, -1.90), (0.60, -1.76), (0.70, -1.58), (0.70, -0.8), (0.715, -0.79), (0.715, -0.75), (0.70, -0.74), (0.70, 0.74), (0.715, 0.75), (0.715, 0.79), (0.70, 0.8), (0.70, 1.58), (0.60, 1.76), (0.35, 1.90), (0, 1.95)]
        rev(p, (0, Y + 0.07, 0), "z", perf, "pintura_crema", None, 28)
        disco(p, (0, Y + 0.80, 0.5), "y", 0.20, 0.08, "oxido", None, 16)
        tubo(p, codo([(0, Y + 0.78, -0.6), (0, Y + 1.1, -0.6), (0.22, Y + 1.1, -0.6), (0.22, Y + 0.95, -0.6)], 0.08, 3), 0.03, "oxido", None, 7)
        tubo(p, codo([(0, 2.70, 1.35), (0, 0.55, 1.42), (-0.35, 0.40, 1.42)], 0.12, 3), 0.035, "oxido", None, 8)
        rev(p, (0, 1.35, 1.39), "z", [(0.03, 0), (0.03, 0.10)], "metal", None, 6)
        rev(p, (0, 1.35, 1.50), "z", [(0.075, -0.008), (0.09, 0), (0.075, 0.008), (0.065, 0), (0.075, -0.008)], "pintura_roja", None, 14)
        tubo(p, [(-0.075, 1.35, 1.50), (0.075, 1.35, 1.50)], 0.006, "pintura_roja", None, 4)
        with mover(0, Y + 0.07, 1.965):
            O.cartel_red(p, (0, 0, 0.012), 0.42, "inflamable", 20)
            disco(p, (0, 0, -0.01), "z", 0.44, 0.03, "metal", None, 20)
        for x in (-0.16, 0.16):                                # escalera
            tubo(p, [(0.98 + 0.0, 0.0, x - 0.3), (0.80, 3.9, x - 0.3)], 0.016, "oxido", None, 5)
        for k in range(12):
            y = 0.3 + 0.3 * k
            tubo(p, [(0.98 - 0.18 * y / 3.9, y, -0.46), (0.98 - 0.18 * y / 3.9, y, -0.14)], 0.011, "oxido", None, 4)
        choque("tanque_patas", (0, 1.4, 0), (1.6, 2.8, 2.6))
    # ---- cartel de ruta en (-4.7, 3.6)
    with mover(-4.7, 0, 3.5, ry=22, rz=3.5):
        rev(p, (0, 0, 0), "y", [(0.32, -0.1), (0.28, 0.10), (0.08, 0.14)], "hormigon", None, 12)
        tubo(p, [(0, 0, 0), (0, 4.7, 0)], 0.06, "oxido", None, 10)
        tubo(p, codo([(0, 4.6, 0), (0, 4.78, 0), (1.25, 4.78, 0)], 0.1, 3), 0.035, "oxido", None, 8)
        for x in (0.35, 1.05):
            tubo(p, [(x, 4.76, 0), (x, 4.62, 0)], 0.010, "metal", None, 5)
        with mover(0.7, 3.96, 0, rz=-2):
            rev(p, (0, 0, 0), "z", [(0, -0.05), (0.66, -0.05), (0.69, -0.03), (0.69, 0.03), (0.66, 0.05), (0, 0.05)], "pintura_roja", None, 32)
            for a in (0, 180):
                with mover(ry=a):
                    O.cartel_red(p, (0, 0, 0.052), 0.63, "earl_circulo", 32)
        with mover(0.1, 2.35, 0.08, rz=-7):
            caja(p, (0, 0, 0), (1.05, 0.92, 0.03), "madera", None, 0.006, 0.5)
            cartel(p, (0, 0, 0.018), 1.0, 0.87, "earl_vacio", None, 0.5)
        choque("poste_cartel", (0, 1.5, 0), (0.25, 3, 0.25))
        yuyos(p, [(0.3, 0.2), (-0.25, 0.25), (0.1, -0.3)], 0.45, 0)
    # ---- barriles, gomas y yuyos
    for (x, z, m, tum) in ((2.05, -0.95, "oxido", 0), (2.25, -1.65, "pintura_roja", 0), (-4.3, -1.4, "pintura_turquesa", 0), (-4.55, -0.55, "oxido", 1)):
        with mover(x, 0.29 if tum else 0, z, ry=U(0, 360) if not tum else 15, rz=90 if tum else 0):
            with mover(0, -0.44 if tum else 0, 0):
                O.barril(p, m, "nafta", 2, 18)
        marcador("barril", (x, 0, z))
        choque("barril_%d" % len(T.CHOQUES), (x, 0.3 if tum else 0.45, z), (0.9, 0.58, 0.58) if tum else (0.58, 0.9, 0.58))
    marcador("barril", (2.6, 0, -3.4))
    for k in range(4):
        neumatico(p, -4.2 + U(-0.04, 0.04), 0.2 * k, -2.9 + U(-0.04, 0.04))
    neumatico(p, -3.98, 0.32, -3.75, rz=-74)
    neumatico(p, 4.9, 0.0, 3.4, 0.36)
    cajon(p, 2.9, 0, -0.35, ry=30)
    yuyos(p, [(X0 - 0.15, -0.8 - 0.6 * k) for k in range(6)] + [(X1 + 0.12, -2.4 - 0.5 * k) for k in range(4)] + [(-3 + 0.8 * k, -4.7) for k in range(6)]
          + [(-3.4 + 0.7 * k, 1.6 + U(0, 0.15)) for k in range(4)] + [(3.4 + U(-0.4, 1.5), U(-3.8, -0.6)) for _ in range(9)]
          + [(U(-1.7, 4.7), 1.05) for _ in range(4)] + [(-1.65, U(1.1, 4.4)) for _ in range(5)] + [(4.65, U(1.1, 4.4)) for _ in range(5)] + [(U(-1.6, 4.6), 4.45) for _ in range(6)]
          + [(U(-1.6, 4.6), 2.75) for _ in range(3)] + [(1.5, U(1.2, 4.4)) for _ in range(2)], 0.42, 0)
    papeles(p, [(0.4, 3.6), (3.2, 2.6)], 0.036)
    T.marca("puerta", (-0.58, P, -0.5))
    for q in ((-2.35, 1.16, -3.5), (-3.3, 1.35, -2.4), (0.0, 0.76, -4.15), (0.55, 1.22, -4.15), (-0.2, P + 0.005, -3.3), (0.5, P + 0.005, -1.0), (-1.2, P + 0.005, 0.9), (3.6, 0.0, -0.3)):
        marcador("objeto", q)


CLAVES = {"grande": (grande, 1.3, 0.45), "media": (media, 1.2, 0.45), "chica": (chica, 1.0, 0.5)}

if __name__ == "__main__":
    for clave in (sys.argv[sys.argv.index("--") + 2:] or list(CLAVES)):
        T.reiniciar(22)
        T.ECONOMIA[0] = True
        fn, alc, mug = CLAVES[clave]
        fn()
        T.armar("gasolinera_" + clave, alc, mug)
