# PIEZAS DE LAS AVERÍAS (VH-08), todas por código:
#   /Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup --python _referencias/blender/averias/averias.py -- <repo del juego>
# assets/vehiculos/averias/cadena_caida.glb  cadena de bici colgando del piñón y tirada en el piso
#                                            (coordenadas de la bici: mira a -Z, origen en el suelo; ver bici.py)
# assets/vehiculos/averias/charco_nafta.glb  tres charcos de borde irregular (radio 1): charco_0, charco_1, charco_2
# Coordenadas de Godot (X derecha, Y arriba); B() las pasa a Blender.
import math
import os
import random
import sys

import bpy
from mathutils import Matrix, Vector

REPO = sys.argv[sys.argv.index("--") + 1]
SALIDA = os.path.join(REPO, "assets", "vehiculos", "averias")


def B(v):
    return Vector((v[0], -v[2], v[1]))


def limpiar():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def material(nombre):
    m = bpy.data.materials.new(nombre)
    m.use_nodes = True
    return m


def objeto(nombre, verts, caras, mat, uvs=None, suave=True):
    me = bpy.data.meshes.new(nombre)
    me.from_pydata([B(v) for v in verts], [], caras)
    me.materials.append(mat)
    if uvs:
        capa = me.uv_layers.new(name="UVMap")
        for lz in me.loops:
            capa.data[lz.index].uv = uvs[lz.vertex_index]
    for p in me.polygons:
        p.use_smooth = suave
    ob = bpy.data.objects.new(nombre, me)
    bpy.context.collection.objects.link(ob)
    return ob


def exportar(nombre):
    os.makedirs(SALIDA, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(SALIDA, nombre), export_format="GLB", export_yup=True)


# ------------------------------------------------------------------ cadena
def curva(puntos, paso):
    """Catmull-Rom y luego puntos cada `paso` metros."""
    fina = []
    p = [puntos[0]] + puntos + [puntos[-1]]
    for i in range(1, len(p) - 2):
        for k in range(24):
            u = k / 24
            a, b, c, d = p[i - 1], p[i], p[i + 1], p[i + 2]
            fina.append(0.5 * ((2 * b) + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u * u + (3 * b - a - 3 * c + d) * u ** 3))
    sal = [fina[0]]
    for q in fina:
        while (q - sal[-1]).length >= paso:
            sal.append(sal[-1] + (q - sal[-1]).normalized() * paso)
    return sal


def cadena():
    limpiar()
    ej = Vector((0.072, 0.36, 0.55))
    r = 0.048
    azar = random.Random(5)
    pts = []
    # Sale del piso por delante del piñón, sube por detrás de él y vuelve a caer
    pts += [Vector((0.10, 0.012, 0.05)), Vector((0.135, 0.012, 0.17)), Vector((0.115, 0.012, 0.29)), Vector((0.08, 0.03, 0.39)),
            Vector((0.072, 0.17, 0.468))]
    for g in range(-80, 100, 20):  # abrazada a la parte de arriba del piñón
        an = math.radians(g)
        pts.append(Vector((ej.x, ej.y + r * math.cos(an), ej.z + r * math.sin(an))))
    pts += [Vector((0.076, 0.25, 0.592)), Vector((0.082, 0.11, 0.585)), Vector((0.10, 0.014, 0.53)), Vector((0.15, 0.012, 0.43)),
            Vector((0.205, 0.012, 0.33)), Vector((0.19, 0.012, 0.21)), Vector((0.225, 0.012, 0.10)), Vector((0.17, 0.012, 0.0)),
            Vector((0.10, 0.012, 0.05))]
    eslabones = curva(pts, 0.0165)
    verts, caras = [], []
    for i in range(len(eslabones) - 1):
        a, b = eslabones[i], eslabones[i + 1]
        dir_ = (b - a).normalized()
        en_piso = (a.y + b.y) / 2 < 0.03
        # En el aire las placas van de canto (eje X); en el piso, la cadena queda acostada
        eje = Vector((0, 1, 0)) if en_piso else Vector((1, 0, 0))
        alto = dir_.cross(eje).normalized()
        eje = alto.cross(dir_).normalized()
        ancho = 0.0052 if i % 2 else 0.0036   # placa de fuera, placa de dentro
        largo, medio = 0.0112, (a + b) / 2
        for s in (-1, 1):
            base = len(verts)
            c = medio + eje * (s * ancho)
            for (u, v) in ((-1, 0), (-0.7, 0.9), (-0.25, 0.62), (0.25, 0.62), (0.7, 0.9), (1, 0), (0.7, -0.9), (0.25, -0.62), (-0.25, -0.62), (-0.7, -0.9)):
                verts.append(c + dir_ * (u * largo) + alto * (v * 0.0048) + eje * (s * 0.0009))
            caras.append([base + k for k in (range(10) if s > 0 else range(9, -1, -1))])
            # canto: baja al eje de la cadena (cierra la placa por dentro)
            for k in range(10):
                verts.append(verts[base + k] - eje * (s * 0.0022))
            for k in range(10):
                q = [base + k, base + 10 + k, base + 10 + (k + 1) % 10, base + (k + 1) % 10]
                caras.append(q if s > 0 else q[::-1])
        # rodillo
        base = len(verts)
        for s in (-1, 1):
            for k in range(6):
                an = k * math.tau / 6
                verts.append(a + eje * (s * 0.0036) + dir_ * (math.cos(an) * 0.0036) + alto * (math.sin(an) * 0.0036))
        for k in range(6):
            caras.append([base + k, base + (k + 1) % 6, base + 6 + (k + 1) % 6, base + 6 + k])
    ob = objeto("cadena_caida", verts, caras, material("cadena"), suave=False)
    print("cadena:", sum(len(p.vertices) - 2 for p in ob.data.polygons), "triángulos,", len(eslabones), "eslabones")
    exportar("cadena_caida.glb")


# ------------------------------------------------------------------ charcos
def charcos():
    limpiar()
    mat = material("nafta")
    for n in range(3):
        azar = random.Random(40 + n * 7)
        ondas = [(k, azar.uniform(0, math.tau), azar.uniform(0.03, 0.17) / (1 + k * 0.25)) for k in (2, 3, 4, 5, 7, 9)]

        def borde(an):
            return 0.82 * (1 + sum(m * math.sin(k * an + f) for k, f, m in ondas))
        lados, anillos = 40, (0.35, 0.68, 0.88, 0.96, 1.0)
        verts, uvs, caras = [Vector((0, 0.011, 0))], [(0.5, 0.0)], []
        for a in anillos:
            y = 0.011 if a < 0.9 else (0.007 if a < 1.0 else 0.0)   # el borde se redondea hacia el piso
            for k in range(lados):
                an = k * math.tau / lados
                r = borde(an) * a
                verts.append(Vector((math.cos(an) * r, y, math.sin(an) * r)))
                uvs.append((k / lados, a))        # v = 0 en el centro, 1 en el borde: lo usa el sombreador
        for k in range(lados):
            caras.append([0, 1 + (k + 1) % lados, 1 + k])
        for i in range(len(anillos) - 1):
            for k in range(lados):
                a, b = 1 + i * lados + k, 1 + i * lados + (k + 1) % lados
                caras.append([a, b, b + lados, a + lados])
        ob = objeto("charco_%d" % n, verts, caras, mat, uvs)
        if ob.data.polygons[0].normal.z < 0:
            ob.data.flip_normals()
        print("charco", n, sum(len(p.vertices) - 2 for p in ob.data.polygons), "triángulos")
    exportar("charco_nafta.glb")


cadena()
charcos()
