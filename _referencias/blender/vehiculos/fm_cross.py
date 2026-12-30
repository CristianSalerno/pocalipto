"""Fort Mullet · La moto de Skeeter: la cross chica, celeste y naranja, con cola de mapache, una gaseosa atada y cinta por todos lados."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from derivado import derivar


def adornos(n):
    import math
    V, X, Y, Z = n.V, n.X, n.Y, n.Z; p = n.p
    # cola de mapache atada atrás
    a = V(.055, .955, 1.02); pts = n.bezier3(a, a + V(.03, .10, .16), a + V(.05, .02, .34), a + V(.03, -.20, .42), 14)
    for i in range(14): n.barrido(p, [pts[i], (pts[i] + pts[i + 1]) / 2, pts[i + 1]], [.020 + .030 * math.sin(math.pi * min(1, (i + k) / 14 * .92 + .05)) for k in (0, .5, 1)], n.color("2a2522" if i % 4 in (2, 3) else "8c7b68"), 9)
    # lata de gaseosa sujeta con cinta sobre el guardabarros trasero
    b = V(-.02, .912, .74); n.revolucion(p, b, Y, [(0, 0), (.028, 0), (.033, .008), (.033, .112), (.027, .122), (.024, .120), (0, .118)], n.color("cf2f2a"), 18); n.revolucion(p, b, Y, [(.0338, .045), (.0338, .070)], n.color("efe9da"), 18)
    n.barrido(p, [b + V(math.cos(t) * .0345, .025, math.sin(t) * .0345) for t in [i * math.pi / 8 for i in range(16)]], .006, n.color("a8adb2"), 5, cerrado=True)


derivar("cross", "fm_cross", [
    ('AMA = "pintura", color("ece6d6"), "plastico", color("f4b820")', 'AMA = "pintura", color("ece6d6"), "plastico", color("ee6a1c")'),
    ('"ГРОМ"', '"YEEHAW"'), ('"ПЧЕЛА"', '"SKEETER"'), ("COMMITTEE SAID NO", "MAMA SAID NO"), ("ВПЕРЁД", "HOLD ON"), ('"66"', '"07"'),
], adornos)
