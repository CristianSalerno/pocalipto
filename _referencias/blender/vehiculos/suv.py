"""4 · SUV eléctrico: alto, musculoso y carísimo. Cara cerrada: no hay radiador que mostrar."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from extras_autos import *
empezar()
A = dict(
    cuerpo=dict(zf=-2.26, zr=2.30, ancho=.975, hombro=[(-2.26, 1.09), (-1.8, 1.145), (-.9, 1.18), (0, 1.19), (2.30, 1.22)], bajo=[(-2.26, .44), (-1.8, .36), (1.8, .36), (2.30, .46)],
        perfil=[(0, .07), (.12, .025), (.45, .0), (.8, .006), (1, .035)], frente=[(0, .16), (.25, .05), (.45, 0), (.8, .0), (1, .035)], cola=[(0, .14), (.3, .03), (.55, 0), (1, .03)],
        ruedas=[(-1.42, .415, .475), (1.45, .415, .475)], aleta=.026, corona=.045, canto=.055, rf=(.24, .18), rr=(.20, .16), comba_f=.07, comba_r=.04, n=(10, 5, 21),
        costilla=lambda z, y: -.018 * math.exp(-((y - .70 - .02 * z) / .10) ** 2),
        bulto=lambda x, z: .020 * (1 / (1 + math.exp((abs(x) - .52) / .025))) * max(0, min(1, (-.95 - z) / .2)) * max(0, min(1, (z + 2.2) / .4))),
    cabina=dict(n=(10, 5, 16), z_parabrisas=(-1.10, -.50), z_luneta=(2.22, 2.00), y_bajo=1.13, techo=[(-.50, 1.765), (.2, 1.82), (1.2, 1.82), (2.00, 1.79)], ancho=(.885, .75), canto=.05, corona=.025, rf=(.14, .12), rr=(.14, .12)),
    rueda=dict(r=.405, ancho=.26, llanta="aleacion", rayos=6, r_llanta=.27, seg=24), trocha=.80,
    puertas=[(-.86, .32), (.32, 1.20)], ventana_fija=(1.14, 2.05), zocalo=.14, ventana=(.045, .04, .035, .025),
    capo=(1.035, -1.12, .78, .80), cola="porton", tapa_cola=(.74, .74, .62, .035), luneta=(.13, .10, .08), piso=.56,
    faros=[(redondear([(.50, .90), (.86, .90), (.86, .975), (.50, .975)], .018), dict(focos=3, hondo=.045, hasta=.30))],
    traseras=[(rect(.775, .86, .97, 1.13, .02), [(rect(.775, .86, 1, .925), "luz_giro"), (rect(.775, .925, 1, .965), "luz_atras")], dict(hasta=.20))],
    parrillas=[(rect(-.46, .53, .46, .64, .03), dict(tipo="malla", n=2, fondo=.04))],
    del_paragolpes=dict(y0=.44, y1=.73, z=-1.84, mat="plastico", sale=.02, fuera=[rect(-.46, .53, .46, .64, .03)], franja=(.455, .505, "aluminio")),
    tras_paragolpes=dict(y0=.46, y1=.73, z=1.88, mat="plastico", sale=.02, franja=(.475, .525, "aluminio")),
    cadera=(.41, .94, .04), filas=[(1.0, 3, "banco")], tablero=dict(tipo="moderno", fondo=.60), volante=dict(tipo=3, centro=(-.41, 1.215, -.33)), tela="tela", automatico=True, motor="electrico", y_motor=.84, manivela=False,
    patente="GR33D", patente_y=(.68, .80), tapa_tanque=False, marco_puerta="plastico", espejo_tam=(.11, .08), pintura_techo="plastico", antena=False, sin_palanca=True, mat_espejo="plastico")
R = auto(A); print("== volante", R.volante, "oxido", R.capo.oxido)
borde_ruedas(R, A, .06, "plastico", .012, .010)
en_costado(R, A, rect(-1.0, .32, 1.0, .545), "plastico", .010, .02)
enchufe(R, 1.56, 1.02)
menos_oxido()
c, k = R.c, R.k; pz = R.p
# cara cerrada: placa lisa negra entre los faros, con tira de luz y el rayito
F = lambda q: Prisma("z", q, -3, -1.9); B_ = lambda q: Prisma("z", q, 1.9, 3)
c.panel(pz, "interior_negro", [F(rect(-.49, .895, .49, .98, .012))], corrido=.003, espesor=.008); c.panel(R.l, "luz_delantera", [F(rect(-.47, .955, -.075, .967, .004, 2))], corrido=.0055, espesor=.004); c.panel(R.l, "luz_delantera", [F(rect(.075, .955, .47, .967, .004, 2))], corrido=.0055, espesor=.004)
p, n = c.punto_frente(0, .937); disco(pz, p + n * .005, n, .050, .010, "cromo", 28, r_int=.042); rayo(pz, p + n * .006, X * -1, Y, .032, "cromo", .006)
for s in (-1, 1): moldura_v = c.panel(pz, "plastico", [F(rect(s * .62 - .10, .79, s * .62 + .10, .83, .012))], corrido=.002, espesor=.006)
# atrás: tira roja de lado a lado, nombre y sermón
c.panel(R.baul, "luz_trasera", [B_(rect(-.725, 1.085, .725, 1.112, .006, 2))], corrido=.004, espesor=.008)
cartel(R.baul, c, "SMUGG", -.44, 1.02, alto=.055, ancho_max=.32); cartel(R.baul, c, "AWD ELECTRIC", .46, 1.02, alto=.032, ancho_max=.3)
calco(R.baul, c, "MY OTHER CAR IS A PLANET", -.44, .81, ancho=.34, alto=.06, fondo="4a7a4a", letra="e8e6dc")
q = R.vidrios["vidrio_luneta"]
# alerón, barras de techo y zócalo para subir
bt = pieza("barras_estribos", V(0, 1.0, 0), oxido=-.35)
yt = lambda x, z: k.punto_arriba(x, z)[0].y
al = R.baul; loft(al, [[V(x, yt(x * .98, 1.93) + .004 - .02 * (abs(x) / .64) ** 4, 1.95), V(x, yt(x * .98, 1.93) + .012 - .02 * (abs(x) / .64) ** 4, 1.97), V(x, 1.812 - .02 * (abs(x) / .64) ** 4, 2.20 - .05 * (abs(x) / .64) ** 2), V(x, 1.795 - .02 * (abs(x) / .64) ** 4, 2.20 - .05 * (abs(x) / .64) ** 2), V(x, 1.755 - .02 * (abs(x) / .64) ** 4, 2.02)] for x in [-.64 + 1.28 * i / 12 for i in range(13)]], "pintura")
caja(R.l, V(0, 1.803, 2.205), (.16, .007, .004), "luz_trasera", .002, pasos=1)
for s in (-1, 1):
    x = s * .645; zz = [-.05 + 1.75 * i / 8 for i in range(9)]
    barrido(bt, [V(x, yt(x, zz[0] - .06) + .004, zz[0] - .08)] + [V(x, yt(x, z) + .058, z) for z in zz] + [V(x, yt(x, zz[-1] + .06) + .004, zz[-1] + .08)], .016, "aluminio", 8, ovalo=(1, .8))
    for z in (zz[0], zz[4], zz[8]): caja(pz, V(x, yt(x, z) + .025, z), (.013, .032, .045), "plastico", .008, pasos=1)
    barrido(bt, [V(s * .99, .375, -.82), V(s * 1.02, .375, -.76), V(s * 1.02, .375, .82), V(s * .99, .375, .88)], .038, "aluminio", 8, ovalo=(1, .45), giro_ref=X)
    for z in (-.6, .0, .66): tubo(pz, V(s * .84, .40, z), V(s * 1.0, .375, z), .014, "metal_osc", 6)
terminar("suv")
