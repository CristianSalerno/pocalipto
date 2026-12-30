"""Fort Mullet · el cupé de Dwayne: el V8 del 71 blanco, sin techo, tapizado bordó y cuernos en el capó."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from derivado import derivar, quitar_caras, cuerno


def adornos(n):
    V, X, Y, Z, R, c = n.V, n.X, n.Y, n.Z, n.R, n.c
    i = n.nucleo_IDX["pintura"]; n.nucleo_TABLA[i] = ("pintura", "f1ede2") + n.nucleo_TABLA[i][2:]
    # ---- sin techo: se queda el marco del parabrisas y nada más
    for k in ("vidrio_3d", "vidrio_3i", "vidrio_1d", "vidrio_1i", "vidrio_luneta"): del n.PIEZAS[k]
    alto = lambda p: c.punto_arriba(max(-.90, min(.90, p.x)), p.z)[0].y
    fuera = lambda p: p.z > .085 and p.y > alto(p) + .012
    quitar_caras(R.p, fuera)
    for k in ("puerta_1d", "puerta_1i"): quitar_caras(n.PIEZAS[k], lambda p: p.y > alto(p) + .012)
    quitar_caras(n.it, lambda p: p.y > .93 and (abs(p.x) > .60 or p.z > .95 or p.y > 1.10))
    # el dintel del parabrisas, cromado, tapa el corte del techo; y la capota plegada, el de atrás
    BOR = n.color("6e1626")
    for k in (R.p, n.it, n.PIEZAS["puerta_1d"], n.PIEZAS["puerta_1i"]): quitar_caras(k, lambda p: p.z < .30 and (p.z > -.02 and p.y > 1.13 or p.z > -.12 and p.y > .84 and abs(p.x) > .57))
    quitar_caras(n.it, lambda p: p.z > 1.0 and p.y > .80 and abs(p.x) > .50)
    for k in (R.p, n.it, n.PIEZAS["puerta_1d"], n.PIEZAS["puerta_1i"]): quitar_caras(k, lambda p: -.12 < p.z < 1.15 and abs(p.x) > .645 and p.y > alto(p) + .012)
    for s in (-1, 1): n.barrido(R.p, [V(s * .815, .775, -.44), V(s * .745, .93, -.20), V(s * .665, 1.066, .022)], .024, "cromo", 10)
    n.barrido(R.p, [V(x, 1.165 - .10 * (abs(x) / .66) ** 3, .055 - .035 * (x / .66) ** 2) for x in [-.66 + .11 * i for i in range(13)]], .026, "cromo", 10)
    for r, y, z in ((.070, .895, 1.24), (.060, .950, 1.30), (.048, .935, 1.39)):
        n.barrido(n.it, [V(x, y + .012 * n.math.cos(x * 9), z - .30 * (abs(x) / .80) ** 5) for x in [-.80 + .1 * i for i in range(17)]], [r * (.55 if i in (0, 16) else 1) for i in range(17)], BOR, 12)
    for x in (-.40, .40): n.barrido(n.it, [V(x, .90, 1.155), V(x, .985, 1.20), V(x, 1.022, 1.30), V(x, .995, 1.40), V(x, .93, 1.45)], .010, "cuero", 6)
    # ---- cuernos en el capó, sobre una placa cromada
    q = R.capo; a = c.punto_arriba(0, -2.20)[0]
    n.caja(q, a + Y * .022, (.10, .020, .03), "cromo", .010)
    for s in (-1, 1): cuerno(n, q, a + V(s * .08, .028, 0), s, .52, .24, .036)


derivar("cupe", "fm_cupe", [
    ('tela="cuero", tapiz_puerta="cuero"', 'tela=color("6e1626"), tapiz_puerta=color("6e1626")'),
    ('dict(tipo=3, mat="cuero", r=.175)', 'dict(tipo=3, mat=color("6e1626"), r=.175)'),
    ("for s in (-1, 1): franja(R, *sorted((s * .055, s * .235)))\n", ""),
    ('"MIDLIFE V8"', '"FREEDOM V8"'), ('"CRISIS"', '"SHERIFF-ISH"'), ("2FAST2D", "DWAYNE1"),
    ("empezar()", "empezar(); import nucleo; nucleo_IDX, nucleo_TABLA = nucleo.IDX, nucleo.TABLA"),
], adornos)
