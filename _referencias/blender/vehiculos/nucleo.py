"""Núcleo del taller de vehículos: piezas, formas sueltas, colores, horneado y exportación.

COORDENADAS DE GODOT en todo: X derecha, Y arriba, el vehículo mira a -Z, metros, suelo en Y=0.
Todo se dibuja en posición final (mundo); la exportación pasa cada pieza a su origen.

Cada pieza sale con 2 materiales como mucho: "vehiculo" (todo lo opaco) y "vehiculo_vidrio". Qué es cada cara
(pintura, goma, cromo…) viaja en las UV: UV0 = (número de material / 64, rojo), UV1 = (verde, azul).
El color de vértice: R = facilidad para oxidarse, G = sombra de rincón, B = azar por trozo.
"""
import bpy, bmesh, math, os, sys, random
import numpy as np
from mathutils import Vector, Matrix, noise
from mathutils.bvhtree import BVHTree

REPO = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else os.getcwd()
AQUI = os.path.dirname(os.path.abspath(__file__))
SALIDA = os.path.join(REPO, "assets", "vehiculos", "nuevos")


def B(v):
    return Vector((v[0], -v[2], v[1]))


def V(*a):
    return Vector(a)


# ------------------------------------------------------------------ materiales
# nombre: (color, rugosidad, metal, clase). Clases que entiende el juego:
# 0 normal · 1 pintura (color del vehículo) · 2 segundo color · 3 goma · 4 faro · 5 luz trasera · 6 giro · 7 relojes
# 8 sirena roja · 9 sirena azul · 10 metal desnudo (se oxida mucho) · 11 tapizado (se ensucia, no se oxida) · 12 marcha atrás
TABLA = [
    ("fijo", "808080", .55, 0, 0),            # lo usa color("RRGGBB")
    ("pintura", "7d8c94", .32, .25, 1),
    ("pintura2", "d8d2c4", .35, .2, 2),
    ("metal", "8f9296", .38, .9, 10),
    ("metal_osc", "35373a", .5, .75, 10),
    ("cromo", "d9dcdf", .12, 1, 10),
    ("goma", "1b1b1c", .88, 0, 3),
    ("plastico", "1f2123", .6, 0, 0),
    ("plastico_claro", "6d6c68", .62, 0, 0),
    ("tela", "4a4845", .95, 0, 11),
    ("tela2", "6b5b48", .95, 0, 11),
    ("cuero", "4b2f22", .55, 0, 11),
    ("alfombra", "242322", 1, 0, 11),
    ("techo_dentro", "8d877b", 1, 0, 11),
    ("luz_delantera", "f3f0e2", .15, 0, 4),
    ("luz_trasera", "8f1410", .22, 0, 5),
    ("luz_giro", "d0700f", .22, 0, 6),
    ("luz_atras", "e4e2dc", .22, 0, 12),
    ("relojes", "e8e4d4", .5, 0, 7),
    ("interior_negro", "0b0b0c", .95, 0, 0),
    ("madera", "7a5230", .7, 0, 11),
    ("oxido", "6e3a1c", .95, .1, 10),
    ("sirena_roja", "c01612", .2, 0, 8),
    ("sirena_azul", "1638c8", .2, 0, 9),
    ("aluminio", "b4b7ba", .3, .95, 10),
    ("espejo", "aab4bb", .04, 1, 0),
    ("vidrio", "1c2628", .06, 0, 0),          # va en el material transparente
    ("vidrio_claro", "dfe6e6", .05, 0, 0),    # tapa transparente de los faros (también transparente)
]
IDX = {t[0]: i for i, t in enumerate(TABLA)}
TRANSPARENTES = ("vidrio", "vidrio_claro")


def color(hexa):
    """Color fijo para lo que no está en la lista: color("e0b020")."""
    return "#" + hexa.lstrip("#").lower()


def _srgb(h):
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def _lin(c):
    return tuple(x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c)


def _dato_mat(m):
    if m.startswith("#"):
        return 0, _srgb(m[1:])
    i = IDX[m]
    return i, _srgb(TABLA[i][1])


# ------------------------------------------------------------------ piezas
PIEZAS = {}
MARCAS = []


class Pieza:
    """Acumulador de una malla. Vértices en coordenadas del mundo (Godot)."""

    def __init__(self, nombre, origen=(0, 0, 0), padre=None, arriba=None, oxido=0.0):
        self.nombre, self.origen, self.padre, self.oxido = nombre, Vector(origen), padre, oxido
        self.v, self.f, self.m, self.n, self.g = [], [], [], {}, []
        self._grupo = 0
        base = Matrix.Identity(3)
        if arriba is not None:                       # +Y local de la pieza = 'arriba'
            y = Vector(arriba).normalized()
            x = Vector((1, 0, 0)); x = (x - x.dot(y) * y).normalized()
            z = x.cross(y)
            base = Matrix((x, y, z)).transposed()
        self.base = base

    def vert(self, p):
        self.v.append(Vector(p))
        return len(self.v) - 1

    def cara(self, idx, mat, normales=None):
        """normales: una por vértice de la cara (si no, se calculan solas con bordes duros a 40°)."""
        idx = tuple(idx)
        if len(set(idx)) < 3:
            return
        if normales is not None:
            self.n[len(self.f)] = normales
        self.f.append(idx); self.m.append(mat); self.g.append(self._grupo)

    def trozo(self):
        """Empieza un trozo nuevo (cambia el azar de color de lo que sigue)."""
        self._grupo += 1
        return self

    def copia_espejo(self, desde_v=0, desde_f=0):
        """Duplica en espejo (x -> -x) lo dibujado desde esos índices."""
        nv, nf = len(self.v), len(self.f)
        base = nv - desde_v
        for p in self.v[desde_v:nv]:
            self.v.append(Vector((-p.x, p.y, p.z)))
        for i in range(desde_f, nf):
            r = tuple(k + base for k in reversed(self.f[i]))
            if i in self.n:
                self.n[len(self.f)] = [Vector((-n.x, n.y, n.z)) for n in reversed(self.n[i])]
            self.f.append(r); self.m.append(self.m[i]); self.g.append(self.g[i])

    def marca(self):
        """(vértices, caras) actuales: para copia_espejo o mover después."""
        return len(self.v), len(self.f)

    def mover(self, desde_v, matriz):
        """Aplica una Matrix 4x4 a los vértices desde ese índice (girar o correr lo recién dibujado)."""
        for i in range(desde_v, len(self.v)):
            self.v[i] = matriz @ self.v[i]


def pieza(nombre, origen=(0, 0, 0), padre=None, arriba=None, oxido=0.0):
    if nombre not in PIEZAS:
        PIEZAS[nombre] = Pieza(nombre, origen, padre, arriba, oxido)
    return PIEZAS[nombre]


def marca(nombre, pos, mira=(0, 0, -1), arriba=(0, 1, 0)):
    """Punto vacío para el juego. Su -Z local mira hacia 'mira'."""
    MARCAS.append((nombre, Vector(pos), Vector(mira).normalized(), Vector(arriba).normalized()))


def giro(centro, eje, grados):
    """Matrix para girar alrededor de un punto."""
    c = Vector(centro)
    return Matrix.Translation(c) @ Matrix.Rotation(math.radians(grados), 4, Vector(eje)) @ Matrix.Translation(-c)


# ------------------------------------------------------------------ formas sueltas
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
EJES = (X, Y, Z)


def marco_perp(t):
    t = t.normalized()
    ref = X if abs(t.x) < 0.9 else Y
    a = t.cross(ref).normalized()
    return a, t.cross(a).normalized()


def barrido(pz, puntos, radios, mat, seg=10, tapas=True, ovalo=None, giro_ref=None, cerrado=False):
    """Tubo que sigue una línea de puntos. radios: uno, o uno por punto. ovalo=(escala_a, escala_b).
    cerrado=True une el final con el principio (aros con forma)."""
    puntos = [Vector(p) for p in puntos]
    n = len(puntos)
    if not isinstance(radios, (list, tuple)):
        radios = [radios] * n
    tans = []
    for i in range(n):
        if cerrado:
            t = (puntos[(i + 1) % n] - puntos[i - 1])
        elif i == 0:
            t = puntos[1] - puntos[0]
        elif i == n - 1:
            t = puntos[-1] - puntos[-2]
        else:
            t = (puntos[i + 1] - puntos[i]).normalized() + (puntos[i] - puntos[i - 1]).normalized()
        tans.append(t.normalized())
    a = marco_perp(tans[0])[0] if giro_ref is None else (Vector(giro_ref) - Vector(giro_ref).dot(tans[0]) * tans[0]).normalized()
    sa, sb = ovalo or (1, 1)
    anillos = []
    for i in range(n):
        t = tans[i]
        a = (a - a.dot(t) * t).normalized()
        b = t.cross(a).normalized()
        anillos.append([pz.vert(puntos[i] + radios[i] * (math.cos(w) * a * sa + math.sin(w) * b * sb))
                        for w in (2 * math.pi * k / seg for k in range(seg))])
    for i in range(n if cerrado else n - 1):
        i2 = (i + 1) % n
        for k in range(seg):
            k2 = (k + 1) % seg
            pz.cara([anillos[i][k], anillos[i][k2], anillos[i2][k2], anillos[i2][k]], mat)
    if tapas and not cerrado:
        pz.cara([pz.vert(pz.v[k]) for k in reversed(anillos[0])], mat)
        pz.cara([pz.vert(pz.v[k]) for k in anillos[-1]], mat)


def tubo(pz, a, b, r, mat, seg=10, tapas=True, r2=None, ovalo=None, giro_ref=None):
    barrido(pz, [Vector(a), Vector(b)], [r, r if r2 is None else r2], mat, seg, tapas, ovalo, giro_ref)


def bezier(p0, p1, p2, pasos=8):
    p0, p1, p2 = Vector(p0), Vector(p1), Vector(p2)
    return [(1 - t) ** 2 * p0 + 2 * (1 - t) * t * p1 + t * t * p2 for t in [i / pasos for i in range(pasos + 1)]]


def bezier3(p0, p1, p2, p3, pasos=10):
    p0, p1, p2, p3 = Vector(p0), Vector(p1), Vector(p2), Vector(p3)
    return [(1 - t) ** 3 * p0 + 3 * (1 - t) ** 2 * t * p1 + 3 * (1 - t) * t * t * p2 + t ** 3 * p3
            for t in [i / pasos for i in range(pasos + 1)]]


def codos(puntos, r, pasos=4):
    """Línea quebrada con las esquinas redondeadas (para barrido): barras, manillares, escapes."""
    P = [Vector(p) for p in puntos]
    out = [P[0]]
    for i in range(1, len(P) - 1):
        u, w = (P[i - 1] - P[i]), (P[i + 1] - P[i])
        d = min(r, u.length * .49, w.length * .49)
        out += bezier(P[i] + u.normalized() * d, P[i], P[i] + w.normalized() * d, pasos)
    return out + [P[-1]]


def revolucion(pz, centro, eje, perfil, mat, seg=24, mats=None, desde=0.0, hasta=2 * math.pi):
    """Gira un perfil [(radio, avance por el eje), ...]. Para que las caras miren hacia fuera, el perfil va
    de menor a mayor avance por el lado de fuera. mats: material de cada tramo."""
    eje = Vector(eje).normalized()
    a, b = marco_perp(eje)
    completo = abs(hasta - desde - 2 * math.pi) < 1e-6
    pasos = seg if completo else seg + 1
    anillos = []
    for j in range(pasos):
        w = desde + (hasta - desde) * j / seg
        d = math.cos(w) * a + math.sin(w) * b
        anillos.append([pz.vert(Vector(centro) + r * d + x * eje) for r, x in perfil])
    for j in range(seg):
        j2 = (j + 1) % pasos if completo else j + 1
        for i in range(len(perfil) - 1):
            q = [anillos[j][i], anillos[j2][i], anillos[j2][i + 1], anillos[j][i + 1]]
            if perfil[i][0] < 1e-7:
                q = [q[0], q[2], q[3]]
            elif perfil[i + 1][0] < 1e-7:
                q = [q[0], q[1], q[2]]
            pz.cara(q, mats[i] if mats else mat)


def disco(pz, centro, eje, r, grosor, mat, seg=20, r_int=0.0, bisel=0.0):
    g, b = grosor / 2, bisel
    perfil = [(r_int, -g), (r - b, -g)] + ([(r, -g + b), (r, g - b)] if b else [(r, g)]) + ([(r - b, g)] if b else []) + [(r_int, g)]
    if r_int > 0:
        perfil.append((r_int, -g))
    revolucion(pz, centro, eje, perfil, mat, seg)


def bola(pz, centro, r, mat, seg=12, anillos=7, escala=(1, 1, 1)):
    d = len(pz.v)
    revolucion(pz, (0, 0, 0), Y, [(r * math.sin(math.pi * i / anillos), -r * math.cos(math.pi * i / anillos))
                                  for i in range(anillos + 1)], mat, seg)
    for i in range(d, len(pz.v)):
        p = pz.v[i]
        pz.v[i] = Vector(centro) + Vector((p.x * escala[0], p.y * escala[1], p.z * escala[2]))


def caja(pz, centro, medio, mat, bisel=0.01, ejes=EJES, pasos=2, afinar=(1, 1)):
    """Caja con cantos redondeados. medio = medias medidas (x, y, z). ejes: 3 vectores si va girada.
    afinar=(fx, fz): escala de la cara de arriba respecto a la de abajo."""
    c = Vector(centro)
    ex, ey, ez = [Vector(e).normalized() for e in ejes]
    bisel = min(bisel, min(medio) * .98)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=2.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * medio[0], v.co.y * medio[1], v.co.z * medio[2]))
    if bisel > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bisel, segments=pasos, affect="EDGES", profile=0.5)
    dentro = ex.cross(ey).dot(ez) < 0
    vs = []
    for v in bm.verts:
        k = (v.co.y / medio[1] + 1) / 2
        x, z = v.co.x * (1 + (afinar[0] - 1) * k), v.co.z * (1 + (afinar[1] - 1) * k)
        vs.append(pz.vert(c + x * ex + v.co.y * ey + z * ez))
    bm.verts.index_update()
    for f in bm.faces:
        idx = [vs[v.index] for v in f.verts]
        pz.cara(list(reversed(idx)) if dentro else idx, mat)
    bm.free()


def loft(pz, secciones, mat, tapas=True, cerrado=True, mats=None):
    """Une secciones (listas de puntos con la misma cantidad). cerrado: la sección da la vuelta."""
    anillos = [[pz.vert(p) for p in sec] for sec in secciones]
    k = len(secciones[0])
    for i in range(len(anillos) - 1):
        for j in range(k if cerrado else k - 1):
            j2 = (j + 1) % k
            pz.cara([anillos[i][j], anillos[i][j2], anillos[i + 1][j2], anillos[i + 1][j]], mats[j] if mats else mat)
    if tapas and cerrado:
        pz.cara([pz.vert(p) for p in reversed(secciones[0])], mat)
        pz.cara([pz.vert(p) for p in secciones[-1]], mat)


def superelipse(centro, ea, eb, ra, rb, n=4.0, seg=16):
    pts = []
    for i in range(seg):
        t = 2 * math.pi * i / seg
        c, s = math.cos(t), math.sin(t)
        pts.append(Vector(centro) + math.copysign(abs(c) ** (2 / n), c) * ra * Vector(ea)
                   + math.copysign(abs(s) ** (2 / n), s) * rb * Vector(eb))
    return pts


def extruir(pz, poligono, centro, ea, eb, grosor, mat, bisel=0.0):
    """Chapa con la forma de un polígono 2D [(a, b), ...] (antihorario visto desde ea×eb), con canto biselado.
    Para tableros, soportes, tapas, cartelas, guardabarros planos."""
    ea, eb = Vector(ea).normalized(), Vector(eb).normalized()
    n = ea.cross(eb)
    c = Vector(centro)
    if area(poligono) < 0:
        poligono = list(reversed(poligono))
    P = lambda pol, h: [c + a * ea + b * eb + h * n for a, b in pol]
    g = grosor / 2
    if bisel:
        ch = agrandar(poligono, -bisel)
        secs = [P(ch, -g), P(poligono, -g + bisel), P(poligono, g - bisel), P(ch, g)]
    else:
        secs = [P(poligono, -g), P(poligono, g)]
    loft(pz, secs, mat)


def mallar_texto(pz, texto, centro, ea, eb, alto, mat, grosor=0.004, fuente="Bangers.ttf", ancho_max=None):
    """Letras en relieve centradas en 'centro'; ea = hacia donde se lee, eb = arriba de la letra."""
    cu = bpy.data.curves.new("t", "FONT")
    cu.body = texto
    cu.font = bpy.data.fonts.load(os.path.join(REPO, "assets", "fuentes", fuente), check_existing=True)
    cu.extrude, cu.resolution_u, cu.align_x, cu.align_y = 0.5, 2, "CENTER", "CENTER"
    ob = bpy.data.objects.new("t", cu)
    bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    ys = [v.co.y for v in me.vertices]; xs = [v.co.x for v in me.vertices]
    esc = alto / (max(ys) - min(ys)); cy = (max(ys) + min(ys)) / 2; cx = (max(xs) + min(xs)) / 2
    ex = esc if ancho_max is None else min(esc, ancho_max / (max(xs) - min(xs)))
    ea, eb = Vector(ea).normalized(), Vector(eb).normalized(); n = ea.cross(eb)
    base = [pz.vert(Vector(centro) + (v.co.x - cx) * ex * ea + (v.co.y - cy) * esc * eb + v.co.z * grosor * n) for v in me.vertices]
    for f in me.polygons:
        if f.normal.z > -.9:                          # la espalda de la letra no se ve
            pz.cara([base[i] for i in f.vertices], mat)
    bpy.data.objects.remove(ob); bpy.data.curves.remove(cu); bpy.data.meshes.remove(me)


# ------------------------------------------------------------------ polígonos 2D
def area(p):
    return sum(p[i - 1][0] * p[i][1] - p[i][0] * p[i - 1][1] for i in range(len(p))) / 2


def redondear(pol, r, pasos=4):
    """Redondea las esquinas de un polígono. r: un radio, o una lista (uno por esquina)."""
    n = len(pol); P = [Vector(p) for p in pol]; out = []
    for i in range(n):
        ri = r[i] if isinstance(r, (list, tuple)) else r
        u, w = P[i - 1] - P[i], P[(i + 1) % n] - P[i]
        an = u.angle(w, 3.1) if u.length > 1e-9 and w.length > 1e-9 else 3.1     # esquina filosa: el arco arranca más lejos
        d = min(ri / max(.3, math.tan(an / 2)) if an < 1.5 else ri, u.length * .48, w.length * .48)
        if d < 1e-5 or an > 3.0:
            out.append(tuple(P[i])); continue
        a, b = P[i] + u.normalized() * d, P[i] + w.normalized() * d
        for k in range(pasos + 1):
            t = k / pasos
            out.append(tuple((1 - t) ** 2 * a + 2 * (1 - t) * t * P[i] + t * t * b))
    return out


def agrandar(pol, d):
    """Agranda (d>0) o achica (d<0) un polígono."""
    s = 1 if area(pol) > 0 else -1
    n = len(pol); P = [Vector(p) for p in pol]
    P = [P[i] for i in range(n) if (P[i] - P[i - 1]).length > 1e-6]; n = len(P); out = []
    for i in range(n):
        u, w = (P[i] - P[i - 1]).normalized(), (P[(i + 1) % n] - P[i]).normalized()
        n1, n2 = Vector((u.y, -u.x)) * s, Vector((w.y, -w.x)) * s
        m = n1 + n2
        m = n1 if m.length < 1e-4 else m.normalized()
        out.append(P[i] + m * (d / max(.35, m.dot(n1))))
    # al achicar, los lados más cortos que el margen se dan vuelta: esos puntos se juntan
    for _ in range(40):
        n = len(out); i = next((i for i in range(n) if n > 4 and (out[i] - out[i - 1]).dot(P[i] - P[i - 1]) <= 0), None)
        if i is None: break
        out[i], P[i] = (out[i] + out[i - 1]) / 2, (P[i] + P[i - 1]) / 2
        j = i - 1 if i else n - 1; del out[j]; del P[j]
    return [tuple(q) for q in out]


def recortar(pol, punto, normal):
    """Se queda con la parte del polígono del lado hacia donde apunta 'normal'."""
    p0, nn = Vector(punto), Vector(normal); out = []
    for i in range(len(pol)):
        a, b = Vector(pol[i - 1]), Vector(pol[i])
        da, db = (a - p0).dot(nn), (b - p0).dot(nn)
        if (da >= 0) != (db >= 0):
            out.append(tuple(a + (b - a) * (da / (da - db))))
        if db >= 0:
            out.append(tuple(b))
    return out


def espejo_pol(pol):
    return [(-a, b) for a, b in reversed(pol)]


def curva(puntos):
    """Función suave (sin rebotes) que pasa por [(x, y), ...]; fuera de los extremos se queda quieta."""
    xs = np.array([p[0] for p in puntos], float); ys = np.array([p[1] for p in puntos], float)
    if len(xs) == 1:
        return lambda x: float(ys[0])
    h = np.diff(xs); d = np.diff(ys) / h; m = np.zeros(len(xs))
    for i in range(1, len(xs) - 1):
        if d[i - 1] * d[i] > 0:
            w1, w2 = 2 * h[i] + h[i - 1], h[i] + 2 * h[i - 1]
            m[i] = (w1 + w2) / (w1 / d[i - 1] + w2 / d[i])
    m[0], m[-1] = d[0], d[-1]

    def f(x):
        if x <= xs[0]: return float(ys[0])
        if x >= xs[-1]: return float(ys[-1])
        i = int(np.searchsorted(xs, x) - 1); t = (x - xs[i]) / h[i]
        return float((1 + 2 * t) * (1 - t) ** 2 * ys[i] + t * (1 - t) ** 2 * h[i] * m[i]
                     + t * t * (3 - 2 * t) * ys[i + 1] + t * t * (t - 1) * h[i] * m[i + 1])
    return f


# ------------------------------------------------------------------ armar, hornear y exportar
def empezar():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    PIEZAS.clear(); MARCAS.clear(); random.seed(7)


def _hornear():
    """Sombra de rincón y facilidad de óxido por vértice."""
    todos_v, todos_f = [], []
    for pz in PIEZAS.values():
        b = len(todos_v)
        todos_v += pz.v
        todos_f += [tuple(i + b for i in f) for f, m in zip(pz.f, pz.m) if m not in TRANSPARENTES]
    k = len(todos_v)
    todos_v += [Vector((-9, 0, -9)), Vector((9, 0, -9)), Vector((9, 0, 9)), Vector((-9, 0, 9))]
    todos_f.append((k, k + 1, k + 2, k + 3))
    arbol = BVHTree.FromPolygons(todos_v, todos_f)
    rnd = random.Random(3); dirs = []
    while len(dirs) < 18:
        d = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1)))
        if .1 < d.length < 1: dirs.append(d.normalized())
    for pz in PIEZAS.values():
        ns = [Vector() for _ in pz.v]
        for i, f in enumerate(pz.f):
            if i in pz.n:
                for k, n in zip(f, pz.n[i]): ns[k] += n
            else:
                a = (pz.v[f[1]] - pz.v[f[0]]).cross(pz.v[f[-1]] - pz.v[f[0]])
                for k in f: ns[k] += a
        pz.col = []
        for p, n in zip(pz.v, ns):
            n = n.normalized() if n.length > 1e-12 else Y
            o = p + n * .006; tapado = 0
            for d in dirs:
                if d.dot(n) < 0: d = -d
                h = arbol.ray_cast(o, d, .55)
                if h[0] is not None: tapado += 1 - h[3] / .55
            ao = max(0, 1 - 1.35 * tapado / len(dirs))
            bajo = max(0, min(1, (.75 - p.y) / .6))
            ruido = .5 + .5 * noise.noise(p * 3.1) + .25 * noise.noise(p * 9.0)
            r = max(0, min(1, pz.oxido + .45 * bajo + .35 * (1 - ao) + .45 * (ruido - .5)))
            pz.col.append((r, ao))


def _materiales_vista():
    """Materiales de Blender solo para las fotos (el juego pone los suyos)."""
    out = []
    for nombre in ("vehiculo", "vehiculo_vidrio"):
        m = bpy.data.materials.new(nombre); m.use_nodes = True
        nt = m.node_tree; bs = nt.nodes["Principled BSDF"]
        def attr(n):
            a = nt.nodes.new("ShaderNodeAttribute"); a.attribute_name = n; return a
        base, rm, col = attr("Base"), attr("RM"), attr("Col")
        if nombre == "vehiculo":
            ru = nt.nodes.new("ShaderNodeTexNoise"); ru.inputs["Scale"].default_value = 9; ru.inputs["Detail"].default_value = 8
            ru.inputs["Roughness"].default_value = .7
            tc = nt.nodes.new("ShaderNodeNewGeometry"); nt.links.new(tc.outputs["Position"], ru.inputs["Vector"])
            sep = nt.nodes.new("ShaderNodeSeparateColor"); nt.links.new(col.outputs["Color"], sep.inputs[0])
            srm = nt.nodes.new("ShaderNodeSeparateColor"); nt.links.new(rm.outputs["Color"], srm.inputs[0])
            def mat(op, a, b):
                x = nt.nodes.new("ShaderNodeMath"); x.operation = op; x.use_clamp = op in ("SUBTRACT", "MULTIPLY")
                for i, k in enumerate((a, b)):
                    if isinstance(k, (int, float)): x.inputs[i].default_value = k
                    else: nt.links.new(k, x.inputs[i])
                return x.outputs[0]
            nivel = nt.nodes.new("ShaderNodeValue"); nivel.name = "oxido"; nivel.outputs[0].default_value = .35
            s = mat("ADD", mat("ADD", ru.outputs[0], mat("MULTIPLY", sep.outputs[0], .5)), nivel.outputs[0])
            masc = mat("MULTIPLY", mat("MULTIPLY", mat("SUBTRACT", s, 1.12), 14.0), srm.outputs[2])
            mx = nt.nodes.new("ShaderNodeMix"); mx.data_type = "RGBA"
            nt.links.new(masc, mx.inputs[0]); nt.links.new(base.outputs["Color"], mx.inputs[6])
            rc = nt.nodes.new("ShaderNodeValToRGB"); rc.color_ramp.elements[0].color = (.05, .018, .008, 1); rc.color_ramp.elements[1].color = (.33, .13, .045, 1)
            rc.color_ramp.elements[0].position = .35; rc.color_ramp.elements[1].position = .7
            nt.links.new(ru.outputs[0], rc.inputs[0]); nt.links.new(rc.outputs[0], mx.inputs[7])
            ao = nt.nodes.new("ShaderNodeMix"); ao.data_type = "RGBA"; ao.blend_type = "MULTIPLY"; ao.inputs[0].default_value = 1
            nt.links.new(mx.outputs[2], ao.inputs[6])
            g = nt.nodes.new("ShaderNodeCombineColor")
            k = mat("ADD", mat("MULTIPLY", sep.outputs[1], .75), .25)
            for i in range(3): nt.links.new(k, g.inputs[i])
            nt.links.new(g.outputs[0], ao.inputs[7]); nt.links.new(ao.outputs[2], bs.inputs["Base Color"])
            nt.links.new(mat("ADD", srm.outputs[0], mat("MULTIPLY", masc, .5)), bs.inputs["Roughness"])
            nt.links.new(mat("SUBTRACT", srm.outputs[1], masc), bs.inputs["Metallic"])
        else:
            nt.links.new(base.outputs["Color"], bs.inputs["Base Color"])
            bs.inputs["Roughness"].default_value = .06; bs.inputs["Alpha"].default_value = .28
            m.surface_render_method = "BLENDED"
        out.append(m)
    return out


def armar_objetos():
    _hornear()
    mats = _materiales_vista()
    obs, total = {}, 0
    for pz in PIEZAS.values():
        inv = pz.base.transposed()
        me = bpy.data.meshes.new(pz.nombre)
        me.from_pydata([B(inv @ (p - pz.origen)) for p in pz.v], [], pz.f)
        for m in mats: me.materials.append(m)
        nl = len(me.loops)
        uv0 = np.zeros((nl, 2), np.float32); uv1 = np.zeros((nl, 2), np.float32)
        col = np.ones((nl, 4), np.float32); bas = np.ones((nl, 4), np.float32); rm = np.ones((nl, 4), np.float32)
        nor = [Vector((0, 0, 0))] * nl
        azar = {}
        for i, p in enumerate(me.polygons):
            p.use_smooth = True
            mat = pz.m[i]
            p.material_index = 1 if mat in TRANSPARENTES else 0
            idn, rgb = _dato_mat(mat); _, _, ru, met, cl = TABLA[idn]
            az = azar.setdefault(pz.g[i], random.random())
            ls = slice(p.loop_start, p.loop_start + p.loop_total)
            uv0[ls] = ((idn + .5) / 64, rgb[0])
            uv1[ls] = (rgb[1], rgb[2])
            bas[ls, :3] = _lin(rgb); rm[ls, :3] = (ru, met, 1 if cl in (1, 2, 10) else 0)
            for j, k in enumerate(p.vertices):
                l = p.loop_start + j
                col[l, :3] = (pz.col[k][0], pz.col[k][1], az)
                if i in pz.n: nor[l] = B(inv @ pz.n[i][j])
        # Blender da vuelta la V al exportar: se compensa
        uv0[:, 1] = 1 - uv0[:, 1]; uv1[:, 1] = 1 - uv1[:, 1]
        for n, d in (("UVMap", uv0), ("UV2", uv1)):
            me.uv_layers.new(name=n).data.foreach_set("uv", d.ravel())
        for n, d in (("Col", col), ("Base", bas), ("RM", rm)):
            me.color_attributes.new(n, "FLOAT_COLOR", "CORNER").data.foreach_set("color", d.ravel())
        me.color_attributes.active_color_index = 0; me.color_attributes.render_color_index = 0
        bm = bmesh.new(); bm.from_mesh(me)
        for e in bm.edges:
            if len(e.link_faces) == 2 and e.link_faces[0].normal.angle(e.link_faces[1].normal, 0) > math.radians(40):
                e.smooth = False
        bm.to_mesh(me); bm.free()
        if pz.n: me.normals_split_custom_set(nor)
        # fuera el material que no usa
        usa = {p.material_index for p in me.polygons}
        if usa == {0}: me.materials.pop(index=1)
        elif usa == {1}:
            me.materials.pop(index=0)
        ob = bpy.data.objects.new(pz.nombre, me)
        ob.matrix_world = _matriz(pz.origen, pz.base)
        bpy.context.scene.collection.objects.link(ob)
        obs[pz.nombre] = ob
        total += sum(len(p.vertices) - 2 for p in me.polygons)
    for pz in PIEZAS.values():
        if pz.padre:
            h, p = obs[pz.nombre], obs[pz.padre]
            mw = h.matrix_world.copy()
            h.parent = p; h.matrix_parent_inverse = Matrix.Identity(4)
            h.matrix_basis = _matriz(PIEZAS[pz.padre].origen, PIEZAS[pz.padre].base).inverted() @ mw
    for n, pos, mira, arr in MARCAS:
        z = -mira; x = arr.cross(z).normalized(); y = z.cross(x)
        e = bpy.data.objects.new(n, None); e.empty_display_size = .1
        e.matrix_world = _matriz(pos, Matrix((x, y, z)).transposed())
        bpy.context.scene.collection.objects.link(e)
    return total


def _matriz(pos, base):
    c = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))           # Godot -> Blender
    return Matrix.Translation(B(pos)) @ (c @ base @ c.transposed()).to_4x4()


def terminar(clave, fotos=True, oxido=0.35, camara_dentro=None):
    """Hornea, exporta assets/vehiculos/nuevos/<clave>.glb y saca la hoja de fotos."""
    total = armar_objetos()
    os.makedirs(SALIDA, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(SALIDA, clave + ".glb"), export_format="GLB", export_yup=True,
                              export_apply=True, export_animations=False, export_vertex_color="ACTIVE",
                              export_all_vertex_colors=False, export_tangents=False)
    print("== %s: %d triángulos, %d piezas, %d marcas" % (clave, total, len(PIEZAS), len(MARCAS)))
    _guardar_tabla()
    if fotos:
        import foto
        foto.hoja(clave, oxido, camara_dentro)


def _guardar_tabla():
    """El shader del juego lee esta misma tabla."""
    ruta = os.path.join(REPO, "assets", "shaders", "vehiculo_tabla.gdshaderinc")
    txt = "// Lo escribe _referencias/blender/vehiculos/nucleo.py: no tocar a mano.\n// (rugosidad, metal, clase) de cada material\n"
    txt += "const vec3 TABLA_VEHICULO[%d] = {\n" % len(TABLA)
    txt += ",\n".join("\tvec3(%.3f, %.3f, %.1f)" % (t[2], t[3], t[4]) for t in TABLA) + "\n};\n"
    if not os.path.exists(ruta) or open(ruta).read() != txt:
        open(ruta, "w").write(txt)
