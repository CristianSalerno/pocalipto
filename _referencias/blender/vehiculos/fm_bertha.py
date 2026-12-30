"""Fort Mullet · Big Bertha, la de Cody: la camioneta vieja, roja con techo blanco, levantada sobre ruedas de tractor."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from derivado import derivar, subir

ALZA, RR, RA, RX = .66, .70, .46, 1.215        # cuánto sube la carrocería; radio, ancho y |x| de las ruedas


def adornos(n):
    import grandes, math
    V, X, Y, Z = n.V, n.X, n.Y, n.Z
    subir(n, ALZA)
    for k in [k for k in n.PIEZAS if k.startswith("rueda_")]: del n.PIEZAS[k]
    p = n.p; HIERRO, AMA = "metal_osc", n.color("e8b81e")
    for a, z in (("d", -1.52), ("t", 1.50)):
        for s, l in ((1, "d"), (-1, "i")):
            grandes.rueda_v("rueda_" + a + l, (s * RX, RR, z), RR, RA, s, .37, "pintura2", 15, .055, 22, bulones=8)
            # resorte y amortiguador amarillo entre el eje y el chasis
            x = s * .56; y0, y1 = RR + .06, ALZA + .50
            n.barrido(p, [V(x + .062 * math.cos(t * .7), y0 + (y1 - y0) * t / 45, z + .062 * math.sin(t * .7)) for t in range(46)], .013, AMA, 5)
            n.tubo(p, V(s * .74, RR, z + .10), V(s * .60, ALZA + .52, z + .20), .026, AMA, 8); n.tubo(p, V(s * .60, ALZA + .54, z + .20), V(s * .66, RR + .25, z + .15), .014, "cromo", 8)
            n.tubo(p, V(s * .44, ALZA + .46, z + (.85 if z < 0 else -.85)), V(s * .60, RR, z), .030, HIERRO, 8)      # tensor
            n.disco(p, V(s * (RX - RA * .30), RR, z), X, .15, .10, HIERRO, 16)
        n.tubo(p, V(-RX + .1, RR, z), V(RX - .1, RR, z), .060, HIERRO, 12); n.bola(p, V(.12, RR, z), .155, HIERRO, 14, 8, (1, 1, .85))
        n.tubo(p, V(.10, RR + .02, z * .92), V(.04, ALZA + .42, z * .15), .036, "metal", 8)
    for s in (-1, 1):                                          # largueros y escalera de cada lado
        n.caja(p, V(s * .44, ALZA + .43, .1), (.05, .07, 2.25), HIERRO, .012)
        for y in (.42, .72): n.caja(p, V(s * .985, y, -.10), (.075, .014, .26), "aluminio", .006)
        for z in (-.34, .14): n.tubo(p, V(s * .985, .42, z), V(s * .93, ALZA + .42, z), .016, HIERRO, 7)
        n.barrido(p, [V(s * .80, ALZA + .66, .74), V(s * .985, ALZA + .72, .76), V(s * .985, ALZA + 1.0, .76), V(s * .985, 2.42 + .18, .76), V(s * 1.01, 2.72, .80)], .048, "cromo", 12)   # caños de escape parados
    n.MARCAS[:] = [m for m in n.MARCAS if not m[0].startswith("trepar") and m[0] != "escape"]
    for i, (q, h) in enumerate(((V(0, 0, -2.42), Z), (V(-1.0, 0, -.10), X), (V(1.0, 0, -.10), -X), (V(0, 0, 2.80), -Z)), 1): n.marca("trepar_%d" % i, q, h)
    n.marca("escape", V(-1.01, 2.74, .82), Y, Z)


derivar("camioneta", "fm_bertha", [
    ('colores("3d6b6e", "e2dac3")', 'colores("a3201c", "f1ede2")'),
    ("КОЛХОЗ", "BIG BERTHA"), ("«ОБЕЩАНИЕ»", "FORT MULLET, TX-ISH"), ("УРОЖАЙ", "BERTHA"), ("КЛХ 19-30", "BIGGR 1"),
    ('bola(b, V(0, .55, q.z + .11), .027, "cromo"', 'bola(b, V(0, .565, q.z + .11), .060, color("f0c21e")'),
], adornos)
