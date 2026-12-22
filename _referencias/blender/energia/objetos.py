# OBJETOS SUELTOS DE ENERGÍA: surtidores, barriles, bidones, molino, paneles, enchufes, batería, herramientas...
#   Blender -b --python _referencias/blender/energia/objetos.py -- <repo> [clave clave ...]
# Cada función dibuja dentro de la pieza que recibe, en el lugar actual (mover), así las gasolineras los reutilizan.
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mathutils import Matrix, Vector  # noqa: E402
import taller_energia as T  # noqa: E402
from taller_energia import (PIEZAS, bola, caja, cartel, cartel_curvo, codo, curva, detalle, disco, extruir, marca,  # noqa: E402
                            mover, pieza, redondeo, rev, tornillo, tubo)

NEGRO, GRIS, HUESO = "2a2928", "8d8a84", "d8d0ba"


def abollar(pz, desde, c, r, golpe):
    """Hunde los vértices creados desde 'desde' cerca de c (coordenadas locales)."""
    m = T.PILA[-1]
    c, g = m @ Vector(c), m.to_3x3() @ Vector(golpe)
    for i in range(desde, len(pz.v)):
        d = (pz.v[i] - c).length / r
        if d < 1:
            pz.v[i] = pz.v[i] + g * (1 - d * d) ** 2


def pico(pz, viejo=False):
    """Pico de manguera. Origen en la empuñadura; el caño apunta a +Z y hacia abajo; la manguera sale por -Z."""
    m, t = ("metal", "c9a45a") if viejo else ("goma", None)
    with detalle(0.3):
        tubo(pz, [(0, -0.055, -0.13), (0, -0.02, -0.085), (0, 0.0, -0.03), (0, 0.008, 0.045), (0, 0.004, 0.085)],
             [0.017, 0.021, 0.021, 0.030, 0.024], m, t, 10)
        tubo(pz, codo([(0, 0.004, 0.08), (0, 0.0, 0.15), (0, -0.09, 0.225)], 0.06, 4), [0.0135] * 6 + [0.0125], "metal", None, 10)
        disco(pz, (0, 0.004, 0.09), "z", 0.030, 0.014, "metal", None, 12)
        # guardamano y gatillo
        tubo(pz, codo([(0, -0.035, -0.10), (0, -0.095, -0.075), (0, -0.09, 0.03), (0, -0.01, 0.055)], 0.03, 3), 0.0055, m, t, 6)
        tubo(pz, codo([(0, -0.015, 0.045), (0, -0.052, 0.01), (0, -0.062, -0.07)], 0.02, 2), 0.006, "metal", None, 6)


def _manguera(pz, puntos, r=0.0125, n=16):
    tubo(pz, curva(*puntos, n=n), r, "goma", None, 7)


def surtidor_moderno(pz, m="lg", tirado=0):
    """Surtidor de dos caras (±Z). 1,02 x 2,3 x 0,6 m. tirado: 1 = un pico en el suelo, 2 = panel abierto."""
    pint = "pintura_roja" if m == "lg" else "pintura_turquesa"
    caja(pz, (0, 0.045, 0), (0.98, 0.09, 0.60), "metal", "55524d", 0.012)
    caja(pz, (0, 0.55, 0), (0.80, 0.94, 0.47), pint, None, 0.012, 0.5)
    for s in (-1, 1):
        # columnas laterales
        with mover(s * 0.43, 0.09, 0, ry=90):
            extruir(pz, redondeo(0.52, 1.86, 0.03, 2, 0, 0.93), -0.05, 0.05, "pintura_crema", None, 0.012)
        caja(pz, (s * 0.4835, 0.9, 0), (0.008, 1.3, 0.40), "metal", "9a968e", 0.003)
        for y in (0.3, 1.5):
            for z in (-0.16, 0.16):
                rev(pz, (s * 0.4875, y, z), "x", [(0.009, -0.004), (0.009, 0.004), (0, 0.005)] if s > 0 else [(0, -0.005), (0.009, -0.004), (0.009, 0.004)], "metal", "77736b", 6)
    # cabeza con la electrónica
    caja(pz, (0, 1.49, 0), (0.78, 0.94, 0.40), "plastico", "3b3a38", 0.012, 0.5)
    for s in (0, 180):
        with mover(ry=s):
            # puerta del gabinete con marco, rejilla y cerradura
            abierta = tirado == 2 and s == 0
            with mover(-0.35, 0, 0.236, ry=-52 if abierta else 0):
                caja(pz, (0.35, 0.56, 0.010), (0.70, 0.80, 0.020), pint, "f0f0f0", 0.008, 0.5)
                for k in range(6):
                    with mover(0.35, 0.27 + k * 0.032, 0.022, rx=-28):
                        caja(pz, (0, 0, 0), (0.44, 0.004, 0.024), "metal", "8a867e", 0)
                disco(pz, (0.62, 0.62, 0.024), "z", 0.016, 0.014, "metal", None, 10)
                caja(pz, (0.62, 0.62, 0.032), (0.004, 0.016, 0.003), "goma", None, 0)
                cartel(pz, (0.20, 0.80, 0.0215), 0.15, 0.15, "inflamable")
                cartel(pz, (0.49, 0.80, 0.0215), 0.20, 0.10, "no_fumar")
            if abierta:
                caja(pz, (0, 0.55, 0.237), (0.66, 0.76, 0.004), "goma", None, 0)
                tubo(pz, codo([(-0.2, 0.2, 0.25), (-0.2, 0.7, 0.26), (0.15, 0.7, 0.26), (0.15, 0.25, 0.25)], 0.06, 3), 0.022, "oxido", None, 8)
                disco(pz, (-0.02, 0.45, 0.27), "z", 0.09, 0.07, "metal", "9a7a52", 16)
                tubo(pz, curva((0.2, 0.85, 0.25), (0.25, 0.6, 0.36), (0.1, 0.5, 0.4), (0.24, 0.22, 0.36), 8), 0.006, "plastico", "b02a1c", 5)
                tubo(pz, curva((0.22, 0.85, 0.25), (0.05, 0.6, 0.42), (0.2, 0.4, 0.4), (0.12, 0.25, 0.38), 8), 0.006, "plastico", "d8a81c", 5)
            # panel de pantalla con visera y marco
            with mover(0, 1.50, 0.205, rx=-6):
                caja(pz, (0, 0, 0.012), (0.70, 0.47, 0.03), "plastico", "4b4946", 0.010)
                cartel(pz, (0, 0.0, 0.0285), 0.64, 0.40, "surt_%s_pantalla" % m)
                for x in (-0.337, 0.337):
                    caja(pz, (x, 0, 0.032), (0.016, 0.45, 0.014), "metal", None, 0.003)
                for y in (-0.217, 0.217):
                    caja(pz, (0, y, 0.032), (0.69, 0.016, 0.014), "metal", None, 0.003)
                caja(pz, (0, 0.247, 0.055), (0.72, 0.014, 0.09), "plastico", "2b2a29", 0.004)
                caja(pz, (0.17, -0.083, 0.034), (0.13, 0.03, 0.016), "plastico", "1a1a1a", 0.004)     # lector de tarjetas
            caja(pz, (0, 1.14, 0.212), (0.70, 0.22, 0.03), "metal", "b0aca2", 0.006)
            cartel(pz, (0, 1.14, 0.2285), 0.60, 0.205, "surt_%s_grados" % m)
            for k in range(3):
                disco(pz, (-0.193 + k * 0.193, 1.055, 0.232), "z", 0.014, 0.012, "metal", None, 10)
    # copete con la marca
    with mover(0, 2.10, 0):
        extruir(pz, redondeo(1.02, 0.36, 0.09, 5), -0.27, 0.27, pint, None, 0.03, 2)
        for s in (0, 180):
            with mover(ry=s):
                extruir(pz, redondeo(0.90, 0.27, 0.05, 4), 0.262, 0.282, "metal", None, 0.006)
                cartel(pz, (0, 0, 0.2835), 0.84, 0.225, "lg_techo" if m == "lg" else "dj_lema")
        for x in (-0.3, 0.3):
            tubo(pz, [(x, -0.3, 0), (x, -0.15, 0)], 0.03, "metal", None, 8)
    # mangueras y picos (uno por lado)
    for s in (0, 180):
        with mover(ry=s):
            caido = tirado == 1 and s == 0
            caja(pz, (0.515, 1.05, 0), (0.05, 0.36, 0.17), "plastico", "2b2a29", 0.012)
            caja(pz, (0.548, 1.17, 0), (0.05, 0.05, 0.13), "metal", "8a867e", 0.006)
            caja(pz, (0.56, 0.90, 0), (0.07, 0.03, 0.13), "metal", "8a867e", 0.006)
            tubo(pz, codo([(0.40, 2.31, 0), (0.40, 2.36, 0), (0.60, 2.36, 0), (0.62, 2.27, 0)], 0.05, 3), 0.018, "metal", None, 8)
            tubo(pz, [(0.40, 2.24, 0), (0.40, 2.34, 0)], 0.026, "metal", "77736b", 8)
            if caido:
                _manguera(pz, ((0.62, 2.28, 0), (0.70, 0.9, 0.0), (0.52, -0.5, 0.35), (0.80, 0.03, 0.62)), n=20)
                with mover(0.835, 0.045, 0.73, ry=22, rz=88):
                    pico(pz)
            else:
                _manguera(pz, ((0.62, 2.28, 0), (0.72, 0.4, 0.10), (0.68, -0.15, 0.12), (0.645, 0.945, 0.028)), n=18)
                with mover(0.62, 1.075, 0.0, ry=-90, rx=-58):
                    pico(pz)


def surtidor_antiguo(pz):
    """Surtidor de los años 50 con reloj, globo de vidrio y manguera. 0,85 x 2,2 x 0,5 m, frente +Z."""
    caja(pz, (0, 0.05, 0), (0.74, 0.10, 0.52), "hormigon", None, 0.015)
    # cuerpo: silueta con hombros redondos y cintura
    con = [(0.31, 0.10), (0.31, 0.20), (0.285, 0.23), (0.285, 1.02), (0.31, 1.06), (0.31, 1.52), (0.300, 1.60), (0.268, 1.67),
           (0.215, 1.715), (0.15, 1.735)]
    con = con + [(-x, y) for (x, y) in reversed(con)]
    extruir(pz, con, -0.20, 0.20, "pintura_roja", None, 0.035, 3)
    for s in (0, 180):
        with mover(ry=s):
            extruir(pz, redondeo(0.46, 0.68, 0.04, 3, 0, 0.60), 0.195, 0.212, "pintura_crema", None, 0.006)
            for k in range(7):
                caja(pz, (0, 0.33 + k * 0.026, 0.214), (0.30, 0.009, 0.010), "goma", None, 0)
            rev(pz, (0.18, 0.62, 0.21), "z", [(0.018, 0), (0.018, 0.012), (0, 0.014)], "metal", None, 8)
            cartel_red(pz, (0, 0.76, 0.2135), 0.14, "earl_circulo")
            # reloj con aro cromado
            rev(pz, (0, 1.38, 0.185), "z", [(0.235, 0), (0.235, 0.030), (0.222, 0.044), (0.205, 0.040), (0.200, 0.024)], "metal", "e8e4da", 28)
            cartel_red(pz, (0, 1.38, 0.2095), 0.203, "dial")
            for y in (1.10, 1.135):
                caja(pz, (0, y, 0.203), (0.58, 0.012, 0.012), "metal", None, 0.003)
    for s in (-1, 1):
        caja(pz, (s * 0.312, 0.6, 0), (0.010, 0.75, 0.05), "metal", None, 0.003)
        caja(pz, (s * 0.312, 1.30, 0), (0.010, 0.40, 0.05), "metal", None, 0.003)
    # globo
    disco(pz, (0, 1.755, 0), "y", 0.10, 0.05, "metal", None, 18)
    rev(pz, (0, 1.98, -0.075), "z", [(0, 0), (0.17, 0.0), (0.205, 0.03), (0.215, 0.075), (0.205, 0.12), (0.17, 0.15), (0, 0.15)], "lampara", (0.7, 0.62, 0.45), 26)
    for s in (0, 180):
        with mover(ry=s):
            rev(pz, (0, 1.98, 0.066), "z", [(0.185, 0), (0.185, 0.016), (0.172, 0.020), (0.166, 0.012)], "metal", "b0483a", 26)
            cartel_red(pz, (0, 1.98, 0.0775), 0.168, "earl_circulo")
    # palanca, gancho, manguera y pico (lado +X)
    disco(pz, (0.325, 1.22, 0.0), "x", 0.045, 0.03, "metal", None, 14)
    tubo(pz, [(0.34, 1.22, 0), (0.355, 1.22, 0), (0.36, 1.10, 0.03)], 0.009, "metal", None, 6)
    bola(pz, (0.36, 1.09, 0.032), 0.018, "goma", None, 8, 5)
    tubo(pz, codo([(0.30, 0.55, 0), (0.36, 0.55, 0), (0.37, 0.61, 0)], 0.03, 3), 0.024, "metal", "c9a45a", 8)
    tubo(pz, codo([(0.31, 0.93, 0.05), (0.40, 0.93, 0.05), (0.40, 0.97, 0.05)], 0.02, 2), 0.008, "metal", None, 6)
    tubo(pz, codo([(0.31, 0.93, -0.05), (0.40, 0.93, -0.05), (0.40, 0.97, -0.05)], 0.02, 2), 0.008, "metal", None, 6)
    _manguera(pz, ((0.37, 0.60, 0), (0.47, 1.35, -0.02), (0.60, 0.05, 0.05), (0.52, 0.10, 0.12)), 0.016, 14)
    _manguera(pz, ((0.52, 0.10, 0.12), (0.46, 0.15, 0.18), (0.52, 0.75, 0.10), (0.405, 0.815, 0.0)), 0.016, 12)
    with mover(0.385, 0.945, 0.0, ry=0, rx=-90):
        with mover(rz=180):
            pico(pz, True)


def cartel_red(pz, c, r, clave, seg=24, tinte=None):
    """Cartel redondo (mira a +Z)."""
    lam, u0, v0, u1, v1, _ = T.REG[clave]
    ids, uv = [], []
    for k in range(seg):
        a = 2 * math.pi * k / seg
        ids.append(pz.vert(Vector(c) + Vector((r * math.cos(a), r * math.sin(a), 0))))
        uv.append(((u0 + u1) / 2 + (u1 - u0) * 0.485 * math.cos(a), 1 - (v0 + v1) / 2 + (v1 - v0) * 0.485 * math.sin(a)))
    pz.cara(ids, lam, uv, T._t(tinte))


def barril(pz, mat="pintura_roja", etiqueta="nafta", golpes=2, seg=28):
    """Tambor de 200 litros. Radio 0,30, alto 0,89."""
    ini = len(pz.v)
    R = 0.288
    p = [(0, 0.018), (R - 0.02, 0.018), (R - 0.012, 0.0), (R + 0.006, 0.0), (R + 0.008, 0.018), (R, 0.026)]
    for y in (0.30, 0.585):
        p += [(R, y - 0.026), (R + 0.007, y - 0.018), (R + 0.013, y), (R + 0.007, y + 0.018), (R, y + 0.026)]
        if y < 0.4:
            p += [(R, y + 0.10), (R, y + 0.19)]
    p += [(R, 0.72), (R, 0.862), (R + 0.008, 0.870), (R + 0.006, 0.888), (R - 0.012, 0.888), (R - 0.018, 0.868), (0, 0.868)]
    rev(pz, (0, 0, 0), "y", p, mat, None, seg)
    for (x, r) in ((0.185, 0.034), (-0.195, 0.020)):
        rev(pz, (x, 0.866, 0.03), "y", [(r + 0.012, 0), (r + 0.010, 0.006), (r, 0.007), (r, 0.018), (r - 0.005, 0.021), (0, 0.021)], "metal", "9a968e", 10)
        caja(pz, (x, 0.889, 0.03), (r * 1.5, 0.008, 0.007), "metal", None, 0.001)
    if etiqueta:
        cartel_curvo(pz, (0, 0.445, 0), R + 0.0025, 0.235, etiqueta, -24, 24, 6)
    for k in range(golpes):
        a = T.rng.uniform(0, 6.28)
        abollar(pz, ini, (R * math.cos(a), T.rng.uniform(0.15, 0.75), R * math.sin(a)), 0.2, (-0.035 * math.cos(a), 0, -0.035 * math.sin(a)))


def bidon(pz):
    """Bidón metálico de 20 litros (jerrycan). 0,35 x 0,47 x 0,165."""
    with detalle(0.55):
        con = redondeo(0.345, 0.40, 0.045, 5, 0, 0.205)
        # hombro inclinado del lado del pico
        con = [(x, y) for (x, y) in con if not (x > 0.05 and y > 0.33)]
        pts = [(0.1725, 0.318), (0.165, 0.336), (0.115, 0.392), (0.098, 0.402), (0.080, 0.405)]
        izq = [p for p in con if not (p[0] > 0.16 and p[1] > 0.05)]
        con = pts + [p for p in izq if p[1] > 0.2] + [p for p in izq if p[1] <= 0.2]
        extruir(pz, con, -0.075, 0.075, "pintura_roja", None, 0.022, 3)
        # costura central
        extruir(pz, T._achicar(con, -0.004) if sum(con[i - 1][0] * con[i][1] - con[i][0] * con[i - 1][1] for i in range(len(con))) > 0 else con,
                -0.003, 0.003, "pintura_roja", "b8b0a8", 0.001)
        for s in (0, 180):
            with mover(ry=s):
                m = -1 if s else 1
                P = [(0.125 * m, 0.300), (-0.125 * m, 0.335), (-0.125 * m, 0.062), (0.125 * m, 0.062)]
                z = 0.0745
                tubo(pz, codo([((P[3][0] + P[0][0]) / 2, 0.18, z)] + [(x, y, z) for (x, y) in P] + [((P[3][0] + P[0][0]) / 2, 0.18, z)], 0.03, 3), 0.0085, "pintura_roja", None, 6, False, (1, 1))
                tubo(pz, [(P[0][0] * 0.86, 0.283, z), (P[2][0] * 0.86, 0.080, z)], 0.0085, "pintura_roja", None, 6)
                tubo(pz, [(P[1][0] * 0.86, 0.312, z), (P[3][0] * 0.86, 0.080, z)], 0.0085, "pintura_roja", None, 6)
                disco(pz, (0, 0.188, z + 0.002), "z", 0.052, 0.014, "pintura_roja", None, 20, 0.004)
                cartel_red(pz, (0, 0.188, z + 0.0095), 0.044, "inflamable", 18)
        # tres manijas
        for zz in (-0.045, 0, 0.045):
            tubo(pz, codo([(-0.135, 0.395, zz), (-0.125, 0.452, zz), (0.045, 0.452, zz), (0.060, 0.40, zz)], 0.03, 4), 0.0095, "pintura_roja", "d8d0c8", 8)
        caja(pz, (-0.040, 0.452, 0), (0.05, 0.008, 0.10), "pintura_roja", None, 0.002)
        # boca con tapa a presión
        with mover(0.142, 0.366, 0, rz=-48):
            rev(pz, (0, -0.01, 0), "y", [(0.030, 0), (0.030, 0.026), (0.034, 0.028), (0.034, 0.040), (0.026, 0.050), (0, 0.052)], "metal", "b5aea0", 16)
            caja(pz, (0, 0.046, 0), (0.020, 0.008, 0.088), "metal", None, 0.002)
            for zz in (-0.042, 0.042):
                caja(pz, (0, 0.022, zz), (0.014, 0.05, 0.006), "metal", None, 0.001)
            caja(pz, (-0.026, 0.047, 0), (0.044, 0.005, 0.030), "metal", None, 0.0015)


def bidon_plastico(pz, tinte="c23a1e"):
    """Bidón de plástico con pico negro. 0,30 x 0,37 x 0,19."""
    with detalle(0.5):
        ini = len(pz.v)
        sec = [(0.0, 0.255, 0.165, 0.035), (0.006, 0.275, 0.182, 0.045), (0.02, 0.285, 0.190, 0.05), (0.085, 0.285, 0.190, 0.05), (0.092, 0.277, 0.182, 0.05),
               (0.100, 0.277, 0.182, 0.05), (0.107, 0.285, 0.190, 0.05), (0.200, 0.285, 0.190, 0.05), (0.225, 0.270, 0.180, 0.055),
               (0.245, 0.225, 0.145, 0.055), (0.252, 0.18, 0.11, 0.05)]
        e, ou, ov = T._esc("plastico"), T.rng.random(), T.rng.random()
        ani = []
        for (y, w, d, r) in sec:
            c = redondeo(w, d, min(r, d / 2 - 0.001), 4)
            ani.append([pz.vert((x, y, -z)) for (x, z) in c])
        n = len(ani[0])
        tin = T.lin(tinte)
        for i in range(len(ani) - 1):
            for k in range(n):
                q = (k + 1) % n
                pz.cara([ani[i][k], ani[i][q], ani[i + 1][q], ani[i + 1][k]], "plastico",
                        [(ou + a / n * 0.9 / e, ov + sec[b][0] / e) for (a, b) in ((k, i), (k + 1, i), (k + 1, i + 1), (k, i + 1))], tin)
        pz.cara(list(ani[0])[::-1], "plastico", [(0, 0)] * n, tin)
        pz.cara(ani[-1], "plastico", [(ou, ov)] * n, tin)
        abollar(pz, ini, (-0.12, 0.05, 0.11), 0.09, (0.012, 0, -0.020))
        # asa, boca, pico y respiradero
        tubo(pz, codo([(-0.095, 0.235, 0), (-0.10, 0.315, 0), (0.035, 0.322, 0), (0.045, 0.245, 0)], 0.05, 5), 0.0165, "plastico", tinte, 10, True, (0.85, 1.15))
        rev(pz, (0.088, 0.238, 0), "y", [(0.030, 0), (0.030, 0.020), (0.027, 0.022), (0.027, 0.03)], "plastico", tinte, 14)
        rev(pz, (0.088, 0.256, 0), "y", [(0.034, 0), (0.034, 0.024), (0.030, 0.028), (0.018, 0.030), (0.016, 0.034)], "goma", None, 14)
        tubo(pz, codo([(0.088, 0.28, 0), (0.092, 0.32, 0), (0.165, 0.372, 0)], 0.04, 4), [0.016, 0.0155, 0.015, 0.0145, 0.014, 0.0135, 0.012], "goma", None, 10)
        rev(pz, (0.158, 0.367, 0), (0.815, 0.58, 0), [(0.0145, 0), (0.0145, 0.018), (0.010, 0.022), (0, 0.022)], "plastico", "d8a81c", 10)
        rev(pz, (-0.105, 0.236, 0.035), "y", [(0.012, 0), (0.012, 0.014), (0, 0.016)], "goma", None, 8)
        for s in (0, 180):
            with mover(ry=s):
                cartel(pz, (0.02, 0.152, 0.0958), 0.085, 0.085, "nafta" if s == 0 else "inflamable")


def molino(pz, aspas_pz=None):
    """Molino de campo de 7,2 m al eje. Rueda de 18 palas (radio 1,35), mira a +Z."""
    H = 7.0
    b, t = 0.95, 0.16

    def L(y, sx, sz):
        k = y / H
        w = b + (t - b) * k
        return Vector((sx * w, y, sz * w))
    esq = [(-1, -1), (1, -1), (1, 1), (-1, 1)]

    def hierro(p, q, a=0.045, g=0.006, mat="galvanizado"):
        """Perfil L entre dos puntos."""
        p, q = Vector(p), Vector(q)
        d = q - p
        m = Matrix.Translation((p + q) / 2) @ d.to_track_quat("Y", "Z").to_matrix().to_4x4()
        T.PILA.append(T.PILA[-1] @ m)
        caja(pz, (a / 2, 0, 0), (a, d.length, g), mat, None, 0, 2.0)
        caja(pz, (0, 0, a / 2), (g, d.length, a), mat, None, 0, 2.0)
        T.PILA.pop()
    niv = [0.35, 1.75, 3.0, 4.1, 5.05, 5.85, 6.5]
    for (sx, sz) in esq:
        tubo(pz, [L(0, sx, sz), L(H, sx, sz)], 0.028, "galvanizado", None, 6)
        with mover(sx * b, 0, sz * b):
            caja(pz, (0, 0.06, 0), (0.36, 0.14, 0.36), "hormigon", None, 0.02)
            caja(pz, (0, 0.14, 0), (0.16, 0.02, 0.16), "oxido", None, 0.003)
    for i, y in enumerate(niv):
        for k in range(4):
            a, c = esq[k], esq[(k + 1) % 4]
            hierro(L(y, *a), L(y, *c), 0.04 if y < 5 else 0.03)
            if i < len(niv) - 1:
                y2 = niv[i + 1]
                if not (i == 1 and k == 2):             # una riostra que ya no está
                    tubo(pz, [L(y, *a), L(y2, *c)], 0.009, "oxido", None, 5, False)
                tubo(pz, [L(y, *c), L(y2, *a)], 0.009, "oxido", None, 5, False)
                m = (L(y, *a) + L(y2, *c) + L(y, *c) + L(y2, *a)) / 4
                disco(pz, m, (m.x, 0, m.z), 0.028, 0.014, "oxido", None, 8)
    # escalera (cara +X)
    for s in (-0.17, 0.17):
        tubo(pz, [L(0.3, 1, 0) + Vector((0.05, 0, s)), L(6.3, 1, 0) + Vector((0.05, 0, s))], 0.013, "galvanizado", None, 6)
    for k in range(19):
        y = 0.55 + k * 0.31
        q = L(y, 1, 0) + Vector((0.05, 0, 0))
        tubo(pz, [q + Vector((0, 0, -0.17)), q + Vector((0, 0.06 if k == 6 else 0, 0.17))], 0.009, "oxido", None, 5, False)
    # plataforma de madera
    for k in range(5):
        for s in (-1, 1):
            if s == 1 and k == 3:
                continue
            caja(pz, (s * (0.30 + 0.0), 6.08, -0.42 + k * 0.21), (0.30, 0.03, 0.17), "madera", None, 0.004, 2, "x")
    for z in (-0.46, 0.46):
        hierro((-0.5, 6.05, z), (0.5, 6.05, z), 0.04)
    # caja de engranajes, eje, generador y cola
    tubo(pz, [(0, H - 0.6, 0), (0, H + 0.02, 0)], 0.07, "galvanizado", None, 12)
    hub = Vector((0, 7.2, 0.42))
    with mover(0, 7.2, 0):
        extruir(pz, redondeo(0.24, 0.30, 0.06, 4), -0.24, 0.22, "pintura_roja", None, 0.03, 2)
        disco(pz, (0, -0.17, 0), "y", 0.13, 0.05, "metal", None, 16)
        tubo(pz, [(0, 0, 0.2), (0, 0, 0.36)], 0.045, "metal", "8a867e", 10)
        rev(pz, (0, 0.0, -0.50), "z", [(0, 0), (0.07, 0), (0.095, 0.03), (0.095, 0.25), (0.08, 0.28), (0, 0.28)], "metal", "6d8a86", 16)
        for k in range(8):
            a = 2 * math.pi * k / 8
            caja(pz, (0.097 * math.cos(a), 0.097 * math.sin(a), -0.36), (0.02, 0.02, 0.2), "metal", "6d8a86", 0)
        # cola
        for (y0, y1) in ((0.08, 0.26), (-0.08, -0.26)):
            tubo(pz, [(0, y0, -0.2), (0, y1, -1.75)], 0.014, "galvanizado", None, 6)
        tubo(pz, [(0, 0.17, -1.0), (0, -0.17, -1.0)], 0.010, "galvanizado", None, 5)
        with mover(0, 0, -1.2, ry=90, rz=3):
            con = [(0.0, -0.24), (0.95, -0.42), (1.12, -0.20), (0.98, 0.0), (1.12, 0.20), (0.95, 0.42), (0.0, 0.24)]
            extruir(pz, con, -0.004, 0.004, "pintura_crema", None, 0.001)
            for s in (0, 180):
                with mover(0.46, 0, 0, ry=s):
                    cartel(pz, (0, 0, 0.006), 0.80, 0.275, "earl")
    # varilla central, cable y tablero abajo
    tubo(pz, [(0, 0.9, 0), (0, 6.4, 0)], 0.014, "oxido", None, 6)
    caja(pz, (0, 0.10, 0), (0.5, 0.20, 0.5), "hormigon", None, 0.02)
    tubo(pz, [(0, 0.2, 0), (0, 0.95, 0)], 0.055, "oxido", None, 12)
    disco(pz, (0, 0.92, 0), "y", 0.085, 0.06, "oxido", None, 12)
    p = [L(6.4, -1, 1), L(4, -1, 1), L(1.45, -1, 1)]
    tubo(pz, [q + Vector((-0.02, 0, 0.03)) for q in p], 0.011, "goma", None, 6)
    q = L(1.25, -1, 1)
    with mover(q.x + 0.12, q.y, q.z + 0.06):
        caja(pz, (0, 0, 0), (0.34, 0.44, 0.17), "pintura_crema", "a8aaa4", 0.012)
        caja(pz, (0, 0, 0.090), (0.29, 0.39, 0.014), "pintura_crema", "bcbeb6", 0.006)
        cartel(pz, (0, 0.05, 0.0985), 0.16, 0.16, "corriente")
        caja(pz, (0.115, -0.03, 0.10), (0.02, 0.06, 0.02), "metal", None, 0.003)
        tubo(pz, codo([(0.05, -0.2, 0), (0.05, -0.75, 0.0), (0.05, -1.2, 0.05)], 0.05), 0.014, "metal", "8a867e", 7)
    # rueda
    ap = aspas_pz or pieza("aspas", T.PILA[-1] @ hub)
    with mover(*hub):
        rev(ap, (0, 0, 0), "z", [(0, 0.10), (0.05, 0.09), (0.075, 0.05), (0.075, -0.06), (0, -0.07)], "pintura_roja", None, 14)
        N = 18
        for (r, z) in ((0.62, 0.0), (1.12, -0.03)):
            pts = [(r * math.cos(2 * math.pi * k / 36), r * math.sin(2 * math.pi * k / 36), z) for k in range(37)]
            tubo(ap, pts, 0.011, "galvanizado", None, 5, False)
        for k in range(6):
            a = 2 * math.pi * k / 6 + 0.17
            c, s = math.cos(a), math.sin(a)
            tubo(ap, [(0.05 * c, 0.05 * s, 0.03), (1.12 * c, 1.12 * s, -0.03)], 0.012, "galvanizado", None, 6)
            tubo(ap, [(0.05 * c, 0.05 * s, -0.05), (0.62 * c, 0.62 * s, 0)], 0.008, "galvanizado", None, 5)
        for k in range(N):
            if k == 7:
                continue                                   # pala arrancada
            tor = 26 if k == 12 else 0
            with mover(rz=360 / N * k):
                # pala: chapa curva con torsión, dos caras
                fil = []
                for (r, w) in ((0.50, 0.075), (0.8, 0.115), (1.08, 0.15), (1.35, 0.18)):
                    fila = []
                    for j in range(5):
                        q = j / 4 - 0.5
                        ang = math.radians(34 + tor * (r - 0.5))
                        x = q * 2 * w
                        hun = 0.10 * w * (1 - (2 * q) ** 2) * 2
                        fila.append(Vector((r - (0.03 if tor and r > 1.3 else 0), x * math.cos(ang) - hun * math.sin(ang), x * math.sin(ang) + hun * math.cos(ang) - 0.01)))
                    fil.append(fila)
                mat = "pintura_roja" if k % 6 == 0 else "galvanizado"
                e, ou, ov = T._esc(mat), T.rng.random(), T.rng.random()
                for lado in (1, -1):
                    g = [[ap.vert(p_ + Vector((0, 0, 0.002 * lado))) for p_ in fila] for fila in fil]
                    for i in range(3):
                        for j in range(4):
                            idx = [g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1]]
                            uv = [(ou + j2 * 0.08 / e, ov + i2 * 0.28 / e) for (i2, j2) in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))]
                            if lado < 0:
                                idx.reverse()
                                uv.reverse()
                            ap.cara(idx, mat, uv)


def panel(pz, w, h, g=0.035, rota=False):
    """Un panel solar acostado en XY, mirando a +Z, centro en el origen."""
    cartel_celda(pz, w - 0.03, h - 0.03, g / 2 - 0.004, rota)
    caja(pz, (0, 0, -0.006), (w - 0.02, h - 0.02, 0.008), "plastico", "c8c6bf", 0)
    for s in (-1, 1):
        caja(pz, (s * (w / 2 - 0.0125), 0, 0), (0.025, h, g), "metal", "c8c8c4", 0.003, 3)
        caja(pz, (0, s * (h / 2 - 0.0125), 0), (w - 0.05, 0.025, g), "metal", "c8c8c4", 0.003, 3)
    caja(pz, (0, h * 0.36, -0.022), (0.12, 0.09, 0.025), "goma", None, 0.004)


def cartel_celda(pz, w, h, z, rota=False):
    n, m = 2, 3
    g = [[pz.vert((w * (i / n - 0.5), h * (j / m - 0.5), z)) for i in range(n + 1)] for j in range(m + 1)]
    for j in range(m):
        for i in range(n):
            pz.cara([g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]], "celda_rota" if rota else "celda_solar",
                    [(i / n, j / m), ((i + 1) / n, j / m), ((i + 1) / n, (j + 1) / m), (i / n, (j + 1) / m)])


def panel_solar_techo(pz):
    """Seis paneles (3 x 2) inclinados 28° mirando a +Z. 2,75 x 1,5 x 2,55 m."""
    W, H, ang = 0.86, 1.36, 28
    a = math.radians(ang)
    y0, z0 = 0.22, 1.26
    with mover(0, y0, z0, rx=-(90 - ang)):
        for i in range(3):
            for j in range(2):
                tor = (i == 2 and j == 1)
                with mover((i - 1) * (W + 0.025), H / 2 + j * (H + 0.025), 0.06, rz=2.2 if tor else 0, rx=1.6 if tor else 0):
                    panel(pz, W, H, rota=(i, j) in ((0, 0), (2, 1)))
        for y in (0.30, 1.06, 1.69, 2.45):
            caja(pz, (0, y, 0.022), (2.72, 0.04, 0.04), "metal", "b8b8b4", 0.003, 3)
        for x in (-1.0, 0, 1.0):
            caja(pz, (x, 1.37, -0.022), (0.05, 2.70, 0.05), "galvanizado", None, 0.004, 3)
        for x in (-0.4425, 0.4425):                    # grapas entre paneles
            for y in (0.30, 1.06, 1.69, 2.45):
                caja(pz, (x, y, 0.080), (0.045, 0.05, 0.008), "metal", None, 0.002)
                tornillo(pz, (x, y, 0.084), "z", 0.008)
    dy, dz = math.sin(a), -math.cos(a)

    def P(s):
        return Vector((0, y0 - 0.03 + s * dy, z0 + s * dz))
    for x in (-1.0, 0, 1.0):
        X = Vector((x, 0, 0))
        for s in (0.12, 2.58):
            q = P(s) + X
            tubo(pz, [q, (q.x, 0.02, q.z)], 0.022, "galvanizado", None, 8)
            caja(pz, (q.x, 0.012, q.z), (0.16, 0.024, 0.16), "galvanizado", None, 0.004)
            for (u, w) in ((-0.055, -0.055), (0.055, 0.055), (-0.055, 0.055), (0.055, -0.055)):
                tornillo(pz, (q.x + u, 0.024, q.z + w), "y", 0.010)
        q, r = P(1.35) + X, P(2.58) + X
        tubo(pz, [q, (r.x, 0.06, r.z)], 0.016, "galvanizado", None, 6)
        caja(pz, (x, 0.035, (P(0.12).z + P(2.58).z) / 2), (0.05, 0.035, 2.2), "galvanizado", None, 0.004, 3)
    r = P(2.58)
    tubo(pz, [(-1.0, 0.08, r.z), (0, r.y - 0.04, r.z)], 0.012, "oxido", None, 6)
    tubo(pz, [(1.0, 0.08, r.z), (0, r.y - 0.04, r.z)], 0.012, "oxido", None, 6)
    # inversor y cables
    with mover(0.5, 0.62, r.z - 0.05, ry=180):
        caja(pz, (0, 0, 0), (0.36, 0.46, 0.14), "pintura_crema", "d0d0c8", 0.015)
        caja(pz, (0, 0.12, 0.074), (0.20, 0.09, 0.008), "goma", None, 0.002)
        cartel(pz, (0, -0.07, 0.0715), 0.13, 0.13, "corriente")
        for k in range(7):
            caja(pz, (-0.15 + k * 0.05, 0.24, 0), (0.008, 0.03, 0.11), "metal", "8a867e", 0)
    caja(pz, (0.5, 0.62, r.z), (1.0, 0.04, 0.03), "galvanizado", None, 0.003)
    for x in (-0.86, 0, 0.86):
        tubo(pz, curva((x, r.y - 0.05, r.z + 0.05), (x, r.y - 0.45, r.z + 0.10), (0.45, 0.85, r.z + 0.16), (0.42 + x * 0.05, 0.40, r.z - 0.04), 10), 0.007, "goma", None, 5)


def panel_portatil(pz):
    """Panel plegable de camping: tres hojas en biombo con patas. 1,55 x 0,62 x 0,55 m, mira a +Z."""
    with detalle(0.6):
        W, H = 0.50, 0.62
        with mover(0, 0.012, 0.20, rx=-38):
            for i, (x, z, ry) in enumerate(((-0.506, 0.045, 11), (0, 0.0, 0), (0.506, 0.045, -11))):
                with mover(x, H / 2, z, ry=ry):
                    with mover():
                        extruir(pz, redondeo(W, H, 0.025, 3), -0.012, 0.008, "plastico", "3c4038", 0.004)
                    cartel_celda(pz, W - 0.06, H - 0.07, 0.0092, i == 2)
                    for (u, v) in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                        rev(pz, (u * (W / 2 - 0.017), v * (H / 2 - 0.017), 0.008), "z", [(0.010, 0), (0.009, 0.003), (0.005, 0.002)], "metal", None, 8)
            tubo(pz, codo([(-0.08, H - 0.01, -0.002), (-0.07, H + 0.055, -0.002), (0.07, H + 0.055, -0.002), (0.08, H - 0.01, -0.002)], 0.03, 4), 0.009, "plastico", "3c4038", 7, True, (1, 1))
            caja(pz, (0, 0.16, -0.032), (0.16, 0.10, 0.04), "goma", None, 0.006)
            for k in range(2):
                caja(pz, (-0.035 + k * 0.07, 0.108, -0.032), (0.03, 0.004, 0.014), "metal", None, 0)
        # patas de alambre
        for x in (-0.55, 0, 0.55):
            yb, zb = 0.012 + math.cos(math.radians(38)) * 0.46, 0.20 - math.sin(math.radians(38)) * 0.46 + (0.02 if x else -0.01)
            tubo(pz, codo([(x - 0.07, yb, zb - 0.012), (x - 0.09, 0.008, -0.34), (x + 0.09, 0.008, -0.34), (x + 0.07, yb, zb - 0.012)], 0.03, 3), 0.006, "metal", "a8a49a", 6)
        tubo(pz, [(0, 0.14, 0.04), (0.02, 0.015, -0.05), (0.12, 0.009, -0.16), (0.30, 0.009, -0.20), (0.42, 0.009, -0.12), (0.36, 0.009, -0.02), (0.22, 0.009, -0.05),
                  (0.24, 0.009, -0.17), (0.40, 0.012, -0.25), (0.58, 0.010, -0.24)], 0.006, "goma", None, 6)
        caja(pz, (0.62, 0.014, -0.24), (0.075, 0.022, 0.035), "plastico", "c9781c", 0.005)


def _toma(pz, y, z):
    """Toma de corriente de dos patas y tierra."""
    con = [(0.0168 * math.cos(math.radians(a)), max(-0.0135, min(0.0135, 0.0168 * math.sin(math.radians(a)))) + y) for a in range(0, 360, 18)]
    extruir(pz, con, z - 0.002, z + 0.0035, "plastico", "d9d0b8", 0.0008)
    for x in (-0.0063, 0.0063):
        caja(pz, (x, y + 0.0035, z + 0.0033), (0.0021, 0.0085 if x < 0 else 0.007, 0.001), "goma", None, 0)
    rev(pz, (0, y - 0.0075, z + 0.0028), "z", [(0.0026, 0), (0.0026, 0.001), (0, 0.001)], "goma", None, 8)


def enchufe_interior(pz):
    """Tapa con dos tomas. 0,078 x 0,122. Origen en la pared."""
    with detalle(0.16):
        with mover(rz=-2.5):
            extruir(pz, redondeo(0.078, 0.122, 0.006, 3), 0, 0.0062, "plastico", "cfc4a6", 0.0028, 2)
            for y in (0.0195, -0.0195):
                _toma(pz, y, 0.006)
            tornillo(pz, (0, 0, 0.0060), "z", 0.0035)
            caja(pz, (0, 0, 0.0082), (0.0055, 0.0009, 0.0006), "goma", None, 0)


def enchufe_pared(pz):
    """Toma exterior con tapa levantada y caño. 0,14 x 0,62 x 0,13. Origen en la pared, centro de la caja."""
    with detalle(0.3):
        extruir(pz, redondeo(0.120, 0.160, 0.012, 3), 0, 0.050, "galvanizado", "c4c6c0", 0.004, 2)
        extruir(pz, redondeo(0.128, 0.168, 0.012, 3), 0.044, 0.053, "galvanizado", "d4d6d0", 0.002)
        extruir(pz, redondeo(0.074, 0.112, 0.006, 3), 0.050, 0.057, "plastico", "b8b09a", 0.0015)
        for y in (0.0195, -0.0195):
            _toma(pz, y, 0.057)
        tornillo(pz, (0, 0, 0.057), "z", 0.0035)
        for (x, y) in ((-0.052, 0.07), (0.052, 0.07), (-0.052, -0.07), (0.052, -0.07)):
            tornillo(pz, (x, y, 0.053), "z", 0.0045, "metal", "b0683a")
        # tapa con bisagra arriba, abierta
        tubo(pz, [(-0.05, 0.086, 0.056), (0.05, 0.086, 0.056)], 0.0045, "metal", None, 8)
        with mover(0, 0.088, 0.058, rx=-118):
            extruir(pz, redondeo(0.118, 0.158, 0.012, 3, 0, -0.082), 0.000, 0.004, "galvanizado", "d4d6d0", 0.001)
            for (c, t) in (((0, -0.159, -0.009), (0.110, 0.004, 0.022)), ((-0.057, -0.082, -0.009), (0.004, 0.146, 0.022)), ((0.057, -0.082, -0.009), (0.004, 0.146, 0.022))):
                caja(pz, c, t, "galvanizado", "d4d6d0", 0.001)
            cartel(pz, (0, -0.082, 0.0045), 0.075, 0.075, "corriente")
        # caño con uniones y grampas
        disco(pz, (0, 0.092, 0.024), "y", 0.018, 0.022, "metal", None, 10)
        tubo(pz, [(0, 0.09, 0.024), (0, 0.44, 0.024)], 0.0115, "galvanizado", None, 10)
        for y in (0.20, 0.40):
            caja(pz, (0, y, 0.004), (0.062, 0.018, 0.004), "metal", "b0683a", 0.001)
            rev(pz, (0, y - 0.009, 0.024), "y", [(0.0135, 0), (0.0135, 0.018)], "metal", "b0683a", 10)
            for x in (-0.024, 0.024):
                tornillo(pz, (x, y, 0.006), "z", 0.0045)


def cargador_pared(pz):
    """Cargador de auto eléctrico. 0,46 x 1,1 x 0,2. Origen en la pared, centro de la caja."""
    with detalle(0.55):
        extruir(pz, redondeo(0.26, 0.42, 0.02, 3), 0, 0.022, "metal", "77756f", 0.003)
        extruir(pz, redondeo(0.30, 0.44, 0.065, 6), 0.020, 0.130, "plastico", "e4e2da", 0.022, 3)
        extruir(pz, redondeo(0.232, 0.30, 0.04, 5, 0, 0.032), 0.128, 0.136, "plastico", "26282a", 0.003)
        cartel(pz, (0, 0.045, 0.1368), 0.165, 0.165, "cargador")
        caja(pz, (0, 0.155, 0.136), (0.13, 0.012, 0.004), "lampara", (0.12, 0.5, 0.42), 0.001)
        for k in range(3):
            disco(pz, (-0.035 + k * 0.035, -0.078, 0.137), "z", 0.006, 0.005, "lampara", (0.15, 0.5, 0.2) if k == 0 else (0.3, 0.12, 0.08), 8)
        cartel(pz, (0.0, -0.158, 0.1312), 0.062, 0.062, "corriente")
        # caño que baja de arriba
        disco(pz, (0, 0.225, 0.062), "y", 0.026, 0.03, "metal", None, 12)
        tubo(pz, codo([(0, 0.22, 0.062), (0, 0.30, 0.062), (0, 0.36, 0.022), (0, 0.55, 0.022)], 0.05, 4), 0.014, "galvanizado", None, 10)
        # gancho y manguera enrollada
        with mover(0, -0.30, 0):
            caja(pz, (0, 0.02, 0.008), (0.10, 0.14, 0.016), "metal", "5f5d58", 0.003)
            tubo(pz, codo([(0, 0.04, 0.01), (0, 0.04, 0.12), (0, 0.085, 0.135)], 0.02, 3), 0.013, "metal", "5f5d58", 8)
        tubo(pz, [(0.08, -0.205, 0.075), (0.08, -0.235, 0.075)], 0.017, "goma", None, 10)
        pts = [Vector((0.08, -0.22, 0.075))]
        vueltas, n = 3.55, 84
        for k in range(n + 1):
            t = k / n
            a = math.radians(65) - 2 * math.pi * vueltas * t
            r = 0.185 + 0.016 * math.sin(k * 0.31)
            x, y = r * math.cos(a), r * 1.16 * math.sin(a)
            pts.append(Vector((x, -0.455 + y, 0.045 + 0.055 * t + 0.010 * math.sin(k * 0.45))))
        fin = pts[-1]
        pts += curva(fin, fin + Vector((-0.07, 0.10, 0.02)), (-0.235, -0.30, 0.10), (-0.205, -0.155, 0.085), 7)[1:]
        tubo(pz, pts, 0.0105, "goma", None, 7)
        # soporte y conector
        caja(pz, (-0.180, -0.03, 0.055), (0.075, 0.12, 0.09), "plastico", "2c2d2e", 0.012)
        with mover(-0.205, -0.02, 0.095, ry=0):
            tubo(pz, [(0, -0.14, -0.01), (0, -0.10, 0.0), (0, -0.02, 0.014), (0, 0.035, 0.012)], [0.015, 0.021, 0.021, 0.026], "plastico", "26282a", 12)
            tubo(pz, codo([(0, 0.02, 0.01), (0, 0.075, 0.008), (0, 0.082, -0.05)], 0.035, 4), 0.030, "plastico", "26282a", 14)
            disco(pz, (0, 0.082, -0.052), "z", 0.036, 0.02, "plastico", "1f7f7c", 16)
            caja(pz, (0, 0.118, 0.0), (0.018, 0.012, 0.045), "plastico", "c9781c", 0.003)


def bateria_auto(pz):
    """Batería de 12 V. 0,27 x 0,21 x 0,18."""
    with detalle(0.4):
        caja(pz, (0, 0.076, 0), (0.255, 0.152, 0.168), "plastico", "33322f", 0.006)
        caja(pz, (0, 0.008, 0), (0.268, 0.016, 0.176), "plastico", "33322f", 0.004)
        for k in range(9):
            for s in (-1, 1):
                caja(pz, (-0.108 + k * 0.027, 0.075, s * 0.0845), (0.006, 0.12, 0.005), "plastico", "33322f", 0.001)
        caja(pz, (0, 0.165, 0), (0.264, 0.030, 0.176), "plastico", "a82a1c", 0.006)
        caja(pz, (0, 0.183, 0.030), (0.200, 0.010, 0.075), "plastico", "8c2418", 0.004)
        for k in range(6):
            disco(pz, (-0.080 + k * 0.032, 0.190, 0.030), "y", 0.0115, 0.008, "plastico", "26241f", 10)
            caja(pz, (-0.080 + k * 0.032, 0.1945, 0.030), (0.014, 0.002, 0.003), "goma", None, 0)
        extruir(pz, redondeo(0.150, 0.118, 0.006, 2, 0, 0.078), 0.080, 0.0885, "plastico", "33322f", 0.001)
        cartel(pz, (0, 0.078, 0.0892), 0.142, 0.110, "bateria")
        with mover(ry=180):
            extruir(pz, redondeo(0.150, 0.118, 0.006, 2, 0, 0.078), 0.080, 0.0885, "plastico", "33322f", 0.001)
            cartel(pz, (0, 0.078, 0.0892), 0.110, 0.110, "inflamable")
        for (x, tin) in ((-0.098, "c23a1e"), (0.098, "26241f")):
            with mover(x, 0.18, -0.052):
                disco(pz, (0, 0.003, 0), "y", 0.021, 0.008, "plastico", tin, 14)
                rev(pz, (0, 0.004, 0), "y", [(0.0105, 0), (0.0088, 0.022), (0.0070, 0.024), (0, 0.024)], "metal", "b8b6ae", 12)
        # borne con sulfato y mordaza con cable cortado
        with mover(-0.098, 0.193, -0.052):
            disco(pz, (0, 0, 0), "y", 0.017, 0.013, "metal", "8a867e", 12)
            caja(pz, (0.022, 0, 0), (0.024, 0.012, 0.014), "metal", "8a867e", 0.002)
            tubo(pz, [(0.022, 0, -0.013), (0.022, 0, 0.013)], 0.003, "metal", None, 6)
            tubo(pz, curva((-0.012, 0, 0), (-0.04, 0.005, 0), (-0.06, 0.05, 0.01), (-0.035, 0.07, 0.035), 7), 0.0065, "plastico", "b02a1c", 7)
            tubo(pz, [(-0.035, 0.07, 0.035), (-0.025, 0.074, 0.045)], [0.0045, 0.0055], "metal", "c98a52", 6)
            for k in range(9):
                a = k * 2.4
                r = 0.012 + 0.0016 * (k % 4)
                bola(pz, (r * math.cos(a), -0.008 + 0.0017 * (k % 5), r * math.sin(a)), 0.0042 + 0.0012 * (k % 3), "plastico", "a9d0bc", 6, 4)
        # manija
        for z in (-0.020,):
            tubo(pz, codo([(-0.122, 0.176, z), (-0.112, 0.206, z), (0.112, 0.206, z), (0.122, 0.176, z)], 0.02, 3), 0.0045, "plastico", "26241f", 6, True, (0.7, 1.7))


def _llave(pz, L=0.20, w=0.017, mat="metal", tinte=None):
    """Llave combinada acostada en XZ a lo largo de X (0,004 de alto)."""
    with mover(rx=-90):
        con = [(-L / 2 + 0.016, w * 0.32), (L / 2 - 0.016, w * 0.32)]
        # boca abierta en +X
        cx, r = L / 2 - 0.004, w * 0.82
        for g in (150, 115, 80, 45, 20):
            a = math.radians(g)
            con.append((cx + r * math.cos(a), r * math.sin(a)))
        con += [(cx + r * 0.95, w * 0.30), (cx - r * 0.1, w * 0.28), (cx - r * 0.1, -w * 0.28), (cx + r * 0.95, -w * 0.30)]
        for g in (-20, -45, -80, -115, -150):
            a = math.radians(g)
            con.append((cx + r * math.cos(a), r * math.sin(a)))
        con += [(L / 2 - 0.016, -w * 0.32), (-L / 2 + 0.016, -w * 0.32)]
        extruir(pz, con, 0, 0.005, mat, tinte, 0.001)
        rev(pz, (-L / 2 + 0.004, 0, 0), "z", [(w * 0.45, 0), (w * 0.78, 0), (w * 0.78, 0.006), (w * 0.45, 0.006), (w * 0.45, 0)], mat, tinte, 14)


def destornillador(pz, tinte="d8a81c", L=0.2):
    """Destornillador acostado a lo largo de X."""
    rev(pz, (-L / 2, 0, 0), "x", [(0, 0), (0.009, 0.002), (0.0125, 0.012), (0.0115, 0.05), (0.0125, 0.075), (0.007, 0.088), (0.0065, 0.095)], "plastico", tinte, 8)
    tubo(pz, [(-L / 2 + 0.09, 0, 0), (L / 2 - 0.012, 0, 0)], 0.0034, "metal", None, 7)
    caja(pz, (L / 2 - 0.006, 0, 0), (0.014, 0.0018, 0.008), "metal", None, 0)


def martillo(pz):
    """Martillo de uña a lo largo de X."""
    tubo(pz, [(-0.16, 0, 0), (-0.13, 0, 0), (-0.05, 0, 0), (0.12, 0, 0)], [0.0125, 0.0135, 0.0105, 0.009], "madera", None, 9, True, (1.25, 0.85))
    tubo(pz, [(0.115, 0, -0.048), (0.115, 0, -0.036), (0.115, 0, -0.03), (0.115, 0, 0.015)], [0.0145, 0.0145, 0.010, 0.012], "metal", "8d8a84", 10)
    for s in (-1, 1):
        tubo(pz, [(0.115 + s * 0.004, 0, 0.012), (0.110 + s * 0.006, 0, 0.045), (0.095 + s * 0.008, 0, 0.075)], [0.009, 0.0065, 0.002], "metal", "8d8a84", 6)


def kit_mecanico(pz):
    """Caja de herramientas de chapa, abierta y con herramientas. 0,50 x 0,42 x 0,40."""
    with detalle(0.55):
        W, D, H, g = 0.48, 0.22, 0.17, 0.006
        caja(pz, (0, g / 2 + 0.006, 0), (W, g, D), "pintura_roja", None, 0.001)
        for s in (-1, 1):
            caja(pz, (0, H / 2 + 0.006, s * (D / 2 - g / 2)), (W, H, g), "pintura_roja", None, 0.002, 0.3)
            caja(pz, (s * (W / 2 - g / 2), H / 2 + 0.006, 0), (g, H, D - 2 * g), "pintura_roja", None, 0.002, 0.3)
            tubo(pz, [(-W / 2, H + 0.006, s * (D / 2 - 0.003)), (W / 2, H + 0.006, s * (D / 2 - 0.003))], 0.0055, "pintura_roja", None, 8)
            tubo(pz, [(s * (W / 2 - 0.003), H + 0.006, -D / 2), (s * (W / 2 - 0.003), H + 0.006, D / 2)], 0.0055, "pintura_roja", None, 8)
            for z in (-0.085, 0.085):
                caja(pz, (s * 0.2, 0.004, z), (0.03, 0.010, 0.03), "goma", None, 0.002)
            for (x) in (-W / 2 + 0.004, W / 2 - 0.004):
                caja(pz, (x, 0.09, s * (D / 2 - 0.004)), (0.022, 0.15, 0.014), "metal", "9a968e", 0.003)
        # frente: etiqueta y dos cierres
        cartel(pz, (0, 0.088, D / 2 + 0.0012), 0.30, 0.1125, "herramientas")
        for x in (-0.19, 0.19):
            caja(pz, (x, 0.140, D / 2 + 0.004), (0.034, 0.045, 0.008), "metal", None, 0.002)
            caja(pz, (x, 0.158, D / 2 + 0.010), (0.024, 0.030, 0.005), "metal", "c8c4ba", 0.0015)
        # tapa abierta hacia atrás, con manija
        with mover(0, H + 0.008, -D / 2 - 0.004, rx=-108):
            caja(pz, (0, 0.036, D / 2), (W + 0.008, g, D + 0.008), "pintura_roja", None, 0.002, 0.3)
            for s in (-1, 1):
                caja(pz, (0, 0.018, D / 2 + s * (D / 2 + 0.001)), (W + 0.008, 0.04, g), "pintura_roja", None, 0.002)
                caja(pz, (s * (W / 2 + 0.001), 0.018, D / 2), (g, 0.04, D), "pintura_roja", None, 0.002)
                caja(pz, (s * 0.075, 0.043, D / 2), (0.022, 0.010, 0.034), "metal", None, 0.002)
            tubo(pz, codo([(-0.075, 0.046, D / 2), (-0.07, 0.076, D / 2), (0.07, 0.076, D / 2), (0.075, 0.046, D / 2)], 0.02, 3), 0.008, "goma", None, 8)
        for x in (-0.16, 0.16):
            tubo(pz, [(x - 0.025, H + 0.008, -D / 2 - 0.004), (x + 0.025, H + 0.008, -D / 2 - 0.004)], 0.006, "metal", None, 8)
        # bandeja con herramientas
        y = 0.134
        caja(pz, (0, y, 0), (W - 0.02, 0.004, D - 0.02), "metal", "77736b", 0)
        caja(pz, (0, y + 0.016, 0.012), (W - 0.02, 0.030, 0.003), "metal", "77736b", 0)
        with mover(-0.03, y + 0.006, 0.075, ry=3):
            _llave(pz, 0.26, 0.026)
        with mover(0.02, y + 0.008, 0.044, ry=-7):
            _llave(pz, 0.20, 0.021, tinte="b8b0a0")
        with mover(0.02, y + 0.020, 0.062, ry=6):
            destornillador(pz, "d8a81c", 0.24)
        with mover(-0.04, y + 0.018, -0.045, ry=4):
            martillo(pz)
        with mover(0.03, y + 0.040, -0.050, ry=-24, rz=6):
            destornillador(pz, "2a7a4a", 0.21)
        with mover(0.17, y + 0.022, -0.045, rx=90):
            rev(pz, (0, 0, 0), "z", [(0.026, -0.012), (0.042, -0.012), (0.042, 0.012), (0.026, 0.012), (0.026, -0.012)], "goma", None, 18)
        # trapo colgando
        n = 6
        for lado in (1, -1):
            g_ = [[pz.vert((-0.232 + 0.085 * i / n + 0.006 * math.sin(j), 0.19 + 0.004 * math.sin(i * 1.7) - (max(0, j - 2) * 0.026),
                            0.075 + 0.0225 * min(j, 2) + 0.006 * math.sin(i * 1.3) * (j > 2) + 0.003 * lado + (0.004 if j > 2 else 0))) for i in range(n + 1)] for j in range(6)]
            for j in range(5):
                for i in range(n):
                    idx = [g_[j][i], g_[j + 1][i], g_[j + 1][i + 1], g_[j][i + 1]]
                    pz.cara(idx if lado > 0 else idx[::-1], "plastico", [(i * .03, j * .05), (i * .03, j * .05 + .05), (i * .03 + .03, j * .05 + .05), (i * .03 + .03, j * .05)][::lado],
                            T.lin("8f8468" if (i // 2 + j) % 2 else "7a3a30"))


def engranaje(pz, r=0.07, g=0.022, dientes=18, mat="metal", tinte=None):
    """Engranaje acostado (eje Y), centro en el origen."""
    with mover(rx=-90):
        con = []
        for k in range(dientes):
            for (f, q) in ((0.0, 0.86), (0.22, 0.86), (0.34, 1.0), (0.62, 1.0), (0.74, 0.86)):
                a = 2 * math.pi * (k + f) / dientes
                con.append((r * q * math.cos(a), r * q * math.sin(a)))
        extruir(pz, con, -g / 2, g / 2, mat, tinte, 0.0015)
        for s in (-1, 1):
            rev(pz, (0, 0, s * (g / 2 - 0.001)), "z", [(r * 0.26, 0), (r * 0.26, 0.012 * s), (r * 0.42, 0.012 * s), (r * 0.44, 0)] , mat, tinte, 16)
            disco(pz, (0, 0, s * (g / 2 + 0.0002)), "z", r * 0.25, 0.001, "goma", None, 14)
            for k in range(5):
                a = 2 * math.pi * k / 5
                disco(pz, (r * 0.63 * math.cos(a), r * 0.63 * math.sin(a), s * (g / 2 + 0.0002)), "z", r * 0.12, 0.001, "goma", None, 10)


def pieza_motor(pz):
    """Pistón con biela, engranaje y bujía. 0,30 x 0,17 x 0,24."""
    with detalle(0.35):
        with mover(-0.055, 0.0515, 0.0, ry=24, rz=-90):
            # pistón (eje Y local)
            R = 0.050
            p = [(0, 0.045), (R - 0.004, 0.045), (R, 0.041)]
            for y in (0.033, 0.024, 0.015):
                p += [(R, y + 0.003), (R - 0.004, y + 0.0025), (R - 0.004, y - 0.0025), (R, y - 0.003)]
            p += [(R, -0.04), (R - 0.006, -0.043), (R - 0.008, -0.03), (0, -0.028)]
            rev(pz, (0, 0, 0), "y", p, "metal", "c4c2bc", 30)
            for y in (0.033, 0.024, 0.015):
                rev(pz, (0, y, 0), "y", [(R - 0.003, -0.0018), (R + 0.0008, -0.0018), (R + 0.0008, 0.0018), (R - 0.003, 0.0018)], "metal", "5c5a56", 30)
            disco(pz, (0, 0.0455, 0), "y", 0.034, 0.002, "plastico", "2b2622", 20)
            tubo(pz, [(0, -0.012, -0.0515), (0, -0.012, 0.0515)], 0.0125, "metal", "8d8a84", 14)
            # biela
            with mover(0, -0.012, 0, rz=1.5):
                con = [(0.012, -0.02), (0.017, -0.125), (-0.017, -0.125), (-0.012, -0.02)]
                extruir(pz, con, -0.008, 0.008, "metal", "a5a29b", 0.0025)
                extruir(pz, [(0.006, -0.035), (0.010, -0.112), (-0.010, -0.112), (-0.006, -0.035)], -0.0084, 0.0084, "metal", "6b6963", 0)
                rev(pz, (0, 0, -0.011), "z", [(0.0125, 0), (0.021, 0), (0.021, 0.022), (0.0125, 0.022)], "metal", "a5a29b", 18)
                rev(pz, (0, -0.150, -0.012), "z", [(0.026, 0), (0.037, 0), (0.037, 0.024), (0.026, 0.024), (0.026, 0)], "metal", "a5a29b", 24)
                rev(pz, (0, -0.150, -0.0125), "z", [(0.0235, 0), (0.0262, 0), (0.0262, 0.025), (0.0235, 0.025), (0.0235, 0)], "metal", "c9a45a", 24)
                for s in (-1, 1):
                    caja(pz, (s * 0.036, -0.150, 0), (0.018, 0.034, 0.018), "metal", "a5a29b", 0.003)
                    tubo(pz, [(s * 0.037, -0.128, 0), (s * 0.037, -0.178, 0)], 0.0048, "metal", "5c5a56", 7)
                    rev(pz, (s * 0.037, -0.176, 0), "y", [(0, -0.007), (0.0085, -0.007), (0.0085, 0.001), (0, 0.001)], "metal", "5c5a56", 6)
        with mover(0.075, 0.0145, 0.075, ry=10):
            engranaje(pz, 0.058, 0.018, 18, "metal", "9a8a72")
        with mover(0.095, 0.036, 0.070, ry=35, rx=14, rz=6):
            engranaje(pz, 0.036, 0.014, 13, "metal", "b9b5ab")
        # bujía
        with mover(-0.02, 0.0115, 0.105, ry=-12):
            rev(pz, (0, 0, 0), "x", [(0, -0.040), (0.004, -0.040), (0.004, -0.030), (0.007, -0.028), (0.0075, 0.0), (0.009, 0.002)], "plastico", "e8e4da", 10)
            rev(pz, (0, 0, 0), "x", [(0.0115, 0.0), (0.0115, 0.012)], "metal", None, 6)
            rev(pz, (0, 0, 0), "x", [(0, 0.0), (0.0115, 0.0)], "metal", None, 6)
            rev(pz, (0, 0, 0), "x", [(0.0115, 0.012), (0.007, 0.014), (0.007, 0.034), (0.002, 0.034), (0.0015, 0.040), (0, 0.040)], "metal", "b0a89a", 10)
            tubo(pz, [(0.034, 0.006, 0), (0.043, 0.005, 0), (0.044, 0, 0)], 0.0014, "metal", None, 5)


def rueda_auxilio(pz, seg=40):
    """Rueda de auxilio acostada. Diámetro 0,64, ancho 0,2."""
    R, w = 0.32, 0.098
    con = []
    # perfil del neumático (radio, y)
    p = [(0.198, -0.078), (0.205, -0.090), (0.235, -0.100), (0.275, -0.099), (0.300, -0.090), (0.312, -0.076),
         (R, -0.050), (R, -0.034), (R - 0.009, -0.032), (R - 0.009, -0.024), (R, -0.022), (R, -0.005), (R - 0.009, -0.003),
         (R - 0.009, 0.003), (R, 0.005), (R, 0.022), (R - 0.009, 0.024), (R - 0.009, 0.032), (R, 0.034), (R, 0.050),
         (0.312, 0.076), (0.300, 0.090), (0.275, 0.099), (0.235, 0.100), (0.205, 0.090), (0.198, 0.078)]
    with mover(0, 0.100, 0):
        rev(pz, (0, 0, 0), "y", p, "plastico", "1f1e1d", seg)
        for s in (-1, 1):                               # aros y dibujo del costado
            for (r, h) in ((0.222, 0.0985), (0.288, 0.0965)):
                rev(pz, (0, s * h, 0), "y", [(r - 0.004, 0), (r, s * 0.004), (r + 0.004, 0)], "plastico", "1f1e1d", seg)
        for k in range(seg):                            # tacos del hombro
            a = 360 * k / seg
            for s in (-1, 1):
                with mover(ry=a + (4.5 if s > 0 else 0)):
                    caja(pz, (0.3135, s * 0.066, 0), (0.016, 0.030, 0.030), "plastico", "1f1e1d", 0)
        # llanta de chapa
        L = [(0.200, 0.086), (0.208, 0.082), (0.208, 0.076), (0.196, 0.072), (0.186, 0.055), (0.182, 0.030), (0.170, 0.028), (0.160, 0.040), (0.120, 0.052),
             (0.090, 0.050), (0.070, 0.040), (0.045, 0.040), (0.036, 0.046), (0.034, 0.030), (0, 0.030)]
        rev(pz, (0, 0, 0), "y", L, "pintura_blanca", "a5a39c", 32)
        rev(pz, (0, 0, 0), "y", [(0.200, -0.086), (0.208, -0.082), (0.196, -0.072), (0.180, -0.05), (0.178, 0.02), (0, 0.02)], "oxido", None, 32)
        for k in range(8):
            a = 2 * math.pi * k / 8
            c, s = math.cos(a), math.sin(a)
            n = Vector((-0.012 * c / 0.04 * -1, 1, 0)).normalized()
            with mover(0.140 * c, 0.0472, 0.140 * s, ry=-math.degrees(a)):
                with mover(rz=-16):
                    disco(pz, (0, 0, 0), "y", 0.0165, 0.003, "goma", None, 12)
        for k in range(5):
            a = 2 * math.pi * k / 5 + 0.3
            rev(pz, (0.055 * math.cos(a), 0.0385, 0.055 * math.sin(a)), "y", [(0.0095, 0), (0.0095, 0.012), (0.006, 0.016), (0, 0.016)], "metal", "8a7a66", 6)
        tubo(pz, [(0.172, 0.03, 0.03), (0.164, 0.062, 0.028)], 0.0045, "goma", None, 6)


CLAVES = {
    # clave: (función, alcance de la oclusión, mugre)
    "surtidor_moderno": (surtidor_moderno, 0.5, 0.5), "surtidor_antiguo": (surtidor_antiguo, 0.5, 0.5), "barril_nafta": (barril, 0.35, 0.5),
    "bidon": (bidon, 0.12, 0.35), "bidon_plastico": (bidon_plastico, 0.12, 0.35), "molino": (molino, 0.8, 0.4),
    "panel_solar_techo": (panel_solar_techo, 0.5, 0.25), "panel_portatil": (panel_portatil, 0.2, 0.3), "enchufe_pared": (enchufe_pared, 0.05, 0),
    "enchufe_interior": (enchufe_interior, 0.02, 0), "cargador_pared": (cargador_pared, 0.15, 0), "bateria_auto": (bateria_auto, 0.08, 0.35),
    "kit_mecanico": (kit_mecanico, 0.12, 0.3), "pieza_motor": (pieza_motor, 0.06, 0.2), "rueda_auxilio": (rueda_auxilio, 0.12, 0.2),
}
DE_PARED = {"enchufe_pared", "enchufe_interior", "cargador_pared"}

if __name__ == "__main__":
    pedidos = sys.argv[sys.argv.index("--") + 2:] or list(CLAVES)
    for clave in pedidos:
        T.reiniciar(11)
        fn, alc, mug = CLAVES[clave]
        fn(pieza(clave))
        T.armar(clave, alc, mug, suelo=clave not in DE_PARED)
