"""11 · Moto de motocross YEET 450, número 66. Dos plazas. La horquilla y la rueda delantera son hijas del manillar."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from dosruedas import *
import letras_rusas; letras_rusas.instalar(globals())
empezar()
rd, rt = .345, .335; cd, ct = V(0, rd, -.74), V(0, rt, .74)
em = V(0, .891, .454).normalized(); H0 = V(0, .90, -.42); fm = V(0, em.z, -em.y)
def M(d, x=0, f=0): return H0 + em * d + X * x + fm * f
p = pieza("carroceria", (0, 0, 0), oxido=.10); m = pieza("manillar", H0, arriba=em, oxido=.05)
PT, CR, NE, AMA = "pintura", color("ece6d6"), "plastico", color("f4b820")

# --- cuadro
tubo(p, M(-.085), M(.075), .034, "metal_osc", 16)
barrido(p, codos([M(.03, 0, -.02), V(0, .87, -.18), V(0, .80, .20), V(0, .60, .24)], .06), .026, "metal_osc", 10)
for s in (-1, 1):
    barrido(p, codos([M(-.06, s * .012, -.01), V(s * .055, .52, -.262), V(s * .070, .215, -.215), V(s * .075, .205, .14), V(s * .080, .40, .215), V(s * .05, .72, .235)], .06), .0165, "metal_osc", 9)
    barrido(p, [V(s * .035, .80, .18), V(s * .050, .845, .42), V(s * .040, .88, .74)], .0125, "metal_osc", 8); tubo(p, V(s * .075, .50, .225), V(s * .050, .845, .46), .011, "metal_osc", 8)
    barrido(p, [V(s * .078, .40, .215), V(s * .088, .375, .40), V(s * .098, rt, .77)], [.030, .027, .020], "aluminio", 10, ovalo=(.55, 1.15), giro_ref=X)      # basculante
    disco(p, V(s * .092, .40, .215), X, .026, .012, "metal", 14, bisel=.003); caja(p, V(s * .101, rt, .755), (.010, .026, .038), "aluminio", .006); tornillo(p, V(s * .110, rt, .74), X * s, .014)
tubo(p, V(-.085, .385, .385), V(.085, .385, .385), .020, "aluminio", 10)
amortiguador(p, V(0, .425, .335), V(0, .775, .205), .036, 6, AMA, grosor=.0065)

# --- motor
revolucion(p, V(0, .345, .055), X, [(0, -.105), (.070, -.105), (.088, -.092), (.098, -.05), (.102, 0), (.098, .06), (.088, .098), (.066, .112), (0, .112)], "aluminio", 24)
revolucion(p, V(0, .325, -.085), X, [(0, -.098), (.066, -.098), (.082, -.085), (.092, -.04), (.092, .05), (.082, .092), (.062, .104), (0, .104)], "metal_osc", 24)
caja(p, V(0, .295, -.01), (.082, .075, .150), "metal_osc", .025)
for c, r, x in ((V(0, .345, .055), .062, .114), (V(0, .325, -.085), .056, .106)):
    disco(p, c + X * x, X, r, .008, NE, 22, bisel=.003)
    for i in range(5): a = 2 * math.pi * i / 5; tornillo(p, c + X * (x + .003) + V(0, math.cos(a), math.sin(a)) * r * .84, X, .0055)
cilindro(p, V(0, .425, -.075), V(0, .640, -.130), .078, .082, 7, "aluminio"); caja(p, V(0, .672, -.138), (.070, .036, .068), "aluminio", .014, (X, V(0, .97, -.24), V(0, .24, .97)))
for s in (-1, 1): tornillo(p, V(s * .048, .705, -.135), V(0, .97, -.24), .009)
cable(p, [V(0, .705, -.15), V(.03, .77, -.13), V(.02, .80, -.06)], .005); tubo(p, V(0, .66, -.075), V(0, .675, .06), .026, "goma", 12); tubo(p, V(0, .675, .05), V(0, .68, .115), .036, "metal_osc", 14); caja(p, V(0, .69, .165), (.055, .06, .05), NE, .02)
barrido(p, codos([V(.105, .345, .10), V(.150, .345, .105), V(.150, .52, .165)], .02), .008, "metal", 7); tubo(p, V(.140, .52, .165), V(.175, .525, .166), .010, "goma", 8)                       # patada
barrido(p, codos([V(-.105, .33, .06), V(-.130, .33, .05), V(-.135, .315, -.10)], .02), .006, "metal", 7); tubo(p, V(-.13, .315, -.10), V(-.165, .315, -.10), .009, "goma", 8)
extruir(p, redondear([(-.20, .235), (-.255, .33), (-.245, .345), (-.18, .222), (.10, .195), (.10, .185), (-.19, .200)], .008), V(0, 0, 0), Z, Y, .15, "aluminio", .003)                       # cubrecárter
# caño de escape por la derecha
pts = suave([V(.02, .655, -.20), V(.045, .60, -.285), V(.105, .47, -.255), V(.128, .43, -.10), V(.125, .50, .10), V(.130, .61, .28), V(.152, .655, .40)], 5)
barrido(p, pts, .021, "oxido" if False else color("8a7a68"), 10); disco(p, V(.02, .66, -.195), V(0, .5, -.9), .032, .012, "metal", 12)
a, b = V(.152, .652, .385), V(.166, .775, .80); d = (b - a).normalized()
loft(p, [superelipse(a + d * k, X, d.cross(X), .044 * q, .056 * q, 2.6, 18) for k, q in ((0, .45), (.05, .95), (.07, 1), (.37, 1), (.39, .95), (.425, .62))], "aluminio")
for k in (.075, .355): loft(p, [superelipse(a + d * (k + h), X, d.cross(X), .0465, .0585, 2.6, 18) for h in (-.009, .009)], "metal_osc")
tubo(p, a + d * .41, a + d * .455, .020, "metal_osc", 12); disco(p, a + d * .456, d, .015, .002, "interior_negro", 12); tubo(p, a + d * .22, V(.045, .82, .56), .008, "metal_osc", 6)
pintado(p, "ГРОМ", a + d * .215 + X * .0450, Z * -1 if False else -d, d.cross(X) * (1 if d.cross(X).y > 0 else -1), .045, "interior_negro", fuente="Bungee-Regular.ttf")

# --- cadena (izquierda)
xc = -.062; corona(p, V(xc, .36, .165), .034, 11, "metal_osc", .005, 0); cadena(p, (.36, .165), .034, (ct.y, ct.z), .095, xc, .034)

# --- tanque, aletas, radiadores
tk = forma(p, [(-.375, .885, .030, .035, .045, 2.6), (-.34, .895, .080, .060, .070, 2.8), (-.24, .905, .118, .070, .110, 3), (-.10, .895, .112, .062, .110, 3), (.04, .875, .075, .040, .080, 2.8), (.12, .865, .05, .02, .05, 2.6)], PT, 18, 20)
revolucion(p, V(0, .966, -.225), V(0, 1, -.02), [(0, 0), (.034, 0), (.036, .006), (.036, .018), (.030, .024), (0, .024)], AMA, 16); cable(p, [V(0, .985, -.225), V(0, 1.02, -.27), M(.10, .02, -.045)], .0035)
for s in (-1, 1):
    caja(p, V(s * .105, .725, -.265), (.034, .115, .020), "aluminio", .006)
    for i in range(7): caja(p, V(s * .105, .635 + .030 * i, -.287), (.028, .0035, .004), NE, 0, pasos=1)
    est = [(-.455, .770, .010, .055, .075, 2.4), (-.40, .775, .024, .100, .130, 2.8), (-.28, .795, .026, .125, .165, 3), (-.14, .820, .022, .105, .150, 3), (.02, .850, .016, .070, .090, 2.8), (.14, .865, .008, .035, .040, 2.4)]
    al = forma(p, est, PT, 13, 12, x0=s * .132)
    pol = [(-.43, .735), (-.33, .655), (-.17, .69), (.00, .775), (-.11, .775), (-.22, .735), (-.33, .72)]
    calco(p, al, redondear(pol, .008, 2), AMA, [s], .0015)
    c = V(s * .16, .838, -.215); g = V(0, .16, 1).normalized(); texto_en(p, al, "ПЧЕЛА", c, g * -s, V(0, 1, -.16).normalized(), .085, CR, ancho_max=.27)
    texto_en(p, al, "125", V(s * .16, .765, -.13), g * -s, V(0, 1, -.16).normalized(), .036, NE, fuente="RussoOne-Regular.ttf")
# --- asiento, laterales con número, cola
sl = forma(p, [(-.17, .925, .035, .022, .03, 2.8), (-.10, .920, .062, .028, .04, 3.2), (.10, .895, .078, .032, .045, 3.6), (.32, .900, .088, .034, .045, 3.8), (.52, .920, .090, .034, .045, 3.8), (.68, .935, .070, .028, .03, 3.2), (.72, .938, .045, .015, .015, 2.8)], "tela", 14, 16)
for z in (.24, .30, .36, .42, .48, .54): barrido(p, [sl.punto_arriba(x, z)[0] for x in (-.066, -.03, 0, .03, .066)], .0042, NE, 5)
cola = forma(p, [(.40, .868, .085, .020, .035, 3.4), (.60, .895, .088, .016, .022, 3), (.80, .935, .080, .012, .010, 2.6), (.98, .985, .062, .009, .007, 2.6), (1.10, 1.020, .036, .006, .005, 2.4)], PT, 9, 14)
c = V(0, .97, .90); texto_en(p, cola, "COMMITTEE SAID NO", c, X, V(0, .27, -.96), .030, CR, ancho_max=.12); caja(p, V(0, .984, 1.03), (.034, .012, .010), "luz_trasera", .005, (X, V(0, .96, -.27), V(0, .27, .96)))
for s in (-1, 1):
    la = forma(p, [(.16, .745, .010, .060, .080, 2.6), (.24, .750, .020, .095, .105, 3), (.42, .775, .022, .090, .095, 3), (.62, .845, .012, .040, .045, 2.6)], CR, 9, 12, x0=s * .102)
    texto_en(p, la, "66", V(s * .14, .760, .315), Z * -s, Y, .115, NE, fuente="RussoOne-Regular.ttf")
    estribera(p, V(s * .082, .345, .185), V(s * .205, .350, .185), .013, "metal"); estribera(p, V(s * .092, .505, .47), V(s * .205, .510, .47), .013); tubo(p, V(s * .078, .56, .255), V(s * .094, .505, .47), .009, "metal_osc", 8); tubo(p, V(s * .050, .845, .47), V(s * .094, .505, .47), .009, "metal_osc", 8)
    barrido(p, codos([V(s * .095, .885, .44), V(s * .118, .915, .50), V(s * .112, .945, .66), V(s * .06, .915, .73)], .03), .0085, "metal", 8)       # agarradera del de atrás
tubo(p, V(-.10, .25, .12), V(-.128, .30, .44), .009, "metal", 8); caja(p, V(-.130, .302, .455), (.012, .006, .022), "metal", .003)                  # pata, plegada

# --- rueda trasera
for nm, c, r, an, pa in (("rueda_t", ct, rt, .112, None), ("rueda_d", cd, rd, .088, "manillar")):
    w = rueda_fina(nm, c, r - .0105, an, pa, "tacos", "alambre", 20, mat=AMA, seg=24, cubo=.030, freno_=(1, .105 if pa is None else .125), mat_cubo="metal_osc", oxido=.10)
    if pa is None: corona(w, c + X * xc, .098, 34, AMA, .005, 5)
pinza(p, ct, .105, 1, .080, 75)

# --- horquilla invertida, tijas
for s in (-1, 1):
    x = s * .100; tubo(m, M(.090, x, .036), M(-.38, x, .036), .027, AMA, 14); tubo(m, M(-.375, x, .036), M(-.395, x, .036), .030, NE, 14); tubo(m, M(-.39, x, .036), M(-.60, x, .036), .0195, "cromo", 12)
    caja(m, M(-.637, x, .034), (.017, .045, .026), "aluminio", .009, (X, em, X.cross(em))); tornillo(m, M(.090, x, .036), em, .014, AMA)
    pol = redondear([(-.022, -.23), (.020, -.25), (.026, .0), (-.026, .0)], .01); extruir(m, pol, M(-.385, s * .106, .068), X * s, em, .006, PT, .002)     # protector de barral
    for d in (.060, -.085): disco(m, M(d, x, .036), em, .040, .030 if d > 0 else .036, "metal_osc", 16, bisel=.004)
tubo(m, M(-.638, -.115, .033), M(-.638, .115, .033), .011, "metal", 10)
caja(m, M(.060, 0, .020), (.085, .013, .038), "metal_osc", .007, (X, em, X.cross(em))); caja(m, M(-.085, 0, .020), (.085, .016, .038), "metal_osc", .007, (X, em, X.cross(em))); tornillo(m, M(.074), em, .020, "metal")
pinza(m, cd, .125, 1, .074, 150)
barrido(m, suave([M(.16, .10, .02), M(.05, .135, .07), M(-.25, .135, .06), M(-.55, .13, .0), cd + V(.092, -.07, .10)], 5), .0035, NE, 5)
# guardabarros delantero alto
gu = forma(m, [(-1.13, .735, .030, .006, .004, 2.4), (-1.02, .775, .058, .010, .008, 2.6), (-.84, .812, .070, .013, .010, 2.8), (-.66, .815, .068, .014, .010, 2.8), (-.52, .800, .064, .016, .010, 2.8), (-.40, .755, .050, .010, .010, 2.6), (-.36, .735, .040, .006, .006, 2.6)], PT, 12, 14)
texto_en(m, gu, "66", V(0, .84, -.86), -X, V(0, .1, 1), .070, CR, ancho_max=.085, fuente="RussoOne-Regular.ttf")
# placa con número y faro
pol = redondear([(-.060, -.125), (.060, -.125), (.095, .01), (.110, .13), (.060, .175), (-.060, .175), (-.110, .13), (-.095, .01)], .02, 3); dv, df = m.marca()
c0 = M(.02, 0, .108); extruir(m, pol, c0, -X, em, .007, CR, .002)
pintado(m, "66", c0 + em * .108 + fm * .0050, -X, em, .092, NE, fuente="RussoOne-Regular.ttf")
faro_redondo(m, M(-.030, 0, .150), V(0, -.08, -1), .056, NE, .032); caja(m, M(.02, 0, .072), (.05, .035, .030), NE, .01, (X, em, X.cross(em)))
# --- manubrio con almohadilla
A = M(.135, 0, -.005)
for s in (-1, 1): caja(m, M(.095, s * .036, .0), (.014, .035, .017), "aluminio", .005, (X, em, X.cross(em))); caja(m, A + X * s * .036, (.016, .017, .021), "aluminio", .005, (X, em, X.cross(em)))
def B_(x, extra=0):
    a = abs(x); k = max(0, min(1, (a - .06) / .13)); return A + X * x + Y * (.098 * k + .012 * max(0, a - .19)) + Z * (.022 * k + .30 * max(0, a - .19))
barrido(m, [B_(x) for x in (-.41, -.30, -.23, -.19, -.17, -.08, -.06, 0, .06, .08, .17, .19, .23, .30, .41)], .0135, AMA, 11)
tubo(m, B_(-.165), B_(.165), .0075, AMA, 9); q = (B_(-.165) + B_(.165)) / 2; ab = V(0, .70, .71).normalized(); aa = V(0, .71, -.70).normalized()
dv, df = m.marca(); loft(m, [superelipse(q + X * x, V(0, 0, 1), Y, .026 * k, .026 * k, 2.6, 16) for x, k in ((-.118, .8), (-.112, 1), (.112, 1), (.118, .8))], PT); sp = sup_de(m, dv, df)
d = len(m.v); pintado(m, "ВПЕРЁД", q + ab * .03, X, aa, .032, CR); pegar(m, d, sp, q + ab * .03, ab, .0015)
for s in (-1, 1):
    puno(m, B_(s * .275), B_(s * .41), .0172, "goma", 7)
    fr = freno(m, B_(s * .238), V(s, 0, .28), V(s * .2, -.25, -1), .145, "aluminio"); cable(m, [fr, B_(s * .15) + V(0, .02, -.10), M(.12, s * .06, .062), M(.01, s * .035, .055)], .0036)
    # cubremanos
    hs = []
    for t in range(9):
        u = t / 8; x = .245 + .195 * u; g = B_(s * x); o = g + V(0, 0, -.082 + .070 * max(0, u - .72) / .28 * 1.05); h = .018 + .030 * math.sin(math.pi * min(1, u * 1.1 + .05)) ** .7 if u < .93 else .020
        hs.append([o + V(0, h, .010), o + V(0, h * .4, -.004), o + V(0, -h * .5, -.004), o + V(0, -h, .008), o + V(0, -h, .013), o + V(0, -h * .5, .001), o + V(0, h * .4, .001), o + V(0, h, .015)])
    loft(m, hs, PT); tubo(m, B_(s * .225), B_(s * .255) + V(0, 0, -.078), .006, NE, 7); tubo(m, B_(s * .41), hs[8][1].lerp(hs[8][2], .5) + V(-s * .004, 0, .004), .007, NE, 7)
tubo(m, q + V(0, 0, -.01), q + V(0, .018, -.055), .010, NE, 8); pantalla(m, q + V(0, .030, -.062), ab, aa, .044, .030, "88", 6, 2)
k = B_(-.205); caja(m, k + V(0, .012, .008), (.012, .012, .014), NE, .004); revolucion(m, k + V(0, .020, .016), V(0, .7, .7), [(0, 0), (.0075, 0), (.0075, .006), (.006, .008), (0, .008)], color("d02818"), 12)
marca("mano_i", B_(-.342), (.28, 0, -1)); marca("mano_d", B_(.342), (-.28, 0, -1))
marca("asiento_1", (0, 1.0, .16)); marca("asiento_1_pie", (0, .365, .185)); marca("asiento_2", (0, 1.03, .50)); marca("asiento_2_pie", (0, .525, .47))
for s, k in ((-1, "faro_i"), (1, "faro_d")): marca(k, M(-.03, s * .012, .15))
marca("humo_motor", (0, .70, -.12), (0, 1, 0), (0, 0, 1)); marca("escape", a + (b - a).normalized() * .47, (b - a).normalized()); marca("tanque", (0, .99, -.225), (0, 1, 0), (0, 0, -1))
marca("trepar_1", (-.75, 0, .15), (1, 0, 0)); marca("trepar_2", (.75, 0, .15), (-1, 0, 0)); marca("trepar_3", (-.75, 0, .55), (1, 0, 0)); marca("trepar_4", (.75, 0, .55), (-1, 0, 0))
listo("cross", (0, 1.62, 0), (0, 1.02, -.62), .15)
