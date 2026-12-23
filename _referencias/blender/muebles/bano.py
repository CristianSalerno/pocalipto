# BAÑO y LAVADERO: la bañera con patas, el inodoro con cadena y el lavarropas que también hace sopa.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from taller_muebles import *

empezar("bano")


def ovalo(a, b, n=22, e=2.6):
    out = []
    for k in range(n):
        t = 2 * math.pi * k / n
        c, s = math.cos(t), math.sin(t)
        out.append((a * math.copysign(abs(c) ** (2 / e), c), b * math.copysign(abs(s) ** (2 / e), s)))
    return out


def tina(p, capas, mat, tinte, n=22, e=2.6, dentro=None):
    """capas: (y, semiancho, semilargo, corrimiento en z)."""
    aros = []
    for (y, a, b, dz) in capas:
        aros.append([p.vert((x, y, z + dz)) for (x, z) in ovalo(a, b, n, e)])
    for i in range(len(aros) - 1):
        t = tinte if dentro is None or i < dentro else "dcd8cc"
        for k in range(n):
            q = (k + 1) % n
            f = [aros[i][q], aros[i][k], aros[i + 1][k], aros[i + 1][q]]
            p.cara(f, mat, [(k / n * 3, i / 6), ((k + 1) / n * 3, i / 6), ((k + 1) / n * 3, (i + 1) / 6), (k / n * 3, (i + 1) / 6)], T._t(t))
    p.cara(list(aros[-1])[::-1], mat, [(0, 0)] * n, T._t("d0ccc0"))
    p.cara(list(aros[0]), mat, [(0, 0)] * n, T._t(tinte))


@mueble("banera_patas")
def _():
    p = P()
    tina(p, [(0.14, .2, .55, 0), (0.2, .28, .68, 0), (0.42, .34, .76, 0), (0.58, .355, .79, 0), (0.585, .385, .82, 0), (0.605, .388, .823, 0), (0.61, .37, .80, 0), (0.58, .335, .765, 0), (0.4, .31, .72, 0), (0.22, .24, .62, 0), (0.19, .16, .5, 0)], "loza", "d8d2c2", 26, 2.8, 5)
    for sx in (-1, 1):
        for sz in (-0.5, 0.5):
            tubo(p, [(sx * 0.24, 0.24, sz), (sx * 0.31, 0.16, sz * 1.04), (sx * 0.27, 0.06, sz * 1.04), (sx * 0.31, 0.02, sz * 1.06)], [0.03, 0.028, 0.018, 0.026], "metal", "8a7a5a", 8)
    # mancha de óxido bajo la canilla y grifería a la cabecera
    with mover(0, 0, -0.80):
        tubo(p, [(-0.09, 0, -0.03), (-0.09, 0.74, -0.03)], 0.012, "metal", "b0a890", 8)
        tubo(p, [(0.09, 0, -0.03), (0.09, 0.74, -0.03)], 0.012, "metal", "b0a890", 8)
        tubo(p, [(-0.12, 0.74, -0.03), (0.12, 0.74, -0.03)], 0.017, "metal", "c9c7be", 9)
        tubo(p, codo([(0, 0.74, -0.03), (0, 0.76, 0.1), (0, 0.7, 0.12)], 0.03, 3), 0.014, "metal", "c9c7be", 8)
        for s, t in ((-1, ROJO), (1, "3f6a8a")):
            rev(p, (s * 0.12, 0.74, -0.03), "x", [(0.01, 0), (0.01, s * 0.03), (0.028, s * 0.034), (0.026, s * 0.046), (0, s * 0.048)] if s > 0 else [(0, -0.048), (0.026, -0.046), (0.028, -0.034), (0.01, -0.03), (0.01, 0)], "loza", t, 9)
    # flor de ducha colgada
        tubo(p, codo([(0.04, 0.75, -0.04), (0.2, 0.66, -0.04), (0.05, 0.95, -0.05), (0, 1.02, -0.02)], 0.06, 3), 0.007, "metal", "c9c7be", 6)
        rev(p, (0, 1.02, -0.02), "y", [(0.03, -0.02), (0.03, 0), (0.01, 0.015), (0, 0.016)], "metal", "c9c7be", 10)
    # tablita con jabón y patito de goma
    caja(p, (0, 0.618, 0.3), (0.8, 0.016, 0.13), "madera", ROBLE, 0.004)
    caja(p, (-0.15, 0.637, 0.3), (0.08, 0.026, 0.05), "loza", "9a6a3a", 0.008)
    bola(p, (0.12, 0.655, 0.3), 0.032, "goma", OCRE, 9, 6, 0.8); bola(p, (0.12, 0.69, 0.32), 0.02, "goma", OCRE, 8, 6)


def taza_wc(p, z=0.0):
    tina(p, [(0, .11, .16, z - .02), (0.05, .1, .15, z - .02), (0.2, .09, .13, z), (0.3, .15, .2, z + .03), (0.38, .185, .24, z + .04), (0.4, .19, .245, z + .04), (0.405, .175, .23, z + .04), (0.38, .135, .185, z + .045), (0.26, .08, .11, z + .03)], "loza", "e0dacb", 18, 2.3, 6)
    q = parte("ta1", (0, 0.42, z - 0.17))
    # asiento de madera y tapa
    n = 18
    a, b = ovalo(.195, .245, n, 2.3), ovalo(.12, .165, n, 2.3)
    for (y0, y1) in ((0.408, 0.428),):
        va = [[p.vert((x, y, zz + z + .04)) for (x, zz) in s] for (s, y) in ((a, y0), (a, y1), (b, y1), (b, y0))]
        for i in range(3):
            for k in range(n):
                m = (k + 1) % n
                p.cara([va[i][m], va[i][k], va[i + 1][k], va[i + 1][m]], "madera", [(0, 0), (.1, 0), (.1, .1), (0, .1)], T._t("8a5a34"))
    with mover(0, 0.43, z + .04, rx=-90):
        extruir(q, [(x, -zz) for (x, zz) in ovalo(.193, .243, n, 2.3)], 0, 0.016, "madera", "8a5a34", 0.004)


@mueble("inodoro_cadena")
def _():
    # el agua cae desde muy arriba, como las decisiones
    p = P()
    taza_wc(p, 0.05)
    tubo(p, codo([(0, 0.32, -0.12), (0, 0.32, -0.21), (0, 1.72, -0.21)], 0.05, 4), 0.022, "pintura", "a9a28c", 9)
    caja(p, (0, 1.88, -0.14), (0.42, 0.28, 0.2), "pintura", "c4bda8", 0.02)
    caja(p, (0, 2.03, -0.14), (0.45, 0.03, 0.23), "pintura", "c4bda8", 0.008)
    for s in (-1, 1):
        caja(p, (s * 0.14, 1.72, -0.2), (0.02, 0.05, 0.08), "metal", "6a5a48", 0)
    q = parte("cadena", (0.24, 1.95, -0.1))
    tubo(q, [(0.12, 1.98, -0.1), (0.24, 1.96, -0.1)], 0.006, "metal", "8d8a82", 6)
    for k in range(20):
        disco(q, (0.24, 1.93 - k * 0.04, -0.1), "x" if k % 2 else "z", 0.009, 0.005, "metal", "8d8a82", 6, 0)
    rev(q, (0.24, 1.06, -0.1), "y", [(0, 0), (0.02, 0.01), (0.014, 0.05), (0.018, 0.09), (0, 0.1)], "loza", "e6d9b8", 10)


@mueble("inodoro_mochila")
def _():
    p = P()
    taza_wc(p, 0.06)
    caja(p, (0, 0.62, -0.19), (0.38, 0.34, 0.17), "loza", "d8d2c2", 0.025)
    caja(p, (0, 0.8, -0.19), (0.4, 0.03, 0.19), "loza", "d8d2c2", 0.01)
    rev(p, (0, 0.815, -0.19), "y", [(0.02, 0), (0.02, 0.012), (0.012, 0.016), (0.012, 0.026), (0, 0.027)], "metal", "c9c7be", 10)
    caja(p, (0, 0.42, -0.17), (0.2, 0.09, 0.12), "loza", "d8d2c2", 0.02)


@mueble("lavabo_pie")
def _():
    p = P()
    tina(p, [(0.62, .1, .1, -.04), (0.7, .2, .16, -.02), (0.78, .27, .21, 0), (0.83, .285, .225, 0), (0.838, .27, .21, 0), (0.8, .22, .15, .02), (0.73, .12, .09, .02)], "loza", "e0dacb", 20, 3.2, 4)
    caja(p, (0, 0.82, -0.2), (0.55, 0.05, 0.1), "loza", "e0dacb", 0.012)
    rev(p, (0, 0, -0.06), "y", [(0.11, 0), (0.1, 0.03), (0.07, 0.15), (0.065, 0.5), (0.09, 0.66)], "loza", "e0dacb", 14)
    canilla(p, 0, 0.845, -0.2, 0.1, 0.14)


@mueble("lavabo_pared")
def _():
    # lavabo de chapa con tanquecito y espejo: donde no hay agua corriente
    p = P()
    caja(p, (0, 1.14, -0.19), (0.5, 1.3, 0.02), "pintura", "8fb0b5", 0.004)
    tina(p, [(0.62, .1, .1, -.02), (0.7, .2, .15, 0), (0.76, .24, .185, 0), (0.768, .225, .17, 0), (0.74, .18, .125, 0), (0.68, .1, .07, 0)], "pintura", "c4bda8", 18, 2.6, 3)
    rev(p, (0, 1.12, -0.08), "y", [(0, 0), (0.09, 0.0), (0.1, 0.03), (0.1, 0.17), (0.106, 0.18), (0.03, 0.2), (0, 0.22)], "pintura", "5f7a63", 14)
    tubo(p, [(0, 1.12, -0.08), (0, 1.06, -0.08)], 0.008, "metal", LATON, 6)
    caja(p, (0, 1.57, -0.175), (0.34, 0.34, 0.008), "metal", "dfe6e6", 0)
    caja(p, (0, 0.655, -0.02), (0.03, 0.09, 0.3), "metal", "8d8a82", 0)
    rev(p, (0.0, 0, 0), "y", [(0, 0), (0.12, 0), (0.15, 0.28), (0.158, 0.285), (0.15, 0.29), (0.12, 0.03), (0, 0.03)], "metal", "9a9a94", 14)


@mueble("lavarropas")
def _():
    # redondo, con rodillo de escurrir y una sola idea
    p = P()
    rev(p, (0, 0, 0), "y", [(0.24, 0.05), (0.26, 0.07), (0.265, 0.66), (0.275, 0.68), (0.275, 0.7), (0.25, 0.7), (0.245, 0.45), (0, 0.44)], "pintura", "d8d2c2", 24)
    for k in range(4):
        a = math.radians(45 + 90 * k)
        rueda(p, (0.2 * math.cos(a), 0.03, 0.2 * math.sin(a)), 0.03, 0.02, "x", "metal", "8d8a82", 8)
    q = parte("ta1", (0, 0.705, -0.26))
    disco(q, (0, 0.715, 0), "y", 0.27, 0.024, "pintura", "d8d2c2", 24)
    rev(q, (0, 0.727, 0), "y", [(0.02, 0), (0.02, 0.02), (0.035, 0.025), (0.03, 0.035), (0, 0.037)], "plastico", NEGRO, 10)
    rev(p, (0, 0.33, 0.262), "z", [(0.05, 0), (0.05, 0.012), (0.03, 0.02), (0.025, 0.045), (0, 0.046)], "plastico", NEGRO, 14)
    cartel_curvo(p, (0, 0.52, 0), 0.268, 0.08, "et_remolacha", -26, 26, 6)
    for s in (-1, 1):
        tubo(p, [(s * 0.17, 0.68, -0.2), (s * 0.17, 0.98, -0.23)], 0.012, "metal", "8d8a82", 7)
    for y in (0.88, 0.95):
        tubo(p, [(-0.17, y, -0.225), (0.17, y, -0.225)], 0.026, "goma", CREMA, 10)
    tubo(p, codo([(0.17, 0.95, -0.225), (0.25, 0.95, -0.225), (0.25, 0.85, -0.225), (0.31, 0.85, -0.225)], 0.01, 2), 0.008, "metal", "8d8a82", 6)
    b = parte("botin", (0, .5, 0))
    cojin(b, (0, 0.5, 0), (0.36, 0.12, 0.36), "8fb0b5", inflado=1)
    tubo(p, curva((0.2, 0.15, -0.16), (0.45, 0.1, -0.3), (0.3, 0.02, 0.1), (0.42, 0.02, 0.2), 8), 0.012, "goma", "5a5a56", 7)


@mueble("botiquin", False)
def _():
    p = P()
    hueco(0, 0, 0.11, 0.42, 0.52, 0.12, "d8d2c2", "pintura", 0.012, (0.18, 0.34))
    q = puerta(1, 0, 0, 0.11, 0.42, 0.52, "i", "d8d2c2", "pintura", marco=False, tir="bola", g=0.014)
    caja(q, (0, 0.27, 0.1255), (0.34, 0.4, 0.004), "metal", "dfe6e6", 0)
    b = parte("botin", (0, .2, .05))
    frasco(b, -0.13, 0.014, 0.05, 0.12, 0.03, "et_pastillas", "metal", "b07a3a")
    frasco(b, -0.05, 0.014, 0.05, 0.1, 0.028, "et_pastillas", "metal", "6f8a4a")
    caja(b, (0.09, 0.05, 0.05), (0.13, 0.07, 0.07), "loza", "e6d9b8", 0.004)
    caja(b, (0.09, 0.05, 0.0855), (0.05, 0.014, 0.002), "loza", ROJO, 0); caja(b, (0.09, 0.05, 0.0857), (0.014, 0.05, 0.002), "loza", ROJO, 0)
    botella(b, -0.1, 0.194, 0.05, 0.13, 0.026, "7a4a1c")
    lata(b, 0.0, 0.194, 0.05, 0.06, 0.034, None, "8fb0b5")
    frasco(b, 0.1, 0.194, 0.05, 0.1, 0.03, None, "metal", CREMA)
    for k in range(3):
        rev(b, (-0.11 + 0.1 * k, 0.354, 0.05), "y", [(0, 0), (0.03, 0), (0.03, 0.05), (0.01, 0.05), (0.01, 0.045), (0, .045)], "tela", "e0d8c4", 10)


@mueble("botiquin_rojo", False)
def _():
    # de pared, con la cruz: primeros auxilios (los segundos, en ventanilla 4)
    p = P()
    hueco(0, 0, 0.15, 0.36, 0.42, 0.16, "e0dacb", "pintura", 0.012, (0.2,))
    q = puerta(1, 0, 0, 0.15, 0.36, 0.42, "d", "e0dacb", "pintura", marco=False, tir="bola", g=0.014)
    caja(q, (0, 0.21, 0.166), (0.2, 0.06, 0.004), "loza", ROJO, 0); caja(q, (0, 0.21, 0.1662), (0.06, 0.2, 0.004), "loza", ROJO, 0)
    b = parte("botin", (0, .2, .05))
    for k in range(3):
        rev(b, (-0.1 + 0.1 * k, 0.014, 0.07), "y", [(0, 0), (0.035, 0), (0.035, 0.06), (0.01, 0.06), (0, .055)], "tela", "e0d8c4", 10)
    frasco(b, -0.08, 0.214, 0.07, 0.12, 0.03, "et_pastillas", "metal", "b07a3a"); botella(b, 0.05, 0.214, 0.07, 0.15, 0.028, "7a4a1c")


@mueble("espejo_bano", False)
def _():
    p = P()
    caja(p, (0, 0.3, 0.008), (0.45, 0.6, 0.012), "metal", "dfe6e6", 0.003)
    caja(p, (0, -0.02, 0.06), (0.48, 0.014, 0.12), "vidrio", None, 0)
    for s in (-1, 1):
        caja(p, (s * 0.2, -0.03, 0.03), (0.016, 0.03, 0.06), "metal", "c9c7be", 0)
    taza(p, -0.12, -0.012, 0.06, 0.03, 0.09, "8fb0b5", False)
    for (k, c) in ((0, ROJO), (1, "3f6a8a"), (2, OCRE)):
        tubo(p, [(-0.12, 0.0, 0.06), (-0.14 + 0.02 * k, 0.16, 0.05 + 0.01 * k)], 0.004, "plastico", c, 5)
    caja(p, (0.09, 0.005, 0.06), (0.1, 0.024, 0.045), "loza", "9a6a3a", 0.008)
    with mover(0.1, 0.45, 0.0146, rz=4):
        cartel(p, (0, 0, 0), 0.18, 0.06, "letrero_agotado")


@mueble("palangana")
def _():
    p = P()
    rev(p, (0, 0, 0), "y", [(0, 0), (0.17, 0), (0.24, 0.12), (0.256, 0.125), (0.254, 0.133), (0.236, 0.128), (0.165, 0.012), (0, 0.012)], "pintura", "8fb0b5", 22)


@mueble("cesto_ropa")
def _():
    p = P()
    for k in range(7):
        rev(p, (0, 0.03 + 0.07 * k, 0), "y", [(0.18 + 0.004 * k, -0.03), (0.194 + 0.004 * k, 0), (0.18 + 0.004 * k, 0.03)], "tela", ("b08a52", "9a7442")[k % 2], 18)
    rev(p, (0, 0.5, 0), "y", [(0.215, 0), (0.215, 0.02), (0.19, 0.02), (0.18, -0.1), (0, -0.1)], "tela", "9a7442", 18)
    for (x, z, c) in ((-0.06, 0.04, "8fb0b5"), (0.08, 0, ROJO), (0, -0.07, CREMA)):
        cojin(p, (x, 0.49, z), (0.22, 0.13, 0.2), c, inflado=1)
    tubo(p, [(0.17, 0.52, 0.06), (0.22, 0.42, 0.09), (0.225, 0.28, 0.1)], [0.03, 0.026, 0.02], "tela", CREMA, 7)


@mueble("toallero", False)
def _():
    p = P()
    for s in (-1, 1):
        tubo(p, codo([(s * 0.28, 0, 0), (s * 0.28, 0, 0.07)], 0.02, 2), 0.01, "metal", "c9c7be", 7)
    tubo(p, [(-0.3, 0, 0.07), (0.3, 0, 0.07)], 0.009, "metal", "c9c7be", 7)
    for (x, w, c, l) in ((-0.12, 0.27, "8fb0b5", 0.55), (0.17, 0.2, ROJO, 0.4)):
        for (z, k) in ((0.082, 1.0), (0.058, 0.8)):
            caja(p, (x, 0.008 - l * k / 2, z), (w, l * k, 0.014), "tela", c, 0.005)
        caja(p, (x, 0.012, 0.07), (w, 0.012, 0.036), "tela", c, 0.004)
        caja(p, (x, -l + 0.07, 0.0895), (w, 0.03, 0.003), "tela", CREMA, 0)


@mueble("diario_bano", False)
def _():
    # el papel higiénico es el diario de ayer: se lee antes
    p = P()
    tubo(p, codo([(0, 0.2, 0), (0, 0.21, 0.03), (0, 0.15, 0.045)], 0.012, 3), 0.004, "metal", "6a5a48", 6)
    for k in range(5):
        with mover(0, 0.16, 0.02 + 0.006 * k, rz=rng.uniform(-6, 6), rx=3):
            caja(p, (0, -0.1, 0), (0.15, 0.2, 0.003), "loza", "cfc4a4", 0)
            if k == 4:
                cartel(p, (0, -0.1, 0.002), 0.15, 0.2, "diario")


@mueble("estante_bano", False)
def _():
    p = P()
    for y in (0, 0.28):
        caja(p, (0, y, 0.08), (0.5, 0.018, 0.16), "pintura", "c4bda8", 0.004)
        for s in (-1, 1):
            caja(p, (s * 0.2, y - 0.05, 0.05), (0.016, 0.09, 0.1), "pintura", "c4bda8", 0.003)
    b = parte("botin", (0, 0.1, 0.08))
    for k in range(3):
        caja(b, (-0.16 + 0.09 * k, 0.03, 0.08), (0.075, 0.042, 0.05), "loza", ("9a6a3a", "b08a58", "9a6a3a")[k], 0.008)
    botella(b, 0.14, 0.009, 0.08, 0.2, 0.034, "5f7a63", "et_jabon", "plastico")
    cojin(b, (-0.1, 0.34, 0.08), (0.24, 0.1, 0.14), "8fb0b5", inflado=.6); lata(b, 0.14, 0.289, 0.08, 0.1, 0.045, "et_jabon", "8fb0b5")


@mueble("tabla_lavar")
def _():
    p = P()
    with mover(0, 0, 0.12, rx=-14):
        for s in (-1, 1):
            caja(p, (s * 0.2, 0.36, 0), (0.035, 0.72, 0.025), "madera", ROBLE, 0.004)
        caja(p, (0, 0.65, 0), (0.37, 0.12, 0.018), "madera", ROBLE, 0.003)
        for k in range(12):
            tubo(p, [(-0.18, 0.14 + 0.037 * k, 0.002), (0.18, 0.14 + 0.037 * k, 0.002)], 0.013, "metal", "a9aba6", 6)


@mueble("caldera_lavado")
def _():
    p = P()
    rev(p, (0, 0, 0), "y", [(0, 0), (0.24, 0), (0.25, 0.02), (0.25, 0.42), (0.262, 0.43), (0.24, 0.43), (0.235, 0.3), (0, 0.3)], "metal", "9a9a94", 20)
    for s in (-1, 1):
        tubo(p, codo([(s * 0.25, 0.33, -0.05), (s * 0.3, 0.33, -0.05), (s * 0.3, 0.33, 0.05), (s * 0.25, 0.33, 0.05)], 0.02, 3), 0.008, "metal", "8d8a82", 6)
    tubo(p, [(0.1, 0.3, 0.05), (-0.2, 0.72, -0.1)], 0.016, "madera", ROBLE, 7)
    cojin(p, (0.02, 0.33, 0), (0.38, 0.1, 0.36), "c9bfae", inflado=1)


@mueble("ducha", False)
def _():
    # teléfono de ducha a la pared: base = piso
    p = P()
    for s in (-1, 1):
        tubo(p, [(s * 0.075, 0.95, 0.03), (s * 0.075, 1.1, 0.03)], 0.01, "metal", "b0a890", 7)
        rev(p, (s * 0.075, 1.1, 0.04), "z", [(0.012, 0), (0.012, 0.03), (0.03, 0.034), (0.028, 0.045), (0, 0.047)], "loza", (ROJO, "3f6a8a")[s > 0], 9)
    tubo(p, codo([(0, 1.1, 0.03), (0, 2.05, 0.03), (0, 2.1, 0.28), (0, 2.02, 0.32)], 0.08, 4), 0.012, "metal", "b0a890", 8)
    tubo(p, [(-0.09, 1.1, 0.03), (0.09, 1.1, 0.03)], 0.014, "metal", "b0a890", 8)
    rev(p, (0, 1.98, 0.32), "y", [(0.09, 0), (0.09, 0.01), (0.02, 0.05), (0, 0.055)], "metal", "b0a890", 16)
    caja(p, (0, 0.03, 0.36), (0.8, 0.06, 0.72), "loza", "c4bda8", 0.012)
    disco(p, (0, 0.061, 0.36), "y", 0.04, 0.004, "metal", "3a3834", 10)


terminar()
