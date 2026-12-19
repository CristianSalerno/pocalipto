# Manos de verdad para Guido: la mano con esqueleto "generic-hand" de WebXR Input Profiles (Amazon, MIT; ya está
# en CREDITOS.md del juego), con los dedos relajados, engordada, con uñas, y COSIDA al antebrazo (sin escalón).
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Quaternion, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import comun as C  # noqa: E402

BASE = "/Users/malborosinr/Projects/Games/pocalipto/_referencias/blender/mano_xr_%s.glb"
ESCALA = 1.22     # manos grandes
GORDURA = 0.0036  # metros que se infla la piel (dedos de salchicha)
CERRAR_PULGAR = -26
CORTE = 0.065     # el antebrazo se corta a esta distancia de la muñeca y se cose a la mano


def activar(o):
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o


class Mano:
    def __init__(self, lado):
        antes = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=BASE % ("right" if lado == "der" else "left"))
        nuevos = [o for o in bpy.data.objects if o not in antes]
        for o in nuevos:
            if (o.type == "MESH" and len(o.data.vertices) < 100) or o.type == "EMPTY":
                bpy.data.objects.remove(o)
        self.arm = [o for o in bpy.data.objects if o not in antes and o.type == "ARMATURE"][0]
        self.malla = [o for o in bpy.data.objects if o not in antes and o.type == "MESH"][0]
        self.lado = lado
        self.N = Vector((-1, 0, 0)) if lado == "der" else Vector((1, 0, 0))  # hacia donde mira la palma
        self.dorso = {}
        activar(self.arm)
        bpy.ops.object.mode_set(mode="POSE")

    def b(self, n):
        return self.arm.pose.bones[n]

    def girar(self, nombre, eje, grados, siguientes=()):
        h = self.b(nombre).head.copy()
        q = Quaternion(eje.normalized(), math.radians(grados))
        R = Matrix.Translation(h) @ q.to_matrix().to_4x4() @ Matrix.Translation(-h)
        for n in (nombre,) + tuple(siguientes):
            self.b(n).matrix = R @ self.b(n).matrix
            bpy.context.view_layer.update()
        return q

    def dedo(self, d, a1, a2, a3, separa=0.0):
        hs = ["%s-phalanx-proximal" % d, "%s-phalanx-intermediate" % d, "%s-phalanx-distal" % d, "%s-tip" % d]
        F = (self.b(hs[1]).head - self.b(hs[0]).head).normalized()
        eje = F.cross(self.N)
        total = Quaternion()
        if separa:
            self.girar(hs[0], self.N, separa, hs[1:])
            total = Quaternion(self.N, math.radians(separa))
        for i, a in enumerate((a1, a2, a3)):
            total = self.girar(hs[i], eje, a, hs[i + 1:]) @ total
        self.dorso[d] = total

    def pulgar(self, hacia_palma, doblar, cerrar=0.0):
        hs = ["thumb-metacarpal", "thumb-phalanx-proximal", "thumb-phalanx-distal", "thumb-tip"]
        if cerrar:  # acerca el pulgar al índice (en el plano de la palma)
            self.girar(hs[0], self.N, cerrar if self.lado == "izq" else -cerrar, hs[1:])
        F = (self.b(hs[1]).head - self.b(hs[0]).head).normalized()
        self.girar(hs[0], F.cross(self.N), hacia_palma, hs[1:])
        F = (self.b(hs[3]).head - self.b(hs[2]).head).normalized()
        self.girar(hs[1], F.cross(self.N), doblar * 0.5, hs[2:])
        self.girar(hs[2], F.cross(self.N), doblar, hs[3:])

    def fijar(self, M):
        """Aplica la pose, engorda, pone uñas y lleva todo al mundo con M (mano -> mundo).
        Devuelve (malla, uñas)."""
        bpy.ops.object.mode_set(mode="OBJECT")
        mw = self.arm.matrix_world.copy()
        datos_unas = []
        for d in ("thumb", "index-finger", "middle-finger", "ring-finger", "pinky-finger"):
            dist = "%s-phalanx-distal" % d
            punta = mw @ self.b("%s-tip" % d).head
            atras = mw @ self.b(dist).head
            dirf = (punta - atras).normalized()
            if d in self.dorso:
                dorso = self.dorso[d] @ (-self.N)
            else:
                dorso = (dirf.cross(self.N) if self.lado == "der" else self.N.cross(dirf)).normalized()
            dorso = (dorso - dirf * dorso.dot(dirf)).normalized()
            ancho = 0.0115 if d == "thumb" else (0.0095 if d != "pinky-finger" else 0.008)
            datos_unas.append((punta, dirf, dorso, ancho))
        self.muneca_local = mw @ self.b("wrist").head
        eje_m = (self.muneca_local - mw @ self.b("middle-finger-phalanx-proximal").head).normalized()
        activar(self.malla)
        for mod in list(self.malla.modifiers):
            if mod.type == "ARMATURE":
                bpy.ops.object.modifier_apply(modifier=mod.name)
        self.malla.parent = None
        self.malla.matrix_world = mw
        bpy.data.objects.remove(self.arm)
        activar(self.malla)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        me = self.malla.data
        # soldar los vértices duplicados (costuras de UV) y abrir la boca de la muñeca
        bm = bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.00005)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.normal_update()
        zmax = max(v.co.dot(eje_m) for v in bm.verts)
        tapa = [f for f in bm.faces if f.normal.dot(eje_m) > 0.55 and f.calc_center_median().dot(eje_m) > zmax - 0.02]
        bmesh.ops.delete(bm, geom=tapa, context="FACES")
        sueltos = [v for v in bm.verts if not v.link_faces]
        bmesh.ops.delete(bm, geom=sueltos, context="VERTS")
        bm.normal_update()
        for v in bm.verts:  # engordar, menos en la boca de la muñeca (para coser parejo)
            k = min(1.0, max(0.0, (zmax - v.co.dot(eje_m)) / 0.03))
            v.co += v.normal * GORDURA * (0.4 + 0.6 * k)
        bmesh.ops.subdivide_edges  # (sin subdividir a mano: va el modificador)
        bm.to_mesh(me)
        bm.free()
        sub = self.malla.modifiers.new("s", "SUBSURF")
        sub.levels = 1
        bpy.ops.object.modifier_apply(modifier="s")
        # uñas: plaquitas curvas en el dorso de la última falange
        bu = bmesh.new()
        for punta, dirf, dorso, ancho in datos_unas:
            c = punta - dirf * 0.008 + dorso * (0.0052 + GORDURA)
            lado_v = dirf.cross(dorso).normalized()
            rot = Matrix((lado_v, dirf, dorso)).transposed()
            C.elipsoide(bu, c, (ancho * 0.5, 0.0062, 0.0014), 12, 6, rot)
        unas = C.obj_de_bm("unas_" + self.lado, bu, "una")
        C.suavizar_sombreado(unas)
        T = M @ Matrix.Translation(-self.muneca_local)
        for o in (self.malla, unas):
            o.data.transform(T)
            o.matrix_world = Matrix()
        return self.malla, unas


def mano_relajada(lado, muneca, codo):
    m = Mano(lado)
    # mano colgando, relajada: los dedos se van cerrando del índice al meñique
    m.dedo("index-finger", 22, 32, 18, separa=-2)
    m.dedo("middle-finger", 30, 42, 22)
    m.dedo("ring-finger", 36, 48, 24, separa=1)
    m.dedo("pinky-finger", 42, 52, 26, separa=3)
    m.pulgar(18, 16, cerrar=CERRAR_PULGAR)
    # mano -> mundo: dedos hacia donde apunta el antebrazo, palma hacia el muslo, pulgar adelante
    eje = (muneca - codo).normalized()
    giro = Matrix.Rotation(math.pi, 4, "Z")
    alinear = Vector((0, 0, -1)).rotation_difference(eje).to_matrix().to_4x4()
    # un poco girada hacia atrás, como cuelga una mano de verdad (la palma mira al muslo y algo atrás)
    s = 1 if lado == "izq" else -1
    torcer = Matrix.Rotation(math.radians(-18 * s), 4, "Z")
    M = Matrix.Translation(muneca) @ alinear @ torcer @ giro @ Matrix.Scale(ESCALA, 4)
    return m.fijar(M)


def coser(piel, pares):
    """Corta cada antebrazo cerca de la muñeca, mete la mano en la misma malla y cose los dos bordes."""
    manos = []
    for lado, muneca, codo in pares:
        manos.append((mano_relajada(lado, muneca, codo), muneca, codo))
    bm = bmesh.new()
    bm.from_mesh(piel.data)
    for (malla, _unas), muneca, codo in manos:
        eje = (codo - muneca).normalized()
        pc = muneca + eje * CORTE
        borrar = [v for v in bm.verts if (v.co - muneca).length < 0.16 and (v.co - pc).dot(eje) < 0]
        bmesh.ops.delete(bm, geom=borrar, context="VERTS")
        bm.from_mesh(malla.data)
        bpy.data.objects.remove(malla)
    bm.verts.ensure_lookup_table()
    for (_m, _u), muneca, codo in manos:
        eje = (codo - muneca).normalized()
        bv = [v for v in bm.verts if v.is_boundary and (v.co - muneca).length < 0.13]
        u = eje.orthogonal().normalized()
        w = eje.cross(u)

        def ordenar(vs):
            c = sum((v.co for v in vs), Vector()) / len(vs)
            return sorted(((math.atan2((v.co - c).dot(w), (v.co - c).dot(u)), v) for v in vs), key=lambda t: t[0]), c
        A, ca = ordenar([v for v in bv if (v.co - muneca).dot(eje) > CORTE - 0.02])   # borde del antebrazo
        Bh, cb = ordenar([v for v in bv if (v.co - muneca).dot(eje) <= CORTE - 0.02])  # boca de la mano
        print("COSER", len(A), len(Bh))
        # dos anillos intermedios para que la transición sea suave
        anillos = [A]
        for t in (0.34, 0.67):
            an = []
            for k in range(36):
                ang = -math.pi + 2 * math.pi * (k + 0.5) / 36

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
        # relajar la costura para que no quede escalón
        zona = [v for v in bm.verts if -0.012 < (v.co - muneca).dot(eje) < CORTE + 0.035 and (v.co - muneca).length < 0.14]
        for _ in range(12):
            bmesh.ops.smooth_vert(bm, verts=zona, factor=0.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(piel.data)
    bm.free()
    C.suavizar_sombreado(piel)
    return [u for (_m, u), _a, _b in manos]
