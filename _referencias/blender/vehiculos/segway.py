"""2 · Segway de seguridad de shopping: MALL PATROL. Se maneja de pie."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from dosruedas import *
empezar()
r, xr = .24, .295; yt = .215
ang = math.radians(5); eje = V(0, math.cos(ang), math.sin(ang)); base = V(0, .20, -.205); nf = V(0, math.sin(ang), -math.cos(ang)); at = -nf
def E(d, x=0, f=0): return base + eje * d + X * x + nf * f
p = pieza("carroceria", (0, 0, 0), oxido=.05); m = pieza("manillar", base, arriba=eje)

# --- plataforma
pol = redondear([(-.205, -.20), (-.205, .13), (-.15, .245), (.15, .245), (.205, .13), (.205, -.20)], .05)      # (x, -z)
extruir(p, pol, V(0, yt - .062, 0), X, -Z, .088, "pintura", .022)
extruir(p, agrandar(pol, -.03), V(0, yt - .112, 0), X, -Z, .03, "metal_osc", .012)
extruir(p, agrandar(pol, -.004), V(0, yt - .070, 0), X, -Z, .012, "metal_osc", .003)
mat_ = redondear([(-.175, -.175), (-.175, .11), (-.12, .15), (.12, .15), (.175, .11), (.175, -.175)], .035)
extruir(p, mat_, V(0, yt - .014, 0), X, -Z, .018, "goma", .005)
for s in (-1, 1):
    for i in range(5): z = -.095 + .05 * i; caja(p, V(s * .090, yt - .004, z), (.062, .004, .008), "goma", .003, pasos=1)
    # guardabarros, cubo del motor y brazo
    c = V(s * xr, r, 0)
    guardabarros(p, c, r + .016, .125, -66, 66, "pintura", .016)
    for a in (-60, 60):
        t = math.radians(a); q = c + (Y * math.cos(t) - Z * math.sin(t)) * (r + .026); u = X.cross(Y * math.cos(t) - Z * math.sin(t))
        caja(p, q - X * s * .068 , (.016, .007, .022), "metal_osc", .004, (X, Y * math.cos(t) - Z * math.sin(t), u))
    barrido(p, codos([V(s * .19, yt - .04, -.17), V(s * .225, yt + .04, -.215), V(s * .232, .36, -.215)], .04), .013, "metal_osc", 8)
    barrido(p, codos([V(s * .19, yt - .04, .16), V(s * .225, yt + .04, .215), V(s * .232, .36, .215)], .04), .013, "metal_osc", 8)
    revolucion(p, V(s * .19, r - .045, 0), X * s, [(0, 0), (.085, 0), (.080, .024), (.060, .034), (0, .034)], "metal_osc", 20)
    extruir(p, rect(-.045, -.016, .045, .016, .008), V(s * .115, yt - .062, .2005), X, Y, .006, "luz_trasera", .002)
    tornillo(p, V(s * .16, yt - .003, .150), Y, .006); tornillo(p, V(s * .16, yt - .003, -.115), Y, .006)
    w = rueda_fina("rueda_ti" if s < 0 else "rueda_td", c, r, .105, None, "calle", "fundida", 5, mat="aluminio", R=.150, seg=28)
    disco(w, c + X * s * .045, X, .046, .012, "pintura", 18, bisel=.003)
extruir(p, rect(-.075, -.020, .075, .020, .005), V(0, yt - .062, .2005), X, Y, .004, color("e8e4d4"), .001)
mallar_texto(p, "HOT PURSUIT", V(0, yt - .062, .2028), X, Y, .022, color("b02018"), .001, ancho_max=.135)
# --- base del poste (fuelle)
revolucion(p, base - eje * .03, eje, [(0, 0), (.058, 0), (.060, .012), (.050, .02), (.054, .028), (.044, .036), (.048, .044), (.038, .052), (.040, .060), (0, .060)], "goma", 18)
# --- poste
sec = lambda d, w, h: [E(d, a.x, a.y) for a in superelipse((0, 0, 0), X, Y, w, h, 2.8, 16)]
loft(m, [sec(*k) for k in ((.02, .027, .030), (.10, .025, .028), (.60, .022, .025), (.875, .020, .023))], "metal_osc")
tubo(m, E(.52), E(.56), .032, "plastico", 16); barrido(m, [E(.54, .03), E(.54, .052, .0), E(.525, .070, .004)], [.007, .007, .010], "plastico", 8)
# --- escudo delantero con faro, estrella y nombre
def esc(d, w, h, f): return [E(d, a.x, f + a.y - .10 * (a.x) ** 2 / .02 * .35) for a in superelipse((0, 0, 0), X, Y, w, h, 3.2, 20)]
dv, df = len(m.v), len(m.f); ks = ((.17, .055, .010, .052), (.185, .085, .018, .055), (.26, .130, .022, .060), (.42, .158, .024, .062), (.58, .165, .024, .058), (.68, .155, .022, .050), (.725, .125, .016, .046), (.735, .095, .008, .044))
fs = [curva([(k[0], k[i]) for k in ks]) for i in (1, 2, 3)]; loft(m, [esc(d, *(f(d) for f in fs)) for d in (.17, .178, .20, .24, .30, .38, .48, .58, .65, .69, .713, .727, .735)], "pintura2"); se = sup_de(m, dv, df)
for d in (.27, .62): caja(m, E(d, 0, .034), (.036, .020, .022), "metal_osc", .006, (X, eje, nf))
faro_redondo(m, E(.30, 0, .088), nf, .046, "cromo", .030)
est = [(math.sin(math.pi * i / 5) * (.050 if i % 2 == 0 else .023), math.cos(math.pi * i / 5) * (.050 if i % 2 == 0 else .023)) for i in range(10)]
d = len(m.v); disco(m, E(.465), nf, .062, .004, color("1d2c56"), 28, bisel=.001); extruir(m, est, E(.465, 0, .004), -X, eje, .005, color("d8b040"), .0015); bola(m, E(.465, 0, .006), .013, color("d8b040"), 12, 6, (1, 1, .5))
mallar_texto(m, "MALL PATROL", E(.592), -X, eje, .040, color("1d2c56"), .002, "RussoOne-Regular.ttf", .25)
for i in range(7):                                              # damero abajo del nombre
    for j in range(2): extruir(m, rect(-.019, -.006, .019, .006), E(.556 - .012 * j, (i - 3) * .038), -X, eje, .002, color("1d2c56") if (i + j) % 2 else color("f0ece0"))
pegar(m, d, se, E(.465), nf)
# --- barra de luces (sirena)
S = E(.755, 0, .050); si = pieza("sirena", S, "manillar")
caja(si, S, (.125, .010, .026), "plastico", .005, (X, eje, nf))
for s, mt in ((-1, "sirena_roja"), (1, "sirena_azul")): caja(si, S + X * s * .070 + eje * .024, (.050, .018, .022), mt, .010, (X, eje, nf), afinar=(.92, .8))
caja(si, S + eje * .020, (.018, .014, .020), "cromo", .004, (X, eje, nf))
for s in (-1, 1): tubo(m, S + X * s * .03 - eje * .008, E(.70, s * .03, .050), .008, "metal_osc", 8)
# --- manillar
H = E(.885); caja(m, H, (.052, .026, .032), "plastico", .013, (X, eje, nf))
def B_(x): a = abs(x); return H + X * x + Y * (.030 * min(1, max(0, a - .04) / .08)) + Z * (.060 * max(0, a - .12) / .16)
barrido(m, [B_(x) for x in (-.285, -.21, -.15, -.12, -.09, -.045, 0, .045, .09, .12, .15, .21, .285)], .014, "metal_osc", 12)
for s in (-1, 1): puno(m, B_(s * .165), B_(s * .285), .018)
arr = V(0, .60, -.80).normalized(); nor = V(0, .80, .60).normalized()
pantalla(m, H + V(0, .038, .012), nor, arr, .054, .042, "12", 5, 4)
freno(m, B_(-.146), -X + V(0, 0, .3), V(0, -.2, -1), .115)
tubo(m, B_(.130), B_(.152), .020, "plastico", 14); caja(m, B_(.141) + V(0, .018, .010), (.008, .004, .008), color("d83a20"), .002)
timbre(m, B_(-.105) + V(0, .012, 0), V(0, 1, .25))
cable(m, [B_(-.11) + V(0, -.01, -.03), E(.84, -.05, .05), E(.80, -.03, .035), E(.76, -.012, .015)], .003); cable(m, [B_(.135) + V(0, -.016, -.01), E(.85, .06, .035), E(.80, .03, .035), E(.76, .012, .015)], .003)
# --- café y rosquilla: el kit del guardia
k = B_(.085) + V(.015, .0, -.090)
barrido(m, [B_(.10), B_(.10) + V(0, -.004, -.03), k + V(0, 0, .040)], .006, "metal_osc", 8)
for h in (-.012, .030): barrido(m, [k + V(math.cos(a) * .040, h, math.sin(a) * .040) for a in [math.pi * i / 9 for i in range(18)]], .0035, "metal_osc", 5, cerrado=True)
for i in range(4): a = math.pi * (i + .5) / 2; tubo(m, k + V(math.cos(a) * .040, .030, math.sin(a) * .040), k + V(math.cos(a) * .036, -.052, math.sin(a) * .036), .0028, "metal_osc", 5)
disco(m, k + V(0, -.053, 0), Y, .038, .004, "metal_osc", 16)
revolucion(m, k, Y, [(0, -.050), (.029, -.050), (.038, .062), (.0, .062)], color("f0ece0"), 20); revolucion(m, k, Y, [(.0335, -.015), (.0385, .036), (.0372, .036), (.032, -.015), (.0335, -.015)], color("8a5a34"), 20)
revolucion(m, k + Y * .060, Y, [(0, 0), (.041, 0), (.042, .005), (.038, .008), (.036, .014), (.032, .014), (.031, .010), (0, .010)], color("2a2420"), 20)
def rosca(pz, c, n, R, a):
    n = Vector(n).normalized(); u, w = marco_perp(n); rnd = random.Random(2)
    for mt, hh, kk, d0, d1 in ((color("c08a4a"), .85, 1, 0, 2 * math.pi), (color("e878a8"), .88, 1.07, .35, math.pi - .35)):
        pf = [(R + math.cos(d0 + (d1 - d0) * i / 10) * a * kk, math.sin(d0 + (d1 - d0) * i / 10) * a * hh * kk) for i in range(11)]
        if d0: pf = pf[::-1] + [(R, a * .2)] + [pf[-1]]
        pf = pf if not d0 else pf
        revolucion(pz, c, n, pf, mt, 18)
    cs = [color(h) for h in ("f4e04a", "58b8e8", "f4f0e0", "70d060")]
    for i in range(16):
        t = 2 * math.pi * i / 16 + rnd.random() * .3; q = R + (rnd.random() - .5) * a * 1.0; h = a * .94 * math.sqrt(max(0, 1 - ((q - R) / a / 1.07) ** 2)); d = u * math.cos(t) + w * math.sin(t); e = (u * math.cos(t * 5) + w * math.sin(t * 5))
        tubo(pz, c + d * q + n * h - e * .004, c + d * q + n * h + e * .004, .0014, cs[i % 4], 4)
kd = B_(-.075) + V(-.01, .050, -.050)
barrido(m, [B_(-.06), B_(-.065) + V(0, .008, -.030), kd + V(0, -.030, -.004), kd + V(0, .012, 0)], .0035, "cromo", 6)
rosca(m, kd + V(0, .012, 0), V(.12, .5, .86), .028, .0165)
# --- marcas
for s, n_ in ((-1, "mano_i"), (1, "mano_d")): marca(n_, B_(s * .225), V(-s * .2, 0, -1))
marca("asiento_1_pie", (0, yt, .02)); marca("faro_i", E(.30, -.02, .11)); marca("faro_d", E(.30, .02, .11)); marca("tanque", (0, yt - .06, .205), (0, 0, -1)); marca("humo_motor", (0, yt, 0), (0, 1, 0), (0, 0, 1))
marca("trepar_1", (0, 0, .42), (0, 0, -1)); marca("trepar_2", (-.55, 0, 0), (1, 0, 0)); marca("trepar_3", (.55, 0, 0), (-1, 0, 0))
listo("segway", (0, yt + 1.62, .0), (0, 1.0, -.45))
