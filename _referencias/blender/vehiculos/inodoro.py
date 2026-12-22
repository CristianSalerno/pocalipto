"""13 · El trono: inodoro de porcelana con motorcito, mochila alta de cadena, sopapa de manillar y papel al viento."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tontos import *
from mathutils import Matrix
empezar(); tono("pintura", "f6f4ee"); tono("pintura2", "d8342a")
POR = color("f4f2ec"); CR, ROSA, MAD = color("fbf6e6"), color("f29ab8"), "madera"; BRONCE = color("b98a3a"); AG = color("4fa8d8"); PATO = color("ffd21f")
p = pieza("carroceria", oxido=.012); it = pieza("interior", oxido=.05); lu = pieza("luces")
PISO = .175; ZR_, ZF_ = .46, -.46; TX = .30

def huevo(y, a, zf, zr, n=28):
    """Óvalo de inodoro: puntiagudo adelante (-Z), chato atrás."""
    zc = zr - (zr - zf) * .40; pts = []
    for i in range(n):
        t = 2 * math.pi * i / n; s, c = math.sin(t), math.cos(t)
        pts.append(V(a * math.copysign(abs(s) ** (.92 if c < 0 else .80), s), y, zc + (c * (zr - zc) if c > 0 else c * (zc - zf))))
    return pts
# ---------------------------------------------------------------- taza de porcelana
fuera = [(.180, .135, -.215, .28), (.200, .142, -.222, .287), (.215, .138, -.216, .282), (.26, .112, -.165, .262), (.32, .108, -.155, .258), (.38, .130, -.20, .262), (.44, .168, -.275, .268), (.485, .188, -.318, .27), (.503, .198, -.330, .275), (.522, .198, -.330, .275), (.530, .190, -.322, .268),
         (.530, .145, -.272, .165), (.515, .138, -.262, .155), (.44, .120, -.225, .135), (.37, .075, -.13, .08)]
loft(p, [huevo(*f) for f in fuera], POR, tapas=False)
v = [p.vert(q) for q in huevo(.372, .078, -.135, .083)]; p.cara(v, AG)
loft(p, [huevo(.183, .135, -.215, .28)[::-1], huevo(.179, .12, -.2, .26)[::-1]], POR)
caja(p, V(0, .475, .30), (.115, .055, .055), POR, .02)                                   # lomo de atrás, donde va la tapa
for s in (1, -1): bola(p, V(s * .137, .205, .02), .016, "cromo", 8, 5, (1, .8, 1)); disco(p, V(s * .134, .19, .02), Y, .026, .008, POR, 12)
# aro de madera
aro = [q for q in huevo(.549, .168, -.302, .235, 32)]; barrido(p, aro, .044, MAD, 8, cerrado=True, ovalo=(1, .36), giro_ref=Y)
for s in (1, -1): caja(p, V(s * .10, .545, -.262), (.014, .010, .02), "goma", .003)
# ---------------------------------------------------------------- tapa levantada = respaldo
B0 = V(0, .555, .268); inc = math.radians(13); arT = V(0, math.cos(inc), math.sin(inc)); nT = V(0, math.sin(inc), -math.cos(inc))
tapa = [(q.x, (.235 - q.z)) for q in huevo(0, .196, -.265, .235, 30)]; tapa = tapa if area(tapa) > 0 else tapa[::-1]
CT = B0 + nT * .012; extruir(p, tapa, CT, -X, arT, .024, MAD, .007)
extruir(p, agrandar(tapa, -.035), CT + nT * .010, -X, arT, .012, color("e9cfa0"), .004)
for s in (1, -1): tubo(p, B0 + V(s * .045, -.012, .004), B0 + V(s * .105, -.012, .004), .015, "cromo", 10); caja(p, B0 + V(s * .075, .02, .02), (.018, .03, .006), "cromo", .003, (X, arT, -nT))
nz = nT * .0175
mallar_texto(p, "OCCUPIED", CT + arT * .385 + nz, -X, arT, .055, "pintura2", .001, ancho_max=.21)
cor = [(-.06, 0), (.06, 0), (.075, .075), (.035, .04), (0, .09), (-.035, .04), (-.075, .075)]; extruir(p, cor, CT + arT * .255 + nz, -X, arT, .003, PATO)


# ---------------------------------------------------------------- chasis de caño y alfombrita
def lado_caño(s): return codos([V(s * .20, .145, -.66), V(s * .20, .145, .60)], .03)
for s in (1, -1): tubo(p, V(s * .20, .145, -.70), V(s * .20, .145, .62), .017, "pintura2", 9)
for z in (-.70, .62): tubo(p, V(-.215, .145, z), V(.215, .145, z), .017, "pintura2", 9)
extruir(p, redondear(rect(-.255, -.72, .255, .30), .07, 5), V(0, .168, 0), X, Z, .012, "aluminio", .003)
def pelo(pol, m=.010, paso=.028):                                                     # borde peludito
    out = []; k = 0
    for a, c in zip(pol, pol[1:] + pol[:1]):
        l = math.dist(a, c); n = max(1, round(l / paso))
        for i in range(n): d = m if k % 2 else -m * .4; e = ((c[1] - a[1]) / l, -(c[0] - a[0]) / l); out.append((a[0] + (c[0] - a[0]) * i / n + e[0] * d, a[1] + (c[1] - a[1]) * i / n + e[1] * d)); k += 1
    return out
base_u = [(q.x * 1.12, q.z - .008) for q in huevo(0, .142, -.222, .287, 28)]; u = sorted([q for q in base_u if q[1] < .0], key=lambda q: q[0])
mat = redondear([(-.235, .0), (-.235, -.60), (.235, -.60), (.235, .0)], .06, 4); mat = [q for q in mat]
mat = [(.235, .0)] + u[::-1] + [(-.235, .0)] + redondear([(-.235, -.10), (-.235, -.60), (.235, -.60), (.235, -.10)], .06, 4); mat = mat if area(mat) > 0 else mat[::-1]
extruir(p, pelo(mat), V(0, .186, 0), X, -Z if False else Z, .026, ROSA, .008)
mallar_texto(p, "PLEASE AIM", V(0, .1995, -.50), X, -Z, .075, CR, .001, ancho_max=.36)
for s in (1, -1):                                                                       # huellas mojadas
    extruir(p, [(math.cos(a) * .035, math.sin(a) * .075) for a in [2 * math.pi * i / 12 for i in range(12)]], V(s * .10, .1995, -.36), X, -Z, .001, color("d9799b"))

# ---------------------------------------------------------------- ruedas, ejes y guardabarros
for z, n in ((ZF_, "d"), (ZR_, "t")):
    tubo(p, V(-TX, .13, z), V(TX, .13, z), .013, "metal", 8); caja(p, V(0, .135, z), (.10, .022, .03), "metal_osc", .006)
    for s, l in ((1, "d"), (-1, "i")):
        rueda("rueda_%s%s" % (n, l), V(s * TX, .130, z), r=.132, ancho=.085, lado=s, llanta="aleacion", rayos=5, r_llanta=.072, dibujo="calle", seg=18)
        arco = [V(s * (TX + .003), .130 + math.sin(a) * .155, z - math.cos(a) * .155) for a in [math.radians(20 + 14 * i) for i in range(11)]]
        barrido(p, arco, .052, POR, 8, ovalo=(1, .12), giro_ref=X); tubo(p, V(s * .20, .15, z), V(s * .262, .275, z), .009, "cromo", 6)

# ---------------------------------------------------------------- motorcito de un cilindro atrás
M = V(0, .30, .47)
caja(p, V(0, .185, .47), (.13, .012, .11), "metal_osc", .004)
revolucion(p, V(-.085, .27, .47), X, [(0, 0), (.066, 0), (.078, .014), (.078, .15), (.066, .164), (0, .164)], "aluminio", 20)
ec = V(0, .92, .38).normalized(); c0 = V(0, .32, .485)
tubo(p, c0, c0 + ec * .165, .040, "metal_osc", 12)
for k in range(6): cc = c0 + ec * (.035 + k * .023); extruir(p, redondear(rect(-.062, -.058, .062, .058), .018, 2), cc, X, ec.cross(X), .007, "aluminio")
caja(p, c0 + ec * .178, (.05, .016, .046), "pintura2", .008, (X, ec, X.cross(ec))); tubo(p, c0 + ec * .19, c0 + ec * .225, .011, CR, 8); barrido(p, bezier3(c0 + ec * .22, c0 + ec * .28, V(-.08, .50, .56), V(-.085, .33, .53), 7), .006, "goma", 6)
revolucion(p, V(.078, .27, .47), X, [(.076, 0), (.076, .03), (.066, .045), (.02, .050), (0, .050)], "pintura2", 20)          # arranque de piolín
for k in range(6): a = math.radians(60 * k); caja(p, V(.128, .27 + math.sin(a) * .042, .47 + math.cos(a) * .042), (.002, .017, .005), "interior_negro", 0, (X, V(0, math.sin(a), math.cos(a)), V(0, -math.cos(a), math.sin(a))))
tubo(p, V(.112, .335, .505), V(.150, .352, .512), .004, CR, 5); tubo(p, V(.150, .352, .478), V(.150, .352, .546), .010, "goma", 8)
revolucion(p, V(-.085, .27, .47), -X, [(.030, 0), (.030, .02), (.042, .02), (.042, .034), (0, .034)], "metal", 14)             # piñón y correa
revolucion(p, V(-.105, .13, .46), -X, [(.060, 0), (.060, .014), (.02, .016), (0, .016)], "metal", 16)
cor_ = [V(-.112, .27 + math.sin(a) * .043, .47 + math.cos(a) * .043) for a in [math.radians(-10 + 25 * i) for i in range(9)]] + [V(-.112, .13 + math.sin(a) * .062, .46 + math.cos(a) * .062) for a in [math.radians(180 + 22 * i) for i in range(9)]]; barrido(p, cor_, .007, "goma", 5, cerrado=True)
esc = codos([c0 + ec * .10 + V(-.03, 0, .05), V(-.06, .43, .66), V(-.20, .42, .66), V(-.20, .84, .66)], .05); barrido(p, esc, .017, "cromo", 10)
revolucion(p, V(-.20, .54, .66), Y, [(.017, -.02), (.036, 0), (.036, .20), (.017, .22)], "metal", 14); q = V(-.20, .84, .66)
revolucion(p, q - Y * .012, Y, [(.017, 0), (.022, 0), (.034, .05), (.030, .05), (.015, .004)], "cromo", 12); extruir(p, [(math.cos(a) * .032, math.sin(a) * .032) for a in [2 * math.pi * i / 12 for i in range(12)]], q + V(0, .058, .018), X, V(0, .75, -.66), .004, "metal")
marca("escape", q + V(0, .06, .01), Y, Z); marca("humo_motor", c0 + ec * .2, Y, Z)

# ---------------------------------------------------------------- mochila alta con cadena (tanque de nafta y bocina)
YM, ZM = 1.72, .50
tubo(p, V(0, .47, .34), V(0, .47, .40), .034, BRONCE, 12)
barrido(p, codos([V(0, .47, .36), V(0, .47, .435), V(0, YM - .10, .435)], .05), .022, BRONCE, 12)
for y in (.62, 1.10, YM - .125): disco(p, V(0, y, .435), Y, .032, .022, BRONCE, 12, bisel=.004)
for s in (1, -1):
    barrido(p, codos([V(s * .20, .145, .60), V(s * .20, .60, .60), V(s * .17, 1.25, .52), V(s * .17, YM - .13, .50)], .08), .013, "pintura2", 8)
barrido(p, codos([V(-.185, 1.02, .55), V(0, 1.02, .457), V(.185, 1.02, .55)], .04), .009, "pintura2", 6)
sec = lambda y, a, c: [V(x, y, ZM + z) for x, z in redondear(rect(-a, -c, a, c), .045, 4)][::-1]
loft(p, [sec(YM + y, a, c) for y, a, c in ((-.125, .20, .070), (-.115, .215, .082), (.05, .235, .095), (.10, .240, .098))], POR)
loft(p, [sec(YM + y, a, c) for y, a, c in ((.10, .252, .110), (.125, .255, .113), (.145, .235, .095), (.152, .20, .07))], POR)
mallar_texto(p, "2", V(0, YM - .01, ZM - .0955), -X, V(0, 1, -.08).normalized(), .15, "pintura2", .001, fuente="RussoOne-Regular.ttf")
for s in (1, -1): extruir(p, [(math.cos(a) * .012, math.sin(a) * .012) for a in [2 * math.pi * i / 8 for i in range(8)]], V(s * .19, YM + .07, ZM - .0985), -X, Y, .004, "cromo")
mallar_texto(p, "FLUSH &", V(0, YM + .045, ZM + .0965), X, V(0, 1, .08).normalized(), .075, AG, .001); mallar_texto(p, "FURIOUS", V(0, YM - .045, ZM + .093), X, V(0, 1, .12).normalized(), .095, "pintura2", .001, ancho_max=.38)
revolucion(p, V(-.13, YM + .148, ZM), Y, [(.034, 0), (.034, .022), (.028, .030), (0, .031)], "cromo", 14); marca("tanque", V(-.13, YM + .18, ZM), Y, Z)
CB = c0 + ec * .075 + X * .085; caja(p, CB, (.026, .026, .024), "metal", .005); disco(p, CB + X * .026, X, .026, .022, "pintura2", 12); tubo(p, CB + X * .012 + Y * .02, CB + X * .012 + Y * .045, .009, "cromo", 7)
barrido(p, bezier3(V(-.10, YM - .12, ZM + .02), V(-.10, 1.2, .66), V(.13, .9, .62), CB + X * .012 + Y * .03, 14), .007, color("e8c86a"), 6)       # manguera de nafta
# palanca, cadena y trompeta
PL = V(.30, YM + .06, ZM - .02); tubo(p, V(.22, YM + .06, ZM - .02), PL, .008, BRONCE, 7); barrido(p, [PL + V(0, .015, .05), PL + V(0, .02, 0), PL + V(0, .005, -.10), PL + V(0, -.01, -.17)], .009, BRONCE, 7)
a0, a1 = PL + V(0, -.015, -.165), V(.30, 1.17, .315); cadena(p, a0, a1, .030, .0032, .009, BRONCE)
revolucion(p, a1, -Y, [(0, 0), (.010, .002), (.010, .012), (.022, .03), (.026, .06), (.018, .09), (.022, .105), (.012, .12), (0, .122)], MAD, 12); mallar_texto(p, "HONK", a1 - Y * .055 + V(0, 0, -.0265), -X, Y, .016, CR, .001)
o = V(-.255, YM - .02, ZM - .03); revolucion(p, o + Z * .10, -Z, [(0, 0), (.034, .0), (.040, .03), (.030, .06), (.012, .07), (.012, .15), (.022, .20), (.05, .245), (.066, .26), (.060, .258), (.03, .21), (0, .16)], BRONCE, 16); bola(p, o + Z * .115, .040, "goma", 12, 8)

# ---------------------------------------------------------------- papel higiénico al viento
RQ = V(.262, .50, .02); tubo(p, V(.17, .45, .02), V(.215, .50, .02), .007, "cromo", 6); tubo(p, V(.19, .50, .02), V(.345, .50, .02), .007, "cromo", 8); bola(p, V(.348, .50, .02), .012, "cromo", 8, 6)
revolucion(p, V(.215, .50, .02), X, [(.021, 0), (.060, 0), (.062, .004), (.062, .102), (.060, .106), (.021, .106), (.021, 0)], CR, 22); revolucion(p, V(.214, .50, .02), X, [(.0215, 0), (.0215, .108), (.018, .108), (.018, 0), (.0215, 0)], color("a88455"), 12)
tira = [V(.268, .562, .02), V(.268, .566, .07), V(.27, .56, .16), V(.285, .575, .26), V(.30, .615, .36), V(.31, .63, .46), V(.315, .605, .56), V(.325, .59, .66), V(.345, .62, .76), V(.36, .675, .85), V(.365, .69, .93), V(.375, .665, 1.0)]
tira = [q + X * .075 * min(1, max(0, (q.z - .07) / .3)) for q in tira]
gi = [0, 0, 5, 15, 22, 10, -12, -25, -10, 15, 25, 10]; secs = []
for q, g in zip(tira, gi):
    e = V(math.cos(math.radians(g)), math.sin(math.radians(g)), 0); n = V(-e.y, e.x, 0) * .0012; secs.append([q - e * .05 - n, q + e * .05 - n, q + e * .05 + n, q - e * .05 + n])
loft(p, secs, CR)

# ---------------------------------------------------------------- revistero a la izquierda
Cc = V(-.262, .36, .03); barrido(p, codos([V(-.235, .50, -.09), V(-.235, .27, -.09), V(-.235, .27, .15), V(-.235, .50, .15)], .02), .006, "cromo", 6); barrido(p, codos([V(-.292, .43, -.09), V(-.292, .27, -.09), V(-.292, .27, .15), V(-.292, .43, .15)], .02), .006, "cromo", 6)
for z in (-.09, .15): tubo(p, V(-.235, .43, z), V(-.292, .43, z), .006, "cromo", 6); 
for y in (.29,): barra(p, V(-.262, y, .03), (.028, .004, .12), "cromo")
for z in (-.05, .11): tubo(p, V(-.13, .40, z), V(-.235, .40, z), .007, "cromo", 6)
for k, (x, h, c, z) in enumerate(((-.250, .17, AG, .02), (-.272, .145, PATO, .04))): caja(p, V(x, .295 + h, z), (.007, h, .10), c, .002); 
mallar_texto(p, "WIPED!", V(-.2795, .54, .04), Z, Y, .055, "pintura2", .001, ancho_max=.17); mallar_texto(p, "MAGAZINE", V(-.2795, .495, .04), Z, Y, .022, "interior_negro", .001, ancho_max=.17)

# ---------------------------------------------------------------- columna, faro y manillar-sopapa
P0, P1 = V(0, .15, -.70), V(0, .965, -.56); e = (P1 - P0).normalized(); ad = X.cross(e).normalized(); ad = ad if ad.z < 0 else -ad
tubo(p, P0, P1 - e * .06, .022, "pintura2", 12); revolucion(p, P1 - e * .10, e, [(.022, 0), (.032, .004), (.032, .05), (.026, .056), (0, .056)], "cromo", 14)
for s in (1, -1): barrido(p, codos([V(s * .20, .145, -.68), V(s * .10, .25, -.69), P0 + e * .26], .05), .012, "pintura2", 8)
FA = P0 + e * .60 + ad * .075; revolucion(p, FA + Z * .055, -Z, [(0, 0), (.035, .004), (.066, .035), (.078, .06), (.078, .07)], "cromo", 20); faro_redondo(lu, FA - Z * .014, -Z, .074, hondo=.04, lente=pieza("lente_di", FA - Z * .02)); marca("faro_i", FA - Z * .03 + X * -.01); marca("faro_d", FA - Z * .03 + X * .01)
tubo(p, P0 + e * .60, FA + Z * .02, .012, "cromo", 8)
pl = P0 + e * .33 + ad * .032; 
extruir(p, [(math.cos(a) * .115, math.sin(a) * .095) for a in [2 * math.pi * i / 24 for i in range(24)]], pl, -X, e, .008, POR, .002); extruir(p, [(math.cos(a) * .10, math.sin(a) * .080) for a in [2 * math.pi * i / 24 for i in range(24)]], pl + ad * .004, -X, e, .003, "pintura2"); mallar_texto(p, "No.2", pl + ad * .0062, -X, e, .085, CR, .001, ancho_max=.16)
m = pieza("manillar", P1, arriba=e)
tubo(m, P1 - e * .05, P1 + e * .015, .018, "cromo", 10); caja(m, P1, (.045, .022, .026), "cromo", .008, (X, e, ad)); YB = P1 + e * .022
tubo(m, YB - X * .27, YB + X * .30, .0145, MAD, 10)
revolucion(m, YB - X * .255, -X, [(.0145, 0), (.026, .004), (.030, .025), (.036, .04), (.066, .058), (.082, .085), (.086, .125), (.080, .128), (.074, .122), (.068, .09), (.03, .06), (0, .058)], "pintura2", 22)       # la sopapa
tubo(m, YB + X * .14, YB + X * .26, .019, "goma", 12)
for k in range(5): disco(m, YB + X * (.150 + k * .025), X, .0215, .008, "goma", 10)
tubo(m, YB - X * .13, YB - X * .235, .019, "goma", 12)
revolucion(m, YB + X * .285, X, [(.0145, 0), (.020, .004), (.022, .02), (.030, .035), (.034, .06), (.034, .10), (.024, .125), (0, .130)], CR, 14)                       # escobilla
for k in range(60):
    a = k * 2.4; x = .335 + .075 * (k / 59); d = V(0, math.sin(a), math.cos(a)); b0 = YB + X * x; barrido(m, [b0 + d * .026, b0 + d * .060 + X * .004], [.0065, .0085], (AG if k % 3 == 0 else CR), 4)
barrido(m, [YB + X * .13 + ad * .01, YB + X * .14 + ad * .05 + e * -.005, YB + X * .24 + ad * .062 - e * .005], .005, "cromo", 6)   # freno
# patito de goma
vp = m.marca()[0]
D = P1 + e * .040 + V(0, .032, -.005); bola(m, D, .040, PATO, 14, 9, (.92, .78, 1.15)); bola(m, D + V(0, .048, -.022), .028, PATO, 12, 8)
barrido(m, [D + V(0, .008, .035), D + V(0, .028, .058)], [.018, .004], PATO, 7); loft(m, [superelipse(D + V(0, .044, -.044 - k * .022), X, Y, .015 - k * .003, .007 - k * .003, 2, 8) for k in (0, .5, 1)], color("f07a1a"))
for s in (1, -1): bola(m, D + V(s * .017, .056, -.040), .0055, "interior_negro", 6, 4); bola(m, D + V(s * .036, .005, .004), .020, PATO, 8, 5, (.4, .7, 1.2))
m.mover(vp, Matrix.Translation(D + V(-.075, -.008, -.01)) @ Matrix.Scale(.8, 4) @ Matrix.Translation(-D))
# luces de atrás
for s, l in ((1, "d"), (-1, "i")): c0_ = V(s * .20, .30, .618); disco(p, c0_, Z, .034, .012, "cromo", 14); revolucion(pieza("lente_t" + l, c0_), c0_ + Z * .004, Z, [(.028, 0), (.026, .012), (.014, .020), (0, .022)], "luz_trasera", 14)
patente(p, V(0, .245, .645), Z, "P00P 2", .24, .085)
tubo(p, V(-.1, .215, .632), V(.1, .215, .632), .008, "metal", 6)

marca("asiento_1", V(0, .635, .04)); marca("asiento_1_pie", V(0, .20, -.42)); marca("acople", V(0, .20, .68), Z)
for k, (q, h) in enumerate(((V(0, 0, -1.0), Z), (V(-.62, 0, 0), X), (V(.62, 0, 0), -X), (V(0, 0, 1.0), -Z)), 1): marca("trepar_%d" % k, q, h)
fin("inodoro")
