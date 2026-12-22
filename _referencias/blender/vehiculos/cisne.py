"""35 · Cisne a pedal del parque. Los ojos son los faros. y = 0 es la línea de flotación."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sueltas import *
empezar(); pintar("efebe0", "e27a22")
PL1, PL2, PL3, GEL, ROSA, NEGRO = color("e4dfd1"), color("f3f0e8"), color("d8d2c2"), color("d9d4c6"), color("cf7f8c"), color("17161a")
Z0, ZC, ZF, Z1 = -1.22, -.62, .64, 1.30
w = curva([(Z0, .05), (-1.05, .33), (-.8, .56), (-.5, .70), (0, .76), (.5, .73), (.9, .54), (1.15, .27), (Z1, .05)])
yb = curva([(Z0, .40), (-.8, .47), (-.4, .49), (.5, .51), (.9, .62), (Z1, .82)])
yk = curva([(Z0, .28), (-1.05, .06), (-.8, -.09), (-.3, -.18), (.45, -.17), (.7, -.05), (.95, .24), (1.15, .52), (Z1, .78)])
hd = curva([(Z0, .03), (-1.05, .13), (-.8, .21), (ZC, .24), (ZF, .15), (.9, .14), (1.15, .10), (Z1, .02)])
def fuera(z):
    a, b, k = w(z), yb(z), yk(z)
    return [V(a * math.sin(t) ** .8, k + (b - k) * (1 - math.cos(t)), z) for t in [math.pi / 2 * i / 10 for i in range(11)]]
esp = lambda p: V(-p.x, p.y, p.z)
c = pieza("carroceria"); f = len(c.f)
def cerrada(zs):
    r = []
    for z in zs:
        h = fuera(z); r.append(h + [V(w(z) * math.cos(t), yb(z) + hd(z) * math.sin(t), z) for t in [math.pi * i / 14 for i in range(1, 14)]] + [esp(p) for p in reversed(h[1:])])
    loft(c.trozo(), r, "pintura")
lin = lambda a, b, n: [a + (b - a) * i / n for i in range(n + 1)]
cerrada([Z0, -1.19, -1.13] + lin(-1.05, ZC, 6)); cerrada(lin(ZF, 1.15, 7) + [1.23, 1.28, Z1])
secs = []
for z in lin(ZC, ZF, 12):
    h = fuera(z); a, b = w(z), yb(z); d = [V(a - .015, b + .03, z), V(a - .05, b + .045, z), V(a - .09, b + .035, z), V(a - .105, b, z), V(a - .13, .17, z), V(a - .20, .08, z)]
    secs.append(h + d + [esp(p) for p in reversed(d)] + [esp(p) for p in reversed(h[1:])])
loft(c.trozo(), secs, "pintura", mats=["pintura"] * 13 + [GEL] * 3 + [GEL, "plastico_claro", GEL] + [GEL] * 3 + ["pintura"] * 13)
derecho(c, f)
def en_cuerpo(z, y, s, d=0):
    h = fuera(z)
    for p, q in zip(h, h[1:]):
        if p.y <= y <= q.y: r = p.lerp(q, (y - p.y) / max(1e-6, q.y - p.y)); break
    else: r = h[-1]
    return V(s * (r.x + d), y, z)
# junta de las dos mitades del molde, con remaches, y franja de goma
for s in (-1, 1):
    pts = [V(s * (w(z) + .004), yb(z) - .03, z) for z in lin(-1.20, 1.27, 34)]; barrido(c.trozo(), pts, .013, PL3, 6)
    for p in pts[1:-1:2]: tornillo(c, p + V(s * .013, 0, 0), V(s, 0, 0), .008, "metal")
# ---- alas: tres filas de plumas, de atrás hacia adelante
for s in (-1, 1):
    n = V(s, .12, 0)
    def ala(z, y, d): 
        zz = max(-.9, min(1.0, z)); return V(s * (w(zz) * (1 if y > yb(zz) - .1 else .985) + d), y, z)
    for i in range(8):
        t = i / 7; pluma(c, ala(-.30 + .08 * i, .24 + .055 * i, .012 + .004 * i), ala(.42 + .115 * i, .15 + .105 * i, .03 + .005 * i), .075, .020, n, (PL1, PL3)[i % 2], .02 + .05 * t)
    for i in range(7): pluma(c, ala(-.44 + .07 * i, .28 + .058 * i, .034 + .003 * i), ala(.06 + .11 * i, .22 + .085 * i, .055 + .004 * i), .072, .022, n, ("pintura", PL1)[i % 2], .02)
    for i in range(6): pluma(c, ala(-.58 + .06 * i, .31 + .062 * i, .044), ala(-.18 + .09 * i, .28 + .078 * i, .074), .068, .024, n, (PL2, "pintura")[i % 2], .01)
    barrido(c.trozo(), [ala(-.60, .34, .05), ala(-.56, .50, .065), ala(-.42, .63, .06), ala(-.15, .705, .045), ala(.2, .75, .04), ala(.6, .82, .05), ala(.95, .93, .10)], [.03, .055, .06, .052, .046, .034, .012], PL2, 10)
# cola
for i, a in enumerate((-46, -24, 0, 24, 46, -34, 34, -12, 12)):
    r = math.radians(a); at = i >= 5; pluma(c, V(math.sin(r) * .10, .82 - .015 * at, 1.12), V(math.sin(r) * .44, .80 + .36 * math.cos(r) - .07 * at, 1.34 + .10 * at), .066, .012, V(0, .5, 1), PL3 if at else (PL2, PL1)[i % 2], .03)
# ---- cuello
cue = pieza("cuello", V(0, .60, -.80), "carroceria")
pc = [V(0, .42, -.88), V(0, .62, -.88), V(0, .84, -.99), V(0, 1.06, -1.03), V(0, 1.28, -.97), V(0, 1.48, -.86), V(0, 1.68, -.79), V(0, 1.86, -.82), V(0, 1.96, -.90)]; rc = [.26, .245, .20, .155, .130, .120, .117, .122, .125]
def suave(P, n=3):
    r = []
    for i in range(len(P) - 1):
        p0, p1, p2, p3 = P[max(0, i - 1)], P[i], P[i + 1], P[min(len(P) - 1, i + 2)]
        for j in range(n): t = j / n; r.append(((p1 * 2) + (p2 - p0) * t + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * t * t + (p1 * 3 - p0 - p2 * 3 + p3) * t ** 3) * .5)
    return r + [P[-1]]
R3 = [v.x for v in suave([V(r, 0, 0) for r in rc])]
barrido(cue, suave(pc), R3, "pintura", 22, giro_ref=X)
sc = suave(pc); m = 14; cinta(cue, sc[m], sc[m + 1] + (sc[m + 1] - sc[m]) * .3, R3[m] * .985, None, 20, 3); cinta(cue, sc[m] + V(.0, .03, .01), sc[m + 1] + V(0, -.02, .01), R3[m] * 1.03, color("8e9296"), 20, 1)
barrido(cue, [sc[m + j] + V(math.sin(t), 0, -math.cos(t)) * (R3[m + j] + .001) for j, t in ((-1, -.9), (0, -.6), (1, -.95), (2, -.55), (3, -.8))], .0035, NEGRO, 4)   # rajadura
pn = V(0, -.12, -1).normalized(); pp = V(0, .80, -1.200); disco(cue.trozo(), pp, pn, .098, .03, "pintura2", 26, bisel=.006); disco(cue, pp + pn * .012, pn, .083, .012, color("f4efe2"), 26, bisel=.002)
mallar_texto(cue, "13", pp + pn * .0185, -X, V(0, 1, -.12).normalized(), .092, NEGRO, .002, "Bungee-Regular.ttf", .12)
# ---- cabeza
H = V(0, 2.02, -.97); bola(cue.trozo(), H, .16, "pintura", 26, 16, (.92, .95, 1.22))
bola(cue, H + V(0, -.055, -.055), .13, "pintura", 20, 12, (1.12, .72, 1.05))                      # cachetes
B = H + V(0, -.055, -.125)                                                                        # nacimiento del pico
f = len(cue.f)
def pico(z, a, b, y, sube, lab):  # sección del pico: z, medio ancho, alto, altura, sonrisa
    return [V(a * math.cos(t), y + (b * math.sin(t) if math.sin(t) > 0 else lab * math.sin(t)) + sube * abs(math.cos(t)) ** 3, 0) + V(0, B.y, B.z - z) for t in [math.tau * i / 22 for i in range(22)]]
loft(cue.trozo(), [pico(z, a, b, y, s, .012) for z, a, b, y, s in ((-.05, .128, .085, .012, .050), (.02, .122, .080, .010, .038), (.08, .100, .062, .004, .018), (.15, .080, .046, -.006, .004), (.22, .072, .036, -.016, -.002), (.28, .064, .030, -.026, -.004), (.315, .042, .022, -.034, 0), (.328, .015, .010, -.038, 0))], "pintura2")
loft(cue.trozo(), [[V(p.x, 2 * (B.y + y) - p.y, p.z) for p in pico(z, a, b, y, -s, .010)] for z, a, b, y, s in ((-.05, .112, .040, -.050, .058), (.02, .106, .040, -.052, .044), (.08, .088, .034, -.056, .022), (.15, .070, .027, -.062, .006), (.22, .062, .022, -.068, 0), (.27, .050, .018, -.072, 0), (.295, .022, .010, -.074, 0))], color("c96414"))
derecho(cue, f)
bola(cue, B + V(0, .082, -.03), .036, NEGRO, 14, 8, (1, .9, 1.2))
# boca: fondo oscuro, encías y dientes de persona
f = len(cue.f); loft(cue.trozo(), [superelipse(B + V(0, y, -z), X, Y, a, b, 2, 14) for z, a, b, y in ((-.03, .100, .034, -.012), (.10, .074, .026, -.030), (.22, .050, .018, -.045), (.26, .03, .010, -.052))], color("4a1216")); derecho(cue, f)
arco = [(1.0, -.01), (.99, .03), (.93, .07), (.84, .11), (.76, .15), (.70, .19), (.60, .225), (.42, .25), (.15, .264)]
def boca(u, y):
    a = abs(u) * 8; i = min(7, int(a)); g = a - i; k = arco[8 - i][0] + (arco[7 - i][0] - arco[8 - i][0]) * g; z = arco[8 - i][1] + (arco[7 - i][1] - arco[8 - i][1]) * g
    s = .045 * max(0, (abs(u) - .45) / .55) ** 1.6; return B + V((1 if u > 0 else -1) * .098 * k * min(1, abs(u) * 12), y + s - .012 - .034 * min(1, max(0, z / .26)), -z)
n = 18
for fila, y0, h, mt in ((0, -.004, .017, color("f1ead2")), (1, -.030, .013, color("e2d8b6"))):
    for i in range(n):
        u = -.93 + 1.86 * (i + .5) / n; p = boca(u, y0); d = (boca(u + .03, y0) - boca(u - .03, y0)).normalized(); nn = d.cross(Y); an = (boca(u + .93 / n, y0) - boca(u - .93 / n, y0)).length / 2
        if fila == 0 and i == 11: mt2 = color("d8a828")
        elif fila == 1 and i == 5: continue
        else: mt2 = mt
        caja(cue.trozo(), p, (an * .93, h * (1.12 if fila == 0 and i in (8, 9) else 1), .008), mt2, .0045, (d, Y - Y.dot(d) * d, nn), 1)
barrido(cue.trozo(), [boca(-.95 + 1.9 * i / 24, .014) for i in range(25)], .010, color("c0545c"), 6); barrido(cue, [boca(-.95 + 1.9 * i / 24, -.044) for i in range(25)], .009, color("b04a52"), 6)
for s in (-1, 1):
    tubo(cue, B + V(s * .022, .055, -.115), B + V(s * .027, .064, -.13), .006, NEGRO, 8)                # narinas
    barrido(cue, [boca(s * .97, .03) + V(s * .012, .020, .012), boca(s * .99, .005) + V(s * .016, .0, .008), boca(s * .97, -.03) + V(s * .012, -.012, .004)], [.003, .006, .003], PL3, 6)   # comisuras
# ojos humanos, uno mira a otro lado; párpados pesados y cejas
L = pieza("luces")
for s in (-1, 1):
    o = H + V(s * .098, .052, -.108); mira = V(s * .52, -.02, -1).normalized() if s > 0 else V(-.12, .10, -1).normalized(); fr = V(s * .55, .05, -1).normalized(); R = .056
    bola(cue.trozo(), o, R, color("f4efe2"), 20, 14); cue.trozo()
    revolucion(L, o, mira, [(.031, R * .835), (.030, R * .90), (.026, R * .945), (.013, R * 1.005)], "luz_delantera", 20); revolucion(L, o, mira, [(.032, R * .82), (.0335, R * .85), (.031, R * .885), (.029, R * .87)], color("2a5a78"), 20); revolucion(L, o, mira, [(.0135, R * .99), (.0125, R * 1.015), (0, R * 1.03)], NEGRO, 14)
    lat = Y.cross(fr).normalized(); up = fr.cross(lat)
    for a0, a1, mt, e in ((12, 112, color("dcc9b8"), 1.075), (-78, -28, color("d6c0b0"), 1.06)):  # párpados: gajos de esfera
        f = len(cue.f); a0 += (6 if s < 0 else -4) * (a0 > 0); g = [[o + (lat * math.cos(b) + (fr * math.cos(math.radians(a)) + up * math.sin(math.radians(a))) * math.sin(b)) * R * e for b in [math.pi * j / 14 for j in range(15)]] for a in lin(a0, a1, 5)]
        ids = [[cue.vert(p) for p in fila] for fila in g]
        for i in range(5):
            for j in range(14): cue.cara([ids[i][j], ids[i][j + 1], ids[i + 1][j + 1], ids[i + 1][j]], mt)
        dos_lados(cue, f); borde = g[0] if a0 > 0 else g[-1]; barrido(cue, borde, .0042, color("b88a80"), 6)
        if a0 > 0:
            for j in range(3, 13, 2): q = borde[j]; barrido(cue, [q, q + (q - o).normalized() * .016 + up * .004, q + (q - o).normalized() * .026 + up * .016], [.0022, .0017, .0006], NEGRO, 4)
    for k in range(3): barrido(cue, [o + (fr * .93 + lat * x + up * (.16 + .1 * k - .2 * x * x * 0)).normalized() * R * 1.004 for x in (.55 - .1 * k, .40, .30)], .0006, color("c0343a"), 3)
    ce = [o + up * (.074 + .012 * (1 - abs(t))) + lat * (.052 * t) + fr * (.030 - .012 * t * t) + up * (-.012 * t * s * (1 if s > 0 else 1.6)) for t in (-1, -.5, 0, .5, 1)]; barrido(cue.trozo(), ce, [.004, .009, .010, .008, .003], color("3a2a20"), 7)
    marca("faro_" + ("d" if s > 0 else "i"), o + V(0, 0, -.07))
# ---- asientos moldeados, túnel de la cadena
k = pieza("interior"); f = len(k.f)
loft(k, [[V(-.575, .085, z), V(.575, .085, z), V(.575, y, z), V(-.575, y, z)] for z, y in ((.06, .36), (.10, .385), (ZF - .01, .345))], GEL); derecho(k, f)
for x in (-.29, .29):
    h = V(x, .52, .32); cojin(k, h + V(0, -.125, -.08), (X, V(0, 1, -.1), V(0, .1, 1)), (.245, .05, .22), ROSA, 4, 18, 7, laterales=.3); a = V(0, .97, .24).normalized()
    cojin(k, h + V(0, -.07, .17) + a * .23, (X, V(0, .24, -.97), a), (.24, .05, .23), ROSA, 4, 18, 7, laterales=.4)
f = len(k.f); loft(k.trozo(), [[V(-.565, .33, z), V(.565, .33, z), V(.565, .60, z + .06), V(.54, .90, z + .10), V(.46, .95, z + .105), V(-.46, .95, z + .105), V(-.54, .90, z + .10), V(-.565, .60, z + .06)] for z in (.50, .60)], "pintura"); derecho(k, f)
f = len(k.f); loft(k.trozo(), [superelipse(V(0, .10, z), X, Y, .05, h, 4, 14) for z, h in ((-.52, .05), (-.45, .10), (.10, .10))], GEL); derecho(k, f)
for x in (-.05, .05):
    caja(k.trozo(), V(x, .19, -.36), (.010, .13, .035), "metal", .006); disco(k, V(x * 1.25, .31, -.36), X, .028, .012, "metal_osc", 14)
# ---- pedales (dos juegos, en un solo eje)
EP = V(0, .31, -.36); pe = pieza("pedales", EP); tubo(pe, EP - X * .47, EP + X * .47, .011, "metal", 10); disco(pe, EP, X, .055, .008, "metal", 20)
for x, g in ((-.44, 1), (-.16, -1), (.16, 1), (.44, -1)):
    u = V(0, .5 * g, -.87 * g); q = EP + X * x + u * .13; loft(pe.trozo(), [superelipse(EP + X * x + u * t, X, X.cross(u), .008, r, 3, 10) for t, r in ((-.02, .012), (0, .017), (.12, .011), (.142, .009))], "metal")
    lx = .05 * (1 if x in (-.44, .16) else -1); caja(pe.trozo(), q + X * lx, (.045, .012, .035), "pintura2", .006)
    for z in (-.018, .018): caja(pe, q + V(lx, .0125, z), (.04, .003, .004), NEGRO, .001, pasos=1)
derecho(pe)
# ---- rueda de paletas atrás
PA = V(0, .10, 1.19); r = pieza("paletas", PA, oxido=.4); tubo(r, PA - X * .25, PA + X * .25, .014, "metal_osc", 10)
for x in (-.17, .17): disco(r, PA + X * x, X, .09, .012, "metal_osc", 18); barrido(r, [PA + V(x, .19 * math.cos(t), .19 * math.sin(t)) for t in [math.tau * i / 24 for i in range(24)]], .007, "metal", 6, cerrado=True)
for i in range(6):
    u = V(0, math.cos(math.tau * i / 6), math.sin(math.tau * i / 6)); caja(r.trozo(), PA + u * .165, (.20, .065, .007), "pintura2", .005, (X, u, X.cross(u)))
    for x in (-.17, .17): tubo(r, PA + V(x, 0, 0), PA + V(x, 0, 0) + u * .20, .007, "metal", 6)
for s in (-1, 1): barrido(c.trozo(), [V(s * .235, .40, .93), V(s * .24, .26, 1.08), PA + X * s * .24], [.018, .017, .022], "metal", 8, ovalo=(.6, 1), giro_ref=X)
# ---- volante chico con su caño, cartel, vasos, pan
cv = V(-.29, .865, -.27); e = V(0, math.sin(math.radians(38)), math.cos(math.radians(38))); tubo(k.trozo(), cv - e * .02, cv - e * .47, .015, "metal", 10); revolucion(k, cv - e * .455, e, [(.045, -.02), (.04, .02), (.016, .04)], NEGRO, 14); disco(k, cv - e * .035, e, .034, .02, NEGRO, 16); volante(cv, 38, .135, 3, "plastico", "pintura2", .013)
ct = V(.30, .80, -.645); n = V(0, .45, .9).normalized(); a = V(0, .9, -.45).normalized(); extruir(k.trozo(), redondear([(-.17, -.09), (.17, -.09), (.17, .09), (-.17, .09)], .02, 4), ct, X, a, .010, color("f0d040"), .003)
for t, y, h in (("30 MIN MAX", .045, .045), ("PEDAL OR PERISH", 0, .026), ("DO NOT LOOK HIM IN THE EYE", -.045, .021)): mallar_texto(k, t, ct + a * y + n * .0055, X, a, h, NEGRO, .001, "Bungee-Regular.ttf", .31)
for x in (-.13, .13): tubo(k, ct + X * x - a * .19 - n * .012, ct + X * x + a * .03 - n * .012, .008, "metal", 6)
vs = V(0, .386, .16); revolucion(k.trozo(), vs, Y, [(.028, 0), (.036, .11), (.038, .112), (0, .113)], color("d23a2a"), 16); tubo(k, vs + Y * .11, vs + V(.012, .19, 0), .004, color("f0ece0"), 6)
f = len(k.f); loft(k.trozo(), [superelipse(V(.0, .998, .655) + X * x, Z, Y, .055 * q, .05 * q, 3, 14) for x, q in ((-.15, .75), (-.13, 1), (.10, 1), (.12, .5), (.16, .25), (.18, .55))], color("c8955a")); derecho(k, f); mallar_texto(k, "BRIBE BREAD", V(-.015, 1.049, .655), X, -Z, .030, color("8a2a1a"), .002, ancho_max=.2)
# carteles del costado y de atrás
extruir(k.trozo(), redondear([(-.36, -.055), (.36, -.055), (.36, .055), (-.36, .055)], .03, 4), V(0, .84, .697), X, V(0, 1, .13).normalized(), .014, color("2a6a9a"), .004); mallar_texto(k, "SWAN SONG RENTALS", V(0, .84, .705), X, V(0, 1, .13).normalized(), .062, color("f4efe2"), .002, "Bangers.ttf", .66)
# ---- marcas
marca("asiento_1", (-.29, .52, .32)); marca("asiento_2", (.29, .52, .32))
for i, (x, z, d) in enumerate(((.80, .05, (-1, 0, 0)), (-.80, .05, (1, 0, 0)), (.42, 1.0, (0, 0, -1)), (-.42, 1.0, (0, 0, -1)))): marca("trepar_%d" % (i + 1), (x, .60, z), d)
marca("acople", (0, .30, -1.24))
for x in (-.29, .29): persona((x, .52, .32), (.13, .16, -.36), (.13, -.12, -.64), manos=[cv + V(-.12, .02, .02), cv + V(.12, .02, .02)] if x < 0 else None)
terminar("cisne", oxido=.15)
