"""LAS PISCINAS DEL HOGAR (MS hogar): la cavada del jefe del partido, la de lona y el tanque australiano.
Las tres tienen el suelo del patio en y=0. Piezas sueltas de cada una: "agua" (superficie, en y=0: el juego la sube y la
baja), "flota" (lo que flota, sigue al agua) y el resto, que no se mueve.
OJO: la forma de la cavada (A, B, E y comba) está copiada en scripts/3d/hogar/piscina.gd.
Uso: Blender --background --python _referencias/blender/hogar/piscinas.py   -> assets/casas/piscina_*.glb"""
import os, sys, math
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "casas"))
from piezas_edificio import *

# (los materiales los pone el juego por su nombre; aquí solo cuenta cuántos metros cubre cada dibujo)
for m_, k_ in {"tierra": 2.0, "lona": 1.0, "agua": 1.0, "hoja": 1.0, "azulejo": 1.8, "hormigon": 4.0, "plastico": .9, "goma": 1.0, "tela": .8, "metal": .9,
               "oxido": 1.2, "galvanizado": 2.2, "madera": 1.2, "pintura": 1.5, "hierba": 1.0}.items():
    T.MAT[m_] = (k_, None, None, None)
A, B, E = 3.2, 1.9, 2.6
rng = T.rng


def lerp(a, b, k):
    return a + (b - a) * k


def ruido(x, y, s=0.0):
    return (math.sin(x * 1.9 + s) * math.cos(y * 2.3 - s * 1.7) + .5 * math.sin(x * 4.7 - y * 3.1 + s * 2.1) + .25 * math.sin(x * 9.7 + y * 8.3 + s)) / 1.75


def superelipse(g, a, b, e):
    c, s = math.cos(g), math.sin(g)
    return (math.copysign(abs(c) ** (2 / e), c) * a, math.copysign(abs(s) ** (2 / e), s) * b)


def comba(x):
    return .5 * (x / A) ** 2 - .25


def vaso(g, k=1.0, mas=0.0):
    """Punto del borde del vaso (ángulo g), achicado k y corrido 'mas' metros hacia afuera."""
    x, z = superelipse(g, A * k, B * k, E)
    if mas:
        x2, z2 = superelipse(g + .01, A * k, B * k, E)
        x1, z1 = superelipse(g - .01, A * k, B * k, E)
        tx, tz = x2 - x1, z2 + comba(x2) - z1 - comba(x1)
        n = math.hypot(tx, tz) or 1
        return (x + tz / n * mas, z + comba(x) - tx / n * mas)
    return (x, z + comba(x))


def fondo(x):
    """Baja en cuesta de lo bajo (junto a los escalones) a lo hondo."""
    return lerp(-1.15, -2.0, min(1, max(0, (x + 1.9) / 3.2)))


def malla(pz, filas, mat, tinte, hacia, cerrada=True, uv=None):
    """Rejilla de puntos. hacia: vector o función(centro) hacia donde miran las caras. tinte: color o función(p).
    uv: función(p, fila, columna) -> (u, v) en metros."""
    e = T.MAT[mat][0]
    ids = [[pz.vert(p) for p in f] for f in filas]
    n = len(filas[0])
    for i in range(len(filas) - 1):
        for j in range(n if cerrada else n - 1):
            q = (j + 1) % n
            esq = [(i, j, j), (i, q, j + 1), (i + 1, q, j + 1), (i + 1, j, j)]
            pts = [T.Vector(filas[a][b]) for a, b, _ in esq]
            nor = (pts[1] - pts[0]).cross(pts[2] - pts[0]) + (pts[2] - pts[0]).cross(pts[3] - pts[0])
            if nor.length < 1e-9:
                continue
            c = (pts[0] + pts[1] + pts[2] + pts[3]) / 4
            h = T.Vector(hacia(c) if callable(hacia) else hacia)
            uvs = [(lambda t: (t[0] / e, t[1] / e))(uv(filas[a][b], a, k) if uv else (filas[a][b][0], filas[a][b][2])) for a, b, k in esq]
            idx = [ids[a][b] for a, b, _ in esq]
            if nor.dot(h) < 0:
                idx.reverse()
                uvs.reverse()
            t = tinte(c) if callable(tinte) else T._t(tinte)
            if len(set(idx)) >= 3:
                pz.cara(idx, mat, uvs, t)


def mezcla(a, b, k):
    a, b = T.lin(a), T.lin(b)
    return tuple(lerp(a[i], b[i], k) for i in range(3))


# ---------------------------------------------------------------- 1. la cavada

def cavada():
    p = pieza("obra")
    N = 72
    an = [2 * math.pi * i / N for i in range(N)]
    largo = [0.0]
    for i in range(N):
        a, b = vaso(an[i]), vaso(an[(i + 1) % N])
        largo.append(largo[-1] + math.hypot(a[0] - b[0], a[1] - b[1]))
    # paredes de azulejo, con la línea de verdín y los chorretes
    alturas = [0.0, .14, .3, .55, .85, 1.0]
    filas = []
    for k in alturas:
        f = []
        for g in an:
            x, z = vaso(g)
            f.append((x, lerp(.0, fondo(x), k) if k > .3 else -k, z))
        filas.append(f)

    def tono(c):
        s = .5 + .5 * ruido(c.x * 1.7, c.z * 1.7, 3)
        if c.y > -.1:
            return mezcla("e8efe9", "b9c4b2", s)
        k = min(1, max(0, (-c.y - .1) / .5)) * (.55 + .45 * s)
        return mezcla("c6d2bd", "5d7350", k)
    malla(p, filas, "azulejo", tono, lambda c: (-c.x, 0, -(c.z - comba(c.x))), uv=lambda q, i, j: (largo[j], q[1]))
    # fondo
    filas = []
    for k in (1.0, .82, .6, .36, .14, .001):
        filas.append([(lambda t: (t[0], fondo(t[0]) + .015 * ruido(t[0] * 3, t[1] * 3), t[1]))(vaso(g, 1, 0) if k == 1 else (vaso(g, k))) for g in an])
    malla(p, filas, "azulejo", lambda c: mezcla("a9b79b", "3f5236", min(1, max(0, .45 + .6 * ruido(c.x * 1.3, c.z * 1.3, 8) + (-c.y - 1.2) * .4))), (0, 1, 0))
    # escalones anchos en la punta baja: cada uno es una rebanada del vaso
    for (hasta, y) in ((-2.05, -.9), (-2.4, -.6), (-2.75, -.3)):
        zs = []
        for i in range(400):
            x, z = vaso(2 * math.pi * i / 400)
            if x < hasta + .012:
                zs.append((x, z))
        zs.sort(key=lambda t: math.atan2(t[1] - comba(hasta), t[0] - hasta - 1.0) % (2 * math.pi))
        zs = zs[::max(1, len(zs) // 22)] + [zs[-1]]
        tapa = [(x, y, z) for x, z in zs]
        eje = [(hasta, y, lerp(zs[0][1], zs[-1][1], i / (len(zs) - 1))) for i in range(len(zs))]
        malla(p, [tapa, eje], "azulejo", mezcla("d2dccb", "71845f", -y * .8), (0, 1, 0), False)
        malla(p, [eje, [(q[0], y - .32, q[2]) for q in eje]], "azulejo", mezcla("c2cdb9", "5d7350", -y), (1, 0, 0), False, uv=lambda q, i, j: (q[2], q[1]))
        with mover(hasta - .012, y + .004, 0):
            caja(p, (0, 0, (zs[0][1] + zs[-1][1]) / 2), (.05, .02, abs(zs[-1][1] - zs[0][1]) * .97), "pintura", "a8261c", .004, .5)
    # el borde de losetas de hormigón: gastadas, alguna corrida, una menos
    m = 38
    for i in range(m):
        if i in (9, 24):
            continue
        g0, g1 = 2 * math.pi * i / m, 2 * math.pi * (i + 1) / m
        a, b, c, d = vaso(g0 + .008, 1, -.05), vaso(g1 - .008, 1, -.05), vaso(g1 - .008, 1, .30 + rng.uniform(-.02, .02)), vaso(g0 + .008, 1, .30 + rng.uniform(-.02, .02))
        cx, cz = (a[0] + c[0]) / 2, (a[1] + c[1]) / 2
        with mover(cx, 0, cz, rx=-90):
            with mover(rx=rng.uniform(-1.6, 1.6), ry=rng.uniform(-1.4, 1.4)):
                h = .062 + rng.uniform(-.006, .008)
                extruir(p, [(q[0] - cx, -(q[1] - cz)) for q in (a, b, c, d)], -.05, h, "hormigon", varia("d9d0bb" if i % 5 else "c0b69f", .10), .016, 2)
    # el patio: tierra apisonada que muere en el pasto, con losas irregulares
    M = 96
    am = [2 * math.pi * i / M for i in range(M)]

    def afuera(g, k):
        x, z = superelipse(g, 4.78, 3.78, 5)
        f = 1 + .022 * ruido(math.cos(g) * 3.2, math.sin(g) * 3.2, 5)
        x0, z0 = vaso(g, 1, .02)
        return (lerp(x0, x * f, k), lerp(z0, z * f, k))
    filas = []
    for k in (0, .2, .45, .7, .88, 1.0):
        f = []
        for g in am:
            x, z = afuera(g, k)
            f.append((x, (.03 + .012 * ruido(x * 2, z * 2)) if k < .9 else -.035, z))
        filas.append(f)
    malla(p, filas, "tierra", lambda c: mezcla("a58f6c", "77704a", min(1, max(0, .5 + .7 * ruido(c.x, c.z, 2)))), (0, 1, 0))
    puestas = []
    for vuelta, (d0, d1, cuantas) in enumerate(((.42, .98, 26), (1.04, 1.62, 30))):
        for i in range(cuantas):
            g = 2 * math.pi * (i + .5 * vuelta) / cuantas
            x, z = vaso(g, 1, (d0 + d1) / 2)
            lim = (abs(x) / 4.45) ** 5 + (abs(z) / 3.45) ** 5
            if lim > 1 or rng.random() < (.12 + .3 * vuelta):
                continue
            r = .27 + rng.uniform(-.03, .04)
            if any(math.hypot(x - q[0], z - q[1]) < r + q[2] - .05 for q in puestas):
                continue
            puestas.append((x, z, r))
            lados = rng.randint(5, 7)
            gi = rng.uniform(0, 6)
            con = [(math.cos(gi + 2 * math.pi * k / lados) * r * rng.uniform(.86, 1.12), math.sin(gi + 2 * math.pi * k / lados) * r * rng.uniform(.86, 1.12)) for k in range(lados)]
            with mover(x, .012, z, rx=-90 + rng.uniform(-1.5, 1.5)):
                extruir(p, con, -.03, .045, "hormigon", varia(rng.choice(["bdb5a2", "a9a08d", "c9bfa6", "9d9a8b"]), .1), .012)
    h = pieza("hierba")
    for i in range(150):
        g = rng.uniform(0, 2 * math.pi)
        x, z = afuera(g, rng.uniform(.8, 1.03))
        mata(h, (x, -.02, z), rng.uniform(.12, .34), rng.randint(5, 9), rng.uniform(.08, .16))
    for i in range(36):                                 # entre las losas
        g = rng.uniform(0, 2 * math.pi)
        x, z = vaso(g, 1, rng.uniform(.34, 1.1))
        mata(h, (x, .02, z), rng.uniform(.06, .15), 6, .07)
    # escalerilla de tubo en lo hondo
    e = pieza("escalerilla")
    x0, z0 = vaso(0.0)
    with mover(x0, 0, z0):
        for s in (-.23, .23):
            tubo(e, codo([(.34, .0, s), (.34, .78, s), (-.1, .78, s), (-.1, -1.25, s)], .15, 5), .021, "metal", "c9ccc6", 10)
            disco(e, (.34, .07, s), "y", .05, .02, "metal", "9aa09a", 12)
        for y in (-.25, -.55, -.85, -1.15):
            caja(e, (-.1, y, 0), (.07, .022, .44), "metal", "aab0a8", .005)
    # el cartel, con el salvavidas colgado
    c = pieza("cartel")
    with mover(-3.45, 0, -2.55, ry=28, rz=2.5):
        for s in (-.38, .38):
            tubo(c, [(s, -.1, 0), (s, 1.62, 0)], .024, "pintura", "8d8a82", 10)
        caja(c, (0, 1.3, .03), (.98, .62, .018), "pintura", "e6d9b8", .006, .3)
        for y in (1.6, 1.0):
            caja(c, (0, y, .041), (.96, .03, .004), "pintura", "a8261c", .001)
        for s in (-.45, .45):
            for y in (1.06, 1.54):
                tornillo(c, (s, y, .04))
        with mover(.02, .62, .06, rx=6):
            anillo(c, (0, 0, 0), .27, .062)
    # tumbona de caño y lona a rayas
    t = pieza("tumbona")
    with mover(3.35, .05, 2.55, ry=208):
        tumbona(t)
    agua = pieza("agua")
    malla(agua, [[(lambda q: (q[0], 0, q[1]))(vaso(g, k)) for g in an] for k in (1.0, .75, .45, .001)], "agua", (1, 1, 1), (0, 1, 0))
    f = pieza("flota")
    hojas(f, 46, lambda: (lambda g, k: vaso(g, k))(rng.uniform(0, 2 * math.pi), rng.uniform(.25, 1) ** .5 * .95))


def anillo(pz, c, R, r):
    """Salvavidas: blanco con cuatro fajas rojas y su cuerda."""
    n, m = 32, 10
    filas = []
    for i in range(m + 1):
        a = 2 * math.pi * i / m
        filas.append([(c[0] + (R + r * math.cos(a)) * math.cos(2 * math.pi * j / n), c[1] + (R + r * math.cos(a)) * math.sin(2 * math.pi * j / n), c[2] + r * .8 * math.sin(a)) for j in range(n)])
    centro = lambda q: (lambda g: (q.x - c[0] - R * math.cos(g), q.y - c[1] - R * math.sin(g), q.z - c[2]))(math.atan2(q.y - c[1], q.x - c[0]))
    malla(pz, filas, "plastico", lambda q: T.lin("a8261c") if (math.degrees(math.atan2(q.y - c[1], q.x - c[0])) + 22) % 90 < 34 else T.lin("e9e2cd"), centro)
    for i in range(4):
        g0 = math.radians(i * 90 + 8)
        pts = []
        for k in range(7):
            g = g0 + math.radians(74) * k / 6
            rr = R + r + .012 + .05 * math.sin(math.pi * k / 6)
            pts.append((c[0] + rr * math.cos(g), c[1] + rr * math.sin(g), c[2]))
        tubo(pz, pts, .008, "tela", "cbb98d", 6)


def tumbona(t):
    for s in (-.31, .31):
        tubo(t, codo([(s, .02, .72), (s, .32, .72), (s, .32, -.38), (s, .86, -.92)], .07, 4), .016, "metal", "b7bab2", 8)
        tubo(t, [(s, .32, -.3), (s, .02, -.55)], .014, "metal", "b7bab2", 8)
    for (y, z) in ((.32, .7), (.86, -.92), (.03, .72), (.03, -.55)):
        tubo(t, [(-.31, y, z), (.31, y, z)], .014, "metal", "b7bab2", 8)
    tira = 9
    for i in range(tira):
        x0, x1 = -.29 + .58 * i / tira, -.29 + .58 * (i + 1) / tira
        if i == 6:                                      # una franja rota que cuelga
            fila = [(.33, .68), (.31, .4), (.2, .18), (.03, .1)]
        else:
            fila = [(.335, .7), (.27, .42), (.255, .12), (.265, -.18), (.34, -.4), (.55, -.62), (.86, -.92)]
        for lado in (1, -1):
            malla(t, [[(x0, y + .004 * lado, z), (x1, y + .004 * lado, z)] for y, z in fila], "tela", "d9cfae" if i % 2 else "35608a", (0, lado, .4 * lado), False)


def hojas(pz, n, donde):
    for i in range(n):
        x, z = donde()
        r = rng.uniform(.035, .075)
        g = rng.uniform(0, 360)
        with mover(x, .006 + rng.uniform(0, .006), z, ry=g, rx=rng.uniform(-9, 9), rz=rng.uniform(-9, 9)):
            v = [pz.vert(q) for q in ((0, 0, -r), (r * .55, .006, -r * .1), (r * .3, .004, r * .7), (0, 0, r * 1.15), (-r * .3, .004, r * .7), (-r * .55, .006, -r * .1))]
            pz.cara(v[::-1], "hoja", [(0, 0)] * 6, T.lin(rng.choice(["8a6a24", "a4552a", "6f7a2c", "5d4a22", "b58a34"])))


def pato(clave="flota"):
    """El patito. Todo jefe del partido tiene uno."""
    p = pieza("pato")
    bola(p, (0, .055, 0), .1, "plastico", "e0a81e", 18, 10, .72)
    with mover(0, .09, .085, rx=62):
        rev(p, (0, 0, 0), "y", [(.045, -.05), (.03, .02), (0, .06)], "plastico", "e0a81e", 12)
    bola(p, (0, .16, -.05), .062, "plastico", "e6b024", 16, 10)
    with mover(0, .15, -.115, rx=-90):
        rev(p, (0, 0, 0), "y", [(.026, -.012), (.022, .012), (.0, .03)], "plastico", "a8261c", 10)
    for s in (-1, 1):
        bola(p, (s * .032, .178, -.099), .009, "goma", "14120f", 8, 6)
    # gorrita con estrella no: una corbata
    caja(p, (0, .095, -.098), (.022, .05, .012), "tela", "a8261c", .004)


# ---------------------------------------------------------------- 2. la de lona

def lona():
    p = pieza("obra")
    L, W, H, R = 1.8, 1.1, .72, .28

    def borde(n=64):
        return [(x, z) for x, z in T.redondeo(L * 2, W * 2, R, 5)]
    con = borde()
    fino = []
    for i in range(len(con)):                           # lados largos partidos para que la lona pueda hacer panza
        a, b = con[i], con[(i + 1) % len(con)]
        d = math.hypot(a[0] - b[0], a[1] - b[1])
        k = max(1, round(d / .15))
        fino += [(lerp(a[0], b[0], j / k), lerp(a[1], b[1], j / k)) for j in range(k)]
    largo = [0.0]
    for i in range(len(fino)):
        a, b = fino[i], fino[(i + 1) % len(fino)]
        largo.append(largo[-1] + math.hypot(a[0] - b[0], a[1] - b[1]))
    postes = [(-1.8, y) for y in (-.5, .5)] + [(1.8, y) for y in (-.5, .5)] + [(x, s * 1.1) for x in (-1.2, -.4, .4, 1.2) for s in (-1, 1)]

    def panza(x, z, y):
        d = min(math.hypot(x - a, z - b) for a, b in postes)
        return (.02 + .085 * min(1, d / .4)) * math.sin(math.pi * min(1, max(0, y / H)) ** .75)

    def corrido(q, m):
        n = math.hypot(q[0] / L ** 1, q[1] / W) or 1
        nx = max(0, abs(q[0]) - (L - R)) * math.copysign(1, q[0])
        nz = max(0, abs(q[1]) - (W - R)) * math.copysign(1, q[1])
        d = math.hypot(nx, nz) or 1
        return (q[0] + nx / d * m, q[1] + nz / d * m)

    def lado(m, s):
        filas = []
        for i in range(9):
            y = H * i / 8
            filas.append([(lambda t: (t[0], y, t[1]))(corrido(q, m + panza(q[0], q[1], y))) for q in fino])
        malla(p, filas, "lona", lambda c: mezcla("3d7da0" if s > 0 else "5b9bb4", "2c5a5c" if s > 0 else "4c6a4a", min(1, max(0, .35 + .5 * ruido(c.x * 2, c.z * 2 + c.y * 3, 4) + (.35 - c.y) * .8))),
              lambda c: (c.x * s, 0, c.z * s * 1.6), uv=lambda q, i, j: (largo[j], q[1]))
    lado(0, 1)
    lado(-.012, -1)
    malla(p, [[(q[0] * k, .015 + .008 * ruido(q[0] * k * 5, q[1] * k * 5), q[1] * k) for q in fino] for k in (1.03, .7, .35, .001)], "lona", lambda c: mezcla("4f8ea6", "46603f", min(1, max(0, .5 + .7 * ruido(c.x * 2, c.z * 2, 1)))), (0, 1, 0))
    # la banda de arriba y el caño
    malla(p, [[(lambda t: (t[0], y, t[1]))(corrido(q, m)) for q in fino] for (m, y) in ((.03, H - .1), (.036, H - .02), (.02, H + .03), (-.02, H + .028), (-.03, H - .03))], "lona", "d9d3bd",
          lambda c: (0, 1, 0) if c.y > H + .01 else ((c.x, .2, c.z) if True else 0), uv=lambda q, i, j: (largo[j], i * .05))
    for (x, z) in postes:
        en_x = abs(x) > 1.7
        fx, fz = (math.copysign(1, x), 0) if en_x else (0, math.copysign(1, z))
        a = rng.uniform(-.015, .015)
        tubo(p, [(x + fx * .055, H + .01, z + fz * .055), (x + fx * .13, .03, z + fz * .13)], .019, "metal", "c2c4bc", 8)
        tubo(p, [(x + fx * .06, H * .5, z + fz * .06), (x + fx * .42, .02, z + fz * .42)], .013, "metal", "a9aca4", 8)
        caja(p, (x + fx * .42, .012, z + fz * .42), (.11, .02, .11), "madera", "8a7452", .004)
        disco(p, (x + fx * .055, H - .01, z + fz * .055), "x" if en_x else "z", .032, .03, "goma", "2a2724", 10)
    # parches de cámara de bicicleta
    for (x, y, giro, w) in ((-.95, .34, 12, .2), (.75, .45, -20, .15), (1.0, .2, 6, .12)):
        m = panza(x, 1.1, y)
        with mover(x, y, 1.1 + m + .004, rz=giro, rx=-math.degrees(math.atan((panza(x, 1.1, y + .05) - m) / .05)) * -1):
            extruir(p, T.redondeo(w, w * .75, .03, 3), -.002, .007, "goma", "1e1c1a", .002)
            for s in (-1, 1):
                for r in (-1, 1):
                    caja(p, (s * w * .42, r * w * .3, .009), (.026, .006, .003), "tela", "d9cfae", .001)
    # escalerilla de madera, por fuera
    e = pieza("escalerilla")
    with mover(1.25, 0, 1.42):
        for s in (-.2, .2):
            with mover(s, 0, 0, rx=-17):
                caja(e, (0, .44, 0), (.045, .92, .07), "madera", "b0986e", .006, .4)
        for i in range(3):
            y = .2 + i * .23
            caja(e, (0, y, -y * math.tan(math.radians(17)) + .0), (.44, .03, .11), "madera", varia("b59b6d", .1), .005)
    # la alfombra vieja debajo, para que no pinchen las piedras
    base = pieza("base")
    malla(base, [[(lambda t: (t[0], y, t[1]))(corrido(q, m + .05 * ruido(q[0] * 3, q[1] * 3, 7))) for q in fino] for (m, y) in ((-.1, .012), (.3, .014), (.46, -.02))], "tierra",
          lambda c: mezcla("8f7d5b", "6d6a44", .5 + .5 * ruido(c.x * 2, c.z * 2)), (0, 1, 0))
    h = pieza("hierba")
    for i in range(70):
        q = rng.choice(fino)
        x, z = corrido(q, rng.uniform(.14, .5))
        mata(h, (x, 0, z), rng.uniform(.08, .26), 7, .1)
    agua = pieza("agua")
    malla(agua, [[(lambda t: (t[0], 0, t[1]))(corrido((q[0], q[1]), -.0) if k == 1 else (q[0] * k, q[1] * k)) for q in fino] for k in (1, .6, .001)], "agua", (1, 1, 1), (0, 1, 0))
    f = pieza("flota")
    hojas(f, 16, lambda: (rng.uniform(-1.6, 1.6), rng.uniform(-.95, .95)))


# ---------------------------------------------------------------- 3. el tanque australiano

def tanque():
    p = pieza("obra")
    R, H, n = 2.3, 1.08, 56
    paso = .12
    pasos = 54

    def perfil(s, y0=0, y1=H):
        return [(R + .014 * math.sin(2 * math.pi * (y0 + (y1 - y0) * i / pasos) / paso) + s, y0 + (y1 - y0) * i / pasos) for i in range(pasos + 1)]

    def anillo_chapa(s, hacia):
        filas = [[(r * math.cos(2 * math.pi * j / n), y, r * math.sin(2 * math.pi * j / n)) for j in range(n)] for r, y in perfil(s)]

        def tono(c):
            g = math.atan2(c.z, c.x)
            hoja = int((g + math.pi) / (2 * math.pi) * 6) + (6 if c.y > H / 2 else 0)
            base = mezcla("c9cdca", "a4a9a2", (hoja * 37 % 10) / 10)
            oxi = max(0, ruido(g * 5, c.y * 1.2, 6) * .9 + (.28 - c.y) * 1.6)
            oxi = min(1, oxi)
            f = T.lin("8a4a24")
            if hacia < 0:
                v = min(1, max(0, (.95 - c.y) * 2.2))
                base = tuple(lerp(base[k], T.lin("5c7050")[k], v * .75) for k in range(3))
            return tuple(lerp(base[k], f[k], oxi * .8) for k in range(3))
        malla(p, filas, "galvanizado", tono, lambda c: (c.x * hacia, 0, c.z * hacia), uv=lambda q, i, j: (2 * math.pi * R * j / n, q[1]))
    anillo_chapa(0, 1)
    anillo_chapa(-.006, -1)
    # el borde de arriba enrollado, y las costuras con remaches
    tubo(p, [(R * math.cos(2 * math.pi * j / 60), H + .008, R * math.sin(2 * math.pi * j / 60)) for j in range(61)], .021, "galvanizado", "b4b8b2", 8, False)
    for k in range(6):
        for (y0, y1, giro) in ((.0, H / 2, 0), (H / 2, H, 30)):
            g = k * 60 + giro
            with mover(ry=g):
                caja(p, (R + .013, (y0 + y1) / 2, 0), (.012, y1 - y0 - .01, .075), "galvanizado", "a9aea6", .003, .3)
                for i in range(6):
                    for s in (-.022, .022):
                        disco(p, (R + .021, y0 + .05 + i * (y1 - y0 - .1) / 5, s), "x", .008, .006, "metal", "8d8a82", 7)
    disco_fondo = [[(R * k * math.cos(2 * math.pi * j / n), .03, R * k * math.sin(2 * math.pi * j / n)) for j in range(n)] for k in (1, .66, .33, .001)]
    malla(p, disco_fondo, "hormigon", lambda c: mezcla("7d8468", "46553a", .5 + .5 * ruido(c.x, c.z)), (0, 1, 0))
    # zócalo de hormigón mal cortado, tapado de pasto
    b = pieza("base")
    filas = []
    for (m, y) in ((-.04, .1), (.16, .085), (.3, .03), (.55, -.03)):
        f = []
        for j in range(n):
            g = 2 * math.pi * j / n
            r = R + m + (.09 * ruido(math.cos(g) * 4, math.sin(g) * 4, 9) if m > 0 else 0)
            f.append((r * math.cos(g), y + (.01 * ruido(g * 9, m * 5) if m > 0 else 0), r * math.sin(g)))
        filas.append(f)
    malla(b, filas[:3], "hormigon", lambda c: mezcla("b1a991", "7f7b63", .5 + .5 * ruido(c.x * 2, c.z * 2, 3)), (0, 1, 0))
    malla(b, filas[2:], "tierra", "7b6f4c", (0, 1, 0))
    h = pieza("hierba")
    for i in range(95):
        g = rng.uniform(0, 2 * math.pi)
        r = R + rng.uniform(.26, .62)
        mata(h, (r * math.cos(g), -.01, r * math.sin(g)), rng.uniform(.12, .42), 8, .13)
    # el caño que lo llena, con su canilla, y un tablón para subir
    c = pieza("escalerilla")
    with mover(ry=-140):
        tubo(c, codo([(R + .28, -.1, 0), (R + .28, 1.42, 0), (R - .32, 1.42, 0), (R - .32, 1.3, 0)], .07, 5), .026, "oxido", "b98a5c", 10)
        disco(c, (R + .28, .75, 0), "y", .042, .05, "oxido", "8a5a34", 8)
        disco(c, (R + .1, 1.42, 0), "x", .044, .06, "metal", "a08a5a", 8)
        with mover(R + .1, 1.5, 0):
            tubo(c, [(0, -.06, 0), (0, .03, 0)], .01, "metal", "a08a5a", 8)
            rev(c, (0, .03, 0), "y", [(.045, -.008), (.052, 0), (.045, .008)], "pintura", "a8261c", 14)
            caja(c, (0, .03, 0), (.09, .01, .014), "pintura", "a8261c", .002)
    with mover(ry=-90):                                 # la escalera de mano mira a +z
        with mover(R + .3, 0, 0, rz=15):
            for s in (-.21, .21):
                caja(c, (0, .6, s), (.065, 1.26, .042), "madera", "a58c62", .006, .4)
            for i in range(4):
                caja(c, (0, .2 + i * .28, 0), (.075, .034, .46), "madera", varia("ad9468", .1), .006)
    agua = pieza("agua")
    malla(agua, [[(R * .994 * k * math.cos(2 * math.pi * j / n), 0, R * .994 * k * math.sin(2 * math.pi * j / n)) for j in range(n)] for k in (1, .7, .35, .001)], "agua", (1, 1, 1), (0, 1, 0))
    f = pieza("flota")

    def cae():
        g, r = rng.uniform(0, 6.28), 2.15 * rng.random() ** .4
        return (r * math.cos(g), r * math.sin(g))
    hojas(f, 26, cae)


if __name__ == "__main__":
    for f in (cavada, lona, tanque, pato):
        reiniciar(23)
        T.ECONOMIA[0] = False
        f()
        armar("piscina_" + f.__name__, alcance=1.1, mugre=.1, fuerza=.6, rayos=14, suelo=False)
