"""23 · Ambulancia: furgón con módulo alto atrás. Camilla, estantes con remedios, dos plazas de costado. "Meh-dics": hacemos lo que podemos."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from medianos import *
from extras_autos import en_costado
import letras_rusas; letras_rusas.instalar(globals())
empezar(); colores("e6e2d2", "a8261c")
RD, RT = (-1.85, .385, .455), (1.85, .385, .455)
M0, M1, WM, YM, TM, YF = -.09, 3.12, 1.05, .46, 2.60, .62      # módulo: z, medio ancho, y de abajo y techo; YF = piso
faro_ = redondear([(.56, .745), (.93, .755), (.93, .925), (.56, .905)], .025)
LUN = (.30, .22, .14)
A = dict(
    cuerpo=dict(n=(8, 5, 14), zf=-2.72, zr=-.10, ancho=.96, hombro=[(-2.72, .98), (-2.2, 1.07), (-1.6, 1.15), (-.1, 1.17)], bajo=[(-2.72, .36), (-1.9, .36), (-.1, .40)],
        perfil=[(0, .05), (.12, .015), (.45, 0), (.80, .006), (.93, .02), (1, .04)], frente=[(0, .06), (.25, .01), (.5, .0), (1, .05)], cola=[(0, 0), (1, 0)],
        ruedas=[RD, RT], aleta=.020, corona=[(-2.7, .03), (-1.6, .05), (-.1, .0)], rf=(.24, .20), rr=(.20, .12), comba_f=.08, comba_r=.0, canto=.05,
        costilla=lambda z, y: .010 * math.exp(-((y - .98) / .02) ** 2), bulto=lambda x, z: .025 * math.exp(-(x / .34) ** 2) if z < -1.5 else 0),
    cabina=dict(n=(8, 5, 11), z_parabrisas=(-1.70, -1.05), z_luneta=(-.115, -.125), y_bajo=1.12, techo=[(-1.05, 1.98), (-.6, 2.04), (-.12, 2.05)], ancho=(.875, .755), corona=.03, canto=.075, comba_f=.10, comba_r=.0, rf=(.15, .13), rr=(.05, .04), curva_luneta=0),
    rueda=dict(seg=20, r=.385, ancho=.225, llanta="utilitaria"), trocha=.815,
    puertas=[(-1.34, -.30)], zocalo=.08, ventana=(.055, .03, .035, .03), parante=.05,
    capo=(.955, -1.76, .78, .83), cola="nada", luneta=LUN, hueco=(-1.50, -.18, .84),
    faros=[(faro_, dict(giro_en=[(.82, .5), (1.1, .5), (1.1, 1), (.82, 1)], focos=1))],
    parrillas=[(rect(-.50, .75, .50, .90, .02), dict(tipo="malla", n=4, fondo=.05, mat_marco="cromo", marco=.012)), (rect(-.55, .43, .55, .53, .02), dict(tipo="h", n=2))],
    del_paragolpes=dict(y0=.37, y1=.70, z=-2.28, mat="plastico", fuera=[rect(-.55, .43, .55, .53, .02)], franja=(.60, .635, "goma")),
    piso=.62, piso_atras=.30, cadera=(.46, .98, -.62), sin_palanca=True, automatico=True, tablero=dict(tipo="noventa"), volante=dict(centro=(-.46, 1.26, -1.12), r=.185), tela="tela", tapiz_puerta="plastico_claro",
    patente="АЙЙ 00-03", patente_y=(.565, None), antena=False, y_motor=.76, motor="diesel", tapa_tanque=False, espejos="camion", mat_espejo="plastico", limpia=True)
R = auto(A); p, it, c, k, lu = R.p, R.i, R.c, R.k, R.l
# lo que auto() deja donde ahora va el módulo
borrar(it, lambda v: v.z > -.05); borrar(p, lambda v: v.z > -.02 and v.y < .36 and abs(v.x) < .70 and v.y > .20, ("metal_osc",))
MARCAS[:] = [m for m in MARCAS if m[0] not in ("escape", "tanque", "trepar_4")]
BLANCO, NAR, AMA, AZUL, GRIS, PIEL = color("e4e6e2"), color("d8691c"), color("e8c22a"), color("1f4f8f"), color("9aa2a4"), color("dba679")
bandeja(R, -.62 - .86, c.hombro(-1.70) + .037, .80, y_vidrio=1.19)
caja(p, V(0, .44, 1.45), (.40, .05, 1.62), "metal_osc", .01, pasos=1); tubo(p, V(-.765, .385, 1.85), V(.765, .385, 1.85), .035, "metal_osc", 8); bola(p, V(0, .385, 1.85), .11, "metal_osc", 12, 8)
# ================================================================= módulo
m = cabina(dict(n=(6, 3, 8), z_parabrisas=(M0, M0), z_luneta=(M1, M1), y_bajo=YM, techo=[(M0, TM), (M1, TM)], ancho=(WM, WM), corona=.02, canto=.04, panza=0, rf=(.10, .09), rr=(.10, .09), comba_f=0, comba_r=0, curva_parabrisas=0, curva_luneta=0))
arco = Prisma("x", circulo(RT[0], RT[1], RT[2] + .03, 30), -3, 3)
PU = 0.79; puerta = lambda s, d=0: Prisma("z", rect(*sorted((s * (.004 - d), s * (PU + d)))[:1], YF - d, sorted((s * (.004 - d), s * (PU + d)))[1], 2.36 + d, .02), 2.9, 4)
vent = lambda s: Prisma("z", rect(min(s * .16, s * .62), 1.50, max(s * .16, s * .62), 2.12, .05), 2.9, 4)
paso = Prisma("z", redondear([(a * .92, b) for a, b in k.frente(LUN[0], LUN[1] + .02, LUN[2] + .02, True)], .05, 4), -1, .3)
vl = Prisma("x", rect(.22, 1.62, 1.02, 2.12, .05), 0, 3)
Tl = lambda s: Prisma("z", rect(min(s * .875, s * .995), 1.02, max(s * .875, s * .995), 1.50, .02), 2.9, 4)
m.panel(p, "pintura", fuera=[arco, puerta(1, .004), puerta(-1, .004), paso, vl, Tl(1), Tl(-1)], espesor=.05, mat_dentro=BLANCO)
V3 = pieza("vidrio_3d", m.punto_costado(.62, 1.87, 1)[0]); m.vidrio(V3, vl, marco=.022, hundido=.008)
caja(V3, V(WM - .010, 1.87, .62), (.008, .25, .012), "goma", .003, pasos=1)
for s in (-1, 1): caja(it, V(s * .925, 1.26, M1 - .075), (.075, .28, .035), BLANCO, .008, pasos=1)      # tapa de adentro de los faros
# puertas de atrás: abren hacia afuera, bisagra en el borde
PT = {}
for s, l in ((1, "d"), (-1, "i")):
    d = pieza("puerta_tras_" + l, (s * PU, 1.45, M1 - .01), oxido=.3); PT[l] = d
    m.panel(d, "pintura", [puerta(s)], [vent(s)], espesor=.045, mat_dentro=BLANCO); vv = pieza("vidrio_tras_" + l, (s * .39, 1.81, M1), "puerta_tras_" + l); m.vidrio(vv, vent(s), marco=.020, hundido=.010)
    for y in (.80, 1.45, 2.20): tubo(p, V(s * (PU + .010), y - .05, M1 + .012), V(s * (PU + .010), y + .05, M1 + .012), .012, "cromo", 8); caja(d, V(s * (PU - .055), y, M1 + .004), (.05, .028, .005), "cromo", .004, pasos=1)
    tubo(d, V(s * .075, .72, M1 + .022), V(s * .075, 2.28, M1 + .022), .009, "cromo", 6); caja(d, V(s * .075, 1.32, M1 + .018), (.030, .075, .014), "plastico", .006); caja(d, V(s * .075, 1.32, M1 + .040), (.012, .055, .008), "cromo", .004)
    caja(d, V(s * .40, 1.20, M1 - .055), (.26, .016, .012), "cromo", .006)
    # rayas a tope: chebrones rojos y amarillos
    for i in range(9):
        a, w = -.30 + .17 * i, .085; q = [(a, .66), (a + w, .66), (a + w + .42, 1.08), (a + .42, 1.08)]
        q = recortar(recortar(q, (.02, 0), (1, 0)), (PU - .02, 0), (-1, 0))
        if len(q) > 2 and area(q) > .0005 or len(q) > 2 and area(q) < -.0005: calco(d, m, [(s * x, y) for x, y in (q if s > 0 else q[::-1])], s, "pintura2" if i % 2 else AMA, "atras", .003)
    L = pieza("lente_t" + l, (s * .935, 1.26, M1)); f = lambda y0, y1: Prisma("z", rect(min(s * .8, s * 1.02), y0, max(s * .8, s * 1.02), y1), 2.9, 4)
    luz_trasera(L, m, Tl(s), [(f(1.02, 1.14), "luz_atras"), (f(1.14, 1.27), "luz_giro")], costillas=0, mat_marco="cromo", marco=.008)
letrero(PT["i"], m, "НЕ СПЕШИ", -.40, 1.32, 1, .085, "pintura2", "ancha", .52, cara="atras"); letrero(PT["d"], m, "МЫ ТОЖЕ", .42, 1.32, 1, .085, "pintura2", "ancha", .52, cara="atras")
letrero(p, m, "СКОРАЯ", 0, 2.45, 1, .105, "pintura2", "ancha", cara="atras")
# laterales: franja que sigue desde la cabina, logo, compartimientos, molduras de aluminio
en_costado(R, A, [(-2.36, .985), (-1.75, 1.0), (-.12, 1.0), (-.12, 1.10), (-1.75, 1.10), (-2.30, 1.045)], "pintura2", .003, .003); en_costado(R, A, rect(-2.30, .955, -.12, .972), AZUL, .003, .003)
def curita(q, s, z, y, ang, lar=.20, an=.062, h=.004):
    e = V(0, math.sin(ang), math.cos(ang) * -s); f = V(s, 0, 0).cross(e)
    extruir(q, rect(-lar, -an, lar, an, an * .95, 3), V(s * (WM + h), y, z), e, f, .004, PIEL); extruir(q, rect(-.07, -an * .97, .07, an * .97, .004), V(s * (WM + h + .003), y, z), e, f, .003, color("f0ddc2"))
    for i in (-1, 1):
        for j in range(4): u = V(s * (WM + h + .003), y, z) + e * i * (.105 + .028 * (j % 2)) + f * (-.036 + .024 * j); q.cara([q.vert(u + e * a_ * .005 + f * b_ * .005) for a_, b_ in ((-1, 0), (0, -1), (1, 0), (0, 1))], color("a8764f"))
for s in (-1, 1):
    calco(p, m, rect(M0 + .05, 1.0, M1 - .05, 1.10), s, "pintura2"); calco(p, m, rect(M0 + .05, .955, M1 - .05, .972), s, AZUL)
    letrero(p, m, "СКОРАЯ", 1.80 if s > 0 else 1.62, 1.86, s, .25, "pintura2", "ancha", 1.28); letrero(p, m, "ARRIVING WITHIN THE FIVE-YEAR PLAN", 1.80 if s > 0 else 1.62, 1.645, s, .075, AZUL, "ancha", 1.30)
    letrero(p, m, "ILLNESS IS A FORM OF ABSENTEEISM", 1.50, 1.045, s, .045, BLANCO, "ancha", 1.7, sale=.007)
    disco(p, V(s * (WM + .002), 1.34, 2.72), X * s, .215, .004, AZUL, 32); curita(p, s, 2.72, 1.34, .72); curita(p, s, 2.72, 1.34, -.72, h=.011)
    marcos = [(.05, .56, .60, .93), (.66, .56, 1.28, .93), (2.42, .56, 3.02, .93), (.05, 1.17, .60, 1.52)] + ([(.05, 1.58, .60, 2.30)] if s < 0 else [])
    for z0, y0, z1, y1 in marcos:                              # tapas de compartimientos con su traba
        q = Prisma("x", rect(z0, y0, z1, y1, .03), 0 if s > 0 else -3, 3 if s > 0 else 0); m.panel(p, "goma", [q], [q.mas(-.007)], corrido=.0015, espesor=.001, canto=False)
        g = V(s * (WM + .004), (y0 + y1) / 2, z1 - .07); caja(p, g, (.005, .035, .028), "cromo", .004, pasos=1); caja(p, g + X * s * .006, (.005, .012, .020), "plastico", .003, pasos=1)
    q = Prisma("x", circulo(RT[0], RT[1], RT[2] + .075, 30), 0 if s > 0 else -3, 3 if s > 0 else 0); m.panel(p, "plastico", [q], [arco], corrido=.014, espesor=.02)
    a, b = [[V(s * x, RT[1] + .487 * math.sin(t), RT[0] + .487 * math.cos(t)) for t in [math.pi * (-.12 + 1.24 * i / 18) for i in range(19)]] for x in (WM - .01, .58)]
    loft(p, [a, b] if s > 0 else [b, a], "interior_negro", tapas=False, cerrado=False); 
    for z0, z1 in ((M0 + .04, 1.32), (2.38, M1 - .04)): caja(p, V(s * (WM + .008), .50, (z0 + z1) / 2), (.012, .03, (z1 - z0) / 2), "aluminio", .006, pasos=1)
    caja(p, V(s * (WM + .006), 2.545, (M0 + M1) / 2), (.008, .012, (M1 - M0) / 2 - .06), "aluminio", .004, pasos=1)
    for z in (M0 + .04, M1 - .03): tubo(p, V(s * (WM - .012), YM + .02, z), V(s * (WM - .012), TM - .05, z), .022, "aluminio", 8)
    caja(p, V(s * (WM + .012), 2.37, 1.6), (.014, .05, .11), "metal_osc", .008, pasos=1); caja(lu, V(s * (WM + .026), 2.37, 1.6), (.006, .038, .095), "luz_atras", .006, pasos=1)
# techo: aire acondicionado y ventilador
caja(p, V(0, TM + .10, 1.0), (.42, .09, .36), "pintura", .03); 
for i in range(5): caja(p, V(0, TM + .05 + .022 * i, .635), (.34, .006, .008), "interior_negro", .002, pasos=1)
revolucion(p, V(.35, TM + .01, 2.3), Y, [(.16, 0), (.15, .06), (.10, .085), (0, .09)], "plastico_claro", 18)
# frente del módulo arriba de la cabina
letrero(p, m, "ПОМОЩЬ", 0, 2.43, 1, .14, "pintura2", "ancha", 1.45, cara="frente")
d_ = len(R.capo.v); R.capo.trozo(); letras(R.capo, "ЗДОРОВ", V(0, 5, -2.18), -X, Z, .13, "pintura2", "ancha", .95); pegar(R.capo, c, d_, 1, "arriba")     # se lee de frente
# ---- sirenas: barra en la cabina y destelladores en las esquinas del módulo
zt = -.62; S = barra_sirena(zt, k.techo(zt) + .022, .62, .15, .12)
for z, e in ((M0, -1), (M1, 1)):
    for s in (-1, 1): q = V(s * .90, 2.46, z + e * .012); caja(S, q, (.105, .062, .014), "metal_osc", .008, pasos=1); caja(S, q + Z * e * .016, (.090, .048, .012), "sirena_azul" if s * e < 0 else "sirena_roja", .010)
# ---- paragolpes de atrás con escalón
b = pieza("paragolpes_tras", (0, .45, M1), oxido=.5); caja(b, V(0, .45, M1 + .13), (1.0, .045, .13), "metal", .015); caja(b, V(0, .50, M1 + .13), (.93, .006, .11), "aluminio", .003, pasos=1)
for i in range(16):
    for j in (0, 1): caja(b, V(-.84 + .112 * i + .05 * j, .507, M1 + .085 + .08 * j), (.022, .003, .006), "metal_osc", 0, (V(1, 0, .6 - 1.2 * j).normalized(), Y, V(-.6 + 1.2 * j, 0, 1).normalized()), 1)
for s in (-1, 1): caja(b, V(s * .72, .45, M1 + .265), (.10, .05, .02), "goma", .012); caja(p, V(s * .42, .44, M1 - .02), (.04, .04, .14), "metal_osc", .006, pasos=1)
patente(b, V(0, .45, M1 + .264), Z, "АЙЙ 00-03", .32, .085)
# ================================================================= adentro del módulo
im = it; caja(im, V(0, YF - .022, (M0 + M1) / 2 + .02), (WM - .05, .02, (M1 - M0) / 2 - .05), color("5b6668"), .004, pasos=1); caja(p, V(0, YF - .06, (M0 + M1) / 2 + .02), (WM - .06, .016, (M1 - M0) / 2 - .06), "metal_osc", .004, pasos=1)
for x in (-.75, 0): caja(im, V(x, 2.555, 1.5), (.05, .010, 1.0), "luz_atras", .006, pasos=1)
# mostrador izquierdo (tapa el pasarruedas) y armarios
caja(im, V(-.79, .82, 1.45), (.21, .20, 1.45), color("cfd3cf"), .010); caja(im, V(-.785, 1.03, 1.45), (.225, .015, 1.46), GRIS, .008)
for i in range(5): z = .30 + .575 * i; caja(im, V(-.578, .82, z), (.006, .165, .265), BLANCO, .008, pasos=1); caja(im, V(-.566, .94, z), (.008, .008, .06), "cromo", .003, pasos=1)
x0, x1 = -.985, -.70                                         # armario abierto con estantes
for y in (1.42, 1.80, 2.18): caja(im, V((x0 + x1) / 2, y, 1.45), ((x1 - x0) / 2, .010, 1.30), GRIS, .004, pasos=1)
for z in (.15, .80, 1.45, 2.10, 2.75): caja(im, V((x0 + x1) / 2, 1.80, z), ((x1 - x0) / 2, .385, .010), GRIS, .004, pasos=1)
for y in (1.47, 1.85): tubo(im, V(x1 + .002, y + .03, .15), V(x1 + .002, y + .03, 2.75), .005, "cromo", 5)
random.seed(23); cols = [color(h) for h in ("c4402a", "2f7fb8", "3f9a57", "e8c22a", "f0eee6", "d87fa0", "7a4fa0")]
for y in (1.43, 1.81):
    for b_ in range(4):
        z = .19 + .65 * b_
        while z < .19 + .65 * b_ + .56:
            t = random.random(); q = random.choice(cols); w = random.uniform(.035, .06)
            if t < .45: h = random.uniform(.05, .10); caja(im, V(-.80, y + h, z + w), (.07, h, w), q, 0, pasos=1); caja(im, V(-.729, y + h, z + w), (.002, h * .4, w * .7), BLANCO, 0, pasos=1); z += w * 2 + .012
            elif t < .85: h = random.uniform(.08, .15); revolucion(im, V(-.79, y, z + w * .8), Y, [(w * .75, 0), (w * .75, h), (w * .4, h + .012)], q if random.random() < .6 else color("b5651d"), 8); revolucion(im, V(-.79, y + h + .01, z + w * .8), Y, [(w * .5, 0), (w * .5, .03), (0, .03)], BLANCO, 8); z += w * 1.7 + .012
            else: z += .10
letras(im, "PILLS (MOSTLY)", V(x1 + .003, 2.245, 1.0), -Z, Y, .06, "pintura2", "ancha", 1.0)
caja(im, V((x0 + x1) / 2, 2.245, 1.45), ((x1 - x0) / 2 - .002, .055, 1.30), BLANCO, .004, pasos=1)
# monitor sobre el mostrador, garrafón y botiquín
q = V(-.80, 1.045, 2.50); caja(im, q + V(0, .13, 0), (.10, .13, .16), "plastico_claro", .018); caja(im, q + V(.101, .15, .02), (.003, .085, .11), "interior_negro", .003, pasos=1)
barrido(im, [q + V(.106, .15 + y, .11 - .02 * i) for i, y in enumerate((0, 0, .01, 0, -.02, .06, -.03, 0, 0, 0))], .003, color("44e060"), 4)
caja(im, V(-.80, 1.13, .55), (.10, .085, .16), "pintura2", .02); extruir(im, [(.05 * x, .05 * y) for x, y in ((-.35, 1), (-.35, .35), (-1, .35), (-1, -.35), (-.35, -.35), (-.35, -1), (.35, -1), (.35, -.35), (1, -.35), (1, .35), (.35, .35), (.35, 1))], V(-.698, 1.13, .55), Z, Y, .004, BLANCO)
# banco derecho para dos, sobre el otro pasarruedas
caja(im, V(.79, .80, 1.55), (.205, .18, 1.10), color("cfd3cf"), .010); cojin(im, V(.77, 1.02, 1.55), (Z, Y, X), (1.09, .045, .215), AZUL, 2, 18, 5); cojin(im, V(.965, 1.38, 1.55), (Z, -X, Y), (1.09, .035, .16), AZUL, 2, 18, 5)
for n, z in ((3, 1.12), (4, 1.95)):
    marca("asiento_%d" % n, V(.80, 1.13, z), V(-1, 0, 0)); marca("asiento_%d_pie" % n, V(.33, YF, z), V(-1, 0, 0))
    for d in (-.13, .13): barrido(im, [V(.925, 1.50, z + d), V(.922, 1.28, z + d * .95), V(.88, 1.07, z + d)], .012, "plastico", 5, ovalo=(1, .3), giro_ref=X)
tubo(im, V(.30, 2.44, .35), V(.30, 2.44, 2.75), .013, "cromo", 8)
for z in (.35, 1.55, 2.75): tubo(im, V(.30, 2.44, z), V(.30, 2.57, z), .010, "cromo", 6)
# cartel, tubo de oxígeno y suero colgado
caja(im, V(-.72, 1.32, .028), (.17, .16, .006), BLANCO, .004, pasos=1); letras(im, "DO NOT\nLICK THE\nPATIENT", V(-.72, 1.32, .036), X, Y, .22, "pintura2", "ancha", .28)
q = V(.80, YF, .16); revolucion(im, q, Y, [(.085, 0), (.09, .03), (.09, .78), (.06, .86), (.03, .89)], color("3f9a57"), 16); revolucion(im, q + Y * .89, Y, [(.025, 0), (.03, .05), (0, .06)], "cromo", 10); disco(im, q + V(-.04, .95, .0), X, .035, .02, "cromo", 12)
for y in (.30, .68): caja(im, q + V(0, y, -.02), (.10, .015, .10), "metal_osc", .006, pasos=1)
q = V(.30, 2.42, 2.35); barrido(im, bezier(q, q + V(0, -.04, .0), q + V(0, -.06, 0), 4), .003, "cromo", 4); caja(im, q + V(0, -.16, 0), (.055, .09, .016), "vidrio_claro", .014); caja(im, q + V(0, -.19, 0), (.045, .055, .008), color("e8c22a"), .006, pasos=1)
barrido(im, bezier3(q + V(0, -.25, 0), q + V(0, -.6, 0), q + V(-.1, -.9, .05), q + V(-.38, -1.25, .0), 10), .0035, "vidrio_claro", 4)
# ---- camilla (pieza propia: sale rodando hacia atrás)
cx, z0, z1 = -.27, .72, 2.72; K = pieza("camilla", (cx, YF, (z0 + z1) / 2), oxido=.1); yc = .98
for s in (-1, 1):
    x = cx + s * .27; tubo(K, V(x, yc, z0), V(x, yc, z1), .016, "cromo", 8); tubo(K, V(x * 1 - s * .03, .78, z0 + .15), V(x - s * .03, .78, z1 - .15), .014, "cromo", 8)
    for a_, b_ in ((z0 + .25, z1 - .45), (z1 - .25, z0 + .45)): tubo(K, V(x - s * .015, yc, a_), V(x - s * .015, .70, b_), .013, AMA, 8)
    barrido(K, codos([V(x + s * .012, yc, 1.55), V(x + s * .012, yc + .16, 1.55), V(x + s * .012, yc + .16, 2.10), V(x + s * .012, yc, 2.10)], .05, 3), .010, "cromo", 6)
    for z in (z0 + .30, z1 - .30): tubo(K, V(x - s * .02, .78, z), V(x - s * .02, .69, z), .012, "cromo", 6); disco(K, V(x - s * .02, YF + .062, z), X, .062, .03, "goma", 16, bisel=.006); disco(K, V(x - s * .02, YF + .062, z), X, .030, .036, "cromo", 10)
for z in (z0, z1): tubo(K, V(cx - .27, yc, z), V(cx + .27, yc, z), .016, "cromo", 8)
for z in (z0 + .15, z1 - .15): tubo(K, V(cx - .24, .78, z), V(cx + .24, .78, z), .013, "cromo", 6)
cojin(K, V(cx, yc + .055, 1.98), (X, Y, Z), (.255, .045, .72), BLANCO, 3, 20, 8); inc = V(0, .42, -.907).normalized()
cojin(K, V(cx, yc + .175, 1.00), (X, V(0, .907, .42), inc), (.255, .045, .29), BLANCO, 2, 20, 8); cojin(K, V(cx, yc + .30, .93), (X, V(0, .907, .42), inc), (.17, .05, .12), color("a9c7dd"), 0, 18, 8)
tubo(K, V(cx - .22, yc + .01, .90), V(cx - .22, yc + .16, .90), .010, "cromo", 6); tubo(K, V(cx + .22, yc + .01, .90), V(cx + .22, yc + .16, .90), .010, "cromo", 6)
for z in (1.50, 2.25): caja(K, V(cx, yc + .103, z), (.262, .005, .028), NAR, .003, pasos=1); caja(K, V(cx, yc + .110, z), (.032, .006, .034), "cromo", .004, pasos=1)
marca("camilla_cuerpo", V(cx, yc + .12, 1.75), V(0, 0, 1))
# ---- marcas que faltaban
marca("tanque", V(-WM, .74, .36), V(-1, 0, 0)); marca("escape", V(-WM + .05, .36, 1.12), V(-1, 0, 0)); marca("trepar_4", V(0, 0, M1 + .32), V(0, 0, -1))
tubo(p, V(-.35, .37, .9), V(-1.02, .37, 1.10), .032, "metal", 10)
disco(p, V(-WM - .002, .74, .36), X, .075, .004, "goma", 24); disco(p, V(-WM - .005, .74, .36), X, .068, .004, "pintura", 24)
letrero(p, m, "DIESEL. NOT VODKA.", .325, .61, -1, .026, AZUL, "ancha", .40)
fin("ambulancia", ((.55, 1.9, 5.4), (-.05, 1.35, 1.5), 26), ((3.2, 1.6, -4.4), (0, 1.2, -1.2), 40), ((-.46, 1.60, -.78), (-.46, 1.25, -1.7), 16), ((.75, 1.75, .25), (-.6, 1.2, 1.9), 18))
