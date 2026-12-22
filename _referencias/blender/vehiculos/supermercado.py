"""Carrito de supermercado con motor de motosierra."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sueltas import *
empezar(); pintar("d9341f", "f07c1c")
ROJO, NAR, NEG, GRIS, ESPUMA, PALO = color("cf2f22"), color("ee6f12"), color("1b1b1d"), color("a9adb0"), color("ff5fa8"), color("c9a063")
c = pieza("carroceria", oxido=.3); al = lambda a, b, r=.0028, m="metal": tubo(c, a, b, r, m, 5, False)
# ---- canasto de alambre: P(lado, u de adelante a atrás, v de abajo a arriba)
def P(s, u, v):
    a = V(.225, .47, -.30).lerp(V(.262, .52, .44), u); b = V(.262, .90, -.34).lerp(V(.305, .98, .51), u); p = a.lerp(b, v); return V(p.x * s, p.y, p.z)
def F(x, u): p = P(1, u, 0); return V(p.x * x, p.y, p.z)
def R(x, v): p = P(1, 1, v); return V(p.x * x, p.y, p.z)
n = 12
for s in (-1, 1):
    for i in range(n + 1): al(P(s, i / n, 0), P(s, i / n, 1))
    for v in (.0, .16, .32, .48, .64, .82): al(P(s, 0, v), P(s, 1, v), .0036)
    c.trozo(); tubo(c, P(s, -.01, 1), P(s, 1, 1), .009, "cromo", 9); tubo(c, P(s, 0, 0), P(s, 0, 1), .007, "cromo", 8)
for i in range(n + 1): al(F(-1, i / n), F(1, i / n))
for i in range(9): al(F(-1 + .25 * i, 0), F(-1 + .25 * i, 1), .0032); al(R(-1 + .25 * i, 0), R(-1 + .25 * i, 1))
for v in (.16, .32, .48, .64, .82): al(R(-1, v), R(1, v), .0036)
tubo(c, R(-1, 1), R(1, 1), .009, "cromo", 9); tubo(c, F(-1, 0), F(1, 0), .008, "cromo", 8)
random.seed(4)
for i in range(9):                                   # alambres cortados del frente, doblados
    p = F(-1 + .25 * i, 0); d = V(random.uniform(-.02, .02), random.uniform(-.05, .01), -random.uniform(.03, .08)); barrido(c, [p, p + d * .5 + Y * .012, p + d], .0028, "metal", 5)
# flota-flota rosa (fideo de pileta) en los bordes cortados, atado con cinta
for s in (-1, 1):
    pts = [P(s, 0, .06), P(s, 0, .35), P(s, 0, .7), P(s, 0, .97), P(s, .05, 1.06), P(s, .16, 1.03), P(s, .3, 1.02)]; barrido(c.trozo(), pts, .030, ESPUMA, 12)
    for v in (.22, .62): cinta(c, P(s, 0, v - .045), P(s, 0, v + .045), .033)
    cinta(c, P(s, .20, 1.028), P(s, .26, 1.022), .033)
# ---- bastidor
for s in (-1, 1):
    ch = codos([V(s * .20, .175, -.50), V(s * .27, .175, .40), V(s * .275, .20, .46), V(s * .31, .98, .55), V(s * .31, 1.04, .62)], .06); barrido(c.trozo(), ch, .0135, "cromo", 10)
    barrido(c, codos([V(s * .225, .18, -.12), V(s * .24, .34, -.16), P(s, .08, 0)], .05), .011, "cromo", 8); al(V(s * .27, .19, .3), P(s, .85, 0), .009, "cromo")
    caja(c, V(s * .33, .15, .46), (.012, .045, .04), "metal_osc", .008)
tubo(c, V(-.20, .175, -.50), V(.20, .175, -.50), .0135, "cromo", 10); tubo(c, V(-.23, .175, -.12), V(.23, .175, -.12), .010, "cromo", 8)
for i in range(8): z = -.10 + .068 * i; al(V(-.255, .182, z), V(.255, .182, z))
for x in (-.16, -.05, .05, .16): al(V(x, .186, -.12), V(x, .186, .42), .0035)
tubo(c, V(-.34, .15, .46), V(.34, .15, .46), .013, "metal_osc", 10)
# paragolpes / apoyapiés de fideo verde
VE = color("7ad03a"); barrido(c.trozo(), bezier(V(-.32, .215, -.52), V(0, .215, -.70), V(.32, .215, -.52), 10), .034, VE, 12)
for x in (-.19, .19): cinta(c, V(x - .02, .213, -.585), V(x + .02, .213, -.585), .040)
for x in (-.15, .15): tubo(c, V(x, .18, -.50), V(x, .205, -.60), .010, "metal", 8)
mad = color("a67a48"); tabla(c, V(-.20, .262, -.55), V(.20, .262, -.55), .11, .018, mad, Z); 
for x in (-.15, .15): tubo(c, V(x, .18, -.52), V(x, .255, -.55), .009, "metal", 8); tornillo(c, V(x, .271, -.55), Y)
# ---- ruedas
for nom, x, z, r in (("rueda_di", -.225, -.44, .075), ("rueda_dd", .225, -.44, .075)):
    s = 1 if x > 0 else -1; rueda(nom, V(x, r, z), r, .034, s, "maciza", r * .55, dibujo="liso", seg=18)
    for k in (-1, 1): tabla(c, V(x + k * .024, r, z), V(x + k * .022, .148, z - .015), .032, .004, "metal", Z, .001)
    caja(c, V(x, .150, z - .015), (.028, .006, .03), "metal", .003); tubo(c, V(x, .15, z - .02), V(x, .178, z - .02), .012, "cromo", 10); tubo(c, V(x - .032, r, z), V(x + .032, r, z), .006, "cromo", 8)
for nom, x in (("rueda_ti", -.375), ("rueda_td", .375)): rueda(nom, V(x, .15, .46), .15, .075, 1 if x > 0 else -1, "acero", .075, dibujo="tacos", seg=16)
# ---- manija y carteles
tubo(c.trozo(), V(-.31, 1.04, .62), V(.31, 1.04, .62), .013, "cromo", 10); tubo(c.trozo(), V(-.26, 1.04, .62), V(.26, 1.04, .62), .021, ROJO, 14)
extruir(c, redondear([(-.18, -.024), (.18, -.024), (.18, .024), (-.18, .024)], .01, 3), V(0, 1.052, .636), X, V(0, .8, -.6), .012, color("f2efe6"), .003); mallar_texto(c, "10 ITEMS OR LESS", V(0, 1.0562, .6406), X, V(0, .8, -.6), .027, ROJO, .001, "Bungee-Regular.ttf", .32)
for s in (-1, 1):
    a = (P(s, .30, .5) - P(s, .9, .5)).normalized() * (1 if s > 0 else -1); b = (P(s, .5, .8) - P(s, .5, .2)); b = (b - b.dot(a) * a).normalized(); nn = a.cross(b); q = P(s, .62, .53) + nn * .012
    extruir(c.trozo(), redondear([(-.19, -.085), (.19, -.085), (.19, .085), (-.19, .085)], .03, 4), q, a, b, .010, ROJO, .003); mallar_texto(c, "CHEAPO", q + nn * .0052 + b * .022, a, b, .072, color("ffd428"), .003, "Bangers.ttf", .30); mallar_texto(c, "MART  WE'RE STILL OPEN", q + nn * .0052 - b * .045, a, b, .026, color("f6f2e6"), .001, "Bungee-Regular.ttf", .33)
patente(c, V(0, .60, .497), V(0, -.1, 1), "AISLE 9", .24, .085)
# ---- interior: almohadones y compras
k = pieza("interior")
almohada(k, F(0, .5) + V(0, .045, .02), (.215, .045, .23), color("3f7fb5"), (X, V(0, 1, -.06), V(0, .06, 1)), seg=16)
almohada(k, V(0, .80, .415), (.23, .055, .19), color("e2c24a"), (X, V(0, .10, -1), V(0, 1, .10)))
def rollo_papel(p, eje):
    revolucion(k.trozo(), p, eje, [(.020, -.05), (.054, -.05), (.055, 0), (.054, .05), (.020, .05), (.020, -.05)], color("f3f0ea"), 16)
def baguette(a, b, r=.032):
    a, b = Vector(a), Vector(b); barrido(k.trozo(), [a.lerp(b, t) for t in (0, .06, .2, .5, .8, .94, 1)], [r * .45, r * .8, r, r * 1.03, r, r * .8, r * .45], color("c98a42"), 9)
    for t in (.2, .35, .5, .65, .8): q = a.lerp(b, t); d = (b - a).normalized(); f = V(0, 0, 1); f = (f - f.dot(d) * d).normalized(); barrido(k, [q + (f * math.cos(h) + d.cross(f) * math.sin(h)) * r * 1.0 + d * h * r * .5 for h in (-.8, -.4, 0, .4, .8)], .005, color("efd19a"), 5)
f0 = len(k.f)
loft(k.trozo(), [[V(.20 + x * w, y, .40 + z * w * .62) for x, z in ((-1, 1), (1, 1), (1, -1), (-1, -1))] for y, w in ((.99, .085), (.70, .075))], color("b88d5a")); derecho(k, f0)
baguette(V(.17, .76, .42), V(.13, 1.27, .48)); baguette(V(.22, .76, .40), V(.29, 1.22, .42), .030); rollo_papel(V(.245, 1.03, .42), V(.3, 1, 0))
def lata(p, m, t, r=.036, h=.10):
    p = Vector(p); revolucion(k.trozo(), p, Y, [(0, 0), (r, 0), (r, .004), (r * .97, .006), (r * .97, h - .006), (r, h - .004), (r, h), (r * .93, h - .003), (0, h - .003)], "metal", 16); revolucion(k, p, Y, [(r * .985, .010), (r * .985, h - .010)], color(m), 16)
for x, z, m, t in ((-.20, -.05, "2f8a4a", "PEAS"), (-.11, -.055, "d8a020", "CORN"), (-.16, .035, "c03028", "BEANS"), (.20, -.04, "7a3a90", "PRUNES")): lata((x, .190, z), m, t)
bidon(k, V(.02, .335, .22), (.13, .135, .065), texto="GAS-ISH")
ley = V(-.215, .60, .30); f0 = len(k.f)
# ---- motosierra (cruzada atrás, con la espada para afuera)
m = pieza("motosierra", V(0, .50, .74), "carroceria"); v0 = len(m.v)
tabla(c, V(0, .398, .52), V(0, .398, .94), .20, .02, mad, X); 
for s in (-1, 1): barrido(c.trozo(), codos([V(s * .285, .36, .487), V(s * .10, .383, .56), V(s * .09, .383, .92)], .05), .010, "metal_osc", 8); tubo(c, V(s * .285, .60, .513), V(s * .09, .39, .88), .007, "metal_osc", 8)
q = lambda x, y, z: V(x, y, z)
f0 = len(m.f); loft(m, [superelipse(q(0, .50 + dy, z), X, Y, a, b, 4, 20) for z, a, b, dy in ((.575, .045, .05, 0), (.60, .072, .078, 0), (.72, .078, .090, .004), (.84, .076, .082, 0), (.875, .06, .06, -.01))], "pintura2"); derecho(m, f0)
caja(m.trozo(), q(0, .425, .73), (.068, .02, .14), NEG, .01); f0 = len(m.f); loft(m.trozo(), [superelipse(q(0, .600 + dy, z), X, Y, a, b, 3.4, 16) for z, a, b, dy in ((.60, .04, .02, -.02), (.63, .058, .038, 0), (.76, .055, .036, 0), (.80, .035, .02, -.02))], NEG); derecho(m, f0)
revolucion(m.trozo(), q(-.070, .50, .72), -X, [(.075, 0), (.074, .022), (.055, .034), (0, .036)], "pintura2", 22)
for i in range(8):
    t = math.tau * i / 8; u = V(0, math.cos(t), math.sin(t)); extruir(m, rect(-.016, -.0035, .016, .0035), q(-.1055, .50, .72) + u * .036, u, (-X).cross(u), .003, NEG)
barrido(m.trozo(), codos([q(-.085, .47, .80), q(-.095, .64, .79), q(-.085, .70, .775), q(.085, .70, .775), q(.095, .64, .79), q(.088, .46, .82)], .04), .012, NEG, 9)      # manija de arriba
barrido(m.trozo(), codos([q(0, .55, .60), q(0, .56, .545), q(0, .47, .525), q(0, .43, .60)], .035), .015, NEG, 9)
extruir(m.trozo(), redondear([(-.085, 0), (.085, 0), (.10, .13), (-.05, .13)], .02, 3), q(0, .575, .875), X, V(0, 1, .22).normalized(), .010, NEG, .003)
caja(m, q(.080, .50, .80), (.012, .055, .075), NEG, .008); tornillo(m, q(.092, .51, .82), X, .012); tornillo(m, q(.092, .51, .78), X, .012)
mallar_texto(m, "WIDOWMOWER", q(.0915, .545, .72), -Z, Y, .030, color("f6f2e6"), .002, "Bangers.ttf", .15); mallar_texto(m, "38cc OF REGRET", q(0, .6395, .695), X, -Z, .018, color("f6f2e6"), .001, "Bungee-Regular.ttf", .10)
# espada y cadena
bz0, bz1, by, br, bx = .84, 1.27, .50, .042, .074
esp_ = [(bz0, by - br)] + [(bz1 + br * math.sin(math.pi * i / 12), by - br * math.cos(math.pi * i / 12)) for i in range(13)] + [(bz0, by + br)]
extruir(m.trozo(), esp_, V(bx, 0, 0), Z, Y, .006, "metal", .001); mallar_texto(m, "NOT A TOY", V(bx + .0032, by, 1.07), -Z, Y, .030, ROJO, .001, "Bungee-Regular.ttf", .24); mallar_texto(m, "NOT A TOY", V(bx - .0032, by, 1.07), Z, Y, .030, ROJO, .001, "Bungee-Regular.ttf", .24)
cad = [Vector((bx, y, z)) for z, y in esp_]; barrido(m.trozo(), [p + V(0, (p.y - by) * .07, 0) for p in cad], .0055, "metal_osc", 5)
L = 0; paso = .026; sig = 0
for a, b in zip(cad, cad[1:]):
    l = (b - a).length; d = (b - a).normalized(); nn = X.cross(d) * -1; 
    if nn.dot((a + b) / 2 - V(bx, by, min(max((a.z + b.z) / 2, bz0), bz1))) < 0: nn = -nn
    while sig < L + l:
        p = a + d * (sig - L); extruir(m, [(-.007, 0), (.007, 0), (.004, .012), (-.004, .009)], p + nn * .004, d, nn, .008, "metal"); sig += paso
    L += l
revolucion(m.trozo(), q(.05, .455, .885), V(.2, 0, 1), [(.018, -.03), (.018, .02), (.014, .02), (0, .01)], "metal", 12)
# transmisión: cadena de bici al eje de atrás
tubo(m, q(-.13, .455, .66), q(-.04, .455, .66), .010, "metal", 8); cadena(m.trozo(), V(-.135, .455, .66), V(-.135, .15, .46), .026, .062)
for z in (.625,): barrido(m.trozo(), codos([q(-.095, .383, z), q(-.083, .50, z), q(-.06, .592, z), q(.06, .592, z), q(.083, .50, z), q(.095, .383, z), q(-.095, .383, z)], .02), .006, "tela", 4, ovalo=(2.4, .5), giro_ref=Z)
# ---- dirección: palo de escoba, volante de juguete
cv = V(0, 1.03, -.40); e = V(0, math.sin(math.radians(42)), math.cos(math.radians(42))); pie = V(0, .19, -.50); co = cv - e * .13
tubo(c.trozo(), pie, co - V(0, .02, 0), .0135, PALO, 10); tubo(c, co - e * .02, cv - e * .02, .012, "metal", 8); cinta(c, co - Y * .10, co - Y * .005, .017); cinta(c, co - e * .012, co + e * .03, .016); cinta(c, V(0, .26, -.4987), V(0, .30, -.4972), .017)
disco(c, cv - e * .028, e, .03, .02, NEG, 14); volante(cv, 42, .125, 3, color("2f7fd0"), color("f2c21c"), .015)
bocina = co + V(-.05, -.10, .0); revolucion(c.trozo(), bocina, V(0, .1, -1), [(.012, 0), (.014, .05), (.03, .09), (.042, .10), (.036, .098), (0, .05)], "cromo", 16); bola(c, bocina + Z * .025, .030, NEG, 12, 8); cinta(c, co + V(0, -.125, 0), co + V(0, -.105, 0), .019)
# ---- linternas atadas y guirnalda
lu = pieza("luces")
for s, nom in ((-1, "i"), (1, "d")):
    p = P(s, 0, .80) + V(s * .058, 0, .06); d = V(0, -.05, -1).normalized()
    revolucion(lu.trozo(), p, d, [(0, -.09), (.018, -.09), (.02, -.085), (.02, .04), (.034, .075), (.036, .105), (.032, .107)], color("e8b51c") if s < 0 else color("3a3d42"), 16); revolucion(lu, p, d, [(.032, .106), (.014, .08), (0, .078)], "cromo", 16); revolucion(lu, p, d, [(.012, .079), (.008, .092), (0, .094)], "luz_delantera", 8); revolucion(lu, p, d, [(.0325, .104), (0, .107)], "vidrio_claro", 16)
    for z in (-.055, .0):
        a = p + d * z; lz = []
        for i in range(14): h = math.tau * i / 14; cx = math.cos(h); lz.append(a + V(s * (.024 * cx if cx > 0 else -.052 + .012 * cx), .025 * math.sin(h), 0))
        barrido(lu.trozo(), lz, .010, GRIS, 4, cerrado=True, ovalo=(1.4, .25), giro_ref=Z)
    marca("faro_" + nom, p + d * .11, d)
borde = [P(-1, .30, 1.0) + V(-.012, -.004, 0), P(-1, .65, .955) + V(-.014, 0, 0), P(-1, 1, 1.0) + V(-.012, -.004, .01)]; atras = [R(-.5, .96) + V(0, 0, .014), R(0, .985) + V(0, 0, .014), R(.5, .95) + V(0, 0, .014)]
bombitas(lu.trozo(), borde + atras + [V(-p.x, p.y, p.z) for p in reversed(borde)], .088)
mst = V(-.27, .60, .515); top = mst + V(-.03, 1.02, .10); tubo(c.trozo(), mst, top, .010, PALO, 8)
for y0 in (.05, .34): d = (top - mst).normalized(); cinta(c, mst + d * y0, mst + d * (y0 + .05), .020)
bombitas(lu.trozo(), [mst + (top - mst) * (.40 + .6 * i / 30) + V(.016 * math.cos(i * .9), 0, .016 * math.sin(i * .9)) for i in range(31)], .075); bombitas(lu, bezier(top, V(0, 1.12, .60), V(.30, 1.05, .60), 10), .075)
# bandera: cartel de oferta de góndola
f0 = len(c.f); fl = lambda i, j: top + V(-.005 - .02 * math.sin(i * .9), -.02 - .20 * j / 3, .012 + .32 * i / 8 + .0) + V(.018 * math.sin(i * 1.1 + j * .4), -.012 * i * .5, 0)
g = [[c.vert(fl(i, j)) for j in range(4)] for i in range(9)]; c.trozo()
for i in range(8):
    for j in range(3): c.cara([g[i][j], g[i][j + 1], g[i + 1][j + 1]], color("ffd428")); c.cara([g[i][j], g[i + 1][j + 1], g[i + 1][j]], color("ffd428"))
dos_lados(c, f0)
for s in (-1, 1):
    v1 = len(c.v); mallar_texto(c, "CLEANUP!", V(0, 0, 0), X * -s, Y, .085, ROJO, .001, "Bangers.ttf", .27)
    for i in range(v1, len(c.v)): p = c.v[i]; u = min(7.99, max(0, (p.x + .16) / .32 * 8)); t = fl(u, 1.5); c.v[i] = V(t.x + s * .013, t.y + p.y, t.z)
    for i in [i for i in c.n if any(j >= v1 for j in c.f[i])]: c.n[i] = [V(s, 0, 0)] * len(c.f[i])
# ticket larguísimo que vuela
f0 = len(c.f); tk = [V(.20, 1.045, .645) + V(.012 * math.sin(i * .8), -.02 * i ** 1.25 * .55 + .02 * math.sin(i * .9), .018 * i + .022 * math.sin(i * .7)) for i in range(22)]; g = [[c.vert(p + X * x) for x in (-.028, .028)] for p in tk]; c.trozo()
for i in range(21): c.cara([g[i][0], g[i][1], g[i + 1][1], g[i + 1][0]], color("f6f4ee"))
dos_lados(c, f0)
# cartel de piso mojado atado al costado
# ---- marcas
marca("asiento_1", (0, .66, .16)); marca("humo_motor", (0, .62, .72)); marca("escape", (.055, .455, .91), (.2, 0, 1)); marca("tanque", (.12, .50, .22)); marca("acople", (0, .30, .52), (0, 0, 1))
for i, (x, z, d) in enumerate(((.32, .30, (-1, 0, 0)), (-.32, .30, (1, 0, 0)), (.22, .60, (0, 0, -1)), (-.22, .60, (0, 0, -1)))): marca("trepar_%d" % (i + 1), (x, .95 if i < 2 else 1.02, z), d)
persona((0, .66, .16), (.12, .05, -.40), (.12, -.33, -.68), manos=[cv + V(-.12, .02, .02), cv + V(.12, .02, .02)])
terminar("supermercado", oxido=.35)
