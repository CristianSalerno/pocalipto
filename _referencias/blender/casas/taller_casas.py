# TALLER DE CASAS (23/12/2026): usa el taller de energía con los materiales de las casas (solo el nombre: el color
# y la textura los pone scripts/3d/casas/materiales_casa.gd). Añade esculpido (volúmenes fundidos) y letras en relieve.
import glob
import math
import os
import random
import sys

import bpy
from mathutils import Matrix, Vector

AQUI = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(AQUI, "..", "..", ".."))
sys.path.insert(0, os.path.join(AQUI, "..", "energia"))
if "--" not in sys.argv:
    sys.argv += ["--", REPO]
import taller_energia as T  # noqa: E402
from taller_energia import *  # noqa: E402,F401,F403

sys.dont_write_bytecode = True
T.SALIDA = os.path.join(REPO, "assets", "casas")
METROS = {"tabla": 2, "tronco": 2, "panel": 3, "revoque": 4, "pizarra": 2, "chapa_techo": 2, "azulejo": 1.05, "baldosa": 2, "ladrillo": 2,
          "yeso": 2.5, "madera": 1.2, "hormigon": 4, "tierra": 2, "metal": .9, "oxido": 1.2, "pintura": 1.5, "pintura_roja": 1.5, "brea": 1,
          "liso": 1, "bronce": 1.2, "vidrio": 1, "lampara": 1, "hierba": 1}
T.MAT.clear()
T.MAT.update({k: (float(v), None, None, None) for k, v in METROS.items()})
rng = T.rng

ROJO, CREMA, OCRE, VERDE, CELESTE = "a8261c", "e6d9b8", "c98f2b", "5f7a63", "8fb0b5"
HORMIGON, OXIDO, MADERA, MADERA2, BLANCO = "b5b1a6", "9a6a48", "a58a6a", "7a5f45", "ffffff"
BRONCE, NEGRO, GRIS = "9c8a5c", "2a2826", "8a8880"


def meter_malla(pz, me, matriz, mat, tinte):
    """Mete una malla de Blender (en coordenadas de Godot) en la pieza, con UV proyectada por el lado que mira."""
    t = T._t(tinte)
    e = T.MAT[mat][0]
    base = [pz.vert(matriz @ v.co) for v in me.vertices]
    for p in me.polygons:
        n = p.normal
        k = max(range(3), key=lambda i: abs(n[i]))
        uv = []
        for i in p.vertices:
            c = me.vertices[i].co
            uv.append(((c.z if k == 0 else c.x) / e, (-c.z if k == 1 else -c.y) / e))
        pz.cara([base[i] for i in p.vertices], mat, uv, t)


def esculpir(pz, dibujar, mat, tinte, voxel=.05, suave=4, caras=2500, ruido=0.0):
    """dibujar(tmp) pone volúmenes sueltos; aquí se funden en uno solo, se alisan y se simplifican."""
    guardada = T.PILA[:]
    T.PILA[:] = [Matrix.Identity(4)]
    tmp = T.Pieza("tmp")
    dibujar(tmp)
    T.PILA[:] = guardada
    me = bpy.data.meshes.new("tmp")
    me.from_pydata([tuple(v) for v in tmp.v], [], [f[0] for f in tmp.f])
    ob = bpy.data.objects.new("tmp", me)
    bpy.context.scene.collection.objects.link(ob)
    m = ob.modifiers.new("r", "REMESH")
    m.mode = "VOXEL"
    m.voxel_size = voxel
    if suave:
        m = ob.modifiers.new("s", "SMOOTH")
        m.factor = .5
        m.iterations = suave
    if ruido:
        x = bpy.data.textures.new("n", "CLOUDS")
        x.noise_scale = .25
        m = ob.modifiers.new("d", "DISPLACE")
        m.texture = x
        m.strength = ruido
    dg = bpy.context.evaluated_depsgraph_get()
    n = len(ob.evaluated_get(dg).data.polygons) * 2
    m = ob.modifiers.new("c", "DECIMATE")
    m.ratio = min(1.0, caras / max(1, n))
    out = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    meter_malla(pz, out, Matrix.Identity(4), mat, tinte)
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(out)


def texto(pz, frase, c, alto, grosor, mat, tinte, ry=0, fuente="Pocalipto-Plan.ttf"):
    """Letras en relieve, centradas en c y mirando a +Z. fuente: un .ttf de assets/fuentes (las Pocalipto-* traen latín y ruso); None: Inter."""
    cu = bpy.data.curves.new("t", "FONT")
    # la fuente del juego no trae letras rusas: se usa Inter (OFL), que viene con Blender, engordada
    cu.font = bpy.data.fonts.load(os.path.join(REPO, "assets", "fuentes", fuente) if fuente else sorted(glob.glob(os.path.join(bpy.utils.resource_path("LOCAL"), "datafiles", "fonts", "Inter.woff2")))[0], check_existing=True)
    cu.offset = 0 if fuente else alto * .035
    cu.body = frase
    cu.size = alto * 1.3 * (1.06 if fuente else 1)
    cu.align_x, cu.align_y = "CENTER", "CENTER"
    cu.extrude = grosor / 2
    cu.resolution_u = 2
    ob = bpy.data.objects.new("t", cu)
    bpy.context.scene.collection.objects.link(ob)
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    meter_malla(pz, me, Matrix.Translation(c) @ Matrix.Rotation(math.radians(ry), 4, "Y"), mat, tinte)
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)


def varia(h, k=.12):
    """El mismo color, un poco más claro u oscuro."""
    q = 1 + rng.uniform(-k, k)
    return tuple(min(1, x * q) for x in T.lin(h)) if isinstance(h, str) else tuple(x * q for x in h)


def estrella(r, r2=None, n=5, cx=0, cy=0):
    r2 = r2 or r * .4
    return [(cx + (r if i % 2 == 0 else r2) * math.sin(math.pi * i / n), cy + (r if i % 2 == 0 else r2) * math.cos(math.pi * i / n)) for i in range(2 * n)]


def arco_pts(cx, cy, r, a0, a1, n):
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]
