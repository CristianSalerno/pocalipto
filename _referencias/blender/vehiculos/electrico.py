"""6 · Eléctrico: sedán moderno, redondo como jabón usado, con un televisor en el tablero."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from extras_autos import *
empezar()
PARASOL[:] = [.045, .10]
A = dict(
    cuerpo=dict(zf=-2.26, zr=2.38, ancho=.92, n=(10, 5, 20), hombro=[(-2.26, .665), (-1.9, .765), (-1.4, .855), (-.8, .91), (0, .945), (1.4, .985), (2.38, 1.00)], bajo=[(-2.26, .24), (-1.8, .19), (1.8, .19), (2.38, .30)],
        perfil=[(0, .10), (.12, .04), (.45, 0), (.75, .015), (1, .075)], frente=[(0, .18), (.25, .05), (.5, 0), (.8, .025), (1, .08)], cola=[(0, .14), (.35, .05), (.8, 0), (1, .01)],
        ruedas=[(-1.45, .34, .385), (1.45, .34, .385)], aleta=.026, corona=.055, canto=.075, rf=(.52, .50), rr=(.42, .32), comba_f=.14, comba_r=.08,
        costilla=lambda z, y: -.020 * math.exp(-((y - .42) / .07) ** 2)),
    cabina=dict(z_parabrisas=(-1.38, -.30), z_luneta=(2.02, .98), y_bajo=.86, techo=[(-.30, 1.375), (.15, 1.43), (.6, 1.425), (.98, 1.365)], n=(10, 5, 14), suave=True, ancho=(.82, .60), canto=.065, corona=.010, comba_f=.14, comba_r=.10, curva_parabrisas=.06, curva_luneta=.07, panza=.03),
    rueda=dict(seg=22, r=.335, ancho=.22, llanta="aleacion_doble", rayos=5, r_llanta=.235), trocha=.785,
    puertas=[(-.86, .30), (.30, 1.10)], ventana_fija=(1.02, 1.62), zocalo=.12,
    hueco=(-1.10, 1.46, .74), capo=(.70, -1.40, .60, .74), cola="baul", tapa_cola=(.83, .66, 1.98), luneta=(.15, .12, .05),
    faros=[(redondear([(.44, .555), (.80, .575), (.885, .625), (.885, .665), (.76, .650), (.44, .590)], .010), dict(focos=3, hondo=.03, hasta=.62))],
    traseras=[(redondear([(.40, .80), (.92, .76), (.92, .87), (.40, .845)], .012), [(rect(.80, .7, 1, .9), "luz_giro")], dict())],
    parrillas=[(rect(-.40, .29, .40, .36, .02), dict(tipo="h", n=1, fondo=.04))],
    del_paragolpes=dict(y0=.22, y1=.50, z=-1.86, mat="pintura", sale=.004, espesor=.03, fuera=[rect(-.40, .29, .40, .36, .02)]), tras_paragolpes=dict(y0=.24, y1=.60, z=1.90, mat="pintura", sale=.004, espesor=.03, franja=(.25, .36, "plastico")),
    cadera=(.37, .56, .04), filas=[(.92, 3, "banco")], tablero=dict(tipo="moderno", mat="plastico", fondo=.86), tela="techo_dentro", tapiz_puerta="techo_dentro", automatico=True, sin_palanca=True, motor="electrico", y_motor=.42, piso_atras=.40, manivela=False,
    patente="N0 GAS", patente_y=(.43, .68), patente_sale=(.004, .004), patente_en="carroceria", tapa_tanque=False, manijas="moderna", mat_manija="cromo", antena=False, espejo_y=.02)
R = auto(A); print("== volante", R.volante, "oxido", R.capo.oxido)
enchufe(R, 1.47, .83)
menos_oxido()
c, k = R.c, R.k; it = R.i
F = lambda q: Prisma("z", q, -3, -1.6); B_ = lambda q: Prisma("z", q, 1.7, 3)
# techo de vidrio oscuro (panel pegado: por dentro sigue el tapizado) y barra roja entera atrás
k.panel(R.p, "interior_negro", [Prisma("y", redondear([(-.50, -.20), (.50, -.20), (.50, .90), (-.50, .90)], .08, 4), 1.2, 3)], corrido=.003, espesor=.005)
c.panel(R.baul, "luz_trasera", [B_(rect(-.655, .832, .655, .846, .004, 2))], corrido=.004, espesor=.008)
cartel(R.baul, c, "SOAP", -.34, .775, alto=.050, ancho_max=.26); cartel(R.baul, c, "ZERO FUN", .36, .775, alto=.034, ancho_max=.26); calco(R.p, c, "HONK IF YOU HEAR ME", .42, .665, ancho=.27, alto=.055, fondo="e8e6dc", letra="2050a0")
p, n = c.punto_frente(0, .60); disco(R.p, p + n * .003, n, .040, .008, "cromo", 26, r_int=.033); rayo(R.p, p + n * .004, -X, Y, .026, "cromo", .006)
# el televisor: marco finito, mapa, batería al 1 % y un aviso
ch = Vector(A["cadera"][:1] + (0, 0)); T = V(.06, c.hombro(-1.38) + .035 + .055, A["cadera"][2] - .56 + .012)
nn = V(-.12, .16, 1).normalized(); ea = Y.cross(nn).normalized(); eb = nn.cross(ea).normalized(); W, H = .235, .135
extruir(it, rect(-W, -H, W, H, .014), T, ea, eb, .016, "plastico", .003); extruir(it, rect(-W + .008, -H + .008, W - .008, H - .008, .010), T + nn * .0085, ea, eb, .001, color("0c1824"))
t = lambda a, b: T + nn * .0098 + ea * a + eb * b
extruir(it, rect(-W + .016, -H + .016, .045, H - .016, .006), t(0, 0), ea, eb, .0008, color("16324a"))
for q in ([(-.20, -.10), (-.12, -.02), (-.13, .05), (-.02, .10)], [(-.21, .04), (-.13, .05)], [(-.12, -.02), (.03, -.05)], [(-.05, -.11), (-.045, -.035), (.02, .06)]): barrido(it, [t(a, b) for a, b in q], .0022, color("5a86a0"), 4)
barrido(it, [t(a, b) for a, b in ((-.20, -.10), (-.12, -.02), (-.045, -.035))], .0032, "relojes", 4); disco(it, t(-.045, -.035), nn, .008, .002, color("d8301a"), 12)
mallar_texto(it, "1%", t(.135, .055), ea, eb, .070, color("d8301a"), .001); extruir(it, rect(.075, -.018, .195, .008, .004), t(0, 0), ea, eb, .0008, "plastico_claro"); extruir(it, rect(.079, -.014, .084, .004), t(0, 0) + nn * .001, ea, eb, .0008, color("d8301a"))
mallar_texto(it, "PLEASE WALK", t(.135, -.050), ea, eb, .024, "relojes", .001, ancho_max=.13); mallar_texto(it, "UPDATE 97 OF 98", t(.135, -.088), ea, eb, .016, "plastico_claro", .001, ancho_max=.13)
terminar("electrico")
