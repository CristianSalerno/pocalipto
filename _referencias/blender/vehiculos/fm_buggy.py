"""Fort Mullet · el buggy de Rhonda: el arenero de caños, pintado de camuflaje y con cuernos en la trompa."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from derivado import derivar, cuerno, manchas


def adornos(n):
    V, X, Y, Z = n.V, n.X, n.Y, n.Z
    tonos = [n.color("3b2f20"), n.color("1f2a1a"), n.color("8b7a4e")]
    manchas(n, n.cp, V(0, 1.5, -1.30), -Y, (X, Z, .50, .52), tonos, 17, .15, 3)
    for s, l in ((1, "d"), (-1, "i")):
        manchas(n, n.cp, V(s * 1.5, .60, -1.25), X * -s, (Z, Y, .45, .18), tonos, 8, .13, 5 + s)
        manchas(n, n.PIEZAS["puerta_1" + l], V(s * 1.5, .53, .02), X * -s, (Z, Y, .52, .15), tonos, 9, .12, 9 + s, sale=.0012)
        n.mallar_texto(n.PIEZAS["puerta_1" + l], "DOE A DEER", V(s * .7335, .50, .06), Z * -s, Y, .12, n.color("f0ead8"), .003, ancho_max=.80)
    # cuernos sobre la trompa, atados con soga
    a = V(0, .735, -1.62)
    n.tubo(n.cp, a - X * .10, a + X * .10, .034, n.color("d8cba8"), 12)
    for x in (-.06, 0, .06): n.barrido(n.cp, [a + V(x, .038, 0), a + V(x, 0, .040), a + V(x, -.05, 0), a + V(x, 0, -.040)], .008, n.color("a08a5a"), 5, cerrado=True)
    for s in (-1, 1): cuerno(n, n.cp, a + X * s * .09, s, .56, .26, .036)
    # portarrifle de atrás: dos horquillas entre los caños
    for x in (-.30, .30): n.barrido(n.p, [V(x, 1.10, 1.30), V(x, 1.16, 1.36), V(x, 1.22, 1.34)], .012, "goma", 6)


derivar("buggy", "fm_buggy", [('pintar("d8481c", "e8c23a")', 'pintar("5c6338", "2b2d26")'),
    ('    mallar_texto(d, "DUNE GOBLIN"', '    0 and mallar_texto(d, "DUNE GOBLIN"'), ('"GO JUICE"', '"DEER TEARS"')], adornos)
