"""Tráiler para lanchas con cama que bascula: el Dry Dock 1."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from grandes import *
empezar(); pintar("2f5f86", "e6d9ae")
import letras_rusas; letras_rusas.instalar(globals())
P1, P2, FE, ME, MA = "pintura", "pintura2", "metal_osc", "metal", "madera"
R, YR, XR = .33, .37, .98                                    # rueda, larguero, trocha
YA, ZL = .465, -3.60                                         # gancho
p = pieza("carroceria", oxido=.35); lu = pieza("luces")
# ---------------------------------------------------------------- chasis fijo: largueros, travesaños y lanza
for s in (-1, 1):
    caja(p, V(s * .62, YR, .20), (.030, .050, 1.22), P1, .008, pasos=1)
    cano(p, [V(s * .62, YR, -.95), V(s * .58, YR, -1.35), V(s * .05, YR + .02, ZL + .52), V(s * .05, YA, ZL + .26)], .036, P1, .18, 9)
for z in (-.92, .62, 1.38): caja(p, V(0, YR - .03, z), (.62, .028, .028), P1, .006, pasos=1)
tubo(p, V(-.68, .42, 1.25), V(.68, .42, 1.25), .024, ME, 12)  # eje de la báscula
for s in (-1, 1): caja(p, V(s * .655, .40, 1.25), (.010, .075, .085), P1, .006, pasos=1)
# eje, elásticos, ruedas y guardabarros
tubo(p, V(-XR + .10, R, 0), V(XR - .10, R, 0), .034, FE, 12)
for s, l in ((1, "d"), (-1, "i")):
    for k in range(3): barrido(p, bezier(V(s * .72, .43, -.40 + .10 * k), V(s * .72, .27 - .022 * k + .04 * k, 0), V(s * .72, .43, .40 - .10 * k), 7), .028, FE, 4, ovalo=(1, .30), giro_ref=X)
    for z in (-.40, .40): caja(p, V(s * .68, .42, z), (.075, .022, .028), P1, .005, pasos=1)
    caja(p, V(s * .72, R, 0), (.045, .045, .055), FE, .008, pasos=1)
    rueda_v("rueda_t" + l, (s * XR, R, 0), R, .19, s, .17, P2, 14, .020, 24, bulones=5)
    arco = [V(s * XR, R + .40 * math.sin(t), .43 * math.cos(t)) for t in [math.radians(12 + 156 * i / 12) for i in range(13)]]
    for a, b in zip(arco, arco[1:]):                         # chapa curva, del lado de afuera y del de adentro
        w = X * .125; n = X.cross(b - a).normalized() * .008
        for o, inv in ((n, False), (-n, True)):
            q = [a - w + o, a + w + o, b + w + o, b - w + o]; q = q[::-1] if inv == (n.dot(a - V(s * XR, R, 0)) > 0) else q
            p.cara([p.vert(v) for v in q], P1)
    for o in (-.125, .125): barrido(p, [a + X * o for a in arco], .009, P1, 6)
    tubo(p, V(s * .62, .40, 0), V(s * (XR - .12), R + .395, 0), .016, FE, 7)
    caja(p, V(s * XR, .27, .46), (.11, .11, .006), "goma", .003, pasos=1)
# ojal, cadena, manguera y pata de apoyo
caja(p, V(0, YA, ZL + .22), (.060, .042, .15), P1, .012, pasos=1); tubo(p, V(0, YA, ZL + .10), V(0, YA, ZL + .04), .026, ME, 9)
barrido(p, [V(.055 * math.cos(t), YA, ZL + .055 * math.sin(t)) for t in [2 * math.pi * i / 16 for i in range(16)]], .017, ME, 7, cerrado=True)
marca("acople", V(0, YA, ZL), -Z)
barrido(p, bezier(V(.06, .46, ZL + .34), V(.17, .14, ZL + .24), V(.05, YA - .03, ZL + .07), 9), .008, ME, 5)
c = V(.15, 0, ZL + .42); caja(p, V(.10, .46, c.z), (.09, .035, .05), P1, .006, pasos=1); tubo(p, c + Y * .30, c + Y * .86, .032, P2, 12)
pt = pieza("pata", c + Y * .30, oxido=.35); tubo(pt, c + Y * .05, c + Y * .60, .022, ME, 9); tubo(pt, c + V(-.035, .075, 0), c + V(.035, .075, 0), .075, "goma", 16)
tubo(p, c + Y * .86, c + Y * .92, .013, ME, 7); tubo(p, c + Y * .92, c + V(.12, .92, 0), .010, ME, 7); tubo(p, c + V(.12, .91, 0), c + V(.12, 1.0, 0), .015, "goma", 8)
# caja de herramientas, del otro lado de la lanza
c = V(-.27, .52, ZL + 1.02); caja(p, c, (.17, .10, .24), FE, .012, pasos=1); caja(p, c + Y * .105, (.18, .012, .25), P2, .006, pasos=1); bloque(p, c + V(-.172, .05, 0), (.005, .03, .03), ME)
mallar_texto(p, "LIFE JACKET (1)", c + V(-.1715, -.03, 0), Z, Y, .06, P2, .002, ancho_max=.40)
# luces en postes, patente
for s, l in ((1, "d"), (-1, "i")):
    cano(p, [V(s * .62, YR, 1.36), V(s * .92, YR, 1.36), V(s * .92, .60, 1.36)], .018, P1, .06, 8)
    c = V(s * .92, .66, 1.36); caja(p, c, (.12, .055, .03), FE, .010, pasos=1); g = pieza("lente_t" + l, c); luz(g, c + V(s * .055, 0, .032), Z, .042, "luz_trasera"); luz(lu, c + V(-s * .055, 0, .032), Z, .036, "luz_giro")
    luz(lu, V(s * .652, YR, -.80), X * s, .022, "luz_giro")
    mallar_texto(p, "DRY DOCK No. 1", V(s * .652, YR, -.35), V(0, 0, -s), Y, .070, P2, .002, ancho_max=.62)
chapita(p, V(-.36, .30, 1.42), Z, "СУХ 00-01", .28, .09); bloque(p, V(-.36, .32, 1.405), (.15, .06, .006), FE)
# ---------------------------------------------------------------- cama: bascula sobre el eje de atrás
k = pieza("cama", V(0, .42, 1.25), oxido=.35)
for s in (-1, 1):
    cano(k, [V(s * .44, .44, 1.88), V(s * .44, .44, -1.35), V(s * .035, .455, -2.45), V(s * .035, .455, -3.00)], .030, P2, .18, 9)
    # patines con alfombra, inclinados como la panza del casco
    v0 = len(k.v); caja(k, V(s * .40, .655, .10), (.075, .020, 1.60), MA, .006, pasos=1); caja(k, V(s * .40, .682, .10), (.080, .010, 1.62), color("6a3a34"), .005, pasos=1)
    k.mover(v0, giro(V(s * .40, .655, .10), Z, s * 17))
    for z in (-1.25, -.2, .85, 1.55): tubo(k, V(s * .42, .46, z), V(s * .40, .635, z), .018, ME, 8)
    # guías altas: se ven aunque el tráiler esté bajo el agua
    cano(k, [V(s * .44, .44, 1.70), V(s * 1.12, .44, 1.70), V(s * 1.12, 1.55, 1.70)], .018, ME, .08, 9); tubo(k, V(s * 1.12, .95, 1.70), V(s * 1.12, 1.56, 1.70), .036, P2, 12)
    tubo(k, V(s * 1.12, 1.40, 1.70), V(s * 1.12, 1.50, 1.70), .0375, color("8e3524"), 12)
for z in (1.86, 1.0, .05, -.9): tubo(k, V(-.44, .44, z), V(.44, .44, z), .020, P2, 9)
for z in (1.86, 1.0, .05, -.9, -1.75):                         # rodillos de goma para la quilla
    tubo(k, V(-.17, .475, z), V(.17, .475, z), .012, ME, 8)
    revolucion(k, V(-.13, .475, z), X, [(0, 0), (.050, 0), (.050, .03), (.030, .13), (.050, .23), (.050, .26), (0, .26)], "goma", 14)
# poste del malacate con su rueda, cable y tope de proa
caja(k, V(0, .92, -3.00), (.040, .47, .035), P2, .008, pasos=1); barrido(k, [V(0, .50, -2.50), V(0, .92, -2.97)], .020, P2, 8)
c = V(0, 1.24, -3.08); tubo(k, c - X * .09, c + X * .09, .055, color("b8a070"), 14)
for s in (-1, 1): disco(k, c + X * s * .095, X * s, .085, .008, ME, 18)
tubo(k, c + X * .10, c + X * .17, .012, ME, 8); tubo(k, c + X * .165, c + V(.165, -.20, .04), .010, ME, 7); tubo(k, c + V(.165, -.20, .04), c + V(.27, -.20, .04), .016, "goma", 9)
tubo(k, V(-.09, 1.42, -2.965), V(.09, 1.42, -2.965), .045, "goma", 14)
barrido(k, bezier(c + V(0, .05, .02), V(0, 1.30, -2.96), V(0, 1.12, -2.90), 6), .006, ME, 5)
# pistón que la levanta
tubo(p, V(0, .30, -.92), V(0, .36, -.55), .034, FE, 10)
for i, (x, y, z, dx) in enumerate(((-1.45, .3, 0, 1), (1.45, .3, 0, -1), (-.45, .3, 2.2, 0), (.45, .3, 2.2, 0)), 1): marca("trepar_%d" % i, V(x, y, z), V(dx, 0, 0) if dx else V(0, 0, -1))
terminar("trailer")
