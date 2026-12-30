"""Helicóptero chico soviético de los 50 (parecido a un Mi-1, pero con patines y dos plazas).
Mira hacia -Z, y = 0 es donde apoyan los patines. El motor va detrás de la cabina (tapa "capo", sobre el lomo)
y la carga en un cajón de madera atado a la trompa (tapa "baul").
Giran: "rotor" (eje Y) y "rotor_cola" (eje X)."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sueltas import *
import partes as P
empezar(); pintar("6f7d56", "d9d2bd")
ROJO, AMAR, NEGRO = color("b3241b"), color("e0b52e"), "interior_negro"

# ---------------------------------------------------------------- la piel
aw = curva([(-1.86, .06), (-1.80, .27), (-1.65, .47), (-1.40, .64), (-1.0, .755), (-.4, .80), (.3, .80), (.9, .72), (1.4, .50), (1.85, .27), (2.4, .175), (5.1, .075)])
ah = curva([(-1.86, .06), (-1.80, .27), (-1.65, .47), (-1.40, .64), (-1.0, .75), (-.4, .79), (.3, .80), (.9, .74), (1.4, .53), (1.85, .30), (2.4, .20), (5.1, .09)])
cy = curva([(-1.86, 1.08), (-1.40, 1.16), (-1.0, 1.21), (-.4, 1.25), (.3, 1.27), (.9, 1.33), (1.4, 1.47), (1.85, 1.59), (2.4, 1.66), (5.1, 1.84)])

def piel(z, s, d=0.0):
    """Punto de la piel. s: 0 = lomo, ±1 = panza (positivo a la derecha). d: hacia adentro."""
    a, n = math.pi * abs(s), 2.35
    c, k = math.cos(a), math.sin(a)
    x = max(k, 0) ** (2 / n) * max(.01, aw(z) - d); y = math.copysign(abs(c) ** (2 / n), c) * max(.01, ah(z) - d)
    return V(math.copysign(x, s) if s else 0, cy(z) + y, z)

def cortes(a, b, paso, fijos=()):
    n = max(1, round((b - a) / paso)); l = [a + (b - a) * i / n for i in range(n + 1)]
    for f in fijos:
        if a < f < b:
            i = min(range(1, len(l) - 1), key=lambda k: abs(l[k] - f)) if len(l) > 2 else None
            if i is None: l = [a, f, b]
            else: l[i] = f
    return sorted(set(l))

def parche(pz, zs, ss, mat, d=0.0, dentro=False, si=lambda z, s: True):
    """Trozo de piel. mat puede ser una función (z, s)."""
    ids = {}
    def v(i, j):
        if (i, j) not in ids: ids[i, j] = pz.vert(piel(zs[i], ss[j], d))
        return ids[i, j]
    for i in range(len(zs) - 1):
        for j in range(len(ss) - 1):
            zm, sm = (zs[i] + zs[i + 1]) / 2, (ss[j] + ss[j + 1]) / 2
            if not si(zm, sm): continue
            q = [v(i, j), v(i, j + 1), v(i + 1, j + 1), v(i + 1, j)]
            p = [pz.v[k] for k in q]
            n = (p[2] - p[0]).cross(p[3] - p[1])
            fuera = (p[0] + p[2]) / 2 - V(0, cy(zm), zm)
            if (n.dot(fuera) > 0) == dentro: q.reverse()
            pz.cara(q, mat(zm, sm) if callable(mat) else mat)

def linea(puntos, d=.0, paso=.06):
    """Línea sobre la piel que pasa por los (z, s) dados."""
    out = []
    for (z0, s0), (z1, s1) in zip(puntos, puntos[1:]):
        n = max(1, int(max(abs(z1 - z0), abs(s1 - s0) * 2.6) / paso))
        out += [piel(z0 + (z1 - z0) * i / n, s0 + (s1 - s0) * i / n, d) for i in range(n)]
    return out + [piel(*puntos[-1], d)]

def marco(pz, z0, z1, s0, s1, mat="goma", r=.013, d=.012):
    barrido(pz, linea([(z0, s0), (z1, s0), (z1, s1), (z0, s1), (z0, s0)], d)[:-1], r, mat, 6, cerrado=True)

PZ0, PZ1, PS0, PS1 = -.80, .26, .19, .735                 # hueco de la puerta
VZ0, VZ1, VS0, VS1 = -.73, .19, .225, .475                # vidrio de la puerta
WZ0, WZ1, WS = -1.80, -.88, .52                            # parabrisas
CZ0, CZ1, CS = .62, 1.42, .30                              # tapa del motor
BZ0, BZ1, BS0, BS1 = -1.60, -1.05, .60, .80                # ventanitas del piso
puerta = lambda z, s: PZ0 < z < PZ1 and PS0 < abs(s) < PS1
parab = lambda z, s: WZ0 < z < WZ1 and abs(s) < WS
bajo = lambda z, s: BZ0 < z < BZ1 and BS0 < abs(s) < BS1
tapa = lambda z, s: CZ0 < z < CZ1 and abs(s) < CS

zf = [WZ0, BZ0, BZ1, WZ1, PZ0, VZ0, VZ1, PZ1, CZ0, CZ1]
zs = [-1.86, -1.84] + sum([[a + (b - a) * i / max(1, round((b - a) / .075)) for i in range(max(1, round((b - a) / .075)))] for a, b in zip(zf, zf[1:] + [2.0])], [])
zs += [2.0 + (5.1 - 2.0) * i / 14 for i in range(15)]
sf = [0, PS0, VS0, CS, VS1, WS, BS0, PS1, BS1, 1]
sm = sum([[a + (b - a) * i / max(1, round((b - a) / .042)) for i in range(max(1, round((b - a) / .042)))] for a, b in zip(sf, sf[1:])], []) + [1.0]
ss = [-x for x in reversed(sm[1:])] + sm

def color_piel(z, s):
    if abs(s) > .60 + .02 * max(0, z): return "pintura2"                 # panza clara
    return ROJO if abs(s) > .565 + .02 * max(0, z) else "pintura"        # raya roja
c = pieza("carroceria")
libre = lambda z, s: not (puerta(z, s) or parab(z, s) or bajo(z, s) or tapa(z, s))
parche(c, zs, ss, color_piel, si=libre)
it = pieza("interior")
zi = [z for z in zs if -1.80 <= z <= .55]
parche(it, zi, ss, "techo_dentro", .03, True, libre)
c.cara([c.vert(piel(5.1, s)) for s in ss[:-1]], "pintura")

# remaches y juntas de chapa
for z in (.40, 1.55, 2.0, 2.7, 3.4, 4.1, 4.7):
    barrido(c, [piel(z, s, .001) for s in [-1 + 2 * i / 30 for i in range(30)]], .0035, "metal_osc", 4, cerrado=True)
for z in (.44, 1.51, 1.96, 2.04, 2.66, 2.74, 3.36, 3.44):
    for i in range(1, 18):
        for l in (-1, 1): bola(c, piel(z, l * i / 18), .0055, "metal", 5, 3)

def mamparo(pz, z, mat, mira):
    """Pared que cierra la piel en z y mira hacia mira (±1 en Z)."""
    q = [pz.vert(piel(z, t, .028)) for t in [-1 + i / 24 for i in range(48)]]
    p = [pz.v[k] for k in q]; n = (p[12] - p[0]).cross(p[24] - p[0]).z
    pz.cara(q if n * mira > 0 else q[::-1], mat)

# ---------------------------------------------------------------- vidrios
vp = pieza("vidrio_parabrisas", piel(WZ1, 0))
zw = [z for z in zs if WZ0 <= z <= WZ1]; sw = [s for s in ss if abs(s) <= WS]
parche(vp, zw, sw, "vidrio", .006)
for l in (-1, 1): parche(vp, [z for z in zs if BZ0 <= z <= BZ1], sorted(s for s in ss if BS0 <= l * s <= BS1), "vidrio", .006)
for l in (-1, 1): marco(c, BZ0, BZ1, l * BS0, l * BS1)
barrido(c, linea([(WZ1, -WS), (WZ0, -WS)], .008) + linea([(WZ0, -WS), (WZ0, WS)], .008)[1:] + linea([(WZ0, WS), (WZ1, WS)], .008)[1:] + linea([(WZ1, WS), (WZ1, -WS)], .008)[1:-1], .017, "metal_osc", 6, cerrado=True)
for s in (0, -.27, .27): barrido(c, linea([(WZ0, s), (WZ1, s)], .010), .014 if s else .018, "pintura", 6)
barrido(c, linea([(-1.42, -WS), (-1.42, WS)], .010), .013, "pintura", 6)

# ---------------------------------------------------------------- puertas
zd = [z for z in zs if PZ0 <= z <= PZ1]
for lado, n in ((-1, "1i"), (1, "1d")):
    p = pieza("puerta_" + n, piel(PZ0, lado * .46))
    sd = sorted(s for s in ss if PS0 <= lado * s <= PS1)
    ven = lambda z, s: VZ0 < z < VZ1 and VS0 < abs(s) < VS1
    parche(p, zd, sd, color_piel, 0, si=lambda z, s: not ven(z, s)); parche(p, zd, sd, "tela2", .032, True, lambda z, s: not ven(z, s))
    marco(p, PZ0 + .006, PZ1 - .006, lado * (PS0 + .003), lado * (PS1 - .003), "metal_osc", .015, .016)
    marco(p, VZ0, VZ1, lado * VS0, lado * VS1, "goma", .017, .014)
    v = pieza("vidrio_" + n, piel(-.3, lado * .34), padre="puerta_" + n)
    parche(v, [z for z in zs if VZ0 <= z <= VZ1], sorted(s for s in ss if VS0 <= lado * s <= VS1), "vidrio", .014)
    h = piel(.12, lado * .52); caja(p, h + X * lado * .012, (.012, .018, .055), "metal", .006); tubo(p, h + V(lado * .02, 0, .03), h + V(lado * .045, 0, .03), .008, "cromo", 6); tubo(p, h + V(lado * .04, 0, .035), h + V(lado * .04, -.01, -.06), .009, "cromo", 6)
    for s in (.27, .62):
        b = piel(PZ0 + .004, lado * s); tubo(p, b - Y * .045, b + Y * .045, .014, "metal", 8)
    marco(c, PZ0 - .012, PZ1 + .012, lado * (PS0 - .005), lado * (PS1 + .005), "goma", .010, .014)

# ---------------------------------------------------------------- motor y su tapa
k = pieza("capo", piel(CZ1, 0))
zc = [z for z in zs if CZ0 <= z <= CZ1]; sc = [s for s in ss if abs(s) <= CS]
parche(k, zc, sc, "pintura"); parche(k, zc, sc, "metal_osc", .02, True)
marco(k, CZ0 + .004, CZ1 - .004, -CS + .002, CS - .002, "metal_osc", .010, .010)
for z in (.80, .94, 1.08, 1.22):                                            # branquias de aire
    for l in (-1, 1): caja(k, piel(z, l * .17) + V(l * .004, .006, 0), (.085, .010, .035), "metal_osc", .005, (V(1, -.55 * l, 0), V(.55 * l, 1, 0), Z))
cm = V(0, 1.42, .98); P.motor(c, cm, "nafta", .27)
for i in range(7):                                                          # cilindros en estrella alrededor del ventilador
    a = math.radians(-90 + 180 * i / 6); dr = V(math.sin(a), math.cos(a) * .8, 0).normalized()
    for t in range(5): disco(c, cm + V(0, .02, -.24) + dr * (.15 + .032 * t), dr, .062, .012, "aluminio", 12)
    tubo(c, cm + V(0, .02, -.24), cm + V(0, .02, -.24) + dr * .33, .045, "metal_osc", 10)
mamparo(c, .56, "metal_osc", 1)
for l in (-1, 1):                                                          # rejas de los costados
    for i in range(7):
        z = .72 + .085 * i; e = piel(z, l * .45); caja(c, e, (.022, .13, .020), NEGRO, .004); caja(c, e + V(l * .016, 0, .02), (.018, .13, .008), "metal", .003, (V(1, 0, -.6 * l), Y, V(.6 * l, 0, 1)))
    ex = piel(1.12, l * .60); barrido(c, codos([ex - X * l * .1, ex + V(l * .09, -.02, 0), ex + V(l * .15, -.05, .34)], .08), .042, "oxido", 12, tapas=False)
    barrido(c, codos([ex - X * l * .1, ex + V(l * .09, -.02, 0), ex + V(l * .15, -.05, .335)], .08), .034, NEGRO, 10)
tq = piel(.46, .42); disco(c, tq, X, .060, .03, "metal", 16, bisel=.006); disco(c, tq + X * .018, X, .040, .025, ROJO, 12, bisel=.006)

# ---------------------------------------------------------------- mástil y rotores
MZ, MY = .42, 2.62
revolucion(c, V(0, 1.98, MZ), Y, [(.26, 0), (.25, .08), (.17, .20), (.10, .26), (0, .26)], "pintura", 20)
tubo(c, V(0, 2.1, MZ), V(0, MY - .06, MZ), .038, "metal", 12)
for a in (0, 120, 240):
    dr = V(math.cos(math.radians(a)), 0, math.sin(math.radians(a))); tubo(c, V(0, 2.22, MZ) + dr * .11, V(0, 2.42, MZ) + dr * .13, .009, "metal_osc", 6)
disco(c, V(0, 2.42, MZ), Y, .15, .022, "metal_osc", 20, bisel=.005)
r = pieza("rotor", (0, MY, MZ))
revolucion(r, V(0, MY, MZ), Y, [(.045, -.10), (.075, -.07), (.075, .05), (.05, .09), (0, .10)], "metal_osc", 16)
for i in range(3):
    a = math.radians(90 + 120 * i); dr, tr = V(math.cos(a), 0, math.sin(a)), V(-math.sin(a), 0, math.cos(a)); o = V(0, MY, MZ)
    caja(r, o + dr * .19, (.14, .028, .045), "metal", .008, (dr, Y, dr.cross(Y))); tubo(r, o + dr * .27 - Y * .05, o + dr * .27 + Y * .05, .024, "cromo", 10)
    tubo(r, o + dr * .16 + tr * .07 - Y * .20, o + dr * .20 + tr * .07, .008, "metal", 6)
    secs = []
    for t in range(13):                                                     # pala: perfil de ala, algo caída en la punta
        q = t / 12; l = .33 + 3.55 * q; cae = -.13 * q * q; ch = .095 if t else .05
        ce = o + dr * l + Y * cae
        secs.append([ce + tr * ch * u + Y * (w * .016 - u * .012) for u, w in ((1, 0), (.7, .8), (.2, 1.1), (-.4, .7), (-1, .05), (-.4, -.5), (.2, -.8), (.7, -.7))])
    v0, f0 = r.marca(); loft(r, secs, "metal_osc")
    for j in range(f0, len(r.f)):
        d = (sum((r.v[x] for x in r.f[j]), Vector()) / len(r.f[j]) - o); d.y = 0
        if d.length > 3.6: r.m[j] = AMAR                                    # puntas amarillas
# deriva y rotor de cola
def aleta(pz, pts, g, mat):  # polígono en (z, y)
    extruir(pz, [(z, y) for z, y in pts], V(0, 0, 0), Z, Y, g, mat, .012)
aleta(c, [(4.55, 1.84), (5.05, 1.80), (5.62, 2.55), (5.50, 2.66), (5.22, 2.60)], .075, "pintura")
aleta(c, [(4.70, 1.80), (5.05, 1.80), (5.12, 1.36), (4.98, 1.32)], .05, "pintura2")
barrido(c, codos([V(0, 1.45, 4.98), V(0, 1.16, 5.02), V(0, 1.10, 5.3)], .12), .016, "metal", 8)       # patín de cola
for l in (-1, 1):
    extruir(c, [(0, 4.10), (.62, 4.22), (.62, 4.46), (0, 4.50)], V(l * .06 if l > 0 else -.68, 1.79, 0), X, Z, .035, "pintura", .010) if l > 0 else extruir(c, [(0, 4.22), (.62, 4.10), (.62, 4.50), (0, 4.46)], V(-.68, 1.79, 0), X, Z, .035, "pintura", .010)
TC = V(.17, 2.50, 5.42)
tubo(c, V(0, 2.50, 5.42), TC, .035, "metal_osc", 10)
rc = pieza("rotor_cola", TC)
disco(rc, TC + X * .02, X, .06, .07, "metal", 14, bisel=.01)
for i in range(3):
    a = math.radians(90 + 120 * i); dr = V(0, math.sin(a), math.cos(a)); tr = V(0, math.cos(a), -math.sin(a))
    for (l0, l1, m) in ((.05, .52, "metal_osc"), (.52, .62, ROJO)):
        loft(rc, [[TC + X * .03 + dr * l + tr * .05 * u + X * (w * .010 + u * .012) for u, w in ((1, 0), (.2, 1), (-1, 0), (.2, -1))] for l in (l0, l1)], m)

# ---------------------------------------------------------------- patines
for l in (-1, 1):
    x = l * .98
    barrido(c, bezier3(V(x, .34, -1.75), V(x, .10, -1.66), V(x, .045, -1.52), V(x, .045, -1.25), 8) + [V(x, .045, 1.25), V(x, .06, 1.42)], .040, "metal", 10)
    tubo(c, V(x, .012, -1.1), V(x, .012, 1.1), .018, "metal_osc", 6)
    for z in (-.85, .72): caja(c, V(x, .06, z), (.052, .05, .07), "metal_osc", .012)
    caja(c, V(l * .90, .40, -.32), (.13, .014, .20), "metal", .006)          # estribo
    for z in (-.46, -.18): tubo(c, V(l * .80, .41, z), V(l * .62, .60, z), .013, "metal", 6)
for z in (-.85, .72):
    y = piel(z, 1).y + .03; barrido(c, bezier3(V(-.98, .07, z), V(-.80, y - .05, z), V(-.55, y, z), V(0, y, z), 9) + bezier3(V(0, y, z), V(.55, y, z), V(.80, y - .05, z), V(.98, .07, z), 9)[1:], .036, "pintura2", 10)

# ---------------------------------------------------------------- cajón de carga en la trompa
CC, CMx, CMy, CMz = V(0, .40, -1.86), .34, .15, .22
for t in range(3):
    y = CC.y - CMy + .05 + .10 * t
    for s in (-1, 1):
        caja(c, V(0, y, CC.z + s * CMz), (CMx, .045, .012), "madera", .005); caja(c, V(s * CMx, y, CC.z), (.012, .045, CMz), "madera", .005)
caja(c, CC - Y * CMy, (CMx, .010, CMz), "madera", .004)
for s in (-1, 1):
    for q in (-1, 1): caja(c, V(s * (CMx + .004), CC.y, CC.z + q * (CMz + .004)), (.022, CMy + .005, .022), "metal_osc", .004)
    tubo(c, V(s * .26, .30, CC.z + CMz), V(s * .30, .60, -1.12), .018, "metal_osc", 8); tubo(c, V(s * .26, .52, CC.z + CMz), piel(-1.62, s * .8), .016, "metal_osc", 8)
b = pieza("baul", V(0, CC.y + CMy + .014, CC.z - CMz))
for t in range(4): caja(b, V(0, CC.y + CMy + .012, CC.z - CMz + .055 + .11 * t), (CMx + .02, .011, .052), "madera", .004)
for s in (-1, 1): caja(b, V(s * .24, CC.y + CMy + .027, CC.z), (.022, .005, CMz + .01), "metal_osc", .002)
mallar_texto(c, "TOTALLY LEGAL", V(0, CC.y, CC.z - CMz - .013), -X, Y, .062, ROJO, .002, ancho_max=.52)

# ---------------------------------------------------------------- luces
lu = pieza("luces")
for l, n in ((-1, "i"), (1, "d")):
    f = V(l * .47, .60, -1.38); P.faro_redondo(c, f, (0, -.12, -1), .085, "cromo", .07, lu); tubo(c, f + Z * .06, piel(-1.2, l * .78), .02, "metal_osc", 8)
    marca("faro_" + n, f - Z * .03, (0, -.12, -1))
bola(lu, piel(2.2, 0) + Y * .03, .045, "sirena_roja", 10, 6); bola(lu, V(0, 2.62, 5.60), .03, "luz_trasera", 8, 5)

# ---------------------------------------------------------------- cabina
yp = .60
zp = [-1.50 + .1 * i for i in range(21)]                                       # piso con la forma de la panza
an = lambda z: aw(z) * max(0, 1 - ((cy(z) - yp) / ah(z)) ** 2.35) ** (1 / 2.35) - .035 if cy(z) - yp < ah(z) else .02
q = [[it.vert(V(l * max(.02, an(z)), yp + .018, z)) for l in (-1, 1)] for z in zp]
for i in range(20): it.cara([q[i][0], q[i + 1][0], q[i + 1][1], q[i][1]], "alfombra")
for t in range(9): caja(it, V(0, yp + .02, -1.28 + .1 * t), (.52, .004, .012), "metal", .002, pasos=1)
mamparo(it, .50, "tela2", -1)
HI, HD = V(-.35, 1.0, -.12), V(.35, 1.0, -.12)
for h in (HI, HD): P.asiento(it, h, .48, "cuero", respaldo=.62, inclinado=10, cabeza=False, altura_base=.13)
# tablero: un pedestal en el medio, bajo, para ver el suelo
caja(it, V(0, .84, -1.12), (.13, .24, .15), "metal_osc", .02)
nor, arr = V(0, .30, 1).normalized(), V(0, 1, -.30).normalized()
pan = V(0, 1.19, -1.12); caja(it, pan, (.33, .135, .045), "metal_osc", .02, (X, arr, nor)); caja(it, pan + arr * .15 - nor * .0, (.35, .012, .085), "plastico", .006, (X, arr, nor))
for i, (x, y, rr, va) in enumerate(((-.235, .045, .062, .7), (-.085, .045, .062, .35), (.085, .045, .062, .5), (.235, .045, .062, .2), (-.25, -.075, .038, .6), (-.15, -.075, .038, .3), (.15, -.075, .038, .8), (.25, -.075, .038, .1))):
    P.reloj(it, pan + nor * .047 + X * x + arr * y, nor, arr, rr, va)
for x in (-.05, 0, .05): caja(it, pan + nor * .055 + X * x - arr * .08, (.009, .018, .012), ROJO if x == 0 else "cromo", .003, (X, arr, nor))
tubo(it, pan + arr * .16 + nor * .02, pan + arr * .24 + nor * .02, .012, "metal", 8)       # la brújula
bola(it, pan + arr * .27 + nor * .02, .038, "interior_negro", 12, 7); disco(it, pan + arr * .27 + nor * .056, nor, .028, .004, "relojes", 14)
for h in (HI, HD):                                                                        # pedales
    for s in (-1, 1): tubo(it, V(h.x + s * .11, yp, -.98), V(h.x + s * .11, yp + .17, -1.05), .010, "metal", 6); caja(it, V(h.x + s * .11, yp + .17, -1.05), (.045, .055, .010), "metal_osc", .004)
# palanca de mando del piloto (la pieza "volante") y colectivo
bp = V(-.35, yp, -.62); vo = pieza("volante", bp)
barrido(vo, codos([bp, bp + V(0, .22, -.10), bp + V(0, .52, -.02)], .12), .014, "metal", 8)
g = bp + V(0, .58, -.005); caja(vo, g, (.021, .070, .025), "plastico", .015); caja(vo, g + V(0, .074, -.008), (.024, .016, .028), "plastico", .008); disco(vo, g + V(.008, .092, -.008), Y, .008, .01, ROJO, 8)
co = V(-.64, yp, -.02); tubo(it, co, co + V(.02, .28, -.42), .015, "metal", 8); tubo(it, co + V(.02, .28, -.42), co + V(.025, .34, -.52), .023, "goma", 10)
mallar_texto(it, "NO SMOKING (UNLESS NERVOUS)", V(0, 1.19, -1.12) + arr * .115 + nor * .047, X, arr, .016, "relojes", .001, ancho_max=.5)

# ---------------------------------------------------------------- letreros
def estrella(pz, ce, ex, ey, rad, mat):
    extruir(pz, [((rad if i % 2 == 0 else rad * .39) * math.sin(math.pi * i / 5), (rad if i % 2 == 0 else rad * .39) * math.cos(math.pi * i / 5)) for i in range(10)], ce, ex, ey, .006, mat)
for l in (-1, 1):
    z = 3.0; e = piel(z, l * .5); inc = V(piel(3.6, l * .5).x - piel(2.4, l * .5).x, piel(3.6, l * .5).y - piel(2.4, l * .5).y, 1.2).normalized()
    ea = -inc * l if l > 0 else inc
    mallar_texto(c, "PEOPLE'S AIR TAXI", e + X * l * .010 + Y * .03, ea, Y, .115, "pintura2", .004, ancho_max=1.5)
    estrella(c, V(l * .040, 2.24, 5.20), V(0, 0, -l), Y, .15, ROJO)
    mallar_texto(c, "02", piel(1.62, l * .47) + V(l * .03, .02, 0), V(.5 * l * l * -1 if l > 0 else -.5, 0, -l).normalized() if l > 0 else V(.5, 0, 1).normalized(), Y, .17, "pintura2", .02)
P.antena(c, piel(2.5, 0), .6, .3)

# ---------------------------------------------------------------- marcas
for n, h in (("1", HI), ("2", HD)): marca("asiento_" + n, h); marca("asiento_%s_pie" % n, V(h.x, yp + .03, -.92))
marca("mano_d", g + V(.0, 0, .0)); marca("mano_i", co + V(.022, .31, -.47))
marca("tanque", tq, (1, 0, 0)); marca("humo_motor", V(0, 1.95, 1.0), (0, 1, 0)); marca("escape", piel(1.12, .6) + V(.15, -.05, .36), (0, 0, 1))
marca("trepar_1", V(-.95, .5, -.3), (1, 0, 0)); marca("trepar_2", V(.95, .5, -.3), (-1, 0, 0)); marca("trepar_3", V(-.9, .5, .7), (1, 0, 0)); marca("trepar_4", V(.9, .5, .7), (-1, 0, 0))
terminar("helicoptero")
