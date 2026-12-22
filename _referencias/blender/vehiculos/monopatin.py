"""1 · Monopatín eléctrico de alquiler, abandonado por la app SKRRT."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from dosruedas import *
empezar()
r = .125; zd, zt = -.50, .50; yt = .175                       # yt = tope de la tabla
ang = math.radians(13); eje = V(0, math.cos(ang), math.sin(ang)); base = V(0, .30, -.452)
def E(d, x=0, f=0): return base + eje * d + X * x + V(0, math.sin(ang), -math.cos(ang)) * f     # d por el poste, f hacia adelante
p = pieza("carroceria", (0, 0, 0), oxido=.05); m = pieza("manillar", base, arriba=eje)

# --- tabla
pol = redondear([(-.095, .40), (-.095, -.28), (-.06, -.345), (.06, -.345), (.095, -.28), (.095, .40)], .03)
pol2 = [(x, -z) for x, z in pol]                                # extruir usa (X, -Z) para que la normal mire arriba
extruir(p, pol2, V(0, yt - .036, 0), X, -Z, .058, "metal_osc", .010)
extruir(p, agrandar(pol2, -.007), V(0, yt - .004, 0), X, -Z, .008, "goma", .002)
for i in range(9): x = -.066 + .0165 * i; caja(p, V(x, yt + .001, .012), (.0032, .0016, .222), "goma", .0008, pasos=1)
for s in (-1, 1):
    barrido(p, [V(s * .096, yt - .030, z) for z in (-.27, .38)], .006, "pintura", 8, ovalo=(1.7, .6), giro_ref=Y)
    for z in (-.22, .33): extruir(p, rect(-.022, -.008, .022, .008, .004), V(s * .0965, yt - .046, z), Z, Y, .004, "luz_giro")
    for z in (-.15, -.02, .11, .24): tornillo(p, V(s * .085, yt - .064, z), -Y, .005)
mallar_texto(p, "1 PERSON ONLY", V(0, yt + .0008, .28), X, -Z, .035, color("e8e4d4"), .001, ancho_max=.15)
# --- cuello: de la tabla al poste
def cuello(d, w, h, z, y, a): return [V(0, y, z) + X * q.x + (Y * math.cos(a) + Z * math.sin(a)) * q.y for q in superelipse((0, 0, 0), X, Y, w, h, 3.4, 16)]
ks = ((.075, .026, -.29, .139, 0), (.066, .029, -.345, .145, .25), (.050, .031, -.39, .175, .75), (.039, .031, -.415, .225, 1.15), (.034, .031, -.425, .27, 1.3))
loft(p, [cuello(0, *k) for k in ks], "pintura")
tubo(p, E(-.055), E(.055), .031, "pintura", 20); 
for d in (-.055, .055): disco(p, E(d), eje, .034, .009, "metal_osc", 20, bisel=.002)
# --- horquilla y rueda delantera (giran con el manillar)
c = V(0, r, zd)
tubo(m, E(-.075), E(-.055), .026, "metal_osc", 16)
caja(m, E(-.085, 0, .006), (.048, .014, .030), "pintura", .009, (X, eje, X.cross(eje)))
for s in (-1, 1):
    barrido(m, codos([E(-.085, s * .038, .006), E(-.12, s * .041, .012), c + V(s * .041, .01, 0)], .03), [.013] * 7 + [.015], "pintura", 10, ovalo=(.6, 1.35), giro_ref=X) if False else loft(m, [[q + X * a.x + Z * a.y for a in superelipse((0, 0, 0), X, Y, w, h, 3, 12)] for q, w, h in ((E(-.08, s * .040, .006), .008, .022), (c + V(s * .040, .07, .008), .007, .018), (c + V(s * .040, .0, 0), .007, .017), (c + V(s * .040, -.018, 0), .006, .010))], "pintura")
    tornillo(m, c + X * s * .048, X * s, .010, "metal"); disco(m, c + X * s * .047, X, .014, .003, "metal", 14)
    disco(m, c + V(s * .0475, .062, .006), X, .013, .003, "luz_giro", 14)
guardabarros(m, c, r + .012, .070, -62, 48, "plastico", .010)
rueda_fina("rueda_d", c, r, .056, "manillar", "calle", "motor", mat="metal_osc", mat_cubo="plastico", R=.082, seg=28)
# --- rueda trasera, guardabarros con luz y freno de disco
c2 = V(0, r, zt)
for s in (-1, 1):
    loft(p, [[V(s * x, y, z) + X * a.x + Y * a.y for a in superelipse((0, 0, 0), X, Y, .006, h, 3, 12)] for x, y, z, h in ((.052, yt - .036, .36, .026), (.045, yt - .040, .43, .020), (.044, r, .50, .017), (.044, r, .518, .010))], "metal_osc"); tornillo(p, c2 + X * s * .050, X * s, .010)
    caja(p, V(s * .060, yt - .036, .385), (.020, .024, .03), "metal_osc", .006)
guardabarros(p, c2, r + .013, .074, 62, -72, "plastico", .012)
a = math.radians(-66); q = c2 + (Y * math.cos(a) - Z * math.sin(a)) * (r + .026); n = (Y * math.cos(a) - Z * math.sin(a)); t = X.cross(n)
caja(p, q, (.026, .010, .020), "plastico", .005, (X, n, t)); caja(p, q + n * .008, (.022, .006, .016), "luz_trasera", .004, (X, n, t))
rueda_fina("rueda_t", c2, r, .056, None, "calle", "fundida", 5, mat="metal_osc", freno_=(1, .056), R=.082, seg=28)
pinza(p, c2, .056, 1, .036, 45)
# --- pata
barrido(p, codos([V(-.09, yt - .062, -.06), V(-.125, yt - .070, -.045), V(-.165, .012, .02), V(-.185, .006, .03)], .02), .0065, "metal", 8)
# --- poste con cierre de plegado
sec = lambda d, w, h: [E(d, a.x, a.y) for a in superelipse((0, 0, 0), X, Y, w, h, 2.6, 14)]
loft(m, [sec(d, w, h) for d, w, h in ((.060, .027, .030), (.09, .025, .028), (.62, .022, .025), (.742, .021, .024))], "pintura")
caja(m, E(.088), (.034, .030, .036), "metal_osc", .010, (X, eje, X.cross(eje)))
barrido(m, [E(.108, .037, .0), E(.085, .042, .006), E(.045, .043, .012), E(.025, .040, .016)], [.007, .008, .007, .006], "aluminio", 8, ovalo=(.7, 1.3)); disco(m, E(.102, .035), X, .012, .010, "cromo", 12)
nf = V(0, math.sin(ang), -math.cos(ang))
for s in (-1, 1): mallar_texto(m, "SKRRT", E(.36, s * .0245), eje, nf * -s, .030, color("f4f0e0"), .001)
extruir(m, rect(-.016, -.020, .016, .020, .002), E(.60, 0, -.0258), X, eje, .001, color("f4f0e0"))      # el código para alquilarlo
rnd = random.Random(4)
for i in range(7):
    for j in range(7):
        if rnd.random() < .55: extruir(m, rect(-.0018, -.0018, .0018, .0018), E(.60 + (j - 3) * .0042, (i - 3) * .0042, -.0265), X, eje, .0006, "interior_negro")
# --- manillar
H = E(.765); caja(m, H, (.045, .024, .026), "plastico", .012, (X, eje, X.cross(eje)))
def B_(x): return H + X * x + V(0, .010 * min(1, abs(x) / .12), .035 * max(0, abs(x) - .10) / .16)
xs = [-.262, -.20, -.14, -.09, -.045, 0, .045, .09, .14, .20, .262]; barrido(m, [B_(x) for x in xs], .0125, "metal_osc", 12)
for s in (-1, 1): puno(m, B_(s * .148), B_(s * .262), .0165)
arr = V(0, .62, -.78).normalized(); nor = V(0, .78, .62).normalized()
pantalla(m, H + V(0, .028, .010), nor, arr, .050, .036, "15", 6, 2)
fr = freno(m, B_(-.128), -X + V(0, 0, .2), V(0, -.25, -1), .125)
# acelerador de pulgar
tubo(m, B_(.112), B_(.134), .019, "plastico", 16); barrido(m, [B_(.123) + V(0, -.012, .012), B_(.123) + V(.004, -.020, .028), B_(.123) + V(.012, -.020, .042)], [.006, .008, .009], color("d83a20"), 8, ovalo=(1.5, .6), giro_ref=X)
timbre(m, B_(-.088) + V(0, .012, 0), V(0, 1, .3))
cable(m, [fr, B_(-.07) + V(0, -.03, -.07), E(.66, -.03, .06), E(.56, -.010, .036), E(.52, -.010, .012)], .003)
cable(m, [B_(.112) + V(0, -.012, -.01), B_(.06) + V(0, -.04, -.05), E(.66, .02, .055), E(.56, .010, .036), E(.52, .010, .012)], .003)
cable(m, [E(.12, 0, .036), E(.05, .01, .055), E(-.05, .035, .05), c + V(.034, .06, -.02), c + V(.040, .0, .0)], .0035); cable(p, [E(.05, .0, -.035), V(.03, .24, -.36), V(.045, .18, -.32)], .004)
# faro
L = E(.700, 0, .026); caja(m, L, (.021, .022, .016), "plastico", .008, (X, eje, X.cross(eje))); faro_redondo(m, L + V(0, 0, -.018), V(0, -.06, -1), .017, "plastico", .012)
# --- marcas
for s, k in ((-1, "mano_i"), (1, "mano_d")): marca(k, B_(s * .205), V(-s * .2, 0, -1))
marca("asiento_1_pie", (0, yt, -.12)); marca("asiento_2_pie", (0, yt, .20)); marca("faro_i", L + V(0, 0, -.03)); marca("tanque", (.097, yt - .035, -.27), (1, 0, 0)); marca("humo_motor", c, (0, 1, 0), (0, 0, 1))
marca("trepar_1", (0, 0, .68), (0, 0, -1)); marca("trepar_2", (-.35, 0, 0), (1, 0, 0)); marca("trepar_3", (.35, 0, 0), (-1, 0, 0))
listo("monopatin", (0, yt + 1.62, -.08), (0, 1.0, -.50))
