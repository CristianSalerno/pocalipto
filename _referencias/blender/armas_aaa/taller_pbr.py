"""Taller común de las armas AAA: modelado duro + materiales procedurales + horneado PBR. Guía: TALLER.md

COORDENADAS. Se modela en MILÍMETROS. Un punto es (f, y, x): f = adelante (hacia la boca), y = arriba,
x = derecha del que apunta. Origen = centro de la palma derecha en la empuñadura.
En Blender eso es X=x, Y=f, Z=y; al exportar a GLB queda cañón a -Z y arriba +Y, en metros.
"""
import bpy, bmesh, math, os, random, subprocess, sys
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

AQUI = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(AQUI, "..", "..", ".."))
GLB = os.path.join(REPO, "assets", "armas")
TEX = os.path.join(REPO, "assets", "texturas", "armas")
TEMP = os.environ.get("TALLER_TEMP", "/tmp/armas_aaa")
PIEZAS = {}      # nombre -> objeto malla
VACIOS = {}
MM = .001


def V(f, y, x=0.0):
    return Vector((x, f, y))


# ------------------------------------------------------------------ escena
def nuevo():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    PIEZAS.clear(); VACIOS.clear(); _MATS.clear(); LIENZOS.clear()
    os.makedirs(TEMP, exist_ok=True)
    e = bpy.context.scene
    e.render.engine = "CYCLES"
    e.render.threads_mode = "FIXED"; e.render.threads = 2
    try:
        p = bpy.context.preferences.addons["cycles"].preferences
        p.compute_device_type = "METAL"; p.get_devices()
        for d in p.devices: d.use = d.type == "METAL"
        e.cycles.device = "GPU"
    except Exception as x:
        print("sin GPU:", x); e.cycles.device = "CPU"
    return e


def _obj(bm, mat, nombre="p"):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(nombre); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(nombre, me); bpy.context.scene.collection.objects.link(o)
    me.materials.append(material(mat))
    return o


def _solo(o):
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True); bpy.context.view_layer.objects.active = o


def _aplicar(o):
    """Aplica todos los modificadores."""
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
    o.modifiers.clear(); viejo = o.data; o.data = me
    bpy.data.meshes.remove(viejo)
    return o


# ------------------------------------------------------------------ formas
def redondear(perfil, seg=4):
    """Perfil [(a, b) o (a, b, radio)]: redondea las esquinas que traen radio."""
    n = len(perfil); sal = []
    for i, p in enumerate(perfil):
        r = p[2] if len(p) > 2 else 0
        c = Vector(p[:2])
        if r <= 0: sal.append(tuple(c)); continue
        a, b = Vector(perfil[i - 1][:2]) - c, Vector(perfil[(i + 1) % n][:2]) - c
        la, lb = a.length, b.length; a.normalize(); b.normalize()
        ang = a.angle(b) / 2
        if ang > math.pi / 2 - .02: sal.append(tuple(c)); continue
        t = min(r / math.tan(ang), la * .49, lb * .49); r = t * math.tan(ang)
        o = c + (a + b).normalized() * (r / math.sin(ang))
        u, v = c + a * t - o, c + b * t - o
        giro = u.angle_signed(v)
        k = max(1, round(seg * abs(giro) / (math.pi / 2)))
        for j in range(k + 1):
            w = -giro * j / k
            sal.append((o.x + u.x * math.cos(w) - u.y * math.sin(w), o.y + u.x * math.sin(w) + u.y * math.cos(w)))
    lim = []
    for p in sal:
        if not lim or (Vector(p) - Vector(lim[-1])).length > .01: lim.append(p)
    if (Vector(lim[0]) - Vector(lim[-1])).length < .01: lim.pop()
    return lim


def extruir(perfil, x0, x1, mat, bisel=.4, seg=4, bseg=1, eje="x"):
    """Silueta con grosor. eje 'x': perfil (f, y) y grosor en x · 'f': perfil (x, y) y grosor en f · 'y': perfil (f, x) y grosor en y."""
    pts = redondear(perfil, seg)
    p3 = {"x": lambda a, b, c: V(a, b, c), "f": lambda a, b, c: V(c, b, a), "y": lambda a, b, c: V(a, c, b)}[eje]
    bm = bmesh.new()
    A = [bm.verts.new(p3(a, b, x0)) for a, b in pts]; B = [bm.verts.new(p3(a, b, x1)) for a, b in pts]
    fa, fb = bm.faces.new(A), bm.faces.new(B)
    n = len(pts)
    for i in range(n): bm.faces.new((A[i], A[(i + 1) % n], B[(i + 1) % n], B[i]))
    if bisel > 0:
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bmesh.ops.bevel(bm, geom=list(set(fa.edges) | set(fb.edges)), offset=bisel, segments=bseg, profile=.5, affect="EDGES", clamp_overlap=True)
    return _obj(bm, mat)


def caja(f, y, x, mat, bisel=.4, bseg=1):
    """Caja con rangos f=(a,b), y=(a,b), x=(a,b) y todos los cantos matados."""
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        v.co = V(*[(r[0] + r[1]) / 2 + s * (r[1] - r[0]) for r, s in ((f, v.co.y), (y, v.co.z), (x, v.co.x))])
    if bisel > 0: bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bisel, segments=bseg, profile=.5, affect="EDGES", clamp_overlap=True)
    return _obj(bm, mat)


def loft(anillos, mat, tapas=True, cerrado=False):
    """Une anillos de puntos (todos con la misma cantidad)."""
    bm = bmesh.new()
    vs = [[bm.verts.new(p) for p in a] for a in anillos]; n = len(vs[0])
    pares = list(zip(vs, vs[1:])) + ([(vs[-1], vs[0])] if cerrado else [])
    for a, b in pares:
        for i in range(n):
            q = [a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]]
            bm.faces.new(q)
    if tapas and not cerrado:
        bm.faces.new(vs[0]); bm.faces.new(vs[-1])
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.002)
    return _obj(bm, mat)


def ovalo(centro, u, v, a, b, n=2.0, seg=24):
    """Superelipse: n=2 elipse, n=4 casi rectángulo redondeado. u, v = ejes."""
    sal = []
    for k in range(seg):
        w = math.tau * (k + .5) / seg; c, s = math.cos(w), math.sin(w)
        sal.append(centro + u * (a * math.copysign(abs(c) ** (2 / n), c)) + v * (b * math.copysign(abs(s) ** (2 / n), s)))
    return sal


def cuerpo(est, mat, seg=24, eje="f"):
    """Volumen por secciones. eje 'f': [(f, y, medio_ancho_x, medio_alto, n)] · eje 'y' (mangos): [(y, f, medio_ancho_x, medio_largo_f, n)]."""
    if eje == "f": an = [ovalo(V(e[0], e[1]), Vector((1, 0, 0)), Vector((0, 0, 1)), e[2], e[3], e[4] if len(e) > 4 else 2.4, seg) for e in est]
    else: an = [ovalo(V(e[1], e[0]), Vector((1, 0, 0)), Vector((0, 1, 0)), e[2], e[3], e[4] if len(e) > 4 else 2.4, seg) for e in est]
    return loft(an, mat)


def revolucion(perfil, y, x, mat, seg=24, eje="f", f=0.0, arco=math.tau, desde=0.0):
    """Torno: perfil [(radio, a lo largo)]. eje 'f' (cañones, centro y,x), 'x' (pasadores: centro f,y; largo en x) o 'y' (centro f,x)."""
    bm = bmesh.new(); lleno = abs(arco - math.tau) < 1e-6
    k = seg if lleno else seg + 1; an = []
    for r, l in perfil:
        fila = []
        for i in range(k):
            w = desde + arco * i / seg; c, s = r * math.cos(w), r * math.sin(w)
            fila.append(bm.verts.new({"f": V(l, y + s, x + c), "x": V(f + c, y + s, l), "y": V(f + c, l, x + s)}[eje]))
        an.append(fila)
    for a, b in zip(an, an[1:]):
        for i in range(seg):
            j = (i + 1) % k
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.002)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=.002)
    if lleno: bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary], sides=0)
    return _obj(bm, mat)


def cilindro(f, y, x, r, mat, eje="x", bisel=.3, seg=20):
    """Cilindro macizo; el rango (a, b) va en la coordenada del eje y las otras dos son el centro."""
    a, b = {"f": f, "y": y, "x": x}[eje]; s = 1 if b > a else -1
    pr = [(0, a), (r - bisel, a), (r, a + s * bisel), (r, b - s * bisel), (r - bisel, b), (0, b)] if bisel else [(0, a), (r, a), (r, b), (0, b)]
    if eje == "f": return revolucion(pr, y, x, mat, seg, "f")
    if eje == "x": return revolucion(pr, y, 0, mat, seg, "x", f=f)
    return revolucion(pr, 0, x, mat, seg, "y", f=f)


def tubo(f0, f1, y, x, r, r_int, mat, bisel=.4, seg=24, hondo=None):
    """Caño hueco a lo largo de f (hueco pasante, o sólo 'hondo' mm desde f1)."""
    b = bisel
    if hondo:
        return revolucion([(0, f0), (r - b, f0), (r, f0 + b), (r, f1 - b), (r - b, f1), (r_int + b, f1), (r_int, f1 - b), (r_int, f1 - hondo), (0, f1 - hondo)], y, x, mat, seg)
    p = [(r_int, f0 + b), (r_int + b, f0), (r - b, f0), (r, f0 + b), (r, f1 - b), (r - b, f1), (r_int + b, f1), (r_int, f1 - b), (r_int, f0 + b)]
    return revolucion(p, y, x, mat, seg)


def barrido(camino, radio, mat, seg=10, ovalado=(1, 1), ref=Vector((1, 0, 0)), n=2.0, cerrado=False):
    """Sección (elipse/superelipse) que sigue un camino de V(). radio: número o lista. ovalado = (en ref, en la otra)."""
    k = len(camino); an = []
    for i, p in enumerate(camino):
        a = camino[(i - 1) % k] if (i or cerrado) else p; b = camino[(i + 1) % k] if (i < k - 1 or cerrado) else p
        t = (b - a).normalized(); u = (ref - t * ref.dot(t)).normalized(); v = t.cross(u)
        r = radio[i] if hasattr(radio, "__len__") else radio
        an.append(ovalo(p, u, v, r * ovalado[0], r * ovalado[1], n, seg))
    return loft(an, mat, cerrado=cerrado)


def bezier(*p, n=8):
    p = list(p); sal = []
    for i in range(n + 1):
        t = i / n; q = p
        while len(q) > 1: q = [a.lerp(b, t) for a, b in zip(q, q[1:])]
        sal.append(q[0])
    return sal


def resorte(f0, f1, y, x, r, hilo, vueltas, mat, seg=6, pasos=10):
    n = int(vueltas * pasos)
    return barrido([V(f0 + (f1 - f0) * i / n, y + r * math.sin(math.tau * i / pasos), x + r * math.cos(math.tau * i / pasos)) for i in range(n + 1)], hilo, mat, seg, ref=Vector((0, 1, .01)))


def remache(f, y, x, r, mat, alto=.8, seg=12):
    """Cabeza abombada en un costado; x con signo = la cara donde se apoya."""
    s = 1 if x > 0 else -1
    return revolucion([(r, x - s * .4), (r * .94, x + s * alto * .45), (r * .58, x + s * alto * .92), (0, x + s * alto)], y, 0, mat, seg, "x", f=f)


def tornillo(f, y, x, r, mat, alto=.6, giro=.5, ranura=True, seg=16):
    """Tornillo con ranura en un costado."""
    s = 1 if x > 0 else -1
    o = revolucion([(0, x - s), (r, x - s), (r, x + s * alto * .7), (r - .3, x + s * alto), (0, x + s * alto)], y, 0, mat, seg, "x", f=f)
    if ranura:
        c = caja((-r * 1.3, r * 1.3), (-r * .14, r * .14), (x + s * alto * .1, x + s * (alto + 1)) if s > 0 else (x - (alto + 1), x - alto * .1), mat, 0)
        c.data.transform(Matrix.Translation(V(f, y)) @ Matrix.Rotation(giro, 4, "X"))
        restar(o, c)
    return o


# ------------------------------------------------------------------ transformar y combinar
def girar(o, grados, centro, eje="x"):
    """Gira la malla alrededor de un punto V(). eje 'x' (cabeceo), 'f' (ladeo), 'y' (guiñada)."""
    m = Matrix.Translation(centro) @ Matrix.Rotation(math.radians(grados), 4, {"x": "X", "f": "Y", "y": "Z"}[eje]) @ Matrix.Translation(-centro)
    o.data.transform(m); return o


def mover(o, f=0, y=0, x=0):
    o.data.transform(Matrix.Translation(V(f, y, x))); return o


def copia(o):
    c = o.copy(); c.data = o.data.copy(); bpy.context.scene.collection.objects.link(c); return c


def espejo(o):
    """Copia reflejada al otro costado (x → -x)."""
    c = copia(o); c.data.transform(Matrix.Scale(-1, 4, (1, 0, 0))); c.data.flip_normals(); return c


def _bool(o, otros, modo, solver="EXACT"):
    """Booleano con comprobación: si el volumen que sale es imposible, prueba con otro motor de cálculo y avisa."""
    for c in otros:
        viejo = o.data.copy(); va, vc = abs(_volumen(o)), abs(_volumen(c)); hol = .01 * va + 1
        for s in [solver] + [x for x in ("EXACT", "MANIFOLD", "FLOAT") if x != solver]:
            m = o.modifiers.new("b", "BOOLEAN"); m.object = c; m.operation = modo; m.solver = s
            if s == "EXACT": m.material_mode = "TRANSFER"
            elif c.data.materials[0].name not in [x.name for x in o.data.materials]:
                for x in c.data.materials: o.data.materials.append(x)       # estos motores casan los materiales por su ranura
            _aplicar(o)
            v = _volumen(o)
            if modo == "DIFFERENCE": bien = va - vc - hol <= v <= va + hol
            elif modo == "UNION": bien = max(va, vc) - hol <= v <= va + vc + hol
            else: bien = 0 < v <= min(va, vc) + hol
            if bien and len(o.data.vertices): break
            print("booleano raro (%s %s): %.0f y %.0f -> %.0f" % (modo, s, va, vc, v)); o.data = viejo.copy()
        else: print("¡OJO! booleano sin hacer", modo)
        bpy.data.objects.remove(c)
    bm = bmesh.new(); bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.004)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=.004)
    bmesh.ops.dissolve_limit(bm, angle_limit=.004, verts=bm.verts, edges=bm.edges, delimit={"MATERIAL"})
    bm.to_mesh(o.data); bm.free()
    return o


def restar(o, *otros): return _bool(o, otros, "DIFFERENCE")
def sumar(o, *otros): return _bool(o, otros, "UNION")
def cruzar(o, *otros): return _bool(o, otros, "INTERSECT")


def biselar(o, ancho=.4, seg=1, angulo=32):
    """Mata los cantos vivos que queden (después de los booleanos). Si el resultado se rompe, lo deja como estaba."""
    a = _volumen(o); caja_a = [Vector(c) for c in o.bound_box]; viejo = o.data.copy()
    m = o.modifiers.new("b", "BEVEL"); m.width = ancho; m.segments = seg; m.limit_method = "ANGLE"
    m.angle_limit = math.radians(angulo); m.use_clamp_overlap = True; m.miter_outer = "MITER_ARC" if seg > 1 else "MITER_SHARP"
    _aplicar(o)
    b = _volumen(o)
    if abs(a - b) > .06 * abs(a) + 1 or any((Vector(c) - d).length > ancho * 2 for c, d in zip(o.bound_box, caja_a)):
        print("bisel descartado: volumen", round(a, 1), "->", round(b, 1)); o.data = viejo
    return o


def _volumen(o):
    bm = bmesh.new(); bm.from_mesh(o.data); v = bm.calc_volume(); bm.free(); return v


# ------------------------------------------------------------------ piezas y vacíos
def pieza(nombre, objetos, pivote=(0, 0, 0), padre=None, escala_uv=1.0):
    """Une varios objetos en un nodo. pivote (f, y, x) en mm = su eje de giro. padre = nombre de otra pieza."""
    objetos = [o for o in objetos if o]
    base = objetos[0]
    if len(objetos) > 1:
        bpy.ops.object.select_all(action="DESELECT")
        for o in objetos: o.select_set(True)
        bpy.context.view_layer.objects.active = base
        bpy.ops.object.join()
    base.name = nombre; base.data.name = nombre
    p = V(*pivote); base.data.transform(Matrix.Translation(-p)); base.location = p
    base["escala_uv"] = escala_uv; base["padre"] = padre or ""
    PIEZAS[nombre] = base
    return base


def vacio(nombre, punto, padre=None):
    """Node3D sin malla (boca, expulsion, mira_atras, agarre_izq…). punto (f, y, x) en mm."""
    o = bpy.data.objects.new(nombre, None); bpy.context.scene.collection.objects.link(o)
    o.location = V(*punto); o["padre"] = padre or ""; o.empty_display_size = 3
    VACIOS[nombre] = o; return o


def quitar_ocultas(o, radio=400, rayos=26):
    """Borra las caras que no se ven desde ningún lado (interiores de sólidos que se atraviesan). Mira sólo su propia pieza."""
    bm = bmesh.new(); bm.from_mesh(o.data); bm.normal_update()
    arbol = BVHTree.FromBMesh(bm); rnd = random.Random(5); dirs = []
    while len(dirs) < rayos:
        d = Vector([rnd.uniform(-1, 1) for _ in range(3)])
        if .1 < d.length < 1: dirs.append(d.normalized())
    fuera = []
    for f in bm.faces:
        c = f.calc_center_median(); pts = [c] + [v.co.lerp(c, .12) for v in f.verts] + [e.verts[0].co.lerp(e.verts[1].co, .5).lerp(c, .1) for e in f.edges]
        ve = False
        for p in pts:
            for d in dirs + [f.normal]:
                if d.dot(f.normal) < 0: d = -d
                # visible = el rayo escapa o llega a una cara por delante
                h = arbol.ray_cast(p + f.normal * .01, d, radio)
                if h[0] is None or (h[1].dot(d) < 0 and h[3] > .6): ve = True; break
            if ve: break
        if not ve: fuera.append(f)
    n = len(fuera)
    bmesh.ops.delete(bm, geom=fuera, context="FACES"); bm.to_mesh(o.data); bm.free()
    return n


def suavizar(o, angulo=38):
    """Normales ponderadas por área con cantos vivos por ángulo: da el brillo limpio de las piezas de acero."""
    for p in o.data.polygons: p.use_smooth = True
    bm = bmesh.new(); bm.from_mesh(o.data)
    lim = math.radians(angulo)
    for e in bm.edges: e.smooth = len(e.link_faces) == 2 and e.calc_face_angle(0) < lim
    bm.to_mesh(o.data); bm.free()
    m = o.modifiers.new("n", "WEIGHTED_NORMAL"); m.keep_sharp = True; m.weight = 80; m.mode = "FACE_AREA"
    _aplicar(o)


def triangulos(objs=None):
    return sum(len(p.vertices) - 2 for o in (objs or PIEZAS.values()) for p in o.data.polygons)


# ------------------------------------------------------------------ grabados (estrellas, números, rayas): ver grabados.py
LIENZOS = {}


def lienzo(lado, ruta_npy, desde=None):
    """Carga un lienzo de grabados.py. lado: 'der', 'izq', 'sup' (visto de arriba) o 'tras' (visto de atrás).
    desde: altura mínima (mm) donde se marca, para que lo de arriba no caiga también en las piezas de abajo."""
    d = np.load(ruta_npy, allow_pickle=True).item()
    a = d["pix"]; h, w = a.shape[:2]
    im = bpy.data.images.new("lienzo_" + lado, w, h, alpha=True, float_buffer=True, is_data=True)
    im.alpha_mode = "CHANNEL_PACKED"
    im.pixels.foreach_set(a[::-1].astype(np.float32).ravel()); im.update()
    LIENZOS[lado] = (im, d["u0"], d["u1"], d["v0"], d["v1"], desde)


# ------------------------------------------------------------------ materiales procedurales
class _N:
    """Un pequeño idioma para escribir nodos: n.ruido(...), n.mas(a, b)…"""
    def __init__(s, arbol): s.a = arbol
    def nodo(s, tipo, **k):
        x = s.a.nodes.new(tipo)
        for c, v in k.items(): setattr(x, c, v)
        return x
    def pon(s, ent, v):
        if isinstance(v, bpy.types.NodeSocket): s.a.links.new(v, ent)
        elif v is not None:
            if hasattr(ent, "default_value"):
                if isinstance(v, (tuple, list)) and len(v) == 3 and ent.type == "RGBA": v = (*v, 1)
                ent.default_value = v
    def m(s, op, a, b=0.0, c=None, corta=False):
        x = s.nodo("ShaderNodeMath", operation=op, use_clamp=corta)
        s.pon(x.inputs[0], a); s.pon(x.inputs[1], b)
        if c is not None: s.pon(x.inputs[2], c)
        return x.outputs[0]
    def mas(s, a, b): return s.m("ADD", a, b)
    def por(s, a, b): return s.m("MULTIPLY", a, b)
    def menos(s, a, b): return s.m("SUBTRACT", a, b)
    def max(s, a, b): return s.m("MAXIMUM", a, b)
    def min(s, a, b): return s.m("MINIMUM", a, b)
    def suave(s, x, a, b, va=0.0, vb=1.0):
        r = s.nodo("ShaderNodeMapRange", interpolation_type="SMOOTHSTEP")
        for i, v in enumerate((x, a, b, va, vb)): s.pon(r.inputs[i], v)
        return r.outputs[0]
    def mez(s, k, a, b):
        x = s.nodo("ShaderNodeMix", data_type="RGBA"); s.pon(x.inputs[0], k); s.pon(x.inputs[6], a); s.pon(x.inputs[7], b); return x.outputs[2]
    def mezf(s, k, a, b):
        x = s.nodo("ShaderNodeMix"); s.pon(x.inputs[0], k); s.pon(x.inputs[2], a); s.pon(x.inputs[3], b); return x.outputs[0]
    def escala(s, col, k):
        x = s.nodo("ShaderNodeVectorMath", operation="SCALE"); s.pon(x.inputs[0], col); s.pon(x.inputs["Scale"], k); return x.outputs[0]
    def vec(s, x, y, z):
        c = s.nodo("ShaderNodeCombineXYZ")
        for i, v in enumerate((x, y, z)): s.pon(c.inputs[i], v)
        return c.outputs[0]
    def pos(s):
        g = s.nodo("ShaderNodeNewGeometry"); q = s.nodo("ShaderNodeSeparateXYZ"); s.a.links.new(g.outputs["Position"], q.inputs[0])
        n = s.nodo("ShaderNodeSeparateXYZ"); s.a.links.new(g.outputs["True Normal"], n.inputs[0])
        return g.outputs["Position"], q.outputs, n.outputs
    def est(s, p, ex, ey, ez):
        """Estira el espacio (frecuencia por mm en cada eje)."""
        x = s.nodo("ShaderNodeVectorMath", operation="MULTIPLY"); s.pon(x.inputs[0], p); x.inputs[1].default_value = (ex, ey, ez); return x.outputs[0]
    def ruido(s, p, esc=1.0, det=3.0, rug=.55, dist=0.0):
        x = s.nodo("ShaderNodeTexNoise"); s.pon(x.inputs["Vector"], p); s.pon(x.inputs["Scale"], esc); x.inputs["Detail"].default_value = det
        x.inputs["Roughness"].default_value = rug; x.inputs["Distortion"].default_value = dist; return x.outputs[0]
    def azar(s, v):
        x = s.nodo("ShaderNodeTexWhiteNoise", noise_dimensions="1D"); s.pon(x.inputs["W"], v); return x.outputs["Value"]
    def voro(s, p, esc=1.0, que="DISTANCE_TO_EDGE"):
        x = s.nodo("ShaderNodeTexVoronoi", feature=que); s.pon(x.inputs["Vector"], p); s.pon(x.inputs["Scale"], esc); return x.outputs["Distance"]
    def celda(s, p, esc=1.0):
        """Un número al azar por celda (0..1): para trocitos de material prensado."""
        x = s.nodo("ShaderNodeTexVoronoi", feature="F1"); s.pon(x.inputs["Vector"], p); s.pon(x.inputs["Scale"], esc)
        c = s.nodo("ShaderNodeSeparateColor"); s.a.links.new(x.outputs["Color"], c.inputs[0]); return c.outputs[0]
    def gira(s, q, grados, ea, eb, ec):
        """Espacio girado en el costado del arma y estirado: ea a lo largo, eb a lo ancho, ec en x. Para rayones oblicuos."""
        c, k = math.cos(math.radians(grados)), math.sin(math.radians(grados))
        return s.vec(s.por(s.mas(s.por(q[1], c), s.por(q[2], k)), ea), s.por(s.menos(s.por(q[2], c), s.por(q[1], k)), eb), s.por(q[0], ec))
    def arista(s, radio):
        """1 en los cantos vivos (la normal redondeada se aparta de la normal real). No depende del grosor de la pared."""
        b = s.nodo("ShaderNodeBevel", samples=8); b.inputs["Radius"].default_value = radio
        g = s.nodo("ShaderNodeNewGeometry"); d = s.nodo("ShaderNodeVectorMath", operation="DOT_PRODUCT")
        s.a.links.new(b.outputs[0], d.inputs[0]); s.a.links.new(g.outputs["True Normal"], d.inputs[1])
        return s.suave(s.menos(1.0, d.outputs["Value"]), .02, .20)
    def zona(s, q):
        t = 0.0
        for (f, y, x), (rf, ry, rx), k in ROCES:
            l = s.m("SQRT", s.mas(s.mas(s.m("POWER", s.por(s.menos(q[1], f), 1 / rf), 2.0), s.m("POWER", s.por(s.menos(q[2], y), 1 / ry), 2.0)), s.m("POWER", s.por(s.menos(q[0], x), 1 / rx), 2.0)))
            t = s.max(t, s.por(s.suave(l, 1.0, .25), k))
        return t
    def ao(s, dist, dentro=False, muestras=12):
        x = s.nodo("ShaderNodeAmbientOcclusion", inside=dentro, only_local=True, samples=muestras); x.inputs["Distance"].default_value = dist; return x.outputs["AO"]


# clase, color base (lineal), rugosidad, metal, y ajustes. desgaste 0..1, suciedad 0..1, brillo_canto = color del metal desnudo
RECETAS = {
    "acero_pavonado":   dict(clase="acero", color=(.088, .093, .108), rug=.33, desgaste=.75, suciedad=.5, grano=.35),
    "acero_pintado":    dict(clase="acero", color=(.072, .073, .077), rug=.42, desgaste=.60, suciedad=.6, grano=1.0),
    "acero_fosfatado":  dict(clase="acero", color=(.105, .107, .108), rug=.56, desgaste=.5, suciedad=.6, grano=1.4),
    "acero_mecanizado": dict(clase="acero", color=(.40, .39, .38), rug=.30, desgaste=.35, suciedad=.7, grano=.3, marcas=1.0),
    "acero_oscuro":     dict(clase="acero", color=(.020, .020, .022), rug=.6, desgaste=.1, suciedad=.8, grano=.6),
    "laton":            dict(clase="acero", color=(.68, .43, .16), rug=.27, desgaste=.25, suciedad=.5, grano=.25, canto=(.85, .62, .30)),
    "cobre":            dict(clase="acero", color=(.62, .29, .15), rug=.28, desgaste=.25, suciedad=.4, grano=.25, canto=(.85, .50, .32)),
    "vaina_lacada":     dict(clase="acero", color=(.17, .165, .095), rug=.30, desgaste=.4, suciedad=.3, grano=.25),
    "madera_laminada":  dict(clase="madera", color=(.180, .062, .020), rug=.33, laminas=1.25, desgaste=.6, suciedad=.6),
    "madera_aceitada":  dict(clase="madera", color=(.20, .078, .027), rug=.42, laminas=0, desgaste=.6, suciedad=.6),
    "madera_barnizada": dict(clase="madera", color=(.29, .105, .032), rug=.27, laminas=0, desgaste=.5, suciedad=.5),
    "baquelita":        dict(clase="baquelita", color=(.27, .052, .014), rug=.30, desgaste=.5, suciedad=.6),
    "baquelita_oscura": dict(clase="baquelita", color=(.10, .022, .011), rug=.30, desgaste=.45, suciedad=.6),
    "polimero":         dict(clase="baquelita", color=(.030, .019, .024), rug=.45, desgaste=.3, suciedad=.5, liso=1),
    "goma":             dict(clase="baquelita", color=(.018, .018, .019), rug=.78, desgaste=.2, suciedad=.8, liso=1),
}
_MATS = {}
ROCES = []          # zonas de roce: ((f, y, x), (radio f, radio y, radio x), fuerza 0..1). Las pone cada arma con roce(...)


def roce(f, y, x, rf, ry, rx, fuerza=1.0):
    """Marca un lugar que de verdad se toca o se frota: ahí el pavonado se adelgaza y el canto se pela más."""
    ROCES.append(((f, y, x), (rf, ry, rx), fuerza))


HORNO = {"bisel": .45, "tierra": (.115, .088, .058), "grasa": (.012, .010, .008)}


def material(nombre):
    """Material procedural por nombre de receta. Variante: 'acero_pavonado#gastado' con T.variante(...) antes."""
    if nombre in _MATS: return _MATS[nombre]
    m = bpy.data.materials.new(nombre); m.use_nodes = True; _MATS[nombre] = m
    return m


def variante(nuevo_nombre, base, **cambios):
    RECETAS[nuevo_nombre] = {**RECETAS[base], **cambios}


def _lienzo_nodos(n, q, nor):
    """Suma los lienzos de cada lado: devuelve altura (mm), huellas, blanco, rojo."""
    tot = [0.0] * 4
    for lado, (im, u0, u1, v0, v1, desde) in LIENZOS.items():
        u, v, cara = {"der": (q[1], q[2], n.suave(nor[0], .35, .6)), "izq": (q[1], q[2], n.suave(nor[0], -.35, -.6)),
                      "sup": (q[0], q[1], n.suave(nor[2], .35, .6)), "tras": (q[0], q[2], n.suave(nor[1], -.35, -.6))}[lado]
        if desde is not None: cara = n.por(cara, n.suave(q[2], desde - .5, desde + .5))
        uv = n.vec(n.m("DIVIDE", n.menos(u, u0), u1 - u0), n.m("DIVIDE", n.menos(v, v0), v1 - v0), 0)
        t = n.nodo("ShaderNodeTexImage", interpolation="Cubic", extension="CLIP"); t.image = im; n.pon(t.inputs[0], uv)
        c = n.nodo("ShaderNodeSeparateColor"); n.pon(c.inputs[0], t.outputs["Color"])
        for i, s in enumerate((c.outputs[0], c.outputs[1], c.outputs[2], t.outputs["Alpha"])): tot[i] = n.mas(tot[i], n.por(s, cara))
    return tot


def _armar(m):
    """Construye los nodos de una receta. Se llama al hornear (cuando ya están los lienzos)."""
    r = dict(RECETAS[m.name.split(".")[0]]); a = m.node_tree; a.nodes.clear(); n = _N(a)
    p, q, nor = n.pos()
    alto, huella, blanco, rojo = _lienzo_nodos(n, q, nor) if LIENZOS else (0.0, 0.0, 0.0, 0.0)
    desg, suc = r.get("desgaste", .5), r.get("suciedad", .5)
    gr = n.ruido(p, .9, 5, .62); mancha = n.ruido(p, .075, 4, .6); fino = n.ruido(p, 5.5, 2, .5)
    cerca = n.ao(2.2); lejos = n.ao(14.0); zona = n.zona(q)
    # canto gastado: arista viva y saliente, rota por el ruido; donde se roza de verdad, más ancho
    filo = n.por(n.arista(r.get("filo", .8)), n.suave(cerca, .60, .88))
    canto = n.suave(n.mas(n.mas(n.por(filo, 1.0), n.por(zona, .34)), n.mas(n.por(n.menos(gr, .5), 1.1), n.por(n.menos(mancha, .5), .5))), .62 - .34 * desg, .95 - .34 * desg)
    canto = n.por(canto, n.suave(filo, .06, .30))
    # rayones finos, largos y oblicuos, en unas pocas zonas
    r1 = n.suave(n.ruido(n.gira(q, 14, .030, 2.6, .8), 1.0, 2, .5, .15), .705, .73); r2 = n.suave(n.ruido(n.gira(q, -37, .045, 2.2, .9), 1.0, 2, .5, .2), .715, .74)
    raya = n.por(n.max(r1, r2), n.mas(n.suave(mancha, .50, .66), n.por(zona, .5)))
    hueco = n.suave(cerca, .93, .45)
    polvo = n.por(n.mas(hueco, n.por(n.suave(lejos, .9, .4), .35)), n.suave(gr, .30, .62))
    alt = n.por(alto, 1.0)
    if r["clase"] == "acero":
        desnudo = r.get("canto", (.46, .445, .42)); g = r.get("grano", .5)
        # pavonado: color parejo; lo que cambia es el brillo, con el cepillado a lo largo de la pieza
        cep = n.ruido(n.est(p, 1.5, .045, 1.5), 1, 3, .6)
        tono = n.mez(n.suave(mancha, .30, .72), tuple(c * .92 for c in r["color"]), tuple(c * 1.08 for c in r["color"]))
        marron = r.get("patina", .16)      # vira a ciruela sólo donde la mano lo fue gastando
        tono = n.mez(n.por(n.suave(zona, .05, .5), marron), tono, tuple(a_ * b_ for a_, b_ in zip(r["color"], (1.7, 1.15, .85))))
        fina = n.por(n.por(zona, n.suave(n.mas(n.por(cep, .6), n.por(gr, .4)), .40, .62)), min(1, desg))      # capa adelgazada por el roce
        k = n.max(n.max(n.por(canto, .92 * min(1, desg * 1.3)), n.por(raya, .30 * desg)), n.por(fina, .78))
        col = n.mez(k, tono, desnudo)
        rug = n.mas(n.mezf(k, n.mas(r["rug"], n.mas(n.por(n.menos(gr, .5), .10), n.por(n.menos(cep, .5), .16))), .27), n.por(n.menos(mancha, .5), .06))
        met = 1.0
        alt = n.mas(alt, n.mas(n.por(n.menos(fino, .5), .012 * g), n.por(n.menos(gr, .5), .010 * g)))
        alt = n.menos(alt, n.por(raya, .010))
        if r.get("marcas"):
            alt = n.mas(alt, n.por(n.m("SINE", n.mas(n.por(q[1], 9.0), n.por(gr, 2.0))), .003 * r["marcas"]))
            rug = n.mas(rug, n.por(n.ruido(n.est(p, .1, 6, .1), 1, 1), .12))
        # óxido apenas en los huecos con grasa vieja
        ox = n.por(n.suave(n.ruido(p, .32, 5, .7), .60, .74), n.mas(n.por(hueco, .75), .10)); ox = n.por(ox, r.get("oxido", .7))
        col = n.mez(ox, col, (.105, .036, .012)); rug = n.mezf(ox, rug, .82); met = n.menos(1.0, n.por(ox, .8))
    elif r["clase"] == "madera":
        # fibra a lo largo de f; las láminas son planos verticales (perpendiculares a x), como el contrachapado real
        onda = n.por(n.menos(n.ruido(n.est(p, .03, .008, .03), 1, 3), .5), 5.0)
        lam = r.get("laminas", 0); C = r["color"]
        fib = n.ruido(n.est(p, 2.4, .030, 2.4), 1, 6, .68, .25); hebra = n.ruido(n.est(p, .55, .012, .55), 1, 4, .6, .6)
        poro = n.por(n.suave(n.ruido(n.est(p, 4.2, .16, 4.2), 1, 2, .5), .60, .70), n.suave(hebra, .40, .62))
        if lam:
            cap = n.m("DIVIDE", n.mas(q[0], n.mas(n.mas(n.por(onda, .55), n.por(q[1], .028)), n.mas(n.por(q[2], .035), n.por(hebra, .7)))), lam); ind = n.m("FLOOR", cap); fr = n.m("FRACT", cap)
            az = n.azar(n.mas(ind, 17.3)); junta = n.por(n.suave(n.m("ABSOLUTE", n.menos(fr, .5)), .43, .495), n.suave(gr, .30, .60))
            tono = n.mas(.78, n.mas(n.por(az, .27), n.mas(n.por(n.menos(fib, .5), .95), n.por(n.menos(hebra, .5), .55)))); fj = .50
        else:                                              # tablón: anillos anchos y desparejos, más la hebra
            junta = 0.0; fj = 0
            rad = n.mas(n.m("SQRT", n.mas(n.m("POWER", n.mas(q[0], 30.0), 2.0), n.m("POWER", n.mas(q[2], n.mas(n.por(onda, 2.0), 22.0)), 2.0))), n.mas(n.por(onda, 2.2), n.por(hebra, 2.4)))
            fr = n.m("FRACT", n.por(rad, .27)); ani = n.por(n.suave(fr, .15, .92), n.suave(fr, 1.0, .93))      # el anillo oscurece despacio y corta de golpe
            tono = n.mas(1.02, n.mas(n.por(ani, -r.get("anillo", .36)), n.mas(n.por(n.menos(fib, .5), .95), n.por(n.menos(hebra, .5), .8))))
        rojo_ = n.mez(n.suave(hebra, .36, .66), C, (C[0] * .80, C[1] * .66, C[2] * .60))      # el tinte no agarró parejo
        col = n.escala(rojo_, tono)
        col = n.mez(n.por(junta, fj), col, tuple(c * .30 for c in C)); col = n.mez(n.por(poro, .50), col, tuple(c * .28 for c in C))
        gast = n.por(zona, n.suave(n.mas(n.por(gr, .55), n.por(fib, .45)), .38, .60))       # barniz comido por la mano: seco, sin brillo
        pel = n.por(canto, desg); golpe = n.por(n.suave(n.ruido(p, .30, 2, .5), .715, .75), desg)
        clara = n.escala(n.vec(.33, .19, .088), n.mas(.75, n.por(fib, .5)))
        col = n.mez(n.por(gast, .32), col, clara); col = n.mez(n.por(pel, .72), col, clara)
        col = n.mez(n.por(n.max(golpe, raya), .50), col, tuple(c * .32 for c in C))
        rug = n.mas(n.mezf(n.max(n.max(pel, golpe), n.por(gast, .8)), n.mas(r["rug"], n.mas(n.por(n.menos(fib, .5), .20), n.por(poro, .22))), .66), n.por(n.menos(mancha, .5), .12)); met = 0.0
        alt = n.mas(alt, n.menos(n.por(n.menos(fib, .5), .050), n.mas(n.por(poro, .055), n.mas(n.por(golpe, .20), n.mas(n.por(junta, .015), n.por(raya, .05))))))
    else:
        if r.get("liso"): tono = n.escala(n.vec(*r["color"]), n.mas(.8, n.por(mancha, .4)))
        else:                                          # baquelita prensada: trocitos de resina y fibra, casi del mismo tono
            tuerce = n.vec(n.por(n.ruido(p, .35, 2), 5.0), n.por(n.ruido(p, .31, 2), 6.0), n.por(n.ruido(p, .38, 2), 5.0))
            pp = n.nodo("ShaderNodeVectorMath", operation="ADD"); n.pon(pp.inputs[0], p); n.pon(pp.inputs[1], tuerce); pp = pp.outputs[0]
            t1 = n.celda(n.est(pp, .75, .42, .62), 1.0); t2 = n.celda(n.est(pp, 1.9, 1.1, 1.7), 1.0)
            v = r.get("veta", .5)                      # contraste: 0 lisa, 1 muy moteada
            tr = n.mas(n.mas(n.por(n.menos(t1, .5), .42 * v), n.por(n.menos(t2, .5), .40 * v)), n.por(n.menos(mancha, .5), .55 * v))
            tono = n.mez(n.suave(tr, -.42, .42), tuple(c * w for c, w in zip(r["color"], (.55, .45, .5))), tuple(min(1, c * w) for c, w in zip(r["color"], (1.42, 1.65, 1.6))))
            heb = n.por(n.suave(n.ruido(n.est(pp, 2.6, .5, 1.6), 1, 2), .66, .72), n.suave(t2, .55, .7)); tono = n.mez(n.por(heb, .30 * v), tono, tuple(min(1, c * w) for c, w in zip(r["color"], (2.0, 2.8, 3.2))))
            tono = n.mez(n.por(n.suave(fino, .62, .74), .30), tono, tuple(c * .35 for c in r["color"]))
        k = n.por(canto, desg * .8)
        col = n.mez(k, tono, tuple(min(1, c * 1.45 + .012) for c in r["color"]))
        col = n.mez(n.por(raya, .35), col, tuple(min(1, c * 1.5 + .04) for c in r["color"]))
        lus = n.por(zona, n.suave(gr, .35, .60))         # donde apoya la mano queda mate y opaca
        rug = n.mas(n.mezf(n.max(k, n.por(lus, .6)), n.mas(r["rug"], n.por(n.menos(gr, .5), .12)), .55), n.mas(n.por(raya, .2), n.por(n.menos(mancha, .5), .08))); met = 0.0
        alt = n.mas(alt, n.menos(n.por(n.menos(fino, .5), .010), n.por(raya, .010)))
    # números pintados, polvo, grasa y huellas: igual para todos
    col = n.mez(n.por(blanco, n.suave(gr, .30, .46)), col, (.62, .60, .52)); col = n.mez(n.por(rojo, n.suave(gr, .28, .44)), col, (.42, .022, .014))
    pint = n.max(blanco, rojo); met = n.por(met, n.menos(1.0, pint)); rug = n.mezf(pint, rug, .6)
    gras = n.por(n.suave(cerca, .80, .35), .75 * suc); col = n.mez(gras, col, HORNO["grasa"]); met = n.por(met, n.menos(1.0, n.por(gras, .5)))
    pol = n.por(polvo, .42 * suc); col = n.mez(pol, col, HORNO["tierra"]); rug = n.mezf(pol, rug, .92); met = n.por(met, n.menos(1.0, pol))
    arriba = n.por(n.por(n.suave(nor[2], .55, .95), n.suave(gr, .42, .72)), .10 * suc); col = n.mez(arriba, col, HORNO["tierra"]); rug = n.mas(rug, arriba)
    dedo = n.max(huella, n.por(n.suave(n.ruido(p, .11, 3, .55), .56, .68), .30))
    rug = n.mas(rug, n.por(dedo, .13)); rug = n.m("MINIMUM", n.m("MAXIMUM", rug, .14), .95)
    oc = n.m("POWER", n.por(n.mezf(.5, n.ao(5.0, muestras=16), n.ao(22.0, muestras=16)), 1.0), 1.15)
    bis = n.nodo("ShaderNodeBevel", samples=8); bis.inputs["Radius"].default_value = HORNO["bisel"]
    bu = n.nodo("ShaderNodeBump"); bu.inputs["Strength"].default_value = 1.0; bu.inputs["Distance"].default_value = 1.0
    n.pon(bu.inputs["Height"], alt); n.pon(bu.inputs["Normal"], bis.outputs[0])
    bs = n.nodo("ShaderNodeBsdfPrincipled", name="BSDF")
    n.pon(bs.inputs["Base Color"], col); n.pon(bs.inputs["Roughness"], rug); n.pon(bs.inputs["Metallic"], met); n.pon(bs.inputs["Normal"], bu.outputs[0])
    ec = n.nodo("ShaderNodeEmission", name="E_COLOR"); n.pon(ec.inputs[0], col)
    eo = n.nodo("ShaderNodeEmission", name="E_ORM"); n.pon(eo.inputs[0], n.vec(oc, rug, met))
    n.nodo("ShaderNodeOutputMaterial", name="SALIDA"); n.nodo("ShaderNodeTexImage", name="DESTINO")
    a.links.new(bs.outputs[0], a.nodes["SALIDA"].inputs[0])


def armar_materiales():
    for m in _MATS.values(): _armar(m)


# ------------------------------------------------------------------ UV, horneado y salida
def preparar(quitar=True):
    """Limpia cada pieza: caras ocultas fuera, normales ponderadas. Llamar una vez, antes de hornear o de las fotos."""
    for k, o in PIEZAS.items():
        b = quitar_ocultas(o) if quitar else 0
        suavizar(o); print("  %-14s %6d tri  (%d caras ocultas fuera)" % (k, triangulos([o]), b))
    print("TOTAL", triangulos())


def desplegar(tam=2048, margen=3, escala_mat=None):
    """Un solo atlas para todas las piezas. escala_uv de la pieza y escala_mat {'acero_oscuro': .4} reparten la nitidez."""
    objs = list(PIEZAS.values())
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        if not o.data.uv_layers: o.data.uv_layers.new(name="UVMap")
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(58), island_margin=0, area_weight=.6, correct_aspect=True, scale_to_bounds=False)
    bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.average_islands_scale()
    bpy.ops.object.mode_set(mode="OBJECT")
    # el factor se aplica cara a cara por isla: la isla toma el de su primera cara
    for o in objs:
        bm = bmesh.new(); bm.from_mesh(o.data); uv = bm.loops.layers.uv.active; vistas = set(); bm.faces.ensure_lookup_table()
        nom = [s.material.name.split(".")[0] for s in o.material_slots]
        for f0 in bm.faces:
            if f0.index in vistas: continue
            isla, cola = [], [f0]; vistas.add(f0.index)
            while cola:
                f = cola.pop(); isla.append(f)
                for l in f.loops:
                    o2 = l.link_loop_radial_next
                    if o2.face.index in vistas or o2 is l: continue
                    if (l[uv].uv - o2.link_loop_next[uv].uv).length < 1e-5 and (l.link_loop_next[uv].uv - o2[uv].uv).length < 1e-5:
                        vistas.add(o2.face.index); cola.append(o2.face)
            k = o.get("escala_uv", 1.0) * (escala_mat or {}).get(nom[f0.material_index], 1.0)
            if k != 1.0:
                for f in isla:
                    for l in f.loops: l[uv].uv *= k
        bm.to_mesh(o.data); bm.free()
    for o in objs: o.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(rotate=True, margin_method="FRACTION", margin=margen / tam, shape_method="CONCAVE" if triangulos() < 60000 else "AABB")
    bpy.ops.object.mode_set(mode="OBJECT")
    area = sum(abs(sum(a.x * b.y - b.x * a.y for a, b in zip(u, u[1:] + u[:1]))) / 2 for o in objs for p in o.data.polygons
               for u in [[o.data.uv_layers[0].data[i].uv for i in p.loop_indices]])
    sup = sum(p.area for o in objs for p in o.data.polygons)
    print("UV: atlas ocupado %.0f %%, %.1f pixeles por mm" % (area * 100, math.sqrt(area / sup) * tam))


def hornear(clave, tam=2048, muestras=48):
    """Hornea <clave>_color.jpg, <clave>_orm.jpg (R=sombra G=rugosidad B=metal) y <clave>_normal.png en assets/texturas/armas."""
    os.makedirs(TEX, exist_ok=True); e = bpy.context.scene; armar_materiales()
    e.cycles.use_denoising = False; e.render.bake.margin = 0; e.render.bake.use_clear = False
    e.render.bake.use_selected_to_active = False
    objs = list(PIEZAS.values()); bpy.ops.object.select_all(action="DESELECT")
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    for que, tipo, nodo, ms in (("color", "EMIT", "E_COLOR", muestras), ("orm", "EMIT", "E_ORM", muestras), ("normal", "NORMAL", "BSDF", muestras)):
        im = bpy.data.images.new(clave + "_" + que, tam, tam, alpha=True, float_buffer=False, is_data=que != "color")
        im.generated_color = {"color": (.05, .05, .05, 0), "orm": (1, .5, 0, 0), "normal": (.5, .5, 1, 0)}[que]
        for m in _MATS.values():
            a = m.node_tree; a.links.new(a.nodes[nodo].outputs[0], a.nodes["SALIDA"].inputs[0])
            a.nodes["DESTINO"].image = im; a.nodes.active = a.nodes["DESTINO"]
        e.cycles.samples = ms; bpy.ops.object.bake(type=tipo)
        ruta = os.path.join(TEMP, clave + "_" + que + ".png"); im.filepath_raw = ruta; im.file_format = "PNG"; im.save()
        print("horneado", que)
    # El relleno alrededor de cada isla se hace acá y no en Blender: Blender lo pinta pieza por pieza y pisa a las vecinas.
    # JPG para color y ORM (pesan 5 veces menos); la normal se queda en PNG
    guion = """import sys, numpy as np
from PIL import Image
t, d, c = sys.argv[1:4]
for q in ('color', 'orm', 'normal'):
    im = np.asarray(Image.open(f'{t}/{c}_{q}.png').convert('RGBA'), np.float32); a = im[..., :3].copy(); m = im[..., 3] > 127
    print(q, 'pintado', round(m.mean() * 100), '%')
    for _ in range(14):
        s = np.zeros_like(a); k = np.zeros(m.shape, np.float32)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (1, -1), (-1, 1), (-1, -1)):
            mm = np.roll(m, (dy, dx), (0, 1)); s += np.roll(a, (dy, dx), (0, 1)) * mm[..., None]; k += mm
        n = (~m) & (k > 0); a[n] = s[n] / k[n][:, None]; m = m | n
    r = Image.fromarray(np.uint8(np.clip(a + .5, 0, 255)))
    if q == 'orm' and r.width > 2048: r = r.resize((2048, 2048), Image.BOX)      # sombra y brillo van a la mitad: no se nota y pesa la cuarta parte
    r.save(f'{d}/{c}_normal.png', optimize=True) if q == 'normal' else r.save(f'{d}/{c}_{q}.jpg', quality=94, subsampling=0)
"""
    subprocess.run(["/usr/bin/env", "-u", "PYTHONPATH", "python3", "-c", guion, TEMP, TEX, clave], check=True)


def material_horneado(clave):
    """Un material final con las tres texturas; reemplaza a todos los procedurales. Es el que sale en el GLB (sin imágenes dentro)."""
    m = bpy.data.materials.new("pbr_" + clave); m.use_nodes = True; a = m.node_tree; bs = a.nodes["Principled BSDF"]
    def img(q, ext, datos):
        t = a.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(os.path.join(TEX, "%s_%s.%s" % (clave, q, ext)), check_existing=False)
        if datos: t.image.colorspace_settings.name = "Non-Color"
        return t.outputs[0]
    a.links.new(img("color", "jpg", False), bs.inputs["Base Color"])
    s = a.nodes.new("ShaderNodeSeparateColor"); a.links.new(img("orm", "jpg", True), s.inputs[0])
    a.links.new(s.outputs[1], bs.inputs["Roughness"]); a.links.new(s.outputs[2], bs.inputs["Metallic"])
    nm = a.nodes.new("ShaderNodeNormalMap"); a.links.new(img("normal", "png", True), nm.inputs["Color"]); a.links.new(nm.outputs[0], bs.inputs["Normal"])
    for o in PIEZAS.values():
        o.data.materials.clear(); o.data.materials.append(m)
        for p in o.data.polygons: p.material_index = 0
    return m


def cartucho(culote, largo_vaina, r_vaina, r_bala, largo, f, y, x, m_vaina, m_bala, boton=None, hombro=None, seg=14, m_fulminante="laton"):
    """Cartucho entero a lo largo de f, con el culote en f. hombro = (f donde empieza, f donde termina, r del cuello)."""
    r = r_vaina; b = boton or r
    pr = [(0, f + .2), (1.9, f + .2), (2.1, f), (b - .3, f), (b, f + .3), (b, f + 1.2), (r - .9, f + 1.5), (r - .9, f + 2.3), (r, f + 3)]
    rc = r
    if hombro: pr += [(r * .97, f + hombro[0]), (hombro[2], f + hombro[1])]; rc = hombro[2]
    pr += [(rc, f + largo_vaina), (r_bala - .2, f + largo_vaina)]
    v = revolucion(pr, y, x, m_vaina, seg)
    lb = largo - largo_vaina; pb = [(r_bala, f + largo_vaina - 1)]
    for i in range(7):
        t = i / 6; pb.append((r_bala * math.sqrt(max(0, 1 - t ** (2.0 if hombro is None else 1.7))) + (.0 if t < 1 else 0), f + largo_vaina + lb * (.12 + .88 * t)))
    return [v, revolucion(pb, y, x, m_bala, seg)]


def exportar(nombre, tope=None, origen=(0, 0, 0)):
    """Escribe assets/armas/<nombre>.glb en metros con la jerarquía de nodos. tope = triángulos máximos (para el modelo lejano).
    origen (f, y, x): si se modeló con otro cero, el punto de la palma derecha en esas medidas."""
    antes = {}
    if tope:
        k = min(1.0, tope / triangulos())
        for o in PIEZAS.values():
            antes[o.name] = o.data; o.data = o.data.copy()
            bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.triangulate(bm, faces=bm.faces)
            bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.05); bm.to_mesh(o.data); bm.free()
            if len(o.data.polygons) > 24:
                m = o.modifiers.new("d", "DECIMATE"); m.ratio = k; _aplicar(o)
            o.data.validate(); suavizar(o, 50)
        print("lejos:", triangulos(), "tri")
    raiz = bpy.data.objects.new(nombre, None); bpy.context.scene.collection.objects.link(raiz)
    todos = {**PIEZAS, **VACIOS}; sitio = {k: o.location.copy() for k, o in todos.items()}
    for k, o in PIEZAS.items():
        o.data = o.data if tope else o.data.copy(); o.data.transform(Matrix.Scale(MM, 4))
    for k, o in todos.items():
        pa = todos.get(o["padre"]); o.parent = pa or raiz; o.matrix_parent_inverse = Matrix()
        o.location = (sitio[k] - (sitio[o["padre"]] if pa else V(*origen))) * MM
    bpy.ops.object.select_all(action="DESELECT"); raiz.select_set(True)
    for o in todos.values(): o.select_set(True)
    ruta = os.path.join(GLB, nombre + ".glb")
    bpy.context.view_layer.update()
    bpy.ops.export_scene.gltf(filepath=ruta, export_format="GLB", use_selection=True, export_image_format="NONE", export_materials="EXPORT",
                              export_tangents=False, export_normals=True, export_apply=False, export_animations=False, export_yup=True, export_extras=False)
    for k, o in todos.items(): o.parent = None; o.location = sitio[k]
    for k, o in PIEZAS.items():
        if tope: o.data = antes[k]
        else: o.data.transform(Matrix.Scale(1 / MM, 4))
    bpy.data.objects.remove(raiz)
    print("GLB", ruta, os.path.getsize(ruta) // 1024, "KB")


# ------------------------------------------------------------------ fotos
def _luces(modo):
    e = bpy.context.scene; w = bpy.data.worlds.new("w"); e.world = w; w.use_nodes = True; a = w.node_tree
    bg = a.nodes["Background"]
    if modo == "icono": bg.inputs[0].default_value = (.55, .58, .62, 1); bg.inputs[1].default_value = .7
    else:
        # estudio: cielo claro arriba, suelo oscuro, una franja luminosa: así se lee el acero
        tc = a.nodes.new("ShaderNodeTexCoord"); s = a.nodes.new("ShaderNodeSeparateXYZ"); r = a.nodes.new("ShaderNodeValToRGB")
        mr = a.nodes.new("ShaderNodeMapRange"); mr.inputs[1].default_value = -1
        a.links.new(tc.outputs["Generated"], s.inputs[0]); a.links.new(s.outputs[2], mr.inputs[0]); a.links.new(mr.outputs[0], r.inputs[0])
        c = r.color_ramp; c.elements[0].position = .42; c.elements[0].color = (.045, .04, .035, 1); c.elements[1].position = 1; c.elements[1].color = (.55, .65, .8, 1)
        x = c.elements.new(.5); x.color = (.30, .29, .27, 1); a.links.new(r.outputs[0], bg.inputs[0]); bg.inputs[1].default_value = .9


def foto(ruta, ojo, mira, fov=None, orto=None, tam=(1400, 800), muestras=48, luces="estudio", mover_piezas=None, transparente=False, giro=0.0):
    """Una foto de lo que haya en la escena. ojo/mira = (f, y, x) en mm. fov en grados, u orto = ancho en mm.
    mover_piezas = {'corredera': ((df, dy, dx), grados_cabeceo)} para ver las piezas abiertas."""
    e = bpy.context.scene; a, b = V(*ojo), V(*mira)
    for o in [o for o in e.objects if o.name.startswith("foto_")]: bpy.data.objects.remove(o)
    cam = bpy.data.objects.new("foto_cam", bpy.data.cameras.new("foto_cam")); e.collection.objects.link(cam); e.camera = cam
    cam.data.clip_start = 5; cam.data.clip_end = 20000; cam.location = a
    cam.rotation_mode = "QUATERNION"; cam.rotation_quaternion = (b - a).to_track_quat("-Z", "Y") @ __import__("mathutils").Quaternion((0, 0, 1), math.radians(giro))
    if orto: cam.data.type = "ORTHO"; cam.data.ortho_scale = orto
    else: cam.data.angle = math.radians(fov or 40)
    if not e.world or not e.world.name.startswith(luces): _luces(luces); e.world.name = luces
    d = (a - b).length; der = (b - a).cross(Vector((0, 0, 1))).normalized()
    if der.length < .5: der = Vector((1, 0, 0))
    arr = der.cross(b - a).normalized(); hacia = (a - b).normalized()
    for i, (px, py, pz, tam_l, en, col) in enumerate(((-.7, .9, .5, .9, 1.0, (1, .95, .88)), (.9, .5, .1, .5, .55, (.8, .9, 1)), (.1, .6, -1.0, .8, .9, (1, 1, 1)))):
        R = max(400, (orto or d)) * .9
        l = bpy.data.lights.new("foto_l%d" % i, "AREA"); l.size = tam_l * R; l.energy = en * R * R * 9; l.color = col
        lo = bpy.data.objects.new("foto_l%d" % i, l); lo.location = b + (der * px + arr * py + hacia * pz) * R; lo.rotation_mode = "QUATERNION"
        lo.rotation_quaternion = (b - lo.location).to_track_quat("-Z", "Y"); e.collection.objects.link(lo)
    guard = {}
    for k, (mv, gr) in (mover_piezas or {}).items():
        o = PIEZAS[k]; guard[k] = (o.location.copy(), o.rotation_euler.copy()); o.location = o.location + V(*mv); o.rotation_euler = (math.radians(gr), 0, 0)
    # los hijos siguen al padre también en la foto
    hijos = [(o, PIEZAS[o["padre"]]) for o in PIEZAS.values() if o["padre"] in (mover_piezas or {})]
    base = {k: g[0] for k, g in guard.items()}; loc_h = {}
    for h, pa in hijos:
        if h.name in (mover_piezas or {}): continue
        loc_h[h.name] = h.location.copy(); R = pa.rotation_euler.to_matrix(); h.location = pa.location + R @ (h.location - base[pa.name]); h.rotation_euler = pa.rotation_euler
    e.cycles.samples = muestras; e.cycles.use_denoising = True; e.render.film_transparent = transparente
    e.render.resolution_x, e.render.resolution_y = tam; e.render.resolution_percentage = 100
    e.view_settings.view_transform = "Standard" if luces == "icono" else "AgX"
    e.render.image_settings.file_format = "PNG" if ruta.endswith("png") else "JPEG"
    e.render.filepath = ruta; bpy.ops.render.render(write_still=True)
    for k, g in guard.items(): PIEZAS[k].location, PIEZAS[k].rotation_euler = g
    for k, l in loc_h.items(): PIEZAS[k].location = l; PIEZAS[k].rotation_euler = (0, 0, 0)
