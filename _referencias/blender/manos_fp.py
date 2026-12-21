# Manos de primera persona de Pocalipto (versión 2), con una mano de verdad (con esqueleto)
# a la que se le doblan los dedos alrededor de cada cosa.
# Mano base: "generic-hand" de WebXR Input Profiles (Amazon, licencia MIT).
# Espacio de cámara: el ojo en el origen, X derecha, Y delante, Z arriba (glTF lo pasa a -Z delante).
# Poses: Pose_Pistola, Pose_Linterna, Pose_Movil, Pose_Pala (cada una cuelga de un Empty-bisagra).
# Anclas: Ancla_Boca, Ancla_Foco, Ancla_Movil, Ancla_Pala (la punta de la hoja).
import bpy, bmesh, math, sys
from mathutils import Vector, Matrix, Quaternion, Euler
import os
AQUI = os.path.dirname(os.path.abspath(__file__)) + "/"
SALIDA = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else AQUI + "../../assets/personaje/manos_fp.glb"
bpy.ops.wm.read_factory_settings(use_empty=True)
escena = bpy.context.scene

def srgb(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)

def material(nombre, color, rug=0.8, metal=0.0, vc=False):
    m = bpy.data.materials.new(nombre); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1); b.inputs["Roughness"].default_value = rug
    b.inputs["Metallic"].default_value = metal
    if vc:
        a = m.node_tree.nodes.new("ShaderNodeVertexColor"); a.layer_name = "Color"
        m.node_tree.links.new(a.outputs["Color"], b.inputs["Base Color"])
    return m

PIEL = material("Piel", srgb("#d6a184"), 0.55, vc=True)
UNA = material("Una", srgb("#e2b8a6"), 0.3)
CORREDERA = material("Corredera", srgb("#2a2b2d"), 0.35, 0.8)
POLIMERO = material("Polimero", srgb("#161617"), 0.6)
NEGRO = material("NegroMate", srgb("#0b0b0b"), 0.7)
ALUMINIO = material("Aluminio", srgb("#3b3c40"), 0.3, 0.85)
CRISTAL = material("CristalLinterna", srgb("#fff3d6"), 0.05)
CARCASA = material("CarcasaMovil", srgb("#333d4c"), 0.45, 0.2)
CORREA = material("CorreaReloj", srgb("#121212"), 0.6)
ESFERA = material("EsferaReloj", srgb("#20302a"), 0.15, 0.3)
MADERA = material("MangoPala", srgb("#8a6440"), 0.65)
ACERO = material("HojaPala", srgb("#5d6066"), 0.45, 0.75)
OXIDO = material("OxidoPala", srgb("#6b3f24"), 0.85, 0.2)
FILO = material("FiloPala", srgb("#a3a6aa"), 0.3, 0.9)

def activar(o):
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
    bpy.context.view_layer.objects.active = o

def caja(nombre, tam, centro, mat, rot=None, bisel=0.0015):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts: v.co = Vector((v.co.x * tam[0], v.co.y * tam[1], v.co.z * tam[2]))
    me = bpy.data.meshes.new(nombre); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(nombre, me); escena.collection.objects.link(o)
    o.data.materials.append(mat)
    if bisel > 0:
        mod = o.modifiers.new("b", 'BEVEL'); mod.width = bisel; mod.segments = 2
        activar(o); bpy.ops.object.modifier_apply(modifier="b")
    o.matrix_world = Matrix.Translation(Vector(centro)) @ (rot.to_matrix().to_4x4() if rot else Matrix())
    return o

def cilindro(nombre, radio, largo, centro, eje, mat, seg=20, radio2=None, liso=True):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=radio, radius2=radio2 if radio2 is not None else radio, depth=largo)
    me = bpy.data.meshes.new(nombre); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(nombre, me); escena.collection.objects.link(o)
    o.data.materials.append(mat)
    if liso:
        for p in o.data.polygons: p.use_smooth = len(p.vertices) == 4
    q = Vector((0, 0, 1)).rotation_difference(Vector(eje).normalized())
    o.matrix_world = Matrix.Translation(Vector(centro)) @ q.to_matrix().to_4x4()
    return o

# ---------------------------------------------------------------- la mano con esqueleto
class Mano:
    """Carga la mano (izquierda o derecha), le dobla los dedos y la deja como malla fija."""
    def __init__(self, lado, nombre):
        antes = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=AQUI + ("mano_xr_right.glb" if lado == "der" else "mano_xr_left.glb"))
        nuevos = [o for o in bpy.data.objects if o not in antes]
        for o in nuevos:
            if o.type == 'MESH' and len(o.data.vertices) < 100:
                bpy.data.objects.remove(o)
        self.arm = [o for o in bpy.data.objects if o not in antes and o.type == 'ARMATURE'][0]
        self.malla = [o for o in bpy.data.objects if o not in antes and o.type == 'MESH'][0]
        self.malla.name = nombre
        self.lado = lado
        # palma: hacia -X en la derecha y +X en la izquierda (en el espacio de la mano)
        self.N = Vector((-1, 0, 0)) if lado == "der" else Vector((1, 0, 0))
        self.giro_total = {}
        activar(self.arm)
        bpy.ops.object.mode_set(mode='POSE')

    def b(self, n): return self.arm.pose.bones[n]

    def girar(self, nombre, eje, grados, siguientes=()):
        h = self.b(nombre).head.copy()
        q = Quaternion(eje.normalized(), math.radians(grados))
        R = Matrix.Translation(h) @ q.to_matrix().to_4x4() @ Matrix.Translation(-h)
        for n in (nombre,) + tuple(siguientes):
            self.b(n).matrix = R @ self.b(n).matrix
            bpy.context.view_layer.update()
        self.giro_total[nombre] = q @ self.giro_total.get(nombre, Quaternion())
        return q

    def dedo(self, d, a1, a2, a3, separa=0.0):
        """Dobla un dedo (grados en cada articulación). 'separa' lo abre o cierra hacia los lados."""
        hs = ["%s-phalanx-proximal" % d, "%s-phalanx-intermediate" % d, "%s-phalanx-distal" % d, "%s-tip" % d]
        F = (self.b(hs[1]).head - self.b(hs[0]).head).normalized()
        eje = F.cross(self.N)
        if separa:
            self.girar(hs[0], self.N, separa, hs[1:])
        total = Quaternion()
        for i, a in enumerate((a1, a2, a3)):
            total = self.girar(hs[i], eje, a, hs[i + 1:]) @ total
        self.dorso = getattr(self, "dorso", {})
        self.dorso[d] = (Quaternion(self.N, math.radians(separa)) if separa else Quaternion())
        self.dorso[d] = total @ self.dorso[d]

    def pulgar_hacia(self, destino_punta, doblar=0.0):
        """Gira el pulgar entero (desde su base) para que la punta vaya hacia 'destino_punta'."""
        hs = ["thumb-metacarpal", "thumb-phalanx-proximal", "thumb-phalanx-distal", "thumb-tip"]
        base = self.b(hs[0]).head
        q = (self.b(hs[3]).head - base).rotation_difference(Vector(destino_punta) - base)
        h = base.copy()
        R = Matrix.Translation(h) @ q.to_matrix().to_4x4() @ Matrix.Translation(-h)
        for n in hs:
            self.b(n).matrix = R @ self.b(n).matrix
            bpy.context.view_layer.update()
        if doblar:
            F = (self.b(hs[3]).head - self.b(hs[2]).head).normalized()
            eje = F.cross(self.N)
            self.girar(hs[2], eje, doblar, hs[3:])

    def punto(self, hueso): return self.arm.matrix_world @ self.b(hueso).head

    def fijar(self, M, grosor=1.08):
        """Pone la mano en su sitio (matriz M: mano -> cámara), aplica la pose y la deja lista."""
        bpy.ops.object.mode_set(mode='OBJECT')
        # Uñas: en el dorso de la última falange de cada dedo
        unas = []
        for d in ("thumb", "index-finger", "middle-finger", "ring-finger", "pinky-finger"):
            dist = "thumb-phalanx-distal" if d == "thumb" else "%s-phalanx-distal" % d
            punta = self.b("%s-tip" % d).head
            atras = self.b(dist).head
            dirf = (punta - atras).normalized()
            dorso = -self.N
            if d in getattr(self, "dorso", {}):
                dorso = self.dorso[d] @ (-self.N)
            else:  # pulgar: el dorso es perpendicular a su dirección, hacia fuera de la palma
                dorso = (dirf.cross(self.N) if self.lado == "der" else self.N.cross(dirf)).normalized()
                dorso = (dorso - dirf * dorso.dot(dirf)).normalized()
            dorso = (dorso - dirf * dorso.dot(dirf)).normalized()
            ancho = 0.0105 if d == "thumb" else (0.0085 if d != "pinky-finger" else 0.0072)
            c = punta - dirf * 0.0075 + dorso * 0.0055
            lado_v = dirf.cross(dorso).normalized()
            rot = Matrix((lado_v, dirf, dorso)).transposed().to_quaternion()
            u = caja("Una_" + self.malla.name, (ancho, 0.0105, 0.0016), c, UNA, rot, bisel=0.0007)
            unas.append(u)
        mw_arm = self.arm.matrix_world
        h_muneca = mw_arm @ self.b("wrist").head
        h_palma = mw_arm @ self.b("middle-finger-phalanx-proximal").head
        eje_m = (h_muneca - h_palma).normalized()  # de la palma hacia el codo
        # Aplica la pose a la malla
        activar(self.malla)
        for mod in list(self.malla.modifiers):
            if mod.type == 'ARMATURE':
                bpy.ops.object.modifier_apply(modifier=mod.name)
        self.malla.parent = None
        mw = self.arm.matrix_world.copy()
        self.malla.matrix_world = mw
        bpy.data.objects.remove(self.arm)
        activar(self.malla)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        # Un poco más gorda (el personaje es grandote) y suave
        me = self.malla.data
        centro = sum((v.co for v in me.vertices), Vector()) / len(me.vertices)
        for v in me.vertices:
            v.co = v.co + v.normal * 0.0012 * (grosor - 1.0) / 0.08
        sub = self.malla.modifiers.new("s", 'SUBSURF'); sub.levels = 1
        bpy.ops.object.modifier_apply(modifier="s")
        for p in me.polygons: p.use_smooth = True
        me.materials.clear(); me.materials.append(PIEL)
        # Color: piel, algo más rojiza en nudillos y puntas, más morena por el dorso
        attr = me.color_attributes.new("Color", 'FLOAT_COLOR', 'POINT')
        base = Vector(srgb("#d6a184")); rojo = Vector(srgb("#c27a66")); moreno = Vector(srgb("#bf8a6c"))
        for v in me.vertices:
            c = base.copy()
            if v.normal.dot(-self.N) > 0.3:
                c = c.lerp(moreno, 0.25)
            attr.data[v.index].color = (*c, 1)
        # Boca de la muñeca (la malla acaba ahí): el borde abierto más alejado de la palma
        bm = bmesh.new(); bm.from_mesh(me)
        dmax = max(v.co.dot(eje_m) for v in bm.verts)
        tapa = [f for f in bm.faces if all(v.co.dot(eje_m) > dmax - 0.0025 for v in f.verts)]
        bmesh.ops.delete(bm, geom=tapa, context='FACES_ONLY')
        bm.verts.ensure_lookup_table()
        borde_v = [v for v in bm.verts if v.is_boundary and v.co.dot(eje_m) > dmax - 0.02]
        c = sum((v.co for v in borde_v), Vector()) / len(borde_v)
        u = eje_m.orthogonal().normalized(); w = eje_m.cross(u)
        bins = {}
        for v in borde_v:
            d = v.co - c
            k = int((math.atan2(d.dot(w), d.dot(u)) + math.pi) / (2 * math.pi) * 40) % 40
            dist = (d - eje_m * d.dot(eje_m)).length
            if k not in bins or dist > bins[k][0]:
                bins[k] = (dist, v.co.copy())
        bm.to_mesh(me); bm.free()
        r = sum(bins[k][0] for k in bins) / len(bins)
        self.borde = [M @ bins[k][1] for k in sorted(bins)]
        self.muneca = (M @ c, r, (M.to_3x3() @ eje_m).normalized())
        for o in [self.malla] + unas:
            o.matrix_world = M @ o.matrix_world
        return [self.malla] + unas

def tubo(nombre, a, b, r1, r2):
    o = cilindro(nombre, r1, (b - a).length, (a + b) / 2, b - a, PIEL, 18, radio2=r2)
    q = Vector((0, 0, -1)).rotation_difference((b - a).normalized())
    o.matrix_world = Matrix.Translation((a + b) / 2) @ q.to_matrix().to_4x4()
    attr = o.data.color_attributes.new("Color", 'FLOAT_COLOR', 'POINT')
    for v in o.data.vertices: attr.data[v.index].color = (*srgb("#cf9a7d"), 1)
    for p in o.data.polygons: p.use_smooth = True
    return o

def antebrazo(nombre, mano, codo, lado=1.0):
    """Antebrazo empalmado con la boca de la muñeca de la mano: sale recto unos centímetros
    y luego se dobla suavemente hacia el codo (una curva, sin bultos)."""
    c, r, eje = mano.muneca
    codo = Vector(codo)
    p0 = c - eje * 0.012
    p1 = c + eje * 0.06
    pts = []
    for i in range(13):
        s = i / 12.0
        # curva de Bézier: muñeca → (salida recta) → codo
        q = (1 - s) ** 2 * p0 + 2 * (1 - s) * s * p1 + s * s * codo
        pts.append(q)
    # El primer anillo es el borde de la muñeca (muestreado en 24 puntos); se va volviendo
    # una elipse algo más gorda hacia el codo.
    borde = mano.borde
    seg = len(borde)
    muestra = borde
    rel0 = [v - c for v in muestra]
    bm = bmesh.new()
    anillos = []
    for i, q in enumerate(pts):
        s = i / 12.0
        d = (pts[min(i + 1, 12)] - pts[max(i - 1, 0)]).normalized()
        # gira el borde de la muñeca para que quede perpendicular a la dirección de este tramo
        giro = eje.rotation_difference(d)
        crece = 1.0 + 0.55 * s ** 0.7
        anillo = []
        for k in range(seg):
            v = giro @ rel0[k]
            redondo = v.normalized() * r
            v = v.lerp(redondo, min(1.0, s * 1.6)) * crece * (0.97 if i == 0 else 1.0)
            anillo.append(bm.verts.new(q + v))
        anillos.append(anillo)
    for i in range(12):
        for k in range(seg):
            bm.faces.new((anillos[i][k], anillos[i][(k + 1) % seg], anillos[i + 1][(k + 1) % seg], anillos[i + 1][k]))
    bm.faces.new(list(reversed(anillos[-1])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(nombre); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(nombre, me); escena.collection.objects.link(o)
    o.data.materials.append(PIEL)
    attr = me.color_attributes.new("Color", 'FLOAT_COLOR', 'POINT')
    for v in me.vertices: attr.data[v.index].color = (*srgb("#cf9a7d"), 1)
    for p in me.polygons: p.use_smooth = True
    # Una sola malla con la mano (se cosen los bordes: sin raya en la muñeca)
    activar(mano.malla); o.select_set(True)
    bpy.ops.object.join()
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.mesh.remove_doubles(threshold=0.0012)
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode='OBJECT')
    return None, c + eje * 0.03


def marco(X, Y, Z, origen):
    """Matriz con ejes X, Y, Z (columnas) y un origen."""
    m = Matrix((Vector(X).normalized(), Vector(Y).normalized(), Vector(Z).normalized())).transposed().to_4x4()
    m.translation = Vector(origen)
    return m

def colgar(objs, nombre, bisagra):
    e = bpy.data.objects.new(nombre, None); escena.collection.objects.link(e)
    e.location = bisagra
    bpy.context.view_layer.update()
    for o in objs:
        mw = o.matrix_world.copy(); o.parent = e
        o.matrix_parent_inverse = e.matrix_world.inverted(); o.matrix_world = mw
    return e

def ancla(nombre, pos, rot=None):
    e = bpy.data.objects.new(nombre, None); escena.collection.objects.link(e)
    e.matrix_world = Matrix.Translation(Vector(pos)) @ (rot.to_matrix().to_4x4() if rot else Matrix())
    return e

ARGS = {}
for a in sys.argv:
    if "=" in a and not a.startswith("-"):
        k, v = a.split("=", 1); ARGS[k] = [float(x) for x in v.split(",")]
def arg(k, d): return ARGS.get(k, d)

# =============================================================== POSE 1: PISTOLA
P = Vector((0.075, 0.34, -0.155))  # parte de arriba de la empuñadura (en la cámara)
G_DIR = Vector((0, -0.27, -1)).normalized()
def G(t): return P + G_DIR * t + Vector((0, -0.004, 0))
pistola = []
pistola.append(caja("Corredera", (0.028, 0.19, 0.03), P + Vector((0, 0.058, 0.021)), CORREDERA))
for i in range(7):
    pistola.append(caja("Estria%d" % i, (0.0295, 0.0018, 0.022), P + Vector((0, -0.028 + i * 0.0045, 0.023)), POLIMERO, bisel=0))
pistola.append(caja("Armazon", (0.026, 0.13, 0.019), P + Vector((0, 0.052, -0.004)), POLIMERO))
rot_g = Vector((0, 0, -1)).rotation_difference(G_DIR)
pistola.append(caja("Empunadura", (0.03, 0.048, 0.118), G(0.057), POLIMERO, rot_g, bisel=0.004))
pistola.append(caja("Cola", (0.026, 0.02, 0.012), P + Vector((0, -0.03, -0.004)), POLIMERO, Quaternion((1, 0, 0), 0.4)))
pistola.append(caja("GuardaAbajo", (0.016, 0.052, 0.005), P + Vector((0, 0.05, -0.04)), POLIMERO))
pistola.append(caja("GuardaFrente", (0.016, 0.006, 0.03), P + Vector((0, 0.074, -0.026)), POLIMERO, Quaternion((1, 0, 0), -0.25)))
pistola.append(caja("Gatillo", (0.006, 0.005, 0.02), P + Vector((0, 0.036, -0.022)), NEGRO, Quaternion((1, 0, 0), 0.3)))
pistola.append(cilindro("BocaCanon", 0.0055, 0.004, P + Vector((0, 0.154, 0.024)), (0, 1, 0), NEGRO, 14))
pistola.append(caja("MiraDelantera", (0.004, 0.006, 0.006), P + Vector((0, 0.145, 0.039)), NEGRO))
for x in (-0.0075, 0.0075):
    pistola.append(caja("MiraTrasera", (0.006, 0.008, 0.007), P + Vector((x, -0.026, 0.039)), NEGRO))
pistola.append(caja("Retenida", (0.003, 0.016, 0.005), P + Vector((-0.0145, 0.012, 0.002)), NEGRO))

# --- mano derecha: ejes de la mano -> pistola: X=X, -Z = delante (Y), Y = arriba (Z)
md = Mano("der", "ManoDerPistola")
a = arg("der", [70, 85, 45])
for d in ("middle-finger", "ring-finger", "pinky-finger"):
    md.dedo(d, *a)
ai = arg("idx", [25, 55, 25])
md.dedo("index-finger", *ai)
pt = arg("pul", [-0.024, 0.036, -0.07])
md.pulgar_hacia(Vector(pt), arg("puld", [10])[0])
# en el espacio de la mano: dónde va la parte de arriba de la empuñadura
o = Vector(arg("od", [0.004, 0.012, -0.012]))
# la empuñadura está inclinada: el eje "arriba" de la mano sigue a -G_DIR
arriba = -G_DIR
delante = Vector((0, 1, 0)) - arriba * Vector((0, 1, 0)).dot(arriba)
M_d = marco(Vector((1, 0, 0)), arriba, -delante, P) @ Matrix.Translation(-o)
mano_d = md.fijar(M_d)
brazo_d, muneca_d = antebrazo("AntebrazoDer", md, Vector(arg("codod", [0.26, 0.1, -0.42])), 1.0)

# --- mano izquierda (de apoyo): palma en el lado izquierdo, dedos rodeando por delante
mi = Mano("izq", "ManoIzqApoyo")
b_ = arg("izq", [60, 75, 40])
for d in ("index-finger", "middle-finger", "ring-finger", "pinky-finger"):
    mi.dedo(d, *b_)
pti = arg("puli", [0.02, 0.07, -0.06])
mi.pulgar_hacia(Vector(pti), 0)
oi = Vector(arg("oi", [-0.008, -0.042, -0.03]))
inclin = math.radians(arg("inclin", [35])[0])
Yp = Vector((0, math.sin(inclin), math.cos(inclin)))  # el pulgar de la izquierda: hacia delante y arriba
Zp = Vector((1, 0, 0)).cross(Yp)
M_i = Matrix.Translation(P) @ marco(Vector((1, 0, 0)), Yp, Zp, Vector()) @ Matrix.Translation(oi)
mano_i = mi.fijar(M_i)
brazo_i, muneca_i = antebrazo("AntebrazoIzq", mi, Vector(arg("codoi", [-0.26, 0.12, -0.42])), -1.0)
boca = ancla("Ancla_Boca", P + Vector((0, 0.158, 0.024)))
colgar(pistola + mano_d + mano_i + [boca], "Pose_Pistola", P + Vector((0, -0.06, -0.08)))

# =============================================================== POSE 2: LINTERNA
L = Vector((-0.12, 0.34, -0.19))
EJE_L = Vector((0.1, 1, 0.08)).normalized()
q_l = Vector((0, 1, 0)).rotation_difference(EJE_L)
def LP(x, y, z): return L + q_l @ Vector((x, y, z))
lint = [cilindro("CuerpoLinterna", 0.0145, 0.13, LP(0, -0.005, 0), EJE_L, ALUMINIO, 18),
        cilindro("CabezaLinterna", 0.0165, 0.05, LP(0, 0.083, 0), EJE_L, ALUMINIO, 22, radio2=0.024),
        cilindro("CristalLinterna", 0.0205, 0.003, LP(0, 0.109, 0), EJE_L, CRISTAL, 22),
        cilindro("BotonLinterna", 0.007, 0.006, LP(0, -0.072, 0), EJE_L, NEGRO, 12)]
for k in range(5):
    lint.append(cilindro("Moleteado%d" % k, 0.0151, 0.004, LP(0, -0.04 + k * 0.012, 0), EJE_L, NEGRO, 18))
ml = Mano("izq", "ManoIzqLinterna")
c_ = arg("lin", [80, 90, 50])
for d in ("index-finger", "middle-finger", "ring-finger", "pinky-finger"):
    ml.dedo(d, *c_)
ml.pulgar_hacia(Vector(arg("pull", [0.01, 0.05, -0.06])), 20)
ol = Vector(arg("ol", [-0.003, -0.012, -0.045]))
# Puño de martillo: el pulgar (Y de la mano) hacia la luz; la muñeca (Z de la mano) hacia abajo a la izquierda
Yh = EJE_L
Zh = Vector(arg("zl", [-0.75, 0.0, -0.65]))
Zh = (Zh - Yh * Zh.dot(Yh)).normalized()
Xh = Yh.cross(Zh)
M_l = Matrix.Translation(L) @ marco(Xh, Yh, Zh, Vector()) @ Matrix.Translation(-ol)
mano_l = ml.fijar(M_l)
brazo_l, muneca_l = antebrazo("AntebrazoLin", ml, Vector((-0.26, 0.12, -0.42)), -1.0)
d_l = ml.muneca[2]
rel = [cilindro("CorreaReloj", ml.muneca[1] * 1.12, 0.018, muneca_l, d_l, CORREA, 20)]
foco = ancla("Ancla_Foco", LP(0, 0.112, 0), q_l)
colgar(lint + mano_l + rel + [foco], "Pose_Linterna", muneca_l)

# =============================================================== POSE 3: MÓVIL
M = Vector(arg("m", [-0.022, 0.165, -0.042]))
q_m = Quaternion((0, 0, 1), 0.2) @ Quaternion((1, 0, 0), 0.28)
def MP(x, y, z): return M + q_m @ Vector((x, y, z))
movil = [caja("CuerpoMovil", (0.05, 0.016, 0.106), MP(0, 0.008, 0), CARCASA, q_m, bisel=0.005)]
mm = Mano("izq", "ManoIzqMovil")
e_ = arg("mov", [20, 72, 50])
for d in ("index-finger", "middle-finger", "ring-finger", "pinky-finger"):
    mm.dedo(d, *e_)
om = Vector(arg("om", [-0.008, 0.0, -0.035]))
# Palma detrás del móvil; los dedos suben en diagonal y rodean el borde derecho y la espalda;
# el pulgar cruza por delante, abajo a la izquierda, sobre las teclas (sin tapar la pantalla)
Zm = -Vector((0.55, 0, 0.83)).normalized()      # hacia la muñeca: abajo a la izquierda (en el móvil)
Xm = Vector((0, -1, 0))                          # la palma mira al móvil (hacia la cámara)
Ym = Zm.cross(Xm)
M_m = Matrix.Translation(M) @ q_m.to_matrix().to_4x4() @ marco(Xm, Ym, Zm, Vector((0, 0.035, 0))) @ Matrix.Translation(-om)
# Punta del pulgar: delante de las teclas, abajo a la izquierda (coordenadas del móvil -> de la mano)
punta_pulgar = (mm.arm.matrix_world.inverted() @ M_m.inverted()) @ MP(*arg("pulg", [-0.01, -0.008, -0.03]))
mm.pulgar_hacia(punta_pulgar, arg("dpulg", [15])[0])
mano_m = mm.fijar(M_m)
brazo_m, muneca_m = antebrazo("AntebrazoMov", mm, Vector((-0.2, 0.08, -0.42)), -1.0)
d_m = mm.muneca[2]
rel_m = [cilindro("CorreaRelojM", mm.muneca[1] * 1.12, 0.018, muneca_m, d_m, CORREA, 20)]
pantalla = ancla("Ancla_Movil", MP(0, -0.0002, 0), q_m)
colgar(movil + mano_m + rel_m + [pantalla], "Pose_Movil", muneca_m)


# =============================================================== POSE 4: PALA
# La derecha la lleva abajo a la derecha, con la hoja hacia arriba y delante (lista para cavar);
# la izquierda agarra el palo más abajo (casi fuera de la pantalla).
R0 = Vector(arg("r0", [0.17, 0.35, -0.22]))
A = Vector(arg("eje", [-0.25, 0.35, 0.6])).normalized()      # del mango hacia la hoja
def PA(t): return R0 + A * t
INI = arg("ini", [-0.4])[0]   # dónde empieza el palo (el mango en T), contando desde la mano derecha
LARGO = 0.95
def PB(t): return PA(INI + t)   # a lo largo del palo, desde el mango
arr_p = Vector(arg("cara", [0, -1, 0])); arr_p = (arr_p - A * arr_p.dot(A)).normalized()   # hacia donde mira la cara de la hoja
lado_p = A.cross(arr_p).normalized()
q_p = marco(lado_p, A, arr_p, Vector()).to_quaternion()
pala = [cilindro("PaloPala", 0.0155, LARGO + 0.06, PB(LARGO / 2), A, MADERA, 18)]
# Mango en T al final
pala.append(cilindro("MangoT", 0.014, 0.11, PB(-0.075), lado_p, MADERA, 14))
pala.append(cilindro("CuelloT", 0.012, 0.05, PB(-0.05), A, MADERA, 12))
# Casquillo de metal y hoja de pala (con punta, un poco cóncava, el filo más claro y gastado)
pala.append(cilindro("Casquillo", 0.019, 0.1, PB(LARGO - 0.02), A, ACERO, 18, radio2=0.024))
def hoja(nombre, borde, mat, grosor, hundir):
    bm = bmesh.new()
    arriba_v = [bm.verts.new((x, y, 0.0)) for x, y in borde]
    cara = bm.faces.new(arriba_v)
    r = bmesh.ops.extrude_face_region(bm, geom=[cara])
    for v in [e for e in r["geom"] if isinstance(e, bmesh.types.BMVert)]:
        v.co.z -= grosor
    for v in bm.verts:
        v.co.z += hundir * (v.co.x / 0.1) ** 2   # cóncava: los lados suben un poco
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(nombre); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(nombre, me); escena.collection.objects.link(o)
    o.data.materials.append(mat)
    o.matrix_world = marco(lado_p, A, arr_p, PB(LARGO + 0.02))
    return o
silueta = [(-0.1, 0.0), (0.1, 0.0), (0.104, 0.17), (0.07, 0.235), (0.0, 0.27), (-0.07, 0.235), (-0.104, 0.17)]
pala.append(hoja("HojaPala", silueta, ACERO, 0.005, 0.02))
pala.append(hoja("FiloPala", [(-0.104, 0.17), (0.104, 0.17), (0.106, 0.172), (0.072, 0.242), (0.0, 0.279), (-0.072, 0.242), (-0.106, 0.172)], FILO, 0.0045, 0.02))
pala.append(caja("Pisador", (0.2, 0.025, 0.012), PB(LARGO + 0.02) + arr_p * 0.008, OXIDO, q_p, bisel=0.002))
punta = ancla("Ancla_Pala", PB(LARGO + 0.29), q_p)

# Mano derecha: puño alrededor del palo, cerca del mango
mr = Mano("der", "ManoDerPala")
g = arg("gripd", [80, 90, 50])
for d in ("index-finger", "middle-finger", "ring-finger", "pinky-finger"):
    mr.dedo(d, *g)
mr.pulgar_hacia(Vector(arg("pulpd", [-0.01, 0.05, -0.06])), 20)
Yr = A
Zr = Vector(arg("zd", [0.3, -0.4, -0.7]))
Zr = (Zr - Yr * Zr.dot(Yr)).normalized()
Xr = Yr.cross(Zr)
o_r = Vector(arg("opd", [0.003, -0.012, -0.045]))
M_r = Matrix.Translation(PA(arg("td", [0.0])[0])) @ marco(Xr, Yr, Zr, Vector()) @ Matrix.Translation(-o_r)
mano_pr = mr.fijar(M_r)
antebrazo("AntebrazoPalaD", mr, Vector(arg("codopd", [0.3, 0.05, -0.55])), 1.0)

# Mano izquierda: más adelante en el palo
ml2 = Mano("izq", "ManoIzqPala")
g2 = arg("gripi", [80, 90, 50])
for d in ("index-finger", "middle-finger", "ring-finger", "pinky-finger"):
    ml2.dedo(d, *g2)
ml2.pulgar_hacia(Vector(arg("pulpi", [0.01, 0.05, -0.06])), 20)
Yl = A
Zl = Vector(arg("zi", [-0.6, -0.2, -0.6]))
Zl = (Zl - Yl * Zl.dot(Yl)).normalized()
Xl = Yl.cross(Zl)
o_l = Vector(arg("opi", [-0.003, -0.012, -0.045]))
M_l2 = Matrix.Translation(PA(arg("ti", [-0.22])[0])) @ marco(Xl, Yl, Zl, Vector()) @ Matrix.Translation(-o_l)
mano_pl = ml2.fijar(M_l2)
antebrazo("AntebrazoPalaI", ml2, Vector(arg("codopi", [-0.15, 0.0, -0.6])), -1.0)
colgar(pala + mano_pr + mano_pl + [punta], "Pose_Pala", R0 + Vector((0, -0.05, -0.1)))

bpy.ops.export_scene.gltf(filepath=SALIDA, export_format='GLB', use_selection=False, export_yup=True,
                          export_apply=True, export_attributes=True)

if "--foto" in sys.argv:
    ruta = sys.argv[sys.argv.index("--foto") + 1]
    poses = sys.argv[sys.argv.index("--foto") + 2].split(",")
    for nombre in ["Pose_Pistola", "Pose_Linterna", "Pose_Movil", "Pose_Pala"]:
        e = bpy.data.objects[nombre]
        for o in [e] + list(e.children_recursive):
            o.hide_render = nombre not in poses
    cam = bpy.data.cameras.new("c"); cam.sensor_fit = 'VERTICAL'
    co = bpy.data.objects.new("c", cam); escena.collection.objects.link(co); escena.camera = co
    sol = bpy.data.lights.new("s", 'SUN'); sol.energy = 3.5
    so = bpy.data.objects.new("s", sol); escena.collection.objects.link(so)
    so.rotation_euler = Euler((math.radians(50), 0, math.radians(30)))
    w = bpy.data.worlds.new("w"); escena.world = w; w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.25, 0.27, 0.3, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.8
    escena.render.engine = 'BLENDER_EEVEE' if 'BLENDER_EEVEE' in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items] else 'BLENDER_EEVEE_NEXT'
    escena.render.resolution_x = 640; escena.render.resolution_y = 360
    vistas = sys.argv[sys.argv.index("--foto") + 3].split(";")
    for k, v in enumerate(vistas):
        if v == "ojo":
            co.location = (0, 0, 0); co.rotation_euler = (math.radians(90), 0, 0); cam.angle_y = math.radians(72)
        else:
            a_, b2 = v.split(":")
            co.location = Vector([float(x) for x in a_.split(",")])
            mira = Vector([float(x) for x in b2.split(",")])
            co.rotation_euler = (mira - co.location).to_track_quat('-Z', 'Y').to_euler()
            cam.angle_y = math.radians(30)
        escena.render.filepath = ruta + "_%d.png" % k
        bpy.ops.render.render(write_still=True)
print("hecho")
