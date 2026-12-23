"""Taller de armas (MS-07). Usa las formas de ../vehiculos/nucleo.py con otra tabla de materiales y otro horneado.

COORDENADAS: el origen es el centro de la palma. X derecha, Y arriba (a lo largo del mango), el arma apunta a -Z.
P(f, y, x) = punto a 'f' metros por delante. Las piezas que se mueven van aparte (cerrojo, cargador, tambor, canos…).
"""
import bpy, bmesh, math, os, sys, random
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, "..", "vehiculos"))
import nucleo as N
import letras_rusas
letras_rusas.instalar()

N.SALIDA = os.path.join(N.REPO, "assets", "armas")
# clases: 0 normal · 1 madera con veta a lo largo del cañón (Z) · 2 madera con veta a lo largo del mango (Y)
#         3 acero (el canto gastado brilla, algo de óxido) · 4 tela · 5 pintura que salta y deja ver acero
N.TABLA[:] = [
    ("fijo", "808080", .6, 0, 0),
    ("acero", "3b3e43", .36, .82, 3),          # pavonado
    ("acero_osc", "26282c", .5, .75, 3),
    ("acero_claro", "8d9196", .3, .95, 3),
    ("laton", "b08a3c", .3, .95, 3),
    ("cobre", "a5623c", .34, .95, 3),
    ("madera_z", "7a4523", .45, 0, 1),
    ("madera_y", "8a5a30", .6, 0, 2),
    ("madera_clara", "b98a50", .5, 0, 2),
    ("goma", "1d1d1e", .85, 0, 0),
    ("baquelita", "6b2a16", .32, 0, 0),
    ("tela", "cfc4a8", .95, 0, 4),
    ("rojo", "a8261c", .5, .1, 5),
    ("verde", "4d5f45", .55, .1, 5),
    ("carton", "b08d5c", .9, 0, 4),
    ("vidrio", "a9c4b4", .06, 0, 0),
    ("vidrio_claro", "dfe6e6", .05, 0, 0),
]
N.IDX.clear(); N.IDX.update({t[0]: i for i, t in enumerate(N.TABLA)})
color = N.color
ADELANTE, ARRIBA, DERECHA = Vector((0, 0, -1)), Vector((0, 1, 0)), Vector((1, 0, 0))


def P(f, y, x=0.0):
    return Vector((x, y, -f))


def lado(pz, pol, grosor, mat, x=0.0, bisel=.0025, redondo=0.0):
    """Silueta vista de lado [(adelante, arriba), ...] con grosor en X."""
    if redondo: pol = N.redondear(pol, redondo)
    N.extruir(pz, pol, P(0, 0, x), ADELANTE, ARRIBA, grosor, mat, bisel)


def cuerpo(pz, estaciones, mat, seg=14, n=2.6):
    """Madera torneada a lo largo del cañón: [(f, y_centro, medio_ancho, medio_alto)]."""
    secs = [N.superelipse(P(f, y), DERECHA, ARRIBA, a, b, n, seg) for f, y, a, b in reversed(estaciones)]
    N.loft(pz, secs, mat)
    

def mango(pz, estaciones, mat, seg=14, n=2.4):
    """Mango a lo largo de Y: [(y, f_centro, medio_ancho_x, medio_largo_f)] de abajo a arriba."""
    secs = [N.superelipse(P(f, y), DERECHA, ADELANTE, a, b, n, seg) for y, f, a, b in estaciones]
    N.loft(pz, secs, mat)


def cano(pz, f0, f1, y, r, mat="acero", x=0.0, seg=14, r2=None, hueco=.55):
    """Cañón con boca hueca."""
    r2 = r2 or r
    N.revolucion(pz, P(0, y, x), ADELANTE, [(0, f0), (r, f0), (r2, f1 - .0015), (r2 - .001, f1), (r2 * hueco, f1), (r2 * hueco, f1 - .03), (0, f1 - .03)], mat, seg,
                 [mat, mat, mat, mat, "acero_osc", "acero_osc"])


def tornillo(pz, f, y, x, r=.0032, mat="acero_claro"):
    N.tubo(pz, P(f, y, x), P(f, y, x + math.copysign(.0012, x)), r, mat, 8)


def guardamonte(pz, f0, f1, y, hondo, r=.0022, mat="acero"):
    N.barrido(pz, N.codos([P(f0, y), P(f0 + .006, y - hondo), P(f1 - .008, y - hondo), P(f1, y)], .016, 4), r, mat, 8, ovalo=(1, 2.2), giro_ref=(0, 1, 0))


def gatillo(padre, f, y, largo=.02):
    g = N.pieza("gatillo", P(f, y), padre)
    N.barrido(g, N.bezier(P(f, y), P(f + .004, y - largo * .5), P(f + .008, y - largo), 5), .0022, "acero_claro", 6, ovalo=(1, 1.7))


def _hornear():
    todos_v, todos_f = [], []
    for pz in N.PIEZAS.values():
        b = len(todos_v); todos_v += pz.v
        todos_f += [tuple(i + b for i in f) for f, m in zip(pz.f, pz.m) if m not in N.TRANSPARENTES]
    arbol = BVHTree.FromPolygons(todos_v, todos_f)
    rnd = random.Random(3); dirs = []
    while len(dirs) < 20:
        d = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1)))
        if .1 < d.length < 1: dirs.append(d.normalized())
    for pz in N.PIEZAS.values():
        ns = [Vector() for _ in pz.v]; un = [Vector() for _ in pz.v]; cu = [0] * len(pz.v)
        for i, f in enumerate(pz.f):
            a = (pz.v[f[1]] - pz.v[f[0]]).cross(pz.v[f[-1]] - pz.v[f[0]])
            for k in f:
                ns[k] += a; un[k] += a.normalized(); cu[k] += 1
        pz.col = []
        for p, n, u, c in zip(pz.v, ns, un, cu):
            n = n.normalized() if n.length > 1e-14 else N.Y
            tapado = 0
            for d in dirs:
                if d.dot(n) < 0: d = -d
                h = arbol.ray_cast(p + n * .0007, d, .045)
                if h[0] is not None: tapado += 1 - h[3] / .045
            ao = max(0, 1 - 1.3 * tapado / len(dirs))
            filo = 1 - u.length / max(c, 1)                 # 0 = llano, más = canto
            pz.col.append((max(0, min(1, filo * 3.2 + pz.oxido)) * ao, ao))


N._hornear = _hornear


def _tabla():
    ruta = os.path.join(N.REPO, "assets", "shaders", "arma_tabla.gdshaderinc")
    txt = "// Lo escribe _referencias/blender/armas/taller.py: no tocar a mano.\n// (rugosidad, metal, clase) de cada material\n"
    txt += "const vec3 TABLA_ARMA[%d] = {\n" % len(N.TABLA)
    txt += ",\n".join("\tvec3(%.3f, %.3f, %.1f)" % (t[2], t[3], t[4]) for t in N.TABLA) + "\n};\n"
    if not os.path.exists(ruta) or open(ruta).read() != txt: open(ruta, "w").write(txt)


N._guardar_tabla = _tabla


def icono(clave, carpeta, vista=(1, .25, -.35), giro=0.0, tam=256):
    """Una foto con fondo transparente, para el icono y para revisar."""
    e = bpy.context.scene
    todo = [o for o in e.objects if o.type == "MESH"]
    pts = [o.matrix_world @ Vector(c) for o in todo for c in o.bound_box]
    centro = sum(pts, Vector()) / len(pts)
    hacia = N.B(Vector(vista).normalized())
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); e.collection.objects.link(cam); e.camera = cam
    cam.data.type = "ORTHO"; cam.location = centro + hacia * 3
    q = (-hacia).to_track_quat("-Z", "Y"); cam.rotation_euler = q.to_euler()
    cam.rotation_mode = "QUATERNION"; cam.rotation_quaternion = q @ __import__("mathutils").Quaternion((0, 0, 1), math.radians(giro))
    bpy.context.view_layer.update()
    inv = cam.matrix_world.inverted(); loc = [inv @ p for p in pts]
    xs, ys = [p.x for p in loc], [p.y for p in loc]
    cam.data.ortho_scale = 1.08 * max(max(xs) - min(xs), max(ys) - min(ys))
    cam.location = cam.matrix_world @ Vector(((max(xs) + min(xs)) / 2, (max(ys) + min(ys)) / 2, 0))
    for d, en in (((.6, -.8, -1.2), 4.5), ((-1, .3, -.4), 1.6), ((.3, 1, -.2), 2.0)):
        s = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN")); s.data.energy = en; s.data.angle = .3
        s.rotation_euler = Vector(d).to_track_quat("-Z", "Y").to_euler(); e.collection.objects.link(s)
        # las luces acompañan a la cámara
        s.rotation_mode = "QUATERNION"; s.rotation_quaternion = cam.matrix_world.to_quaternion() @ Vector((d[0], d[2] * .7, d[1] - .6)).to_track_quat("-Z", "Y")
    w = bpy.data.worlds.new("w"); e.world = w; w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (.55, .58, .62, 1); w.node_tree.nodes["Background"].inputs[1].default_value = .7
    e.render.engine = "CYCLES"; e.cycles.samples = 24; e.cycles.use_denoising = True; e.cycles.device = "CPU"
    e.render.threads_mode = "FIXED"; e.render.threads = 4
    e.render.film_transparent = True; e.render.resolution_x = e.render.resolution_y = tam * 2
    e.view_settings.view_transform = "Standard"
    e.render.filepath = os.path.join(carpeta, clave + ".png"); bpy.ops.render.render(write_still=True)
