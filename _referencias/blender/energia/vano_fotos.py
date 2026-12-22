# FOTOS DE LOS VANOS: igual que fotos.py, pero puede colgar los repuestos de sus Empty.
#   Blender -b --python vano_fotos.py -- <repo> <carpeta> <vano>:<vistas>[:con][:reves]
import math
import os
import sys

ARG = sys.argv[sys.argv.index("--") + 1:]
sys.argv = sys.argv[:sys.argv.index("--") + 3]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
import fotos as F  # noqa: E402
from mathutils import Vector  # noqa: E402

REPO, FUERA = ARG[0], ARG[1]
PIEZAS = {"hueco_bateria": "bateria_auto", "hueco_motor": "pieza_motor", "hueco_radiador": "radiador", "hueco_rueda": "rueda_auxilio"}
# vista: (ojo, mira, lente)
V = {"a": ((0, 1.02, -1.28), (0.06, -0.20, 0.0), 34), "b": ((-0.75, 0.42, -0.95), (-0.10, -0.22, 0.05), 32), "c": ((0.62, 0.55, -0.72), (0.25, -0.22, 0.08), 30),
     "bat": ((-0.42, 0.28, -0.72), (-0.48, -0.20, -0.18), 38), "mot": ((0.02, 0.45, -0.45), (0.0, -0.16, 0.06), 38), "rad": ((0.05, 0.42, -0.95), (0, -0.28, -0.33), 38),
     "rue": ((1.45, 0.02, -0.95), (1.06, -0.44, -0.10), 38), "arr": ((0.10, 1.75, -0.35), (0.10, -0.2, 0.0), 34)}


def pintar(ob):
    col = ob.data.color_attributes[0].name if ob.data.color_attributes else ""
    for m in ob.data.materials:
        if not m or m.get("listo"):
            continue
        m["listo"] = 1
        nt = m.node_tree
        bs = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        ent, mx, at = bs.inputs["Base Color"], nt.nodes.new("ShaderNodeMix"), nt.nodes.new("ShaderNodeVertexColor")
        mx.data_type, mx.blend_type, at.layer_name = "RGBA", "MULTIPLY", col
        mx.inputs[0].default_value = 1.0
        if ent.links:
            nt.links.new(ent.links[0].from_socket, mx.inputs[6])
        else:
            mx.inputs[6].default_value = ent.default_value
        nt.links.new(at.outputs[0], mx.inputs[7])
        nt.links.new(mx.outputs[2], ent)


def reves():
    """Pinta de magenta las caras dadas vuelta."""
    for m in bpy.data.materials:
        if not m.get("listo"):
            continue
        nt = m.node_tree
        sal = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
        s0 = sal.inputs[0].links[0].from_socket
        g, e, mx = nt.nodes.new("ShaderNodeNewGeometry"), nt.nodes.new("ShaderNodeEmission"), nt.nodes.new("ShaderNodeMixShader")
        e.inputs[0].default_value = (1, 0, 1, 1)
        nt.links.new(g.outputs["Backfacing"], mx.inputs[0])
        nt.links.new(s0, mx.inputs[1])
        nt.links.new(e.outputs[0], mx.inputs[2])
        nt.links.new(mx.outputs[0], sal.inputs[0])


for p in ARG[2:]:
    q = p.split(":")
    clave, vistas, con = q[0], q[1].split(","), "con" in q
    F.cargar(clave)
    if con:
        for h, pi in PIEZAS.items():
            emp = bpy.data.objects.get(h)
            if not emp or (clave == "vano_electrico" and h == "hueco_radiador"):
                continue
            antes = set(bpy.data.objects)
            bpy.ops.import_scene.gltf(filepath=os.path.join(REPO, "assets", "energia", pi + ".glb"))
            for ob in set(bpy.data.objects) - antes:
                if ob.type == "MESH":
                    pintar(ob)
                if ob.parent is None:
                    m = ob.matrix_world.copy()
                    ob.parent = emp
                    ob.matrix_local = m
    if "reves" in q:
        reves()
    F.escena(muestras=48)
    F.piso(-0.85, False)
    l = bpy.data.lights.new("linterna", "AREA")
    l.energy, l.size, l.color = 14, 0.5, (1, 0.94, 0.85)
    o = bpy.data.objects.new("linterna", l)
    o.location = F.B((0.4, 1.1, -1.1))
    o.rotation_euler = (F.B((0, -0.2, 0)) - o.location).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(o)
    for v in vistas:
        ojo, mira, lente = V[v]
        F.foto(os.path.join(FUERA, "%s_%s%s.jpg" % (clave, v, "_con" if con else "")), ojo, mira, lente, (1280, 860))
