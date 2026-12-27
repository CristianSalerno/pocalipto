"""Control final: abre el GLB YA EXPORTADO con sus texturas horneadas y le saca fotos de estudio (lo mismo que verá Godot).
Blender -b -t 2 --python ver_glb.py -- <glb> <juego de texturas> <carpeta> <prefijo> [vista,vista] [nodo:dx,dy,dz,gx,gy,gz | nodo:no ...]
Movimientos en mm y grados, en ejes de Godot (x derecha, y arriba, z hacia el tirador): los mismos números que datos/armas_animacion.gd."""
import bpy, math, sys, os
from mathutils import Vector, Matrix, Euler
A = sys.argv[sys.argv.index("--") + 1:]; glb, juego, carpeta, pref = A[:4]; sol = A[4].split(",") if len(A) > 4 and A[4] else []; poses = A[5:]
R = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../assets")) + "/"
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(R + "armas", glb + ".glb"))
m = bpy.data.materials.new("p"); m.use_nodes = True; n = m.node_tree; b = n.nodes["Principled BSDF"]
def t(f, c):
    x = n.nodes.new("ShaderNodeTexImage"); x.image = bpy.data.images.load(os.path.join(R + "texturas/armas", juego + "_" + f))
    if not c: x.image.colorspace_settings.name = "Non-Color"
    return x
n.links.new(t("color.jpg", 1).outputs[0], b.inputs["Base Color"])
s = n.nodes.new("ShaderNodeSeparateColor"); n.links.new(t("orm.jpg", 0).outputs[0], s.inputs[0])
n.links.new(s.outputs[1], b.inputs["Roughness"]); n.links.new(s.outputs[2], b.inputs["Metallic"])
nm = n.nodes.new("ShaderNodeNormalMap"); n.links.new(t("normal.png", 0).outputs[0], nm.inputs["Color"]); n.links.new(nm.outputs[0], b.inputs["Normal"])
G = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))       # Godot -> Blender
for q in poses:
    k, v = q.split(":"); o = bpy.data.objects[k]
    if v == "no":
        for h in [o] + list(o.children_recursive): h.hide_render = True
        continue
    v = [float(c) for c in v.split(",")]
    M = Matrix.Translation(Vector(v[:3]) / 1000) @ Euler([math.radians(c) for c in v[3:]] or (0, 0, 0), "YXZ").to_matrix().to_4x4()
    o.matrix_basis = o.matrix_basis @ (G @ M @ G.inverted())
bpy.context.view_layer.update(); ps = []; tri = 0
for o in bpy.data.objects:
    if o.type == "MESH":
        o.data.materials.clear(); o.data.materials.append(m); o.data.calc_loop_triangles(); tri += len(o.data.loop_triangles)
        if not o.hide_render: ps += [o.matrix_world @ Vector(c) for c in o.bound_box]
lo = Vector(map(min, *ps)); hi = Vector(map(max, *ps)); c = (lo + hi) / 2; L = (hi - lo).length; print("TAMANO mm", [round(v * 1000) for v in hi - lo], "TRI", tri)
P = lambda f, y, x: Vector((x, f, y)) / 1000                                # mm del taller: adelante, arriba, derecha
def luz(p, e, z):
    l = bpy.data.lights.new("l", "AREA"); l.energy = e; l.size = z; o = bpy.data.objects.new("l", l); bpy.context.collection.objects.link(o)
    o.location = c + Vector(p); o.rotation_euler = (-Vector(p)).to_track_quat("-Z", "Y").to_euler()
e = max(.6, L)
luz((.7 * e, .1, .7 * e), 11 * e * e, .5 * e); luz((-.6 * e, -.3 * e, .5 * e), 7 * e * e, .4 * e); luz((0, .6 * e, .25 * e), 7 * e * e, .3 * e); luz((.5 * e, -.4 * e, -.3 * e), 2 * e * e, .6 * e)
w = bpy.data.worlds.new("w"); w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.35, .38, .42, 1); w.node_tree.nodes["Background"].inputs[1].default_value = .22
sc = bpy.context.scene; sc.world = w; sc.render.engine = "CYCLES"; sc.cycles.samples = 48; sc.render.threads_mode = "FIXED"; sc.render.threads = 2; sc.cycles.use_denoising = True
sc.view_settings.view_transform = "AgX"; sc.view_settings.exposure = .5; sc.render.image_settings.file_format = "JPEG"; sc.render.image_settings.quality = 92
k = bpy.data.cameras.new("k"); k.clip_start = .001; K = bpy.data.objects.new("k", k); bpy.context.collection.objects.link(K); sc.camera = K
cf, cy = c.y * 1000, c.z * 1000; g = L * 1000
VISTAS = {"icono": ((cf, cy, 2.5 * g), (cf, cy, 0), 32, (1000, 1000)), "lado": ((cf, cy, 1.55 * g), (cf, cy, 0), 32, (1920, 760)), "izq": ((cf, cy, -1.55 * g), (cf, cy, 0), 32, (1920, 760)),
          "tres": ((cf + .62 * g, cy + .28 * g, .68 * g), (cf, cy - .02 * g, 0), 40, (1920, 1080)), "atras": ((cf - .75 * g, cy + .38 * g, -.42 * g), (cf + .05 * g, cy, 0), 40, (1920, 1080)),
          "cerca": ((-40, 230, 300), (110, 60, 0), 40, (1920, 1080)), "cercai": ((-40, 210, -300), (110, 60, 0), 40, (1920, 1080)),
          "fp": ((-230, 190, -110), (330, 50, 0), 50, (1920, 1080)), "culata": ((-420, 200, 330), (-120, 20, 0), 38, (1920, 1080)), "boca": ((cf + .5 * g + 170, 180, 230), (cf + .5 * g - 90, 70, 0), 36, (1920, 1080)),
          "mano": ((-150, 150, -90), (70, 25, 0), 50, (1920, 1080)), "chica": ((.3 * g, cy + .9 * g, 1.7 * g), (cf, cy, 0), 40, (1400, 900))}
for v in sol or ["lado", "tres"]:
    ojo, mira, fov, tam = VISTAS[v]; K.location = P(*ojo); K.rotation_euler = (P(*mira) - P(*ojo)).to_track_quat("-Z", "Y").to_euler(); k.angle = math.radians(fov)
    sc.render.resolution_x, sc.render.resolution_y = tam; sc.render.filepath = os.path.join(carpeta, pref + v + ".jpg")
    if v == "icono":        # fondo transparente y en diagonal; después pasa por ../armas/iconos_borde.py
        k.type = "ORTHO"; k.ortho_scale = 1.08 * L; K.rotation_euler = ((P(*mira) - P(*ojo)).to_track_quat("-Z", "Y") @ Euler((0, 0, math.radians(-40))).to_quaternion()).to_euler()
        sc.render.film_transparent = True; sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"; sc.view_settings.view_transform = "Standard"
        w.node_tree.nodes["Background"].inputs[1].default_value = .7; sc.render.filepath = os.path.join(carpeta, pref + ".png")
    bpy.ops.render.render(write_still=True)
