# Personaje de Pocalipto hecho en Blender (como módulo de Python) y exportado a .glb.
# Ejes de Blender: Z arriba, el personaje mira hacia -Y (al exportar, glTF lo pasa a Y arriba y +Z delante).
import bpy, bmesh, math, random, sys
from mathutils import Vector, Matrix, Euler

SALIDA = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "/home/claude/blender/personaje.glb"
random.seed(7)
bpy.ops.wm.read_factory_settings(use_empty=True)
escena = bpy.context.scene

# ---------------------------------------------------------------- materiales
def material(nombre, color, rug=0.8, metal=0.0, vertex_color=False, alfa=1.0):
    m = bpy.data.materials.new(nombre)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*color, 1)
    bsdf.inputs["Roughness"].default_value = rug
    bsdf.inputs["Metallic"].default_value = metal
    if alfa < 1:
        bsdf.inputs["Alpha"].default_value = alfa
        m.surface_render_method = 'BLENDED'
    if vertex_color:
        attr = m.node_tree.nodes.new("ShaderNodeVertexColor")
        attr.layer_name = "Color"
        m.node_tree.links.new(attr.outputs["Color"], bsdf.inputs["Base Color"])
    return m

def srgb(h):  # "#rrggbb" -> color lineal
    c = [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)

M = {
    "piel": material("Piel", srgb("#d6a184"), 0.55, vertex_color=True),
    "camiseta": material("Camiseta", srgb("#e3ded2"), 0.95, vertex_color=True),
    "pantalon": material("Pantalon", srgb("#5a4f38"), 0.92, vertex_color=True),
    "pantalon_liso": material("PantalonLiso", srgb("#544a33"), 0.92),
    "calcetin": material("Calcetin", srgb("#ebe9e2"), 0.95),
    "bota": material("Bota", srgb("#6e665a"), 0.8),
    "bota_osc": material("BotaOscura", srgb("#3f3a33"), 0.8),
    "suela": material("Suela", srgb("#2c241c"), 0.9),
    "naranja": material("Naranja", srgb("#b5532a"), 0.7),
    "pelo": material("Pelo", srgb("#1f1610"), 0.85),
    "negro": material("Negro", srgb("#0d0d0d"), 0.35),
    "cristal": material("Cristal", srgb("#dfe9ee"), 0.05, alfa=0.15),
    "ojo": material("Ojo", srgb("#ece6dc"), 0.2),
    "iris": material("Iris", srgb("#4a3220"), 0.3),
    "lona": material("Lona", srgb("#535633"), 0.92),
    "lona2": material("Lona2", srgb("#474a2c"), 0.92),
    "cinta": material("Cinta", srgb("#3a3c2b"), 0.85),
    "metal": material("Metal", srgb("#babdc0"), 0.3, 0.9),
    "rojo": material("Rojo", srgb("#a3271c"), 0.7),
    "una": material("Una", srgb("#e0b3a2"), 0.35),
    "labio": material("Labio", srgb("#a8665c"), 0.5),
}

def nuevo_obj(nombre, mesh):
    o = bpy.data.objects.new(nombre, mesh)
    escena.collection.objects.link(o)
    return o

def activar(o):
    bpy.ops.object.select_all(action='DESELECT')
    o.select_set(True)
    bpy.context.view_layer.objects.active = o

def suavizar(o, nivel=0):
    for p in o.data.polygons:
        p.use_smooth = True
    if nivel:
        mod = o.modifiers.new("Sub", 'SUBSURF'); mod.levels = nivel; mod.render_levels = nivel

def aplicar_mods(o):
    activar(o)
    for mod in list(o.modifiers):
        bpy.ops.object.modifier_apply(modifier=mod.name)

# ---------------------------------------------------------------- cuerpo con metaballs
# Cada "familia" de metaballs (mismo nombre base) se funde en una sola piel blanda.
def metaball(nombre, elementos, resolucion=0.012):
    mb = bpy.data.metaballs.new(nombre)
    mb.resolution = resolucion
    mb.render_resolution = resolucion
    mb.threshold = 0.6
    o = bpy.data.objects.new(nombre, mb)
    escena.collection.objects.link(o)
    for e in elementos:
        tipo, pos, radio = e[0], e[1], e[2]
        el = mb.elements.new(type=tipo)
        el.co = pos
        el.radius = radio
        el.stiffness = e[4] if len(e) > 4 else 2.0
        if tipo == 'ELLIPSOID':
            el.size_x, el.size_y, el.size_z = e[3]
        elif tipo == 'CAPSULE':
            a, b = Vector(e[3][0]), Vector(e[3][1])
            el.co = (a + b) / 2
            el.size_x = (b - a).length / 2
            el.rotation = (b - a).normalized().to_track_quat('X', 'Z')
    return o

def a_malla(o, nombre):
    activar(o)
    bpy.ops.object.convert(target='MESH')
    m = bpy.context.view_layer.objects.active
    m.name = nombre
    return m

def capsula(a, b, r, rig=2.0):
    return ('CAPSULE', (0, 0, 0), r, (a, b), rig)

cuerpo_el = [
    ('ELLIPSOID', (0, -0.075, 1.07), 0.4, (0.95, 0.95, 0.82)),  # barriga
    ('ELLIPSOID', (0, -0.01, 1.3), 0.36, (1.0, 0.72, 0.75)),  # pecho
    ('ELLIPSOID', (0, 0.03, 1.43), 0.3, (1.22, 0.62, 0.45)),  # hombros y espalda alta
    ('ELLIPSOID', (0, 0.03, 0.95), 0.35, (0.95, 0.8, 0.55)),  # caderas
    ('BALL', (0.1, 0.08, 0.9), 0.16), ('BALL', (-0.1, 0.08, 0.9), 0.16),  # culo
    capsula((0, 0.015, 1.46), (0, -0.0, 1.6), 0.17),  # cuello ancho
]
for s in (-1, 1):
    cuerpo_el.append(('ELLIPSOID', (s * 0.25, 0.02, 1.43), 0.17, (0.9, 0.8, 0.75)))  # deltoides
cuerpo = a_malla(metaball("Cuerpo", cuerpo_el), "CuerpoMalla")

piernas = []
for s, lado in ((1, "L"), (-1, "R")):
    el = [capsula((s * 0.13, 0.0, 0.88), (s * 0.14, 0.0, 0.52), 0.215),  # muslo
          capsula((s * 0.14, 0.0, 0.56), (s * 0.14, 0.015, 0.12), 0.14),
          ('ELLIPSOID', (s * 0.14, 0.03, 0.36), 0.165, (0.8, 0.85, 1.5)),  # gemelo
          capsula((s * 0.14, 0.015, 0.13), (s * 0.14, 0.0, 0.07), 0.1)]
    piernas.append(a_malla(metaball("Pierna" + lado, el, 0.01), "Pierna" + lado))

brazos = []
for s, lado in ((1, "L"), (-1, "R")):
    el = [capsula((s * 0.28, 0.01, 1.42), (s * 0.355, 0.02, 1.17), 0.135),  # brazo
          ('ELLIPSOID', (s * 0.31, 0.005, 1.32), 0.135, (0.9, 0.95, 1.25)),  # bíceps / grasa
          capsula((s * 0.36, 0.02, 1.17), (s * 0.405, 0.0, 0.95), 0.105),  # antebrazo
          ('ELLIPSOID', (s * 0.37, 0.012, 1.1), 0.11, (0.85, 0.9, 1.2))]
    brazos.append(a_malla(metaball("Brazo" + lado, el, 0.01), "Brazo" + lado))

# Manos: palma hacia el muslo, cuatro dedos de tres falanges y pulgar delante
manos = []
for s, lado in ((1, "L"), (-1, "R")):
    m0 = Vector((s * 0.41, 0.0, 0.92))
    el = [('ELLIPSOID', tuple(m0 + Vector((0, 0, -0.05))), 0.075, (0.42, 0.95, 1.05))]
    for i, (dy, largo) in enumerate([(-0.03, 1.0), (-0.01, 1.08), (0.01, 1.0), (0.029, 0.82)]):
        p = m0 + Vector((s * 0.003, dy, -0.1 + abs(i - 1.2) * 0.004))
        dirs = [Vector((-s * 0.25, 0, -1)), Vector((-s * 0.55, 0, -0.85)), Vector((-s * 0.85, 0, -0.55))]
        for k, L in enumerate([0.03, 0.023, 0.018]):
            q = p + dirs[k].normalized() * L * largo
            el.append(capsula(tuple(p), tuple(q), 0.016 - k * 0.0015 - (0.002 if i == 3 else 0), 2.5))
            p = q
    p = m0 + Vector((-s * 0.012, -0.035, -0.04))
    for k, d in enumerate([Vector((-s * 0.2, -0.6, -0.8)), Vector((-s * 0.35, -0.45, -0.85))]):
        q = p + d.normalized() * (0.03 if k == 0 else 0.024)
        el.append(capsula(tuple(p), tuple(q), 0.018 - k * 0.002, 2.5)); p = q
    manos.append(a_malla(metaball("Mano" + lado, el, 0.0045), "Mano" + lado))

# ---------------------------------------------------------------- cabeza esculpida
CAB = Vector((0, -0.02, 1.705))  # centro de la cabeza
RX, RY, RZ = 0.122, 0.128, 0.138  # ancho, fondo, alto
def G(x, y, cx, cy, sx, sy):
    return math.exp(-((x - cx) / sx) ** 2 - ((y - cy) / sy) ** 2)
def esculpir(x, z):  # x lateral, z altura (relativos al centro); devuelve cuánto sale hacia delante
    d = 0.007 * G(x, z, 0, 0.036, 0.065, 0.012)
    for s in (-1, 1):
        d -= 0.013 * G(x, z, s * 0.042, 0.016, 0.021, 0.014)
        d += 0.012 * G(x, z, s * 0.019, -0.042, 0.011, 0.009)
        d += 0.016 * G(x, z, s * 0.057, -0.03, 0.03, 0.03)
    d += 0.016 * G(x, z, 0, 0.002, 0.0095, 0.024)
    d += 0.04 * G(x, z, 0, -0.026, 0.015, 0.022)
    d += 0.014 * G(x, z, 0, -0.04, 0.015, 0.012)
    d += 0.009 * G(x, z, 0, -0.061, 0.026, 0.008)
    d += 0.008 * G(x, z, 0, -0.078, 0.022, 0.007)
    d -= 0.005 * G(x, z, 0, -0.07, 0.025, 0.0028)
    d += 0.012 * G(x, z, 0, -0.106, 0.026, 0.016)
    return d
def frente(x, z):
    q = 1 - (x / RX) ** 2 - (z / RZ) ** 2
    return math.sqrt(q) * RY if q > 0 else 0
def superficie(x, z):  # punto de la cara (en el mundo) para pegar cosas
    return CAB + Vector((x, -(frente(x, z) + esculpir(x, z)), z))

bm = bmesh.new()
bmesh.ops.create_uvsphere(bm, u_segments=96, v_segments=72, radius=1.0)
for v in bm.verts:
    dx, dy, dz = v.co
    x, y, z = dx * RX, dy * RY, dz * RZ
    delante = min(1, max(0, -dy * 2.2))
    y -= esculpir(x, z) * delante
    if z < -0.02:
        t = min(1, (-0.02 - z) / 0.09); x *= 1 + 0.1 * math.sin(t * math.pi * 0.85)
    if dz < -0.55 and dy < 0.2:
        t = min(1, (-0.55 - dz) / 0.35) * min(1, (0.2 - dy) / 0.6)
        z -= 0.022 * t; y -= 0.012 * t; x *= 1 + 0.06 * t
    v.co = CAB + Vector((x, y, z))
me = bpy.data.meshes.new("Cabeza"); bm.to_mesh(me); bm.free()
cabeza = nuevo_obj("Cabeza", me)
suavizar(cabeza)

# ---------------------------------------------------------------- juntar la piel y pintar (colores por vértice)
for o in [cuerpo, *piernas, *brazos, *manos]:
    o.data.materials.clear()
# ---------------------------------------------------------------- esqueleto (huesos) y pesos de la piel
HUESOS = {  # nombre: (inicio, fin, padre)
    "Caderas": ((0, 0, 0.93), (0, 0, 1.05), None),
    "Columna": ((0, 0, 1.05), (0, 0, 1.3), "Caderas"),
    "Pecho": ((0, 0, 1.3), (0, 0, 1.52), "Columna"),
    "Cuello": ((0, 0, 1.52), (0, -0.01, 1.63), "Pecho"),
    "Cabeza": ((0, -0.01, 1.63), (0, -0.01, 1.86), "Cuello"),
}
for s, L in ((1, "L"), (-1, "R")):
    HUESOS.update({
        "Muslo." + L: ((s * 0.13, 0, 0.9), (s * 0.14, 0, 0.52), "Caderas"),
        "Pierna." + L: ((s * 0.14, 0, 0.52), (s * 0.14, 0.015, 0.11), "Muslo." + L),
        "Pie." + L: ((s * 0.14, 0.015, 0.11), (s * 0.14, -0.13, 0.04), "Pierna." + L),
        "Hombro." + L: ((s * 0.08, 0, 1.48), (s * 0.27, 0.01, 1.44), "Pecho"),
        "Brazo." + L: ((s * 0.27, 0.01, 1.44), (s * 0.36, 0.02, 1.17), "Hombro." + L),
        "Antebrazo." + L: ((s * 0.36, 0.02, 1.17), (s * 0.405, 0, 0.95), "Brazo." + L),
        "Mano." + L: ((s * 0.405, 0, 0.95), (s * 0.41, 0, 0.82), "Antebrazo." + L),
    })
arm_data = bpy.data.armatures.new("Esqueleto")
esqueleto = bpy.data.objects.new("Esqueleto", arm_data); escena.collection.objects.link(esqueleto)
activar(esqueleto); bpy.ops.object.mode_set(mode='EDIT')
for n, (h, tl, padre) in HUESOS.items():
    b = arm_data.edit_bones.new(n); b.head = h; b.tail = tl
    b.align_roll(Vector((0, -1, 0)))  # así el eje X del hueso es el eje X del mundo (doblar hacia delante/atrás)
for n, (h, tl, padre) in HUESOS.items():
    if padre: arm_data.edit_bones[n].parent = arm_data.edit_bones[padre]; arm_data.edit_bones[n].use_connect = False
bpy.ops.object.mode_set(mode='OBJECT')

def dist_segmento(p, a, b):
    a, b = Vector(a), Vector(b); ab = b - a
    t_ = max(0, min(1, (p - a).dot(ab) / ab.length_squared))
    return (p - (a + ab * t_)).length
def pesos(o, huesos, potencia=4):
    for n in huesos:
        if n not in o.vertex_groups: o.vertex_groups.new(name=n)
    mw = o.matrix_world
    for v in o.data.vertices:
        p = mw @ v.co
        ws = {n: 1 / (dist_segmento(p, HUESOS[n][0], HUESOS[n][1]) + 0.02) ** potencia for n in huesos}
        tot = sum(ws.values())
        for n, w in ws.items():
            w /= tot
            if w > 0.03: o.vertex_groups[n].add([v.index], w, 'REPLACE')
pesos(cuerpo, ["Caderas", "Columna", "Pecho", "Cuello"])
for o, L in zip(piernas, ("L", "R")): pesos(o, ["Caderas", "Muslo." + L, "Pierna." + L, "Pie." + L])
for o, L in zip(brazos, ("L", "R")): pesos(o, ["Pecho", "Hombro." + L, "Brazo." + L, "Antebrazo." + L])
for o, L in zip(manos, ("L", "R")): pesos(o, ["Antebrazo." + L, "Mano." + L])
pesos(cabeza, ["Cabeza"])

piel = [cuerpo, *piernas, *brazos, *manos, cabeza]
for o in piel:
    activar(o)
    o.data.materials.append(M["piel"])
bpy.ops.object.select_all(action='DESELECT')
for o in piel:
    o.select_set(True)
bpy.context.view_layer.objects.active = cuerpo
bpy.ops.object.join()
piel_obj = bpy.context.view_layer.objects.active
piel_obj.name = "Piel"
suavizar(piel_obj)

def pintar(o, funcion):
    me = o.data
    if "Color" not in me.color_attributes:
        me.color_attributes.new("Color", 'BYTE_COLOR', 'CORNER')
    col = me.color_attributes["Color"]
    mw = o.matrix_world
    for poly in me.polygons:
        for li in poly.loop_indices:
            v = me.vertices[me.loops[li].vertex_index]
            col.data[li].color = (*funcion(mw @ v.co, v.normal), 1)

piel_base = srgb("#d6a184")
def color_piel(p, n):
    c = list(piel_base)
    r = p - CAB
    # Barba de varios días: mandíbula, barbilla y alrededor de la boca
    if -0.14 < r.z < -0.035 and r.y < 0.02 and abs(r.x) < 0.12:
        f = min(1, (-0.035 - r.z) / 0.03) * min(1, (0.12 - abs(r.x)) / 0.03)
        if not (abs(r.x) < 0.03 and -0.085 < r.z < -0.055 and r.y < -0.12):  # labios sin barba
            k = 0.55 * f * (0.7 + random.random() * 0.3)
            c = [c[i] * (1 - k) + srgb("#2a1d16")[i] * k for i in range(3)]
    # Coloretes en los mofletes y la nariz
    for cx, cz in ((-0.06, -0.02), (0.06, -0.02), (0, -0.035)):
        f = G(r.x, r.z, cx, cz, 0.028, 0.022) * (1 if r.y < -0.05 else 0)
        c = [c[i] * (1 - 0.25 * f) + srgb("#c86e5e")[i] * 0.25 * f for i in range(3)]
    # Labios
    if abs(r.x) < 0.024 and -0.083 < r.z < -0.056 and r.y < -0.12:
        c = list(srgb("#a8665c"))
    return c
pintar(piel_obj, color_piel)


# ---------------------------------------------------------------- ropa: copias de la piel un poco hacia fuera
def ropa(nombre, dentro, empuje, mat, color_fn=None):
    activar(piel_obj)
    bpy.ops.object.duplicate()
    o = bpy.context.view_layer.objects.active
    o.name = nombre
    bm = bmesh.new(); bm.from_mesh(o.data)
    fuera = [f for f in bm.faces if not dentro(f.calc_center_median())]
    bmesh.ops.delete(bm, geom=fuera, context='FACES')
    bm.normal_update()
    for v in bm.verts:
        v.co += v.normal * empuje(v.co)
    bm.to_mesh(o.data); bm.free()
    o.data.materials.clear(); o.data.materials.append(mat)
    if color_fn:
        pintar(o, color_fn)
    suavizar(o)
    return o

def en_cabeza(p): return (p - CAB).length < 0.17
def en_mano(p): return abs(p.x) > 0.33 and p.z < 1.0
def en_brazo(p): return abs(p.x) > 0.27 and p.z < 1.42

def dentro_camiseta(p):
    if en_cabeza(p) or p.z > 1.585 or p.z < 0.84: return False
    if en_brazo(p) and p.z < 1.25: return False  # manga corta
    return True
mancha = [(Vector((random.uniform(-0.22, 0.22), -0.3, random.uniform(0.95, 1.4))), random.uniform(0.015, 0.035)) for _ in range(3)]
def color_camiseta(p, n):
    c = list(srgb("#e3ded2"))
    k = 0.12 * (math.sin(p.x * 37) * math.sin(p.z * 23) * 0.5 + 0.5)  # suciedad
    c = [x * (1 - k) for x in c]
    for m, r in mancha:
        d = (Vector((p.x, 0, p.z)) - Vector((m.x, 0, m.z))).length
        if p.y < -0.1 and d < r * 1.6:
            k = min(1, max(0, (r * 1.6 - d) / (r * 0.8))) * 0.6
            c = [c[i] * (1 - k) + srgb("#7a1a12")[i] * k for i in range(3)]
    return c
camiseta = ropa("Camiseta", dentro_camiseta, lambda co: 0.012 + (0.006 if co.z < 0.95 else 0), M["camiseta"], color_camiseta)

def dentro_pantalon(p):
    if en_mano(p) or en_brazo(p) or p.z < 0.5: return False
    delante = min(1, max(0, -p.y / 0.3))
    return p.z < 0.93 - 0.13 * delante
def color_pantalon(p, n):
    c = list(srgb("#5a4f38")); k = 0.18 * (math.sin(p.x * 51 + p.z * 13) * 0.5 + 0.5)
    return [x * (1 - k) for x in c]
pantalon = ropa("Pantalon", dentro_pantalon, lambda co: 0.016 + (0.012 if co.z < 0.56 else 0), M["pantalon"], color_pantalon)

# La piel que queda tapada por la camiseta o el pantalón no se ve: se quita (y así pesa menos)
bm = bmesh.new(); bm.from_mesh(piel_obj.data)
tapada = []
for f in bm.faces:
    c = f.calc_center_median()
    if dentro_camiseta(c) and c.z > 0.9 and c.z < 1.55 and not (en_brazo(c) and c.z < 1.3): tapada.append(f)
    elif dentro_pantalon(c) and 0.56 < c.z < 0.86: tapada.append(f)
bmesh.ops.delete(bm, geom=tapada, context='FACES'); bm.to_mesh(piel_obj.data); bm.free()
for o, r in ((piel_obj, 0.45), (camiseta, 0.5), (pantalon, 0.5)):
    dec = o.modifiers.new("Menos", 'DECIMATE'); dec.ratio = r
    aplicar_mods(o)
def dentro_calcetin(p): return 0.17 < p.z < 0.32 and abs(p.x) < 0.25
calcetines = ropa("Calcetines", dentro_calcetin, lambda co: 0.005, M["calcetin"])

# Cinturón y bolsillos de los lados (cajas redondeadas)
def caja(nombre, centro, tam, mat, bisel=0.01, sub=0, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=centro, rotation=rot)
    o = bpy.context.view_layer.objects.active; o.name = nombre; o.scale = tam
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bisel:
        b = o.modifiers.new("B", 'BEVEL'); b.width = bisel; b.segments = 3
    if sub:
        s = o.modifiers.new("S", 'SUBSURF'); s.levels = sub
    o.data.materials.append(mat); suavizar(o)
    aplicar_mods(o)
    return o
for s in (-1, 1):
    caja("Bolsillo", (s * 0.305, 0.0, 0.62), (0.035, 0.16, 0.17), M["pantalon_liso"], 0.012)
    caja("Solapa", (s * 0.31, 0.0, 0.7), (0.04, 0.165, 0.04), M["pantalon_liso"], 0.01)

# ---------------------------------------------------------------- botas de montaña (metaballs para que sean blanditas)
botas = []
for s, lado in ((1, "L"), (-1, "R")):
    x = s * 0.14
    el = [('ELLIPSOID', (x, -0.045, 0.065), 0.115, (0.62, 1.35, 0.52)),
          capsula((x, 0.0, 0.08), (x, 0.0, 0.19), 0.125),
          ('ELLIPSOID', (x, -0.15, 0.05), 0.08, (0.85, 0.9, 0.6))]
    b = a_malla(metaball("Bota" + lado, el, 0.008), "Bota" + lado)
    b.data.materials.clear(); b.data.materials.append(M["bota"]); suavizar(b)
    suela = caja("Suela" + lado, (x, -0.045, 0.018), (0.1, 0.27, 0.035), M["suela"], 0.014, 1)
    caja("Detalle" + lado, (x + s * 0.06, -0.02, 0.07), (0.01, 0.1, 0.05), M["naranja"], 0.004)
    for i in range(4):
        caja("Cordon", (x, -0.07 - i * 0.025, 0.115 - i * 0.012), (0.06, 0.006, 0.006), M["negro"], 0.002, rot=(0.5, 0, 0))
    botas.append(b)

# ---------------------------------------------------------------- cara: ojos, párpados, orejas, bigote, cejas
def esfera_uv(nombre, centro, r, mat, esc=(1, 1, 1), seg=(24, 16)):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=centro, segments=seg[0], ring_count=seg[1])
    o = bpy.context.view_layer.objects.active; o.name = nombre; o.scale = esc
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.data.materials.append(mat); suavizar(o); return o
for s in (-1, 1):
    ex, ez = s * 0.042, 0.016
    c = superficie(ex, ez) + Vector((0, 0.009, 0))
    esfera_uv("Ojo", c, 0.0125, M["ojo"])
    esfera_uv("Iris", c + Vector((0, -0.0112, -0.001)), 0.0058, M["iris"], (1, 0.25, 1))
    esfera_uv("Pupila", c + Vector((0, -0.0124, -0.001)), 0.0028, M["negro"], (1, 0.2, 1))
    # Párpado de arriba: media esfera de piel un poco más grande, tapando la parte alta del ojo
    p = esfera_uv("Parpado", c, 0.0138, M["piel"], (1.05, 1.02, 1.0))
    bm = bmesh.new(); bm.from_mesh(p.data)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < 0.003], context='VERTS')
    bm.to_mesh(p.data); bm.free()
    pintar(p, lambda q, n: srgb("#d0987b"))
    # Oreja
    o = esfera_uv("Oreja", CAB + Vector((s * 0.122, 0.012, -0.005)), 0.03, M["piel"], (0.32, 0.68, 1.0))
    pintar(o, lambda q, n: srgb("#d39a7e"))
    bpy.ops.mesh.primitive_torus_add(major_radius=0.024, minor_radius=0.0055, location=CAB + Vector((s * 0.126, 0.012, -0.003)), rotation=(0, math.pi / 2, 0), major_segments=20, minor_segments=8)
    h = bpy.context.view_layer.objects.active; h.scale = (1.1, 0.75, 1.0); bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    h.data.materials.append(M["piel"]); suavizar(h); pintar(h, lambda q, n: srgb("#d39a7e"))

def pelitos(nombre, n, sitio, mat, grosor, largo):
    bm = bmesh.new()
    for _ in range(n):
        pos, direc = sitio()
        geom = bmesh.ops.create_cone(bm, cap_ends=False, segments=4, radius1=grosor, radius2=grosor * 0.3, depth=largo)
        rot = Vector((0, 0, 1)).rotation_difference(direc.normalized()).to_matrix().to_4x4()
        bmesh.ops.transform(bm, matrix=Matrix.Translation(pos + direc.normalized() * largo / 2) @ rot, verts=geom['verts'])
    me = bpy.data.meshes.new(nombre); bm.to_mesh(me); bm.free()
    o = nuevo_obj(nombre, me); me.materials.append(mat); return o
def bigote_sitio():
    x = random.uniform(-0.042, 0.042); z = -0.05 - random.random() * 0.009 - (abs(x) / 0.042) ** 2 * 0.012
    return superficie(x, z) + Vector((0, -0.002, 0)), Vector((x * 8, -0.45, -1))
pelitos("Bigote", 800, bigote_sitio, M["pelo"], 0.0017, 0.018)
for s in (-1, 1):
    def ceja_sitio(s=s):
        t = random.random(); x = s * (0.018 + t * 0.05); z = 0.035 + math.sin(t * math.pi) * 0.006 + random.uniform(-0.0035, 0.0035)
        return superficie(x, z) + Vector((0, -0.001, 0)), Vector((s * 1.0, -0.25, 0.3))
    pelitos("Ceja", 300, ceja_sitio, M["pelo"], 0.0014, 0.011)

# ---------------------------------------------------------------- pelo rizado: cientos de rizos (pequeños toros) sobre el cráneo
bm = bmesh.new()
centro = CAB + Vector((0, 0.012, 0.015)); esc = Vector((1.08, 1.06, 1.06))
inclina = Euler((0.72, 0, 0)).to_matrix()  # el pelo cubre más por detrás que por delante
colocados = 0
while colocados < 1150:
    th = random.random() * math.tau; ph = math.acos(1 - random.random() * 1.5)
    d = Vector((math.sin(ph) * math.sin(th), math.sin(ph) * math.cos(th), math.cos(ph)))
    d = inclina @ d
    if d.y < -0.4 and d.z < 0.58: continue  # frente
    if d.z < -0.38 or (d.z < -0.1 and d.y < 0.35): continue
    if abs(d.x) > 0.78 and d.z < 0.08 and d.y < 0.25: continue  # orejas
    capa = random.random()
    pos = centro + Vector((d.x * esc.x, d.y * esc.y, d.z * esc.z)) * (0.12 + capa * 0.035)
    g = bmesh.ops.create_circle(bm, cap_ends=False, segments=8, radius=0.0105)
    # convertir el círculo en un rizo con grosor: lo hacemos con un toro de verdad
    bmesh.ops.delete(bm, geom=g['verts'], context='VERTS')
    geo = bmesh.ops.create_uvsphere(bm, u_segments=6, v_segments=3, radius=0.0085)
    rot = Euler((random.random() * 6.3, random.random() * 6.3, random.random() * 6.3)).to_matrix().to_4x4()
    s = 0.85 + random.random() * 0.7
    bmesh.ops.transform(bm, matrix=Matrix.Translation(pos) @ rot @ Matrix.Diagonal((s * 1.6, s * 0.6, s * 1.3, 1)), verts=geo['verts'])
    colocados += 1
me = bpy.data.meshes.new("Pelo"); bm.to_mesh(me); bm.free()
pelo = nuevo_obj("Pelo", me); me.materials.append(M["pelo"]); suavizar(pelo)
bm = bmesh.new()
bmesh.ops.create_uvsphere(bm, u_segments=32, v_segments=20, radius=0.121)
bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < -0.02], context='VERTS')
bmesh.ops.transform(bm, matrix=Matrix.Translation(centro) @ Euler((0.72, 0, 0)).to_matrix().to_4x4() @ Matrix.Diagonal((1.08, 1.06, 1.06, 1)), verts=bm.verts)
me = bpy.data.meshes.new("Craneo"); bm.to_mesh(me); bm.free()
cr = nuevo_obj("Craneo", me); me.materials.append(M["pelo"]); suavizar(cr)

# ---------------------------------------------------------------- gafas de pasta negra
def tubo_curva(nombre, puntos, grosor, mat, cerrada=False, ancho=0.0):
    cu = bpy.data.curves.new(nombre, 'CURVE'); cu.dimensions = '3D'
    sp = cu.splines.new('POLY'); sp.points.add(len(puntos) - 1)
    for i, p in enumerate(puntos): sp.points[i].co = (*p, 1)
    sp.use_cyclic_u = cerrada
    cu.bevel_depth = grosor; cu.bevel_resolution = 2; cu.extrude = ancho
    o = bpy.data.objects.new(nombre, cu); escena.collection.objects.link(o)
    o.data.materials.append(mat)
    return a_malla(o, nombre)
for s in (-1, 1):
    cx, cz = s * 0.036, 0.016
    y = superficie(cx, cz).y - 0.012
    w, h = 0.029, 0.02
    pts = []
    for ang in range(0, 360, 15):
        a = math.radians(ang); x = math.cos(a); z = math.sin(a)
        f = 1 / max(abs(x) ** 6 + abs(z) ** 6, 1e-6) ** (1 / 6)  # rectángulo redondeado
        pts.append(Vector((CAB.x + cx + x * f * w, y, CAB.z + cz + z * f * h)))
    tubo_curva("Montura", pts, 0.0035, M["negro"], True)
    bpy.ops.mesh.primitive_plane_add(size=1, location=(CAB.x + cx, y + 0.001, CAB.z + cz), rotation=(math.pi / 2, 0, 0))
    cr = bpy.context.view_layer.objects.active; cr.scale = (0.056, 0.038, 1); bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    cr.data.materials.append(M["cristal"])
    tubo_curva("Patilla", [CAB + Vector((s * 0.066, y - CAB.y + 0.004, cz + 0.008)), CAB + Vector((s * 0.122, 0.0, cz + 0.008)), CAB + Vector((s * 0.124, 0.05, cz - 0.01))], 0.0028, M["negro"])
tubo_curva("Puente", [CAB + Vector((-0.008, superficie(0, 0.02).y - CAB.y - 0.012, 0.02)), CAB + Vector((0, superficie(0, 0.02).y - CAB.y - 0.014, 0.024)), CAB + Vector((0.008, superficie(0, 0.02).y - CAB.y - 0.012, 0.02))], 0.003, M["negro"])


# ---------------------------------------------------------------- dibujo de la camiseta (una calcomanía pegada al pecho)
img = bpy.data.images.load("/home/claude/blender/camiseta.png")
mat_dibujo = bpy.data.materials.new("DibujoCamiseta"); mat_dibujo.use_nodes = True
nt = mat_dibujo.node_tree; bsdf = nt.nodes["Principled BSDF"]; tex = nt.nodes.new("ShaderNodeTexImage"); tex.image = img
nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"]); nt.links.new(tex.outputs["Alpha"], bsdf.inputs["Alpha"])
bsdf.inputs["Roughness"].default_value = 0.95; mat_dibujo.surface_render_method = 'BLENDED'
bpy.ops.mesh.primitive_grid_add(x_subdivisions=16, y_subdivisions=16, size=0.2, location=(0, -0.28, 1.27), rotation=(math.pi / 2, 0, 0))
dib = bpy.context.view_layer.objects.active; dib.name = "Dibujo"; dib.data.materials.append(mat_dibujo)
sw = dib.modifiers.new("Pegar", 'SHRINKWRAP'); sw.target = camiseta; sw.wrap_method = 'NEAREST_SURFACEPOINT'; sw.offset = 0.003
aplicar_mods(dib); suavizar(dib)

# ---------------------------------------------------------------- mochila militar
def cajar(nombre, centro, tam, mat, bisel=0.03, sub=1):
    return caja(nombre, centro, tam, mat, bisel, sub)
espalda = 0.16  # dónde acaba la espalda (y)
cajar("Mochila", (0, espalda + 0.12, 1.3), (0.44, 0.24, 0.56), M["lona"], 0.06)
cajar("Tapa", (0, espalda + 0.125, 1.58), (0.45, 0.26, 0.09), M["lona2"], 0.03)
cajar("BolsilloMochila", (0, espalda + 0.255, 1.18), (0.32, 0.08, 0.2), M["lona2"], 0.03)
cajar("BolsilloAlto", (0, espalda + 0.25, 1.4), (0.22, 0.06, 0.13), M["lona2"], 0.02)
for s in (-1, 1):
    cajar("Lateral", (s * 0.255, espalda + 0.12, 1.22), (0.08, 0.15, 0.26), M["lona2"], 0.025)
    caja("TiraTapa", (s * 0.11, espalda + 0.255, 1.52), (0.02, 0.012, 0.16), M["cinta"], 0.004)
    caja("Hebilla", (s * 0.11, espalda + 0.262, 1.45), (0.03, 0.012, 0.025), M["negro"], 0.004)
for i in range(3):
    caja("Molle", (0, espalda + 0.297, 1.14 - i * 0.04), (0.3, 0.006, 0.013), M["cinta"], 0.002)
caja("Tirador", (0.12, espalda + 0.3, 1.2), (0.02, 0.01, 0.05), M["rojo"], 0.003)
bpy.ops.mesh.primitive_torus_add(major_radius=0.04, minor_radius=0.009, location=(0, espalda + 0.12, 1.63), rotation=(0, math.pi / 2, 0), major_segments=16, minor_segments=6)
bpy.context.view_layer.objects.active.data.materials.append(M["cinta"])
# Parche "GAMER SURVIVOR" (imagen hecha con Pillow)
from PIL import Image, ImageDraw, ImageFont
im = Image.new("RGB", (256, 112), (42, 42, 36)); d = ImageDraw.Draw(im)
d.rectangle((4, 4, 251, 107), outline=(138, 132, 102), width=5)
try:
    f = ImageFont.truetype("/home/claude/proyecto/assets/fuentes/ChakraPetch-Bold.ttf", 38)
except Exception:
    f = ImageFont.load_default()
for txt, y in (("GAMER", 12), ("SURVIVOR", 56)):
    w = d.textlength(txt, font=f); d.text(((256 - w) / 2, y), txt, fill=(217, 209, 179), font=f)
im.save("/home/claude/blender/parche.png")
mp = bpy.data.materials.new("Parche"); mp.use_nodes = True
tx = mp.node_tree.nodes.new("ShaderNodeTexImage"); tx.image = bpy.data.images.load("/home/claude/blender/parche.png")
mp.node_tree.links.new(tx.outputs["Color"], mp.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
bpy.ops.mesh.primitive_plane_add(size=1, location=(0, espalda + 0.282, 1.42), rotation=(math.pi / 2, 0, math.pi))
pa = bpy.context.view_layer.objects.active; pa.scale = (0.13, 0.057, 1); bpy.ops.object.transform_apply(location=False, rotation=False, scale=True); pa.data.materials.append(mp)
# Taza de metal colgando de un mosquetón
bpy.ops.mesh.primitive_cylinder_add(radius=0.042, depth=0.08, location=(0.33, espalda + 0.13, 1.08), vertices=20)
bpy.context.view_layer.objects.active.data.materials.append(M["metal"])
bpy.ops.mesh.primitive_torus_add(major_radius=0.018, minor_radius=0.004, location=(0.31, espalda + 0.13, 1.15), rotation=(0, math.pi / 2, 0), major_segments=14, minor_segments=6)
bpy.context.view_layer.objects.active.data.materials.append(M["metal"])
# Correas: por encima de los hombros y bajando por delante a los lados de la barriga
for s in (-1, 1):
    x = s * 0.13
    tubo_curva("Correa", [(x, espalda + 0.02, 1.42), (x * 1.05, 0.08, 1.56), (x * 1.08, -0.05, 1.585), (x * 1.1, -0.17, 1.49), (x * 1.3, -0.235, 1.3), (x * 1.75, -0.27, 1.12), (x * 2.0, -0.17, 1.0)], 0.004, M["cinta"], ancho=0.013)
caja("CorreaPecho", (0, -0.235, 1.36), (0.26, 0.01, 0.02), M["cinta"], 0.003)
# Walkie en la correa izquierda
caja("Walkie", (0.15, -0.235, 1.43), (0.055, 0.035, 0.1), M["negro"], 0.008)
bpy.ops.mesh.primitive_cylinder_add(radius=0.006, depth=0.07, location=(0.135, -0.235, 1.51), vertices=8)
bpy.context.view_layer.objects.active.data.materials.append(M["negro"])
# Reloj en la muñeca izquierda (x positiva = izquierda del personaje)
bpy.ops.mesh.primitive_torus_add(major_radius=0.046, minor_radius=0.008, location=(0.405, 0.0, 0.975), major_segments=20, minor_segments=6)
bpy.context.view_layer.objects.active.data.materials.append(M["negro"])
caja("Esfera", (0.452, 0.0, 0.975), (0.012, 0.042, 0.04), M["negro"], 0.004)


# ---------------------------------------------------------------- unir todo al esqueleto
def todo_a(o, hueso):
    if hueso not in o.vertex_groups: o.vertex_groups.new(name=hueso)
    o.vertex_groups[hueso].add(list(range(len(o.data.vertices))), 1.0, 'REPLACE')
for o in list(escena.objects):
    if o.type != 'MESH': continue
    if not o.vertex_groups:  # piezas rígidas: van con el hueso más cercano que les toca
        c = o.matrix_world @ (sum((Vector(b) for b in o.bound_box), Vector()) / 8)
        if (c - CAB).length < 0.22 and c.z > 1.55: h = "Cabeza"
        elif c.z < 0.2: h = "Pie." + ("L" if c.x > 0 else "R")
        elif c.z < 0.8 and abs(c.x) > 0.2: h = "Muslo." + ("L" if c.x > 0 else "R")
        elif abs(c.x) > 0.38 and c.z < 1.05: h = "Antebrazo." + ("L" if c.x > 0 else "R")
        elif o.name.startswith("Dibujo"): h = None
        else: h = "Pecho"
        if h: todo_a(o, h)
        else: pesos(o, ["Columna", "Pecho"])
    mod = o.modifiers.new("Esqueleto", 'ARMATURE'); mod.object = esqueleto
    o.parent = esqueleto

# ---------------------------------------------------------------- animaciones: Quieto, Andar, Correr, Golpear
for pb in esqueleto.pose.bones: pb.rotation_mode = 'XYZ'
esqueleto.animation_data_create()
def animacion(nombre, cuadros, fn):
    act = bpy.data.actions.new(nombre)
    esqueleto.animation_data.action = act
    for f in range(cuadros + 1):
        t_ = f / cuadros
        for pb in esqueleto.pose.bones: pb.rotation_euler = (0, 0, 0); pb.location = (0, 0, 0)
        fn(t_)
        for pb in esqueleto.pose.bones:
            pb.keyframe_insert("rotation_euler", frame=f + 1)
        esqueleto.pose.bones["Caderas"].keyframe_insert("location", frame=f + 1)
    pista = esqueleto.animation_data.nla_tracks.new(); pista.name = nombre
    pista.strips.new(nombre, 1, act)
    esqueleto.animation_data.action = None
P = lambda n: esqueleto.pose.bones[n]
def quieto(t_):
    s = math.sin(t_ * math.tau)
    P("Pecho").rotation_euler.x = 0.015 * s
    P("Cabeza").rotation_euler.z = 0.25 * math.sin(t_ * math.tau)
    for L, sg in (("L", 1), ("R", -1)):
        P("Brazo." + L).rotation_euler.y = 0.0
        P("Antebrazo." + L).rotation_euler.x = 0.12
def paso(t_, amp, vel):
    s, c = math.sin(t_ * math.tau), math.cos(t_ * math.tau)
    P("Caderas").location = (0, 0.02 * amp * abs(math.cos(t_ * math.tau)), 0)  # sube y baja (eje Y del hueso = arriba)
    P("Caderas").rotation_euler.y = 0.06 * s * amp
    P("Pecho").rotation_euler.y = -0.1 * s * amp
    P("Columna").rotation_euler.x = 0.06 * amp
    for L, sg in (("L", 1), ("R", -1)):
        P("Muslo." + L).rotation_euler.x = -0.45 * amp * s * sg
        P("Pierna." + L).rotation_euler.x = 0.75 * amp * max(0, s * sg)
        P("Pie." + L).rotation_euler.x = 0.2 * amp * c * sg
        P("Brazo." + L).rotation_euler.x = 0.45 * amp * s * sg
        P("Antebrazo." + L).rotation_euler.x = 0.25 + 0.3 * amp
animacion("Quieto", 72, quieto)
animacion("Andar", 26, lambda t_: paso(t_, 1.0, 1))
animacion("Correr", 16, lambda t_: paso(t_, 1.6, 2))
def golpe(t_):
    p = math.sin(min(1, t_ / 0.4) * math.pi)
    P("Brazo.R").rotation_euler.x = 1.5 * p + 0.2
    P("Antebrazo.R").rotation_euler.x = 1.3 * (1 - p) + 0.1
    P("Brazo.L").rotation_euler.x = 0.4
    P("Antebrazo.L").rotation_euler.x = 1.4
    P("Pecho").rotation_euler.z = 0.35 * p
    P("Columna").rotation_euler.x = 0.1 * p
animacion("Golpear", 22, golpe)

for o in sorted([o for o in escena.objects if o.type=='MESH'], key=lambda o: -len(o.data.polygons))[:6]: print('CARAS', o.name, len(o.data.polygons))
bpy.ops.export_scene.gltf(filepath=SALIDA, export_format='GLB', use_selection=False, export_apply=False, export_animation_mode='NLA_TRACKS', export_skins=True)
print("EXPORTADO", SALIDA, sum(len(o.data.polygons) for o in escena.objects if o.type == 'MESH'), "caras")
