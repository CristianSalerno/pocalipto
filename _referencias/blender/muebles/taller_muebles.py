# TALLER DE MUEBLES (23/12/2026): ayudas para armar muebles por código, encima del taller de energía.
# Un guion por tema (cocina.py, sala.py...) y un .glb por tema en assets/muebles/<tema>.glb. Cada mueble es un nodo con su
# clave; lo que se mueve va aparte, con el origen en la bisagra, y su nombre dice cómo se mueve:
#   <clave>__pi1 puerta con bisagra a la izquierda   __pd1 a la derecha   __pa1 se abate hacia adelante (horno)
#   __cj1 cajón que sale   __ta1 tapa que sube (bisagra atrás)   __botin lo de adentro: desaparece al saquearlo
#   __luz lo que se enciende   y otros con nombre propio (disco, aguja...).
# El .glb no lleva texturas: Godot pone los materiales por nombre (scripts/3d/muebles/materiales_muebles.gd).
# Las medidas de todo quedan en datos/muebles_medidas.gd, para amueblar sin abrir ningún modelo.
import glob
import json
import math
import os
import sys
import time
from contextlib import contextmanager

AQUI_M = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI_M, "..", "energia"))
import bpy  # noqa: E402
import taller_energia as T  # noqa: E402
from mathutils import Vector  # noqa: E402
from mathutils.bvhtree import BVHTree  # noqa: E402

REPO = T.REPO
T.REG.clear()
T.REG.update(json.load(open(os.path.join(AQUI_M, "regiones.json"))))
T.MAT.clear()
for (k, m) in {"madera": 1.2, "chapa": 1.3, "pintura": 1.5, "metal": 0.9, "oxido": 1.2, "tela": 0.8, "plastico": 0.9, "loza": 1.0,
               "impresos": 1.0, "vidrio": 1.0, "goma": 1.0, "hoja": 1.0, "luz": 1.0, "azulejo": 1.2}.items():
    T.MAT[k] = (m, None, None, None)
T.PLANOS.clear()
T.FIJOS.clear()
T.ECONOMIA[0] = False
SIN_SOMBRA = ("vidrio", "hoja")

# colores del mundo
ROJO, CREMA, OCRE, VERDE, CELESTE = "a8261c", "e6d9b8", "c98f2b", "5f7a63", "8fb0b5"
NOGAL, CEREZO, ROBLE, NEGRO, HUESO, GRIS = "7a4a2a", "8a3d22", "b98a52", "1c1a18", "d8cfb8", "8d8a82"
LATON = "c9a24a"
BLANCO = "e9e6dc"

mover, rev, tubo, caja, extruir, cartel, cartel_curvo, disco, bola, redondeo, codo, curva, lin = (
    T.mover, T.rev, T.tubo, T.caja, T.extruir, T.cartel, T.cartel_curvo, T.disco, T.bola, T.redondeo, T.codo, T.curva, T.lin)
detalle, tornillo = T.detalle, T.tornillo
rng = T.rng

HECHOS = []
MEDIDAS = {}
ACTUAL = [None]
TEMA = [None]
SOLO = [a for a in sys.argv[sys.argv.index("--") + 2:]] if "--" in sys.argv else []


def tono(c, k):
    a = lin(c) if isinstance(c, str) else c
    return tuple(q * k for q in a)


def empezar(tema):
    TEMA[0] = tema
    T.reiniciar(11)


def P():
    """La parte fija del mueble que se está haciendo."""
    return T.pieza(ACTUAL[0])


def parte(nombre, origen):
    return T.pieza(ACTUAL[0] + "__" + nombre, T.PILA[-1] @ Vector(origen))


def mueble(clave, suelo=True, fuerza=0.72, mugre=0.35, alcance=0.8, rayos=18):
    """Decorador: arma el mueble al definirlo."""
    def deco(fn):
        T.PIEZAS.clear()
        T.PILA[:] = [T.Matrix.Identity(4)]
        T.DETALLE[:] = [1.0]
        ACTUAL[0] = clave
        rng.seed(sum(ord(c) * (i + 3) for i, c in enumerate(clave)))
        fn()
        _hornear(suelo, fuerza, mugre, alcance, rayos)
        return fn
    return deco


def _hornear(suelo, fuerza, mugre, alcance, rayos):
    vs, fs = [], []
    for pz in T.PIEZAS.values():
        T.sacar_tapadas(pz, suelo)
        base = len(vs)
        vs += pz.v
        fs += [[i + base for i in f[0]] for f in pz.f if f[1] not in SIN_SOMBRA]
    if suelo:
        k = len(vs)
        vs += [Vector((-9, 0, -9)), Vector((-9, 0, 9)), Vector((9, 0, 9)), Vector((9, 0, -9))]
        fs.append([k, k + 1, k + 2, k + 3])
    arbol = BVHTree.FromPolygons(vs, fs)
    dirs = T._direcciones(rayos)
    clave = ACTUAL[0]
    med = {"tema": TEMA[0], "tri": 0, "partes": {}}
    lo, hi = Vector((9, 9, 9)), Vector((-9, -9, -9))
    for pz in T.PIEZAS.values():
        if not pz.f:
            continue
        usados = sorted(set(f[1] for f in pz.f))
        me = bpy.data.meshes.new(pz.nombre)
        me.from_pydata([T.B(v - pz.origen) for v in pz.v], [], [f[0] for f in pz.f])
        for m in usados:
            me.materials.append(bpy.data.materials.get(m) or bpy.data.materials.new(m))
        uvl = me.uv_layers.new(name="UVMap")
        for i, p in enumerate(me.polygons):
            p.material_index = usados.index(pz.f[i][1])
            p.use_smooth = True
            for k, li in enumerate(p.loop_indices):
                uvl.data[li].uv = pz.f[i][2][k]
        me.set_sharp_from_angle(angle=math.radians(48))
        ob = bpy.data.objects.new(pz.nombre, me)
        ob.location = T.B(pz.origen)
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
            papel = pz.f[i][1] in ("impresos", "luz")
            for li in p.loop_indices:
                vi = me2.loops[li].vertex_index
                n = me2.corner_normals[li].vector
                q_ = (vi, round(n.x, 1), round(n.y, 1), round(n.z, 1))
                if q_ not in cache:
                    nn = Vector((n.x, n.z, -n.y))
                    o = pz.v[vi] + nn * 0.004
                    a, b = T._marco(nn)
                    toca = 0.0
                    for (x, y, z) in dirs:
                        d = x * a + y * b + z * nn
                        g = arbol.ray_cast(o, d, alcance)
                        if g[0] is not None and d.dot(g[1]) < 0:
                            toca += 1.0 - 0.5 * g[3] / alcance
                    ao = max(0.2, 1.0 - fuerza * (toca / rayos) ** 0.9)
                    s = mugre * max(0.0, 1.0 - pz.v[vi].y / 0.35) ** 1.5 if (suelo and nn.y < 0.7) else mugre * 0.1
                    cache[q_] = [ao * (1 - s * k) for k in (0.55, 0.68, 0.82)]
                k = cache[q_]
                if papel:
                    k = [max(0.55, q) for q in k]
                col.data[li].color = (tin[0] * k[0], tin[1] * k[1], tin[2] * k[2], 1.0)
        me2.color_attributes.active_color = col
        me2.color_attributes.render_color_index = 0
        tri = sum(len(p.vertices) - 2 for p in me2.polygons)
        med["tri"] += tri
        for v in pz.v:
            for i in range(3):
                lo[i], hi[i] = min(lo[i], v[i]), max(hi[i], v[i])
        if pz.nombre != clave:
            med["partes"][pz.nombre.split("__")[1]] = [round(q, 4) for q in pz.origen]
    med["caja"] = [round(q, 3) for q in (*lo, *(hi - lo))]
    MEDIDAS[clave] = med
    HECHOS.append(clave)


def terminar():
    tema = TEMA[0]
    sal = os.path.join(REPO, "assets", "muebles")
    os.makedirs(sal, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(sal, tema + ".glb"), export_format="GLB", export_apply=False, export_yup=True,
                              export_materials="EXPORT", export_image_format="NONE", export_vertex_color="ACTIVE", export_animations=False)
    dm = os.path.join(AQUI_M, "medidas")
    os.makedirs(dm, exist_ok=True)
    json.dump(MEDIDAS, open(os.path.join(dm, tema + ".json"), "w"), indent=0, sort_keys=True)
    todo = {}
    for f in sorted(glob.glob(os.path.join(dm, "*.json"))):
        todo.update(json.load(open(f)))
    with open(os.path.join(REPO, "datos", "muebles_medidas.gd"), "w") as g:
        g.write("class_name MueblesMedidas\nextends RefCounted\n# LO ESCRIBE BLENDER (_referencias/blender/muebles/taller_muebles.py). No tocar a mano.\n"
                "# clave: [tema, esquina mínima (x, y, z), tamaño (x, y, z), partes móviles {nombre: origen}]\n\nconst M := {\n")
        for k in sorted(todo):
            m = todo[k]
            c = m["caja"]
            g.write('\t"%s": ["%s", Vector3(%g, %g, %g), Vector3(%g, %g, %g), {%s}],\n' % (
                k, m["tema"], *c, ", ".join('"%s": Vector3(%g, %g, %g)' % (n, *o) for n, o in m["partes"].items())))
        g.write("}\n")
    tri = [MEDIDAS[k]["tri"] for k in HECHOS]
    print("GLB %s piezas=%d tri=%d peor=%s | total de piezas en el juego: %d" % (tema, len(tri), sum(tri), sorted(((MEDIDAS[k]["tri"], k) for k in HECHOS), reverse=True)[:5], len(todo)))


# ------------------------------------------------------------------ carpintería
def tabla(c, t, tinte=NOGAL, mat="chapa", b=0.004, pz=None, **k):
    caja(pz or P(), c, t, mat, tinte, b, **k)


def pata(x, z, h, r=0.022, tinte=NOGAL, abre=0.03, mat="chapa", pz=None, y=0.0):
    """Pata fina que se afina y abre hacia afuera (la de los años sesenta)."""
    dx = abre * (1 if x > 0 else -1)
    dz = abre * (1 if z > 0 else -1)
    tubo(pz or P(), [(x + dx, y, z + dz), (x, y + h, z)], [r * 0.6, r], mat, tinte, 8)


def patas(w, d, h, r=0.022, tinte=NOGAL, abre=0.03, mat="chapa", y=0.0):
    for sx in (-1, 1):
        for sz in (-1, 1):
            pata(sx * w / 2, sz * d / 2, h, r, tinte, abre, mat, y=y)


def hueco(x, y, z, w, h, d, tinte=NOGAL, mat="chapa", g=0.018, baldas=(), fondo=True, div=(), pz=None):
    """Cajón de mueble abierto al frente. (x, y) = centro de abajo; z = frente. Devuelve el ancho libre."""
    pz = pz or P()
    zc = z - d / 2
    for s in (-1, 1):
        caja(pz, (x + s * (w / 2 - g / 2), y + h / 2, zc), (g, h, d), mat, tinte, 0.003)
    for yy in (y + g / 2, y + h - g / 2):
        caja(pz, (x, yy, zc), (w - 2 * g, g, d - 0.002), mat, tinte, 0.002)
    if fondo:
        caja(pz, (x, y + h / 2, z - d + 0.006), (w - 2 * g, h - 2 * g, 0.008), mat, tono(tinte, 0.7), 0)
    for b in baldas:
        caja(pz, (x, y + b, zc - 0.01), (w - 2 * g, g * 0.8, d - 0.04), mat, tono(tinte, 0.85), 0)
    for dx in div:
        caja(pz, (x + dx, y + h / 2, zc - 0.004), (g, h - 2 * g, d - 0.02), mat, tinte, 0)
    return w - 2 * g


def tirador(pz, c, tipo="bola", mat="metal", tinte=LATON):
    x, y, z = c
    if tipo == "bola":
        rev(pz, (x, y, z), "z", [(0.006, 0), (0.006, 0.012), (0.014, 0.016), (0.014, 0.024), (0, 0.028)], mat, tinte, 8)
    elif tipo == "barra":
        for s in (-1, 1):
            caja(pz, (x + s * 0.045, y, z + 0.01), (0.008, 0.008, 0.02), mat, tinte, 0)
        caja(pz, (x, y, z + 0.022), (0.12, 0.012, 0.008), mat, tinte, 0.003)
    elif tipo == "vertical":
        for s in (-1, 1):
            caja(pz, (x, y + s * 0.05, z + 0.01), (0.008, 0.008, 0.02), mat, tinte, 0)
        caja(pz, (x, y, z + 0.022), (0.012, 0.14, 0.008), mat, tinte, 0.003)
    elif tipo == "copa":
        rev(pz, (x, y + 0.012, z), "x", [(0, -0.04), (0.02, -0.038), (0.022, 0), (0.02, 0.038), (0, 0.04)], mat, tinte, 8)


def puerta(n, x, y, z, w, h, bis="i", tinte=NOGAL, mat="chapa", tir="bola", marco=True, g=0.018, vidrio=False, tirtinte=LATON, dentro=None, tir_y=0.5):
    """Puerta: x = centro, y = abajo, z = cara de atrás de la puerta. bis: lado de la bisagra."""
    s = -1 if bis == "i" else 1
    q = parte("p%s%d" % (bis, n), (x + s * w / 2, y + h / 2, z))
    w2, h2 = w - 0.005, h - 0.005
    yc = y + h / 2
    if vidrio:
        m = 0.045
        for k in (-1, 1):
            caja(q, (x + k * (w2 / 2 - m / 2), yc, z + g / 2), (m, h2, g), mat, tinte, 0.003)
            caja(q, (x, yc + k * (h2 / 2 - m / 2), z + g / 2), (w2 - 2 * m, m, g), mat, tinte, 0.003, veta="x")
        caja(q, (x, yc, z + g / 2), (w2 - 2 * m, h2 - 2 * m, 0.004), "vidrio", None, 0)
    else:
        caja(q, (x, yc, z + g / 2), (w2, h2, g), mat, tinte, 0.004, veta="y")
        if marco and w > 0.2 and h > 0.2:
            m = 0.045
            for k in (-1, 1):
                caja(q, (x + k * (w2 / 2 - m), yc, z + g + 0.003), (0.014, h2 - 2 * m, 0.008), mat, tono(tinte, 0.75), 0.003)
                caja(q, (x, yc + k * (h2 / 2 - m), z + g + 0.003), (w2 - 2 * m, 0.014, 0.008), mat, tono(tinte, 0.75), 0.003)
    if tir:
        tirador(q, (x - s * (w / 2 - 0.035), y + h * tir_y, z + g), tir, "metal", tirtinte)
    return q


def cajon(n, x, y, z, w, h, d, tinte=NOGAL, mat="chapa", tir="bola", g=0.018, tirtinte=LATON, lleno=None):
    """Cajón que sale: x centro, y abajo, z = cara de atrás del frente."""
    q = parte("cj%d" % n, (x, y + h / 2, z))
    caja(q, (x, y + h / 2, z + g / 2), (w - 0.006, h - 0.006, g), mat, tinte, 0.004, veta="x")
    hh = h * 0.65
    for s in (-1, 1):
        caja(q, (x + s * (w / 2 - 0.02), y + 0.01 + hh / 2, z - d / 2), (0.01, hh, d - 0.02), "madera", ROBLE, 0)
    caja(q, (x, y + 0.01 + hh / 2, z - d + 0.02), (w - 0.05, hh, 0.01), "madera", ROBLE, 0)
    caja(q, (x, y + 0.012, z - d / 2), (w - 0.05, 0.006, d - 0.03), "madera", ROBLE, 0)
    if lleno:
        lleno(q, x, y + 0.02, z - d / 2, w - 0.06, d - 0.06)
    if tir == "dos":
        for s in (-1, 1):
            tirador(q, (x + s * w * 0.3, y + h / 2, z + g), "bola", "metal", tirtinte)
    elif tir:
        tirador(q, (x, y + h / 2, z + g), tir, "metal", tirtinte)
    return q


# ------------------------------------------------------------------ cosas chicas que se repiten
def frasco(pz, x, y, z, h=0.15, r=0.042, clave=None, tapa="metal", color="6f8a4a", lleno=True):
    if lleno:
        rev(pz, (x, y, z), "y", [(0, 0.004), (r - 0.003, 0.004), (r - 0.003, h * 0.78), (0, h * 0.78)], "loza", color, 9)
    rev(pz, (x, y, z), "y", [(0, 0), (r, 0.0), (r, h * 0.8), (r * 0.72, h * 0.92), (r * 0.72, h * 0.95)], "vidrio", None, 10)
    if tapa:
        rev(pz, (x, y, z), "y", [(r * 0.78, h * 0.93), (r * 0.78, h), (0, h)], tapa, LATON, 10)
    if clave:
        cartel_curvo(pz, (x, y + h * 0.42, z), r + 0.0012, h * 0.36, clave, -65, 65, 5)


def botella(pz, x, y, z, h=0.27, r=0.036, tinte="3f5a34", clave=None, mat="vidrio", tapa=True):
    rev(pz, (x, y, z), "y", [(0, 0), (r * 0.9, 0), (r, 0.008), (r, h * 0.58), (r * 0.8, h * 0.68), (r * 0.34, h * 0.8), (r * 0.32, h * 0.95), (r * 0.4, h * 0.96), (r * 0.4, h), (0, h)], mat, tinte, 11)
    if tapa:
        rev(pz, (x, y, z), "y", [(r * 0.42, h * 0.96), (r * 0.42, h + 0.006), (0, h + 0.006)], "metal", "b8b4a8", 8)
    if clave:
        cartel_curvo(pz, (x, y + h * 0.34, z), r + 0.0012, h * 0.24, clave, -70, 70, 5)


def lata(pz, x, y, z, h=0.11, r=0.038, clave="lata_a", tinte="b8b4a8"):
    rev(pz, (x, y, z), "y", [(0, 0), (r, 0), (r + 0.002, 0.003), (r, 0.006), (r, h - 0.006), (r + 0.002, h - 0.003), (r, h), (r - 0.004, h - 0.003), (0, h - 0.003)], "metal", tinte, 12)
    if clave:
        cartel_curvo(pz, (x, y + h / 2, z), r + 0.001, h * 0.82, clave, -110, 110, 8)
        cartel_curvo(pz, (x, y + h / 2, z), r + 0.001, h * 0.82, "blanco", 110, 250, 5, "8a6a4a")


def plato(pz, x, y, z, r=0.11, tinte=BLANCO, seg=16):
    rev(pz, (x, y, z), "y", [(0, 0.002), (r * 0.55, 0.0), (r, 0.016), (r, 0.02), (r * 0.6, 0.007), (0, 0.007)], "loza", tinte, seg)


def taza(pz, x, y, z, r=0.038, h=0.07, tinte=BLANCO, asa=True, mat="loza", ang=0):
    rev(pz, (x, y, z), "y", [(0, 0), (r * 0.75, 0), (r, h * 0.35), (r, h), (r - 0.004, h), (r - 0.005, h * 0.3), (0, h * 0.12)], mat, tinte, 12)
    if asa:
        with mover(x, y, z, ry=ang):
            tubo(pz, curva((r * 0.95, h * 0.85, 0), (r * 1.8, h * 0.95, 0), (r * 1.7, h * 0.25, 0), (r * 0.95, h * 0.25, 0), 5), 0.004, mat, tinte, 5, False)


def libros(pz, x, y, z, w, h=0.22, d=0.15, clave="lomos_iguales", frente=0.0):
    """Fila de libros: caja con los lomos impresos."""
    caja(pz, (x, y + h / 2, z - d / 2), (w, h, d), "loza", "cfc2a0", 0)
    lam, u0, v0, u1, v1, asp = T.REG[clave]
    parte_ = min(1.0, w / (h * asp))
    k = rng.random() * (1 - parte_)
    a, b = u0 + (u1 - u0) * k, u0 + (u1 - u0) * (k + parte_)
    p = [pz.vert(q) for q in ((x - w / 2, y, z + 0.001), (x + w / 2, y, z + 0.001), (x + w / 2, y + h, z + 0.001), (x - w / 2, y + h, z + 0.001))]
    pz.cara(p, lam, [(a, 1 - v1), (b, 1 - v1), (b, 1 - v0), (a, 1 - v0)], None)


def libro(pz, x, y, z, w=0.14, h=0.03, d=0.2, tinte="7c241b", ry=0, tapa=None):
    """Libro acostado."""
    with mover(x, y, z, ry=ry):
        caja(pz, (0, h / 2, 0), (w - 0.008, h - 0.006, d - 0.01), "loza", "d8cba8", 0)
        for yy in (0.002, h - 0.002):
            caja(pz, (0, yy, 0), (w, 0.004, d), "tela", tinte, 0)
        caja(pz, (-w / 2 + 0.002, h / 2, 0), (0.004, h, d), "tela", tinte, 0)
        if tapa:
            with mover(0, h + 0.001, 0, rx=-90):
                cartel(pz, (0, 0, 0), w * 0.98, d * 0.98, tapa)


def papeles(pz, x, y, z, h=0.05, clave="form_27b", ry=0, w=0.21, d=0.285, capas=3):
    """Pila de papeles un poco corridos con un impreso encima."""
    for k in range(capas):
        with mover(x + rng.uniform(-.006, .006), y + h * k / capas, z + rng.uniform(-.006, .006), ry=ry + rng.uniform(-4, 4)):
            caja(pz, (0, h / capas / 2, 0), (w, h / capas, d), "loza", tono("d9cfae", rng.uniform(0.8, 1.0)), 0)
            if k == capas - 1:
                with mover(0, h / capas + 0.001, 0, rx=-90):
                    cartel(pz, (0, 0, 0), w * 0.99, d * 0.99, clave)


def cojin(pz, c, t, tinte, mat="tela", inflado=0.35, n=6):
    """Almohadón: caja redondeada y abombada."""
    x, y, z = c
    w, h, d = t
    with mover(x, y - h / 2, z, rx=-90):
        con = redondeo(w, d, min(w, d) * 0.12, 3)
        capas = [(0, -0.05), (h * 0.2, 0.0), (h * 0.5, 0.012), (h * 0.8, 0.0), (h * 0.95, -0.03), (h * (1 + inflado * 0.35), -min(w, d) * 0.3)]
        e = T._esc(mat)
        ou, ov = T._azar(mat)
        ini = len(pz.f)
        aros = []
        for (zz, ex) in capas:
            aros.append([pz.vert((p[0] * (1 + 2 * ex / w), p[1] * (1 + 2 * ex / d), zz)) for p in con])
        N = len(con)
        ti = T._t(tinte)

        def uv(i):
            q = pz.v[i]
            return ((q.x + q.y * 0.5) / e + ou, (q.z + q.y * 0.5) / e + ov)
        for i in range(len(aros) - 1):
            for k in range(N):
                f = [aros[i][k], aros[i][(k + 1) % N], aros[i + 1][(k + 1) % N], aros[i + 1][k]]
                pz.cara(f, mat, [uv(j) for j in f], ti)
        for (a, inv) in ((aros[0], True), (aros[-1], False)):
            f = list(reversed(a)) if inv else list(a)
            pz.cara(f, mat, [uv(j) for j in f], ti)
        pz.orientar(ini)


def marco_cuadro(pz, w, h, clave, tinte=NOGAL, g=0.022, m=0.03, y=0.0):
    """Cuadro o cartel enmarcado: espalda en z=0, abajo en y."""
    yc = y + h / 2
    for s in (-1, 1):
        caja(pz, (s * (w / 2 - m / 2), yc, g / 2), (m, h, g), "chapa", tinte, 0.004)
        caja(pz, (0, yc + s * (h / 2 - m / 2), g / 2), (w - 2 * m, m, g), "chapa", tinte, 0.004, veta="x")
    cartel(pz, (0, yc, g * 0.45), w - 2 * m + 0.004, h - 2 * m + 0.004, clave)


def rueda(pz, c, r, g, eje="x", llanta="metal", tinte="8d8a82", seg=16):
    rev(pz, c, eje, [(r * 0.62, -g / 2), (r * 0.9, -g / 2), (r, -g * 0.3), (r, g * 0.3), (r * 0.9, g / 2), (r * 0.62, g / 2), (r * 0.62, -g / 2)], "goma", "35322e", seg)
    rev(pz, c, eje, [(0, -g * 0.2), (r * 0.62, -g * 0.35), (r * 0.62, g * 0.35), (0, g * 0.2)], llanta, tinte, seg)


def perilla(pz, x, y, z, r=0.018, tinte=NEGRO, mat="plastico", l=0.022):
    rev(pz, (x, y, z), "z", [(r * 1.2, 0), (r * 1.2, l * 0.2), (r, l * 0.3), (r * 0.9, l), (0, l)], mat, tinte, 10)
    caja(pz, (x, y + r * 0.45, z + l), (0.003, r * 0.8, 0.003), "loza", BLANCO, 0)


def disco_impreso(pz, c, r, clave, tinte=None, n=20):
    """Cara redonda impresa que mira a +Z."""
    lam, u0, v0, u1, v1, _ = T.REG[clave]
    x, y, z = c
    m = pz.vert((x, y, z))
    a = [pz.vert((x + r * math.cos(k * 2 * math.pi / n), y + r * math.sin(k * 2 * math.pi / n), z)) for k in range(n)]
    uv = [((u0 + u1) / 2 + (u1 - u0) * .49 * math.cos(k * 2 * math.pi / n), 1 - (v0 + v1) / 2 + (v1 - v0) * .49 * math.sin(k * 2 * math.pi / n)) for k in range(n)]
    for k in range(n):
        pz.cara([m, a[k], a[(k + 1) % n]], lam, [((u0 + u1) / 2, 1 - (v0 + v1) / 2), uv[k], uv[(k + 1) % n]], T._t(tinte))


def papel_pared(clave, w, h):
    """Impreso clavado a la pared, con las puntas levantadas."""
    p = P()
    lam, u0, v0, u1, v1, _ = T.REG[clave]
    n, m = 4, 5
    g = []
    for j in range(m + 1):
        g.append([p.vert((w * (i / n - .5), h * j / m, 0.004 + 0.02 * (abs(i / n - .5) * 2) ** 3 * (abs(j / m - .5) * 2) ** 3)) for i in range(n + 1)])
    for j in range(m):
        for i in range(n):
            p.cara([g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]], lam, [(u0 + (u1 - u0) * a / n, 1 - v1 + (v1 - v0) * b / m) for (a, b) in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))])


def canilla(p, x, y, z, alto=0.2, largo=0.17):
    tubo(p, codo([(x, y, z), (x, y + alto, z), (x, y + alto, z + largo), (x, y + alto - 0.05, z + largo)], 0.05), 0.011, "metal", "c9c7be", 8)
    for s, t in ((-1, ROJO), (1, "3f6a8a")):
        tubo(p, [(x, y + 0.04, z), (x + s * 0.055, y + 0.05, z)], 0.008, "metal", "c9c7be", 6)
        rev(p, (x + s * 0.06, y + 0.045, z), "y", [(0.007, 0), (0.007, 0.02), (0.022, 0.026), (0.022, 0.034), (0, 0.036)], "loza", t, 8)


def tubos(p, lista, r, mat="metal", tinte="8d8a82", seg=7):
    for q in lista:
        tubo(p, q, r, mat, tinte, seg)
