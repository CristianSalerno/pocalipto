# HALLAZGOS DEL CAMINO: mochila, valija, cajones, paquetes, atado, esqueletos, manta, paracaídas, ropa y latas.
# Son decorado o recipientes, no objetos. El frente mira a +Z; la tapa ("tapa") gira por la bisagra de atrás (-X abre).
import math, os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from taller_botin import *  # noqa: E402,F401,F403
from mathutils import Vector

CUERO, CUERO2, LONA, LONA2, HUESO, HUESO2, OLIVA, KRAFT, PIOLA = "7a4a2a", "4c2e1c", "6b6a45", "4d4c33", "d8cfb4", "b3a582", "565b3a", "b08a5a", "d9c9a0"
CROMO = "a9a69c"


def almohadon(pz, c, t, tinte, mat="liso", infla=1.0, n=10, arruga=.012, semilla=0):
    """Bulto blando: una caja inflada con arrugas (ropa doblada, mantas, bolsillos)."""
    c = Vector(c)
    ini = len(pz.f)
    co = T.lin(tinte)
    for (eje, s) in ((0, 1), (0, -1), (1, 1), (1, -1), (2, 1), (2, -1)):
        a, b = [i for i in range(3) if i != eje]
        ids = []
        for i in range(n + 1):
            for j in range(n + 1):
                p = Vector((0, 0, 0))
                p[eje], p[a], p[b] = s, 2 * i / n - 1, 2 * j / n - 1
                q = p.copy()
                for k in range(3):  # cubo hacia esfera, a medias
                    o1, o2 = p[(k + 1) % 3] ** 2, p[(k + 2) % 3] ** 2
                    q[k] = p[k] * math.sqrt(max(0, 1 - (o1 + o2) * .5 * infla * .8 + o1 * o2 / 3 * infla * .8))
                w = Vector((q.x * t[0] / 2, q.y * t[1] / 2, q.z * t[2] / 2))
                k = math.sin(w.x * 31 + semilla * 2.1 + w.y * 17) * math.sin(w.z * 27 + semilla + w.x * 11) * arruga
                ids.append(pz.vert(c + w * (1 + k / max(.02, min(t)))))
        for i in range(n):
            for j in range(n):
                f = [ids[i * (n + 1) + j], ids[(i + 1) * (n + 1) + j], ids[(i + 1) * (n + 1) + j + 1], ids[i * (n + 1) + j + 1]]
                if (s > 0) == (eje == 1):
                    f.reverse()
                pz.cara(f, mat, [(i / n, j / n), ((i + 1) / n, j / n), ((i + 1) / n, (j + 1) / n), (i / n, (j + 1) / n)], co)
    pz.orientar(ini)


def correa(pz, pts, ancho, tinte, g=.006, mat="liso"):
    """Cinta plana que sigue una línea; el ancho va en X."""
    for i in range(len(pts) - 1):
        a, b = Vector(pts[i]), Vector(pts[i + 1])
        d = b - a
        with mover(*((a + b) / 2), rx=-math.degrees(math.atan2(d.y, d.z)) if abs(d.z) + abs(d.y) > 1e-5 else 0):
            caja(pz, (0, 0, 0), (ancho, g, d.length + g * .6), mat, tinte, .002)


def hebilla(pz, c, a=.036, h=.03):
    x, y, z = c
    for (px, py, w, k) in ((0, h / 2, a, .005), (0, -h / 2, a, .005), (-a / 2, 0, .005, h), (a / 2, 0, .005, h)):
        caja(pz, (x + px, y + py, z), (w, k, .006), "metal", CROMO, .001)


def mochila(p):
    almohadon(p, (0, .25, 0), (.4, .5, .25), LONA, infla=.75, n=16, arruga=.016)
    almohadon(p, (0, .2, .135), (.25, .22, .11), LONA2, infla=.8, n=9, semilla=2)
    for s in (-1, 1):
        almohadon(p, (s * .205, .19, .02), (.1, .2, .15), LONA2, infla=.9, n=8, semilla=3 + s)
    almohadon(p, (0, .465, .035), (.4, .1, .3), "5c5b3b", infla=.55, n=12, semilla=5)      # solapa
    almohadon(p, (0, .4, .165), (.32, .16, .035), "5c5b3b", infla=.5, n=9, semilla=6)
    for s in (-1, 1):
        correa(p, [(s * .085, .49, .1), (s * .085, .44, .186), (s * .085, .33, .2), (s * .085, .24, .196)], .028, CUERO)
        hebilla(p, (s * .085, .315, .206))
        tubo(p, [(s * .1, .45, -.12), (s * .125, .4, -.2), (s * .13, .25, -.215), (s * .13, .1, -.18), (s * .12, .05, -.11)], .018, "liso", CUERO2, 6, ovalo=(1.5, .5))
    # Manta enrollada arriba, atada
    for (k, col) in ((0, "7b2f28"), (1, "8a3a30")):
        tubo(p, [(-.26, .555, .0), (-.1, .56, .004), (.1, .56, -.002), (.26, .555, .0)], .072 - k * .012, "liso", col, 14)
    for s in (-1, 1):
        rev(p, (s * .1, .558, 0), "x", [(.07, -.014), (.078, -.012), (.078, .012), (.07, .014)], "liso", CUERO, 14)
        for r in (.052, .034, .016):
            rev(p, (s * .262, .555, 0), "x", [(r, -.004), (r + .008, 0), (r, .004)], "liso", "5a211c", 14)
    # Jarro de lata colgando
    rev(p, (.262, .13, .07), "y", [(0, 0), (.04, 0), (.04, .075), (.036, .075), (.036, .008), (0, .008)], "metal", "c9c4b4", 14)
    tubo(p, [(.3, .19, .07), (.325, .18, .07), (.325, .15, .07), (.3, .14, .07)], .005, "metal", "c9c4b4", 5)
    extruir(p, [(x, y + .2) for (x, y) in estrella(.035)], .19, .197, "liso", "a8261c", .001)


def cajon_tapa(p, w, h, d, fn_tapa, fn_caja, dentro):
    """Caja hueca + tapa con bisagra atrás."""
    fn_caja(p)
    q = pieza("tapa", (0, h, -d / 2))
    fn_tapa(q)
    dentro(p)


def valija(p):
    w, h, d, e, y0 = .66, .15, .42, .012, .008
    col = "9a5f34"

    def media(z, alto, y, techo):
        con = redondeo(w, d, .045, 4)
        ch = [(x * (1 - 2 * e / w), k * (1 - 2 * e / d)) for (x, k) in con]
        n = len(con)
        for (ring, dentro) in ((con, False), (ch, True)):
            ini = len(z.f)
            for i in range(n):
                a, b = ring[i], ring[(i + 1) % n]
                f = [z.vert((a[0], y, a[1])), z.vert((b[0], y, b[1])), z.vert((b[0], y + alto, b[1])), z.vert((a[0], y + alto, a[1]))]
                if not dentro:
                    f.reverse()
                z.cara(f, "liso" if not dentro else "liso", [(i * .1, 0), (i * .1 + .1, 0), (i * .1 + .1, alto), (i * .1, alto)], T.lin(col if not dentro else "b9a37c"))
        yb = y + alto if techo else y
        ye = yb - e if techo else yb + e
        for (yy, cara_arriba, c2, tin) in ((yb, techo, con, col), (ye, not techo, ch, "b9a37c")):
            f = [z.vert((x, yy, k)) for (x, k) in c2]
            uv = [(x, k) for (x, k) in c2]
            if cara_arriba:
                f.reverse(); uv.reverse()
            z.cara(f, "liso" if tin == col else "liso", uv, T.lin(tin))
        ym = y if techo else y + alto
        f = [(z.vert((a[0], ym, a[1])), z.vert((b[0], ym, b[1]))) for (a, b) in zip(con, ch)]
        for i in range(n):
            j = (i + 1) % n
            q = [f[i][0], f[j][0], f[j][1], f[i][1]]
            if not techo:
                q.reverse()
            z.cara(q, "metal", [(0, 0), (.1, 0), (.1, .1), (0, .1)], T.lin(CROMO))
        for (sx, sz) in ((1, 1), (-1, 1), (1, -1), (-1, -1)):   # cantoneras
            bola(z, (sx * (w / 2 - .032), yb + (-.024 if techo else .024), sz * (d / 2 - .032)), .038, "liso", CUERO2, 10, 6, 1.0)
        for x in (-.17, .17):                       # cinchos
            caja(z, (x, y + alto / 2, d / 2 + .003), (.036, alto, .008), "liso", CUERO2, .002)
            caja(z, (x, yb + (.002 if techo else 0), 0), (.036, .007, d - .02), "liso", CUERO2, .002)
    media(p, h * .62, y0, False)
    tapa = pieza("tapa", (0, y0 + h * .62, -d / 2))
    media(tapa, h * .38, y0 + h * .62 + .001, True)
    yb = y0 + h * .62
    tubo(p, [(-.075, yb - .03, d / 2), (-.07, yb - .03, d / 2 + .035), (0, yb - .032, d / 2 + .045), (.07, yb - .03, d / 2 + .035), (.075, yb - .03, d / 2)], .011, "liso", CUERO2, 8)
    for x in (-.23, .23):
        caja(tapa, (x, yb + .008, d / 2 + .006), (.045, .034, .012), "metal", CROMO, .003)
        caja(p, (x, yb - .022, d / 2 + .005), (.036, .024, .01), "metal", CROMO, .003)
    # Etiquetas de viaje pegadas en la tapa
    yt = y0 + h + .0025
    for (x, z, ry, a, b, col2) in ((-.06, .07, 12, .13, .08, "c9b98a"), (.06, -.09, -18, .11, .075, "3f6f78"), (-.25, -.08, 30, .09, .09, "a8261c")):
        with mover(x, yt, z, ry=ry):
            caja(tapa, (0, 0, 0), (a, .002, b), "liso", col2, .0006)
            caja(tapa, (0, .0012, 0), (a * .75, .002, b * .2), "liso", "ece3c8", .0004)
    # Ropa adentro
    for (x, z, a, b, col2, s) in ((-.16, 0, .27, .33, "8c3b34", 1), (.13, -.08, .28, .18, "42566b", 2), (.14, .1, .26, .17, "c8b88f", 3), (-.05, .05, .2, .2, "5f7a63", 4)):
        almohadon(p, (x, y0 + .05 + s * .006, z), (a, .075, b), col2, infla=.45, n=8, semilla=s)
    caja(p, (.12, y0 + .108, .02), (.12, .006, .16), "liso", "ddd2b0", .002)  # un retrato de familia
    caja(p, (.12, y0 + .112, .02), (.09, .004, .125), "liso", "4a4238", .001)
    for (x, r) in ((.105, .013), (.135, .012), (.12, .009)):
        bola(p, (x, y0 + .112, .01 + r), r, "liso", "b7a88a", 8, 5, .3)


def tablas(pz, w, h, d, col, e=.022, tabla=.13, fondo=True):
    """Cajón de tablas abierto por arriba."""
    n = max(1, round(h / tabla))
    for i in range(n):
        y = h * (i + .5) / n
        for s in (-1, 1):
            caja(pz, (0, y, s * (d - e) / 2), (w, h / n - .006, e), "madera", varia(col), .004)
            caja(pz, (s * (w - e) / 2, y, 0), (e, h / n - .006, d - 2 * e), "madera", varia(col), .004)
    if fondo:
        caja(pz, (0, e / 2 + .004, 0), (w - 2 * e, e, d - 2 * e), "madera", varia(col), .003)


def tapa_tablas(q, w, h, d, col, e=.022):
    n = max(2, round(d / .14))
    for i in range(n):
        caja(q, (0, h + e / 2 + .001, -d / 2 + d * (i + .5) / n), (w + .01, e, d / n - .006), "madera", varia(col), .004)
    for x in (-w * .36, w * .36):
        caja(q, (x, h + e * 1.5, 0), (.06, e * .8, d), "madera", varia(col), .004)


def cajon_militar(p):
    w, h, d = .92, .34, .42
    VERDE = "b4c07c"   # (la madera lo oscurece)
    tablas(p, w, h, d, VERDE, tabla=.17)
    for x in (-w * .36, w * .36):
        for s in (-1, 1):
            caja(p, (x, h / 2, s * (d / 2 + .009)), (.06, h, .02), "madera", varia(VERDE), .004)
            for y in (.05, h - .05):
                disco(p, (x, y, s * (d / 2 + .02)), "z", .008, .006, "oxido", None, 8)
    for s in (-1, 1):
        soga(p, [(s * (w / 2), .22, -.1), (s * (w / 2 + .03), .2, -.085), (s * (w / 2 + .045), .15, 0), (s * (w / 2 + .03), .2, .085), (s * (w / 2), .22, .1)], .012)
    letras(p, "БОЕПРИПАСЫ", (0, .22, d / 2 + .003), .07, "liso", "d9c9a0", 0, .004, .56)
    letras(p, "GOST 1961  DO NOT DROP", (0, .1, d / 2 + .003), .034, "liso", "d9c9a0", 0, .004, .5)
    q = pieza("tapa", (0, h, -d / 2))
    tapa_tablas(q, w, h, d, VERDE)
    with mover(0, h + .025, 0, rx=-90):
        extruir(q, estrella(.11), 0, .004, "liso", "a8261c", .001)
    for x in (-.25, .25):
        caja(q, (x, h - .012, d / 2 + .008), (.05, .08, .012), "oxido", None, .003)
    for i in range(3):                                                              # latas y paja
        rev(p, (-.28 + i * .13, .05, -.05 + .05 * (i % 2)), "y", [(0, 0), (.05, 0), (.05, .13), (0, .13)], "metal", "8a8a70", 14)
    almohadon(p, (.24, .12, 0), (.34, .14, .32), "a8915a", infla=.4, n=8, arruga=.03)


def cajon_ayuda(p):
    w, h, d = .8, .55, .6
    col = "b99a6a"
    tablas(p, w, h, d, col, tabla=.14)
    for sx in (-1, 1):
        for sz in (-1, 1):
            caja(p, (sx * (w / 2 - .03), h / 2, sz * (d / 2 + .01)), (.07, h, .02), "madera", varia("8f7348"), .004)
    with mover(0, h / 2, d / 2 + .01, rz=math.degrees(math.atan2(h - .1, w - .14))):
        caja(p, (0, 0, 0), (math.hypot(w - .14, h - .1) - .04, .06, .02), "madera", varia("8f7348"), .004)
    letras(p, "STATE", (-.18, h - .12, d / 2 + .003), .075, "liso", "a8261c", 0, .004, .24)
    letras(p, "AID", (.2, .13, d / 2 + .003), .075, "liso", "a8261c", 0, .004)
    q = pieza("tapa", (0, h, -d / 2))
    tapa_tablas(q, w, h, d, col)
    with mover(0, h + .025, 0, rx=-90):
        extruir(q, estrella(.15), 0, .004, "liso", "a8261c", .001)
    for (x, z, ry, c) in ((-.2, -.1, 8, KRAFT), (.12, .1, -14, "9b7648"), (.2, -.13, 20, "c9b98a")):
        with mover(x, .4, z, ry=ry):
            caja(p, (0, 0, 0), (.24, .2, .2), "liso", c, .008)
            caja(p, (0, 0, 0), (.245, .205, .012), "liso", PIOLA, .001)
    soga(p, [(w / 2 - .02, h, -.2), (w / 2 + .12, h * .5, -.3), (w / 2 + .3, .015, -.45), (w / 2 + .62, .015, -.4)], .008, "e6e0cc")
    soga(p, [(-w / 2 + .02, h, -.2), (-w / 2 - .1, h * .4, -.32), (-w / 2 - .25, .015, -.5), (-w / 2 - .3, .015, -.8)], .008, "e6e0cc")


def cajon_medico(p):
    w, h, d = .52, .26, .34
    col = "dcd8c6"
    e = .012
    for s in (-1, 1):
        caja(p, (0, h / 2, s * (d - e) / 2), (w, h, e), "pintura", col, .004)
        caja(p, (s * (w - e) / 2, h / 2, 0), (e, h, d - 2 * e), "pintura", col, .004)
        tubo(p, [(s * w / 2, .17, -.05), (s * (w / 2 + .03), .165, -.045), (s * (w / 2 + .03), .165, .045), (s * w / 2, .17, .05)], .007, "metal", CROMO, 6)
    caja(p, (0, .012, 0), (w - .02, .014, d - .02), "pintura", col, .002)
    q = pieza("tapa", (0, h, -d / 2))
    caja(q, (0, h + .022, 0), (w + .012, .044, d + .012), "pintura", col, .012)
    for x in (-.17, .17):
        caja(q, (x, h, d / 2 + .009), (.035, .06, .01), "metal", CROMO, .003)
    for (g, b) in ((.17, .055), (.055, .17)):
        caja(q, (0, h + .0455, 0), (g, .004, b), "liso", "2f7a4d", .001)
        caja(p, (0, .12, d / 2 + .001), (g * .7, b * .7, .004), "liso", "2f7a4d", .001)
    letras(p, "МЕДПУНКТ", (0, .21, d / 2 + .001), .028, "liso", "8c2a20", 0, .003)
    for (x, z, r, c) in ((-.17, .02, .04, "e9e6da"), (-.08, -.07, .038, "e9e6da"), (-.08, .07, .036, "ded9c6")):   # rollos de venda
        rev(p, (x, .1, z), "y", [(0, 0), (r, 0), (r, .1), (r * .4, .1), (0, .09)], "liso", c, 12)
    for i in range(4):
        rev(p, (.05 + i * .05, .06, -.04 + .07 * (i % 2)), "y", [(0, 0), (.019, 0), (.019, .09), (.009, .11), (.009, .135), (0, .135)], "liso", ["6a3f1c", "6a3f1c", "9fb7a5", "6a3f1c"][i], 10)


def paquete(p):
    """Tres encomiendas que nadie entregó."""
    for (x, y, z, ry, rz, t, c) in ((-.14, .11, 0, 8, 0, (.4, .22, .3), KRAFT), (.22, .08, .12, -24, 0, (.26, .16, .2), "9b7648"), (-.1, .29, .0, -16, 3, (.28, .14, .22), "c29d6c")):
        with mover(x, y, z, ry=ry, rz=rz):
            caja(p, (0, 0, 0), t, "liso", c, .012)
            caja(p, (0, 0, 0), (t[0] + .005, t[1] + .005, .008), "liso", PIOLA, .002)
            caja(p, (.03, 0, 0), (.008, t[1] + .005, t[2] + .005), "liso", PIOLA, .002)
            bola(p, (.03, t[1] / 2 + .006, 0), .012, "liso", PIOLA, 7, 5)
            for s in (-1, 1):
                tubo(p, [(.03, t[1] / 2 + .005, 0), (.03 + s * .03, t[1] / 2 + .02, .02), (.03 + s * .05, t[1] / 2 + .006, .035)], .003, "liso", PIOLA, 5)
            caja(p, (-t[0] * .22, t[1] / 2 + .001, t[2] * .2), (t[0] * .34, .003, t[2] * .34), "liso", "ece3c8", .0008)
            caja(p, (-t[0] * .22 + t[0] * .11, t[1] / 2 + .003, t[2] * .28), (.025, .002, .03), "liso", "a8261c", .0005)
            for k in range(3):
                caja(p, (-t[0] * .25, t[1] / 2 + .003, t[2] * (.13 + k * .055)), (t[0] * .2, .0015, .004), "liso", "3a352c", .0002)


def atado(p):
    """Las cosas de alguien envueltas en una sábana."""
    huella = [(0, 0), (.22, .0), (.3, .06), (.31, .14), (.25, .23), (.13, .29), (.05, .32), (.035, .35), (0, .35)]
    ini = len(p.v)
    rev(p, (0, 0, 0), "y", huella, "liso", "8d8064", 28)
    for i in range(ini, len(p.v)):
        v = p.v[i]
        a = math.atan2(v.z, v.x)
        k = 1 + .07 * math.sin(a * 5 + 1) * (v.y > .02) + .05 * math.sin(a * 9 + v.y * 14) + .08 * math.sin(a * 2)
        v.x *= k
        v.z *= k
    rev(p, (0, .325, 0), "y", [(.03, -.018), (.052, -.01), (.052, .01), (.03, .018)], "liso", CUERO2, 14)
    for (a, l, h) in ((20, .2, .07), (110, .17, .1), (205, .21, .05), (300, .18, .09)):       # las cuatro puntas del nudo
        r = math.radians(a)
        c, s = math.cos(r), math.sin(r)
        tubo(p, [(0, .335, 0), (c * l * .4, .335 + h, s * l * .4), (c * l * .8, .33 + h * .6, s * l * .8), (c * l, .3, s * l)], [.03, .042, .034, .006], "liso", "9a8c6e", 7, ovalo=(1.3, .45))


def hueso(pz, a, b, r=.013, col=HUESO):
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    L = (b - a).length
    tubo(pz, [a, a + d * L * .08, a + d * L * .22, a.lerp(b, .5), b - d * L * .22, b - d * L * .08, b], [r * 1.5, r * 1.75, r * .95, r * .8, r * .95, r * 1.75, r * 1.5], "liso", col, 8)


def calavera(pz):
    """Mira a +Z, el cuello en el origen."""
    def f(t):
        bola(t, (0, .125, -.018), .082, "liso", HUESO, 18, 12, .95)
        bola(t, (0, .128, -.05), .07, "liso", HUESO, 14, 8)
        caja(t, (0, .075, .045), (.095, .06, .05), "liso", HUESO, .012)
        caja(t, (0, .045, .053), (.06, .04, .045), "liso", HUESO, .01)
        for s in (-1, 1):
            bola(t, (s * .05, .085, .035), .024, "liso", HUESO, 10, 6)
    esculpir(pz, f, "liso", HUESO, .009, 3, 900)
    for s in (-1, 1):
        bola(pz, (s * .031, .108, .057), .0215, "liso", "1d1712", 12, 8)
    extruir(pz, [(0, .087), (-.011, .066), (.011, .066)], .06, .077, "liso", "1d1712", .001)
    for i in range(6):
        caja(pz, (-.0225 + i * .009, .026, .073), (.0075, .015, .008), "liso", "e8e0c6", .002)
    with mover(0, .016, .02, rx=10):                                              # mandíbula
        tubo(pz, [(-.052, .045, -.02), (-.05, .01, .0), (-.036, -.004, .04), (0, -.006, .058), (.036, -.004, .04), (.05, .01, .0), (.052, .045, -.02)], .0105, "liso", HUESO2, 7)
        for i in range(6):
            caja(pz, (-.02 + i * .008, .008, .05), (.0065, .014, .007), "liso", "e8e0c6", .002)


def torax(pz):
    """Columna desde la cadera (origen) hasta el cuello (y=.46), costillas y clavículas."""
    for i in range(13):
        y = .04 + i * .034
        disco(pz, (0, y, -.03 - .02 * math.sin(i / 12 * math.pi)), "y", .017, .024, "liso", HUESO2, 8)
    for i in range(8):
        y, w = .2 + i * .032, .115 + .02 * math.sin(i / 7 * math.pi) - max(0, i - 5) * .016
        for s in (-1, 1):
            tubo(pz, [(0, y + .012, -.05), (s * w * .7, y + .01, -.06), (s * w, y - .012, 0), (s * w * .75, y - .035, .07), (s * .02, y - .03, .092)], [.006, .0075, .0075, .0065, .005], "liso", varia(HUESO), 6)
    caja(pz, (0, .33, .094), (.03, .19, .01), "liso", HUESO2, .004)
    for s in (-1, 1):
        tubo(pz, [(0, .445, .07), (s * .09, .46, .045), (s * .165, .45, -.01)], .008, "liso", HUESO, 6)
        extruir(pz, [(s * .07, .44), (s * .15, .43), (s * .09, .28)], -.085, -.076, "liso", HUESO2, .002)
    # Cadera
    for s in (-1, 1):
        tubo(pz, [(0, .03, -.045), (s * .075, .075, -.05), (s * .125, .06, .0), (s * .09, .0, .045), (s * .01, -.02, .055)], [.014, .028, .022, .02, .012], "liso", HUESO, 8)


def mano(pz, p, d, abre=.3):
    p, d = Vector(p), Vector(d).normalized()
    lado = d.cross(Vector((0, 1, 0)))
    lado = lado.normalized() if lado.length > .1 else Vector((1, 0, 0))
    for i in range(5):
        k = (i - 2) / 2
        q = p + d * .055 + lado * k * .024
        tubo(pz, [p, q, q + (d + lado * k * abre).normalized() * (.075 - abs(k) * .018)], [.006, .006, .004], "liso", HUESO, 5)


def ushanka(p, col="5a4330"):
    rev(p, (0, 0, 0), "y", [(0, .1), (.055, .095), (.09, .065), (.1, .02), (.1, 0), (0, 0)], "liso", "6b6a45", 18)
    rev(p, (0, .0, 0), "y", [(.095, 0), (.122, .006), (.128, .035), (.118, .06), (.095, .058)], "hierba" if False else "liso", col, 18)
    for s in (-1, 1):
        almohadon(p, (s * .108, -.05, -.005), (.04, .13, .1), col, infla=.8, n=7)
    with mover(0, .032, .126):
        extruir(p, estrella(.024), -.002, .006, "liso", "a8261c", .001)


def esqueleto_sentado(p):
    """Sentado contra algo que tiene detrás (-Z). Todavía espera el colectivo."""
    with mover(0, .06, -.06, rx=-10):
        torax(p)
        with mover(.0, .475, .0, rx=16, rz=9):
            calavera(p)
            with mover(0, .165, -.022, rx=-6):
                ushanka(p)
    for (s, ro, pi) in ((-1, (-.2, .1, .33), (-.24, .06, .74)), (1, (.16, .36, .27), (.17, .05, .5))):
        hueso(p, (s * .1, .07, -.03), ro, .018)
        hueso(p, ro, pi, .014)
        hueso(p, (ro[0] + s * .02, ro[1], ro[2]), (pi[0] + s * .022, pi[1], pi[2]), .007, HUESO2)
        # Botas, que es lo único que duró
        with mover(pi[0], 0, pi[2] + .0, ry=s * 12):
            tubo(p, [(0, .02, 0), (0, .12, -.005), (0, .24, -.012)], [.048, .046, .056], "liso", "3a3029", 12)
            almohadon(p, (0, .045, .07), (.1, .09, .23), "3a3029", "liso", .7, 8, .004)
            caja(p, (0, .008, .055), (.1, .018, .27), "liso", "1e1a17", .008)
    for (s, co, mu) in ((-1, (-.3, .28, .05), (-.33, .05, .24)), (1, (.28, .3, .06), (.12, .37, .25))):
        hueso(p, (s * .165, .5, -.14), co, .014)
        hueso(p, co, mu, .01)
        mano(p, mu, (s * .1 - (.4 if s > 0 else 0), -.5 if s < 0 else -.1, 1))
    # Lo que queda del abrigo
    almohadon(p, (0, .03, -.02), (.5, .06, .4), "474233", infla=.7, n=10, arruga=.03)
    for s in (-1, 1):
        tubo(p, [(s * .05, .55, -.14), (s * .16, .55, -.14), (s * .2, .42, -.1), (s * .19, .2, -.05), (s * .2, .04, .02)], [.03, .05, .055, .06, .075], "liso", "474233", 9, ovalo=(1.1, .5))


def esqueleto_tirado(p):
    """Boca arriba en el pasto, con un brazo estirado hacia algo."""
    with mover(0, .075, 0, rx=-90):
        torax(p)
    with mover(.02, .06, -.52, rx=-78, rz=22):
        calavera(p)
    for (s, ro, pi) in ((-1, (-.14, .05, .47), (-.1, .04, .88)), (1, (.24, .1, .42), (.14, .04, .8))):
        hueso(p, (s * .1, .07, .02), ro, .018)
        hueso(p, ro, pi, .013)
        hueso(p, (ro[0] + .022, ro[1], ro[2]), (pi[0] + .024, pi[1], pi[2]), .007, HUESO2)
        mano(p, pi, (s * .3, .1, 1), .1)
    hueso(p, (-.17, .06, -.44), (-.36, .04, -.62), .013)
    hueso(p, (-.36, .04, -.62), (-.44, .035, -.88), .01)
    mano(p, (-.44, .03, -.88), (-.2, 0, -1), .5)
    hueso(p, (.17, .06, -.44), (.33, .04, -.24), .013)
    hueso(p, (.33, .04, -.24), (.2, .09, -.08), .01)
    mano(p, (.2, .09, -.08), (-1, 0, .3))
    almohadon(p, (.02, .025, -.18), (.5, .045, .62), "5b3a34", infla=.6, n=12, arruga=.03)


def pano(pz, w, d, alto, col, mat="liso", n=18, m=18, semilla=0, borde=.02, dibujo=None, esp=.012):
    """Tela echada en el suelo con arrugas (dos caras)."""
    ini = len(pz.f)
    ids = []
    for i in range(n + 1):
        for j in range(m + 1):
            u, v = 2 * i / n - 1, 2 * j / m - 1
            x = u * w / 2 * (1 + .05 * math.sin(v * 5 + semilla))
            z = v * d / 2 * (1 + .05 * math.sin(u * 6 + semilla * 2))
            o = (math.sin(x * 13 + z * 5 + semilla) + math.sin(z * 17 - x * 7 + semilla * 3) + math.sin((x + z) * 23)) / 3
            caida = min(1, (1 - max(abs(u), abs(v))) * 5)
            ids.append(pz.vert((x, esp + (alto * (.5 + .5 * o)) * (.25 + .75 * caida), z)))
    for i in range(n):
        for j in range(m):
            c = dibujo(i / n, j / m) if dibujo else col
            pz.cara([ids[i * (m + 1) + j], ids[i * (m + 1) + j + 1], ids[(i + 1) * (m + 1) + j + 1], ids[(i + 1) * (m + 1) + j]], mat, [(i / n, j / m)] * 4, T.lin(c))


def manta(p):
    """Donde durmió alguien: manta, otra encima y un saco de almohada."""
    pano(p, .85, 1.9, .035, "6d6148", semilla=1)
    with mover(.07, .03, .3, ry=7):
        pano(p, .9, 1.15, .1, "7b2f28", semilla=4, dibujo=lambda u, v: "c9b98a" if .1 < v < .16 or .84 < v < .9 else "7b2f28")
    almohadon(p, (0, .075, -.76), (.5, .13, .3), "9a8f74", infla=.7, n=12, arruga=.02)


def paracaidas(p):
    """La tela de un paracaídas desinflada y sus cuerdas (el cajón va en el origen, la tela hacia -Z)."""
    n, r = 48, 1.75
    cz = -2.6
    aros = [0, .16, .34, .52, .7, .86, 1.0]
    ids = []
    for (k, a) in enumerate(aros):
        fila = []
        for i in range(n):
            t = 2 * math.pi * i / n
            rr = r * a * (1 + .12 * math.sin(t * 3 + 1) + .05 * math.sin(t * 7)) * (1 + (.05 * math.cos(t * 12) if k > 3 else 0))
            x, z = rr * math.cos(t) * 1.15, rr * math.sin(t) * .8
            y = .02 + .34 * (1 - a ** 2) * (.6 + .4 * math.sin(x * 2.2 + 1) * math.cos(z * 2.8)) + .075 * a * abs(math.sin(t * 12 / 2 * 2)) + .06 * math.sin(x * 9 + z * 6) * a * (1 - a) * 4 * .5
            fila.append(p.vert((x, max(.015, y), cz + z)))
        ids.append(fila)
    for k in range(len(aros) - 1):
        for i in range(n):
            j = (i + 1) % n
            c = "c4562c" if (i // 4) % 2 == 0 else "e2dcc8"
            f = [ids[k][i], ids[k][j], ids[k + 1][j], ids[k + 1][i]]
            if k == 0:
                f = [ids[0][0], ids[1][j], ids[1][i]]
            f = f if k == 0 else f
            p.cara(f, "liso", [(.5, .5)] * len(f), T.lin(c))
            p.cara(f[::-1], "liso", [(.5, .5)] * len(f), T.lin("8a4a30" if (i // 4) % 2 == 0 else "a8a290"))
    for i in range(0, n, 6):
        v = p.v[ids[-1][i]].copy()
        s = .4 if v.x > 0 else -.4
        a, b = v, Vector((s * .8, .3, -.28))
        m1 = a.lerp(b, .35) + Vector((.12 * math.sin(i), 0, 0)); m1.y = .02
        m2 = a.lerp(b, .75) + Vector((.1 * math.cos(i * 2), 0, 0)); m2.y = .03
        tubo(p, [a, m1, m2, b], .006, "liso", "e6e0cc", 5)


def ropa(p):
    """Lo que se cayó al abrir la valija con apuro."""
    def camisa(col, sem):
        with mover(0, 0, 0):
            pano(p, .42, .55, .04, col, semilla=sem, n=10, m=12)
        for s in (-1, 1):
            with mover(s * .3, 0, -.17, ry=s * (30 + sem * 4)):
                pano(p, .32, .16, .035, col, semilla=sem + s, n=8, m=5)
    camisa("42566b", 2)
    with mover(.75, 0, .35, ry=70):
        camisa("c8b88f", 5)
    with mover(-.6, 0, .5, ry=-35):                                                # pantalón
        for s in (-1, 1):
            with mover(s * .1, 0, .2, ry=s * 9):
                pano(p, .17, .75, .04, "4a4338", semilla=7 + s, n=6, m=14)
        pano(p, .36, .2, .05, "4a4338", semilla=9, n=8, m=5)
    for (x, z, ry) in ((.3, .85, 20), (-.15, .95, 80)):                              # un zapato de cada
        with mover(x, 0, z, ry=ry):
            almohadon(p, (0, .04, .03), (.095, .075, .26), CUERO2, "liso", .75, 8, .004)
            tubo(p, [(0, .05, -.05), (0, .1, -.055)], [.045, .04], "liso", CUERO2, 10)
            caja(p, (0, .007, .03), (.09, .014, .26), "liso", "1e1a17", .006)


def latas(p):
    """Lo que cenaron: latas abiertas, una botella y una cuchara."""
    def lata(x, z, r, h, tumbada, col, ry=0):
        with mover(x, r if tumbada else 0, z, ry=ry, rz=90 if tumbada else 0):
            rev(p, (0, 0, 0), "y", [(0, 0), (r, 0), (r + .003, .004), (r, .008), (r, h - .008), (r + .003, h - .004), (r, h), (r - .004, h), (r - .004, .01), (0, .01)], "metal", "b7b2a2", 16)
            rev(p, (0, 0, 0), "y", [(r + .001, .014), (r + .002, .016), (r + .002, h - .016), (r + .001, h - .014)], "liso", col, 16)
            with mover(-r, h, 0, rz=70):
                disco(p, (r, 0, 0), "y", r * .94, .002, "metal", "b7b2a2", 14)
    lata(0, 0, .042, .1, False, "a8261c")
    lata(.16, .07, .042, .1, True, "3f6f78", 35)
    lata(-.13, .13, .05, .05, False, "c98f2b")
    lata(.05, .24, .05, .05, True, "c98f2b", 120)
    with mover(-.22, .036, -.08, ry=50, rz=90):
        rev(p, (0, 0, 0), "y", [(0, 0), (.036, 0), (.036, .15), (.014, .2), (.014, .26), (.017, .262), (.017, .275), (0, .275)], "liso", "4f6b4a", 14)
        rev(p, (0, 0, 0), "y", [(.0365, .04), (.0372, .042), (.0372, .11), (.0365, .112)], "liso", "ddd2b0", 14)
    tubo(p, [(.0, .012, .12), (.07, .008, .15), (.13, .01, .175)], [.012, .004, .005], "metal", "b7b2a2", 6, ovalo=(1.3, .5))


for (nombre, fn) in (("mochila", mochila), ("valija", valija), ("cajon_militar", cajon_militar), ("cajon_ayuda", cajon_ayuda), ("cajon_medico", cajon_medico), ("paquete", paquete), ("atado", atado),
                     ("esqueleto_sentado", esqueleto_sentado), ("esqueleto_tirado", esqueleto_tirado), ("manta", manta), ("paracaidas", paracaidas), ("ropa", ropa), ("latas", latas)):
    hacer(nombre, fn, alcance=.5)
