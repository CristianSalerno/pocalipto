# LO VIVO DEL MAR: gaviotas, peces, caña de pescar y flotador. Todo mira hacia -Z.
#   Blender --background --python piezas_vida.py -- <repo> [nombres...]
import math, os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from taller_mar import *  # noqa: E402,F401,F403
from mathutils import Vector


def huso(pz, anillos, mat, seg=10, y0=0.0):
    """Cuerpo hecho con anillos ovalados [(z, y, ancho, alto, tinte)], cerrado en las dos puntas."""
    ini = len(pz.f)
    ids = []
    for (z, y, w, h, _) in anillos:
        ids.append([pz.vert((w * math.cos(a), y0 + y + h * math.sin(a), z)) for a in [2 * math.pi * k / seg for k in range(seg)]])
    for i in range(len(ids) - 1):
        for k in range(seg):
            q = (k + 1) % seg
            alto = math.sin(2 * math.pi * (k + .5) / seg)
            t = anillos[i][4]
            t = t if isinstance(t, str) else (t[0] if alto > .25 else t[1])
            pz.cara([ids[i][k], ids[i][q], ids[i + 1][q], ids[i + 1][k]], mat, [(k / seg, i * .2), (q / seg, i * .2), (q / seg, i * .2 + .2), (k / seg, i * .2 + .2)], T.lin(t))
    pz.cara(ids[0][::-1], mat, [(.5, .5)] * seg, T.lin(anillos[0][4] if isinstance(anillos[0][4], str) else anillos[0][4][0]))
    pz.cara(ids[-1], mat, [(.5, .5)] * seg, T.lin(anillos[-1][4] if isinstance(anillos[-1][4], str) else anillos[-1][4][0]))
    pz.orientar(ini)


BLANCO, GRIS, NEGRO, PICO = "e4e2da", "8c959a", "26282a", "d39a2e"


def gaviota(p, jefa=False):
    y = .17
    huso(p, [(-.17, .04, .03, .035, BLANCO), (-.12, .03, .062, .066, BLANCO), (-.02, 0, .078, .082, (GRIS, BLANCO)),
             (.08, 0, .066, .066, (GRIS, BLANCO)), (.17, .012, .034, .03, BLANCO), (.21, .015, .02, .012, BLANCO)], "liso", 12, y)
    huso(p, [(-.265, .1, .012, .014, BLANCO), (-.25, .102, .036, .04, BLANCO), (-.215, .104, .046, .048, BLANCO), (-.17, .085, .046, .05, BLANCO), (-.13, .045, .05, .055, BLANCO)], "liso", 10, y)
    # Pico con su mancha roja y la punta caída
    huso(p, [(-.345, .078, .003, .004, "a8261c"), (-.33, .086, .008, .011, "a8261c"), (-.3, .092, .011, .013, PICO), (-.255, .096, .016, .017, PICO)], "liso", 6, y)
    for s in (-1, 1):
        bola(p, (s * .04, y + .115, -.232), .0085, "liso", NEGRO, 8, 5)
        tubo(p, [(s * .03, y - .05, .02), (s * .032, .035, .03), (s * .032, .008, .012)], .006, "liso", PICO, 5)
        extruir_y(p, [(s * .032 - .028, -.045), (s * .032, -.055), (s * .032 + .028, -.045), (s * .032 + .006, .02), (s * .032 - .006, .02)], .001, .009, "liso", PICO)
    with mover(0, y + .016, .19):
        extruir_y(p, [(-.022, 0), (.022, 0), (.062, .12), (.03, .135), (0, .125), (-.03, .135), (-.062, .12)], -.004, .004, "liso", BLANCO)
    if jefa:  # la que manda en el muelle lleva gorro
        with mover(0, y + .142, -.205, rx=-6):
            rev(p, (0, 0, 0), "y", [(0, .055), (.034, .05), (.048, .025), (.05, 0), (0, 0)], "liso", "4a3f35", 12)
            rev(p, (0, -.004, 0), "y", [(.05, 0), (.062, .004), (.062, .026), (.05, .03)], "liso", "6d5a48", 12)
            with mover(0, .02, -.062):
                extruir(p, estrella(.018), -.004, .003, "liso", "a8261c", .001)
    for (n, s) in (("ala_d", 1), ("ala_i", -1)):
        q = pieza(n, (s * .055, y + .045, -.03))
        for (con, col) in (([(0, -.07), (.24, -.12), (.26, .03), (.12, .085), (0, .09)], GRIS),
                           ([(.24, -.12), (.44, -.055), (.42, .02), (.26, .03)], GRIS), ([(.44, -.055), (.6, .045), (.42, .02)], NEGRO)):
            with mover(s * .055, y + .045, -.03):
                extruir_y(q, [(s * a, b) for (a, b) in con], -.005, .005, "liso", col)


def extruir_y(pz, con, y0, y1, mat, tinte):
    """Contorno (x, z) estirado en vertical."""
    ini = len(pz.f)
    n = len(con)
    a = [pz.vert((x, y0, z)) for (x, z) in con]
    b = [pz.vert((x, y1, z)) for (x, z) in con]
    t = T.lin(tinte)
    for k in range(n):
        q = (k + 1) % n
        pz.cara([a[k], a[q], b[q], b[k]], mat, [(0, 0), (1, 0), (1, .1), (0, .1)], t)
    pz.cara(a[::-1], mat, [(p[0], p[1]) for p in con][::-1], t)
    pz.cara(b, mat, [(p[0], p[1]) for p in con], t)
    pz.orientar(ini)


def pez(p, lomo="54666a", panza="c9c8b8", asado=False, y=.075):
    franja = (lomo, panza)
    huso(p, [(-.2, 0, .006, .012, lomo), (-.185, 0, .017, .027, franja), (-.13, 0, .034, .056, franja), (-.05, 0, .04, .072, franja), (.05, 0, .032, .06, franja),
             (.13, 0, .016, .03, franja), (.17, 0, .008, .018, franja)], "liso", 12, y)
    with mover(0, y, .165):
        extruir_x(p, [(0, -.012), (.03, -.03), (.085, -.075), (.06, 0), (.085, .075), (.03, .03), (0, .012)], .004, lomo)
    with mover(0, y, 0):
        extruir_x(p, [(-.07, .066), (-.03, .11), (.02, .1), (.06, .055)], .004, lomo)
        extruir_x(p, [(0, -.062), (.03, -.095), (.05, -.055)], .004, lomo)
    for s in (-1, 1):
        rev(p, (s * .024, y + .015, -.158), "x", [(0, -.002), (.011, -.002), (.011, .002), (0, .003)] if s > 0 else [(0, -.003), (.011, -.002), (.011, .002), (0, .002)], "liso", "e6dfc0", 10)
        bola(p, (s * .0265, y + .015, -.158), .0055, "liso", NEGRO, 8, 4)
        with mover(s * .036, y - .012, -.09, ry=s * 24):
            extruir_x(p, [(0, -.01), (.055, -.03), (.06, 0), (0, .012)], .003, lomo)
    if asado:
        for i in range(4):
            for s in (-1, 1):
                with mover(s * .037, y, -.09 + i * .05, rx=28):
                    caja(p, (0, 0, 0), (.008, .085, .009), "liso", "1f130c", .002)
        tubo(p, [(0, y, -.34), (0, y + .004, 0), (0, y, .34)], .007, "madera", "7a5a38", 6)


def extruir_x(pz, con, g, tinte):
    """Contorno (z, y) con grosor g en X."""
    ini = len(pz.f)
    t = T.lin(tinte)
    n = len(con)
    a = [pz.vert((-g, y, z)) for (z, y) in con]
    b = [pz.vert((g, y, z)) for (z, y) in con]
    for k in range(n):
        q = (k + 1) % n
        pz.cara([a[k], a[q], b[q], b[k]], "liso", [(0, 0), (1, 0), (1, .1), (0, .1)], t)
    pz.cara(a[::-1], "liso", con[::-1], t)
    pz.cara(b, "liso", con, t)
    pz.orientar(ini)


def acostado(fn):
    def f(p):
        with mover(-.075, .04, 0, rz=-90):
            fn(p)
    return f


def cana(p):
    """Mango en el origen, la punta hacia -Z y un poco arriba."""
    pts = [(0, 0, .32), (0, 0, 0), (0, .02, -.6), (0, .07, -1.2), (0, .16, -1.75)]
    for i, r in enumerate((.017, .012, .008, .005)):
        tubo(p, [pts[i], pts[i + 1]], r, "madera", ("6b4a2a", "b08a4c", "b8935a", "c09a62")[i], 8)
        if i:
            tubo(p, [Vector(pts[i]).lerp(Vector(pts[i + 1]), -.02), Vector(pts[i]).lerp(Vector(pts[i + 1]), .03)], r + .0035, "liso", "a8261c", 8)
    for z in (.3, .22, .14):
        rev(p, (0, 0, z), "z", [(.0175, -.012), (.0205, -.008), (.0205, .008), (.0175, .012)], "brea", "2b2a28", 8)
    # Carrete de lata con manija
    with mover(.0, -.05, .05):
        rev(p, (0, 0, 0), "x", [(0, -.022), (.042, -.022), (.044, -.018), (.026, -.014), (.026, .014), (.044, .018), (.042, .022), (0, .022)], "metal", "8a8f8f", 16)
        tubo(p, [(.022, 0, 0), (.036, 0, 0), (.04, .03, 0)], .004, "metal", "8a8f8f", 6)
        tubo(p, [(.038, .03, 0), (.066, .03, 0)], .008, "madera", "6b4a2a", 6)
        caja(p, (0, .03, 0), (.012, .03, .07), "metal", "6a6e6e", .003)
    marca("punta", (0, .16, -1.75))


def flotador(p):
    rev(p, (0, 0, 0), "y", [(0, -.045), (.022, -.034), (.035, -.004), (.034, .0)], "liso", BLANCO, 12)
    rev(p, (0, 0, 0), "y", [(.034, 0), (.03, .02), (.016, .037), (0, .043)], "liso", "a8261c", 12)
    tubo(p, [(0, .03, 0), (0, .1, 0)], .004, "liso", "a8261c", 6)


hacer("gaviota", lambda p: gaviota(p), False, alcance=.12, fuerza=.4)
hacer("gaviota_jefa", lambda p: gaviota(p, True), False, alcance=.12, fuerza=.4)
hacer("pez", lambda p: pez(p, y=0.0), False, alcance=.08, fuerza=.35)
hacer("pescado", acostado(lambda p: pez(p)), alcance=.08, mugre=0, fuerza=.4)
hacer("pescado_asado", acostado(lambda p: pez(p, "5a3218", "8f5a2a", True)), alcance=.08, mugre=0, fuerza=.4)
hacer("cana", cana, False, alcance=.08, fuerza=.4)
hacer("flotador", flotador, False, alcance=.05, fuerza=.3)
