"""Agregados para los vehículos grandes y de caños (bus, blindado, buggy, tractor, acoplado). Se usa encima de taller.py."""
from taller import *
from mathutils.geometry import tessellate_polygon


def pintar(uno, dos_=None):
    """Color de fábrica de este vehículo (solo la foto y el valor por defecto: el juego puede cambiarlo)."""
    for n, c in (("pintura", uno), ("pintura2", dos_)):
        if c: i = IDX[n]; TABLA[i] = (n, c) + TABLA[i][2:]


class Plano:
    """Un plano con ejes propios: P(a, b, h) da el punto; la normal (hacia fuera) es ea × eb."""
    def __init__(self, o, ea, eb):
        self.o = Vector(o); self.ea = Vector(ea).normalized(); self.n = self.ea.cross(Vector(eb)).normalized(); self.eb = self.n.cross(self.ea)

    def P(self, a, b, h=0): return self.o + self.ea * a + self.eb * b + self.n * h

    def dd(self, p):
        d = Vector(p) - self.o; return (d.dot(self.ea), d.dot(self.eb))

    def chapa(self, pz, pol, huecos=(), g=.05, mat="pintura", bisel=.006, mat_dentro=None, mat_canto=None):
        """Plancha plana con agujeros y canto biselado. La cara de fuera queda en h=0."""
        pol = list(pol); pol = pol if area(pol) > 0 else pol[::-1]; pz.trozo()
        hs = [h if area(h) < 0 else h[::-1] for h in map(list, huecos)]
        def tapa(aros, h, m, s):
            pts = [q for a in aros for q in a]; idx = [pz.vert(self.P(a, b, h)) for a, b in pts]
            for t in tessellate_polygon([[Vector((a, b, 0)) for a, b in ar] for ar in aros]):
                ar_ = area([pts[i] for i in t])
                if abs(ar_) < 1e-9: continue
                if (ar_ > 0) != (s > 0): t = t[::-1]
                pz.cara([idx[i] for i in t], m, [self.n * s] * 3)
        ch = [agrandar(pol, -bisel)] + [agrandar(h[::-1], bisel)[::-1] for h in hs]
        ok = all(len(a) == len(b) for a, b in zip(ch, [pol] + hs)) and bisel > 0
        fr = ch if ok else [pol] + hs
        tapa(fr, 0, mat, 1); tapa([pol] + hs, -g, mat_dentro or mat, -1)
        for c, a in zip(fr, [pol] + hs):
            n = len(a); f = lambda q, h: [pz.vert(self.P(x, y, h)) for x, y in q]
            if ok:
                u, w = f(c, 0), f(a, -bisel)
                for i in range(n): j = (i + 1) % n; pz.cara([w[i], w[j], u[j], u[i]], mat)
            u, w = f(a, -bisel if ok else 0), f(a, -g)
            for i in range(n): j = (i + 1) % n; pz.cara([w[i], w[j], u[j], u[i]], mat_canto or mat)

    def bulones(self, pz, pol, paso=.12, r=.011, mat="metal_osc", h=0, cerrado=True):
        """Bulones hexagonales siguiendo un polígono."""
        n = len(pol)
        for i in range(n if cerrado else n - 1):
            a, b = Vector(pol[i]), Vector(pol[(i + 1) % n]); k = max(1, round((b - a).length / paso))
            for j in range(k + (0 if cerrado or i < n - 2 else 1)):
                q = a.lerp(b, j / k); revolucion(pz, self.P(q.x, q.y, h), self.n, [(r, -.002), (r, .006), (r * .7, .009), (0, .009)], mat, 6)


def plano3(p0, p1, p2):
    """Plano que pasa por tres puntos (antihorario visto de fuera), con el eje a de p0 a p1."""
    p0, p1, p2 = Vector(p0), Vector(p1), Vector(p2); e = (p1 - p0).normalized(); n = e.cross(p2 - p0)
    return Plano(p0, e, n.cross(e))


def placa(pz, pts, huecos=(), **k):
    """Plancha con esquinas en puntos 3D del mismo plano, antihorarios vistos de fuera."""
    q = plano3(*pts[:3]); q.chapa(pz, [q.dd(p) for p in pts], huecos, **k); return q


def firme(sup):
    """La misma superficie en triángulos: así los cortes no pierden caras alabeadas."""
    s = Superficie(sup.v, [(f[0], f[i], f[i + 1]) for f in sup.f for i in range(1, len(f) - 1)])
    for k, v in sup.__dict__.items(): s.__dict__.setdefault(k, v)
    return s


def esp(p):
    return V(-p[0], p[1], p[2])


def luz(pz, c, n, r, mat, base="plastico", alto=.02):
    """Luz redonda de posición: base negra y domo de color."""
    sg = 10 if r < .03 else 16
    revolucion(pz, c, n, [(r * 1.18, -.012), (r, .012)], base, sg)
    revolucion(pz, c, n, [(r, .008), (r * .8, alto), (0, alto * 1.35)], mat, sg)


def cano(pz, pts, r=.02, mat="pintura", codo=.06, seg=9, pasos=4):
    barrido(pz, codos(pts, codo, pasos) if len(pts) > 2 else pts, r, mat, seg)


def cano2(pz, pts, r=.02, mat="pintura", codo=.06, seg=9):
    """El caño y su espejo."""
    cano(pz, pts, r, mat, codo, seg); cano(pz, [esp(p) for p in pts], r, mat, codo, seg)


def resorte(pz, a, b, r, hilo=.007, vueltas=7, mat="metal"):
    """Amortiguador con espiral."""
    a, b = Vector(a), Vector(b); t = (b - a); u, w = marco_perp(t); n = vueltas * 10
    tubo(pz, a, a.lerp(b, .55), r * .55, "metal_osc", 10); tubo(pz, a.lerp(b, .5), b, r * .3, "cromo", 8)
    barrido(pz, [a.lerp(b, .12 + .76 * i / n) + (u * math.cos(2 * math.pi * i / 10) + w * math.sin(2 * math.pi * i / 10)) * r for i in range(n + 1)], hilo, mat, 5)


def marcas_comunes(largo_f, largo_t, w, faros, motor_, escape_, tanque, z_lado=0.):
    for l, s in (("i", -1), ("d", 1)): marca("faro_" + l, V(s * faros[0], faros[1], faros[2]))
    marca("humo_motor", motor_, Y, Z); marca("escape", escape_, V(0, .3, 1)); marca("tanque", tanque, V(math.copysign(1, tanque[0]), 0, 0))
    marca("trepar_1", V(0, 0, largo_f), Z); marca("trepar_2", V(-w, 0, z_lado), X); marca("trepar_3", V(w, 0, z_lado), -X); marca("trepar_4", V(0, 0, largo_t), -Z)


def plaza(n, cadera, pies, mira=(0, 0, -1)):
    marca("asiento_%d" % n, cadera, mira); marca("asiento_%d_pie" % n, pies, mira)


_relieve = mallar_texto
def mallar_texto(pz, texto, centro, ea, eb, alto, mat, grosor=.003, fuente="Bangers.ttf", ancho_max=None):
    """Letrero pintado: letras planas y livianas (sin costados). Reemplaza al de relieve en estos vehículos."""
    cu = bpy.data.curves.new("t", "FONT"); cu.body = texto
    cu.font = bpy.data.fonts.load(os.path.join(REPO, "assets", "fuentes", fuente), check_existing=True)
    cu.resolution_u, cu.align_x, cu.align_y = 1, "CENTER", "CENTER"
    ob = bpy.data.objects.new("t", cu); bpy.context.scene.collection.objects.link(ob); bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    q = [(v.co.x, v.co.y) for v in me.vertices]; x0, x1 = min(a for a, _ in q), max(a for a, _ in q); y0, y1 = min(b for _, b in q), max(b for _, b in q)
    esc = alto / (y1 - y0); ex = esc if ancho_max is None else min(esc, ancho_max / (x1 - x0))
    ea, eb = Vector(ea).normalized(), Vector(eb).normalized(); n = ea.cross(eb); c = Vector(centro) + n * max(.0015, grosor / 2)
    base = [pz.vert(c + ea * (a - (x0 + x1) / 2) * ex + eb * (b - (y0 + y1) / 2) * esc) for a, b in q]
    for f in me.polygons: pz.cara([base[i] for i in (f.vertices if f.normal.z > 0 else reversed(f.vertices))], mat)
    bpy.data.objects.remove(ob); bpy.data.curves.remove(cu); bpy.data.meshes.remove(me)


def chapita(pz, c, n, texto, ancho=.30, alto=.10, mat="d8d4c0", letras="22336a", arriba=Y):
    """Patente liviana."""
    n = Vector(n).normalized(); eb = Vector(arriba); ea = eb.cross(n).normalized(); eb = n.cross(ea)
    extruir(pz, rect(-ancho / 2, -alto / 2, ancho / 2, alto / 2, .01, 2), c, ea, eb, .005, color(mat), .001)
    mallar_texto(pz, texto, Vector(c) + n * .0026, ea, eb, alto * .55, color(letras), .001, ancho_max=ancho * .85)
    mallar_texto(pz, "STAY WEIRD", Vector(c) + n * .0026 + eb * alto * .38, ea, eb, alto * .12, color(letras), .001)


def recta(pz, a, b, n, alto, sale, mat):
    """Moldura recta pegada a una pared: a → b, n = hacia fuera."""
    a, b = Vector(a), Vector(b); t = (b - a).normalized(); n = Vector(n).normalized()
    caja(pz, (a + b) / 2 + n * sale / 2, (alto, sale / 2 + .003, (b - a).length / 2), mat, .004, (n.cross(t), n, t), 1)


def rueda_v(nombre, centro, r, ancho, lado, rl, mat, n=16, alto=.035, seg=22, mat_taza="metal", hondo=.45, bulones=6, sesgo=.62, padre=None, guias=0):
    """Rueda liviana (~1000 triángulos) con tacos en V. n = tacos por lado; rl = radio de la llanta."""
    c = Vector(centro); g = pieza(nombre, c, padre, oxido=.22); e = X * lado; w = ancho / 2; rb = r - alto; h = r - rl
    revolucion(g, c, e, [(rl * .97, -w * .80), (rl + h * .35, -w * .98), (rb - h * .22, -w * .97), (rb - .004, -w * .72), (rb, 0), (rb - .004, w * .72), (rb - h * .22, w * .97), (rl + h * .35, w * .98), (rl * .97, w * .80)], "goma", seg)
    revolucion(g, c, e, [(rl * .99, w * .80), (rl * 1.04, w * .92), (rl * .97, w * .93), (rl * .90, w * .78), (rl * .86, w * hondo), (rl * .50, w * (hondo - .08)), (rl * .40, w * (hondo + .16)), (rl * .30, w * (hondo + .18))], mat, seg)
    revolucion(g, c, e, [(rl * .30, w * (hondo + .16)), (rl * .27, w * (hondo + .42)), (rl * .12, w * (hondo + .50)), (0, w * (hondo + .50))], mat_taza, 12)
    revolucion(g, c, e, [(0, -w * .3), (rl * .88, -w * .35), (rl * 1.02, -w * .82)], "metal_osc", seg)
    for i in range(bulones):
        a = 2 * math.pi * i / bulones; revolucion(g, c + V(0, math.cos(a), math.sin(a)) * rl * .62, e, [(.013 + rl * .02, w * (hondo - .08)), (.012 + rl * .02, w * (hondo - .08) + .014), (0, w * (hondo - .08) + .017)], "metal", 6)
    P = lambda x, a, q: c + V(x, q * math.cos(a), -q * math.sin(a))
    paso = 2 * math.pi / n; gr = paso * .20
    for s in (-1, 1):
        for i in range(n):
            a0 = paso * (i + (.5 if s > 0 else 0)); a1 = a0 - paso * sesgo; cr = lambda f: [(s * w * -.05, a0, r), (s * w * .72, a1, r - .004), (s * w * 1.0, a1 - paso * .06, rb - h * .20)][f]
            ar, ab = [], []
            for f in range(3):
                x, a, q = cr(f); g1 = gr * (1.0 if f < 2 else 1.15); b_ = q - alto * 1.1 if f < 2 else q - alto * .6; xb = x if f < 2 else x - s * w * .10
                ar.append((g.vert(P(x, a - g1, q)), g.vert(P(x, a + g1, q)))); ab.append((g.vert(P(xb, a - g1 * 1.25, b_)), g.vert(P(xb, a + g1 * 1.25, b_))))
            def ca(l): g.cara(l if s > 0 else l[::-1], "goma")
            for f in (0, 1):
                ca([ar[f][0], ar[f + 1][0], ar[f + 1][1], ar[f][1]]); ca([ab[f][0], ab[f + 1][0], ar[f + 1][0], ar[f][0]]); ca([ar[f][1], ar[f + 1][1], ab[f + 1][1], ab[f][1]])
            ca([ab[0][0], ar[0][0], ar[0][1], ab[0][1]]); ca([ar[2][0], ab[2][0], ab[2][1], ar[2][1]])
    return g


def bloque(pz, c, medio, mat, ejes=EJES):
    """Caja de 12 triángulos, para lo que se repite mucho."""
    c = Vector(c); a, b, d = (Vector(e).normalized() for e in ejes); m = medio
    if a.cross(b).dot(d) < 0: d = -d
    v = [pz.vert(c + a * i * m[0] + b * j * m[1] + d * k * m[2]) for k in (-1, 1) for j in (-1, 1) for i in (-1, 1)]
    for l in ((4, 5, 7, 6), (1, 0, 2, 3), (5, 1, 3, 7), (0, 4, 6, 2), (6, 7, 3, 2), (0, 1, 5, 4)): pz.cara([v[i] for i in l], mat)


def muelle(pz, a, b, r, hilo, vueltas, mat):
    """Resorte liviano."""
    a, b = Vector(a), Vector(b); e = (b - a).normalized(); u = e.cross(X if abs(e.x) < .8 else Z).normalized(); w = e.cross(u); n = vueltas * 7
    barrido(pz, [a.lerp(b, i / n) + (u * math.cos(i * 2 * math.pi / 7) + w * math.sin(i * 2 * math.pi / 7)) * r for i in range(n + 1)], hilo, mat, 3)


def volante_fino(centro, inclinado, r, mat="goma", mat_centro="metal", radios=3, gordo=.013, seg=20):
    """Volante de ~400 triángulos; +Y local = eje, como el de `partes`."""
    c = Vector(centro); t = math.radians(inclinado); n = V(0, math.cos(t), math.sin(t)); f = V(0, math.sin(t), -math.cos(t))
    g = pieza("volante", c, arriba=n); P = lambda a, q, h=0: c + (X * math.cos(a) + f * math.sin(a)) * q + n * h
    barrido(g, [P(2 * math.pi * i / seg, r) for i in range(seg)], gordo, mat, 7, cerrado=True)
    for i in range(radios): a = math.pi / 2 + math.pi + 2 * math.pi * i / radios; barrido(g, [P(a, r * .15, -.025), P(a, r * .6, -.014), P(a, r * .98)], .011, mat_centro, 5, ovalo=(1.5, .5), giro_ref=n)
    revolucion(g, c, n, [(.024, -.06), (.040, -.03), (.040, -.008), (.030, .004), (0, .008)], mat_centro, 12)
    return g


def pedales_finos(pz, x, y, z, cuantos=3):
    for dx in ((-.10, 0, .11), (0, .11))[cuantos == 2]: bloque(pz, V(x + dx, y + .10, z), (.028, .036, .006), "goma", (X, V(0, .85, -.5), V(0, .5, .85))); tubo(pz, V(x + dx, y + .09, z - .01), V(x + dx, y + .02, z - .10), .008, "metal_osc", 5)
