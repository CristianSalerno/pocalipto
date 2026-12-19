# El cuerpo de Guido por código, con las medidas sacadas de la hoja (1,78 m hasta la punta del pelo).
# Piel (brazos y piernas), remera, short cargo, medias, zapatillas y reloj, cada uno su objeto.
import math
import os
import sys

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import comun as C  # noqa: E402

# --- Medidas (metros). Su izquierda = +X, frente = -Y. ---
# Anillos del tronco: (z, medio ancho, frente, espalda)
TRONCO = [
    (0.80, 0.232, 0.175, 0.19),
    (0.88, 0.248, 0.24, 0.18),
    (0.96, 0.256, 0.285, 0.165),
    (1.04, 0.255, 0.29, 0.155),
    (1.12, 0.245, 0.255, 0.15),
    (1.20, 0.228, 0.2, 0.148),
    (1.28, 0.214, 0.165, 0.148),
    (1.36, 0.196, 0.14, 0.14),
    (1.43, 0.168, 0.115, 0.12),
    (1.47, 0.125, 0.09, 0.1),
    (1.50, 0.095, 0.075, 0.085),
]
HOMBRO = Vector((0.205, 0.01, 1.35))
CODO = Vector((0.37, 0.02, 1.10))
MUNECA = Vector((0.415, -0.01, 0.86))
CADERA = Vector((0.125, 0.0, 0.86))
RODILLA = Vector((0.165, -0.01, 0.425))
TOBILLO = Vector((0.19, 0.045, 0.105))
DOBLADILLO = 0.905     # fin de la remera
MANGA = 0.62           # la manga llega hasta el 62 % del brazo (hombro → codo)
SHORT_BAJO = 0.49      # fin del short (altura)


def espejar(v, s):
    return Vector((v.x * s, v.y, v.z))


def anillo_superelipse(z, a, f, b, n=40, e=2.1):
    pts = []
    for k in range(n):
        t = 2 * math.pi * k / n
        c, s = math.cos(t), math.sin(t)
        x = a * math.copysign(abs(c) ** (2 / e), c)
        prof = f if s < 0 else b
        y = prof * math.copysign(abs(s) ** (2 / e), s)
        pts.append(Vector((x, y, z)))
    return pts


def loft(bm, anillos):
    tmp = bmesh.new()
    vs = [[tmp.verts.new(p) for p in an] for an in anillos]
    n = len(anillos[0])
    for i in range(len(vs) - 1):
        for k in range(n):
            tmp.faces.new((vs[i][k], vs[i][(k + 1) % n], vs[i + 1][(k + 1) % n], vs[i + 1][k]))
    tmp.faces.new(list(reversed(vs[0])))
    tmp.faces.new(vs[-1])
    bmesh.ops.recalc_face_normals(tmp, faces=tmp.faces)
    C._sumar(bm, tmp)


def miembro(bm, a, b, ra, rb, rm=None, seg=20, n=8):
    pts, rs = [], []
    for i in range(n + 1):
        t = i / n
        pts.append(a.lerp(b, t))
        r = ra + (rb - ra) * t
        if rm:
            r += (rm - (ra + rb) / 2) * math.sin(math.pi * t)
        rs.append(r)
    C.tubo(bm, pts, rs, seg)
    C.elipsoide(bm, a, (ra, ra, ra), seg, 10)
    C.elipsoide(bm, b, (rb, rb, rb), seg, 10)


def tronco_bm(extra=0.0):
    bm = bmesh.new()
    loft(bm, [anillo_superelipse(z, a + extra, f + extra, b + extra) for z, a, f, b in TRONCO])
    # panzota redonda que cae sobre el short
    C.elipsoide(bm, (0, -0.1, 0.99), (0.235 + extra, 0.2 + extra, 0.19 + extra), 32, 20)
    C.elipsoide(bm, (0, -0.15, 0.92), (0.19 + extra, 0.15 + extra, 0.12 + extra), 28, 16)  # la parte que cuelga
    # pecho blando y caído (sin esquinas)
    for s in (-1, 1):
        C.elipsoide(bm, (s * 0.09, -0.07, 1.24), (0.1 + extra, 0.08 + extra, 0.075 + extra), 20, 12)
    return bm


def medio_ancho(z):
    import numpy as np
    return float(np.interp(z, [t[0] for t in TRONCO], [t[1] for t in TRONCO])) + 0.012


def altura_dobladillo(p):
    return DOBLADILLO - 0.045 * min(1.0, max(0.0, -p.y) / 0.25) + 0.003 * math.sin(p.x * 18)


def relajar_borde(bm, proyectar, vueltas=10):
    """Deja liso un borde cortado por vértices: lleva el borde a la línea del corte (proyectar), lo alisa a lo
    largo y relaja las dos filas de tela de al lado para que no queden dientes de serrucho."""
    borde = [v for v in bm.verts if v.is_boundary]
    bset = set(borde)
    fila1 = {e.other_vert(v) for v in borde for e in v.link_edges} - bset
    fila2 = {e.other_vert(v) for v in fila1 for e in v.link_edges} - bset - fila1
    cerca = list(fila1 | fila2)
    for _ in range(vueltas):
        for v in borde:
            proyectar(v)
        nuevos = {}
        for v in borde:
            vec = [e.other_vert(v) for e in v.link_edges if e.is_boundary]
            if len(vec) == 2:
                nuevos[v] = v.co * 0.5 + (vec[0].co + vec[1].co) * 0.25
        for v in cerca:
            vec = [e.other_vert(v).co for e in v.link_edges]
            if vec:
                m = sum(vec, Vector()) / len(vec)
                nuevos[v] = v.co * 0.4 + m * 0.6
        for v, p in nuevos.items():
            v.co = p
    for v in borde:
        proyectar(v)


def lazos_de_borde(bm):
    """Recorre los bordes abiertos y devuelve cada lazo como lista de puntos en orden."""
    libres = {e for e in bm.edges if e.is_boundary}
    lazos = []
    while libres:
        e = libres.pop()
        v0, v = e.verts
        lazo = [v0.co.copy(), v.co.copy()]
        previa = e
        while True:
            sig = [x for x in v.link_edges if x in libres]
            if not sig:
                break
            previa = sig[0]
            libres.discard(previa)
            v = previa.other_vert(v)
            if v == v0:
                break
            lazo.append(v.co.copy())
        if len(lazo) > 12:
            lazos.append(lazo)
    return lazos


def dobladillo(o, lazos, radio=0.0045):
    """Costura enrollada sobre cada borde (tapa el corte y se ve como un dobladillo de verdad)."""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    for lazo in lazos:
        pts = lazo[::2] + [lazo[0]]
        C.tubo(bm, pts, [(radio, radio * 0.8)] * len(pts), 8, tapas=False)
    bm.to_mesh(o.data)
    bm.free()


def bordes_limpios(bm):
    def proyectar(v):
        p = v.co
        if p.z < 1.05 and abs(p.x) < 0.3:
            p.z = altura_dobladillo(p)
            return
        for s in (-1, 1):
            h, c = espejar(HOMBRO, s), espejar(CODO, s)
            eje = (c - h).normalized()
            prog = (p - h).dot(eje)
            if abs(p.x) > medio_ancho(p.z) and p.z < 1.4 and abs(prog - (c - h).length * MANGA) < 0.04:
                v.co = p + eje * ((c - h).length * MANGA - 0.005 - prog)
                return
    relajar_borde(bm, proyectar)


def _dist_linea(p, pts):
    mejor = 1e9
    for a, b in zip(pts, pts[1:]):
        ab = (b[0] - a[0], b[1] - a[1])
        l2 = ab[0] ** 2 + ab[1] ** 2
        t = 0 if l2 == 0 else max(0, min(1, ((p[0] - a[0]) * ab[0] + (p[1] - a[1]) * ab[1]) / l2))
        q = (a[0] + ab[0] * t, a[1] + ab[1] * t)
        mejor = min(mejor, math.hypot(p[0] - q[0], p[1] - q[1]))
    return mejor


def pliegues(o, lineas, ruido=0.0025, escala=22):
    """Esculpe pliegues de tela: cada línea (vista, puntos 2D, alto, ancho) sube (o hunde, si alto<0) la
    superficie a lo largo de la línea. vista: frente/atras usan (|x|, z); costado usa (y, z). Más un ruido suave."""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bm.normal_update()
    for v in bm.verts:
        p, n = v.co, v.normal
        d = 0.0
        for vista, pts, alto, ancho in lineas:
            centro = min(1.0, max(0.0, (abs(p.x) - 0.012) / 0.025))   # en el medio no (ahí se juntan los dos lados)
            if vista == "frente":
                peso, q = centro * max(0.0, -n.y - 0.15) / 0.85, (abs(p.x), p.z)
            elif vista == "atras":
                peso, q = centro * max(0.0, n.y - 0.15) / 0.85, (abs(p.x), p.z)
            else:
                peso, q = max(0.0, abs(n.x) - 0.3) / 0.7, (p.y, p.z)
            if peso <= 0:
                continue
            dist = _dist_linea(q, pts)
            if dist < ancho * 3:
                d += alto * peso * math.exp(-(dist / ancho) ** 2)
        if ruido:
            d += ruido * (C.ruido(p, escala) - 0.5) * 2
        v.co = p + n * d
    bm.to_mesh(o.data)
    bm.free()


PLIEGUES_REMERA = [
    ("frente", [(0.2, 1.3), (0.14, 1.2), (0.08, 1.12)], 0.0102, 0.011),
    ("frente", [(0.215, 1.265), (0.155, 1.17), (0.095, 1.085)], -0.0068, 0.01),
    ("frente", [(0.17, 1.185), (0.09, 1.155), (0.02, 1.145)], 0.0085, 0.01),
    ("frente", [(0.2, 1.05), (0.12, 1.0), (0.04, 0.985)], 0.0051, 0.012),
    ("frente", [(0.17, 0.94), (0.05, 0.925)], 0.0068, 0.009),
    ("atras", [(0.21, 1.05), (0.1, 1.02), (0.0, 1.01)], 0.0102, 0.011),
    ("atras", [(0.21, 0.975), (0.08, 0.955)], 0.0068, 0.009),
    ("atras", [(0.2, 1.3), (0.15, 1.2)], 0.0068, 0.012),
    ("costado", [(-0.1, 1.12), (0.0, 1.1), (0.1, 1.12)], 0.0102, 0.011),
    ("costado", [(-0.12, 1.02), (0.05, 1.0)], 0.0068, 0.01),
    ("costado", [(-0.08, 1.2), (0.06, 1.17)], 0.0068, 0.01),
]

PLIEGUES_SHORT = [
    ("frente", [(0.02, 0.8), (0.07, 0.7), (0.1, 0.62)], 0.0102, 0.011),
    ("frente", [(0.035, 0.755), (0.065, 0.68)], -0.0068, 0.008),
    ("frente", [(0.07, 0.535), (0.2, 0.545)], 0.0068, 0.008),
    ("frente", [(0.12, 0.86), (0.2, 0.84)], 0.0068, 0.01),
    ("atras", [(0.03, 0.78), (0.1, 0.69)], 0.0085, 0.011),
    ("atras", [(0.08, 0.56), (0.2, 0.55)], 0.0068, 0.008),
    ("costado", [(-0.07, 0.78), (-0.05, 0.6)], 0.0068, 0.009),
    ("costado", [(0.06, 0.8), (0.07, 0.62)], 0.0068, 0.009),
]


def remera(col):
    bm = tronco_bm(0.012)
    for s in (-1, 1):
        h, c = espejar(HOMBRO, s), espejar(CODO, s)
        fin = h.lerp(c, MANGA)
        miembro(bm, h + Vector((s * -0.02, 0, -0.01)), fin, 0.1, 0.092, seg=24, n=6)  # manga
    o = C.obj_de_bm("remera", bm, coleccion=col)
    C.fundir(o, voxel=0.007, suave=16, factor=0.7)
    pliegues(o, PLIEGUES_REMERA)
    # cortes: dobladillo, cuello y fin de las mangas (queda una cáscara con borde)
    bm = bmesh.new()
    bm.from_mesh(o.data)
    borrar = []
    for v in bm.verts:
        p = v.co
        if p.z < DOBLADILLO - 0.045 * min(1.0, max(0.0, -p.y) / 0.25) + 0.004 * math.sin(p.x * 25) and abs(p.x) < 0.3:
            borrar.append(v)
            continue
        if p.z > 1.45 and (p.x / 0.104) ** 2 + ((p.y - 0.014) / 0.1) ** 2 < 1:
            borrar.append(v)
            continue
        for s in (-1, 1):
            h, c = espejar(HOMBRO, s), espejar(CODO, s)
            eje = (c - h).normalized()
            prog = (p - h).dot(eje)
            lejos = ((p - h) - eje * prog).length
            if prog > (c - h).length * MANGA - 0.005 and lejos < 0.11 and abs(p.x) > medio_ancho(p.z) + 0.012:
                borrar.append(v)
                break
    bmesh.ops.delete(bm, geom=list(set(borrar)), context="VERTS")
    bordes_limpios(bm)
    lazos = [l for l in lazos_de_borde(bm) if min(p.z for p in l) < 1.4]   # dobladillo y mangas (no el cuello)
    bm.to_mesh(o.data)
    bm.free()
    C.aplicar(o, "SOLIDIFY", thickness=0.006, offset=-1, solidify_mode="NON_MANIFOLD", nonmanifold_boundary_mode="FLAT", nonmanifold_thickness_mode="CONSTRAINTS")
    dobladillo(o, lazos)
    o.data.materials.append(C.material("remera"))
    C.suavizar_sombreado(o)
    return o


def short(col):
    bm = bmesh.new()
    extra = {0.80: (0.02, 0.014, 0.022), 0.88: (0.006, 0.004, 0.004), 0.96: (0.002, 0.0, 0.004)}
    loft(bm, [anillo_superelipse(z, a + extra[z][0], f + extra[z][1], b + extra[z][2]) for z, a, f, b in TRONCO[:3]])
    for s in (-1, 1):
        c = espejar(CADERA, s)
        r = espejar(RODILLA, s)
        fin = c.lerp(r, (c.z - SHORT_BAJO + 0.03) / (c.z - r.z))
        miembro(bm, c + Vector((0, 0, 0.02)), fin + Vector((s * 0.008, 0, 0)), 0.135, 0.127, seg=24, n=6)
    # la cola: rellena el pliegue entre las dos piernas del short (si no, la tela hace una aleta)
    C.elipsoide(bm, (0, 0.1, 0.79), (0.12, 0.1, 0.085), 24, 14)
    C.elipsoide(bm, (0, -0.02, 0.76), (0.09, 0.1, 0.06), 20, 12)
    o = C.obj_de_bm("short", bm, coleccion=col)
    C.fundir(o, voxel=0.007, suave=10, factor=0.6)
    pliegues(o, PLIEGUES_SHORT, ruido=0.003, escala=18)
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bajo = lambda p: SHORT_BAJO + 0.004 * math.sin(p.x * 40)
    borrar = [v for v in bm.verts if v.co.z < bajo(v.co) or v.co.z > 0.95]
    bmesh.ops.delete(bm, geom=borrar, context="VERTS")
    def proyectar_short(v):
        v.co.z = bajo(v.co) if v.co.z < 0.75 else 0.95
    relajar_borde(bm, proyectar_short)
    lazos = [l for l in lazos_de_borde(bm) if max(p.z for p in l) < 0.7]
    bm.to_mesh(o.data)
    bm.free()
    C.aplicar(o, "SOLIDIFY", thickness=0.006, offset=-1, solidify_mode="NON_MANIFOLD", nonmanifold_boundary_mode="FLAT", nonmanifold_thickness_mode="CONSTRAINTS")
    dobladillo(o, lazos, 0.005)
    o.data.materials.append(C.material("short"))
    C.suavizar_sombreado(o)
    piezas = [o]
    # bolsillos cargo pegados al costado del muslo (abultados) y bolsillos de atrás, cada uno con su tapa
    bvh = C.arbol(o)
    for s in (-1, 1):
        bol = C.parche(bvh, f"bolsillo_cargo_{s}", "short", col,
                       lambda u, v, s=s: (s * 0.7, -0.075 + 0.15 * u, 0.555 + 0.145 * v), (-s, 0, 0),
                       lambda u, v: C.bulto(u, v, 0.022), nu=14, nv=14, grosor=0.006)
        piezas.append(bol)
        b2 = C.arbol_union([o, bol])
        piezas.append(C.parche(b2, f"tapa_cargo_{s}", "short_osc", col,
                               lambda u, v, s=s: (s * 0.7, -0.082 + 0.164 * u, 0.668 + 0.05 * v), (-s, 0, 0),
                               lambda u, v: 0.0, nu=14, nv=5, grosor=0.006, extra=0.003))
        bol = C.parche(bvh, f"bolsillo_atras_{s}", "short", col,
                       lambda u, v, s=s: (s * (0.055 + 0.11 * u), 1.0, 0.725 + 0.11 * v), (0, -1, 0),
                       lambda u, v: C.bulto(u, v, 0.008), nu=12, nv=10, grosor=0.005)
        piezas.append(bol)
        b2 = C.arbol_union([o, bol])
        piezas.append(C.parche(b2, f"tapa_atras_{s}", "short_osc", col,
                               lambda u, v, s=s: (s * (0.05 + 0.12 * u), 1.0, 0.81 + 0.035 * v), (0, -1, 0),
                               lambda u, v: 0.0, nu=12, nv=4, grosor=0.005, extra=0.003))
    # cordón de la cintura que asoma bajo la panza
    bm = bmesh.new()
    for s in (-1, 1):
        C.tubo(bm, [(s * 0.02, -0.215, 0.885), (s * 0.026, -0.222, 0.84), (s * 0.03, -0.218, 0.8)], [0.004, 0.004, 0.003], 8)
    o = C.obj_de_bm("cordon_short", bm, "cordon", col)
    piezas.append(o)
    return piezas


def piel(col):
    bm = bmesh.new()
    for s in (-1, 1):
        h, c, m = espejar(HOMBRO, s), espejar(CODO, s), espejar(MUNECA, s)
        miembro(bm, h.lerp(c, 0.35), c, 0.076, 0.066, 0.08, seg=22)      # brazo gordo (arranca dentro de la manga)
        C.tubo(bm, [c.lerp(m, t) for t in (0, 0.15, 0.3, 0.45, 0.6, 0.75, 0.88, 1.0)],
               [0.067, 0.075, 0.075, 0.07, 0.061, 0.05, 0.043, 0.039], 22)   # antebrazo gordo que afina a la muñeca
        C.elipsoide(bm, c, (0.067, 0.067, 0.067), 22, 10)
        ca, ro, to = espejar(CADERA, s), espejar(RODILLA, s), espejar(TOBILLO, s)
        miembro(bm, ca + Vector((0, 0, -0.1)), ro, 0.11, 0.075, 0.105, seg=24)  # muslo
        pant = ro.lerp(to, 0.35) + Vector((0, 0.03, 0))
        miembro(bm, ro, pant, 0.076, 0.078, 0.084, seg=24)   # gemelo
        miembro(bm, pant, to, 0.074, 0.045, seg=24)
        # rótula marcada adelante y abajo, y el gordito de arriba de la rodilla
        C.elipsoide(bm, ro + Vector((s * -0.004, -0.058, 0.0)), (0.036, 0.026, 0.042), 16, 10)
        C.elipsoide(bm, ro + Vector((s * -0.03, -0.035, 0.055)), (0.05, 0.04, 0.045), 16, 10)
        # panza del gemelo atrás (más hacia adentro) y tobillos con huesitos
        C.elipsoide(bm, ro.lerp(to, 0.3) + Vector((s * -0.01, 0.045, 0.0)), (0.062, 0.05, 0.085), 18, 12)
        C.elipsoide(bm, to + Vector((s * 0.03, 0.0, 0.0)), (0.016, 0.02, 0.02), 10, 8)
        C.elipsoide(bm, to + Vector((s * -0.028, -0.004, 0.008)), (0.016, 0.02, 0.02), 10, 8)
    o = C.obj_de_bm("piel", bm, coleccion=col)
    C.fundir(o, voxel=0.006, suave=8, factor=0.6)
    o.data.materials.append(C.material("piel"))
    return o


def manos(col):
    """Manos regordetas medio cerradas, colgando (palma hacia el muslo)."""
    bm = bmesh.new()
    for s in (-1, 1):
        m = espejar(MUNECA, s)
        abajo = Vector((s * 0.02, -0.01, -1)).normalized()
        afuera = Vector((s, 0, 0))
        adelante = Vector((0, -1, 0))
        palma = m + abajo * 0.05
        C.elipsoide(bm, palma, (0.024, 0.048, 0.055), 18, 12)
        for k in range(4):  # dedos un poco doblados hacia adentro
            y = -0.032 + k * 0.021
            base = palma + adelante * -y + abajo * 0.045
            mid = base + abajo * 0.035 - afuera * 0.006
            tip = mid + abajo * 0.022 - afuera * 0.018
            r = 0.0115 if k not in (3,) else 0.0095
            C.tubo(bm, [base, mid, tip], [r, r * 0.95, r * 0.8], 12)
            C.elipsoide(bm, tip, (r * 0.8,) * 3, 10, 8)
        pulgar0 = palma + adelante * 0.035 - afuera * 0.005
        pulgar1 = pulgar0 + adelante * 0.022 + abajo * 0.03 - afuera * 0.012
        pulgar2 = pulgar1 + abajo * 0.022 - afuera * 0.01
        C.tubo(bm, [pulgar0, pulgar1, pulgar2], [0.015, 0.012, 0.01], 12)
        C.elipsoide(bm, pulgar2, (0.01,) * 3, 10, 8)
    for v in bm.verts:
        s = 1 if v.co.x > 0 else -1
        m = espejar(MUNECA, s)
        v.co = m + (v.co - m) * 1.38
    o = C.obj_de_bm("manos", bm, coleccion=col)
    C.fundir(o, voxel=0.0035, suave=4, factor=0.5)
    o.data.materials.append(C.material("piel"))
    return o


# Perfil de la zapatilla de trekking, del talón (t=0) a la punta (t=1): (t, medio ancho, alto)
HORMA = [(0.0, 0.03, 0.085), (0.04, 0.045, 0.115), (0.12, 0.052, 0.13), (0.25, 0.055, 0.128), (0.38, 0.058, 0.112),
         (0.52, 0.06, 0.1), (0.66, 0.06, 0.088), (0.78, 0.058, 0.077), (0.88, 0.053, 0.066), (0.95, 0.042, 0.056),
         (1.0, 0.02, 0.04)]
LARGO_ZAPA = 0.3


def zapa_punto(s, t, x, z):
    """Punto de la zapatilla del lado s en coordenadas de la horma (t a lo largo, x al costado, z alto)."""
    to = espejar(TOBILLO, s)
    giro = Euler((0, 0, s * 0.1)).to_matrix()
    talon = Vector((to.x, to.y + 0.075, 0.0))
    return talon + giro @ Vector((x, -t * LARGO_ZAPA, z))


def loft_horma(bm, s, ensanche=0.0, z0=0.0, alto=None, e_abajo=3.4, n_t=40, t0=0.0, t1=1.0):
    import numpy as np
    tp = [h[0] for h in HORMA]
    anillos = []
    for t in np.linspace(t0, t1, n_t):
        w = float(np.interp(t, tp, [h[1] for h in HORMA])) + ensanche
        h = min(alto, float(np.interp(t, tp, [h[2] for h in HORMA])) - z0) if alto else float(np.interp(t, tp, [h[2] for h in HORMA])) - z0
        an = []
        for k in range(40):
            a = 2 * math.pi * k / 40
            c, sn = math.cos(a), math.sin(a)
            x = w * math.copysign(abs(c) ** (2 / 2.8), c)
            z = z0 + h / 2 + h / 2 * math.copysign(abs(sn) ** (2 / (e_abajo if sn < 0 else 2.2)), sn)
            an.append(zapa_punto(s, t, x, z))
        anillos.append(an)
    loft(bm, anillos)


def medias_y_zapatillas(col):
    bm = bmesh.new()
    for s in (-1, 1):
        to, ro = espejar(TOBILLO, s), espejar(RODILLA, s)
        pant = ro.lerp(to, 0.35) + Vector((0, 0.03, 0))
        pts, rs = [], []
        for z in (0.05, 0.1, 0.14, 0.18, 0.195):
            t = (pant.z - z) / (pant.z - to.z)
            q = pant.lerp(to, t)
            r = 0.08 + (0.048 - 0.08) * t
            pts.append(q)
            rs.append(max(r, 0.05) + (0.0075 if z > 0.185 else 0.0055))
        C.tubo(bm, pts, rs, 28)
    medias = C.obj_de_bm("medias", bm, "media", col)
    C.aplicar(medias, "SUBSURF", levels=1)
    C.suavizar_sombreado(medias)
    piezas = [medias]
    # capellada (cuero/tela), suela gruesa abajo
    bz, bs = bmesh.new(), bmesh.new()
    for s in (-1, 1):
        loft_horma(bz, s, z0=0.022)
        loft_horma(bs, s, ensanche=0.006, z0=0.0, alto=0.034, e_abajo=6)
    zap = C.obj_de_bm("zapatillas", bz, "zapa", col)
    C.aplicar(zap, "SUBSURF", levels=2)
    C.suavizar_sombreado(zap)
    suela = C.obj_de_bm("suelas", bs, "suela", col)
    C.aplicar(suela, "SUBSURF", levels=1)
    C.suavizar_sombreado(suela)
    piezas += [zap, suela]
    # puntera de goma y refuerzo del talón: cáscaras con la forma de la horma, un poco más anchas
    bg = bmesh.new()
    for s in (-1, 1):
        loft_horma(bg, s, ensanche=0.003, z0=0.02, alto=0.042, n_t=16, t0=0.8, t1=1.0)
        loft_horma(bg, s, ensanche=0.003, z0=0.02, alto=0.058, n_t=14, t0=0.0, t1=0.17)
    goma = C.obj_de_bm("punteras", bg, "zapa_osc", col)
    C.aplicar(goma, "SUBSURF", levels=2)
    C.suavizar_sombreado(goma)
    piezas.append(goma)
    bvh = C.arbol(zap)
    bc, bl, bf = bmesh.new(), bmesh.new(), bmesh.new()
    for s in (-1, 1):
        giro = Euler((0, 0, s * 0.1)).to_matrix()
        adelante = giro @ Vector((0, -1, 0))
        # lengüeta: almohadita sobre el empeine
        piezas.append(C.parche(bvh, f"lengueta_{s}", "zapa_osc", col,
                               lambda u, v, s=s: zapa_punto(s, 0.26 + 0.2 * v, -0.026 + 0.052 * u, 0.5), Vector((0, 0, -1)),
                               lambda u, v: C.bulto(u, v, 0.006, 0.3), nu=8, nv=10, grosor=0.004, extra=0.002))
        # cuello acolchado alrededor del tobillo y tirita del talón
        pts = []
        for k in range(25):
            a = 2 * math.pi * k / 24
            pts.append(zapa_punto(s, 0.19 + 0.1 * math.cos(a), 0.052 * math.sin(a), 0.124 - 0.006 * math.cos(a)))
        C.tubo(bc, pts, [0.009] * 25, 10, tapas=False)
        # cordones en X sobre la lengüeta
        for k in range(4):
            t0, t1 = 0.33 + k * 0.045, 0.33 + (k + 1) * 0.045
            for sx in (-1, 1):
                pts, nrs = [], []
                for j in range(5):
                    u = j / 4
                    q = zapa_punto(s, t0 + (t1 - t0) * u, sx * 0.03 * (1 - 2 * u), 0.5)
                    p, nr = C.rayo(bvh, q, Vector((0, 0, -1)))
                    if p is not None:
                        pts.append(p + nr * 0.009)
                        nrs.append(nr)
                if len(pts) > 2:
                    C.cinta(bl, pts, nrs, 0.006, 0.004)
        # tres franjas en diagonal al costado de afuera y una al de adentro
        for lado in (s, -s):
            for k in range(3 if lado == s else 2):
                pts, nrs = [], []
                for j in range(8):
                    u = j / 7
                    q = zapa_punto(s, 0.2 + k * 0.08 + u * 0.2, lado * 0.25, 0.03 + u * 0.065)
                    p, nr = C.rayo(bvh, q, Vector((-lado, 0, 0)))
                    if p is not None:
                        pts.append(p + nr * 0.002)
                        nrs.append(nr)
                if len(pts) > 2:
                    C.cinta(bf, pts, nrs, 0.02, 0.003)
    o = C.obj_de_bm("cuello_zapa", bc, "zapa_osc", col)
    C.suavizar_sombreado(o)
    piezas.append(o)
    o = C.obj_de_bm("cordones", bl, "cordon", col)
    C.suavizar_sombreado(o)
    piezas.append(o)
    o = C.obj_de_bm("franjas", bf, "cordon", col)
    C.suavizar_sombreado(o)
    piezas.append(o)
    return piezas


def reloj(col):
    """Reloj digital negro en la muñeca izquierda: correa ajustada y caja con pantalla."""
    mu, co = espejar(MUNECA, 1), espejar(CODO, 1)
    eje = (co - mu).normalized()
    m = mu + eje * 0.024
    bm = bmesh.new()
    C.tubo(bm, [m - eje * 0.011, m + eje * 0.011], [0.0425, 0.0435], 24)
    afuera = Vector((1, 0, 0))
    afuera = (afuera - eje * afuera.dot(eje)).normalized()
    rot = Matrix((eje.cross(afuera), afuera, eje)).transposed()
    C.caja(bm, m + afuera * 0.044, (0.036, 0.012, 0.038), rot, bisel=0.004)
    o = C.obj_de_bm("reloj", bm, "reloj", col)
    C.suavizar_sombreado(o)
    bp = bmesh.new()
    C.caja(bp, m + afuera * 0.0505, (0.026, 0.002, 0.024), rot)
    p = C.obj_de_bm("reloj_pantalla", bp, "reloj_pantalla", col)
    return [o, p]


def estampa(col, rem):
    """Calcomanía de la estampa: copia de las caras de adelante de la remera, despegada 2 mm, con UV plana."""
    x0, x1, z0, z1 = -0.215, 0.215, 0.985, 1.415
    bm = bmesh.new()
    bm.from_mesh(rem.data)
    bm.normal_update()
    quedan = set()
    for f in bm.faces:
        c = f.calc_center_median()
        if f.normal.y < -0.25 and x0 - 0.01 < c.x < x1 + 0.01 and z0 - 0.01 < c.z < z1 + 0.01 and c.y < -0.05:
            quedan.add(f)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f not in quedan], context="FACES")
    for v in bm.verts:
        v.co += v.normal * 0.0022
    uv = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        for l in f.loops:
            l[uv].uv = ((l.vert.co.x - x0) / (x1 - x0), (l.vert.co.z - z0) / (z1 - z0))
    o = C.obj_de_bm("estampa", bm, coleccion=col)
    m = bpy.data.materials.new("estampa")
    m.use_nodes = True
    nt = m.node_tree
    p = nt.nodes["Principled BSDF"]
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(os.path.join(os.path.dirname(os.path.abspath(__file__)), "trabajo", "estampa.png"))
    tex.extension = "CLIP"
    nt.links.new(tex.outputs["Color"], p.inputs["Base Color"])
    nt.links.new(tex.outputs["Alpha"], p.inputs["Alpha"])
    p.inputs["Roughness"].default_value = 0.9
    try:
        m.surface_render_method = "DITHERED"
    except AttributeError:
        m.blend_method = "CLIP"
    o.data.materials.append(m)
    C.suavizar_sombreado(o)
    return o


def construir(col=None):
    col = col or bpy.context.scene.collection
    rem = remera(col)
    import manos as M
    pl = piel(col)
    unas = M.coser(pl, [("izq", espejar(MUNECA, 1), espejar(CODO, 1)), ("der", espejar(MUNECA, -1), espejar(CODO, -1))])
    piezas = [rem, estampa(col, rem), pl] + reloj(col) + unas
    piezas += short(col)
    piezas += medias_y_zapatillas(col)
    ensuciar_ropa()
    return piezas


def suave_paso(x, a, b):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def ensuciar_ropa():
    """Desgaste de días de caminata: manchas en la remera, barro en el short y las zapatillas."""
    obj = bpy.data.objects

    def remera_sucia(p, n):
        a = 0.3 * suave_paso(C.ruido(p, 4), 0.45, 0.9)                        # manchas grandes difusas
        a += 0.22 * suave_paso(C.ruido(p + Vector((3, 1, 2)), 14), 0.68, 0.82)  # alguna manchita
        a += 0.35 * (1 - suave_paso(p.z, 0.88, 0.98))                          # el dobladillo, más sucio
        for s in (-1, 1):                                                       # axilas
            a += 0.35 * math.exp(-((p.x - s * 0.22) ** 2 + (p.z - 1.25) ** 2) / 0.003)
        return a
    C.ensuciar(obj["remera"], "remera", "remera_mancha", remera_sucia)

    def short_sucio(p, n):
        a = 0.7 * suave_paso(C.ruido(p, 6), 0.5, 0.8)
        a += 0.6 * (1 - suave_paso(p.z, 0.5, 0.64)) * C.ruido(p + Vector((1, 2, 3)), 9)
        return a

    def short_gastado(p, n):
        return 0.6 * suave_paso(C.ruido(p + Vector((7, 0, 1)), 10), 0.6, 0.78)
    for o in obj:
        if o.name == "short" or o.name.startswith(("bolsillo_cargo", "bolsillo_atras_", "tapa_cargo", "tapa_atras")):
            base = "short_osc" if o.name.startswith("tapa") else "short"
            C.ensuciar(o, base, "barro", short_sucio, "short_claro", short_gastado)

    def zapa_sucia(p, n):
        return 0.85 * (1 - suave_paso(p.z, 0.03, 0.085)) + 0.35 * suave_paso(C.ruido(p, 20), 0.45, 0.75)
    C.ensuciar(obj["zapatillas"], "zapa", "barro", zapa_sucia)
    C.ensuciar(obj["punteras"], "zapa_osc", "barro", lambda p, n: 0.5 + 0.4 * C.ruido(p, 25))
    C.ensuciar(obj["suelas"], "suela", "barro", lambda p, n: 0.3 + 0.6 * C.ruido(p, 18))


if __name__ == "__main__":
    C.limpiar()
    construir()
    import cabeza
    cabeza.construir()
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(os.path.dirname(os.path.abspath(__file__)), "trabajo", "cuerpo.blend"))
