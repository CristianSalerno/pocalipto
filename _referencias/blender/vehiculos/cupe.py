"""5 · Cupé: deportivo viejo de dos puertas, bajo, ancho y con más capó que cerebro."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from extras_autos import *
empezar()
PARASOL[:] = [.045, .10]
A = dict(
    cuerpo=dict(zf=-2.42, zr=2.16, ancho=.95, hombro=[(-2.42, .66), (-1.9, .745), (-1.35, .79), (-.5, .775), (.4, .775), (1.25, .865), (1.8, .86), (2.16, .83)], bajo=[(-2.42, .26), (-1.9, .17), (1.7, .17), (2.16, .30)],
        perfil=[(0, .09), (.15, .035), (.5, 0), (.75, .012), (1, .06)], frente=[(0, .22), (.35, .09), (.7, .01), (1, 0)], cola=[(0, .16), (.4, .05), (.8, 0), (1, .01)],
        ruedas=[(-1.45, .325, .372), (1.25, .335, .388)], aleta=.028, n=(12, 6, 32), corona=.035, canto=.065, rf=(.24, .16), rr=(.22, .16), comba_f=.10, comba_r=.05,
        costilla=lambda z, y: -.016 * math.exp(-((y - .47) / .08) ** 2)),
    cabina=dict(z_parabrisas=(-.62, .06), z_luneta=(1.86, .82), y_bajo=.74, techo=[(.06, 1.205), (.4, 1.235), (.82, 1.20)], n=(12, 5, 18), suave=True, ancho=(.83, .63), canto=.055, corona=.012, comba_f=.11, comba_r=.08),
    rueda=dict(r=.32, ancho=.24, llanta="aleacion", rayos=5), rueda_tras=dict(r=.33, ancho=.28), trocha=.80,
    puertas=[(-.46, .74)], ventana_fija=(.72, 1.20), zocalo=.10, piso=.24,
    capo=(.655, -.66, .72, .74), cola="baul", tapa_cola=(.80, .66, 1.80), luneta=(.13, .10, .06),
    faros=[(circulo(.71, .575, .080, 26), dict(mat_marco="cromo", marco=.010)), (circulo(.52, .575, .080, 26), dict(mat_marco="cromo", marco=.010))],
    traseras=[(circulo(.74, .66, .082, 26), [], dict(mat_marco="cromo", marco=.012)), (circulo(.53, .66, .082, 26), [(circulo(.53, .66, .032, 16), "luz_atras")], dict(mat_marco="cromo", marco=.012))],
    parrillas=[(rect(-.41, .49, .41, .645, .03), dict(tipo="h", n=5, fondo=.07, mat="plastico", mat_marco="cromo", grosor=.005))],
    del_paragolpes=dict(y0=.355, y1=.455, z=-2.12, tipo="cromado", mat="cromo", sale=.012), tras_paragolpes=dict(y0=.41, y1=.51, z=1.86, tipo="cromado", mat="cromo", sale=.012),
    hueco=(-.42, 1.30, .74), cadera=(.38, .375, .50), asiento=dict(inclinado=22, laterales=.6), filas=[], tablero=dict(tipo="clasico", mat="plastico", relojes_=3), volante=dict(tipo=3, mat="cuero", r=.175), tela="cuero", tapiz_puerta="cuero",
    sin_palanca=False, patente="2FAST2D", patente_y=(None, .50), tanque_y=.03, tanque_z=.10, patente_en="paragolpes_tras", patente_sale=(.1, .07), manijas="cromada", mat_espejo="pintura", espejos="clasico", y_motor=.48, antena=False)
R = auto(A); print("== volante", R.volante, "oxido", R.capo.oxido)
menos_oxido()
R.A = A; c, k = R.c, R.k
for s in (-1, 1): franja(R, *sorted((s * .055, s * .235)))
# toma de aire en el capó: boca adelante, lomo que muere hacia atrás
q = R.capo; pc = lambda x, z: c.punto_arriba(x, z)[0].y
secs = []
for z, w, h in ((-1.62, .200, .085), (-1.50, .205, .094), (-1.30, .200, .085), (-1.10, .185, .058), (-.92, .165, .020), (-.84, .150, .002)):
    secs.append([V(a * w, pc(a * w, z) - .004 + max(.004, h * b), z) for a, b in ((1.12, 0), (1.03, .45), (.95, .80), (.80, .97), (.4, 1.02), (0, 1.03), (-.4, 1.02), (-.80, .97), (-.95, .80), (-1.03, .45), (-1.12, 0))])
loft(q, secs, "pintura", tapas=False, cerrado=False)
b = secs[0]; m = sum(b, Vector()) / len(b); den = [m + (v - m) * .86 + V(0, .002, 0) for v in b]
loft(q, [b, den], "cromo", tapas=False); loft(q, [den, [v + V(0, -.006, .10) for v in den]], "interior_negro", tapas=False); q.cara([q.vert(v + V(0, -.006, .10)) for v in den], "interior_negro"); q.cara([q.vert(v + V(0, -.006, .10)) for v in reversed(den)], "interior_negro")
for i in range(3): x = -.10 + .10 * i; caja(q, V(x, pc(x, -1.6) + .040, -1.595), (.004, .034, .008), "cromo", .002, pasos=1)
# trabas del capó, rejillas detrás de la rueda, escapes y cola de pato
for s in (-1, 1):
    p, n = c.punto_arriba(s * .50, -2.18); disco(q, p + n * .003, n, .024, .006, "cromo", 16, bisel=.002); tubo(q, p, p + n * .022, .005, "cromo", 6); tubo(q, p + n * .016 - X * .018, p + n * .016 + X * .018, .0025, "cromo", 5)
    for i in range(4): en = -.92 + .055 * i; c.panel(R.p, "interior_negro", [Prisma("x", [(en, .50), (en + .022, .50), (en + .052, .64), (en + .030, .64)], *((0, 3) if s > 0 else (-3, 0)))], corrido=.002, espesor=.004)
    for d in (0, .085): x = s * (.40 + d); z = 2.13; revolucion(R.p, V(x, .235, z), Z, [(.030, -.45), (.030, -.06), (.038, -.02), (.038, .035), (.032, .035), (.030, -.05), (0, -.05)], "cromo", 16)
    cartel_lado(R.p, c, "MIDLIFE V8", -1.98, .60, s, .035, ancho_max=.22)
xs = [-.72 + 1.44 * i / 12 for i in range(13)]; yb = lambda x: c.punto_arriba(x, 2.02)[0].y
loft(R.baul, [[V(x, c.punto_arriba(x, 1.90)[0].y - .002, 1.90), V(x, yb(x) + .040 * (1 - (abs(x) / .76) ** 6), 2.075), V(x, yb(x) + .032 * (1 - (abs(x) / .76) ** 6), 2.095), V(x, c.punto_arriba(x, 2.06)[0].y - .004, 2.06)] for x in xs], "pintura")
cartel(R.baul, c, "CRISIS", 0, .735, alto=.060, ancho_max=.36)
# detrás de los asientos: rueda de auxilio, bidón de óxido nitroso y palos de golf no, pesa de gimnasio sin usar
it = R.i; yy = A["piso"] + .13; caja(it, V(0, yy + .16, 1.10), (.60, .012, .30), "alfombra", .004, pasos=1)
o = V(.26, yy + .25, 1.10); tubo(it, o - X * .18, o + X * .16, .068, color("2a5a9c"), 18); bola(it, o - X * .18, .068, color("2a5a9c"), 16, 8, (.6, 1, 1)); tubo(it, o - X * .21, o - X * .27, .018, "metal", 10); disco(it, o - X * .25 + Y * .025, Y, .024, .012, color("b83a2a"), 14)
mallar_texto(it, "NOPE", o + V(0, .0685, 0), X, -Z, .06, color("e8e6dc"), .002)
d = V(-.30, yy + .222, 1.08); tubo(it, d - X * .15, d + X * .15, .014, "cromo", 8)
for s in (-1, 1): disco(it, d + X * s * .12, X, .056, .05, "metal_osc", 16, bisel=.006)
terminar("cupe")
