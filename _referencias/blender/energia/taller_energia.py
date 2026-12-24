# TALLER DE ENERGÍA (22/12/2026): librería para armar gasolineras y objetos por código.
# Todo en coordenadas de GODOT (metros; X derecha, Y arriba, +Z hacia quien mira). B() pasa a Blender.
# Cada pieza junta caras con su material, sus UV y su tinte. Al final se calcula la oclusión por vértice
# (sombra en rincones y mugre cerca del suelo) y se guarda en el color de vértice "Col", que MULTIPLICA el color:
# Godot lo usa solo, sin shader. Las texturas quedan fuera del .glb (assets/energia/texturas), compartidas por todos.
import json
import math
import os
import random
import struct
import sys
from contextlib import contextmanager

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

REPO = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else os.getcwd()
AQUI = os.path.join(REPO, "_referencias", "blender", "energia")
SALIDA = os.path.join(REPO, "assets", "energia")
REG = json.load(open(os.path.join(AQUI, "regiones.json")))

# nombre: (metros que cubre la textura, archivo de color, orm, relieve, extra)
MAT = {
    "pintura_roja": (1.5, "pintura_roja.jpg", "pintura_orm.jpg", "pintura_relieve.jpg"),
    "pintura_crema": (1.5, "pintura_crema.jpg", "pintura_orm.jpg", "pintura_relieve.jpg"),
    "pintura_turquesa": (1.5, "pintura_turquesa.jpg", "pintura_orm.jpg", "pintura_relieve.jpg"),
    "pintura_amarilla": (1.5, "pintura_amarilla.jpg", "pintura_orm.jpg", "pintura_relieve.jpg"),
    "pintura_blanca": (1.5, "pintura_blanca.jpg", "pintura_orm.jpg", "pintura_relieve.jpg"),
    "oxido": (1.2, "oxido.jpg", "oxido_orm.jpg", "oxido_relieve.jpg"),
    "galvanizado": (2.2, "galvanizado.jpg", "galvanizado_orm.jpg", None),
    "metal": (0.9, "metal.jpg", "metal_orm.jpg", None),
    "hormigon": (4.0, "hormigon.jpg", "hormigon_orm.jpg", "hormigon_relieve.jpg"),
    "pared": (4.8, "pared.jpg", "pared_orm.jpg", "pared_relieve.jpg"),
    "madera": (1.2, "madera.jpg", "madera_orm.jpg", "madera_relieve.jpg"),
    "plastico": (0.9, "plastico.jpg", "plastico_orm.jpg", None),
    "azulejo": (1.2, "azulejo.jpg", "azulejo_orm.jpg", None),
    "vidrio": (2.2, "vidrio.png", None, None),
    "celda_solar": (1.0, "celda_solar.jpg", "celda_solar_orm.jpg", None),
    "celda_rota": (1.0, "celda_rota.jpg", "celda_solar_orm.jpg", None),
    "carteles": (1.0, "carteles.jpg", "carteles_orm.jpg", None),
    "etiquetas": (1.0, "etiquetas.jpg", "etiquetas_orm.jpg", None),
    "goma": (1.0, None, None, None),
    "lampara": (1.0, None, None, None),
    "hierba": (1.0, None, None, None),
}
PLANOS = {"goma": ((0.022, 0.021, 0.020), 0.82), "lampara": ((0.85, 0.82, 0.70), 0.35), "hierba": ((0.16, 0.15, 0.045), 0.9)}
FIJOS = {"pared", "azulejo", "hormigon"}      # su dibujo se alinea con el mundo (sin corrimiento al azar)

rng = random.Random(7)
PIEZAS = {}
MARCAS = []
CHOQUES = []
PILA = [Matrix.Identity(4)]
DETALLE = [1.0]
ECONOMIA = [False]                          # estaciones: sin chaflán en lo fino y sin caras tapadas


def reiniciar(semilla=7):
    PIEZAS.clear()
    MARCAS.clear()
    CHOQUES.clear()
    PILA[:] = [Matrix.Identity(4)]
    DETALLE[:] = [1.0]
    rng.seed(semilla)
    bpy.ops.wm.read_factory_settings(use_empty=True)


def B(v):
    """Godot -> Blender (el exportador glTF lo devuelve a Godot tal cual)."""
    return Vector((v[0], -v[2], v[1]))


def lin(h):
    """'RRGGBB' -> color lineal."""
    out = []
    for i in (0, 2, 4):
        c = int(h[i:i + 2], 16) / 255.0
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return tuple(out)


@contextmanager
def mover(x=0, y=0, z=0, ry=0, rx=0, rz=0, esc=1.0):
    """Todo lo de adentro se dibuja corrido y girado (grados; primero rz, luego rx, luego ry)."""
    r = math.radians
    m = (Matrix.Translation((x, y, z)) @ Matrix.Rotation(r(ry), 4, "Y") @ Matrix.Rotation(r(rx), 4, "X")
         @ Matrix.Rotation(r(rz), 4, "Z") @ Matrix.Scale(esc, 4))
    PILA.append(PILA[-1] @ m)
    try:
        yield
    finally:
        PILA.pop()


@contextmanager
def detalle(k):
    """k < 1: texturas más chicas (para objetos de mano)."""
    DETALLE.append(k)
    try:
        yield
    finally:
        DETALLE.pop()


class Pieza:
    def __init__(self, nombre, origen=(0, 0, 0)):
        self.nombre, self.origen = nombre, Vector(origen)
        self.v, self.f = [], []           # f: (índices, material, uvs, tinte)

    def vert(self, p):
        self.v.append(PILA[-1] @ Vector(p))
        return len(self.v) - 1

    def cara(self, idx, mat, uvs, tinte=None):
        self.f.append([list(idx), mat, list(uvs), tinte])

    def orientar(self, desde):
        """Si el trozo quedó dado vuelta (volumen negativo), invierte sus caras."""
        caras = self.f[desde:]
        if not caras:
            return
        c = Vector()
        n = 0
        for f in caras:
            for i in f[0]:
                c += self.v[i]
                n += 1
        c /= n
        vol = 0.0
        for f in caras:
            p = [self.v[i] - c for i in f[0]]
            for k in range(1, len(p) - 1):
                vol += p[0].dot(p[k].cross(p[k + 1]))
        if vol < 0:
            for f in caras:
                f[0].reverse()
                f[2].reverse()


def pieza(nombre, origen=(0, 0, 0)):
    if nombre not in PIEZAS:
        PIEZAS[nombre] = Pieza(nombre, origen)
    return PIEZAS[nombre]


def marca(nombre, p, ry=0):
    m = PILA[-1] @ Matrix.Translation(Vector(p)) @ Matrix.Rotation(math.radians(ry), 4, "Y")
    MARCAS.append((nombre, m.to_translation(), m.to_euler("YXZ").y))


def choque(nombre, c, t):
    """Caja de colisión (Godot la vuelve StaticBody por el final -colonly)."""
    CHOQUES.append((nombre, PILA[-1] @ Matrix.Translation(Vector(c)), Vector(t)))


def _t(tinte):
    return lin(tinte) if isinstance(tinte, str) else tinte


def _esc(mat):
    return MAT[mat][0] * (1.0 if mat in FIJOS else DETALLE[-1])


def _azar(mat):
    if mat in FIJOS:
        return 0.0, 0.0
    if mat == "madera":
        return rng.randrange(8) / 8.0, rng.random()
    return rng.random(), rng.random()


# ------------------------------------------------------------------ piezas básicas
def caja(pz, c, t, mat, tinte=None, bisel=0.008, sub=1.0, veta=None, uv0=None):
    """Caja de tamaño t con chaflán y caras grandes partidas en trozos de 'sub' metros (para la mugre)."""
    c = Vector(c)
    h = [max(k, 1e-4) / 2 for k in t]
    b = min(bisel, min(h) * 0.7)
    if ECONOMIA[0] and (min(t) < 0.05 or max(t) < 0.3):
        b = 0.0
    tinte = _t(tinte)
    e = _esc(mat)
    ou, ov = uv0 or _azar(mat)
    if veta is None:
        veta = max(range(3), key=lambda i: t[i]) if mat in ("madera", "metal") else 1
    elif isinstance(veta, str):
        veta = "xyz".index(veta)
    ini = len(pz.f)
    cortes = []
    for i in range(3):
        a = h[i] - b
        n = max(1, int(math.ceil(2 * a / sub - 1e-6)))
        cortes.append([-a + 2 * a * k / n for k in range(n + 1)])
    cache = {}

    def V(p):
        k = tuple(round(q, 6) for q in p)
        if k not in cache:
            cache[k] = pz.vert(c + Vector(p))
        return cache[k]

    def UV(p, eje):
        w = [p[i] + c[i] for i in range(3)] if mat in FIJOS else p
        otros = [i for i in range(3) if i != eje]
        if veta in otros:
            iv = veta
            iu = [i for i in otros if i != veta][0]
        else:
            iu, iv = (0, 2) if eje == 1 else ((2, 1) if eje == 0 else (0, 1))
        base = 0.075 if mat == "madera" and t[iu] < 0.3 else 0.0
        return ((w[iu] + base) / e + ou, w[iv] / e + ov)

    def cuad(ps, eje):
        pz.cara([V(p) for p in ps], mat, [UV(p, eje) for p in ps], tinte)

    for eje in range(3):
        a, d = [i for i in range(3) if i != eje]
        for s in (-1, 1):
            for i in range(len(cortes[a]) - 1):
                for j in range(len(cortes[d]) - 1):
                    ps = []
                    for (u, w) in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)):
                        p = [0, 0, 0]
                        p[eje], p[a], p[d] = s * h[eje], cortes[a][u], cortes[d][w]
                        ps.append(p)
                    if (s > 0) == (eje == 1):
                        ps.reverse()
                    cuad(ps, eje)
    if b > 1e-5:
        for eje in range(3):              # aristas paralelas a 'eje'
            a, d = [i for i in range(3) if i != eje]
            for sa in (-1, 1):
                for sd in (-1, 1):
                    for k in range(len(cortes[eje]) - 1):
                        z0, z1 = cortes[eje][k], cortes[eje][k + 1]

                        def P(z, fuera_a):
                            p = [0, 0, 0]
                            p[eje] = z
                            p[a] = sa * (h[a] if fuera_a else h[a] - b)
                            p[d] = sd * (h[d] - b if fuera_a else h[d])
                            return p
                        ps = [P(z0, True), P(z1, True), P(z1, False), P(z0, False)]
                        n = (Vector(ps[1]) - Vector(ps[0])).cross(Vector(ps[2]) - Vector(ps[0]))
                        q = Vector((0, 0, 0))
                        q[a], q[d] = sa, sd
                        if n.dot(q) < 0:
                            ps.reverse()
                        cuad(ps, a)
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    ps = [[sx * h[0], sy * (h[1] - b), sz * (h[2] - b)], [sx * (h[0] - b), sy * h[1], sz * (h[2] - b)],
                          [sx * (h[0] - b), sy * (h[1] - b), sz * h[2]]]
                    if sx * sy * sz < 0:
                        ps.reverse()
                    cuad(ps, 0)
    return ini


def _marco(t):
    t = t.normalized()
    ref = Vector((0, 1, 0)) if abs(t.y) < 0.9 else Vector((1, 0, 0))
    a = t.cross(ref).normalized()
    return a, t.cross(a).normalized()


def tubo(pz, puntos, r, mat, tinte=None, seg=10, tapas=True, ovalo=(1, 1)):
    """Tubo que sigue una línea de puntos. r: número o lista (uno por punto)."""
    pts = [Vector(p) for p in puntos]
    n = len(pts)
    rs = list(r) if isinstance(r, (list, tuple)) else [r] * n
    tinte = _t(tinte)
    e = _esc(mat)
    ou, ov = _azar(mat)
    ini = len(pz.f)
    tans = []
    for i in range(n):
        if i == 0:
            t = pts[1] - pts[0]
        elif i == n - 1:
            t = pts[-1] - pts[-2]
        else:
            t = (pts[i + 1] - pts[i]).normalized() + (pts[i] - pts[i - 1]).normalized()
        tans.append(t.normalized())
    a, _ = _marco(tans[0])
    anillos, largo, d = [], [], 0.0
    for i in range(n):
        a = (a - a.dot(tans[i]) * tans[i]).normalized()
        b = tans[i].cross(a)
        if i:
            d += (pts[i] - pts[i - 1]).length
        largo.append(d / e + ov)
        anillos.append([pz.vert(pts[i] + rs[i] * (math.cos(2 * math.pi * k / seg) * a * ovalo[0]
                                                  + math.sin(2 * math.pi * k / seg) * b * ovalo[1])) for k in range(seg)])
    per = 2 * math.pi * max(rs) / e
    for i in range(n - 1):
        for k in range(seg):
            q = (k + 1) % seg
            u0, u1 = ou + per * k / seg, ou + per * (k + 1) / seg
            pz.cara([anillos[i][k], anillos[i][q], anillos[i + 1][q], anillos[i + 1][k]], mat,
                    [(u0, largo[i]), (u1, largo[i]), (u1, largo[i + 1]), (u0, largo[i + 1])], tinte)
    if tapas:
        for ext, inv in ((0, True), (n - 1, False)):
            if rs[ext] < 1e-4:
                continue
            idx, uv = [], []
            for k in range(seg):
                an = 2 * math.pi * k / seg
                pz.v.append(pz.v[anillos[ext][k]].copy())
                idx.append(len(pz.v) - 1)
                uv.append((ou + rs[ext] * math.cos(an) / e, ov + rs[ext] * math.sin(an) / e))
            if inv:
                idx.reverse()
                uv.reverse()
            pz.cara(idx, mat, uv, tinte)
    pz.orientar(ini)


def rev(pz, c, eje, perfil, mat, tinte=None, seg=20, desde=0.0, hasta=360.0):
    """Gira un perfil [(radio, altura en el eje)] alrededor de eje ('x','y','z' o vector)."""
    if isinstance(eje, str):
        eje = {"x": (1, 0, 0), "y": (0, 1, 0), "z": (0, 0, 1)}[eje]
    c, eje = Vector(c), Vector(eje).normalized()
    a, b = _marco(eje)
    tinte = _t(tinte)
    e = _esc(mat)
    ou, ov = _azar(mat)
    ini = len(pz.f)
    total = abs(hasta - desde) >= 359.9
    pasos = seg if total else seg + 1
    an = [math.radians(desde + (hasta - desde) * j / seg) for j in range(pasos)]
    an_ = []
    for (r, x) in perfil:
        if r < 1e-6:
            an_.append([pz.vert(c + x * eje)] * pasos)
        else:
            an_.append([pz.vert(c + r * (math.cos(q) * a + math.sin(q) * b) + x * eje) for q in an])
    rm = max(r for r, _ in perfil)
    per = 2 * math.pi * rm / e * abs(hasta - desde) / 360.0
    v, d = [ov], 0.0
    for i in range(1, len(perfil)):
        d += math.hypot(perfil[i][0] - perfil[i - 1][0], perfil[i][1] - perfil[i - 1][1])
        v.append(ov + d / e)
    for i in range(len(perfil) - 1):
        for j in range(seg):
            q = (j + 1) % pasos
            u0, u1 = ou + per * j / seg, ou + per * (j + 1) / seg
            idx = [an_[i][j], an_[i][q], an_[i + 1][q], an_[i + 1][j]]
            uv = [(u0, v[i]), (u1, v[i]), (u1, v[i + 1]), (u0, v[i + 1])]
            li, lu = [], []
            for k in range(4):
                if idx[k] not in li:
                    li.append(idx[k])
                    lu.append(uv[k])
            if len(li) >= 3:
                pz.cara(li, mat, lu, tinte)
    pz.orientar(ini)


def disco(pz, c, eje, r, g, mat, tinte=None, seg=20, b=None):
    """Cilindro corto con el borde biselado, centrado en c."""
    b = min(g * 0.3, r * 0.2) if b is None else b
    rev(pz, c, eje, [(0, -g / 2), (r - b, -g / 2), (r, -g / 2 + b), (r, g / 2 - b), (r - b, g / 2), (0, g / 2)], mat, tinte, seg)


def bola(pz, c, r, mat, tinte=None, seg=14, an=8, achata=1.0):
    rev(pz, c, "y", [(r * math.sin(math.pi * i / an) if 0 < i < an else 0, -r * achata * math.cos(math.pi * i / an)) for i in range(an + 1)], mat, tinte, seg)


def redondeo(w, h, r, n=4, cx=0, cy=0):
    """Contorno de rectángulo redondeado."""
    out = []
    for (sx, sy, a0) in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        for k in range(n + 1):
            a = math.radians(a0 + 90 * k / n)
            out.append((cx + sx * (w / 2 - r) + r * math.cos(a), cy + sy * (h / 2 - r) + r * math.sin(a)))
    return out


def _achicar(con, d):
    n = len(con)
    out = []
    for i in range(n):
        p0, p1, p2 = Vector(con[i - 1]), Vector(con[i]), Vector(con[(i + 1) % n])
        a, b = (p1 - p0), (p2 - p1)
        na, nb = Vector((-a.y, a.x)).normalized(), Vector((-b.y, b.x)).normalized()
        m = na + nb
        m = m / max(0.35, m.dot(na)) if m.length > 1e-6 else na
        out.append(p1 + m * d)
    return out


def extruir(pz, con, z0, z1, mat, tinte=None, b=0.004, pasos=1, hueco=None):
    """Contorno (x, y) estirado en Z con chaflán. pasos=2: borde más redondo."""
    area = sum(con[i - 1][0] * con[i][1] - con[i][0] * con[i - 1][1] for i in range(len(con)))
    con = [tuple(p) for p in (con if area > 0 else reversed(con))]
    tinte = _t(tinte)
    e = _esc(mat)
    ou, ov = _azar(mat)
    ini = len(pz.f)
    n = len(con)
    capas = []
    for k in range(pasos + 1):
        a = math.pi / 2 * k / pasos
        capas.append((b * (1 - math.sin(a)), b * (1 - math.cos(a))))
    if b <= 0:
        capas = [(0, 0)]
    anillos = [(z0 + dz, _achicar(con, din)) for (din, dz) in capas] + [(z1 - dz, _achicar(con, din)) for (din, dz) in reversed(capas)]
    ids = [[pz.vert((p[0], p[1], z)) for p in c] for (z, c) in anillos]
    per = [0.0]
    for i in range(n):
        q = (i + 1) % n
        per.append(per[-1] + math.hypot(con[q][0] - con[i][0], con[q][1] - con[i][1]))
    for i in range(len(ids) - 1):
        for k in range(n):
            q = (k + 1) % n
            pz.cara([ids[i][k], ids[i][q], ids[i + 1][q], ids[i + 1][k]], mat,
                    [(ou + anillos[i][0] / e, ov + per[k] / e), (ou + anillos[i][0] / e, ov + per[k + 1] / e),
                     (ou + anillos[i + 1][0] / e, ov + per[k + 1] / e), (ou + anillos[i + 1][0] / e, ov + per[k] / e)], tinte)
    for ext, inv in ((0, True), (-1, False)):
        idx = list(ids[ext])
        uv = [(ou + p[0] / e, ov + p[1] / e) for p in anillos[ext][1]]
        if inv:
            idx.reverse()
            uv.reverse()
        pz.cara(idx, mat, uv, tinte)
    pz.orientar(ini)


def cartel(pz, c, ancho, alto, clave, tinte=None, sub=1.0, curva=0.0):
    """Cara impresa (mira a +Z local) con un trozo de la lámina de carteles/etiquetas. curva: flecha (papel)."""
    lam, u0, v0, u1, v1, _ = REG[clave]
    m = 0.0008
    u0, u1, v0, v1 = u0 + m, u1 - m, 1 - v0 - m, 1 - v1 + m
    nx, ny = max(1, int(math.ceil(ancho / sub))), max(1, int(math.ceil(alto / sub)))
    if curva:
        nx = max(nx, 4)
    c = Vector(c)
    g = [[pz.vert(c + Vector((ancho * (i / nx - 0.5), alto * (j / ny - 0.5), curva * math.sin(math.pi * i / nx)))) for i in range(nx + 1)] for j in range(ny + 1)]
    for j in range(ny):
        for i in range(nx):
            f = lambda a, b: (u0 + (u1 - u0) * a / nx, v1 + (v0 - v1) * b / ny)
            pz.cara([g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]], lam, [f(i, j), f(i + 1, j), f(i + 1, j + 1), f(i, j + 1)], _t(tinte))


def cartel_curvo(pz, c, r, alto, clave, a0, a1, seg=8, tinte=None):
    """Etiqueta pegada a un cilindro vertical, entre los ángulos a0 y a1 (0 = +Z, crece hacia +X)."""
    lam, u0, v0, u1, v1, _ = REG[clave]
    c = Vector(c)
    for k in range(seg):
        ps, uv = [], []
        for (q, j) in ((k, 0), (k + 1, 0), (k + 1, 1), (k, 1)):
            a = math.radians(a0 + (a1 - a0) * q / seg)
            ps.append(pz.vert(c + Vector((r * math.sin(a), alto * (j - 0.5), r * math.cos(a)))))
            uv.append((u0 + (u1 - u0) * q / seg, 1 - (v1 + (v0 - v1) * j)))
        pz.cara(ps, lam, uv, _t(tinte))


def chapa_ondulada(pz, ancho, largo, mat="galvanizado", tinte=None, paso=0.15, amp=0.022, combado=0.0, filas=2, doble=True):
    """Techo de chapa acanalada acostado (XZ, centro en el origen local); las ondas corren a lo largo de Z.
    Se arma con hojas de ~1 m de ancho y ~3 m de largo: cada una toma otro pedazo de la textura y otro tono."""
    e = _esc(mat)
    tinte = _t(tinte) or (1, 1, 1)
    ondas = max(1, int(round(ancho / paso)))
    por_hoja = max(1, int(round(1.05 / paso)))
    n_hojas = max(1, int(round(ondas / por_hoja)))
    tramos = max(1, int(round(largo / 3.2)))
    por_tramo = max(1, int(math.ceil(filas / tramos)))
    d = ancho / ondas / 2
    ini = len(pz.f)
    for h in range(n_hojas):
        i0, i1 = 2 * (ondas * h // n_hojas), 2 * (ondas * (h + 1) // n_hojas)
        for tr in range(tramos):
            ou, ov, su, sv = rng.random(), rng.random(), rng.choice((-1, 1)), rng.choice((-1, 1))
            k = rng.uniform(0.80, 1.08) if n_hojas * tramos > 1 else 1.0
            tin = (tinte[0] * k, tinte[1] * k * rng.uniform(0.95, 1.0), tinte[2] * k * rng.uniform(0.9, 1.0))
            za = largo * (tr / tramos - 0.5) + (rng.uniform(-0.05, 0.03) if tr == 0 else 0)
            zb = largo * ((tr + 1) / tramos - 0.5) + (rng.uniform(-0.03, 0.05) if tr == tramos - 1 else 0.04)
            alza = 0.004 * (h % 2) + 0.006 * (tr % 2)
            for cara_ in ((0, 1) if doble else (0,)):
                g = []
                for j in range(por_tramo + 1):
                    z = za + (zb - za) * j / por_tramo
                    hun = -combado * math.sin(math.pi * (z / largo + 0.5))
                    g.append([pz.vert((-ancho / 2 + d * i, (amp if i % 2 else -amp) + hun + alza - 0.004 * cara_, z)) for i in range(i0, i1 + 1)])
                for j in range(por_tramo):
                    for i in range(i1 - i0):
                        idx = [g[j][i], g[j + 1][i], g[j + 1][i + 1], g[j][i + 1]]
                        uv = [(ou + su * d * a / e, ov + sv * (zb - za) * b / por_tramo / e) for (a, b) in ((i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j))]
                        if cara_:
                            idx.reverse()
                            uv.reverse()
                        pz.cara(idx, mat, uv, tin)
    return ini


def codo(puntos, r, n=4):
    """Redondea las esquinas de una línea de puntos."""
    p = [Vector(q) for q in puntos]
    out = [p[0]]
    for i in range(1, len(p) - 1):
        a, b = (p[i - 1] - p[i]), (p[i + 1] - p[i])
        d = min(r, a.length * 0.49, b.length * 0.49)
        p0, p2 = p[i] + a.normalized() * d, p[i] + b.normalized() * d
        for k in range(n + 1):
            t = k / n
            out.append((1 - t) ** 2 * p0 + 2 * (1 - t) * t * p[i] + t * t * p2)
    out.append(p[-1])
    return out


def curva(p0, p1, p2, p3, n=12):
    p0, p1, p2, p3 = map(Vector, (p0, p1, p2, p3))
    return [(1 - t) ** 3 * p0 + 3 * (1 - t) ** 2 * t * p1 + 3 * (1 - t) * t * t * p2 + t ** 3 * p3 for t in [i / n for i in range(n + 1)]]


def tornillo(pz, c, eje="z", r=0.008, mat="metal", tinte=None):
    rev(pz, c, eje, [(r, 0), (r * 0.9, r * 0.5), (0, r * 0.6)] if eje != "-z" else [(r, 0), (0, -r * 0.6)], mat, tinte, 6)


def mata(pz, c, alto=0.3, hojas=9, radio=0.12):
    """Mata de yuyo seco: hojas finas dobladas (material de dos caras)."""
    c = Vector(c)
    for _ in range(hojas):
        a = rng.uniform(0, 2 * math.pi)
        d = Vector((math.cos(a), 0, math.sin(a)))
        lado = Vector((-d.z, 0, d.x)) * rng.uniform(0.006, 0.012)
        h = alto * rng.uniform(0.5, 1.15)
        b = c + d * rng.uniform(0, radio * 0.5)
        m = b + d * radio * 0.35 + Vector((0, h * 0.6, 0))
        q = b + d * radio * rng.uniform(0.8, 1.5) + Vector((0, h, 0))
        k = rng.uniform(0.6, 1.5)
        tin = (k * rng.uniform(0.9, 1.5), k, k * 0.8)
        v = [pz.vert(p) for p in (b - lado, b + lado, m + lado * 0.8, m - lado * 0.8, q)]
        for f in ([v[0], v[1], v[2], v[3]], [v[3], v[2], v[4]]):
            pz.cara(f, "hierba", [(0, 0)] * len(f), tin)


# ------------------------------------------------------------------ armar, sombrear y exportar
def _direcciones(n):
    out = []
    for i in range(n):
        u = (i + 0.5) / n
        a = i * 2.399963
        r = math.sqrt(u)
        out.append((r * math.cos(a), r * math.sin(a), math.sqrt(1 - u)))
    return out


def sacar_tapadas(pz, suelo=True):
    """Quita las caras que nunca se ven: pegadas (menos de 6 mm) contra otra cara de la misma pieza, o apoyadas en el suelo."""
    solidas = [f for f in pz.f if f[1] not in ("vidrio", "hierba")]
    if not solidas:
        return 0
    arbol = BVHTree.FromPolygons(pz.v, [f[0] for f in solidas])
    quedan = []
    for f in pz.f:
        if f[1] in ("vidrio", "hierba"):
            quedan.append(f)
            continue
        p = [pz.v[i] for i in f[0]]
        n = Vector()
        for k in range(1, len(p) - 1):
            n += (p[k] - p[0]).cross(p[k + 1] - p[0])
        if n.length < 1e-10:
            continue
        n.normalize()
        if suelo and n.y < -0.9 and max(q.y for q in p) < 0.012:
            continue
        c = sum(p, Vector()) / len(p)
        tapada = True
        for q in [c] + [c + (w - c) * 0.96 for w in p] + [c + ((p[k] + p[k - 1]) / 2 - c) * 0.96 for k in range(len(p))]:
            g = arbol.ray_cast(q + n * 0.0002, n, 0.006)
            if g[0] is None or g[1].dot(n) > -0.9:
                tapada = False
                break
        if not tapada:
            quedan.append(f)
    antes = len(pz.f)
    pz.f = quedan
    return antes - len(quedan)


def armar(clave, alcance=1.2, mugre=0.55, fuerza=0.75, rayos=20, suelo=True):
    """Crea los objetos en Blender, hornea la oclusión en el color de vértice y exporta el .glb."""
    todos_v, todos_f = [], []
    if ECONOMIA[0]:
        for pz in PIEZAS.values():
            sacar_tapadas(pz, suelo)
    for pz in PIEZAS.values():
        base = len(todos_v)
        todos_v += pz.v
        todos_f += [[i + base for i in f[0]] for f in pz.f if f[1] not in ("vidrio", "hierba")]
    if suelo:
        lim = 40.0
        k = len(todos_v)
        todos_v += [Vector((-lim, 0, -lim)), Vector((-lim, 0, lim)), Vector((lim, 0, lim)), Vector((lim, 0, -lim))]
        todos_f.append([k, k + 1, k + 2, k + 3])
    arbol = BVHTree.FromPolygons(todos_v, todos_f)
    dirs = _direcciones(rayos)
    mats = {}
    total, resumen = 0, []
    for pz in PIEZAS.values():
        usados = sorted(set(f[1] for f in pz.f))
        me = bpy.data.meshes.new(pz.nombre)
        me.from_pydata([B(v - pz.origen) for v in pz.v], [], [f[0] for f in pz.f])
        for m in usados:
            if m not in mats:
                mats[m] = bpy.data.materials.new(m)
            me.materials.append(mats[m])
        uvl = me.uv_layers.new(name="UVMap")
        for i, p in enumerate(me.polygons):
            p.material_index = usados.index(pz.f[i][1])
            p.use_smooth = True
            for k, li in enumerate(p.loop_indices):
                uvl.data[li].uv = pz.f[i][2][k]
        me.set_sharp_from_angle(angle=math.radians(52))
        suaves = getattr(pz, "suaves", ())  # vértices de cosas redondas con pocos lados: sin aristas marcadas
        for e in me.edges if suaves else ():
            if e.vertices[0] in suaves and e.vertices[1] in suaves:
                e.use_edge_sharp = False
        ob = bpy.data.objects.new(pz.nombre, me)
        ob.location = B(pz.origen)
        bpy.context.scene.collection.objects.link(ob)
        md = ob.modifiers.new("normales", "WEIGHTED_NORMAL")
        md.keep_sharp = True
        md.weight = 80
        me2 = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
        ob.modifiers.clear()
        ob.data = me2
        me2.name = pz.nombre
        col = me2.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
        cache = {}
        for i, p in enumerate(me2.polygons):
            tin = pz.f[i][3] or (1, 1, 1)
            for li in p.loop_indices:
                vi = me2.loops[li].vertex_index
                n = me2.corner_normals[li].vector
                clave_ = (vi, round(n.x, 1), round(n.y, 1), round(n.z, 1))
                if clave_ not in cache:
                    nn = Vector((n.x, n.z, -n.y))
                    o = pz.v[vi] + nn * 0.004
                    a, b = _marco(nn)
                    toca = 0.0
                    for (x, y, z) in dirs:
                        q = arbol.ray_cast(o, x * a + y * b + z * nn, alcance)
                        if q[0] is not None and (x * a + y * b + z * nn).dot(q[1]) < 0:
                            toca += 1.0 - 0.5 * q[3] / alcance
                    ao = 1.0 - fuerza * (toca / rayos) ** 0.9
                    y = pz.v[vi].y
                    s = mugre * max(0.0, 1.0 - y / (0.55 * alcance)) ** 1.5 if nn.y < 0.7 else mugre * 0.15
                    cache[clave_] = [max(0.32 if ECONOMIA[0] else 0.12, ao) * (1 - s * k) for k in (0.55, 0.68, 0.82)]
                k = cache[clave_]
                col.data[li].color = (tin[0] * k[0], tin[1] * k[1], tin[2] * k[2], 1.0)
        me2.color_attributes.active_color = col
        me2.color_attributes.render_color_index = 0
        tri = sum(len(p.vertices) - 2 for p in me2.polygons)
        total += tri
        resumen.append("%s:%d" % (pz.nombre, tri))
    for (nom, m, t) in CHOQUES:
        me = bpy.data.meshes.new(nom)
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        for v in bm.verts:
            v.co = Vector((v.co.x * t.x, v.co.y * t.z, v.co.z * t.y))
        bm.to_mesh(me)
        bm.free()
        ob = bpy.data.objects.new(nom + "-colonly", me)
        ob.location = B(m.to_translation())
        ob.rotation_euler = (0, 0, m.to_euler("YXZ").y)
        bpy.context.scene.collection.objects.link(ob)
    for (nom, p, ry) in MARCAS:
        ob = bpy.data.objects.new(nom, None)
        ob.empty_display_size = 0.2
        ob.location = B(p)
        ob.rotation_euler = (0, 0, ry)
        bpy.context.scene.collection.objects.link(ob)
    os.makedirs(SALIDA, exist_ok=True)
    ruta = os.path.join(SALIDA, clave + ".glb")
    bpy.ops.export_scene.gltf(filepath=ruta, export_format="GLB", export_apply=False, export_yup=True, export_materials="EXPORT",
                              export_image_format="NONE", export_vertex_color="ACTIVE", export_animations=False)
    poner_texturas(ruta)
    lo = [min(v[i] for pz in PIEZAS.values() for v in pz.v) for i in range(3)]
    hi = [max(v[i] for pz in PIEZAS.values() for v in pz.v) for i in range(3)]
    print("GLB %s tri=%d medidas=%s y0=%.3f materiales=%d | %s | marcas=%s choques=%d" % (
        clave, total, "x".join("%.2f" % (hi[i] - lo[i]) for i in range(3)), lo[1], len(mats), " ".join(resumen),
        ",".join(m[0] for m in MARCAS), len(CHOQUES)))
    return total


def poner_texturas(ruta):
    """Mete en el .glb los materiales de MAT con las texturas por fuera (texturas/...), compartidas entre modelos."""
    d = open(ruta, "rb").read()
    lj = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + lj])
    resto = d[20 + lj:]
    imgs, texs = [], []

    def tex(archivo):
        uri = "texturas/" + archivo
        for i, m in enumerate(imgs):
            if m["uri"] == uri:
                return i
        imgs.append({"uri": uri, "name": archivo.rsplit(".", 1)[0]})
        texs.append({"source": len(imgs) - 1, "sampler": 0})
        return len(imgs) - 1
    for m in j.get("materials", []):
        n = m["name"]
        _, c, o, r = MAT[n]
        p = {"baseColorFactor": [1, 1, 1, 1], "metallicFactor": 0.0, "roughnessFactor": 0.12 if n == "vidrio" else 1.0}
        if n in PLANOS:
            p["baseColorFactor"] = list(PLANOS[n][0]) + [1]
            p["roughnessFactor"] = PLANOS[n][1]
        if c:
            p["baseColorTexture"] = {"index": tex(c)}
        if o:
            p["metallicRoughnessTexture"] = {"index": tex(o)}
            p["metallicFactor"] = {"metal": 0.6, "galvanizado": 0.7}.get(n, 1.0)   # sin reflejos el metal puro queda negro
        m.clear()
        m.update({"name": n, "pbrMetallicRoughness": p})
        if r:
            m["normalTexture"] = {"index": tex(r), "scale": 0.55}
        if n == "vidrio":
            m["alphaMode"] = "BLEND"
        if n == "hierba":
            m["doubleSided"] = True
    if imgs:
        j["images"], j["textures"] = imgs, texs
        j["samplers"] = [{"magFilter": 9729, "minFilter": 9987, "wrapS": 10497, "wrapT": 10497}]
    b = json.dumps(j, separators=(",", ":")).encode()
    b += b" " * (-len(b) % 4)
    out = struct.pack("<4sII", b"glTF", 2, 20 + len(b) + len(resto)) + struct.pack("<I4s", len(b), b"JSON") + b + resto
    open(ruta, "wb").write(out)
