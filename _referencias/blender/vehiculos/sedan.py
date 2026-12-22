"""2 · Sedán: el cuadrado de los ochenta, con baúl y cromados. El auto del contador."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from extras_autos import *
empezar()
VINILO = color("2b2420")
A = dict(
    cuerpo=dict(zf=-2.30, zr=2.36, ancho=.885, hombro=[(-2.30, .845), (-1.0, .905), (0, .925), (1.6, .955), (2.36, .945)], bajo=[(-2.3, .27), (-1.7, .22), (1.7, .22), (2.36, .30)],
        perfil=[(0, .045), (.12, .012), (.45, 0), (.70, .004), (.74, .012), (1, .028)], frente=[(0, .12), (.3, .06), (.55, .035), (1, 0)], cola=[(0, .12), (.35, .03), (.6, .01), (1, .02)],
        ruedas=[(-1.42, .315, .365), (1.36, .315, .365)], aleta=.008, corona=.022, canto=.032, rf=(.13, .11), rr=(.13, .11), comba_f=.05, comba_r=.03,
        n=(10, 5, 22), bulto=lambda x, z: .012 * math.exp(-(x / .26) ** 6) * max(0, min(1, (-.95 - z) / .2)) * max(0, min(1, (z + 2.30) / .5))),
    cabina=dict(n=(10, 5, 16), z_parabrisas=(-.98, -.42), z_luneta=(1.62, 1.22), y_bajo=.90, techo=[(-.42, 1.365), (.3, 1.40), (1.22, 1.375)], ancho=(.80, .665), canto=.045, corona=.022, comba_f=.06, comba_r=.05, rf=(.12, .10), rr=(.12, .10), panza=.008),
    rueda=dict(r=.31, ancho=.19, llanta="clasica", seg=24), trocha=.755,
    puertas=[(-.80, .29), (.29, 1.13)], ventana_fija=(1.05, 1.30), zocalo=.11,
    capo=(.822, -1.0, .76, .76), cola="baul", tapa_cola=(.80, .70, 1.72), luneta=(.09, .08, .045),
    faros=[(rect(.40, .60, .845, .765, .012), dict(focos=2, mat_marco="cromo", marco=.012, giro_en=rect(.745, .5, 1, .9)))],
    traseras=[(rect(.40, .635, .86, .83, .012), [(rect(.40, .635, .52, .83), "luz_atras"), (rect(.735, .635, 1, .83), "luz_giro")], dict(costillas=4, mat_marco="cromo", marco=.010))],
    parrillas=[(rect(-.365, .585, .365, .79, .012), dict(tipo="v", n=17, mat="cromo", fondo=.05, marco=.018, grosor=.005))],
    del_paragolpes=dict(y0=.42, y1=.555, z=-1.93, tipo="cromado", mat="cromo", sale=.03), tras_paragolpes=dict(y0=.42, y1=.555, z=1.90, tipo="cromado", mat="cromo", sale=.03),
    cadera=(.37, .58, .08), filas=[(.98, 3, "banco")], tablero=dict(tipo="clasico", mat="cuero", mat2="madera"), volante=dict(tipo=2, mat="cuero", mat_centro="cuero"), tela="tela2", tapiz_puerta="tela2",
    patente="TAX 1040", patente_y=(.485, .56), patente_en="carroceria", patente_sale=(.10, .004), manijas="cromada", mat_espejo="cromo", antena_x=.0, antena=False, motor="nafta", y_motor=.56, pintura_techo=VINILO)
R = auto(A); print("== volante", R.volante, "oxido", R.capo.oxido)
linea(R, A, lambda z: .70 + .008 * z, z0=-1.95, z1=1.95)
linea(R, A, .40, "goma", .022, .012, z0=-1.02, z1=.98)
borde_ruedas(R, A, .012, "cromo", .006, .012)
menos_oxido()
c, k = R.c, R.k
# el nombre del modelo, y la calcomanía del contador
cartel(R.baul, c, "AUDITOR", .20, .865, alto=.040, ancho_max=.30); cartel(R.baul, c, "2.0 GLS", -.44, .865, alto=.030, ancho_max=.2)
calco(R.baul, c, "I BRAKE FOR RECEIPTS", 0, .755, ancho=.34, alto=.06)
sup_z = c.punto_frente(0, .60, True)[0].z
R.c.panel(R.baul, "metal_osc", [Prisma("z", rect(-.39, .70, .39, .705), 1.9, 3)], corrido=.004, espesor=.006)
# adorno del capó: un signo de peso alado, orgulloso
p, n = c.punto_arriba(0, -2.17); q = sana("adorno_capo", "capo", R.capo); disco(q, p + Y * .002, Y, .020, .008, "cromo", 16, bisel=.002); tubo(q, p, p + Y * .03, .005, "cromo", 8)
mallar_texto(q, "$", p + V(0, .058, 0), -X, Y, .062, "cromo", .010)
for s in (-1, 1): extruir(q, [(0, 0), (.055, .022), (.050, .010), (.040, .004), (.044, -.004), (.028, -.006), (0, -.012)] if s > 0 else [(0, 0), (-.055, .022), (-.050, .010), (-.040, .004), (-.044, -.004), (-.028, -.006), (0, -.012)], p + V(s * .012, .052, 0), X, Y, .005, "cromo")
# repisa de atrás: pañuelos y perrito que dice que sí
zr = 1.36; yr = .915; it = R.i
caja(it, V(0, yr - .012, zr + .02), (.66, .010, .15), "alfombra", .004, pasos=1)
caja(it, V(.34, yr + .035, zr), (.11, .036, .058), color("5a7f9c"), .006); extruir(it, [(-.05, 0), (.05, 0), (.03, .05), (.0, .035), (-.03, .06)], V(.34, yr + .07, zr), X, Y, .004, color("e8e6dc"))
PERRO = color("a8743c"); d = V(-.30, yr, zr)
caja(it, d + Y * .035, (.026, .024, .055), PERRO, .018)
for x in (-.017, .017):
    for z in (-.035, .035): tubo(it, d + V(x, 0, z), d + V(x, .03, z), .009, PERRO, 6)
bola(it, d + V(0, .085, .055), .030, PERRO, 12, 7, (.85, .85, 1.1)); bola(it, d + V(0, .080, .088), .010, "interior_negro", 8, 5)
for s in (-1, 1): bola(it, d + V(s * .026, .082, .045), .014, "cuero", 8, 5, (.5, 1.4, .9))
# maletín abierto a medias en el asiento de atrás
b = V(.40, .69, .86); caja(it, b, (.20, .045, .14), "cuero", .012); caja(it, b + Y * .058, (.17, .006, .115), color("e8e6dc"), .002, pasos=1); barrido(it, bezier(b + V(-.05, 0, -.14), b + V(0, .0, -.19), b + V(.05, 0, -.14), 6), .008, "interior_negro", 6)
for s in (-1, 1): caja(it, b + V(s * .12, .01, -.143), (.018, .012, .004), "cromo", .002, pasos=1)
terminar("sedan")
