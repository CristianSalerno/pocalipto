"""3 · Rural: familiar larguísimo de los setenta, con madera pegada y portaequipajes lleno. Las vacaciones que salieron mal."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from extras_autos import *
empezar()
A = dict(
    cuerpo=dict(zf=-2.50, zr=2.58, ancho=.94, n=(7, 4, 15), hombro=[(-2.50, .80), (-1.4, .87), (-.6, .885), (1.2, .90), (2.58, .90)], bajo=[(-2.5, .30), (-1.8, .23), (1.8, .23), (2.58, .32)],
        perfil=[(0, .07), (.15, .02), (.45, 0), (.75, .006), (1, .035)], frente=[(0, .16), (.35, .05), (.6, .02), (1, 0)], cola=[(0, .10), (.4, .01), (1, .03)],
        ruedas=[(-1.60, .325, .375), (1.42, .325, .365)], aleta=.014, corona=.03, canto=.045, rf=(.18, .14), rr=(.14, .12), comba_f=.07, comba_r=.03,
        costilla=lambda z, y: .012 * math.exp(-((y - .80) / .025) ** 2), bulto=lambda x, z: .028 * math.exp(-(x / .20) ** 4) if z < -1.1 else 0),
    cabina=dict(n=(8, 4, 12), z_parabrisas=(-1.12, -.52), z_luneta=(2.50, 2.24), y_bajo=.85, techo=[(-.52, 1.36), (.3, 1.42), (1.4, 1.43), (2.24, 1.40)], ancho=(.855, .70), canto=.05, corona=.025, comba_f=.09, comba_r=.04, rf=(.14, .12), rr=(.12, .10)),
    rueda=dict(r=.32, ancho=.20, llanta="clasica", seg=22), trocha=.80,
    puertas=[(-.92, .22), (.22, 1.12)], ventana_fija=(1.06, 2.30), zocalo=.11,
    capo=(.785, -1.14, .80, .80), cola="porton", tapa_cola=(.52, .70, .60, .045), luneta=(.13, .07, .05),
    faros=[(circulo(.755, .655, .088, 26), dict(mat_marco="cromo", marco=.012)), (circulo(.545, .655, .088, 26), dict(mat_marco="cromo", marco=.012))],
    traseras=[(rect(.745, .50, .90, .84, .02), [(rect(.5, .60, 1, .66), "luz_atras"), (rect(.5, .74, 1, .85), "luz_giro")], dict(costillas=5, mat_marco="cromo", marco=.010, hasta=.24))],
    parrillas=[(rect(-.41, .565, .41, .745, .02), dict(tipo="malla", n=4, mat="cromo", fondo=.06, marco=.016, grosor=.004))],
    del_paragolpes=dict(y0=.38, y1=.53, z=-2.08, tipo="cromado", mat="cromo", sale=.035), tras_paragolpes=dict(y0=.34, y1=.48, z=2.10, tipo="cromado", mat="cromo", sale=.035),
    cadera=(.40, .57, .02), filas=[(.92, 3, "banco")], tablero=dict(tipo="clasico", mat="cuero", mat2="madera", relojes_=3), volante=dict(tipo="clasico", mat="cuero", r=.20, bocina_cromo=True), tela="cuero", tapiz_puerta="cuero", automatico=True,
    patente="DAD 1974", patente_y=(.45, .58), patente_sale=(.10, .010), manijas="cromada", mat_espejo="cromo", espejos="clasico", y_motor=.56, antena=False)
R = auto(A); print("== volante", R.volante, "oxido", R.capo.oxido)
MARCO = color("c79a5b"); VETA = color("4d3018"); Y0, Y1 = .36, .765
Z0, Z1 = -2.12, 2.34
en_costado(R, A, redondear([(Z0, .56), (Z0 + .10, .50), (-1.95, Y0), (Z1, Y0), (Z1, Y1), (Z0, Y1 - .02)], .03), MARCO, .007, .010)
en_costado(R, A, redondear([(Z0 + .04, .57), (Z0 + .13, .52), (-1.9, Y0 + .035), (Z1 - .035, Y0 + .035), (Z1 - .035, Y1 - .035), (Z0 + .04, Y1 - .053)], .02), "madera", .0085, .003)
for y in (.500, .630): en_costado(R, A, rect(Z0 + .10, y - .003, Z1 - .037, y + .003), VETA, .0098, .002)
menos_oxido()
c, k = R.c, R.k
# portón con la misma madera
P = lambda q: Prisma("z", q, 2.0, 3)
fuera = [P(rect(-.21, .50, .21, .66))]
c.panel(R.baul, MARCO, [P(rect(-.665, .545, .665, .80, .02))], fuera, corrido=.007, espesor=.010); c.panel(R.baul, "madera", [P(rect(-.635, .575, .635, .77, .012))], fuera, corrido=.0085, espesor=.003)
for y in (.672,): c.panel(R.baul, VETA, [P(rect(-.635, y - .003, .635, y + .003))], fuera, corrido=.0098, espesor=.002)
cartel(R.baul, c, "WANDERLUMBER", .36, .735, alto=.042, ancho_max=.46); calco(R.baul, c, "ARE WE THERE YET?", -.42, .735, ancho=.32, alto=.065, fondo="e8b018", letra="20242c")
# portaequipajes: rieles cromados sobre patas, travesaños, y encima las vacaciones enteras
rk = pieza("portaequipajes", V(0, k.techo(1.0), 1.0), oxido=-.1); zs = (.02, .72, 1.42, 2.02); H = .115
yt = lambda x, z: k.punto_arriba(x, z)[0].y
for s_ in (-1, 1):
    x = s_ * .60; r = [V(x, yt(x, z) + H, z) for z in zs]
    barrido(rk, codos([V(x, yt(x, zs[0]) + .02, zs[0] - .09)] + r + [V(x, yt(x, zs[-1]) + .02, zs[-1] + .07)], .05, 4), .012, "cromo", 6)
    for z in zs: y = yt(x, z); caja(rk, V(x, y + .006, z), (.022, .008, .035), "cromo", .005, pasos=1); tubo(rk, V(x, y, z), V(x, y + H, z), .009, "cromo", 6)
for z in zs: y = yt(.6, z); tubo(rk, V(-.60, y + .062, z), V(.60, y + .062, z), .009, "cromo", 8)
for i in range(5): x = -.42 + .21 * i; caja(rk, V(x, yt(.6, 1.0) + .074, 1.02), (.022, .005, 1.02), "madera", .002, pasos=1)
YB = yt(.6, 1.0) + .080
cg = pieza("carga_techo", V(0, YB, 1.0), oxido=-.1)
def valija(p, m, mat, gira=0):
    a = math.radians(gira); e = V(math.cos(a), 0, -math.sin(a)); f = V(math.sin(a), 0, math.cos(a)); q = p + Y * m[1]
    caja(cg, q, m, mat, .022, (e, Y, f), 2);
    for d in (-1, 1):
        caja(cg, q + e * d * m[0] * .55, (.014, m[1] + .003, m[2] + .003), "cuero", .004, (e, Y, f), 1); caja(cg, q + e * d * m[0] * .55 - f * (m[2] + .005), (.018, .014, .003), "cromo", .002, (e, Y, f), 1)
    w = q - f * m[2]; barrido(cg, bezier3(w - e * .06, w - e * .05 - f * .045, w + e * .05 - f * .045, w + e * .06, 6), .009, "cuero", 6)
valija(V(-.24, YB, .40), (.30, .085, .22), color("7a3b22"), 4); valija(V(.31, YB, .36), (.20, .11, .26), color("3f5f58"), -5); valija(V(-.22, YB + .172, .41), (.23, .06, .17), color("b89a5a"), -8)
# heladera, bolsa de dormir, reposera plegada y el flotador de pato
h = V(-.30, YB, 1.0); caja(cg, h + Y * .11, (.22, .11, .17), color("b83a2a"), .02); caja(cg, h + Y * .235, (.228, .022, .178), color("e8e6dc"), .014); barrido(cg, codos([h + V(-.235, .15, 0), h + V(-.235, .30, 0), h + V(.235, .30, 0), h + V(.235, .15, 0)], .04, 3), .009, color("e8e6dc"), 6)
for i, (y, z, col) in enumerate(((.09, 1.60, "4a6a3a"), (.09, 1.80, "c8761e"))):
    tubo(cg, V(-.44, YB + y, z), V(.36, YB + y, z), .092, color(col), 12)
    for s_ in (-1, 1): disco(cg, V(-.04 + s_ * .40, YB + y, z), X, .070, .012, "interior_negro", 14); disco(cg, V(-.04 + s_ * .24, YB + y, z), X, .096, .025, "cuero", 16)
PATO = color("f0c020"); o = V(.27, YB + .085, 1.06); barrido(cg, [o + V(math.cos(a) * .19, 0, math.sin(a) * .19) for a in [2 * math.pi * i / 18 for i in range(12)]], .080, PATO, 8, cerrado=True)
u = o + V(0, 0, -.20); barrido(cg, bezier(u, u + V(0, .14, -.02), u + V(0, .20, -.01), 5), .042, PATO, 10); bola(cg, u + V(0, .24, -.02), .070, PATO, 12, 6); caja(cg, u + V(0, .228, -.098), (.032, .012, .036), color("d8601a"), .010)
for s_ in (-1, 1): bola(cg, u + V(s_ * .048, .262, -.062), .013, "interior_negro", 8, 5)
# cañas de pescar y sogas
for i in range(2): tubo(cg, V(.50 + .035 * i, YB + .02, .02), V(.52 + .02 * i, YB + .05, 1.98), .008, "plastico", 6, r2=.003); disco(cg, V(.50 + .035 * i, YB + .05, .28), X, .03, .02, "metal", 12)
for z, alto in ((.34, .30), (.48, .30), (1.0, .262), (1.60, .188), (1.80, .188)):
    barrido(cg, codos([V(-.60, YB + .02, z), V(-.50, YB + alto * .92, z), V(-.05, YB + alto, z), V(.14 if z == 1.0 else .46, YB + (.17 if z == 1.0 else alto * .78), z), V(.60, YB + .02, z)], .06, 3), .006, color("c8b890"), 5)
terminar("rural")
