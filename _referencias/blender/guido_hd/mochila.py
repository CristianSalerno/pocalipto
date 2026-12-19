# La mochila verde oliva (ronda 2): un bolso blando y redondeado, con bolsillos acolchados que siguen la tela,
# tapas, hebillas, pins chatos, colchoneta acostada arriba y tiras que pasan por debajo del brazo.
import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import comun as C  # noqa: E402
import cuerpo  # noqa: E402

_ZS = [t[0] for t in cuerpo.TRONCO]
_ESP = [t[3] for t in cuerpo.TRONCO]

# Perfil del bolso: (z, medio ancho, profundidad). Más lleno abajo-medio, se redondea arriba.
PERFIL = [
    (0.975, 0.11, 0.10), (0.985, 0.165, 0.16), (1.005, 0.19, 0.195), (1.05, 0.203, 0.215),
    (1.15, 0.208, 0.228), (1.25, 0.207, 0.228), (1.35, 0.2, 0.215), (1.42, 0.19, 0.195),
    (1.465, 0.172, 0.17), (1.495, 0.14, 0.14), (1.512, 0.09, 0.09), (1.518, 0.03, 0.03),
]


def espalda_y(z):
    """Dónde apoya el bolso: la espalda de la remera, sin meterse en los hombros."""
    return max(float(np.interp(z, _ZS, _ESP)), 0.128) + 0.026


def bolso(col):
    bm = bmesh.new()
    zs = np.arange(PERFIL[0][0], PERFIL[-1][0] + 1e-6, 0.006)
    zp = [p[0] for p in PERFIL]
    n, e = 64, 2.7
    anillos = []
    for z in zs:
        a = float(np.interp(z, zp, [p[1] for p in PERFIL]))
        d = float(np.interp(z, zp, [p[2] for p in PERFIL]))
        y0 = espalda_y(z)
        yc = y0 + d / 2
        an = []
        for k in range(n):
            t = 2 * math.pi * k / n
            c, s = math.cos(t), math.sin(t)
            x = a * math.copysign(abs(c) ** (2 / e), c)
            y = yc + d / 2 * math.copysign(abs(s) ** (2 / e), s)
            an.append(Vector((x, y, z)))
        anillos.append(an)
    cuerpo.loft(bm, anillos)
    o = C.obj_de_bm("mochila", bm, coleccion=col)
    # arrugas suaves de tela
    tex = bpy.data.textures.new("arrugas", "CLOUDS")
    tex.noise_scale = 0.06
    m = o.modifiers.new("arr", "DISPLACE")
    m.texture = tex
    m.strength = 0.006
    with bpy.context.temp_override(object=o, active_object=o, selected_objects=[o]):
        bpy.ops.object.modifier_apply(modifier=m.name)
    C.aplicar(o, "SUBSURF", levels=1)
    C.suavizar_sombreado(o)
    o.data.materials.append(C.material("mochila"))
    return o


def gastar():
    """Mochila usada: abajo más sucia, arriba y en los bordes la tela descolorida."""
    import cuerpo as K

    def sucio(p, n):
        return 0.7 * (1 - K.suave_paso(p.z, 0.99, 1.12)) + 0.55 * K.suave_paso(C.ruido(p, 7), 0.5, 0.82)

    def claro(p, n):
        return 0.45 * K.suave_paso(n.z, 0.4, 0.9) + 0.35 * K.suave_paso(C.ruido(p + Vector((2, 5, 1)), 12), 0.62, 0.8)
    for o in bpy.data.objects:
        if o.name == "mochila":
            C.ensuciar(o, "mochila", "mochila_sucia", sucio, "mochila_claro", claro)
        elif o.name.startswith(("bolsillo_", "tapa_bolsillo", "tapa_arriba")) and o.data.materials:
            base = o.data.materials[0].name.split(".")[0]
            if base in C.COLORES:
                C.ensuciar(o, base, "mochila_sucia", sucio, "mochila_claro", claro)
        elif o.name == "colchoneta":
            C.ensuciar(o, "colchon", "mochila_sucia", lambda p, n: 0.5 * K.suave_paso(C.ruido(p, 9), 0.45, 0.8))


def detalles(col, bolsa):
    bvh = C.arbol(bolsa)
    piezas = []
    atras = lambda x, z: (x, 1.5, z)
    # bolsillo grande de atrás (abajo) y su tapa
    piezas.append(C.parche(bvh, "bolsillo_atras", "mochila_claro", col,
                         lambda u, v: atras(-0.15 + 0.3 * u, 1.015 + 0.215 * v), (0, -1, 0),
                         lambda u, v: C.bulto(u, v, 0.05)))
    bvh2 = C.arbol(piezas[-1])
    piezas.append(C.parche(bvh2, "tapa_bolsillo", "mochila_osc", col,
                         lambda u, v: atras(-0.155 + 0.31 * u, 1.17 + 0.07 * v), (0, -1, 0),
                         lambda u, v: 0.0, nu=20, nv=6, grosor=0.007, extra=0.002))
    # la tapa sigue hasta la bolsa por arriba
    piezas.append(C.parche(bvh, "tapa_arriba", "mochila_osc", col,
                         lambda u, v: atras(-0.155 + 0.31 * u, 1.235 + 0.03 * v), (0, -1, 0),
                         lambda u, v: 0.012 * (1 - v), nu=20, nv=4, grosor=0.007, extra=0.003))
    # bolsillo de arriba (más chato) con cierre
    piezas.append(C.parche(bvh, "bolsillo_arriba", "mochila", col,
                         lambda u, v: atras(-0.16 + 0.32 * u, 1.29 + 0.13 * v), (0, -1, 0),
                         lambda u, v: C.bulto(u, v, 0.022, 0.25), grosor=0.006))
    # bolsillos de los costados
    for s in (-1, 1):
        y0 = espalda_y(1.1)
        piezas.append(C.parche(bvh, f"bolsillo_costado_{s}", "mochila_claro", col,
                             lambda u, v, s=s, y0=y0: (s * 0.6, y0 + 0.035 + 0.15 * u, 1.01 + 0.17 * v), (-s, 0, 0),
                             lambda u, v: C.bulto(u, v, 0.032), nu=12, nv=12))
    # cintas: hebillas del bolsillo grande, cierre de arriba, compresión de los costados, pins
    bc, bh = bmesh.new(), bmesh.new()
    union = [bolsa] + piezas
    bvh_all = C.arbol_union(union)
    for x in (-0.085, 0.085):
        pts, nrs = [], []
        for z in np.linspace(1.27, 1.06, 12):
            p, nr = C.rayo(bvh_all, (x, 1.5, z), (0, -1, 0))
            if p is not None:
                pts.append(p + nr * 0.004)
                nrs.append(nr)
        C.cinta(bc, pts, nrs, 0.024, 0.004)
        p, nr = C.rayo(bvh_all, (x, 1.5, 1.175), (0, -1, 0))
        C.caja(bh, p + nr * 0.008, (0.032, 0.008, 0.026), nr.to_track_quat("Y", "Z").to_matrix(), bisel=0.003)
    pts, nrs = [], []
    for x in np.linspace(-0.15, 0.15, 24):
        p, nr = C.rayo(bvh_all, (x, 1.5, 1.395 - 0.012 * (x / 0.15) ** 2), (0, -1, 0))
        if p is not None:
            pts.append(p + nr * 0.002)
            nrs.append(nr)
    C.cinta(bc, pts, nrs, 0.008, 0.004)
    for s in (-1, 1):
        for z in (1.25, 1.36):
            pts, nrs = [], []
            for y in np.linspace(espalda_y(z) + 0.01, espalda_y(z) + 0.215, 14):
                p, nr = C.rayo(bvh_all, (s * 0.6, y, z), (-s, 0, 0))
                if p is not None:
                    pts.append(p + nr * 0.003)
                    nrs.append(nr)
            if len(pts) > 2:
                C.cinta(bc, pts, nrs, 0.02, 0.004)
    o = C.obj_de_bm("mochila_cintas", bc, "correa", col)
    C.suavizar_sombreado(o)
    piezas.append(o)
    o = C.obj_de_bm("mochila_hebillas", bh, "hebilla", col)
    piezas.append(o)
    # pins: discos chatos apoyados en el bolsillo de arriba (lado derecho de él)
    for k, (x, z, nom) in enumerate([(-0.1, 1.37, "pin_azul"), (-0.05, 1.33, "pin_rojo"), (-0.115, 1.315, "pin_verde")]):
        p, nr = C.rayo(bvh_all, (x, 1.5, z), (0, -1, 0))
        bp = bmesh.new()
        C.tubo(bp, [p - nr * 0.001, p + nr * 0.005, p + nr * 0.0065], [0.017, 0.017, 0.012], 24)
        o = C.obj_de_bm(f"pin_{k}", bp, nom, col)
        C.suavizar_sombreado(o)
        piezas.append(o)
    return piezas


def colchoneta(col, bolsa):
    bvh = C.arbol(bolsa)
    p, _ = C.rayo(bvh, (0, espalda_y(1.5) + 0.07, 2.0), (0, 0, -1))
    r = 0.082
    c = Vector((0, espalda_y(1.5) + 0.1, p.z + r - 0.028))
    bm = bmesh.new()
    C.tubo(bm, [c + Vector((-0.25, 0, 0)), c + Vector((0.25, 0, 0))], [r, r], 40)
    o = C.obj_de_bm("colchoneta", bm, coleccion=col)
    C.aplicar(o, "BEVEL", width=0.012, segments=3)
    o.data.materials.append(C.material("colchon"))
    C.suavizar_sombreado(o)
    piezas = [o]
    be, bc = bmesh.new(), bmesh.new()
    for s in (-1, 1):
        pts, rs = [], []
        for k in range(80):
            t = k / 79
            ang = t * 3 * 2 * math.pi
            rr = 0.01 + (r - 0.016) * t
            pts.append(c + Vector((s * 0.2515, math.cos(ang) * rr, math.sin(ang) * rr)))
            rs.append(0.0022)
        C.tubo(be, pts, rs, 6)
        # dos correas que atan la colchoneta a la mochila
        pts = [c + Vector((s * 0.13, math.cos(a) * (r + 0.004), math.sin(a) * (r + 0.004))) for a in
               [i * 2 * math.pi / 32 for i in range(33)]]
        nrs = [(q - c - Vector((s * 0.13, 0, 0))) for q in pts]
        C.cinta(bc, pts, nrs, 0.022, 0.004)
    o = C.obj_de_bm("colchoneta_espiral", be, "mochila_osc", col)
    piezas.append(o)
    o = C.obj_de_bm("colchoneta_correas", bc, "correa", col)
    C.suavizar_sombreado(o)
    piezas.append(o)
    return piezas


def tiras(col):
    """Solo las tiras de la mochila: salen de arriba, pasan sobre el hombro, bajan por el pecho y vuelven
    por DEBAJO DEL BRAZO (pegadas a la axila) hasta la parte de abajo de la mochila. No son tirantes."""
    rem = bpy.data.objects["remera"]
    bvh = C.arbol(rem)
    bm, bh = bmesh.new(), bmesh.new()
    for s in (-1, 1):
        pts, nrs = [], []

        def poner(origen, dir_, off=0.006):
            p, nr = C.rayo(bvh, origen, dir_)
            if p is not None:
                pts.append(p + nr * off)
                nrs.append(nr)

        pts.append(Vector((s * 0.105, espalda_y(1.42) + 0.004, 1.415)))
        nrs.append(Vector((0, 0.6, 1)))
        for y in (0.11, 0.075, 0.04, 0.0, -0.035, -0.065):          # sobre el hombro
            poner((s * 0.13, y, 2.0), (0, 0, -1), 0.004)
        for x, z in [(0.14, 1.4), (0.15, 1.36), (0.165, 1.325), (0.185, 1.295)]:   # baja por el pecho
            poner((s * x, -1.0, z), (0, 1, 0))
        for ang, z in [(58, 1.28), (75, 1.27), (92, 1.26), (110, 1.245), (128, 1.225)]:   # por la axila, debajo del brazo
            # se apoya en el tronco (no en la manga): anillo del torso de cuerpo.TRONCO
            a = math.radians(ang)
            w = float(np.interp(z, _ZS, [t[1] for t in cuerpo.TRONCO])) + 0.022
            f = float(np.interp(z, _ZS, [t[2] for t in cuerpo.TRONCO])) + 0.022
            b = float(np.interp(z, _ZS, _ESP)) + 0.022
            c = math.cos(a)
            pts.append(Vector((s * w * math.sin(a), -f * c if c > 0 else -b * c, z)))
            nrs.append(Vector((s * math.sin(a), -c, 0)))
        n0 = len(pts)
        fin = Vector((s * 0.175, espalda_y(1.06) + 0.012, 1.03))
        a = pts[-1]
        for t in (0.35, 0.7, 1.0):
            pts.append(a.lerp(fin, t))
            nrs.append(Vector((s, -0.2, 0)))
        # la hombrera acolchada es ancha y gorda arriba; la tira de abajo, angosta y fina
        n = len(pts)
        ancho = [0.05 if i < 8 else 0.04 if i < 11 else 0.028 for i in range(n)]
        grosor = [0.009 if i < 10 else 0.005 for i in range(n)]
        C.cinta(bm, pts, nrs, ancho, grosor)
        # hebilla de ajuste en el pecho
        p = pts[9]
        C.caja(bh, p + nrs[9].normalized() * 0.008, (0.036, 0.012, 0.024), nrs[9].to_track_quat("Y", "Z").to_matrix(), bisel=0.003)
    o = C.obj_de_bm("tiras", bm, "correa", col)
    bmesh_soldar(o)
    C.suavizar_sombreado(o)
    h = C.obj_de_bm("hebillas", bh, "hebilla", col)
    return [o, h]


def bmesh_soldar(o):
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.002)
    bm.to_mesh(o.data)
    bm.free()


def construir(col=None):
    col = col or bpy.context.scene.collection
    b = bolso(col)
    piezas = [b] + detalles(col, b)
    piezas += colchoneta(col, b) + tiras(col)
    gastar()
    return piezas
