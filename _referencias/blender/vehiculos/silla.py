"""10 · Silla de ruedas eléctrica tuneada: ROLLIN' THUNDER, número 13. Joystick en el apoyabrazos derecho."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from dosruedas import *
empezar()
R, rc = .175, .098; zt, zd = .16, -.36; xt, xd = .272, .235
p = pieza("carroceria", (0, 0, 0), oxido=.05)
PT, ROJO, AMA, CREMA = "pintura", color("d8401c"), color("f4b820"), color("f0e6cc")

# --- ruedas: atrás de tracción, adelante locas (horquilla giratoria aparte)
for s, a, b in ((-1, "rueda_ti", "rueda_di"), (1, "rueda_td", "rueda_dd")):
    w = rueda_fina(a, (s * xt, R, zt), R, .085, None, "liso", "fundida", 5, mat="aluminio", R=.108, seg=24)
    disco(w, V(s * (xt + .036), R, zt), X, .034, .010, PT, 16, bisel=.003)
    h = pieza("horquilla_i" if s < 0 else "horquilla_d", (s * xd, .245, zd - .035))
    tubo(h, V(s * xd, .215, zd - .035), V(s * xd, .275, zd - .035), .014, "metal", 12); disco(h, V(s * xd, .278, zd - .035), Y, .020, .008, "cromo", 14, bisel=.002)
    caja(h, V(s * xd, .213, zd - .025), (.036, .007, .026), "metal_osc", .004)
    for e in (-1, 1): barrido(h, [V(s * xd + e * .034, .212, zd - .028), V(s * xd + e * .034, .16, zd - .012), V(s * xd + e * .034, rc, zd)], [.010, .009, .008], "metal_osc", 8, ovalo=(.5, 1.5), giro_ref=X); tornillo(h, V(s * xd + e * .037, rc, zd), X * e, .009)
    rueda_fina(b, (s * xd, rc, zd), rc, .046, h.nombre, "liso", "fundida", 5, mat="aluminio", R=.060, seg=18)
    # brazo al chasis y guardabarros pintado
    barrido(p, codos([V(s * .15, .225, -.20), V(s * .19, .245, -.30), V(s * xd, .245, zd - .035)], .04), .016, PT, 10); tubo(p, V(s * xd, .222, zd - .035), V(s * xd, .268, zd - .035), .021, PT, 14)
    guardabarros(p, V(s * xt, R, zt), R + .014, .100, -80, 62, PT, .014, pasos=11, seg=6)
    tubo(p, V(s * .13, R, zt), V(s * (xt - .045), R, zt), .020, "metal_osc", 12); tubo(p, V(s * .16, R + .05, zt), V(s * (xt - .02), R + .195, zt), .010, "metal_osc", 8)

# --- cuerpo: tapa de motor y baterías con llamas
d0 = p.marca()
cu = forma(p, [(-.27, .245, .130, .045, .070, 3), (-.24, .245, .165, .070, .105, 3.4), (-.05, .250, .185, .100, .140, 4), (.18, .255, .185, .105, .140, 4), (.31, .260, .170, .090, .105, 3.4), (.34, .262, .130, .060, .065, 3)], PT, 22, 24)
fl = [(-.262, .195), (-.20, .172), (-.09, .166), (-.02, .150), (-.055, .186), (-.10, .198), (-.02, .206), (.035, .232), (-.05, .230), (-.115, .238), (-.045, .254), (-.005, .290), (-.075, .276), (-.14, .284), (-.10, .312), (-.18, .302), (-.262, .275)]
fl = [(z, y) for z, y in fl]
calco(p, cu, redondear(fl, .004, 2), AMA, sale=.0012); calco(p, cu, redondear(agrandar(fl, -.008), .003, 2), ROJO, sale=.0024)
for s in (-1, 1): texto_en(p, cu, "OUTTA MY WAY", V(s * .19, .150, .10), Z * -s, Y, .026, CREMA, ancho_max=.20)
extruir(p, rect(-.12, -.035, .12, .035, .01), V(0, .285, .334), X, Y, .010, "metal_osc", .002)
for i in range(6): caja(p, V(-.085 + .034 * i, .285, .341), (.010, .022, .004), "interior_negro", .001, pasos=1)

# --- caños de escape de mentira (es eléctrica): dos por lado, abiertos arriba
for s in (-1, 1):
    for k in (0, 1):
        x = s * (.205 + .0 * k); pts = suave([V(s * .15, .265 + .035 * k, -.10 + .05 * k), V(s * .222, .285 + .035 * k, -.06 + .05 * k), V(s * .236, .345 + .02 * k, .06 + .04 * k), V(s * .250, .400 + .03 * k, .24), V(s * .262, .490 + .06 * k, .42), V(s * .268, .555 + .075 * k, .475)], 4)
        barrido(p, pts, .0165, "cromo", 8); e = (pts[-1] - pts[-2]).normalized(); revolucion(p, pts[-1] - e * .03, e, [(.016, 0), (.023, .006), (.024, .05), (.021, .052), (.018, .035), (0, .02)], "cromo", 14, mats=["cromo"] * 3 + ["interior_negro"] * 2)

# --- butaca de carreras
tubo(p, V(0, .33, .02), V(0, .47, .02), .042, "metal_osc", 14); caja(p, V(0, .465, .02), (.17, .010, .16), "metal_osc", .005)
sy = .505
cojin(p, V(0, sy, -.01), (X, Y, Z), (.225, .034, .225), "cuero", 5, 26, 8, laterales=.35)
barrido(p, [V(x, sy - .004, -.236) for x in (-.19, 0, .19)], .006, ROJO, 6)
ua = math.radians(12); ar = V(0, math.cos(ua), math.sin(ua)); fr = V(0, math.sin(ua), -math.cos(ua)); b0 = V(0, .545, .185)
def E(d, x=0, f=0): return b0 + ar * d + X * x + fr * f
esp = [(0, .19), (.10, .215), (.28, .222), (.40, .19), (.47, .125), (.58, .115), (.64, .085)]
def casco(f, m): return redondear([(w * m, d) for d, w in esp] + [(-w * m, d) for d, w in esp[::-1]], .03, 3)
extruir(p, casco(0, 1.0), E(0, 0, -.040), X, ar, .030, PT, .010)
cojin(p, E(.20), (X, fr, ar), (.200, .038, .20), "cuero", 5, 26, 8, laterales=.75); cojin(p, E(.525, 0, .004), (X, fr, ar), (.105, .034, .068), "cuero", 0, 20, 6)
q = E(.525, 0, .0405); d = len(p.v); pintado(p, "BOSS", q, -X, ar, .040, AMA, ancho_max=.15)
sp = Superficie([Vector(v) for v in p.v[:d]], list(p.f[:len([f for f in p.f if max(f) < d])])); pegar(p, d, sp, q, fr, .002)
n = -fr                                                                             # espalda: nombre y número
pintado(p, "ROLLIN'", E(.355, 0, -.0565), X, ar, .068, AMA, ancho_max=.31); pintado(p, "THUNDER", E(.268, 0, -.0565), X, ar, .078, CREMA, ancho_max=.36)
disco(p, E(.135, 0, -.056), n, .072, .004, CREMA, 28); pintado(p, "13", E(.135, 0, -.0595), X, ar, .085, "interior_negro", fuente="RussoOne-Regular.ttf")
for s in (-1, 1): barrido(p, codos([E(-.10, s * .12, -.06), E(-.04, s * .12, -.065), E(.10, s * .15, -.062)], .03), .014, "metal_osc", 8); tubo(p, V(s * .12, .30, .26), E(-.10, s * .12, -.06), .014, "metal_osc", 8)
# manijas para empujar + alerón
for s in (-1, 1): a = E(.44, s * .15, -.05); barrido(p, codos([E(.36, s * .16, -.045), E(.44, s * .16, -.055), E(.45, s * .16, -.17)], .03), .010, "metal", 8); puno(p, E(.447, s * .16, -.09), E(.45, s * .16, -.185), .0145, "goma", 6, False, 10)
ye = E(.60, 0, -.13)
for s in (-1, 1): extruir(p, redondear([(-.05, -.03), (.05, -.02), (.04, .055), (-.005, .055)], .01), E(.535, s * .10, -.085), n, ar, .008, "metal_osc", .002)
loft(p, [[V(x, ye.y + (a.y * .5 + .010 * a.x) , ye.z + .02 + a.x * .066) for a in superelipse((0, 0, 0), X, Y, 1, .024, 2.2, 14)] for x in (-.30, 0, .30)], ROJO)
for s in (-1, 1): extruir(p, redondear([(-.075, -.045), (.075, -.035), (.085, .045), (-.045, .035)], .015), V(s * .303, ye.y + .005, ye.z + .025), Z, Y, .007, PT, .002)

# --- apoyabrazos
for s in (-1, 1):
    barrido(p, codos([V(s * .20, .47, .10), V(s * .285, .47, .10), V(s * .288, .690, .10), V(s * .288, .700, -.16)], .035), .013, "metal", 9)
    caja(p, V(s * .288, .722, -.030), (.034, .014, .165), "cuero", .012); tubo(p, V(s * .288, .70, -.10), V(s * .24, .47, -.10), .011, "metal", 8); tubo(p, V(s * .24, .47, -.10), V(s * .16, .467, -.10), .011, "metal", 8)
    pol = redondear([(.095, .50), (.095, .665), (-.135, .665), (-.17, .60), (-.12, .50)], .03); extruir(p, pol, V(s * .272, 0, 0), Z, Y, .006, PT, .002)
    d = len(p.v); pintado(p, "13", V(s * .2760, .583, -.025), Z * -s, Y, .095, AMA, fuente="RussoOne-Regular.ttf")
# consola del joystick: carcasa, pantalla, botones
c = V(.288, .738, -.262); nn = V(0, .94, .342).normalized(); uu = V(0, .342, -.94).normalized()
def C(x, f, h=0): return c + X * x + uu * f + nn * h
tubo(p, V(.288, .700, -.16), V(.288, .712, -.27), .013, "metal", 9)
loft(p, [superelipse(C(0, 0, h), X, uu, .056 * k, .088 * k, 3.6, 24) for h, k in ((-.040, .6), (-.032, .9), (-.006, 1), (.004, 1), (.010, .94))], "plastico")
pantalla(p, C(0, .046, .010), nn, uu, .044, .030, "7", 5, 4)
extruir(p, circulo(0, 0, .034, 20), C(-.010, -.030, .010), X, uu, .004, "metal_osc", .001)
for i, (m_, t) in enumerate(((color("d02818"), .0075), (color("f0c020"), .006), (color("3890d8"), .006))): revolucion(p, C(.040, -.006 - .021 * i, .010), nn, [(t, 0), (t, .004), (t * .8, .006), (0, .006)], m_, 12)
jo = C(-.010, -.030, .012); j = pieza("joystick", jo, arriba=nn)
revolucion(j, jo, nn, [(.027, 0), (.025, .006), (.019, .009), (.021, .013), (.014, .017), (.016, .021), (.009, .026), (.007, .05), (0, .05)], "goma", 18)
bola(j, jo + nn * .068, .0235, "interior_negro", 16, 10); d = len(j.v); q = jo + nn * .0905
disco(j, jo + nn * .0895, nn, .0125, .004, CREMA, 18); pintado(j, "8", jo + nn * .0920, X, uu, .017, "interior_negro", fuente="RussoOne-Regular.ttf")
cable(p, [C(0, -.085, -.02), V(.30, .665, -.13), V(.255, .56, .02), V(.16, .40, .08)], .0045)
# lado izquierdo: posavasos con gaseosa y bocina
pv = V(-.288, .700, -.235); tubo(p, V(-.288, .700, -.16), pv + V(0, 0, .035), .012, "metal", 9)
revolucion(p, pv, Y, [(0, -.045), (.030, -.045), (.036, .02), (.040, .022), (.040, .028), (.034, .028), (.032, -.03), (0, -.03)], "plastico", 18)
revolucion(p, pv, Y, [(0, -.028), (.028, -.028), (.0325, .062), (.0345, .064), (.0345, .070), (.028, .074), (0, .074)], color("e03828"), 18, mats=[color("e03828")] * 3 + [CREMA] * 3); d, f0 = len(p.v), len(p.f)
barrido(p, [pv + V(.006, .07, 0), pv + V(.008, .115, .004), pv + V(.012, .128, .024)], .0032, CREMA, 7)

# --- apoyapiés y frente
for s in (-1, 1):
    barrido(p, codos([V(s * .10, .27, -.25), V(s * .125, .33, -.40), V(s * .125, .30, -.47), V(s * .11, .115, -.545)], .05), .014, "metal", 9)
    pol = redondear([(-.082, -.10), (.082, -.10), (.082, .06), (.045, .11), (-.05, .11), (-.082, .07)], .025); cc = V(s * .095, .105, -.60); a = V(0, .22, -.975).normalized()
    extruir(p, pol, cc, X, a, .012, "aluminio", .003)
    for i in range(5): caja(p, cc + a * (-.06 + .032 * i) + X.cross(a) * .007, (.058, .003, .006), "goma", .001, (X, X.cross(a), a), 1)
    F = V(s * .068, .335, -.300); faro_redondo(p, F, V(0, -.06, -1), .040, "cromo", .028); tubo(p, F + V(0, -.02, .035), V(s * .07, .27, -.22), .009, "metal_osc", 8)
    caja(p, V(s * .14, .345, .318), (.030, .014, .012), "luz_trasera", .005)
# --- antena con banderín (pieza aparte para que flamee)
a0 = V(-.20, .33, .30); pts = suave([a0, a0 + V(-.01, .5, .03), a0 + V(-.02, .95, .09), a0 + V(-.03, 1.33, .19)], 6); barrido(p, pts, [.0042 - .0022 * i / (len(pts) - 1) for i in range(len(pts))], CREMA, 6); resorte(p, a0 - V(0, .0, 0), a0 + V(-.001, .06, .002), .009, 6, .002, "metal", 7); tubo(p, a0 + V(.05, -.03, 0), a0 + V(-.01, 0, 0), .012, "metal_osc", 8)
top, low = pts[-1], pts[-4]; g = pieza("banderin", top, arriba=(top - low).normalized()); n_ = 9; rows = []
for lado in (1, -1):
    vs = []
    for i in range(n_ + 1):
        t = i / n_; w = .025 * math.sin(t * 8) * t ** .5; h = 1 - t
        A = top.lerp(low, .5) + V(0, 0, 0); up = (top - low) * .5 * h
        vs.append((g.vert(A + up + V(w, -.04 * t, .36 * t)), g.vert(A - up + V(w, -.04 * t, .36 * t))))
    for i in range(n_):
        q = (vs[i][0], vs[i + 1][0], vs[i + 1][1], vs[i][1]); g.cara(q if lado > 0 else q[::-1], ROJO if i % 9 else AMA)
bola(g, top, .008, "cromo", 10, 6)
# tablero de velocidad falsa y dado colgante
for s, o in ((-1, 0), (1, .012)):
    c0 = V(s * .285, ye.y, ye.z + .03); c1 = c0 - Y * (.085 + o); barrido(p, [c0, c1], .0012, CREMA, 4); caja(p, c1 - Y * .018, (.018, .018, .018), CREMA, .004, (V(.9, 0, .43), Y, V(-.43, 0, .9)))
    for e in (V(.9, 0, .43), V(-.43, 0, .9)):
        e = e.normalized()
        for k in (-1, 0, 1): disco(p, c1 - Y * (.018 - .009 * k) + e * .0182 + Y.cross(e) * .009 * k, e, .0033, .001, "interior_negro", 8)

marca("mano_d", jo + nn * .068, (0, 0, -1)); marca("mano_i", (-.288, .738, -.12), (0, 0, -1))
marca("asiento_1", (0, .615, .06)); marca("asiento_1_pie", (0, .125, -.60)); marca("acople", (0, .20, .36), (0, 0, 1)); marca("escape", (.268, .60, .49), (0, .6, .8), (0, 0, 1))
for s, k in ((-1, "faro_i"), (1, "faro_d")): marca(k, (s * .068, .335, -.33))
marca("humo_motor", (0, .30, .35), (0, 1, 0), (0, 0, 1)); marca("tanque", (.19, .25, .02), (1, 0, 0))
marca("trepar_1", (-.75, 0, -.15), (1, 0, 0)); marca("trepar_2", (.75, 0, -.15), (-1, 0, 0)); marca("trepar_3", (0, 0, -1.05), (0, 0, 1)); marca("trepar_4", (0, 0, .85), (0, 0, -1))
listo("silla", (0, 1.235, -.10), (.02, .62, -.60))
