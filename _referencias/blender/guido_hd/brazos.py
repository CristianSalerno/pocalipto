# BRAZOS DE GUIDO (P3-90): un solo brazo (antebrazo + mano) para la tercera y la primera persona.
#   blender -b --python brazos.py -- <repo del juego> [--fotos]
#
# Qué hace:
#  1) El antebrazo con las MISMAS medidas del Guido HD (cuerpo.py: tubo del codo a la muñeca) y la mano WebXR
#     (Amazon, MIT; ya en CREDITOS.md) engordada igual que en manos.py (x1,22, dedos de salchicha), cosida
#     al antebrazo sin escalón, con uñas, el reloj del Guido HD (izquierda) y el tatuaje "mamá" (izquierda).
#  2) Un esqueleto propio con nombres en español: Antebrazo > Muneca > Pulgar0-2 / Indice0-3 / Medio0-3 /
#     Anular0-3 / Menique0-3 (0 = metacarpo, 1-3 = falanges). Cada hueso tiene su eje X = eje de doblar
#     (girar +X cierra el dedo hacia la palma).
#  3) Poses con nombre. Las de agarrar se CALCULAN: el objeto (cilindro, caja redondeada) se pone en la palma
#     y los dedos se van cerrando juntos hasta tocarlo (cada falange se frena al tocar). Así los dedos rodean
#     el objeto sin flotar ni atravesarlo. Cada pose guarda su punto de agarre (dónde y cómo va el objeto).
#  4) Formas "Delgado" y "Fuerte" con el mismo campo que el Guido HD (formas.py), así el brazo engorda igual.
#  5) Exporta assets/personaje/brazos_guido/brazos_guido.glb y scripts/3d/brazos_guido_datos.gd.
#     Con --fotos, renderiza cada pose con su objeto en _capturas_manos/blender/.
#
# Espacio: el del Guido HD ya girado y escalado (exportar_juego.py: x1,08 y 180 grados), así en tercera
# persona el brazo nuevo cae justo donde estaba el viejo.
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Quaternion, Vector, kdtree
from mathutils.bvhtree import BVHTree

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import comun as C  # noqa: E402
import cuerpo as K  # noqa: E402
import formas as FM  # noqa: E402

REPO = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv and len(sys.argv) > sys.argv.index("--") + 1 \
    and not sys.argv[sys.argv.index("--") + 1].startswith("--") else os.path.abspath(os.path.join(AQUI, "..", "..", ".."))
FOTOS = "--fotos" in sys.argv
XR = os.path.join(AQUI, "..", "mano_xr_%s.glb")
ESCALA_MANO = 1.22    # como manos.py: manos grandes
GORDURA = 0.0036      # metros (antes de escalar) que se infla la piel: dedos de salchicha
CORTE = 0.065         # el antebrazo se corta a esta distancia de la muñeca y se cose a la mano
TRIS_MANO = 3000      # triángulos de cada mano (sin el antebrazo)
MJ = Matrix.Scale(1.08, 4) @ Matrix.Rotation(math.pi, 4, "Z")   # igual que exportar_juego.py

DEDOS = {"Indice": "index-finger", "Medio": "middle-finger", "Anular": "ring-finger", "Menique": "pinky-finger"}
GRUPO_XR = {"wrist": "Muneca", "thumb-metacarpal": "Pulgar0", "thumb-phalanx-proximal": "Pulgar1",
            "thumb-phalanx-distal": "Pulgar2", "thumb-tip": "Pulgar2"}
for _es, _xr in DEDOS.items():
    GRUPO_XR.update({_xr + "-metacarpal": _es + "0", _xr + "-phalanx-proximal": _es + "1",
                     _xr + "-phalanx-intermediate": _es + "2", _xr + "-phalanx-distal": _es + "3",
                     _xr + "-tip": _es + "3"})
HUESOS = ["Antebrazo", "Muneca", "Pulgar0", "Pulgar1", "Pulgar2"]
for _es in DEDOS:
    HUESOS += [_es + "0", _es + "1", _es + "2", _es + "3"]


def T(v):
    return (MJ @ Vector(v).to_4d()).to_3d()


def suave(a, b, x):
    u = max(0.0, min(1.0, (x - a) / (b - a)))
    return u * u * (3 - 2 * u)


# ------------------------------------------------------------------ materiales
def material(nombre, color, rug=0.8, metal=0.0, vc=False):
    m = bpy.data.materials.get(nombre)
    if m:
        return m
    m = bpy.data.materials.new(nombre)
    m.use_nodes = True
    p = m.node_tree.nodes["Principled BSDF"]
    p.inputs["Base Color"].default_value = (*C.hex_a_rgb(color), 1)
    p.inputs["Roughness"].default_value = rug
    p.inputs["Metallic"].default_value = metal
    if vc:
        a = m.node_tree.nodes.new("ShaderNodeVertexColor")
        a.layer_name = "Color"
        m.node_tree.links.new(a.outputs["Color"], p.inputs["Base Color"])
    m.diffuse_color = (*C.hex_a_rgb(color), 1)
    return m


def MAT():
    return {
        "piel": material("piel_mano_vc", C.COLORES["piel"], 0.6, vc=True),
        "una": material("una", C.COLORES["una"], 0.35),
        "reloj": material("reloj", C.COLORES["reloj"], 0.5),
        "reloj_pantalla": material("reloj_pantalla", C.COLORES["reloj_pantalla"], 0.25),
        "tatuaje": material("tatuaje", "#944d45", 0.6),
    }


# ------------------------------------------------------------------ la mano WebXR, en el sitio del Guido HD
def mano_xr(lado, muneca, codo):
    """Importa la mano WebXR (sin pose: la de reposo, abierta), la engorda como manos.py y la pone en la
    muñeca del Guido HD (cuerpo.py, antes de girar). Devuelve (malla, cabezas de los huesos, normal de la palma,
    datos de las uñas)."""
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=XR % ("right" if lado == "Der" else "left"))
    nuevos = [o for o in bpy.data.objects if o not in antes]
    arm = [o for o in nuevos if o.type == "ARMATURE"][0]
    malla = max([o for o in nuevos if o.type == "MESH"], key=lambda o: len(o.data.vertices))
    cab = {b.name: arm.matrix_world @ b.head_local for b in arm.data.bones}
    mw = malla.matrix_world.copy()
    for m in list(malla.modifiers):
        malla.modifiers.remove(m)
    malla.parent = None
    malla.data.transform(mw)
    malla.matrix_world = Matrix()
    for o in nuevos:
        if o is not malla:
            bpy.data.objects.remove(o)
    malla.name = "mano_" + lado
    N = Vector((-1, 0, 0)) if lado == "Der" else Vector((1, 0, 0))   # hacia donde mira la palma (manos.py)
    eje_m = (cab["wrist"] - cab["middle-finger-phalanx-proximal"]).normalized()
    me = malla.data
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.00005)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.normal_update()
    zmax = max(v.co.dot(eje_m) for v in bm.verts)
    tapa = [f for f in bm.faces if f.normal.dot(eje_m) > 0.55 and f.calc_center_median().dot(eje_m) > zmax - 0.02]
    bmesh.ops.delete(bm, geom=tapa, context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bm.normal_update()
    for v in bm.verts:   # engordar, menos en la boca de la muñeca (para coser parejo)
        k = min(1.0, max(0.0, (zmax - v.co.dot(eje_m)) / 0.03))
        v.co += v.normal * GORDURA * (0.4 + 0.6 * k)
    bm.to_mesh(me)
    bm.free()
    # más suave y después aliviado (como el Guido HD: subdividir y quitar triángulos)
    C.aplicar(malla, "SUBSURF", levels=1)
    tris = sum(len(p.vertices) - 2 for p in me.polygons)
    if tris > TRIS_MANO:
        C.aplicar(malla, "DECIMATE", ratio=TRIS_MANO / tris)
    # uñas (como manos.py, en reposo): plaquitas curvas en el dorso de la última falange
    unas = []
    for d in ("thumb", "index-finger", "middle-finger", "ring-finger", "pinky-finger"):
        punta, atras = cab[d + "-tip"], cab[d + "-phalanx-distal"]
        dirf = (punta - atras).normalized()
        if d == "thumb":
            dorso = dirf.cross(N) if lado == "Der" else N.cross(dirf)
        else:
            dorso = -N
        dorso = (dorso - dirf * dorso.dot(dirf)).normalized()
        ancho = 0.0115 if d == "thumb" else (0.0095 if d != "pinky-finger" else 0.008)
        unas.append((d, punta - dirf * 0.008 + dorso * (0.0052 + GORDURA), dirf, dorso, ancho))
    # a la muñeca del Guido HD (igual que manos.mano_relajada)
    eje = (muneca - codo).normalized()
    giro = Matrix.Rotation(math.pi, 4, "Z")
    alinear = Vector((0, 0, -1)).rotation_difference(eje).to_matrix().to_4x4()
    s = 1 if lado == "Izq" else -1
    torcer = Matrix.Rotation(math.radians(-18 * s), 4, "Z")
    Mh = Matrix.Translation(muneca) @ alinear @ torcer @ giro @ Matrix.Scale(ESCALA_MANO, 4)
    Tm = Mh @ Matrix.Translation(-cab["wrist"])
    me.transform(Tm)
    cab = {k: Tm @ v for k, v in cab.items()}
    N = (Tm.to_3x3() @ N).normalized()
    R3 = Tm.to_3x3().normalized()
    unas = [(d, Tm @ c, (R3 @ df).normalized(), (R3 @ do).normalized(), an * ESCALA_MANO) for d, c, df, do, an in unas]
    return malla, cab, N, unas


def coser(bm, muneca, codo):
    """Cose el borde del antebrazo con la boca de la mano (los dos ya están en bm). Copia de manos.coser."""
    eje = (codo - muneca).normalized()
    bm.verts.ensure_lookup_table()
    bv = [v for v in bm.verts if v.is_boundary and (v.co - muneca).length < 0.13]
    u = eje.orthogonal().normalized()
    w = eje.cross(u)

    def ordenar(vs):
        c = sum((v.co for v in vs), Vector()) / len(vs)
        return sorted(((math.atan2((v.co - c).dot(w), (v.co - c).dot(u)), v) for v in vs), key=lambda t: t[0]), c
    A, ca = ordenar([v for v in bv if (v.co - muneca).dot(eje) > CORTE - 0.02])
    Bh, cb = ordenar([v for v in bv if (v.co - muneca).dot(eje) <= CORTE - 0.02])
    anillos = [A]
    for t in (0.34, 0.67):
        an = []
        for k in range(28):
            ang = -math.pi + 2 * math.pi * (k + 0.5) / 28

            def radio(lst, c):
                mejor = min(lst, key=lambda q: abs(math.atan2(math.sin(q[0] - ang), math.cos(q[0] - ang))))
                d = mejor[1].co - c
                return (d - eje * d.dot(eje)).length
            ra, rb = radio(A, ca), radio(Bh, cb)
            r = ra + (rb - ra) * (t * t * (3 - 2 * t))
            c = ca.lerp(cb, t)
            an.append((ang, bm.verts.new(c + (u * math.cos(ang) + w * math.sin(ang)) * r)))
        anillos.append(an)
    anillos.append(Bh)

    def cremallera(X, Y):
        i = j = 0
        nx, ny = len(X), len(Y)
        while i < nx or j < ny:
            ax = X[(i + 1) % nx][0] + (2 * math.pi if i + 1 >= nx else 0)
            ay = Y[(j + 1) % ny][0] + (2 * math.pi if j + 1 >= ny else 0)
            if j >= ny or (i < nx and ax <= ay):
                tri = (X[i % nx][1], X[(i + 1) % nx][1], Y[j % ny][1])
                i += 1
            else:
                tri = (X[i % nx][1], Y[(j + 1) % ny][1], Y[j % ny][1])
                j += 1
            if len(set(tri)) == 3:
                try:
                    bm.faces.new(tri)
                except ValueError:
                    pass
    for k in range(len(anillos) - 1):
        cremallera(anillos[k], anillos[k + 1])
    bm.verts.ensure_lookup_table()
    zona = [v for v in bm.verts if -0.012 < (v.co - muneca).dot(eje) < CORTE + 0.035 and (v.co - muneca).length < 0.14]
    for _ in range(12):
        bmesh.ops.smooth_vert(bm, verts=zona, factor=0.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)


# ------------------------------------------------------------------ un brazo entero
class Brazo:
    def __init__(self, lado):
        self.lado = lado
        s = 1 if lado == "Izq" else -1
        muneca, codo = K.espejar(K.MUNECA, s), K.espejar(K.CODO, s)
        mano, cab, N, unas = mano_xr(lado, muneca, codo)
        eje_c = (codo - muneca).normalized()   # de la muñeca al codo
        # --- antebrazo: el mismo tubo que cuerpo.piel (radios iguales), con el codo redondeado ---
        ts = (0, 0.15, 0.3, 0.45, 0.6, 0.75, 0.88, 1.0)
        rs = [0.067, 0.075, 0.075, 0.07, 0.061, 0.05, 0.043, 0.039]
        pts = [codo + eje_c * 0.062, codo + eje_c * 0.05, codo + eje_c * 0.032] + [codo.lerp(muneca, t) for t in ts]
        rad = [0.022, 0.045, 0.062] + rs
        bm = bmesh.new()
        C.tubo(bm, pts, rad, 22, tapas=False)
        bm.verts.ensure_lookup_table()
        # tapa del codo (un abanico al centro, la punta redondeada)
        borde = [v for v in bm.verts if v.is_boundary and (v.co - pts[0]).length < 0.03]
        centro = bm.verts.new(codo + eje_c * 0.067)
        borde.sort(key=lambda v: math.atan2((v.co - pts[0]).dot(eje_c.orthogonal().cross(eje_c)),
                                            (v.co - pts[0]).dot(eje_c.orthogonal())))
        for i in range(len(borde)):
            try:
                bm.faces.new((borde[i], borde[(i + 1) % len(borde)], centro))
            except ValueError:
                pass
        # el antebrazo se corta cerca de la muñeca y se mete la mano
        corte = muneca + eje_c * CORTE
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if (v.co - corte).dot(eje_c) < 0], context="VERTS")
        n_antebrazo = len(bm.verts)
        bm.from_mesh(mano.data)
        for capa in list(bm.verts.layers.deform.values()):   # los pesos se ponen después (_pesos)
            bm.verts.layers.deform.remove(capa)
        coser(bm, muneca, codo)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        piel = C.obj_de_bm("piel_" + lado, bm)
        del n_antebrazo
        C.suavizar_sombreado(piel)
        # --- uñas ---
        bu = bmesh.new()
        self.una_de = []
        for d, c, dirf, dorso, ancho in unas:
            lado_v = dirf.cross(dorso).normalized()
            rot = Matrix((lado_v, dirf, dorso)).transposed()
            antes = len(bu.verts)
            C.elipsoide(bu, c, (ancho * 0.5, 0.0062 * ESCALA_MANO, 0.0014 * ESCALA_MANO), 12, 6, rot)
            self.una_de += [GRUPO_XR[d + "-phalanx-distal"]] * (len(bu.verts) - antes)
        unas_o = C.obj_de_bm("unas_" + lado, bu)
        C.suavizar_sombreado(unas_o)
        piezas = [piel, unas_o]
        reloj = []
        if lado == "Izq":   # el reloj del Guido HD (cuerpo.reloj), idéntico
            reloj = K.reloj(bpy.context.scene.collection)
            piezas += reloj
        # --- todo al espacio del juego (x1,08 y girado) ---
        for o in piezas + [mano]:
            o.data.transform(MJ)
        self.cab = {k: T(v) for k, v in cab.items()}
        self.N = (MJ.to_3x3() @ N).normalized()
        self.codo, self.muneca = T(codo), T(muneca)
        self.eje_c = (self.codo - self.muneca).normalized()
        self.piel, self.unas, self.reloj, self.mano_xr = piel, unas_o, reloj, mano
        self._pesos()
        self._color_piel()
        self.tatuaje = self._tatuaje() if lado == "Izq" else None
        self._juntar()
        self._esqueleto()
        self._formas()

    # pesos: el antebrazo al hueso Antebrazo (y a la Muneca cerca de la mano); la mano, los de WebXR
    def _pesos(self):
        xr = self.mano_xr
        nombres = {g.index: g.name for g in xr.vertex_groups}
        kd = kdtree.KDTree(len(xr.data.vertices))
        for v in xr.data.vertices:
            kd.insert(v.co, v.index)
        kd.balance()
        pesos_xr = []
        for v in xr.data.vertices:
            w = {}
            for g in v.groups:
                n = GRUPO_XR.get(nombres[g.group])
                if n and g.weight > 0.001:
                    w[n] = w.get(n, 0.0) + g.weight
            pesos_xr.append(w)
        self.pesos = {}
        for v in self.piel.data.vertices:
            x = (v.co - self.muneca).dot(self.eje_c)   # >0 hacia el codo
            co, i, dist = kd.find(v.co)
            if dist < 0.0015 and x < CORTE * 1.08 - 0.02 and pesos_xr[i]:
                w = dict(pesos_xr[i])
            else:
                a = suave(0.0, 0.055, x)
                w = {"Antebrazo": a, "Muneca": 1.0 - a}
            t = sum(w.values()) or 1.0
            self.pesos[v.index] = {k: vv / t for k, vv in w.items() if vv / t > 0.01}
        bpy.data.objects.remove(xr)

    def _color_piel(self):
        """Tonos pintados en la piel (se tiñen con el color elegido): nudillos y yemas más rojizos,
        palma más clara, codo un poco más oscuro, uñas con su lecho rosado."""
        me = self.piel.data
        at = me.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
        base = Vector(C.hex_a_rgb(C.COLORES["piel"]))
        rojo = Vector(C.hex_a_rgb("#d98f78"))
        claro = Vector(C.hex_a_rgb("#ecbca0"))
        osc = Vector(C.hex_a_rgb("#c9937a"))
        nudillos = [self.cab[DEDOS[d] + "-phalanx-proximal"] for d in DEDOS] + \
                   [self.cab[DEDOS[d] + "-phalanx-intermediate"] for d in DEDOS] + [self.cab["thumb-phalanx-distal"]]
        yemas = [self.cab[DEDOS[d] + "-tip"] for d in DEDOS] + [self.cab["thumb-tip"]]
        for v in me.vertices:
            p, n = v.co, v.normal
            col = base.copy()
            dorso = max(0.0, -n.dot(self.N))
            palma = max(0.0, n.dot(self.N))
            for q in nudillos:
                d = (p - q).length
                col = col.lerp(rojo, 0.55 * dorso * max(0.0, 1 - d / 0.016))
            for q in yemas:
                col = col.lerp(rojo, 0.45 * max(0.0, 1 - (p - q).length / 0.02))
            x = (p - self.muneca).dot(self.eje_c)
            if x < 0:
                col = col.lerp(claro, 0.35 * palma)
            col = col.lerp(osc, 0.4 * suave(0.2, 0.27, x))
            at.data[v.index].color = (*col, 1.0)
        me.color_attributes.active_color = at

    def _tatuaje(self):
        """El tatuaje "mamá": una copia de las caras del antebrazo izquierdo, despegada 0,6 mm, con UV plana
        (como la estampa del Guido HD). En el lado del pulgar y el dorso, a 10 cm de la muñeca: se ve
        colgando (tercera persona) y en la cara cuando se levanta el brazo (primera persona).
        La imagen (assets/personaje/tatuaje_mama.svg) la pone el juego; lo de fuera de la imagen es transparente."""
        eje = self.eje_c
        # lado del pulgar + dorso, perpendicular al antebrazo
        pulgar = (self.cab["thumb-metacarpal"] - self.muneca)
        pulgar = (pulgar - eje * pulgar.dot(eje)).normalized()
        dorso = -self.N
        dorso = (dorso - eje * dorso.dot(eje)).normalized()
        n0 = (pulgar * 0.55 + dorso * 0.45).normalized()
        arriba = -eje                    # lo de arriba de la imagen, hacia la mano (se lee al levantar el brazo)
        derecha = arriba.cross(n0)
        c0 = self.muneca + eje * 0.105
        # sobre la piel: el punto del antebrazo en la dirección n0
        bvh = BVHTree.FromObject(self.piel, bpy.context.evaluated_depsgraph_get())
        hit = bvh.ray_cast(c0 + n0 * 0.2, -n0)
        c = hit[0] if hit[0] is not None else c0 + n0 * 0.06
        ancho, alto = 0.058, 0.051
        bm = bmesh.new()
        bm.from_mesh(self.piel.data)
        bm.normal_update()
        uv_de = {}
        quedan = set()
        for f in bm.faces:
            if f.normal.dot(n0) < 0.2:
                continue
            ok = False
            for v in f.verts:
                d = v.co - c
                u, w = d.dot(derecha) / ancho + 0.5, d.dot(arriba) / alto + 0.5
                if -0.15 < u < 1.15 and -0.15 < w < 1.15 and abs(d.dot(n0)) < 0.03:
                    ok = True
            if ok:
                quedan.add(f)
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f not in quedan], context="FACES")
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
        # la misma capa UV que la piel (copiada con from_mesh): al juntar, Blender une las capas por nombre
        uv = bm.loops.layers.uv.active or bm.loops.layers.uv.new("UV")
        for v in bm.verts:
            v.co += v.normal * 0.0006
        for f in bm.faces:
            for lp in f.loops:
                d = lp.vert.co - c
                lp[uv].uv = (d.dot(derecha) / ancho + 0.5, d.dot(arriba) / alto + 0.5)
        o = C.obj_de_bm("tatuaje_" + self.lado, bm)
        C.suavizar_sombreado(o)
        return o

    def _juntar(self):
        mats = MAT()
        partes = [(self.piel, "piel"), (self.unas, "una")]
        if self.reloj:
            partes += [(self.reloj[0], "reloj"), (self.reloj[1], "reloj_pantalla")]
        if self.tatuaje:
            partes.append((self.tatuaje, "tatuaje"))
        # pesos de cada pieza
        for o, clave in partes:
            gr = {h: o.vertex_groups.new(name=h) for h in HUESOS}
            for v in o.data.vertices:
                if o is self.piel:
                    w = self.pesos[v.index]
                elif o is self.unas:
                    w = {self.una_de[v.index]: 1.0}
                else:
                    w = {"Antebrazo": 1.0}
                for h, x in w.items():
                    gr[h].add([v.index], x, "REPLACE")
            o.data.materials.clear()
            o.data.materials.append(mats[clave])
            if o.data.color_attributes.get("Color") is None:   # que todas las piezas lleven color (blanco)
                a = o.data.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
                for d in a.data:
                    d.color = (1, 1, 1, 1)
            if not o.data.uv_layers:
                o.data.uv_layers.new(name="UV")
        objs = [o for o, _ in partes]
        with bpy.context.temp_override(object=self.piel, active_object=self.piel, selected_objects=objs,
                                       selected_editable_objects=objs):
            bpy.ops.object.join()
        self.malla = self.piel
        self.malla.name = "Brazo" + self.lado
        self.malla.data.name = "Brazo" + self.lado
        ca = self.malla.data.color_attributes
        ca.active_color = ca["Color"]
        ca.render_color_index = ca.find("Color")

    def _esqueleto(self):
        cab = self.cab
        d = bpy.data.armatures.new("Esqueleto" + self.lado)
        arm = bpy.data.objects.new("Esqueleto" + self.lado, d)
        bpy.context.scene.collection.objects.link(arm)
        bpy.context.view_layer.objects.active = arm
        bpy.ops.object.mode_set(mode="EDIT")

        def hueso(nombre, cabeza, cola, padre):
            b = d.edit_bones.new(nombre)
            b.head, b.tail = cabeza, cola
            b.align_roll(self.N)   # eje Z del hueso = hacia donde mira la palma: girar +X cierra
            if padre:
                b.parent = d.edit_bones[padre]
                b.use_connect = False
            return b
        hueso("Antebrazo", self.codo, cab["wrist"], None)
        hueso("Muneca", cab["wrist"], cab["middle-finger-phalanx-proximal"], "Antebrazo")
        hueso("Pulgar0", cab["thumb-metacarpal"], cab["thumb-phalanx-proximal"], "Muneca")
        hueso("Pulgar1", cab["thumb-phalanx-proximal"], cab["thumb-phalanx-distal"], "Pulgar0")
        hueso("Pulgar2", cab["thumb-phalanx-distal"], cab["thumb-tip"], "Pulgar1")
        for es, xr in DEDOS.items():
            hueso(es + "0", cab[xr + "-metacarpal"], cab[xr + "-phalanx-proximal"], "Muneca")
            hueso(es + "1", cab[xr + "-phalanx-proximal"], cab[xr + "-phalanx-intermediate"], es + "0")
            hueso(es + "2", cab[xr + "-phalanx-intermediate"], cab[xr + "-phalanx-distal"], es + "1")
            hueso(es + "3", cab[xr + "-phalanx-distal"], cab[xr + "-tip"], es + "2")
        bpy.ops.object.mode_set(mode="OBJECT")
        mod = self.malla.modifiers.new("Esqueleto", "ARMATURE")
        mod.object = arm
        self.malla.parent = arm
        arm.name = "Brazo" + self.lado   # el nodo del glb (Skeleton3D queda dentro)
        self.arm = arm

    def _formas(self):
        """Delgado y Fuerte: el mismo campo radial del brazo que formas.py usa en el Guido HD."""
        s = 1 if self.lado == "Izq" else -1
        linea = [T(K.espejar(K.HOMBRO, s)), self.codo, self.muneca,
                 self.muneca + (self.muneca - self.codo).normalized() * 0.17]
        o = self.malla
        o.shape_key_add(name="Basis", from_mix=False)
        for clave, tabla in (("Delgado", FM.D), ("Fuerte", FM.F)):
            sk = o.shape_key_add(name=clave, from_mix=False)
            for v in o.data.vertices:
                sk.data[v.index].co = FM.radial(v.co, linea, tabla["brazo"])


# ------------------------------------------------------------------ esqueleto en Python (para las poses)
class Esq:
    """Cinemática directa del esqueleto de un brazo: rotaciones locales q[h] sobre el reposo."""

    def __init__(self, brazo):
        arm = brazo.arm
        self.b = brazo
        self.rest = {x.name: x.matrix_local.copy() for x in arm.data.bones}
        self.padre = {x.name: (x.parent.name if x.parent else None) for x in arm.data.bones}
        self.loc = {n: (self.rest[p].inverted() @ self.rest[n]) if p else self.rest[n] for n, p in self.padre.items()}
        self.largo = {x.name: x.length for x in arm.data.bones}
        self.orden = HUESOS
        self.q = {n: Quaternion() for n in HUESOS}
        self.radio = self._radios()
        # signos: +1 si girar +Z acerca el dedo al meñique (abrir/cerrar en el plano de la palma)
        m = self.fk()
        hacia_menique = (m["Menique1"].translation - m["Indice1"].translation).normalized()
        y = m["Medio1"].to_3x3() @ Vector((0, 1, 0))
        z = m["Medio1"].to_3x3() @ Vector((0, 0, 1))
        self.s_sep = 1.0 if (Quaternion(z, 0.1) @ y).dot(hacia_menique) > y.dot(hacia_menique) else -1.0
        # pulgar: +1 si girar +Z lo acerca al índice; +1 si girar +X lo pone delante de la palma
        def punta_pulgar():
            mm = self.fk()
            return mm["Pulgar2"] @ Vector((0, self.largo["Pulgar2"], 0))
        p0 = punta_pulgar()
        indice = m["Indice1"].translation
        self.q["Pulgar0"] = Quaternion((0, 0, 1), 0.1)
        self.s_cerrar = 1.0 if (punta_pulgar() - indice).length < (p0 - indice).length else -1.0
        self.q["Pulgar0"] = Quaternion((1, 0, 0), 0.1)
        self.s_palma = 1.0 if (punta_pulgar() - p0).dot(brazo.N) > 0 else -1.0
        # doblar las falanges del pulgar (ya opuesto): +1 si girar +X acerca la yema al centro de la palma
        self.q["Pulgar0"] = Quaternion((0, 0, 1), math.radians(30 * self.s_cerrar)) @ \
            Quaternion((1, 0, 0), math.radians(55 * self.s_palma))
        Kn = sum((m[d + "1"].translation for d in DEDOS), Vector()) / 4
        diana = m["Muneca"].translation.lerp(Kn, 0.7) + brazo.N * 0.03
        p0 = punta_pulgar()
        self.q["Pulgar1"] = Quaternion((1, 0, 0), 0.2)
        self.s_flex = 1.0 if (punta_pulgar() - diana).length < (p0 - diana).length else -1.0
        self.q["Pulgar0"] = Quaternion()
        self.q["Pulgar1"] = Quaternion()
        print("SIGNOS", brazo.lado, self.s_sep, self.s_cerrar, self.s_palma, self.s_flex)

    def _radios(self):
        """Grosor de cada falange medido en la malla (mediana de la distancia de sus vértices al hueso)."""
        o = self.b.malla
        nombres = {g.index: g.name for g in o.vertex_groups}
        dist = {h: [] for h in HUESOS}
        for v in o.data.vertices:
            for g in v.groups:
                h = nombres[g.group]
                if g.weight > 0.6 and h in self.rest:
                    a = self.rest[h].translation
                    bb = self.rest[h] @ Vector((0, self.largo[h], 0))
                    ab = bb - a
                    t = max(0.0, min(1.0, (v.co - a).dot(ab) / ab.length_squared))
                    dist[h].append((v.co - (a + ab * t)).length)
        r = {}
        for h, l in dist.items():
            l.sort()
            r[h] = l[len(l) // 2] if l else 0.009
        return r

    def fk(self):
        M = {}
        for n in self.orden:
            p = self.padre[n]
            base = (M[p] @ self.loc[n]) if p else self.rest[n]
            M[n] = base @ self.q[n].to_matrix().to_4x4()
        return M

    def puntos(self, n, M, k=5, desde=0.0):
        return [M[n] @ Vector((0, self.largo[n] * (desde + (1 - desde) * i / (k - 1)), 0)) for i in range(k)]

    def marco_mano(self):
        """Ejes de la mano en reposo: t hacia el pulgar, f hacia los dedos, n hacia afuera de la palma; y el
        punto de la palma (sobre la piel)."""
        M = self.fk()
        W = M["Muneca"].translation
        Kn = sum((M[d + "1"].translation for d in DEDOS), Vector()) / 4
        n = self.b.N
        f = Kn - W
        f = (f - n * f.dot(n)).normalized()
        t = f.cross(n)
        if (M["Pulgar0"].translation - W).dot(t) < 0:
            t = -t
        dentro = W.lerp(Kn, 0.62)
        bvh = BVHTree.FromObject(self.b.malla, bpy.context.evaluated_depsgraph_get())
        hit = bvh.ray_cast(dentro, n)
        palma = hit[0] if hit[0] is not None else dentro + n * 0.018
        return t, f, n, palma, W, Kn

    def girar(self, h, eje, grados):
        self.q[h] = self.q[h] @ Quaternion(eje, math.radians(grados))

    def dedo(self, d, a1, a2, a3, separa=0.0, a0=0.0):
        self.q[d + "0"] = Quaternion((1, 0, 0), math.radians(a0))
        self.q[d + "1"] = Quaternion((0, 0, 1), math.radians(separa * self.s_sep)) @ Quaternion((1, 0, 0), math.radians(a1))
        self.q[d + "2"] = Quaternion((1, 0, 0), math.radians(a2))
        self.q[d + "3"] = Quaternion((1, 0, 0), math.radians(a3))

    def pulgar(self, cerrar, hacia_palma, girar, d1, d2):
        """cerrar: hacia el índice en el plano de la palma; hacia_palma: delante de la palma (oponer);
        girar: rota la yema hacia los dedos; d1, d2: doblar las dos falanges."""
        self.q["Pulgar0"] = Quaternion((0, 0, 1), math.radians(cerrar * self.s_cerrar)) @ \
            Quaternion((1, 0, 0), math.radians(hacia_palma * self.s_palma)) @ \
            Quaternion((0, 1, 0), math.radians(girar * self.s_cerrar))
        self.q["Pulgar1"] = Quaternion((1, 0, 0), math.radians(d1 * self.s_flex))
        self.q["Pulgar2"] = Quaternion((1, 0, 0), math.radians(d2 * self.s_flex))

    def envolver(self, cadena, sdf, maximos, proporcion, apretar=0.12, ignorar_base=0.3, signo=1.0):
        """Cierra las articulaciones de 'cadena' juntas (cada una a su 'proporcion') hasta que cada falange toca
        el objeto (sdf: distancia con signo a su superficie). La que toca se queda (y las de antes), las demás
        siguen cerrándose. 'apretar': cuánto se hunde la piel (fracción del grosor del dedo)."""
        base = {h: self.q[h].copy() for h in cadena}
        ang = {h: 0.0 for h in cadena}
        libres = list(cadena)
        paso = 1.0
        for _ in range(200):
            if not libres:
                break
            prev = dict(ang)
            for h in libres:
                ang[h] = min(maximos[cadena.index(h)], ang[h] + paso * proporcion[cadena.index(h)])
                self.q[h] = base[h] @ Quaternion((1, 0, 0), math.radians(ang[h] * signo))
            M = self.fk()
            toco = None
            for i, h in enumerate(cadena):
                desde = ignorar_base if i == 0 else 0.0
                r = self.radio[h] * (1.0 - apretar)
                if any(sdf(p) < r for p in self.puntos(h, M, 6, desde)):
                    toco = i
                    break
            if toco is not None:
                # vuelve un paso atrás las que mueven a esa falange, y se quedan quietas
                for h in cadena[:toco + 1]:
                    if h in libres:
                        ang[h] = prev[h]
                        self.q[h] = base[h] @ Quaternion((1, 0, 0), math.radians(ang[h] * signo))
                        libres.remove(h)
            elif all(ang[h] >= maximos[cadena.index(h)] for h in libres):
                break
        return ang

    def capsulas_dedos(self):
        """sdf de los cuatro dedos ya puestos (para que el pulgar se apoye encima sin meterse)."""
        M = self.fk()
        segs = []
        for d in DEDOS:
            for k in "123":
                h = d + k
                segs.append((M[h].translation, M[h] @ Vector((0, self.largo[h], 0)), self.radio[h]))

        def sdf(p):
            mejor = 9.0
            for a, b, r in segs:
                ab = b - a
                t = max(0.0, min(1.0, (p - a).dot(ab) / ab.length_squared))
                mejor = min(mejor, (p - (a + ab * t)).length - r)
            return mejor
        return sdf


# ------------------------------------------------------------------ formas de los objetos (distancia con signo)
def sdf_cilindro(c, a, R, L):
    a = a.normalized()

    def f(p):
        d = p - c
        ax = d.dot(a)
        dr = (d - a * ax).length - R
        da = abs(ax) - L
        return math.hypot(max(dr, 0), max(da, 0)) + min(max(dr, da), 0)
    return f


def sdf_caja(M, medio, r=0.0):
    Mi = M.inverted()

    def f(p):
        q = Mi @ p
        d = [abs(q[i]) - (medio[i] - r) for i in range(3)]
        afuera = math.sqrt(sum(max(x, 0) ** 2 for x in d))
        return afuera + min(max(d), 0) - r
    return f


def union(*fs):
    return lambda p: min(f(p) for f in fs)


def marco(X, Y, Z, origen):
    m = Matrix((X.normalized(), Y.normalized(), Z.normalized())).transposed().to_4x4()
    m.translation = origen
    return m


def ejes(Y, Z):
    """Marco con Y y Z dados (Z se endereza para quedar perpendicular a Y)."""
    Y = Y.normalized()
    Z = (Z - Y * Z.dot(Y)).normalized()
    return Y.cross(Z), Y, Z


# ------------------------------------------------------------------ las poses
DEDOS_GRIP = (90, 100, 75)      # máximos de cada falange al envolver
PROP_GRIP = (1.0, 1.15, 0.8)    # cuánto cierra cada falange respecto de la primera


def poses_de(esq):
    """Devuelve {pose: (rotaciones locales, marco del objeto en el espacio del brazo, forma para la foto)}."""
    res = {}
    t, f, n, palma, W, Kn = esq.marco_mano()
    lado = esq.b.lado

    def guardar(nombre, agarre, forma=None):
        res[nombre] = ({h: esq.q[h].copy() for h in HUESOS}, agarre, forma)

    def reset():
        for h in HUESOS:
            esq.q[h] = Quaternion()

    def envolver_dedos(sdf, dedos=tuple(DEDOS), maximos=DEDOS_GRIP, prop=PROP_GRIP, apretar=0.12):
        for d in dedos:
            a = esq.envolver([d + "1", d + "2", d + "3"], sdf, maximos, prop, apretar)
            print("  ENVOLVER", d, [round(x) for x in a.values()])

    def envolver_pulgar(sdf, maximos=(70, 80), prop=(0.7, 1.0)):
        a = esq.envolver(["Pulgar1", "Pulgar2"], sdf, maximos, prop, 0.1, 0.0, esq.s_flex)
        print("  PULGAR", [round(x) for x in a.values()])

    marco_palma = marco(*ejes(f, n), palma)

    # 1) relajada: la del Guido HD colgando (manos.py)
    reset()
    esq.dedo("Indice", 22, 32, 18, separa=-2)
    esq.dedo("Medio", 30, 42, 22)
    esq.dedo("Anular", 36, 48, 24, separa=1)
    esq.dedo("Menique", 42, 52, 26, separa=3)
    esq.pulgar(26, 18, 0, 8, 16)
    guardar("relajada", marco_palma)

    # 2) abierta: dedos estirados y un poco separados
    reset()
    esq.dedo("Indice", 4, 4, 2, separa=-6)
    esq.dedo("Medio", 4, 5, 3, separa=-1)
    esq.dedo("Anular", 6, 6, 3, separa=4)
    esq.dedo("Menique", 8, 8, 4, separa=9)
    esq.pulgar(-8, 8, 0, 4, 4)
    guardar("abierta", marco_palma)

    # 3) agarrar un mango (pala): cilindro cruzando la palma en diagonal (del meñique, cerca de la muñeca,
    #    a la base del índice), pulgar que da la vuelta por encima
    def mango(nombre, R, inclin=20.0, delante=0.012, largo=0.2, pulgar=(30, 55, 25), y_hacia=None):
        reset()
        eje = (t + f * math.tan(math.radians(inclin))).normalized()
        c = palma + n * (R + 0.002) + f * delante
        sdf = sdf_cilindro(c, eje, R, largo / 2)
        envolver_dedos(sdf)
        esq.pulgar(pulgar[0], pulgar[1], pulgar[2], 0, 0)
        dedos = esq.capsulas_dedos()
        envolver_pulgar(union(sdf, dedos))
        Y = eje if y_hacia is None else y_hacia(eje)
        guardar(nombre, marco(*ejes(Y, n), c), ("cilindro", c, eje, R, largo))
    mango("pala", 0.0155)                       # el palo de la pala (Y del agarre: del meñique al pulgar)
    mango("linterna", 0.0152, inclin=38)        # el cuerpo de la linterna (Y: hacia el pulgar = hacia la luz),
    #                                             muy en diagonal: así apunta casi hacia donde va el antebrazo
    mango("volante", 0.017, inclin=10)          # aro del volante y manillar de la bici

    # 3b) pala en tercera persona: agarrada del mango en T (el travesaño en el puño, el palo baja entre los dedos)
    reset()
    R = 0.014
    eje = t.copy()
    c = palma + n * (R + 0.002) + f * 0.014
    sdf = sdf_cilindro(c, eje, R, 0.055)
    envolver_dedos(sdf)
    esq.q["Medio1"] = Quaternion((0, 0, 1), math.radians(-5 * esq.s_sep)) @ esq.q["Medio1"]
    esq.q["Anular1"] = Quaternion((0, 0, 1), math.radians(5 * esq.s_sep)) @ esq.q["Anular1"]
    esq.pulgar(30, 55, 25, 0, 0)
    envolver_pulgar(union(sdf, esq.capsulas_dedos()))
    # agarre con los ejes de la pala del juego: X = travesaño, Y = hacia el mango (la hoja hacia los dedos)
    Y = -f
    X = t
    guardar("pala_t", marco(X, Y, X.cross(Y), c), ("cilindro", c, eje, R, 0.11))

    # 4) puño
    reset()
    sdf = sdf_cilindro(palma + n * 0.012 + f * 0.022, t, 0.0095, 0.06)
    envolver_dedos(sdf, maximos=(95, 110, 80))
    esq.pulgar(40, 50, 30, 20, 30)
    envolver_pulgar(esq.capsulas_dedos(), maximos=(60, 70))
    guardar("puno", marco_palma)

    # 5) señalar: el índice estirado, los demás en puño
    reset()
    sdf = sdf_cilindro(palma + n * 0.012 + f * 0.022, t, 0.0095, 0.06)
    envolver_dedos(sdf, dedos=("Medio", "Anular", "Menique"), maximos=(95, 110, 80))
    esq.dedo("Indice", 2, 3, 2, separa=-3)
    esq.pulgar(45, 45, 30, 15, 20)
    envolver_pulgar(esq.capsulas_dedos(), maximos=(60, 70))
    guardar("senalar", marco_palma)

    # 6) pistola: la culata (caja redondeada 3 x 4,8 x 11,8 cm, como la de primera persona) en la palma,
    #    medio/anular/meñique la rodean, el índice en el gatillo, el pulgar a lo largo del costado
    reset()
    alto_eje = (t * math.cos(math.radians(18)) - f * math.sin(math.radians(18))).normalized()   # hacia la corredera
    frente = f - alto_eje * f.dot(alto_eje)
    frente = frente.normalized()                    # hacia donde rodean los dedos (delante de la culata)
    medio = Vector((0.015, 0.059, 0.024))           # medio ancho, medio alto, medio fondo
    X, Y, Z = ejes(alto_eje, -frente)               # Z = atrás de la culata (-Z = delante, hacia el cañón)
    c = palma + n * (medio.x + 0.002) - alto_eje * 0.004 + frente * 0.004
    Mg = marco(X, Y, Z, c)
    culata = sdf_caja(Mg, medio, 0.006)
    gatillo_c = Mg @ Vector((0, 0.044, -0.042))
    gatillo = sdf_cilindro(gatillo_c, X, 0.0045, 0.012)
    envolver_dedos(culata, dedos=("Medio", "Anular", "Menique"))
    esq.envolver(["Indice1", "Indice2", "Indice3"], union(culata, gatillo), (80, 95, 60), (1.0, 1.2, 0.6), 0.1)
    # el pulgar estirado por el costado de la culata (apuntando hacia delante): se acerca hasta apoyarse
    esq.pulgar(12, 0, 5, 6, 10)
    esq.envolver(["Pulgar0"], culata, (60,), (1.0,), 0.1, 0.0, esq.s_palma)
    guardar("pistola", Mg, ("caja", Mg, medio, 0.006, gatillo_c))

    # 6b) la otra mano apoyando la pistola (envuelve el puño de la que dispara)
    reset()
    R = 0.04
    eje = (t + f * math.tan(math.radians(25))).normalized()
    c = palma + n * (R + 0.002) + f * 0.01
    sdf = sdf_cilindro(c, eje, R, 0.05)
    envolver_dedos(sdf, apretar=0.05)
    esq.pulgar(20, 30, 10, 0, 0)
    envolver_pulgar(sdf, maximos=(40, 40))
    guardar("apoyo", marco(*ejes(eje, n), c), ("cilindro", c, eje, R, 0.1))

    # 7) teléfono (fotos de referencia de Pablo): el móvil vertical con la espalda en la palma y los dedos,
    #    la base apoyada en el talón de la mano; el pulgar estirado a lo largo del borde de su lado; los otros
    #    cuatro rodean el borde contrario y las yemas asoman por delante. La pantalla queda libre.
    reset()
    medio = Vector((0.025, 0.053, 0.008))           # el móvil de primera persona: 5 x 10,6 x 1,6 cm
    # el móvil va casi en la línea del antebrazo: en diagonal por la palma, de talón de la mano hacia el índice
    TEL_ANG, TEL_TALON, TEL_LADO = 40.0, 0.035, 0.004
    Yt = (f * math.cos(math.radians(TEL_ANG)) + t * math.sin(math.radians(TEL_ANG))).normalized()   # arriba
    X, Y, Z = ejes(Yt, n)                           # Z = la pantalla mira hacia afuera de la palma
    lejos = X if X.dot(f) > 0 else -X               # el borde que rodean los cuatro dedos
    # la base del móvil en el talón de la mano; un poco corrido hacia los dedos
    c = palma + n * (medio.z + 0.003) - f * TEL_TALON + Yt * medio.y + lejos * TEL_LADO
    Mt = marco(X, Y, Z, c)
    tel = sdf_caja(Mt, medio, 0.004)
    envolver_dedos(tel, maximos=(85, 100, 80), prop=(0.5, 1.2, 1.0), apretar=0.1)
    # el pulgar estirado por el costado (como en la pistola): se acerca hasta tocar el borde
    esq.pulgar(12, 0, 5, 6, 10)
    esq.envolver(["Pulgar0"], tel, (60,), (1.0,), 0.1, 0.0, esq.s_palma)
    guardar("telefono", Mt, ("caja", Mt, medio, 0.004, None))

    reset()
    print("POSES", lado, sorted(res), "radios", {h: round(r, 4) for h, r in esq.radio.items() if h.endswith("2")})
    return res


# ------------------------------------------------------------------ salida para el juego
def G(v):
    return [round(v.x, 5), round(v.z, 5), round(-v.y, 5)]


def q_g(q):
    """Cuaternión de Blender -> Godot (mismo espacio de hueso): Quaternion(x, y, z, w)."""
    return "Quaternion(%.5f, %.5f, %.5f, %.5f)" % (q.x, q.y, q.z, q.w)


def t_g(m):
    """Transformación relativa (en el espacio de un hueso) -> Transform3D de Godot."""
    b = m.to_3x3()
    o = m.translation
    return "Transform3D(Vector3(%.5f, %.5f, %.5f), Vector3(%.5f, %.5f, %.5f), Vector3(%.5f, %.5f, %.5f), Vector3(%.5f, %.5f, %.5f))" % (
        b[0][0], b[1][0], b[2][0], b[0][1], b[1][1], b[2][1], b[0][2], b[1][2], b[2][2], o.x, o.y, o.z)


def escribir_datos(brazos, poses, tris):
    ruta = os.path.join(REPO, "scripts", "3d", "brazos_guido_datos.gd")
    with open(ruta, "w") as fh:
        w = fh.write
        w("extends RefCounted\n")
        w("## GENERADO por _referencias/blender/guido_hd/brazos.py: no tocar a mano.\n")
        w("## Poses de la mano de Guido (rotación local de cada hueso, ya con el reposo) y punto de agarre de cada\n")
        w("## pose (Transform3D en el espacio del hueso Muneca: dónde y cómo va el objeto).\n\n")
        w("const HUESOS := %s\n" % ("[" + ", ".join('"%s"' % h for h in HUESOS) + "]"))
        w("const TRIANGULOS := %d\n\n" % tris)
        for lado, b in brazos.items():
            esq = b.esq
            w("## Reposo (para comprobar que el esqueleto del glb es el mismo)\n")
            w("const REPOSO_%s := {\n" % lado.upper())
            for h in HUESOS:
                w('\t"%s": %s,\n' % (h, q_g(esq.loc[h].to_quaternion())))
            w("}\n")
            w("## Codo y muñeca en el espacio del muñeco (Godot)\n")
            w("const CODO_%s := Vector3(%s, %s, %s)\n" % ((lado.upper(),) + tuple(G(b.codo))))
            w("const MUNECA_%s := Vector3(%s, %s, %s)\n" % ((lado.upper(),) + tuple(G(b.cab["wrist"]))))
            w("const POSES_%s := {\n" % lado.upper())
            for nombre, (q, _ag, _f) in poses[lado].items():
                w('\t"%s": {\n' % nombre)
                for h in HUESOS[1:]:
                    w('\t\t"%s": %s,\n' % (h, q_g(esq.loc[h].to_quaternion() @ q[h])))
                w("\t},\n")
            w("}\n")
            w("const AGARRES_%s := {\n" % lado.upper())
            for nombre, (q, ag, _f) in poses[lado].items():
                esq.q = dict(q)
                M = esq.fk()
                w('\t"%s": %s,\n' % (nombre, t_g(M["Muneca"].inverted() @ ag)))
            w("}\n\n")
    print("DATOS", ruta)


def exportar(brazos):
    destino = os.path.join(REPO, "assets", "personaje", "brazos_guido")
    os.makedirs(destino, exist_ok=True)
    for o in list(bpy.data.objects):
        if o.type not in ("MESH", "ARMATURE"):
            bpy.data.objects.remove(o)
    kw = dict(filepath=os.path.join(destino, "brazos_guido.glb"), export_format="GLB", use_selection=False,
              export_skins=True, export_animations=False, export_yup=True, export_apply=False, export_morph=True)
    try:
        bpy.ops.export_scene.gltf(**kw, export_vertex_color="ACTIVE")
    except TypeError:
        bpy.ops.export_scene.gltf(**kw)


# ------------------------------------------------------------------ fotos de comprobación (Blender)
def fotos(brazos, poses):
    carpeta = os.path.join(REPO, "_capturas_manos", "blender")
    os.makedirs(carpeta, exist_ok=True)
    esc = bpy.context.scene
    esc.render.engine = "BLENDER_WORKBENCH"
    esc.display.shading.light = "STUDIO"
    esc.display.shading.color_type = "MATERIAL"
    esc.display.shading.show_cavity = True
    esc.render.resolution_x, esc.render.resolution_y = 560, 560
    esc.render.film_transparent = False
    gris = material("objeto_foto", "#3d7fb8", 0.5)
    cam = bpy.data.cameras.new("cam")
    cam.lens = 70
    co = bpy.data.objects.new("cam", cam)
    esc.collection.objects.link(co)
    esc.camera = co
    for lado, b in brazos.items():
        esq = b.esq
        t, f, n, palma, W, Kn = esq.marco_mano()
        for nombre, (q, ag, forma) in poses[lado].items():
            for h in HUESOS:
                pb = b.arm.pose.bones[h]
                pb.rotation_mode = "QUATERNION"
                pb.rotation_quaternion = q[h]
            bpy.context.view_layer.update()
            extra = []
            if forma:
                if forma[0] == "cilindro":
                    _, c, eje, R, L = forma
                    bmc = bmesh.new()
                    bmesh.ops.create_cone(bmc, cap_ends=True, segments=24, radius1=R, radius2=R, depth=L)
                    o = C.obj_de_bm("obj", bmc)
                    o.matrix_world = Matrix.Translation(c) @ Vector((0, 0, 1)).rotation_difference(eje).to_matrix().to_4x4()
                    extra.append(o)
                else:
                    _, M, medio, r, gat = forma
                    bmc = bmesh.new()
                    bmesh.ops.create_cube(bmc, size=1.0)
                    bmesh.ops.transform(bmc, matrix=Matrix.Diagonal((*(medio * 2), 1.0)), verts=bmc.verts)
                    o = C.obj_de_bm("obj", bmc)
                    o.matrix_world = M
                    extra.append(o)
                    if gat is not None:
                        bmg = bmesh.new()
                        bmesh.ops.create_cone(bmg, cap_ends=True, segments=12, radius1=0.0045, radius2=0.0045, depth=0.024)
                        og = C.obj_de_bm("gat", bmg)
                        og.matrix_world = Matrix.Translation(gat) @ Vector((0, 0, 1)).rotation_difference(M.to_3x3() @ Vector((1, 0, 0))).to_matrix().to_4x4()
                        extra.append(og)
                for o in extra:
                    o.data.materials.append(gris)
            for o in bpy.data.objects:
                if o.type == "MESH" and o not in extra:
                    o.hide_render = o is not b.malla
            centro = palma + n * 0.03
            for vista, dirv in (("palma", n * 1.0 + t * 0.35 - f * 0.25), ("dorso", -n + t * 0.5 - f * 0.2),
                                ("lado", t * 1.0 + n * 0.3 - f * 0.1)):
                co.location = centro + dirv.normalized() * 0.55
                co.rotation_euler = (centro - co.location).to_track_quat("-Z", "Y").to_euler()
                esc.render.filepath = os.path.join(carpeta, "%s_%s_%s.png" % (lado.lower(), nombre, vista))
                bpy.ops.render.render(write_still=True)
            for o in extra:
                bpy.data.objects.remove(o)
        for h in HUESOS:
            b.arm.pose.bones[h].rotation_quaternion = Quaternion()
    print("FOTOS", carpeta)


def main():
    C.limpiar()
    brazos = {}
    poses = {}
    for lado in ("Izq", "Der"):
        b = Brazo(lado)
        b.esq = Esq(b)
        brazos[lado] = b
        poses[lado] = poses_de(b.esq)
    tris = sum(len(p.vertices) - 2 for p in brazos["Izq"].malla.data.polygons)
    print("TRIANGULOS por brazo (izq, con reloj y tatuaje):", tris)
    escribir_datos(brazos, poses, tris)
    if FOTOS:
        fotos(brazos, poses)
    exportar(brazos)
    print("HECHO")


main()
