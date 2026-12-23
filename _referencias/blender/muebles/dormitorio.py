# DORMITORIO: camas de hierro con bolas de latón, ropero, cómoda, mesita con despertador y juguetes heredados.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from taller_muebles import *

empezar("dormitorio")


def colcha(p, w, l, y, z, tinte, clave=None, revuelta=0.0, cae=0.2):
    """Manta con ondas que cae a los lados. z = centro."""
    nx, nz = 9, 9
    g = []
    for j in range(nz + 1):
        f = []
        for i in range(nx + 1):
            u, v = i / nx * 2 - 1, j / nz
            x = w / 2 * max(-1, min(1, u * 1.3)) + (0.012 * (1 if u > 0 else -1) if abs(u) > .76 else 0)
            baja = max(0.0, abs(u) - 0.77) / 0.23
            yy = y - cae * baja + 0.012 * math.sin(i * 1.7 + j * 1.1) * (1 - baja) + revuelta * 0.06 * max(0, math.sin(i * 1.1 + j * 2.3))
            f.append(p.vert((x + 0.012 * baja * math.sin(j * 2.1), yy, z - l / 2 + l * v + revuelta * 0.05 * math.sin(i * 1.4))))
        g.append(f)
    if clave:
        lam, u0, v0, u1, v1, _ = T.REG[clave]
    for j in range(nz):
        for i in range(nx):
            f = [g[j][i], g[j + 1][i], g[j + 1][i + 1], g[j][i + 1]]
            q = [(i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j)]
            if clave:
                p.cara(f, lam, [(u0 + (u1 - u0) * b / nz, 1 - v0 - (v1 - v0) * a / nx) for (a, b) in q], None)
            else:
                p.cara(f, "tela", [(a / nx * w * 1.6, b / nz * l * 1.3) for (a, b) in q], T._t(tinte))


def ropa_cama(p, w, l, y, manta, almohadas=1, clave=None, revuelta=0.0):
    cojin(p, (0, y + 0.07, 0), (w - 0.04, 0.14, l - 0.06), "b9b2a0", inflado=0.1)
    for k in range(almohadas):
        x = 0 if almohadas == 1 else (k - 0.5) * w * 0.48
        with mover(x, y + 0.19, -l / 2 + 0.24, ry=4 - 9 * k, rx=9):
            cojin(p, (0, 0, 0), (min(0.6, w * 0.78 / almohadas), 0.12, 0.38), "e0d8c4", inflado=1.0)
    colcha(p, w + 0.03, l * 0.66, y + 0.158, l * 0.155, manta, clave, revuelta)
    with mover(0, 0, 0):     # sábana doblada
        colcha(p, w + 0.036, 0.17, y + 0.168, -l * 0.155, "ddd5c0", None, revuelta, 0.14)


def cama_hierro(w, l, tinte, manta, clave=None, revuelta=0.0, alta=1.0):
    p = P()
    for (z, h) in ((-l / 2, 1.02 * alta), (l / 2, 0.78 * alta)):
        tubo(p, codo([(-w / 2, 0, z), (-w / 2, h, z), (w / 2, h, z), (w / 2, 0, z)], 0.12), 0.017, "pintura", tinte, 9)
        tubo(p, [(-w / 2, 0.42, z), (w / 2, 0.42, z)], 0.012, "pintura", tinte, 7)
        n = max(4, int(w / 0.16))
        for k in range(1, n):
            tubo(p, [(-w / 2 + w * k / n, 0.42, z), (-w / 2 + w * k / n, h, z)], 0.007, "pintura", tinte, 6)
        for s in (-1, 1):
            with mover(s * w / 2, h - 0.1, z):
                rev(p, (0, 0.06, 0), "y", [(0.02, 0), (0.028, 0.02), (0.02, 0.045), (0, 0.05)], "metal", LATON, 10)
    for s in (-1, 1):
        caja(p, (s * (w / 2 - 0.01), 0.35, 0), (0.03, 0.06, l), "pintura", tinte, 0.004)
    for k in range(9):      # malla vencida
        z = -l / 2 + l * (k + .5) / 9
        tubo(p, [(-w / 2, 0.35, z), (0, 0.32, z), (w / 2, 0.35, z)], 0.004, "metal", "8d8a82", 4)
    ropa_cama(p, w - 0.03, l - 0.04, 0.36, manta, 1 if w < 1.2 else 2, clave, revuelta)


mueble("cama_hierro")(lambda: cama_hierro(0.88, 1.96, "a9b0a8", "7c241b", "alfombra_verde"))
mueble("cama_hierro_azul")(lambda: cama_hierro(0.88, 1.96, "5f7a83", "3f5a6a"))
mueble("cama_doble_hierro")(lambda: cama_hierro(1.4, 1.98, "c9bd9c", "8a5a34", "alfombra_roja"))
mueble("cama_soldado")(lambda: cama_hierro(0.78, 1.92, "5f6a58", "4f5a48", None, 0.0, 0.85))
mueble("cama_deshecha")(lambda: cama_hierro(0.88, 1.96, "a9b0a8", "7a5a44", None, 1.0))


def cama_madera(w, l, c, manta, clave=None):
    p = P()
    for (z, h, s) in ((-l / 2, 0.95, -1), (l / 2, 0.6, 1)):
        caja(p, (0, h / 2 + 0.07, z), (w, h - 0.14, 0.035), "chapa", c, 0.01, veta="x")
        caja(p, (0, h, z), (w + 0.05, 0.04, 0.055), "chapa", tono(c, 0.8), 0.01, veta="x")
        for sx in (-1, 1):
            pata(sx * (w / 2 - 0.05), z, 0.16, 0.028, c, 0.0)
        caja(p, (0, h * 0.62, z + s * 0.02), (w * 0.6, h * 0.35, 0.012), "chapa", tono(c, 1.25), 0.004, veta="y")
    for s in (-1, 1):
        caja(p, (s * (w / 2 - 0.02), 0.27, 0), (0.028, 0.2, l), "chapa", c, 0.005)
    ropa_cama(p, w - 0.05, l - 0.06, 0.32, manta, 1 if w < 1.2 else 2, clave)


mueble("cama_madera")(lambda: cama_madera(0.95, 2.0, "8a4a26", "5f7a63"))
mueble("cama_doble")(lambda: cama_madera(1.5, 2.02, "7a3d1e", "7c241b", "alfombra_azul"))


@mueble("litera")
def _():
    p = P()
    w, l, t = 0.82, 1.94, "6a7a84"
    for sx in (-1, 1):
        for sz in (-1, 1):
            tubo(p, [(sx * w / 2, 0, sz * l / 2), (sx * w / 2, 1.72, sz * l / 2)], 0.02, "pintura", t, 9)
            disco(p, (sx * w / 2, 1.725, sz * l / 2), "y", 0.024, 0.02, "goma", NEGRO, 9)
    for y in (0.36, 1.28):
        for s in (-1, 1):
            caja(p, (s * w / 2, y - 0.02, 0), (0.028, 0.05, l), "pintura", t, 0.004)
            tubo(p, [(-w / 2, y - 0.02, s * l / 2), (w / 2, y - 0.02, s * l / 2)], 0.013, "pintura", t, 7)
            tubo(p, [(-w / 2, y + 0.3, s * l / 2), (w / 2, y + 0.3, s * l / 2)], 0.013, "pintura", t, 7)
        with mover(0, 0, 0):
            ropa_cama(p, w - 0.04, l - 0.05, y, ("7a5a44", "4f5a48")[y > 1], 1)
    for k in range(4):
        tubo(p, [(w / 2 + 0.02, 0.35 + 0.28 * k, l / 2 - 0.5), (w / 2 + 0.02, 0.35 + 0.28 * k, l / 2 - 0.12)], 0.011, "pintura", t, 6)
    for z in (l / 2 - 0.5, l / 2 - 0.12):
        tubo(p, [(w / 2 + 0.02, 0.05, z), (w / 2 + 0.02, 1.5, z)], 0.013, "pintura", t, 7)


@mueble("cuna")
def _():
    p = P()
    c, w, l = "c9bd9c", 0.62, 1.2
    for sx in (-1, 1):
        for sz in (-1, 1):
            caja(p, (sx * w / 2, 0.5, sz * l / 2), (0.04, 0.98, 0.04), "pintura", c, 0.006)
        for y in (0.36, 0.96):
            caja(p, (sx * w / 2, y, 0), (0.026, 0.045, l), "pintura", c, 0.004)
            caja(p, (0, y, sx * l / 2), (w, 0.045, 0.026), "pintura", c, 0.004)
        for k in range(1, 9):
            tubo(p, [(sx * w / 2, 0.36, -l / 2 + l * k / 9), (sx * w / 2, 0.96, -l / 2 + l * k / 9)], 0.008, "pintura", c, 6)
        for k in range(1, 5):
            tubo(p, [(-w / 2 + w * k / 5, 0.36, sx * l / 2), (-w / 2 + w * k / 5, 0.96, sx * l / 2)], 0.008, "pintura", c, 6)
    cojin(p, (0, 0.44, 0), (w - 0.05, 0.11, l - 0.05), "b9b2a0", inflado=0.2)
    cojin(p, (0, 0.52, -0.42), (0.36, 0.07, 0.24), "e0d8c4", inflado=0.8)
    colcha(p, w - 0.06, 0.7, 0.515, 0.2, "8fb0b5", None, 0.3, 0.03)
    # móvil: la hoz del reparto no, tres estrellas y una papa
    tubo(p, codo([(-w / 2, 0.96, -l / 2), (-w / 2, 1.5, -l / 2), (0, 1.55, -0.2)], 0.15), 0.007, "metal", "c9c7be", 6)
    for k in range(4):
        a = k * math.pi / 2
        x, z = 0.13 * math.cos(a), -0.2 + 0.13 * math.sin(a)
        tubo(p, [(0, 1.55, -0.2), (x, 1.5, z), (x, 1.36, z)], 0.002, "goma", NEGRO, 4)
        if k == 3:
            bola(p, (x, 1.33, z), 0.03, "loza", "b08a58", 8, 6, 0.8)
        else:
            with mover(x, 1.33, z, ry=40 * k):
                extruir(p, [((0.036 if i % 2 == 0 else 0.015) * math.sin(i * math.pi / 5), (0.036 if i % 2 == 0 else 0.015) * math.cos(i * math.pi / 5)) for i in range(10)], -0.005, 0.005, "loza", ROJO, 0)


def ropero(w, h, c, espejo=False, n=2):
    p = P()
    caja(p, (0, 0.05, -0.02), (w - 0.04, 0.1, 0.46), "chapa", tono(c, 0.7), 0.004)
    hueco(0, 0.1, 0.26, w, h - 0.14, 0.54, c, baldas=(h - 0.42,), div=((0,) if n == 2 else (w / 6,)))
    caja(p, (0, h - 0.02, 0), (w + 0.05, 0.05, 0.6), "chapa", c, 0.012, veta="x")
    tubo(p, [(-w / 2 + 0.02, h - 0.42, 0), (w / 2 - 0.02, h - 0.42, 0)], 0.01, "metal", "c9c7be", 6)
    b = parte("botin", (0, 1, 0))
    cols = ("5b3b30", "3f4a52", "7c6a3a", ROJO, "4b4a42", "31452f", "6a5a4a")
    x, k = -w / 2 + 0.08, 0
    while x < w / 2 - 0.08:
        ancho = rng.uniform(0.045, 0.085)
        lg = rng.uniform(0.65, 1.0)
        if abs(x - (0 if n == 2 else w / 6)) > 0.05 and rng.random() < 0.85:
            caja(b, (x, h - 0.47 - lg / 2, 0), (ancho, lg, 0.4), "tela", cols[k % 7], 0.02)
            tubo(b, [(x, h - 0.41, 0), (x, h - 0.46, 0)], 0.003, "metal", "8d8a82", 4)
        x += ancho + 0.02; k += 1
    for q in range(3):
        with mover(-w * 0.25 + q * w * 0.24, h - 0.39, -0.02, ry=q * 5):
            caja(b, (0, 0.06, 0), (0.28, 0.12, 0.34), ("tela", "chapa", "tela")[q], ("8a8f88", "8a5a34", "7c6a3a")[q], 0.02)
    for s in range(n):
        x = -w / 2 + w / n * (s + 0.5)
        lado = "i" if s == 0 else "d"
        q = puerta(s + 1, x, 0.11, 0.26, w / n - 0.004, h - 0.16, lado, c, tir="vertical", marco=not espejo or s != 1, tir_y=0.48)
        if espejo and s == 1:
            caja(q, (x, 1.05, 0.281), (w / n - 0.14, 1.25, 0.006), "metal", "dfe6e6", 0)
        q2 = q
    for s in (-1, 1):
        caja(p, (s * w * 0.2, h + 0.09, -0.04), (0.42, 0.13, 0.3), "chapa" if s > 0 else "tela", "8a5a34" if s > 0 else "5b3b30", 0.012)


mueble("ropero")(lambda: ropero(1.1, 1.92, "7a4a2a"))
mueble("ropero_espejo")(lambda: ropero(1.5, 1.98, "8a3d22", True, 3))
mueble("ropero_claro")(lambda: ropero(0.95, 1.85, "b08a52"))


def comoda(w, h, n, c, cosas=True):
    p = P()
    patas(w - 0.12, 0.32, 0.12, 0.022, c, 0.02)
    hueco(0, 0.12, 0.22, w, h - 0.12, 0.44, c)
    a = (h - 0.16) / n
    b = parte("botin", (0, 0.5, 0))
    for k in range(n):
        cajon(k + 1, 0, 0.14 + a * k, 0.22, w - 0.02, a - 0.004, 0.38, c, tir="dos",
              lleno=lambda q, x, y, z, ww, dd: [cojin(q, (x - ww * .3 + i * ww * .3, y + 0.05, z), (ww * .27, 0.08, dd * .8), ("7c6a3a", "5b3b30", "8fb0b5")[i], inflado=.6) for i in range(3)])
    caja(p, (0, h + 0.01, 0), (w + 0.03, 0.024, 0.48), "chapa", tono(c, 1.1), 0.006, veta="x")


mueble("comoda")(lambda: comoda(0.95, 0.86, 4, "8a4a26"))
mueble("comoda_clara")(lambda: comoda(0.8, 0.98, 5, "b08a52"))


@mueble("mesita")
def _():
    c = "7a4a2a"
    patas(0.3, 0.26, 0.2, 0.018, c, 0.03)
    hueco(0, 0.2, 0.17, 0.42, 0.34, 0.34, c, baldas=(0.17,))
    cajon(1, 0, 0.375, 0.17, 0.4, 0.16, 0.28, c)
    libro(P(), 0.02, 0.22, 0.02, 0.15, 0.04, 0.21, "31452f", 12)


@mueble("mesita_blanca")
def _():
    c = "c9bd9c"
    p = P()
    caja(p, (0, 0.04, 0), (0.36, 0.08, 0.32), "pintura", tono(c, .7), 0)
    hueco(0, 0.08, 0.17, 0.4, 0.54, 0.34, c, "pintura", baldas=(0.36,))
    puerta(1, 0, 0.085, 0.17, 0.39, 0.35, "i", c, "pintura")
    cajon(1, 0, 0.45, 0.17, 0.39, 0.16, 0.28, c, "pintura")
    b = parte("botin", (0, 0.2, 0))
    for k in range(3):
        frasco(b, -0.09 + 0.09 * k, 0.1, 0, 0.1, 0.028, "et_pastillas", "metal", "b07a3a")


@mueble("despertador")
def _():
    p = P()
    with detalle(0.35):
        disco(p, (0, 0.075, 0), "z", 0.06, 0.05, "metal", ROJO, 20, 0.008)
        disco_impreso(p, (0, 0.075, 0.0258), 0.052, "reloj_despertador")
        for s in (-1, 1):
            tubo(p, [(s * 0.03, 0.035, 0), (s * 0.048, 0, 0.004)], 0.006, "metal", "c9c7be", 6)
            with mover(s * 0.034, 0.133, 0, rz=-s * 28):
                rev(p, (0, 0, 0), "y", [(0.026, 0), (0.024, 0.012), (0.012, 0.022), (0, 0.025)], "metal", LATON, 12)
        tubo(p, [(0, 0.13, 0), (0, 0.165, 0)], 0.003, "metal", "c9c7be", 5)
        disco(p, (0, 0.165, 0), "x", 0.008, 0.02, "metal", "c9c7be", 8)


@mueble("baul")
def _():
    p = P()
    c, w, d, h = "6a5238", 0.9, 0.5, 0.42
    for (q, t) in (((0, h / 2, d / 2 - .01), (w, h, .02)), ((0, h / 2, -d / 2 + .01), (w, h, .02)), ((-w / 2 + .01, h / 2, 0), (.02, h, d - .04)), ((w / 2 - .01, h / 2, 0), (.02, h, d - .04)), ((0, .02, 0), (w - .04, .02, d - .04))):
        caja(p, q, t, "madera", c, 0.004)
    for x in (-0.36, 0.0, 0.36):
        caja(p, (x, h / 2, d / 2 + 0.003), (0.05, h, 0.008), "metal", "6a5a48", 0)
    for s in (-1, 1):
        tubo(p, codo([(s * (w / 2 + .002), 0.24, -0.07), (s * (w / 2 + .03), 0.2, -0.07), (s * (w / 2 + .03), 0.2, 0.07), (s * (w / 2 + .002), 0.24, 0.07)], 0.02, 3), 0.008, "metal", "6a5a48", 6)
    q = parte("ta1", (0, h, -d / 2))
    with mover(0, h, 0):
        arco = [(-d / 2, 0), (d / 2, 0), (d / 2, 0.05), (d * .3, 0.12), (0, 0.145), (-d * .3, 0.12), (-d / 2, 0.05)]
        with mover(0, 0, 0, ry=90):
            extruir(q, arco, -w / 2, w / 2, "madera", c, 0.004)
            for x in (-0.36, 0.0, 0.36):
                extruir(q, [(a * 1.012, b * 1.03 + (0 if b == 0 else .002)) for (a, b) in arco], x - 0.025, x + 0.025, "metal", "6a5a48", 0)
    caja(q, (0, h - 0.005, d / 2 + 0.01), (0.07, 0.09, 0.014), "metal", LATON, 0.004)
    b = parte("botin", (0, 0.2, 0))
    cojin(b, (-0.2, 0.2, 0), (0.4, 0.3, 0.4), "7c6a3a", inflado=.8)
    cojin(b, (0.21, 0.17, 0.02), (0.36, 0.24, 0.38), "5b3b30", inflado=.8)
    libro(b, 0.2, 0.31, 0, 0.17, 0.05, 0.24, "7c241b", 20)


@mueble("escritorio_chico")
def _():
    c = "a9743c"
    p = P()
    for z in (-0.22, 0.22):
        pata(-0.5, z, 0.72, 0.022, c, 0.03)
    hueco(0.33, 0.12, 0.26, 0.42, 0.6, 0.5, c)
    for z in (-0.2, 0.2):
        for x in (0.18, 0.48):
            pata(x, z, 0.12, 0.02, c, 0.0)
    for k in range(3):
        cajon(k + 1, 0.33, 0.135 + 0.19 * k, 0.26, 0.4, 0.186, 0.4, c, tir="barra")
    caja(p, (0, 0.735, 0), (1.15, 0.03, 0.6), "chapa", c, 0.008, veta="x")


@mueble("valija")
def _():
    p = P()
    with detalle(.7):
        caja(p, (0, 0.2, 0), (0.56, 0.38, 0.17), "tela", "7a4f30", 0.02)
        for s in (-1, 1):
            caja(p, (s * 0.17, 0.2, 0), (0.035, 0.386, 0.176), "tela", "4a2f1c", 0.004)
            for y in (0.03, 0.37):
                caja(p, (s * 0.262, y, 0), (0.05, 0.05, 0.178), "metal", LATON, 0.01)
        tubo(p, codo([(-0.07, 0.385, 0), (-0.06, 0.43, 0), (0.06, 0.43, 0), (0.07, 0.385, 0)], 0.02, 3), 0.01, "tela", "4a2f1c", 7)
        with mover(0.02, 0.2, 0.0865, rz=7):
            cartel(p, (0, 0, 0), 0.16, 0.08, "et_vacio")


@mueble("valija_abierta")
def _():
    p = P()
    for (q, t) in (((0, .07, .19), (.6, .14, .012)), ((0, .07, -.19), (.6, .14, .012)), ((-.294, .07, 0), (.012, .14, .368)), ((.294, .07, 0), (.012, .14, .368)), ((0, .008, 0), (.6, .014, .38))):
        caja(p, q, t, "tela", "7a4f30", 0.003)
    with mover(0, 0.14, -0.2, rx=-105):
        caja(p, (0, 0.0, 0.19), (0.6, 0.05, 0.38), "tela", "7a4f30", 0.01)
    b = parte("botin", (0, .08, 0))
    cojin(b, (-0.14, 0.08, 0), (0.27, 0.13, 0.33), ROJO, inflado=.7)
    cojin(b, (0.14, 0.07, 0.03), (0.26, 0.11, 0.28), "8fb0b5", inflado=.7)


@mueble("espejo_pie")
def _():
    p = P()
    c = "6a3018"
    for s in (-1, 1):
        tubo(p, [(s * 0.29, 0.03, -0.16), (s * 0.29, 0.06, 0), (s * 0.29, 0.03, 0.16)], 0.018, "chapa", c, 7)
        rev(p, (s * 0.29, 0.05, 0), "y", [(0.02, 0), (0.014, 0.3), (0.02, 0.6), (0.014, 0.9), (0.022, 1.0), (0, 1.03)], "chapa", c, 9)
    with mover(0, 0.93, 0, rx=-8):
        caja(p, (0, 0, 0), (0.5, 1.45, 0.024), "chapa", c, 0.01)
        caja(p, (0, 0, 0.013), (0.42, 1.36, 0.004), "metal", "dfe6e6", 0)
        with mover(0.1, 0.5, 0.0156, rz=-6):
            cartel(p, (0, 0, 0), 0.1, 0.13, "lista_cola")


@mueble("caballito")
def _():
    p = P()
    c = "c98f4b"
    for s in (-1, 1):
        tubo(p, [(s * 0.13, 0.12 * t * t + 0.015, t * 0.42) for t in (-1, -.6, -.3, 0, .3, .6, 1)], 0.014, "chapa", ROJO, 7)
        for z in (-0.17, 0.17):
            tubo(p, [(s * 0.13, 0.03, z * 1.2), (s * 0.08, 0.38, z)], [0.016, 0.026], "madera", c, 7)
    with mover(0, 0.44, 0, ry=90):
        rev(p, (0, 0, 0), "x", [(0, -0.27), (0.08, -0.25), (0.105, -0.1), (0.1, 0.1), (0.1, 0.22), (0, 0.27)], "madera", c, 12)
    with mover(0, 0, 0, ry=-90):
        extruir(p, [(0.14, 0.46), (0.28, 0.44), (0.33, 0.6), (0.47, 0.6), (0.48, 0.68), (0.36, 0.8), (0.3, 0.86), (0.27, 0.79), (0.2, 0.7)], -0.035, 0.035, "madera", c, 0.012, 2)
        extruir(p, [(0.1, 0.52), (0.17, 0.5), (0.25, 0.75), (0.28, 0.85), (0.22, 0.83), (0.14, 0.7)], -0.02, 0.02, "tela", "5a3018", 0.004)
        for s in (-1, 1):
            disco(p, (0.365, 0.72, s * 0.036), "z", 0.012, 0.006, "loza", NEGRO, 8)
    tubo(p, [(-0.14, 0.66, 0.29), (0.14, 0.66, 0.29)], 0.013, "chapa", ROJO, 7)
    caja(p, (0, 0.55, -0.02), (0.19, 0.03, 0.22), "tela", ROJO, 0.012)
    tubo(p, [(0, 0.48, -0.27), (0, 0.42, -0.36), (0.01, 0.28, -0.38)], [0.02, 0.03, 0.006], "tela", "5a3018", 7)


@mueble("oso_peluche")
def _():
    p = P()
    c = "8a6238"
    with detalle(.5):
        bola(p, (0, 0.13, 0), 0.095, "tela", c, 12, 8, 1.2)
        bola(p, (0, 0.29, 0.01), 0.075, "tela", c, 12, 8)
        bola(p, (0, 0.275, 0.07), 0.034, "tela", "c9a878", 9, 6)
        bola(p, (0, 0.287, 0.1), 0.012, "loza", NEGRO, 7, 5)
        for s in (-1, 1):
            bola(p, (s * 0.058, 0.35, 0), 0.027, "tela", c, 8, 6)
            tubo(p, [(s * 0.075, 0.2, 0.01), (s * 0.13, 0.13, 0.07)], [0.034, 0.028], "tela", c, 8)
            tubo(p, [(s * 0.05, 0.05, 0.03), (s * 0.09, 0.035, 0.16)], [0.042, 0.036], "tela", c, 8)
        disco(p, (0.028, 0.31, 0.072), "z", 0.01, 0.005, "loza", NEGRO, 8)     # el otro ojo fue requisado
        caja(p, (-0.028, 0.31, 0.074), (0.02, 0.003, 0.003), "loza", NEGRO, 0)
        with mover(0, 0.15, 0.1, rx=-8):
            extruir(p, [((0.025 if i % 2 == 0 else 0.011) * math.sin(i * math.pi / 5), (0.025 if i % 2 == 0 else 0.011) * math.cos(i * math.pi / 5)) for i in range(10)], 0, 0.004, "loza", ROJO, 0)


@mueble("cubos_juguete")
def _():
    p = P()
    for (x, y, z, r, c) in ((0, 0, 0, 10, ROJO), (0.11, 0, 0.03, -20, OCRE), (0.05, 0.08, 0.01, 30, VERDE), (-0.12, 0, 0.09, 45, "3f6a8a"), (0.2, 0, -0.08, 5, CREMA)):
        with mover(x, y + 0.04, z, ry=r):
            caja(p, (0, 0, 0), (0.078, 0.078, 0.078), "madera", c, 0.006)


@mueble("pelota")
def _():
    p = P()
    bola(p, (0, 0.11, 0), 0.11, "goma", "a8261c", 16, 10)
    rev(p, (0, 0.11, 0), "y", [(0.1105, -0.012), (0.1118, 0), (0.1105, 0.012)], "goma", "2f4a6a", 16)
    rev(p, (0, 0.11, 0), "y", [(0.1085, 0.02), (0.1088, 0.03)], "goma", CREMA, 16)


@mueble("camion_juguete")
def _():
    p = P()
    caja(p, (0, 0.05, 0), (0.12, 0.02, 0.34), "metal", "4a4f4a", 0.004)
    caja(p, (0, 0.105, 0.1), (0.12, 0.1, 0.1), "metal", "3f6a8a", 0.014)
    caja(p, (0, 0.12, 0.151), (0.1, 0.04, 0.003), "loza", "1f2a30", 0)
    for (q, t) in (((0, .09, -.02), (.13, .06, .01)), ((0, .09, -.16), (.13, .06, .01)), ((-.06, .09, -.09), (.01, .06, .14)), ((.06, .09, -.09), (.01, .06, .14)), ((0, .063, -.09), (.12, .008, .14))):
        caja(p, q, t, "madera", ROJO, 0.002)
    for z in (0.1, -0.1):
        for s in (-1, 1):
            rueda(p, (s * 0.062, 0.032, z), 0.032, 0.02, "x", "metal", CREMA, 12)


@mueble("tapiz_bebe", True, .3, .1)
def _():
    p = P()
    disco(p, (0, 0.01, 0), "y", 0.55, 0.016, "tela", "8fb0b5", 26)
    disco(p, (0, 0.017, 0), "y", 0.4, 0.006, "tela", "e6d9b8", 26)
    disco(p, (0, 0.021, 0), "y", 0.22, 0.004, "tela", "a8261c", 22)


terminar()
