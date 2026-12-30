"""Fort Mullet · La ahumadora de Brisket: la camioneta con un ahumador de caño, su chimenea y la leña en la caja. Cocina mientras maneja."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from derivado import derivar


def adornos(n):
    import math, random
    V, X, Y, Z = n.V, n.X, n.Y, n.Z; p, caja, tubo, texto = n.p, n.caja, n.tubo, n.mallar_texto; YP = n.YP
    N, HIERRO, LADR = n.color("23211f"), "metal_osc", n.color("7c3a26"); r = .33; ce = V(0, YP + .72, 1.90)
    # el cuerpo: un tanque acostado a lo largo de la caja, con su tapa, sus bisagras y sus patas
    n.revolucion(p, ce - Z * .66, Z, [(0, 0), (.16, .012), (.27, .05), (r, .13), (r, 1.19), (.27, 1.27), (.16, 1.308), (0, 1.32)], N, 32)
    for z in (-.50, .50): n.revolucion(p, ce + Z * (z - .015), Z, [(r, 0), (r + .010, .004), (r + .010, .026), (r, .03)], HIERRO, 32)
    for z in (-.42, .42):
        for s in (-1, 1): tubo(p, ce + V(s * .22, -.24, z), V(s * .34, YP, ce.z + z), .022, HIERRO, 8); caja(p, V(s * .34, YP + .006, ce.z + z), (.05, .006, .05), HIERRO, .002, pasos=1)
    P_ = lambda a, d, z: ce + V(math.cos(a) * d, math.sin(a) * d, z)
    for s in (-1, 1):                                          # una tapa de cada lado, con manija de madera
        a = [[P_(math.pi / 2 - s * (.22 + i * .115), r + .014, z) for i in range(11)] for z in (-.40, .40)]; n.loft(p, a if s > 0 else a[::-1], N, tapas=False, cerrado=False)
        for z in (-.40, .40): n.barrido(p, [P_(math.pi / 2 - s * (.22 + i * .115), r + .014, z) for i in range(11)], .009, HIERRO, 6)
        for i in (0, 10): n.barrido(p, [P_(math.pi / 2 - s * (.22 + i * .115), r + .014, z) for z in (-.40, .40)], .009, HIERRO, 6)
        g = math.pi / 2 - s * 1.18
        for z in (-.18, .18): tubo(p, P_(g, r, z), P_(g, r + .075, z), .010, "cromo", 7)
        tubo(p, P_(g, r + .075, -.22), P_(g, r + .075, .22), .017, "madera", 10)
        texto(p, "LOW & SLOW", P_(math.pi / 2 - s * .72, r + .017, 0), -Z * s, V(-s * math.sin(.72 + 0) * 1.0, math.cos(.72) * 1.0, 0).normalized() if False else V(-s * math.cos(.72), math.sin(.72), 0), .115, n.color("e9dcc0"), .003, ancho_max=.70)
        d = P_(math.pi / 2 - s * .36, r + .012, -.30); e = (d - V(ce.x, ce.y, d.z)).normalized(); n.disco(p, d, e, .046, .016, "cromo", 20); n.disco(p, d + e * .010, e, .037, .004, n.color("efe9da"), 18); tubo(p, d + e * .014, d + e * .014 + Z * .028, .003, n.color("b3201a"), 4)
    # caja de fuego atrás, con brasas a la vista
    f = V(0, YP + .30, 2.36); caja(p, f, (.25, .24, .17), N, .02); caja(p, f + V(0, .02, .176), (.17, .14, .010), HIERRO, .006); caja(p, f + V(0, .02, .187), (.115, .035, .003), n.color("ff7a1c"), .001, pasos=1)
    for i in range(4): caja(p, f + V(-.085 + i * .057, .02, .190), (.007, .042, .004), HIERRO, .001, pasos=1)
    # chimenea alta con sombrerete
    q = V(.0, ce.y + .22, 1.36); tubo(p, q, V(0, 2.36, 1.36), .072, N, 16); n.revolucion(p, V(0, 2.36, 1.36), Y, [(.072, -.03), (.086, -.03), (.086, .01), (.06, .01)], HIERRO, 16)
    for i in range(3): a = i * 2.1; tubo(p, V(math.cos(a) * .07, 2.35, 1.36 + math.sin(a) * .07), V(math.cos(a) * .07, 2.45, 1.36 + math.sin(a) * .07), .006, HIERRO, 5)
    n.revolucion(p, V(0, 2.44, 1.36), Y, [(.125, 0), (.12, .012), (0, .06)], HIERRO, 16)
    # leña a un costado, salsas al otro y costillas colgadas de la barra
    az = random.Random(5)
    for i in range(9):
        c = V(-.60 + (i % 3) * .125 + az.uniform(-.01, .01), YP + .062 + (i // 3) * .105, 1.10 + az.uniform(-.02, .02)); l = V(az.uniform(-.01, .01), 0, .19)
        tubo(p, c - l, c + l, .056, n.color("6b4a2e"), 9, False); 
        for k in (-1, 1): n.disco(p, c + l * k, Z * k, .056, .004, n.color("d2ab72"), 9)
    k = V(.52, YP + .13, 1.10); caja(p, k, (.20, .13, .17), "madera", .01)
    for i in range(6): b = k + V(-.12 + (i % 3) * .12, .13, -.07 + (i // 3) * .14); n.revolucion(p, b, Y, [(0, 0), (.032, 0), (.032, .11), (.012, .15), (.012, .185), (0, .185)], n.color("8e1f12" if i % 2 else "c9861c"), 10)
    for i in range(5):
        x = -.44 + i * .22; tubo(p, V(x, 1.93, n.zb), V(x, 1.83, n.zb), .005, "cromo", 5); caja(p, V(x, 1.74, n.zb), (.058, .095, .018), LADR, .014)
        for j in range(3): caja(p, V(x, 1.69 + j * .045, n.zb - .019), (.045, .006, .004), n.color("e6cfae"), .002, pasos=1)
    # chanchito dorado en el capó, en lugar de los cuernos
    c = n.c.punto_arriba(0, -2.12)[0]; q = n.R.capo; O = n.color("d8a52c")
    n.disco(q, c + Y * .012, Y, .10, .024, "cromo", 20); n.bola(q, c + V(0, .125, .02), .085, O, 14, 9, (.85, .85, 1.35)); n.bola(q, c + V(0, .15, -.105), .056, O, 12, 8); tubo(q, c + V(0, .145, -.13), c + V(0, .145, -.175), .026, O, 10)
    for s in (-1, 1):
        for z in (-.045, .085): tubo(q, c + V(s * .042, .10, z), c + V(s * .046, .02, z), .017, O, 8)
        n.revolucion(q, c + V(s * .035, .185, -.09), V(s * .5, 1, -.2), [(.022, 0), (0, .05)], O, 6)
    n.MARCAS[:] = [m for m in n.MARCAS if not m[0].startswith(("asiento_3", "asiento_4", "asiento_5"))]
    n.marca("chimenea", V(0, 2.52, 1.36), Y, Z)


derivar("camioneta", "fm_ahumadora", [
    ('colores("3d6b6e", "e2dac3")', 'colores("2b2a2b", "c9641e")'),
    ("КОЛХОЗ", "BOONE'S BBQ"), ("«ОБЕЩАНИЕ»", "COOKS AT 60 MPH"), ("УРОЖАЙ", "BRISKET"), ("КЛХ 19-30", "RIBS 4U"), ("V8-ISH", "HICKORY V8"),
    ("F = V(0, YP + .185, 1.13); caja(p, F, (.44, .185, .20), PAJA, .03)", "F = V(0, YP + .185, 1.13)"), ("for i in range(46):", "for i in range(0):"), ("for x in (-.24, .24): barrido(p, [F", "for x in (): barrido(p, [F"),
    ("\nh = V(.44, YP, 2.42)", "\nif 0: h = V(.44, YP, 2.42)"), ("for x in (-.13, .13): caja(p, h", "for x in (): caja(p, h"),
    ("\nrevolucion(p, g, Y, [(.085, 0)", "\nif 0: revolucion(p, g, Y, [(.085, 0)"), ("\nbola(p, g + Y * .245", "\nif 0: bola(p, g + Y * .245"),
    ("\na = c.punto_arriba(0, -2.12)", "\nif 0: a = c.punto_arriba(0, -2.12)"), ("\nfor s in (-1, 1): barrido(q, bezier3(a", "\nfor s in (): barrido(q, bezier3(a"),
], adornos)
