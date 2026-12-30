"""Fort Mullet · El micro de Earl: un micro de fábrica pintado a mano, con toldo, la mecedora arriba, la parabólica y todas las antenas."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from derivado import derivar


def adornos(n):
    import math, random
    V, X, Y, Z = n.V, n.X, n.Y, n.Z; p, caja, tubo, texto = n.p, n.caja, n.tubo, n.mallar_texto
    HIERRO, MAD, CREMA, ROJO = "metal_osc", "madera", n.color("efe6cf"), n.color("b8392b"); T = 2.98
    # parrilla de tablas sobre el techo, apoyada en patas cortas
    z0, z1, w, yt = -.9, 4.1, .80, T + .16
    for s in (-1, 1): caja(p, V(s * w, yt - .03, (z0 + z1) / 2), (.025, .025, (z1 - z0) / 2), HIERRO, .004)
    for i in range(6):
        z = z0 + .1 + i * (z1 - z0 - .2) / 5; caja(p, V(0, yt - .03, z), (w, .02, .025), HIERRO, .004)
        for s in (-1, 1): tubo(p, V(s * (w - .06), yt - .03, z), V(s * (w - .06), T - .26, z), .018, HIERRO, 7)
    for i in range(9): caja(p, V(-w + .09 + i * (2 * w - .18) / 8, yt + .005, (z0 + z1) / 2), (.075, .014, (z1 - z0) / 2), MAD, .004, pasos=1)
    y = yt + .02
    # mecedora de madera mirando para adelante, con su almohadón
    m = V(-.12, y, .10)
    for s in (-1, 1):
        n.barrido(p, [m + V(s * .24, .30 * (1 - math.cos(t)) + .018, .62 * math.sin(t)) for t in [-.72 + i * .144 for i in range(11)]], .019, MAD, 7)
        for z in (-.20, .20): tubo(p, m + V(s * .24, .03, z), m + V(s * .24, .40, z * .95), .017, MAD, 7)
        tubo(p, m + V(s * .24, .40, .19), m + V(s * .22, 1.12, .40), .018, MAD, 7); tubo(p, m + V(s * .24, .40, -.19), m + V(s * .27, .62, -.20), .016, MAD, 7); caja(p, m + V(s * .27, .635, .03), (.035, .013, .27), MAD, .006)
    caja(p, m + Y * .41, (.25, .018, .23), MAD, .006); caja(p, m + V(0, .455, -.01), (.21, .035, .19), ROJO, .03)
    for i in range(5): x = -.16 + i * .08; tubo(p, m + V(x, .42, .20), m + V(x * .95, 1.08, .39), .010, MAD, 6)
    caja(p, m + V(0, 1.11, .40), (.24, .055, .014), MAD, .012)
    # parabólica en su trípode
    d = V(.10, y, 1.75); c = d + Y * .62; e = V(-.30, .62, -.72).normalized(); a, b = n.marco_perp(e)
    for i in range(3): t = i * 2.094 + .4; tubo(p, d + V(math.cos(t) * .34, 0, math.sin(t) * .34), d + Y * .45, .018, HIERRO, 7)
    tubo(p, d + Y * .42, c - e * .02, .030, HIERRO, 9)
    n.revolucion(p, c, e, [(0, .0), (.25, .035), (.45, .115), (.60, .21), (.615, .215), (.60, .195), (.45, .095), (.25, .015), (0, -.02)], CREMA, 32)
    for i in range(3): t = i * 2.094; tubo(p, c + (a * math.cos(t) + b * math.sin(t)) * .57 + e * .20, c + e * .55, .007, "cromo", 5)
    n.bola(p, c + e * .55, .045, ROJO, 10, 7)
    texto(p, "I HEAR YOU", c + e * .018 + b * .0, a if a.x < 0 else -a, e.cross(a if a.x < 0 else -a) * (1 if e.cross(a if a.x < 0 else -a).y > 0 else -1), .11, ROJO, .06, ancho_max=.6)
    # antenas: una de peine, una de rueda, dos varillas con cinta y una percha
    q = V(-.60, y, 2.65); tubo(p, q, q + Y * 1.35, .018, "aluminio", 8); tubo(p, q + V(0, 1.30, -.48), q + V(0, 1.30, .48), .012, "aluminio", 7)
    for i in range(8): z = -.44 + i * .125; l = .16 + i * .024; tubo(p, q + V(-l, 1.30, z), q + V(l, 1.30, z), .006, "aluminio", 5)
    q = V(.55, y, 3.0); tubo(p, q, q + Y * 1.05, .016, "aluminio", 8); r = q + Y * 1.05
    n.barrido(p, [r + V(math.cos(t) * .30, 0, math.sin(t) * .30) for t in [i * math.pi / 12 for i in range(24)]], .009, "aluminio", 6, cerrado=True)
    for i in range(3): t = i * math.pi / 3; tubo(p, r - V(math.cos(t), 0, math.sin(t)) * .30, r + V(math.cos(t), 0, math.sin(t)) * .30, .006, "aluminio", 5)
    for x, z, h in ((.70, .55, 1.5), (-.70, 1.05, 1.15), (.0, 3.85, 1.7)):
        n.barrido(p, [V(x + .10 * (i / 6) ** 2, y + h * i / 6, z + .22 * (i / 6) ** 2) for i in range(7)], [.011 - .0012 * i for i in range(7)], HIERRO, 6); n.bola(p, V(x + .10, y + h, z + .22), .022, ROJO, 8, 5); tubo(p, V(x, y, z), V(x, y + .09, z), .024, "goma" if False else "plastico", 8)
    # bocinas de alarma, cajas de papel de aluminio y baúl de planos
    for s in (-1, 1):
        g = V(s * .42, y + .20, -.62); f = V(s * .35, .04, -1).normalized(); n.revolucion(p, g, f, [(.03, -.12), (.035, 0), (.06, .10), (.12, .20), (.17, .24), (.165, .235), (.11, .19), (.05, .09), (0, .02)], n.color("8d9296"), 20); tubo(p, g - f * .05, V(g.x, y, g.z), .016, HIERRO, 7)
    k = V(-.42, y + .16, 3.45); caja(p, k, (.30, .16, .24), n.color("6b7a4a"), .012); caja(p, k + Y * .165, (.305, .02, .245), n.color("55623a"), .008); texto(p, "NOT BLUEPRINTS", k + V(-.302, 0, 0), Z, Y, .075, CREMA, .003, ancho_max=.42)
    # toldo a rayas del lado del conductor, con sus dos brazos
    xa, xb, ya, yb, za, zb = -1.16, -1.95, 2.64, 2.38, -.2, 3.6; N = 12
    tubo(p, V(xa, ya + .02, za - .04), V(xa, ya + .02, zb + .04), .045, HIERRO, 10); tubo(p, V(xb, yb, za), V(xb, yb, zb), .018, "aluminio", 8)
    for i in range(N):
        a0, a1 = za + (zb - za) * i / N, za + (zb - za) * (i + 1) / N; col = ROJO if i % 2 else CREMA
        pf = [(xa, ya), ((xa + xb) / 2, (ya + yb) / 2 - .035), (xb, yb), (xb - .012, yb - .13)]
        for g in (0, 1): f = [[V(x, y_ + .006 * g, z) for x, y_ in pf] for z in (a0, a1)]; n.loft(p, f if g else f[::-1], col, tapas=False, cerrado=False)
    for z in (za + .05, zb - .05): tubo(p, V(xb, yb, z), V(-1.20, 1.78, z), .015, "aluminio", 7); caja(p, V(-1.205, 1.78, z), (.02, .05, .03), HIERRO, .004)


derivar("bus", "fm_micro", [
    ('pintar("e39a0c")', 'pintar("5f7f86")'), ('"ПРОГРЕСС"', '"PAPAW FM"'), ("ЗВД 06-66", "WAKE UP"), ("НА РАБОТУ", "ON AIR 24 HRS"), ("ЗАВОД № 4 — И ОБРАТНО", "THEY ARE LISTENING"),
    ("ВЫХОДА НЕТ", "TRUST NO EXIT"), ("СТОЙ", "NOPE"), ("ПАССАЖИР, УСТУПИ МЕСТО ПЛАНУ", "THE ANTENNA HEARS YOU BREATHE"), ("TODAY: WORK", "BIRDS: FAKE"), ("TOMORROW: WORK", "BRISKET: REAL"),
], adornos)
