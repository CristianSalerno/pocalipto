"""Hoja de fotos chica para revisar la forma (colores aproximados; el pelo de verdad lo pone el shader en Godot)."""
import bpy, math, os
import numpy as np
from mathutils import Vector

def materiales(dorso, base, claro):
    m = bpy.data.materials["pelo"]; m.use_nodes = True; nt = m.node_tree; b = nt.nodes["Principled BSDF"]; L = nt.links
    c = nt.nodes.new("ShaderNodeVertexColor"); c.layer_name = "Col"; s = nt.nodes.new("ShaderNodeSeparateColor"); L.new(c.outputs[0], s.inputs[0])
    uv = nt.nodes.new("ShaderNodeUVMap"); uv.uv_map = "reposo2"; sx = nt.nodes.new("ShaderNodeSeparateXYZ"); L.new(uv.outputs[0], sx.inputs[0])
    def mez(f, a, b_):
        n = nt.nodes.new("ShaderNodeMix"); n.data_type = "RGBA"
        L.new(f, n.inputs[0])
        for i, v in ((6, a), (7, b_)):
            if isinstance(v, tuple): n.inputs[i].default_value = (*v, 1)
            else: L.new(v, n.inputs[i])
        return n.outputs[2]
    x = mez(s.outputs[0], base, dorso); x = mez(s.outputs[1], x, claro)
    inv = nt.nodes.new("ShaderNodeMath"); inv.operation = "SUBTRACT"; inv.inputs[0].default_value = 1; L.new(sx.outputs[1], inv.inputs[1])
    x = mez(inv.outputs[0], x, (.35, .07, .06))
    x = mez(s.outputs[2], (.02, .012, .01), x)
    L.new(x, b.inputs["Base Color"]); b.inputs["Roughness"].default_value = .85
    m = bpy.data.materials["duro"]; m.use_nodes = True; nt = m.node_tree; b = nt.nodes["Principled BSDF"]; c = nt.nodes.new("ShaderNodeVertexColor"); c.layer_name = "Col"
    nt.links.new(c.outputs[0], b.inputs["Base Color"]); b.inputs["Roughness"].default_value = .15

def escena():
    sc = bpy.context.scene; sc.render.engine = "BLENDER_EEVEE"; sc.eevee.taa_render_samples = 12
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.5, .55, .62, 1); w.node_tree.nodes["Background"].inputs[1].default_value = .6
    so = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "SUN")); so.data.energy = 3.5; so.rotation_euler = (.75, .0, 2.4); sc.collection.objects.link(so)
    me = bpy.data.meshes.new("su"); me.from_pydata([(-30, -30, 0), (30, -30, 0), (30, 30, 0), (-30, 30, 0)], [], [(0, 1, 2, 3)]); su = bpy.data.objects.new("su", me); sc.collection.objects.link(su)
    m = bpy.data.materials.new("su"); m.use_nodes = True; m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (.2, .2, .18, 1); me.materials.append(m)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.clip_start = .01
    return sc, cam

def tomar(sc, cam, vistas, salida, tam=(560, 420), col=3):
    sc.render.resolution_x, sc.render.resolution_y = tam; sc.view_settings.view_transform = "AgX"; tmp = os.path.join(bpy.app.tempdir, "v.png"); sc.render.filepath = tmp; ims = []
    for o, h, l in vistas:
        if callable(l): l(); l = 50
        o, h = Vector(o), Vector(h); cam.location = o; cam.rotation_euler = (h - o).to_track_quat("-Z", "Y").to_euler(); cam.data.lens = l
        bpy.ops.render.render(write_still=True); i = bpy.data.images.load(tmp, check_existing=False); a = np.empty(tam[0] * tam[1] * 4, np.float32); i.pixels.foreach_get(a); ims.append(a.reshape(tam[1], tam[0], 4)); bpy.data.images.remove(i)
    while len(ims) % col: ims.append(np.zeros_like(ims[0]))
    f = [np.concatenate(ims[i:i + col], 1) for i in range(0, len(ims), col)]; t = np.concatenate(f[::-1], 0)
    im = bpy.data.images.new("t", t.shape[1], t.shape[0]); im.pixels.foreach_set(t.ravel()); im.filepath_raw = salida; im.file_format = "JPEG"; im.save()
