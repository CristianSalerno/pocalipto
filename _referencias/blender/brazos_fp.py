# Antebrazo y manos para la primera persona de Pocalipto (Blender como módulo de Python → .glb)
# El brazo va a lo largo de +X (codo en el origen, muñeca en x=0.26). Z arriba. Palma hacia -Z.
# Hay dos manos: "agarre" (para la pistola y el volante) y "puno" (cerrada, para golpear).
import bpy, bmesh, math, sys
from mathutils import Vector, Matrix
SALIDA = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "/home/claude/blender/brazos_fp.glb"
bpy.ops.wm.read_factory_settings(use_empty=True)
escena = bpy.context.scene

def srgb(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)

def material(nombre, color, rug=0.8, vc=False):
    m = bpy.data.materials.new(nombre); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1); b.inputs["Roughness"].default_value = rug
    if vc:
        a = m.node_tree.nodes.new("ShaderNodeVertexColor"); a.layer_name = "Color"
        m.node_tree.links.new(a.outputs["Color"], b.inputs["Base Color"])
    return m

PIEL = material("Piel", srgb("#d6a184"), 0.55, True)
MANGA = material("Camiseta", srgb("#e3ded2"), 0.95)

def activar(o):
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
    bpy.context.view_layer.objects.active = o

def metaball(nombre, elementos, res):
    mb = bpy.data.metaballs.new(nombre); mb.resolution = res; mb.render_resolution = res; mb.threshold = 0.6
    o = bpy.data.objects.new(nombre, mb); escena.collection.objects.link(o)
    for e in elementos:
        tipo, pos, radio = e[0], e[1], e[2]
        el = mb.elements.new(type=tipo); el.co = pos; el.radius = radio
        el.stiffness = e[4] if len(e) > 4 else 2.0
        if tipo == 'ELLIPSOID':
            el.size_x, el.size_y, el.size_z = e[3]
        elif tipo == 'CAPSULE':
            a, b = Vector(e[3][0]), Vector(e[3][1])
            el.co = (a + b) / 2; el.size_x = (b - a).length / 2
            el.rotation = (b - a).normalized().to_track_quat('X', 'Z')
    activar(o); bpy.ops.object.convert(target='MESH')
    m = bpy.context.view_layer.objects.active; m.name = nombre
    return m

def cap(a, b, r, rig=2.0):
    return ('CAPSULE', (0, 0, 0), r, (tuple(a), tuple(b)), rig)

MUNECA = Vector((0.26, 0, 0))

def rot_y(v, grados):  # gira en el plano XZ: de +X hacia -Z
    a = math.radians(grados)
    return Vector((v.x * math.cos(a) + v.z * math.sin(a), v.y, -v.x * math.sin(a) + v.z * math.cos(a)))

def mano(nombre, curva):
    el = []
    # Antebrazo: más ancho cerca del codo, se estrecha en la muñeca
    el.append(cap((-0.02, 0, 0.004), (0.2, 0, 0), 0.052, 2.2))
    el.append(('ELLIPSOID', (0.05, 0.0, 0.01), 0.068, (1.7, 0.85, 0.72)))  # músculo del antebrazo
    el.append(('ELLIPSOID', (0.235, 0, 0), 0.05, (0.9, 1.2, 0.62)))  # muñeca (plana)
    # Palma (dorso un poco abombado)
    el.append(('ELLIPSOID', tuple(MUNECA + Vector((0.055, 0.0, -0.004))), 0.098, (0.92, 1.0, 0.42), 2.2))
    el.append(('ELLIPSOID', tuple(MUNECA + Vector((0.035, 0.026, -0.02))), 0.055, (1.0, 0.8, 0.7)))  # base del pulgar
    # Cuatro dedos: nudillos en fila, de índice (lado +Y) a meñique
    for i, (dy, largo, grosor) in enumerate([(0.03, 1.0, 0.0145), (0.01, 1.08, 0.015), (-0.011, 1.02, 0.0145), (-0.031, 0.84, 0.013)]):
        p = MUNECA + Vector((0.1 - abs(i - 1.3) * 0.006, dy, -0.004))
        largos = [0.046, 0.03, 0.025]
        for k in range(3):
            d = rot_y(Vector((1, 0, 0)), curva[k])
            q = p + d * largos[k] * largo
            el.append(cap(p, q, grosor - k * 0.001, 2.6))
            p = q
    # Pulgar: sale del lado del índice y cruza por delante de los dedos
    p = MUNECA + Vector((0.03, 0.04, -0.022))
    for k, (d, L) in enumerate([(Vector((0.7, 0.25, -0.65)), 0.04), (Vector((0.55, -0.35, -0.75)) if curva[0] > 70 else Vector((0.85, -0.1, -0.5)), 0.032)]):
        q = p + d.normalized() * L
        el.append(cap(p, q, 0.017 - k * 0.0015, 2.6)); p = q
    o = metaball(nombre, el, 0.004)
    o.data.materials.append(PIEL)
    # Color: algo más rojo en nudillos, yemas y muñeca interior; más claro por la palma
    attr = o.data.color_attributes.new("Color", 'FLOAT_COLOR', 'POINT')
    base = Vector(srgb("#d6a184"))
    for v in o.data.vertices:
        c = base.copy()
        x = v.co.x - MUNECA.x
        if x > 0.07 and v.co.z > -0.01:
            c = c.lerp(Vector(srgb("#c27a66")), 0.35)  # nudillos y dedos
        if v.co.z < -0.02 and x > 0:
            c = c.lerp(Vector(srgb("#e3b49c")), 0.3)  # palma más clara
        if v.co.x < 0.2 and v.co.z > 0.03:
            c = c.lerp(Vector(srgb("#b98468")), 0.25)  # antebrazo por arriba, algo moreno
        attr.data[v.index].color = (*c, 1)
    for f in o.data.polygons:
        f.use_smooth = True
    activar(o)
    mod = o.modifiers.new("Dec", 'DECIMATE'); mod.ratio = 0.5
    bpy.ops.object.modifier_apply(modifier="Dec")
    return o

agarre = mano("ManoAgarre", (62, 140, 205))
puno = mano("ManoPuno", (88, 178, 245))

# Mano izquierda: espejo de la derecha (hecho aquí para que la luz le dé bien)
for o in (agarre, puno):
    activar(o)
    bpy.ops.object.duplicate()
    izq = bpy.context.view_layer.objects.active
    izq.name = o.name + "Izq"
    izq.scale = (1, -1, 1)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.mesh.flip_normals()
    bpy.ops.object.mode_set(mode='OBJECT')

# Manga corta de la camiseta (tapa el codo y el brazo de detrás)
bm = bmesh.new()
bmesh.ops.create_cone(bm, cap_ends=False, segments=20, radius1=0.085, radius2=0.075, depth=0.16)
me = bpy.data.meshes.new("Manga"); bm.to_mesh(me); bm.free()
manga = bpy.data.objects.new("Manga", me); escena.collection.objects.link(manga)
manga.data.materials.append(MANGA)
for p in manga.data.polygons: p.use_smooth = True
activar(manga)
manga.rotation_euler = (0, math.radians(90), 0); manga.location = (-0.1, 0, 0.005)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
sol = manga.modifiers.new("Grosor", 'SOLIDIFY'); sol.thickness = 0.006
bpy.ops.object.modifier_apply(modifier="Grosor")

bpy.ops.export_scene.gltf(filepath=SALIDA, export_format='GLB', use_selection=False, export_yup=True,
                          export_apply=True, export_attributes=True)
print("hecho", SALIDA, [len(o.data.vertices) for o in (agarre, puno, manga)])
