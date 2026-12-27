# PIEZAS GRANDES DE LOS LUGARES NUEVOS: torres, tren, feria, templo, hospital, prisión... (todas con el pie en y = 0)
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from taller_lugares import *

LADRILLO = "b4604a"


def _celosia(p, a, y0, b, y1, tramos, r=.05, t=OXIDO):
    """Torre cuadrada de hierro: medio ancho a en y0 y b en y1."""
    e = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    ys = [y0 + (y1 - y0) * (1 - (1 - i / tramos) ** 1.25) for i in range(tramos + 1)]
    m = [a + (b - a) * (y - y0) / (y1 - y0) for y in ys]
    for (x, z) in e:
        tubo(p, [(x * m[i], ys[i], z * m[i]) for i in range(tramos + 1)], r * 1.5, "oxido", t, 5)
    for i in range(tramos):
        for k in range(4):
            (x0, z0), (x1, z1) = e[k], e[(k + 1) % 4]
            tubo(p, [(x0 * m[i], ys[i], z0 * m[i]), (x1 * m[i + 1], ys[i + 1], z1 * m[i + 1])], r * .8, "oxido", t, 3)
            tubo(p, [(x1 * m[i], ys[i], z1 * m[i]), (x0 * m[i + 1], ys[i + 1], z0 * m[i + 1])], r * .8, "oxido", t, 3)
            tubo(p, [(x0 * m[i + 1], ys[i + 1], z0 * m[i + 1]), (x1 * m[i + 1], ys[i + 1], z1 * m[i + 1])], r * .8, "oxido", t, 3)


def torre_radio():
    """Antena de Radio Unanimidad: 46 m, rayas rojas y blancas, altavoces y luz roja."""
    p = pieza("torre_radio")
    for (x, z) in ((-3, -3), (3, -3), (3, 3), (-3, 3)):
        caja(p, (x, .35, z), (1.2, .7, 1.2), "hormigon", HORMIGON, .03, .5)
    y = .7
    n = 6
    for i in range(n):
        a, b = 3.0 * (1 - i / n) ** 1.1 + .45, 3.0 * (1 - (i + 1) / n) ** 1.1 + .45
        _celosia(p, a, y, b, y + 6.4, 2 if i < 3 else 3, .055, "b0402e" if i % 2 == 0 else "d8cfb6")
        y += 6.4
    tubo(p, [(0, y, 0), (0, y + 6, 0)], .09, "oxido", "b0402e", 8)
    bola(p, (0, y + 6.1, 0), .22, "neon", "ff2010", 10, 6)
    for (h, r) in ((14, 2.3), (27, 1.5)):                  # plataformas y platos
        caja(p, (0, h, 0), (r * 1.9, .08, r * 1.9), "oxido", OXIDO, .01, .5)
        for k in range(4):
            with mover(0, h + .9, 0, ry=90 * k):
                rev(p, (0, 0, r), "z", [(.05, 0), (.45, .15), (.7, .5), (.66, .5), (.4, .2), (0, .1)], "metal", "b8b4a8", 14)
                for x in (-.8, .8):
                    rev(p, (x, .1, r * .9), "z", [(.08, 0), (.1, .25), (.34, .75), (.3, .75), (.06, .3)], "metal", "6f7a72", 10)


def torre_agua():
    """La torre de agua del pueblo: cilindro, cúpula de chapa y carámbanos que no se van en verano."""
    p = pieza("torre_agua")
    disco(p, (0, .15, 0), "y", 1.9, .3, "hormigon", HORMIGON, 18)
    rev(p, (0, .3, 0), "y", [(1.15, 0), (1.05, .4), (1.05, 11.5), (1.5, 12.2), (2.6, 13.4), (2.6, 17.2), (2.7, 17.25), (2.7, 17.4), (1.4, 18.6), (.3, 19.1), (.3, 19.5), (0, 19.6)], "oxido", "9aa39a", 20)
    for y in (3, 6, 9, 14.4, 16.4):
        r = 1.07 if y < 12 else 2.62
        rev(p, (0, y, 0), "y", [(r, 0), (r + .05, .02), (r + .05, .12), (r, .14)], "oxido", OXIDO, 20)
    for x in (-.22, .22):
        tubo(p, [(x, .4, 1.2), (x, 11.8, 1.2), (x, 13.2, 2.8), (x, 17.6, 2.8)], .022, "oxido", OXIDO, 5)
    for i in range(52):
        y = .7 + i * .33
        z = 1.2 if y < 11.8 else (2.8 if y > 13.2 else 1.2 + (y - 11.8) / 1.4 * 1.6)
        tubo(p, [(-.22, y, z), (.22, y, z)], .014, "oxido", OXIDO, 4)
    for i in range(18):                                   # hielo sucio de la pérdida
        a = rng.uniform(.4, 1.6)
        rev(p, (2.58 * math.sin(a), 13.5, 2.58 * math.cos(a)), "y", [(0, -rng.uniform(.5, 1.9)), (.05, -.2), (.09, 0)], "vitral", "b8ccd0", 5)
    with mover(0, 15.3, 0):
        for (t, a) in (("ВОДА", 0), ("КОНЧИЛАСЬ", 180)):
            with mover(ry=a):
                texto(p, t, (0, 0, 2.62), .8, .05, "liso", "a8261c")


def grua_torre():
    """Grúa de obra: 24 m, con la pluma sobre el edificio y un palé que nunca bajó."""
    p = pieza("grua_torre")
    caja(p, (0, .4, 0), (3.4, .8, 3.4), "hormigon", HORMIGON, .04, .4)
    _celosia(p, .6, .8, .6, 21, 13, .035, "c98f2b")
    caja(p, (.95, 21.4, .2), (1.2, 1.7, 1.3), "liso", "b9852c", .03, .5)
    caja(p, (.97, 21.7, .86), (.95, .8, .03), "vidrio", BLANCO, 0)
    for (x0, x1, h) in ((0, -20, 1.1), (0, 7, 1.0)):
        n = max(3, int(abs(x1 - x0) / 1.4))
        for (y, z) in ((22.4, -.5), (22.4, .5), (22.4 + h, 0)):
            tubo(p, [(x0, y, z), (x1, y, z)], .05, "oxido", "c98f2b", 5)
        for i in range(n):
            a, b = x0 + (x1 - x0) * i / n, x0 + (x1 - x0) * (i + 1) / n
            for z in (-.5, .5):
                tubo(p, [(a, 22.4, z), ((a + b) / 2, 22.4 + h, 0), (b, 22.4, z)], .03, "oxido", "c98f2b", 3)
    _celosia(p, .6, 22.4, .1, 26, 3, .035, "c98f2b")
    for x in (-19, 6.5):
        tubo(p, [(0, 26, 0), (x, 23.5, 0)], .02, "metal", NEGRO, 4)
    caja(p, (6, 21.9, 0), (1.8, 1.6, 1.1), "hormigon", HORMIGON, .03, .5)
    for z in (-.12, .12):
        tubo(p, [(-14, 22.3, z), (-14, 12.4, z)], .014, "metal", NEGRO, 3)
    for x in (-.7, .7):
        tubo(p, [(-14, 12.4, 0), (-14 + x, 11.4, 0)], .012, "metal", NEGRO, 3)
    caja(p, (-14, 11.3, 0), (1.7, .12, 1.2), "madera", MADERA2, .01, 1)
    for i in range(14):
        caja(p, (-14.6 + (i % 7) * .2, 11.45 + (i // 7) * .16, 0), (.18, .14, .9), "ladrillo", "a5735a", 0, 1)


# ---------------------------------------------------------------- templos y torres del Kremlin

def _cruz(p, y, esc=1.0):
    t = "c9a24a"
    with mover(0, y, 0, esc=esc):
        bola(p, (0, .12, 0), .14, "bronce", t, 10, 8)
        caja(p, (0, .95, 0), (.07, 1.6, .05), "bronce", t, .008)
        caja(p, (0, 1.2, 0), (.62, .07, .05), "bronce", t, .008)
        caja(p, (0, 1.46, 0), (.32, .06, .05), "bronce", t, .008)
        with mover(0, .62, 0, rz=-22):
            caja(p, (0, 0, 0), (.4, .06, .05), "bronce", t, .008)


PERFIL = [(.62, 0), (.6, .1), (.8, .32), (.97, .58), (1.0, .8), (.93, 1.05), (.75, 1.32), (.5, 1.58), (.28, 1.82), (.12, 2.08), (.05, 2.3), (0, 2.34)]


def _cebolla(p, t1, t2, r=1.0, hueco=None, seg=24, gajos=True):
    """Bulbo de cascos (r = radio); hueco: función (ángulo, y) -> falta ese trozo."""
    n = len(PERFIL)
    g = []
    dentro = []                                               # la cara de dentro lleva sus propios vértices (si no, Blender la descarta)
    for j, (a, y) in enumerate(PERFIL):
        fila = []
        if hueco:
            dentro.append([p.vert((a * r * .985 * math.cos(math.tau * i / seg), y * r, a * r * .985 * math.sin(math.tau * i / seg))) for i in range(seg)])
        for i in range(seg):
            q = math.tau * i / seg
            k = a * r * (1 + (.045 * math.cos(q * 8) if gajos and 1 < j < n - 1 else 0))
            fila.append(p.vert((k * math.cos(q), y * r, k * math.sin(q))))
        g.append(fila)
    for j in range(n - 1):
        for i in range(seg):
            q = math.tau * (i + .5) / seg
            if hueco and hueco(q, (PERFIL[j][1] + PERFIL[j + 1][1]) / 2):
                continue
            c = varia(t1 if (i // 2 + j) % 2 else t2, .1)
            v = [g[j][i], g[j + 1][i], g[j + 1][(i + 1) % seg], g[j][(i + 1) % seg]]
            if j == n - 2:
                v = v[:2] + v[3:]
            p.cara(v, "liso", [(0, 0)] * len(v), c)
            if hueco:
                o = [dentro[j][i], dentro[j][(i + 1) % seg], dentro[j + 1][(i + 1) % seg], dentro[j + 1][i]]
                p.cara(o[:len(v)] if len(v) == 4 else o[:3], "liso", [(0, 0)] * len(v), lin("3a322a"))


def _tambor(p, r, h, t=CREMA, roto=False):
    rev(p, (0, 0, 0), "y", [(r * 1.1, 0), (r * 1.1, .15), (r, .2), (r, h - .3), (r * 1.08, h - .25), (r * 1.12, h - .05), (r * 1.12, h), (r * .6, h)], "yeso", t, 20)
    for i in range(8):
        a = math.tau * i / 8
        with mover(r * math.sin(a), 0, r * math.cos(a), ry=math.degrees(a)):
            with mover(0, h * .28, 0):
                extruir(p, [(-.16, 0), (.16, 0), (.16, h * .34)] + arco_pts(0, h * .34, .16, 0, 180, 6) + [(-.16, h * .34)], -.02, .03, "liso", "20262a", 0)
                for x in (-.23, .23):
                    caja(p, (x, h * .2, .03), (.07, h * .46, .08), "yeso", "f0e6cc", .01)


def _cupula(nombre, t1, t2, r, h, hueco=None, cruz=True):
    p = pieza(nombre)
    _tambor(p, r * .62, h)
    with mover(0, h, 0):
        _cebolla(p, t1, t2, r, hueco)
        if cruz:
            _cruz(p, 2.3 * r, .6 + r * .35)


def cupula_grande(): _cupula("cupula_grande", "3f6b52", "4f7f62", 2.7, 3.4)
def cupula_roja(): _cupula("cupula_roja", "9a3426", "d8c27a", 1.55, 2.4)
def cupula_azul(): _cupula("cupula_azul", "3f5b78", "d8cfb6", 1.55, 2.4)
def cupula_ocre(): _cupula("cupula_ocre", "b9852c", "7a4426", 1.55, 2.4)


def cupula_rota():
    """La que se comió un obús: media cebolla abierta y costillas al aire."""
    _cupula("cupula_rota", "5f7a63", "8f3a2a", 1.55, 2.4, lambda a, y: (.1 < a < 2.1 and y > .3) or y > 1.62 + .3 * math.sin(a * 3), False)
    p = T.PIEZAS["cupula_rota"]
    for a in (.25, .8, 1.35, 1.9):
        tubo(p, [(q * 1.52 * math.cos(a), 2.4 + y * 1.55, q * 1.52 * math.sin(a)) for q, y in PERFIL[1:9]], .035, "oxido", OXIDO, 5)
    for y, q in ((.58, .97), (1.05, .93)):
        tubo(p, [(q * 1.5 * math.cos(a / 10), 2.4 + y * 1.55, q * 1.5 * math.sin(a / 10)) for a in range(1, 22, 2)], .025, "oxido", OXIDO, 4)


def cupula_madera():
    """Cebollita de tejuelas para la iglesia del bosque."""
    p = pieza("cupula_madera")
    rev(p, (0, 0, 0), "y", [(.6, 0), (.6, 1.3), (.7, 1.35), (.7, 1.45), (.4, 1.45)], "madera", MADERA, 10)
    with mover(0, 1.45, 0):
        _cebolla(p, "8a7a62", "6d5f4c", 1.05, None, 16)
        _cruz(p, 2.4, .9)


def aguja():
    """Tejado de tienda de las torres (base 7,2 x 7,2; 9,5 de alto) con estrella roja."""
    p = pieza("aguja")
    m = 3.75
    caja(p, (0, .15, 0), (m * 2, .3, m * 2), "yeso", CREMA, .03, .5)
    for k in range(4):
        with mover(ry=90 * k):
            for i in range(9):                         # tejas en hiladas
                a, b = m * (1 - i / 10.5), m * (1 - (i + 1.1) / 10.5)
                y0, y1 = .3 + i * .92, .3 + (i + 1) * .92
                q = [(-a, y0, a), (a, y0, a), (b, y1, b), (-b, y1, b)]
                p.cara([p.vert(v) for v in q], "pizarra", [(-a, 0), (a, 0), (b, .5), (-b, .5)], varia("4f7a5f", .13))
                tubo(p, [(-a, y0 + .01, a), (a, y0 + .01, a)], .035, "pizarra", "3f6048", 4)
            tubo(p, [(m, .3, m), (m * .1, 8.7, m * .1)], .06, "bronce", "c9a24a", 5)
            with mover(0, 1.4, m * .86):               # ventanucos
                caja(p, (0, .35, 0), (.9, 1.1, .7), "yeso", CREMA, .02, .7)
                caja(p, (0, .3, .36), (.5, .7, .02), "liso", "20262a", 0)
                extruir(p, [(-.6, .9), (.6, .9), (0, 1.5)], -.3, .42, "pizarra", "4f7a5f", .01)
    rev(p, (0, 8.6, 0), "y", [(.5, 0), (.55, .1), (.2, .3), (.12, .9)], "bronce", "c9a24a", 12)
    with mover(0, 10.1, 0):
        extruir(p, estrella(.85, .36), -.09, .09, "neon", "d01810", .05)
        extruir(p, estrella(.97, .42), -.05, .05, "bronce", "c9a24a", .02)


def aguja_quemada():
    """La misma, en los huesos: solo quedan las vigas negras y unas tejas en una esquina."""
    p = pieza("aguja_quemada")
    m = 3.75
    caja(p, (0, .15, 0), (m * 2, .3, m * 2), "yeso", "5a5248", .03, .5)
    for k in range(4):
        with mover(ry=90 * k):
            tubo(p, [(m, .3, m), (m * .12, 8.2 - (k == 2) * 2.6, m * .12)], .11, "liso", HOLLIN, 5)
            for x in (-.55, 0, .55):
                h = rng.uniform(3.2, 7.4)
                b = 1 - h / 9.6
                tubo(p, [(x * m, .3, m), (x * m * b, .3 + h, m * b)], .08, "liso", "26211d", 4)
            for i in (1, 3, 5):
                b = 1 - i * .92 / 9.6
                if rng.random() < .8:
                    tubo(p, [(-m * b, .3 + i * .92, m * b), (m * b * rng.uniform(.2, 1), .3 + i * .92, m * b)], .06, "liso", "26211d", 4)
            if k == 1:
                for i in range(4):
                    a, b = m * (1 - i / 10.5), m * (1 - (i + 1.1) / 10.5)
                    q = [(-a, .3 + i * .92, a), (-a * .1 * (4 - i), .3 + i * .92, a), (-b * .1 * (3 - i), .3 + (i + 1) * .92, b), (-b, .3 + (i + 1) * .92, b)]
                    p.cara([p.vert(v) for v in q], "pizarra", [(0, 0), (1, 0), (1, .5), (0, .5)], varia("35483c", .2))
                    p.cara([p.vert(v) for v in q][::-1], "pizarra", [(0, 0), (1, 0), (1, .5), (0, .5)], varia("26211d", .2))


def reloj():
    """Esfera de 3 m, parada a las 2:47: la hora de la explosión. Mira a +Z."""
    p = pieza("reloj")
    disco(p, (0, 0, .05), "z", 1.6, .1, "bronce", "c9a24a", 32)
    disco(p, (0, 0, .11), "z", 1.42, .04, "liso", "22201e", 32)
    for i in range(12):
        a = math.tau * i / 12
        with mover(1.17 * math.sin(a), 1.17 * math.cos(a), .14, rz=-math.degrees(a)):
            for k in range(1 + (i % 3 == 0)):
                caja(p, ((k - .5 * (i % 3 == 0)) * .13, 0, 0), (.07, .34, .03), "bronce", "e0c070", .005)
    for (h, l, w) in ((2 + 47 / 60, .72, .13), (47 / 5, 1.12, .09)):
        with mover(0, 0, .17, rz=-360 * h / 12):
            extruir(p, [(-w, -.2), (w, -.2), (w * .8, l * .8), (0, l), (-w * .8, l * .8)], 0, .03, "bronce", "e0c070", .005)
    disco(p, (0, 0, .2), "z", .1, .06, "bronce", "c9a24a", 12)
    for (a, l) in ((.9, .9), (1.2, .5)):                   # agrietada
        tubo(p, [(0, 0, .135), (l * .5 * math.cos(a), l * .5 * math.sin(a) + .06, .135), (l * math.cos(a), l * math.sin(a), .135)], .008, "liso", "8a8880", 3)


def almena():
    """Dos merlones en cola de golondrina: tramo de 3 m del borde de fuera (que mira a +Z), pie en y = 0."""
    p = pieza("almena")
    caja(p, (0, .28, 0), (3.0, .56, .5), "ladrillo", LADRILLO, 0, 1)
    caja(p, (0, .6, 0), (3.02, .08, .6), "yeso", CREMA, .012, 1)
    for x in (-.75, .75):
        with mover(x, .64, 0):
            con = [(-.5, 0), (.5, 0), (.5, 1.25), (.3, 1.32), (0, .92), (-.3, 1.32), (-.5, 1.25)]
            extruir(p, con, -.22, .22, "ladrillo", LADRILLO, 0)
            for s in (-1, 1):
                with mover(s * .27, 1.13, 0, rz=s * 53 - (0 if s > 0 else 0)):
                    caja(p, (0, .02, 0), (.55, .06, .52), "yeso", CREMA, .01, 1)
            caja(p, (0, .5, .22), (.14, .5, .02), "liso", "2a2320", 0)


def antepecho():
    """Murete de dentro del camino de ronda (3 m)."""
    p = pieza("antepecho")
    caja(p, (0, .45, 0), (3.0, .9, .22), "ladrillo", LADRILLO, 0, 1)
    caja(p, (0, .93, 0), (3.02, .07, .32), "yeso", CREMA, .01, 1)


def campana():
    """Campana de 1,6 m colgada de su viga (la viga en y = 0, la campana debajo)."""
    p = pieza("campana")
    caja(p, (0, .12, 0), (3.6, .26, .28), "madera", MADERA2, .02, .6)
    with mover(0, -1.75, 0):
        rev(p, (0, 0, 0), "y", [(.8, 0), (.86, .04), (.72, .32), (.58, .8), (.5, 1.2), (.38, 1.45), (.12, 1.52), (.12, 1.7), (0, 1.7)], "bronce", "b08d3c", 24)
        rev(p, (0, .02, 0), "y", [(.74, 0), (.55, .5), (.45, 1.2), (0, 1.4)], "bronce", "5a4a26", 20)
        for y, r in ((.42, .7), (1.1, .535)):
            rev(p, (0, y, 0), "y", [(r, 0), (r + .03, .02), (r + .03, .06), (r, .08)], "bronce", "c9a24a", 24)
        tubo(p, [(0, 1.3, 0), (0, .1, 0)], .03, "metal", NEGRO, 6)
        bola(p, (0, .02, 0), .13, "metal", NEGRO, 10, 7)
        tubo(p, [(0, -.1, 0), (.05, -1.4, .02), (0, -2.6, 0)], .016, "madera", "a08a5a", 5)


def iconostasio():
    """Pared de iconos (6 x 2,8): santos con caras de funcionario, muy serios todos."""
    p = pieza("iconostasio")
    caja(p, (0, 1.4, -.05), (6.0, 2.8, .14), "madera", "5a3a26", .02, .6)
    for y in (.08, 1.0, 1.95, 2.78):
        caja(p, (0, y, .05), (6.1, .08, .12), "bronce", "c9a24a", .01, 1)
    fondos = ["a8261c", "3f5b78", "5f7a63", "b9852c"]
    for j, (y, h) in enumerate(((.54, .8), (1.47, .82), (2.36, .7))):
        for i in range(9):
            x = -2.64 + i * .66
            if j == 0 and i == 4:
                continue
            if rng.random() < .12:
                continue
            caja(p, (x, y, .03), (.54, h, .03), "bronce", "c9a24a", .008)
            caja(p, (x, y, .048), (.45, h - .1, .01), "liso", varia("d8b860", .12), 0)
            disco(p, (x, y + .13, .056), "z", .13, .008, "liso", "e8d08a", 14)
            extruir(p, [(-.16 + x, y - h / 2 + .06), (.16 + x, y - h / 2 + .06), (.1 + x, y + .04), (-.1 + x, y + .04)], .054, .062, "liso", varia(fondos[(i + j) % 4], .1), 0)
            disco(p, (x, y + .12, .064), "z", .068, .008, "liso", varia("c99a72", .12), 10)
            caja(p, (x, y + .18, .07), (.1, .035, .006), "liso", "4a4036", 0)
    for x in (-.17, .17):
        caja(p, (x, .55, .06), (.32, 1.0, .05), "bronce", "c9a24a", .02)


# ---------------------------------------------------------------- tren y metro

def _rueda(p, x, z, r=.45):
    disco(p, (x, r, z), "z", r, .12, "metal", "5a5650", 16)
    disco(p, (x, r, z + (.07 if z > 0 else -.07)), "z", r * .4, .05, "oxido", OXIDO, 10)


def bajos_vagon():
    """Ruedas, bogies y topes bajo un vagón de 16 x 3 m (el piso del vagón va en y = 1,1)."""
    p = pieza("bajos_vagon")
    caja(p, (0, .96, 0), (16, .22, 2.6), "oxido", "4a3f38", .01, .4)
    for s in (-1, 1):
        for x in (4.6, 6.4):
            for z in (-.76, .76):
                _rueda(p, s * x, z)
            tubo(p, [(s * x, .45, -.8), (s * x, .45, .8)], .07, "oxido", OXIDO, 7)
        for z in (-.9, .9):
            caja(p, (s * 5.5, .5, z), (2.6, .28, .12), "oxido", "4a3f38", .02, .6)
            disco(p, (s * 8.35, .95, z * .9), "x", .2, .08, "metal", "5a5650", 12)
            tubo(p, [(s * 8, .95, z * .9), (s * 8.35, .95, z * .9)], .07, "metal", "5a5650", 8)
        for k in range(3):
            caja(p, (s * 7.1, .3 + k * .28, 1.42), (.8, .05, .28), "oxido", OXIDO, .004, 1)
    for x in (-1.6, 1.4):
        caja(p, (x, .62, 0), (1.9, .5, 1.6), "oxido", "5a4c42", .02, .5)


def vagon_carga():
    """Vagón de mercancías con la puerta trabada (14 x 2,9)."""
    p = pieza("vagon_carga")
    t = "8a4a36"
    caja(p, (0, 1.0, 0), (13.6, .22, 2.7), "oxido", "4a3f38", .01, .4)
    caja(p, (0, 2.55, 0), (13.4, 2.85, 2.8), "tabla", t, .02, .4)
    with mover(-6.8, 3.55, 0, ry=90):
        extruir(p, [(-1.5, 0), (1.5, 0)] + arco_pts(0, -1.62, 2.55, 54, 126, 8), 0, 13.6, "chapa_techo", "6f6a62", 0)
    for s in (-1, 1):
        for x in (-6.6, -4.4, -2.2, 2.2, 4.4, 6.6):
            caja(p, (x, 2.55, s * 1.43), (.12, 2.85, .08), "oxido", OXIDO, .006, .7)
        caja(p, (0, 2.5, s * 1.46), (2.5, 2.7, .07), "tabla", varia(t, .15), .01, .5)
        with mover(0, 2.5, s * 1.51, rz=46 * s):
            caja(p, (0, 0, 0), (3.2, .1, .03), "oxido", OXIDO, .004, 1)
        for z in (-.76, .76):
            for x in (4.2, 5.8):
                _rueda(p, s * x, z)
    with mover(-4.4, 3.1, 1.49):
        texto(p, "ПУСТО", (0, 0, 0), .5, .01, "liso", "d8cfb6")
        texto(p, "8 HORSES OR 40 VOLUNTEERS", (0, -.45, 0), .16, .01, "liso", "d8cfb6")


def via():
    """10 m de vía a lo largo de x, con traviesas y balasto."""
    p = pieza("via")
    extruir_y = [(-1.75, 0), (1.75, 0), (1.35, .14), (-1.35, .14)]
    with mover(-5, 0, 0, ry=90):
        extruir(p, extruir_y, 0, 10, "hormigon", "6f6a62", 0)
    for i in range(16):
        caja(p, (-4.7 + i * .625, .16, rng.uniform(-.04, .04)), (.24, .12, 2.5), "madera", varia("5a4a3a", .2), .01, .7, "z")
    for z in (-.76, .76):
        caja(p, (0, .23, z), (10, .03, .14), "oxido", OXIDO, 0, .5)
        caja(p, (0, .3, z), (10, .12, .05), "metal", "8a8478", 0, .5)


def tope_via():
    p = pieza("tope_via")
    caja(p, (0, .9, 0), (.4, .4, 2.6), "madera", MADERA2, .02, .6)
    for z in (-.9, .9):
        with mover(-.5, .5, z, rz=40):
            caja(p, (0, 0, 0), (1.5, .16, .16), "oxido", OXIDO, .01, .7)
        disco(p, (.24, .9, z), "x", .2, .06, "pintura_roja", BLANCO, 12)


def columna_metro():
    """Columna revestida de mármol con lámpara de anillo (3 m)."""
    p = pieza("columna_metro")
    caja(p, (0, .15, 0), (.8, .3, .8), "yeso", "8a4a3a", .02, 1)
    rev(p, (0, .3, 0), "y", [(.3, 0), (.28, .1), (.28, 2.0), (.36, 2.3), (.42, 2.45), (.42, 2.5)], "yeso", "d8cfc0", 16)
    rev(p, (0, 2.42, 0), "y", [(.46, 0), (.52, .03), (.52, .1), (.46, .13)], "lampara", "ffe8b0", 16)


def torniquete():
    p = pieza("torniquete")
    caja(p, (0, .5, 0), (.3, 1.0, 1.1), "metal", "9a978c", .02, .8)
    caja(p, (0, 1.02, .2), (.26, .05, .5), "liso", "2b2724", .004, 1)
    disco(p, (0, 1.05, .35), "y", .03, .02, "neon", "ff3020", 8)
    for k in range(3):
        a = math.tau * k / 3 + .5
        tubo(p, [(.15, .85, 0), (.3, .85 + .1 * math.cos(a), .1 * math.sin(a)), (.75, .85 + .3 * math.cos(a), .3 * math.sin(a))], .02, "metal", "c9c4b4", 7)


def escalera_mecanica():
    """Tramo de escalera mecánica parada: sale del suelo hacia abajo (adorno, 4 x 6 m)."""
    p = pieza("escalera_mecanica")
    for x in (-1.1, 1.1):
        caja(p, (x, .45, 0), (1.6, .06, 6), "metal", "6a675f", .01, .5)
        for i in range(17):
            caja(p, (x, .1 - i * .02, 2.8 - i * .34), (1.0, .1, .3), "metal", varia("77746a", .1), .004, 1)
        for s in (-.65, .65):
            caja(p, (x + s, .7, 0), (.1, .7, 6), "madera", "7a4a30", .01, .6)
            tubo(p, codo([(x + s, .5, 3), (x + s, 1.1, 3), (x + s, 1.1, -3), (x + s, .5, -3)], .15, 4), .045, "liso", TINTA, 7)


# ---------------------------------------------------------------- feria

def noria():
    """Rueda de la fortuna parada: 24 m; dos cabinas en el suelo. Gira sobre z."""
    p = pieza("noria")
    c, r, n = 13.0, 10.6, 14
    for z in (-1.1, 1.1):
        for x in (-5.6, 5.6):
            tubo(p, [(x, 0, z * 2.0), (0, c, z * 1.1)], .2, "oxido", "6d93a0", 7)
        tubo(p, [(-2.7, c * .5, z * 1.6), (2.7, c * .5, z * 1.6)], .1, "oxido", "6d93a0", 5)
        for rr in (r, r * .62):
            tubo(p, [(rr * math.cos(math.tau * i / 28), c + rr * math.sin(math.tau * i / 28), z) for i in range(29)], .07, "oxido", "b0402e", 5, False)
        for i in range(n):
            a = math.tau * i / n + .16
            tubo(p, [(0, c, z), (r * math.cos(a), c + r * math.sin(a), z)], .045, "oxido", "d8cfb6", 4)
    disco(p, (0, c, 0), "z", .7, 2.7, "oxido", OXIDO, 14)
    colores = ["c98f2b", "a8261c", "5f7a63", "8fb0b5"]
    for i in range(n):
        a = math.tau * i / n + .16
        x, y = r * math.cos(a), c + r * math.sin(a)
        if i in (9, 11):
            continue
        if i % 3 == 0:
            bola(p, (x, y, 1.2), .1, "neon", "ffb040", 6, 4)
        with mover(x, y - .1, 0, rz=rng.uniform(-9, 9)):
            t = varia(colores[i % 4], .15)
            tubo(p, [(0, .1, -1.05), (0, .1, 1.05)], .05, "oxido", OXIDO, 5)
            tubo(p, [(0, .1, 0), (0, -.3, 0)], .05, "oxido", OXIDO, 5)
            rev(p, (0, -.75, 0), "y", [(.95, 0), (.95, .06), (.1, .5)], "liso", t, 8)
            for k in range(4):
                q = math.tau * (k + .5) / 4
                tubo(p, [(.75 * math.cos(q), -1.6, .75 * math.sin(q)), (.8 * math.cos(q), -.72, .8 * math.sin(q))], .03, "oxido", OXIDO, 4)
            rev(p, (0, -2.35, 0), "y", [(.5, 0), (.8, .12), (.86, .8), (.8, .8), (.74, .16), (0, .1)], "liso", t, 8)
    for (x, a) in ((-7.6, 24), (4.6, -70)):                 # las dos que se cayeron
        with mover(x, .8, 2.2, rz=a, ry=30):
            rev(p, (0, -.6, 0), "y", [(.5, 0), (.8, .12), (.86, .8), (.8, .8), (.74, .16), (0, .1)], "liso", "c98f2b", 8)
    caja(p, (0, .12, 2.6), (4, .24, 2.6), "madera", MADERA, .01, .5)


def carrusel():
    """Tiovivo con ositos, cohetes y un caballo que falta."""
    p = pieza("carrusel")
    disco(p, (0, .15, 0), "y", 4.4, .3, "madera", MADERA, 24)
    rev(p, (0, .3, 0), "y", [(.9, 0), (.8, .3), (.7, 2.4), (.9, 2.9)], "liso", "e6d9b8", 14)
    n = 16
    for i in range(n):
        a0, a1 = math.tau * i / n, math.tau * (i + 1) / n
        t = lin("b04a38" if i % 2 else "e6d9b8")
        if i == 5:
            continue
        q = [(4.7 * math.cos(a0), 3.1, 4.7 * math.sin(a0)), (0, 4.7, 0), (4.7 * math.cos(a1), 3.1, 4.7 * math.sin(a1))]
        p.cara([p.vert(v) for v in q], "liso", [(0, 0)] * 3, t)
        p.cara([p.vert(v) for v in q][::-1], "liso", [(0, 0)] * 3, tuple(c * .5 for c in t))
        f = [(q[0][0], 3.1, q[0][2]), (q[2][0], 3.1, q[2][2]), (q[2][0], 2.75, q[2][2]), (q[0][0], 2.75, q[0][2])]
        p.cara([p.vert(v) for v in f], "liso", [(0, 0)] * 4, t)
        p.cara([p.vert(v) for v in f][::-1], "liso", [(0, 0)] * 4, t)
        bola(p, (4.72 * math.cos(a0), 2.9, 4.72 * math.sin(a0)), .07, "neon", "ffb040", 6, 4)
    for i in range(8):
        a = math.tau * i / 8
        with mover(3.4 * math.cos(a), .3, 3.4 * math.sin(a), ry=-math.degrees(a)):
            tubo(p, [(0, 0, 0), (0, 3.2, 0)], .035, "bronce", "c9a24a", 7)
            if i == 3:
                continue
            y = 1.0 + .25 * math.sin(i * 2.2)
            t = varia(["8a5a38", "8fb0b5", "a8261c", "d8cfb6"][i % 4], .1)
            if i % 2:                                         # cohete
                rev(p, (0, y, -.75), "z", [(.12, 0), (.24, .15), (.26, .9), (.16, 1.3), (0, 1.55)], "liso", t, 10)
                for k in range(3):
                    with mover(0, y, -.55, rz=120 * k):
                        extruir(p, [(0, .2), (.05, .2), (.05, .55), (0, .45)], -.15, .15, "liso", "a8261c", .01)
            else:                                             # oso
                bola(p, (0, y, 0), .34, "liso", t, 12, 8, .85)
                bola(p, (0, y + .3, .42), .22, "liso", t, 10, 8)
                bola(p, (0, y + .25, .62), .1, "liso", "3a2a20", 8, 6)
                for s in (-1, 1):
                    bola(p, (s * .15, y + .5, .4), .07, "liso", t, 6, 5)
                    for z in (-.22, .24):
                        tubo(p, [(s * .18, y - .15, z), (s * .2, y - .55, z + .05)], .07, "liso", t, 6)


def tren_miedo():
    """Fachada del túnel del terror: la boca es un formulario con dientes (6 x 4,4)."""
    p = pieza("tren_miedo")
    caja(p, (0, 2.2, -.2), (6.4, 4.4, .3), "tabla", "4a3a52", .01, .4)
    extruir(p, [(-2.4, .0), (-1.7, 0), (-1.7, 1.7), (1.7, 1.7), (1.7, 0), (2.4, 0), (2.4, 4.0), (-2.4, 4.0)], 0, .1, "liso", "d8cfb6", .02)
    caja(p, (0, .85, -.03), (3.4, 1.7, .04), "liso", "0a0806", 0)
    for i in range(8):
        x = -1.5 + i * .43
        extruir(p, [(x - .19, 1.72), (x + .19, 1.72), (x, 1.3)], .08, .16, "liso", "f4ead0", .01)
    for s in (-1, 1):
        disco(p, (s * .95, 2.7, .13), "z", .42, .06, "liso", "f4ead0", 18)
        disco(p, (s * .85, 2.62, .17), "z", .17, .04, "neon", "ff2a10", 12)
    texto(p, "ФОРМА 27-Б", (0, 3.55, .12), .5, .06, "liso", "a8261c")
    texto(p, "THE TUNNEL OF PAPERWORK", (0, 2.05, .12), .19, .02, "liso", "2b2724")


def taquilla_feria():
    p = pieza("taquilla_feria")
    for s in (-1, 1):
        caja(p, (s * .85, 1.1, 0), (.1, 2.2, 1.5), "tabla", "8fb0b5", .01, .6)
    caja(p, (0, 1.1, -.72), (1.7, 2.2, .1), "tabla", "8fb0b5", .01, .6)
    caja(p, (0, .55, .72), (1.7, 1.1, .1), "tabla", "8fb0b5", .01, .6)
    caja(p, (0, 1.13, .82), (1.8, .06, .4), "madera", MADERA2, .01, .8)
    rev(p, (0, 2.2, 0), "y", [(1.45, 0), (1.45, .06), (0, .9)], "liso", "b04a38", 6)
    texto(p, "КАССА", (0, 2.02, .8), .3, .05, "neon", "ffb040")


# ---------------------------------------------------------------- por dentro

def fila_cine():
    """Fila de 4 butacas de cine (2,3 m) mirando a -Z."""
    p = pieza("fila_cine")
    for i in range(5):
        caja(p, (-1.12 + i * .56, .32, 0), (.05, .64, .5), "madera", MADERA2, .012, 1)
    for i in range(4):
        x = -.84 + i * .56
        t = varia("8c2a24", .15)
        with mover(x, .72, .2, rx=10):
            caja(p, (0, 0, 0), (.48, .6, .08), "liso", t, .03)
        alzado = i in (1, 2)
        with mover(x, .44, .12, rx=70 if alzado else 0):
            caja(p, (0, 0, -.2), (.48, .09, .42), "liso", t, .03)


def pantalla_cine():
    """Pantalla de 7 x 2,3 con un desgarrón y su cortinado."""
    p = pieza("pantalla_cine")
    caja(p, (0, 1.6, 0), (7, 2.3, .05), "liso", "cfcabc", .004, .5)
    extruir(p, [(1.2, 2.75), (1.5, 1.7), (1.35, 1.1), (1.75, 1.6), (1.6, 2.75)], .025, .032, "liso", TINTA, 0)
    for s in (-1, 1):
        for i in range(7):
            rev(p, (s * (3.55 + i * .1), .3, .12 + .05 * (i % 2)), "y", [(.075, 0), (.06, 1.2), (.075, 2.4)], "liso", varia("7a1f1a", .15), 6)
    for i in range(18):
        rev(p, (-3.7 + i * .435, 2.5, .16), "y", [(.05, 0), (.13, .15), (.12, .4)], "liso", varia("7a1f1a", .15), 6)
    caja(p, (0, .15, .4), (7.6, .3, 1.0), "madera", MADERA2, .01, .6)


def estufa_banya():
    """Kamenka: horno de ladrillo con piedras encima, balde y cazo."""
    p = pieza("estufa_banya")
    caja(p, (0, .55, 0), (1.3, 1.1, 1.0), "ladrillo", LADRILLO, .01, 1)
    caja(p, (0, .4, .51), (.42, .36, .04), "metal", NEGRO, .008)
    caja(p, (0, .4, .535), (.28, .05, .01), "neon", "ff6020", 0)
    for i in range(20):
        bola(p, (rng.uniform(-.5, .5), 1.14 + rng.uniform(0, .1), rng.uniform(-.36, .36)), rng.uniform(.09, .15), "hormigon", varia("77716a", .2), 7, 5, .75)
    tubo(p, [(.45, 1.1, -.35), (.45, 2.95, -.35)], .09, "oxido", OXIDO, 9)
    rev(p, (.95, 0, .35), "y", [(.17, 0), (.2, .32), (.18, .32), (.15, .04), (0, .04)], "madera", MADERA, 12)


def banco_banya():
    """Gradas de la banya: tres escalones de tablas (3 m)."""
    p = pieza("banco_banya")
    for i in range(3):
        for k in range(4):
            caja(p, (0, .45 + i * .45, -.06 - i * .55 - k * .13 + .3), (3.0, .04, .12), "madera", varia("c9a878", .1), .008, .8, "x")
        for x in (-1.4, 0, 1.4):
            caja(p, (x, .22 + i * .225, -.15 - i * .55 + .15), (.08, .44 + i * .45, .5), "madera", "a58a6a", .008, .8)


def nichos_morgue():
    """Cámara de 3 x 2 nichos; uno abierto y vacío (2,6 x 2)."""
    p = pieza("nichos_morgue")
    caja(p, (0, 1.0, -.35), (2.6, 2.0, 1.3), "metal", "9aa0a0", .01, .6)
    for j in range(2):
        for i in range(3):
            x, y = -.83 + i * .83, .55 + j * .92
            if (i, j) == (1, 0):
                caja(p, (x, y, .3), (.7, .78, .02), "liso", "0e0d0c", 0)
                caja(p, (x, y - .22, .85), (.6, .05, 1.5), "metal", "b0b0a8", .01)
                with mover(x - .4, y, .66, ry=80):
                    caja(p, (0, 0, 0), (.72, .8, .06), "metal", "c4c8c4", .02, 1)
                continue
            caja(p, (x, y, .33), (.74, .82, .06), "metal", varia("c4c8c4", .06), .02, 1)
            caja(p, (x + .26, y, .38), (.05, .22, .05), "metal", GRIS, .01)
            caja(p, (x - .15, y + .22, .365), (.2, .1, .008), "liso", PAPEL, 0)


def mesa_quirofano():
    """Mesa de operar bajo la lámpara de seis focos."""
    p = pieza("mesa_quirofano")
    rev(p, (0, 0, 0), "y", [(.34, 0), (.34, .06), (.12, .1), (.1, .75)], "metal", GRIS, 14)
    for (z, l) in ((-.62, .6), (.05, .7), (.72, .55)):
        caja(p, (0, .82, z), (.56, .09, l), "liso", varia("4a6a5c", .06), .03)
    tubo(p, [(0, 2.8, 0), (0, 2.25, 0)], .035, "metal", "c9c4b4", 8)
    rev(p, (0, 2.0, 0), "y", [(.12, .25), (.52, .12), (.55, 0), (.5, .02)], "metal", "c9c4b4", 18)
    for k in range(6):
        a = math.tau * k / 6
        disco(p, (.32 * math.cos(a), 2.02, .32 * math.sin(a)), "y", .11, .04, "lampara", "fff4d8", 12)
    caja(p, (.75, .85, .2), (.45, .03, .6), "metal", "c4c8c4", .006)
    tubo(p, [(.75, 0, .2), (.75, .85, .2)], .02, "metal", GRIS, 6)
    for k in range(5):
        caja(p, (.65 + k * .05, .875, .2), (.012, .01, .2), "metal", "e0e0d8", 0)


def reja_celda():
    """Reja de celda de 1 m (barrotes), para poner en fila."""
    p = pieza("reja_celda")
    for i in range(8):
        tubo(p, [(-.4375 + i * .125, 0, 0), (-.4375 + i * .125, 2.78, 0)], .014, "oxido", "5a544c", 6)
    for y in (.1, 1.2, 2.4):
        caja(p, (0, y, 0), (1.0, .06, .03), "oxido", "5a544c", .004, 1)


def tina_sanatorio():
    """Bañera de barros medicinales con su grifería de submarino."""
    p = pieza("tina_sanatorio")
    with mover(0, .3, 0):
        extruir_ = redondeo(.85, 1.8, .38, 6)
        with mover(rx=-90):
            extruir(p, extruir_, 0, .42, "liso", "e6e0d0", .03, hueco=redondeo(.68, 1.62, .3, 6))
            extruir(p, redondeo(.72, 1.66, .3, 6), 0, .26, "tierra", "5a4634", 0)
    for (x, z) in ((-.3, -.7), (.3, -.7), (-.3, .7), (.3, .7)):
        bola(p, (x, .16, z), .13, "bronce", "b08d3c", 8, 6)
    for x in (-.14, .14):
        tubo(p, codo([(x, 0, -1.05), (x, 1.05, -1.05), (x, 1.05, -.7)], .1, 4), .03, "bronce", "b08d3c", 8)
        disco(p, (x, 1.0, -.98), "z", .07, .03, "pintura_roja" if x > 0 else "liso", BLANCO if x > 0 else "3f5b78", 8)


def puesto_mercado():
    """Puesto de mercado cubierto de 2,4 m con su balanza y su nada."""
    p = pieza("puesto_mercado")
    caja(p, (0, .45, 0), (2.4, .86, .8), "tabla", "5f7a63", .01, .6)
    caja(p, (0, .92, .03), (2.5, .06, .95), "metal", "9a978c", .01, .8)
    for x in (-1.15, 1.15):
        tubo(p, [(x, .9, -.35), (x, 2.2, -.35)], .025, "oxido", OXIDO, 6)
    caja(p, (0, 2.2, -.35), (2.5, .3, .05), "liso", varia("b9852c", .1), .01)
    texto(p, "НЕТУ", (0, 2.2, -.32), .2, .01, "liso", TINTA)
    for i in range(3):
        with mover(-.7 + i * .55, .98, .1, rx=12):
            caja(p, (0, 0, 0), (.45, .12, .5), "madera", MADERA2, .008, 1)
    rev(p, (.95, .95, .05), "y", [(.14, 0), (.12, .2), (.03, .22), (.03, .3), (.17, .31), (.18, .35)], "metal", "b8b4a8", 12)


def camion_bomberos():
    """Autobomba ZIL de juguete grande: roja, con escalera y sin ruedas de un lado."""
    p = pieza("camion_bomberos")
    r = "a82a1e"
    caja(p, (0, .75, 0), (2.2, .25, 7.0), "oxido", "3a332e", .02, .4)
    caja(p, (0, 1.7, -2.5), (2.2, 1.7, 1.7), "liso", r, .12, .5)
    caja(p, (0, 1.25, -3.6), (1.7, .9, .9), "liso", r, .12, .5)
    caja(p, (0, 2.05, -3.33), (1.9, .65, .05), "vidrio", BLANCO, .02)
    caja(p, (0, 1.8, .95), (2.3, 1.8, 5.0), "liso", r, .06, .4)
    caja(p, (0, 1.35, .95), (2.34, .22, 5.02), "liso", "e6e0d0", .01, .4)
    for s in (-1, 1):
        caja(p, (s * 1.11, 2.1, -2.5), (.03, .6, 1.0), "vidrio", BLANCO, 0)
        for z in (0, 1.4, 2.7):
            caja(p, (s * 1.16, 2.0, z - .2), (.04, .8, 1.1), "metal", "b8b4a8", .02, .8)
        disco(p, (s * .6, 1.2, -4.06), "z", .16, .06, "lampara", "fff0c0", 12)
        for z in (-2.7, 1.2, 2.5):
            if s > 0 and z > 2:
                continue
            disco(p, (s * .98, .5, z), "x", .5, .3, "liso", "26231f", 18)
            disco(p, (s * 1.14, .5, z), "x", .24, .04, "liso", r, 10)
    for x in (-.45, .45):
        caja(p, (x, 2.86, .6), (.07, .1, 5.6), "metal", "c9c4b4", .008, .6)
    for i in range(15):
        tubo(p, [(-.45, 2.86, -2.0 + i * .37), (.45, 2.86, -2.0 + i * .37)], .02, "metal", "c9c4b4", 5)
    rev(p, (0, 2.55, -2.5), "y", [(.16, 0), (.16, .2), (.1, .28), (0, .3)], "neon", "3080ff", 12)
    texto(p, "01", (0, 1.75, 3.47), .8, .02, "liso", "e6e0d0")


def tubo_bomberos():
    p = pieza("tubo_bomberos")
    tubo(p, [(0, 0, 0), (0, 5.75, 0)], .045, "bronce", "d0b060", 12)
    disco(p, (0, .04, 0), "y", .55, .08, "liso", "3a332e", 20)


def casillero_cartas():
    """Casillero de clasificar el correo (2 m), con cartas que no llegaron."""
    p = pieza("casillero_cartas")
    caja(p, (0, 1.0, -.14), (2.0, 2.0, .03), "madera", MADERA2, 0, 1)
    for x in range(9):
        caja(p, (-1.0 + x * .25, 1.0, 0), (.025, 2.0, .3), "madera", MADERA, .003, 1)
    for y in range(9):
        caja(p, (0, .02 + y * .245, 0), (2.02, .025, .3), "madera", MADERA, .003, 1)
    for i in range(8):
        for j in range(8):
            for k in range(rng.choice([0, 0, 1, 1, 2, 3])):
                caja(p, (-.875 + i * .25 + rng.uniform(-.02, .02), .05 + j * .245 + k * .022, .03 + rng.uniform(0, .05)), (.19, .014, .22), "liso", varia(rng.choice(["d8cfb6", "c9b98a", "b8c0b8"]), .08), 0)


def mesa_comite():
    """La mesa del Comité: 9 m, paño rojo, micrófonos y vasos para los que ya no vienen."""
    p = pieza("mesa_comite")
    caja(p, (0, .4, 0), (9.0, .76, 1.1), "liso", "8c2018", .02, .5)
    caja(p, (0, .79, 0), (9.2, .05, 1.3), "liso", "a02a20", .01, .5)
    for i in range(9):
        x = -4 + i
        tubo(p, [(x, .81, -.1), (x, .98, -.05), (x, 1.1, .1)], .01, "metal", NEGRO, 5)
        bola(p, (x, 1.12, .12), .035, "metal", NEGRO, 8, 6)
        rev(p, (x + .25, .815, 0), "y", [(.035, 0), (.04, .12), (.035, .12), (.03, .01), (0, .01)], "vidrio", BLANCO, 9)
        with mover(x, .82, .25, ry=rng.uniform(-14, 14)):
            caja(p, (0, 0, 0), (.21, .012, .3), "liso", PAPEL, 0)
    extruir(p, estrella(.3, cy=.4), .55, .575, "liso", "d8b040", .005)


def escano():
    """Fila de asientos de la sala de votación con su botón único: SÍ."""
    p = pieza("escano")
    caja(p, (0, .37, -.35), (2.4, .74, .06), "madera", "7a4a30", .01, .8)
    caja(p, (0, .75, -.25), (2.44, .04, .34), "madera", "8a5a38", .01, .8)
    for i in range(4):
        x = -.9 + i * .6
        disco(p, (x, .785, -.22), "y", .035, .03, "neon", "40ff60" if i != 2 else "ff3020", 10)
        caja(p, (x, .44, .22), (.46, .08, .42), "liso", varia("7a1f1a", .12), .02)
        with mover(x, .8, .45, rx=8):
            caja(p, (0, 0, 0), (.46, .62, .07), "liso", varia("7a1f1a", .12), .02)
    caja(p, (0, .2, .25), (2.3, .4, .1), "madera", "5a3a26", .01, .8)


def atril():
    p = pieza("atril")
    caja(p, (0, .55, 0), (.7, 1.1, .5), "madera", "7a4a30", .015, .8)
    with mover(0, 1.13, .02, rx=14):
        caja(p, (0, 0, 0), (.8, .05, .6), "madera", "8a5a38", .01, .8)
    with mover(0, .65, -.26, ry=180):
        extruir(p, estrella(.2), 0, .03, "pintura_roja", BLANCO, .01)


def estante_armas():
    """Armero de arsenal: 2 m, medio vacío, con cajas de munición abajo."""
    p = pieza("estante_armas")
    for x in (-.98, .98):
        caja(p, (x, 1.0, 0), (.05, 2.0, .42), "metal", "5a6a58", .006, 1)
    for y in (.06, .5, 1.95):
        caja(p, (0, y, 0), (1.95, .04, .42), "metal", "5a6a58", .006, 1)
    caja(p, (0, 1.35, -.12), (1.9, .06, .08), "madera", MADERA2, .006, 1)
    for i in range(9):
        if i in (2, 5, 6):
            continue
        with mover(-.8 + i * .2, .52, -.02, rx=-7):
            caja(p, (0, .16, 0), (.045, .32, .1), "madera", varia("7a4a2c", .12), .01, 1)
            caja(p, (0, .48, .0), (.04, .36, .06), "metal", "3a3836", .006, 1)
            tubo(p, [(0, .6, .01), (0, 1.15, .01)], .012, "metal", "3a3836", 6)
    for i in range(4):
        caja(p, (-.7 + i * .46, .19, .02), (.4, .22, .32), "madera", varia("5f6a4a", .1), .008, 1)


def garita_alta():
    """Torreta de vigilancia de 6 m (prisión y cuartel)."""
    p = pieza("garita_alta")
    for (x, z) in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        tubo(p, [(x * 1.35, 0, z * 1.35), (x * 1.05, 5, z * 1.05)], .1, "madera", MADERA2, 6)
    for k in range(4):
        with mover(ry=90 * k):
            tubo(p, [(-1.3, .4, 1.3), (1.12, 4.6, 1.1)], .05, "madera", MADERA2, 5)
            caja(p, (0, 5.55, 1.2), (2.5, 1.0, .06), "tabla", "72806a", .006, .6)
            caja(p, (0, 7.02, 1.2), (2.5, .24, .06), "tabla", "72806a", .006, .6)
            for x in (-1.2, 1.2):
                caja(p, (x, 6.2, 1.2), (.09, 2.0, .09), "madera", MADERA2, .006, .8)
    caja(p, (0, 5.05, 0), (2.6, .1, 2.6), "madera", MADERA2, .01, .6)
    rev(p, (0, 7.1, 0), "y", [(2.1, 0), (2.1, .05), (0, .95)], "chapa_techo", "6f6a62", 4, 45, 405)
    rev(p, (0, 6.2, 1.35), "z", [(.12, 0), (.24, .2), (.24, .34), (.2, .34)], "metal", "4a4844", 12)


def lapidas():
    """Racimo de tumbas del cementerio: cruces, una losa con retrato y una verja celeste (4 x 3)."""
    p = pieza("lapidas")
    for (x, z, a) in ((-1.4, -.6, 4), (1.3, -.8, -7), (-.2, .9, 9)):
        with mover(x, 0, z, rz=a):
            t = varia(MADERA2, .2)
            caja(p, (0, .75, 0), (.1, 1.5, .07), "madera", t, .01, 1)
            caja(p, (0, 1.12, 0), (.62, .1, .06), "madera", t, .01, 1)
            with mover(0, .78, 0, rz=-20):
                caja(p, (0, 0, 0), (.42, .08, .06), "madera", t, .01, 1)
        esculpir(p, lambda q: bola(q, (x, -.1, z + .8), .55, "tierra", None, 10, 6, .55), "tierra", "7a6248", .12, 1, 90)
    with mover(1.2, 0, 1.0):
        caja(p, (0, .55, 0), (.75, 1.1, .16), "hormigon", "8a8880", .03, 1)
        disco(p, (0, .75, .09), "z", .15, .02, "liso", "d8cfb6", 14)
        caja(p, (0, .42, .09), (.5, .05, .01), "liso", "c9a24a", 0)
    for z in (-1.5, 1.9):
        for i in range(17):
            tubo(p, [(-2 + i * .25, 0, z), (-2 + i * .25, .75, z)], .012, "liso", "6d93a0", 4)
        caja(p, (0, .62, z), (4.05, .03, .03), "liso", "6d93a0", 0, 1)


def pilar_obra():
    """Pilar de hormigón con las esperas al aire (3 m) para el edificio a medio hacer."""
    p = pieza("pilar_obra")
    caja(p, (0, 1.4, 0), (.4, 2.8, .4), "hormigon", HORMIGON, .02, .7)
    for x in (-.13, .13):
        for z in (-.13, .13):
            tubo(p, [(x, 2.8, z), (x * 1.3, 3.5, z * 1.2)], .012, "oxido", OXIDO, 4)


def andamio():
    """Andamio de tubos de 3 x 6 m pegado a una fachada que mira a +Z."""
    p = pieza("andamio")
    for x in (-1.45, 1.45):
        for z in (.35, 1.35):
            tubo(p, [(x, 0, z), (x, 6.2, z)], .028, "oxido", OXIDO, 5)
    for y in (2.0, 4.0, 6.0):
        for z in (.35, 1.35):
            tubo(p, [(-1.5, y, z), (1.5, y, z)], .024, "oxido", OXIDO, 5)
        for i in range(4):
            if (y, i) != (4.0, 2):
                caja(p, (0, y + .04, .48 + i * .25), (3.0, .04, .23), "madera", varia(MADERA, .2), .006, .7, "x")
        tubo(p, [(-1.45, y - 2, 1.35), (1.45, y, 1.35)], .02, "oxido", OXIDO, 4)


SUELO = {torre_radio, torre_agua, grua_torre, bajos_vagon, vagon_carga, via, tope_via, columna_metro, torniquete, noria, carrusel, tren_miedo, taquilla_feria,
         fila_cine, estufa_banya, banco_banya, nichos_morgue, puesto_mercado, camion_bomberos, casillero_cartas, mesa_comite, escano, atril, estante_armas,
         garita_alta, lapidas, pilar_obra, andamio, tina_sanatorio, mesa_quirofano}
TODAS = [torre_radio, torre_agua, grua_torre, cupula_grande, cupula_roja, cupula_azul, cupula_ocre, cupula_rota, cupula_madera, aguja, aguja_quemada, reloj, almena, antepecho,
         campana, iconostasio, bajos_vagon, vagon_carga, via, tope_via, columna_metro, torniquete, escalera_mecanica, noria, carrusel, tren_miedo, taquilla_feria,
         fila_cine, pantalla_cine, estufa_banya, banco_banya, nichos_morgue, mesa_quirofano, reja_celda, tina_sanatorio, puesto_mercado, camion_bomberos, tubo_bomberos,
         casillero_cartas, mesa_comite, escano, atril, estante_armas, garita_alta, lapidas, pilar_obra, andamio]
if __name__ == "__main__":
    hacer(TODAS, suelo=SUELO)
