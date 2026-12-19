# La cabeza de Guido (ronda 2): UNA superficie continua con el perfil y los anchos medidos en la hoja
# (frente, nariz, bigote, mentón, papada y cuello ancho), con los rasgos como relieves suaves (nada de esferas
# pegadas). Encima van las piezas: ojos con párpados, cejas, bigote, anteojos finos con cristal, orejas y pelo.
#   blender -b --python cabeza.py   -> trabajo/cabeza.blend
import math
import os
import random
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Euler, Matrix, Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import comun as C  # noqa: E402

rnd = random.Random(7)
CY = -0.003            # centro de la cabeza en profundidad
OJO_Z, OJO_X = 1.633, 0.0335
NARIZ_Z = 1.591
BOCA_Z = 1.546

# Cortes de la cabeza de abajo hacia arriba: (z, medio ancho, frente, nuca). Medidos en la hoja (frente y perfil).
CORTES = [
    (1.380, 0.100, 0.072, 0.105),
    (1.440, 0.092, 0.066, 0.106),
    (1.462, 0.090, 0.070, 0.108),
    (1.478, 0.093, 0.082, 0.110),
    (1.492, 0.094, 0.091, 0.112),
    (1.506, 0.094, 0.099, 0.113),
    (1.522, 0.094, 0.105, 0.115),
    (1.545, 0.096, 0.112, 0.117),
    (1.570, 0.103, 0.119, 0.119),
    (1.598, 0.103, 0.123, 0.121),
    (1.628, 0.098, 0.123, 0.123),
    (1.660, 0.093, 0.124, 0.123),
    (1.692, 0.086, 0.120, 0.120),
    (1.718, 0.080, 0.106, 0.110),
    (1.738, 0.064, 0.082, 0.090),
    (1.750, 0.042, 0.052, 0.060),
]
TOPE = 1.757


def suave(x, a, b):
    t = min(1.0, max(0.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def g(x, z, x0, z0, sx, sz):
    return math.exp(-((x - x0) / sx) ** 2 - ((z - z0) / sz) ** 2)


def relieve(x, z):
    """Cuánto sale (+) o se hunde (-) la piel de la cara en el punto (x, z), en metros."""
    ax = abs(x)
    h = 0.0
    # nariz: tabique que crece hacia la punta, punta de papa y aletas
    t = suave(z, NARIZ_Z - 0.004, OJO_Z + 0.012)          # 0 en la punta, 1 en el entrecejo
    h += (0.024 - 0.018 * t) * math.exp(-(x / (0.0135 - 0.004 * t)) ** 2) * suave(z, NARIZ_Z - 0.014, NARIZ_Z - 0.002) \
        * (1 - suave(z, OJO_Z + 0.004, OJO_Z + 0.022))
    h += 0.015 * g(x, z, 0, NARIZ_Z, 0.021, 0.0125)
    h += 0.0125 * g(ax, z, 0.0205, NARIZ_Z - 0.004, 0.0095, 0.0085)
    # cuencas de los ojos y arco de las cejas
    h -= 0.0125 * g(ax, z, OJO_X, OJO_Z, 0.021, 0.0125)
    h += 0.0055 * g(ax, z, 0.034, OJO_Z + 0.024, 0.03, 0.0075)
    # cachetes gordos y surco de la nariz a la boca
    h += 0.0085 * g(ax, z, 0.055, 1.575, 0.032, 0.028)
    surco_x = 0.03 + (NARIZ_Z - z) * 0.35
    h -= 0.0028 * math.exp(-((ax - surco_x) / 0.0055) ** 2) * suave(z, BOCA_Z - 0.012, BOCA_Z + 0.004) \
        * (1 - suave(z, NARIZ_Z - 0.008, NARIZ_Z + 0.004))
    # boca: labio de arriba (bajo el bigote), raya de la boca, labio de abajo, hoyo bajo el labio y pera
    h += 0.0055 * g(x, z, 0, BOCA_Z + 0.013, 0.03, 0.009)
    h -= 0.0045 * g(x, z, 0, BOCA_Z, 0.027, 0.0028)
    h += 0.0055 * g(x, z, 0, BOCA_Z - 0.0085, 0.02, 0.0055)
    h -= 0.004 * g(x, z, 0, BOCA_Z - 0.021, 0.022, 0.006)
    h += 0.022 * g(x, z, 0, 1.532, 0.062, 0.03)   # masa de la mandíbula: la cara se afina hacia la pera
    h += 0.006 * g(x, z, 0, 1.522, 0.027, 0.012)
    # mofletes que cuelgan a los costados de la pera y pliegue de la papada
    h += 0.006 * g(ax, z, 0.06, 1.528, 0.026, 0.022)
    h -= 0.005 * g(x, z, 0, 1.4985, 0.075, 0.0042)
    h += 0.006 * g(x, z, 0, 1.482, 0.07, 0.011)
    return h


def interp_cortes(z):
    zs = [c[0] for c in CORTES]
    return [float(np.interp(z, zs, [c[i] for c in CORTES])) for i in (1, 2, 3)]


def piel_cabeza(col):
    seg = 64
    zs = list(np.arange(CORTES[0][0], CORTES[-1][0] + 1e-6, 0.008))
    bm = bmesh.new()
    anillos = []
    for z in zs:
        w, f, b = interp_cortes(z)
        an = []
        for k in range(seg):
            t = 2 * math.pi * k / seg
            c, s = math.cos(t), math.sin(t)
            e = 2.0
            x = w * math.copysign(abs(c) ** (2 / e), c)
            y = (f if s < 0 else b) * math.copysign(abs(s) ** (2 / e), s)
            an.append(bm.verts.new((x, CY + y, z)))
        anillos.append(an)
    for i in range(len(anillos) - 1):
        for k in range(seg):
            bm.faces.new((anillos[i][k], anillos[i][(k + 1) % seg], anillos[i + 1][(k + 1) % seg], anillos[i + 1][k]))
    tope = bm.verts.new((0, CY + 0.004, TOPE))
    for k in range(seg):
        bm.faces.new((anillos[-1][k], anillos[-1][(k + 1) % seg], tope))
    bm.faces.new(list(reversed(anillos[0])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = C.obj_de_bm("cabeza", bm, coleccion=col)
    C.aplicar(o, "SUBSURF", levels=2)
    me = o.data
    # relieve de la cara: se empuja cada punto por su normal, solo en lo que mira hacia adelante
    normales = [v.normal.copy() for v in me.vertices]
    for v, n in zip(me.vertices, normales):
        frente = suave(-n.y, 0.15, 0.6)
        if frente > 0 and v.co.z > 1.45:
            v.co += n * relieve(v.co.x, v.co.z) * frente
    # color por vértice: piel, barba de tres días, nariz y cachetes rosados, labio, ojeras, cuero cabelludo
    attr = me.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
    me.color_attributes.active_color = attr
    me.color_attributes.render_color_index = me.color_attributes.find("Color")
    piel = Vector(C.hex_a_rgb(C.COLORES["piel"]))
    barba = Vector(C.hex_a_rgb("#6b5a52"))
    rosa = Vector(C.hex_a_rgb("#c8685a"))
    labio = Vector(C.hex_a_rgb("#b06a62"))
    ojera = Vector(C.hex_a_rgb("#a8705c"))
    pelo_c = Vector(C.hex_a_rgb(C.COLORES["pelo"]))
    for v, n in zip(me.vertices, normales):
        x, y, z = v.co.x, v.co.y - CY, v.co.z
        ax = abs(x)
        c = piel.copy()
        frente = suave(-n.y, 0.0, 0.5)
        # barba: mandíbula, papada, sobre el labio y patillas (dejando limpia la boca)
        m = (1 - suave(z, 1.56, 1.585)) * suave(z, 1.455, 1.475) * suave(-y, -0.02, 0.03)
        if BOCA_Z - 0.016 < z < BOCA_Z + 0.004:
            m *= suave(ax, 0.02, 0.04)
        m = max(m, 0.9 * g(x, z, 0, BOCA_Z + 0.016, 0.04, 0.012) * frente)
        patilla = suave(ax, 0.075, 0.09) * suave(z, 1.55, 1.59) * (1 - suave(z, 1.64, 1.66)) * suave(-y, -0.03, 0.02)
        m = max(m, patilla)
        c = c.lerp(barba, 0.5 * min(1.0, m))
        c = c.lerp(rosa, 0.7 * g(x, z, 0, NARIZ_Z, 0.021, 0.015) * frente)
        c = c.lerp(rosa, 0.4 * g(ax, z, 0.055, 1.58, 0.026, 0.02) * frente)
        c = c.lerp(labio, 0.75 * g(x, z, 0, BOCA_Z - 0.0075, 0.019, 0.0048) * frente)
        c = c.lerp(labio * 0.6, 0.8 * g(x, z, 0, BOCA_Z, 0.024, 0.0022) * frente)
        c = c.lerp(ojera, 0.5 * g(ax, z, OJO_X, OJO_Z - 0.004, 0.022, 0.014) * frente)
        if dentro_pelo(x, y, z - 0.012):
            c = pelo_c.copy()
        attr.data[v.index].color = (c.x, c.y, c.z, 1)
    o.data.materials.append(material_piel_cara())
    C.suavizar_sombreado(o)
    return o


def material_piel_cara():
    m = bpy.data.materials.get("piel_cara")
    if m:
        return m
    m = bpy.data.materials.new("piel_cara")
    m.use_nodes = True
    p = m.node_tree.nodes["Principled BSDF"]
    vc = m.node_tree.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = "Color"
    m.node_tree.links.new(vc.outputs["Color"], p.inputs["Base Color"])
    p.inputs["Roughness"].default_value = 0.72
    return m


def dentro_pelo(x, y, z):
    """Zona con pelo (raíz) sobre el cráneo. y relativo al centro de la cabeza."""
    ax = abs(x)
    if z > 1.708 + 0.004 * math.cos(x * 90):
        return True                                   # arriba, con la línea de la frente irregular
    if y > 0.035 and z > 1.565 + 0.012 * math.cos(x * 70) - 0.3 * (y - 0.035):
        return True                                   # nuca
    if ax > 0.068 and z > 1.652 and y > -0.085:
        return True                                   # sienes
    if y > -0.01 and z > 1.66:
        return True
    if ax > 0.08 and y > 0.02 and z > 1.625:
        return True                                   # detrás de las orejas
    return False


def orejas(col):
    bm = bmesh.new()
    bi = bmesh.new()
    for s in (-1, 1):
        rot = Euler((0.0, s * 0.12, s * -0.42)).to_matrix()
        c = Vector((s * 0.1, CY + 0.022, 1.613))
        C.elipsoide(bm, c, (0.0085, 0.021, 0.032), 18, 14, rot)                       # pabellón
        C.elipsoide(bm, c + Vector((s * -0.002, 0.004, -0.024)), (0.007, 0.012, 0.012), 12, 8, rot)  # lóbulo gordo
        C.elipsoide(bi, c + rot @ Vector((s * 0.0045, -0.002, 0.002)), (0.005, 0.0125, 0.021), 14, 10, rot)  # hueco
    o = C.obj_de_bm("orejas", bm, "piel", col)
    C.fundir(o, voxel=0.0022, suave=3, factor=0.5)
    oi = C.obj_de_bm("orejas_hueco", bi, "piel_sombra", col)
    C.suavizar_sombreado(oi)
    return [o, oi]


def ojos(col, bvh):
    objs = []
    for s in (-1, 1):
        # el ojo se asienta en la cuenca: se busca la piel y se mete el globo un poco para adentro
        hit = bvh.ray_cast(Vector((s * OJO_X, -1, OJO_Z)), Vector((0, 1, 0)))[0]
        R = 0.0138
        c = hit + Vector((0, R - 0.0062, 0))
        bm = bmesh.new()
        C.elipsoide(bm, c, (R, R, R), 28, 18)
        objs.append(C.obj_de_bm("ojo_blanco", bm, "ojo_blanco", col))
        C.suavizar_sombreado(objs[-1])
        # iris y pupila mirando de frente (apenas hacia abajo: mirada cansada, no perdida)
        d = Vector((0, -1, -0.06)).normalized()
        rot = Vector((0, -1, 0)).rotation_difference(d).to_matrix()
        for nombre, radio, hondo, mat in (("iris", 0.0066, 0.0006, "iris"), ("pupila", 0.003, 0.0011, "pupila")):
            bm = bmesh.new()
            C.elipsoide(bm, c + d * (R - 0.0012 + hondo), (radio, 0.0016, radio), 20, 8, rot)
            objs.append(C.obj_de_bm(nombre, bm, mat, col))
            C.suavizar_sombreado(objs[-1])
        bm = bmesh.new()
        C.elipsoide(bm, c + d * (R + 0.0006) + Vector((-0.0026, 0, 0.0026)), (0.0011, 0.0006, 0.0011), 8, 6)
        objs.append(C.obj_de_bm("brillo_ojo", bm, "ojo_blanco", col))
        # párpados: dos cáscaras de piel apenas más grandes que el ojo. El de arriba, pesado, tapa el tercio de
        # arriba del iris; el de abajo sube un poco. Dejan una abertura en forma de almendra.
        for nombre, arriba in (("parpado_sup", True), ("parpado_inf", False)):
            bm = bmesh.new()
            C.elipsoide(bm, c, (R + 0.0011, R + 0.0011, R + 0.0011), 32, 20)
            borrar = []
            for v in bm.verts:
                dx = (v.co.x - c.x) / (R + 0.001)
                if arriba:
                    borde = c.z + 0.0042 - 0.0068 * dx * dx - s * 0.0012 * dx   # caído hacia afuera
                    if v.co.z < borde:
                        borrar.append(v)
                else:
                    borde = c.z - 0.006 + 0.0048 * dx * dx
                    if v.co.z > borde:
                        borrar.append(v)
            bmesh.ops.delete(bm, geom=borrar, context="VERTS")
            o = C.obj_de_bm(nombre, bm, "parpado", col)
            C.aplicar(o, "SOLIDIFY", thickness=0.0013, offset=1)
            C.suavizar_sombreado(o)
            objs.append(o)
        # ceja gruesa, algo caída hacia afuera, pegada a la piel
        bm = bmesh.new()
        pts, rs = [], []
        for k in range(7):
            t = k / 6
            x = s * (0.011 + 0.05 * t)
            z = OJO_Z + 0.0265 + 0.005 * math.sin(t * math.pi * 0.75) - 0.0055 * t * t
            p = bvh.ray_cast(Vector((x, -1, z)), Vector((0, 1, 0)))[0]
            pts.append(p + Vector((0, -0.0012, 0)))
            rs.append((0.0072 * (1 - 0.5 * t * t) + 0.0012, 0.003))
        C.tubo(bm, pts, rs, 10)
        o = C.obj_de_bm("ceja", bm, "ceja", col)
        C.suavizar_sombreado(o)
        objs.append(o)
    return objs


def bigote(col, bvh):
    """Bigote tupido en forma de techito: arranca bajo la nariz, cae hacia los costados más allá de la boca y
    termina en puntas desparejas (mechones que bajan y se abren hacia afuera). Raya leve en el medio."""
    bm = bmesh.new()
    n = 72
    for k in range(n):
        t = -1 + 2 * (k + 0.5) / n
        at = abs(t)
        x = t * 0.05
        z_arriba = NARIZ_Z - 0.0095 - 0.006 * at ** 1.4
        largo = 0.021 + 0.004 * (1 - at) + rnd.uniform(-0.004, 0.003)
        caida = 0.02 * at ** 1.7                     # los costados caen
        raya = 1 - 0.35 * math.exp(-(t / 0.06) ** 2)  # rayita en el medio
        for capa in range(2):
            p0 = bvh.ray_cast(Vector((x, -1, z_arriba - capa * 0.004)), Vector((0, 1, 0)))[0]
            p2z = z_arriba - largo - caida - capa * 0.002
            p2 = bvh.ray_cast(Vector((x + t * 0.009 + rnd.uniform(-0.002, 0.002), -1, p2z)), Vector((0, 1, 0)))[0]
            if p0 is None or p2 is None:
                continue
            vol = (0.0105 * (1 - 0.5 * at) + 0.002) * raya - capa * 0.002
            mid = p0.lerp(p2, 0.45) + Vector((0, -vol, 0))
            C.tubo(bm, [p0 + Vector((0, -0.001, 0)), mid, p2 + Vector((0, -0.003, 0))],
                   [(0.004, 0.0035), (0.0043, 0.004), (0.0012, 0.0012)], 6)
    o = C.obj_de_bm("bigote", bm, "bigote", col)
    C.fundir(o, voxel=0.001, suave=1, factor=0.3)
    return o


def anteojos(col):
    """Redondos y FINOS, de marco oscuro, con cristal apenas visible."""
    bm = bmesh.new()
    bl = bmesh.new()
    r = 0.031
    yf = CY - 0.139
    for s in (-1, 1):
        c = Vector((s * 0.0368, yf + 0.004, OJO_Z - 0.003))
        pts = []
        for k in range(41):
            t = 2 * math.pi * k / 40
            px = math.cos(t) * r
            pts.append(c + Vector((px, s * px * 0.1, math.sin(t) * r * 0.95)))  # apenas envolventes
        C.tubo(bm, pts, [(0.0021, 0.0026)] * len(pts), 8, tapas=False)
        centro_v = bl.verts.new(c + Vector((0, 0.0004, 0)))
        aro = [bl.verts.new(p + Vector((0, 0.0004, 0))) for p in pts[:-1]]
        for k in range(len(aro)):
            bl.faces.new((centro_v, aro[k], aro[(k + 1) % len(aro)]))
        # patilla finita hasta detrás de la oreja
        C.tubo(bm, [c + Vector((s * r, r * 0.1, 0.004)), Vector((s * 0.088, CY - 0.07, OJO_Z + 0.006)),
                    Vector((s * 0.104, CY + 0.012, OJO_Z + 0.004)), Vector((s * 0.105, CY + 0.034, OJO_Z - 0.012))],
               [0.0017] * 4, 8)
        # plaqueta de la nariz
        C.elipsoide(bm, c + Vector((s * -0.024, 0.009, -0.014)), (0.0022, 0.003, 0.005), 8, 6)
    C.tubo(bm, [Vector((-0.007, yf + 0.0035, OJO_Z + 0.004)), Vector((0, yf + 0.002, OJO_Z + 0.0065)),
                Vector((0.007, yf + 0.0035, OJO_Z + 0.004))], [0.0021] * 3, 8)
    o = C.obj_de_bm("anteojos", bm, "montura", col)
    C.suavizar_sombreado(o)
    ol = C.obj_de_bm("anteojos_cristal", bl, coleccion=col)
    m = bpy.data.materials.get("cristal")
    if not m:
        m = bpy.data.materials.new("cristal")
        m.use_nodes = True
        p = m.node_tree.nodes["Principled BSDF"]
        p.inputs["Base Color"].default_value = (0.75, 0.85, 0.9, 1)
        p.inputs["Alpha"].default_value = 0.14
        p.inputs["Roughness"].default_value = 0.05
        try:
            m.surface_render_method = "BLENDED"
        except AttributeError:
            m.blend_method = "BLEND"
    ol.data.materials.append(m)
    return [o, ol]


def pelo(col, bvh):
    """Pelo ondulado y tupido (ronda 3): una base de volumen pegada al cráneo y encima mechones gruesos
    que salen de la coronilla, siguen la cabeza y enrulan la punta hacia afuera (sienes, orejas, nuca, frente)."""
    centro = Vector((0, CY, 1.63))
    coronilla = Vector((0.0, CY + 0.035, 1.757))

    def sobre(p, off):
        d = (Vector(p) - centro).normalized()
        hit = bvh.ray_cast(centro + d * 0.5, -d)
        if hit[0] is None:
            return None, None
        return hit[0] + hit[1] * off, hit[1]

    def en_zona(q):
        return dentro_pelo(q.x, q.y - CY, q.z)

    bm = bmesh.new()
    # 1) base: bolitas apoyadas en toda la zona con pelo (le da cuerpo y tapa huecos)
    semillas = []
    n = 900
    oro = math.pi * (3 - math.sqrt(5))
    for i in range(n):
        zz = 1 - 2 * (i + 0.5) / n
        r = math.sqrt(1 - zz * zz)
        d = Vector((math.cos(oro * i) * r, math.sin(oro * i) * r, zz))
        q, nr = sobre(centro + d, 0.0)
        if q is None or not en_zona(q):
            continue
        semillas.append((q, nr))
        arriba = max(0.0, nr.z)
        C.elipsoide(bm, q + nr * (0.008 + 0.012 * arriba), (0.02, 0.02, 0.02), 10, 7)
    # 2) mechones gruesos con la punta enrulada
    rnd.shuffle(semillas)
    for q0, n0 in semillas[:150]:
        rel = q0 - coronilla
        flujo = rel - n0 * rel.dot(n0)
        if flujo.length < 0.015:
            flujo = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), 0))
            flujo -= n0 * flujo.dot(n0)
        flujo.normalize()
        frente = q0.y - CY < -0.05
        if frente:   # flequillo: barre hacia un costado
            flujo = (flujo + Vector((0.6 if q0.x > -0.01 else -0.6, 0, 0))).normalized()
        largo = rnd.uniform(0.045, 0.075) if not frente else rnd.uniform(0.03, 0.045)
        grosor = rnd.uniform(0.8, 1.2)
        rulo = rnd.uniform(1.6, 2.6) * rnd.choice((1, 1, -1))
        pasos = 9
        pts, rads = [], []
        p, nr, d = q0, n0, flujo
        for k in range(pasos):
            t = k / (pasos - 1)
            if k > 0:
                cand = p + d * (largo / (pasos - 1))
                qq, nn = sobre(cand, 0.0)
                if qq is None:
                    break
                fuera = not en_zona(qq)
                if fuera or (frente and qq.z < 1.69):
                    # se terminó la zona con pelo: la punta se dobla hacia afuera y no sigue bajando
                    pts.append(p + nr * 0.024 + d * 0.012)
                    rads.append((0.006 * grosor, 0.004))
                    pts.append(p + nr * 0.03 + d * 0.004 + d.cross(nr) * 0.006 * rulo / 2)
                    rads.append((0.0025, 0.002))
                    break
                p, nr = qq, nn
                d = (d - nr * d.dot(nr)).normalized()
            alto = 0.018 + 0.012 * math.sin(t * math.pi * 0.8)
            punta = max(0.0, (t - 0.55) / 0.45)
            # la punta se despega y se enrula: sube por la normal y gira sobre sí misma
            curva = nr * (0.022 * punta ** 1.5) + d.cross(nr) * (0.012 * math.sin(punta * rulo))
            pts.append(p + nr * alto + curva)
            ancho = (0.02 * (1 - 0.7 * t) + 0.003) * grosor
            rads.append((ancho, ancho * 0.5))
        if len(pts) >= 4:
            C.tubo(bm, pts, rads, 8)
    # 3) patillas cortas delante de la oreja
    for s in (-1, 1):
        pts = []
        for zz in (1.665, 1.64, 1.615, 1.598):
            q, _ = sobre(Vector((s * 0.2, CY - 0.045, zz)), 0.004)
            if q is not None:
                pts.append(q)
        if len(pts) >= 3:
            C.tubo(bm, pts, [(0.012, 0.005), (0.011, 0.005), (0.008, 0.004), (0.003, 0.002)][:len(pts)], 8)
    o = C.obj_de_bm("pelo", bm, coleccion=col)
    C.fundir(o, voxel=0.0024, suave=3, factor=0.45)
    o.data.materials.append(C.material("pelo"))
    return o


def construir(col=None):
    col = col or bpy.context.scene.collection
    cab = piel_cabeza(col)
    dg = bpy.context.evaluated_depsgraph_get()
    dg.update()
    bvh = BVHTree.FromObject(cab, dg)
    return [cab] + orejas(col) + ojos(col, bvh) + [bigote(col, bvh)] + anteojos(col) + [pelo(col, bvh)]


if __name__ == "__main__":
    C.limpiar()
    construir()
    salida = os.path.join(os.path.dirname(os.path.abspath(__file__)), "trabajo", "cabeza.blend")
    bpy.ops.wm.save_as_mainfile(filepath=salida)
    print("guardado", salida)
