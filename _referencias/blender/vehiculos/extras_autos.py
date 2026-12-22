"""Agregados que comparten sedan, rural, suv, cupe y electrico (nada de acá lo usan los demás)."""
from taller import *
import taller

# ------------------------------------------------ retoques al armador, solo para mis autos (taller.py queda igual)
METIDO = [.02, -.03]                                     # cuánto se corre hacia adentro y en altura la manija interior
_md, _cu, _ca = taller.manija_dentro, taller.cuerpo, taller.cabina


def _manija_dentro(pz, x, y, z, lado, *a, **k): return _md(pz, x - METIDO[0], y + METIDO[1], z, lado, *a, **k)


PARASOL = [0, 0]                                         # cuánto bajan y se corren hacia atrás los parasoles (techos en arco)
_cj = taller.caja


def _caja(pz, c, m, *a, **k): return _cj(pz, Vector(c) + V(0, -PARASOL[0], PARASOL[1]) if tuple(m) == (.15, .009, .075) else c, m, *a, **k)


def _rehacer(s, v, f):
    n = Superficie(v, f)
    for k, x in s.__dict__.items():
        if k not in ("v", "f", "n", "tri", "bvh"): setattr(n, k, x)
    return n


def _planas(s):
    """Parte en triángulos los cuadros torcidos: si no, el corte los descarta y quedan agujeros."""
    f = []
    for q in s.f:
        if len(q) == 4:
            a, b, c, d = (s.v[i] for i in q); n = (b - a).cross(c - a)
            if n.length > 1e-12 and abs((d - a).dot(n.normalized())) > .002: f += [(q[0], q[1], q[2]), (q[0], q[2], q[3])]; continue
        f.append(q)
    return _rehacer(s, s.v, f)


def _cabina(p):
    """Con suave=True el techo sigue la inclinación de los vidrios y cierra en un solo arco (sin escalón)."""
    s = _ca(p)
    if p.get("suave"):
        k = len(s.v) // 17; v = list(s.v); zp, zl = p["z_parabrisas"], p["z_luneta"]; a, b = zp[1] + .35, zl[1] - .3
        if a > b: a = b = (a + b) / 2
        for j in range(k):
            P = v[6 * k + j]; d = (P - v[5 * k + j]).normalized(); z = max(a, min(b, P.z)); C = Vector((0, s.techo(z) + p.get("corona", .035), z)); D = Vector((C.x - P.x, 0, C.z - P.z))
            h = min((C.y - P.y) * .8 / max(.05, d.y), D.length * .5); P1, P2 = P + d * h, C - D * .6
            for i, t in enumerate((.09, .18, .28, .38, .48, .58, .68, .78, .88, .96)): u = 1 - t; v[(7 + i) * k + j] = P * u ** 3 + P1 * 3 * u * u * t + P2 * 3 * u * t * t + C * t ** 3
        s = _rehacer(s, v, s.f)
    return _planas(s)


taller.caja = _caja
taller.manija_dentro, taller.cuerpo, taller.cabina = _manija_dentro, (lambda p: _planas(_cu(p))), _cabina


def sana(nombre, padre, pz):
    """Pieza cromada colgada de otra (se mueve con ella) que casi no se oxida."""
    return pieza(nombre, pz.origen, padre, oxido=-.3)


def menos_oxido(ruedas=.0, paragolpes=.05):
    """Los cromados y las llantas nacen más sanos (si no, el óxido se los come enteros)."""
    for n, q in PIEZAS.items():
        if n.startswith("rueda_"): q.oxido = ruedas - .25
        if n.startswith("paragolpes"): q.oxido = paragolpes - .25


def calco(pz, sup, texto, x, y, atras=True, ancho=.26, alto=.07, fondo="d8d4c0", letra="8a1c18"):
    """Calcomanía de paragolpes o de tapa."""
    p, n = sup.punto_frente(x, y, atras); ea = Y.cross(n).normalized(); eb = n.cross(ea).normalized()
    extruir(pz, rect(-ancho / 2, -alto / 2, ancho / 2, alto / 2, .006, 2), p + n * .003, ea, eb, .003, color(fondo)); mallar_texto(pz, texto, p + n * .005, ea, eb, alto * .5, color(letra), .001, ancho_max=ancho * .9)


LADOS = ((1, "d"), (-1, "i"))


def pol_puerta(R, A, n):
    """Contorno (z, y) de la parte de abajo de la puerta n, el mismo que corta auto()."""
    z0, z1 = A["puertas"][n - 1]; ys = R.c.bajo((z0 + z1) / 2) + A.get("zocalo", .10)
    q = redondear([(z0, ys), (z1, ys), (z1, 2.4), (z0, 2.4)], .05, 4)
    for z, y, r in A["cuerpo"]["ruedas"]: q = esquivar(q, z, y, r + .035)
    return q if area(q) > 0 else q[::-1]


def en_costado(R, A, pol, mat, corrido=.004, espesor=.006, fuera=(), mat_canto=None, luz=.004):
    """Pega una capa con forma 'pol' (z, y) en los dos costados, repartida entre las puertas y la chapa fija
    (así cada puerta se abre o se cae con su pedazo)."""
    arcos = [Prisma("x", circulo(z, y, r), 0, 3) for z, y, r in A["cuerpo"]["ruedas"]]
    zs = [q[0] for q in pol]; ps = [pol_puerta(R, A, n) for n in range(1, len(A["puertas"]) + 1)]
    base = Prisma("x", pol, 0, 3); e2 = lambda q, s: q if s > 0 else q.espejo()
    for s, l in LADOS:
        for n, q in enumerate(ps, 1):
            z0, z1 = A["puertas"][n - 1]
            if max(zs) < z0 + .03 or min(zs) > z1 - .03: continue
            R.c.panel(R.puertas["%d%s" % (n, l)], mat, [e2(base, s), e2(Prisma("x", agrandar(q, -luz), 0, 3), s)], [e2(f, s) for f in list(fuera)], corrido=corrido, espesor=espesor, mat_canto=mat_canto)
        R.c.panel(R.p, mat, [e2(base, s)], [e2(f, s) for f in arcos + [Prisma("x", agrandar(q, luz), 0, 3) for q in ps] + list(fuera)], corrido=corrido, espesor=espesor, mat_canto=mat_canto)


def linea(R, A, y, mat="cromo", alto=.010, sale=.007, z0=None, z1=None):
    """Moldura a lo largo de todo el auto, cortada en cada junta de puerta. y: número o función de z."""
    f = y if callable(y) else (lambda z: y); C = A["cuerpo"]; z0 = C["zf"] + .2 if z0 is None else z0; z1 = C["zr"] - .2 if z1 is None else z1
    tr = [("p", z0, A["puertas"][0][0])] + [(n, a, b) for n, (a, b) in enumerate(A["puertas"], 1)] + [("p", A["puertas"][-1][1], z1)]
    for q, a, b in tr:
        a, b = max(a, z0) + .008, min(b, z1) - .008
        if b - a < .04: continue
        for s, l in LADOS: moldura(R.p if q == "p" else R.puertas["%d%s" % (q, l)], R.c, [(a + (b - a) * i / 6, f(a + (b - a) * i / 6)) for i in range(7)], mat, alto, sale, (s,))


def borde_ruedas(R, A, ancho=.05, mat="plastico", corrido=.012, espesor=.02):
    """Ceja alrededor de cada paso de rueda (plástico de todoterreno, o cromo finito)."""
    for z, y, r in A["cuerpo"]["ruedas"]:
        en_costado(R, A, circulo(z, y, r + ancho, 40), mat, corrido, espesor)


def franja(R, x0, x1, mat="pintura2", corrido=.0025):
    """Franja de carrera de punta a punta (capó, techo, baúl), partida en las mismas juntas que la chapa."""
    A = R.A; q = Prisma("y", rect(x0, -4, x1, 4), 0, 3)
    yl, zc, wa, wb = A["capo"]; cb = A["cabina"].get("comba_f", .09); zt = A["tapa_cola"][2]; yt = A["tapa_cola"][0]; f = lambda x: zc + cb * (1 - (x / wb) ** 2)
    xm = (x0 + x1) / 2
    R.c.panel(R.capo, mat, [q, Prisma("y", rect(x0, -4, x1, f(xm) - .008), yl + .004, 3)], [], corrido=corrido, espesor=.004)
    R.c.panel(R.baul, mat, [q, Prisma("y", rect(x0, zt + .006, x1, 4), yt + .004, 3)], [], corrido=corrido, espesor=.004)
    zf = R.k.punto_frente(xm, R.k.p["techo"][0][1] - R.k.p.get("canto", .06) - .01)[0].z; zb = R.k.punto_frente(xm, R.k.p["techo"][-1][1] - R.k.p.get("canto", .06) - .03, True)[0].z
    R.k.panel(R.p, mat, [Prisma("y", rect(x0, zf + .03, x1, zb - .04), 1, 3)], [], corrido=corrido, espesor=.004)


def cartel(pz, sup, texto, x, y, atras=True, alto=.05, mat="cromo", ancho_max=.4):
    p, n = sup.punto_frente(x, y, atras); mallar_texto(pz, texto, p + n * .003, Y.cross(n).normalized(), n.cross(Y.cross(n)).normalized(), alto, mat, .005, ancho_max=ancho_max)


def cartel_lado(pz, sup, texto, z, y, lado, alto=.045, mat="cromo", ancho_max=.4):
    p, n = sup.punto_costado(z, y, lado); ea = Y.cross(n).normalized(); mallar_texto(pz, texto, p + n * .003, ea, n.cross(ea).normalized(), alto, mat, .005, ancho_max=ancho_max)


def enchufe(R, z, y, lado=1):
    """Tapa de carga abierta, con la ficha a la vista y el aro de luz."""
    p, n = R.c.punto_costado(z, y, lado); ea = Y.cross(n).normalized(); eb = n.cross(ea).normalized()
    extruir(R.p, rect(-.075, -.085, .075, .085, .025), p + n * .001, ea, eb, .006, "goma"); extruir(R.p, rect(-.066, -.076, .066, .076, .02), p + n * .004, ea, eb, .004, "interior_negro")
    for r, dy in ((.036, .028), (.026, -.040)): disco(R.p, p + n * .009 + eb * dy, n, r, .012, "plastico_claro", 24, r_int=r * .72); disco(R.p, p + n * .006 + eb * dy, n, r * .74, .006, "plastico", 20)
    for a in range(5):
        t = math.pi * (.1 + .2 * a) * 1.1; disco(R.p, p + n * .011 + eb * .028 + ea * math.cos(t) * .015 - eb * (math.sin(t) * .015 - .006), n, .0045, .006, "cromo", 8)
    for d in (-1, 1): disco(R.p, p + n * .011 - eb * .040 + ea * d * .009, n, .006, .006, "cromo", 8)
    barrido(R.l, [p + n * .008 + ea * a + eb * b for a, b in rect(-.066, -.076, .066, .076, .02)], .003, "luz_atras", 5, cerrado=True)
    q = p - ea * .080 + n * .006                                             # la tapa, abierta hacia adelante o atrás
    extruir(R.p, rect(-.004, -.076, .136, .076, .02), q + n * .005, n * .85 - ea * .5, eb, .010, "pintura", .003)


def rayo(pz, c, ea, eb, k, mat, grosor=.004):
    extruir(pz, [(a * k, b * k) for a, b in ((.15, 1), (-.55, -.12), (-.05, -.12), (-.2, -1), (.55, .2), (.05, .2))], c, ea, eb, grosor, mat)
