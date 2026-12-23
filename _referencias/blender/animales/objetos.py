# OBJETOS Y PIEZAS DE LOS ANIMALES: carne, cuero, hueso, alimento, collar, leche, huevo, tumba, fogón y la granja colectiva.
#   Blender -b --python _referencias/blender/animales/objetos.py -- <repo> [clave clave ...]
# Usa el taller de energía (cajas biseladas, tubos, texturas compartidas y sombra de rincones). Lo blando se
# esculpe por distancias (openvdb) y se pinta por vértice con el material "liso".
import json
import math
import os
import struct
import sys

import bpy
import numpy as np
import openvdb

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "energia"))
import taller_energia as T  # noqa: E402
from mathutils import Vector  # noqa: E402
from taller_energia import bola, caja, chapa_ondulada, codo, curva, disco, extruir, marca, mover, pieza, redondeo, rev, tubo  # noqa: E402

T.SALIDA = os.path.join(T.REPO, "assets", "animales", "objetos")
T.MAT["liso"] = (1.0, None, None, None)
T.MAT["mate"] = (1.0, None, None, None)
T.PLANOS["liso"] = ((1, 1, 1), 0.42)
T.PLANOS["mate"] = ((1, 1, 1), 0.95)
FUENTE = os.path.join(T.REPO, "assets", "fuentes", "RussoOne-Regular.ttf")
ROJO, CREMA, OCRE, VERDE, CELESTE, HORMIGON, OXIDO = "a8261c", "e6d9b8", "c98f2b", "5f7a63", "8fb0b5", "8d8a82", "7a4426"
VIEJA, VIEJA2 = "c9bca6", "a3937c"


# ------------------------------------------------------------------ escultura
def ruido(P, e, s=0.0):
    x, y, z = P[:, 0] * e + s, P[:, 1] * e + s * 1.7, P[:, 2] * e - s
    return (np.sin(x + 1.7 * np.sin(y * 1.3)) + np.sin(y * 1.1 + 1.3 * np.sin(z * 1.7)) + np.sin(z * 0.9 + 1.9 * np.sin(x * 0.7))) / 3


def une(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


def capsula(P, a, b, ra, rb):
    a, b = np.array(a, float), np.array(b, float)
    ab = b - a
    t = np.clip((P - a) @ ab / (ab @ ab), 0, 1)
    return np.linalg.norm(P - a - t[:, None] * ab, axis=1) - (ra + (rb - ra) * t)


def elipse(P, c, r):
    Q, r = P - np.array(c, float), np.array(r, float)
    k0, k1 = np.linalg.norm(Q / r, axis=1), np.linalg.norm(Q / (r * r), axis=1)
    return np.where(k0 < 1e-6, -r.min(), k0 * (k0 - 1) / np.maximum(k1, 1e-9))


def mix(a, b, t):
    a, b = np.array(a, float), np.array(b, float)
    return a + (b - a) * np.asarray(t)[..., None]


def hexa(h):
    return np.array(T.lin(h)[:3])


def esculpir(pz, f, mn, mx, vox, color, mat="liso", tri_max=1500):
    mn, mx = np.array(mn, float), np.array(mx, float)
    n = np.ceil((mx - mn) / vox).astype(int) + 1
    ej = [mn[i] + np.arange(n[i]) * vox for i in range(3)]
    G = np.stack(np.meshgrid(*ej, indexing="ij"), -1).reshape(-1, 3)
    d = f(G).reshape(n).astype(np.float32)
    g = openvdb.FloatGrid(float(vox * 3))
    g.copyFromArray(np.clip(d, -vox * 3, vox * 3))
    pts, tri, qua = g.convertToPolygons(isovalue=0.0, adaptivity=0.0)
    me = bpy.data.meshes.new("e")
    me.from_pydata((pts * vox + mn).tolist(), [], [list(map(int, q)) for q in qua] + [list(map(int, q)) for q in tri])
    ob = bpy.data.objects.new("e", me)
    bpy.context.scene.collection.objects.link(ob)
    md = ob.modifiers.new("d", "DECIMATE")
    md.ratio = min(1.0, tri_max / (len(qua) * 2 + len(tri)))
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(ob)
    pts = np.array([v.co[:] for v in me.vertices])
    caras = [list(p.vertices) for p in me.polygons]
    cc = np.array([pts[c].mean(0) for c in caras])
    col = color(cc)
    desde, base = len(pz.f), len(pz.v)
    for p in pts:
        pz.vert(p)
    for c, k in zip(caras, col):
        pz.cara([base + i for i in c], mat, [(0, 0)] * len(c), (float(k[0]), float(k[1]), float(k[2])))
    pz.orientar(desde)


def letras(pz, texto, c, alto, mat, tinte, ancho=None):
    """Texto pintado mirando a +Z, centrado en c. ancho: se aprieta para entrar."""
    cu = bpy.data.curves.new("t", "FONT")
    cu.body, cu.font = texto, bpy.data.fonts.load(FUENTE, check_existing=True)
    cu.size, cu.align_x, cu.align_y, cu.resolution_u = 1.0, "CENTER", "CENTER", 2
    ob = bpy.data.objects.new("t", cu)
    me = bpy.data.meshes.new_from_object(ob)
    xs, ys = [v.co.x for v in me.vertices], [v.co.y for v in me.vertices]
    e = alto / (max(ys) - min(ys))
    ex = min(e, ancho / (max(xs) - min(xs))) if ancho else e
    cx, cy = (max(xs) + min(xs)) / 2, (max(ys) + min(ys)) / 2
    base = [pz.vert((c[0] + (v.co.x - cx) * ex, c[1] + (v.co.y - cy) * e, c[2])) for v in me.vertices]
    for p in me.polygons:
        idx = [base[i] for i in p.vertices]
        if p.normal.z < 0:
            idx.reverse()
        pz.cara(idx, mat, [(pz.v[i].x, pz.v[i].y) for i in idx], T._t(tinte))


def estrella(r, r2=0.42, giro=90):
    return [(math.cos(math.radians(giro + k * 36)) * (r if k % 2 == 0 else r * r2), math.sin(math.radians(giro + k * 36)) * (r if k % 2 == 0 else r * r2)) for k in range(10)]


# ------------------------------------------------------------------ comida y cosas de llevar
def _bife(pz, cocida):
    def silueta(P):
        a = np.arctan2(P[:, 2], P[:, 0])
        r = 0.098 + 0.020 * np.cos(a - 0.4) + 0.012 * np.cos(2 * a + 0.8) - 0.014 * np.exp(-((a - 2.3) / 0.35) ** 2) + 0.005 * np.cos(5 * a)
        return np.hypot(P[:, 0], P[:, 2] * 1.18) - r

    def f(P):
        s = silueta(P)
        alto = 0.019 + 0.004 * ruido(P, 45) + 0.006 * np.exp(-(s / 0.014) ** 2)
        d = np.maximum(s, np.abs(P[:, 1] - 0.024) - alto)
        q = np.maximum(s + 0.012, 0) ** 2 + np.maximum(np.abs(P[:, 1] - 0.024) - alto + 0.012, 0) ** 2
        d = np.where((s > -0.012) & (np.abs(P[:, 1] - 0.024) > alto - 0.012), np.sqrt(q) - 0.012, d)
        hueso = capsula(P, (-0.052, 0.024, -0.012), (-0.050, 0.026, 0.016), 0.022, 0.020)
        return une(d, np.maximum(hueso, np.abs(P[:, 1] - 0.024) - 0.026), 0.006)

    def col(P):
        s = silueta(P)
        veta = np.clip((np.abs(ruido(P, 62, 2.0) + 0.5 * ruido(P, 130, 5.0)) < 0.10).astype(float), 0, 1)
        c = mix((0.36, 0.018, 0.016), (0.20, 0.008, 0.010), 0.5 + 0.5 * ruido(P, 70)) if not cocida else mix((0.16, 0.060, 0.026), (0.075, 0.026, 0.012), 0.5 + 0.5 * ruido(P, 60))
        c = mix(c, (0.62, 0.30, 0.25) if not cocida else (0.30, 0.15, 0.06), veta * 0.75)
        c = mix(c, (0.70, 0.52, 0.38) if not cocida else (0.42, 0.22, 0.08), np.clip((s + 0.013) / 0.004, 0, 1))
        dh = np.hypot(P[:, 0] + 0.051, P[:, 2] - 0.002)
        c = mix(c, (0.72, 0.64, 0.50) if not cocida else (0.50, 0.38, 0.22), np.clip((0.024 - dh) / 0.003, 0, 1))
        c = mix(c, (0.30, 0.05, 0.03) if not cocida else (0.10, 0.04, 0.02), np.clip((0.012 - dh) / 0.003, 0, 1))
        if cocida:
            c = mix(c, (0.012, 0.008, 0.006), (np.abs(((P[:, 0] + P[:, 2] * 0.35) / 0.034) % 1 - 0.5) < 0.13) * (P[:, 1] > 0.030) * 0.9)
        return c
    esculpir(pz, f, (-0.15, -0.01, -0.13), (0.15, 0.06, 0.13), 0.0042, col)


def carne_cruda():
    _bife(pieza("carne"), False)


def carne_asada():
    _bife(pieza("carne"), True)


def cuero():
    """Un cuero enrollado y atado: pelo por fuera, piel clara por dentro (se ve la espiral en las puntas)."""
    pz = pieza("cuero")

    def espiral(P):
        y, z = P[:, 1] - 0.085, P[:, 2]
        a = np.arctan2(y, z)
        r = np.hypot(y, z * 0.92)
        paso = 0.021
        return (r - paso * a / (2 * math.pi)) / paso, r, paso

    def largo(P):
        return 0.20 + 0.016 * np.sin(np.hypot(P[:, 1] - 0.085, P[:, 2]) * 160 + P[:, 0] * 3) + 0.010 * ruido(P, 40)

    def f(P):
        u, r, paso = espiral(P)
        capa = np.abs((u % 1) - 0.5) * paso - 0.0075
        fuera = r - 0.079 - 0.006 * ruido(P * np.array([1, 1, 1]), 28)
        d = np.maximum(np.maximum(np.where(np.abs(P[:, 0]) > 0.14, capa, -0.01), fuera), np.abs(P[:, 0]) - largo(P))
        cint = np.minimum(np.abs(np.abs(P[:, 0]) - 0.085), 1) / 0.011
        return d + 0.010 * np.exp(-cint ** 2)

    def col(P):
        u, r, _ = espiral(P)
        c = mix((0.17, 0.075, 0.032), (0.075, 0.032, 0.016), 0.5 + 0.5 * ruido(P * np.array([0.35, 1, 1]), 120))
        c = mix(c, (0.52, 0.44, 0.33), (ruido(P, 17, 3.0) > 0.28) * 0.85)
        return mix(c, (0.50, 0.33, 0.20), ((np.abs(P[:, 0]) > largo(P) - 0.010) | (r < 0.066)) * 0.9)
    esculpir(pz, f, (-0.24, -0.02, -0.12), (0.24, 0.20, 0.12), 0.0052, col, "mate")
    for x in (-0.085, 0.085):
        pts = [(x + 0.002 * math.sin(k * 3), 0.085 + 0.079 * math.sin(k / 18 * 2 * math.pi), 0.085 * math.cos(k / 18 * 2 * math.pi)) for k in range(19)]
        tubo(pz, pts, 0.006, "mate", (0.42, 0.33, 0.18), 6, False)
        tubo(pz, curva((x, 0.162, 0.01), (x + 0.02, 0.20, 0.03), (x + 0.03, 0.18, 0.06), (x + 0.022, 0.13, 0.085), 7), 0.0045, "mate", (0.42, 0.33, 0.18), 5)


def hueso():
    pz = pieza("hueso")

    def f(P):
        d = capsula(P, (-0.085, 0.025, 0), (0.085, 0.025, 0), 0.0145, 0.0145) + 0.0035 * np.cos(P[:, 0] * 26) - 0.001
        for (x, z, r) in ((-0.103, 0.017, 0.024), (-0.100, -0.018, 0.021), (0.104, 0.016, 0.021), (0.101, -0.018, 0.025)):
            d = une(d, elipse(P, (x, 0.025, z), (r, r * 0.86, r)), 0.014)
        return d + 0.0012 * ruido(P, 110)

    def col(P):
        c = mix((0.66, 0.57, 0.42), (0.42, 0.32, 0.20), np.clip(0.4 + 0.8 * ruido(P, 45), 0, 1))
        return mix(c, (0.22, 0.05, 0.03), np.clip((np.abs(P[:, 0]) - 0.105) / 0.02 + ruido(P, 90) * 0.6, 0, 0.7))
    esculpir(pz, f, (-0.145, -0.01, -0.06), (0.145, 0.06, 0.06), 0.0040, col)


def alimento_perros():
    """Bolsa de alimento, medio vacía y remendada."""
    pz = pieza("bolsa")

    def f(P):
        y = np.clip(P[:, 1] / 0.40, 0, 1)
        w = 0.128 + 0.014 * np.sin(y * 3.1) - 0.018 * np.clip(y - 0.8, 0, 1) * 5
        g = 0.070 * (1 - y ** 3 * 0.86) + 0.012 * np.sin(y * 3.1)
        g = g + 0.006 * ruido(P * np.array([1, 1, 0.2]), 26) * (0.3 + y)
        q = ((np.abs(P[:, 0]) / w) ** 4 + (np.abs(P[:, 2] - 0.02 * y * y) / np.maximum(g, 0.006)) ** 3) ** (1 / 3.4) - 1
        return np.maximum(q * np.minimum(w, g) * 0.8, np.maximum(P[:, 1] - 0.40 - 0.006 * np.sin(P[:, 0] * 50), 0.0 - P[:, 1]))

    def col(P):
        y = P[:, 1]
        c = np.tile(hexa("b8a276"), (len(P), 1))
        banda = (y > 0.075) & (y < 0.285)
        c = mix(c, hexa(ROJO), banda * 1.0)
        c = mix(c, hexa(CREMA), ((np.abs(y - 0.075) < 0.006) | (np.abs(y - 0.285) < 0.006)) * 1.0)
        c = mix(c, hexa("8a7148"), (y > 0.375) * 0.8)
        return c * (0.88 + 0.16 * ruido(P, 50))[:, None]
    esculpir(pz, f, (-0.17, -0.02, -0.12), (0.17, 0.44, 0.14), 0.0062, col, "mate")
    k = pieza("letras")
    # la cara de delante es curva: el dibujo se posa sobre la bolsa un poco adelantado
    letras(k, "DOG FOOD", (0, 0.318, 0.083), 0.034, "mate", (0.12, 0.05, 0.03), 0.19)
    letras(k, "ALSO FOR CITIZENS", (0, 0.100, 0.086), 0.017, "mate", CREMA, 0.19)
    # cabeza de perro dentro de una estrella
    with mover(0, 0.195, 0.0855):
        idx = [k.vert((x, y, 0)) for x, y in estrella(0.082)]
        c0 = k.vert((0, 0, 0))
        for i in range(10):
            k.cara([c0, idx[i], idx[(i + 1) % 10]], "mate", [(0, 0)] * 3, T.lin(OCRE))
        cab = [(-0.030, 0.026), (-0.040, 0.004), (-0.030, -0.006), (-0.022, 0.000), (-0.016, -0.028), (0, -0.036), (0.016, -0.028), (0.022, 0.0), (0.030, -0.006), (0.040, 0.004), (0.030, 0.026), (0.012, 0.030), (-0.012, 0.030)]
        idx = [k.vert((x, y, 0.0015)) for x, y in reversed(cab)]
        c0 = k.vert((0, 0, 0.0015))
        for i in range(len(idx)):
            k.cara([c0, idx[(i + 1) % len(idx)], idx[i]], "mate", [(0, 0)] * 3, (0.10, 0.045, 0.03))


def collar():
    """Collar de cuero con chapa de estrella. Eje del cuello = Y."""
    pz = pieza("collar")
    rev(pz, (0, 0.016, 0), "y", [(0.066, -0.014), (0.071, -0.016), (0.0735, -0.012), (0.0735, 0.012), (0.071, 0.016), (0.066, 0.014), (0.066, -0.014)], "liso", ROJO, 36)
    for k in range(12):
        a = math.radians(k * 30 + 15)
        bola(pz, (math.sin(a) * 0.0738, 0.016, math.cos(a) * 0.0738), 0.0042, "metal", "d8c9a0", 7, 5)
    with mover(-0.028, 0.016, 0.068, ry=-22):
        for (x, y, w, h) in ((0, 0.019, 0.030, 0.005), (0, -0.019, 0.030, 0.005), (-0.0135, 0, 0.005, 0.040), (0.0135, 0, 0.005, 0.040)):
            caja(pz, (x, y, 0.008), (w, h, 0.005), "metal", "d8c9a0", 0.0015)
    tubo(pz, [(0.010 * math.cos(k / 10 * 2 * math.pi), -0.004 + 0.010 * math.sin(k / 10 * 2 * math.pi), 0.078) for k in range(11)], 0.0018, "metal", None, 6, False)
    with mover(0, -0.034, 0.079):
        extruir(pz, estrella(0.026), -0.002, 0.002, "metal", "e0b040", 0.0008)


def leche():
    pz = pieza("botella")
    rev(pz, (0, 0, 0), "y", [(0, 0.002), (0.034, 0.0), (0.040, 0.006), (0.0405, 0.125), (0.038, 0.145), (0.024, 0.178), (0.0185, 0.196), (0.0185, 0.222), (0.0215, 0.226), (0.0215, 0.236), (0, 0.236)], "liso", (0.80, 0.78, 0.70), 24)
    rev(pz, (0, 0, 0), "y", [(0.0235, 0.226), (0.0238, 0.240), (0.019, 0.244), (0, 0.243)], "metal", "9ec0c8", 20)
    rev(pz, (0, 0, 0), "y", [(0.0412, 0.045), (0.0414, 0.046), (0.0414, 0.108), (0.0412, 0.109)], "mate", CELESTE, 24)
    letras(pz, "MILK", (0, 0.084, 0.0440), 0.018, "mate", ROJO, 0.044)
    letras(pz, "OF THE PEOPLE", (0, 0.062, 0.0440), 0.0075, "mate", "2a2928", 0.046)


def huevo():
    pz = pieza("huevo")

    def f(P):
        y = P[:, 1] - 0.021
        return elipse(np.stack([P[:, 0], y, P[:, 2]], 1), (0, 0, 0), (0.021, 0.021, 0.028)) + 0.0022 * (P[:, 2] / 0.028)

    def col(P):
        c = np.tile(np.array((0.62, 0.36, 0.20)), (len(P), 1))
        return mix(c, (0.26, 0.12, 0.06), (ruido(P, 420) > 0.55) * 0.7)
    esculpir(pz, f, (-0.03, -0.006, -0.04), (0.03, 0.05, 0.04), 0.0022, col, "liso", 500)


def cuenco():
    pz = pieza("cuenco")
    rev(pz, (0, 0, 0), "y", [(0, 0.012), (0.070, 0.012), (0.088, 0.055), (0.094, 0.058), (0.098, 0.052), (0.108, 0.002), (0.100, 0.0), (0, 0.004)], "liso", CREMA, 28)
    rev(pz, (0, 0, 0), "y", [(0.0905, 0.0555), (0.094, 0.0600), (0.0995, 0.054), (0.0985, 0.050)], "liso", "22384a", 28)

    def f(P):
        return np.maximum(P[:, 1] - 0.036 - 0.008 * np.maximum(ruido(P, 190), ruido(P, 170, 3.0)) - 0.10 * (0.08 - np.hypot(P[:, 0], P[:, 2])), np.maximum(np.hypot(P[:, 0], P[:, 2]) - 0.079, 0.020 - P[:, 1]))
    esculpir(pz, f, (-0.09, 0.01, -0.09), (0.09, 0.07, 0.09), 0.0052, lambda P: mix((0.20, 0.09, 0.04), (0.10, 0.04, 0.02), 0.5 + 0.5 * ruido(P, 150)), "mate")


# ------------------------------------------------------------------ tumba y fogón
def _tumulo(pz):
    def f(P):
        e = elipse(P, (0, -0.06, 0.35), (0.36, 0.26, 0.62))
        return e + 0.020 * ruido(P, 19) + 0.010 * ruido(P, 55, 2.0)
    esculpir(pz, lambda P: np.maximum(f(P), -0.06 - P[:, 1]), (-0.45, -0.08, -0.36), (0.45, 0.28, 1.05), 0.021,
             lambda P: mix((0.105, 0.062, 0.036), (0.050, 0.028, 0.017), 0.5 + 0.5 * ruido(P, 30)), "mate")
    for (x, z, r) in ((-0.33, 0.05, 0.055), (0.34, 0.20, 0.05), (-0.36, 0.45, 0.06), (0.35, 0.62, 0.055), (-0.25, 0.86, 0.05), (0.08, 0.98, 0.06), (0.30, 0.88, 0.04), (0.35, -0.08, 0.045)):
        bola(pz, (x, 0.02, z), r, "hormigon", HORMIGON, 9, 6, 0.7)


def tumba_estrella():
    pz = pieza("tumba")
    _tumulo(pz)
    with mover(0, 0, -0.24, rz=2.5, rx=-3):
        extruir_pie = [(-0.12, 0), (0.12, 0), (0.045, 0.80), (-0.045, 0.80)]
        extruir(pz, extruir_pie, -0.045, 0.045, "pintura_roja", None, 0.010)
        caja(pz, (0, 0.40, 0.052), (0.42, 0.15, 0.022), "madera", VIEJA, 0.005, veta="x") if False else caja(pz, (0, 0.40, 0.056), (0.42, 0.15, 0.022), "madera", VIEJA, 0.005)
        for x in (-0.18, 0.18):
            bola(pz, (x, 0.40, 0.068), 0.008, "metal", None, 7, 5)
        with mover(0, 0.92, 0):
            extruir(pz, estrella(0.145, 0.42), -0.014, 0.014, "pintura_roja", None, 0.006)
        marca("nombre", (0, 0.40, 0.0705))


def tumba_cruz():
    pz = pieza("tumba")
    _tumulo(pz)
    with mover(0, 0, -0.24, rz=-3, rx=-3):
        caja(pz, (0, 0.46, 0), (0.085, 1.00, 0.045), "madera", VIEJA2, 0.008)
        with mover(0, 0.70, 0.036, rz=2):
            caja(pz, (0, 0, 0), (0.52, 0.13, 0.026), "madera", VIEJA, 0.006)
        tubo(pz, curva((-0.05, 0.63, 0.03), (0.06, 0.70, 0.09), (0.03, 0.78, 0.06), (0.05, 0.77, -0.03), 8), 0.007, "mate", (0.38, 0.30, 0.18), 6)
        tubo(pz, curva((0.05, 0.63, 0.03), (-0.06, 0.70, 0.09), (-0.03, 0.78, 0.06), (-0.05, 0.77, -0.03), 8), 0.007, "mate", (0.38, 0.30, 0.18), 6)
        marca("nombre", (0, 0.70, 0.0515))


def fogon():
    """Fogón de campo: ruedo de piedras, leña a medio quemar, parrilla sobre dos ladrillos y una pava."""
    pz = pieza("fogon")
    r = T.rng
    for k in range(13):
        a = k / 13 * 2 * math.pi
        with mover(math.sin(a) * 0.44, 0.045, math.cos(a) * 0.44, ry=math.degrees(a) + r.uniform(-20, 20), rx=r.uniform(-12, 12)):
            bola(pz, (0, 0, 0), r.uniform(0.085, 0.115), "hormigon", ("8d8a82", "6f6a62", "4c4844")[k % 3], 9, 6, 0.72)
    esculpir(pz, lambda P: np.maximum(np.hypot(P[:, 0], P[:, 2]) - 0.40, P[:, 1] - 0.025 - 0.018 * ruido(P, 30) - 0.05 * (0.4 - np.hypot(P[:, 0], P[:, 2]))),
             (-0.46, -0.03, -0.46), (0.46, 0.10, 0.46), 0.024, lambda P: mix((0.035, 0.032, 0.030), (0.24, 0.23, 0.21), np.clip(0.4 + ruido(P, 40), 0, 1)), "mate")
    for (a, x) in ((10, -0.05), (75, 0.05), (130, 0.0), (165, 0.1)):
        with mover(0, 0.085 + abs(x) * 0.4, 0, ry=a, rz=7):
            tubo(pz, [(-0.36, 0.02, 0), (-0.12, 0, 0.012), (0.10, 0, -0.01), (0.34, 0.015, 0)], [0.036, 0.042, 0.034, 0.018], "madera", "5a4a3a", 9)
    for x in (-0.24, 0.24):
        caja(pz, (x, 0.12, -0.05), (0.10, 0.20, 0.24), "oxido", "b86a4c", 0.010)
    with mover(0, 0.235, -0.05):
        for z in (-0.17, 0.17):
            tubo(pz, [(-0.33, 0, z), (0.33, 0, z)], 0.009, "oxido", None, 7)
        for k in range(12):
            tubo(pz, [(-0.29 + k * 0.0527, 0.008, -0.19), (-0.29 + k * 0.0527, 0.008, 0.19)], 0.0045, "metal", "4a4642", 5)
    marca("fuego", (0, 0.08, 0))
    marca("parrilla", (-0.08, 0.250, -0.05))
    with mover(0.19, 0.246, -0.10, ry=35):
        rev(pz, (0, 0, 0), "y", [(0, 0.0), (0.062, 0.0), (0.072, 0.015), (0.070, 0.06), (0.045, 0.092), (0.020, 0.100), (0.020, 0.104), (0.008, 0.110), (0.010, 0.122), (0, 0.126)], "liso", (0.035, 0.05, 0.06), 20)
        tubo(pz, [(0.055, 0.035, 0), (0.095, 0.060, 0), (0.115, 0.092, 0)], [0.016, 0.011, 0.008], "liso", (0.035, 0.05, 0.06), 8)
        tubo(pz, curva((-0.052, 0.08, 0), (-0.05, 0.20, 0), (0.05, 0.20, 0), (0.052, 0.08, 0), 10), 0.0045, "metal", None, 6)


# ------------------------------------------------------------------ la granja colectiva
def _poste(pz, x, z, alto, g=0.11, giro=0.0, t=VIEJA2):
    with mover(x, 0, z, ry=giro + T.rng.uniform(-6, 6), rx=T.rng.uniform(-1.6, 1.6), rz=T.rng.uniform(-1.6, 1.6)):
        caja(pz, (0, alto / 2 - 0.06, 0), (g, alto + 0.12, g), "madera", t, 0.012)


def cerca():
    """Tramo de 3 m a lo largo de X (poste en -1,5): tres palos rajados."""
    pz = pieza("cerca")
    _poste(pz, -1.5, 0, 1.30, 0.13)
    for k, y in enumerate((0.36, 0.72, 1.08)):
        with mover(0, y, 0.072, rz=(1.2, -1.6, 0.7)[k], rx=T.rng.uniform(-3, 3)):
            caja(pz, (0, 0, 0), (3.16, 0.125, 0.038), "madera", (VIEJA, VIEJA2, "b5a58c")[k], 0.008)
    choque("cerca", (0, 0.65, 0.05), (3.0, 1.3, 0.16))


def porton():
    """Portón de 3 m: bisagra en x=0, hoja hacia +X."""
    pz = pieza("hoja")
    for y in (0.28, 0.66, 1.06):
        caja(pz, (1.45, y, 0), (2.86, 0.11, 0.04), "madera", VIEJA, 0.007)
    for x in (0.10, 2.80):
        caja(pz, (x, 0.67, 0.035), (0.11, 1.02, 0.035), "madera", VIEJA2, 0.007)
    with mover(1.45, 0.67, -0.035, rz=16.5):
        caja(pz, (0, 0, 0), (2.72, 0.10, 0.032), "madera", VIEJA2, 0.007)
    for y in (0.28, 1.06):
        caja(pz, (0.16, y, 0.060), (0.34, 0.045, 0.010), "oxido", None, 0.002)
    with mover(1.45, 0.86, 0.030):
        caja(pz, (0, 0, 0), (0.80, 0.26, 0.018), "pintura_roja", None, 0.004)
        letras(pz, "CLOSE IT, COMRADE", (0, 0, 0.0105), 0.085, "mate", CREMA, 0.70)


def _tablas(pz, x0, x1, y0, y1, t=0.022, ancho=0.17, falta=0.05, techo=None):
    """Pared de tablas verticales en el plano z=0. techo(x) = altura arriba."""
    x = x0
    while x < x1 - 0.02:
        w = min(ancho * T.rng.uniform(0.85, 1.15), x1 - x)
        if T.rng.random() > falta:
            h = (techo(x + w / 2) if techo else y1) - y0
            caja(pz, (x + w / 2, y0 + h / 2, T.rng.uniform(-0.006, 0.006)), (w - 0.012, h * T.rng.uniform(0.985, 1.0), t), "madera", T.rng.choice((VIEJA, VIEJA2, "b5a58c", "8f8069")), 0.004)
        x += w


def paja(pz, c, r, semilla=0.0):
    """Montón de paja."""
    c, r = np.array(c, float), np.array(r, float)
    esculpir(pz, lambda P: np.maximum(elipse(P, c, r) + 0.045 * ruido(P, 16, semilla) + 0.018 * ruido(P * np.array([1, .4, 1]), 70, semilla), c[1] - 0.02 - P[:, 1]), c - r * 1.25, c + r * 1.25, max(r) / 17,
             lambda P: mix((0.44, 0.30, 0.10), (0.20, 0.125, 0.042), np.clip(0.5 + 0.9 * ruido(P * np.array([1, .3, 1]), 95), 0, 1)), "mate", 420)
    for k in range(16):
        a, u = T.rng.uniform(0, 6.28), T.rng.uniform(0.3, 0.98)
        p = Vector((c[0] + math.cos(a) * r[0] * u, c[1] + r[1] * math.sqrt(max(0, 1 - u * u)), c[2] + math.sin(a) * r[2] * u))
        q = p + Vector((T.rng.uniform(-.13, .13), T.rng.uniform(.01, .07), T.rng.uniform(-.13, .13)))
        tubo(pz, [p, q], 0.004, "mate", (0.50, 0.36, 0.13), 3, False)


def establo():
    """Tinglado abierto por delante (+Z): 7,5 x 4,6 m, techo de chapa a un agua, pesebre con paja."""
    pz = pieza("establo")
    W, D = 7.5, 4.6
    alto = lambda z: 2.55 + (z + D / 2) / D * 0.65
    for x in (-W / 2, -W / 6, W / 6, W / 2):
        _poste(pz, x, D / 2 - 0.12, alto(D / 2) - 0.02, 0.17)
        _poste(pz, x, -D / 2 + 0.12, alto(-D / 2) - 0.02, 0.17)
    with mover(0, 0, -D / 2):
        _tablas(pz, -W / 2, W / 2, 0.05, alto(-D / 2) - 0.05, falta=0.07)
    for s in (-1, 1):
        with mover(s * W / 2, 0, 0, ry=90):
            _tablas(pz, -D / 2, D / 2, 0.05, 0, falta=0.06, techo=lambda x: alto(-x) - 0.06)
    for z in (-D / 2 + 0.12, D / 2 - 0.12):
        caja(pz, (0, alto(z) - 0.02, z), (W + 0.5, 0.17, 0.12), "madera", VIEJA2, 0.01)
    for x in np.linspace(-W / 2, W / 2, 7):
        with mover(float(x), alto(0) + 0.10, 0, rx=-math.degrees(math.atan2(0.65, D))):
            caja(pz, (0, 0, 0), (0.08, 0.12, D + 0.9), "madera", "8f8069", 0.008)
    for k in range(4):
        with mover(-W / 2 - 0.2 + (k + 0.5) * (W + 0.4) / 4, alto(0) + 0.185 + 0.015 * (k % 2), 0.05, rx=-math.degrees(math.atan2(0.65, D)) + 0):
            chapa_ondulada(pz, (W + 0.4) / 4 + 0.1, D + 1.1, "galvanizado" if k != 2 else "oxido", None, 0.15, 0.022)
    # separaciones bajas y pesebre
    for x in (-W / 6, W / 6):
        for y in (0.45, 0.90, 1.30):
            caja(pz, (x, y, -0.35), (0.045, 0.14, D - 1.0), "madera", VIEJA, 0.008)
        choque("separa", (x, 0.7, -0.35), (0.14, 1.4, D - 1.0))
    with mover(0, 0, -D / 2 + 0.52):
        caja(pz, (0, 0.42, 0.33), (W - 0.4, 0.42, 0.05), "madera", VIEJA2, 0.01)
        caja(pz, (0, 0.24, 0), (W - 0.4, 0.05, 0.70), "madera", VIEJA2, 0.01)
    for x in (-2.5, 0, 2.5):
        paja(pz, (x, 0.36, -D / 2 + 0.50), (0.95, 0.30, 0.30), x)
    paja(pz, (-2.3, -0.02, 0.9), (1.0, 0.13, 0.9), 4.0)
    paja(pz, (2.6, -0.02, 0.6), (0.9, 0.11, 1.0), 6.0)
    choque("fondo", (0, 1.3, -D / 2), (W, 2.6, 0.12))
    choque("pesebre", (0, 0.35, -D / 2 + 0.52), (W - 0.4, 0.7, 0.75))
    for s in (-1, 1):
        choque("lado", (s * W / 2, 1.4, 0), (0.12, 2.8, D))
    for x in (-W / 6, W / 6):
        choque("poste", (x, 1.5, D / 2 - 0.12), (0.18, 3.0, 0.18))


def gallinero():
    """Casita sobre patas con rampa, ventana de alambre y ponederos. Mira a +Z."""
    pz = pieza("gallinero")
    W, D, y0 = 2.6, 1.8, 0.62
    for x in (-W / 2 + .06, W / 2 - .06):
        for z in (-D / 2 + .06, D / 2 - .06):
            _poste(pz, x, z, 2.0, 0.10)
    caja(pz, (0, y0, 0), (W, 0.05, D), "madera", VIEJA2, 0.006)
    techo = lambda z: 1.72 + (0.55 - abs(z) * 0.55 / (D / 2))
    with mover(0, 0, -D / 2):
        _tablas(pz, -W / 2, W / 2, y0, 1.72, falta=0.0)
    for s in (-1, 1):
        with mover(s * W / 2, 0, 0, ry=90):
            _tablas(pz, -D / 2, D / 2, y0, 0, falta=0.0, techo=lambda x: techo(x) - 0.04)
    with mover(0, 0, D / 2):
        _tablas(pz, -W / 2, -0.95, y0, 1.72, falta=0.0)
        _tablas(pz, -0.35, 0.10, y0, 1.72, falta=0.0)
        _tablas(pz, -0.95, -0.35, 1.32, 1.72, falta=0.0)
        _tablas(pz, 0.10, W / 2, y0, 0.98, falta=0.0)
        _tablas(pz, 0.10, W / 2, 1.52, 1.72, falta=0.0)
        for k in range(16):
            x = 0.13 + k * 0.077
            tubo(pz, [(x, 0.96, 0), (x + 0.27 if k < 12 else W / 2 - .02, 1.54 if k < 12 else 0.96 + (W / 2 - .02 - x) / 0.27 * 0.58, 0)], 0.003, "metal", None, 4, False)
            tubo(pz, [(x, 1.54, 0), (x + 0.27 if k < 12 else W / 2 - .02, 0.96 if k < 12 else 1.54 - (W / 2 - .02 - x) / 0.27 * 0.58, 0)], 0.003, "metal", None, 4, False)
    caja(pz, (0, 1.15, -0.25), (W - 0.2, 1.0, 0.02), "goma", None, 0)
    for s in (-1, 1):
        with mover(0, 1.98, s * 0.52, rx=s * 31):
            chapa_ondulada(pz, W + 0.5, D / 2 + 0.36, "oxido" if s < 0 else "galvanizado", None, 0.15, 0.02)
    caja(pz, (0, 2.27, 0), (W + 0.5, 0.05, 0.16), "oxido", None, 0.01)
    # rampa con travesaños
    with mover(-0.65, y0 + 0.02, D / 2, rx=30):
        caja(pz, (0, 0, 0.62), (0.42, 0.028, 1.26), "madera", VIEJA, 0.005)
        for k in range(7):
            caja(pz, (0, 0.022, 0.16 + k * 0.165), (0.42, 0.024, 0.030), "madera", VIEJA2, 0.004)
    # ponederos a un costado, con paja
    for k in range(3):
        with mover(W / 2 + 0.24, y0 + 0.02, -0.55 + k * 0.55):
            caja(pz, (0, 0.0, 0), (0.46, 0.03, 0.54), "madera", VIEJA2, 0.004)
            caja(pz, (0.22, 0.13, 0), (0.03, 0.24, 0.54), "madera", VIEJA, 0.004)
            for s in (-1, 1):
                caja(pz, (0, 0.17, s * 0.265), (0.46, 0.32, 0.022), "madera", VIEJA2, 0.004)
            paja(pz, (0, 0.03, 0), (0.19, 0.075, 0.22), k)
        marca("nido%d" % k, (W / 2 + 0.24, y0 + 0.125, -0.55 + k * 0.55))
    with mover(0.70, 1.62, D / 2 + 0.016):
        caja(pz, (0, 0, 0.004), (1.10, 0.17, 0.016), "pintura_crema", None, 0.003)
        letras(pz, "EGG BRIGADE", (0, 0, 0.0135), 0.095, "mate", ROJO, 0.95)
    choque("casa", (0, 1.3, 0), (W, 1.6, D))
    for x in (-W / 2 + .06, W / 2 - .06):
        choque("patas", (x, 0.35, 0), (0.14, 0.7, D))


def banera():
    """Bañadera vieja que hace de bebedero."""
    pz = pieza("banera")

    def f(P):
        Q = P * np.array([1, 1, 1])
        y = np.clip(Q[:, 1], 0.10, 0.60)
        e = 0.80 + 0.20 * (y - 0.10) / 0.5
        fuera = ((np.abs(Q[:, 0]) / (0.80 * e)) ** 3 + (np.abs(Q[:, 2]) / (0.37 * e)) ** 3) ** (1 / 3)
        d = (fuera - 1) * 0.37 * e
        dentro = d + 0.045
        copa = np.maximum(d, np.maximum(0.13 - Q[:, 1], Q[:, 1] - 0.60))
        hueco = np.maximum(dentro, 0.18 - Q[:, 1])
        borde = np.hypot(np.maximum(np.abs(d + 0.005) - 0.018, 0), Q[:, 1] - 0.60) - 0.020
        return np.minimum(np.maximum(copa, -hueco), borde)
    esculpir(pz, f, (-0.95, 0.05, -0.50), (0.95, 0.68, 0.50), 0.023,
             lambda P: mix(mix((0.62, 0.60, 0.53), (0.30, 0.13, 0.05), np.clip(ruido(P * np.array([1, .3, 1]), 14) * 1.6 - 0.55, 0, 0.85)), (0.13, 0.15, 0.07), np.clip((0.42 - P[:, 1]) * 2.0, 0, 0.5)), "liso")
    for x in (-0.55, 0.55):
        for z in (-0.22, 0.22):
            tubo(pz, [(x * 0.92, 0.16, z), (x, 0.09, z * 1.25), (x * 1.02, 0.0, z * 1.35)], [0.045, 0.032, 0.040], "oxido", None, 8)
    disco(pz, (0, 0.485, 0), "y", 0.001, 0.001, "metal", None, 6)
    choque("banera", (0, 0.32, 0), (1.62, 0.64, 0.76))
    marca("agua", (0, 0.50, 0))


def comedero():
    """Pesebre en V con pasto seco."""
    pz = pieza("comedero")
    for x in (-0.85, 0.85):
        for s in (-1, 1):
            with mover(x, 0.52, 0, rx=s * 24):
                caja(pz, (0, 0.03, 0), (0.08, 1.12, 0.07), "madera", VIEJA2, 0.008)
    for s in (-1, 1):
        for k in range(3):
            y = 0.60 + k * 0.16
            with mover(0, y, s * (0.075 + k * 0.071), rx=s * 24):
                caja(pz, (0, 0, 0), (1.95, 0.135, 0.028), "madera", T.rng.choice((VIEJA, VIEJA2)), 0.005)
    paja(pz, (0, 0.78, 0), (0.88, 0.30, 0.22), 1.0)
    choque("comedero", (0, 0.5, 0), (1.95, 1.0, 0.6))


def fardo():
    pz = pieza("fardo")

    def f(P):
        q = np.maximum(np.abs(P - np.array([0, 0.23, 0])) - np.array([0.44, 0.17, 0.20]), 0)
        d = np.linalg.norm(q, axis=1) - 0.055 + 0.010 * ruido(P * np.array([.4, 1, 1]), 60) + 0.012 * ruido(P, 14)
        return d + 0.030 * np.exp(-((np.abs(P[:, 0]) - 0.22) / 0.018) ** 2)
    esculpir(pz, f, (-0.55, -0.04, -0.32), (0.55, 0.52, 0.32), 0.019,
             lambda P: mix((0.46, 0.32, 0.11), (0.19, 0.12, 0.04), np.clip(0.5 + 0.8 * ruido(P * np.array([2.0, .8, .8]), 70), 0, 1)), "mate")
    choque("fardo", (0, 0.23, 0), (0.98, 0.45, 0.50))


def cartel_koljos():
    pz = pieza("cartel")
    for x in (-1.75, 1.75):
        _poste(pz, x, 0, 3.1, 0.17)
    with mover(0, 2.35, 0.10, rz=-1.6):
        for k in range(5):
            caja(pz, (0, -0.52 + k * 0.26, 0), (3.9, 0.25, 0.035), "madera", VIEJA2, 0.006)
        caja(pz, (0, 0.0, 0.022), (3.70, 1.16, 0.012), "pintura_roja", None, 0.003)
        letras(pz, "KOLKHOZ", (0.42, 0.33, 0.0300), 0.27, "mate", CREMA, 2.5)
        letras(pz, "BRIGHT UDDER", (0.42, -0.04, 0.0300), 0.25, "mate", "e0b040", 2.6)
        letras(pz, "EVERY COW IS A SHOCK WORKER", (0.42, -0.40, 0.0300), 0.115, "mate", CREMA, 2.6)
        with mover(-1.35, 0.02, 0.028):
            extruir(pz, estrella(0.42), 0, 0.03, "pintura_amarilla", None, 0.008)
    for x in (-1.75, 1.75):
        choque("poste", (x, 1.5, 0), (0.22, 3.0, 0.22))


def jaula():
    """Jaula abierta sobre un pie: aquí espera el loro. Marca 'loro' en el palo."""
    pz = pieza("jaula")
    rev(pz, (0, 0, 0), "y", [(0, 0.03), (0.16, 0.025), (0.20, 0.0), (0, 0.0)], "oxido", None, 18)
    tubo(pz, [(0, 0.02, 0), (0, 0.98, 0)], 0.016, "metal", None, 8)
    rev(pz, (0, 0.98, 0), "y", [(0, 0.0), (0.215, 0.0), (0.225, 0.012), (0.225, 0.05), (0.215, 0.05), (0.212, 0.018), (0, 0.016)], "pintura_turquesa", None, 26)
    for k in range(22):
        a = k / 22 * 2 * math.pi
        if 0 < k < 4 or k > 19:
            continue  # la puerta, abierta
        s, c = math.sin(a) * 0.215, math.cos(a) * 0.215
        tubo(pz, [(s, 1.0, c), (s, 1.36, c), (s * 0.86, 1.47, c * 0.86), (s * 0.5, 1.55, c * 0.5), (0, 1.585, 0)], 0.0035, "metal", "c9a45a", 5, False)
    for y in (1.14, 1.36):
        pts = [(math.sin(t) * 0.216, y, math.cos(t) * 0.216) for t in np.linspace(math.radians(62), math.radians(328), 26)]
        tubo(pz, pts, 0.004, "metal", "c9a45a", 5, False)
    tubo(pz, [(0.013 * math.cos(t), 1.60 + 0.013 * math.sin(t), 0) for t in np.linspace(0, 6.283, 11)], 0.004, "metal", "c9a45a", 5, False)
    tubo(pz, [(-0.21, 1.17, 0.0), (0.21, 1.17, 0.0)], 0.009, "madera", VIEJA, 7)
    with mover(0.08, 1.12, 0.215, ry=-70):
        for k in range(5):
            tubo(pz, [(0.03 + k * 0.045, 0, 0), (0.03 + k * 0.045, 0.24, 0)], 0.0032, "metal", "c9a45a", 5, False)
        for y in (0, 0.24):
            tubo(pz, [(0.0, y, 0), (0.22, y, 0)], 0.004, "metal", "c9a45a", 5)
    with mover(0, 1.02, 0.226):
        caja(pz, (0, -0.075, 0.0), (0.24, 0.075, 0.008), "pintura_crema", None, 0.002)
        letras(pz, "ANNOUNCER", (0, -0.075, 0.0050), 0.030, "mate", ROJO, 0.20)
    marca("loro", (0, 1.179, 0))
    choque("jaula", (0, 0.8, 0), (0.40, 1.6, 0.40))


from taller_energia import choque  # noqa: E402

TODO = {n: g for n, g in list(globals().items()) if n in (
    "carne_cruda carne_asada cuero hueso alimento_perros collar leche huevo cuenco tumba_estrella tumba_cruz fogon cerca porton "
    "establo gallinero banera comedero fardo cartel_koljos jaula").split()}


def rutas(clave):
    """Las texturas son las de energía: se apuntan allí para no repetirlas."""
    r = os.path.join(T.SALIDA, clave + ".glb")
    d = open(r, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + n])
    for im in j.get("images", []):
        im["uri"] = im["uri"].replace("texturas/", "../../energia/texturas/")
    b = json.dumps(j, separators=(",", ":")).encode()
    b += b" " * (-len(b) % 4)
    resto = d[20 + n:]
    open(r, "wb").write(struct.pack("<4sII", b"glTF", 2, 20 + len(b) + len(resto)) + struct.pack("<I4s", len(b), b"JSON") + b + resto)


SUELTOS = "carne_cruda carne_asada cuero hueso alimento_perros collar leche huevo cuenco".split()
pedido = [a for a in (sys.argv[sys.argv.index("--") + 2:] if "--" in sys.argv else [])] or list(TODO)
import time  # noqa: E402
for clave in pedido:
    t0 = time.time()
    T.reiniciar(11)
    TODO[clave]()
    chico = clave in SUELTOS
    T.armar(clave, alcance=0.12 if chico else 0.8, mugre=0.1 if chico else 0.45, fuerza=0.6, rayos=14, suelo=True)
    rutas(clave)
    print('# %s %.1f s' % (clave, time.time() - t0), flush=True)
