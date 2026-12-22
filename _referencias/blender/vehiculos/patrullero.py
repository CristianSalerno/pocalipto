"""22 · Patrullero: sedán grande de policía de pueblo. Barra de sirenas, defensa de caños, reja y rosquillas en el tablero."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from medianos import *
empezar(); colores("17191c", "e6e5df")
faro_ = redondear([(.50, .665), (.915, .675), (.915, .80), (.50, .795)], .02)
giro_ = [(.80, .5), (1.1, .5), (1.1, .9), (.80, .9)]
tras_ = redondear([(.52, .72), (.94, .72), (.94, .89), (.52, .89)], .02)
R = auto(dict(
    cuerpo=dict(n=(10, 5, 20), zf=-2.52, zr=2.70, ancho=.985, hombro=[(-2.52, .80), (-2.0, .885), (-1.1, .96), (0, .985), (1.6, 1.0), (2.70, .985)], bajo=[(-2.52, .27), (-1.4, .24), (1.4, .24), (2.70, .32)],
        perfil=[(0, .06), (.12, .02), (.5, 0), (.80, .010), (.93, .025), (1, .045)], frente=[(0, .08), (.25, .01), (.55, .0), (1, .06)], cola=[(0, .10), (.3, .01), (.7, .0), (1, .05)],
        ruedas=[(-1.47, .34, .405), (1.47, .34, .395)], aleta=.018, corona=[(-2.5, .03), (-1.2, .05), (1.8, .03), (2.7, .02)], rf=(.34, .30), rr=(.28, .24), comba_f=.10, comba_r=.05,
        costilla=lambda z, y: .010 * math.exp(-((y - .84) / .018) ** 2) - .008 * math.exp(-((y - .48) / .06) ** 2),
        bulto=lambda x, z: .014 * math.exp(-((abs(x) - .48) / .09) ** 2) if z < -1.0 else 0),
    cabina=dict(n=(10, 5, 15), z_parabrisas=(-1.10, -.36), z_luneta=(1.86, 1.20), y_bajo=.94, techo=[(-.36, 1.455), (.35, 1.495), (1.20, 1.44)], ancho=(.885, .68), corona=.03),
    rueda=dict(seg=22, r=.335, ancho=.215, llanta="acero", mat="metal_osc"), trocha=.83,
    puertas=[(-.80, .32), (.32, 1.24)], ventana_fija=(1.12, 1.5),
    capo=(.812, -1.10, .80, .85), cola="baul", tapa_cola=(.74, .50, 1.80), luneta=(.13, .08, .05),
    faros=[(faro_, dict(giro_en=giro_, focos=2))],
    traseras=[(tras_, [(rect(.52, .72, .63, .89), "luz_atras"), (rect(.80, .72, 1.1, .795), "luz_giro")], dict(costillas=3))],
    parrillas=[(rect(-.44, .665, .44, .79, .015), dict(tipo="malla", n=4, fondo=.05, mat_marco="cromo")), (rect(-.50, .33, .50, .43, .02), dict(tipo="h", n=2))],
    del_paragolpes=dict(y0=.28, y1=.63, z=-1.98, mat="plastico", fuera=[rect(-.50, .33, .50, .43, .02)], franja=(.54, .575, "goma")),
    tras_paragolpes=dict(y0=.32, y1=.68, z=1.98, mat="plastico", franja=(.57, .605, "goma")),
    cadera=(.43, .64, .06), filas=[(1.02, 2, "banco")], tablero=dict(tipo="noventa"), automatico=True, sin_palanca=True, tela="tela", tapiz_puerta="plastico",
    patente="DONUT 1", patente_y=(None, .78), antena=False, espejo_tam=(.10, .068), mat_espejo="plastico", espejo_z=.17, piso=.32))
p, it, c, k = R.p, R.i, R.c, R.k
b = PIEZAS["paragolpes_del"]
# ---- blanco: puertas y techo
for q in R.puertas.values(): pintar(q)
pintar(p, si=lambda v: v.y > 1.40)
# ---- letreros
for s, l in ((1, "d"), (-1, "i")):
    d1, d2 = R.puertas["1" + l], R.puertas["2" + l]
    letrero(d1, c, "POLICE", -.26, .70, s, .17, color("15233f"), "ancha", .86)
    letrero(d1, c, "TO PROTECT AND SNACK", -.26, .555, s, .052, color("15233f"), "ancha", .84)
    v = len(d2.v); extruir(d2, estrella(.66, .70, .145, 6, .55), V(s * 2, 0, 0), Z, Y, .004, color("c9a227")); pegar(d2, c, v, s)
    v = len(d2.v); d2.trozo(); extruir(d2, circulo(.66, .70, .062, 24), V(s * 2, 0, 0), Z, Y, .004, color("15233f")); pegar(d2, c, v, s, sale=.0075)
    v = len(d2.v); extruir(d2, circulo(.66, .70, .022, 16), V(s * 2, 0, 0), Z, Y, .004, color("e6e5df")); pegar(d2, c, v, s, sale=.011)
    letrero(p, c, "911", 2.02, .74, s, .12, color("e6e5df"))
    letrero(p, c, "IF RUNNING, WE WALK", -1.45, .855, s, .045, color("e6e5df"), "ancha", .60)
    moldura(d1, c, [(-.76, .485), (.28, .485)], lados=(s,)); moldura(d2, c, [(.36, .485), (1.0, .485)], lados=(s,))
letrero(p, k, "404", 0, .95, 1, .34, color("15171a"), "ancha", cara="arriba")
letrero(R.baul, c, "DONUT CREEK POLICE", 0, .905, 1, .058, color("e6e5df"), cara="atras")
# ---- sirena
zt = .22; barra_sirena(zt, k.techo(zt) + .012, .60, .155, .125)
# ---- defensa de caños (sale con el paragolpes)
zf = c.punto_frente(0, .50)[0].z - .115
for s in (-1, 1):
    x = s * .36; extruir(b, redondear([(-.045, .32), (.02, .32), (.03, .60), (.0, .84), (-.045, .85)], .015, 3), V(x, 0, zf), Z, Y, .022, "metal_osc", .004)
    caja(b, V(x + s * .012, .58, zf - .052), (.028, .25, .012), "goma", .008); caja(b, V(x, .50, zf + .075), (.022, .05, .065), "metal_osc", .006)
    barrido(b, codos([V(x, .80, zf), V(s * .78, .79, zf + .06), V(s * .87, .72, zf + .20), V(s * .87, .56, zf + .24), V(s * .76, .52, zf + .10), V(x, .52, zf)], .07), .017, "metal_osc", 8)
for y in (.42, .62, .80): tubo(b, V(-.36, y, zf - .005), V(.36, y, zf - .005), .017, "metal_osc", 10)
patente(b, V(0, .52, zf - .03), V(0, 0, -1), "DONUT 1", .32, .105)
# ---- reflector del parante y antenas
q, n = k.punto_costado(-.62, 1.10, -1); f = q + V(-.10, .07, -.05); tubo(p, q - n * .02, f + V(.02, -.02, .02), .009, "cromo", 8); faro_redondo(p, f, V(-.05, .02, -1), .068, "cromo", .05); tubo(it, q - n * .02, q + V(.13, -.03, .08), .010, "plastico", 8)
antena(p, c.punto_arriba(.45, 2.05)[0], .62, -.12); antena(p, c.punto_arriba(-.45, 2.2)[0], .30, -.05)
# ---- reja entre filas
xr = .66; zr = .505
caja(it, V(0, .60, zr), (.80, .27, .010), "metal_osc", .005); reja(it, -xr, xr, .87, 1.40, zr)
for s in (-1, 1): tubo(it, V(s * .74, .36, zr), V(s * xr, 1.42, zr), .014, "metal_osc", 8)
letrero_ = V(0, .72, zr + .0115); letras(it, "NO SINGING", letrero_, X, Y, .06, color("e8c81c"))
# ---- consola: radio, micrófono, computadora y las rosquillas
caja(it, V(0, .47, -.22), (.115, .13, .30), "plastico", .015)
for i in range(3):
    y = .606; z = -.42 + .11 * i; caja(it, V(0, y, z), (.09, .006, .046), "interior_negro", .003, pasos=1)
    for j in range(4): caja(it, V(-.06 + .04 * j, y + .009, z), (.012, .005, .014), ("sirena_roja", "sirena_azul", "luz_giro", "plastico_claro")[(i + j) % 4], .002, pasos=1)
barrido(it, bezier3(V(.05, .61, -.12), V(.14, .50, -.05), V(.15, .72, -.02), V(.03, .635, -.02), 12), .005, "goma", 6); caja(it, V(.03, .645, -.02), (.025, .018, .036), "plastico", .010)
o = V(.17, .84, -.34); u = V(-.35, 0, 1).normalized(); w = Y.cross(u); tubo(it, V(.06, .60, -.34), o - Y * .02, .014, "metal_osc", 8)
caja(it, o, (.14, .010, .10), "plastico", .005, (w, Y, u)); caja(it, o + Y * .10 - u * .105, (.14, .095, .007), "plastico", .005, (w, V(0, 1, 0) - u * .15, u))
caja(it, o + Y * .10 - u * .097, (.125, .080, .002), color("1d4f7a"), .001, (w, V(0, 1, 0) - u * .15, u), 1); letras(it, "404", o + Y * .11 - u * .094, w, V(0, 1, 0) - u * .15, .05, "relojes")
yb = R.c.hombro(-1.1) + .035; d = V(.50, yb + .028, -.70); caja(it, d, (.13, .024, .10), color("e58fae"), .006); caja(it, d + V(0, .055, -.165), (.13, .08, .004), color("e58fae"), .003, (X, V(0, .4, -.9), V(0, .9, .4)))
letras(it, "DONUTS", d + V(0, .060, -.162), X, V(0, .4, -.9), .06, color("7a2040"), "comic")
for i in range(5):
    q = d + V(-.08 + .08 * (i % 3), .038, -.045 + .085 * (i // 3)); a = [q + V(.024 * math.cos(t), 0, .024 * math.sin(t)) for t in [2 * math.pi * j / 10 for j in range(10)]]
    barrido(it, a, .0135, color("b9793a"), 6, cerrado=True); barrido(it, [x + Y * .004 for x in a], .0125, color(("e86f9c", "5a2f1c", "f0e6d2")[i % 3]), 5, cerrado=True)
sellar(R, .985, [(-1.47, .34, .405), (1.47, .34, .395)])
bandeja(R, .06 - .56 - .30, c.hombro(-1.10) + .037, .80)
fin("patrullero", ((-1.7, 1.5, -4.2), (-.2, .7, -2.4), 45), ((-3.0, 1.3, -.2), (-.9, .9, -.2), 30), ((-.43, 1.26, -.10), (.35, .9, -.9), 18), ((.1, 1.25, 1.15), (0, .95, 0), 18), ((0, 1.35, .2), (0, .7, 1.2), 16), ((1.8, 1.4, 4.5), (.3, .8, 2.6), 45))
