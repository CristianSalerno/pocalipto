"""Fotos de revisión SIN hornear (materiales simples). Uso:
Blender -b -t 4 --python ver_largas.py -- <doscanos|cerrojo> <carpeta> [vista,vista...] [nodo:df,dy,dx,giroX,giroF ...]"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import formas_largas as F
from formas_largas import *
import importlib
a = sys.argv[sys.argv.index("--") + 1:]
clave, carpeta = a[0], a[1]; vistas = a[2].split(",") if len(a) > 2 else ["lado"]
limpiar(); g = importlib.import_module("geo_" + clave); g.hacer(); ob = cerrar()
print("TRI", clave, triangulos(ob.values()), {k: triangulos([o]) for k, o in ob.items()})
import mathutils
COL = {"nogal": ((.13, .045, .016), .45, 0), "acero_pavonado": ((.05, .055, .065), .32, 1), "acero_gastado": ((.45, .44, .42), .3, 1), "acero_oscuro": ((.09, .09, .095), .4, 1),
       "laton_vaina": ((.75, .5, .18), .25, 1), "cobre": ((.7, .32, .17), .25, 1), "hueco": ((.004, .004, .004), 1, 0), "carton": ((.35, .03, .02), .6, 0), "laton": ((.75, .5, .18), .25, 1)}
for m in bpy.data.materials:
    c, r, me = COL.get(m.name, ((.8, 0, .8), .5, 0)); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*c, 1); b.inputs["Roughness"].default_value = r; b.inputs["Metallic"].default_value = me
    if a[-1] == "rev":
        g_ = m.node_tree.nodes.new("ShaderNodeNewGeometry"); mx = m.node_tree.nodes.new("ShaderNodeMixShader"); e = m.node_tree.nodes.new("ShaderNodeEmission"); e.inputs[0].default_value = (1, 0, 1, 1)
        L = m.node_tree.links; L.new(g_.outputs["Backfacing"], mx.inputs[0]); L.new(b.outputs[0], mx.inputs[1]); L.new(e.outputs[0], mx.inputs[2]); L.new(mx.outputs[0], m.node_tree.nodes["Material Output"].inputs[0])
# mover piezas: jerarquía con pivotes
def mover(nom, M):
    def baja(n):
        for v in ob[n].data.vertices if ob[n].type == "MESH" else []: v.co = M @ v.co
        for h, d in NODOS.items():
            if d["padre"] == n: baja(h)
    baja(nom)
for s in a[3:]:
    if ":" not in s: continue
    n, t = s.split(":")
    if t == "no":
        for h, d in list(NODOS.items()):
            if h == n or d["padre"] == n: ob[h].hide_render = True
        continue
    df, dy, dx, gx, gf = [float(q) for q in t.split(",")]; p = NODOS[n]["pivote"]
    mover(n, Matrix.Translation(V(df, dy, dx)) @ Matrix.Translation(p) @ Matrix.Rotation(math.radians(gx), 4, Vector((1, 0, 0))) @ Matrix.Rotation(math.radians(gf), 4, Vector((0, -1, 0))) @ Matrix.Translation(-p))
e = bpy.context.scene; e.render.engine = "CYCLES"; e.cycles.samples = 40; e.cycles.use_denoising = True; e.render.threads_mode = "FIXED"; e.render.threads = 4
w = bpy.data.worlds.new("w"); e.world = w; w.use_nodes = True; nt = w.node_tree
gr = nt.nodes.new("ShaderNodeTexGradient"); co = nt.nodes.new("ShaderNodeTexCoord"); mp = nt.nodes.new("ShaderNodeMapping"); mp.inputs["Rotation"].default_value = (0, math.radians(90), 0); mp.inputs["Location"].default_value = (.5, 0, 0)
ra = nt.nodes.new("ShaderNodeValToRGB"); ra.color_ramp.elements[0].color = (.06, .055, .05, 1); ra.color_ramp.elements[1].color = (.9, .95, 1, 1)
nt.links.new(co.outputs["Generated"], mp.inputs[0]); nt.links.new(mp.outputs[0], gr.inputs[0]); nt.links.new(gr.outputs[0], ra.inputs[0]); nt.links.new(ra.outputs[0], nt.nodes["Background"].inputs[0]); nt.nodes["Background"].inputs[1].default_value = .8
for d, en, t in (((.5, .3, -.8), 3.5, .1), ((-.8, .3, -.3), 1.6, .5)):
    s = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN")); s.data.energy = en; s.data.angle = t; s.rotation_euler = Vector(d).to_track_quat("-Z", "Y").to_euler(); e.collection.objects.link(s)
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); e.collection.objects.link(cam); e.camera = cam; cam.data.clip_start = .005
VIS = {"lado": ("o", (330, 0, 2000), (330, 0, 0), 1300, (1800, 420)), "izq": ("o", (330, 0, -2000), (330, 0, 0), 1300, (1800, 420)),
       "medio": ("o", (150, 20, 2000), (150, 20, 0), 420, (1500, 750)), "culata": ("o", (-120, -40, 2000), (-120, -40, 0), 420, (1500, 750)), "punta": ("o", (860, 20, 2000), (860, 20, 0), 300, (1500, 600)), "alza": ("o", (380, 40, 2000), (380, 40, 0), 330, (1500, 600)),
       "arriba": ("o", (150, 2000, 0), (150, 0, 0), 420, (1500, 500)), "tres": ("p", (-120, 330, 420), (190, 20, 0), 45, (1500, 900)), "tresi": ("p", (-80, 260, -380), (190, 20, 0), 45, (1500, 900)),
       "delante": ("p", (520, 200, 420), (190, 20, 0), 45, (1500, 900)), "accion": ("p", (20, 190, 130), (150, 45, 0), 50, (1500, 1000)), "abajo": ("p", (60, -260, 260), (130, 10, 0), 50, (1500, 900)),
       "fp": ("p", (-160, 190, -110), (420, 20, 10), 38, (1500, 900)), "mira": ("p", (-160, 72.2, 0), (918, 71.2, 0), 60, (1500, 900)), "recamara": ("p", (-120, 260, 60), (130, 40, 0), 42, (1500, 1000))}
for n in vistas:
    t, c, m, z, res = VIS[n]; C, M_ = V(*c), V(*m); cam.location = C
    cam.rotation_euler = (M_ - C).to_track_quat("-Z", "Y").to_euler() if n != "arriba" else (0, 0, math.radians(-90))
    if t == "o": cam.data.type = "ORTHO"; cam.data.ortho_scale = z * MM
    else: cam.data.type = "PERSP"; cam.data.lens = z
    e.render.resolution_x, e.render.resolution_y = res; e.render.filepath = os.path.join(carpeta, clave + "_" + n + ".png"); bpy.ops.render.render(write_still=True)
