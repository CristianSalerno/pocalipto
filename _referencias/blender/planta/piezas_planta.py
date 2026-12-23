# LA PLANTA NUCLEAR (MS-10, 23/12/2026): chimenea, torre rota, reactor, grúa, turbina, paneles, camión y objetos.
# Uso: Blender --background --python _referencias/blender/planta/piezas_planta.py [-- REPO solo=turbina,camion]
# Coordenadas de Godot. Solo salen nombres de material y color por vértice; la textura la pone materiales_casa.gd.
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "casas"))
import taller_casas as C  # noqa: E402
from taller_casas import *  # noqa: E402,F401,F403
from taller_casas import T  # noqa: E402

T.SALIDA = os.path.join(C.REPO, "assets", "planta")
pi, sin, cos = math.pi, math.sin, math.cos
AMARILLO, GRAFITO, ACERO = "c9a227", "34343a", "8f9290"


def viga(p, a, b, g, mat="metal", color=GRIS):
    tubo(p, [a, b], g, mat, color, 4)


def puntos_circulo(r, y, n, giro=0.0):
    return [(r * cos(giro + 2 * pi * i / n), y, r * sin(giro + 2 * pi * i / n)) for i in range(n)]


# ------------------------------------------------------------------ lo que se ve de lejos
def chimenea():
    p = pieza("chimenea")
    alto, bandas = 64.0, 9
    radio = lambda y: 3.3 - 1.25 * y / alto
    for i in range(bandas):
        a, b = alto * i / bandas, alto * (i + 1) / bandas
        rev(p, (0, 0, 0), "y", [(radio(a), a), (radio((a + b) / 2), (a + b) / 2), (radio(b), b)], "hormigon",
            varia("b5301f" if i % 2 else "e8ddc4", .08), 24)
    rev(p, (0, 0, 0), "y", [(radio(alto), alto - .6), (radio(alto) + .35, alto - .4), (radio(alto) + .35, alto + .3), (1.75, alto + .3), (1.7, alto - 5)],
        "hormigon", "5a4a42", 24)
    for y in (14, 28, 42, 56):                                   # pasarelas con baranda
        r = radio(y)
        rev(p, (0, 0, 0), "y", [(r, y), (r + 1.0, y), (r + 1.0, y + .14), (r, y + .14)], "oxido", OXIDO, 20)
        q = puntos_circulo(r + .95, y + 1.1, 16)
        tubo(p, q + [q[0]], .035, "oxido", OXIDO, 4)
        for x, _, z in q[::2]:
            tubo(p, [(x, y, z), (x, y + 1.1, z)], .03, "oxido", OXIDO, 4)
    n = 6                                                        # torre de celosía que la abraza
    for i in range(n):
        a, b = 2 * pi * i / n, 2 * pi * (i + 1) / n
        tubo(p, [(5.4 * cos(a), 0, 5.4 * sin(a)), (3.7 * cos(a), 42, 3.7 * sin(a))], .19, "oxido", OXIDO, 6)
        for k in range(6):
            y0, y1 = k * 7.0, (k + 1) * 7.0
            r0, r1 = 5.4 - 1.7 * y0 / 42, 5.4 - 1.7 * y1 / 42
            viga(p, (r0 * cos(a), y0, r0 * sin(a)), (r1 * cos(b), y1, r1 * sin(b)), .09, "oxido", OXIDO)
            viga(p, (r1 * cos(a), y1, r1 * sin(a)), (r1 * cos(b), y1, r1 * sin(b)), .1, "oxido", OXIDO)
    for s in (-.25, .25):                                        # escalera de mano al frente
        tubo(p, [(s, 0, radio(0) + .3), (s, 56, radio(56) + .3)], .04, "oxido", OXIDO, 4)
    for i in range(70):
        y = .6 + i * .8
        tubo(p, [(-.25, y, radio(y) + .3), (.25, y, radio(y) + .3)], .025, "oxido", OXIDO, 3)


def torre():
    """Torre de refrigeración con media boca derrumbada: dos caras y el canto roto."""
    p = pieza("torre")
    alto, n, m = 46.0, 56, 16
    perfil = lambda y: 12.2 * math.sqrt(1 + ((y - 34) / 27.0) ** 2)
    rng.seed(5)
    dientes = [rng.uniform(-1.6, 1.6) for _ in range(n)]
    tope = []
    for i in range(n):
        a = 2 * pi * i / n
        d = (cos(a - pi * .36) + 1) / 2                            # el bocado mira al sureste
        d2 = max(0, d - .42) / .58
        tope.append(alto - 27 * d2 ** 1.35 + (dientes[i] * (1.0 + d2) if d2 > .02 else 0))
    base = 5.0
    fuera, dentro_ = [], []
    for lista, r_menos in ((fuera, 0.0), (dentro_, .45)):
        for i in range(n):
            a = 2 * pi * i / n
            fila = []
            for j in range(m + 1):
                y = base + (tope[i] - base) * j / m
                r = perfil(y) - r_menos
                fila.append(p.vert((r * cos(a), y, r * sin(a))))
            lista.append(fila)
    cor = [varia("bdb6a6", .06) for _ in range(n)]
    for i in range(n):
        k = (i + 1) % n
        for j in range(m):
            y0, y1 = base + (tope[i] - base) * j / m, base + (tope[i] - base) * (j + 1) / m
            u0, u1 = i * 1.5 / 4, (i + 1) * 1.5 / 4
            negro = .55 if j == m - 1 and tope[i] < alto - 3 else 1.0
            c = tuple(x * negro * (1 - .18 * ((i * 7 + j) % 5 == 0)) for x in cor[i])
            uv = [(u0, -y0 / 4), (u0, -y1 / 4), (u1, -y1 / 4), (u1, -y0 / 4)]
            p.cara([fuera[i][j], fuera[i][j + 1], fuera[k][j + 1], fuera[k][j]], "hormigon", uv, c)
            p.cara([dentro_[i][j], dentro_[k][j], dentro_[k][j + 1], dentro_[i][j + 1]], "hormigon", [uv[0], uv[3], uv[2], uv[1]], tuple(x * .6 for x in c))
        uv = [(0, 0), (.4, 0), (.4, .1), (0, .1)]
        p.cara([fuera[i][m], dentro_[i][m], dentro_[k][m], fuera[k][m]], "hormigon", uv, T.lin("8a8074"))
        p.cara([fuera[i][0], fuera[k][0], dentro_[k][0], dentro_[i][0]], "hormigon", uv, T.lin("8a8074"))
    r0, r1 = perfil(0) + .3, perfil(base) - .2
    for i in range(28):                                          # patas en V
        a = 2 * pi * i / 28
        for s in (-1, 1):
            b = a + s * pi / 28
            tubo(p, [(r0 * cos(a), 0, r0 * sin(a)), (r1 * cos(b), base + .2, r1 * sin(b))], .32, "hormigon", HORMIGON, 5)
    rev(p, (0, 0, 0), "y", [(r0 + .8, 0), (r0 + .8, .7), (r0 + .2, .7), (r0 + .2, .0)], "hormigon", HORMIGON, 40)
    for i in range(n):                                           # hierros doblados en el canto roto
        if tope[i] > alto - 4:
            continue
        a = 2 * pi * (i + .3) / n
        r, y = perfil(tope[i]) - .2, tope[i]
        s = rng.uniform(.6, 2.2)
        q = rng.uniform(-1.4, .5)
        tubo(p, curva((r * cos(a), y - .3, r * sin(a)), (r * cos(a), y + s * .6, r * sin(a)), ((r + q) * cos(a), y + s, (r + q) * sin(a)),
                      ((r + q * 1.6) * cos(a), y + s * .7, (r + q * 1.6) * sin(a)), 5), .06, "oxido", OXIDO, 4)


# ------------------------------------------------------------------ el reactor
def pozo():
    """La boca del reactor: anillo de hormigón y acero, y adentro los canales de combustible a medio salir."""
    p = pieza("pozo")
    rev(p, (0, 0, 0), "y", [(7.0, 0), (6.9, .5), (6.3, .75), (5.55, .75), (5.4, .55), (5.4, -3.2)], "hormigon", "9a948a", 40)
    rev(p, (0, 0, 0), "y", [(5.75, .74), (5.75, .86), (5.42, .86), (5.42, -.5)], "oxido", "a06a48", 40)
    rev(p, (0, 0, 0), "y", [(5.4, -2.2), (0, -2.2)], "hormigon", "3a3430", 32)
    for i in range(20):
        a = 2 * pi * i / 20
        disco(p, (6.0 * cos(a), .8, 6.0 * sin(a)), "y", .12, .16, "metal", ACERO, 8)
    rng.seed(3)
    for x in range(-6, 7):
        for z in range(-6, 7):
            r = math.hypot(x, z) * .74
            if r > 4.9 or rng.random() < .12:
                continue
            h = rng.uniform(-1.9, -1.0) + (.9 if rng.random() < .12 else 0)
            with mover(x * .74 + rng.uniform(-.05, .05), h, z * .74 + rng.uniform(-.05, .05), rx=rng.uniform(-9, 9), rz=rng.uniform(-9, 9)):
                q = rng.random()
                caja(p, (0, -.4, 0), (.52, .9, .52), "metal", varia(AMARILLO if q < .16 else ("a8261c" if q < .28 else "6a6660"), .2), .04)
                disco(p, (0, .08, 0), "y", .14, .1, "metal", "3a3835", 8)
    for i in range(16):                                          # caños arrancados que asoman
        a = rng.uniform(0, 6.28)
        r = rng.uniform(4.6, 5.3)
        x, z = r * cos(a), r * sin(a)
        tubo(p, curva((x, -2, z), (x, .3, z), (x * .96, rng.uniform(.4, 1.0), z * .96), (x * rng.uniform(.8, 1.15), rng.uniform(.2, 1.3), z * rng.uniform(.8, 1.1)), 6),
             rng.uniform(.06, .13), "oxido", OXIDO, 6)


def tapa():
    """La tapa: disco enorme con los canales cortados y las orejas de izar. Origen en el centro de abajo."""
    p = pieza("tapa")
    rev(p, (0, 0, 0), "y", [(0, 0), (5.3, 0), (5.62, .3), (5.62, 1.05), (5.4, 1.25), (0, 1.25)], "hormigon", "a39c8f", 40)
    for y in (.32, .98):
        rev(p, (0, 0, 0), "y", [(5.6, y - .08), (5.74, y - .06), (5.74, y + .06), (5.6, y + .08)], "metal", "7d7a72", 40)
    for i in range(32):                                          # franja amarilla y negra del canto
        a0, a1 = 2 * pi * i / 32, 2 * pi * (i + 1) / 32
        q = [p.vert((5.66 * cos(a), y, 5.66 * sin(a))) for a, y in ((a0, .45), (a0, .86), (a1, .86), (a1, .45))]
        p.cara(q, "pintura", [(0, 0), (0, .3), (.6, .3), (.6, 0)], T.lin(AMARILLO if i % 2 else NEGRO))
    rng.seed(9)
    for x in range(-6, 7):
        for z in range(-6, 7):
            if math.hypot(x, z) * .76 > 4.9:
                continue
            caja(p, (x * .76, 1.29, z * .76), (.6, .1, .6), "metal", varia(AMARILLO if (x + z) % 5 == 0 else ("a8261c" if (x * z) % 7 == 3 else "77736b"), .15), .03)
    for i in range(4):
        a = pi / 4 + i * pi / 2
        with mover(4.6 * cos(a), 1.25, 4.6 * sin(a), ry=-math.degrees(a)):
            caja(p, (0, .3, 0), (.7, .7, .2), "metal", "8f3a26", .04)
            tubo(p, [(.18 * cos(k), .75 + .18 * sin(k), 0) for k in [j * pi / 5 for j in range(11)]], .06, "metal", ACERO, 6)
    for i in range(26):                                          # tubos cortados que cuelgan
        a, r = rng.uniform(0, 6.28), rng.uniform(1, 4.9)
        x, z, l = r * cos(a), r * sin(a), rng.uniform(.3, 1.1)
        tubo(p, curva((x, .1, z), (x, -l * .5, z), (x, -l * .8, z), (x + rng.uniform(-.4, .4), -l, z + rng.uniform(-.4, .4)), 4), .07, "oxido", OXIDO, 5)


def grua():
    """Pórtico sobre el pozo (vano 15 m, alto 9,4) con el malacate arriba. La tapa cuelga de sus cadenas."""
    p = pieza("grua")
    for s in (-1, 1):
        for z in (-2.2, 2.2):
            with mover(s * 7.9, 0, z):
                caja(p, (0, .2, 0), (1.3, .4, 1.3), "hormigon", HORMIGON, .05)
                caja(p, (0, 4.6, 0), (.55, 8.6, .55), "pintura", varia(AMARILLO, .06), .03)
        viga(p, (s * 7.9, .6, -2.2), (s * 7.9, 5, 2.2), .12, "pintura", AMARILLO)
        viga(p, (s * 7.9, 5, -2.2), (s * 7.9, 8.6, 2.2), .12, "pintura", AMARILLO)
        caja(p, (s * 7.9, 8.8, 0), (.7, .7, 5.4), "pintura", varia(AMARILLO, .06), .03)
    for z in (-1.3, 1.3):
        caja(p, (0, 9.35, z), (17.4, .9, .35), "pintura", varia(AMARILLO, .06), .03)
        for i in range(9):
            caja(p, (-7.2 + i * 1.8, 9.35, z * 1.16), (.1, .8, .12), "pintura", "a88420", .01)
    with mover(0, 9.8, 0):                                       # carro con tambor
        caja(p, (0, .25, 0), (3.4, .3, 3.4), "metal", "5c5a55", .04)
        rev(p, (0, .95, 0), "x", [(.0, -1.2), (.75, -1.2), (.75, -1.05), (.5, -1.05), (.5, 1.05), (.75, 1.05), (.75, 1.2), (0, 1.2)], "oxido", "8a5a40", 18)
        caja(p, (1.9, .8, 0), (1.0, .9, 1.0), "pintura", VERDE, .06)
    texto(p, "150 Т", (0, 9.35, 1.49), .5, .04, "pintura", NEGRO)


def cadenas():
    """Cuatro cadenas de 1 m de alto (se estiran al bajar la tapa); arriba y = 0."""
    p = pieza("cadenas")
    for i in range(4):
        a = pi / 4 + i * pi / 2
        x, z = cos(a), sin(a)
        tubo(p, [(x * .9, 0, z * .9), (x * 4.6, -1, z * 4.6)], .07, "oxido", "7a5a48", 6)


def malacate():
    """El torno a mano: bancada, engranajes y dos volantes con manija. "Rueda" gira en X."""
    p = pieza("cuerpo")
    caja(p, (0, .08, 0), (1.9, .16, 1.3), "hormigon", HORMIGON, .03)
    for x in (-.62, .62):
        extruir_x(p, [(-.5, .16), (.5, .16), (.22, 1.25), (-.22, 1.25)], x, .12, "pintura", VERDE)
    rev(p, (0, .72, -.28), "x", [(0, -.56), (.3, -.56), (.3, -.5), (.2, -.5), (.2, .5), (.3, .5), (.3, .56), (0, .56)], "oxido", "8a5a40", 16)
    for i in range(8):
        rev(p, (-.44 + i * .125, .72, -.28), "x", [(.2, -.05), (.25, 0), (.2, .05)], "metal", "6d6a62", 14)
    caja(p, (0, 1.42, .1), (.9, .3, .06), "pintura", "e0d6b8", .02)
    texto(p, "КРУТИ!", (0, 1.42, .14), .17, .02, "pintura_roja", ROJO)
    tubo(p, [(-.3, 1.2, .08), (-.3, 1.5, .08)], .025, "metal", GRIS, 6)
    tubo(p, [(.3, 1.2, .08), (.3, 1.5, .08)], .025, "metal", GRIS, 6)
    q = pieza("Rueda", (0, 1.05, 0))
    tubo(q, [(-1.0, 1.05, 0), (1.0, 1.05, 0)], .05, "metal", ACERO, 8)
    rev(q, (0, 1.05, 0), "x", [(0, -.05), (.24, -.05), (.24, .05), (0, .05)], "oxido", "8a5a40", 18)
    for s in (-1, 1):
        aro = [(s * .9, 1.05 + .5 * cos(2 * pi * i / 20), .5 * sin(2 * pi * i / 20)) for i in range(21)]
        tubo(q, aro, .04, "pintura_roja", ROJO, 7)
        for i in range(5):
            a = 2 * pi * i / 5
            tubo(q, [(s * .9, 1.05, 0), (s * .9, 1.05 + .5 * cos(a), .5 * sin(a))], .028, "pintura_roja", ROJO, 6)
        tubo(q, [(s * .9, 1.52, 0), (s * 1.25, 1.52, 0)], .035, "madera", MADERA, 8)


def extruir_x(p, puntos, x, g, mat, color):
    with mover(x, 0, 0, ry=90):
        extruir(p, [(-a, b) for a, b in puntos], -g / 2, g / 2, mat, color, .01)


# ------------------------------------------------------------------ sala de máquinas
def turbina():
    p = pieza("turbina")
    caja(p, (0, .45, 0), (14.0, .9, 3.8), "hormigon", "a8a296", .06)
    perfil = [(0, -6.4), (.7, -6.4), (.75, -5.9), (1.15, -5.7), (1.25, -4.4), (.85, -4.2), (.85, -3.9), (1.45, -3.6), (1.7, -2.6), (1.45, -1.6), (.8, -1.4),
              (.8, -1.1), (1.45, -.9), (1.7, .1), (1.45, 1.1), (.7, 1.3), (.6, 1.9)]
    rev(p, (0, 1.75, 0), "x", perfil, "pintura", CELESTE, 28)
    rev(p, (0, 1.75, 0), "x", [(.55, 1.8), (1.35, 1.9), (1.45, 2.1), (1.45, 5.4), (1.3, 5.6), (.6, 5.7), (.6, 6.3), (0, 6.35)], "pintura", "8a9a7c", 28)
    for x in (-5.05, -2.6, .1, 2.6, 3.75, 4.9):
        r = {-5.05: 1.24, -2.6: 1.7, .1: 1.7}.get(x, 1.47)
        rev(p, (x, 1.75, 0), "x", [(r - .1, -.12), (r + .1, -.12), (r + .1, .12), (r - .1, .12)], "metal", "6f746f", 28)
        for i in range(14):
            a = 2 * pi * i / 14
            disco(p, (x, 1.75 + (r + .1) * sin(a), (r + .1) * cos(a)), "x", .05, .3, "metal", ACERO, 6)
    for s in (-1, 1):
        caja(p, (-1.2, 1.62, s * 1.62), (4.9, .16, .3), "metal", "6f746f", .02)
        tubo(p, curva((-5, 2.6, s * .6), (-5, 3.9, s * .8), (-4, 4.1, s * 1.1), (-2.6, 3.1, s * 1.0), 10), .28, "metal", "9a8f7c", 12)
        tubo(p, [(-2.6, 3.1, s), (.1, 3.35, s), ], .24, "metal", "9a8f7c", 12)
    caja(p, (3.7, 3.35, 0), (1.6, .6, 1.0), "pintura", "8a9a7c", .05)
    caja(p, (6.5, 1.5, 1.35), (.7, 1.5, .5), "pintura", CREMA, .03)
    for i in range(3):
        disco(p, (6.5, 1.0 + i * .42, 1.62), "z", .13, .06, "metal", BLANCO, 12)
    texto(p, "№ 1", (3.7, 1.8, 1.5), .62, .05, "pintura_roja", ROJO)
    for i in range(9):                                           # baranda del costado
        x = -6.8 + i * 1.7
        tubo(p, [(x, .9, 1.8), (x, 1.9, 1.8)], .03, "pintura", AMARILLO, 5)
    tubo(p, [(-6.8, 1.9, 1.8), (6.8, 1.9, 1.8)], .03, "pintura", AMARILLO, 5)


def generador():
    """Diesel de emergencia. Boca de carga con tapa roja; "Volante" gira cuando anda."""
    p = pieza("cuerpo")
    caja(p, (0, .15, 0), (3.6, .3, 1.5), "metal", "4d4a45", .03)
    caja(p, (-.55, .95, 0), (1.9, 1.2, .9), "pintura", VERDE, .06)
    for i in range(4):
        x = -1.25 + i * .46
        caja(p, (x, 1.66, 0), (.36, .24, .6), "metal", "6a6860", .03)
        tubo(p, curva((x, 1.7, -.25), (x, 2.0, -.4), (x, 2.0, -.55), (x, 1.9, -.62), 4), .07, "oxido", OXIDO, 7)
    tubo(p, [(-1.4, 1.9, -.62), (.3, 1.9, -.62), (.5, 2.4, -.62), (.5, 3.2, -.62)], .11, "oxido", OXIDO, 9)
    rev(p, (.95, .95, 0), "x", [(0, -.4), (.52, -.4), (.58, -.3), (.58, .5), (.5, .62), (0, .62)], "pintura", "9a8a5c", 18)
    caja(p, (.9, 1.68, 0), (.7, .34, .5), "pintura", CREMA, .03)
    for x in (.72, 1.05):
        disco(p, (x, 1.7, .27), "z", .11, .05, "metal", BLANCO, 12)
    caja(p, (-2.1, 1.1, 0), (.14, 1.4, 1.1), "metal", "3c3a36", .02)
    for i in range(8):
        caja(p, (-2.19, .55 + i * .15, 0), (.05, .07, .98), "metal", "5a5750", .005)
    with mover(-.55, 0, .62):                                    # tanque de gasoil
        rev(p, (0, .72, 0), "x", [(0, -.7), (.24, -.68), (.28, -.6), (.28, .6), (.24, .68), (0, .7)], "pintura", "8a3a28", 14)
        tubo(p, [(.35, .95, 0), (.35, 1.12, 0)], .07, "metal", GRIS, 10)
        disco(p, (.35, 1.14, 0), "y", .1, .06, "pintura_roja", ROJO, 12)
    q = pieza("Volante", (1.75, .95, 0))
    rev(q, (1.75, .95, 0), "x", [(.46, -.07), (.56, -.07), (.56, .07), (.46, .07), (.46, -.07)], "metal", "77736b", 20)
    for i in range(4):
        a = pi * i / 2
        tubo(q, [(1.75, .95, 0), (1.75, .95 + .5 * cos(a), .5 * sin(a))], .045, "metal", "77736b", 6)


def cuadro():
    """Cuadro de fusibles de pie con la puerta abierta; tres huecos vacíos (marcas Fusible1..3)."""
    p = pieza("cuadro")
    caja(p, (0, 1.05, -.16), (1.3, 2.1, .06), "pintura", "7c8a80", .01)
    for x in (-.63, .63):
        caja(p, (x, 1.05, .03), (.05, 2.1, .36), "pintura", "7c8a80", .01)
    for y in (.03, 2.08):
        caja(p, (0, y, .03), (1.3, .06, .36), "pintura", "7c8a80", .01)
    caja(p, (0, 1.05, -.1), (1.14, 1.9, .05), "madera", "4a3a30", .01)
    for i in range(3):
        y = 1.62 - i * .36
        for x in (-.2, .2):
            caja(p, (x, y, -.03), (.1, .13, .1), "metal", "b08a4a", .01)
        caja(p, (-.46, y, -.05), (.14, .2, .05), "pintura", CREMA, .01)
        marca("Fusible%d" % (i + 1), (0, y, .02))
    caja(p, (0, .45, -.03), (.8, .3, .12), "metal", "3c3a36", .02)
    tubo(p, [(-.25, .5, .05), (-.25, .72, .16)], .03, "pintura_roja", ROJO, 8)
    with mover(.66, 0, .2, ry=-62):
        caja(p, (.62, 1.05, 0), (1.24, 2.0, .04), "pintura", "7c8a80", .01)
        extruir(p, [(.62 + a, 1.35 + b) for a, b in [(-.05, .3), (.1, .3), (.03, .06), (.14, .06), (-.08, -.32), (-.01, -.03), (-.13, -.03)]], .02, .035, "pintura", AMARILLO, 0)
    for x in (-.4, -.1, .2):
        tubo(p, [(x, 2.1, -.05), (x, 3.0, -.05)], .045, "metal", "4a4a48", 7)


def pupitre():
    """Un gajo del pupitre de mando (2,4 m), con botones, diales y palancas."""
    p = pieza("pupitre")
    extruir_x(p, [(-.45, 0), (.4, 0), (.4, .72), (.5, .8), (.1, .98), (-.1, 1.42), (-.45, 1.42)], 0, 2.4, "pintura", "a9b0a0")
    rng.seed(4)
    with mover(0, .89, .3, rx=24):
        for i in range(15):
            for j in range(3):
                x = -1.08 + i * .154
                if rng.random() < .15:
                    continue
                c = rng.choice([CREMA, CREMA, "4a4a48", ROJO, "c9a227", VERDE])
                caja(p, (x, .03, -.13 + j * .12), (.07, .05, .07), "pintura", varia(c, .15), .012)
        for x in (-.7, .35, .86):
            tubo(p, [(x, .02, .2), (x, .16, .23)], .014, "metal", ACERO, 6)
            bola(p, (x, .17, .23), .03, "liso", NEGRO, 8, 5)
    with mover(0, 1.2, .03, rx=66):
        for i in range(8):
            x = -1.0 + i * .285
            disco(p, (x, .02, -.05), "y", .1, .05, "metal", "3c3a36", 14)
            disco(p, (x, .05, -.05), "y", .085, .012, "liso", "e8e2cc", 14)
            a = rng.uniform(-1.2, 1.2)
            with mover(x, .062, -.05, ry=math.degrees(a)):
                caja(p, (0, 0, -.03), (.008, .006, .08), "liso", ROJO, 0)


def tablero():
    """Mural de la sala de control: el mapa redondo del reactor, relojes y filas de luces (las luces las pinta Godot)."""
    p = pieza("tablero")
    caja(p, (0, 1.4, 0), (6.4, 2.6, .3), "pintura", "aab2a6", .03)
    for i in range(5):
        caja(p, (-3.2 + i * 1.6, 1.4, .155), (.03, 2.6, .02), "metal", "6f746f", 0)
    disco(p, (0, 1.5, .17), "z", 1.12, .05, "liso", "23262a", 36)
    rev(p, (0, 1.5, .18), "z", [(1.1, -.03), (1.2, -.03), (1.2, .05), (1.1, .05)], "metal", ACERO, 36)
    rng.seed(6)
    for s in (-1, 1):
        for i in range(4):
            for j in range(3):
                x, y = s * (1.65 + i * .42), .75 + j * .45
                disco(p, (x, y, .17), "z", .16, .06, "metal", "3c3a36", 14)
                disco(p, (x, y, .205), "z", .135, .01, "liso", "e8e2cc", 14)
                a = rng.uniform(-130, 130)
                with mover(x, y, .215, rz=a):
                    caja(p, (0, .05, 0), (.012, .11, .006), "liso", ROJO, 0)
        caja(p, (s * 2.28, 2.3, .17), (1.6, .36, .05), "liso", "23262a", .01)
    texto(p, "ВСЁ ХОРОШО", (0, 2.86, .06), .22, .05, "pintura_roja", ROJO)


# ------------------------------------------------------------------ el recinto
def garita():
    p = pieza("garita")
    caja(p, (0, .1, 0), (3.0, .2, 2.6), "hormigon", HORMIGON, .02)
    for x, z, sx, sz in ((0, -1.2, 2.8, .12), (-1.34, 0, .12, 2.4), (1.34, -.45, .12, 1.5)):
        caja(p, (x, .75, z), (sx, 1.1, sz), "tabla", CELESTE, .01)
        caja(p, (x, 2.25, z), (sx, .3, sz), "tabla", CELESTE, .01)
    caja(p, (0, .75, 1.2), (2.8, 1.1, .12), "tabla", CELESTE, .01)
    caja(p, (0, 2.25, 1.2), (2.8, .3, .12), "tabla", CELESTE, .01)
    for x in (-1.34, 0, 1.34):
        for z in (-1.2, 1.2):
            caja(p, (x, 1.3, z), (.12, 2.2, .14), "madera", CREMA, .01)
    with mover(0, 2.52, 0, rx=5):
        caja(p, (0, 0, 0), (3.6, .1, 3.2), "chapa_techo", OXIDO, .01)
    caja(p, (0, 1.25, 1.0), (2.4, .06, .5), "madera", MADERA, .01)
    texto(p, "ПРОПУСК?", (0, 2.25, 1.3), .2, .03, "pintura_roja", ROJO)


def barrera():
    p = pieza("barrera")
    caja(p, (0, .5, 0), (.4, 1.0, .4), "hormigon", HORMIGON, .03)
    with mover(0, 1.05, 0, rz=24):
        caja(p, (-.6, 0, 0), (.6, .3, .26), "metal", "55524c", .03)
        for i in range(8):
            caja(p, (.35 + i * .7, 0, 0), (.7, .13, .1), "pintura", ROJO if i % 2 else BLANCO, .005)


def camion():
    """Camión militar abandonado: puerta abierta, una rueda en llanta y la lona rota. Mira hacia +X."""
    p = pieza("camion")
    v = "66705a"
    for z in (-.42, .42):
        caja(p, (-.3, .82, z), (6.6, .22, .14), "metal", "3c3a36", .02)
    for x, baja in ((2.2, 0), (-1.5, 0), (-2.65, .12)):
        for s in (-1, 1):
            g = baja if s > 0 else 0
            r = .55 if g == 0 else .38
            rev(p, (x, r - .02, s * .98), "z", [(0, -.05), (.3, -.05), (.3, -.16), (r - .06, -.16), (r, -.1), (r, .1), (r - .06, .16), (.3, .16), (.3, .06), (0, .1)],
                "brea" if g == 0 else "oxido", "ffffff" if g == 0 else OXIDO, 18)
            disco(p, (x, r - .02, s * 1.06), "z", .17, .16, "oxido", OXIDO, 10)
    extruir_z(p, [(1.0, .9), (3.35, .9), (3.42, 1.55), (2.35, 1.72), (2.1, 2.55), (1.95, 2.62), (1.0, 2.62)], 2.1, "pintura", v)
    caja(p, (3.42, 1.2, 0), (.08, .5, 1.3), "metal", "3c3a36", .01)
    for i in range(7):
        caja(p, (3.47, 1.2, -.55 + i * .183), (.04, .46, .05), "pintura", v, 0)
    for s in (-1, 1):
        disco(p, (3.45, 1.25, s * .84), "x", .15, .1, "metal", "c8c4b0", 14)
        extruir(p, [(1.55, .9), (2.95, .9), (2.8, 1.28), (2.5, 1.42), (1.9, 1.42), (1.6, 1.28)], s * 1.0 - .22, s * 1.0 + .22, "pintura", v, .02)
        caja(p, (1.5, 2.12, s * 1.06), (.72, .55, .02), "liso", "20262a", 0)
    with mover(2.24, 2.12, 0, rz=16):
        caja(p, (0, 0, 0), (.03, .62, 1.75), "liso", "20262a", 0)
    caja(p, (3.6, .82, 0), (.16, .26, 2.3), "metal", "55524c", .02)
    with mover(1.02, 0, 1.05, ry=-48):
        caja(p, (.5, 1.5, .02), (1.0, 1.15, .06), "pintura", v, .02)
    caja(p, (-1.45, 1.05, 0), (4.5, .12, 2.3), "madera", MADERA2, .01)
    for s in (-1, 1):
        for k in range(3):
            caja(p, (-1.45, 1.25 + k * .22, s * 1.13), (4.5, .18, .05), "tabla", varia(v, .12), .005)
    caja(p, (.77, 1.45, 0), (.05, .66, 2.3), "tabla", v, .01)
    for i in range(4):
        x = -3.5 + i * 1.38
        q = [(x, 1.6, -1.12)] + [(x, 2.05 + .75 * sin(a), -1.12 * cos(a)) for a in [pi * j / 8 for j in range(9)]] + [(x, 1.6, 1.12)]
        tubo(p, q, .03, "oxido", OXIDO, 5)
    for i in range(3):                                           # la lona solo queda sobre la mitad
        for j in range(8):
            if (i == 0 and j > 2) or (i == 1 and j in (5, 6)):
                continue
            a0, a1 = pi * j / 8, pi * (j + 1) / 8
            x0, x1 = -3.5 + i * 1.38, -3.5 + (i + 1) * 1.38
            y = lambda a: 2.07 + .77 * sin(a)
            z = lambda a: -1.15 * cos(a)
            for vuelta in (0, 1):
                q = [p.vert(w) for w in ((x0, y(a0), z(a0)), (x1, y(a0), z(a0)), (x1, y(a1), z(a1)), (x0, y(a1), z(a1)))]
                uv = [(0, 0), (.7, 0), (.7, .3), (0, .3)]
                p.cara(q[::-1] if vuelta else q, "liso", uv, varia("5c6048", .1))


def extruir_z(p, puntos, ancho, mat, color):
    extruir(p, puntos, -ancho / 2, ancho / 2, mat, color, .04)


def escombro():
    """Montón de hormigón roto con hierros y bloques de grafito que saltaron del reactor."""
    p = pieza("escombro")
    rng.seed(21)
    for i in range(26):
        a, r = rng.uniform(0, 6.28), 2.6 * rng.random() ** .7
        s = rng.uniform(.35, 1.1) * (1.2 - r / 4)
        with mover(r * cos(a), max(.08, (1.5 - r * .55) * rng.uniform(.3, .9)), r * sin(a), rx=rng.uniform(-40, 40), ry=rng.uniform(0, 360), rz=rng.uniform(-40, 40)):
            caja(p, (0, 0, 0), (s * rng.uniform(.8, 1.7), s * rng.uniform(.3, .6), s), "hormigon", varia("a39c8f", .14), .05)
            if i % 3 == 0:
                tubo(p, curva((0, 0, 0), (s, .1, 0), (s * 1.3, .4, .1), (s * 1.5, .3 + rng.uniform(0, .6), .3), 5), .025, "oxido", OXIDO, 4)
    for i in range(16):
        a, r = rng.uniform(0, 6.28), rng.uniform(.6, 3.6)
        with mover(r * cos(a), max(.1, .75 - r * .25), r * sin(a), rx=rng.uniform(-25, 25), ry=rng.uniform(0, 360), rz=rng.uniform(-25, 25)):
            bloque(p, rng.uniform(.4, .8))


def bloque(p, largo):
    """Bloque de grafito: prisma de 25 cm con el canal en el medio."""
    for s in (-1, 1):
        caja(p, (0, 0, s * .085), (largo, .25, .08), "liso", varia(GRAFITO, .2), .012)
        caja(p, (0, s * .085, 0), (largo, .08, .1), "liso", varia(GRAFITO, .2), .008)


def grafito():
    p = pieza("grafito")
    rng.seed(8)
    for x, z in ((-.5, .1), (.35, -.3), (.2, .5)):
        with mover(x, .125, z, ry=rng.uniform(0, 180), rz=rng.uniform(-6, 6)):
            bloque(p, rng.uniform(.45, .8))


def tanque():
    """Tanque de agua desmineralizada con escalera."""
    p = pieza("tanque")
    rev(p, (0, 0, 0), "y", [(3.4, 0), (3.4, .4), (3.1, .4), (3.1, 6.4), (2.95, 6.6), (0, 7.3)], "metal", "9aa39a", 28)
    for y in (2.2, 4.2, 6.2):
        rev(p, (0, 0, 0), "y", [(3.1, y - .07), (3.18, y - .05), (3.18, y + .05), (3.1, y + .07)], "oxido", OXIDO, 28)
    for s in (-.24, .24):
        tubo(p, [(s, 0, 3.3), (s, 7.2, 3.3)], .035, "oxido", OXIDO, 5)
    for i in range(20):
        tubo(p, [(-.24, .4 + i * .34, 3.3), (.24, .4 + i * .34, 3.3)], .02, "oxido", OXIDO, 4)
    texto(p, "ВОДА", (0, 5.2, 3.14), .8, .06, "pintura_roja", ROJO, 0)


def cartel_planta():
    """El cartel grande de la entrada, con las letras medio caídas."""
    p = pieza("cartel")
    for x in (-5.2, 0, 5.2):
        caja(p, (x, 2.6, -.2), (.35, 5.2, .35), "hormigon", HORMIGON, .03)
    caja(p, (0, 3.9, 0), (12.6, 2.6, .18), "pintura", CREMA, .03)
    for y in (2.66, 5.14):
        caja(p, (0, y, .08), (12.7, .12, .1), "pintura_roja", ROJO, .01)
    texto(p, "МИРНЫЙ АТОМ", (-.2, 4.45, .14), .95, .1, "pintura_roja", ROJO)
    texto(p, "THE PEACEFUL ATOM · DID NOT EXPLODE", (0, 3.2, .12), .42, .05, "pintura", "3a3835")
    for i in range(3):                                           # atomito
        with mover(5.35, 4.45, .16, rz=i * 60):
            tubo(p, [(.5 * cos(a), .2 * sin(a), 0) for a in [2 * pi * j / 20 for j in range(21)]], .025, "pintura", OCRE, 5)


# ------------------------------------------------------------------ objetos
def traje():
    """Traje de plomo doblado, con la capucha arriba y su visor."""
    p = pieza("traje")

    def f(q):
        with mover(0, .09, 0):
            caja(q, (0, 0, 0), (.52, .16, .36), "liso", None, .05)
            caja(q, (0, .12, .02), (.46, .1, .3), "liso", None, .04)
        bola(q, (0, .3, -.02), .15, "liso", None, 14, 9)
        tubo(q, [(-.2, .06, .2), (.2, .08, .2)], .05, "liso", None, 8)
    esculpir(p, f, "liso", "b9b39c", .018, 3, 1800, .012)
    caja(p, (0, .31, .115), (.19, .1, .04), "metal", "2a3a3c", .015)
    for x in (-.14, .14):
        caja(p, (x, .2, .175), (.05, .04, .02), "metal", ACERO, .004)
    disco(p, (0, .2, .18), "z", .035, .02, "metal", "a8261c", 12)


def mascara():
    p = pieza("mascara")

    def f(q):
        bola(q, (0, .15, 0), .125, "liso", None, 16, 10)
        bola(q, (0, .08, .06), .075, "liso", None, 12, 8)
    esculpir(p, f, "liso", "4c5242", .012, 3, 1600)
    for s in (-1, 1):
        with mover(s * .05, .175, .105, ry=s * 18):
            disco(p, (0, 0, 0), "z", .042, .03, "metal", ACERO, 16)
            disco(p, (0, 0, .012), "z", .033, .02, "liso", "20302e", 16)
    with mover(0, .075, .13, rx=25):
        disco(p, (0, 0, 0), "z", .036, .05, "metal", "2f322c", 14)
        disco(p, (0, 0, .05), "z", .055, .07, "metal", "6a7058", 18)
        for i in range(6):
            a = pi * i / 3
            disco(p, (.03 * cos(a), .03 * sin(a), .087), "z", .008, .004, "liso", NEGRO, 6)
    for y in (.12, .2):
        tubo(p, [(-.12, y, .02), (-.12, y, -.08), (0, y, -.13), (.12, y, -.08), (.12, y, .02)], .008, "liso", "8a7a58", 5)


def contador():
    """Contador Geiger de mano, con asa, aguja y sonda."""
    p = pieza("contador")
    caja(p, (0, .07, 0), (.2, .14, .12), "pintura", VERDE, .012)
    caja(p, (0, .146, 0), (.18, .015, .1), "pintura", "4a5a50", .004)
    caja(p, (-.03, .156, .005), (.1, .012, .065), "liso", "efe6c8", .003)
    with mover(-.03, .165, .025, ry=-28):
        caja(p, (0, 0, -.022), (.004, .003, .05), "liso", ROJO, 0)
    disco(p, (.06, .158, .02), "y", .018, .02, "liso", NEGRO, 12)
    tubo(p, curva((-.08, .15, -.03), (-.08, .24, -.03), (.08, .24, -.03), (.08, .15, -.03), 8), .009, "metal", ACERO, 7)
    tubo(p, curva((.1, .05, .0), (.18, .05, 0), (.2, .02, .12), (.12, .015, .14), 8), .007, "liso", NEGRO, 6)
    tubo(p, [(.12, .018, .14), (-.06, .018, .16)], .017, "metal", ACERO, 10)


def yodo():
    """Latita de pastillas de yodo."""
    p = pieza("yodo")
    rev(p, (0, 0, 0), "y", [(0, 0), (.048, 0), (.05, .004), (.05, .03), (.0525, .03), (.0525, .046), (.048, .05), (0, .05)], "pintura", "c98f2b", 24)
    disco(p, (0, .0505, 0), "y", .036, .002, "liso", CREMA, 20)
    with mover(0, .053, 0, rx=-90):
        texto(p, "ЙОД", (0, 0, 0), .022, .002, "liso", ROJO)
    for x, z in ((.075, .02), (.085, -.015), (.07, .05)):
        disco(p, (x, .005, z), "y", .009, .008, "liso", "d9c8a0", 10)


def llave():
    """La llave del director: grande, de bronce, con chapita."""
    p = pieza("llave")
    with mover(0, .012, 0):
        tubo(p, [(-.075 + .032 * cos(2 * pi * i / 16), 0, .032 * sin(2 * pi * i / 16)) for i in range(17)], .008, "metal", "d2a24c", 8)
        tubo(p, [(-.045, 0, 0), (.095, 0, 0)], .008, "metal", "d2a24c", 8)
        caja(p, (.082, 0, .02), (.012, .008, .035), "metal", "d2a24c", .002)
        caja(p, (.06, 0, .016), (.012, .008, .026), "metal", "d2a24c", .002)
        caja(p, (-.13, -.004, .045), (.075, .005, .05), "pintura_roja", ROJO, .004)
        tubo(p, [(-.1, 0, .012), (-.112, 0, .03)], .003, "metal", ACERO, 5)


def fusible():
    """Fusible industrial de cerámica con cuchillas de cobre."""
    p = pieza("fusible")
    with mover(0, .05, 0):
        rev(p, (0, 0, 0), "x", [(0, -.1), (.034, -.1), (.034, -.075), (.045, -.07), (.045, .07), (.034, .075), (.034, .1), (0, .1)], "liso", "e6dcc4", 16)
        for s in (-1, 1):
            caja(p, (s * .125, 0, 0), (.06, .05, .012), "metal", "c07a42", .003)
            rev(p, (s * .088, 0, 0), "x", [(.036, -.012), (.04, -.01), (.04, .01), (.036, .012)], "metal", "c07a42", 16)
        rev(p, (0, 0, 0), "x", [(.0455, -.03), (.046, -.03), (.046, .03), (.0455, .03)], "pintura_roja", ROJO, 16)


def suero():
    """Suero No. 5: jeringa grande de metal y vidrio con líquido verde, y su frasco al lado."""
    p = pieza("suero")
    with mover(0, .03, 0):
        rev(p, (0, 0, 0), "x", [(0, -.06), (.02, -.06), (.02, .07), (.012, .078), (0, .078)], "pintura", "5fae6e", 18)
        for x in (-.062, .066):
            rev(p, (x, 0, 0), "x", [(0, -.008), (.0245, -.008), (.0245, .008), (0, .008)], "metal", ACERO, 18)
        rev(p, (.1, 0, 0), "x", [(0, -.03), (.006, -.028), (.002, .0), (.0015, .06), (0, .062)], "metal", ACERO, 8)
        rev(p, (-.1, 0, 0), "x", [(0, -.03), (.005, -.03), (.005, .035), (0, .035)], "metal", ACERO, 8)
        rev(p, (-.133, 0, 0), "x", [(0, -.004), (.018, -.004), (.018, .004), (0, .004)], "metal", ACERO, 14)
    rev(p, (.0, 0, .075), "y", [(0, 0), (.026, 0), (.028, .004), (.028, .055), (.014, .068), (.014, .076), (0, .076)], "pintura", "3f7f50", 18)
    rev(p, (.0, .076, .075), "y", [(0, 0), (.017, 0), (.017, .016), (0, .016)], "pintura_roja", ROJO, 16)
    rev(p, (.0, .018, .075), "y", [(.0285, 0), (.0285, .026)], "liso", CREMA, 18)


TODAS = {"suero": (suero, .03), "chimenea": (chimenea, 3), "torre": (torre, 5), "pozo": (pozo, 1.4), "tapa": (tapa, .8), "grua": (grua, 1.2), "cadenas": (cadenas, .3),
         "malacate": (malacate, .5), "turbina": (turbina, 1.2), "generador": (generador, .6), "cuadro": (cuadro, .4), "pupitre": (pupitre, .4),
         "tablero": (tablero, .3), "garita": (garita, .8), "barrera": (barrera, .5), "camion": (camion, .8), "escombro": (escombro, .8),
         "grafito": (grafito, .4), "tanque": (tanque, 1.2), "cartel_planta": (cartel_planta, .8), "traje": (traje, .1), "mascara": (mascara, .05),
         "contador": (contador, .05), "yodo": (yodo, .03), "llave": (llave, .02), "fusible": (fusible, .03)}
if __name__ == "__main__":
    pide = [a[5:].split(",") for a in sys.argv if a.startswith("solo=")]
    for clave, (f, alcance) in TODAS.items():
        if pide and clave not in pide[0]:
            continue
        reiniciar(11)
        f()
        chico = alcance <= .1
        armar(clave, alcance=alcance, mugre=.0 if chico else .3, fuerza=.5 if chico else .65, rayos=10, suelo=not chico)
