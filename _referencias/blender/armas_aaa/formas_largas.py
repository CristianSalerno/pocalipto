"""Formas para las armas largas (doscanos y cerrojo) y las vainas.

COORDENADAS (en milímetros al llamar, metros en la malla):
  f = hacia la boca del cañón, y = arriba, x = derecha.  Origen = palma de la mano derecha.
  En Blender: X = x, Y = f, Z = y.  Al exportar a Godot queda cañón a -Z y arriba +Y.
Cada pieza móvil es un NODO con su pivote; las mallas se construyen ya en su sitio (posición de reposo).
"""
import bpy, bmesh, math
from mathutils import Vector, Matrix

MM = .001
NODOS = {}          # nombre -> {"padre", "pivote", "mallas": [obj]}
MARCAS = {}         # nombre -> (posición, padre)


def limpiar():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    NODOS.clear(); MARCAS.clear()


def V(f, y, x=0.0):
    return Vector((x * MM, f * MM, y * MM))


def nodo(nombre, pivote=(0, 0, 0), padre=None):
    NODOS[nombre] = {"padre": padre, "pivote": V(*pivote), "mallas": []}
    return nombre


def marca(nombre, f, y, x=0.0, padre="arma"):
    MARCAS[nombre] = (V(f, y, x), padre)


def material(nombre):
    m = bpy.data.materials.get(nombre)
    if not m:
        m = bpy.data.materials.new(nombre)
    return m


def malla(verts, caras, mat, nombre="m"):
    me = bpy.data.meshes.new(nombre)
    me.from_pydata([tuple(v) for v in verts], [], caras)
    me.materials.append(material(mat))
    o = bpy.data.objects.new(nombre, me)
    bpy.context.scene.collection.objects.link(o)
    bm = bmesh.new(); bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    return o


def pon(nodo_, *objs):
    """Mete las mallas en un nodo."""
    for o in objs:
        NODOS[nodo_]["mallas"].append(o)
    return objs[0]


# ---------------------------------------------------------------- formas básicas
def loft(secs, mat, tapas=True, cerrado=False):
    n = len(secs[0]); v = [p for s in secs for p in s]; c = []
    m = len(secs)
    for i in range(m if cerrado else m - 1):
        a, b = i * n, ((i + 1) % m) * n
        c += [(a + k, a + (k + 1) % n, b + (k + 1) % n, b + k) for k in range(n)]
    if tapas and not cerrado:
        c += [tuple(range(n)), tuple(range((m - 1) * n, m * n))]
    return malla(v, c, mat)


def torno(perfil, y, x, mat, seg=24, eje="f", centro=0.0):
    """Revolución. perfil = [(a lo largo, radio)]; radio 0 cierra en punta. eje 'f' (cañón), 'x' o 'y'.
    Para eje 'x': y, x -> (f, y) del centro.  Para eje 'y': (f, x)."""
    vs, cs, filas = [], [], []
    for a, r in perfil:
        fila = []
        if r <= 1e-6:
            fila = [len(vs)] * seg
            vs.append(_eje(eje, a, 0, 0, y, x))
        else:
            for k in range(seg):
                w = 2 * math.pi * (k + .5) / seg
                fila.append(len(vs)); vs.append(_eje(eje, a, r * math.cos(w), r * math.sin(w), y, x))
        filas.append(fila)
    for A, B in zip(filas, filas[1:]):
        for k in range(seg):
            q = []
            for i in (A[k], A[(k + 1) % seg], B[(k + 1) % seg], B[k]):
                if i not in q: q.append(i)
            if len(q) > 2: cs.append(tuple(q))
    for fila, (a, r) in ((filas[0], perfil[0]), (filas[-1], perfil[-1])):
        if r > 1e-6: cs.append(tuple(fila))
    return malla(vs, cs, mat)


def _eje(eje, a, u, w, p, q):
    if eje == "f": return V(a, p + w, q + u)
    if eje == "x": return V(p + u, q + w, a)
    return V(p + u, a, q + w)


def cano_hueco(ext, bore, y, x, mat, seg=24):
    """Tubo: ext = [(f, r)] por fuera de atrás a delante; bore = [(f, r)] por dentro de delante a atrás (cierra al fondo)."""
    return torno_abierto(ext + bore, y, x, mat, seg)


def torno_abierto(perfil, y, x, mat, seg=24):
    """Revolución de un perfil cerrado sobre sí mismo (anillo): el último punto se une con el primero."""
    secs = [[V(a, y + r * math.sin(w), x + r * math.cos(w)) for w in [2 * math.pi * (k + .5) / seg for k in range(seg)]] for a, r in perfil]
    return loft(secs, mat, cerrado=True)


def prisma(pol, a0, a1, plano, mat):
    """Silueta [(u, v)] con grosor. plano 'fy' (de lado, grosor en x), 'xy' (de frente, grosor en f), 'fx' (planta, grosor en y)."""
    f = {"fy": lambda u, v, a: V(u, v, a), "xy": lambda u, v, a: V(a, v, u), "fx": lambda u, v, a: V(u, a, v)}[plano]
    n = len(pol)
    vs = [f(u, v, a0) for u, v in pol] + [f(u, v, a1) for u, v in pol]
    cs = [tuple(range(n)), tuple(range(n, 2 * n))] + [(k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n)]
    return malla(vs, cs, mat)


def caja(f, y, x, df, dy, dx, mat):
    return prisma([(f - df / 2, y - dy / 2), (f + df / 2, y - dy / 2), (f + df / 2, y + dy / 2), (f - df / 2, y + dy / 2)], x - dx / 2, x + dx / 2, "fy", mat)


def redondear(pol, r, n=4):
    """Redondea las esquinas de una silueta. r número o lista por punto."""
    s = []; N = len(pol)
    for i, p in enumerate(pol):
        ri = r[i] if isinstance(r, (list, tuple)) else r
        p = Vector(p); a = Vector(pol[i - 1]) - p; b = Vector(pol[(i + 1) % N]) - p
        if ri <= 0: s.append(tuple(p)); continue
        ang = a.angle(b); d = min(ri / math.tan(ang / 2), a.length * .48, b.length * .48)
        A, B = p + a.normalized() * d, p + b.normalized() * d
        for k in range(n + 1):
            t = k / n; s.append(tuple(A * (1 - t) ** 2 + p * 2 * t * (1 - t) + B * t * t))
    return s


def oval(cu, cv, ru, rv, n=20, e=2.0):
    s = []
    for k in range(n):
        w = 2 * math.pi * k / n; c, q = math.cos(w), math.sin(w)
        s.append((cu + math.copysign(abs(c) ** (2 / e), c) * ru, cv + math.copysign(abs(q) ** (2 / e), q) * rv))
    return s


def ranura(cu, cv, largo, ancho, n=6):
    """Óvalo de lados rectos (ojal)."""
    r = ancho / 2; d = largo / 2 - r; s = []
    for c, a0 in ((cu + d, -math.pi / 2), (cu - d, math.pi / 2)):
        s += [(c + r * math.cos(a0 + math.pi * k / n), cv + r * math.sin(a0 + math.pi * k / n)) for k in range(n + 1)]
    return s


def pchip(tabla):
    """Interpola suave sin pasarse. tabla = [(f, valor)]"""
    xs = [t[0] for t in tabla]; ys = [t[1] for t in tabla]; n = len(xs)
    h = [xs[i + 1] - xs[i] for i in range(n - 1)]; d = [(ys[i + 1] - ys[i]) / h[i] for i in range(n - 1)]
    m = [d[0]] + [0 if d[i - 1] * d[i] <= 0 else 2 * d[i - 1] * d[i] / (d[i - 1] + d[i]) for i in range(1, n - 1)] + [d[-1]]

    def g(x):
        if x <= xs[0]: return ys[0]
        if x >= xs[-1]: return ys[-1]
        i = max(k for k in range(n - 1) if xs[k] <= x)
        t = (x - xs[i]) / h[i]
        return ((2 * t ** 3 - 3 * t * t + 1) * ys[i] + (t ** 3 - 2 * t * t + t) * h[i] * m[i]
                + (-2 * t ** 3 + 3 * t * t) * ys[i + 1] + (t ** 3 - t * t) * h[i] * m[i + 1])
    return g


def seccion(f, yt, yb, w, e=2.4, huevo=0.0, seg=28, crece=0.0, x=0.0):
    """Corte de madera a la altura f: techo yt, piso yb, medio ancho w, e = cuadratura, huevo > 0 = más fino arriba."""
    yt += crece; yb -= crece; w += crece
    c, h = (yt + yb) / 2, (yt - yb) / 2; s = []
    for k in range(seg):
        a = 2 * math.pi * (k + .5) / seg; co, si = math.cos(a), math.sin(a)
        u = math.copysign(abs(co) ** (2 / e), co); q = math.copysign(abs(si) ** (2 / e), si)
        s.append(V(f, c + h * q, x + w * u * (1 - huevo * q)))
    return s


def curva(p0, p1, p2, p3=None, n=8):
    """Puntos (f, y, x) de una Bézier."""
    P = [Vector(p) for p in (p0, p1, p2, p3) if p is not None]
    s = []
    for k in range(n + 1):
        t = k / n; Q = P[:]
        while len(Q) > 1: Q = [a.lerp(b, t) for a, b in zip(Q, Q[1:])]
        s.append(tuple(Q[0]))
    return s


def barra(camino, medidas, mat, seg=12, e=2.0, lado=(0, 0, 1), cerrado=False):
    """Barre un óvalo por un camino [(f, y, x)]. medidas = (medio ancho, medio alto) o lista. 'lado' = dirección (f,y,x) del ancho."""
    P = [V(*p) for p in camino]; n = len(P); secs = []
    L0 = V(*lado).normalized()
    for i, p in enumerate(P):
        a = P[(i - 1) % n] if (i or cerrado) else p; b = P[(i + 1) % n] if (i < n - 1 or cerrado) else p
        t = (b - a).normalized(); L = (L0 - t * L0.dot(t)).normalized(); A = t.cross(L)
        w, h = medidas[i] if isinstance(medidas, list) else medidas
        s = []
        for k in range(seg):
            g = 2 * math.pi * (k + .5) / seg; c, q = math.cos(g), math.sin(g)
            s.append(p + L * math.copysign(abs(c) ** (2 / e), c) * w * MM + A * math.copysign(abs(q) ** (2 / e), q) * h * MM)
        secs.append(s)
    return loft(secs, mat, cerrado=cerrado)


def bola(f, y, x, r, mat, seg=16, an=10):
    return torno([(f - r * math.cos(math.pi * k / an), 0 if k in (0, an) else r * math.sin(math.pi * k / an)) for k in range(an + 1)], y, x, mat, seg)


# ---------------------------------------------------------------- operaciones
def _aplicar(o):
    dg = bpy.context.evaluated_depsgraph_get(); dg.update()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
    o.modifiers.clear(); viejo = o.data; o.data = me; bpy.data.meshes.remove(viejo)
    return o


def _bool(o, otros, op):
    for c in otros:
        m = o.modifiers.new("b", "BOOLEAN"); m.operation = op; m.solver = "EXACT"; m.object = c; m.use_self = False
        m.material_mode = "TRANSFER"
        _aplicar(o)
        bpy.data.objects.remove(c)
    bm = bmesh.new(); bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=2e-6)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=2e-6)
    bm.to_mesh(o.data); bm.free()
    return o


def corta(o, *c): return _bool(o, c, "DIFFERENCE")
def une(o, *c): return _bool(o, c, "UNION")
def cruza(o, *c): return _bool(o, c, "INTERSECT")


def copia(o):
    n = o.copy(); n.data = o.data.copy(); bpy.context.scene.collection.objects.link(n); return n


def bisel(o, w, seg=2, ang=32, tope=True):
    m = o.modifiers.new("bis", "BEVEL"); m.width = w * MM; m.segments = seg; m.limit_method = "ANGLE"; m.angle_limit = math.radians(ang)
    m.use_clamp_overlap = tope; m.miter_outer = "MITER_ARC" if seg > 1 else "MITER_SHARP"; m.harden_normals = False
    return _aplicar(o)


def espejo(o, eje_x=0.0):
    """Copia al otro lado."""
    n = copia(o)
    for v in n.data.vertices: v.co.x = 2 * eje_x * MM - v.co.x
    n.data.flip_normals()
    return n


def mueve(o, df=0, dy=0, dx=0):
    d = V(df, dy, dx)
    for v in o.data.vertices: v.co += d
    return o


def gira(o, grados, centro, eje="x"):
    """Gira la malla alrededor de un punto (f, y, x). eje 'x' positivo = la punta sube; 'y' ; 'f' positivo = la derecha sube."""
    c = V(*centro); w = {"x": Vector((1, 0, 0)), "y": Vector((0, 0, 1)), "f": Vector((0, -1, 0))}[eje]
    M = Matrix.Translation(c) @ Matrix.Rotation(math.radians(grados), 4, w) @ Matrix.Translation(-c)
    o.data.transform(M); return o


def tornillo(f, y, x, r, mat="acero_oscuro", lado=1, alto=.7, giro=20, seg=14, eje="x"):
    """Cabeza de tornillo con ranura, mirando hacia ±x (eje 'x') o ±y (eje 'y'; ahí x es la altura y 'y' el costado)."""
    if eje == "x":
        o = torno([(x - 2 * lado, r), (x + alto * .55 * lado, r), (x + alto * lado, r * .82)], f, y, mat, seg, "x")
        c = caja(f, y, x + alto * lado, r * 2.6, r * .3, .9, mat); gira(c, giro, (f, y, x), "x")
    else:
        o = torno([(y - 2 * lado, r), (y + alto * .55 * lado, r), (y + alto * lado, r * .82)], f, x, mat, seg, "y")
        c = caja(f, y + alto * lado, x, r * 2.6, .9, r * .3, mat); gira(c, giro, (f, y, x), "y")
    return corta(o, c)


# ---------------------------------------------------------------- cierre
def cerrar(angulo=38):
    """Une las mallas de cada nodo en una, con cantos marcados y normales limpias. Devuelve {nombre: objeto}."""
    res = {}
    for nom, d in NODOS.items():
        obs = d["mallas"]
        if obs:
            for o in obs:
                o.data.set_sharp_from_angle(angle=math.radians(angulo))
            with bpy.context.temp_override(active_object=obs[0], selected_editable_objects=obs, object=obs[0]):
                bpy.ops.object.join()
            o = obs[0]
            for p in o.data.polygons: p.use_smooth = True
            m = o.modifiers.new("wn", "WEIGHTED_NORMAL"); m.keep_sharp = True; m.weight = 60
        else:
            o = bpy.data.objects.new(nom, None); bpy.context.scene.collection.objects.link(o)
        o.name = nom; res[nom] = o
    return res


def triangulos(objs):
    s = 0
    for o in objs:
        if o.type == "MESH": s += sum(len(p.vertices) - 2 for p in o.data.polygons)
    return s
