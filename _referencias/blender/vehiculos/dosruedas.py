"""Partes de motos, bicis y cosas chicas: puños, palancas, ruedas finas, cadenas, resortes, guardabarros, formas suaves.
Lo usan monopatin, segway, bici_carga, silla, cross y sidecar (from dosruedas import *)."""
from taller import *


# ================================================================== FORMAS
def suave(pts, pasos=6):
    """Línea suave que pasa por todos los puntos (cables, caños de escape)."""
    P = [Vector(p) for p in pts]; P = [P[0] * 2 - P[1]] + P + [P[-1] * 2 - P[-2]]; out = []
    for i in range(1, len(P) - 2):
        a, b, c, d = P[i - 1:i + 3]
        for k in range(pasos):
            t = k / pasos; out.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out + [P[-2]]


def cable(pz, pts, r=.0032, mat="goma", pasos=5, seg=5):
    barrido(pz, suave(pts, pasos), r, mat, seg)


def forma(pz, est, mat, n=26, seg=22, mats=None, x0=0.0, eje="z", dibujar=True):
    """Bulto suave (tanque, asiento, carenado). est = [(z, y, medio ancho, alto hacia arriba, alto hacia abajo, cuadrado)], de -z a +z.
    eje "y": est = [(y, z, medio ancho, atrás, adelante, cuadrado)] de abajo a arriba. Devuelve la Superficie, para pegarle calcos."""
    F = [curva([(e[0], e[k]) for e in est]) for k in range(1, 6)]; a, b = est[0][0], est[-1][0]; secs = []
    for i in range(n + 1):
        u = a + (b - a) * (.5 - .5 * math.cos(math.pi * i / n)); c, w, up, dn, q = [f(u) for f in F]; s = []
        for k in range(seg):
            t = 2 * math.pi * k / seg; co, si = math.cos(t), math.sin(t)
            x = x0 + math.copysign(abs(co) ** (2 / q), co) * w; h = math.copysign(abs(si) ** (2 / q), si) * (up if si > 0 else dn)
            s.append(V(x, c + h, u) if eje == "z" else V(x, u, c + h))
        secs.append(s if eje == "z" else s[::-1])
    v = [p for s in secs for p in s]; f = []
    for i in range(n):
        for k in range(seg):
            k2 = (k + 1) % seg; f.append((i * seg + k, i * seg + k2, (i + 1) * seg + k2, (i + 1) * seg + k))
    f += [tuple(reversed(range(seg))), tuple(range(n * seg, n * seg + seg))]
    if dibujar:
        pz.trozo(); d = len(pz.v)
        for p in v: pz.vert(p)
        for q in f:
            c = sum((v[k] for k in q), Vector()) / len(q); pz.cara([d + k for k in q], mats(c) if mats else mat)
    return Superficie(v, f)


def calco(pz, sup, pol, mat, lados=(-1, 1), sale=.0015, eje="x", desde=0.0, hasta=3.0):
    """Dibujo plano pegado a una forma, siguiendo su curva. pol en (z, y) si eje es x."""
    for s in lados:
        sup.panel(pz, mat, [Prisma(eje, pol, desde if s > 0 else -hasta, hasta if s > 0 else -desde)], corrido=sale, canto=False)


def texto_en(pz, sup, texto, centro, ea, eb, alto, mat, sale=.0015, **k):
    """Letras apoyadas sobre una forma curva: cada punto se tira contra la superficie."""
    d = len(pz.v); pintado(pz, texto, centro, ea, eb, alto, mat, **k); n = Vector(ea).cross(Vector(eb)).normalized()
    for i in range(d, len(pz.v)):
        h = sup.bvh.ray_cast(pz.v[i] + n * .3, -n)
        if h[0]: pz.v[i] = h[0] + n * (sale + ((pz.v[i] - Vector(centro)).dot(n)) * .8)


def sup_de(pz, dv, df):
    """Superficie hecha con lo último que se dibujó (desde el vértice dv y la cara df), para pegarle cosas."""
    return Superficie([Vector(p) for p in pz.v[dv:]], [tuple(k - dv for k in f) for f in pz.f[df:]])


def pegar(pz, d, sup, centro, n, sale=.0020):
    """Apoya sobre la superficie lo dibujado desde el vértice d (que era plano, con normal n)."""
    n = Vector(n).normalized()
    for i in range(d, len(pz.v)):
        h = sup.bvh.ray_cast(pz.v[i] + n * .3, -n)
        if h[0]: pz.v[i] = h[0] + n * (sale + (pz.v[i] - Vector(centro)).dot(n))


def pintado(pz, texto, centro, ea, eb, alto, mat, **k):
    """Letras pintadas: solo la cara de adelante, sin canto (cuestan un tercio que mallar_texto)."""
    dv, df = pz.marca(); mallar_texto(pz, texto, centro, ea, eb, alto, mat, .0006, **k); n = Vector(ea).cross(Vector(eb)).normalized(); v0 = pz.v[dv:]; f0 = pz.f[df:]
    del pz.v[dv:], pz.f[df:], pz.m[df:], pz.g[df:]; ids = {}
    for f in f0:
        if (v0[f[1] - dv] - v0[f[0] - dv]).cross(v0[f[-1] - dv] - v0[f[0] - dv]).normalized().dot(n) < .8 and sum((v0[i - dv] - Vector(centro)).dot(n) for i in f) < .0008 * len(f) * .3: continue
        r = []
        for i in f:
            if i not in ids: ids[i] = pz.vert(v0[i - dv])
            r.append(ids[i])
        pz.cara(r, mat, [n] * len(r))


def guardabarros(pz, c, r, ancho, a0, a1, mat, hondo=.03, espesor=.0035, pasos=16, seg=8, borde=True):
    """Guardabarros de sección curva. Ángulos en grados desde arriba; positivo = hacia adelante."""
    c = Vector(c); secs = []; pz.trozo()
    def R(a, t, e): return c + X * (ancho / 2 - e) * math.sin(t) + (Y * math.cos(a) - Z * math.sin(a)) * (r + (hondo - 0) * max(0, math.cos(t)) ** .8 - e)
    ts = [-math.pi / 2 + math.pi * i / seg for i in range(seg + 1)]
    for i in range(pasos + 1):
        a = math.radians(a0 + (a1 - a0) * i / pasos); secs.append([R(a, t, 0) for t in ts] + [R(a, t, espesor) for t in ts[::-1]])
    loft(pz, secs, mat)
    if borde:
        for s in (0, seg): barrido(pz, [q[s] for q in secs], .0045, mat, 5)


# ================================================================== MANILLAR
def puno(pz, a, b, r=.0165, mat="goma", ondas=9, tope=True, seg=12):
    """Puño de goma con anillos, de adentro (a) hacia afuera (b)."""
    a, b = Vector(a), Vector(b); L = (b - a).length; pz.trozo(); per = [(0, 0), (r * 1.35, 0), (r * 1.5, .003), (r * 1.35, .008)]
    for i in range(ondas):
        x = .012 + (L - .026) * i / ondas; w = (L - .026) / ondas; per += [(r * .93, x), (r * 1.06, x + w * .3), (r * 1.06, x + w * .75)]
    per += [(r * .95, L - .013), (r * 1.3, L - .009), (r * 1.3, L - .003), (r * 1.05, L), (0, L)]
    revolucion(pz, a, b - a, per, mat, seg)
    if tope: revolucion(pz, b, b - a, [(0, -.002), (r * .7, -.002), (r * .6, .003), (0, .004)], "metal_osc", 12)


def freno(pz, p, afuera, adelante, largo=.15, mat="aluminio", espejo=None):
    """Abrazadera y palanca de freno (o embrague) delante del puño. p = punto del caño, junto al puño, del lado de adentro."""
    p, e, f = Vector(p), Vector(afuera).normalized(), Vector(adelante).normalized(); u = e.cross(f).normalized(); u = u if u.y > 0 else -u; pz.trozo()
    revolucion(pz, p, e, [(0, -.011), (.0185, -.011), (.020, -.009), (.020, .009), (.0185, .011), (0, .011)], "metal_osc", 14)
    caja(pz, p + f * .028, (.014, .009, .018), "metal_osc", .004, (e, u, f)); tornillo(pz, p + f * .034 + u * .009, u, .005)
    tubo(pz, p + f * .033 - e * .012, p + f * .030 - e * .038, .005, "metal_osc", 8)
    q = p + f * .034 + e * .004
    pts = bezier3(q, q + e * largo * .25 + f * .010, q + e * largo * .5 + f * .024, q + e * largo + f * .016, 9)
    barrido(pz, pts, [.0062, .0060, .0056, .0054, .0052, .005, .005, .005, .005, .0052], mat, 8, ovalo=(.62, 1.35), giro_ref=u); bola(pz, pts[-1], .0078, mat, 10, 6)
    return p + f * .030 - e * .038


def tornillo(pz, p, e, r=.006, mat="metal", h=.6):
    revolucion(pz, p, e, [(0, -r * .4), (r, -r * .4), (r, r * h * .7), (r * .75, r * h), (0, r * h)], mat, 6)


def espejo_moto(pz, p, d, tam=(.055, .038), mat="plastico", redondo=False):
    """Espejo de varilla: p = base en el manillar, d = desplazamiento hasta el vidrio."""
    p, d = Vector(p), Vector(d); q = p + d; s = 1 if d.x > 0 else -1; m = "cromo" if redondo else "plastico"
    revolucion(pz, p, Y, [(0, -.004), (.009, -.004), (.009, .012), (.005, .016), (0, .016)], m, 8)
    barrido(pz, suave([p + Y * .01, p + V(d.x * .45, d.y * .75, d.z * .6), q - V(0, .01, 0)], 5), .0045, m, 7)
    e = V(-s * .22, -.03, 1).normalized(); ex = Y.cross(e).normalized(); ey = e.cross(ex); a, b = tam; n = 2 if redondo else 3.2; pz.trozo()
    loft(pz, [superelipse(q - e * h, ex, ey, a * k, b * k, n, 22) for h, k in ((.026, .25), (.022, .62), (.010, .95), (-.002, 1.0), (-.004, .96))], m if redondo else mat)
    loft(pz, [superelipse(q + e * h, ex, ey, a * .92, b * .92, n, 22) for h in (.0035, .005)], "espejo")


def timbre(pz, p, arr=(0, 1, 0)):
    p, u = Vector(p), Vector(arr).normalized()
    revolucion(pz, p, u, [(0, 0), (.024, 0), (.025, .004), (.023, .013), (.015, .020), (.005, .023), (0, .0235)], "cromo", 20)
    revolucion(pz, p + u * .022, u, [(0, 0), (.004, 0), (.003, .004), (0, .005)], "metal_osc", 8); barrido(pz, [p + V(.018, .003, .008), p + V(.030, .006, .020), p + V(.033, .010, .032)], .003, "plastico", 6)


def pantalla(pz, c, eje, arr, a, b, numero="25", barras=6, llenas=4, mat="plastico", unidad="MPH"):
    """Tablerito digital: carcasa redondeada, vidrio negro, número y barras de batería."""
    c, n, u = Vector(c), Vector(eje).normalized(), Vector(arr).normalized(); e = u.cross(n).normalized(); u = n.cross(e); pz.trozo()
    loft(pz, [superelipse(c + n * h, e, u, a * k, b * k, 4, 28) for h, k in ((-.024, .55), (-.018, .9), (-.004, 1.0), (.003, 1.0), (.006, .965))], mat)
    loft(pz, [superelipse(c + n * h, e, u, a * .88, b * .86, 5, 28) for h in (.004, .0068)], "interior_negro")
    t = c + n * .0072; mallar_texto(pz, numero, t + u * b * .18 - e * a * .14, e, u, b * .85, "relojes", .0004, "ChakraPetch-Bold.ttf")
    if unidad: mallar_texto(pz, unidad, t + u * b * .18 + e * a * .66, e, u, b * .20, "relojes", .0004, "ChakraPetch-Bold.ttf")
    for i in range(barras):
        w = a * 1.4 / barras; extruir(pz, rect(-w * .38, -b * .09, w * .38, b * .09), t + e * (-a * .7 + w * (i + .5)) - u * b * .55, e, u, .0006, color("48d060") if i < llenas else color("303434"))


# ================================================================== RUEDAS
def rueda_fina(nombre, c, r, ancho, padre=None, dibujo="calle", llanta="alambre", rayos=32, mat="aluminio", freno_=None, cubo=.024, mat_cubo="aluminio", seg=40, blanca=False, R=None, oxido=.12):
    """Rueda de moto o bici: goma redonda, llanta y rayos. freno_=(lado, radio) disco de freno. llanta: "alambre", "fundida", "motor"."""
    pz = pieza(nombre, c, padre, oxido=oxido); c = Vector(c); h = ancho / 2; R = R or r - ancho * .86; m = (r - R) / 2; rc = R + m; per = []; mm = []
    ts = [-150 + 300 * i / 14 for i in range(15)]
    for t in ts:
        t = math.radians(t); per.append((rc + m * math.copysign(abs(math.cos(t)) ** .8, math.cos(t)), h * math.copysign(abs(math.sin(t)) ** .85, math.sin(t))))
    if dibujo == "calle":
        q = []
        for i, (a, x) in enumerate(per):
            q.append((a, x))
            if i in (4, 6, 7, 9): b = ((a + per[i + 1][0]) / 2, (x + per[i + 1][1]) / 2); w = h * .045; q += [(b[0], b[1] - w), (b[0] - m * .10, b[1] - w * .5), (b[0] - m * .10, b[1] + w * .5), (b[0], b[1] + w)]
        per = q
    per = per + [per[0]]
    revolucion(pz, c, X, per, "goma", seg, mats=[("fijo" if False else color("d9d2bf")) if blanca and R + m * .25 < (per[i][0] + per[i + 1][0]) / 2 < R + m * 1.15 and abs(per[i][1]) > h * .75 else "goma" for i in range(len(per) - 1)])
    if dibujo == "tacos":
        n = int(2 * math.pi * r / .078)
        for i in range(n):
            for k, (x, w, l, baja) in enumerate(((-.22, .19, .014, .0), (.22, .19, .014, .0), (-.72, .17, .017, .30), (.72, .17, .017, .30), (0, .30, .012, -.0))):
                a = 2 * math.pi * (i + (.5 if k > 3 else 0)) / n; d = V(0, math.cos(a), math.sin(a)); t = X.cross(d); s = 1 if x > 0 else -1
                nn = (d + X * s * (baja * 2.2 if baja else 0)).normalized(); ex = (X - nn * X.dot(nn)).normalized()
                caja(pz, c + d * (r - baja * m * .8) + X * x * h, (h * w, .011, l), "goma", 0, (ex, nn, ex.cross(nn)), 1, (.86, .8))
    pz.trozo(); b = min(h * .72, .03 + h * .2); 
    revolucion(pz, c, X, [(R - .010, -b * .55), (R - .004, -b), (R + .006, -b), (R + .006, -b * .9), (R + .001, -b * .8), (R + .001, b * .8), (R + .006, b * .9), (R + .006, b), (R - .004, b), (R - .010, b * .55), (R - .015, 0), (R - .010, -b * .55)], mat, seg)
    bj = h + .018
    if llanta == "alambre":
        revolucion(pz, c, X, [(0, -bj), (.011, -bj), (.011, -bj * .86), (cubo * 1.45, -bj * .84), (cubo * 1.45, -bj * .74), (cubo, -bj * .66), (cubo * .9, 0), (cubo, bj * .66), (cubo * 1.45, bj * .74), (cubo * 1.45, bj * .84), (.011, bj * .86), (.011, bj), (0, bj)], mat_cubo, 20)
        for i in range(rayos):
            a = 2 * math.pi * i / rayos; s = 1 if i % 2 else -1; g = a + (.42 if i % 4 < 2 else -.42); p0 = c + V(0, math.cos(g), math.sin(g)) * cubo * 1.3 + X * s * bj * .79; p1 = c + V(0, math.cos(a), math.sin(a)) * (R - .013)
            tubo(pz, p0, p1, .0016 if ancho > .06 else .0013, "metal", 4, False); q = (p1 - p0).normalized(); tubo(pz, p1 - q * .016, p1 + q * .002, .003, "metal", 5, False)
    elif llanta == "motor":
        k = R - .012; revolucion(pz, c, X, [(0, -h * .95), (k * .35, -h * .95), (k * .45, -h * .8), (k * .92, -h * .72), (k, -h * .5), (k, h * .5), (k * .92, h * .72), (k * .45, h * .8), (k * .35, h * .95), (0, h * .95)], mat_cubo, 28)
        for s in (-1, 1):
            for i in range(6): a = math.pi * i / 3; tornillo(pz, c + V(0, math.cos(a), math.sin(a)) * k * .7 + X * s * h * .76, X * s, .0055)
    else:
        k = R - .010; revolucion(pz, c, X, [(0, -h * .9), (k * .30, -h * .9), (k * .36, -h * .7), (k * .36, h * .7), (k * .30, h * .9), (0, h * .9)], mat, 22)
        for i in range(rayos):
            a = 2 * math.pi * i / rayos; d = V(0, math.cos(a), math.sin(a)); t = X.cross(d); secs = []
            for u, w, g in ((.28, .16, .62), (.55, .105, .46), (.85, .10, .42), (1.0, .17, .5)): secs.append([c + d * k * u + X * p.x * h * g + t * p.y * k * w for p in superelipse((0, 0, 0), X, Y, 1, 1, 3, 10)])
            loft(pz, secs, mat)
        for s in (-1, 1): revolucion(pz, c + X * s * h * .88, X * s, [(0, 0), (k * .2, 0), (k * .17, .008), (0, .010)], "metal_osc", 16)
    if freno_:
        s, rf = freno_; x = s * (h + .004 if llanta == "motor" else bj * .93); q = c + X * x; disco(pz, q, X, rf, .0035, "metal", 34, rf * .72)
        for i in range(6):
            a = math.pi * i / 3; d = V(0, math.cos(a), math.sin(a)); t = X.cross(d); caja(pz, q + d * rf * .46, (.0016, rf * .30, .007), "metal_osc", 0, (X, d, t), 1)
        for i in range(12):
            a = 2 * math.pi * i / 12; d = V(0, math.cos(a), math.sin(a)); disco(pz, q + d * rf * (.80 if i % 2 else .91), X, .0045, .0042, "interior_negro", 6)
    return pz


def pinza(pz, c, r, lado, x, a=-40, mat="metal_osc"):
    """Mordaza del disco de freno. a: grados desde arriba (positivo adelante)."""
    a = math.radians(a); d = Y * math.cos(a) - Z * math.sin(a); t = X.cross(d); q = Vector(c) + d * r * .86 + X * x
    caja(pz, q, (.020, r * .22, .036), mat, .008, (X, d, t)); caja(pz, q + X * lado * .016, (.010, r * .15, .024), "metal", .006, (X, d, t))


# ================================================================== CADENA, RESORTES, MOTOR
def corona(pz, c, r, dientes, mat="metal", grosor=.004, agujeros=5):
    pol = []
    for i in range(dientes):
        for k, q in ((0, .93), (.3, 1.05), (.55, 1.05), (.85, .93)): a = 2 * math.pi * (i + k) / dientes; pol.append((r * q * math.cos(a), r * q * math.sin(a)))
    extruir(pz, pol, c, Y, Z, grosor, mat)
    for i in range(agujeros):
        a = 2 * math.pi * i / agujeros; disco(pz, Vector(c) + V(0, math.cos(a), math.sin(a)) * r * .58, X, r * .20, grosor * 1.15, "interior_negro", 12)


def cadena(pz, c1, r1, c2, r2, x, paso=.0165, ancho=.006, mat="metal_osc"):
    """Cadena de eslabones alrededor de dos coronas; c = (y, z)."""
    a, b = Vector(c1), Vector(c2); d = (b - a); L = d.length; d = d / L; p = Vector((-d.y, d.x)); s = (r1 - r2) / L; k = math.sqrt(1 - s * s); pts = []
    n1, n2 = d * s + p * k, d * s - p * k
    def arco(c, r, u, w):
        t0 = math.atan2(u.y, u.x); t1 = math.atan2(w.y, w.x)
        while t1 > t0: t1 -= 2 * math.pi
        return [c + Vector((math.cos(t0 + (t1 - t0) * i / 24), math.sin(t0 + (t1 - t0) * i / 24))) * r for i in range(25)]
    pts = arco(b, r2, n1, n2) + arco(a, r1, n2, n1); pts.append(pts[0]); lg = [0]
    for i in range(1, len(pts)): lg.append(lg[-1] + (pts[i] - pts[i - 1]).length)
    n = int(lg[-1] / paso); n += n % 2; j = 0
    def en(s):
        s %= lg[-1]; i = next(i for i in range(1, len(lg)) if lg[i] >= s); t = (s - lg[i - 1]) / max(1e-9, lg[i] - lg[i - 1]); return pts[i - 1].lerp(pts[i], t)
    for i in range(n):
        u, w = en(lg[-1] * i / n), en(lg[-1] * (i + 1) / n); m = (u + w) / 2; t = (w - u).normalized(); T = V(0, t.x, t.y)
        caja(pz, V(x, m.x, m.y), (ancho * (.5 if i % 2 else .85), .0052 if i % 2 else .0062, paso * .56), mat if i % 2 else "metal", 0, (X, T.cross(X), T), 1)


def resorte(pz, a, b, r, vueltas=7, grosor=.0045, mat="metal", por=10):
    a, b = Vector(a), Vector(b); d = b - a; u, w = marco_perp(d); n = int(vueltas * por)
    barrido(pz, [a + d * i / n + (u * math.cos(2 * math.pi * i / por) + w * math.sin(2 * math.pi * i / por)) * r for i in range(n + 1)], grosor, mat, 6)


def amortiguador(pz, a, b, r=.024, vueltas=7, mat_res="metal", mat="metal_osc", grosor=.0045):
    a, b = Vector(a), Vector(b); d = (b - a).normalized(); L = (b - a).length
    tubo(pz, a, b, r * .38, "cromo", 10); tubo(pz, a + d * .02, a + d * L * .45, r * .72, mat, 12)
    for p in (a, b): tubo(pz, p - X * .013, p + X * .013, r * .62, mat, 10)
    for k in (.13, .87): disco(pz, a + d * L * k, d, r * 1.12, .006, mat, 16)
    resorte(pz, a + d * L * .14, a + d * L * .86, r * .92, vueltas, grosor, mat_res)


def cilindro(pz, a, b, rx, rz, aletas=9, mat="aluminio", ref=X, bulto=1.0):
    """Cilindro de motor con aletas de enfriamiento, de a (cárter) a b (tapa)."""
    a, b = Vector(a), Vector(b); d = (b - a).normalized(); L = (b - a).length; e1 = (Vector(ref) - d * d.dot(Vector(ref))).normalized(); e2 = d.cross(e1); pz.trozo()
    loft(pz, [superelipse(a + d * L * k, e1, e2, rx * .72, rz * .72, 3, 16) for k in (0, 1)], "metal_osc")
    for i in range(aletas):
        k = (i + .5) / aletas; g = L / aletas * .19; q = bulto if k > .5 else 1
        loft(pz, [superelipse(a + d * (L * k + h), e1, e2, rx * q * m, rz * q * m, 4, 18) for h, m in ((-g, .97), (0, 1.0), (g, .97))], mat)


def estribera(pz, a, b, r=.012, mat="goma"):
    a, b = Vector(a), Vector(b); tubo(pz, a, b, r * .6, "metal", 8); d = (b - a).normalized(); L = (b - a).length; puno(pz, a + d * L * .22, b, r, mat, 7, False, 10)


# ================================================================== CIERRE
def orientar():
    """Da vuelta los trozos cerrados que quedaron con las caras para adentro (el juego no dibuja la espalda)."""
    n = 0
    for pz in PIEZAS.values():
        ids = {}; w = [ids.setdefault((round(p.x, 6), round(p.y, 6), round(p.z, 6)), len(ids)) for p in pz.v]; ar = {}
        for i, f in enumerate(pz.f):
            q = [w[k] for k in f]
            for a, b in zip(q, q[1:] + q[:1]):
                if a != b: ar.setdefault((min(a, b), max(a, b)), []).append((i, a < b))
        visto = {}
        for i0 in range(len(pz.f)):
            if i0 in visto: continue
            visto[i0] = 1; cola = [i0]; comp = []; cerrado = True
            while cola:
                i = cola.pop(); comp.append(i); q = [w[k] for k in pz.f[i]]
                for a, b in zip(q, q[1:] + q[:1]):
                    if a == b: continue
                    l = ar[(min(a, b), max(a, b))]
                    if len(l) != 2: cerrado = False; continue
                    j, sj = l[0] if l[1][0] == i else l[1]
                    if j not in visto: visto[j] = visto[i] * (-1 if sj == (a < b) else 1); cola.append(j)
            c = pz.v[pz.f[comp[0]][0]]; vol = 0
            for i in comp:
                f = pz.f[i]
                for k in range(1, len(f) - 1): vol += visto[i] * (pz.v[f[0]] - c).dot((pz.v[f[k]] - c).cross(pz.v[f[k + 1]] - c))
            if not cerrado: continue
            for i in comp:
                if visto[i] * vol < 0:
                    pz.f[i] = tuple(reversed(pz.f[i])); n += 1
                    if i in pz.n: pz.n[i] = [-k for k in reversed(pz.n[i])]
    return n


def listo(clave, ojo, hacia, oxido=.22):
    """Orienta, exporta y saca fotos. ojo/hacia: vista de primera persona."""
    if _cuenta: _cuenta()
    orientar(); ys = [p.y for q in PIEZAS.values() for p in q.v]; xs = [p.x for q in PIEZAS.values() for p in q.v]; zs = [p.z for q in PIEZAS.values() for p in q.v]
    print("== medidas: largo %.2f ancho %.2f alto %.2f (suelo en %.3f, z %.2f a %.2f)" % (max(zs) - min(zs), max(xs) - min(xs), max(ys), min(ys), min(zs), max(zs)))
    import foto; hoja = foto.hoja
    def encuadrada(clave, oxido=.35, camara_dentro=None, vistas=None):          # más lejos que la de los autos: estos son altos y angostos
        c = V((max(xs) + min(xs)) / 2, max(ys) / 2, (max(zs) + min(zs)) / 2); a = max(max(ys), (max(zs) - min(zs)) * .62, (max(xs) - min(xs)) * .95)
        v = [(c + V(-.60, .32, -.86) * a * 2.15, c, 44), (c + V(.62, .42, .85) * a * 2.15, c, 44), (c + V(-6, .25, 0) * a, c, 125), (Vector(ojo), Vector(hacia), 21)]
        return hoja(clave, oxido, camara_dentro, v)
    foto.hoja = encuadrada; terminar(clave, oxido=oxido, camara_dentro=(ojo, hacia)); foto.hoja = hoja


def _contar():
    """CUENTA=1 ./haz.sh clave: triángulos por renglón del vehículo, para saber dónde ahorrar."""
    import collections, atexit
    n = collections.Counter(); viejo = Pieza.cara
    def cara(self, idx, *a, **k):
        f = sys._getframe(1)
        while f and os.path.basename(f.f_code.co_filename) in ("nucleo.py", "dosruedas.py", "partes.py", "chapa.py", "taller.py"): f = f.f_back
        n[f.f_lineno if f else 0] += len(set(idx)) - 2; return viejo(self, idx, *a, **k)
    Pieza.cara = cara; return lambda: print("== renglones", " ".join("%d:%d" % q for q in n.most_common(40)))


_cuenta = _contar() if os.environ.get("CUENTA") else None
