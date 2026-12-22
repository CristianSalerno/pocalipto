"""19 · Coche fúnebre: larguísimo, negro, vidrios enormes con cortinas y el cajón sobre rieles. "Last Ride": no se aceptan devoluciones."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from medianos import *
empezar(); colores("121214", "4a1d3f")
VIOLETA, DORADO, RASO = color("4a1d3f"), color("b8923a"), color("d9cbb4")
RU = [(-1.78, .345, .395), (1.72, .345, .385)]
tras_ = rect(.80, .50, .915, .92, .03)
R = auto(dict(
    cuerpo=dict(n=(10, 5, 24), zf=-2.92, zr=3.00, ancho=.985, hombro=[(-2.92, .85), (-2.3, .925), (-1.2, .965), (0, .975), (2.0, .985), (3.0, .97)], bajo=[(-2.92, .30), (-1.8, .24), (1.8, .24), (3.0, .33)],
        perfil=[(0, .06), (.12, .02), (.45, 0), (.78, .008), (.93, .02), (1, .04)], frente=[(0, .12), (.3, .03), (.6, .0), (1, .02)], cola=[(0, .10), (.3, .02), (.7, .0), (1, .02)],
        ruedas=RU, aleta=.016, corona=[(-2.9, .03), (-1.2, .055), (3.0, .03)], rf=(.22, .18), rr=(.18, .14), comba_f=.07, comba_r=.04, canto=.045,
        costilla=lambda z, y: .012 * math.exp(-((y - .80) / .02) ** 2),
        bulto=lambda x, z:   .035 * math.exp(-(x / .30) ** 2) if z < -1.2 else 0),
    cabina=dict(n=(10, 5, 20), z_parabrisas=(-1.22, -.52), z_luneta=(2.93, 2.72), y_bajo=.93, techo=[(-.52, 1.55), (.2, 1.64), (1.5, 1.665), (2.72, 1.62)], ancho=(.90, .735), corona=.045, canto=.07, rf=(.16, .14), rr=(.13, .11), comba_r=.04),
    rueda=dict(seg=24, r=.345, ancho=.215, llanta="clasica"), trocha=.825,
    puertas=[(-.98, .30)], ventana_fija=(.50, 2.62), parante=.05,
    capo=(.865, -1.22, .80, .86), cola="porton", tapa_cola=(.44, .76, .62, .05), luneta=(.16, .09, .06), hueco=(-.99, 2.80, .845),
    faros=[(circulo(.80, .70, .088, 24), dict(mat_marco="cromo", marco=.012)), (circulo(.595, .70, .088, 24), dict(mat_marco="cromo", marco=.012))],
    traseras=[(tras_, [(rect(.7, .50, 1, .57), "luz_atras"), (rect(.7, .57, 1, .66), "luz_giro")], dict(costillas=0, mat_marco="cromo", marco=.012, hasta=.26))],
    parrillas=[(redondear([(-.42, .55), (.42, .55), (.45, .80), (.0, .845), (-.45, .80)], .02), dict(tipo="v", n=17, mat="cromo", mat_marco="cromo", marco=.022, fondo=.07, grosor=.005))],
    del_paragolpes=dict(y0=.36, y1=.52, z=-2.46, tipo="cromado", mat="cromo", sale=.035), tras_paragolpes=dict(y0=.32, y1=.46, z=2.52, tipo="cromado", mat="cromo", sale=.035),
    piso=.32, piso_atras=.50, cadera=(.42, .64, .0), tablero=dict(tipo="clasico", mat="cuero", mat2="madera", relojes_=3), volante=dict(tipo="clasico", mat="cuero", r=.20, bocina_cromo=True), tela="cuero", tapiz_puerta="cuero", techo_dentro="tela2",
    automatico=True, patente="RIP 4U", patente_y=(None, .60), manijas="cromada", espejos="clasico", mat_espejo="cromo", antena=False, y_motor=.60, tapa_tanque=True))
p, it, c, k = R.p, R.i, R.c, R.k
sellar(R, .985, RU); bandeja(R, -.86, c.hombro(-1.22) + .037, .80)
patente(PIEZAS["paragolpes_del"], c.punto_frente(0, .44)[0] + V(0, 0, -.11), V(0, 0, -1), "RIP 4U")
# ---- cromos: cintura, zócalo, canaleta del techo, divisor del vidrio y las eses de fúnebre
for s, l in ((1, "d"), (-1, "i")):
    d = R.puertas["1" + l]
    for a, b, q in ((-2.55, -1.02, p), (-.96, .28, d), (.33, 2.80, p)): moldura(q, c, [(a + (b - a) * i / 6, .80) for i in range(7)], "cromo", .016, .007, (s,))
    for a, b, q in ((-.86, .28, d), (.33, 1.28, p)): moldura(q, c, [(a, .40), (b, .40)], "cromo", .05, .006, (s,))
    m = [k.punto_costado(1.42, y, s) for y in (1.0, 1.12, 1.25, 1.38, 1.50, 1.575)]
    barrido(p, [q + n * .006 for q, n in m], .020, "cromo", 8, ovalo=(1, .5), giro_ref=X)
    # ese (landau) en el parante gordo de atrás del divisor
    e = [(1.60, 1.14), (1.66, 1.07), (1.78, 1.09), (1.86, 1.20), (1.98, 1.32), (2.12, 1.42), (2.26, 1.44), (2.32, 1.37), (2.27, 1.31)]
    f = curva([(i, z) for i, (z, _) in enumerate(e)]), curva([(i, y) for i, (_, y) in enumerate(e)])
    pts = [k.punto_costado(f[0](i / 3), f[1](i / 3), s) for i in range(25)]; barrido(p, [q + n * .016 for q, n in pts], [.010 + .008 * math.sin(math.pi * i / 24) for i in range(25)], "cromo", 8)
    for j in (0, 12, 24): q, n = pts[j]; disco(p, q + n * .012, n, .026, .02, "cromo", 14, bisel=.006)
    letrero(d, c, "LAST RIDE", -.34, .635, s, .115, DORADO, "comic", .95); letrero(d, c, "FUNERAL CO. - NO RETURNS", -.34, .525, s, .045, DORADO, "ancha", .95)
    # barandas del techo
    pts = [V(s * .56, k.techo(z) + .075, z) for z in (.35, .9, 1.5, 2.1, 2.5)]; barrido(p, [pts[0] - Y * .07 - Z * .05] + pts + [pts[-1] - Y * .07 + Z * .05], .011, "cromo", 8)
    for z in (.9, 1.5, 2.1): tubo(p, V(s * .56, k.techo(z) + .0, z), V(s * .56, k.techo(z) + .075, z), .009, "cromo", 6)
    # banderitas
    a = c.punto_arriba(s * .80, -2.55)[0]; tubo(p, a - Y * .01, a + Y * .30, .005, "cromo", 6); bola(p, a + Y * .305, .011, "cromo", 8, 5)
    g = [[a + V(s * .004 * math.sin(i * 1.3), .29 - .13 * j - .012 * i, .006 + .036 * i) for i in range(6)] for j in (0, 1)]
    loft(p, g, VIOLETA, False, False); loft(p, g[::-1], VIOLETA, False, False)
# adorno del capó: angelito con alas (o un pollo)
a = c.punto_arriba(0, -2.72)[0]; revolucion(p, a, Y, [(.028, -.01), (.024, .008), (.010, .02), (.014, .05), (.006, .075), (0, .078)], "cromo", 12); bola(p, a + Y * .088, .015, "cromo", 10, 6)
for s in (-1, 1): extruir(p, [(0, .035), (.05, .055), (.085, .10), (.05, .085), (.045, .075), (.02, .065), (0, .062)], a + V(s * .006, 0, .012), V(s, 0, .5), Y, .004, "cromo")
letrero(R.baul, c, "SEE YOU SOON", 0, .80, 1, .075, DORADO, "comic", cara="atras")
# ---- salón de atrás
y0 = .50
caja(it, V(0, y0 + .015, 1.70), (.80, .018, 1.10), "madera", .006)
for s in (-1, 1):
    caja(it, V(s * .815, .73, 1.70), (.025, .25, 1.10), VIOLETA, .010)
    for zz in (.62, 2.78): tubo(it, V(s * .80, .95, zz), V(s * .80, .98, zz), .01, "cromo", 6)
    x_ = lambda y, z: abs(k.punto_costado(z, max(y, 1.0), s)[0].x) - .055
    # cortinas: paño corrugado recogido en el medio
    for z0, z1 in ((.60, 1.36), (1.48, 2.62)):
        for lado_, (za, zb) in ((0, (z0, z0 + (z1 - z0) * .46)), (1, (z1, z1 - (z1 - z0) * .46))):
            n = 18; secs = []
            for j in range(9):
                v = j / 8; y = k.techo((za + zb) / 2) - .10 - v * .56; an_ = 1 - .72 * math.sin(math.pi * min(1, v / .72) ** 1.6 * .5) if v < .72 else .28 + .20 * (v - .72) / .28
                secs.append([V(s * (x_(y, za) - .006 + .014 * math.sin(i * math.pi / 1.5)), y, za + (zb - za) * an_ * i / n) for i in range(n + 1)])
            loft(it, secs, VIOLETA, False, False); loft(it, secs[::-1], VIOLETA, False, False)
            y = k.techo((za + zb) / 2) - .10 - .72 * .56; q = V(s * (x_(y, za) - .01), y, za + (zb - za) * .14); caja(it, q, (.022, .012, abs(zb - za) * .16), DORADO, .006)
    a_ = [V(s * (x_(k.techo(z) - .12, z) - .004), k.techo(z) - .085, z) for z in (.58, 1.1, 1.6, 2.1, 2.64)]; barrido(it, a_, .010, DORADO, 6)
for s in (-1, 1): caja(it, V(s * .815, .73, 2.835), (.028, .25, .035), VIOLETA, .008); caja(it, V(s * .80, .73, 2.868), (.055, .25, .012), VIOLETA, .006)
# tabique detrás de los asientos, con el cartelito
caja(it, V(0, .78, .47), (.80, .30, .015), "madera", .006); caja(it, V(0, 1.09, .47), (.81, .014, .024), "cromo", .006)
letras(it, "NO SMOKING - HE QUIT", V(0, .95, .488), X, Y, .05, DORADO)
# rieles y rodillos
for s in (-1, 1): caja(it, V(s * .27, y0 + .052, 1.70), (.022, .018, 1.06), "cromo", .006)
for i in range(8): z = .78 + .262 * i; tubo(it, V(-.25, y0 + .058, z), V(.25, y0 + .058, z), .017, "aluminio", 10)
caja(it, V(0, y0 + .10, .66), (.24, .045, .015), "cromo", .008)
# corona de flores apoyada al tabique
o = V(0, .87, .56)
for i in range(16):
    t = 2 * math.pi * i / 16; q = V(.0, 0, 0) + o + V(.17 * math.cos(t), .17 * math.sin(t), .01); bola(it, q, .036, color(("e9e2d0", "b8324a", "e9e2d0", "d9a62e")[i % 4]), 7, 4, (1, 1, .7)); bola(it, q + V(.03 * math.cos(t + .5), .03 * math.sin(t + .5), -.02), .042, color("2f5a2c"), 6, 4, (1, 1, .5))
# ---- el cajón: sale por atrás (pieza cajon) y la tapa abre de costado (pieza cajon_tapa)
yc = y0 + .078; z0, z1 = .80, 2.76
cj = pieza("cajon", (0, yc, (z0 + z1) / 2)); base_ = redondear([(-.20, z0), (.20, z0), (.315, z0 + .55), (.22, z1), (-.22, z1), (-.315, z0 + .55)], .015, 2)
forma = lambda e: [(x * (1 - e / .315), (z0 + z1) / 2 + (z - (z0 + z1) / 2) * (1 - e / .98)) for x, z in base_]
P3 = lambda pol, y: [V(x, y, z) for x, z in pol][::-1]
loft(cj, [P3(forma(.012), yc), P3(forma(-.006), yc + .008), P3(forma(-.006), yc + .035), P3(forma(.008), yc + .05), P3(forma(.0), yc + .28), P3(forma(-.010), yc + .29), P3(forma(-.010), yc + .305), P3(forma(.022), yc + .305)], "madera", False)
loft(cj, [P3(forma(.012), yc)[::-1], P3(forma(.2), yc)[::-1]], "madera", True)
loft(cj, [P3(forma(.022), yc + .305), P3(forma(.030), yc + .20), P3(forma(.05), yc + .06), P3(forma(.10), yc + .045)], RASO, False); cj.cara([cj.vert(q) for q in P3(forma(.10), yc + .045)], RASO)
cojin(cj, V(0, yc + .10, z0 + .24), (X, Y, Z), (.17, .05, .13), RASO, 0, 16, 7)
tp = pieza("cajon_tapa", (-.30, yc + .305, (z0 + z1) / 2), "cajon")
loft(tp, [P3(forma(-.012), yc + .306), P3(forma(-.012), yc + .325), P3(forma(.03), yc + .345), P3(forma(.06), yc + .375), P3(forma(.12), yc + .385)], "madera", False); tp.cara([tp.vert(q) for q in P3(forma(.12), yc + .385)], "madera"); tp.cara([tp.vert(q) for q in P3(forma(-.012), yc + .306)[::-1]], RASO)
extruir(tp, [(-.012, -.17), (.012, -.17), (.012, -.05), (.075, -.05), (.075, -.026), (.012, -.026), (.012, .09), (-.012, .09), (-.012, -.026), (-.075, -.026), (-.075, -.05), (-.012, -.05)][::-1], V(0, yc + .388, z0 + .42), X, -Z, .010, DORADO, .002)
letras(tp, "OCCUPIED", V(0, yc + .387, 2.05), X, -Z, .075, DORADO, "comic")
for s in (-1, 1):
    for t in (.36, .62, .86):
        z = z0 + (z1 - z0) * t; e = .315 - .095 * max(0, (z - z0 - .55) / (z1 - z0 - .55)); a, b = V(s * (e + .006), yc + .19, z - .10), V(s * (e - .006), yc + .19, z + .10)
        barrido(cj, codos([a, a + X * s * .04 - Y * .02, b + X * s * .04 - Y * .02, b], .02, 2), .009, DORADO, 6)
        for q in (a, b): disco(cj, q, X * s, .020, .008, DORADO, 10)
# velas y fotito en el tablero no: un pino aromático negro colgado del espejo
m = k.punto_frente(0, k.techo(-.52) - .10)[0] + V(0, -.07, .10); tubo(it, m + Y * .03, m - Y * .05, .0015, "plastico_claro", 4); extruir(it, [(0, .0), (.022, -.035), (.012, -.035), (.032, -.075), (.006, -.075), (.006, -.09), (-.006, -.09), (-.006, -.075), (-.032, -.075), (-.012, -.035), (-.022, -.035)][::-1], m - Y * .05, X, Y, .003, VIOLETA)
fin("funebre", ((-2.4, 1.3, -4.9), (-.2, .75, -2.7), 42), ((-4.4, 1.35, 1.6), (-.6, 1.0, 1.5), 38), ((-.43, 1.30, -.12), (.3, .95, -1.1), 18), ((.45, 1.45, .75), (-.2, .7, 1.9), 17), ((1.6, 1.5, 5.4), (0, .85, 2.9), 42), ((-2.6, 1.3, -.4), (-.9, .85, -.3), 24), oxido=.12)
