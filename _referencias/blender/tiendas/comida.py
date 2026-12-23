# COMIDA Y CURAS (MS-05): de cada pieza salen DOS cosas, el icono de la mochila y el modelo del suelo y de la mano.
#   Blender -b --python comida.py -- <carpeta de renders> <repo> [claves...]
#   python3 ../muebles/iconos_borde.py <repo> <carpeta de renders>     (recorta y guarda en assets/objetos)
# Usa las herramientas de ../muebles/iconos_piezas.py (caja, cil, bola, placa, texto...). Modelos -> assets/tiendas/<clave>.glb
import math
import os
import random
import sys

import bpy
from mathutils import Vector

_yo = os.path.dirname(os.path.abspath(__file__))
_f = open(os.path.join(_yo, "..", "muebles", "iconos_piezas.py")).read().split("for k in PEDIDOS or")[0]
_f = _f.split("# ------------------------------------------------------------------ piezas")[0] + "\ndef foto" + _f.split("\ndef foto")[1]
exec(_f, globals())
REPO, PEDIDOS = arg[1], arg[2:]
PIEL_PAN, NEGRO = "4a2c1a", "1c1a18"
LARGO = {}  # metros del lado más largo (un poco más grandes que de verdad: se ven desde arriba)


def cosa(clave, metros, giro=(0, 0, 0)):
    LARGO[clave] = metros
    return pieza(clave, giro)


# ---------------------------------------------------------------- moldes que se repiten
def lata(c, tit, sub, alto=1.5, r=0.72, banda=CREMA):
    m = mat(PLATA, 0.9, 0.35)
    cil((0, 0, 0), r, alto, m, b=0.03)
    cil((0, 0, 0), r + 0.012, alto * 0.84, mat(c, 0, 0.5), b=0)
    cil((0, 0, 0.02), r + 0.02, alto * 0.36, mat(banda, 0, 0.6), b=0)
    for z in (-1, 1):
        aro((0, 0, z * alto / 2), r, 0.045, m)
    for k in (0.55, 0.35):
        aro((0, 0, alto / 2 + 0.005), r * k, 0.02, m)
    texto(tit, 0.27, mat(TINTA), (0, -r - 0.03, 0.07))
    texto(sub, 0.12, mat(ROJO), (0, -r - 0.03, -0.14))
    estrella(0.13, 0.03, mat(CREMA), (0, -r - 0.025, alto * 0.31))


def frasco(c, tapa=OXIDO, r=0.6, alto=1.4):
    cil((0, 0, 0), r, alto, mat("cfe0d8", 0, 0.08, 0, 0.28), b=0.1)
    cil((0, 0, -0.06), r - 0.05, alto - 0.22, mat(c, 0, 0.3, 0, 0.55), b=0.08)
    cil((0, 0, alto / 2 + 0.1), r * 0.86, 0.2, mat(tapa, 0.6, 0.45), b=0.03)


def tazon(c, r=0.85):
    cil((0, 0, -0.1), r * 0.55, 0.62, mat(CREMA, 0, 0.3), r2=r, b=0.03)
    aro((0, 0, 0.21), r, 0.04, mat("3f5f8a", 0, 0.3))
    cil((0, 0, 0.19), r - 0.05, 0.05, mat(c, 0, 0.2), b=0)


def botella(c, r=0.42, tapa=PLATA):
    v = mat(c, 0, 0.12)
    cil((0, 0, -0.35), r, 1.3, v, b=0.06)
    cil((0, 0, 0.5), r, 0.42, v, r2=0.15, b=0.02)
    cil((0, 0, 0.85), 0.15, 0.4, v, b=0.01)
    cil((0, 0, 1.07), 0.19, 0.1, mat(tapa, 0.8, 0.35), b=0.02)


def blister(c, n, m=4):
    caja((0, 0, 0), (0.42 * m + 0.2, 0.05, 0.42 * n + 0.2), mat(PLATA, 0.8, 0.35), b=0.02)
    for i in range(m):
        for j in range(n):
            bola(((i - (m - 1) / 2) * 0.42, -0.05, (j - (n - 1) / 2) * 0.42), 0.15, mat(c, 0, 0.3), (1, 0.6, 1))


def carton(c, tit, sub, t=(1.5, 0.5, 1.0), tinta=CREMA):
    caja((0, 0, 0), t, mat(c, 0, 0.7), b=0.02)
    caja((0, -0.005, -t[2] * 0.3), (t[0] + 0.012, t[1] + 0.006, t[2] * 0.2), mat(CREMA, 0, 0.7), b=0)
    texto(tit, 0.24, mat(tinta), (0, -t[1] / 2 - 0.015, t[2] * 0.12))
    texto(sub, 0.11, mat(TINTA), (0, -t[1] / 2 - 0.02, -t[2] * 0.3))


# ---------------------------------------------------------------- conservas
@cosa("tushonka", 0.17, (0, 0, 12))
def _():
    lata("6b4a2c", "ТУШЁНКА", "MEAT · PROBABLY", 1.25)


@cosa("kilka", 0.17, (24, 0, 14))
def _():
    lata("b3541e", "КИЛЬКА", "0 % FISH TAX", 0.62, 0.95)


@cosa("alga", 0.17, (0, 0, -10))
def _():
    lata("2f5a45", "КАПУСТА", "OF THE SEA", 1.1)


@cosa("guisantes", 0.17, (0, 0, 10))
def _():
    lata("6f8c34", "ГОРОШЕК", "FOR NEW YEAR ONLY", 1.35, 0.66)


@cosa("leche_condensada", 0.15, (0, 0, -12))
def _():
    lata("3a6ea5", "МОЛОКО", "CONDENSED JOY", 1.2, 0.68, "f2ead4")


@cosa("pepinillos", 0.24)
def _():
    frasco("8fa35a")
    for i in range(6):
        a = i * math.tau / 6
        cil((0.33 * math.cos(a), 0.33 * math.sin(a), -0.1 + 0.05 * (i % 2)), 0.13, 0.85, mat(("56702c", "6b8236")[i % 2], 0, 0.45), (8 * math.cos(i), 8, 0), b=0.1, n=14)
    placa([(-0.4, -0.2), (0.4, -0.2), (0.4, 0.2), (-0.4, 0.2)], 0.02, mat(CREMA), (0, -0.62, -0.05))
    texto("ОГУРЦЫ", 0.17, mat(ROJO), (0, -0.65, -0.03))


# ---------------------------------------------------------------- pan, raíces, carnes
@cosa("pan_negro", 0.3, (0, 0, 24))
def _():
    caja((0, 0, 0), (1.7, 0.85, 0.75), mat(PIEL_PAN, 0, 0.85), b=0.16)
    caja((0.86, 0, -0.01), (0.04, 0.72, 0.62), mat("8a5a34", 0, 0.95), b=0.01)
    caja((1.1, -0.1, -0.33), (0.72, 0.8, 0.1), mat("8a5a34", 0, 0.95), (0, 4, 14), b=0.03)
    for i in range(3):
        caja((-0.5 + i * 0.45, 0, 0.375), (0.06, 0.6, 0.03), mat("2f1a0e", 0, 0.9), (0, 0, 20), b=0.01)


@cosa("remolacha", 0.16)
def _():
    bola((0, 0, -0.1), 0.62, mat("6d1732", 0, 0.5), (1, 1, 0.92))
    cil((0, 0, -0.82), 0.02, 0.5, mat("5a142a", 0, 0.6), r2=0.2, b=0.02, n=16)
    for i in range(5):
        a = i * math.tau / 5
        hilo([(0.05 * math.cos(a), 0.05 * math.sin(a), 0.4), (0.18 * math.cos(a), 0.18 * math.sin(a), 0.75), (0.42 * math.cos(a), 0.42 * math.sin(a), 1.0)], 0.045, mat("8e2145"))
        bola((0.5 * math.cos(a), 0.5 * math.sin(a), 1.08), 0.24, mat("4d6b2f", 0, 0.6), (1, 0.7, 0.45))


def _papa(c, asada):
    for (p, r, e) in (((-0.42, 0, 0), 0.52, (1.15, 0.9, 0.85)), ((0.5, -0.15, -0.06), 0.46, (0.95, 1.1, 0.85)), ((0.08, 0.1, 0.52), 0.42, (1.2, 0.9, 0.8))):
        bola(p, r, mat(c, 0, 0.85), e)
        for k in range(4):
            a = k * 1.9 + p[0]
            v = Vector((math.cos(a) * 0.7, -0.75, math.sin(a) * 0.6)).normalized()
            bola((p[0] + v.x * r * e[0], p[1] + v.y * r * e[1], p[2] + v.z * r * e[2]), 0.05, mat(NEGRO if asada else "6b5130", 0, 0.9), (1, 0.6, 1))


@cosa("papa", 0.2)
def _():
    _papa("a5814f", False)


@cosa("papa_asada", 0.2)
def _():
    _papa("6b4522", True)
    caja((0.05, -0.28, 0.62), (0.3, 0.14, 0.12), mat("f0d879", 0, 0.3), (18, 0, 12), b=0.03)


def _salchichas(c, marcas):
    for j in range(3):
        z = 0.42 * (j - 1)
        pts = [(-0.9 + i * 0.18, 0.0, z + 0.16 * math.sin(i / 10 * math.pi)) for i in range(11)]
        hilo(pts, 0.2, mat(c, 0, 0.35))
        for s in (0, 10):
            bola(pts[s], 0.2, mat(c, 0, 0.35))
            bola((pts[s][0] + (0.22 if s else -0.22), 0, pts[s][2]), 0.055, mat(OXIDO))
        for i in (3, 5, 7) if marcas else ():
            caja((pts[i][0], -0.17, pts[i][2]), (0.06, 0.08, 0.3), mat(NEGRO, 0, 0.8), (0, 24, 0), b=0.01)


@cosa("salchicha", 0.26)
def _():
    _salchichas("c98a86", False)


@cosa("salchicha_asada", 0.26)
def _():
    _salchichas("8a3a20", True)


@cosa("tocino", 0.24, (10, 0, 20))
def _():
    caja((0, 0, 0), (1.5, 0.9, 0.42), mat("efe0cf", 0, 0.35), b=0.08)
    caja((0, 0, 0.06), (1.51, 0.91, 0.07), mat("c97c78", 0, 0.4), b=0.02)
    caja((0, 0, -0.2), (1.52, 0.92, 0.08), mat("9a6a3c", 0, 0.6), b=0.03)
    aro((0.05, 0, 0), 0.5, 0.025, mat("d8c79a"), (0, 90, 0)).scale = (0.52, 1, 1)


# ---------------------------------------------------------------- platos
@cosa("sopa_repollo", 0.24)
def _():
    tazon("b5a24a")
    for i in range(9):
        a = i * 2.4
        caja((0.12 * math.sqrt(i) * 1.6 * math.cos(a), 0.12 * math.sqrt(i) * 1.6 * math.sin(a), 0.23), (0.24, 0.09, 0.03), mat(("cfd79a", "9fb067", "d08a3a")[i % 3], 0, 0.5), (8, 6, 40 * i), b=0.01)


@cosa("borsch", 0.24)
def _():
    tazon("8e1a24")
    bola((0.1, -0.12, 0.23), 0.22, mat("f5efe2", 0, 0.35), (1.2, 1, 0.4))
    for i in range(6):
        a = i * 1.7
        caja((0.45 * math.cos(a), 0.45 * math.sin(a), 0.23), (0.13, 0.03, 0.02), mat("4d7a34"), (0, 0, 50 * i), b=0)


@cosa("kasha", 0.24, (0, 0, 14))
def _():
    carton("a8763a", "ГРЕЧКА", "DRY, LIKE THE JOKES", (1.15, 0.5, 1.6))
    estrella(0.2, 0.03, mat(ROJO), (0, -0.265, 0.6))


@cosa("kasha_caliente", 0.24)
def _():
    tazon("7a5430")
    azar = random.Random(3)
    bola((0, 0, 0.14), 0.62, mat("7a5430", 0, 0.9), (1, 1, 0.45))
    for i in range(34):
        a, r = azar.random() * math.tau, 0.58 * math.sqrt(azar.random())
        bola((r * math.cos(a), r * math.sin(a), 0.14 + 0.29 * math.sqrt(max(0, 1 - (r / 0.62) ** 2))), 0.055, mat(("9c7142", "5f3d20")[i % 2], 0, 0.8))
    caja((0.05, -0.1, 0.45), (0.26, 0.2, 0.1), mat("f0d879", 0, 0.3), (6, 0, 20), b=0.03)


@cosa("harina", 0.3)
def _():
    caja((0, 0, -0.15), (1.1, 0.7, 1.35), mat("d8cba6", 0, 0.9), b=0.14)
    caja((0, 0, 0.62), (0.95, 0.4, 0.28), mat("cbbd95", 0, 0.9), (6, 0, 0), b=0.08)
    texto("МУКА", 0.3, mat(ROJO), (0, -0.365, 0.05))
    texto("FLOUR · SOME WEEVILS", 0.075, mat(TINTA), (0, -0.365, -0.18))


@cosa("blini", 0.26)
def _():
    cil((0, 0, -0.35), 0.8, 0.09, mat(CREMA, 0, 0.3), r2=0.98, b=0.02)
    for i in range(7):
        cil((0.04 * math.sin(i * 2), 0.04 * math.cos(i * 3), -0.26 + i * 0.075), 0.72 - 0.01 * (i % 3), 0.06, mat(("d9a253", "c58a3c")[i % 2], 0, 0.7), b=0.025, n=36)
    bola((0, 0, 0.26), 0.24, mat("f5efe2", 0, 0.35), (1.2, 1.1, 0.45))
    bola((0.12, -0.08, 0.36), 0.09, mat(ROJO, 0, 0.2))


# ---------------------------------------------------------------- bebidas y dulces
@cosa("te", 0.2)
def _():
    cil((0, 0, 0), 0.42, 1.25, mat("cfe0d8", 0, 0.08, 0, 0.28), r2=0.5, b=0.02)
    cil((0, 0, -0.1), 0.38, 0.95, mat("a4481a", 0, 0.15, 0, 0.8), r2=0.43, b=0.02)
    cil((0, 0, -0.32), 0.5, 0.62, mat(PLATA, 0.9, 0.3), b=0.03)
    aro((0.72, 0, -0.3), 0.26, 0.05, mat(PLATA, 0.9, 0.3), (90, 0, 0))
    estrella(0.2, 0.05, mat(LATON, 0.9, 0.3), (0, -0.52, -0.3))
    for z in (-0.62, 0.0):
        aro((0, 0, z), 0.51, 0.03, mat(LATON, 0.9, 0.3))


@cosa("kvas", 0.32)
def _():
    botella("5a2f12", 0.46, ROJO)
    cil((0, 0, -0.35), 0.472, 0.6, mat(OCRE, 0, 0.6), b=0)
    texto("КВАС", 0.27, mat(TINTA), (0, -0.485, -0.28))
    texto("BREAD YOU CAN DRINK", 0.062, mat(ROJO), (0, -0.485, -0.5))


@cosa("caramelos", 0.14)
def _():
    for (x, z, g, c) in ((-0.4, -0.25, 20, ROJO), (0.42, -0.2, -25, "3a6ea5"), (0.02, 0.36, 6, OCRE)):
        a = math.radians(-g)
        caja((x, 0, z), (0.62, 0.3, 0.32), mat(c, 0, 0.35), (0, g, 0), b=0.07)
        caja((x, -0.155, z), (0.3, 0.02, 0.2), mat(CREMA, 0, 0.5), (0, g, 0), b=0.005)
        for s in (-1, 1):
            cil((x + s * 0.44 * math.cos(a), 0, z + s * 0.44 * math.sin(a)), 0.05 if s > 0 else 0.2, 0.26, mat(c, 0, 0.35), (0, 90 + g, 0), r2=0.2 if s > 0 else 0.05, b=0.01, n=10)


@cosa("galletas", 0.22, (0, 0, 12))
def _():
    for i in range(3):
        y = 0.3 - i * 0.22
        caja((0.1 * i - 0.1, y, 0.04 * i), (1.25, 0.14, 1.05), mat("c99a58", 0, 0.9), (0, 4 * i - 4, 0), b=0.04)
    for i in range(4):
        for j in range(3):
            cil((-0.3 + i * 0.27, -0.215, -0.2 + j * 0.27), 0.03, 0.03, mat("7a5528", 0, 0.9), (90, 0, 0), b=0, n=8)
    texto("1963", 0.17, mat("7a5528"), (0.1, -0.215, -0.36))


@cosa("tubo_cosmonauta", 0.24, (0, -14, 0))
def _():
    cil((0, 0, 0.72), 0.17, 0.24, mat(ROJO, 0, 0.4), b=0.03)
    cil((0, 0, 0.0), 0.02, 1.25, mat("c9ccd0", 0.6, 0.4), r2=0.36, b=0.02)
    caja((0, 0, -0.66), (0.74, 0.07, 0.14), mat("c9ccd0", 0.6, 0.4), b=0.02)
    texto("БОРЩ", 0.17, mat(ROJO), (0, -0.33, 0.35), (76, 0, 0))
    texto("SPACE", 0.12, mat("23406b"), (0, -0.27, 0.12), (76, 0, 0))


@cosa("cafe", 0.17, (0, 0, -8))
def _():
    lata("5a3a22", "КОФЕ", "0 % COFFEE", 1.45, 0.62, OCRE)


@cosa("comida_podrida", 0.22)
def _():
    azar = random.Random(8)
    for i in range(8):
        a = i * 2.4
        bola((0.2 * math.sqrt(i) * math.cos(a), 0.2 * math.sqrt(i) * math.sin(a), 0.1 - i * 0.03), 0.38, mat(("5d6136", "4a4a2c", "6b5a34")[i % 3], 0, 0.95), (1.1, 1, 0.75))
    for i in range(26):
        a, h = azar.random() * math.tau, azar.random()
        bola((0.72 * math.cos(a) * math.sqrt(1 - h * h * 0.8), 0.72 * math.sin(a) * math.sqrt(1 - h * h * 0.8), h * 0.42), 0.07 + 0.07 * azar.random(), mat(("aebfa0", "d7dccb")[i % 2], 0, 1.0))
    for (x, z) in ((-0.7, 0.75), (0.5, 0.95), (0.85, 0.5)):
        bola((x, -0.3, z), 0.055, mat(NEGRO))
        for s in (-1, 1):
            bola((x + s * 0.07, -0.3, z + 0.05), 0.05, mat(PLATA), (1.2, 0.5, 0.4))


@cosa("abrelatas", 0.2, (0, 22, 0))
def _():
    m = mat(PLATA, 0.9, 0.35)
    caja((0, 0, -0.35), (0.2, 0.16, 1.15), mat(ROJO, 0, 0.5), b=0.06)
    caja((0, 0, 0.42), (0.16, 0.07, 0.5), m, b=0.02)
    placa([(-0.08, 0.1), (0.42, 0.42), (0.5, 0.68), (0.2, 0.62), (-0.08, 0.45)], 0.07, m, (0, 0, 0.42))
    placa([(-0.08, 0.2), (-0.3, 0.12), (-0.22, 0.34), (-0.08, 0.38)], 0.07, m, (0, 0, 0.42))
    for z in (-0.1, -0.6):
        cil((0, -0.09, z), 0.045, 0.04, mat(LATON, 0.9, 0.3), (90, 0, 0), b=0.01, n=12)


# ---------------------------------------------------------------- medicinas
@cosa("yodo", 0.17)
def _():
    cil((0, 0, -0.2), 0.42, 0.95, mat("4a1d0c", 0, 0.15), b=0.09)
    cil((0, 0, 0.42), 0.2, 0.3, mat("4a1d0c", 0, 0.15), b=0.02)
    cil((0, 0, 0.72), 0.27, 0.38, mat(NEGRO, 0, 0.5), b=0.04)
    cil((0, 0, -0.22), 0.43, 0.5, mat(CREMA, 0, 0.6), b=0)
    texto("ЙОД", 0.24, mat(ROJO), (0, -0.445, -0.14))
    texto("IT STINGS", 0.1, mat(TINTA), (0, -0.445, -0.36))


@cosa("analgesico", 0.17, (-14, 0, 12))
def _():
    blister("f0ece0", 3)
    caja((0, 0, 0.78), (1.3, 0.05, 0.3), mat("f0ece0"), b=0.01)
    texto("АНАЛЬГИН", 0.16, mat(ROJO), (0, -0.05, 0.8))


@cosa("antibiotico", 0.17, (0, 0, 10))
def _():
    carton("e8e2d0", "ЦИЛЛИН", "ANTI-BIOTIC", (1.5, 0.45, 0.95), "2f5a7a")
    for i in range(2):
        cil((0.35 + i * 0.3, -0.42, -0.36), 0.1, 0.3, mat("2f5a7a", 0, 0.25), (0, 90, 20 - 50 * i), b=0.09, n=16)


@cosa("yoduro", 0.17, (0, 0, -10))
def _():
    carton(OCRE, "K · I", "IN CASE OF AN UNCASE", (1.35, 0.42, 1.05), TINTA)
    cil((0.42, -0.215, 0.32), 0.15, 0.03, mat(NEGRO), (90, 0, 0), b=0, n=24)
    for k in range(3):
        a = math.radians(90 + 120 * k)
        placa([(0.04 * math.cos(a), 0.04 * math.sin(a))] + [(0.13 * math.cos(a + d), 0.13 * math.sin(a + d)) for d in (-0.5, 0, 0.5)], 0.02, mat(OCRE), (0.42, -0.235, 0.32), b=0)


@cosa("carbon", 0.16, (-14, 0, -10))
def _():
    blister(NEGRO, 2, 5)
    caja((0, 0, 0.6), (1.2, 0.05, 0.3), mat("e6d9b8"), b=0.01)
    texto("УГОЛЬ", 0.2, mat(NEGRO), (0, -0.05, 0.62))


@cosa("jeringa", 0.24, (0, 40, 0))
def _():
    cil((0, 0, 0), 0.2, 1.0, mat("cfe0d8", 0, 0.08, 0, 0.35), b=0.02)
    cil((0, 0, -0.14), 0.165, 0.68, mat("c9a227", 0, 0.2), b=0.02)
    cil((0, 0, 0.55), 0.045, 0.75, mat(PLATA, 0.8, 0.35), b=0.01, n=16)
    cil((0, 0, 0.93), 0.17, 0.06, mat(ROJO, 0, 0.4), b=0.02)
    caja((0, 0, 0.5), (0.6, 0.12, 0.06), mat(CREMA, 0, 0.5), b=0.02)
    cil((0, 0, -0.56), 0.1, 0.14, mat(PLATA, 0.8, 0.35), r2=0.17, b=0.01, n=20)
    cil((0, 0, -0.88), 0.018, 0.55, mat(PLATA, 0.9, 0.25), b=0, n=8)
    for i in range(5):
        caja((0, -0.2, -0.3 + i * 0.15), (0.16, 0.02, 0.018), mat(TINTA), b=0)


@cosa("ferula", 0.42, (0, 32, 0))
def _():
    for x in (-0.24, 0.24):
        caja((x, 0, 0), (0.2, 0.1, 2.0), mat("a9824d", 0, 0.85), b=0.03)
    for z in (-0.6, 0.0, 0.6):
        caja((0, 0, z), (0.78, 0.22, 0.24), mat("e9e3d2", 0, 0.95), (0, 3 * z, 0), b=0.05)
    caja((0.2, -0.14, 0.02), (0.12, 0.05, 0.34), mat("e9e3d2", 0, 0.95), (0, 25, 0), b=0.02)


# ---------------------------------------------------------------- modelo para el juego
_alto = (cil, bola, aro, hilo, texto, _fin)


def ligero(si):
    """Con menos lados y sin tanto bisel para el glb."""
    global cil, bola, aro, hilo, texto
    c, b, a, h, tx, _ = _alto
    if not si:
        cil, bola, aro, hilo, texto = c, b, a, h, tx
        return

    def cil(pos, r, hh, m, rot=(0, 0, 0), b=0.03, r2=None, n=48):
        return c(pos, r, hh, m, rot, b if r > 0.3 else 0, r2, min(n, 20 if r > 0.3 else 8))

    def bola(pos, r, m, esc=(1, 1, 1)):
        n = 14 if r > 0.3 else (8 if r > 0.12 else 5)
        bpy.ops.mesh.primitive_uv_sphere_add(radius=r, segments=n, ring_count=max(3, n // 2 + 1))
        ob = bpy.context.object
        ob.scale = esc
        return _fin(ob, m, pos, (0, 0, 0))

    def aro(pos, r, g, m, rot=(0, 0, 0)):
        bpy.ops.mesh.primitive_torus_add(major_radius=r, minor_radius=g, major_segments=20, minor_segments=4)
        return _fin(bpy.context.object, m, pos, rot)

    def hilo(p, r, m, cerrado=False):
        o = h(p, r, m, cerrado)
        o.data.bevel_resolution = 1
        return o

    def texto(t, tam, m, pos, rot=(90, 0, 0), g=0.012):
        if tam < 0.15:  # letra chica: a este tamaño es una raya
            return caja(pos, (len(t) * tam * 0.62, 0.012, tam * 0.5), m, (rot[0] - 90, 0, 0), b=0)
        o = tx(t, tam, m, pos, rot, 0.0)
        o.data.resolution_u = 2
        return o


def modelo(clave):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _mats.clear()
    ligero(True)
    PIEZAS[clave][0]()
    ligero(False)
    for ob in bpy.context.scene.objects:
        for md in ob.modifiers:
            if md.type == "BEVEL":
                md.segments = 1
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]
    bpy.ops.object.convert(target="MESH")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.object.join()
    ob = bpy.context.object
    me = ob.data
    lo = Vector([min(v.co[i] for v in me.vertices) for i in range(3)])
    hi = Vector([max(v.co[i] for v in me.vertices) for i in range(3)])
    k = LARGO[clave] / max(hi - lo)
    azar = random.Random(clave)
    colores = me.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
    comun = [bpy.data.materials.new(n) for n in ("mate", "metal")]
    for m, (r, me_) in zip(comun, ((0.62, 0.0), (0.38, 0.75))):
        m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Roughness"].default_value, b.inputs["Metallic"].default_value = r, me_
        at = m.node_tree.nodes.new("ShaderNodeVertexColor")
        at.layer_name = "Col"
        m.node_tree.links.new(at.outputs["Color"], b.inputs["Base Color"])
    viejos = [x for x in me.materials]
    # Lo de dentro de un cristal se ve: el vidrio se quita y queda el contenido
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(me)
    vidrio = {i for i, x in enumerate(viejos) if x.node_tree.nodes["Principled BSDF"].inputs["Alpha"].default_value < 0.5}
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index in vidrio], context="FACES")
    capa = bm.loops.layers.color.get("Col")
    dz = max(hi.z - lo.z, 1e-6)
    for f in bm.faces:
        b = viejos[f.material_index].node_tree.nodes["Principled BSDF"]
        rgb = b.inputs["Base Color"].default_value[:3]
        for l in f.loops:
            g = (0.8 + 0.2 * min(1, (l.vert.co.z - lo.z) / dz * 2.5)) * (0.93 + 0.12 * azar.random())  # mugre abajo
            l[capa] = [min(1, x * g) for x in rgb] + [1]
        f.material_index = 1 if b.inputs["Metallic"].default_value > 0.5 else 0
    bm.to_mesh(me)
    bm.free()
    me.materials.clear()
    for m in comun:
        me.materials.append(m)
    c = (lo + hi) / 2
    for v in me.vertices:
        v.co = Vector(((v.co.x - c.x) * k, (v.co.y - c.y) * k, (v.co.z - lo.z) * k))
    ob.name = me.name = clave
    bpy.ops.export_scene.gltf(filepath=os.path.join(REPO, "assets", "tiendas", clave + ".glb"), export_format="GLB", use_selection=True, export_yup=True, export_apply=True)
    print("#", clave, len(me.polygons), "caras")


for k in PEDIDOS or list(PIEZAS):
    if FUERA != "-":
        foto(k)
    modelo(k)
print("LISTO", len(PEDIDOS or PIEZAS))
