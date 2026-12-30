"""Vehículo derivado: toma el script de uno que ya existe, le cambia textos y colores, le suma o saca cosas y lo guarda con otra clave.
Así una aldea tiene los suyos sin copiar cien líneas, y si se arregla el de base, se arreglan todos.

    from derivado import derivar
    def adornos(n):            # n = todo lo que definió el script de base (n.V, n.caja, n.PIEZAS, n.R…)
        n.caja(n.p, n.V(0, 1, 0), (.1, .1, .1), "madera")
    derivar("camioneta", "fm_bertha", [("texto viejo", "texto nuevo")], adornos)

Cada texto viejo tiene que estar en el script de base: si no está, avisa y no arma nada."""
import os, sys
from types import SimpleNamespace
AQUI = os.path.dirname(os.path.abspath(__file__))
FINALES = ("terminar(", "fin(", "listo(")


def derivar(base, clave, cambios=(), adornos=None, final=None):
    """final: reemplaza la última línea del script (la que exporta y saca fotos)."""
    if AQUI not in sys.path: sys.path.insert(0, AQUI)
    ruta = os.path.join(AQUI, base + ".py")
    texto = open(ruta, encoding="utf-8").read()
    for viejo, nuevo in cambios:
        assert viejo in texto, "en %s.py ya no está: %s" % (base, viejo[:80])
        texto = texto.replace(viejo, nuevo)
    lineas = texto.rstrip().split("\n")
    ultima = max(i for i, l in enumerate(lineas) if l.startswith(FINALES))
    cierre = final or lineas[ultima].replace('"%s"' % base, '"%s"' % clave)
    assert '"%s"' % clave in cierre, "el final de %s.py no nombra la clave" % base
    n = {"__name__": "__main__", "__file__": ruta}
    exec(compile("\n".join(lineas[:ultima]), ruta, "exec"), n)
    if adornos: adornos(SimpleNamespace(**n))
    if os.environ.get("PIEZAS"):                            # PIEZAS=1: lista las piezas con su caja, para saber de dónde agarrarse
        for k, q in n["PIEZAS"].items():
            if q.v: print("== %-20s %s" % (k, "  ".join("%s %.2f..%.2f" % (e, min(v[i] for v in q.v), max(v[i] for v in q.v)) for i, e in enumerate("xyz"))))
        for m in n["MARCAS"]: print("== marca %-16s %.2f %.2f %.2f" % (m[0], *m[1]))
    exec(compile(cierre, ruta, "exec"), n)


def quitar_caras(pz, si):
    """Saca de una pieza las caras cuyo centro cumple 'si' (para cortar un techo)."""
    f, m, g, nn = [], [], [], {}
    for i, c in enumerate(pz.f):
        if si(sum((pz.v[k] for k in c[1:]), pz.v[c[0]].copy()) / len(c)): continue
        if i in pz.n: nn[len(f)] = pz.n[i]
        f.append(c); m.append(pz.m[i]); g.append(pz.g[i])
    pz.f, pz.m, pz.g, pz.n = f, m, g, nn


def subir(n, cuanto, menos=("rueda_",)):
    """Levanta todo el vehículo (piezas y marcas) menos lo que empieza con 'menos'."""
    d = n.V(0, cuanto, 0)
    for k, q in n.PIEZAS.items():
        if k.startswith(menos): continue
        q.v = [v + d for v in q.v]; q.origen = q.origen + d
    n.MARCAS[:] = [(a, p + d, *r) for a, p, *r in n.MARCAS]


def cuerno(n, pz, a, lado, largo=.47, sube=.23, r=.036, atras=0.0):
    """Un cuerno de vaca texana: sale para el costado y dobla para arriba, con la punta oscura."""
    pts = n.bezier3(a, a + n.V(lado * largo * .45, -.02, atras), a + n.V(lado * largo * .95, .02, atras), a + n.V(lado * largo, sube, atras * .5), 10)
    n.barrido(pz, pts[:9], [r * (1 - (i / 10) ** 1.6 * .88) for i in range(9)], n.color("e9dfc4"), 10)
    n.barrido(pz, pts[8:], [r * (1 - (i / 10) ** 1.6 * .88) for i in range(8, 11)], n.color("3a2c22"), 10)


def manchas(n, pz, desde, hacia, donde, colores, cuantas, radio, semilla=1, sale=.003, vueltas=3, puntos=16):
    """Manchas (camuflaje, vaca) pegadas a la chapa siguiendo su curva: se tiran rayos desde un plano contra la pieza.
    desde: punto del plano · hacia: para dónde se tiran · donde: (ea, eb, medio ancho, medio alto) del rectángulo que se mancha."""
    import math, random
    from mathutils.bvhtree import BVHTree
    az = random.Random(semilla); d = hacia.normalized(); ea, eb, wa, wb = donde
    arbol = BVHTree.FromPolygons(pz.v, pz.f); nuevas = []
    for k in range(cuantas):
        o = desde + ea * az.uniform(-wa, wa) + eb * az.uniform(-wb, wb); r0 = radio * az.uniform(.6, 1.25); fa = [az.uniform(0, 6.28) for _ in range(3)]; al = az.uniform(.55, .9); g = az.uniform(0, 3.14)
        def p(i, v):
            t = 2 * math.pi * i / puntos; r = r0 * v / vueltas * (1 + .28 * math.sin(2 * t + fa[0]) + .20 * math.sin(3 * t + fa[1]) + .10 * math.sin(5 * t + fa[2]))
            a, b = r * math.cos(t), r * math.sin(t) * al
            q, nn, _, dist = arbol.ray_cast(o + ea * (a * math.cos(g) - b * math.sin(g)) + eb * (a * math.sin(g) + b * math.cos(g)), d)
            return None if q is None or nn.dot(d) > -.25 or dist > 3 else q - d * sale * (1 + k % 3 * .5)
        nuevas.append((colores[k % len(colores)], p(0, 0), [[p(i, v) for i in range(puntos)] for v in range(1, vueltas + 1)]))
    for mat, c, an in nuevas:
        ix = {}
        def ve(q, clave):
            if clave not in ix: ix[clave] = pz.vert(q)
            return ix[clave]
        def cara(ps):
            if any(q is None for q, _ in ps) or max((a[0] - b[0]).length for a in ps for b in ps) > radio * 1.2: return
            nn = (ps[1][0] - ps[0][0]).cross(ps[2][0] - ps[0][0]); l = [ve(*q) for q in ps]
            pz.cara(l if nn.dot(d) < 0 else l[::-1], mat)
        for i in range(puntos):
            j = (i + 1) % puntos; cara([(c, "c"), (an[0][i], (0, i)), (an[0][j], (0, j))])
            for v in range(vueltas - 1): cara([(an[v][i], (v, i)), (an[v + 1][i], (v + 1, i)), (an[v + 1][j], (v + 1, j)), (an[v][j], (v, j))])
