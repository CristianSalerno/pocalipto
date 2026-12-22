"""12 · El auto del pancho: autito de reparto redondito con una salchicha gigante arriba que se pone mostaza a sí misma."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tontos import *
import taller; taller.pasarruedas = pasarruedas                      # los pasarruedas míos no asoman por debajo
empezar(); tono("pintura", "d3281e"); tono("pintura2", "b5401f")
CR, AM = color("fbf3dc"), color("f7c21a"); PAN, MIGA, TOSTADO = color("dc9a48"), color("f8e2ae"), color("b06a28"); NEGRO = "interior_negro"
redondo = lambda x, y, r, n=22: [(x + r * math.cos(2 * math.pi * i / n), y + r * math.sin(2 * math.pi * i / n)) for i in range(n)]
R = auto(dict(
    cuerpo=dict(zf=-1.80, zr=1.72, ancho=.80, hombro=[(-1.80, .74), (-1.5, .86), (-.95, .94), (0, .95), (1.72, .95)], bajo=[(-1.80, .24), (1.72, .26)],
        perfil=[(0, .06), (.12, .02), (.5, 0), (.78, .012), (.92, .03), (1, .05)], frente=[(0, .06), (.25, .0), (.5, .01), (1, .16)], cola=[(0, .08), (.3, 0), (.6, .02), (1, .06)],
        ruedas=[(-1.14, .30, .35), (1.12, .30, .35)], aleta=.03, corona=.06, rf=(.46, .42), rr=(.34, .28), comba_f=.12),
    cabina=dict(z_parabrisas=(-.92, -.36), z_luneta=(1.64, 1.42), y_bajo=.90, techo=[(-.36, 1.47), (.3, 1.51), (1.42, 1.48)], ancho=(.73, .60), n=(10, 5, 16)),
    rueda=dict(r=.301, ancho=.16, llanta="clasica", seg=20), trocha=.69,
    puertas=[(-.68, .33), (.33, 1.06)], ventana_fija=(1.04, 1.5),
    capo=(.745, -.95, .60, .66), tapa_cola=(.56, .54, .50, .05), luneta=(.14, .10, .05),
    faros=[(redondo(.56, .66, .115), dict())], traseras=[(redondo(.66, .74, .075, 18), [], dict())],
    parrillas=[(redondear([(-.30, .50), (.30, .50), (.22, .39), (-.22, .39)], .035), dict(tipo="h", n=2, fondo=.04))],
    del_paragolpes=dict(y0=.26, y1=.37, z=-1.50, mat="cromo"), tras_paragolpes=dict(y0=.28, y1=.41, z=1.44, mat="cromo"),
    cadera=(.34, .60, .06), filas=[(.90, 2, "banco")], tablero=dict(tipo="clasico"), espejos="clasico", manijas="cromada", patente="YUM 40", tela="cuero", tela2="cuero", antena=False))
b, p = R.c, R.p

# ---------------------------------------------------------------- portaequipaje cromado
YT = 1.60
for z in (-.18, .52, 1.22):
    barrido(p, codos([V(-.58, 1.44, z), V(-.56, YT - .02, z), V(.56, YT - .02, z), V(.58, 1.44, z)], .06), .018, "cromo", 8)
    for s in (1, -1): caja(p, V(s * .585, 1.445, z), (.02, .03, .05), "goma", .008)
for s in (1, -1): tubo(p, V(s * .40, YT + .005, -.34), V(s * .40, YT + .005, 1.38), .016, "cromo", 8)

# ---------------------------------------------------------------- EL PANCHO (pieza que se suelta; origen en el apoyo)
ZC = .22; h = pieza("salchicha", V(0, YT, ZC), oxido=0)
Y0 = YT + .46                                                      # centro del pan
comba = lambda z: .085 * ((z - ZC) / 1.6) ** 2                      # sonrisa: las puntas suben
RS = .285
def pan(z, L=1.92):
    t = min(1, abs(z - ZC) / L); f = max(.02, (1 - t ** 4.5)) ** .5; c = V(0, Y0 + comba(z), z); A = .60 * f; B = .46 * f; pts = []; m = []
    # medio pan derecho y medio izquierdo, con la canaleta de la salchicha en el medio
    ab = [-52 + 13.0 * i for i in range(0, 12)]                       # de abajo... se arma simétrico
    der = [(A * abs(math.cos(math.radians(a))) ** .85 * (1 if math.cos(math.radians(a)) > 0 else -1), B * math.sin(math.radians(a))) for a in (-90, -72, -54, -36, -18, 0, 18, 36, 52, 66)]
    lab = [(A * .50, B * .97), (A * .46, B * .82)]; can = [(A * .455, B * .45), (A * .36, B * .08), (A * .20, -B * .12), (0, -B * .18)]
    d = der[1:] + lab + can; izq = [(-x, y) for x, y in d[:-1]][::-1]
    todo = [der[0]] + d + izq
    return [c + V(x, y, 0) for x, y in todo]
ts = [-1, -.985, -.95, -.89, -.80, -.66, -.45, -.22, 0, .22, .45, .66, .80, .89, .95, .985, 1]
nd = len(pan(0)); mt = [PAN] * nd
for i in range(nd):
    k = min(i, nd - 1 - i); mt[i] = TOSTADO if k in (6, 7) else (MIGA if k >= 10 else PAN)
orientar_antes = len(h.f) if hasattr(h, "f") else 0
loft(h, [pan(ZC + 1.92 * t) for t in ts], PAN, mats=mt)
# salchicha: más larga que el pan, con nuditos en las puntas
ej = lambda z: V(0, Y0 + .13 + comba(max(ZC - 1.95, min(ZC + 1.95, z))) * 1.6, z)
zs = [-2.42, -2.40, -2.34, -2.24, -2.08, -1.85, -1.5, -1.1, -.6, -.1, .4, .9, 1.3, 1.65, 1.88, 2.04, 2.14, 2.20, 2.22]
rs = [.05, .115, .20, .27, .315, .325, .31, .295, .288, .285, .285, .288, .295, .305, .30, .26, .19, .11, .05]
barrido(h, [ej(ZC + z) for z in zs], rs, "pintura2", 20)
q = ej(ZC + 2.22); revolucion(h, q - V(0, 0, .02), V(0, .25, 1).normalized(), [(.05, 0), (.032, .03), (.05, .07), (.085, .12), (.08, .135), (0, .11)], "pintura2", 12)
# marcas de la parrilla
for z in (-1.25, -.85, -.45, -.05, .35, .75, 1.15, 1.5):
    c = ej(ZC + z); r0 = .291 if z > -1 else .306
    for s in (1, -1): barrido(h, [c + V(math.sin(a) * r0 * s, math.cos(a) * r0, (a - .8) * .22) for a in (.55, .8, 1.05, 1.3)], .012, color("4a1a0c"), 5)
# mostaza en zigzag, con gotas que chorrean por el pan
moz = []
for i in range(77):
    z = -1.72 + 3.55 * i / 76; a = math.sin(i / 76 * math.pi * 15) * .62; c = ej(ZC + z); r0 = .315 if z < -1.3 else .300; moz.append(c + V(math.sin(a) * (r0 + .02), math.cos(a) * (r0 + .02), 0))
barrido(h, moz, [.02] + [.046] * 75 + [.02], AM, 6)
for z, s, l in ((-.72, 1, .34), (1.25, -1, .42), (1.18, 1, .28), (-.75, -1, .30)):
    zz = ZC + z; c = V(0, Y0 + comba(zz), zz); pts = [c + V(s * .25, .455, 0), c + V(s * .36, .435, 0)]
    for k in range(1, 6): a = math.radians(66 - 66 * k / 5 * l / .3 * .8); pts.append(c + V(s * (.60 * math.cos(a) ** .85 if math.cos(a) > 0 else 0) + s * .012, .46 * math.sin(a), 0))
    barrido(h, pts, [.03, .042, .04, .034, .032, .040, .050], AM, 8)
# --- la cara
F = lambda x, y, d=0: V(x, y, 0) + ej(ZC - 2.24)                  # centro de la cara
cc = ej(ZC - 2.12)
for s in (1, -1):
    o = cc + V(s * .135, .20, -.17); bola(h, o, .135, CR, 15, 9, (1, 1.18, .9)); d = V(-s * .35, .10 if s > 0 else -.25, -1).normalized()
    pu = o + V(d.x * .135, d.y * .16, d.z * .118); disco(h, pu, d, .056, .02, NEGRO, 16, bisel=.006); bola(h, pu + d * .012 + V(.018, .022, 0), .015, CR, 6, 4)
    barrido(h, [o + V(k * .11, .19 + (.035 if s > 0 else 0) + (-.03 * k * k) + s * k * .03, -.03) for k in (-1, -.5, 0, .5, 1)], [.012, .024, .028, .024, .012], color("4a1a0c"), 7)       # cejas
def en_cara(x, y):                                                 # proyecta al frente redondo de la salchicha
    r = min(.31, math.hypot(x, y)); t = [(.0, -2.425), (.115, -2.40), (.20, -2.34), (.27, -2.24), (.315, -2.08)]
    for (r0, z0), (r1, z1) in zip(t, t[1:]):
        if r <= r1: z = z0 + (z1 - z0) * (r - r0) / (r1 - r0); break
    return ej(ZC + z) + V(x, y, -.004)
def parche(pol, mat, sale):                                        # figura (x, y) apoyada en la cara, en abanico de anillos
    cx, cy = sum(x for x, _ in pol) / len(pol), sum(y for _, y in pol) / len(pol); an = []
    for f in (1, .66, .33): an.append([h.vert(en_cara(cx + (x - cx) * f, cy + (y - cy) * f) + V(0, 0, -sale)) for x, y in pol])
    ce = h.vert(en_cara(cx, cy) + V(0, 0, -sale)); n = len(pol); s = area(pol) > 0
    for a, c in zip(an, an[1:]):
        for i in range(n): j = (i + 1) % n; q = [a[i], a[j], c[j], c[i]]; h.cara(q[::-1] if s else q, mat)
    for i in range(n): j = (i + 1) % n; q = [an[-1][i], an[-1][j], ce]; h.cara(q[::-1] if s else q, mat)
BY = -.02
sup = [(-.225 + .45 * i / 12, BY - .045 * (1 - ((i - 6) / 6) ** 2)) for i in range(13)]; inf = [(.225 - .45 * i / 12, BY - .21 * (1 - ((i - 6) / 6) ** 2) ** .8) for i in range(1, 12)]
parche(sup + inf, NEGRO, .014)
parche([(-.155 + .31 * i / 8, BY - .012 - .030 * (1 - ((i - 4) / 4) ** 2)) for i in range(9)] + [(.145 - .29 * i / 8, BY - .040 - .036 * (1 - ((i - 4) / 4) ** 2)) for i in range(9)], CR, .022)
parche([(-.012, BY - .035), (.012, BY - .035), (.012, BY - .09), (-.012, BY - .09)], NEGRO, .026)                       # un diente que falta
LE = color("f0647c"); l0 = en_cara(.05, BY - .13)
loft(h, [superelipse(l0 + V(.0 + k * .02, -.02 - .20 * k - .05 * k * k, .03 - .085 * math.sin(k * 2.4) - .0), X, V(0, .25 + .2 * k, -1).normalized(), w, .020, 2, 10) for k, w in ((0, .062), (.3, .070), (.6, .074), (.85, .062), (1, .03))], LE)     # la lengua
for s in (1, -1): parche([(s * .262 + .034 * math.cos(a), BY + .015 + .026 * math.sin(a)) for a in [2 * math.pi * i / 12 for i in range(12)]], color("e8705a"), .010)  # cachetes
# --- brazos de dibujito con guantes
def guante(m, dd, pu, puno=False):
    """mano gorda: m = muñeca, dd = hacia dónde sigue el brazo, pu = lado del pulgar."""
    dd = dd.normalized(); pu = (pu - dd * pu.dot(dd)).normalized(); w = dd.cross(pu)
    revolucion(h, m, dd, [(.03, -.03), (.075, -.03), (.082, -.01), (.075, .015), (.05, .02)], CR, 14); pa = m + dd * .10
    bola(h, pa, .088, CR, 14, 10, (1, 1, 1))
    return pa, dd, pu, w
def brazo(p0, p1, p2, p3): q = bezier3(p0, p1, p2, p3, 14); barrido(h, q, .036, NEGRO, 9); return q[-1], q[-1] - q[-2]
zb = ZC - 1.32; yb = Y0 + comba(zb)
# derecho: arriba, con el pomo dado vuelta apretándose mostaza en la cabeza
m, dd = brazo(V(.42, yb + .10, zb), V(1.02, yb + .10, zb), V(.92, yb + .85, zb - .1), V(.44, yb + 1.02, zb - .32))
pa, dd, pu, w = guante(m, dd, V(0, -.3, -1)); bo = pa + dd * .10; ab = V(-.10, -1, -.22).normalized()
revolucion(h, bo - ab * .20, ab, [(0, 0), (.075, 0), (.088, .015), (.088, .08), (.074, .15), (.074, .20), (.088, .27), (.088, .33), (.060, .36), (.060, .39), (.040, .40), (.012, .50), (.009, .50)], AM, 18)
disco(h, bo + ab * .175, ab, .064, .035, "pintura", 16)
for k in range(4): a0 = bo + ab * (-.09 + k * .052); e1 = V(0, 0, -1); barrido(h, [a0 + V(.10, 0, .02), a0 + V(.06, 0, -.095), a0 + V(-.03, 0, -.115), a0 + V(-.085, 0, -.075)], [.034, .031, .029, .024], CR, 8)
barrido(h, [bo + V(.09, .06, .03), bo + V(.03, .07, .10), bo + V(-.06, .05, .095)], [.036, .034, .026], CR, 8)
pico = bo + ab * .30; cae = ej(ZC - 1.80) + V(0, .32, 0); barrido(h, bezier3(pico, pico + ab * .15, cae + V(.0, .22, -.02), cae, 9), [.010, .013, .016, .017, .018, .018, .019, .022, .028, .05], AM, 8)
bola(h, cae + V(0, .005, 0), .10, AM, 12, 6, (1, .4, 1.1))
# izquierdo: pulgar para arriba, tan contento
m, dd = brazo(V(-.42, yb + .06, zb), V(-1.0, yb - .10, zb + .05), V(-1.12, yb + .25, zb - .15), V(-.93, yb + .40, zb - .46))
pa, dd, pu, w = guante(m, V(.15, .25, -1), Y)
for k in range(4): a0 = pa + Y * (.055 - k * .044) + V(0, 0, -.02); barrido(h, [a0 + V(-.085, 0, .02), a0 + V(-.075, 0, -.075), a0 + V(.02, 0, -.095), a0 + V(.085, 0, -.055), a0 + V(.07, 0, -.01)], [.026, .029, .029, .027, .022], CR, 8)
barrido(h, [pa + V(-.02, .03, .0), pa + V(-.025, .12, .0), pa + V(-.015, .19, .02), pa + V(-.01, .225, .03)], [.036, .034, .036, .02], CR, 9)
# --- cartel en el pan, de los dos lados
for s in (1, -1):
    lado = -Z * s; n = X * s
    c = V(s * .612, Y0 + .03, .52)
    for d, a, mm in ((.004, 1.06, CR), (.010, 1, "pintura")): mallar_texto(h, "MYSTERY DOGS", c + n * d, lado, Y, .24 * a, mm, .002 if d > .005 else .001, ancho_max=1.24 * a)
    c = V(s * .545, Y0 - .24, .52); t2 = V(s * .5, .87, 0).normalized(); mallar_texto(h, "NOW WITH 40% MEAT!", c + n * .03, lado, t2, .10, color("7a1d10"), .002, ancho_max=1.15)
# correas que lo atan (se van con el pancho)
for z in (-.18, 1.22):
    c = V(0, Y0 + comba(z), z); f = 1.0
    barrido(h, [c + V(s_x, s_y, 0) for s_x, s_y in ((-.44, -.44), (-.60, -.18), (-.615, .05), (-.55, .28), (-.36, .46), (-.30, .42), (-.17, .435), (0, .46), (.17, .435), (.30, .42), (.36, .46), (.55, .28), (.615, .05), (.60, -.18), (.44, -.44))], .035, color("2b4f9e"), 5, ovalo=(1, .22), giro_ref=Z)

# tapas de adentro, entre la puerta y el tablero (si no, se ve la calle)
for s in (1, -1): barra(R.i, V(s * .715, .60, -.77), (.008, .27, .125), "plastico"); barra(R.i, V(s * .69, .325, .03), (.05, .03, .69), "plastico")
# ---------------------------------------------------------------- dibujos del auto
for s, l in ((1, "d"), (-1, "i")):
    q, n = b.punto_costado(-.18, .60, s); mallar_texto(R.puertas["1" + l], "HOT!", q + n * .006, -Z * s, Y, .19, AM, .002)
    q, n = b.punto_costado(.68, .62, s); mallar_texto(R.puertas["2" + l], "(ISH)", q + n * .006, -Z * s, Y, .10, CR, .002)
if R.baul: q, n = b.punto_frente(0, .84, True); mallar_texto(R.baul, "HONK IF HUNGRY", q + n * .008, X, V(0, 1, 0), .10, AM, .002, ancho_max=.85)
# megáfono en el portaequipaje
o = V(.44, YT + .06, -.36); revolucion(p, o, V(0, .05, -1), [(.0, -.16), (.035, -.16), (.035, -.10), (.022, -.09), (.03, 0), (.06, .10), (.115, .17), (.118, .175), (.108, .17), (.05, .09), (.0, .02)], "cromo", 18)
for q in PIEZAS.values(): q.oxido = min(q.oxido, .16)
fin("salchicha")
