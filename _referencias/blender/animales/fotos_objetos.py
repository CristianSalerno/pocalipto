# FOTOS: importa los .glb ya exportados (lo mismo que verá Godot) y saca vistas con Cycles.
#   Blender -b --python _referencias/blender/energia/fotos.py -- <repo> <carpeta de salida> <clave[:vista,vista]> ...
# Con "icono:<clave>:<archivo>:<giro>:<alto>" saca un icono transparente de 256.
import math
import os
import sys

import bpy
from mathutils import Vector

arg = sys.argv[sys.argv.index("--") + 1:]
REPO, FUERA, PED = arg[0], arg[1], arg[2:]


def B(v):
    return Vector((v[0], -v[2], v[1]))


def cargar(clave, sin=()):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(REPO, "assets", "animales", "objetos", clave + ".glb"))
    lo, hi = Vector((1e9,) * 3), Vector((-1e9,) * 3)
    for ob in list(bpy.context.scene.objects):
        if ob.type != "MESH":
            continue
        if "colonly" in ob.name or ob.name in sin:
            ob.hide_render = True
            continue
        for v in ob.data.vertices:
            p = ob.matrix_world @ v.co
            q = Vector((p.x, p.z, -p.y))
            lo, hi = Vector(map(min, lo, q)), Vector(map(max, hi, q))
        col = ob.data.color_attributes[0].name if ob.data.color_attributes else None
        for m in ob.data.materials:
            if not m or m.get("listo"):
                continue
            m["listo"] = 1
            nt = m.node_tree
            bs = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
            ent = bs.inputs["Base Color"]
            mx = nt.nodes.new("ShaderNodeMix")
            mx.data_type, mx.blend_type = "RGBA", "MULTIPLY"
            mx.inputs[0].default_value = 1.0
            if ent.links:
                nt.links.new(ent.links[0].from_socket, mx.inputs[6])
            else:
                mx.inputs[6].default_value = ent.default_value
            at = nt.nodes.new("ShaderNodeVertexColor")
            at.layer_name = col or ""
            nt.links.new(at.outputs[0], mx.inputs[7])
            nt.links.new(mx.outputs[2], ent)
    return lo, hi


def escena(noche=False, icono=False, muestras=16):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    try:
        pr = bpy.context.preferences.addons["cycles"].preferences
        pr.compute_device_type = "METAL"
        pr.get_devices()
        for d in pr.devices:
            d.use = True
        sc.cycles.device = "GPU"
    except Exception as e:
        print("sin GPU", e)
    sc.cycles.samples = muestras
    sc.cycles.use_denoising = True
    sc.view_settings.view_transform = "Standard" if icono else "AgX"
    if not icono:
        try:
            sc.view_settings.look = "AgX - Medium High Contrast"
        except Exception:
            pass
    w = bpy.data.worlds.new("cielo")
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.66, 0.80, 1) if not icono else (0.9, 0.9, 0.95, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.75 if not icono else 0.9
    s = bpy.data.lights.new("sol", "SUN")
    s.energy, s.angle, s.color = 4.2, 0.03, (1, 0.90, 0.76)
    so = bpy.data.objects.new("sol", s)
    so.rotation_euler = (math.radians(48), 0, math.radians(32))
    sc.collection.objects.link(so)


def lamparas():
    """Enciende los marcadores luz_N, para ver los interiores a la altura de los ojos."""
    for ob in list(bpy.context.scene.objects):
        if ob.name.startswith("luz_"):
            l = bpy.data.lights.new("lampara", "POINT")
            l.energy, l.color, l.shadow_soft_size = 60, (1, 0.93, 0.80), 0.25
            o = bpy.data.objects.new("lampara", l)
            o.location = ob.matrix_world.translation - Vector((0, 0, 0.25))
            bpy.context.scene.collection.objects.link(o)


def piso(alto, pared):
    me = bpy.data.meshes.new("piso")
    L = 60
    if pared:
        me.from_pydata([B(p) for p in ((-L, -L, -0.001), (L, -L, -0.001), (L, L, -0.001), (-L, L, -0.001))], [], [(0, 1, 2, 3)])
    else:
        me.from_pydata([B(p) for p in ((-L, alto, -L), (-L, alto, L), (L, alto, L), (L, alto, -L))], [], [(0, 1, 2, 3)])
    ob = bpy.data.objects.new("piso", me)
    m = bpy.data.materials.new("piso")
    m.use_nodes = True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.20, 0.17, 0.12, 1) if not pared else (0.42, 0.38, 0.32, 1)
    m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1
    me.materials.append(m)
    bpy.context.scene.collection.objects.link(ob)


def foto(ruta, ojo, mira, lente=45, tam=(800, 600)):
    sc = bpy.context.scene
    cam = bpy.data.cameras.new("c")
    cam.lens = lente
    cam.clip_start = 0.01
    ob = bpy.data.objects.new("c", cam)
    ob.location = B(ojo)
    ob.rotation_euler = (B(mira) - B(ojo)).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(ob)
    sc.camera = ob
    sc.render.resolution_x, sc.render.resolution_y = tam
    sc.render.filepath = ruta
    sc.render.image_settings.file_format = "PNG" if ruta.endswith("png") else "JPEG"
    bpy.ops.render.render(write_still=True)


# vistas de las gasolineras: (ojo, mira, lente, piezas escondidas)
VISTAS = {
    "gasolinera_grande": {
        "a": ((19, 9, 23), (0, 1.6, 0), 34, ()), "b": ((-20, 6, -19), (0, 2.0, 0), 36, ()), "c": ((0.1, 25, 16), (0, 0, 0.5), 32, ()),
        "d": ((-10.5, 1.7, 13.5), (0, 2.0, 0), 26, ()), "e": ((-1, 10.5, 1.0), (-0.8, 0.5, -7.6), 32, ("techo_tienda", "marquesina")),
        "f": ((2.4, 1.7, -5.2), (-4.5, 1.1, -10.5), 20, ()), "j": ((-1.6, 1.7, -7.6), (4.5, 1.0, -8.2), 20, ()), "g": ((-1.8, 1.8, 5.6), (-5.6, 1.1, 2.2), 32, ()), "h": ((2, 1.7, 0.6), (0.2, 1.8, -6), 24, ()),
        "i": ((13.5, 2.2, -1.0), (8.0, 1.5, -6.5), 30, ())},
    "gasolinera_media": {
        "a": ((14, 6.5, 17), (0, 1.8, 0), 34, ()), "b": ((-14, 5, -14), (0, 2.0, 0), 34, ()), "c": ((0.1, 18, 12), (0, 0, 0), 32, ()),
        "d": ((-8, 1.7, 11), (0, 2.0, 0), 27, ()), "e": ((-0.6, 8.6, 1.2), (-0.6, 0.6, -5.2), 32, ("techo_tienda", "marquesina")),
        "f": ((2.4, 1.7, -3.6), (-2.6, 1.1, -6.2), 20, ()), "g": ((0.0, 1.8, 6.6), (-3.2, 1.2, 2.6), 32, ()), "h": ((1.6, 1.7, 1.0), (0.0, 1.7, -4), 24, ())},
    "gasolinera_chica": {
        "a": ((9.5, 4.5, 11.5), (0, 1.7, 0), 36, ()), "b": ((-10, 4.2, -9.5), (0, 1.7, 0), 36, ()), "c": ((0.1, 14, 9), (0, 0, 0), 32, ()),
        "d": ((-4.5, 1.7, 8.0), (0.2, 1.7, 0), 28, ()), "e": ((-0.8, 7.2, 1.2), (-0.8, 0.5, -2.6), 32, ("techo_tienda",)),
        "f": ((0.9, 1.65, -1.5), (-2.4, 1.0, -3.6), 20, ()), "g": ((3.6, 1.7, 5.2), (1.4, 1.1, 2.0), 34, ()), "h": ((-3.8, 1.5, 3.2), (-1.4, 1.1, -0.4), 30, ())},
}

for p in PED:
    if p.startswith("icono:"):
        _, clave, archivo, giro, alto = p.split(":")
        lo, hi = cargar(clave)
        escena(icono=True, muestras=24)
        sc = bpy.context.scene
        sc.render.film_transparent = True
        c, r = (lo + hi) / 2, (hi - lo).length / 2
        a, e = math.radians(float(giro)), math.radians(float(alto))
        d = Vector((math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e)))
        foto(os.path.join(FUERA, archivo + ".png"), c + d * r * 5.2, c, 82, (512, 512))
        print("FOTO", archivo)
        continue
    clave, _, vis = p.partition(":")
    if clave in VISTAS:
        antes = None
        for v in (vis.split(",") if vis else VISTAS[clave]):
            ojo, mira, lente, sin = VISTAS[clave][v]
            dentro = v in "fj"
            if antes != (sin, dentro):
                lo, hi = cargar(clave, sin)
                escena()
                piso(-0.004, False)
                if dentro:
                    lamparas()
                antes = (sin, dentro)
            foto(os.path.join(FUERA, "%s_%s.jpg" % (clave, v)), ojo, mira, lente, (1000, 700))
    else:
        lo, hi = cargar(clave)
        escena()
        pared = clave in ("enchufe_pared", "enchufe_interior", "cargador_pared")
        piso(lo.y, pared)
        c, r = (lo + hi) / 2, (hi - lo).length / 2
        for v, (g, e, k, dy) in {"a": (32, 18, 3.0, 0), "b": (-38 if pared else 212, 20, 3.0, 0), "c": (-12, 8, 1.75, 0.15)}.items():
            if vis and v not in vis.split(","):
                continue
            a, q = math.radians(g), math.radians(e)
            d = Vector((math.sin(a) * math.cos(q), math.sin(q), math.cos(a) * math.cos(q)))
            foto(os.path.join(FUERA, "%s_%s.jpg" % (clave, v)), c + Vector((0, dy * r, 0)) + d * r * k, c + Vector((0, dy * r, 0)), 50, (700, 700))
    print("FOTO", clave)
