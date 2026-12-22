"""Hoja de fotos de lo que está en la escena de Blender: 3/4 de frente, 3/4 de atrás, costado y vista del conductor.
Queda en fotos/<clave>.png (gitignorada no: son chicas)."""
import bpy, math, os
import numpy as np
from mathutils import Vector
import nucleo as N

TAM = (900, 600)


def _mira(cam, desde, hacia, lente):
    cam.location = N.B(desde); d = N.B(hacia) - N.B(desde)
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler(); cam.data.lens = lente


def hoja(clave, oxido=.35, camara_dentro=None, vistas=None):
    """camara_dentro=(ojo, punto que mira); si no, sale de asiento_1. vistas: [(ojo, hacia, lente)] para cambiar las cuatro."""
    sc = bpy.context.scene
    n = bpy.data.materials["vehiculo"].node_tree.nodes.get("oxido")
    if n: n.outputs[0].default_value = oxido
    for e in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
        try: sc.render.engine = e; break
        except TypeError: pass
    sc.eevee.taa_render_samples = 24
    for a, v in (("use_raytracing", True), ("use_shadows", True)):
        if hasattr(sc.eevee, a): setattr(sc.eevee, a, v)
    sc.render.resolution_x, sc.render.resolution_y = TAM
    sc.view_settings.view_transform = "AgX"
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
    nt = w.node_tree; bg = nt.nodes["Background"]
    tc = nt.nodes.new("ShaderNodeTexCoord"); sp = nt.nodes.new("ShaderNodeSeparateXYZ"); cr = nt.nodes.new("ShaderNodeValToRGB")
    nt.links.new(tc.outputs["Generated"], sp.inputs[0]); nt.links.new(sp.outputs[2], cr.inputs[0]); nt.links.new(cr.outputs[0], bg.inputs[0])
    cr.color_ramp.elements[0].color = (.16, .15, .13, 1); cr.color_ramp.elements[0].position = .48
    cr.color_ramp.elements[1].color = (.75, .85, 1, 1); cr.color_ramp.elements[1].position = .56
    e = cr.color_ramp.elements.new(1); e.color = (.25, .4, .7, 1); bg.inputs[1].default_value = .9
    sol = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "SUN")); sol.data.energy = 3.2; sol.data.angle = .04
    sol.rotation_euler = (math.radians(48), 0, math.radians(35)); sc.collection.objects.link(sol)
    me = bpy.data.meshes.new("suelo"); me.from_pydata([(-30, -30, 0), (30, -30, 0), (30, 30, 0), (-30, 30, 0)], [], [(0, 1, 2, 3)])
    su = bpy.data.objects.new("suelo", me); sc.collection.objects.link(su)
    m = bpy.data.materials.new("suelo"); m.use_nodes = True; m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (.17, .165, .155, 1); m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = .9
    me.materials.append(m)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.clip_start = .02
    pts = [p for q in N.PIEZAS.values() for p in q.v]
    mn = Vector([min(p[i] for p in pts) for i in range(3)]); mx = Vector([max(p[i] for p in pts) for i in range(3)])
    c = (mn + mx) / 2; c.y = mn.y + (mx.y - mn.y) * .45
    R = (mx - mn).length
    if not vistas:
        vistas = [(c + Vector((-.62, .30, -.88)) * R * 1.12, c, 36), (c + Vector((.66, .42, .85)) * R * 1.12, c, 36),
                  (c + Vector((-2.2, .08, 0)) * R, c, 82)]
        if camara_dentro is None:
            a = next((p for n_, p, _, _ in N.MARCAS if n_ == "asiento_1"), None)
            camara_dentro = (a + Vector((0, .62, -.16)), a + Vector((.10, .44, -1.2))) if a else (c + Vector((0, 1.6, .02)) * R, c)
        vistas.append((Vector(camara_dentro[0]), Vector(camara_dentro[1]), 21))
    ims = []
    if os.environ.get('VISTA'):  # VISTA='ojo_x,y,z hacia_x,y,z lente' ./haz.sh clave → una sola foto cerca
        o, h, l = os.environ['VISTA'].split(); g = lambda t: Vector([float(q) for q in t.split(',')]); vistas = [(g(o), g(h), float(l))] * 2
    tmp = os.path.join(bpy.app.tempdir, "v.png"); sc.render.filepath = tmp; sc.render.image_settings.file_format = "PNG"
    for o, h, l in vistas:
        _mira(cam, o, h, l); bpy.ops.render.render(write_still=True)
        im = bpy.data.images.load(tmp); a = np.empty(TAM[0] * TAM[1] * 4, np.float32); im.pixels.foreach_get(a)
        ims.append(a.reshape(TAM[1], TAM[0], 4)); bpy.data.images.remove(im)
    while len(ims) % 2: ims.append(np.zeros_like(ims[0]))
    filas = [np.hstack(ims[i:i + 2]) for i in range(0, len(ims), 2)]
    t = np.vstack(list(reversed(filas)))
    out = bpy.data.images.new("hoja", t.shape[1], t.shape[0]); out.pixels.foreach_set(t.astype(np.float32).ravel())
    ruta = os.path.join(N.AQUI, "fotos", clave + ".jpg"); out.filepath_raw = ruta; out.file_format = "JPEG"
    sc.render.image_settings.quality = 88
    out.save(); print("== foto", ruta)
