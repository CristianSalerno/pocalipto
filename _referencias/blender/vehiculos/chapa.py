"""Chapa: superficies curvas de carrocería que se cortan con prismas para sacar puertas, capó, ventanas…

Idea: se hace UNA superficie lisa (el cuerpo, la cabina) y cada panel es un pedazo de ella. Así los paneles
encajan perfecto, los vidrios siguen la curva y los reflejos corren sin saltos de una puerta a la otra.
"""
from nucleo import *


class Prisma:
    """Cortador: un polígono extruido por un eje.
    eje "x": polígono (z, y) visto de costado · eje "y": (x, z) visto de arriba · eje "z": (x, y) visto de frente."""

    def __init__(self, eje, poligono, desde, hasta):
        self.eje, self.pol, self.desde, self.hasta = eje, list(poligono), desde, hasta

    def mas(self, d):
        return Prisma(self.eje, agrandar(self.pol, d), self.desde, self.hasta)

    def espejo(self):
        """El mismo corte del otro lado (x -> -x)."""
        if self.eje == "x":
            return Prisma("x", self.pol, -self.hasta, -self.desde)
        return Prisma(self.eje, espejo_pol(self.pol), self.desde, self.hasta)

    def _pto(self, a, b, h):
        return {"x": (h, b, a), "y": (a, h, b), "z": (a, b, h)}[self.eje]

    def malla(self):
        n = len(self.pol)
        v = [Vector(self._pto(a, b, h)) for h in (self.desde, self.hasta) for a, b in self.pol]
        f = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))]
        f += [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)]
        # orientar hacia fuera
        c = sum(v, Vector()) / len(v); vol = 0
        for q in f:
            for k in range(1, len(q) - 1):
                vol += (v[q[0]] - c).dot((v[q[k]] - c).cross(v[q[k + 1]] - c))
        if vol < 0: f = [tuple(reversed(q)) for q in f]
        return v, f


def circulo(cz, cy, r, seg=28):
    """Polígono redondo (para pasos de rueda, faros…)."""
    return [(cz + r * math.cos(2 * math.pi * i / seg), cy + r * math.sin(2 * math.pi * i / seg)) for i in range(seg)]


def rect(a0, b0, a1, b1, r=0.0, pasos=4):
    p = [(a0, b0), (a1, b0), (a1, b1), (a0, b1)]
    return redondear(p, r, pasos) if r else p


class Superficie:
    def __init__(self, v, f):
        self.v, self.f = [Vector(p) for p in v], [tuple(q) for q in f if len(set(q)) > 2]
        n = [Vector() for _ in self.v]
        for q in self.f:
            a = (self.v[q[2 % len(q)]] - self.v[q[0]]).cross(self.v[q[-1]] - self.v[q[1]]) if len(q) == 4 else \
                (self.v[q[1]] - self.v[q[0]]).cross(self.v[q[2]] - self.v[q[0]])
            if a.length > 1e-12:
                a = a.normalized() * min(a.length, .004)
            for k in q: n[k] += a
        self.n = [x.normalized() if x.length > 1e-12 else Vector((0, 1, 0)) for x in n]
        self.tri = [(q[0], q[i], q[i + 1]) for q in self.f for i in range(1, len(q) - 1)]
        self.bvh = BVHTree.FromPolygons(self.v, self.tri)

    def normal(self, p):
        q, _, i, _ = self.bvh.find_nearest(p)
        a, b, c = self.tri[i]
        from mathutils.interpolate import poly_3d_calc
        w = poly_3d_calc([self.v[a], self.v[b], self.v[c]], q)
        n = self.n[a] * w[0] + self.n[b] * w[1] + self.n[c] * w[2]
        return n.normalized() if n.length > 1e-9 else self.n[a]

    def punto_costado(self, z, y, lado=1):
        """Punto de la superficie visto de costado (para manijas, espejos, molduras). Devuelve (punto, normal)."""
        h = self.bvh.ray_cast(Vector((lado * 5, y, z)), Vector((-lado, 0, 0)))
        return (h[0], self.normal(h[0])) if h[0] else (Vector((lado * .8, y, z)), Vector((lado, 0, 0)))

    def punto_frente(self, x, y, atras=False):
        s = 1 if atras else -1
        h = self.bvh.ray_cast(Vector((x, y, s * 9)), Vector((0, 0, -s)))
        return (h[0], self.normal(h[0])) if h[0] else (Vector((x, y, s * 2)), Vector((0, 0, s)))

    def punto_arriba(self, x, z):
        h = self.bvh.ray_cast(Vector((x, 9, z)), Vector((0, -1, 0)))
        return (h[0], self.normal(h[0])) if h[0] else (Vector((x, 1, z)), Vector((0, 1, 0)))

    # ------------------------------------------------ cortar
    def cortar(self, dentro=(), fuera=()):
        """Pedazo de la superficie que queda dentro de TODOS los prismas 'dentro' y fuera de todos los 'fuera'."""
        me = bpy.data.meshes.new("s"); me.from_pydata(self.v, [], self.f)
        ob = bpy.data.objects.new("s", me); bpy.context.scene.collection.objects.link(ob)
        cor = []
        for op, lista in (("INTERSECT", dentro), ("DIFFERENCE", fuera)):
            for pr in lista:
                mc = bpy.data.meshes.new("c"); mc.from_pydata(*[pr.malla()[0], [], pr.malla()[1]])
                oc = bpy.data.objects.new("c", mc); bpy.context.scene.collection.objects.link(oc)
                md = ob.modifiers.new("b", "BOOLEAN"); md.operation = op; md.object = oc; md.solver = "EXACT"
                cor.append(oc)
        bpy.context.view_layer.update()
        r = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
        # solo quedan las caras que están sobre la superficie (las tapas del cortador, fuera)
        vs = [v.co.copy() for v in r.vertices]; fs = []
        for p in r.polygons:
            c = p.center
            q, _, i, d = self.bvh.find_nearest(c)
            if q is not None and d < .004 and abs(p.normal.dot(self.normal(c))) > .6:
                fs.append(tuple(p.vertices) if p.normal.dot(self.normal(c)) > 0 else tuple(reversed(p.vertices)))
        for o in cor + [ob]:
            m = o.data; bpy.data.objects.remove(o); bpy.data.meshes.remove(m)
        bpy.data.meshes.remove(r)
        return vs, fs

    def panel(self, pz, mat, dentro=(), fuera=(), espesor=.018, corrido=0.0, canto=True, mat_canto=None, mat_dentro=None):
        """Dibuja un pedazo de la superficie en la pieza pz.
        corrido: metros hacia fuera (+) o adentro (-). canto: dobla el borde hacia adentro 'espesor' (chapa con cuerpo).
        mat_dentro: además le pone una piel por dentro (techo tapizado, puertas)."""
        vs, fs = self.cortar(dentro, fuera)
        if not fs:
            print("AVISO: panel vacío en", pz.nombre); return
        usados = sorted({i for f in fs for i in f})
        ns = {i: self.normal(vs[i]) for i in usados}
        idx = {i: pz.vert(vs[i] + ns[i] * corrido) for i in usados}
        for f in fs:
            pz.cara([idx[i] for i in f], mat, [ns[i] for i in f])
        if canto:
            aristas = {}
            for f in fs:
                for a, b in zip(f, f[1:] + f[:1]):
                    aristas[(a, b)] = 1
            for (a, b) in aristas:
                if (b, a) in aristas: continue
                pa, pb = vs[a] + ns[a] * corrido, vs[b] + ns[b] * corrido
                if (pa - pb).length < 1e-6: continue
                qa, qb = pa - ns[a] * espesor, pb - ns[b] * espesor
                pz.cara([pz.vert(pa), pz.vert(qa), pz.vert(qb), pz.vert(pb)], mat_canto or mat)
        if mat_dentro:
            id2 = {i: pz.vert(vs[i] + ns[i] * (corrido - espesor)) for i in usados}
            for f in fs:
                pz.cara([id2[i] for i in reversed(f)], mat_dentro, [-ns[i] for i in reversed(f)])

    def vidrio(self, pz, prisma, dentro=(), marco=.012, hundido=.007, mat_marco="goma", mat="vidrio"):
        """Vidrio que tapa el hueco cortado con 'prisma', con su burlete de goma alrededor."""
        self.panel(pz, mat, [prisma.mas(.002)] + list(dentro), corrido=-hundido, canto=False)
        if marco:
            self.panel(pz, mat_marco, [prisma.mas(.003)] + list(dentro), [prisma.mas(-marco)], corrido=-hundido + .004, espesor=.008)


# ------------------------------------------------------------------ superficies por anillos
def contorno(ancho, zf, zr, rf=(.35, .25), rr=(.35, .2), comba_f=.05, comba_r=.03, planta=None, n=(12, 7, 34)):
    """Contorno visto de arriba, antihorario desde arriba en Godot (empieza atrás en el centro, sigue por la derecha).
    rf/rr = (radio en x, radio en z) de las esquinas; comba = cuánto sale el centro del frente respecto a los lados.
    n = puntos (frente recto, esquina, costado). Devuelve [(x, z)] de la mitad derecha + la izquierda."""
    nf, nc, nl = n
    planta = planta or (lambda z: 1.0)
    def extremo(z0, s, r, comba):
        rx, rz = min(r[0], ancho * .98), r[1]; xr = ancho - rx; out = []
        for i in range(nf // 2 + 1):
            x = xr * i / (nf // 2); out.append((x, z0 + s * comba * (x / ancho) ** 2))
        for i in range(1, nc + 1):
            a = math.pi / 2 * i / nc; x = xr + rx * math.sin(a)
            out.append((x, z0 + s * (comba * (x / ancho) ** 2 + rz * (1 - math.cos(a)))))
        return out
    fr = extremo(zf, 1, rf, comba_f); tr = extremo(zr, -1, rr, comba_r)
    z1, z0 = tr[-1][1], fr[-1][1]
    lado = [(ancho, z1 + (z0 - z1) * i / nl) for i in range(1, nl)]
    der = tr + lado + list(reversed(fr))
    der = [(x * planta(z), z) for x, z in der]
    return der + [(-x, z) for x, z in reversed(der[1:-1])]


def por_anillos(anillos, abajo=False):
    """Superficie con los anillos (listas de Vector, misma cantidad) de abajo hacia arriba. El último se cierra al medio."""
    v, f, k = [], [], len(anillos[0])
    for a in anillos: v += a
    for i in range(len(anillos) - 1):
        for j in range(k):
            j2 = (j + 1) % k
            f.append((i * k + j, i * k + j2, (i + 1) * k + j2, (i + 1) * k + j))
    # cierre del último anillo: tira entre la mitad derecha y la izquierda
    b = (len(anillos) - 1) * k; h = k // 2
    for j in range(h):
        a1, a2 = b + j, b + j + 1
        c1, c2 = b + (k - j) % k, b + (k - j - 1) % k
        f.append((a1, a2, c2, c1))
    s = Superficie(v, f)
    # asegurar que mira hacia fuera
    m = max(range(len(v)), key=lambda i: v[i].x)
    if s.n[m].x < 0:
        s = Superficie(v, [tuple(reversed(q)) for q in f])
    return s


def cuerpo(p):
    """Parte baja del auto (de los zócalos al capó). 'p' es un dict:
      zf, zr           punta y cola en Z (zf negativo)
      ancho            medio ancho máximo
      hombro           [(z, y)] altura de la línea donde empieza el capó / la ventanilla
      bajo             [(z, y)] borde de abajo
      perfil           [(t, metros hacia adentro)] t=0 abajo, 1 en el hombro (0 = panza, el punto más ancho)
      frente, cola     [(t, metros hacia atrás/adelante)] silueta de la trompa y de la cola
      rf, rr, comba_f, comba_r   esquinas y curva vistas de arriba (ver contorno)
      planta           [(z, factor)] angosta la punta o la cola
      corona           cuánto sube el capó en el medio; o [(z, metros)]
      canto            radio del canto entre el costado y el capó
      ruedas           [(z, y, radio del paso)]; aleta = cuánto se ensancha alrededor
      bulto            función (x, z) -> metros que se suman a la altura del capó (tomas, nervios)
      costilla         función (z, y) -> metros hacia fuera en el costado (nervios, líneas de carácter)
    """
    ho, ba, pe = curva(p["hombro"]), curva(p["bajo"]), curva(p["perfil"])
    fr, co = curva(p.get("frente", [(0, 0)])), curva(p.get("cola", [(0, 0)]))
    pl = curva(p.get("planta", [(0, 1)])); rs = p.get("canto", .05)
    cor = p.get("corona", .04); cor = curva(cor) if isinstance(cor, list) else (lambda z, c=cor: c)
    bulto = p.get("bulto", lambda x, z: 0); cost = p.get("costilla", lambda z, y: 0)
    n = p.get("n", (12, 6, 26)); W = p["ancho"]
    ts = p.get("niveles") or sorted({round(t, 4) for t, _ in p["perfil"]} | {i / 10 for i in range(11)})
    def anillo(t, metido=0, sube=None):
        w = W - pe(t)
        c = contorno(w, p["zf"] + fr(t), p["zr"] - co(t), p.get("rf", (.35, .25)), p.get("rr", (.3, .2)),
                     p.get("comba_f", .06), p.get("comba_r", .03), pl, n)
        out = []
        for x, z in c:
            y = ba(z) + (ho(z) - rs - ba(z)) * t
            s = 1 if x > 0 else -1
            if abs(x) > w * .6 and metido == 0:
                x += s * cost(z, y)
                for rz, ry, rr_ in p.get("ruedas", []):
                    d = math.hypot(z - rz, y - ry) - rr_
                    if d > -.1: x += s * p.get("aleta", .012) * math.exp(-(max(d, 0) / .06) ** 2)
            out.append((x, y, z))
        return out
    an = [[Vector(q) for q in anillo(t)] for t in ts]
    top = an[-1]; k = len(top)
    cen = [Vector((0, 0, max(p["zf"] + .45, min(p["zr"] - .35, q.z)))) for q in top]
    dirs = []
    for i, q in enumerate(top):
        t = top[(i + 1) % k] - top[i - 1]; m = Vector((-t.z, 0, t.x)); m.normalize()
        if m.dot(Vector((cen[i].x - q.x, 0, cen[i].z - q.z))) < 0: m = -m
        dirs.append(m)
    def tapa(x, z, borde):
        w = max(.3, W * pl(z))
        return ho(z) + cor(z) * (1 - min(1, abs(x) / w) ** 2.2) + bulto(x, z) * borde
    for g in (25, 50, 72, 90):
        a = math.radians(g); r = []
        for q, d in zip(top, dirs):
            pt = q + d * rs * (1 - math.cos(a)); yb = ho(pt.z) - rs + rs * math.sin(a)
            extra = tapa(pt.x, pt.z, 0) - ho(pt.z)
            r.append(Vector((pt.x, yb + extra * (g / 90) ** 2, pt.z)))
        an.append(r)
    base = an[-1]
    for u in p.get("tapa", (.06, .14, .24, .36, .5, .64, .78, .9, .985)):
        r = []
        for q, c in zip(base, cen):
            x = q.x * (1 - u); z = q.z + (c.z - q.z) * u
            r.append(Vector((x, tapa(x, z, min(1, u / .12)), z)))
        an.append(r)
    s = por_anillos(an); s.p = p; s.hombro, s.bajo = ho, ba
    return s


def cabina(p):
    """Parte alta (vidrios y techo). 'p':
      z_parabrisas=(abajo, arriba)   z_luneta=(abajo, arriba)
      y_bajo     número o [(z, y)]  (metido 3-6 cm dentro del cuerpo)
      techo      [(z, y)] altura del borde del techo;  corona = cuánto sube en el medio
      ancho=(abajo, arriba)          medias medidas
      rf, rr, comba_f, comba_r, canto, panza (curva del costado hacia fuera)
    """
    yb = p["y_bajo"]; yb = curva(yb) if isinstance(yb, list) else (lambda z, c=yb: c)
    te = curva(p["techo"]); rs = p.get("canto", .06); W0, W1 = p["ancho"]; panza = p.get("panza", .015)
    zp, zl = p["z_parabrisas"], p["z_luneta"]; cor = p.get("corona", .035); n = p.get("n", (12, 6, 22))
    def anillo(s):
        w = W0 + (W1 - W0) * s + panza * 4 * s * (1 - s)
        a, b = zp[0] + (zp[1] - zp[0]) * s, zl[0] + (zl[1] - zl[0]) * s
        k = p.get("curva_parabrisas", .02) * 4 * s * (1 - s)
        c = contorno(w, a - k, b + p.get("curva_luneta", .02) * 4 * s * (1 - s), p.get("rf", (.18, .16)), p.get("rr", (.16, .14)),
                     p.get("comba_f", .09), p.get("comba_r", .06), None, n)
        # la altura del techo se toma en la z que ese punto va a tener arriba
        return [Vector((x, yb(z) + (te(zp[1] + (z - a) / max(.01, b - a) * (zl[1] - zp[1])) - rs - yb(z)) * s, z)) for x, z in c]
    an = [anillo(i / 6) for i in range(7)]
    top = an[-1]; k = len(top); zm0, zm1 = zp[1] + .35, zl[1] - .3
    if zm0 > zm1: zm0 = zm1 = (zm0 + zm1) / 2
    cen = [Vector((0, 0, max(zm0, min(zm1, q.z)))) for q in top]
    dirs = []
    for i, q in enumerate(top):
        t = top[(i + 1) % k] - top[i - 1]; m = Vector((-t.z, 0, t.x)).normalized()
        if m.dot(Vector((-q.x, 0, cen[i].z - q.z))) < 0: m = -m
        dirs.append(m)
    for g in (22, 45, 68, 90):
        a = math.radians(g)
        an.append([Vector((q.x + d.x * rs * (1 - math.cos(a)), te(q.z) - rs + rs * math.sin(a), q.z + d.z * rs * (1 - math.cos(a))))
                   for q, d in zip(top, dirs)])
    base = an[-1]
    for u in (.08, .2, .36, .55, .75, .95):
        r = []
        for q, c in zip(base, cen):
            x = q.x * (1 - u); z = q.z + (c.z - q.z) * u
            r.append(Vector((x, te(z) + cor * (1 - (1 - u) ** 2.2), z)))
        an.append(r)
    s = por_anillos(an); s.p = p; s.techo, s.y_bajo = te, yb
    def silueta(m_del, m_tras, m_abajo, m_arriba, pasos=8):
        """Polígono (z, y) de la zona de ventanillas, metido esos márgenes desde parabrisas, luneta, cintura y techo."""
        rf, rr = p.get("rf", (.18, .16))[1] + p.get("comba_f", .09), p.get("rr", (.16, .14))[1] + p.get("comba_r", .06)
        za, zb = zp[1] + rf + m_del, zl[1] - rr - m_tras
        arriba = [(zb + (za - zb) * i / pasos, te(zb + (za - zb) * i / pasos) - rs - m_arriba) for i in range(pasos + 1)]
        z0, z1 = zp[0] + rf + m_del, zl[0] - rr - m_tras
        # estirar las líneas de los parantes hasta la cintura
        ya, y0 = arriba[-1][1], yb(z0); k = (y0 + m_abajo - y0) / max(.05, te(zp[1]) - y0)
        ab = [(z0 + (za - z0) * k, y0 + m_abajo)] + [(z0 + (z1 - z0) * i / pasos, yb(z0 + (z1 - z0) * i / pasos) + m_abajo) for i in range(1, pasos)]
        k2 = m_abajo / max(.05, te(zl[1]) - yb(z1)); ab.append((z1 + (zb - z1) * k2, yb(z1) + m_abajo))
        return ab + arriba
    s.silueta = silueta
    def frente(m_lado, m_abajo, m_arriba, atras=False):
        """Polígono (x, y) del parabrisas (o la luneta) con esos márgenes."""
        z0, z1 = zl if atras else zp
        y0, y1 = yb(z0) + m_abajo, te(z1) - rs - m_arriba
        f = lambda y: W0 + (W1 - W0) * (y - yb(z0)) / max(.05, te(z1) - rs - yb(z0)) - m_lado
        return [(-f(y0), y0), (f(y0), y0), (f(y1), y1), (-f(y1), y1)]
    s.frente = frente
    return s
