# ICONOS de los objetos de datos/objetos_extra/varios.gd. Dos pasos:
#   Blender -b --python iconos_piezas.py -- <carpeta de renders> [claves...]     modela y saca cada pieza en transparente
#   python3 iconos_borde.py <repo> <carpeta de renders>                          recorta, da color y contorno, guarda en assets/objetos
import math
import os
import sys

import bpy
from mathutils import Euler, Vector

arg = sys.argv[sys.argv.index("--") + 1:]
FUERA, PEDIDOS = arg[0], arg[1:]
FUENTES = [f for f in ("/System/Library/Fonts/Supplemental/Arial Black.ttf", "/System/Library/Fonts/Supplemental/Arial Bold.ttf") if os.path.exists(f)]
PIEZAS = {}
_mats = {}
ROJO, CREMA, OCRE, VERDE, CELESTE, OXIDO = "a8261c", "e6d9b8", "c98f2b", "5f7a63", "8fb0b5", "7a4426"
PLATA, LATON, COBRE, TINTA, PAPEL = "b9bcc0", "d6a637", "c8703a", "2b2620", "ded0a8"


def pieza(clave, giro=(0, 0, 0)):
    def f(fn):
        PIEZAS[clave] = (fn, giro)
        return fn
    return f


def mat(c, metal=0.0, rug=0.55, luz=0.0, alfa=1.0):
    k = (c, metal, rug, luz, alfa)
    if k in _mats:
        return _mats[k]
    m = bpy.data.materials.new("m")
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    rgb = [(int(c[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4)] + [1]
    b.inputs["Base Color"].default_value = rgb
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rug
    b.inputs["Alpha"].default_value = alfa
    if luz:
        b.inputs["Emission Color"].default_value = rgb
        b.inputs["Emission Strength"].default_value = luz
    _mats[k] = m
    return m


def _fin(ob, m, pos, rot, bisel=0.0, liso=True):
    ob.location, ob.rotation_euler = pos, Euler([math.radians(a) for a in rot])
    ob.data.materials.append(m)
    if bisel:
        b = ob.modifiers.new("b", "BEVEL")
        b.width, b.segments, b.limit_method = bisel, 3, "ANGLE"
    if liso and ob.type == "MESH":
        for p in ob.data.polygons:
            p.use_smooth = True
        if bisel:
            ob.modifiers.new("n", "WEIGHTED_NORMAL")
    return ob


def caja(pos, t, m, rot=(0, 0, 0), b=0.03):
    bpy.ops.mesh.primitive_cube_add(size=1)
    ob = bpy.context.object
    ob.scale = t
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return _fin(ob, m, pos, rot, b)


def cil(pos, r, h, m, rot=(0, 0, 0), b=0.03, r2=None, n=48):
    bpy.ops.mesh.primitive_cone_add(radius1=r, radius2=r if r2 is None else r2, depth=h, vertices=n)
    return _fin(bpy.context.object, m, pos, rot, b)


def bola(pos, r, m, esc=(1, 1, 1)):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, segments=40, ring_count=24)
    ob = bpy.context.object
    ob.scale = esc
    return _fin(ob, m, pos, (0, 0, 0))


def aro(pos, r, g, m, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(major_radius=r, minor_radius=g, major_segments=56, minor_segments=14)
    return _fin(bpy.context.object, m, pos, rot)


def hilo(puntos, r, m, cerrado=False):
    cu = bpy.data.curves.new("c", "CURVE")
    cu.dimensions, cu.bevel_depth, cu.bevel_resolution = "3D", r, 4
    cu.use_fill_caps = True
    s = cu.splines.new("POLY")
    s.points.add(len(puntos) - 1)
    for p, q in zip(s.points, puntos):
        p.co = (*q, 1)
    s.use_cyclic_u, s.use_smooth = cerrado, True
    ob = bpy.data.objects.new("c", cu)
    bpy.context.scene.collection.objects.link(ob)
    cu.materials.append(m)
    return ob


def helice(r, z0, z1, vueltas, g, m, r2=None):
    n = int(vueltas * 28)
    r2 = r if r2 is None else r2
    return hilo([((r + (r2 - r) * i / n) * math.cos(i / 28 * math.tau), (r + (r2 - r) * i / n) * math.sin(i / 28 * math.tau), z0 + (z1 - z0) * i / n) for i in range(n + 1)], g, m)


def placa(contorno, g, m, pos=(0, 0, 0), rot=(90, 0, 0), b=0.02):
    """Contorno 2D con grosor; de pie mirando al frente (-Y) por defecto."""
    me = bpy.data.meshes.new("p")
    n = len(contorno)
    v = [(x, y, -g / 2) for x, y in contorno] + [(x, y, g / 2) for x, y in contorno]
    me.from_pydata(v, [], [list(range(n))[::-1], list(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)])
    ob = bpy.data.objects.new("p", me)
    bpy.context.scene.collection.objects.link(ob)
    return _fin(ob, m, pos, rot, b, False)


def estrella(r, g, m, pos=(0, 0, 0), k=0.42, b=0.02):
    return placa([((r if i % 2 == 0 else r * k) * math.sin(i * math.pi / 5), (r if i % 2 == 0 else r * k) * math.cos(i * math.pi / 5)) for i in range(10)], g, m, pos, b=b)


def texto(t, tam, m, pos, rot=(90, 0, 0), g=0.012):
    cu = bpy.data.curves.new("t", "FONT")
    cu.body, cu.size, cu.extrude, cu.align_x, cu.align_y = t, tam, g, "CENTER", "CENTER"
    if FUENTES:
        cu.font = bpy.data.fonts.load(FUENTES[0], check_existing=True)
    ob = bpy.data.objects.new("t", cu)
    bpy.context.scene.collection.objects.link(ob)
    ob.location, ob.rotation_euler = pos, Euler([math.radians(a) for a in rot])
    cu.materials.append(m)
    return ob


def renglones(x, z, ancho, n, paso, y, m, g=0.035):
    for i in range(n):
        w = ancho * (1.0 if i % 3 != 2 else 0.62)
        caja((x - (ancho - w) / 2, y, z - i * paso), (w, 0.012, g), m, b=0)


# ------------------------------------------------------------------ piezas

@pieza("kopeck", (0, 0, 28))
def _():
    m, o = mat(COBRE, 0.9, 0.3), mat("8a4a22", 0.8, 0.45)
    cil((0, 0, 0), 1, 0.2, m, (90, 0, 0), 0.04)
    aro((0, -0.1, 0), 0.9, 0.055, m, (90, 0, 0))
    cil((0, -0.098, 0), 0.84, 0.01, o, (90, 0, 0), 0)
    texto("1", 1.05, m, (0, -0.13, 0.13), g=0.04)
    texto("КОПЕЙКА", 0.21, m, (0, -0.13, -0.42), g=0.03)
    estrella(0.13, 0.06, m, (0, -0.13, 0.66), b=0)


@pieza("bombilla", (0, 18, 0))
def _():
    bola((0, 0, 0.45), 0.72, mat("ffe08a", 0, 0.12, 0.55))
    cil((0, 0, -0.27), 0.33, 0.5, mat("ffe08a", 0, 0.12, 0.45), r2=0.5, b=0)
    hilo([(-0.22, -0.6, 0.35), (-0.14, -0.68, 0.62), (0, -0.7, 0.45), (0.14, -0.68, 0.62), (0.22, -0.6, 0.35)], 0.035, mat("ff8a1c", 0, 0.5, 2.0))
    cil((0, 0, -0.75), 0.33, 0.5, mat(LATON, 0.9, 0.35))
    helice(0.34, -0.95, -0.55, 3, 0.05, mat(LATON, 0.9, 0.3))
    cil((0, 0, -1.06), 0.2, 0.14, mat(TINTA), r2=0.3)


@pieza("jabon", (24, 0, 26))
def _():
    m = mat("9c6a36", 0, 0.5)
    caja((0, 0, 0), (1.9, 1.1, 0.72), m, b=0.14)
    caja((0, -0.553, 0), (1.45, 0.02, 0.46), mat("7f5226"), b=0.01)
    texto("72%", 0.44, mat("e0b878"), (0, -0.57, 0), g=0.03)
    texto("МЫЛО", 0.42, mat("6d431c"), (0, 0, 0.365), (0, 0, 0), g=0.02)
    for (x, z, r) in ((0.75, 0.5, 0.17), (0.98, 0.32, 0.11), (0.52, 0.52, 0.1), (-0.9, 0.42, 0.13)):
        bola((x, -0.3, z), r, mat("e8f4f6", 0, 0.08))


@pieza("fosforos", (22, 0, -26))
def _():
    caja((0, 0, 0), (1.6, 1.05, 0.42), mat(ROJO), b=0.02)
    caja((0, -0.53, 0), (1.5, 0.01, 0.3), mat("4a2f26", 0, 0.95), b=0)
    caja((0.35, 0, 0), (1.6, 0.95, 0.32), mat("d8bd8c"), b=0.02)
    caja((-0.1, 0, 0.216), (1.2, 0.86, 0.012), mat(CREMA), b=0)
    estrella(0.36, 0.02, mat(ROJO), (-0.1, 0, 0.23), b=0).rotation_euler = (0, 0, 0)
    for k in range(5):
        y = -0.34 + k * 0.17
        caja((1.05 + 0.06 * (k % 2), y, 0.2), (0.8, 0.08, 0.08), mat("e2c48c"), b=0.005)
        bola((1.48 + 0.06 * (k % 2), y, 0.2), 0.095, mat("c2321f"), (1.25, 1, 1))


@pieza("hilo", (0, 14, 20))
def _():
    m = mat("c79a5c", 0, 0.6)
    for z in (-0.72, 0.72):
        cil((0, 0, z), 0.62, 0.18, m, b=0.05)
    cil((0, 0, 0), 0.48, 1.3, mat("9c2219", 0, 0.8), b=0)
    helice(0.5, -0.6, 0.6, 13, 0.05, mat("c23a2c", 0, 0.75))
    cil((0, 0, 0.83), 0.14, 0.02, mat(TINTA), b=0)
    cil((0.75, -0.55, 0.05), 0.035, 1.9, mat("d5d8dc", 0.9, 0.2), (0, 18, 0), b=0, r2=0.01)
    aro((0.44, -0.55, -0.96), 0.07, 0.025, mat("d5d8dc", 0.9, 0.2), (90, 0, 18))
    hilo([(0.44, -0.55, -0.96), (0.2, -0.7, -1.12), (-0.2, -0.7, -1.0), (-0.45, -0.5, -0.75), (-0.42, -0.35, -0.5)], 0.035, mat("c23a2c", 0, 0.75))


@pieza("cinta", (30, 0, 24))
def _():
    m = mat("2f5fae", 0, 0.32)
    for r in (0.98, 0.9, 0.8, 0.7):
        aro((0, 0, 0.29), r, 0.045, mat("264f94", 0, 0.4))
    cil((0, 0, 0), 1.03, 0.6, m, b=0.04)
    cil((0, 0, 0.012), 0.62, 0.62, mat("c9ab78", 0, 0.8), b=0.01)
    cil((0, 0, 0.03), 0.52, 0.62, mat("231d1c"), b=0)
    caja((0.95, -0.62, 0.0), (0.7, 0.03, 0.6), m, (0, 0, -28), b=0)


@pieza("alambre", (52, 0, 12))
def _():
    m = mat("8f8c8a", 0.85, 0.35)
    for k in range(9):
        a = k * 2.4
        aro((0.05 * math.cos(a), 0.05 * math.sin(a), 0.055 * k - 0.2), 0.86 + 0.035 * math.sin(k * 1.7), 0.05, m if k % 3 else mat(OXIDO, 0.6, 0.6), (4 * math.sin(a), 4 * math.cos(a), 0))
    for a in (0.6, 2.7, 4.8):
        aro((0.88 * math.cos(a), 0.88 * math.sin(a), 0.02), 0.3, 0.05, m, (90, 0, math.degrees(a)))
    hilo([(0.86, -0.1, 0.25), (1.05, -0.5, 0.3), (1.3, -0.62, 0.32), (1.45, -0.45, 0.32)], 0.05, m)


def _tornillo(x, y, z, rot, e=1.0, m=None):
    m = m or mat(PLATA, 0.9, 0.3)
    r = Euler([math.radians(a) for a in rot]).to_matrix()
    for (q, ra, h, n) in ((0, 0.055, 0.5, 20), (0.29, 0.13, 0.1, 6)):
        p = r @ Vector((0, 0, q * e))
        cil((x + p.x, y + p.y, z + p.z), ra * e, h * e, m, rot, 0.01, n=n)
    for k in range(5):
        p = r @ Vector((0, 0, (-0.2 + k * 0.08) * e))
        aro((x + p.x, y + p.y, z + p.z), 0.055 * e, 0.018 * e, m, rot)


@pieza("tornillos", (12, 0, 12))
def _():
    import random
    az = random.Random(4)
    cil((0, 0, -0.1), 0.72, 1.5, mat("bcd3d0", 0, 0.1, 0, 0.22), b=0.1)
    cil((0, 0, 0.76), 0.66, 0.26, mat(ROJO, 0.3, 0.4), b=0.04)
    for k in range(46):
        a, r = az.random() * 6.28, 0.5 * math.sqrt(az.random())
        _tornillo(r * math.cos(a), r * math.sin(a), -0.7 + 0.9 * az.random(), (az.uniform(0, 180), az.uniform(0, 180), 0), 0.72, [None, mat(LATON, 0.9, 0.35), mat("77706a", 0.8, 0.45)][k % 3])
    _tornillo(0.95, -0.5, -0.72, (0, 72, 20), 1.0, mat(LATON, 0.9, 0.35))


@pieza("resorte", (0, 28, 0))
def _():
    m = mat("c3c8ce", 0.9, 0.25)
    helice(0.52, -0.95, 0.95, 6.5, 0.1, m)
    aro((0, 0, -0.98), 0.52, 0.1, m)
    aro((0, 0, 0.98), 0.52, 0.1, m)


@pieza("engranaje", (0, 0, 30))
def _():
    m, n, c = mat("8b7a5e", 0.8, 0.42), 12, []
    for i in range(n):
        for (da, r) in ((-0.30, 0.8), (-0.19, 1.04), (0.19, 1.04), (0.30, 0.8)):
            a = (i + da) * math.tau / n
            c.append((r * math.cos(a), r * math.sin(a)))
    placa(c, 0.34, m, b=0.03)
    aro((0, -0.17, 0), 0.62, 0.06, m, (90, 0, 0))
    cil((0, -0.05, 0), 0.32, 0.44, mat("a8977a", 0.8, 0.35), (90, 0, 0))
    cil((0, -0.28, 0), 0.17, 0.02, mat("1d1817"), (90, 0, 0), b=0)
    for i in range(5):
        a = i * math.tau / 5 + 0.3
        cil((0.47 * math.cos(a), -0.172, 0.47 * math.sin(a)), 0.085, 0.02, mat("1d1817"), (90, 0, 0), b=0)


@pieza("tela", (26, 0, 30))
def _():
    m = mat("b23b32", 0, 0.9)
    cil((0, 0, 0), 0.5, 2.0, m, (0, 90, 0), b=0.05)
    for x in (-1.005, 1.005):
        for r in (0.42, 0.32, 0.22):
            aro((x, 0, 0), r, 0.03, mat("8c2820", 0, 0.9), (0, 90, 0))
        cil((x, 0, 0), 0.13, 0.05, mat("c9ab78"), (0, 90, 0), b=0.01)
    caja((0, -0.62, -0.48), (1.96, 0.95, 0.05), m, (4, 0, 0), b=0.02)
    for k in range(6):
        for (y, z) in ((-0.92, -0.47), (-0.6, -0.445)):
            caja((-0.8 + k * 0.32, y, z), (0.13, 0.13, 0.015), mat(CREMA), (4, 0, 45), b=0)


@pieza("cobre", (18, 0, 24))
def _():
    m = mat(COBRE, 0.95, 0.25)
    for z in (-0.6, 0.6):
        cil((0, 0, z), 0.92, 0.12, mat("4a3a30", 0, 0.7), b=0.03)
    for r, v in ((0.68, 10), (0.74, 10)):
        helice(r, -0.5, 0.5, v, 0.055, m)
    cil((0, 0, 0), 0.66, 1.1, m, b=0)
    cil((0, 0, 0.665), 0.24, 0.02, mat("1d1817"), b=0)
    hilo([(0.55, -0.5, 0.45), (0.9, -0.75, 0.4), (1.15, -0.7, 0.1), (1.12, -0.6, -0.3), (1.3, -0.6, -0.5)], 0.055, m)


@pieza("valvula", (0, 12, 0))
def _():
    v = mat("d8e4e0", 0, 0.06, 0, 0.25)
    cil((0, 0, 0.12), 0.5, 1.35, v, b=0.02)
    bola((0, 0, 0.8), 0.5, v, (1, 1, 0.72))
    cil((0, 0, 1.18), 0.09, 0.14, v)
    cil((0, 0, 0.86), 0.33, 0.12, mat("4a4d52", 0.9, 0.2), b=0.02)
    cil((0, 0, 0.18), 0.27, 0.85, mat("56524e", 0.7, 0.4), b=0.03)
    for x in (-0.34, 0.34):
        cil((x, 0, 0.1), 0.025, 1.2, mat(PLATA, 0.9, 0.3), b=0)
    cil((0, -0.27, 0.18), 0.07, 0.6, mat("ff8a2a", 0, 0.5, 4.0), b=0.02)
    cil((0, 0, -0.68), 0.56, 0.36, mat("5a2c1c", 0, 0.35), b=0.05)
    for k in range(7):
        a = k * math.tau / 7
        cil((0.36 * math.cos(a), 0.36 * math.sin(a), -1.0), 0.04, 0.32, mat(LATON, 0.9, 0.3), b=0.01)


@pieza("pegamento", (0, -16, 14))
def _():
    m = mat("e0b02e", 0, 0.35)
    caja((0, 0, 0), (0.95, 0.36, 1.3), m, b=0.14)
    caja((0, 0, -0.8), (1.02, 0.1, 0.34), mat("c79a22", 0.2, 0.4), b=0.02)
    cil((0, 0, 0.74), 0.2, 0.26, m, r2=0.13)
    cil((0, 0, 1.0), 0.15, 0.36, mat(ROJO), r2=0.08)
    caja((0, -0.185, 0.1), (0.96, 0.02, 0.5), mat(ROJO), b=0)
    texto("КЛЕЙ", 0.3, mat(CREMA), (0, -0.2, 0.1))
    estrella(0.13, 0.02, mat(ROJO), (0, -0.19, -0.36), b=0)


@pieza("tiza", (28, 0, 22))
def _():
    for (y, z, x, c) in ((0.24, -0.16, 0, "f2efe6"), (-0.24, -0.16, 0.12, "e9a7a0"), (0.0, 0.24, -0.1, "f2efe6")):
        cil((x, y, z), 0.23, 1.9, mat(c, 0, 0.95), (0, 90, 0), b=0.03, r2=0.2)
    for (x, y, r) in ((1.15, -0.3, 0.09), (1.3, -0.1, 0.06), (-1.1, -0.45, 0.07)):
        bola((x, y, -0.36), r, mat("f2efe6", 0, 0.95))


def _hoja(x, y, z, w, h, c, giro=0.0):
    return caja((x, y, z), (w, 0.02, h), mat(c, 0, 0.9), (0, giro, 0), b=0.005)


@pieza("papel", (0, 0, 24))
def _():
    for k in range(5):
        _hoja(0.03 * k, 0.05 * k, -0.02 * k, 1.42, 1.9, ["ece0bd", "c9b98f"][k % 2], [0, 4, -3, 6, -6][k])
    placa([(0.41, 0.95), (0.71, 0.65), (0.41, 0.65)], 0.03, mat("b5a47a", 0, 0.9), (0, -0.03, 0), b=0)


@pieza("formulario", (0, 6, 20))
def _():
    _hoja(0.05, 0.05, -0.03, 1.5, 2.0, "c2b28a", -5)
    _hoja(0, 0, 0, 1.5, 2.0, PAPEL)
    texto("27-Б", 0.38, mat(TINTA), (-0.2, -0.02, 0.72))
    renglones(0, 0.42, 1.2, 3, 0.15, -0.015, mat("6a6152"))
    for i in range(3):
        caja((-0.5, -0.015, -0.1 - i * 0.22), (0.15, 0.012, 0.15), mat(TINTA), b=0)
        caja((-0.5, -0.02, -0.1 - i * 0.22), (0.1, 0.014, 0.1), mat(PAPEL), b=0)
        caja((0.1, -0.015, -0.1 - i * 0.22), (0.8, 0.012, 0.04), mat("6a6152"), b=0)
    aro((0.4, -0.03, -0.6), 0.26, 0.03, mat("c2321f"), (90, 0, 0))
    texto("НЕТ", 0.2, mat("c2321f"), (0.4, -0.03, -0.6), (90, -16, 0))


@pieza("periodico", (0, -8, 22))
def _():
    caja((0, 0.06, 0), (1.7, 0.14, 2.0), mat("a89f88", 0, 0.95), b=0.06)
    _hoja(0, -0.02, 0, 1.68, 1.98, "d6cfbb")
    caja((0, -0.035, 0.75), (1.5, 0.012, 0.34), mat(ROJO), b=0)
    texto("ПРАВДА", 0.27, mat(CREMA), (0, -0.05, 0.75))
    texto("ВСЁ ХОРОШО", 0.19, mat(TINTA), (0, -0.04, 0.43))
    caja((-0.36, -0.035, -0.05), (0.76, 0.012, 0.62), mat("5a564c"), b=0)
    cil((-0.36, -0.045, -0.14), 0.17, 0.012, mat("bdb49e"), (90, 0, 0), b=0)
    caja((-0.36, -0.045, -0.3), (0.4, 0.012, 0.12), mat("bdb49e"), b=0)
    renglones(0.42, 0.22, 0.56, 5, 0.13, -0.035, mat("6a6456"))
    renglones(0, -0.52, 1.44, 3, 0.13, -0.035, mat("6a6456"))


@pieza("manual", (6, 0, 32))
def _():
    caja((0, 0.18, 0), (1.4, 0.34, 1.9), mat("e2d6b2", 0, 0.9), b=0.01)
    for y in (0, 0.37):
        caja((0.02, y, 0), (1.52, 0.05, 2.04), mat(ROJO, 0, 0.5), b=0.02)
    cil((-0.73, 0.185, 0), 0.21, 2.04, mat(ROJO, 0, 0.5), b=0.02)
    o = mat(LATON, 0.8, 0.35)
    estrella(0.4, 0.03, o, (0.03, -0.035, 0.28), b=0.01)
    texto("ТЕРПИ", 0.31, o, (0.03, -0.04, -0.42))
    caja((0.03, -0.03, -0.68), (1.05, 0.012, 0.045), o, b=0)


@pieza("racion", (0, -10, 18))
def _():
    _hoja(0, 0, 0, 1.9, 1.35, "dcae5c")
    caja((0, -0.012, 0.47), (1.8, 0.012, 0.3), mat(ROJO), b=0)
    texto("ТАЛОН", 0.25, mat(CREMA), (0, -0.03, 0.47))
    for i in range(4):
        for k in range(2):
            x, z = -0.67 + i * 0.45, 0.08 - k * 0.42
            caja((x, -0.012, z), (0.4, 0.012, 0.36), mat("f0dcae"), b=0)
            if i + 4 * k < 3:
                for s in (-40, 40):
                    caja((x, -0.024, z), (0.36, 0.012, 0.05), mat("c2321f"), (0, s, 0), b=0)
            else:
                texto(str(i + 4 * k + 1), 0.24, mat(TINTA), (x, -0.024, z))


@pieza("carnet", (0, 8, 26))
def _():
    caja((0, 0.05, 0), (1.35, 0.12, 1.85), mat("e2d6b2"), b=0.01)
    caja((0, 0, 0), (1.42, 0.05, 1.92), mat("b3221a", 0, 0.45), b=0.05)
    caja((0, 0.11, 0), (1.42, 0.05, 1.92), mat("b3221a", 0, 0.45), b=0.05)
    o = mat(LATON, 0.8, 0.3)
    estrella(0.34, 0.03, o, (0, -0.035, 0.38), b=0.01)
    aro((0, -0.03, 0.38), 0.43, 0.025, o, (90, 0, 0))
    texto("ПАРТИЯ", 0.24, o, (0, -0.035, -0.3))
    texto("№ 000001", 0.14, o, (0, -0.035, -0.55))


@pieza("sello", (14, 10, 0))
def _():
    w = mat("7a4524", 0, 0.35)
    bola((0, 0, 0.82), 0.42, w, (1, 1, 0.9))
    cil((0, 0, 0.3), 0.36, 0.75, w, b=0, r2=0.18)
    cil((0, 0, -0.18), 0.62, 0.26, w, b=0.06)
    cil((0, 0, -0.36), 0.64, 0.12, mat(LATON, 0.9, 0.3), b=0.02)
    cil((0, 0, -0.47), 0.6, 0.12, mat("c2321f"), b=0.02)
    cil((0.0, 0, -0.62), 1.1, 0.03, mat(PAPEL, 0, 0.9), b=0)
    aro((0.32, -0.32, -0.6), 0.6, 0.03, mat("c2321f"))


@pieza("medalla", (0, 0, 16))
def _():
    o = mat("e0a92f", 0.9, 0.28)
    placa([(-0.52, 1.15), (0.52, 1.15), (0.52, 0.55), (0, 0.22), (-0.52, 0.55)], 0.08, mat(ROJO, 0, 0.8), b=0.01)
    for x in (-0.2, 0.2):
        caja((x, -0.045, 0.82), (0.12, 0.012, 0.66), mat("e8c14a", 0, 0.8), b=0)
    caja((0, 0, 1.17), (1.15, 0.14, 0.14), o)
    aro((0, 0, 0.17), 0.12, 0.035, o, (90, 0, 0))
    cil((0, 0, -0.52), 0.64, 0.14, o, (90, 0, 0), b=0.03)
    aro((0, -0.07, -0.52), 0.57, 0.045, o, (90, 0, 0))
    estrella(0.46, 0.08, mat("c22a1e", 0.2, 0.3), (0, -0.09, -0.52), b=0.02)


@pieza("insignia", (0, 0, 20))
def _():
    estrella(1.1, 0.16, mat("e0a92f", 0.9, 0.28), b=0.04)
    estrella(0.9, 0.12, mat("cc2418", 0.1, 0.15), (0, -0.06, 0), b=0.03)
    cil((0, -0.12, -0.02), 0.27, 0.08, mat("e0a92f", 0.9, 0.28), (90, 0, 0))
    texto("Я", 0.32, mat(ROJO), (0, -0.17, -0.02))


@pieza("despertador", (0, 0, 24))
def _():
    c = mat("5fa39a", 0.2, 0.3)
    cil((0, 0, 0), 0.8, 0.5, c, (90, 0, 0), 0.07)
    aro((0, -0.25, 0), 0.72, 0.06, mat(PLATA, 0.9, 0.25), (90, 0, 0))
    cil((0, -0.25, 0), 0.68, 0.02, mat("f2ead2"), (90, 0, 0), b=0)
    for i in range(12):
        a = i * math.tau / 12
        caja((0.55 * math.sin(a), -0.27, 0.55 * math.cos(a)), (0.05, 0.02, 0.15 if i % 3 == 0 else 0.08), mat(TINTA), (0, math.degrees(a), 0), b=0)
    caja((-0.12, -0.285, 0.1), (0.07, 0.02, 0.36), mat(TINTA), (0, -50, 0), b=0)
    caja((0.12, -0.285, 0.15), (0.05, 0.02, 0.42), mat(ROJO), (0, 40, 0), b=0)
    cil((0, -0.29, 0), 0.06, 0.03, mat(TINTA), (90, 0, 0), b=0)
    for s in (-1, 1):
        bola((s * 0.45, 0, 0.87), 0.32, mat(LATON, 0.9, 0.25), (1, 1, 0.72))
        cil((s * 0.55, 0, -0.85), 0.07, 0.4, mat(PLATA, 0.9, 0.3), (0, -s * 28, 0), r2=0.1)
    cil((0, 0, 0.95), 0.035, 0.4, mat(PLATA, 0.9, 0.3), b=0)
    cil((0, 0, 1.17), 0.09, 0.26, mat(PLATA, 0.9, 0.3), (0, 90, 0))


# ------------------------------------------------------------------ foto

def foto(clave):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _mats.clear()
    fn, giro = PIEZAS[clave]
    fn()
    sc = bpy.context.scene
    padre = bpy.data.objects.new("todo", None)
    sc.collection.objects.link(padre)
    for ob in list(sc.objects):
        if ob is not padre:
            ob.parent = padre
    padre.rotation_euler = Euler([math.radians(a) for a in giro])
    bpy.context.view_layer.update()
    # Cámara recta de frente, un poco desde arriba, encuadrada sola
    d = Vector((0, -1, 0.3)).normalized()
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type = "ORTHO"
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(cam)
    inv = cam.rotation_euler.to_matrix().transposed()
    pts = []
    dg = bpy.context.evaluated_depsgraph_get()
    for ob in sc.objects:
        if ob.type in ("MESH", "CURVE", "FONT"):
            ev = ob.evaluated_get(dg)
            pts += [inv @ (ev.matrix_world @ Vector(c)) for c in ev.bound_box]
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    cam.location = cam.rotation_euler.to_matrix() @ Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, hi.z + 5))
    cam.data.ortho_scale = max(hi.x - lo.x, hi.y - lo.y) * 1.04
    sc.camera = cam
    w = bpy.data.worlds.new("cielo")
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.85, 0.88, 0.95, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.75
    sc.world = w
    for (e, rx, rz, col) in ((3.6, 48, -34, (1, 0.93, 0.8)), (1.0, 70, 60, (0.7, 0.8, 1))):
        l = bpy.data.lights.new("sol", "SUN")
        l.energy, l.angle, l.color = e, 0.12, col
        o = bpy.data.objects.new("sol", l)
        o.rotation_euler = (math.radians(rx), 0, math.radians(rz))
        sc.collection.objects.link(o)
    sc.render.engine = "CYCLES"
    try:
        pr = bpy.context.preferences.addons["cycles"].preferences
        pr.compute_device_type = "METAL"
        pr.get_devices()
        for x in pr.devices:
            x.use = True
        sc.cycles.device = "GPU"
    except Exception as e:
        print("sin GPU", e)
    sc.cycles.samples, sc.cycles.use_denoising = 32, True
    sc.view_settings.view_transform = "Standard"
    sc.render.film_transparent = True
    sc.render.resolution_x = sc.render.resolution_y = 512
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    sc.render.filepath = os.path.join(FUERA, clave + ".png")
    bpy.ops.render.render(write_still=True)


for k in PEDIDOS or list(PIEZAS):
    foto(k)
print("LISTO", len(PEDIDOS or PIEZAS))
