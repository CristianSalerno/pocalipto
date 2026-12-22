"""Auto de propaganda de una zapatería: zapatilla gigante con cordones, suela-paragolpes y un dedo que asoma."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sueltas import *
from chapa import Prisma, circulo, rect as rect2
empezar(); pintar("18a59c", "f2701d")
BLANCO, CREMA, ROSA, AMAR, SUELA, FORRO, CORDON = color("f1efe8"), color("e6dcc4"), color("e5397f"), color("f6c81f"), color("f4f2ea"), color("f0a7c0"), color("fbf6e4")
c = pieza("carroceria", oxido=.12); k = pieza("interior"); lu = pieza("luces")
Z0, Z1 = -1.80, 1.72; RZ, RR = (-1.02, .98), .30
medio = curva([(-1.80, .30), (-1.72, .50), (-1.55, .67), (-1.25, .775), (-.9, .775), (-.3, .70), (.3, .675), (.9, .70), (1.3, .685), (1.55, .575), (1.67, .42), (1.72, .26)])
alto = curva([(-1.80, .62), (-1.74, .76), (-1.6, .885), (-1.35, .965), (-1.05, 1.02), (-.7, 1.14), (-.45, 1.235), (-.2, 1.225), (.3, 1.17), (.8, 1.21), (1.2, 1.32), (1.5, 1.38), (1.63, 1.32), (1.70, 1.10), (1.72, .92)])
expo = curva([(-1.8, 2.2), (-1.2, 2.3), (-.4, 2.5), (.4, 3.2), (1.72, 3.0)])
# ---- parte de arriba (capellada)
Y0 = .47; filas = []
zs = [-1.80, -1.785, -1.76, -1.72, -1.66, -1.58] + [-1.48 + .11 * i for i in range(27)] + [1.46, 1.54, 1.61, 1.665, 1.70, 1.72]
for z in zs:
    w, h, e = medio(z) - .035, alto(z) - Y0, expo(z); f = []
    for i in range(37):
        t = math.pi * i / 36; cx, sy = math.cos(t), math.sin(t); f.append(V(math.copysign(abs(cx) ** (2 / e), cx) * w, Y0 + h * abs(sy) ** (2 / e), z))
    filas.append(f)
def tapa(f, z): m = sum(f, V(0, 0, 0)) / len(f); s = -1 if z < 0 else 1; return [[p.lerp(V(0, Y0, z + s * .012), t) for p in f] for t in (.98, .65, .35, .12)]
filas = tapa(filas[0], Z0 - .004) + filas + tapa(filas[-1], Z1 + .004)[::-1]
cap = superficie(filas)
BOCA = Prisma("y", [(.49 * math.copysign(abs(math.cos(t)) ** .8, math.cos(t)), .42 + (.93 if math.sin(t) > 0 else .90) * math.copysign(abs(math.sin(t)) ** .85, math.sin(t))) for t in [math.tau * i / 48 for i in range(48)]], .7, 3)
RUED = [Prisma("x", circulo(z, RR, .352, 30), a, b) for z in RZ for a, b in ((.3, 2), (-2, -.3))]
def arco_z(z0, comba, y0=0, y1=2, atras=1): n = 14; return [(z0 + comba * (1 - ((y - .8) / .5) ** 2 if abs(y - .8) < .5 else 0), y) for y in [y0 + (y1 - y0) * i / n for i in range(n + 1)]]
PUNT = Prisma("x", arco_z(-1.30, .13) + [(-4, 2), (-4, 0)], -3, 3)
TAL = Prisma("x", [(4, 0), (4, 2)] + [(1.33 - .20 * math.sin(max(0, min(1, (y - .4) / 1.0)) * math.pi) + .05, y) for y in [2 - 2 * i / 16 for i in range(17)]], -3, 3)
LEN = Prisma("y", redondear([(-.145, -1.12), (.145, -1.12), (.185, -.2), (-.185, -.2)], .07, 5), .6, 3)
OJA = Prisma("y", redondear([(-.29, -1.22), (.29, -1.22), (.46, -.2), (-.46, -.2)], .12, 5), .6, 3)
rad = [1 + .16 * math.sin(i * 2.7) + .08 * math.sin(i * 5.1) for i in range(20)]; contorno_ = [(.02 + .205 * rad[i] * math.cos(math.tau * i / 20), .775 + .118 * rad[i] * math.sin(math.tau * i / 20)) for i in range(20)]
AGUJ = Prisma("z", contorno_, -3, -1.2)
cap.panel(c, BLANCO, [PUNT], RUED + [AGUJ], corrido=.014, mat_dentro=FORRO, mat_canto=BLANCO)
cap.panel(c, "pintura2", [TAL], RUED + [BOCA], corrido=.012, mat_dentro=FORRO, mat_canto="pintura2")
cap.panel(c, AMAR, [LEN], [PUNT, BOCA], corrido=-.014, canto=False, mat_dentro=FORRO)
cap.panel(c, ROSA, [OJA], [PUNT, LEN, BOCA], corrido=.012, mat_dentro=FORRO, mat_canto=ROSA)
cap.panel(c, "pintura", [], RUED + [PUNT, TAL, OJA, BOCA], mat_dentro=FORRO)
def costura(pts, dentro=0):                                # pespunte: puntaditas de hilo
    for a, b in list(zip(pts, pts[1:]))[::2]: tubo(c, a, b, .0045, CREMA, 4)
def sobre(z, y, s, d=.02): p, n = cap.punto_costado(z, y, s); return p + n * d
for s in (-1, 1):
    c.trozo()
    costura([sobre(z - .045, y, s, .016) for z, y in [(-1.30 + .13 * (1 - ((y - .8) / .5) ** 2 if abs(y - .8) < .5 else 0), y) for y in [.68 + .010 * i for i in range(18)]]])
    costura([sobre(1.33 - .20 * math.sin((y - .4) * math.pi) + .10, y, s, .014) for y in [.68 + .022 * i for i in range(24)]])
# agujeritos de ventilación en la puntera
for i in range(7):
    for j in range(3 if i % 2 else 2):
        p, n = cap.punto_arriba(-.21 + .07 * i, -1.30 - .07 * j - (.0 if i % 2 else .035)); disco(c, p + n * .0145, n, .012, .003, "interior_negro", 8)
# burlete acolchado de la boca
bo = [cap.punto_arriba(x * 1.0, z)[0] for x, z in BOCA.pol]; barrido(c.trozo(), [p - Y * .012 for p in bo], .044, FORRO, 11, cerrado=True, ovalo=(1, 1.1), giro_ref=Y)
# ---- suela: anillos de la planta a distintas alturas
def planta(m):
    n = 30; der = [(medio(z) + m, z) for z in [Z0 + (Z1 - Z0) * (.5 - .5 * math.cos(math.pi * i / n)) for i in range(n + 1)]]; pts = []
    for x, z in der: t = (z - Z0) / (Z1 - Z0); pts.append((x, z + m * (2 * t - 1)))
    return [(0, Z0 - m - .03)] + pts + [(0, Z1 + m + .03)] + [(-x, z) for x, z in reversed(pts)]
sube = curva([(-1.86, .12), (-1.5, .05), (-1.1, 0), (1.3, 0), (1.76, .035)])      # punta levantada
def anillo(y, m): return [V(x, y + sube(z) * max(0, 1 - (y - .16) / .5), z) for x, z in planta(m)]
an = [anillo(y, m) for y, m in ((.165, -.07), (.17, -.015), (.20, .012), (.27, .022), (.335, .012), (.35, -.002), (.365, .012), (.43, .034), (.50, .040), (.535, .028), (.545, .005), (.535, -.02), (.46, -.05))]
su = superficie(an, True); fr = Prisma("y", rect2(-3, -3, 3, 3), .355, 2)
su.panel(c, "pintura2", [], RUED + [fr], canto=False); su.panel(c, SUELA, [fr], RUED, canto=False)
def tapa_plana(pz, y, m, mat, arriba):
    pl = planta(m); f0 = len(pz.f); n = len(pl); q = [pz.vert(V(x, y + (0 if arriba else sube(z) * .99), z)) for x, z in pl]; pz.trozo()
    for i in range(n // 2):
        a, b, d, e = i, i + 1, n - 1 - i, n - i; g = [q[a], q[b], q[d % n], q[e % n]]; g = [v for j, v in enumerate(g) if v not in g[:j]]
        if len(g) > 2:
            A, B, C = [pz.v[v] for v in g[:3]]; pz.cara(g if ((B - A).cross(C - A).y > 0) == arriba else g[::-1], mat)
tapa_plana(c, .165, -.07, "goma", False)
for s in (-1, 1):
    for z in RZ:
        ct = V(s * .56, RR, z); fw = medio(z) + .02 - .56; f0 = len(c.f); arc = [math.radians(-21 + 222 * i / 24) for i in range(25)]
        g = [[c.vert(ct + V(x, .353 * math.sin(h), .353 * math.cos(h))) for x in (0, s * fw)] for h in arc]; o_ = c.vert(ct); c.trozo()
        for i in range(24): c.cara([g[i][0], g[i + 1][0], g[i + 1][1], g[i][1]], "interior_negro"); c.cara([o_, g[i][0], g[i + 1][0]], "interior_negro")
        c.cara([o_, g[24][0], g[0][0]], "interior_negro"); dos_lados(c, f0)
        barrido(c.trozo(), [V(0, 0, 0) + (lambda y, zz: V(s * (medio(zz) + (.030 if y > .36 else .018) - (.02 if y > .56 else 0)), y, zz))(RR + .358 * math.sin(h), z + .358 * math.cos(h)) for h in [math.radians(-14 + 208 * i / 24) for i in range(25)]], .022, "goma", 8)
# tacos de la suela (dibujo de abajo que asoma) y tira de paragolpes
for z in [-.58 + .13 * i for i in range(9)]:
    for s in (-1, 1): caja(c, V(s * (medio(z) - .06), .155, z), (.07, .022, .045), "goma", .008, pasos=1)
pun = [(x, z) for x, z in planta(.03)]; pp = sorted([p for p in pun if p[1] < -1.36], key=lambda p: math.atan2(p[0], -(p[1] + 1.2))); barrido(c.trozo(), [V(x, .30 + sube(z) * .7, z) for x, z in pp], .034, "goma", 10, ovalo=(1.5, .7), giro_ref=Y)
pt = sorted([p for p in pun if p[1] > 1.38], key=lambda p: math.atan2(p[0], p[1] - 1.0)); barrido(c.trozo(), [V(x, .28, z) for x, z in pt], .034, "goma", 10, ovalo=(1.5, .7), giro_ref=Y)
# cámara de aire (con peces no: con pelusa)
for s in (-1, 1):
    x = lambda z: medio(z) + .022
    barrido(c.trozo(), [V(s * x(z), y, z) for z, y in redondear([(-.50, .20), (.46, .20), (.46, .33), (-.50, .33)], .06, 4)], .014, ROSA, 7, cerrado=True)
    f0 = len(c.f); g = [[c.vert(V(s * (x(z) + .004), y, z)) for y in (.205, .325)] for z in [-.49 + .094 * i for i in range(11)]]; c.trozo()
    for i in range(10): q = [g[i][0], g[i][1], g[i + 1][1], g[i + 1][0]]; c.cara(q[::-1] if s > 0 else q, color("7ad8f0"))
    A, B, C = [c.v[v] for v in c.f[f0][:3]]
    if (B - A).cross(C - A).x * s < 0:
        for i in range(f0, len(c.f)): c.f[i] = c.f[i][::-1]
    for i in range(5): bola(c, V(s * (x(-.4 + .19 * i) - .012), .265, -.40 + .19 * i), .055, color("c9f2fb"), 12, 8, (.55, .9, 1.35))
# ---- ruedas
for nom, s, z in (("rueda_di", -1, RZ[0]), ("rueda_dd", 1, RZ[0]), ("rueda_ti", -1, RZ[1]), ("rueda_td", 1, RZ[1])): rueda(nom, V(s * (.725 if z < 0 else .66), RR, z), RR, .19, s, "clasica", .185, dibujo="calle", seg=28)
# ---- faros en la puntera
for s, nom in ((-1, "i"), (1, "d")):
    p, n = cap.punto_frente(s * .43, .745); e = (n * .25 + V(0, 0, -1)).normalized(); p = p + e * .065; faro_redondo(lu.trozo(), p + e * .045, e, .098, "cromo", .07); marca("faro_" + nom, p + e * .08)
    revolucion(lu.trozo(), p + e * .045, e, [(.070, -.19), (.098, -.13), (.110, -.03), (.107, .0)], "pintura2", 24)
    p, n = cap.punto_frente(s * .36, .74, True); e = (n * .5 + V(0, 0, 1)).normalized(); revolucion(lu.trozo(), p, e, [(.078, -.03), (.084, .022), (.070, .03)], "cromo", 20); revolucion(lu, p, e, [(.070, .024), (.05, .045), (0, .052)], "luz_trasera", 20)
# ---- agujero con el dedo gordo que asoma
p, n = cap.punto_frente(.02, .775); n = V(0, .22, -1).normalized(); u = X; w = n.cross(u) * -1; w = w if w.y > 0 else -w; PIEL = color("d99a78")
bor = [cap.punto_frente(x, y) for x, y in contorno_]
f0 = len(c.f); cen = c.vert(p - n * .10); an_ = [c.vert(a + b * .004 + (a - p) * .06) for a, b in bor]; c.trozo(); [c.cara([cen, an_[i], an_[(i + 1) % 20]], "interior_negro") for i in range(20)]
A, B, C = [c.v[v] for v in c.f[f0]]
if (B - A).cross(C - A).z > 0:
    for i in range(f0, len(c.f)): c.f[i] = c.f[i][::-1]
barrido(c.trozo(), [a + b * .022 for a, b in bor], .013, CREMA, 6, cerrado=True)
for i in range(0, 20, 2): a, b = bor[i]; d = (a - p).normalized(); barrido(c, [a + b * .02, a + b * .05 - d * .02, a + b * .055 - d * .055 - Y * .02], .0035, CREMA, 4)
def dedo(dx, e, largo, unia):
    """Un dedo del pie corto y gordito, con la uña pintada, arrugas en el nudillo."""
    q = cap.punto_frente(.02 + dx, .765)[0] + w * (.02 * (e - 1)); k = largo; f0 = len(c.f)
    loft(c.trozo(), [superelipse(q + n * (a * k) + w * (dy * e), X, w, rx * e, ry * e, 2.3, 18) for a, rx, ry, dy in ((-.09, .088, .078, 0), (.00, .090, .080, 0), (.06, .102, .086, .002), (.11, .108, .086, .004), (.150, .098, .076, 0), (.176, .072, .054, -.004), (.188, .032, .024, -.006))], PIEL); derecho(c, f0)
    f0 = len(c.f); c.trozo(); g = [[c.vert(q + n * ((.060 + .105 * j / 5) * k) + X * (.074 * e * s_ * (1 - .10 * (j == 5))) + w * (e * (.006 + .0905 * math.sqrt(max(0, 1 - (s_ * .62) ** 2)) - .030 * max(0, (j - 2.4) / 2.6) ** 2))) for s_ in (-1, -.6, -.2, .2, .6, 1)] for j in range(6)]
    [c.cara([g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]], unia) for j in range(5) for i in range(5)]
    A, B, C = [c.v[v] for v in c.f[f0][:3]]
    if (B - A).cross(C - A).y < 0:
        for i in range(f0, len(c.f)): c.f[i] = c.f[i][::-1]
    for i in range(2): barrido(c, [q + n * ((.015 + .018 * i) * k) + X * (.090 * e * math.sin(h)) + w * (e * (.002 + .083 * math.cos(h))) for h in [math.radians(-38 + 12.6 * m) for m in range(7)]], .004, color("b97a5c"), 4)
dedo(-.085, 1.0, 1.0, color("e0357f")); dedo(.068, .60, .82, color("e0357f")); dedo(.165, .50, .72, color("f0d9b8"))
# ---- cordones
def ojal(s, z): x = s * (.225 + .10 * (z + 1.1) / .8); return cap.punto_arriba(x, z)
zz = [-1.06, -.93, -.80, -.67, -.54]
for z in zz:
    for s in (-1, 1): q, n = ojal(s, z); revolucion(c.trozo(), q + n * .010, n, [(.034, 0), (.032, .010), (.022, .012), (.018, .004), (0, .003)], "cromo", 14)
def cinta_plana(pts, r=.030): barrido(c.trozo(), pts, r, CORDON, 8, ovalo=(1.0, .38), giro_ref=Z)
for i, z in enumerate(zz):
    (a, na), (b, nb) = ojal(-1, z), ojal(1, z); pts = [a + na * .006]
    for t in (.12, .3, .5, .7, .88): x = a.x + (b.x - a.x) * t; q, n = cap.punto_arriba(x, z); pts.append(q + n * (.034 + .010 * math.sin(math.pi * t)))
    cinta_plana(pts + [b + nb * .006])
    if i:
        for s in (-1, 1):
            (a, na), (b, nb) = ojal(s, zz[i - 1]), ojal(-s, z); pts = [a + na * .010]
            for t in (.25, .5, .75): m = a.lerp(b, t); q, n = cap.punto_arriba(m.x, m.z); pts.append(q + n * (.022 + (.016 if s > 0 else 0) * math.sin(math.pi * t)))
            cinta_plana(pts + [b + nb * .010], .024)
q, n = cap.punto_arriba(0, -.60); nu = q + n * .075; bola(c.trozo(), nu, .058, CORDON, 14, 9, (1.25, .8, 1))
for s in (-1, 1):
    cinta_plana(bezier3(nu, nu + V(s * .22, .17, -.02), nu + V(s * .52, .13, -.10), nu + V(s * .46, -.02, -.12), 9) + bezier3(nu + V(s * .46, -.02, -.12), nu + V(s * .40, -.09, -.11), nu + V(s * .18, -.02, -.03), nu, 7)[1:], .032)
    ca = [nu, nu + V(s * .10, -.015, -.12)]
    for x, z in ((.20, -.90), (.31, -1.04), (.43, -1.10), (.56, -1.10)): q, n = cap.punto_arriba(s * x, z); ca.append(q + n * (.055 if x < .4 else .035))
    ca.append(sobre(-1.12, .80, s, .05)); ca.append(sobre(-1.13, .70, s, .075)); cinta_plana(ca, .028); tubo(c, ca[-1], ca[-1] + V(s * .01, -.11, 0), .017, AMAR, 10)
# ---- lengüeta con etiqueta: por atrás es el tablero
eL = V(0, .86, -.42).normalized(); nL = V(0, .42, .86).normalized(); cL = V(0, 1.10, -.435)
caja(k, cL, (.38, .055, .135), AMAR, .045, ejes=(X, nL, X.cross(nL)), pasos=4)
caja(k, cL + nL * .052, (.345, .010, .105), "plastico", .008, ejes=(X, nL, X.cross(nL)), pasos=2)
for x, r, v, t in ((-.25, .060, .2, "MPH"), (-.115, .045, .4, "ODOR"), (-.01, .036, .8, "GAS")): reloj(k, cL + nL * .066 + X * x + eL * .012, nL, eL, r, v, texto=t)
caja(k, cL + nL * .066 + X * .16 + eL * .02, (.085, .006, .045), "metal_osc", .004, ejes=(X, nL, X.cross(nL))); mallar_texto(k, "SMELLS FINE", cL + nL * .0735 + X * .16 + eL * .02, X, eL, .020, color("7ff0a0"), .001, "VT323-Regular.ttf", .15)
for i in range(3): tubo(k, cL + nL * .06 + X * (.10 + .06 * i) - eL * .065, cL + nL * .085 + X * (.10 + .06 * i) - eL * .065, .013, ("cromo", "cromo", ROSA)[i], 12)
# parabrisas de avioneta
pb = [V(.40 * math.sin(h), 1.235, -.40 - .13 * math.cos(h) + .05) for h in [math.radians(-90 + 15 * i) for i in range(13)]]; pb = [V(p.x, cap.punto_arriba(p.x, p.z)[0].y + .035, p.z) for p in pb]; vz = pieza("vidrio_parabrisas", V(0, 1.23, -.48), "carroceria"); f0 = len(vz.f); al_ = lambda i: .205 * math.sin(math.pi * (.10 + .80 * i / 12)) ** .5
g = [[vz.vert(p + V(0, -.03, 0)), vz.vert(V(p.x * 1.05, max(p.y + .03, 1.235 + al_(i)), p.z + .10 * al_(i) / .2))] for i, p in enumerate(pb)]; vz.trozo(); [vz.cara([g[i][0], g[i + 1][0], g[i + 1][1], g[i][1]], "vidrio_claro") for i in range(12)]
barrido(vz.trozo(), [vz.v[a[1]] for a in g], .009, "cromo", 7); barrido(vz, [vz.v[a[0]] for a in g], .014, "goma", 7)
# ---- piso, butacas, volante, pedales
tapa_plana(k, .435, -.06, color("d8c49a"), True); mallar_texto(k, "SIZE 187", V(.24, .437, -.42), X, -Z, .10, color("9a7f52"), .001, "Bungee-Regular.ttf", .42)
for s in (-1, 1): asiento(k, V(s * .245, .82, .42), .44, "pintura2" if s < 0 else ROSA, BLANCO, respaldo=.52, inclinado=12, cabeza=False, altura_base=.17)
caja(k, V(0, .50, .40), (.018, .07, .20), "plastico", .01); tubo(k, V(0, .55, .22), V(0, .76, .16), .009, "cromo", 8); bola(k, V(0, .775, .156), .028, AMAR, 12, 8)
cv = V(-.245, 1.10, -.07); columna(k, cv, 26, .30); volante(cv, 26, .165, 4, "goma", AMAR, .014); pedales(k, -.245, .52, -.50)
# ---- marca: caracol con cohete en los costados
def logo(s):
    e, y0 = -Z * 1, .86
    def P(u, v, d=.012): p, n = cap.punto_costado(-u * 1.0 + .22, y0 + v, s); return p + n * d
    barrido(c.trozo(), [P(-.36 + .095 * i, -.115 + .010 * math.sin(i * 1.4) + max(0, i - 6) ** 2 * .030, .010) for i in range(9)], [.012, .026, .034, .038, .040, .040, .038, .034, .028], BLANCO, 8, ovalo=(1, .45), giro_ref=Y)
    es = []
    for i in range(30): h = i * .50; r = .135 - .0042 * i; es.append(P(-.02 + r * math.cos(h - 1.6), .045 + r * math.sin(h - 1.6), .014))
    barrido(c.trozo(), es, [.031 - .0006 * i for i in range(30)], "pintura2", 7, ovalo=(1, .6), giro_ref=X)
    a = P(.40, .04)
    for du in (.03, .09): b = P(.40 + du, .135, .02); tubo(c, a, b, .008, BLANCO, 6); bola(c, b, .021, BLANCO, 9, 6); bola(c, b + X * s * .015 + V(0, 0, -.008), .009, "interior_negro", 6, 5)
    for i in range(3): barrido(c, [P(-.46 - .03 * i, -.06 + .07 * i, .010), P(-.62 - .03 * i, -.06 + .07 * i, .010)], .010, BLANCO, 6)
for s in (-1, 1):
    logo(s)
    q, n = cap.punto_costado(-.72, .74, s); t = -Z * s if s < 0 else -Z; t = (V(0, 0, -s) - n * V(0, 0, -s).dot(n)).normalized(); mallar_texto(c, "RUNAWAYZ", q + n * .022, t, n.cross(t), .11, BLANCO, .003, "Bangers.ttf", .42)
costura([cap.punto_frente(.0, .98 - .018 * i, True)[0] + V(-.075, 0, .014) for i in range(20)]); costura([cap.punto_frente(.0, .98 - .018 * i, True)[0] + V(.075, 0, .014) for i in range(20)])
# ---- talón: tirador, chapa, caños y cartel de la zapatería
q, n = cap.punto_frente(0, 1.18, True); barrido(c.trozo(), codos([V(0, 1.02, q.z + .01), V(0, 1.10, q.z + .09), V(0, 1.42, q.z + .07), V(0, 1.44, q.z - .10)], .05), .045, ROSA, 9, ovalo=(1.0, .28), giro_ref=X)
q, n = cap.punto_frente(0, .70, True); patente(c, q + V(0, 0, .028), V(0, .05, 1), "SOLE M8", .32, .11)
for s in (-1, 1): tubo(c.trozo(), V(s * .22, .20, 1.40), V(s * .22, .20, 1.86), .032, "cromo", 14, r2=.036); disco(c, V(s * .22, .20, 1.855), Z, .029, .012, "interior_negro", 14)
for s in (-1, 1): p = cap.punto_arriba(s * .30, 1.46)[0]; tubo(c.trozo(), p - Y * .06, V(s * .30, 1.50, 1.47), .014, "cromo", 9); tornillo(c, V(s * .30, 1.66, 1.512), Z, .012)
ct = V(0, 1.63, 1.48); extruir(c.trozo(), redondear([(-.52, -.15), (.52, -.15), (.52, .15), (-.52, .15)], .06, 5), ct, X, Y, .045, AMAR, .010)
for s in (-1, 1): f = ct + Z * s * .0245; mallar_texto(c, "50% OFF", f + V(0, .050, 0), X * s, Y, .135, color("d42a2a"), .003, "Bangers.ttf", .80); mallar_texto(c, "LEFT SHOES ONLY", f + V(0, -.078, 0), X * s, Y, .066, color("23252b"), .001, "Bungee-Regular.ttf", .92)
bombitas(lu.trozo(), [ct + V(x, y, .0) for x, y in redondear([(-.54, -.165), (.54, -.165), (.54, .165), (-.54, .165), (-.54, -.165)], .05, 3)], .125, r=.015, cae=.0)
# etiqueta de precio colgada del ojal
a, na = ojal(1, -.54); b = V(.66, 1.02, -.36); b = sobre(-.42, .92, 1, .03); cuerda(c, [a + na * .02, (a + b) / 2 + V(.10, .06, 0), b + Y * .115], .005); nn = cap.punto_costado(-.42, .92, 1)[1]; t = (V(0, 0, -1) - nn * V(0, 0, -1).dot(nn)).normalized(); up = nn.cross(t)
extruir(c.trozo(), [(-.075, -.11), (.075, -.11), (.075, .07), (.035, .115), (-.035, .115), (-.075, .07)], b, t, up, .006, BLANCO, .001); mallar_texto(c, "$19.99", b + nn * .004 + up * .01, t, up, .045, color("d42a2a"), .001, "Bungee-Regular.ttf", .13); mallar_texto(c, "(EACH TOE)", b + nn * .004 - up * .055, t, up, .02, "interior_negro", .001, "Bungee-Regular.ttf", .12)
# ---- marcas
marca("asiento_1", (-.245, .82, .42)); marca("asiento_2", (.245, .82, .42)); marca("humo_motor", (0, .85, -1.75)); marca("escape", (.22, .20, 1.87), (0, 0, 1)); marca("tanque", (.66, .75, 1.3)); marca("acople", (0, .30, 1.80), (0, 0, 1))
for i, (x, y, z, d) in enumerate(((.66, 1.0, .1, (-1, 0, 0)), (-.66, 1.0, .1, (1, 0, 0)), (.30, 1.38, 1.62, (0, 0, -1)), (-.30, 1.38, 1.62, (0, 0, -1)))): marca("trepar_%d" % (i + 1), (x, y, z), d)
for s in (-1, 1): persona((s * .245, .82, .42), (.06, .03, -.42), (.06, -.33, -.72), manos=[cv + V(-.16, .02, .02), cv + V(.16, .02, .02)] if s < 0 else None)
terminar("zapatilla", oxido=.12)
