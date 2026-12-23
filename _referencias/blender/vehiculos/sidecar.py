"""12 · Moto clásica pesada GRUDGE con sidecar DEAD WEIGHT. 3 plazas. Todo el sidecar cuelga de la pieza `sidecar` (con `rueda_s`, parabrisas y palanca)."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from dosruedas import *
import letras_rusas; letras_rusas.instalar(globals())
empezar()
r = .335; cd, ct = V(0, r, -.74), V(0, r, .74)
em = V(0, .891, .454).normalized(); H0 = V(0, .88, -.40); fm = V(0, em.z, -em.y)
def M(d, x=0, f=0): return H0 + em * d + X * x + fm * f
XS, XR = .70, 1.095                                          # centro de la bañera y rueda del sidecar
p = pieza("carroceria", (0, 0, 0), oxido=.22); m = pieza("manillar", H0, arriba=em, oxido=.12); k = pieza("sidecar", (.36, .40, .10), oxido=.25)
PT, CR, NE, AMA, ROJ = "pintura", color("ece0c4"), "plastico", color("e0a828"), color("b8281c")
RUSO, BANG = "RussoOne-Regular.ttf", "Bangers.ttf"

# ================================================================== LA MOTO
# --- cuadro
tubo(p, M(-.10), M(.07), .036, "metal_osc", 16)
barrido(p, codos([M(.03, 0, -.02), V(0, .80, -.15), V(0, .69, .22), V(0, .60, .28)], .06), .024, "metal_osc", 10)
for s in (-1, 1):
    barrido(p, codos([M(-.08, s * .015, -.01), V(s * .080, .50, -.285), V(s * .105, .185, -.23), V(s * .110, .180, .30), V(s * .085, r, .72)], .07), .0165, "metal_osc", 9)
    barrido(p, codos([V(s * .02, .675, .22), V(s * .085, .64, .36), V(s * .095, r + .02, .74)], .06), .0145, "metal_osc", 9)
    tubo(p, V(s * .105, .19, .27), V(s * .03, .64, .25), .013, "metal_osc", 8)
    amortiguador(p, V(s * .100, r + .02, .70), V(s * .100, .68, .56), .030, 7, "cromo"); tubo(p, V(s * .09, .68, .56), V(s * .045, .65, .33), .012, "metal_osc", 8)
    disco(p, V(s * .094, r, .74), X, .034, .016, "metal_osc", 14, bisel=.004); tornillo(p, V(s * .102, r, .74), X * s, .017)
# --- motor bóxer
revolucion(p, V(0, .365, -.03), Z, [(0, -.175), (.070, -.175), (.105, -.160), (.122, -.125), (.126, .09), (.112, .135), (.095, .150), (0, .150)], "aluminio", 24)
caja(p, V(0, .255, -.03), (.095, .055, .150), "aluminio", .028); caja(p, V(0, .47, .03), (.062, .055, .105), "aluminio", .028)
for i in range(5): caja(p, V(0, .204, -.13 + .05 * i), (.082, .010, .006), "aluminio", .002, pasos=1)
disco(p, V(0, .375, -.206), Z, .083, .012, "metal_osc", 24, bisel=.004)
for i in range(6): a = math.pi * i / 3; tornillo(p, V(math.sin(a) * .07, .375 + math.cos(a) * .07, -.212), -Z, .006)
pintado(p, "G", V(0, .375, -.2128), -X, Y, .085, CR, fuente=BANG)
for s in (-1, 1):
    cy = .372; cilindro(p, V(s * .105, cy, -.045), V(s * .245, cy, -.045), .080, .080, 6, "aluminio", ref=Y)
    loft(p, [superelipse(V(s * x, cy, -.045), Y, Z, .074 * q, .064 * q, 3, 20) for x, q in ((.240, .96), (.262, 1), (.292, .97), (.306, .80), (.311, .5))], "cromo")
    for q in (-.028, .028): barrido(p, [V(s * .312, cy + h, -.045 + q) for h in (-.03, .03)], .004, "metal", 6)
    tornillo(p, V(s * .310, cy, -.045), X * s, .009)
    # bujía, carburador, admisión
    tubo(p, V(s * .215, cy + .07, -.075), V(s * .222, cy + .118, -.092), .009, NE, 8); cable(p, [V(s * .222, cy + .115, -.092), V(s * .17, cy + .20, -.11), V(s * .06, .745, -.10)], .0035)
    tubo(p, V(s * .200, cy + .045, .02), V(s * .165, cy + .072, .10), .021, "aluminio", 12); revolucion(p, V(s * .165, cy + .040, .105), Y, [(0, 0), (.022, 0), (.026, .008), (.026, .05), (.030, .055), (.030, .062), (.022, .072), (0, .074)], "metal", 14)
    barrido(p, bezier3(V(s * .162, cy + .075, .12), V(s * .155, cy + .08, .17), V(s * .10, .52, .15), V(s * .05, .52, .12), 6), .020, "goma", 10)
    # escape: baja del cilindro, corre bajo el pie y termina en cola de pescado
    barrido(p, codos([V(s * .205, cy - .02, -.105), V(s * .205, cy - .03, -.175), V(s * .185, .175, -.13), V(s * .172, .170, .42)], .055), .0195, "cromo", 11); disco(p, V(s * .205, cy - .022, -.118), Z, .029, .012, "metal", 14, bisel=.003)
    a = V(s * .172, .170, .38); d = V(s * .02, .055, 1).normalized(); e = X; u = d.cross(e); u = u if u.y > 0 else -u
    loft(p, [superelipse(a + d * z, e, u, w, h, 2.4, 16) for z, w, h in ((0, .021, .021), (.05, .040, .040), (.09, .044, .044), (.38, .044, .044), (.44, .030, .040), (.56, .012, .066), (.60, .011, .070))], "cromo")
    loft(p, [superelipse(a + d * z, e, u, .007, .062, 2.4, 14) for z in (.590, .602)], "interior_negro"); tubo(p, a + d * .30, V(s * .095, r - .02, .70), .008, "metal_osc", 6)
    # estriberas y goma para el de atrás
    estribera(p, V(s * .105, .262, .185), V(s * .270, .262, .185), .016); tubo(p, V(s * .107, .185, .185), V(s * .107, .268, .185), .010, "metal_osc", 8)
    estribera(p, V(s * .100, .375, .52), V(s * .225, .375, .52), .013); tubo(p, V(s * .093, .375, .52), V(s * .100, .20, .33), .010, "metal_osc", 8)
barrido(p, codos([V(-.12, .30, .10), V(-.160, .30, .09), V(-.165, .265, -.04), V(-.20, .265, -.04)], .02), .007, "metal", 7); tubo(p, V(-.175, .265, -.04), V(-.215, .265, -.04), .010, "goma", 8)
# cardán a la izquierda no hace falta: cadena tapada
ex_ = [superelipse(V(-.075, r + .02, z), X, Y, .020, h, 3, 14) for z, h in ((.14, .035), (.18, .060), (.45, .062), (.70, .088), (.80, .088), (.85, .05))]
loft(p, ex_, PT)
# --- tanque gota
tk = forma(p, [(-.375, .845, .045, .050, .060, 2.4), (-.33, .845, .100, .088, .080, 2.4), (-.24, .840, .142, .112, .090, 2.5), (-.12, .825, .146, .100, .090, 2.5), (.00, .795, .108, .070, .075, 2.5), (.09, .765, .055, .035, .045, 2.4), (.115, .757, .025, .015, .02, 2.4)], PT, 16, 22)
revolucion(p, V(0, .945, -.235), Y, [(0, 0), (.036, 0), (.040, .005), (.040, .014), (.028, .022), (0, .024)], "cromo", 18)
for s in (-1, 1):
    pol = [(-.335, .80), (-.27, .885), (-.17, .895), (-.06, .855), (.06, .775), (-.06, .795), (-.20, .790)]
    calco(p, tk, redondear(pol, .012, 2), CR, [s], .0012); texto_en(p, tk, "ТОВАРИЩ", V(s * .16, .843, -.185), Z * -s, Y, .052, ROJ, .0026, fuente=BANG, ancho_max=.185)
# --- monturas con resortes
def montura(c, w, l):
    x, y, z = c; sup = forma(p, [(z - l * 1.0, y + .010, .026, .018, .018, 2.5), (z - l * .72, y + .004, .045, .024, .026, 2.6), (z - l * .30, y - .006, w * .62, .028, .030, 2.8), (z + l * .20, y - .006, w * .98, .032, .032, 2.8), (z + l * .60, y + .010, w, .036, .034, 2.8), (z + l * .90, y + .030, w * .75, .030, .030, 2.5), (z + l, y + .036, w * .45, .014, .018, 2.4)], "cuero", 10, 16)
    barrido(p, [sup.punto_arriba(q, z + l * .60)[0] for q in (-w * .8, -w * .4, 0, w * .4, w * .8)], .004, "metal_osc", 5)
    for i in range(5): q = w * (-.7 + .35 * i); h = sup.punto_arriba(q, z + l * .72); bola(p, h[0], .0065, "cromo", 8, 4)
    return sup
montura((0, .775, .245), .150, .175)
for s in (-1, 1): resorte(p, V(s * .085, .655, .345), V(s * .085, .755, .345), .024, 5, .0050, "cromo", 8); disco(p, V(s * .085, .652, .345), Y, .030, .006, "metal_osc", 14)
tubo(p, V(0, .69, .10), V(0, .765, .12), .011, "metal_osc", 8); tubo(p, V(-.085, .646, .345), V(.085, .646, .345), .009, "metal_osc", 8)
# --- guardabarros trasero hondo, montura de atrás, farol y patente
guardabarros(p, ct, r + .030, .165, -118, 42, PT, .040, pasos=18, seg=8)
montura((0, .835, .640), .125, .150)
for s in (-1, 1):
    resorte(p, V(s * .062, .760, .70), V(s * .062, .815, .70), .020, 3, .0045, "cromo", 8)
    barrido(p, codos([V(s * .100, .69, .56), V(s * .125, .80, .62), V(s * .115, .905, .80), V(0, .925, .835)], .05), .0085, "cromo", 8)
    barrido(p, [V(s * .088, r, .765), V(s * .092, .50, .98)], .006, "cromo", 6)
q = V(0, .555, 1.105); caja(p, q + V(0, .055, -.015), (.034, .022, .035), "metal_osc", .008); revolucion(p, q + V(0, .06, .01), Z, [(0, -.02), (.040, -.02), (.043, .012), (.036, .016), (0, .016)], "cromo", 18); revolucion(p, q + V(0, .06, .024), Z, [(.036, 0), (.030, .012), (0, .017)][::1], "luz_trasera", 16)
patente(p, q + V(0, -.040, .034), V(0, .10, 1), "ДВА 0-02", .17, .085)
# --- alforja de cuero (izquierda) y caja de batería
def alforja(s):
    c = V(s * .190, .575, .74); loft(p, [superelipse(c + X * s * h, Z, Y, .150 * a, .115 * a, 4, 20) for h, a in ((-.055, .93), (-.045, 1), (.035, 1), (.052, .93), (.056, .82))], "cuero")
    pol = redondear([(-.152, .118), (-.152, .02), (-.09, -.03), (.09, -.03), (.152, .02), (.152, .118)], .02, 3); extruir(p, pol, c + X * s * .060, Z * -s, Y, .008, "cuero", .002)
    for z in (-.075, .075): caja(p, c + V(s * .067, .0, z), (.003, .070, .011), color("3a2418"), .001, pasos=1); caja(p, c + V(s * .071, -.030, z), (.003, .012, .015), "cromo", .002, pasos=1)
    tubo(p, c + V(-s * .05, .08, .05), V(s * .09, .67, .70), .007, "metal_osc", 6)
    pintado(p, "SNACKS", c + V(s * .0648, .055, 0), Z * -s, Y, .034, CR, fuente=BANG, ancho_max=.115)
alforja(-1)
caja(p, V(0, .535, .245), (.062, .080, .060), NE, .012); caja(p, V(0, .618, .245), (.064, .008, .062), "metal_osc", .004)

# --- ruedas
rueda_fina("rueda_t", ct, r, .118, None, "liso", "alambre", 18, mat="cromo", seg=26, blanca=True, cubo=.040, mat_cubo="aluminio", oxido=.15)
rueda_fina("rueda_d", cd, r, .105, "manillar", "liso", "alambre", 18, mat="cromo", seg=26, blanca=True, cubo=.050, mat_cubo="aluminio", oxido=.12)

# ================================================================== HORQUILLA Y MANILLAR
for s in (-1, 1):
    x = s * .098; tubo(m, M(.055, x, .050), M(-.30, x, .050), .030, PT, 16); tubo(m, M(-.295, x, .050), M(-.315, x, .050), .034, "cromo", 16); tubo(m, M(-.31, x, .050), M(-.45, x, .050), .020, "cromo", 12)
    tubo(m, M(-.44, x, .050), M(-.655, x, .050), .026, "aluminio", 14); caja(m, M(-.64, x, .054), (.015, .030, .028), "aluminio", .009, (X, em, X.cross(em))); tornillo(m, M(-.64, s * .113, .0555), X * s, .014)
    tornillo(m, M(.055, x, .050), em, .017, "cromo")
for d, g in ((.055, .012), (-.12, .016)): caja(m, M(d, 0, .030), (.118, g, .042), "metal_osc", .009, (X, em, X.cross(em)))
revolucion(m, M(.067), em, [(0, 0), (.030, 0), (.032, .006), (.020, .012), (.018, .022), (.030, .030), (.030, .038), (0, .040)], "cromo", 18)   # perilla del amortiguador de dirección
guardabarros(m, cd, r + .028, .150, -78, 58, PT, .040, pasos=16, seg=8)
for s in (-1, 1): barrido(m, [cd + V(s * .082, -.02, .02), cd + V(s * .078, .19, .305)], .006, "cromo", 6); barrido(m, [cd + V(s * .082, -.02, -.01), cd + V(s * .078, .28, -.235)], .006, "cromo", 6)
# adorno del guardabarros: un patito de goma
q = cd + V(0, .355 + .046, -.06); g = V(0, .97, .10)
bola(m, q + V(0, .026, .012), .034, AMA, 14, 8, (1, .82, 1.25)); bola(m, q + V(0, .068, -.018), .023, AMA, 14, 8); caja(m, q + V(0, .063, -.044), (.011, .004, .010), color("e06818"), .003); bola(m, q + V(0, .038, .058), .012, AMA, 8, 5, (1, .8, 1.3))
for s in (-1, 1): bola(m, q + V(s * .013, .075, -.036), .0042, NE, 6, 4)
# farol grande con velocímetro arriba
F = M(-.010, 0, .175); fd = V(0, -.03, -1).normalized()
loft(m, [superelipse(F - fd * h, X, V(0, 1, 0), a, a, 2, 26) for h, a in ((.0, .104), (.03, .104), (.075, .094), (.115, .070), (.140, .035), (.146, .012))], PT); faro_redondo(m, F + fd * .002, fd, .098, "cromo", .045)
for s in (-1, 1): caja(m, M(-.010, s * .098, .115), (.008, .028, .055), PT, .004, (X, em, X.cross(em))); revolucion(m, F + V(s * .100, 0, .03), X * s, [(0, 0), (.013, 0), (.013, .008), (0, .010)], "cromo", 10)
RJ = F + V(0, .122, .066); rn = V(0, .74, .67).normalized(); ra = V(0, .67, -.74).normalized()
revolucion(m, RJ - rn * .046, rn, [(0, 0), (.046, 0), (.060, .020), (.062, .046), (0, .046)], PT, 24); reloj(m, RJ + rn * .002, rn, ra, .055, .35, 9, "cromo", True, "MPH")
for s, c in ((-1, "28b040"), (1, "d03020")): bola(m, F + V(s * .062, .076, .062), .008, color(c), 10, 5)
# manubrio ancho, volcado hacia atrás
A = M(.105, 0, .010)
for s in (-1, 1): caja(m, M(.082, s * .045, .010), (.014, .030, .018), "cromo", .005, (X, em, X.cross(em)))
C0 = [A + X * .0, A + V(.075, .0, 0), A + V(.155, .080, .030), A + V(.235, .118, .062), A + V(.300, .115, .110), A + V(.415, .095, .185)]
def curva_m(s): return suave([V(q.x * s, q.y, q.z) for q in C0], 5)
for s in (-1, 1): barrido(m, curva_m(s), .0125, "cromo", 11)
P1, P2 = C0[4].copy(), C0[5].copy()
def L_(q, s): return V(q.x * s, q.y, q.z)
for s in (-1, 1):
    a, b = L_(P1, s), L_(P2, s); e = (b - a).normalized(); puno(m, a, b + e * .004, .0180, "goma", 9)
    f = V(-s * .60, -.10, -.80); f = (f - e * f.dot(e)).normalized(); c = L_(P1.lerp(C0[3], .28), s); fr = freno(m, c, e, f, .165, "cromo")
    cable(m, [fr, fr - e * .06 + V(0, .01, -.03), M(.07, s * .13, .08), M(-.10, s * .05, .09)], .0038)
    espejo_moto(m, L_(C0[3], s) + V(0, .008, 0), (s * .10, .165, .03), (.052, .052), "cromo", True)
    revolucion(m, c - e * .032, e, [(0, -.011), (.019, -.011), (.021, -.006), (.021, .006), (.019, .011), (0, .011)], NE, 12)
q = L_(P1.lerp(C0[3], .28), -1); bola(m, q + V(.035, .022, .0), .0085, ROJ, 10, 5); tubo(m, q + V(.035, .0, -.0), q + V(.035, .018, 0), .009, NE, 8)
# bocina de pera (derecha)
q = L_(C0[2], 1) + V(.02, .012, 0); revolucion(m, q + V(0, .026, -.03), V(.10, .05, -1), [(0, -.02), (.008, -.02), (.008, .05), (.014, .085), (.038, .118), (.036, .119), (.012, .088), (0, .07)], "cromo", 16); bola(m, q + V(-.006, .025, .025), .027, "goma", 14, 8, (1, 1, 1.25)); tubo(m, q, q + V(0, .026, -.035), .006, "metal_osc", 7)

# ================================================================== EL SIDECAR
ZE = [(-.98, .030, .470, .440), (-.93, .100, .500, .375), (-.82, .175, .540, .315), (-.62, .235, .585, .270), (-.35, .272, .620, .245), (0, .290, .640, .235), (.35, .288, .655, .240), (.60, .262, .655, .265), (.78, .205, .640, .320), (.86, .130, .620, .380), (.885, .06, .600, .430)]
fw, fr_, fb = [curva([(e[0], e[i]) for e in ZE]) for i in (1, 2, 3)]
za, zb = -.98, .885; N = 26; zs = [za + (zb - za) * (.5 - .5 * math.cos(math.pi * i / N)) for i in range(N + 1)]
def bano(z, g):
    w, yr, yb = fw(z) - g, fr_(z), fb(z) + g; w = max(.004, w); out = []
    for i in range(15):
        t = math.pi * i / 14; co, si = math.cos(t), math.sin(t); out.append(V(XS + math.copysign(abs(co) ** (2 / 3.0), co) * w, yr - abs(si) ** (2 / 2.7) * (yr - yb), z))
    return out                                                             # de derecha a izquierda, por abajo
fuera = [bano(z, 0) for z in zs]; dentro = [bano(min(max(z, za + .02), zb - .02), .012) for z in zs]
loft(k, [s[::-1] for s in fuera], PT, tapas=False, cerrado=False); casco = Superficie([q for s in fuera for q in s], [(i * 15 + j, i * 15 + j + 1, (i + 1) * 15 + j + 1, (i + 1) * 15 + j) for i in range(N) for j in range(14)])
loft(k, dentro, "tela2", tapas=False, cerrado=False)
# cubierta con la boca ovalada
zo0, zo1, zc, lz = -.26, .60, .17, .43
def boca(z):
    u = abs(z - zc) / lz; return 0 if u >= 1 else .222 * (1 - u ** 2.6) ** (1 / 2.6)
def cub(x, z): w = fw(z); t = min(1, abs(x) / w); return fr_(z) + .075 * min(1, w / .2) * (1 - t ** 2.2) ** .8
zd = sorted(set([z for z in zs if abs(z - zo0) > .02 and abs(z - zo1) > .02] + [zo0, zo0 + .004, zo0 + .015, zo0 + .04, zo1, zo1 - .004, zo1 - .015, zo1 - .04]))
tapa = []
for s in (-1, 1):
    arr, aba = [], []
    for z in zd:
        w, b = fw(z), boca(z); xs_ = [b + (w - b) * i / 6 for i in range(7)]; f1 = [V(XS + s * x, cub(x, z), z) for x in xs_]; arr.append(f1); aba.append([q - Y * .010 for q in f1])
    loft(k, arr if s < 0 else [q[::-1] for q in arr], PT, tapas=False, cerrado=False); loft(k, aba if s > 0 else [q[::-1] for q in aba], "tela2", tapas=False, cerrado=False); tapa.append(arr)
cubi = Superficie([q for a in tapa for s in a for q in s], [(o + i * 7 + j, o + (i + 1) * 7 + j, o + (i + 1) * 7 + j + 1, o + i * 7 + j + 1) for o in (0, 7 * len(zd)) for i in range(len(zd) - 1) for j in range(6)])
bo = []
for i in range(40):
    t = 2 * math.pi * i / 40; co, si = math.cos(t), math.sin(t); x = math.copysign(abs(co) ** (2 / 2.6), co) * .222; z = zc + math.copysign(abs(si) ** (2 / 2.6), si) * lz; bo.append(V(XS + x, cub(x, z) + .004, z))
barrido(k, bo, .017, "cuero", 9, tapas=False, cerrado=True)
for s in (-1, 1): barrido(k, [V(XS + s * (fw(z) + .001), fr_(z), z) for z in zs[1:-1]], .0065, "cromo", 6)
# --- asiento, piso
cojin(k, V(XS, .375, .235), (X, V(0, 1, -.16), V(0, .16, 1)), (.205, .065, .225), "cuero", 5, laterales=.2); cojin(k, V(XS, .620, .545), (X, V(0, .22, -1), V(0, 1, .22)), (.200, .055, .235), "cuero", 5, laterales=.25)
caja(k, V(XS, .290, .22), (.19, .035, .20), "madera", .01); caja(k, V(XS, .262, -.38), (.165, .008, .28), "madera", .003)
for i in range(6): caja(k, V(XS, .272, -.60 + .09 * i), (.15, .004, .010), "goma", .002, pasos=1)
# --- pintura de guerra: boca de tiburón y nombre
for s in (-1, 1):
    LA = [(-.945, .466), (-.86, .468), (-.72, .480), (-.57, .525)]; LB = [(-.945, .450), (-.88, .402), (-.76, .385), (-.65, .425), (-.57, .515)]; la, lb = curva(LA), curva(LB); zz = [-.945 + .375 * i / 12 for i in range(13)]
    bo_ = [(z, la(z)) for z in zz] + [(z, lb(z) - .002) for z in zz[::-1]]
    def pega(pol, mat, sale, n=2, nj=1):                                             # tiñe el casco con un polígono (z, y) siguiendo la curva
        def cae(z, y):
            h = casco.bvh.ray_cast(V(XS + s * .6, y, z), V(-s, 0, 0)); return (h[0] + X * s * sale) if h[0] and (h[0].x - XS) * s > 0 else None
        zs_ = [q[0] for q in pol]; a, b = min(zs_), max(zs_); prev = None
        for i in range(n + 1):
            z = a + (b - a) * min(max(i / n, .002), .998); ys = []
            for (z0, y0), (z1, y1) in zip(pol, pol[1:] + pol[:1]):
                if (z0 <= z) != (z1 <= z): ys.append(y0 + (y1 - y0) * (z - z0) / (z1 - z0))
            if len(ys) < 2: prev = None; continue
            lo, hi = min(ys), max(ys); fila = [cae(z, lo + (hi - lo) * j / nj) for j in range(nj + 1)]
            if any(q is None for q in fila): prev = None; continue
            fila = [k.vert(q) for q in fila]
            if prev:
                for j in range(nj):
                    c = [prev[j], prev[j + 1], fila[j + 1], fila[j]]; k.cara(c if s < 0 else c[::-1], mat)
            prev = fila
    k.trozo(); pega(bo_, color("7c1812"), .0015, 14, 3)
    for i in range(6):                                                    # dientes de arriba y de abajo
        z = -.905 + .054 * i; w = .026; k.trozo(); pega([(z - w, la(z - w)), (z + w, la(z + w)), (z, la(z) - (.034 if 0 < i < 5 else .026))], CR, .0032)
    for i in range(5):
        z = -.878 + .054 * i; w = .025; k.trozo(); pega([(z - w, lb(z - w)), (z, lb(z) + .030), (z + w, lb(z + w))], CR, .0032)
    for rr, mt, sa in ((.036, CR, .0015), (.017, "interior_negro", .0032)): k.trozo(); pega([(-.665 + rr * math.cos(t * math.pi / 8), .536 + rr * math.sin(t * math.pi / 8)) for t in range(16)], mt, sa, 8)
    texto_en(k, casco, "ЗАМЕСТИТЕЛЬ", V(XS + s * .30, .470, -.235), Z * -s, Y, .100, CR, .0018, fuente=BANG, ancho_max=.50)
texto_en(k, cubi, "SEAT RESERVED FOR THE INFORMANT", V(XS, .75, -.50), X, -Z, .030, CR, .0018, ancho_max=.30, fuente=RUSO)
# --- chasis: dos largueros, travesaños, puntal y tres tomas a la moto
for x in (XS - .20, XS + .20): barrido(k, codos([V(XS + (x - XS) * .55, .335, -.76), V(x, .205, -.56), V(x, .205, .56), V(XS + (x - XS) * .55, .345, .76)], .06, 3), .016, "metal_osc", 9)
for z in (-.45, .02, .48): tubo(k, V(XS - .20, .205, z), V(XS + .20, .205, z), .014, "metal_osc", 8)
for z in (-.42, .05, .46):
    for s in (-1, 1): caja(k, V(XS + s * .20, .230, z), (.016, .020, .026), "goma", .005)
ZR = .50; barrido(k, codos([V(XS + .20, .205, .28), V(XS + .315, .205, .30), V(XS + .315, r - .02, ZR)], .05), .015, "metal_osc", 9); tubo(k, V(XS + .20, .205, .48), V(XR - .02, r, ZR), .015, "metal_osc", 9); tubo(k, V(XR - .09, r, ZR), V(XR, r, ZR), .020, "metal", 12)
for a, b in ((V(XS - .20, .205, -.30), V(.125, .195, -.20)), (V(XS - .20, .205, .36), V(.128, .205, .30)), (V(XS - .272, .42, .02), V(.360, .47, .06)), (V(.36, .47, .06), V(.055, .66, .10))):
    tubo(k, a, b, .015, "metal_osc", 10)
for c in (V(.112, .188, -.20), V(.112, .19, .30), V(.040, .67, .10)): caja(k, c, (.026, .026, .028), "metal", .007); tornillo(k, c + V(.0, .026, 0), Y, .009)
# palanca roja que lo suelta
c = V(.36, .47, .06); caja(k, c, (.026, .030, .034), "metal", .008); pl = pieza("palanca_sidecar", c + V(0, .02, 0), "sidecar", oxido=.05)
tubo(pl, c + V(-.030, .02, 0), c + V(.030, .02, 0), .013, "metal", 12); barrido(pl, [c + V(0, .025, 0), c + V(0, .12, .02), c + V(0, .20, .045)], .0085, "metal", 8); puno(pl, c + V(0, .175, .037), c + V(0, .265, .064), .014, ROJ, 5)
# cartelito de la palanca
extruir(k, rect(-.052, -.026, .052, .026, .006), V(XS - fw(.26) - .004, .56, .26), Z, Y, .003, AMA, .001); pintado(k, "PULL TO DUMP", V(XS - fw(.26) - .0058, .565, .26), Z, Y, .022, NE, ancho_max=.092, fuente=RUSO); pintado(k, "COMRADE", V(XS - fw(.26) - .0058, .547, .26), Z, Y, .016, NE, ancho_max=.080, fuente=RUSO)
# --- rueda y guardabarros
rueda_fina("rueda_s", V(XR, r, ZR), r, .105, "sidecar", "liso", "alambre", 18, mat="cromo", seg=26, blanca=True, cubo=.045, oxido=.15)
guardabarros(k, V(XR, r, ZR), r + .030, .155, -92, 78, PT, .040, pasos=16, seg=8)
for s in (-1, 1): barrido(k, [V(XR + s * .080, r + .015, ZR - .345), V(XR + s * .082, r + .02, ZR), V(XR + s * .080, r - .01, ZR + .36)], .006, "cromo", 6)
tubo(k, V(XS + fw(.4) - .01, .60, ZR), V(XR - .06, .69, ZR), .010, "metal_osc", 8); revolucion(k, V(XR, .66, ZR + .20) + V(0, .03, .03), V(0, .5, 1), [(0, -.02), (.026, -.02), (.028, .008), (.022, .018), (0, .022)], "luz_trasera", 14)
# --- farol, pasamanos, parabrisas, cola con auxilio
q = V(XS + .235, .690, -.42); tubo(k, q + V(-.025, -.10, .03), q + V(0, -.03, .03), .010, "cromo", 8); faro_redondo(k, q, -Z, .058, "cromo", .036)
barrido(k, codos([V(XS - .17, cub(.17, -.30) - .01, -.30), V(XS - .165, .775, -.30), V(XS + .165, .775, -.30), V(XS + .17, cub(.17, -.30) - .01, -.30)], .03), .010, "cromo", 9)
vi = pieza("vidrio_parabrisas", V(XS, .70, -.36), "sidecar"); f1, f2 = [], []
for i in range(13):
    t = -1 + 2 * i / 12; x = t * .20; b = V(XS + x, cub(x, -.40 + .10 * t * t) + .004, -.40 + .10 * t * t); h = .20 * (1 - abs(t) ** 3 * .45); f1.append(b); f2.append(b + V(t * .012, h, .085))
k_ = [[a, a.lerp(b, .5) + V(0, 0, -.006), b] for a, b in zip(f1, f2)]
loft(vi, [q + [w + V(0, 0, .004) for w in q[::-1]] for q in k_], "vidrio"); barrido(k, f1, .0075, "goma", 7); barrido(vi, f2, .0055, "cromo", 7)
c = V(XS, .560, .955); n = V(0, .10, 1).normalized(); tubo(k, V(XS, .54, .84), c, .022, "metal_osc", 10)
revolucion(k, c, n, [(.175, -.045), (.225, -.045), (.262, -.030), (.275, 0), (.262, .030), (.225, .045), (.175, .045), (.165, 0), (.175, -.045)], "goma", 30); revolucion(k, c, n, [(0, -.035), (.19, -.035), (.205, .046), (.200, .052), (.17, .058), (0, .070)], CR, 28)
pintado(k, "SPARE", c + n * .072 + Y * .045, X, n.cross(X), .070, ROJ, fuente=BANG); pintado(k, "ME", c + n * .072 - Y * .040, X, n.cross(X), .075, ROJ, fuente=BANG)

# ================================================================== MARCAS
g1 = P1.lerp(P2, .5)
marca("mano_i", L_(g1, -1), (.50, 0, -.86)); marca("mano_d", L_(g1, 1), (-.50, 0, -.86))
marca("asiento_1", (0, .880, .26)); marca("asiento_1_pie", (0, .285, .185)); marca("asiento_2", (0, .940, .66)); marca("asiento_2_pie", (0, .395, .52)); marca("asiento_3", (XS, .520, .30)); marca("asiento_3_pie", (XS, .28, -.45))
marca("faro_i", F + fd * .03); marca("faro_d", (XS + .235, .690, -.45)); marca("humo_motor", (0, .53, -.03), (0, 1, 0), (0, 0, 1)); marca("escape", (-.185, .205, 1.0), (0, 0, 1)); marca("tanque", (0, .97, -.235), (0, 1, 0), (0, 0, -1)); marca("acople", (.11, .19, .05), (1, 0, 0))
marca("trepar_1", (-.75, 0, .20), (1, 0, 0)); marca("trepar_2", (-.75, 0, .70), (1, 0, 0)); marca("trepar_3", (1.55, 0, .0), (-1, 0, 0)); marca("trepar_4", (XS, 0, 1.55), (0, 0, -1))
listo("sidecar", (0, 1.50, .10), (0, .95, -.62), .2)
