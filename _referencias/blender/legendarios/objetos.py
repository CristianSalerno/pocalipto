# OBJETOS LEGENDARIOS (30/12/2026): los diez, el cofre y las cinco estructuras de las cimas.
#   Blender -b --python _referencias/blender/legendarios/objetos.py -- <repo> [clave ...]
# Usa el taller de la energía. Medidas reales en metros; +Y arriba y el frente mira a +Z.
# Las piezas con nombre (Manivela, Aguja, Luz, Plato...) las mueve el juego desde scripts/3d/legendarios/.
import json
import math
import os
import struct
import sys

REPO = sys.argv[sys.argv.index("--") + 1]
sys.path.insert(0, os.path.join(REPO, "_referencias", "blender", "energia"))
import taller_energia as T  # noqa: E402
from taller_energia import bola, caja, curva, disco, extruir, mover, pieza, redondeo, rev, tornillo, tubo  # noqa: E402

T.SALIDA = os.path.join(REPO, "assets", "legendarios")
LUCES = {"luz_roja": (1.0, 0.06, 0.03), "luz_verde": (0.15, 1.0, 0.25), "luz_ambar": (1.0, 0.55, 0.10), "luz_azul": (0.25, 0.65, 1.0)}
for n, c in LUCES.items():
    T.MAT[n] = (1.0, None, None, None)
    T.PLANOS[n] = (c, 0.3)
for n, c, r in (("negro", (0.018, 0.018, 0.020), 0.55), ("papel", (0.74, 0.70, 0.58), 0.9), ("esfera", (0.80, 0.76, 0.62), 0.4),
        ("tela_roja", (0.42, 0.035, 0.025), 0.95), ("tela_naranja", (0.75, 0.22, 0.03), 0.95), ("tela_blanca", (0.70, 0.67, 0.60), 0.95),
        ("cuero", (0.13, 0.060, 0.028), 0.7), ("nacar", (0.78, 0.70, 0.62), 0.22), ("tierra", (0.085, 0.060, 0.040), 1.0), ("quemado", (0.035, 0.030, 0.028), 0.9)):
    T.MAT[n] = (1.0, None, None, None)
    T.PLANOS[n] = (c, r)

LATON, COBRE, NIQUEL, OSCURO, ORO = "d0a24c", "c8703c", "d2cab8", "57524c", "e8b84a"
EST_V, EST_R = "6f7f5a", "ffffff"


def estrella(pz, x, y, z, r, mat="metal", tinte=ORO, g=0.006):
    """Estrella de cinco puntas que mira a +Z."""
    p = []
    for i in range(10):
        q, a = (r if i % 2 == 0 else r * 0.40), math.radians(90 + i * 36)
        p.append((x + math.cos(a) * q, y + math.sin(a) * q))
    extruir(pz, p, z, z + g, mat, tinte, min(0.002, g * 0.3))


def reloj(pz, x, y, z, r, aguja=None):
    """Instrumento redondo que mira a +Z, con su aguja aparte si se le da nombre."""
    disco(pz, (x, y, z + 0.006), "z", r, 0.016, "metal", LATON, 24)
    disco(pz, (x, y, z + 0.0145), "z", r * 0.84, 0.002, "esfera", None, 24)
    for k in range(9):
        a = math.radians(210 - 30 * k)
        with mover(x + math.cos(a) * r * 0.68, y + math.sin(a) * r * 0.68, z + 0.0165, rz=math.degrees(a)):
            caja(pz, (0, 0, 0), (r * 0.2, r * 0.045, 0.002), "negro" if k < 6 else "pintura_roja", None, 0)
    pa = pieza(aguja, (x, y, z + 0.018)) if aguja else pz
    caja(pa, (x, y + r * 0.28, z + 0.0185), (r * 0.06, r * 0.72, 0.002), "pintura_roja", None, 0)
    disco(pa, (x, y, z + 0.0190), "z", r * 0.10, 0.004, "negro", None, 10)


def bombilla(nombre, x, y, z, r, mat):
    pz = pieza(nombre, (x, y, z))
    disco(pz, (x, y, z), "z", r * 1.35, r * 0.5, "metal", LATON, 16)
    rev(pz, (x, y, z), "z", [(r, r * 0.2), (r * 0.95, r * 0.7), (r * 0.55, r * 1.1), (0, r * 1.2)], mat, None, 14)


def perilla(nombre, x, y, z, r):
    pz = pieza(nombre, (x, y, z))
    rev(pz, (x, y, z), "z", [(0, 0), (r * 1.15, 0), (r * 1.1, r * 0.25), (r * 0.85, r * 0.35), (r * 0.78, r * 0.95), (0, r)], "negro", None, 12)
    caja(pz, (x, y + r * 0.45, z + r * 1.0), (r * 0.14, r * 0.6, r * 0.08), "papel", None, 0)


def manivela(nombre, x, y, z, brazo, lado="x"):
    """Manivela que gira sobre el eje X y sale hacia +X."""
    pz = pieza(nombre, (x, y, z))
    disco(pz, (x + 0.02, y, z), "x", 0.028, 0.045, "metal", OSCURO, 14)
    tubo(pz, [(x + 0.045, y, z), (x + 0.055, y + brazo, z)], [0.013, 0.010], "metal", NIQUEL, 8)
    tubo(pz, [(x + 0.055, y + brazo, z), (x + 0.075, y + brazo, z)], 0.007, "metal", NIQUEL, 8)
    rev(pz, (x + 0.07, y + brazo, z), "x", [(0, 0), (0.014, 0.002), (0.018, 0.03), (0.015, 0.075), (0.010, 0.085), (0, 0.087)], "madera", "9a5a34", 12)


def esquinas(pz, a, h, f, y0=0.0, t=0.045, tinte=LATON):
    """Cantoneras de metal en las ocho esquinas de una caja a x h x f apoyada en y0."""
    for sx in (-1, 1):
        for sy in (0, 1):
            for sz in (-1, 1):
                caja(pz, (sx * (a / 2 - t / 2 + 0.004), y0 + (t / 2 - 0.004 if sy == 0 else h - t / 2 + 0.004), sz * (f / 2 - t / 2 + 0.004)), (t, t, t), "metal", tinte, 0.006)


# ------------------------------------------------------------------ 1. Máquina del clima
def clima():
    b = pieza("Base")
    for k in range(3):
        a = math.radians(90 + 120 * k)
        x, z = math.cos(a), math.sin(a)
        tubo(b, [(x * 0.13, 0.42, z * 0.13), (x * 0.44, 0.03, z * 0.44)], [0.024, 0.018], "pintura_amarilla", None, 10)
        disco(b, (x * 0.45, 0.012, z * 0.45), "y", 0.065, 0.024, "goma", None, 16)
        tubo(b, [(x * 0.30, 0.20, z * 0.30), (0, 0.24, 0)], 0.009, "metal", OSCURO, 6)
    extruir(b, redondeo(0.42, 0.40, 0.05, 4, 0, 0.56), -0.15, 0.15, "pintura_roja", None, 0.012)
    extruir(b, redondeo(0.36, 0.34, 0.03, 3, 0, 0.56), 0.148, 0.160, "pintura_crema", None, 0.003)
    for sx in (-1, 1):
        for y in (0.42, 0.70):
            tornillo(b, (sx * 0.165, y, 0.160), "z", 0.008)
    reloj(b, -0.085, 0.635, 0.160, 0.062, "Aguja")
    perilla("Perilla", 0.085, 0.635, 0.160, 0.040)
    for k, m in enumerate(("esfera", "luz_azul", "papel", "luz_ambar", "negro")):      # sol, lluvia, nieve, tormenta, niebla
        a = math.radians(150 - 30 * k)
        disco(b, (0.085 + math.cos(a) * 0.062, 0.635 + math.sin(a) * 0.062, 0.161), "z", 0.0085, 0.005, m, None, 10)
    bombilla("Luz", -0.11, 0.475, 0.160, 0.018, "luz_verde")
    disco(b, (0.09, 0.475, 0.165), "z", 0.038, 0.012, "pintura_amarilla", None, 18)
    disco(pieza("Boton", (0.09, 0.475, 0.175)), (0.09, 0.475, 0.178), "z", 0.027, 0.020, "luz_roja", None, 18)
    # bombona y tubos de los costados
    for sx in (-1, 1):
        rev(b, (sx * 0.29, 0.36, 0), "y", [(0, 0), (0.05, 0.008), (0.066, 0.04), (0.066, 0.27), (0.05, 0.31), (0.018, 0.325), (0.018, 0.35), (0, 0.352)], "pintura_turquesa", None, 18)
        tubo(b, curva((sx * 0.29, 0.70, 0), (sx * 0.29, 0.86, 0), (sx * 0.16, 0.86, 0), (sx * 0.09, 0.87, 0), 8), 0.011, "metal", COBRE, 8)
        for y in (0.42, 0.60):
            rev(b, (sx * 0.29, y, 0), "y", [(0.067, 0), (0.071, 0.004), (0.071, 0.018), (0.067, 0.022)], "metal", OSCURO, 18)
    # bomba de mano
    rev(b, (0, 0.46, -0.21), "y", [(0, 0), (0.035, 0), (0.035, 0.26), (0.02, 0.28), (0, 0.28)], "metal", LATON, 16)
    pb = pieza("Bomba", (0, 0.74, -0.21))
    tubo(pb, [(0, 0.66, -0.21), (0, 0.86, -0.21)], 0.009, "metal", NIQUEL, 8)
    tubo(pb, [(-0.11, 0.86, -0.21), (0.11, 0.86, -0.21)], [0.017, 0.017], "madera", "9a5a34", 10)
    # la trompeta que le grita al cielo
    t = pieza("Trompa", (0, 0.80, 0))
    per = [(0.10, 0.76), (0.105, 0.80), (0.075, 0.84), (0.070, 0.95), (0.085, 1.12), (0.125, 1.30), (0.20, 1.46), (0.30, 1.56), (0.345, 1.585)]
    rev(t, (0, 0, 0), "y", per + [(0.352, 1.592), (0.345, 1.600), (0.295, 1.572), (0.192, 1.47), (0.115, 1.30), (0.072, 1.10), (0.0, 1.08)], "metal", LATON, 32)
    for y, r in ((0.84, 0.080), (1.02, 0.082), (1.20, 0.108)):
        rev(t, (0, y, 0), "y", [(r - 0.012, 0), (r + 0.006, 0.006), (r + 0.006, 0.018), (r - 0.012, 0.026)], "metal", COBRE, 28)
    with mover(0, 0, 0):
        estrella(t, 0, 0.905, 0.066, 0.048, "pintura_roja", None, 0.012)
    # anemómetro
    a = pieza("Molinete", (0.17, 0.80, -0.08))
    tubo(b, [(0.17, 0.74, -0.08), (0.17, 0.94, -0.08)], 0.006, "metal", NIQUEL, 6)
    for k in range(3):
        g = math.radians(120 * k)
        tubo(a, [(0.17, 0.945, -0.08), (0.17 + math.cos(g) * 0.075, 0.945, -0.08 + math.sin(g) * 0.075)], 0.003, "metal", NIQUEL, 5)
        bola(a, (0.17 + math.cos(g) * 0.082, 0.945, -0.08 + math.sin(g) * 0.082), 0.020, "pintura_roja", None, 10, 6)


# ------------------------------------------------------------------ 2. Tesla de bolsillo
def tesla():
    b = pieza("Base")
    extruir(b, redondeo(0.46, 0.20, 0.02, 3, 0, 0.12), -0.18, 0.18, "madera", "7a4a2c", 0.008)
    caja(b, (0, 0.232, 0), (0.49, 0.024, 0.39), "madera", "5c3520", 0.008)
    caja(b, (0, 0.018, 0), (0.49, 0.030, 0.39), "madera", "5c3520", 0.008)
    esquinas(b, 0.49, 0.244, 0.39, 0.0, 0.05)
    caja(b, (0, 0.125, 0.184), (0.34, 0.135, 0.010), "metal", OSCURO, 0.004)
    reloj(b, -0.095, 0.125, 0.188, 0.052, "Aguja")
    bombilla("Luz", 0.02, 0.150, 0.190, 0.014, "luz_azul")
    perilla("Perilla", 0.105, 0.125, 0.190, 0.034)
    caja(b, (0.02, 0.095, 0.195), (0.012, 0.045, 0.016), "metal", LATON, 0.002)
    manivela("Manivela", 0.245, 0.13, 0.03, 0.14)
    # aisladores y bobina
    rev(b, (0, 0.244, 0), "y", [(0, 0), (0.12, 0), (0.12, 0.012), (0.10, 0.020), (0.105, 0.034), (0.085, 0.046), (0.09, 0.058), (0.062, 0.070), (0, 0.07)], "nacar", None, 26)
    rev(b, (0, 0.31, 0), "y", [(0.052, 0), (0.052, 0.36)], "negro", None, 24)
    for k in range(34):
        rev(b, (0, 0.318 + k * 0.0102, 0), "y", [(0.050, 0), (0.0575, 0.0035), (0.0575, 0.0062), (0.050, 0.0098)], "metal", COBRE, 22)
    for k in range(3):                                        # primario: tres vueltas gordas
        with mover(0, 0.30 + k * 0.024, 0):
            tubo(b, [(0.135 * math.cos(2 * math.pi * i / 28), 0, 0.135 * math.sin(2 * math.pi * i / 28)) for i in range(29)], 0.0075, "metal", COBRE, 8, False)
    for k in range(3):
        a = math.radians(30 + 120 * k)
        tubo(b, [(0.135 * math.cos(a), 0.245, 0.135 * math.sin(a)), (0.135 * math.cos(a), 0.37, 0.135 * math.sin(a))], 0.009, "nacar", None, 8)
    t = pieza("Toro", (0, 0.72, 0))
    rev(t, (0, 0.70, 0), "y", [(0.055, 0.0)] + [(0.115 + 0.040 * math.cos(math.radians(a)), 0.030 + 0.040 * math.sin(math.radians(a))) for a in range(-120, 121, 20)] + [(0.055, 0.060)], "metal", NIQUEL, 32)
    disco(t, (0, 0.73, 0), "y", 0.085, 0.036, "metal", NIQUEL, 28)
    tubo(t, [(0, 0.74, 0), (0, 0.87, 0)], [0.012, 0.006], "metal", LATON, 8)
    bola(t, (0, 0.885, 0), 0.027, "metal", LATON, 16, 10)
    for sx in (-1, 1):                                        # correas para llevarlo
        tubo(b, curva((sx * 0.20, 0.245, -0.12), (sx * 0.20, 0.33, -0.12), (sx * 0.20, 0.33, 0.12), (sx * 0.20, 0.245, 0.12), 10), 0.010, "cuero", None, 6, True, (1.6, 0.6))


# ------------------------------------------------------------------ 3. Sputnik-K
def sputnik():
    b = pieza("Base")
    extruir(b, redondeo(0.62, 0.17, 0.025, 3, 0, 0.095), -0.22, 0.22, "pintura_crema", "9aa583", 0.010)
    esquinas(b, 0.63, 0.18, 0.45, 0.005, 0.05, OSCURO)
    caja(b, (0, 0.183, 0.0), (0.56, 0.010, 0.38), "metal", OSCURO, 0.004)
    # teclado del código y pantalla redonda
    for f in range(3):
        for c in range(4):
            caja(b, (-0.21 + c * 0.052, 0.195, 0.045 + f * 0.050), (0.040, 0.020, 0.038), "pintura_roja" if (f, c) == (2, 3) else "nacar", None, 0.004)
    with mover(0.155, 0.19, 0.075, rx=-68):
        disco(b, (0, 0.0, 0.03), "z", 0.105, 0.075, "metal", OSCURO, 28)
        disco(pieza("Pantalla", (0.155, 0.19, 0.075)), (0, 0.0, 0.070), "z", 0.088, 0.006, "luz_verde", None, 28)
        for k in range(2):
            with mover(0, 0, 0.0745, rz=90 * k):
                caja(b, (0, 0, 0), (0.170, 0.0022, 0.002), "negro", None, 0)
        for r in (0.03, 0.06):
            rev(b, (0, 0, 0.0735), "z", [(r - 0.001, 0), (r + 0.001, 0.0015)], "negro", None, 28)
    reloj(b, -0.20, 0.10, 0.222, 0.045, "Aguja")
    perilla("Perilla", -0.07, 0.10, 0.222, 0.034)
    bombilla("Luz", 0.04, 0.10, 0.222, 0.015, "luz_roja")
    estrella(b, 0.20, 0.10, 0.222, 0.050, "pintura_roja", None, 0.006)
    tubo(b, curva((-0.09, 0.10, -0.225), (-0.09, 0.10, -0.29), (0.09, 0.10, -0.29), (0.09, 0.10, -0.225), 8), 0.012, "cuero", None, 8)
    # mástil y plato
    rev(b, (0, 0.188, -0.12), "y", [(0, 0), (0.06, 0), (0.06, 0.02), (0.032, 0.05), (0.028, 0.34), (0.036, 0.35), (0.036, 0.38), (0, 0.38)], "metal", NIQUEL, 18)
    p = pieza("Plato", (0, 0.60, -0.12))
    caja(p, (0, 0.60, -0.12), (0.10, 0.09, 0.08), "metal", OSCURO, 0.01)
    with mover(0, 0.62, -0.09, rx=-48):
        per = [(0.0, 0.05)] + [(0.40 * k / 8, 0.05 + 0.17 * (k / 8) ** 2) for k in range(1, 9)]
        rev(p, (0, 0, 0), "z", per + [(0.408, 0.222), (0.402, 0.228)] + [(0.40 * k / 8 * 0.99, 0.058 + 0.17 * (k / 8) ** 2) for k in range(8, 0, -1)] + [(0, 0.058)], "pintura_blanca", None, 36)
        for k in range(12):
            a = math.radians(30 * k)
            tubo(p, [(0.40 * q / 4 * math.cos(a), 0.40 * q / 4 * math.sin(a), 0.043 + 0.17 * (q / 4) ** 2) for q in range(5)], 0.006, "metal", OSCURO, 5)
        for k in range(3):
            a = math.radians(90 + 120 * k)
            tubo(p, [(0.34 * math.cos(a), 0.34 * math.sin(a), 0.19), (0.03 * math.cos(a), 0.03 * math.sin(a), 0.42)], 0.005, "metal", NIQUEL, 6)
        bola(p, (0, 0, 0.43), 0.052, "metal", NIQUEL, 20, 12)      # un Sputnik en el foco, con sus cuatro bigotes
        for k in range(4):
            a = math.radians(45 + 90 * k)
            tubo(p, [(0.045 * math.cos(a), 0.045 * math.sin(a), 0.42), (0.11 * math.cos(a), 0.11 * math.sin(a), 0.27)], 0.003, "metal", NIQUEL, 5)


# ------------------------------------------------------------------ 4. Exoesqueleto Stakhanov-5
def exo():
    e = pieza("Espalda", (0, 1.15, 0))
    extruir(e, redondeo(0.34, 0.46, 0.06, 4, 0, 1.20), -0.24, -0.09, "pintura_amarilla", None, 0.016)
    extruir(e, redondeo(0.24, 0.20, 0.03, 3, 0, 1.28), -0.262, -0.238, "metal", OSCURO, 0.005)
    for k in range(5):
        caja(e, (0, 1.21 + k * 0.034, -0.266), (0.20, 0.012, 0.012), "metal", NIQUEL, 0.002)
    with mover(0, 0, 0, ry=180):
        estrella(e, 0, 1.08, 0.238, 0.060, "pintura_roja", None, 0.010)
    for sx in (-1, 1):
        rev(e, (sx * 0.12, 1.40, -0.17), "y", [(0.030, 0), (0.030, 0.13), (0.036, 0.14), (0.036, 0.17), (0.028, 0.17), (0.024, 0.13), (0, 0.13)], "oxido", None, 14)
        rev(e, (sx * 0.215, 1.02, -0.16), "y", [(0, 0), (0.030, 0.006), (0.040, 0.03), (0.040, 0.26), (0.028, 0.30), (0, 0.305)], "pintura_roja", None, 16)
        # hombreras y correas
        tubo(e, curva((sx * 0.13, 1.40, -0.10), (sx * 0.15, 1.56, -0.02), (sx * 0.15, 1.52, 0.16), (sx * 0.12, 1.22, 0.15), 10), 0.020, "cuero", None, 8, True, (1.7, 0.5))
        with mover(sx * 0.27, 1.44, -0.02, rz=-sx * 22):
            rev(e, (0, 0, 0), "y", [(0.115, -0.03), (0.110, 0.02), (0.080, 0.065), (0.035, 0.085), (0, 0.088)], "pintura_amarilla", None, 18)
            tornillo(e, (0, 0.09, 0), "y", 0.014)
    rev(e, (0, 0.96, -0.01), "y", [(0.185, 0), (0.205, 0.006), (0.205, 0.055), (0.185, 0.062)], "metal", OSCURO, 28, 0, 360)
    caja(e, (0, 0.99, 0.200), (0.10, 0.075, 0.03), "metal", LATON, 0.006)
    estrella(e, 0, 0.99, 0.215, 0.026, "pintura_roja", None, 0.005)
    reloj(e, 0.0, 1.22, 0.150, 0.042, "Aguja")
    caja(e, (0, 1.22, 0.142), (0.26, 0.035, 0.012), "cuero", None, 0.003)
    bombilla("Luz", 0.10, 1.34, -0.075, 0.014, "luz_ambar")
    for lado, sx in (("I", 1), ("D", -1)):
        p = pieza("Pierna" + lado, (sx * 0.22, 0.97, 0))
        disco(p, (sx * 0.225, 0.95, 0), "x", 0.062, 0.05, "metal", NIQUEL, 20)
        tubo(p, [(sx * 0.235, 0.94, 0), (sx * 0.225, 0.52, 0.03)], [0.026, 0.022], "pintura_amarilla", None, 10)
        tubo(p, [(sx * 0.255, 0.88, -0.055), (sx * 0.250, 0.68, -0.035)], 0.022, "metal", OSCURO, 10)
        tubo(p, [(sx * 0.250, 0.68, -0.035), (sx * 0.240, 0.54, -0.005)], 0.011, "metal", NIQUEL, 8)
        disco(p, (sx * 0.225, 0.50, 0.03), "x", 0.052, 0.056, "metal", NIQUEL, 20)
        extruir(p, redondeo(0.12, 0.13, 0.03, 3, sx * 0.17, 0.50), 0.075, 0.10, "pintura_roja", None, 0.008)
        tubo(p, [(sx * 0.225, 0.49, 0.03), (sx * 0.215, 0.09, 0.0)], [0.024, 0.020], "pintura_amarilla", None, 10)
        tubo(p, [(sx * 0.245, 0.44, -0.03), (sx * 0.232, 0.16, -0.04)], 0.014, "metal", COBRE, 8)
        caja(p, (sx * 0.17, 0.035, 0.04), (0.15, 0.045, 0.31), "metal", OSCURO, 0.012)
        caja(p, (sx * 0.17, 0.008, 0.04), (0.16, 0.016, 0.33), "goma", None, 0.004)
        for y in (0.76, 0.28):
            tubo(p, [(sx * 0.225 - sx * 0.075 + 0.085 * math.cos(math.radians(a)), y, 0.085 * math.sin(math.radians(a))) for a in range(0, 361, 24)], 0.012, "cuero", None, 6, False, (0.5, 1.7))
        b = pieza("Brazo" + lado, (sx * 0.33, 1.42, 0))
        disco(b, (sx * 0.335, 1.40, -0.02), "x", 0.050, 0.05, "metal", NIQUEL, 18)
        tubo(b, [(sx * 0.345, 1.39, -0.02), (sx * 0.385, 1.10, 0.0)], [0.024, 0.020], "pintura_amarilla", None, 10)
        disco(b, (sx * 0.385, 1.09, 0.0), "x", 0.042, 0.05, "metal", NIQUEL, 18)
        tubo(b, [(sx * 0.385, 1.08, 0.0), (sx * 0.395, 0.84, 0.10)], [0.022, 0.030], "pintura_amarilla", None, 10)
        tubo(b, [(sx * 0.365, 1.30, 0.045), (sx * 0.395, 1.04, 0.075)], 0.012, "metal", NIQUEL, 8)
        caja(b, (sx * 0.395, 0.80, 0.115), (0.10, 0.085, 0.10), "pintura_roja", None, 0.012)
        for k in (-1, 0, 1):                                   # garra de tres dedos
            tubo(b, [(sx * 0.395 + k * 0.032, 0.765, 0.14), (sx * 0.395 + k * 0.040, 0.69, 0.165), (sx * 0.395 + k * 0.030, 0.63, 0.13)], [0.013, 0.012, 0.005], "metal", NIQUEL, 7)


# ------------------------------------------------------------------ 5. Samovar con reactor
def samovar():
    b = pieza("Base")
    caja(b, (0, 0.022, 0), (0.30, 0.026, 0.30), "metal", LATON, 0.010)
    for sx in (-1, 1):
        for sz in (-1, 1):
            bola(b, (sx * 0.125, 0.012, sz * 0.125), 0.020, "metal", COBRE, 12, 8)
    rev(b, (0, 0, 0), "y", [(0.12, 0.034), (0.115, 0.045), (0.075, 0.060), (0.060, 0.085), (0.075, 0.105), (0.115, 0.125), (0.158, 0.190), (0.180, 0.285), (0.176, 0.350),
        (0.186, 0.368), (0.192, 0.385), (0.186, 0.402), (0.150, 0.415), (0.125, 0.440), (0.085, 0.455), (0.075, 0.47), (0, 0.47)], "metal", ORO, 40)
    for k in range(20):                                       # gajos
        with mover(ry=18 * k):
            tubo(b, [(0, 0.150, 0.133), (0, 0.200, 0.163), (0, 0.285, 0.181), (0, 0.345, 0.177)], [0.003, 0.007, 0.008, 0.004], "metal", LATON, 5)
    for sx in (-1, 1):                                        # asas
        tubo(b, curva((sx * 0.178, 0.34, 0), (sx * 0.275, 0.37, 0), (sx * 0.285, 0.24, 0), (sx * 0.176, 0.235, 0), 10), 0.010, "metal", COBRE, 8)
        rev(b, (sx * 0.262, 0.262, 0), "y", [(0, 0), (0.014, 0), (0.019, 0.03), (0.014, 0.065), (0, 0.065)], "madera", "5c3520", 12)
    # canilla
    tubo(b, [(0, 0.165, 0.14), (0, 0.165, 0.235)], [0.017, 0.012], "metal", COBRE, 10)
    tubo(b, curva((0, 0.165, 0.225), (0, 0.165, 0.255), (0, 0.155, 0.262), (0, 0.125, 0.262), 6), 0.011, "metal", COBRE, 10)
    c = pieza("Canilla", (0, 0.18, 0.215))
    tubo(c, [(0, 0.165, 0.215), (0, 0.215, 0.215)], 0.007, "metal", LATON, 8)
    tubo(c, [(-0.032, 0.217, 0.215), (0.032, 0.217, 0.215)], [0.009, 0.009], "metal", LATON, 8)
    # ventanilla del reactor, que brilla
    disco(b, (0, 0.285, 0.180), "z", 0.062, 0.028, "metal", OSCURO, 26)
    for k in range(8):
        a = math.radians(45 * k + 22)
        tornillo(b, (math.cos(a) * 0.052, 0.285 + math.sin(a) * 0.052, 0.195), "z", 0.0055)
    disco(pieza("Luz", (0, 0.285, 0.19)), (0, 0.285, 0.1945), "z", 0.040, 0.006, "luz_verde", None, 24)
    reloj(b, 0.105, 0.225, 0.150, 0.030, "Aguja")
    # corona, barra de control y tetera
    rev(b, (0, 0.47, 0), "y", [(0.062, 0), (0.062, 0.05), (0.085, 0.062), (0.090, 0.075), (0.082, 0.078), (0.055, 0.06), (0.055, 0.0)], "metal", LATON, 28)
    for k in range(10):
        a = 2 * math.pi * k / 10
        disco(b, (0.0625 * math.cos(a), 0.497, 0.0625 * math.sin(a)), (math.cos(a), 0, math.sin(a)), 0.007, 0.003, "negro", None, 8)
    t = pieza("Tetera", (0, 0.545, 0))
    rev(t, (0, 0.545, 0), "y", [(0, 0), (0.048, 0), (0.072, 0.025), (0.078, 0.055), (0.062, 0.090), (0.036, 0.100), (0.036, 0.106), (0.020, 0.118), (0, 0.121)], "nacar", None, 26)
    rev(t, (0, 0.545, 0), "y", [(0.0785, 0.047), (0.0795, 0.052), (0.0785, 0.058)], "pintura_roja", None, 26)
    tubo(t, curva((0.070, 0.585, 0), (0.115, 0.590, 0), (0.105, 0.640, 0), (0.135, 0.655, 0), 7), [0.017 - 0.0014 * k for k in range(8)], "nacar", None, 9)
    tubo(t, curva((-0.070, 0.630, 0), (-0.130, 0.655, 0), (-0.130, 0.575, 0), (-0.070, 0.580, 0), 8), 0.007, "nacar", None, 7)
    for k in range(3):                                        # tres barras de control detrás
        x = (-0.055, 0, 0.055)[k]
        pb = pieza("Barra%d" % (k + 1), (x, 0.44, -0.115))
        tubo(pb, [(x, 0.36, -0.115), (x, 0.60, -0.115)], 0.0085, "metal", NIQUEL, 8)
        rev(pb, (x, 0.595, -0.115), "y", [(0, 0), (0.016, 0.002), (0.018, 0.018), (0.010, 0.030), (0, 0.031)], "luz_roja", None, 12)
        disco(b, (x, 0.432, -0.115), "y", 0.018, 0.016, "metal", OSCURO, 12)


# ------------------------------------------------------------------ 6. Acordeón Camarada Bayan
def acordeon():
    f = pieza("Fuelle", (0, 0.20, 0))
    n = 11
    for k in range(n):
        x0, x1 = -0.115 + 0.23 * k / n, -0.115 + 0.23 * (k + 1) / n
        xm = (x0 + x1) / 2
        for (a, b, ha, hb) in ((x0, xm, 0.150, 0.180), (xm, x1, 0.180, 0.150)):
            for (p, q) in (((0, 1), 0), ((0, -1), 1)):
                pass
            with mover(a, 0.20, 0, ry=90):
                pass
        disco_r = [(0.0, 0.0)]
        rev_perfil = redondeo(0.17, 0.35, 0.02, 2)
        with mover(xm, 0.20, 0, ry=90):
            extruir(f, rev_perfil, -(x1 - x0) * 0.46, (x1 - x0) * 0.46, "tela_roja" if k % 2 else "negro", None, 0.0085)
            for sx in (-1, 1):
                for sy in (-1, 1):
                    caja(f, (sx * 0.078, sy * 0.168, 0), (0.022, 0.022, 0.012), "metal", LATON, 0.002)
    for lado, sx in (("I", 1), ("D", -1)):
        c = pieza("Caja" + lado, (sx * 0.115, 0.20, 0))
        with mover(sx * 0.165, 0.20, 0, ry=90):
            extruir(c, redondeo(0.20, 0.39, 0.035, 4), -0.050, 0.050, "pintura_roja", None, 0.010)
        for y in (0.03, 0.37):
            caja(c, (sx * 0.165, y, 0), (0.106, 0.012, 0.165), "metal", ORO, 0.003)
        with mover(sx * 0.165, 0.20, 0.100):                    # rejilla calada con estrella
            extruir(c, redondeo(0.080, 0.30, 0.02, 3), 0, 0.007, "metal", ORO, 0.002)
            for k in range(9):
                if k != 4:
                    caja(c, (0, -0.12 + 0.03 * k, 0.0075), (0.056, 0.009, 0.002), "negro", None, 0)
            estrella(c, 0, 0, 0.007, 0.030, "luz_roja", None, 0.004)
    # teclado de la mano derecha (el lado -X) y botones de la izquierda
    c = pieza("CajaD")
    caja(c, (-0.232, 0.20, 0.055), (0.030, 0.37, 0.055), "negro", None, 0.006)
    for k in range(15):
        y = 0.030 + 0.0243 * k
        caja(c, (-0.258, y, 0.060), (0.045, 0.0215, 0.012), "nacar", None, 0.002)
        if k % 7 not in (2, 6):
            caja(c, (-0.250, y + 0.012, 0.068), (0.030, 0.011, 0.012), "negro", None, 0.002)
    i = pieza("CajaI")
    for f_ in range(3):
        for k in range(10):
            disco(i, (0.219, 0.065 + 0.030 * k + f_ * 0.010, -0.045 + f_ * 0.045), "x", 0.0085, 0.014, "nacar", None, 10)
    tubo(i, curva((0.215, 0.03, 0.075), (0.265, 0.12, 0.075), (0.265, 0.28, 0.075), (0.215, 0.37, 0.075), 8), 0.012, "cuero", None, 7, True, (0.5, 1.8))
    for y in (0.36, 0.04):
        tubo(c, curva((-0.165, y, -0.10), (-0.165, y, -0.20), (-0.165, 0.20 + (y - 0.2) * 0.4, -0.22), (-0.165, 0.20, -0.21), 8), 0.013, "cuero", None, 7, True, (1.8, 0.5))


# ------------------------------------------------------------------ 7. Laika-2
def laika():
    c = pieza("Cuerpo", (0, 0.40, 0))
    with mover(0, 0.40, 0):                                    # barril con anillos, como un satélite
        rev(c, (0, 0, -0.30), "z", [(0, 0), (0.07, 0.006), (0.118, 0.045), (0.128, 0.09), (0.128, 0.36), (0.140, 0.40), (0.140, 0.50), (0.110, 0.57), (0.05, 0.60), (0, 0.602)], "metal", NIQUEL, 28)
        for z in (-0.20, -0.05, 0.08):
            rev(c, (0, 0, z), "z", [(0.128, 0), (0.136, 0.004), (0.136, 0.018), (0.128, 0.022)], "pintura_roja", None, 28)
        for k in range(16):
            a = 2 * math.pi * k / 16
            bola(c, (0.139 * math.cos(a), 0.139 * math.sin(a), 0.125), 0.006, "metal", OSCURO, 6, 4)
    for sx in (-1, 1):
        with mover(0, 0, 0, ry=90 * sx):
            estrella(c, 0, 0.40, 0.126, 0.055, "pintura_roja", None, 0.010)
    caja(c, (0, 0.532, -0.08), (0.10, 0.035, 0.18), "metal", OSCURO, 0.008)
    for k in range(4):
        caja(c, (0, 0.552, -0.14 + 0.04 * k), (0.075, 0.008, 0.018), "metal", COBRE, 0.002)
    reloj_z = pieza("Cuerpo")
    with mover(0, 0.40, -0.302, ry=180):
        disco(reloj_z, (0, 0, 0), "z", 0.035, 0.012, "metal", LATON, 18)
    h = pieza("Cabeza", (0, 0.52, 0.27))
    tubo(h, curva((0, 0.46, 0.24), (0, 0.52, 0.29), (0, 0.55, 0.32), (0, 0.60, 0.34), 6), [0.058, 0.056, 0.054, 0.052, 0.050, 0.050, 0.050], "goma", None, 14)
    rev(h, (0, 0.52, 0.29), (0, 0.6, 0.45), [(0.062, 0), (0.070, 0.006), (0.070, 0.024), (0.062, 0.030)], "pintura_roja", None, 18)
    bola(h, (0, 0.645, 0.36), 0.092, "metal", NIQUEL, 22, 14, 0.95)
    extruir(h, redondeo(0.088, 0.066, 0.022, 3, 0, 0.632), 0.42, 0.535, "metal", NIQUEL, 0.012)
    bola(h, (0, 0.652, 0.540), 0.018, "goma", None, 12, 8)
    for lado, sx in (("I", 1), ("D", -1)):
        disco(h, (sx * 0.043, 0.678, 0.438), "z", 0.026, 0.020, "metal", OSCURO, 16)
        disco(pieza("Ojo" + lado, (sx * 0.043, 0.678, 0.45)), (sx * 0.043, 0.678, 0.449), "z", 0.019, 0.006, "luz_roja", None, 16)
        with mover(sx * 0.055, 0.725, 0.345, rz=-sx * 16, rx=-8):
            extruir(h, [(-0.030, 0), (0.030, 0), (0.012, 0.085), (0.0, 0.10), (-0.012, 0.085)], -0.007, 0.007, "metal", COBRE, 0.003)
    m = pieza("Mandibula", (0, 0.605, 0.42))
    extruir(m, redondeo(0.074, 0.022, 0.008, 2, 0, 0.590), 0.415, 0.520, "metal", OSCURO, 0.004)
    for k in range(5):
        for sx in (-1, 1):
            rev(m, (sx * 0.029, 0.600, 0.44 + 0.018 * k), "y", [(0.006, 0), (0, 0.018)], "metal", NIQUEL, 5)
    q = pieza("Cola", (0, 0.47, -0.27))
    tubo(q, [(0, 0.46, -0.27), (0, 0.60, -0.34), (0, 0.76, -0.38)], [0.009, 0.006, 0.003], "metal", NIQUEL, 7)
    bola(q, (0, 0.77, -0.382), 0.016, "luz_roja", None, 12, 8)
    for nombre, x, z in (("PataDI", 0.12, 0.17), ("PataDD", -0.12, 0.17), ("PataTI", 0.12, -0.20), ("PataTD", -0.12, -0.20)):
        p = pieza(nombre, (x, 0.39, z))
        s = 1 if x > 0 else -1
        disco(p, (x + s * 0.012, 0.39, z), "x", 0.052, 0.042, "pintura_roja", None, 20)
        tornillo(p, (x + s * 0.036, 0.39, z), "x", 0.014)
        tubo(p, [(x + s * 0.015, 0.38, z), (x + s * 0.015, 0.215, z - 0.055)], [0.022, 0.017], "metal", NIQUEL, 10)
        tubo(p, [(x + s * 0.032, 0.35, z + 0.022), (x + s * 0.032, 0.235, z - 0.030)], 0.008, "metal", COBRE, 7)
        disco(p, (x + s * 0.015, 0.21, z - 0.057), "x", 0.024, 0.040, "metal", OSCURO, 14)
        tubo(p, [(x + s * 0.015, 0.21, z - 0.057), (x + s * 0.015, 0.045, z + 0.010)], [0.016, 0.012], "metal", NIQUEL, 9)
        rev(p, (x + s * 0.015, 0.0, z + 0.018), "y", [(0, 0), (0.030, 0), (0.034, 0.012), (0.026, 0.038), (0.010, 0.052), (0, 0.054)], "goma", None, 14)


# ------------------------------------------------------------------ 8. Mochila cohete Gagarin
def cohete():
    b = pieza("Base", (0, 0.40, 0))
    caja(b, (0, 0.42, 0.055), (0.30, 0.46, 0.035), "cuero", None, 0.012)
    for y in (0.27, 0.56):
        caja(b, (0, y, 0.020), (0.38, 0.045, 0.045), "metal", OSCURO, 0.006)
    for sx in (-1, 1):
        x = sx * 0.125
        rev(b, (x, 0, -0.055), "y", [(0.0, 0.235), (0.055, 0.235), (0.098, 0.27), (0.104, 0.33), (0.104, 0.60), (0.090, 0.68), (0.060, 0.75), (0.026, 0.80), (0.010, 0.83), (0, 0.835)], "pintura_blanca", None, 28)
        for y, m in ((0.33, "pintura_roja"), (0.58, "pintura_roja")):
            rev(b, (x, y, -0.055), "y", [(0.1035, 0), (0.108, 0.004), (0.108, 0.030), (0.1035, 0.034)], m, None, 28)
        rev(b, (x, 0, -0.055), "y", [(0.034, 0.24), (0.038, 0.20), (0.050, 0.15), (0.075, 0.09), (0.088, 0.055), (0.083, 0.055), (0.068, 0.09), (0.042, 0.15), (0, 0.17)], "metal", COBRE, 26)
        disco(pieza("Luz"), (x, 0.155, -0.055), "y", 0.040, 0.008, "luz_ambar", None, 18)
        for k in range(3):                                     # aletas
            a = 30 + 120 * k if sx > 0 else 150 - 120 * k + 0
            with mover(x, 0, -0.055, ry=a):
                extruir(b, [(0.095, 0.30), (0.165, 0.17), (0.165, 0.10), (0.095, 0.22)], -0.005, 0.005, "pintura_roja", None, 0.002)
        # correas y mandos
        tubo(b, curva((sx * 0.10, 0.64, 0.07), (sx * 0.12, 0.74, 0.16), (sx * 0.13, 0.62, 0.28), (sx * 0.12, 0.33, 0.09), 12), 0.018, "cuero", None, 8, True, (1.7, 0.5))
        tubo(b, curva((sx * 0.21, 0.30, 0.02), (sx * 0.30, 0.28, 0.02), (sx * 0.31, 0.29, 0.10), (sx * 0.31, 0.30, 0.26), 9), 0.011, "metal", NIQUEL, 8)
        tubo(b, [(sx * 0.31, 0.30, 0.25), (sx * 0.31, 0.37, 0.28)], 0.017, "goma", None, 10)
        disco(b, (sx * 0.31, 0.376, 0.2825), (0, 0.9, 0.4), 0.012, 0.012, "luz_roja", None, 12)
    with mover(0, 0, 0, ry=180):
        estrella(b, 0, 0.47, 0.118, 0.055, "metal", ORO, 0.010)
    rev(b, (0, 0.30, -0.12), "y", [(0, 0), (0.030, 0.004), (0.038, 0.03), (0.038, 0.13), (0.02, 0.155), (0, 0.157)], "metal", LATON, 16)
    for sx in (-1, 1):
        tubo(b, curva((0, 0.455, -0.12), (0, 0.52, -0.12), (sx * 0.06, 0.60, -0.15), (sx * 0.10, 0.66, -0.13), 8), 0.007, "metal", COBRE, 7)
    reloj(b, 0.0, 0.66, 0.045, 0.040, "Aguja")
    caja(b, (0, 0.63, 0.040), (0.05, 0.10, 0.012), "metal", OSCURO, 0.003)


# ------------------------------------------------------------------ 9. Valija nuclear Camaradita
def valija():
    b = pieza("Base")
    extruir(b, redondeo(0.58, 0.15, 0.02, 3, 0, 0.082), -0.20, 0.20, "cuero", None, 0.010)
    esquinas(b, 0.585, 0.155, 0.405, 0.004, 0.055)
    caja(b, (0, 0.158, 0), (0.545, 0.008, 0.365), "metal", OSCURO, 0.003)
    tubo(b, curva((-0.09, 0.085, 0.205), (-0.085, 0.085, 0.265), (0.085, 0.085, 0.265), (0.09, 0.085, 0.205), 8), 0.013, "cuero", None, 8)
    for sx in (-1, 1):
        caja(b, (sx * 0.19, 0.125, 0.205), (0.045, 0.055, 0.014), "metal", ORO, 0.004)
    # la ojiva acostada, a medio hundir
    rev(b, (-0.24, 0.165, -0.085), "x", [(0, 0), (0.030, 0.004), (0.052, 0.03), (0.056, 0.07), (0.056, 0.34), (0.046, 0.40), (0.022, 0.455), (0, 0.475)], "pintura_crema", "9aa583", 26)
    for x in (-0.15, 0.06):
        rev(b, (x, 0.165, -0.085), "x", [(0.056, 0), (0.063, 0.003), (0.063, 0.024), (0.056, 0.027)], "metal", OSCURO, 26)
    rev(b, (-0.05, 0.165, -0.085), "x", [(0.0565, 0), (0.0575, 0.002), (0.0575, 0.030), (0.0565, 0.032)], "pintura_roja", None, 26)
    for k, col in enumerate(("pintura_roja", "pintura_amarilla", "pintura_turquesa")):
        tubo(b, curva((0.02 + 0.03 * k, 0.215, -0.07), (0.05 + 0.04 * k, 0.27, -0.03), (0.0 + 0.05 * k, 0.24, 0.03), (0.02 + 0.03 * k, 0.163, 0.04), 9), 0.0045, col, None, 6)
    # teclas, llaves y la luz
    for f in range(3):
        for c in range(3):
            caja(b, (-0.045 + c * 0.040, 0.168, 0.060 + f * 0.038), (0.031, 0.016, 0.029), "nacar", None, 0.003)
    for lado, x in (("A", -0.205), ("B", 0.205)):
        disco(b, (x, 0.166, 0.095), "y", 0.034, 0.012, "metal", LATON, 20)
        ll = pieza("Llave" + lado, (x, 0.17, 0.095))
        caja(ll, (x, 0.186, 0.095), (0.006, 0.030, 0.014), "metal", NIQUEL, 0.001)
        disco(ll, (x, 0.212, 0.095), "x", 0.019, 0.007, "luz_roja", None, 16)
    l = pieza("Luz", (0.13, 0.17, 0.10))
    disco(b, (0.125, 0.164, 0.10), "y", 0.024, 0.010, "metal", OSCURO, 16)
    bola(l, (0.125, 0.170, 0.10), 0.017, "luz_roja", None, 14, 8)
    caja(b, (-0.125, 0.167, 0.095), (0.050, 0.012, 0.030), "negro", None, 0.003)
    # tapa abierta con la foto del partido (una estrella) y el mapa
    t = pieza("Tapa", (0, 0.160, -0.20))
    with mover(0, 0.160, -0.20, rx=-12):
        caja(t, (0, 0.20, -0.03), (0.58, 0.40, 0.045), "cuero", None, 0.012)
        caja(t, (0, 0.20, -0.005), (0.53, 0.35, 0.006), "tela_roja", None, 0.002)
        caja(t, (0, 0.20, 0.000), (0.40, 0.25, 0.004), "papel", None, 0)
        estrella(t, 0, 0.20, 0.002, 0.095, "pintura_roja", None, 0.005)
        for sx in (-1, 1):
            for y in (0.02, 0.38):
                caja(t, (sx * 0.268, y, -0.03), (0.052, 0.052, 0.054), "metal", LATON, 0.006)
    for sx in (-1, 1):
        tubo(b, [(sx * 0.265, 0.16, -0.08), (sx * 0.265, 0.32, -0.225)], 0.005, "metal", LATON, 6)


# ------------------------------------------------------------------ 10. Fotocopiadora del Pueblo
def copiadora():
    b = pieza("Base")
    extruir(b, redondeo(0.74, 0.56, 0.03, 3, 0, 0.36), -0.27, 0.27, "pintura_crema", None, 0.012)
    caja(b, (0, 0.055, 0), (0.68, 0.05, 0.48), "metal", OSCURO, 0.008)
    for sx in (-1, 1):
        for sz in (-1, 1):
            disco(b, (sx * 0.29, 0.028, sz * 0.20), "x", 0.028, 0.026, "goma", None, 14)
    extruir(b, redondeo(0.78, 0.13, 0.03, 3, 0, 0.70), -0.30, 0.30, "pintura_turquesa", None, 0.012)
    caja(b, (-0.05, 0.768, 0), (0.58, 0.010, 0.50), "metal", OSCURO, 0.004)
    caja(pieza("Luz", (-0.05, 0.772, 0)), (-0.05, 0.774, 0), (0.50, 0.006, 0.42), "luz_verde", None, 0.001)
    # panel
    with mover(0.0, 0.70, 0.302):
        caja(b, (-0.08, 0, 0.002), (0.46, 0.085, 0.010), "metal", OSCURO, 0.003)
    reloj(b, -0.24, 0.70, 0.308, 0.036, "Aguja")
    perilla("Perilla", -0.14, 0.70, 0.308, 0.028)
    for k, m in enumerate(("luz_verde", "luz_ambar", "luz_roja")):
        disco(b, (-0.06 + 0.035 * k, 0.70, 0.312), "z", 0.010, 0.010, m, None, 12)
    disco(pieza("Boton", (0.09, 0.70, 0.312)), (0.09, 0.70, 0.316), "z", 0.024, 0.018, "luz_roja", None, 18)
    estrella(b, 0.26, 0.70, 0.300, 0.045, "pintura_roja", None, 0.008)
    # cajones de papel y bandeja de salida
    for y in (0.19, 0.33):
        caja(b, (0, y, 0.275), (0.60, 0.115, 0.014), "pintura_blanca", None, 0.006)
        caja(b, (0, y + 0.01, 0.290), (0.16, 0.022, 0.018), "metal", OSCURO, 0.005)
    caja(b, (0, 0.50, 0.272), (0.60, 0.13, 0.008), "negro", None, 0.004)
    with mover(0, 0.455, 0.36, rx=14):
        caja(b, (0, 0, 0), (0.56, 0.012, 0.24), "metal", NIQUEL, 0.003)
        for k in range(4):
            with mover(0.01 * k, 0.010 + 0.004 * k, 0.0, ry=(3, -5, 2, 7)[k]):
                caja(b, (0, 0, 0), (0.30, 0.002, 0.21), "papel", None, 0)
    manivela("Manivela", 0.375, 0.42, 0.05, 0.17)
    disco(b, (0.375, 0.42, 0.05), "x", 0.075, 0.018, "metal", LATON, 24)
    # tapa abierta
    t = pieza("Tapa", (-0.05, 0.775, -0.26))
    with mover(-0.05, 0.775, -0.26, rx=-52):
        caja(t, (0, 0.022, 0.27), (0.62, 0.036, 0.53), "pintura_turquesa", None, 0.010)
        caja(t, (0, 0.003, 0.27), (0.54, 0.006, 0.45), "nacar", None, 0.002)
        caja(t, (0, 0.025, 0.545), (0.16, 0.022, 0.03), "metal", LATON, 0.006)
    for x in (-0.28, 0.18):
        disco(b, (x, 0.778, -0.268), "x", 0.018, 0.06, "metal", OSCURO, 12)


# ------------------------------------------------------------------ cofre
def cofre():
    b = pieza("Base")
    caja(b, (0, 0.24, 0), (1.10, 0.42, 0.62), "madera", "8a2a1e", 0.010)
    caja(b, (0, 0.03, 0), (1.18, 0.06, 0.70), "madera", "4a2618", 0.010)
    for x in (-0.42, 0.42):
        caja(b, (x, 0.24, 0), (0.09, 0.435, 0.645), "metal", ORO, 0.006)
    for sx in (-1, 1):
        tubo(b, curva((sx * 0.555, 0.30, -0.12), (sx * 0.66, 0.24, -0.12), (sx * 0.66, 0.24, 0.12), (sx * 0.555, 0.30, 0.12), 8), 0.015, "metal", LATON, 8)
        for y in (0.08, 0.40):
            for x in (0.39, 0.45):
                tornillo(b, (sx * x, y, 0.324), "z", 0.012)
    caja(b, (0, 0.30, 0.316), (0.20, 0.19, 0.022), "metal", ORO, 0.006)
    estrella(b, 0, 0.30, 0.327, 0.082, "pintura_roja", None, 0.014)
    caja(b, (0, 0.447, 0), (1.02, 0.012, 0.54), "tela_roja", None, 0)
    t = pieza("tapa", (0, 0.45, -0.31))
    per = [(-0.31, 0.45), (-0.31, 0.53), (-0.22, 0.60), (0, 0.635), (0.22, 0.60), (0.31, 0.53), (0.31, 0.45)]
    with mover(0, 0, 0, ry=90):
        extruir(t, [(-z, y) for z, y in per], -0.55, 0.55, "madera", "8a2a1e", 0.010)
        for x in (-0.42, 0.42):
            extruir(t, [(-z * 1.03, y + (0.012 if y > 0.46 else 0)) for z, y in per], x - 0.045, x + 0.045, "metal", ORO, 0.005)
    disco(pieza("Luz", (0, 0.56, 0.31)), (0, 0.50, 0.325), "z", 0.030, 0.020, "luz_ambar", None, 18)


# ================================================================== ESTRUCTURAS DE LAS CIMAS
def escalera(pz, z, y0, y1, x=0.0, sosten=None):
    """Escalera de mano pegada a la cara +Z. Peldaños cada 0,3 m, con aros de seguridad por fuera."""
    for sx in (-1, 1):
        tubo(pz, [(x + sx * 0.24, y0, z), (x + sx * 0.24, y1 + 1.05, z)], 0.024, "galvanizado", None, 7)
    k = 1
    while y0 + 0.3 * k <= y1 + 0.02:
        tubo(pz, [(x - 0.24, y0 + 0.3 * k, z), (x + 0.24, y0 + 0.3 * k, z)], 0.014, "oxido", None, 6)
        k += 1
    y = y0 + 2.6
    while y < y1 + 0.9:
        tubo(pz, [(x + 0.24 * math.cos(math.radians(a)) * (1 + 0.55 * math.sin(math.radians(a))), y, z + 0.78 * math.sin(math.radians(a))) for a in range(0, 181, 20)], 0.012, "oxido", None, 5)
        y += 1.2
    for a in (40, 90, 140):
        g = math.radians(a)
        px, pz_ = x + 0.24 * math.cos(g) * (1 + 0.55 * math.sin(g)), z + 0.78 * math.sin(g)
        if y1 - y0 > 3:
            tubo(pz, [(px, y0 + 2.6, pz_), (px, y1 + 0.8, pz_)], 0.010, "oxido", None, 5)
    if sosten is not None:
        y = y0 + 1.5
        while y < y1:
            for sx in (-1, 1):
                tubo(pz, [(x + sx * 0.24, y, z), (x + sx * 0.24, y, sosten)], 0.014, "galvanizado", None, 5)
            y += 3.0


def baranda(pz, h, y, z0, z1, paso=1.2):
    """Baranda alrededor de un cuadrado de medio lado h; deja libre la subida (cara +Z, al medio)."""
    def tramo(a, b):
        n = max(1, int(round(math.dist(a, b) / paso)))
        for k in range(n + 1):
            p = [a[i] + (b[i] - a[i]) * k / n for i in (0, 1)]
            tubo(pz, [(p[0], y, p[1]), (p[0], y + 1.05, p[1])], 0.022, "pintura_amarilla", None, 6)
        for q in (0.52, 1.05):
            tubo(pz, [(a[0], y + q, a[1]), (b[0], y + q, b[1])], 0.020, "pintura_amarilla", None, 6)
        T.choque("baranda", ((a[0] + b[0]) / 2, y + 0.55, (a[1] + b[1]) / 2), (abs(b[0] - a[0]) + 0.08, 1.1, abs(b[1] - a[1]) + 0.08))
    tramo((-h, z0), (h, z0))
    tramo((-h, z0), (-h, z1))
    tramo((h, z0), (h, z1))
    tramo((-h, z1), (-0.42, z1))
    tramo((0.42, z1), (h, z1))


def rejilla(pz, h, y, z0, z1):
    caja(pz, (0, y - 0.05, (z0 + z1) / 2), (h * 2, 0.08, z1 - z0), "galvanizado", None, 0.01, 1.2)
    for k in range(int(h * 2 / 0.4) + 1):
        caja(pz, (-h + 0.4 * k, y - 0.14, (z0 + z1) / 2), (0.05, 0.12, z1 - z0), "oxido", None, 0)


def baliza(x, y, z, r=0.16):
    pz = pieza("Baliza", (x, y, z))
    rev(pz, (x, y, z), "y", [(r, 0), (r, r * 1.2), (r * 0.7, r * 1.9), (0, r * 2.2)], "luz_roja", None, 14)
    disco(pieza("Obra"), (x, y - 0.03, z), "y", r * 1.3, 0.06, "metal", OSCURO, 14)


def torre():
    """Torre de radio, 18 m hasta la plataforma y 30 hasta la punta."""
    o = pieza("Obra")
    H, w0, w1 = 18.0, 2.1, 1.35
    ancho = lambda y: w0 + (w1 - w0) * y / H
    for sx in (-1, 1):
        for sz in (-1, 1):
            caja(o, (sx * w0, -1.1, sz * w0), (0.9, 3.0, 0.9), "hormigon", None, 0.05)
            T.choque("pata", (sx * w0 * 0.97, 1.4, sz * w0 * 0.97), (0.5, 3.4, 0.5))
            tubo(o, [(sx * w0, 0.3, sz * w0), (sx * w1, H, sz * w1)], [0.11, 0.08], "pintura_roja", None, 6)
    n = 8
    for k in range(n):
        y0, y1 = 0.4 + (H - 0.6) * k / n, 0.4 + (H - 0.6) * (k + 1) / n
        a, b = ancho(y0), ancho(y1)
        m = "pintura_blanca" if k % 2 else "pintura_roja"
        for g in range(4):
            with mover(ry=90 * g):
                tubo(o, [(-a, y0, a), (b, y1, b)], 0.038, m, None, 5)
                tubo(o, [(a, y0, a), (-b, y1, b)], 0.038, m, None, 5)
                tubo(o, [(-b, y1, b), (b, y1, b)], 0.042, m, None, 5)
    rejilla(o, 2.3, H, -2.3, 2.3)
    baranda(o, 2.25, H, -2.25, 2.25)
    escalera(o, 2.42, 0.0, H, 0.0, 1.9)
    # mástil con platos y dipolos
    tubo(o, [(0, H, 0), (0, H + 7, 0), (0, H + 12, 0)], [0.17, 0.11, 0.05], "pintura_blanca", None, 10)
    T.choque("mastil", (0, H + 1.5, 0), (0.42, 3.0, 0.42))
    for k in range(5):
        y = H + 4.2 + 1.35 * k
        with mover(0, y, 0, ry=37 * k):
            tubo(o, [(-1.5 + 0.2 * k, 0, 0), (1.5 - 0.2 * k, 0, 0)], 0.028, "metal", NIQUEL, 6)
            for sx in (-1, 1):
                tubo(o, [(sx * (1.5 - 0.2 * k), -0.45, 0), (sx * (1.5 - 0.2 * k), 0.45, 0)], 0.022, "metal", NIQUEL, 6)
    for g, y, r in ((40, H + 3.0, 0.85), (200, H + 3.6, 0.62)):
        with mover(0, y, 0, ry=g):
            rev(o, (0, 0, 0.3), "z", [(0, 0), (r * 0.5, 0.07), (r, 0.30), (r, 0.34), (r * 0.5, 0.11), (0, 0.04)], "pintura_blanca", None, 22)
            tubo(o, [(0, 0, 0.1), (0, 0, 0.85)], 0.03, "metal", OSCURO, 6)
    baliza(0, H + 12.05, 0, 0.2)


def tanque():
    """Tanque de agua del pueblo: pasarela a 14 m alrededor del tanque."""
    o = pieza("Obra")
    H, w = 14.0, 2.45
    for sx in (-1, 1):
        for sz in (-1, 1):
            caja(o, (sx * (w + 0.35), -1.1, sz * (w + 0.35)), (1.0, 3.0, 1.0), "hormigon", None, 0.05)
            tubo(o, [(sx * (w + 0.35), 0.3, sz * (w + 0.35)), (sx * (w - 0.35), H, sz * (w - 0.35))], 0.16, "oxido", None, 9)
            T.choque("pata", (sx * (w + 0.3), 1.4, sz * (w + 0.3)), (0.6, 3.4, 0.6))
    for y0, y1 in ((0.6, 5.0), (5.0, 9.4), (9.4, 13.6)):
        a, b = w + 0.35 - 0.7 * y0 / H, w + 0.35 - 0.7 * y1 / H
        for g in range(4):
            with mover(ry=90 * g):
                tubo(o, [(-a, y0, a), (b, y1, b)], 0.035, "oxido", None, 5)
                tubo(o, [(a, y0, a), (-b, y1, b)], 0.035, "oxido", None, 5)
                tubo(o, [(-b, y1, b), (b, y1, b)], 0.06, "oxido", None, 6)
    tubo(o, [(0, -1, 0), (0, H, 0)], 0.32, "galvanizado", None, 14)
    T.choque("cano", (0, 1.5, 0), (0.7, 3.4, 0.7))
    rejilla(o, 3.7, H, -3.7, 3.7)
    baranda(o, 3.65, H, -3.65, 3.65)
    escalera(o, 3.82, 0.0, H, 0.0, 2.6)
    rev(o, (0, H, 0), "y", [(0, 0.0), (2.2, 0.02), (2.3, 0.15), (2.3, 1.5), (2.3, 2.9), (2.3, 4.2), (2.42, 4.22), (2.42, 4.32), (1.6, 4.95), (0.5, 5.55), (0.22, 5.62), (0.22, 5.9), (0, 5.92)], "pintura_crema", None, 40)
    for y in (0.5, 2.1, 3.9):
        rev(o, (0, H + y, 0), "y", [(2.30, 0), (2.35, 0.02), (2.35, 0.12), (2.30, 0.14)], "oxido", None, 40)
    rev(o, (0, H, 0), "y", [(2.31, 1.15), (2.315, 1.17), (2.315, 1.63), (2.31, 1.65)], "pintura_roja", None, 40)
    for g in (0, 90, 180, 270):
        with mover(0, H + 3.0, 0, ry=g):
            estrella(o, 0, 0, 2.27, 0.75, "pintura_roja", None, 0.10)
    for g in (0, 45):
        with mover(0, H + 2, 0, ry=g):
            T.choque("tanque", (0, 0, 0), (3.6, 4.0, 3.6))
    baliza(0, H + 5.95, 0, 0.2)


def puno():
    """El Puño del Pueblo: monumento de hormigón. Se sube por la espalda a los nudillos (16 m)."""
    o = pieza("Obra")
    H = 16.0
    for k, (l, y0, y1) in enumerate(((8.4, -2.4, 0.5), (7.2, 0.5, 1.1), (6.0, 1.1, 1.8))):
        caja(o, (0, (y0 + y1) / 2, 0), (l, y1 - y0, l), "hormigon", None, 0.06, 2.0)
        if k == 2:
            T.choque("pedestal", (0, 0.9, 0), (5.6, 1.8, 5.6))
    # antebrazo: sección redondeada que se afina hacia la muñeca
    def seccion(a, f, y, n=28, p=2.6):
        out = []
        for i in range(n):
            g = 2 * math.pi * i / n
            c, s = math.cos(g), math.sin(g)
            out.append((a * math.copysign(abs(c) ** (2 / p), c), y, f * math.copysign(abs(s) ** (2 / p), s)))
        return out
    with mover(0, 0, 0):
        for k, (y0, y1, a0, a1) in enumerate(((1.8, 4.6, 2.35, 2.05), (4.6, 7.6, 2.05, 1.72), (7.6, 10.4, 1.72, 1.62))):
            rev(o, (0, 0, 0), "y", [(a0, y0), (a1, y1)], "hormigon", None, 28)
    rev(o, (0, 0, 0), "y", [(1.62, 10.2), (1.86, 10.3), (1.86, 10.75), (1.62, 10.85)], "hormigon", None, 28)
    # palma y dorso (el puño mira a -Z; la escalera sube por el dorso, +Z)
    caja(o, (0, 13.35, 0.55), (4.5, 5.2, 2.4), "hormigon", None, 0.42, 1.5)
    caja(o, (0, 11.4, 0.2), (3.7, 1.6, 2.6), "hormigon", None, 0.45, 1.5)
    for k in range(4):
        x = -1.68 + 1.12 * k
        alto = (0.0, 0.10, 0.06, -0.10)[k]
        caja(o, (x, 14.95 + alto * 0, -0.95), (1.08, 2.02, 1.5), "hormigon", None, 0.32, 1.0)      # falange de arriba
        caja(o, (x, 13.35 + alto, -1.35), (1.06, 1.7, 1.2), "hormigon", None, 0.34, 1.0)           # la que baja
        caja(o, (x, 12.25 + alto, -0.95), (1.02, 1.1, 1.3), "hormigon", None, 0.34, 1.0)           # la punta metida
    with mover(0.35, 12.75, -1.95, rz=16):
        caja(o, (0, 0, 0), (3.0, 1.0, 0.95), "hormigon", None, 0.36, 1.0)                              # pulgar cruzado
    with mover(2.1, 12.2, -1.15, ry=38, rz=24):
        caja(o, (0, 0, 0), (1.7, 1.25, 1.3), "hormigon", None, 0.4, 1.0)
    caja(o, (0, H - 0.03, 0.05), (4.0, 0.06, 3.2), "hormigon", None, 0.02, 1.0)
    # hierros a la vista donde se rompió
    for x, z, a in ((1.7, 1.2, 30), (1.5, 1.35, 60), (-1.9, -0.9, 190)):
        tubo(o, [(x, 15.6, z), (x + 0.1, 16.3, z + 0.1), (x + 0.4 * math.cos(math.radians(a)), 16.6, z + 0.3)], 0.02, "oxido", None, 5)
    with mover(0, 0, 0, ry=180):
        estrella(o, 0, 5.4, 1.80, 1.05, "pintura_roja", None, 0.28)
    escalera(o, 2.55, 0.0, H, 0.0, 1.5)
    # cadenas en el borde, con postes
    h, z0, z1 = 1.95, -1.55, 1.62
    baranda(o, h, H, z0, z1, 1.3)
    T.choque("brazo", (0, 6.5, 0), (3.4, 10.0, 3.4))
    baliza(-1.9, H + 1.12, -1.5, 0.15)


def trampolin():
    """Trampolín olímpico abandonado: 22 m arriba y una pista que cuelga sobre la ladera (se puede bajar corriendo y saltar)."""
    o = pieza("Obra")
    H = 22.0
    for sx in (-1, 1):
        caja(o, (sx * 1.9, H / 2 - 1.5, 0.6), (0.55, H + 2.6, 2.6), "hormigon", None, 0.05, 2.0)
        T.choque("muro", (sx * 1.9, H / 2 - 1.5, 0.6), (0.6, H + 2.5, 2.6))
    for k in range(6):
        y = 1.8 + 3.6 * k
        caja(o, (0, y, 0.6), (3.4, 0.4, 2.2), "hormigon", None, 0.03, 2.0)
    caja(o, (0, H - 0.18, 0.4), (5.2, 0.34, 5.0), "hormigon", None, 0.04, 1.5)
    baranda_z1 = 2.8
    # baranda en tres lados: del lado de la pista (-Z) queda abierto
    for a, b in (((-2.5, -2.0), (-2.5, 2.8)), ((2.5, -2.0), (2.5, 2.8)), ((-2.5, 2.8), (-0.42, 2.8)), ((0.42, 2.8), (2.5, 2.8))):
        n = 4
        for k in range(n + 1):
            x, z = a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n
            tubo(o, [(x, H, z), (x, H + 1.05, z)], 0.024, "pintura_roja", None, 6)
        for q in (0.52, 1.05):
            tubo(o, [(a[0], H + q, a[1]), (b[0], H + q, b[1])], 0.022, "pintura_roja", None, 6)
        T.choque("baranda", ((a[0] + b[0]) / 2, H + 0.55, (a[1] + b[1]) / 2), (abs(b[0] - a[0]) + 0.1, 1.1, abs(b[1] - a[1]) + 0.1))
    escalera(o, 2.98, 0.0, H, 0.0, 1.9)
    # techo del refugio de salida
    for sx in (-1, 1):
        for z in (0.2, 2.6):
            tubo(o, [(sx * 2.3, H, z), (sx * 2.3, H + 2.7, z)], 0.06, "metal", OSCURO, 8)
    with mover(0, H + 2.85, 1.4, rx=-6):
        T.chapa_ondulada(o, 5.2, 3.2)
    with mover(0, H + 3.15, 0.0, ry=180):
        caja(o, (0, 0.1, 0.0), (4.6, 0.7, 0.10), "pintura_roja", None, 0.02)
        for x in (-1.7, 0, 1.7):
            estrella(o, x, 0.1, 0.05, 0.26, "pintura_blanca", None, 0.03)
    # pista
    perfil = PISTA
    for (z0, y0), (z1, y1) in zip(perfil, perfil[1:]):
        L = math.hypot(z1 - z0, y1 - y0)
        ang = math.degrees(math.atan2(y1 - y0, -(z1 - z0)))
        with mover(0, (y0 + y1) / 2, (z0 + z1) / 2, rx=ang):
            caja(o, (0, -0.11, 0), (3.4, 0.20, L + 0.04), "madera", "c9b89a", 0.01, 1.2)
            for sx in (-1, 1):
                caja(o, (sx * 1.74, 0.10, 0), (0.10, 0.62, L + 0.05), "pintura_blanca", None, 0.01, 1.5)
                caja(o, (sx * 0.28, 0.005, 0), (0.12, 0.03, L), "metal", NIQUEL, 0)
                T.choque("borde", (sx * 1.78, 0.45, 0), (0.12, 1.3, L + 0.05))
            caja(o, (0, -0.32, 0), (0.35, 0.30, L), "oxido", None, 0.01)
    for z in (-9.0, -17.0, -25.0, -32.0):
        y = altura_pista(z)
        for sx in (-1, 1):
            tubo(o, [(sx * 1.2, y - 0.3, z), (sx * 2.1, -24.0, z)], 0.17, "oxido", None, 8)
        q = y - 3
        while q > -20:
            tubo(o, [(-1.5, q, z), (1.5, q - 2.4, z)], 0.05, "oxido", None, 5)
            tubo(o, [(1.5, q, z), (-1.5, q - 2.4, z)], 0.05, "oxido", None, 5)
            q -= 4
    baliza(0, H + 3.75, 0.0, 0.2)


PISTA = [(-2.1, 22.0), (-4.0, 21.2), (-7.0, 18.7), (-11.0, 15.0), (-15.0, 11.6), (-19.0, 8.7), (-23.0, 6.5), (-27.0, 5.0), (-31.0, 4.2), (-35.0, 4.0)]


def altura_pista(z):
    for (z0, y0), (z1, y1) in zip(PISTA, PISTA[1:]):
        if z1 <= z <= z0:
            return y0 + (y1 - y0) * (z - z0) / (z1 - z0)
    return PISTA[-1][1]


def capsula():
    """Cápsula de un cosmonauta que volvió tarde. Paracaídas tirado y surco en la tierra."""
    o = pieza("Obra")
    with mover(0, 1.0, 0, rz=14, rx=-16):
        n = 14
        R = 1.45
        rev(o, (0, 0, 0), "y", [(R * math.sin(math.pi * i / n) if 0 < i < n else 0, -R * math.cos(math.pi * i / n)) for i in range(5)], "quemado", None, 36)
        rev(o, (0, 0, 0), "y", [(R * math.sin(math.pi * i / n), -R * math.cos(math.pi * i / n)) for i in range(4, 9)], "oxido", None, 36)
        rev(o, (0, 0, 0), "y", [(R * math.sin(math.pi * i / n) if i < n else 0, -R * math.cos(math.pi * i / n)) for i in range(8, n + 1)], "galvanizado", None, 36)
        for y in (-0.35, 0.33):
            r = math.sqrt(R * R - y * y)
            rev(o, (0, y, 0), "y", [(r - 0.02, -0.05), (r + 0.04, -0.03), (r + 0.04, 0.03), (r - 0.02, 0.05)], "metal", OSCURO, 36)
        for k in range(18):
            a = 2 * math.pi * k / 18
            tornillo(o, (math.cos(a) * 1.44, 0.33, math.sin(a) * 1.44), (math.cos(a), 0, math.sin(a)), 0.025)
        for g in (60, 180, 300):
            with mover(0, 0, 0, ry=g, rx=-8):
                disco(o, (0, 0.0, 1.43), "z", 0.30, 0.16, "metal", OSCURO, 24)
                disco(o, (0, 0.0, 1.51), "z", 0.20, 0.03, "negro", None, 24)
        with mover(0, 0, 0, ry=0, rx=-4):                      # escotilla abierta y su tapa colgando
            disco(o, (0, 0.05, 1.40), "z", 0.48, 0.20, "metal", OSCURO, 28)
            disco(o, (0, 0.05, 1.505), "z", 0.40, 0.02, "negro", None, 28)
            with mover(0.52, 0.05, 1.52, ry=105):
                disco(o, (0.44, 0, 0), "z", 0.45, 0.10, "galvanizado", None, 28)
                tornillo(o, (0.44, 0, 0.06), "z", 0.06)
        with mover(0, 0, 0, ry=120):
            estrella(o, 0, 0.62, 1.22, 0.24, "pintura_roja", None, 0.16)
    # tierra levantada
    for k in range(26):
        a = 2 * math.pi * k / 26 + T.rng.uniform(-0.1, 0.1)
        if math.cos(a - math.pi / 2) > 0.80:
            continue
        r = 2.1 + T.rng.uniform(-0.2, 0.3)
        with mover(math.cos(a) * r, 0.0, math.sin(a) * r, ry=T.rng.uniform(0, 360), rz=T.rng.uniform(-14, 14)):
            caja(o, (0, 0.05, 0), (T.rng.uniform(0.6, 1.2), T.rng.uniform(0.35, 0.75), T.rng.uniform(0.5, 0.9)), "tierra", None, 0.18)
    # paracaídas desinflado, a gajos
    m = pieza("Tela")
    gajos = 24
    for k in range(gajos):
        a0, a1 = 2 * math.pi * k / gajos, 2 * math.pi * (k + 1) / gajos
        mat = "tela_naranja" if k % 2 else "tela_blanca"
        with mover(-0.8, 0.0, -6.4, ry=0):
            per = [(3.5 + 0.35 * math.sin(k * 1.7), 0.02), (3.0, 0.22 + 0.10 * math.sin(k * 2.3)), (2.1, 0.52 + 0.16 * math.sin(k * 1.3)), (1.1, 0.42 + 0.12 * math.cos(k)), (0.0, 0.62)]
            rev(m, (0, 0, 0), "y", per, mat, None, 1, math.degrees(a0), math.degrees(a1))
    for k in range(7):
        x = -3.4 + k * 0.85
        tubo(o, curva((0.0, 1.9, -0.9), (x * 0.4, 0.9, -2.4), (x * 0.8, 0.1, -3.2), (x, 0.12, -4.0), 8), 0.012, "tela_blanca", None, 4)
    T.choque("capsula", (0, 1.1, 0), (2.3, 2.4, 2.3))
    baliza(0, 2.42, -0.35, 0.13)


CLAVES = {"clima": clima, "tesla": tesla, "sputnik": sputnik, "exo": exo, "samovar": samovar, "acordeon": acordeon, "laika": laika,
    "cohete": cohete, "valija": valija, "copiadora": copiadora, "cofre": cofre,
    "torre": torre, "tanque": tanque, "puno": puno, "trampolin": trampolin, "capsula": capsula}
GRANDES = ("torre", "tanque", "puno", "trampolin", "capsula")


def arreglar(clave):
    """Texturas compartidas en assets/energia; las luces, encendidas."""
    ruta = os.path.join(T.SALIDA, clave + ".glb")
    d = open(ruta, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + n])
    for i in j.get("images", []):
        i["uri"] = "../energia/" + i["uri"]
    for m in j.get("materials", []):
        if m["name"] in LUCES:
            m["emissiveFactor"] = list(LUCES[m["name"]])
        if m["name"].startswith("tela"):
            m["doubleSided"] = True
    b = json.dumps(j, separators=(",", ":")).encode()
    b += b" " * (-len(b) % 4)
    resto = d[20 + n:]
    open(ruta, "wb").write(struct.pack("<4sII", b"glTF", 2, 20 + len(b) + len(resto)) + struct.pack("<I4s", len(b), b"JSON") + b + resto)


for clave in sys.argv[sys.argv.index("--") + 2:] or list(CLAVES):
    T.reiniciar(11)
    if clave in GRANDES:
        T.ECONOMIA[0] = True
    CLAVES[clave]()
    T.armar(clave, 1.2 if clave in GRANDES else 0.12, 0.5 if clave in GRANDES else 0.12, rayos=8 if clave in GRANDES else 14, suelo=clave != "trampolin")
    arreglar(clave)
    print("## ", clave, os.path.getsize(os.path.join(T.SALIDA, clave + ".glb")) // 1024, "KB", sum(len(p.f) for p in T.PIEZAS.values()), "caras")
