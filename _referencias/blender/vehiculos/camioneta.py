"""8 · Camioneta: pickup vieja de campo, V8, con caja de madera y chapa, barra antivuelco, fardo y cuernos. Dos adentro y tres atrás."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from medianos import *
from extras_autos import en_costado
import letras_rusas; letras_rusas.instalar(globals())
empezar(); colores("3d6b6e", "e2dac3")
RU = [(-1.52, .37, .455), (1.50, .37, .445)]
YP, W0 = .68, .835                                             # piso y medio ancho de la caja
A = dict(
    cuerpo=dict(n=(10, 5, 22), zf=-2.32, zr=2.68, ancho=.955, hombro=[(-2.32, .985), (-1.6, 1.02), (-.8, 1.04), (0, 1.045), (2.68, 1.045)], bajo=[(-2.32, .46), (-1.6, .42), (1.6, .42), (2.68, .48)],
        perfil=[(0, .05), (.12, .015), (.45, 0), (.75, .004), (.92, .012), (1, .03)], frente=[(0, .07), (.2, .02), (.6, .0), (1, .015)], cola=[(0, .04), (.3, .0), (1, .0)],
        ruedas=RU, aleta=.020, corona=[(-2.3, .03), (-1.2, .06), (0, .03), (.7, .004), (2.68, .0)], rf=(.13, .10), rr=(.06, .05), comba_f=.05, comba_r=.012, canto=.04,
        costilla=lambda z, y: .014 * math.exp(-((y - .905) / .022) ** 2) ,
        bulto=lambda x, z: .030 * math.exp(-(x / .32) ** 2) if z < -.9 else 0),
    cabina=dict(n=(10, 5, 15), z_parabrisas=(-.86, -.47), z_luneta=(.66, .55), y_bajo=1.00, techo=[(-.47, 1.72), (0, 1.775), (.55, 1.75)], ancho=(.865, .735), corona=.035, canto=.075, comba_f=.10, comba_r=.03, rf=(.14, .12), rr=(.12, .11)),
    rueda=dict(seg=22, r=.355, ancho=.23, llanta="clasica", dibujo="tacos"), trocha=.80,
    puertas=[(-.66, .46)], zocalo=.07, ventana=(.05, .045, .035, .03),
    capo=(.968, -.90, .80, .82), cola="baul", tapa_cola=(YP - .02, W0, .80), luneta=(.17, .08, .07), hueco=(-.70, .56, .82),
    faros=[(circulo(.80, .80, .098, 26), dict(mat_marco="cromo", marco=.016)), (rect(.63, .632, .86, .675, .012), dict(focos=1, mat_marco="cromo", marco=.007))],
    traseras=[(rect(.852, .64, .925, .93, .02), [(rect(.8, .64, 1, .715), "luz_atras"), (rect(.8, .715, 1, .79), "luz_giro")], dict(costillas=0, mat_marco="cromo", marco=.008, hasta=.10))],
    parrillas=[(rect(-.585, .70, .585, .92, .03), dict(tipo="h", n=5, mat="cromo", mat_marco="cromo", marco=.020, fondo=.07, grosor=.012))],
    del_paragolpes=dict(y0=.44, y1=.60, z=-1.98, tipo="cromado", mat="cromo", sale=.045), tras_paragolpes=dict(y0=.42, y1=.56, z=2.50, tipo="cromado", mat="cromo", sale=.045),
    piso=.50, piso_atras=.62, pintura_techo="pintura2", marco_puerta="pintura2", cadera=(.38, .85, .06), plazas_delante=0, sin_palanca=True, tablero=dict(tipo="clasico", mat="pintura", mat2="cromo", relojes_=3), volante=dict(centro=(-.38, 1.10, -.43), tipo="clasico", mat="plastico", r=.205, bocina_cromo=True),
    tela="cuero", tapiz_puerta="pintura", cabezal=False, patente="КЛХ 19-30", patente_y=(None, None), manijas="cromada", espejos="camion", mat_espejo="cromo", antena=False, y_motor=.70)
R = auto(A); p, it, c, k = R.p, R.i, R.c, R.k
for n_, r_ in PIEZAS.items():                                  # los tacos sobresalen 15 mm del radio: se sube el eje para que apoyen en y=0
    if n_.startswith("rueda_"): r_.origen = r_.origen + Y * .015; r_.v = [v + Y * .015 for v in r_.v]
MAD, PAJA, HILO = color("8a6238"), color("c9a24a"), color("a03a28")
sellar(R, .955, RU); bandeja(R, .06 - .86, c.hombro(-.86) + .037, .80, "pintura")
# ---- dos tonos: franja crema entre molduras y techo crema
en_costado(R, A, rect(-2.16, .575, 2.60, .845, .03), "pintura2", .0035, .004)
for y in (.575, .845): en_costado(R, A, rect(-2.17, y - .006, 2.61, y + .006), "cromo", .010, .010)
en_costado(R, A, rect(.725, .40, .735, 1.2), "interior_negro", .0125, .004)      # junta entre cabina y caja
caja(p, V(0, 1.045, .73), (.93, .004, .008), "interior_negro", 0, pasos=1)
for s, l in ((1, "d"), (-1, "i")):
    d = R.puertas["1" + l]
    letrero(d, c, "КОЛХОЗ", -.10, .755, s, .105, color("9c2f22"), "comic", .80, sale=.007); letrero(d, c, "«ОБЕЩАНИЕ»", -.10, .645, s, .062, color("2a2c2e"), "ancha", .86, sale=.007)
    letrero(p, c, "V8-ISH", -1.04, .945, s, .040, "cromo", "ancha", .3)
    caja(p, V(s * .90, .405, -.10), (.085, .018, .86), "metal_osc", .012)            # estribo
    for i in range(6): caja(p, V(s * .905, .425, -.80 + .28 * i), (.065, .003, .09), "aluminio", .002, pasos=1)
    for z in (-.7, .5): tubo(p, V(s * .86, .40, z), V(s * .70, .47, z), .016, "metal_osc", 6)
# ---- respaldo de la cabina y asiento corrido
caja(it, V(0, .78, .575), (.81, .29, .015), "alfombra", .006, pasos=1)
banco(it, V(0, .85, .06), 1.46, "cuero", altura_base=.15, cabezas=0)
for n, s in ((1, -1), (2, 1)): marca("asiento_%d" % n, V(s * .38, .85, .06), V(0, 0, -1)); marca("asiento_%d_pie" % n, V(s * .38, .50, -.49), V(0, 0, -1))
# ---- caja: piso de madera con flejes, paredes, pasarruedas
z0, z1 = .80, 2.62
for i in range(7): caja(p, V(-W0 + .119 + .2386 * i, YP - .012, (z0 + z1) / 2), (.113, .014, (z1 - z0) / 2), MAD if i % 2 else "madera", .004, pasos=1)
for i in range(6): caja(p, V(-W0 + .2386 * (i + 1), YP + .001, (z0 + z1) / 2), (.010, .005, (z1 - z0) / 2), "metal", .002, pasos=1)
caja(p, V(0, .86, z0 + .008), (W0, .185, .010), "pintura", .003, pasos=1)
for i in range(5): caja(p, V(-.62 + .31 * i, .86, z0 + .022), (.03, .15, .008), "pintura", .006, pasos=1)
for s in (-1, 1):
    caja(p, V(s * (W0 + .002), .855, (z0 + z1) / 2), (.010, .185, (z1 - z0) / 2), "pintura", .003, pasos=1)
    for z in (.95, 2.12, 2.45): caja(p, V(s * (W0 - .012), .86, z), (.010, .16, .025), "pintura", .005, pasos=1)
    a = [[V(x, YP + .255 * max(0, 1 - abs(t) ** 3.2), 1.50 + t * .48) for t in [-1 + 2 * i / 14 for i in range(15)]] for x in (s * .60, s * W0)]
    loft(p, a if s < 0 else a[::-1], "pintura", tapas=False, cerrado=False)
    f = [V(s * .60, YP, 1.50 + q * .48) for q in (-1, 1)]; g = a[0]                       # tapa lateral
    b = [V(v.x, YP - .005, v.z) for v in g]; loft(p, [g, b] if s < 0 else [b, g], "pintura", tapas=False, cerrado=False)
    caja(p, V(s * .70, 1.055 - .055, 1.50), (.125, .016, .46), "madera", .006)              # banquito de tabla sobre el pasarruedas
    for z in (1.12, 1.50, 1.88): caja(p, V(s * .72, .955, z), (.03, .036, .022), "metal_osc", .003, pasos=1)
    caja(p, V(s * .885, 1.052, (z0 + z1) / 2), (.040, .008, (z1 - z0) / 2), "metal_osc", .006, pasos=1)      # protector del borde
    for z in (1.02, 2.40): barrido(p, codos([V(s * .885, 1.055, z - .05), V(s * .885, 1.10, z - .05), V(s * .885, 1.10, z + .05), V(s * .885, 1.055, z + .05)], .018, 3), .008, "cromo", 6)
    marca("asiento_%d" % (3 if s < 0 else 4), V(s * .66, 1.09, 1.55), V(-s, 0, 0)); marca("asiento_%d_pie" % (3 if s < 0 else 4), V(s * .40, YP, 1.62), V(-s, 0, 0))
# ---- barra antivuelco con faroles
zb = .90
barrido(p, codos([V(-.74, YP, zb), V(-.74, 1.95, zb), V(.74, 1.95, zb), V(.74, YP, zb)], .16, 6), .032, "metal_osc", 12)
for s in (-1, 1): barrido(p, codos([V(s * .74, 1.72, zb + .01), V(s * .765, 1.10, 1.55), V(s * .765, 1.05, 1.60)], .05, 3), .022, "metal_osc", 8); disco(p, V(s * .74, YP + .006, zb), Y, .06, .012, "metal_osc", 14)
tubo(p, V(-.74, 1.30, zb), V(.74, 1.30, zb), .020, "metal_osc", 8)
for x in (-.48, -.17, .17, .48):
    revolucion(p, V(x, 2.045, zb), Z, [(0, .05), (.045, .045), (.072, .01), (.078, -.045), (.066, -.048)], "metal_osc", 18); disco(R.l, V(x, 2.045, zb - .040), Z, .068, .008, "luz_giro", 18); tubo(p, V(x, 1.95, zb), V(x, 2.0, zb), .012, "metal_osc", 6)
# ---- portón: baja hacia atrás
t = rehacer("baul", (0, YP - .012, 2.665), None, .4)
ab = [Prisma("z", rect(-W0 + .004, YP - .018, W0 - .004, 2.0), 2.60, 4)]
c.panel(t, "pintura", ab, espesor=.030, mat_dentro="pintura")
calco(t, c, rect(-.70, .765, .70, .955, .03), 1, "pintura2", "atras", .004)
letrero(t, c, "УРОЖАЙ", 0, .86, 1, .125, color("9c2f22"), "gorda", 1.2, cara="atras", sale=.010)
caja(t, V(0, .865, 2.632), (W0 - .01, .175, .012), "pintura", .004, pasos=1)
for x in (-.55, 0, .55): caja(t, V(x, .865, 2.617), (.05, .15, .008), "pintura", .006, pasos=1)
for s in (-1, 1): caja(t, V(s * .77, 1.0, 2.61), (.03, .022, .014), "cromo", .005, pasos=1); barrido(t, bezier(V(s * .815, .99, 2.60), V(s * .815, .80, 2.45), V(s * .815, .72, 2.60), 7), .006, "metal", 4)
extruir(t, rect(-.09, -.018, .09, .018, .012), V(0, .985, 2.685), X, Y, .012, "cromo", .003)
b = PIEZAS["paragolpes_tras"]; q = c.punto_frente(0, .49, True)[0]
patente(b, V(-.42, .49, q.z + .075), V(0, 0, 1), "КЛХ 19-30", .30, .13); f = PIEZAS["paragolpes_del"]; patente(f, V(0, .52, c.punto_frente(0, .52)[0].z - .125), V(0, 0, -1), "КЛХ 19-30")
extruir(b, rect(-.24, -.038, .24, .038, .006), V(.36, .49, q.z + .070), X, Y, .004, color("e8c22a")); letras(b, "PARTS BELONG TO EVERYONE", V(.36, .49, q.z + .0735), X, Y, .030, color("1b1b1c"), "ancha", .45)
caja(b, V(0, .455, q.z + .05), (.045, .03, .09), "metal_osc", .008); tubo(b, V(0, .47, q.z + .11), V(0, .53, q.z + .11), .014, "metal", 8); bola(b, V(0, .55, q.z + .11), .027, "cromo", 12, 8); marca("acople", V(0, .55, q.z + .11), V(0, 0, 1))
# ---- cosas en la caja: fardo-asiento, rueda de auxilio, caja de herramientas y un enano
F = V(0, YP + .185, 1.13); caja(p, F, (.44, .185, .20), PAJA, .03)
random.seed(8)
for i in range(46):                                          # pajitas sueltas
    s_ = random.choice((X, -X, Y, Z, Z)); e = V(random.uniform(-.42, .42), random.uniform(-.16, .18), random.uniform(-.18, .19))
    q = F + V(s_.x * .44 if s_.x else e.x, .183 if s_.y else e.y, .20 if s_.z else e.z); w = V(random.uniform(-1, 1), random.uniform(-1, 1), random.uniform(-1, 1)).normalized() * .035
    tubo(p, q - w, q + w + s_ * .02, .0028, color("dcb95c") if i % 2 else color("a9832f"), 3, False)
for x in (-.24, .24): barrido(p, [F + V(x, a_ * .188, b_ * .204) for a_, b_ in ((1, .85), (1, -.85), (.85, -1), (-.85, -1), (-1, -.85), (-1, .85), (-.85, 1), (.85, 1))], .0045, HILO, 4, cerrado=True)
marca("asiento_5", F + V(0, .27, .02), V(0, 0, 1)); marca("asiento_5_pie", V(0, YP, 1.62), V(0, 0, 1))
h = V(.44, YP, 2.42); caja(p, h + Y * .10, (.24, .10, .13), color("a3231b"), .012); caja(p, h + Y * .215, (.245, .022, .135), color("a3231b"), .014); barrido(p, codos([h + V(-.08, .235, 0), h + V(-.08, .275, 0), h + V(.08, .275, 0), h + V(.08, .235, 0)], .02, 3), .008, "cromo", 6)
for x in (-.13, .13): caja(p, h + V(x, .19, -.137), (.018, .028, .006), "cromo", .003, pasos=1)
g = V(-.55, YP, 2.30)                                        # enano de jardín: el copiloto de atrás
revolucion(p, g, Y, [(.085, 0), (.09, .03), (.07, .06)], color("4b7a3a"), 12); revolucion(p, g, Y, [(.062, .05), (.078, .10), (.070, .17), (.045, .21)], color("2f55a0"), 12); revolucion(p, g, Y, [(.079, .118), (.080, .135)], "cuero", 12)
bola(p, g + Y * .245, .052, color("e0ab8a"), 12, 8); revolucion(p, g, Y, [(.062, .262), (.050, .29), (.028, .36), (0, .43)], color("c22a1e"), 12); bola(p, g + V(0, .215, -.032), .046, color("efece2"), 10, 7, (1, 1.25, .7)); bola(p, g + V(0, .245, -.056), .015, color("d98c70"), 8, 5)
# ---- cuernos en el capó
a = c.punto_arriba(0, -2.12)[0]; q = R.capo; caja(q, a + Y * .025, (.11, .022, .03), "cromo", .012)
for s in (-1, 1): barrido(q, bezier3(a + V(s * .09, .03, 0), a + V(s * .30, .02, -.02), a + V(s * .46, .08, -.02), a + V(s * .47, .26, .0), 10), [.036 * (1 - (i / 10) ** 1.6 * .88) for i in range(11)], color("e9dfc4"), 10); revolucion(q, a + V(s * .115, .03, 0), X * s, [(.040, -.01), (.043, .0), (.040, .025)], "cuero", 12)
# ---- adentro: dados colgando y sombrero en el tablero
m = k.punto_frente(0, k.techo(-.47) - .10)[0] + V(0, -.06, .10)
for i, x in enumerate((-.02, .022)): tubo(it, m + V(x * .3, 0, 0), m + V(x, -.09 - .035 * i, 0), .0015, "plastico", 3); caja(it, m + V(x, -.11 - .035 * i, 0), (.019, .019, .019), color("d63a6a"), .005, pasos=1)
fin("camioneta", ((-1.6, 2.6, 4.6), (0, .8, 1.6), 40), ((3.2, 1.5, -3.4), (0, .9, -1.4), 40), ((-1.5, 1.5, -5), (0, .8, -1.4), 60), ((-.38, 1.47, -.10), (-.38, 1.12, -1), 16))
