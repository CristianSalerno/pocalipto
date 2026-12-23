"""24 · Reparto: furgón de correo cuadrado y eléctrico. "Oops! Express": casi siempre llega, casi nunca entero."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from medianos import *
from extras_autos import en_costado, enchufe
import letras_rusas; letras_rusas.instalar(globals())
empezar(); colores("8fb0b5", "e6d9b8")
RD, RT = (-1.62, .345, .415), (1.62, .345, .415)
ZR, PI, YB, W0, W1, MT = 2.66, .56, .575, .755, .745, .17
tubito = rect(-.42, .70, .42, .80, .045)
A = dict(
    cuerpo=dict(n=(10, 5, 18), zf=-2.46, zr=2.70, ancho=.985, hombro=[(-2.46, .93), (-2.05, 1.03), (-1.6, 1.08), (2.70, 1.08)], bajo=[(-2.46, .36), (-1.7, .33), (1.7, .33), (2.70, .40)],
        perfil=[(0, .04), (.12, .012), (.45, 0), (.85, 0), (1, .006)], frente=[(0, .06), (.25, .01), (.55, .0), (1, .045)], cola=[(0, .02), (.2, 0), (1, 0)],
        ruedas=[RD, RT], aleta=.022, corona=.03, rf=(.30, .28), rr=(.10, .09), comba_f=.10, comba_r=.0, canto=.045),
    cabina=dict(n=(10, 5, 18), z_parabrisas=(-1.98, -1.60), z_luneta=(2.66, 2.655), y_bajo=1.045, techo=[(-1.60, 2.30), (-1.15, 2.42), (2.66, 2.42)], ancho=(.968, .935), corona=.05, canto=.08, comba_f=.11, comba_r=.0, rf=(.22, .20), rr=(.12, .10), curva_luneta=0, panza=.006),
    rueda=dict(seg=22, r=.345, ancho=.205, llanta="taza"), trocha=.845,
    puertas=[(-1.13, -.26)], zocalo=.08, ventana=(.08, .05, .045, .26), parante=.06, parabrisas=(.085, .05, .16),
    hueco=(-1.75, 2.60, .925), capo=(.93, -2.02, .74, .82), cola="porton", tapa_cola=(YB, W0, W1, MT), luneta=None,
    faros=[(circulo(.70, .765, .098, 26), dict(mat_marco="cromo", marco=.018, focos=1)), (rect(.60, .60, .82, .645, .018), dict(giro_en=rect(.603, .603, .817, .642, .016), focos=1, marco=.007))],
    traseras=[(rect(.805, .70, .935, 1.00, .02), [(rect(.78, .70, 1, .80), "luz_atras"), (rect(.78, .80, 1, .90), "luz_giro")], dict(costillas=0, mat_marco="cromo", marco=.007))],
    parrillas=[(tubito, dict(tipo="h", n=2, mat="cromo", mat_marco="cromo", marco=.014, fondo=.05))],
    del_paragolpes=dict(y0=.35, y1=.575, z=-2.02, mat="plastico"), espejos="camion", mat_espejo="plastico",
    piso=PI, piso_atras=PI, cadera=(.46, .98, -.70), sin_palanca=True, automatico=True, tablero=dict(tipo="noventa"), volante=dict(centro=(-.46, 1.27, -1.21), r=.19), tela="tela", tapiz_puerta="plastico_claro", dentro="plastico", techo_dentro="plastico_claro",
    patente="ХЛБ 04-15", patente_y=(.47, None), antena=False, motor="electrico", y_motor=.62, tapa_tanque=False, manivela=False)
R = auto(A); p, it, c, k = R.p, R.i, R.c, R.k
CART, CART2, CINTA, TINTA, GRIS, ROJO, AZUL = color("b98d5c"), color("a2774a"), color("dcc48e"), color("3a2f3f"), color("8d9698"), color("c23a2c"), color("2f7fa8")
bandeja(R, -.70 - .86, c.hombro(-1.90) + .037, .86, y_vidrio=1.115)
# ================================================================= puertas de atrás (en lugar del portón)
PIEZAS.pop("baul"); yt = k.techo(ZR) - MT; ym = 1.06
for s, l in ((1, "d"), (-1, "i")):
    d = pieza("puerta_tras_" + l, (s * W0, 1.40, 2.69), oxido=.3)
    q = [(s * .003, YB), (s * W0, YB), (s * W0 * .99, 1.08), (s * W1, yt), (s * .003, yt)]; q = redondear(q if s > 0 else q[::-1], .03, 4); pr = Prisma("z", q, 2.36, 4)
    ve = Prisma("z", redondear([(s * a, b) for a, b in (rect(.13, 1.45, .62, 1.98) if s > 0 else rect(.13, 1.45, .62, 1.98)[::-1])], .06, 4), 2.36, 4); hu = Prisma("y", rect(-.925, -1.75, .925, 2.60), .71, 3)
    c.panel(d, "pintura", [pr], [hu], espesor=.035, mat_dentro="plastico_claro"); k.panel(d, "pintura", [pr], [ve], espesor=.035, mat_dentro="plastico_claro")
    vv = pieza("vidrio_tras_" + l, (s * .375, 1.72, 2.67), "puerta_tras_" + l); k.vidrio(vv, ve, marco=.020, hundido=.010)
    for y in (.72, 1.32, 2.10):
        o = (c if y < 1.05 else k).punto_frente(s * (W0 - .05), y, True)[0]; caja(d, o + V(0, 0, .004), (.05, .026, .005), "cromo", .004, pasos=1); tubo(p, V(s * (W0 + .012), y - .05, o.z + .010), V(s * (W0 + .012), y + .05, o.z + .010), .012, "cromo", 8)
    z = 2.715; tubo(d, V(s * .07, .66, z), V(s * .07, 2.16, z), .009, "cromo", 6)
    for y in (.66, 1.12, 2.16): caja(d, V(s * .07, y, z - .012), (.022, .018, .018), "cromo", .004, pasos=1)
    caja(d, V(s * .07, 1.27, z), (.028, .07, .014), "plastico", .006); caja(d, V(s * .07, 1.27, z + .022), (.011, .05, .008), "cromo", .004)
    caja(d, V(s * .38, 1.24, 2.60), (.22, .015, .012), "cromo", .006)
    for y in (.71, 1.055): caja(d, V(s * .375, y, 2.605), (.355, .040, .026), "plastico_claro", .004, pasos=1)   # travesaños de adentro
    if s > 0: caja(d, V(0, 1.42, 2.628), (.022, .76, .008), "goma", .003, pasos=1)                              # burlete que tapa la rendija
letrero(PIEZAS["puerta_tras_i"], k, "QUEUE", -.365, 1.31, 1, .080, "pintura2", "ancha", .44, cara="atras", sale=.005); letrero(PIEZAS["puerta_tras_d"], k, "STARTS HERE", .365, 1.31, 1, .080, "pintura2", "ancha", .44, cara="atras", sale=.005)
letrero(PIEZAS["puerta_tras_i"], c, "BREAD TOMORROW", -.40, .90, 1, .048, "pintura2", "ancha", .53, cara="atras"); letrero(PIEZAS["puerta_tras_d"], c, "BREAD YESTERDAY", .40, .90, 1, .048, "pintura2", "ancha", .53, cara="atras")
# ================================================================= pintura: panza crema, línea y mascota
en_costado(R, A, [(-2.30, .33), (2.68, .33), (2.68, .70), (-2.30, .70)], "pintura2", .003, .003); en_costado(R, A, rect(-2.24, .735, 2.66, .760), "pintura2", .003, .003)
for s in (-1, 1):                                              # cinta de aluminio en la unión de la caja con el techo alto
    a = [k.punto_costado(z, 1.12, s)[0] + X * s * .004 for z in (-.20, .5, 1.2, 1.9, 2.50)]; barrido(p, a, .013, "aluminio", 5, ovalo=(1, .5), giro_ref=Y)
def mascota(q, s, z, y, h):
    """Caja de cartón asustada, con una alita sana y la otra vendada."""
    P = lambda a, b, d=0: k.punto_costado(z - s * a * h, y + b * h, s)[0] + X * s * (.005 + d); ea, eb = -Z * s, Y
    q.trozo()
    def f(pol, m, d=0):                                        # solo la cara de afuera y bien pegada: si sobresale, mancha la chapa de sombra
        ar = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(pol, pol[1:] + pol[:1])); pl = pol if ar > 0 else pol[::-1]
        q.cara([q.vert(P(a, b, d * .42 - .0035)) for a, b in pl], m)
    for e in (-1, 1):                                          # alas
        for i, (lar, an) in enumerate(((.95, .55), (.86, .28), (.68, .04))): g = [(e * .50, .30 - .18 * i), (e * lar, an + .06), (e * (lar + .04), an - .03), (e * .50, .10 - .16 * i)]; f(g if e > 0 else g[::-1], "pintura2", .001 * i)
    f([(-.62, -.02), (-.52, .06), (-.80, .46), (-.90, .38)], CINTA, .005)
    f(rect(-.52, -.52, .52, .42, .03, 2), CART, .004); f([(-.52, .42), (.52, .42), (.74, .62), (-.30, .62)], CART2, .004); f([(-.52, .42), (-.30, .62), (-.70, .70), (-.86, .52)], CART, .005)
    f([(-.10, -.52), (.10, -.52), (.10, -.30), (-.10, -.30)], CINTA, .007)
    for e in (-1, 1):
        n_ = 18; f([(e * .21 + .145 * math.cos(2 * math.pi * i / n_), .13 + .18 * math.sin(2 * math.pi * i / n_)) for i in range(n_)], color("fbf8ee"), .008); f([(e * .21 + .05 + .055 * math.cos(2 * math.pi * i / 10), .09 + .07 * math.sin(2 * math.pi * i / 10)) for i in range(10)], TINTA, .010)
        g = [(e * .06, .33), (e * .36, .27), (e * .37, .32), (e * .07, .39)]; f(g if e < 0 else g[::-1], TINTA, .010)
    f([(.20 * math.cos(math.pi * i / 10), -.24 + .11 * math.sin(math.pi * i / 10)) for i in range(11)], TINTA, .008); f(rect(-.11, -.232, .11, -.19), color("fbf8ee"), .010)
    f([(.40, .02), (.46, -.10), (.40, -.15), (.34, -.10)], AZUL, .010)                # gota de sudor
for s in (-1, 1):
    zm, zt = (.33, 1.52) if s < 0 else (2.02, .82)
    mascota(p, s, zm, 1.70, .36)
    letrero(p, k, "ХЛЕБ", zt, 1.86, s, .36, "pintura2", "gorda", 1.36, sale=.005); letrero(p, k, "НАРОДУ", zt, 1.575, s, .13, "pintura2", "ancha", 1.30, sale=.005)
    letrero(p, k, "ONE LOAF PER FAMILY. ONE FAMILY PER LOAF.", zt, 1.34, s, .055, "pintura2", "ancha", 1.42, sale=.005)
    letrero(p, c, "100% FRESH IN THE REPORT", .50, .53, s, .070, TINTA, "ancha", 1.30, sale=.006)
letrero(p, k, "ХЛЕБ", 0, 2.165, 1, .085, "pintura2", "ancha", .95, cara="frente", sale=.006); letrero(p, k, "ХЛЕБ", 0, 2.325, 1, .075, "pintura2", "ancha", .95, cara="atras", sale=.006)
enchufe(R, 2.36, .87, -1); MARCAS[:] = [m for m in MARCAS if m[0] not in ("tanque", "escape", "trepar_4")]
marca("tanque", c.punto_costado(2.36, .87, -1)[0], V(-1, 0, 0)); marca("trepar_4", V(0, 0, 3.0), V(0, 0, -1))
# techo: luces de posición, tapa de ventilación y el paquete que nadie encontró
for x in (-.55, 0, .55): q = V(x, k.punto_arriba(x, -1.30)[0].y, -1.30); caja(p, q, (.05, .022, .035), "plastico", .010, pasos=1); caja(R.l, q + V(0, .008, -.030), (.040, .016, .014), "luz_giro", .006, pasos=1)
q = k.punto_arriba(0, .2)[0]; caja(p, q + Y * .03, (.26, .035, .26), "plastico_claro", .015); 
q = k.punto_arriba(.28, 1.55)[0]; giro_ = .35; ej = (V(math.cos(giro_), 0, -math.sin(giro_)), Y, V(math.sin(giro_), 0, math.cos(giro_)))
caja(p, q + Y * .13, (.24, .13, .19), CART, .008, ej, 1); caja(p, q + Y * .13, (.035, .133, .193), CINTA, 0, ej, 1); letras(p, "STALE", q + Y * .13 + ej[2] * .195 + ej[0] * .0, ej[0], Y, .065, ROJO, "ancha", .36)
for d in (-.13, .13): barrido(p, codos([V(-.05, q.y - .02, 1.55 + d) if False else q + ej[0] * -.27 + ej[2] * d - Y * .01, q + ej[0] * -.245 + ej[2] * d + Y * .264, q + ej[0] * .245 + ej[2] * d + Y * .264, q + ej[0] * .27 + ej[2] * d - Y * .01], .02, 2), .008, "goma", 4)
# paragolpes de atrás: escalón
b = pieza("paragolpes_tras", (0, .45, 2.70), oxido=.5); caja(b, V(0, .43, 2.80), (.93, .045, .11), "plastico", .018); caja(b, V(0, .478, 2.80), (.86, .006, .085), "aluminio", .003, pasos=1)
for i in range(15): caja(b, V(-.77 + .11 * i, .485, 2.80), (.010, .003, .065), "metal_osc", 0, pasos=1)
for s in (-1, 1): caja(b, V(s * .66, .43, 2.915), (.09, .05, .018), "goma", .012); caja(p, V(s * .42, .42, 2.62), (.04, .035, .12), "metal_osc", .006, pasos=1)
patente(b, V(0, .43, 2.914), Z, "ХЛБ 04-15", .32, .085)
# ================================================================= adentro: piso, estantes y paquetes
Z0, Z1 = -.12, 2.56; caja(it, V(0, PI + .004, (Z0 + Z1) / 2), (.90, .010, (Z1 - Z0) / 2), color("77685a"), .002, pasos=1)
for i in range(-3, 4): caja(it, V(i * .24, PI + .016, (Z0 + Z1) / 2), (.010, .004, (Z1 - Z0) / 2 - .02), "aluminio", 0, pasos=1)
alturas = (.86, 1.30, 1.74); xa, xb = .56, .915
for s in (-1, 1):
    for z in (Z0 + .02, .78, 1.66, Z1 - .04):
        for x in (xa, xb - .01): caja(it, V(s * x, (PI + 2.16) / 2, z), (.014, (2.16 - PI) / 2, .014), GRIS, 0, pasos=1)
        caja(it, V(s * (xa + xb) / 2, 2.15, z), ((xb - xa) / 2, .012, .012), GRIS, 0, pasos=1)
    for y in alturas:
        caja(it, V(s * (xa + xb) / 2, y, (Z0 + Z1) / 2), ((xb - xa) / 2, .010, (Z1 - Z0) / 2 - .01), GRIS, .003, pasos=1); caja(it, V(s * xa, y + .035, (Z0 + Z1) / 2), (.005, .030, (Z1 - Z0) / 2 - .01), GRIS, .003, pasos=1)
random.seed(24)
def paquete(q, centro, med, giro_=0.0, mat=CART, cinta=CINTA, lado=-1):
    """Caja cerrada con cinta y etiqueta mirando al pasillo (lado = signo de x hacia donde mira)."""
    e = (V(math.cos(giro_), 0, -math.sin(giro_)), Y, V(math.sin(giro_), 0, math.cos(giro_))); a, h, l_ = med; o = V(*centro)
    caja(q, o, med, mat, .005, e, 1); w = min(.028, l_ * .3)
    caja(q, o, (a + .0015, h + .0015, w), cinta, 0, e, 1)
    n = e[0] * lado; ea = Y.cross(n); u = o + n * (a + .002) + ea * l_ * .52 - Y * h * .25
    extruir(q, rect(-l_ * .34, -h * .38, l_ * .34, h * .38), u, ea, Y, .002, color("f4f0e4")); extruir(q, rect(-l_ * .26, -h * .22, l_ * .26, -h * .06), u + n * .001, ea, Y, .002, TINTA)
mats = [CART, CART, CART2, CART, color("cfae7e"), color("e8e2d2"), color("7f9fae")]; N = 0; LUG = {(-1, 0, 1), (1, 0, 2), (-1, 1, 3), (1, 1, 0), (-1, 0, 4), (1, 1, 4)}
for s in (-1, 1):
    for i, y in enumerate(alturas):
        z = Z0 + .06; j = 0
        while z < Z1 - .30:
            l_ = random.uniform(.12, .23); h = random.uniform(.08, .165); a = random.uniform(.11, .15); m_ = random.choice(mats); g = random.uniform(-.10, .10)
            if z + 2 * l_ > Z1 - .06: break
            o = V(s * (xa + .025 + a + .015), y + .012 + h, z + l_)
            if (s, i, j) in LUG: N += 1; paquete(pieza("paquete_%d" % N, o), o, (a, h, l_), g, m_, lado=-s)
            elif random.random() < .86:
                paquete(it, o, (a, h, l_), g, m_, lado=-s)
                if h < .115 and random.random() < .7: h2 = .05; paquete(it, o + Y * (h + h2 + .002), (a * .8, h2, l_ * .7), -g * 2, random.choice(mats), lado=-s)
            z += 2 * l_ + .045; j += 1
for (x, z, a, h, l_, g, m_) in ((.70, 2.20, .15, .12, .20, .12, CART), (-.72, .25, .14, .12, .22, -.08, CART2), (.72, .35, .15, .11, .24, .05, CART)): paquete(it, V(x, PI + .016 + h, z), (a, h, l_), g, m_, lado=-1 if x > 0 else 1)
# mata sellos, sacos de cartas y cartel de la cabina
for x, z, r in ((-.70, 2.18, .15), (.40, -.02, .14)):
    revolucion(it, V(x, PI + .014, z), Y, [(r * .8, 0), (r, .06), (r * 1.02, .18), (r * .8, .27), (r * .35, .31), (r * .5, .36), (0, .33)], color("c9b48c"), 14); barrido(it, circulo3(V(x, PI + .322, z), Y, r * .38, 10) if "circulo3" in globals() else [V(x + r * .38 * math.cos(t), PI + .322, z + r * .38 * math.sin(t)) for t in [2 * math.pi * i / 10 for i in range(10)]], .008, ROJO, 4, cerrado=True)
for s in (-1, 1): caja(it, V(s * .58, 2.40, 1.2), (.03, .010, .8), color("f4f0e0"), .004, pasos=1)
q = V(0, 2.02, Z0 + .01); caja(it, q, (.54, .10, .008), "pintura2", .004, pasos=1); letras(it, "THROW GENTLY", q - Z * .010, -X, Y, .085, ROJO, "ancha", .92); letras(it, "ALREADY COUNTED TWICE", q + Z * .010, X, Y, .055, TINTA, "ancha", .95)
for s in (-1, 1): caja(it, V(s * .50, 2.24, Z0 + .01), (.010, .14, .010), GRIS, 0, pasos=1)
fin("reparto", ((.9, 1.95, 5.6), (-.05, 1.25, 1.5), 28), ((3.4, 1.6, -4.4), (.2, 1.15, -.9), 34), ((-.46, 1.60, -.86), (-.46, 1.27, -1.7), 16), ((.0, 1.75, -.35), (.1, 1.2, 2.4), 16))
