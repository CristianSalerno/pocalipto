"""Fotos rápidas de una o varias mallas .npz (v, q, col opcional). Blender en segundo plano.
blender -b -P ver.py -- salida.png cuerpo|cara|todo malla1.npz [malla2.npz ...] [--lisa] [--res 900]"""
import bpy, sys, math, os
import numpy as np
from mathutils import Vector
a = sys.argv[sys.argv.index("--") + 1:]
res = 900
if "--res" in a:
    i = a.index("--res"); res = int(a[i + 1]); del a[i:i + 2]
subdiv = "--lisa" not in a
a = [x for x in a if x != "--lisa"]
salida, modo, mallas = a[0], a[1], a[2:]
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
motores = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
sc.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in motores or True else "CYCLES"
ev = sc.eevee; ev.taa_render_samples = 24
for k, x in (("use_shadows", True), ("use_raytracing", True), ("use_fast_gi", True)):
    if hasattr(ev, k): setattr(ev, k, x)
sc.view_settings.view_transform = "AgX"; sc.view_settings.look = "AgX - Medium High Contrast"
w = bpy.data.worlds.new("m"); sc.world = w; w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (.55, .6, .68, 1)
w.node_tree.nodes["Background"].inputs[1].default_value = .45


def luz(rotz, inc, e, tam=.15, c=(1, 1, 1)):
    l = bpy.data.lights.new("s", "SUN"); l.energy = e; l.angle = tam; l.color = c
    o = bpy.data.objects.new("s", l); o.rotation_euler = (math.radians(inc), 0, math.radians(rotz)); sc.collection.objects.link(o)


# el frente en Blender es +Y; la luz principal viene de adelante, arriba y un lado
luz(180 - 45, 50, 3.2, .1, (1, .95, .87)); luz(180 + 70, 65, .7, .5, (.8, .88, 1)); luz(20, 60, 1.6, .2)


def mat(nombre, col, rug=.55, sss=.0, attr=False):
    m = bpy.data.materials.new(nombre); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*col, 1); b.inputs["Roughness"].default_value = rug
    if sss:
        b.inputs["Subsurface Weight"].default_value = sss; b.inputs["Subsurface Scale"].default_value = .02
        b.inputs["Subsurface Radius"].default_value = (1, .35, .2)
    if attr:
        n = m.node_tree.nodes.new("ShaderNodeVertexColor"); n.layer_name = "Col"
        m.node_tree.links.new(n.outputs[0], b.inputs["Base Color"])
    return m


piel = mat("piel", (.62, .37, .24), .5, .25)
objs = []
sep = 1.15 if modo != "cara" else .62
for k, f in enumerate(mallas):
    d = np.load(f, allow_pickle=True)
    ps = [("", piel)]
    partes = d["partes"] if "partes" in d.files else [""]
    if f.endswith("_piel.npz"):      # malla liviana con texturas, como en el juego
        base = os.path.join(os.path.dirname(f), "texturas", os.path.basename(f)[:-9])
        for h in ("cuerpo", "cabeza"):
            me = bpy.data.meshes.new(f + h); v = d[h + "_v"]; t = d[h + "_tri"]
            me.from_pydata([(x, -z, y) for x, y, z in v], [], t.tolist()); me.polygons.foreach_set("use_smooth", [True] * len(t))
            uv = d[h + "_uv"][t.ravel()]; u = me.uv_layers.new(name="UV"); u.data.foreach_set("uv", np.c_[uv[:, 0], 1 - uv[:, 1]].ravel())
            me.normals_split_custom_set_from_vertices([(x, -z, y) for x, y, z in d[h + "_n"]])
            m = mat("t" + h, (1, 1, 1), .5, .12); nt = m.node_tree; b = nt.nodes["Principled BSDF"]
            def im(s, nc):
                n = nt.nodes.new("ShaderNodeTexImage"); n.image = bpy.data.images.load(f"{base}_{h}_{s}.png"); n.image.colorspace_settings.name = "Non-Color" if nc else "sRGB"; return n
            nt.links.new(im("color", False).outputs[0], b.inputs["Base Color"])
            nm = nt.nodes.new("ShaderNodeNormalMap"); nt.links.new(im("normal", True).outputs[0], nm.inputs["Color"]); nt.links.new(nm.outputs[0], b.inputs["Normal"])
            sp = nt.nodes.new("ShaderNodeSeparateColor"); nt.links.new(im("orm", True).outputs[0], sp.inputs[0]); nt.links.new(sp.outputs[1], b.inputs["Roughness"])
            o = bpy.data.objects.new(h, me); me.materials.append(m); o["n"] = k; sc.collection.objects.link(o); objs.append(o)
        d = np.load(f.replace("_piel.npz", ".npz"), allow_pickle=True); partes = ["ojo"]
    for p in partes:
        v = d[p + "v"]; q = d[p + "q"]
        me = bpy.data.meshes.new(f + p)
        me.from_pydata([(x, -z, y) for x, y, z in v], [], [list(dict.fromkeys(c)) for c in q.tolist()])
        me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
        o = bpy.data.objects.new(p or "piel", me)
        if p + "col" in d.files:
            ca = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
            c = d[p + "col"]; ca.data.foreach_set("color", np.c_[c, np.ones(len(c))].ravel())
            me.materials.append(mat("c" + p, (1, 1, 1), .1 if p == "ojo" else .52, .15 if p in ("", "piel") else 0, True))
        else:
            me.materials.append(piel)
        if subdiv and len(v) < 60000:
            s = o.modifiers.new("s", "SUBSURF"); s.levels = 0; s.render_levels = 1
        o["n"] = k
        sc.collection.objects.link(o); objs.append(o)
# piso
me = bpy.data.meshes.new("p"); me.from_pydata([(-50, -50, 0), (50, -50, 0), (50, 50, 0), (-50, 50, 0)], [], [(0, 1, 2, 3)])
o = bpy.data.objects.new("p", me); me.materials.append(mat("p", (.33, .34, .36), .9)); sc.collection.objects.link(o)
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam
fotos = []
if modo == "cara":
    vistas = [(0, 0), (35, 0), (90, 0)]
else:
    vistas = [(0, 0), (35, 0), (90, 0), (180, 0)] if modo == "cuerpo" else [(20, 0)]
for k in range(len(mallas)):
    los = [o for o in objs if o["n"] == k]
    for o in objs: o.hide_render = o["n"] != k
    top = max(max(vv.co.z for vv in o.data.vertices) for o in los)
    for ang, _ in vistas:
        r = math.radians(ang)
        if modo == "cara":
            c = Vector((0, .03, top - .15)); dist, fov, alt = 1.35, 20, .02
            sc.render.resolution_x = int(res * .85)
        else:
            c = Vector((0, 0, top * .5)); dist, fov, alt = 6.2, 18.5 * top / 1.8, .25
            sc.render.resolution_x = int(res * .62)
        sc.render.resolution_y = res
        cam.data.sensor_fit = "VERTICAL"; cam.data.angle = math.radians(fov)
        cam.data.sensor_fit = "VERTICAL"
        cam.location = c + Vector((math.sin(r) * dist, math.cos(r) * dist, alt))
        cam.rotation_euler = (c - cam.location).to_track_quat("-Z", "Y").to_euler()
        f = f"{salida}.{k}.{ang}.png"; sc.render.filepath = f
        bpy.ops.render.render(write_still=True); fotos.append(f)
print("FOTOS", len(fotos), len(vistas))
