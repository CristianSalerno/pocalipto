"""Fort Mullet · El reparto de Darlene: carrito de golf rosa con su acopladito cargado de mercadería de Wholestock."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from derivado import derivar


def adornos(n):
    V, X, Y, Z = n.V, n.X, n.Y, n.Z; p, caja, tubo, texto = n.p, n.caja, n.tubo, n.mallar_texto
    ROSA, CREMA, CARTON, HIERRO = "pintura", n.color("f6ead6"), n.color("b98a55"), "metal_osc"
    zc, yp, W, L = 2.42, .46, .56, .62                      # centro, piso, medio ancho y medio largo del acoplado
    for l, s in (("i", -1), ("d", 1)):
        n.rueda("rueda_a" + l, (s * (W + .115), .235, zc + .06), r=.235, ancho=.15, lado=s, llanta="taza", r_llanta=.125, rayos=4, seg=20)
        z0 = zc + .06; import math                            # guardabarros rosa
        a = [[V(x, .235 + .285 * math.sin(t), z0 - .285 * math.cos(t)) for t in [math.pi * (i / 12) for i in range(13)]] for x in (s * (W + .01), s * (W + .215))]
        for q, c in ((0, ROSA), (.012, ROSA)):
            g = [[v + Y * q for v in f] for f in a]; n.loft(p, g if (s > 0) == (q > 0) else g[::-1], c, tapas=False, cerrado=False)
    tubo(p, V(-W - .10, .235, zc + .06), V(W + .10, .235, zc + .06), .026, HIERRO, 10)
    for s in (-1, 1): caja(p, V(s * .30, .345, zc + .06), (.03, .10, .05), HIERRO, .006)
    caja(p, V(0, yp - .035, zc), (W, .022, L), HIERRO, .008)
    for i in range(7): caja(p, V(-W + .08 + .16 * i, yp, zc), (.075, .014, L), "madera", .004, pasos=1)
    # lanza en V hasta el carrito, con su enganche y la cadena
    for s in (-1, 1): tubo(p, V(s * .34, yp - .05, zc - L + .04), V(0, .33, 1.50), .024, HIERRO, 8)
    tubo(p, V(0, .33, 1.56), V(0, .33, 1.20), .032, HIERRO, 10); n.bola(p, V(0, .365, 1.49), .038, "cromo", 12, 8)
    # barandas de tablas rosas y crema
    for s in (-1, 1):
        for z in (-L + .03, 0, L - .03): caja(p, V(s * (W - .02), yp + .20, zc + z), (.018, .20, .022), "madera", .004, pasos=1)
        for j, y in enumerate((.10, .23, .36)): caja(p, V(s * (W + .008), yp + y, zc), (.012, .052, L), CREMA if j == 1 else ROSA, .005, pasos=1)
        texto(p, "WHOLESTOCK", V(s * (W + .0215), yp + .23, zc), -Z * s, Y, .085, n.color("b3245f"), .003, ancho_max=1.05)
    for z, d in ((zc - L + .01, -1), (zc + L - .01, 1)):
        for j, y in enumerate((.10, .23)): caja(p, V(0, yp + y, z), (W - .03, .052, .012), CREMA if j else ROSA, .005, pasos=1)
    texto(p, "NO COUPONS", V(0, yp + .23, zc + L + .004), X, Y, .075, n.color("b3245f"), .003, ancho_max=.9)
    for s in (-1, 1): caja(p, V(s * .44, yp - .035, zc + L + .012), (.05, .024, .010), "luz_trasera", .004)
    # la mercadería: cajas, bolsas de papas, una heladerita y rollos
    c0 = yp + .016
    for x, z, m, col in ((-.30, -.36, (.20, .17, .19), CARTON), (.16, -.38, (.22, .13, .18), n.color("a97b48")), (-.32, .06, (.18, .13, .18), n.color("a97b48")), (.15, -.38 + .02, (.17, .10, .15), None)):
        y = c0 + m[1] + (.262 if col is None else 0); c = V(x, y, zc + z); caja(p, c, m, col or CARTON, .008)
        caja(p, c + Y * (m[1] + .001), (.022, .0015, m[2] - .006), n.color("d9c9a0"), 0.0005, pasos=1)
        texto(p, "BULK", c + V(0, -.01, -m[2] - .001), -X, Y, .07, n.color("4a2f1c"), .002, ancho_max=m[0] * 1.5)
    h = V(.24, c0 + .15, zc + .14); caja(p, h, (.22, .15, .15), n.color("d8342c"), .02); caja(p, h + Y * .175, (.225, .028, .155), CREMA, .014); texto(p, "ICE. PROBABLY.", h + V(0, 0, .152), X, Y, .055, CREMA, .003, ancho_max=.36)
    for i, (x, z) in enumerate(((-.36, .42), (-.12, .44), (.12, .46), (.36, .45))):
        n.bola(p, V(x, c0 + .13, zc + z), .125, n.color(("e9b93a", "c9402e", "efe6d2", "e9b93a")[i]), 12, 8, (.92, 1.05, .72)); caja(p, V(x, c0 + .265, zc + z), (.075, .022, .012), n.color("efe6d2"), .004, pasos=1)
    # lazo rosa fuerte y luces de feria en el techo del carrito
    for s in (-1, 1): n.bola(p, V(s * .085, .62, -1.37), .062, n.color("d02a72"), 12, 7, (1.25, .85, .5))
    n.bola(p, V(0, .62, -1.38), .032, n.color("8f1a4c"), 10, 6)


derivar("golf", "fm_golf", [
    ('tono("pintura", "e9e2cc"); tono("pintura2", "1f6b45")', 'tono("pintura", "e88fb4"); tono("pintura2", "f6ead6")'),
    ('"9½"', '"D"'), ("HOLE IN ONE (OF THEM)", "NO LINES. NO COUPONS."), ("BOGEY BUGGY", "HONEY EXPRESS"), ("LAST CLUB STANDING", "WE DELIVER, SUGAR"), ("PAR 4", "HONEY 1"),
], adornos)
