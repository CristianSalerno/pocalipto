# PARTES DE GASOLINERA (22/12/2026): muros con huecos, vidrieras, góndolas, mostradores, heladeras, luces, islas...
# Todo en coordenadas de Godot. En los muros, +Z local es la cara de AFUERA.
import math

import objetos as O
import taller_energia as T
from taller_energia import (bola, caja, cartel, choque, codo, curva, disco, extruir, lin, marca, mata, mover, redondeo, rev, rng, tubo)

U = rng.uniform
PRODUCTOS = ["prod_%d" % i for i in range(1, 9)]
CARTONES = ["c06a2a", "3a62a0", "3f8a3c", "2a4a9a", "c8c4b8", "b89a20", "a8242a", "6a4a30"]


def marcador(prefijo, p, ry=0):
    n = 1 + sum(1 for m in T.MARCAS if m[0].startswith(prefijo + "_"))
    T.marca("%s_%d" % (prefijo, n), p, ry)


def quad(pz, ps, mat, uvs, tinte=None, doble=False):
    v = [pz.vert(p) for p in ps]
    t = lin(tinte) if isinstance(tinte, str) else tinte
    pz.cara(v, mat, uvs, t)
    if doble:
        v = [pz.vert(p) for p in ps]
        pz.cara(v[::-1], mat, uvs[::-1], t)


# ------------------------------------------------------------------ suelo
def losa(pz, x0, x1, z0, z1, paso=3.2, y=0.03, tinte=(1, 1, 1), hundidas=0.12):
    """Playa de hormigón: paños separados por juntas oscuras, cada uno con su tono; algunos hundidos."""
    nx, nz = max(1, round((x1 - x0) / paso)), max(1, round((z1 - z0) / paso))
    dx, dz = (x1 - x0) / nx, (z1 - z0) / nz
    caja(pz, ((x0 + x1) / 2, (y - 0.26) / 2 - 0.006, (z0 + z1) / 2), (x1 - x0, y + 0.248, z1 - z0), "hormigon", "6a6258", 0.01, 4)
    for i in range(nx):
        for j in range(nz):
            a, b = x0 + i * dx + 0.018, x0 + (i + 1) * dx - 0.018
            c, d = z0 + j * dz + 0.018, z0 + (j + 1) * dz - 0.018
            k = U(0.80, 1.08)
            t = tuple(q * k * U(0.98, 1.02) for q in tinte)
            h = [y + (U(-0.006, 0.0) if rng.random() < hundidas else 0) for _ in range(4)]
            m = [(a, h[0], c), (b, h[1], c), (b, h[2], d), (a, h[3], d)]
            n = 2
            g = []
            for v in range(n + 1):
                for u in range(n + 1):
                    p, q = u / n, v / n
                    al = (m[0][1] * (1 - p) + m[1][1] * p) * (1 - q) + (m[3][1] * (1 - p) + m[2][1] * p) * q
                    g.append(pz.vert((a + (b - a) * p, al, c + (d - c) * q)))
            uv = lambda u, v: ((a + (b - a) * u / n) / 4.0, (c + (d - c) * v / n) / 4.0)
            for v in range(n):
                for u in range(n):
                    f = [(u, v), (u, v + 1), (u + 1, v + 1), (u + 1, v)]
                    pz.cara([g[q * (n + 1) + p] for p, q in f], "hormigon", [uv(p, q) for p, q in f], t)


def mancha(pz, x, z, r, y=0.032, mat="hormigon", oscuro=0.42):
    """Mancha de aceite: dos anillos irregulares, más oscura al centro."""
    n = 14
    f = [U(0.75, 1.25) for _ in range(n)]
    ant = [pz.vert((x, y + 0.002, z))] * n
    for (k, tono, dy) in ((0.62, oscuro, 0.002), (1.0, oscuro * 1.45, 0.0)):
        act = [pz.vert((x + r * k * f[i] * math.cos(2 * math.pi * i / n), y + dy, z + r * k * f[i] * 0.8 * math.sin(2 * math.pi * i / n))) for i in range(n)]
        for i in range(n):
            j = (i + 1) % n
            ids = [ant[i], ant[j], act[j], act[i]] if ant[i] != ant[j] else [ant[i], act[j], act[i]]
            uv = [((T.PILA[-1].inverted() @ pz.v[q]).x / 4, (T.PILA[-1].inverted() @ pz.v[q]).z / 4) for q in ids]
            pz.cara(ids, mat, uv, (tono, tono * 0.95, tono * 0.9))
        ant = act


def raya(pz, x0, z0, x1, z1, ancho=0.1, mat="pintura_amarilla", y=0.0345):
    """Raya pintada en el suelo, gastada (a trozos)."""
    L = math.hypot(x1 - x0, z1 - z0)
    n = max(1, int(L / 0.7))
    dx, dz = (x1 - x0) / L, (z1 - z0) / L
    for k in range(n):
        if rng.random() < 0.13:
            continue
        a, b = L * k / n, L * (k + U(0.85, 1.0)) / n
        px, pz_ = -dz * ancho / 2 * U(0.8, 1), dx * ancho / 2 * U(0.8, 1)
        ps = [(x0 + dx * q + s * px, y, z0 + dz * q + s * pz_) for (q, s) in ((a, 1), (b, 1), (b, -1), (a, -1))]
        o = U(0, 1)
        t = U(0.6, 0.95)
        uv = [(o + a, o), (o + b, o), (o + b, o + ancho), (o + a, o + ancho)]
        n_ = (ps[1][0] - ps[0][0]) * (ps[2][2] - ps[0][2]) - (ps[1][2] - ps[0][2]) * (ps[2][0] - ps[0][0])
        if n_ > 0:
            ps.reverse()
            uv.reverse()
        quad(pz, ps, mat, uv, (t, t, t))


def yuyos(pz, puntos, alto=0.32, y=0.02):
    for (x, z) in puntos:
        mata(pz, (x, y, z), alto * U(0.6, 1.3), rng.randrange(5, 9), 0.14)


# ------------------------------------------------------------------ muros y aberturas
def muro(pz, x0, x1, alto, huecos=(), afuera=("pared", None), adentro=("pared", None), g=0.2, y0=0.0, nombre=None, sub=1.0, zocalo=None, z=0.0):
    """Muro sobre el eje X local, cara de afuera en z=+g/2. huecos: (x0, x1, y0, y1)."""
    huecos = sorted(huecos)
    tramos, x = [], x0
    for (a, b, c, d) in huecos:
        if a > x:
            tramos.append((x, a, y0, alto))
        if c > y0:
            tramos.append((a, b, y0, c))
        if d < alto:
            tramos.append((a, b, d, alto))
        x = b
    if x < x1:
        tramos.append((x, x1, y0, alto))
    ge = g * 0.55
    for (a, b, c, d) in tramos:
        caja(pz, ((a + b) / 2, (c + d) / 2, z + g / 2 - ge / 2), (b - a, d - c, ge), afuera[0], afuera[1], 0, sub, uv0=None)
        caja(pz, ((a + b) / 2, (c + d) / 2, z - g / 2 + (g - ge) / 2), (b - a, d - c, g - ge), adentro[0], adentro[1], 0, sub)
        if zocalo and c == y0:
            h = min(zocalo[1], d - c)
            caja(pz, ((a + b) / 2, y0 + h / 2, z + g / 2 + 0.006), (b - a, h, 0.014), zocalo[0], None, 0.003, sub)
        if nombre and c < 1.9:
            choque("%s_%d" % (nombre, len(T.CHOQUES)), ((a + b) / 2, (c + d) / 2, z), (b - a, d - c, g))


def panel_vidrio(vd, x0, x1, y0, y1, z=0.0, rota=False):
    """Paño de vidrio; rota: quedan astillas en los bordes."""
    uv = lambda p: (p[0] / 2.2 + 0.13, p[1] / 2.2)
    if not rota:
        ps = [(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)]
        quad(vd, ps, "vidrio", [uv(p) for p in ps], None, True)
        return
    cx, cy = x0 + (x1 - x0) * U(0.35, 0.65), y0 + (y1 - y0) * U(0.45, 0.7)
    borde, n = [], 5
    for (a, b) in (((x0, y0), (x1, y0)), ((x1, y0), (x1, y1)), ((x1, y1), (x0, y1)), ((x0, y1), (x0, y0))):
        for k in range(n):
            borde.append((a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n))
    for i in range(len(borde)):
        a, b = borde[i], borde[(i + 1) % len(borde)]
        k = U(0.08, 0.75) if rng.random() > 0.15 else 0.03
        m = ((a[0] + b[0]) / 2 * (1 - k) + cx * k, (a[1] + b[1]) / 2 * (1 - k) + cy * k)
        ps = [(a[0], a[1], z), (b[0], b[1], z), (m[0], m[1], z)]
        quad(vd, ps, "vidrio", [uv(p) for p in ps], None, True)


def tabla(pz, x0, y0, x1, y1, z, ancho=0.16, g=0.025, tinte=None):
    L = math.hypot(x1 - x0, y1 - y0)
    with mover((x0 + x1) / 2, (y0 + y1) / 2, z, rz=math.degrees(math.atan2(y1 - y0, x1 - x0))):
        caja(pz, (0, 0, 0), (L, ancho, g), "madera", tinte or (U(0.6, 1), U(0.6, 0.95), U(0.6, 0.9)), 0.004, 1.2)


def vidriera(pz, vd, x0, x1, y0, y1, estados, z=0.0, marco="metal", tinte="b9b5ab", travesano=None):
    """Ventanal con parantes. estados: una letra por paño: s sano, r roto, t tapiado con tablas, n vacío."""
    n = len(estados)
    a = 0.06
    for y in (y0 + a / 2, y1 - a / 2):
        caja(pz, ((x0 + x1) / 2, y, z), (x1 - x0, a, 0.10), marco, tinte, 0.006, 2)
    caja(pz, ((x0 + x1) / 2, y0 - 0.015, z + 0.05), (x1 - x0 + 0.08, 0.03, 0.18), marco, "8f8b82", 0.006, 2)
    for k in range(n + 1):
        x = x0 + a / 2 + (x1 - x0 - a) * k / n
        caja(pz, (x, (y0 + y1) / 2, z), (a, y1 - y0 - 2 * a, 0.09), marco, tinte, 0.006, 3)
    if travesano:
        caja(pz, ((x0 + x1) / 2, travesano, z), (x1 - x0, 0.045, 0.08), marco, tinte, 0.005, 3)
    for k, e in enumerate(estados):
        p, q = x0 + a + (x1 - x0 - a) * k / n, x0 + (x1 - x0 - a) * (k + 1) / n
        if e == "s":
            panel_vidrio(vd, p, q, y0 + a, y1 - a, z)
        elif e in "rt":
            panel_vidrio(vd, p, q, y0 + a, y1 - a, z, True)
        if e == "t":
            m = 4
            for i in range(m):
                y = y0 + (y1 - y0) * (i + 0.5) / m
                tabla(pz, p - 0.12, y + U(-0.09, 0.09), q + 0.12, y + U(-0.09, 0.09), z + 0.075 + 0.012 * (i % 2), 0.2)


def hoja_vidrio(pz, vd, w, h, estado="s", tinte="b9b5ab"):
    """Hoja de puerta vidriada, bisagra en x=0, crece hacia +X."""
    a = 0.07
    for x in (a / 2, w - a / 2):
        caja(pz, (x, h / 2, 0), (a, h, 0.045), "metal", tinte, 0.005, 3)
    for (y, k) in ((0.11, 0.22), (h - a / 2, a), (1.02, 0.06)):
        caja(pz, (w / 2, y, 0), (w - 2 * a, k, 0.04), "metal", tinte, 0.005, 3)
    tubo(pz, codo([(w - 0.11, 0.85, 0.02), (w - 0.11, 0.85, 0.07), (w - 0.11, 1.25, 0.07), (w - 0.11, 1.25, 0.02)], 0.02, 2), 0.011, "metal", None, 6)
    panel_vidrio(vd, a, w - a, 0.22, 0.99, 0, estado != "s")
    panel_vidrio(vd, a, w - a, 1.05, h - a, 0, estado == "r")


def puerta_chapa(pz, w, h, mat="pintura_crema", tinte=None):
    """Puerta ciega con dos tableros, manija y chapa de golpe; bisagra en x=0."""
    caja(pz, (w / 2, h / 2, 0), (w, h, 0.045), mat, tinte, 0.006, 0.8)
    for s in (-1, 1):
        for (c, k) in ((0.62, 0.70), (1.52, 0.72)):
            caja(pz, (w / 2, c, s * 0.024), (w - 0.26, k, 0.010), mat, "d8d8d8", 0.005, 2)
        caja(pz, (w / 2, 0.13, s * 0.026), (w - 0.06, 0.2, 0.006), "metal", "9a968e", 0.002, 2)
        rev(pz, (w - 0.08, 1.05, s * 0.024), "z", [(0.026, 0), (0.026, s * 0.012), (0.012, s * 0.02), (0.012, s * 0.045), (0.026, s * 0.055), (0, s * 0.07)], "metal", None, 8)


# ------------------------------------------------------------------ interior
def producto(pz, x, y, z, w, h, d, i, ry=0.0, caido=False):
    with mover(x, y, z, ry=ry):
        with mover(0, d / 2 if caido else h / 2, 0, rx=-90 if caido else 0):
            caja(pz, (0, 0, 0), (w, h, d), "plastico", CARTONES[i], 0, 5)
            cartel(pz, (0, 0, d / 2 + 0.0015), w, h, PRODUCTOS[i], None, 5)


def lata(pz, x, y, z, i, caida=False, r=0.034, h=0.11):
    with mover(x, y + (r if caida else 0), z, ry=U(0, 360), rx=90 if caida else 0):
        rev(pz, (0, 0, 0), "y", [(r, 0), (r, h), (0, h + 0.004)], "metal", CARTONES[i], 7)


def fila(pz, x0, x1, y, z, fondo, lleno=0.5, tope=0.26):
    """Productos sobre un estante, en grupos y con huecos; alguno caído."""
    x = x0
    while x < x1 - 0.1:
        if rng.random() > lleno:
            x += U(0.12, 0.45)
            continue
        i = rng.randrange(8)
        h = min(tope, U(0.15, 0.27))
        w = h * U(0.72, 0.9)
        for _ in range(rng.randrange(1, 4)):
            if x + w > x1:
                break
            if rng.random() < 0.16:
                producto(pz, x + w / 2, y, z + U(-0.02, 0.02), w, h, 0.07, i, U(-25, 25), True)
            elif rng.random() < 0.22:
                for q in range(2):
                    lata(pz, x + w * (0.3 + 0.4 * q), y, z + U(-0.03, 0.05), i, rng.random() < 0.2)
            else:
                producto(pz, x + w / 2, y, z + fondo * 0.12 + U(-0.03, 0.02), w, h, min(0.12, fondo * 0.5), i, U(-9, 9))
            x += w + 0.012


def gondola(pz, largo=3.0, alto=1.5, doble=True, lleno=0.5, niveles=4, choca=True, tinte="c9c4b4"):
    """Góndola a lo largo de X; mira a +Z (y a -Z si es doble)."""
    lados = (0, 180) if doble else (0,)
    f = 0.38
    caja(pz, (0, alto / 2, 0 if doble else -0.02), (largo, alto, 0.03), "pintura_crema", tinte, 0.004, 1)
    n = max(1, round(largo / 1.1))
    for k in range(n + 1):
        x = -largo / 2 + largo * k / n
        caja(pz, (x, alto / 2 + 0.02, 0), (0.05, alto + 0.04, 0.06), "metal", "77736b", 0.005, 2)
    for a in lados:
        with mover(ry=a):
            caja(pz, (0, 0.075, f / 2 + 0.03), (largo, 0.15, f + 0.02), "metal", "55524d", 0.005, 1.2)
            for k in range(niveles):
                y = 0.165 + (alto - 0.22) * k / niveles
                p = f if k == 0 else f - 0.05
                torcido = rng.random() < 0.13 and k > 0
                with mover(0, y, 0.02, rx=9 if torcido else 0, rz=U(-0.4, 0.4)):
                    caja(pz, (0, 0, p / 2), (largo - 0.04, 0.02, p), "pintura_crema", tinte, 0.004, 1.2)
                    caja(pz, (0, 0.0, p + 0.006), (largo - 0.04, 0.045, 0.012), "pintura_roja" if T.MARCA == "lg" else "pintura_turquesa", None, 0.003, 3)
                    fila(pz, -largo / 2 + 0.06, largo / 2 - 0.06, 0.01, p * 0.5, p, lleno, (alto - 0.22) / niveles - 0.05)
    if choca:
        choque("gondola_%d" % len(T.CHOQUES), (0, alto / 2, 0 if doble else f / 2), (largo, alto, 0.8 if doble else 0.42))


def heladera(pz, vd, puertas=3, lleno=0.4, abierta=None):
    """Heladera de bebidas contra la pared (fondo en z=0), puertas de vidrio hacia +Z."""
    w, h, f = 0.78 * puertas + 0.08, 2.1, 0.72
    caja(pz, (0, 0.09, f / 2), (w, 0.18, f - 0.06), "metal", "44423e", 0.005, 2)
    caja(pz, (0, h - 0.14, f / 2), (w, 0.28, f), "pintura_blanca", "cfccc2", 0.01, 2)
    caja(pz, (0, h / 2, 0.03), (w, h - 0.2, 0.05), "pintura_blanca", "a9a79f", 0, 2)
    for x in (-w / 2 + 0.02, w / 2 - 0.02):
        caja(pz, (x, h / 2, f / 2), (0.04, h - 0.02, f), "pintura_blanca", "cfccc2", 0.006, 2)
    for k in range(puertas):
        cartel(pz, (-w / 2 + 0.04 + 0.78 * (k + 0.5), h - 0.14, f + 0.003), 0.62, 0.2, "hielo" if k % 2 else "prod_7") if k % 2 else None
        x0 = -w / 2 + 0.04 + 0.78 * k
        for i in range(4):
            y = 0.24 + i * 0.41
            caja(pz, (x0 + 0.39, y, f / 2), (0.76, 0.012, f - 0.16), "metal", "8a867e", 0, 3)
            for j in range(7):
                if rng.random() < lleno:
                    bx, bz, c = x0 + 0.09 + j * 0.1, f - 0.2 - U(0, 0.12), rng.randrange(8)
                    rev(pz, (bx, y + 0.006, bz), "y", [(0.034, 0), (0.034, 0.17), (0.013, 0.225), (0.013, 0.26)], "plastico", CARTONES[c], 5)
        with mover(x0 + 0.01, 0.19, f + 0.005, ry=-70 if abierta == k else 0):
            for x in (0.03, 0.73):
                caja(pz, (x, 0.81, 0.0), (0.06, 1.62, 0.04), "metal", "5b5954", 0.005, 3)
            for y in (0.03, 1.59):
                caja(pz, (0.38, y, 0.0), (0.64, 0.06, 0.04), "metal", "5b5954", 0.005, 3)
            caja(pz, (0.70, 0.85, 0.035), (0.022, 0.4, 0.03), "metal", None, 0.004, 3)
            panel_vidrio(vd, 0.06, 0.70, 0.06, 1.56, 0, abierta == k)
    choque("heladera_%d" % len(T.CHOQUES), (0, h / 2, f / 2), (w, h, f))


def caja_registradora(pz):
    """Caja registradora con el cajón abierto (vacío)."""
    caja(pz, (0, 0.05, 0), (0.40, 0.10, 0.40), "plastico", "4b4946", 0.008)
    caja(pz, (0, 0.045, 0.24), (0.36, 0.07, 0.12), "metal", "77736b", 0.004)
    for k in range(4):
        caja(pz, (-0.12 + 0.08 * k, 0.083, 0.245), (0.066, 0.004, 0.09), "goma", None, 0)
    with mover(0, 0.10, 0.03, rx=-62):
        caja(pz, (0, 0.10, 0.02), (0.38, 0.24, 0.05), "plastico", "b9b3a2", 0.01)
        cartel(pz, (0, 0.10, 0.0465), 0.32, 0.19, "teclas")
    with mover(0.06, 0.27, -0.11, rx=-8):
        caja(pz, (0, 0.06, 0), (0.26, 0.15, 0.05), "plastico", "b9b3a2", 0.01)
        cartel(pz, (0, 0.06, 0.0265), 0.21, 0.10, "surt_%s_pantalla" % T.MARCA)
        caja(pz, (0, -0.07, -0.01), (0.05, 0.14, 0.04), "plastico", "4b4946", 0.004)


def mostrador(pz, largo=3.0, f=0.7, h=1.02, frente="pintura_roja"):
    """Mostrador a lo largo de X; el cliente está en +Z."""
    caja(pz, (0, h / 2 - 0.03, 0), (largo, h - 0.1, f - 0.08), frente, None, 0.008, 0.8)
    caja(pz, (0, 0.05, 0), (largo - 0.04, 0.10, f - 0.12), "goma", None, 0, 3)
    for k in range(int(largo / 0.6) + 1):
        caja(pz, (-largo / 2 + 0.02 + (largo - 0.04) * k / int(largo / 0.6), h / 2, f / 2 - 0.035), (0.035, h - 0.12, 0.02), "metal", None, 0.004, 3)
    extruir_tapa(pz, largo + 0.08, f + 0.06, h - 0.045, h, "madera", "b59a78")
    caja(pz, (0, h - 0.022, f / 2 + 0.033), (largo + 0.05, 0.03, 0.008), "metal", None, 0.002, 3)
    choque("mostrador_%d" % len(T.CHOQUES), (0, h / 2, 0), (largo, h, f))


def extruir_tapa(pz, w, d, y0, y1, mat, tinte=None, r=0.06, b=0.008):
    with mover(0, 0, 0, rx=-90):
        extruir(pz, redondeo(w, d, r, 3), y0, y1, mat, tinte, b)


def fluorescente(pz, x, y, z, largo=1.3, ry=0, colgado=0, marcar=True):
    """Artefacto con dos tubos pegado al techo. colgado: grados que cuelga de un extremo."""
    with mover(x, y, z, ry=ry):
        with mover(-largo / 2, 0, 0, rz=-colgado):
            caja(pz, (largo / 2, -0.035, 0), (largo, 0.07, 0.22), "pintura_blanca", "d8d6cc", 0.008, 2)
            for s in (-0.055, 0.055):
                tubo(pz, [(0.05, -0.085, s), (largo - 0.05, -0.085, s)], 0.016, "lampara", None, 6)
            for q in (0.03, largo - 0.03):
                caja(pz, (q, -0.085, 0), (0.03, 0.05, 0.2), "plastico", "b9b3a2", 0.003)
    if marcar:
        marcador("luz", (x, y - 0.12, z))


def papeles(pz, puntos, y):
    for (x, z) in puntos:
        with mover(x, y + U(0.002, 0.006), z, ry=U(0, 360), rx=-90):
            c, w, h = rng.choice([("diario", 0.40, 0.33), ("cartel_oferta", 0.2, 0.25), ("cartel_perdido", 0.2, 0.25), ("diario", 0.40, 0.33)])
            cartel(pz, (0, 0, 0), w, h, c, "c8c0b0", 1.0, U(0.005, 0.03))


def caja_carton(pz, x, y, z, w=0.42, h=0.32, d=0.36, ry=0, abierta=False):
    with mover(x, y, z, ry=ry):
        caja(pz, (0, h / 2, 0), (w, h, d), "plastico", "a07a4c", 0.004, 1)
        for a in (0, 90, 180, 270):
            with mover(ry=a):
                cartel(pz, (0, h / 2, (d if a % 180 == 0 else w) / 2 + 0.002), (w if a % 180 == 0 else d) - 0.01, h - 0.01, "carton")
        if abierta:
            caja(pz, (0, h + 0.001, 0), (w - 0.03, 0.002, d - 0.03), "goma", None, 0)
            for a in (0, 90, 180, 270):
                with mover(ry=a):
                    with mover(0, h, (d if a % 180 == 0 else w) / 2, rx=U(15, 60)):
                        caja(pz, (0, 0.002, 0.08), ((w if a % 180 == 0 else d) - 0.02, 0.005, 0.16), "plastico", "a07a4c", 0)


def vidrios_rotos(vd, x, z, r=0.5, n=9, y=0.036):
    for _ in range(n):
        a, d = U(0, 6.28), r * math.sqrt(rng.random())
        cx, cz, t = x + d * math.cos(a), z + d * math.sin(a) * 0.6, U(0.03, 0.10)
        ps = [(cx + t * math.cos(q) * U(0.5, 1), y, cz - t * math.sin(q) * U(0.5, 1)) for q in (0.3, 2.3, 4.4)]
        quad(vd, ps, "vidrio", [(p[0], p[2]) for p in ps])


# ------------------------------------------------------------------ exterior
def isla(pz, largo=5.4, ancho=1.2, h=0.17):
    """Isla de surtidores: cordón redondeado con canto amarillo y protecciones en las puntas."""
    with mover(rx=-90):
        extruir(pz, redondeo(largo, ancho, 0.5, 6), 0.0, h, "hormigon", "c4beb2", 0.025)
        extruir(pz, redondeo(largo + 0.03, ancho + 0.03, 0.51, 6), 0.02, h - 0.05, "pintura_amarilla", "c8c0b0", 0.004)
    choque("isla_%d" % len(T.CHOQUES), (0, h / 2, 0), (largo, h, ancho))


def arco(pz, x, y, ancho=0.85, alto=0.75, doblado=0):
    """Caño protector amarillo en U invertida, cruzado (plano YZ)."""
    with mover(x, y, 0, rz=doblado):
        tubo(pz, codo([(0, 0, -ancho / 2), (0, alto, -ancho / 2), (0, alto, ancho / 2), (0, 0, ancho / 2)], 0.16, 3), 0.045, "pintura_amarilla", None, 8)
        for s in (-1, 1):
            rev(pz, (0, 0, s * ancho / 2), "y", [(0.09, 0), (0.09, 0.012), (0.05, 0.02)], "oxido", None, 8)


def bolardo(pz, x, z, alto=0.95, y=0.03, doblado=0, ry=0):
    with mover(x, y, z, ry=ry, rz=doblado):
        rev(pz, (0, 0, 0), "y", [(0.085, -0.02), (0.085, alto - 0.05), (0.06, alto - 0.012), (0, alto)], "pintura_amarilla", None, 12)
        for h in (0.45, 0.72):
            rev(pz, (0, h, 0), "y", [(0.0868, 0), (0.0868, 0.1)], "goma", None, 12)
        rev(pz, (0, 0, 0), "y", [(0.15, -0.02), (0.14, 0.012), (0.086, 0.02)], "hormigon", None, 10)
    choque("bolardo_%d" % len(T.CHOQUES), (x, alto / 2, z), (0.18, alto, 0.18))


def surtidor(pz, m="lg", caido=False, sin_pico=False):
    """Surtidor liviano para las estaciones (mismo aspecto que surtidor_moderno, un tercio de los triángulos)."""
    pint = "pintura_roja" if m == "lg" else "pintura_turquesa"
    caja(pz, (0, 0.045, 0), (0.98, 0.09, 0.60), "metal", "55524d", 0.01)
    caja(pz, (0, 0.55, 0), (0.80, 0.94, 0.47), pint, None, 0.01, 0.5)
    for s in (-1, 1):
        caja(pz, (s * 0.43, 1.02, 0), (0.10, 1.86, 0.52), "pintura_crema", None, 0.016, 0.7)
    caja(pz, (0, 1.49, 0), (0.78, 0.94, 0.40), "plastico", "3b3a38", 0)
    for s in (0, 180):
        with mover(ry=s):
            caja(pz, (0, 0.56, 0.244), (0.70, 0.80, 0.022), pint, "f0f0f0", 0.008, 0.5)
            for k in range(4):
                caja(pz, (0, 0.27 + k * 0.045, 0.256), (0.44, 0.014, 0.012), "metal", "55524d", 0)
            cartel(pz, (-0.15, 0.80, 0.2565), 0.15, 0.15, "inflamable")
            cartel(pz, (0.14, 0.80, 0.2565), 0.20, 0.10, "no_fumar")
            with mover(0, 1.50, 0.205, rx=-6):
                caja(pz, (0, 0, 0.012), (0.70, 0.47, 0.03), "metal", "77736b", 0.008)
                cartel(pz, (0, 0.0, 0.0285), 0.64, 0.40, "surt_%s_pantalla" % m)
                caja(pz, (0, 0.247, 0.055), (0.72, 0.016, 0.09), "plastico", "2b2a29", 0)
            caja(pz, (0, 1.14, 0.212), (0.70, 0.22, 0.03), "metal", "b0aca2", 0.005)
            cartel(pz, (0, 1.14, 0.2285), 0.60, 0.205, "surt_%s_grados" % m)
    with mover(0, 2.10, 0):
        extruir(pz, redondeo(1.02, 0.36, 0.09, 2), -0.27, 0.27, pint, None, 0.025)
        for s in (0, 180):
            with mover(ry=s):
                cartel(pz, (0, 0, 0.272), 0.84, 0.225, "lg_techo" if m == "lg" else "dj_lema")
    for s in (0, 180):
        with mover(ry=s):
            suelto = caido and s == 0
            caja(pz, (0.515, 1.05, 0), (0.05, 0.36, 0.17), "plastico", "2b2a29", 0.008)
            caja(pz, (0.56, 0.90, 0), (0.07, 0.03, 0.13), "metal", "8a867e", 0)
            tubo(pz, [(0.40, 2.26, 0), (0.42, 2.36, 0), (0.58, 2.36, 0), (0.62, 2.27, 0)], 0.018, "metal", None, 6)
            if sin_pico and s:
                tubo(pz, curva((0.62, 2.28, 0), (0.70, 1.9, 0), (0.66, 1.6, 0.05), (0.60, 1.45, 0.08), 6), 0.0125, "goma", None, 5)
                continue
            if suelto:
                tubo(pz, curva((0.62, 2.28, 0), (0.70, 0.9, 0.0), (0.52, -0.6, 0.35), (0.80, -0.11, 0.72), 12), 0.0125, "goma", None, 5)
                m4 = mover(0.835, -0.10, 0.83, ry=22, rz=88)
            else:
                tubo(pz, curva((0.62, 2.28, 0), (0.72, 0.4, 0.10), (0.68, -0.15, 0.12), (0.645, 0.945, 0.028), 11), 0.0125, "goma", None, 5)
                m4 = mover(0.62, 1.075, 0.0, ry=-90, rx=-58)
            with m4:
                pico(pz)
    choque("surtidor_%d" % len(T.CHOQUES), (0, 1.1, 0), (1.0, 2.2, 0.55))


def pico(pz):
    """Pico simplificado, con el mismo origen y orientación que objetos.pico."""
    tubo(pz, [(0, -0.055, -0.13), (0, 0.0, -0.03), (0, 0.008, 0.045), (0, 0.004, 0.09)], [0.017, 0.021, 0.030, 0.022], "goma", None, 7)
    tubo(pz, [(0, 0.004, 0.08), (0, -0.01, 0.16), (0, -0.09, 0.225)], 0.0135, "metal", None, 6)
    tubo(pz, [(0, -0.035, -0.10), (0, -0.095, -0.07), (0, -0.09, 0.03), (0, -0.01, 0.055)], 0.0055, "goma", None, 4)


def aire(pz, x, y, z, ry=0):
    """Equipo de aire acondicionado de techo."""
    with mover(x, y, z, ry=ry):
        for s in (-1, 1):
            caja(pz, (0, 0.05, s * 0.4), (1.2, 0.10, 0.10), "madera", "8a7a66", 0)
        caja(pz, (0, 0.50, 0), (1.25, 0.80, 0.95), "galvanizado", None, 0.015, 0.7)
        rev(pz, (0, 0.90, 0), "y", [(0.40, 0), (0.40, 0.06), (0.36, 0.06), (0.34, 0.0), (0, 0.0)], "galvanizado", "8a8a86", 18)
        disco(pz, (0, 0.905, 0), "y", 0.34, 0.006, "goma", None, 18)
        for k in range(4):
            with mover(0, 0.93, 0, ry=k * 90 + 20):
                caja(pz, (0.18, 0, 0), (0.30, 0.008, 0.10), "oxido", None, 0)
        for k in range(3):
            tubo(pz, [(0.37 * math.cos(k * 1.047), 0.965, 0.37 * math.sin(k * 1.047)), (-0.37 * math.cos(k * 1.047), 0.965, -0.37 * math.sin(k * 1.047))], 0.006, "metal", None, 4)
        for k in range(9):
            caja(pz, (0, 0.2 + k * 0.07, 0.478), (1.05, 0.03, 0.012), "metal", "6a665e", 0, 3)


def canaleta(pz, x, y0, y1, z, r=0.045):
    tubo(pz, codo([(x, y1, z - 0.12), (x, y1 - 0.12, z), (x, y0 + 0.15, z), (x, y0 + 0.05, z + 0.16)], 0.06, 2), r, "oxido", None, 8)
    for y in (y0 + 0.6, (y0 + y1) / 2, y1 - 0.5):
        rev(pz, (x, y, z), "y", [(r + 0.008, 0), (r + 0.008, 0.04)], "metal", None, 8)


def basurero(pz, x, z, y=0.03, ry=0, tumbado=False):
    with mover(x, y + (0.27 if tumbado else 0), z, ry=ry, rx=88 if tumbado else 0):
        rev(pz, (0, 0, 0), "y", [(0, 0.02), (0.24, 0.02), (0.25, 0), (0.27, 0.80), (0.285, 0.81), (0.285, 0.84), (0.25, 0.84), (0.23, 0.12), (0, 0.12)], "galvanizado", "9aa08e", 18)
        for h in (0.2, 0.4, 0.6):
            rev(pz, (0, h, 0), "y", [(0.262, 0), (0.274, 0.015), (0.268, 0.03)], "galvanizado", "7a7a70", 18)
        if not tumbado:
            for _ in range(5):
                bola(pz, (U(-0.12, 0.12), 0.78 + U(0, 0.08), U(-0.12, 0.12)), U(0.07, 0.12), "plastico", rng.choice(["2b2a29", "8a867e", "c8c4b8", "a07a4c"]), 7, 4)


def neumatico(pz, x, y, z, r=0.33, ry=0, rx=0, rz=0):
    """Cubierta gastada acostada (eje Y)."""
    w = r * 0.30
    p = [(r * 0.60, -w * 0.7), (r * 0.72, -w), (r * 0.93, -w * 0.9), (r, -w * 0.6), (r, w * 0.6), (r * 0.93, w * 0.9), (r * 0.72, w), (r * 0.60, w * 0.7), (r * 0.66, 0), (r * 0.60, -w * 0.7)]
    with mover(x, y + w, z, ry=ry, rx=rx, rz=rz):
        rev(pz, (0, 0, 0), "y", p, "plastico", "262423", 16)


def hielera(pz):
    """Caja de hielo exterior con puertas inclinadas, 1,7 x 1,9 x 0,8; frente a +Z, fondo z=0."""
    with mover(0.85, 0, 0, ry=-90):
        extruir(pz, [(0, 0.12), (0.80, 0.12), (0.80, 1.25), (0.55, 1.90), (0, 1.90)], 0, 1.7, "pintura_blanca", None, 0.02)
    for x in (-0.75, 0.75):
        caja(pz, (x, 0.06, 0.4), (0.08, 0.12, 0.6), "goma", None, 0)
    for s in (-1, 1):
        caja(pz, (s * 0.41, 0.70, 0.812), (0.76, 1.0, 0.03), "pintura_blanca", "e0ddd2", 0.012, 0.6)
        caja(pz, (s * 0.08, 0.75, 0.845), (0.03, 0.26, 0.05), "metal", None, 0.006)
    a = math.degrees(math.atan2(0.25, 0.65))
    with mover(0, 1.575, 0.675, rx=-a):
        cartel(pz, (0, 0, 0.004), 1.5, 0.52, "hielo")
    choque("hielera_%d" % len(T.CHOQUES), (0, 0.95, 0.4), (1.7, 1.9, 0.8))


def jaula_propano(pz):
    """Jaula de garrafas, 1,5 x 1,8 x 0,7; frente +Z, fondo z=0."""
    for x in (-0.75, 0.75):
        for z in (0.03, 0.70):
            caja(pz, (x, 0.9, z), (0.04, 1.8, 0.04), "pintura_amarilla", None, 0.004)
    for y in (0.08, 0.92, 1.78):
        for z in (0.03, 0.70):
            caja(pz, (0, y, z), (1.5, 0.04, 0.03), "pintura_amarilla", None, 0.004, 2)
        caja(pz, (0, y, 0.36), (1.48, 0.02, 0.66), "galvanizado", None, 0, 2)
    for k in range(1, 15):
        x = -0.75 + 0.1 * k
        if k not in (9, 10):
            tubo(pz, [(x, 0.08, 0.70), (x, 1.78, 0.70)], 0.006, "metal", "8a867e", 4, False)
    for (y, xs) in ((0.09, (-0.5, -0.1, 0.45)), (0.93, (-0.35, 0.2))):
        for x in xs:
            with mover(x, y, 0.34, ry=U(0, 90)):
                rev(pz, (0, 0, 0), "y", [(0.10, 0), (0.12, 0.02), (0.16, 0.06), (0.165, 0.30), (0.13, 0.38), (0.05, 0.41), (0, 0.41)], "pintura_blanca", "d8d6cc", 14)
                rev(pz, (0, 0.38, 0), "y", [(0.10, 0), (0.10, 0.12)], "pintura_blanca", "b0aea6", 10, 40, 320)
                rev(pz, (0, 0.40, 0), "y", [(0.025, 0), (0.025, 0.06), (0, 0.06)], "metal", "9a7a42", 6)
    cartel(pz, (0, 1.35, 0.722), 0.9, 0.45, "propano")
    caja(pz, (0, 1.35, 0.715), (0.94, 0.49, 0.008), "metal", None, 0.002)
    choque("propano_%d" % len(T.CHOQUES), (0, 0.9, 0.36), (1.55, 1.8, 0.72))


def maquina_cola(pz):
    """Expendedora 0,95 x 1,85 x 0,75; frente +Z, fondo z=0."""
    caja(pz, (0, 0.96, 0.36), (0.95, 1.78, 0.70), "pintura_roja", None, 0.02, 0.7)
    caja(pz, (0, 0.05, 0.36), (0.86, 0.10, 0.6), "goma", None, 0)
    caja(pz, (0, 0.97, 0.715), (0.90, 1.66, 0.02), "metal", "77736b", 0.006)
    cartel(pz, (0, 0.97, 0.7265), 0.86, 1.60, "maquina")
    choque("maquina_%d" % len(T.CHOQUES), (0, 0.93, 0.37), (0.95, 1.85, 0.74))


def compresor(pz):
    """Poste de aire y agua con mangueras enrolladas."""
    caja(pz, (0, 0.55, 0), (0.42, 1.1, 0.34), "pintura_turquesa" if T.MARCA == "dj" else "pintura_roja", None, 0.02, 0.5)
    caja(pz, (0, 1.32, 0), (0.62, 0.42, 0.20), "pintura_blanca", None, 0.02)
    for a in (0, 180):
        with mover(ry=a):
            cartel(pz, (0, 1.32, 0.102), 0.56, 0.20, "salida")
            disco(pz, (0, 0.88, 0.172), "z", 0.075, 0.012, "metal", None, 14)
            O.cartel_red(pz, (0, 0.88, 0.186), 0.066, "dial", 14)
    pts = []
    for k in range(37):
        a = k / 12 * 2 * math.pi
        pts.append((0.24 + 0.012 * (k // 12), 0.62 + 0.17 * math.cos(a), 0.15 * math.sin(a)))
    tubo(pz, pts, 0.012, "goma", None, 5)
    tubo(pz, curva((0.26, 0.79, 0), (0.5, 0.9, 0.1), (0.4, -0.3, 0.4), (0.9, 0.012, 0.7), 10), 0.012, "goma", None, 5)
    choque("compresor_%d" % len(T.CHOQUES), (0, 0.75, 0), (0.5, 1.5, 0.35))


def inodoro(pz):
    """Fondo en z=0, mira a +Z."""
    rev(pz, (0, 0, 0.38), "y", [(0.12, 0), (0.11, 0.05), (0.10, 0.2), (0.19, 0.38), (0.20, 0.41), (0.15, 0.41), (0.10, 0.30), (0, 0.27)], "plastico", "d8d4c8", 16)
    caja(pz, (0, 0.60, 0.10), (0.42, 0.38, 0.18), "plastico", "d8d4c8", 0.02)
    caja(pz, (0, 0.81, 0.10), (0.45, 0.035, 0.21), "plastico", "cfcabc", 0.01)
    with mover(0, 0.42, 0.20, rx=-80):
        with mover(0, 0, 0):
            extruir(pz, redondeo(0.36, 0.42, 0.16, 5, 0, 0.21), 0, 0.02, "plastico", "b8b2a2", 0.004)


def lavabo(pz):
    caja(pz, (0, 0.80, 0.22), (0.52, 0.16, 0.42), "plastico", "d8d4c8", 0.03)
    disco(pz, (0, 0.881, 0.24), "y", 0.15, 0.002, "goma", None, 14)
    tubo(pz, codo([(0, 0.88, 0.05), (0, 1.0, 0.05), (0, 1.0, 0.18)], 0.03, 2), 0.012, "metal", None, 6)
    tubo(pz, codo([(0, 0.72, 0.2), (0, 0.5, 0.2), (0, 0.5, 0.0)], 0.03, 2), 0.02, "metal", None, 6)
    caja(pz, (0, 1.45, 0.012), (0.5, 0.65, 0.02), "metal", "c8d0d0", 0.004)


def reflector(pz, p, ry=0):
    with mover(*p, ry=ry):
        tubo(pz, codo([(0, 0, 0), (0, 0.06, 0.35), (0, 0, 0.42)], 0.05, 2), 0.016, "metal", None, 6)
        rev(pz, (0, 0, 0.42), "y", [(0.02, 0.03), (0.05, 0.0), (0.17, -0.10), (0.175, -0.10), (0.16, -0.095), (0.04, -0.01)], "pintura_blanca", None, 14)
        bola(pz, (0, -0.07, 0.42), 0.045, "lampara", None, 8, 5)
