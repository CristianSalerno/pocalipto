"""8 · Bici eléctrica de carga (larga, cajón de madera adelante): la panadería FRESH-ISH BREAD. Una persona pedalea, otra viaja en el cajón."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from dosruedas import *
empezar()
r1, r2 = .25, .33; cd, ct = V(0, r1, -1.025), V(0, r2, 1.0); bb = V(0, .30, .50)
eh = V(0, .93, .368).normalized(); bh = V(0, .60, -.862)                            # eje de la horquilla
em = V(0, math.cos(math.radians(11)), math.sin(math.radians(11))); bm_ = V(0, .60, .125)      # eje del manillar
p = pieza("carroceria", (0, 0, 0), oxido=.06); m = pieza("manillar", bm_, arriba=em); h = pieza("horquilla", bh, arriba=eh); k = pieza("pedales", bb)
def M(d, x=0, f=0): return bm_ + em * d + X * x + V(0, em.z, -em.y) * f

# --- cuadro
PT = "pintura"
barrido(p, codos([bb + V(0, .02, 0), V(0, .165, .14), V(0, .165, -.625), bh + eh * -.03], .07, 5), .026, PT, 12)
tubo(p, bh - eh * .075, bh + eh * .075, .030, PT, 16); tubo(p, bm_ - em * .10, bm_ + em * .10, .028, PT, 16)
for c, e in ((bh, eh), (bm_, em)):
    for s in (-1, 1): disco(p, c + e * s * (.075 if c is bh else .10), e, .033, .010, "metal_osc", 16, bisel=.002)
st = V(0, .78, .655); tubo(p, bb, st, .021, PT, 12); tubo(p, M(-.09), V(0, .30, .17) + V(0, -.10, -.02), .024, PT, 12)
barrido(p, bezier3(M(.05, 0, -.01), V(0, .60, .30), V(0, .56, .46), V(0, .70, .635), 8), .023, PT, 12)
tubo(p, M(-.04, 0, -.01), bb + V(0, .03, 0), .025, PT, 12)
for s in (-1, 1):
    barrido(p, codos([bb + V(s * .035, 0, .02), bb + V(s * .055, .0, .12), ct + V(s * .066, 0, 0)], .05), .012, PT, 8)
    tubo(p, st + V(s * .018, -.04, -.01), ct + V(s * .066, 0, 0), .010, PT, 8); caja(p, ct + V(s * .068, .0, 0), (.005, .026, .024), "metal_osc", .004); tornillo(p, ct + V(s * .073, 0, 0), X * s, .011)
# asiento
tubo(p, st - V(0, .02, .005), V(0, .90, .690), .0145, "aluminio", 12); disco(p, st, (st - bb), .027, .022, "metal_osc", 14, bisel=.003); caja(p, V(0, .905, .70), (.020, .014, .035), "metal_osc", .005)
forma(p, [(.545, .945, .012, .010, .014, 2.4), (.58, .950, .026, .017, .022, 2.4), (.66, .945, .034, .020, .026, 2.4), (.74, .945, .078, .024, .030, 2.5), (.80, .950, .104, .032, .032, 2.6), (.835, .955, .092, .032, .028, 2.6), (.85, .955, .05, .018, .018, 2.4)], "cuero", 18, 18)
for s in (-1, 1): resorte(p, V(s * .055, .888, .79), V(s * .055, .928, .79), .014, 3, .0026, "cromo", 8); barrido(p, [V(s * .055, .888, .79), V(s * .025, .895, .73), V(s * .018, .912, .63)], .0035, "cromo", 6)

# --- cajón de madera
z0, z1, y0, y1 = -.608, .035, .205, .665; T = .011
def lado_x(y): return .245 + (y - y0) / (y1 - y0) * .065
def frente(y): return z0 - (y - y0) / (y1 - y0) * .055
mad = ["madera", color("8a5e38"), "madera", color("6e4a2c")]; nt = 4
for i in range(nt):
    a, b = y0 + (y1 - y0) * i / nt + .003, y0 + (y1 - y0) * (i + 1) / nt - .003; yc = (a + b) / 2; hh = (b - a) / 2
    for s in (-1, 1):
        u = V(s * .065, y1 - y0, 0).normalized(); f = frente(yc)
        caja(p, V(s * lado_x(yc), yc, (f + z1) / 2), (T, hh, (z1 - f) / 2), mad[i], .003, (Z.cross(u), u, Z), 1)
    u = V(0, y1 - y0, -.055).normalized(); caja(p, V(0, yc, frente(yc)), (lado_x(yc) - .004, hh, T), mad[(i + 1) % 4], .004, (X, u, X.cross(u)), 1)
    caja(p, V(0, yc, z1), (lado_x(yc) - .004, hh, T), mad[(i + 2) % 4], .004, pasos=1)
for i in range(5): caja(p, V(-.196 + .098 * i, y0, (z0 + z1) / 2), (.046, .011, (z1 - z0) / 2 - .008), mad[i % 4], .003, pasos=1)
q = [V(-lado_x(y1), y1, frente(y1)), V(lado_x(y1), y1, frente(y1)), V(lado_x(y1), y1, z1), V(-lado_x(y1), y1, z1)]     # baranda de arriba
for a, b in zip(q, q[1:] + q[:1]):
    d = (b - a).normalized(); caja(p, (a + b) / 2 + Y * .008, (.019, .011, (b - a).length / 2 + .018), color("5a3a20"), .005, (d.cross(Y), Y, d), 2)
for s in (-1, 1):                                                       # esquineros y bulones
    for zf in (0, 1):
        a = V(s * lado_x(y0), y0 - .008, z1 if zf else frente(y0)); b = V(s * lado_x(y1), y1 - .006, z1 if zf else frente(y1)); u = (b - a).normalized(); e = 1 if zf else -1
        caja(p, (a + b) / 2 + V(s * .013, 0, -e * .012), (.0025, (b - a).length / 2, .026), "metal_osc", .002, (Z.cross(u), u, Z), 1); caja(p, (a + b) / 2 + V(-s * .010, 0, e * .013), (.026, (b - a).length / 2, .0025), "metal_osc", .002, (X, u, X.cross(u)), 1)
        for t in (.12, .87): tornillo(p, a.lerp(b, t) + V(s * .015, 0, -e * .012), X * s, .0055)
for z in (-.50, -.06): tubo(p, V(-.21, .185, z), V(.21, .185, z), .012, "metal_osc", 8)
# banco del pasajero, respaldo, agarradera
caja(p, V(0, .375, -.10), (.262, .010, .125), "madera", .004, pasos=1); caja(p, V(0, .285, -.215), (.246, .080, .008), color("6e4a2c"), .003, pasos=1)
cojin(p, V(0, .400, -.095), (X, Y, Z), (.235, .024, .110), "tela2", 3, 20, 5); cojin(p, V(0, .545, .006), (X, -Z, Y), (.245, .020, .085), "tela2", 3, 20, 5)
barrido(p, codos([V(-.17, .665, -.660), V(-.17, .725, -.645), V(.17, .725, -.645), V(.17, .665, -.660)], .04), .010, "cromo", 8)
# letreros
u = V(0, y1 - y0, -.055).normalized(); cen = V(0, .50, frente(.50) - T - .003)
for s, t in ((1, "FRESH"), (-1, "-ISH")):                                    # la horquilla tapa el medio: una chapa de cada lado
    c = cen + X * s * .165; extruir(p, redondear([(-.085, -.055), (.085, -.055), (.085, .055), (-.085, .055)], .025), c, -X, u, .006, color("f0e6cc"), .0015); pintado(p, t, c + Z * -.0045, -X, u, .062, color("9a2c1c"), ancho_max=.135)

for s in (-1, 1):
    u = V(s * .065, y1 - y0, 0).normalized(); n = V(s, -s * u.x, 0).normalized() if False else (Z.cross(u) * -s).normalized(); n = n if n.x * s > 0 else -n; cen = V(s * lado_x(.49), .49, -.33) + n * (T + .002)
    extruir(p, redondear([(-.25, -.07), (.25, -.07), (.25, .07), (-.25, .07)], .068, 8), cen, Z * -s, u, .005, color("f0e6cc"), .002)
    pintado(p, "FRESH-ISH BREAD", cen + n * .0035, Z * -s, u, .055, color("9a2c1c"), ancho_max=.40)

# --- horquilla delantera
def H(d, x=0, f=0): return bh + eh * d + X * x + V(0, eh.z, -eh.y) * f
tubo(h, H(-.10), H(-.075), .024, "metal_osc", 14); caja(h, H(-.10), (.058, .014, .022), PT, .008, (X, eh, X.cross(eh))); tubo(h, H(.075), H(.10), .020, "metal_osc", 14); tornillo(h, H(.10), eh, .012)
for s in (-1, 1): barrido(h, codos([H(-.10, s * .048), H(-.16, s * .052), cd + V(s * .052, 0, 0)], .03), [.015] * 6 + [.010], PT, 9); tornillo(h, cd + V(s * .062, 0, 0), X * s, .011); caja(h, cd + V(s * .052, 0, 0), (.006, .020, .016), "metal_osc", .004)
guardabarros(h, cd, r1 + .012, .070, -52, 40, PT, .010, pasos=11, seg=6)
for s in (-1, 1): a = math.radians(-45); tubo(h, cd + V(s * .056, .01, 0), cd + V(s * .033, math.cos(a) * (r1 + .012), -math.sin(a) * (r1 + .012)), .003, "metal", 5)
rueda_fina("rueda_d", cd, r1, .050, "horquilla", "liso", "alambre", 20, seg=26, blanca=True, freno_=(-1, .070)); pinza(h, cd, .070, -1, -.044, -60)
tubo(h, H(-.10, .05), H(-.105, .085, -.02), .007, "metal_osc", 6)                 # brazo de la dirección
tubo(p, H(-.105, .085, -.02), V(.085, .175, -.52), .006, "metal", 6); tubo(p, V(.085, .175, -.52), V(.085, .175, .10), .006, "metal", 6); bola(p, H(-.105, .085, -.02), .012, "metal_osc", 8, 5); tubo(p, V(.0, .19, .118), V(.09, .175, .10), .009, "metal_osc", 6)
# --- rueda trasera
guardabarros(p, ct, r2 + .014, .072, 62, -100, PT, .010, pasos=14, seg=6)
for s in (-1, 1): a = math.radians(-82); tubo(p, ct + V(s * .068, .01, 0), ct + V(s * .034, math.cos(a) * (r2 + .014), -math.sin(a) * (r2 + .014)), .003, "metal", 5)
rueda_fina("rueda_t", ct, r2, .052, None, "liso", "alambre", 24, seg=28, cubo=.034, blanca=True, freno_=(-1, .075)); pinza(p, ct, .075, -1, -.048, 60)
# --- motor, corona, cadena, pedales
revolucion(p, bb, X, [(0, -.050), (.050, -.050), (.072, -.040), (.076, -.02), (.076, .02), (.070, .036), (.05, .042), (0, .042)], "plastico", 24); caja(p, bb + V(0, .045, -.055), (.036, .045, .05), "plastico", .015); pintado(p, "OOMPH", bb + V(-.0505, 0, 0), Z, Y, .018, "relojes")
corona(k, bb + X * .052, .082, 22, "cromo", .004, 5); cadena(p, (bb.y, bb.z), .082, (ct.y, ct.z), .036, .052, .030); corona(p, ct + X * .052, .036, 13, "metal_osc", .004, 0)
for s in (-1, 1):
    d = V(0, -.5, -.866) * s; a = bb + X * s * .064; b = a + d * .165 + X * s * .014
    barrido(k, [a, a.lerp(b, .5), b], [.013, .010, .012], "aluminio", 8, ovalo=(.6, 1.2), giro_ref=X); disco(k, a, X, .018, .016, "aluminio", 14, bisel=.003)
    c = b + X * s * .058; tubo(k, b, c + X * s * .04, .006, "metal", 8); caja(k, c, (.045, .010, .036), "goma", .005)
    for z in (-.024, .024): caja(k, c + Z * z, (.043, .0125, .005), "luz_giro", .002, pasos=1)
tubo(k, bb - X * .064, bb + X * .064, .014, "metal", 10)
# --- portaequipaje, batería, pan
ry = .735; mr = [V(-.065, ry, .80), V(-.065, ry, 1.32), V(.065, ry, 1.32), V(.065, ry, .80)]
barrido(p, codos(mr, .04), .007, "metal_osc", 7)
for z in (.80, .97, 1.14): tubo(p, V(-.065, ry, z), V(.065, ry, z), .005, "metal_osc", 6)
for s in (-1, 1): tubo(p, V(s * .065, ry, 1.20), ct + V(s * .070, .015, .008), .0055, "metal_osc", 6); tubo(p, V(s * .065, ry, .98), ct + V(s * .070, .015, .0), .0055, "metal_osc", 6); tubo(p, V(s * .065, ry, .81), V(s * .018, .75, .665), .005, "metal_osc", 6)
caja(p, V(0, ry + .042, 1.05), (.056, .034, .21), "plastico", .014); caja(p, V(0, ry + .042, 1.262), (.040, .014, .006), "luz_trasera", .004)
for s in (-1, 1): pintado(p, "TOASTER 9000", V(s * .0565, ry + .044, 1.05), Z * -s, Y, .026, "relojes", fuente="RussoOne-Regular.ttf", ancho_max=.32)
for i in range(4): caja(p, V(-.036 + .012 * i, ry + .0765, .885), (.004, .0015, .009), color("48d060") if i < 3 else color("303434"), 0, pasos=1)
for s, gi in ((-1, .06), (1, -.05)):
    e = V(gi, 0, 1).normalized(); c = V(s * .033, ry + .104, 1.05); pan = [c + e * t for t in (-.27, -.255, -.22, -.12, 0, .12, .22, .255, .27)]
    barrido(p, pan, [.008, .022, .030, .034, .035, .034, .030, .022, .008], color("b8763a"), 10, ovalo=(1, .85), giro_ref=X)
    for t in (-.17, -.085, 0, .085, .17): caja(p, c + e * t + Y * .0275, (.005, .003, .017), color("e8c890"), .002, (V(1, 0, .75), Y, V(-.75, 0, 1)), 1)
for z in (.93, 1.17): barrido(p, suave([V(-.066, ry, z), V(-.074, ry + .09, z), V(0, ry + .144, z), V(.074, ry + .09, z), V(.066, ry, z)], 3), .004, color("d83a20"), 5)
# --- pata doble, plegada
for s in (-1, 1): barrido(p, codos([V(s * .10, .15, -.10), V(s * .15, .13, .14), V(s * .19, .12, .16)], .02), .010, "metal", 8)
tubo(p, V(-.12, .155, -.10), V(.12, .155, -.10), .011, "metal_osc", 8)
# --- faro
F = H(.0, 0, .088); caja(h, H(0, 0, .042), (.018, .014, .020), "metal_osc", .004, (X, eh, X.cross(eh))); faro_redondo(h, F, V(0, -.08, -1), .042, "cromo", .026)

# --- manillar
tubo(m, M(.10), M(.40), .0145, "aluminio", 12); disco(m, M(.115), em, .024, .03, "metal_osc", 14, bisel=.004); tubo(m, M(-.40 + .0), M(-.10), .012, "metal_osc", 8)
A = M(.42); caja(m, A, (.026, .022, .026), "aluminio", .008, (X, em, X.cross(em)))
def B_(x): a = abs(x); return A + X * x + Y * (.035 * min(1, max(0, a - .03) / .12)) + Z * (.13 * max(0, a - .10) / .22) ** 1.0
barrido(m, [B_(x) for x in (-.33, -.25, -.19, -.15, -.12, -.09, -.04, 0, .04, .09, .12, .15, .19, .25, .33)], .0125, "aluminio", 12)
for s in (-1, 1): puno(m, B_(s * .215), B_(s * .33), .0175, "cuero")
for s in (-1, 1): fr = freno(m, B_(s * .197), V(s, 0, .55), V(s * .35, -.35, -1), .125); cable(m, [fr, B_(s * .10) + V(0, .0, -.09), M(.30, s * .03, .055), M(.13, s * .012, .035)], .003)
arr = V(0, .62, -.78).normalized(); nor = V(0, .78, .62).normalized()
tubo(m, A + V(0, .01, 0), A + V(0, .045, .0), .012, "metal_osc", 8); pantalla(m, A + V(0, .062, .004), nor, arr, .048, .036, "18", 5, 3)
timbre(m, B_(.135) + V(0, .012, 0), V(0, 1, .3))
b0 = B_(-.125); tubo(m, b0, b0 + V(0, .030, 0), .006, "cromo", 8); c = b0 + V(0, .040, 0); e = V(0, .12, -1).normalized()              # bocina de payaso
revolucion(m, c, e, [(0, -.004), (.008, -.004), (.009, .05), (.014, .085), (.028, .112), (.040, .122), (.038, .123), (.012, .085), (0, .07)], "cromo", 18); disco(m, c - e * .006, e, .012, .012, "metal_osc", 12)
revolucion(m, c - e * .072, e, [(0, 0), (.016, .003), (.027, .016), (.030, .032), (.024, .050), (.012, .062), (.009, .068), (0, .068)], color("b02418"), 14)

# --- marcas
for s, n_ in ((-1, "mano_i"), (1, "mano_d")): marca(n_, B_(s * .272), V(-s * .5, 0, -1))
marca("asiento_1", (0, 1.04, .77)); marca("asiento_1_pie", (0, .15, .48)); marca("asiento_2", (0, .505, -.12)); marca("asiento_2_pie", (0, y0 + .012, -.56))
marca("faro_i", F + V(-.01, 0, -.03)); marca("faro_d", F + V(.01, 0, -.03)); marca("tanque", (.058, ry + .04, 1.18), (1, 0, 0)); marca("humo_motor", (0, .82, 1.05), (0, 1, 0), (0, 0, 1))
marca("trepar_1", (0, 0, 1.55), (0, 0, -1)); marca("trepar_2", (-.55, 0, -.32), (1, 0, 0)); marca("trepar_3", (.55, 0, -.32), (-1, 0, 0)); marca("trepar_4", (0, 0, -1.45), (0, 0, 1))
listo("bici_carga", (0, 1.66, .61), (0, .72, -.55))
