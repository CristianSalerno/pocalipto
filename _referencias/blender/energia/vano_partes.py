# PARTES DEL VANO DEL MOTOR (22/12/2026): ayudas, mangueras, bornes, carrocería, cubo de rueda, cuna del motor y radiador.
# Mismas coordenadas que el taller de energía (Godot, metros). El frente del auto mira a -Z y la cámara está delante y arriba.
import json
import math
import os
import struct
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mathutils import Vector  # noqa: E402
import taller_energia as T  # noqa: E402
from taller_energia import (bola, caja, cartel, codo, curva, detalle, disco, extruir, mover, redondeo, rev, tubo)  # noqa: E402

T.MAT.update({
    "vano_chapa": (0.9, "vano_chapa.jpg", "vano_chapa_orm.jpg", "vano_chapa_relieve.jpg"),
    "vano_chapa_e": (0.9, "vano_chapa_e.jpg", "vano_chapa_orm.jpg", "vano_chapa_relieve.jpg"),
    "vano_fundido": (0.45, "vano_fundido.jpg", "vano_fundido_orm.jpg", "vano_fundido_relieve.jpg"),
    "vano_negro": (0.55, "vano_negro.jpg", "vano_negro_orm.jpg", "vano_negro_relieve.jpg"),
    "vano_calco": (1.0, "vano_calco.jpg", "vano_calco_orm.jpg", "vano_calco_relieve.jpg"),
})
T.REG.update(json.load(open(os.path.join(T.AQUI, "vano_regiones.json"))))

ALZA = 0.60                 # se dibuja subido (la mugre del taller crece hacia y=0) y al exportar se baja
NEG, FUN, PLA, MET, OXI = "vano_negro", "vano_fundido", "plastico", "metal", "oxido"
NARANJA = "ff8a22"
HUECOS = []
rng = T.rng


def arriba(x=0, y=0, z=0, ry=0):
    """Para estirar contornos hacia arriba: el contorno (a, b) queda en x=a, z=-b y la altura es la Z local."""
    return mover(x, y, z, ry, -90)


def para_leer(x, y, z, rz=0):
    """Calco acostado que se lee derecho desde la cámara de delante."""
    return mover(x, y, z, 180, -90, rz)


def hueco(nombre, x=0, y=0, z=0, ry=0, esc=1.0):
    with mover(x, y, z, ry, esc=esc):
        HUECOS.append((nombre, T.PILA[-1].copy()))


def malla(pz, fn, nu, nv, mat, mira, tinte=None, largo=(1, 1)):
    """Superficie fn(u, v) con u, v entre 0 y 1. mira: hacia dónde tiene que dar la cara. largo: metros en u y v."""
    e = T._esc(mat)
    ou, ov = T._azar(mat)
    tinte = T._t(tinte)
    g = [[pz.vert(fn(i / nu, j / nv)) for i in range(nu + 1)] for j in range(nv + 1)]
    ini, suma = len(pz.f), Vector()
    for j in range(nv):
        for i in range(nu):
            idx = [g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]]
            uv = [(ou + largo[0] * a / nu / e, ov - largo[1] * b / nv / e) for (a, b) in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))]
            pz.cara(idx, mat, uv, tinte)
            p = [pz.v[k] for k in idx]
            suma += (p[2] - p[0]).cross(p[3] - p[1])
    if suma.dot(T.PILA[-1].to_3x3() @ Vector(mira)) < 0:
        for f in pz.f[ini:]:
            f[0].reverse()
            f[2].reverse()


def perfil(pz, pts, z0, z1, n, mat, mira=(0, 1, 0), tinte=None):
    """Perfil abierto (x, y) estirado a lo largo de Z: bordes y canaletas de chapa."""
    d = [0.0]
    for i in range(1, len(pts)):
        d.append(d[-1] + math.dist(pts[i], pts[i - 1]))
    e, (ou, ov), tinte = T._esc(mat), T._azar(mat), T._t(tinte)
    g = [[pz.vert((x, y, z0 + (z1 - z0) * j / n)) for (x, y) in pts] for j in range(n + 1)]
    ini, suma = len(pz.f), Vector()
    for j in range(n):
        for i in range(len(pts) - 1):
            idx = [g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]]
            uv = [(ou + (z1 - z0) * b / n / e, ov - d[a] / e) for (a, b) in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))]
            pz.cara(idx, mat, uv, tinte)
            p = [pz.v[k] for k in idx]
            suma += (p[2] - p[0]).cross(p[3] - p[1])
    if suma.dot(T.PILA[-1].to_3x3() @ Vector(mira)) < 0:
        for f in pz.f[ini:]:
            f[0].reverse()
            f[2].reverse()


def perno(pz, c, eje=(0, 1, 0), r=0.006, mat=MET, tinte="8d8478"):
    """Tornillo hexagonal con arandela."""
    with detalle(0.35):
        rev(pz, c, eje, [(1.75 * r, 0), (1.7 * r, 0.3 * r), (0.9 * r, 0.3 * r)], mat, tinte, 9)
        g = 15 * rng.randrange(4)
        rev(pz, c, eje, [(r, 0.25 * r), (r, 0.95 * r), (0.8 * r, 1.15 * r), (0, 1.15 * r)], mat, tinte, 6, g, g + 360)


def pernos(pz, puntos, eje=(0, 1, 0), r=0.006, mat=MET, tinte="8d8478"):
    for p in puntos:
        perno(pz, p, eje, r, mat, tinte)


def abrazadera(pz, c, eje, r):
    """Abrazadera de sinfín alrededor de una manguera de radio r."""
    with detalle(0.35):
        rev(pz, c, eje, [(r * 0.98, -0.0055), (r * 1.10, -0.0050), (r * 1.10, 0.0050), (r * 0.98, 0.0055)], MET, "b5b0a4", 14)
        a, b = T._marco(Vector(eje).normalized())
        q = Vector(c) + b * r * 1.2
        tubo(pz, [q - a * 0.011, q + a * 0.012], 0.0052, MET, "9a9184", 8)


def manguera(pz, p0, p1, p2, p3, r=0.017, n=16, ab=(1, 1), boca=(0, 0), mat=NEG, tinte=None, seg=12):
    """Manguera de goma con abrazaderas. boca: puntas abiertas (se ve el agujero)."""
    pts = curva(p0, p1, p2, p3, n)
    rs = [r * (1 + 0.012 * math.sin(i * 2.1)) for i in range(n + 1)]
    tubo(pz, pts, rs, mat, tinte, seg)
    for (k, ext, vec, t) in ((0, pts[0], pts[1] - pts[0], pts[1]), (1, pts[-1], pts[-2] - pts[-1], pts[-2])):
        v = vec.normalized()
        if ab[k]:
            abrazadera(pz, ext + v * 0.016, v, r)
        if boca[k]:
            rev(pz, ext - v * 0.0006, -v, [(r * 1.03, -0.004), (r * 1.03, 0.001), (r * 0.74, 0.001)], mat, "8a8680", seg)
            disco(pz, ext - v * 0.0002, v, r * 0.76, 0.0008, NEG, "101010", seg)
    return pts


def corrugado(pz, pts, r=0.011, mat=NEG, tinte=None, seg=6, paso=0.0095, surco=0.86):
    """Caño corrugado que sigue unos puntos: la vaina de los cables."""
    pts = [Vector(p) for p in pts]
    d = [0.0]
    for i in range(1, len(pts)):
        d.append(d[-1] + (pts[i] - pts[i - 1]).length)
    n = max(4, int(d[-1] / paso))
    out, i = [], 0
    for k in range(n + 1):
        q = d[-1] * k / n
        while i < len(pts) - 2 and d[i + 1] < q:
            i += 1
        t = (q - d[i]) / max(1e-6, d[i + 1] - d[i])
        out.append(pts[i].lerp(pts[i + 1], t))
    tubo(pz, out, [r if k % 2 else r * surco for k in range(n + 1)], mat, tinte, seg)


def cable(pz, p0, p1, p2, p3, r=0.003, tinte="b02a1c", n=12, seg=6, mat=PLA):
    with detalle(0.4):
        pts = curva(p0, p1, p2, p3, n)
        tubo(pz, pts, r, mat, tinte, seg)
    return pts


def cable_pelado(pz, p0, p1, p2, p3, r=0.0028, tinte="b02a1c"):
    """Cable cortado con el cobre a la vista."""
    pts = cable(pz, p0, p1, p2, p3, r, tinte)
    v = (pts[-1] - pts[-2]).normalized()
    for k in range(3):
        w = Vector((math.cos(k * 2.1), math.sin(k * 2.1), 0.3)) * 0.0022
        tubo(pz, [pts[-1] - v * 0.002, pts[-1] + v * 0.008 + w, pts[-1] + v * 0.014 + w * 2.2], 0.0008, MET, "d0803e", 4)


def ficha(pz, c, ry=0, rx=0, t=(0.030, 0.018, 0.026), tinte=None, mat=NEG):
    """Conector de plástico con traba."""
    with mover(*c, ry=ry, rx=rx):
        caja(pz, (0, 0, 0), t, mat, tinte, 0.002)
        caja(pz, (0, 0, t[2] * 0.4), (t[0] * 1.12, t[1] * 1.15, t[2] * 0.2), mat, tinte, 0.0015)
        caja(pz, (0, t[1] * 0.58, 0), (t[0] * 0.36, t[1] * 0.22, t[2] * 0.8), mat, tinte, 0.001)


def borne(pz, c, ry, tinte, desde, tiro=0.10, rx=0, rz=0):
    """Mordaza suelta de batería, con sulfato, al final de un cable grueso que viene de 'desde'."""
    with detalle(0.35):
        with mover(*c, ry=ry, rx=rx, rz=rz):
            rev(pz, (0, 0, 0), "y", [(0.0100, -0.008), (0.0170, -0.008), (0.0180, 0), (0.0165, 0.008), (0.0100, 0.008), (0.0100, -0.008)], MET, "a39d90", 16)
            for s in (-1, 1):
                caja(pz, (0.024, 0, s * 0.0065), (0.022, 0.015, 0.0055), MET, "a39d90", 0.0015)
            tubo(pz, [(0.027, 0, -0.016), (0.027, 0, 0.018)], 0.0032, MET, "7d6f5c", 6)
            rev(pz, (0.027, 0, 0.010), "z", [(0.0065, 0), (0.0065, 0.006), (0, 0.006)], MET, "8d8478", 6)
            caja(pz, (-0.026, 0, 0), (0.024, 0.014, 0.018), MET, "a39d90", 0.003)
            tubo(pz, [(-0.034, 0, 0), (-0.058, 0, 0)], [0.0095, 0.0082], PLA, tinte, 9)
            for k in range(13):
                a, r = k * 2.4, 0.0165 + 0.002 * (k % 3)
                bola(pz, (r * math.cos(a), -0.004 + 0.003 * (k % 4), r * math.sin(a)), 0.0036 + 0.001 * (k % 3), PLA, "b4d8c6", 5, 3)
            m = T.PILA[-1]
            a, v = m @ Vector((-0.056, 0, 0)), (m.to_3x3() @ Vector((-1, 0, 0)))
        inv = T.PILA[-1].inverted()
        a, v = inv @ a, inv.to_3x3() @ v
        d = Vector(desde)
        pts = curva(a, a + v * tiro, d + Vector((0, 0.05, 0)), d, 16)
        tubo(pz, pts, 0.0066, PLA, tinte, 8)


def hojas(pz, zonas, n=18):
    """Hojas secas y ramitas caídas. zonas: (x0, x1, y, z0, z1)."""
    for _ in range(n):
        x0, x1, y, z0, z1 = zonas[rng.randrange(len(zonas))]
        with mover(rng.uniform(x0, x1), y + rng.uniform(0.002, 0.008), rng.uniform(z0, z1), rng.uniform(0, 360), rng.uniform(-22, 22), rng.uniform(-20, 20)):
            L, w = rng.uniform(0.018, 0.034), rng.uniform(0.006, 0.011)
            t = rng.choice(("c08a48", "a8743c", "d0a060", "8a6a44"))
            c = rng.uniform(0.002, 0.007)
            p = [(-L, 0.4 * c, 0), (-L * 0.3, c, w), (L * 0.5, c, w * 0.8), (L, 0, 0), (L * 0.5, c, -w * 0.8), (-L * 0.3, c, -w)]
            nuevos = lambda b: [pz.vert((q[0], q[1] - b, q[2])) for q in p + [(-L * 0.3, 0, 0), (L * 0.5, 0, 0)]]
            lados = (nuevos(0), nuevos(0.0006))                          # el revés, apenas más abajo: así no se pisan
            uv = lambda k: (k * 0.03, k * 0.02)
            for f in ((0, 1, 6), (1, 2, 7, 6), (2, 3, 7), (3, 4, 7), (4, 5, 6, 7), (5, 0, 6)):
                for g, ids in ((f, lados[0]), (tuple(reversed(f)), lados[1])):
                    pz.cara([ids[k] for k in g], PLA, [uv(k) for k in g], T.lin(t))
            tubo(pz, [(-L * 1.4, 0, 0.001), (-L * 0.3, 0.0008, 0)], 0.0007, PLA, t, 4)


def polea(pz, c, r, g=0.026, eje=(0, 0, -1), mat=MET, tinte="8a8379"):
    """Polea acanalada vista de frente, con masa y tornillos."""
    with detalle(0.4):
        p = [(0, 0.002), (r * 0.24, 0.002), (r * 0.26, 0.009), (r * 0.36, 0.009), (r * 0.40, -0.004), (r * 0.74, -0.004), (r * 0.80, g * 0.5),
             (r * 1.03, g * 0.5), (r * 1.03, g * 0.40), (r * 0.955, g * 0.34)]
        p += [(r * (0.955 if k % 2 else 0.985), g * (0.34 - 0.68 * k / 4)) for k in range(1, 5)]
        p += [(r * 1.03, -g * 0.40), (r * 1.03, -g * 0.5), (0, -g * 0.5)]
        rev(pz, c, eje, p, mat, tinte, 22)
        perno(pz, Vector(c) + Vector(eje) * 0.002, eje, min(0.011, r * 0.2))


def correa(pz, circ, z, ancho=0.021, g=0.0045):
    """Correa que abraza una lista de círculos (x, y, r) en orden antihorario, en el plano z."""
    n = len(circ)
    nor = []
    for i in range(n):
        (ax, ay, ra), (bx, by, rb) = circ[i], circ[(i + 1) % n]
        dx, dy = bx - ax, by - ay
        D = math.hypot(dx, dy)
        dx, dy, s = dx / D, dy / D, (ra - rb) / D
        c = math.sqrt(1 - s * s)
        nor.append(math.atan2(-dx * c + dy * s, dy * c + dx * s))
    pts = []
    for i in range(n):
        a0, a1 = nor[i - 1], nor[i]
        while a1 < a0:
            a1 += 2 * math.pi
        m = max(2, int((a1 - a0) / 0.22))
        for k in range(m + 1):
            a = a0 + (a1 - a0) * k / m
            pts.append((circ[i][0], circ[i][1], circ[i][2], a))
    N_, e = len(pts), T._esc(NEG)
    an = []
    for (x, y, r, a) in pts:
        c, s = math.cos(a), math.sin(a)
        an.append([pz.vert((x + q * c, y + q * s, w)) for (q, w) in ((r, z - ancho / 2), (r + g, z - ancho / 2), (r + g, z + ancho / 2), (r, z + ancho / 2))])
    ini, d = len(pz.f), 0.0
    for i in range(N_):
        j = (i + 1) % N_
        L = (pz.v[an[i][1]] - pz.v[an[j][1]]).length
        if L < 1e-6:
            continue
        for k in range(4):
            q = (k + 1) % 4
            pz.cara([an[i][k], an[j][k], an[j][q], an[i][q]], NEG, [(k * 0.04, d / e), (k * 0.04, (d + L) / e), (k * 0.04 + 0.04, (d + L) / e), (k * 0.04 + 0.04, d / e)], T.lin("8f8b86"))
        d += L
    pz.orientar(ini)


# ------------------------------------------------------------------ carrocería común
ZR, YR, RR = -0.10, -0.47, 0.375              # centro y radio del pasarruedas


def _pared_x(z, y):
    """Cuánto se mete la pared lateral hacia adentro (el bulto del pasarruedas)."""
    a = T.math.exp(-((z - 0.08) / 0.34) ** 4)
    t = min(1, max(0, (-y - 0.10) / 0.16))
    return 0.105 * a * t * t * (3 - 2 * t)


def carroceria(pz, ch, faro_roto=True, aislante=True):
    """Chapa del vano, canaletas, goma, torretas, tabique, frente con parrilla y piso. ch: material de la chapa."""
    lado = [(0.700, -0.030), (0.702, -0.004), (0.708, 0.0), (0.742, 0.0), (0.746, -0.013), (0.768, -0.013), (0.772, 0.003), (0.812, 0.002),
            (0.832, -0.008), (0.843, -0.030), (0.847, -0.060)]
    for s in (-1, 1):
        # pared interior con nervaduras
        def f(u, v, s=s):
            z, y = -0.45 + 0.90 * u, -0.02 - 0.53 * v
            ner = 0.006 * (max(0, math.sin(z * 44)) ** 6) * (1 if -0.30 < y < -0.05 else 0)
            return (s * (0.700 - _pared_x(z, y) - ner), y, z)
        malla(pz, f, 38, 11, ch, (-s, 0, 0), None, (0.90, 0.53))
        perfil(pz, [(s * x, y) for (x, y) in lado], -0.61, 0.60, 12, ch)
        extruir(pz, [(s * x, y) for (x, y) in lado] + [(s * 0.850, -0.110), (s * 0.700, -0.110)], -0.612, -0.604, ch, None, 0.002)
        pernos(pz, [(s * 0.725, 0, z) for z in (-0.36, -0.12, 0.12, 0.36)], r=0.0065)
        # aleta por fuera, con el arco de la rueda
        def g(u, v, s=s):
            z = -0.61 + 1.21 * u
            dz = abs(z - ZR)
            bajo = max(-0.52, YR + math.sqrt(max(0, RR * RR - dz * dz))) if dz < RR else -0.52
            y = -0.06 + (bajo + 0.06) * v
            return (s * (0.847 + 0.012 * math.sin(math.pi * min(1, (-0.05 - y) / 0.42))), y, z)
        malla(pz, g, 30, 6, ch, (s, 0, 0), None, (1.21, 0.46))
        arco = [(s * 0.852, YR + RR * math.sin(a), ZR + RR * math.cos(a)) for a in [math.radians(-8 + 196 * k / 26) for k in range(27)]]
        tubo(pz, arco, 0.008, ch, None, 7)
        malla(pz, lambda u, v, s=s: (s * (0.725 + 0.127 * v), YR + RR * math.sin(math.radians(-8 + 196 * u)), ZR + RR * math.cos(math.radians(-8 + 196 * u))),
              26, 2, NEG, (0, -1, 0), None, (1.2, 0.13))
        malla(pz, lambda u, v, s=s: (s * 0.724, YR - 0.05 + (RR * math.sin(math.radians(180 * u)) + 0.05) * v, ZR + RR * math.cos(math.radians(180 * u))),
              24, 5, NEG, (s, 0, 0), None, (0.75, 0.45))
        # torreta de la suspensión
        x, z = s * 0.565, 0.13
        rev(pz, (x, 0, z), "y", [(0.150, -0.55), (0.140, -0.25), (0.128, -0.125), (0.118, -0.104), (0.106, -0.098), (0.050, -0.092)], ch, None, 30)
        rev(pz, (x, -0.094, z), "y", [(0.075, -0.004), (0.073, 0.004), (0.058, 0.006), (0.050, 0.016), (0.026, 0.020), (0.024, 0.012), (0, 0.012)], OXI, "b0a498", 24)
        disco(pz, (x, -0.076, z), "y", 0.024, 0.014, NEG, None, 18)
        rev(pz, (x, -0.072, z), "y", [(0.0125, 0), (0.0125, 0.012), (0.008, 0.013), (0.007, 0.026), (0, 0.026)], MET, "8d8478", 6)
        pernos(pz, [(x + 0.088 * math.cos(a), -0.0965, z + 0.088 * math.sin(a)) for a in (0.5, 2.6, 4.7)], r=0.0078)
    # frente: travesaño superior, parrilla y faros
    with mover(ry=90):                                              # x local = -z del mundo
        perfil(pz, [(0.448, -0.075), (0.450, -0.010), (0.455, -0.003), (0.496, -0.003), (0.500, -0.014), (0.520, -0.014), (0.524, 0.002),
                    (0.572, -0.001), (0.596, -0.012), (0.607, -0.034), (0.609, -0.075)], -0.702, 0.702, 12, ch)
    caja(pz, (0, -0.005, -0.475), (0.115, 0.010, 0.046), OXI, "a89888", 0.003)              # cerradura del capó
    tubo(pz, codo([(-0.026, 0.0, -0.475), (-0.026, 0.017, -0.475), (0.026, 0.017, -0.475), (0.026, 0.0, -0.475)], 0.010, 3), 0.0036, MET, None, 7)
    pernos(pz, [(-0.046, 0, -0.475), (0.046, 0, -0.475)], r=0.006)
    pernos(pz, [(x, -0.003, -0.475) for x in (-0.62, -0.42, -0.24, 0.24, 0.42, 0.62)], r=0.0065)
    for s in (-1, 1):                                               # tabiques a los lados del hueco del radiador
        malla(pz, lambda u, v, s=s: (s * (0.345 + 0.355 * u), -0.07 - 0.48 * v, -0.449 + 0.004 * math.sin(u * 19)), 10, 10, ch, (0, 0, 1), None, (0.36, 0.48))
        caja(pz, (s * 0.334, -0.29, -0.420), (0.026, 0.50, 0.052), ch, None, 0.004, 0.06)
        for y in (-0.13, -0.24, -0.35, -0.46):
            disco(pz, (s * 0.334, y, -0.3937), "z", 0.0075, 0.0012, NEG, "202020", 12)
        # frente por fuera
        malla(pz, lambda u, v, s=s: (s * (0.40 + 0.452 * u), -0.075 - 0.355 * v, -0.609 + 0.03 * u ** 3), 10, 8, ch, (0, 0, -1), None, (0.45, 0.36))
        with mover(s * 0.615, -0.225, -0.606):
            rev(pz, (0, 0, 0), "z", [(0.118, 0.004), (0.114, -0.016), (0.100, -0.018), (0.094, -0.004)], MET, "a8a296", 30)
            if s > 0 or not faro_roto:
                with mover(ry=180):
                    cartel_redondo(pz, 0.098, "faro")
            else:
                rev(pz, (0, 0, 0), "z", [(0.096, -0.002), (0.070, 0.045), (0.020, 0.060), (0, 0.060)], MET, "8a8880", 24)
                bola(pz, (0, 0, 0.035), 0.014, PLA, "d8d2bc", 10, 6)
    malla(pz, lambda u, v: (-0.40 + 0.80 * u, -0.075 - 0.355 * v, -0.598), 6, 4, NEG, (0, 0, 1), "3a3836", (0.8, 0.36))
    malla(pz, lambda u, v: (-0.40 + 0.80 * u, -0.075 - 0.355 * v, -0.600), 6, 4, NEG, (0, 0, -1), "3a3836", (0.8, 0.36))
    for k in range(7):
        y = -0.105 - k * 0.048
        caja(pz, (0, y, -0.606), (0.80, 0.013, 0.020), MET, "a09a8e", 0.003, 0.2)
    caja(pz, (0, -0.250, -0.612), (0.020, 0.34, 0.016), MET, "a09a8e", 0.004)
    with mover(ry=90):
        extruir(pz, redondeo(0.070, 0.095, 0.026, 3, 0.640, -0.475), -0.86, 0.86, MET, "a49e92", 0.012, 2)   # paragolpes
    # tabique trasero
    def t(u, v):
        x, y = -0.70 + 1.40 * u, -0.02 - 0.53 * v
        n = 0.010 * max(0, math.sin((y + 0.02) * 34)) ** 3 * (1 if abs(x) < 0.62 else 0)
        return (x, y, 0.450 - n)
    malla(pz, t, 20, 24, ch, (0, 0, -1), None, (1.40, 0.53))
    if aislante:                                                    # manta aislante acolchada
        def m(u, v):
            x, y = -0.20 + 0.60 * u, -0.055 - 0.30 * v
            b = 0.016 * min(1, 12 * min(u, 1 - u, v, 1 - v))
            return (x, y, 0.450 - 0.014 * min(1, 60 * min(u, 1 - u, v, 1 - v)) - b * (0.35 + 0.65 * abs(math.sin(u * math.pi * 6) * math.sin(v * math.pi * 3)) ** 0.5))
        malla(pz, m, 36, 18, NEG, (0, 0, -1), "c8c2ba", (0.60, 0.30))
        for i in range(1, 6):
            for j in (1, 2):
                disco(pz, (-0.20 + 0.10 * i, -0.055 - 0.10 * j, 0.427), "z", 0.010, 0.005, NEG, None, 12)
    with mover(ry=-90):                                             # panel de debajo del parabrisas
        perfil(pz, [(0.449, -0.030), (0.452, -0.004), (0.458, 0.0), (0.490, 0.0), (0.494, -0.013), (0.516, -0.013), (0.520, 0.003), (0.570, 0.010), (0.620, 0.026)],
               -0.702, 0.702, 12, ch)
    for s in (-1, 1):
        for k in range(12):
            caja(pz, (s * (0.17 + k * 0.032), 0.0125, 0.565), (0.013, 0.004, 0.052), NEG, "2a2a2a", 0)
    # burlete de goma en la canaleta, algo salido en una esquina
    seg = [(-0.757, -0.005, -0.51), (-0.757, -0.005, 0.505), (0.757, -0.005, 0.505), (0.757, -0.005, -0.51)]
    c = codo([(0.30, -0.006, -0.51)] + [seg[0]] + seg[1:] + [(0.42, -0.005, -0.51), (0.35, 0.012, -0.488), (0.31, 0.004, -0.462)], 0.035, 5)
    fin = []
    for i in range(len(c) - 1):
        n = max(1, int((c[i + 1] - c[i]).length / 0.10))
        fin += [c[i].lerp(c[i + 1], k / n) for k in range(n)]
    tubo(pz, fin + [c[-1]], 0.0095, NEG, None, 6)
    # largueros, travesaños y piso
    malla(pz, lambda u, v: (-0.70 + 1.40 * u, -0.548 + 0.006 * math.sin(u * 40) * math.sin(v * 21), -0.45 + 0.90 * v), 12, 8, NEG, (0, 1, 0), "a59c90", (1.4, 0.9))
    for s in (-1, 1):
        caja(pz, (s * 0.40, -0.505, 0), (0.075, 0.075, 0.90), OXI, "b8aca0", 0.006, 0.12)
        pernos(pz, [(s * 0.40, -0.4675, z) for z in (-0.32, -0.12, 0.30)], r=0.009)
    caja(pz, (0, -0.515, -0.375), (0.80, 0.055, 0.075), OXI, "b8aca0", 0.006, 0.12)
    caja(pz, (0, -0.520, 0.33), (0.80, 0.055, 0.075), OXI, "b8aca0", 0.006, 0.12)


def cartel_redondo(pz, r, clave, seg=24):
    """Vidrio del faro: círculo abombado con su dibujo, mira a +Z."""
    lam, u0, v0, u1, v1, _ = T.REG[clave]
    P = lambda q, a: (r * q * math.cos(a), r * q * math.sin(a), 0.004 + 0.018 * (1 - q * q))
    U = lambda q, a: (u0 + (u1 - u0) * (0.5 + 0.48 * q * math.cos(a)), 1 - (v0 + (v1 - v0) * (0.5 - 0.48 * q * math.sin(a))))
    for (q0, q1) in ((0, 0.5), (0.5, 0.85), (0.85, 1.0)):
        for k in range(seg):
            a, b = 2 * math.pi * k / seg, 2 * math.pi * (k + 1) / seg
            c = [(q1, a), (q1, b), (q0, b), (q0, a)] if q0 else [(q1, a), (q1, b), (0, 0)]
            pz.cara([pz.vert(P(*p)) for p in c], lam, [U(*p) for p in c], None)


def cartel_curvo(pz, r, a0, a1, ancho, clave, n=8):
    """Calco pegado a un cilindro de radio r a lo largo de X; ángulos medidos desde -Z hacia arriba. Se lee desde delante."""
    lam, u0, v0, u1, v1, _ = T.REG[clave]
    for k in range(n):
        q = [math.radians(a0 + (a1 - a0) * (k + i) / n) for i in (0, 1)]
        w = [1 - (v1 + (v0 - v1) * (k + i) / n) for i in (0, 1)]
        P = lambda x, a: pz.vert((x, r * math.sin(a), -r * math.cos(a)))
        pz.cara([P(ancho / 2, q[0]), P(-ancho / 2, q[0]), P(-ancho / 2, q[1]), P(ancho / 2, q[1])], lam, [(u0, w[0]), (u1, w[0]), (u1, w[1]), (u0, w[1])], None)


def soporte_radiador(pz, y=-0.47, z=-0.375, w=0.60, alto=0.42, poste=0.330):
    """Donde se apoya el radiador: tacos de goma abajo y trabas arriba, abiertas."""
    k = w / 0.60
    for s in (-1, 1):
        x = s * 0.21 * k
        caja(pz, (x, y - 0.010, z), (0.075, 0.014, 0.105 * k + 0.02), OXI, "c0b4a8", 0.003)
        for q in (-1, 1):
            caja(pz, (x, y + 0.008, z + q * (0.052 * k + 0.004)), (0.060, 0.030, 0.006), NEG, None, 0.002)
        caja(pz, (x, y - 0.0025, z), (0.060, 0.004, 0.09 * k), NEG, None, 0.001)
        # traba superior girada hacia afuera
        yt = y + alto * 1.0
        with mover(s * poste, yt - 0.004, z, ry=s * 62):
            caja(pz, (0, 0.004, -0.028), (0.026, 0.005, 0.082), MET, "9c9488", 0.0015)
            caja(pz, (0, -0.008, -0.067), (0.026, 0.026, 0.005), MET, "9c9488", 0.0015)
            perno(pz, (0, 0.0065, 0), r=0.0078)


def bandeja_bateria(pz, c, esc=1.0, patas=0.12, ry=180):
    """Bandeja oxidada con sulfato, varillas y barra de sujeción suelta. Deja el Empty hueco_bateria encima."""
    with mover(*c, esc=esc):
        with detalle(0.5):
            with arriba():
                extruir(pz, redondeo(0.318, 0.226, 0.014, 3), -0.012, -0.002, OXI, "c8bcb0", 0.002)
            for (x, z, a, b) in ((0, 0.110, 0.318, 0.006), (0, -0.110, 0.318, 0.006), (0.156, 0, 0.006, 0.214), (-0.156, 0, 0.006, 0.214)):
                caja(pz, (x, 0.007, z), (a, 0.026, b), OXI, "c8bcb0", 0.002, 0.08)
            for k in range(5):
                caja(pz, (-0.10 + 0.05 * k, -0.001, 0), (0.014, 0.004, 0.17), NEG, None, 0.001)
            for s in (-1, 1):
                caja(pz, (s * 0.11, -0.012 - patas / 2, 0), (0.030, patas, 0.13), OXI, "a89c90", 0.004)
            for z in (0.101, -0.101):                                    # varillas con rosca y mariposa
                x = 0.0 if z > 0 else 0.03
                tubo(pz, [(x, 0.0, z), (x, 0.226, z + (0.004 if z > 0 else -0.012))], 0.0032, MET, "8d7f6c", 7)
            caja(pz, (0.0, 0.196, 0.104), (0.016, 0.006, 0.018), MET, "8d8478", 0.001)
            with mover(0.0, 0.203, 0.105, ry=30):
                for s in (-1, 1):
                    caja(pz, (s * 0.010, 0.006, 0), (0.014, 0.012, 0.003), MET, "a39a8a", 0.001)
            for k in range(46):                                          # sulfato
                a = rng.uniform(0, 6.28)
                x, z = 0.145 * math.cos(a) * rng.uniform(0.8, 1.02), 0.103 * math.sin(a) * rng.uniform(0.85, 1.02)
                bola(pz, (x, 0.0005, z), rng.uniform(0.002, 0.0055), PLA, rng.choice(("b4d8c6", "d6dccf", "9ccab4")), 5, 3, 0.6)
        hueco("hueco_bateria", 0, 0.002, 0, ry)


def cuna_motor(pz, c, ry=0, esc=0.85, cobre=False, bocas=(-0.10, 0.10)):
    """Alojamiento abierto y mecanizado donde descansa la pieza de motor. Largo en X local. Deja el Empty hueco_motor."""
    with mover(*c, ry=ry, esc=esc / 0.85):
        A, L, H = 0.196, 0.352, 0.052                                    # hueco interior
        b = 0.026
        for s in (-1, 1):
            caja(pz, (0, (H - 0.030) / 2 - 0.010, s * (A + b) / 2), (L + 2 * b, H + 0.040, b), FUN, None, 0.004, 0.05)
            caja(pz, (s * (L + b) / 2, (H - 0.030) / 2 - 0.010, 0), (b, H + 0.040, A), FUN, None, 0.004, 0.05)
        y = H - 0.004                                                    # borde superior mecanizado
        with detalle(0.45):
            for s in (-1, 1):
                caja(pz, (0, y + 0.0015, s * (A + b) / 2), (L + 2 * b - 0.007, 0.005, b - 0.007), MET, "cdc8bc", 0.0012, 0.05)
                caja(pz, (s * (L + b) / 2, y + 0.0015, 0), (b - 0.007, 0.005, A + 0.007), MET, "cdc8bc", 0.0012, 0.05)
            # junta: resto de sellador rojo
            j = codo([(-(L + 0.012) / 2, 0, (A + 0.012) / 2), ((L + 0.012) / 2, 0, (A + 0.012) / 2), ((L + 0.012) / 2, 0, -(A + 0.012) / 2),
                      (-(L + 0.012) / 2, 0, -(A + 0.012) / 2), (-(L + 0.012) / 2, 0, (A - 0.05) / 2)], 0.014, 3)
            j = [p + Vector((0, y + 0.0045, 0)) for p in j]
            tubo(pz, j, [0.0017 + 0.0007 * math.sin(i * 1.7) for i in range(len(j))], PLA, "b5401f", 5)
        # espárragos con tuercas flojas
        for i, (x, z) in enumerate([(sx * (L + b) / 2, sz * (A + b) / 2) for sx in (-1, 1) for sz in (-1, 1)] + [(sx * 0.06, sz * (A + b) / 2) for sx in (-1, 1) for sz in (-1, 1)]):
            tubo(pz, [(x, y, z), (x, y + 0.026, z)], 0.0036, MET, "a08a68", 7)
            if i % 3 == 0:
                rev(pz, (x, y + 0.004 + 0.004 * (i % 2), z), "y", [(0.0036, 0), (0.0078, 0), (0.0078, 0.007), (0.0036, 0.007)], MET, "8d8478", 6)
        # fondo con dos bocas de cilindro y cojinetes
        malla(pz, lambda u, v: (L * (u - 0.5), -0.006, A * (v - 0.5)), 14, 8, FUN, (0, 1, 0), "8f8a82", (L, A))
        if cobre:                                                        # eléctrico: bobinas y barras en vez de cilindros
            for x in (-0.095, 0.095):
                disco(pz, (x, -0.0050, 0), "y", 0.074, 0.003, NEG, "3a3836", 28)
                for k in range(18):
                    with mover(x, -0.002, 0, ry=20 * k):
                        caja(pz, (0.054, 0, 0), (0.026, 0.006, 0.0105), MET, "f0a468", 0.0015)
                disco(pz, (x, -0.0030, 0), "y", 0.034, 0.004, MET, "9a958a", 20)
            for z in (-0.060, 0.0, 0.060):
                caja(pz, (0, -0.003, z), (0.040, 0.005, 0.014), MET, "f0a468", 0.001)
        for x in () if cobre else bocas:
            rev(pz, (x, -0.0058, 0), "y", [(0.062, 0), (0.060, 0.0035), (0.053, 0.0035), (0.052, 0.0004), (0, 0.0004)], MET, "aaa498", 28)
            disco(pz, (x, -0.0052, 0), "y", 0.0515, 0.0012, NEG, "161514", 24)
        for (x, z) in ((0, 0.075), (0, -0.075), (0.16, 0.075), (-0.16, -0.075)):
            disco(pz, (x, -0.0045, z), "y", 0.009, 0.003, NEG, "202020", 12)
        # la pieza (centrada) queda acostada a lo largo
        e = 0.85
        hueco("hueco_motor", 0.054 * e, 0.001, -0.035 * e, 0, e)


def cubo_rueda(pz, c, giro=62, caida=24, esc=1.0):
    """Cubo con disco, mordaza y espárragos. El eje sale por la Y local; el Empty hueco_rueda es el origen."""
    with mover(*c, ry=giro, rz=-(90 - caida), esc=esc):
        with detalle(0.55):
            # disco ventilado, con la campana oxidada
            rev(pz, (0, 0, 0), "y", [(0.060, 0.073), (0.134, 0.073), (0.136, 0.0745), (0.136, 0.0800), (0.126, 0.0805)], MET, "b4aea2", 34)
            rev(pz, (0, 0, 0), "y", [(0.126, 0.0865), (0.136, 0.087), (0.136, 0.0935), (0.134, 0.095), (0.084, 0.095), (0.080, 0.098)], MET, "bdb8ac", 34)
            rev(pz, (0, 0, 0), "y", [(0.128, 0.079), (0.128, 0.088)], NEG, "303030", 34)
            for k in range(30):
                with mover(ry=360 * k / 30):
                    caja(pz, (0.130, 0.0835, 0), (0.011, 0.0075, 0.0022), OXI, None, 0)
            for r in (0.096, 0.108, 0.121):                              # surcos del desgaste
                rev(pz, (0, 0.0950, 0), "y", [(r - 0.0012, 0), (r, 0.0005), (r + 0.0012, 0)], OXI, "7a6a5c", 34)
        rev(pz, (0, 0, 0), "y", [(0.0815, 0.0945), (0.0790, 0.113), (0.0745, 0.1175), (0.034, 0.1175), (0.032, 0.1165)], OXI, "b49c88", 36)
        with detalle(0.4):
            rev(pz, (0, 0, 0), "y", [(0.032, 0.114), (0.030, 0.124), (0.026, 0.127), (0, 0.127)], MET, "a8987e", 22)
            for k in range(5):
                a = 2 * math.pi * k / 5 + 0.3
                p = [(0.0088, 0.1170), (0.0088, 0.1195), (0.0052, 0.1200)]
                p += [(0.0052 if i % 2 else 0.0060, 0.1200 + 0.0021 * i) for i in range(13)] + [(0.0040, 0.1475), (0, 0.1480)]
                rev(pz, (0.055 * math.cos(a), 0, 0.055 * math.sin(a)), "y", p, MET, "a89a84", 9)
            for k in (0, 1):
                a = 2 * math.pi * (k * 2.5 + 0.5) / 5 + 0.3
                disco(pz, (0.058 * math.cos(a), 0.1172, 0.058 * math.sin(a)), "y", 0.0050, 0.0014, NEG, "202020", 10)
        # guardapolvo de chapa y porta masa
        rev(pz, (0, 0, 0), "y", [(0.035, 0.050), (0.035, 0.056), (0.120, 0.056), (0.1465, 0.062), (0.1485, 0.068), (0.1505, 0.068), (0.1490, 0.0595), (0.120, 0.053), (0.035, 0.050)], OXI, None, 32, 20, 290)
        rev(pz, (0, 0, 0), "y", [(0, -0.055), (0.030, -0.055), (0.042, -0.030), (0.060, 0.010), (0.062, 0.058), (0.058, 0.076)], OXI, "a89684", 22)
        # mordaza de freno
        with mover(ry=62):
            with mover(rx=90):                                           # contorno en el plano del disco
                def arco(r0, r1, a0, a1, n=8):
                    p = [(r1 * math.cos(math.radians(a0 + (a1 - a0) * k / n)), r1 * math.sin(math.radians(a0 + (a1 - a0) * k / n))) for k in range(n + 1)]
                    return p + [(r0 * math.cos(math.radians(a1 + (a0 - a1) * k / n)), r0 * math.sin(math.radians(a1 + (a0 - a1) * k / n))) for k in range(n + 1)]
                extruir(pz, arco(0.094, 0.166, -31, 31), -0.1160, -0.0985, FUN, "b0673c", 0.005)
                extruir(pz, arco(0.140, 0.166, -31, 31), -0.1000, -0.030, FUN, "b0673c", 0.003)
                extruir(pz, arco(0.082, 0.166, -31, 31), -0.070, -0.022, FUN, "b0673c", 0.006)
                extruir(pz, arco(0.092, 0.134, -26, 26), -0.0980, -0.0955, NEG, None, 0.001)
            for s in (-1, 1):
                with mover(ry=s * 22):
                    perno(pz, (0.150, 0.116, 0), r=0.007)
            disco(pz, (0.118, 0.012, 0), "y", 0.026, 0.024, FUN, "b0673c", 18)
            m = T.PILA[-1] @ Vector((0.118, 0.0, 0.0))
        eje = T.PILA[-1].copy()
    inv = T.PILA[-1].inverted()
    return inv @ eje, inv @ m


def rueda_auto(pz):
    """El cubo del lado +X con su suspensión, asomado por el pasarruedas (auto levantado con un gato)."""
    c = (1.075, YR, ZR)
    eje, freno = cubo_rueda(pz, c)
    hueco_rueda(c)
    P = lambda *q: eje @ Vector(q)
    n = (P(0, 1, 0) - P(0, 0, 0)).normalized()
    k = P(0, -0.040, 0)
    alto, bajo = Vector((0.775, -0.115, ZR + 0.06)), Vector((0.735, -0.545, ZR + 0.05))
    # amortiguador y espiral
    pie = k + Vector((-0.035, 0.050, 0.02))
    d = alto - pie
    tubo(pz, [k, pie], 0.026, OXI, "a08c7a", 12)
    tubo(pz, [pie, pie + d * 0.55], 0.024, NEG, "b0a89c", 14)
    tubo(pz, [pie + d * 0.5, alto], 0.010, MET, None, 10)
    a, b = T._marco(d.normalized())
    esp = []
    for i in range(6 * 10 + 1):
        t = i / (6 * 10)
        q = 2 * math.pi * 6 * t
        esp.append(pie + d * (0.36 + 0.60 * t) + (a * math.cos(q) + b * math.sin(q)) * 0.043)
    tubo(pz, esp, 0.0058, OXI, "9c6a48", 6)
    rev(pz, pie + d * 0.36, d, [(0.024, -0.004), (0.052, -0.004), (0.054, 0.003), (0.024, 0.003)], OXI, None, 20)
    # brazo inferior, rótula, semieje con fuelle y manguera de freno
    ro = k + Vector((0.0, -0.075, 0.0))
    tubo(pz, [k, ro], [0.030, 0.020], OXI, "a08c7a", 10)
    bola(pz, ro, 0.026, NEG, None, 12, 7)
    for z in (-0.10, 0.13):
        tubo(pz, [ro, (ro + bajo) / 2 + Vector((0, 0.012, z * 0.45)), bajo + Vector((0, 0, z))], [0.017, 0.021, 0.017], OXI, "a89888", 10)
    f = Vector((0.735, -0.44, ZR + 0.05)) - k
    corrugado(pz, [k, k + f * 0.5], 0.036, NEG, None, 14, 0.010, 0.74)
    tubo(pz, [k + f * 0.4, k + f], 0.013, OXI, None, 10)
    manguera(pz, freno, freno - n * 0.09, alto + Vector((0.05, -0.16, 0.16)), (0.735, -0.24, ZR + 0.12), 0.0060, 14, (0, 0), seg=7)
    # dirección
    tubo(pz, [k + Vector((0, -0.02, 0.0)), k + Vector((-0.03, -0.03, 0.12)), (0.735, -0.47, ZR + 0.21)], 0.0095, OXI, "a89888", 8)


def hueco_rueda(c, giro=62, caida=24, esc=1.0):
    with mover(*c, ry=giro, rz=-(90 - caida), esc=esc):
        hueco("hueco_rueda")


# ------------------------------------------------------------------ radiador suelto
def radiador(pz):
    """Radiador: panal con aletas, tanques de plástico, tapa y mangueras. 0,60 x 0,42 x 0,09. Frente a -Z, salidas a +Z."""
    with detalle(0.6):
        for s in (0, 180):
            with mover(0, 0.206, 0, ry=s):
                cartel(pz, (0, 0, 0.0205), 0.530, 0.306, "panal", None, 0.06)
        # tanques con nervaduras y pestaña engrafada
        for (y0, y1, sig) in ((0.345, 0.396, 1), (0.018, 0.066, -1)):
            with mover(0, 0, 0, ry=90):
                extruir(pz, redondeo(0.066, y1 - y0, 0.019, 4, 0, (y0 + y1) / 2), -0.284, 0.284, NEG, None, 0.008, 2)
            yb = y0 if sig > 0 else y1
            caja(pz, (0, yb + sig * 0.004, 0), (0.590, 0.014, 0.080), MET, "a8a498", 0.003, 0.05)
            for k in range(34):
                x = -0.2805 + k * 0.017
                for z in (-0.0412, 0.0412):
                    caja(pz, (x, yb + sig * 0.007, z), (0.0095, 0.018, 0.0035), MET, "a8a498", 0.0008)
            for k in range(13):
                x = -0.258 + k * 0.043
                with mover(x, 0, 0, ry=90):
                    extruir(pz, redondeo(0.073, y1 - y0 + 0.006, 0.021, 3, 0, (y0 + y1) / 2 + sig * 0.0005), -0.002, 0.002, NEG, None, 0.0008)
        # laterales de chapa y soportes
        for s in (-1, 1):
            caja(pz, (s * 0.2745, 0.206, 0), (0.017, 0.290, 0.058), OXI, "c8b8a8", 0.003, 0.05)
            caja(pz, (s * 0.2845, 0.206, 0), (0.004, 0.290, 0.030), MET, "9c958a", 0.001, 0.05)
            for y in (0.115, 0.300):
                caja(pz, (s * 0.2885, y, -0.030), (0.022, 0.044, 0.005), MET, "9c958a", 0.0015)
                perno(pz, (s * 0.292, y, -0.0325), (0, 0, -1), 0.0062)
            rev(pz, (s * 0.21, 0.0, 0), "y", [(0, 0), (0.011, 0), (0.013, 0.004), (0.013, 0.020)], NEG, None, 14)       # tetones
        # tapa a presión
        with mover(-0.165, 0.394, 0):
            rev(pz, (0, 0, 0), "y", [(0.021, -0.006), (0.021, 0.010), (0.0245, 0.011), (0.0245, 0.0135)], MET, "b0a898", 20)
            rev(pz, (0, 0.013, 0), "y", [(0.0245, 0), (0.0275, 0.001), (0.0275, 0.0075), (0.024, 0.0095), (0.013, 0.0095), (0.012, 0.013), (0, 0.013)], MET, "b8b2a4", 22)
            for s in (-1, 1):
                caja(pz, (s * 0.030, 0.017, 0), (0.016, 0.008, 0.018), MET, "b8b2a4", 0.002)
        with para_leer(0.060, 0.3995, 0):
            caja(pz, (0, 0, -0.002), (0.118, 0.050, 0.004), PLA, "3a6a48", 0.001)
            cartel(pz, (0, 0, 0.0004), 0.112, 0.044, "refri")
        # salida de arriba con la manguera corta y salida de abajo
        rev(pz, (0.20, 0.374, 0.026), "z", [(0.026, 0), (0.024, 0.008), (0.0175, 0.010), (0.0175, 0.030)], NEG, None, 16)
        manguera(pz, (0.20, 0.374, 0.040), (0.20, 0.374, 0.075), (0.20, 0.372, 0.085), (0.20, 0.362, 0.118), 0.0205, 10, (1, 0), (0, 1), seg=16)
        rev(pz, (-0.20, 0.043, 0.026), "z", [(0.026, 0), (0.024, 0.008), (0.0175, 0.010), (0.0175, 0.036), (0.0190, 0.038), (0.0190, 0.042), (0.013, 0.042), (0.012, 0.034), (0, 0.034)], NEG, None, 18)
        # purga y chorreado de sarro
        tubo(pz, [(0.255, 0.030, 0.030), (0.255, 0.030, 0.050)], 0.007, PLA, "b5401f", 8)
        for (x, y) in ((-0.17, 0.345), (0.19, 0.350), (-0.19, 0.063)):
            for k in range(7):
                bola(pz, (x + rng.uniform(-0.022, 0.022), y + rng.uniform(-0.005, 0.004), 0.0425), rng.uniform(0.002, 0.005), PLA, rng.choice(("c8dcc0", "a8cca8", "d8d6c4")), 6, 4)


# ------------------------------------------------------------------ exportar
def sacar_invisibles(pz, abajo=-0.12, n=70):
    """Quita las caras que no se ven desde ningún lado de arriba o de los costados (interiores, apoyos, lo tapado)."""
    arbol = T.BVHTree.FromPolygons(pz.v, [f[0] for f in pz.f])
    dirs = []
    for i in range(n):
        y = 1 - (1 - abajo) * (i + 0.5) / n
        a, q = i * 2.399963, math.sqrt(max(0, 1 - y * y))
        dirs.append(Vector((q * math.cos(a), y, q * math.sin(a))))
    dirs.sort(key=lambda d: d.z - d.y)                   # primero las de la cámara
    quedan = []
    for f in pz.f:
        p = [pz.v[i] for i in f[0]]
        nor = Vector()
        for k in range(1, len(p) - 1):
            nor += (p[k] - p[0]).cross(p[k + 1] - p[0])
        if nor.length < 1e-12:
            continue
        nor.normalize()
        c = sum(p, Vector()) / len(p)
        puntos = [c] + [c + (w - c) * 0.95 for w in p]
        visto = False
        for d in dirs:
            if d.dot(nor) < 0.02:
                continue
            for q in puntos:
                o, libre = q + nor * 0.0002, True
                for _ in range(6):
                    g = arbol.ray_cast(o, d, 4.0)
                    if g[0] is None:
                        break
                    if g[1].dot(d) > 0:                  # la cámara le vería la cara de frente: tapa
                        libre = False
                        break
                    o = g[0] + d * 0.0003
                if libre:
                    visto = True
                    break
            if visto:
                break
        if visto:
            quedan.append(f)
    print("INVISIBLES", pz.nombre, len(pz.f) - len(quedan), "de", len(pz.f))
    pz.f = quedan


def exportar(clave, alcance, mugre, fuerza=0.60, alza=ALZA, rayos=20, suelo=False):
    """Arma con el taller y después baja todo a su altura y agrega los Empty con giro y escala."""
    if alza:
        for pz in T.PIEZAS.values():
            sacar_invisibles(pz)
    T.armar(clave, alcance, mugre, fuerza, rayos, suelo)
    ruta = os.path.join(T.SALIDA, clave + ".glb")
    d = open(ruta, "rb").read()
    lj = struct.unpack("<I", d[12:16])[0]
    j, resto = json.loads(d[20:20 + lj]), d[20 + lj:]
    for n in j["nodes"]:
        if "mesh" in n:
            n.pop("translation", None)
    for (nom, m) in HUECOS:
        p, q, e = m.decompose()
        nodo = {"name": nom, "translation": [round(p.x, 5), round(p.y - alza, 5), round(p.z, 5)],
                "rotation": [round(k, 6) for k in (q.x, q.y, q.z, q.w)], "scale": [round(e.x, 5)] * 3}
        j["nodes"].append(nodo)
        j["scenes"][0]["nodes"].append(len(j["nodes"]) - 1)
        g = [math.degrees(a) for a in q.to_euler("YXZ")]
        print("HUECO %-14s pos=(%.3f, %.3f, %.3f) giro=(%.0f, %.0f, %.0f) escala=%.2f" % (nom, *nodo["translation"], *g, e.x))
    b = json.dumps(j, separators=(",", ":")).encode()
    b += b" " * (-len(b) % 4)
    open(ruta, "wb").write(struct.pack("<4sII", b"glTF", 2, 20 + len(b) + len(resto)) + struct.pack("<I4s", len(b), b"JSON") + b + resto)
    HUECOS.clear()
