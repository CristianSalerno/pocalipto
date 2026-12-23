#!/usr/bin/env python3
"""LOS SIETE AFICHES DE LOS DECRETOS DEL PLAN QUINQUENAL (MS-11, 23/12/2026), dibujados por código con las
herramientas de los afiches de propaganda (tools/propaganda/afiches.py). Todo nuestro.
Uso: python3 tools/campana/decretos.py   ->  assets/campana/decretos/<id>.jpg (600 x 900)"""
import math
import os
import random
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, "..", "propaganda"))
from afiches import *  # noqa: E402,F403

SALIDA = os.path.join(AQUI, "..", "..", "assets", "campana", "decretos")
A = []


def decreto(nombre, fondo):
    def deco(f):
        A.append((nombre, fondo, f))
        return f
    return deco


def cabeza(l, n, c, letra):
    """La franja de arriba: "DECREE" y el número en un círculo."""
    l.rec(0, 0, 1000, 92, c)
    l.renglon("DECREE", 46, 24, 330, 46, letra)
    l.renglon("УКАЗ", 640, 24, 180, 46, letra)
    l.cir(910, 92, 76, letra); l.cir(910, 92, 64, c)
    l.renglon(str(n), 870, 54, 80, 76, letra, centrado=True)


def gordo(l, x, y, e, piel, ropa, zombi=False, gorra=None):
    """Un ciudadano de cuerpo entero con la barriga reglamentaria. (x, y) = entre los pies."""
    osc = mezcla(ropa, NEGRO, 0.4)
    for s in (-1, 1):
        l.pol([(x + s * 16 * e, y), (x + s * 108 * e, y), (x + s * 104 * e, y - 170 * e), (x + s * 6 * e, y - 170 * e)], osc)
        l.pol([(x + s * 10 * e, y), (x + s * 132 * e, y), (x + s * 118 * e, y - 34 * e), (x + s * 14 * e, y - 34 * e)], NEGRO)
        if zombi:   # brazos hacia delante, pidiendo
            l.pol([(x + s * 120 * e, y - 480 * e), (x + s * 190 * e, y - 300 * e), (x + s * 150 * e, y - 270 * e), (x + s * 70 * e, y - 400 * e)], osc)
            l.pol([(x + s * 196 * e, y - 306 * e), (x + s * 212 * e, y - 240 * e), (x + s * 160 * e, y - 236 * e), (x + s * 146 * e, y - 280 * e)], piel)
        else:
            l.pol([(x + s * 110 * e, y - 500 * e), (x + s * 214 * e, y - 280 * e), (x + s * 168 * e, y - 236 * e), (x + s * 80 * e, y - 400 * e)], osc)
            l.cir(x + s * 188 * e, y - 236 * e, 32 * e, piel)
    l.cir(x, y - 300 * e, 176 * e, ropa, 172 * e)
    l.pol([(x - 128 * e, y - 380 * e), (x + 128 * e, y - 380 * e), (x + 112 * e, y - 505 * e), (x - 112 * e, y - 505 * e)], ropa)
    l.cir(x + 6 * e, y - 176 * e, 120 * e, piel, 34 * e)       # la barriga que asoma
    l.cir(x + 6 * e, y - 172 * e, 9 * e, mezcla(piel, NEGRO, 0.5))
    for i in range(3):
        l.cir(x, y - (260 + i * 74) * e, 10 * e, OCRE)
    l.cir(x, y - 512 * e, 84 * e, mezcla(piel, NEGRO, 0.25), 44 * e)   # papada
    l.cir(x, y - 580 * e, 84 * e, piel, 92 * e)
    if gorra:
        l.pol([(x - 92 * e, y - 612 * e), (x + 92 * e, y - 612 * e), (x + 106 * e, y - 680 * e), (x - 106 * e, y - 680 * e)], gorra)
        l.rec(x - 96 * e, y - 622 * e, 192 * e, 18 * e, NEGRO)
        estrella(l, x, y - 648 * e, 24 * e, OCRE)
    for s in (-1, 1):
        l.cir(x + s * 32 * e, y - 578 * e, 15 * e, CREMA if zombi else NEGRO)
        if zombi:
            l.cir(x + s * 32 * e, y - 578 * e, 5 * e, NEGRO)
    l.rec(x - 34 * e, y - 534 * e, 68 * e, (22 if zombi else 8) * e, NEGRO)


def corredor(l, x, y, e, piel, ropa, k=0.0):
    """Un infectado a la carrera, inclinado hacia la derecha. (x, y) = pie de apoyo."""
    p = lambda pts: [(x + a * e, y - b * e) for a, b in pts]
    osc = mezcla(ropa, NEGRO, 0.45)
    l.pol(p([(-10, 190), (-150, 150), (-240, 60), (-205, 34), (-130, 104), (20, 130)]), osc)
    l.pol(p([(-240, 62), (-280, 20), (-250, 2), (-200, 36)]), NEGRO)
    l.pol(p([(10, 200), (110, 170), (130, 60), (95, 20), (62, 30), (84, 70), (66, 120), (-30, 130)]), osc)
    l.pol(p([(60, 32), (140, 32), (160, 0), (56, 0)]), NEGRO)
    l.pol(p([(-60, 170), (60, 150), (170, 370), (40, 400)]), ropa)
    l.pol(p([(140, 370), (300, 330 + k), (360, 372 + k), (350, 396 + k), (296, 366 + k), (130, 402)]), ropa)
    l.pol(p([(350, 372 + k), (410, 380 + k), (404, 402 + k), (348, 398 + k)]), piel)
    l.pol(p([(40, 390), (-60, 330), (-130, 380), (-150, 360), (-64, 290), (70, 340)]), osc)
    l.cir(x + 168 * e, y - 440 * e, 58 * e, piel, 62 * e)
    l.cir(x + 192 * e, y - 452 * e, 14 * e, CREMA); l.cir(x + 196 * e, y - 452 * e, 5 * e, NEGRO)
    l.pol(p([(180, 420), (226, 424), (216, 396), (184, 398)]), NEGRO)


def copo(l, x, y, r, c, g=7):
    for i in range(6):
        a = i * math.pi / 3
        ex, ey = x + math.cos(a) * r, y + math.sin(a) * r
        l.lin([(x, y), (ex, ey)], g, c)
        for q in (0.55, 0.78):
            for s in (-0.6, 0.6):
                bx, by = x + math.cos(a) * r * q, y + math.sin(a) * r * q
                l.lin([(bx, by), (bx + math.cos(a + s) * r * 0.24, by + math.sin(a + s) * r * 0.24)], g * 0.8, c)


@decreto("base", ROJO)
def _(l):
    rayos(l, 500, 900, 24, mezcla(ROJO, OCRE, 0.3))
    torre(l, 720, 1130, 1.35, CREMA, mezcla(CREMA, GRIS, 0.7), mezcla(CREMA, GRIS, 0.35), NEGRO)
    fabrica(l, 40, 1130, 1.0, NEGRO, mezcla(NEGRO, ROJO, 0.35), OCRE)
    engranaje(l, 330, 560, 190, OCRE, ROJO, 14, 2)
    l.renglon("5", 258, 470, 150, 180, CREMA, centrado=True)
    l.rec(0, 1120, 1000, 380, NEGRO)
    l.bloque(["THE", "FIVE-YEAR", "PLAN"], 50, 1140, 900, 250, CREMA, VINO)
    l.renglon("IT IS GOING EXACTLY AS PLANNED", 50, 1430, 900, 42, OCRE, centrado=True)
    cabeza(l, 1, NEGRO, CREMA)


@decreto("igualdad", OCRE)
def _(l):
    rayos(l, 500, 620, 20, mezcla(OCRE, CREMA, 0.4))
    l.rec(0, 1010, 1000, 80, OXIDO)
    l.lin([(40, 548), (960, 548)], 9, NEGRO)
    for i in range(24):
        l.lin([(40 + i * 40, 548), (40 + i * 40, 548 - (34 if i % 4 == 0 else 18))], 5, NEGRO)
    gordo(l, 185, 1030, 0.68, (214, 160, 120), CELESTE, False, None)
    gordo(l, 500, 1050, 0.70, (214, 160, 120), ROJO, False, NEGRO)
    gordo(l, 815, 1030, 0.68, (150, 170, 110), GRIS, True, None)
    l.renglon("ALL CITIZENS ARE NOW", 60, 200, 700, 66, NEGRO)
    l.renglon("THE SAME SIZE", 60, 290, 880, 130, ROJO, CREMA)
    l.rec(0, 1090, 1000, 410, NEGRO)
    l.bloque(["DECREE OF", "EQUALITY"], 50, 1120, 900, 250, OCRE, VINO)
    l.renglon("THE DIRECTOR WAS MEASURED FIRST", 50, 1430, 900, 42, CREMA, centrado=True)
    cabeza(l, 2, NEGRO, CREMA)


@decreto("estajanov", CREMA)
def _(l):
    rayos(l, -100, 1100, 40, mezcla(CREMA, ROJO, 0.22))
    l.pol([(0, 1060), (1000, 800), (1000, 1500), (0, 1500)], ROJO)
    l.pol([(0, 1040), (1000, 780), (1000, 806), (0, 1066)], NEGRO)
    for i, (x, y) in enumerate(((60, 1010), (300, 950), (560, 885))):
        corredor(l, x + 70, y, 0.98, (150, 170, 110), (GRIS, VERDE, OXIDO)[i], i * 14)
        for j in range(4):
            l.lin([(x - 190 - j * 24, y - 120 - j * 74), (x - 70 - j * 10, y - 150 - j * 74)], 9, NEGRO)
    l.renglon("125%", 56, 160, 560, 200, ROJO, NEGRO, -5)
    l.renglon("OF THE CHASING QUOTA", 56, 385, 470, 40, NEGRO, None, -5)
    l.bloque(["STAKHANOVITE", "SHIFT"], 50, 1130, 900, 260, CREMA, NEGRO)
    l.renglon("APPLAUD THEM WHILE RUNNING", 50, 1430, 900, 42, OCRE, centrado=True)
    cabeza(l, 3, NEGRO, CREMA)


@decreto("invierno", (58, 84, 98))
def _(l):
    f = (58, 84, 98)
    rayos(l, 500, 470, 18, mezcla(f, CELESTE, 0.35))
    copo(l, 500, 500, 300, CREMA, 22)
    estrella(l, 500, 500, 92, ROJO)
    r = random.Random(4)
    for _i in range(26):
        copo(l, r.uniform(20, 980), r.uniform(120, 1000), r.uniform(12, 30), mezcla(CELESTE, CREMA, 0.5), 3)
    l.pol([(0, 960), (260, 900), (560, 980), (800, 900), (1000, 950), (1000, 1500), (0, 1500)], CREMA)
    l.pol([(0, 1010), (300, 960), (620, 1040), (1000, 980), (1000, 1500), (0, 1500)], mezcla(CREMA, CELESTE, 0.35))
    fila_gente(l, 120, 1010, 7, 118, 0.62, [NEGRO, VINO, (52, 60, 66)], 0.965, 6)
    l.rec(0, 1100, 1000, 400, NEGRO)
    l.bloque(["ETERNAL", "WINTER"], 50, 1125, 900, 260, CREMA, (58, 84, 98))
    l.renglon("SPRING LACKS PERSONNEL", 50, 1430, 900, 42, CELESTE, centrado=True)
    cabeza(l, 4, NEGRO, CREMA)


@decreto("raciones", VERDE)
def _(l):
    rayos(l, 500, 700, 16, mezcla(VERDE, CREMA, 0.22))
    l.pol([(0, 1040), (1000, 1040), (1000, 1100), (0, 1100)], OXIDO)
    botella(l, 500, 1050, 1.28, CELESTE, CREMA, "1/64")
    for s in (-1, 1):
        for i in range(4):
            personita(l, 500 + s * (230 + i * 82), 1016 - (i % 2) * 16, 0.86 - i * 0.05, (NEGRO, VINO, OXIDO, (52, 60, 66))[i], (0, 2, 3, 1)[i], -s * 0.6)
    l.renglon("ONE BOTTLE", 56, 180, 760, 110, CREMA, NEGRO, -3)
    l.renglon("PER FAMILY. PER PLAN.", 60, 1062, 880, 30, CREMA, centrado=True)
    l.rec(0, 1100, 1000, 400, ROJO)
    l.bloque(["RATIONED", "VODKA"], 50, 1125, 900, 260, CREMA, NEGRO)
    l.renglon("FAMILIES ARE BEING MERGED", 50, 1430, 900, 42, OCRE, centrado=True)
    cabeza(l, 5, NEGRO, CREMA)


@decreto("bolsillo", CELESTE)
def _(l):
    rayos(l, 500, 640, 14, mezcla(CELESTE, CREMA, 0.4))
    # El pantalón oficial: un bolsillo cosido y el otro aprobado
    az = (56, 72, 88)
    l.pol([(190, 330), (810, 330), (900, 1110), (540, 1110), (500, 640), (460, 1110), (100, 1110)], az)
    l.pol([(500, 330), (810, 330), (900, 1110), (540, 1110), (500, 640)], mezcla(az, NEGRO, 0.3))
    l.rec(180, 300, 640, 66, OXIDO); l.rec(452, 290, 96, 86, OCRE); l.rec(472, 310, 56, 46, OXIDO)
    l.pol([(230, 470), (420, 470), (420, 640), (325, 700), (230, 640)], ROJO)
    for i in range(9):
        l.lin([(240 + i * 20, 488), (250 + i * 20, 488)], 5, CREMA)
    estrella(l, 325, 580, 54, OCRE)
    l.pol([(590, 470), (780, 470), (780, 640), (685, 700), (590, 640)], mezcla(az, NEGRO, 0.55))
    l.lin([(590, 460), (790, 700)], 26, CREMA); l.lin([(790, 460), (590, 700)], 26, CREMA)
    l.renglon("THIS ONE IS OURS", 560, 730, 270, 34, CREMA, None, 0)
    l.renglon("THIS ONE IS YOURS", 170, 730, 270, 34, CREMA, None, 0)
    l.renglon("CARRY LESS. OWN NOTHING.", 56, 180, 760, 62, NEGRO)
    l.rec(0, 1100, 1000, 400, NEGRO)
    l.bloque(["ONE POCKET", "PER CITIZEN"], 50, 1130, 900, 250, CREMA, ROJO)
    l.renglon("THE SECOND ONE WAS PRIVATE PROPERTY", 50, 1430, 900, 42, OCRE, centrado=True)
    cabeza(l, 6, NEGRO, CREMA)


@decreto("todo", NEGRO)
def _(l):
    rayos(l, 500, 640, 24, VINO)
    engranaje(l, 500, 620, 420, ROJO, NEGRO, 18, 3)
    l.cir(500, 620, 250, OCRE)
    rayos_r = 236
    l.cir(500, 620, rayos_r, NEGRO)
    puno(l, 500, 1010, 1.05, (150, 170, 110), (100, 120, 74), ROJO)
    copo(l, 190, 330, 74, CREMA, 9)
    l.renglon("125%", 690, 250, 240, 86, OCRE, None, -6)
    botella(l, 150, 1040, 0.52, CELESTE, CREMA, "1/64")
    gordo(l, 850, 1050, 0.42, (214, 160, 120), GRIS, False, ROJO)
    l.rec(0, 1070, 1000, 430, ROJO)
    l.bloque(["THE PLAN IN", "FOUR YEARS"], 50, 1105, 900, 270, CREMA, NEGRO)
    l.renglon("ALL DECREES AT ONCE. YOU VOLUNTEERED.", 50, 1430, 900, 42, OCRE, centrado=True)
    cabeza(l, 7, ROJO, CREMA)


@decreto("clasificado", (150, 118, 78))
def _(l):
    """Lo que se ve de los decretos cerrados: el cartel envuelto en papel de estraza, atado y sellado."""
    k = (150, 118, 78)
    for i in range(9):
        l.pol([(i * 130 - 40, 0), (i * 130 + 20, 0), (i * 130 - 60, 1500), (i * 130 - 130, 1500)], mezcla(k, CREMA, 0.06))
    l.pol([(0, 0), (1000, 0), (500, 330)], mezcla(k, NEGRO, 0.16))
    l.pol([(0, 1500), (1000, 1500), (500, 1210)], mezcla(k, NEGRO, 0.12))
    cuerda = mezcla(CREMA, OXIDO, 0.35)
    for g, c in ((26, mezcla(k, NEGRO, 0.45)), (13, cuerda)):
        d = 7 if g == 26 else 0
        l.lin([(500 + d, 0), (500 + d, 1500)], g, c); l.lin([(0, 1040 + d), (1000, 1040 + d)], g, c)
    for s in (-1, 1):
        l.cir(500 + s * 62, 1015, 58, cuerda, 34); l.cir(500 + s * 66, 1015, 42, k, 20)
    l.cir(500, 1040, 24, cuerda)
    q = lambda x0, x1, y0, y1: rota([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], -9, 500, 640)
    l.pol(q(60, 940, 520, 760), VINO); l.pol(q(80, 920, 540, 740), mezcla(k, CREMA, 0.3))
    l.renglon("CLASSIFIED", 108, 585, 784, 132, VINO, None, 8.6)


if __name__ == "__main__":
    os.makedirs(SALIDA, exist_ok=True)
    for i, (nombre, fondo, f) in enumerate(A):
        l = Lienzo(1000, 1500, 600, fondo)
        f(l)
        papel(l, 300 + i).save(os.path.join(SALIDA, nombre + ".jpg"), quality=90)
    print(len(A), "afiches")
