"""NÚCLEO DE LOS ANIMALES: escultura por distancias (SDF) → una sola malla continua → huesos, pesos, máscaras de pelaje.
Espacio: x = derecha del animal, y = hacia delante, z = arriba, en metros (al exportar queda mirando a -Z en Godot).
Cada parte es una primitiva con su hueso; se funden con unión suave, openvdb saca la piel y los pesos salen de las
mismas distancias (así las articulaciones doblan bien sin pintar nada a mano).
Colores de vértice de la piel: R = lomo oscuro, G = zonas claras, B = sombra de los pliegues, A = largo del pelo.
UV y UV2.x = posición en reposo (el shader pinta manchas y pelos en 3D); UV2.y = 0 pelo, 0.5 piel rosa, 1 boca."""
import bpy, math, os
import numpy as np
import openvdb

V = lambda *a: np.array(a, float)
def rx(a):
    c, s = math.cos(a), math.sin(a); return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])
def ry(a):
    c, s = math.cos(a), math.sin(a); return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
def rz(a):
    c, s = math.cos(a), math.sin(a); return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])
def esp(p): return np.array([-p[0], p[1], p[2]])
def suave(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


class Prim:
    """d(P) distancia aproximada; caja para no evaluar lejos; huesos: nombre o [(t, nombre)...]"""
    def __init__(s, f, mn, mx, hueso, k, resta=False, pelo=1.0, clase=0.0, claro=0.0, oscuro=0.0, t=None):
        s.f, s.mn, s.mx, s.hueso, s.k, s.resta, s.pelo, s.clase, s.claro, s.oscuro, s.t = f, mn, mx, hueso, k, resta, pelo, clase, claro, oscuro, t


class Escultura:
    def __init__(s, nombre, voxel):
        s.nombre, s.voxel, s.prims, s.huesos, s.duros, s.capas = nombre, voxel, [], [], [], []

    # ---------------------------------------------------------------- primitivas de piel
    def cono(s, hueso, a, b, ra, rb, k=.02, ancho=1.0, **o):
        """Cápsula de radio variable. ancho <1 la aplasta de lado (x)."""
        a, b = np.array(a, float), np.array(b, float)
        L = np.array([1 / ancho, 1, 1]); A, B = a * L, b * L; ab = B - A; l2 = max(ab @ ab, 1e-12)
        def f(P):
            Q = P * L; t = np.clip(((Q - A) @ ab) / l2, 0, 1)
            return (np.linalg.norm(Q - A - t[:, None] * ab, axis=1) - (ra + (rb - ra) * t)) * min(ancho, 1)
        r = max(ra, rb) * max(ancho, 1)
        s.prims.append(Prim(f, np.minimum(a, b) - r, np.maximum(a, b) + r, hueso, k, **o))

    def elip(s, hueso, c, r, giro=None, k=.02, **o):
        c, r = np.array(c, float), np.array(r, float); R = np.eye(3) if giro is None else giro
        def f(P):
            Q = (P - c) @ R; k0 = np.linalg.norm(Q / r, axis=1); k1 = np.linalg.norm(Q / (r * r), axis=1)
            return np.where(k0 < 1e-6, -r.min(), k0 * (k0 - 1) / np.maximum(k1, 1e-9))
        m = np.abs(R) @ r
        s.prims.append(Prim(f, c - m, c + m, hueso, k, **o))

    def loft(s, huesos, est, k=.02, origen=None, giro=None, n=2.0, **o):
        """Cuerpo por secciones a lo largo de y: est = [(y, z, medio ancho, alto arriba, alto abajo)...]. huesos=[(y, hueso)...]"""
        E = np.array(est, float); O = np.zeros(3) if origen is None else np.array(origen, float); R = np.eye(3) if giro is None else giro
        yy = np.linspace(E[0, 0], E[-1, 0], 160)
        C = np.stack([_curva(E[:, 0], E[:, i], yy) for i in range(1, 5)], 1)
        C[:, 1:] = np.maximum(C[:, 1:], 1e-3)
        def f(P):
            Q = (P - O) @ R; y = np.clip(Q[:, 1], yy[0], yy[-1])
            z, w, hu, hd = [np.interp(y, yy, C[:, i]) for i in range(4)]
            u = Q[:, 2] - z; h = np.where(u > 0, hu, hd)
            q = ((np.abs(Q[:, 0]) / w) ** n + (np.abs(u) / h) ** n) ** (1 / n)
            d = (q - 1) * np.minimum(w, h)
            f_ = np.abs(Q[:, 1] - y)
            return np.where(f_ > 0, np.sqrt(np.maximum(d, 0) ** 2 + f_ ** 2), d)
        esq = np.array([O + R @ V(x, y, z) for x in (-E[:, 2].max(), E[:, 2].max()) for y in (yy[0], yy[-1]) for z in ((E[:, 1] - E[:, 4]).min(), (E[:, 1] + E[:, 3]).max())])
        t = lambda P: ((P - O) @ R)[:, 1]
        s.prims.append(Prim(f, esq.min(0), esq.max(0), huesos, k, t=t, **o))

    def par(s, metodo, hueso, *a, **o):
        """La misma pieza a la derecha (_d) y, en espejo, a la izquierda (_i)."""
        getattr(s, metodo)(hueso + "_d" if not hueso.endswith("*") else hueso[:-1], *a, **o)
        b = [np.array([-1, 1, 1]) * np.array(q, float) if i < (2 if metodo == "cono" else 1) else q for i, q in enumerate(a)]
        if o.get("giro") is not None:
            M = np.diag([-1., 1, 1]); o = dict(o, giro=M @ o["giro"] @ M)
        getattr(s, metodo)(hueso + "_i" if not hueso.endswith("*") else hueso[:-1], *b, **o)

    def hueso(s, nombre, padre, pos): s.huesos.append((nombre, padre, np.array(pos, float)))
    def pos(s, nombre): return next(p for n, _, p in s.huesos if n == nombre)

    # ---------------------------------------------------------------- piezas duras (ojos, uñas, cuernos, dientes...)
    def duro(s, hueso, v, c, col, brillo=.5):
        """v vértices, c caras, col color (rgb en lineal, o uno por vértice)."""
        v = np.array(v, float); col = np.array(col, float)
        if col.ndim == 1: col = np.tile(col, (len(v), 1))
        s.duros.append((hueso, v, c, col, brillo))

    def esfera(s, hueso, c, r, col, brillo=.5, n=10, giro=None, pinta=None):
        r = np.ones(3) * r; R = np.eye(3) if giro is None else giro
        v, ca = [], []
        m = n * 2
        for i in range(n + 1):
            f = math.pi * i / n
            for j in range(m):
                g = 2 * math.pi * j / m
                v.append(V(math.sin(f) * math.cos(g), math.cos(f), math.sin(f) * math.sin(g)))  # polo en +y (mira adelante)
        for i in range(n):
            for j in range(m):
                a, b = i * m + j, i * m + (j + 1) % m
                ca.append((a, a + m, b + m, b) if 0 < i < n - 1 else ((a, a + m, b + m) if i == 0 else (a, a + m, b)))
        v = np.array(v); cols = np.array([pinta(p) for p in v]) if pinta else np.array(col, float)
        s.duro(hueso, (v * r) @ R.T + np.array(c, float), ca, cols, brillo)

    def tubo(s, hueso, pts, radios, col, brillo=.3, lados=8, aplasta=1.0):
        """Tubo por una línea de puntos (cuernos, uñas, dientes, costillas, plumas)."""
        P = [np.array(p, float) for p in pts]; v, ca = [], []
        col = np.array(col, float); cols = []
        ref = V(1, 0, 0)
        for i, p in enumerate(P):
            d = P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]; d /= np.linalg.norm(d) + 1e-9
            a = np.cross(d, ref); a = a / (np.linalg.norm(a) + 1e-9) if np.linalg.norm(a) > .05 else V(0, 0, 1)
            b = np.cross(d, a)
            for j in range(lados):
                g = 2 * math.pi * j / lados
                v.append(p + radios[i] * (math.cos(g) * a + math.sin(g) * b * aplasta))
                cols.append(col if col.ndim == 1 else col[min(i, len(col) - 1)])
        for i in range(len(P) - 1):
            for j in range(lados):
                a, b = i * lados + j, i * lados + (j + 1) % lados
                ca.append((a, b, b + lados, a + lados))
        ca.append(tuple(range(lados))[::-1]); ca.append(tuple(range(len(v) - lados, len(v))))
        s.duro(hueso, v, ca, cols, brillo)

    # ---------------------------------------------------------------- malla
    def _campo(s, P, prims):
        d = np.full(len(P), 1e3)
        for p in prims:
            m = np.all((P > p.mn - 4 * s.voxel - p.k * 2) & (P < p.mx + 4 * s.voxel + p.k * 2), axis=1)
            if not m.any(): continue
            e = p.f(P[m]); a = d[m]; k = max(p.k, 1e-5)
            if p.resta:
                h = np.maximum(k - np.abs(a + e), 0) / k; d[m] = np.maximum(a, -e) + h * h * k * .25
            else:
                h = np.maximum(k - np.abs(a - e), 0) / k; d[m] = np.minimum(a, e) - h * h * k * .25
        return d

    def esculpir(s, caras, detalle=None):
        """detalle=(centro, radio): ahí se guardan más triángulos (la cara)."""
        mas = [p for p in s.prims if not p.resta]
        mn = np.min([p.mn for p in mas], 0) - 5 * s.voxel; mx = np.max([p.mx for p in mas], 0) + 5 * s.voxel
        N = np.ceil((mx - mn) / s.voxel).astype(int); D = np.empty(N, np.float32)
        yz = np.stack(np.meshgrid(np.arange(N[1]), np.arange(N[2]), indexing="ij"), -1).reshape(-1, 2)
        for i in range(0, N[0], 8):
            xs = np.arange(i, min(i + 8, N[0])); P = np.empty((len(xs) * len(yz), 3))
            P[:, 0] = np.repeat(xs, len(yz)); P[:, 1:] = np.tile(yz, (len(xs), 1))
            D[i:i + len(xs)] = s._campo(P * s.voxel + mn, s.prims).reshape(len(xs), N[1], N[2])
        g = openvdb.FloatGrid(4.0 * s.voxel); g.copyFromArray(np.clip(D, -4 * s.voxel, 4 * s.voxel)); g.gridClass = openvdb.GridClass.LEVEL_SET
        v, q = g.convertToQuads(0.0)
        v = v * s.voxel + mn
        me = bpy.data.meshes.new(s.nombre); me.from_pydata(v.tolist(), [], q[:, ::-1].tolist()); me.validate()
        ob = bpy.data.objects.new(s.nombre, me); bpy.context.scene.collection.objects.link(ob)
        bpy.context.view_layer.objects.active = ob
        import bmesh
        bm = bmesh.new(); bm.from_mesh(me)
        # fuera las islas sueltas
        bm.verts.ensure_lookup_table(); visto = set(); islas = []
        for w in bm.verts:
            if w.index in visto: continue
            pila, isla = [w], []; visto.add(w.index)
            while pila:
                a = pila.pop(); isla.append(a)
                for e in a.link_edges:
                    o = e.other_vert(a)
                    if o.index not in visto: visto.add(o.index); pila.append(o)
            islas.append(isla)
        islas.sort(key=len, reverse=True); s.islas = [len(i) for i in islas]
        for i in islas[1:]: bmesh.ops.delete(bm, geom=i, context="VERTS")
        bm.normal_update(); vol = bm.calc_volume(signed=True)
        if vol < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
        bm.to_mesh(me); bm.free()
        mo = ob.modifiers.new("s", "SMOOTH"); mo.factor = .5; mo.iterations = 2; bpy.ops.object.modifier_apply(modifier="s")
        if detalle:
            g_ = ob.vertex_groups.new(name="det"); X = _coords(me); c, r = detalle
            w = np.clip(1.0 - (np.linalg.norm(X - c, axis=1) - r * .7) / (r * .6), 0, 1)
            for i in range(len(X)): g_.add([i], float(1 - w[i] * .72), "REPLACE")
        mo = ob.modifiers.new("d", "DECIMATE"); mo.ratio = min(1, caras / max(1, 2 * len(me.polygons)))
        if detalle: mo.vertex_group = "det"; mo.vertex_group_factor = 1.2
        bpy.ops.object.modifier_apply(modifier="d")
        if detalle: ob.vertex_groups.remove(ob.vertex_groups["det"])
        s.ob = ob
        return ob

    def pesar(s, dureza):
        """Pesos y máscaras de cada vértice a partir de las distancias."""
        me = s.ob.data; P = _coords(me); n = len(P); nom = [h[0] for h in s.huesos]; ix = {a: i for i, a in enumerate(nom)}
        W = np.zeros((n, len(nom))); mas = [p for p in s.prims if not p.resta]
        D = np.stack([p.f(P) for p in mas], 1); D -= D.min(1, keepdims=True); E = np.exp(-D / dureza); E /= E.sum(1, keepdims=True)
        for j, p in enumerate(mas):
            if isinstance(p.hueso, str): W[:, ix[p.hueso]] += E[:, j]
            else:
                t = p.t(P); ts = [a for a, _ in p.hueso]
                for i, (a, h) in enumerate(p.hueso):
                    y = np.zeros(len(ts)); y[i] = 1; W[:, ix[h]] += E[:, j] * np.interp(t, ts, y)
        ed = np.array([e.vertices[:] for e in me.edges])
        for _ in range(4): W = W * .5 + .5 * _vecinos(W, ed)
        o = np.argsort(-W, 1)[:, 4:]; np.put_along_axis(W, o, 0, 1); W[W < .02] = 0; W /= W.sum(1, keepdims=True)
        for j, a in enumerate(nom):
            g = s.ob.vertex_groups.new(name=a)
            for i in np.nonzero(W[:, j])[0]: g.add([int(i)], float(W[i, j]), "REPLACE")
        mez = lambda c: E @ np.array([getattr(p, c) for p in mas])
        pelo, clase, claro, osc = mez("pelo"), mez("clase"), mez("claro"), mez("oscuro")
        nor = np.empty(n * 3); me.vertices.foreach_get("normal", nor); nor = nor.reshape(-1, 3)
        for p in s.prims:  # lo tallado (boca): sin pelo y con su clase
            if p.resta and p.clase > 0:
                q = np.clip(1.4 - np.abs(p.f(P)) / (s.voxel * 1.1), 0, 1); clase = clase * (1 - q) + p.clase * q; pelo = pelo * (1 - q)
        ao = np.zeros(n)
        for q in (3, 7, 14):
            ao += np.clip((q * s.voxel - s._campo(P + nor * q * s.voxel, s.prims)) / (q * s.voxel), 0, 1) / 3
        s.W, s.P, s.N = W, P, nor
        return pelo, clase, claro, osc, 1 - ao

    def terminar(s, mascaras, pelaje):
        """pelaje(P, N) -> (oscuro, claro, pelo) por posición, se suma a lo de cada pieza. Junta las piezas duras y arma todo."""
        pelo, clase, claro, osc, ao = mascaras; P, N = s.P, s.N
        a, b, c = pelaje(P, N); osc = np.clip(osc + a, 0, 1); claro = np.clip(claro + b, 0, 1); pelo = np.clip(pelo * c, 0, 1)
        me = s.ob.data
        _pinta(me, P, np.stack([osc, claro, ao, pelo], 1), clase)
        for p in me.polygons: p.use_smooth = True
        m1 = bpy.data.materials.new("pelo"); m2 = bpy.data.materials.new("duro"); me.materials.append(m1)
        obs = [s.ob]
        for h, v, ca, col, bri in s.duros + s.capas:
            m = bpy.data.meshes.new("d"); m.from_pydata(v.tolist(), [], ca); m.validate(); m.update()
            import bmesh
            bm = bmesh.new(); bm.from_mesh(m); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(m); bm.free()
            x = _coords(m)
            if len(bri_ := np.shape(bri)) == 0: bri = np.full(len(x), bri)
            if isinstance(h, tuple):  # capa de piel (párpado, ala): mismas máscaras que el pelo
                h = h[0]; _pinta(m, x, np.concatenate([col[:, :3], np.array(bri)[:, None]], 1), np.zeros(len(x))); m.materials.append(m1)
            else:
                _pinta(m, x, np.concatenate([col[:, :3], np.array(bri)[:, None]], 1), np.full(len(x), float(h.startswith("ojo")))); m.materials.append(m2)  # UV2.y = 1: ojo
            for p in m.polygons: p.use_smooth = True
            o = bpy.data.objects.new("d", m); bpy.context.scene.collection.objects.link(o)
            g = o.vertex_groups.new(name=h); g.add(list(range(len(x))), 1.0, "REPLACE"); obs.append(o)
        bpy.ops.object.select_all(action="DESELECT")
        for o in obs: o.select_set(True)
        bpy.context.view_layer.objects.active = s.ob
        if len(obs) > 1: bpy.ops.object.join()
        s._esqueleto()

    def _esqueleto(s):
        a = bpy.data.armatures.new("Esqueleto"); ob = bpy.data.objects.new("Esqueleto", a); bpy.context.scene.collection.objects.link(ob)
        bpy.ops.object.select_all(action="DESELECT"); ob.select_set(True); bpy.context.view_layer.objects.active = ob
        bpy.ops.object.mode_set(mode="EDIT")
        for n, padre, p in s.huesos:  # todos los huesos apuntan a +y: sus ejes son los del mundo y girar es fácil
            b = a.edit_bones.new(n); b.head = p; b.tail = p + V(0, .03, 0); b.roll = 0
            if padre: b.parent = a.edit_bones[padre]
        bpy.ops.object.mode_set(mode="OBJECT")
        s.arm = ob; s.ob.parent = ob
        mo = s.ob.modifiers.new("Esqueleto", "ARMATURE"); mo.object = ob
        for b in ob.pose.bones: b.rotation_mode = "QUATERNION"


def _coords(me):
    x = np.empty(len(me.vertices) * 3); me.vertices.foreach_get("co", x); return x.reshape(-1, 3)


def _curva(xs, ys, x):
    """Interpolación suave que no se pasa (Hermite monótona)."""
    h = np.diff(xs); d = np.diff(ys) / h; m = np.zeros(len(xs)); m[0], m[-1] = d[0], d[-1]
    for i in range(1, len(xs) - 1):
        m[i] = 0 if d[i - 1] * d[i] <= 0 else 2 * d[i - 1] * d[i] / (d[i - 1] + d[i])
    i = np.clip(np.searchsorted(xs, x) - 1, 0, len(h) - 1); t = (x - xs[i]) / h[i]
    return (2 * t**3 - 3 * t**2 + 1) * ys[i] + (t**3 - 2 * t**2 + t) * h[i] * m[i] + (3 * t**2 - 2 * t**3) * ys[i + 1] + (t**3 - t**2) * h[i] * m[i + 1]


def _vecinos(W, ed):
    S = np.zeros_like(W); c = np.zeros(len(W)); np.add.at(S, ed[:, 0], W[ed[:, 1]]); np.add.at(S, ed[:, 1], W[ed[:, 0]])
    np.add.at(c, ed[:, 0], 1); np.add.at(c, ed[:, 1], 1); return S / np.maximum(c, 1)[:, None]


def _pinta(me, P, col, clase):
    at = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT"); at.data.foreach_set("color", np.ascontiguousarray(col, np.float32).ravel())
    ix = np.empty(len(me.loops), int); me.loops.foreach_get("vertex_index", ix)
    # Godot recibe la posición en reposo ya en sus ejes: UV = (x, y arriba), UV2.x = z (adelante negativo)
    for n, u, v in (("reposo", P[:, 0], P[:, 2]), ("reposo2", -P[:, 1], clase)):
        l = me.uv_layers.new(name=n); l.data.foreach_set("uv", np.stack([u[ix], 1 - v[ix]], 1).astype(np.float32).ravel())


def limpiar():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def exportar(s, ruta):
    os.makedirs(os.path.dirname(ruta), exist_ok=True)
    s.arm.animation_data.action = None
    for b in s.arm.pose.bones: b.rotation_quaternion = (1, 0, 0, 0); b.location = (0, 0, 0)
    bpy.ops.export_scene.gltf(filepath=ruta, export_format="GLB", export_yup=True, export_animation_mode="ACTIONS", export_frame_range=False,
        export_force_sampling=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True,
        export_optimize_animation_size=True, export_materials="EXPORT", export_image_format="NONE", export_tangents=False, export_def_bones=False)
