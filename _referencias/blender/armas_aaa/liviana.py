"""Del molde alto a la malla liviana del juego. Toma el GLB alto y sus texturas de 4096 (quedaron guardados en el commit MOLDE),
gasta los triángulos donde cambia la silueta, despliega de nuevo y hornea color, ORM y normal de la alta a la baja.
Nombres de piezas, pivotes y puntos vacíos salen intactos del GLB alto.
Blender -b -t 2 --python liviana.py -- <pistola|asalto|cerrojo|doscanos> <cerca|lejos> [prueba]      (prueba = sólo mide, no hornea ni pisa nada)"""
import os, sys, math, subprocess
import bpy, bmesh
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
AQUI = os.path.dirname(os.path.abspath(__file__)); RAIZ = os.path.abspath(os.path.join(AQUI, "../../.."))
MOLDE = "88d4a75"
A = sys.argv[sys.argv.index("--") + 1:]; clave, modo = A[:2]; prueba = "prueba" in A
TMP = os.path.join(os.environ.get("TALLER_TEMP", "/tmp"), "molde"); os.makedirs(TMP, exist_ok=True)
GLB = os.path.join(RAIZ, "assets/armas"); TEX = os.path.join(RAIZ, "assets/texturas/armas")
LEJOS = modo == "lejos"; NOMBRE = clave + ("_lejos" if LEJOS else ""); TAM = 512 if LEJOS else 2048

# tope: triángulos de todo sumado. fijas: piezas chicas con cupo propio. iguales: piezas que copian la malla (y la textura) de otra.
# chicos: tornillos y remaches que sobresalen menos que esto (mm) se borran: los cuenta la normal
CFG = {
    "pistola": dict(tope=3500, fijas=dict(bala_1=90, bala_2=150, gatillo=110, martillo=130, seguro=130), iguales={}, chicos=1.0),
    "asalto": dict(tope=6500, fijas=dict(bala_1=90, bala_2=110, gatillo=90, martillo=70, selector=130), iguales={}, chicos=1.3),
    "cerrojo": dict(tope=5500, fijas=dict(bala_1=76, peine_bala_1=76, peine=60, extractor=40, gatillo=70),
                    iguales=dict(bala_2="bala_1", **{"peine_bala_%d" % i: "peine_bala_1" for i in range(2, 6)}), chicos=1.3),
    "doscanos": dict(tope=5000, fijas=dict(cartucho_1=130, gatillo=70, gatillo_2=70, palanca=120, extractor=110, martillo_1=260, martillo_2=260), iguales=dict(cartucho_2="cartucho_1"), chicos=1.3),
}[clave]
# de lejos no se ven cartuchos, extractores ni el peine: quedan sus nodos, vacíos
SIN_MALLA = ("bala_", "peine", "cartucho_", "extractor") if LEJOS else ()
TOPE = dict(pistola=600, asalto=880, cerrojo=820, doscanos=850)[clave] if LEJOS else CFG["tope"] - 20 - dict(cerrojo=280).get(clave, 0)   # el corte de abajo suma


def molde(ruta):
    d = os.path.join(TMP, os.path.basename(ruta))
    if not os.path.exists(d):
        with open(d, "wb") as f: f.write(subprocess.check_output(["git", "-C", RAIZ, "show", MOLDE + ":" + ruta]))
    return d


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=molde("assets/armas/%s.glb" % clave))
bpy.context.view_layer.update()
nodos = [o for o in bpy.data.objects if o.type == "MESH"]
MM = Matrix.Scale(1000, 4)


def objeto(nombre, malla):
    o = bpy.data.objects.new(nombre, malla); bpy.context.scene.collection.objects.link(o); return o


def solo(*os_):
    bpy.ops.object.select_all(action="DESELECT")
    for o in os_: o.select_set(True)
    bpy.context.view_layer.objects.active = os_[0]


def tri(m): return sum(len(p.vertices) - 2 for p in m.polygons)


# ------------------------------------------------------------ la alta, en mm y en su lugar, con sus texturas
ALTAS = {}
for o in nodos:
    m = o.data.copy(); m.transform(MM @ o.matrix_world); ALTAS[o.name] = objeto("alta_" + o.name, m)


def islas(bm):
    vistas = set(); sal = []
    for v0 in bm.verts:
        if v0 in vistas: continue
        cola = [v0]; vistas.add(v0); g = []
        while cola:
            v = cola.pop(); g.append(v)
            for e in v.link_edges:
                w = e.other_vert(v)
                if w not in vistas: vistas.add(w); cola.append(w)
        sal.append(g)
    return sal


def base(nombre):
    """Copia soldada de la alta, sin los detalles chicos que ya cuenta la normal."""
    bm = bmesh.new(); bm.from_mesh(ALTAS[nombre].data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.03); bm.faces.ensure_lookup_table()
    grupos = islas(bm); fuera = []; quita = 0
    lim = CFG["chicos"] * (2.2 if LEJOS else 1)
    for g in grupos:
        lo = Vector([min(v.co[i] for v in g) for i in range(3)]); hi = Vector([max(v.co[i] for v in g) for i in range(3)])
        if max(hi - lo) > (30 if LEJOS else 13): continue
        s = set(g); caras = {f for v in g for f in v.link_faces}
        otras = [f for f in bm.faces if f not in caras]
        if not otras: continue
        vs = [v.co.copy() for v in bm.verts]
        bm.verts.index_update(); arbol = BVHTree.FromPolygons(vs, [[v.index for v in f.verts] for f in otras])
        alto = 0
        for v in g:
            p, n, i, d = arbol.find_nearest(v.co)
            if (v.co - p).dot(n) > 0: alto = max(alto, d)
        if alto < lim: fuera += g; quita += len(caras)
    bmesh.ops.delete(bm, geom=fuera, context="VERTS")
    bmesh.ops.triangulate(bm, faces=bm.faces)
    m = bpy.data.meshes.new("baja_" + nombre); bm.to_mesh(m); bm.free()
    while m.uv_layers: m.uv_layers.remove(m.uv_layers[0])
    m.materials.clear()
    return m, quita


def reducir(m, meta):
    """Colapsa aristas por orden de cuánto cambian la forma hasta quedar en meta triángulos."""
    if tri(m) <= meta: return m
    o = objeto("t", m); solo(o)
    d = o.modifiers.new("d", "DECIMATE"); d.ratio = meta / tri(m); bpy.ops.object.modifier_apply(modifier="d")
    m = o.data; bpy.data.objects.remove(o)
    bm = bmesh.new(); bm.from_mesh(m)
    bmesh.ops.dissolve_degenerate(bm, dist=.01, edges=bm.edges); bmesh.ops.triangulate(bm, faces=bm.faces)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bm.to_mesh(m); bm.free(); return m


BAJAS = {}; libres = []; cupo = TOPE
iguales = CFG["iguales"]
for k in ALTAS:
    if k.startswith(SIN_MALLA) if SIN_MALLA else False: continue
    if k in iguales: continue
    m, q = base(k)
    if not LEJOS and k in CFG["fijas"]:
        BAJAS[k] = reducir(m, CFG["fijas"][k]); cupo -= tri(BAJAS[k]) * (1 + sum(v == k for v in iguales.values()))
    else: libres.append((k, m, q))
# las piezas grandes van juntas: así los triángulos caen donde más falta hacen, sea la pieza que sea
juntas = bpy.data.meshes.new("juntas"); bm = bmesh.new()
for i, (k, m, q) in enumerate(libres):
    for p in m.polygons: p.material_index = 0
    n = len(bm.faces); bm.from_mesh(m); bm.faces.ensure_lookup_table()
    for f in bm.faces[n:]: f.material_index = i
bm.to_mesh(juntas); bm.free()
for k, _, _ in libres: juntas.materials.append(bpy.data.materials.new("i_" + k))
antes = tri(juntas); meta = cupo
juntas = reducir(juntas, meta)
for i, (k, m, q) in enumerate(libres):
    bm = bmesh.new(); bm.from_mesh(juntas)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index != i], context="FACES")
    r = bpy.data.meshes.new("baja_" + k); bm.to_mesh(r); bm.free(); r.materials.clear(); BAJAS[k] = r
    for p in r.polygons: p.material_index = 0
    print("  %-12s alta %6d  (%d caras chicas fuera)" % (k, tri(ALTAS[k].data), q))
# un arma muy larga no entra derecha en la textura: la malla se corta a lo ancho (sin costura visible) y cada tramo va por su lado
CORTE = () if LEJOS else dict(cerrojo=(430,)).get(clave, ())
if CORTE:
    bm = bmesh.new(); bm.from_mesh(BAJAS["arma"])
    for c in CORTE: bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, c, 0), plane_no=(0, 1, 0), dist=.01)
    bmesh.ops.triangulate(bm, faces=bm.faces); bm.to_mesh(BAJAS["arma"]); bm.free()
OBJ = {k: objeto("baja_" + k, m) for k, m in BAJAS.items()}
for o in OBJ.values():
    for p in o.data.polygons: p.use_smooth = True
    bm = bmesh.new(); bm.from_mesh(o.data)
    for e in bm.edges: e.smooth = len(e.link_faces) == 2 and e.calc_face_angle(0) < math.radians(42)
    bm.to_mesh(o.data); bm.free()
total = sum(tri(o.data) for o in OBJ.values()) + sum(tri(BAJAS[v]) for v in ({} if LEJOS else iguales).values())
for k, o in OBJ.items(): print("  %-12s baja %6d" % (k, tri(o.data)))
print("TRIANGULOS %s: %d (alta %d)" % (NOMBRE, total, sum(tri(o.data) for o in ALTAS.values())))

# ------------------------------------------------------------ UV: un atlas; más nitidez en lo que queda frente a los ojos
for o in OBJ.values(): o.data.uv_layers.new(name="UVMap")
solo(*OBJ.values()); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0, area_weight=.7, correct_aspect=True, scale_to_bounds=False)
bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.average_islands_scale(); bpy.ops.object.mode_set(mode="OBJECT")
if CORTE:
    m = OBJ["arma"].data; d = m.uv_layers[0].data
    for p in m.polygons:
        t = sum(p.center.y > c for c in CORTE)
        for i in p.loop_indices: d[i].uv.x += t * 5
CERCA = dict(pistola=(-60, 200), asalto=(-20, 330), cerrojo=(-40, 330), doscanos=(-40, 260))[clave]
for k, o in OBJ.items():
    bm = bmesh.new(); bm.from_mesh(o.data); uv = bm.loops.layers.uv.active; vistas = set(); arbol = BVHTree.FromBMesh(bm)
    for f0 in bm.faces:
        if f0 in vistas: continue
        isla, cola = [], [f0]; vistas.add(f0)
        while cola:
            f = cola.pop(); isla.append(f)
            for l in f.loops:
                q = l.link_loop_radial_next
                if q is l or q.face in vistas: continue
                if (l[uv].uv - q.link_loop_next[uv].uv).length < 1e-5 and (l.link_loop_next[uv].uv - q[uv].uv).length < 1e-5: vistas.add(q.face); cola.append(q.face)
        ar = sum(f.calc_area() for f in isla) or 1; cf = sum(f.calc_center_median().y * f.calc_area() for f in isla) / ar
        s = 1.0 if CERCA[0] < cf < CERCA[1] else .72
        # interiores: si la mayoría de los rayos hacia afuera chocan, con poca textura alcanza
        tapa = sum(arbol.ray_cast(f.calc_center_median() + f.normal * .05, f.normal, 60)[0] is not None for f in isla) / len(isla)
        if tapa > .7: s *= .45
        for f in isla:
            for l in f.loops: l[uv].uv *= s
    bm.to_mesh(o.data); bm.free()
solo(*OBJ.values()); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.select_all(action="SELECT")
bpy.ops.uv.pack_islands(rotate=True, margin_method="FRACTION", margin=(2.5 if LEJOS else 4) / TAM, shape_method="CONCAVE"); bpy.ops.object.mode_set(mode="OBJECT")
area = sum(p.area for o in OBJ.values() for p in o.data.polygons); usa = 0
for o in OBJ.values():
    d = o.data.uv_layers[0].data
    for p in o.data.polygons:
        a, b, c = [d[i].uv for i in p.loop_indices]; usa += abs((b - a).cross(c - a)) / 2
print("UV ocupado %.0f %%, %.2f pixeles por mm" % (usa * 100, math.sqrt(usa / area) * TAM))

if not prueba:
    # ------------------------------------------------------------ horneado, pieza contra pieza
    e = bpy.context.scene; e.render.engine = "CYCLES"; e.render.threads_mode = "FIXED"; e.render.threads = 2; e.cycles.samples = 16; e.cycles.use_denoising = False
    if os.environ.get("GPU"):
        pr = bpy.context.preferences.addons["cycles"].preferences; pr.compute_device_type = "METAL"; pr.get_devices()
        for d in pr.devices: d.use = d.type == "METAL"
        e.cycles.device = "GPU"
    mat = bpy.data.materials.new("alta"); mat.use_nodes = True; n = mat.node_tree; bs = n.nodes["Principled BSDF"]; sal = n.nodes["Material Output"]
    def img(q):
        x = n.nodes.new("ShaderNodeTexImage"); x.image = bpy.data.images.load(molde("assets/texturas/armas/%s_%s" % (clave, q)))
        if not q.startswith("color"): x.image.colorspace_settings.name = "Non-Color"
        return x.outputs[0]
    emi = {}
    for q, a in (("color", "color.jpg"), ("orm", "orm.jpg")):
        emi[q] = n.nodes.new("ShaderNodeEmission"); n.links.new(img(a), emi[q].inputs[0])
    nm = n.nodes.new("ShaderNodeNormalMap"); n.links.new(img("normal.png"), nm.inputs["Color"]); n.links.new(nm.outputs[0], bs.inputs["Normal"])
    for o in ALTAS.values():
        o.data.materials.clear(); o.data.materials.append(mat)
        for p in o.data.polygons: p.material_index = 0
    dest = bpy.data.materials.new("pbr_" + NOMBRE); dest.use_nodes = True; td = dest.node_tree.nodes.new("ShaderNodeTexImage"); dest.node_tree.nodes.active = td
    for o in OBJ.values():
        o.data.materials.clear(); o.data.materials.append(dest)
    b = e.render.bake; b.use_selected_to_active = True; b.use_cage = True; b.margin = 0; b.use_clear = False
    b.cage_extrusion = 3.0 if LEJOS else 1.5; b.max_ray_distance = 9.0 if LEJOS else 4.5
    for q, tipo in (("color", "EMIT"), ("orm", "EMIT"), ("normal", "NORMAL")):
        im = bpy.data.images.new(q, TAM, TAM, alpha=True, is_data=q != "color"); im.generated_color = {"color": (.05, .05, .05, 0), "orm": (1, .5, 0, 0), "normal": (.5, .5, 1, 0)}[q]
        td.image = im; n.links.new((emi[q] if q in emi else bs).outputs[0], sal.inputs[0])
        for k, o in OBJ.items():
            solo(o, ALTAS[k]); bpy.ops.object.bake(type=tipo)
        im.filepath_raw = os.path.join(TMP, "%s_%s.png" % (NOMBRE, q)); im.file_format = "PNG"; im.save(); print("horneado", q)
    guion = """import sys, numpy as np
from PIL import Image
t, d, c = sys.argv[1:4]
for q in ('color', 'orm', 'normal'):
    im = np.asarray(Image.open(f'{t}/{c}_{q}.png').convert('RGBA'), np.float32); a = im[..., :3].copy(); m = im[..., 3] > 127
    print(q, 'pintado', round(m.mean() * 100), '%')
    for _ in range(12):
        s = np.zeros_like(a); k = np.zeros(m.shape, np.float32)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (1, -1), (-1, 1), (-1, -1)):
            mm = np.roll(m, (dy, dx), (0, 1)); s += np.roll(a, (dy, dx), (0, 1)) * mm[..., None]; k += mm
        n = (~m) & (k > 0); a[n] = s[n] / k[n][:, None]; m = m | n
    r = Image.fromarray(np.uint8(np.clip(a + .5, 0, 255)))
    r.save(f'{d}/{c}_normal.png', optimize=True) if q == 'normal' else r.save(f'{d}/{c}_{q}.jpg', quality=93, subsampling=0)
"""
    subprocess.run(["/usr/bin/env", "-u", "PYTHONPATH", "python3", "-c", guion, TMP, TEX, NOMBRE], check=True)

# ------------------------------------------------------------ las mallas nuevas en los nodos de siempre
vacios = {}
for o in nodos:
    k = o.name; f = iguales.get(k, k)
    if f not in OBJ:                       # de lejos: el nodo queda, sin malla
        o.name = k + "_x"; w = bpy.data.objects.new(k, None); bpy.context.scene.collection.objects.link(w)
        w.parent = o.parent; w.matrix_parent_inverse = o.matrix_parent_inverse.copy(); w.matrix_basis = o.matrix_basis.copy(); vacios[o.name] = w; continue
    m = OBJ[f].data.copy(); m.name = k
    if f != k:                             # misma malla corrida al lugar de la pieza
        esq = lambda q: Vector([min(v.co[i] for v in ALTAS[q].data.vertices) for i in range(3)])
        m.transform(Matrix.Translation(esq(k) - esq(f)))
    m.transform((MM @ o.matrix_world).inverted()); o.data = m
for w in list(vacios.values()):
    if w.parent and w.parent.name in vacios: w.parent = vacios[w.parent.name]
for o in list(bpy.data.objects):
    if o.parent and o.parent.name in vacios: o.parent = vacios[o.parent.name]
for k in vacios: bpy.data.objects.remove(bpy.data.objects[k])
for o in list(OBJ.values()) + list(ALTAS.values()): bpy.data.objects.remove(o)
if LEJOS:
    for o in bpy.data.objects:
        if o.parent is None: o.name = NOMBRE
ruta = os.path.join(TMP if prueba else GLB, ("prueba_" if prueba else "") + NOMBRE + ".glb")
bpy.ops.export_scene.gltf(filepath=ruta, export_format="GLB", export_image_format="NONE", export_materials="EXPORT", export_tangents=False, export_normals=True, export_animations=False, export_yup=True)
print("GLB", ruta, os.path.getsize(ruta) // 1024, "KB")
