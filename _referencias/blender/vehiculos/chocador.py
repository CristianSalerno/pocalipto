"""10 · Autito chocador de feria, eléctrico, 2 plazas: goma alrededor, sonrisa con dientes, estrellas, lamparitas y poste con chispero."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tontos import *
empezar(); tono("pintura", "c81f3c"); tono("pintura2", "f2b91e")
CR, AZ = color("f4ecd8"), color("1f5fb4")
p = pieza("carroceria", oxido=.05); it = pieza("interior", oxido=.1); lu = pieza("luces")
W, ZF, ZR = .53, -1.0, .98
b = cuerpo(dict(n=(10, 8, 20), niveles=(0, .08, .2, .4, .6, .8, 1), zf=ZF, zr=ZR, ancho=W, hombro=[(-1.0, .56), (-.7, .665), (-.40, .70), (-.12, .60), (.15, .55), (.42, .60), (.70, .77), (.98, .80)], bajo=[(-1, .12), (1, .12)],
    perfil=[(0, .02), (.3, 0), (.6, .008), (1, .03)], frente=[(0, .02), (.3, 0), (.6, .02), (1, .10)], cola=[(0, .02), (.3, 0), (1, .10)], rf=(.44, .46), rr=(.40, .36), comba_f=.05, comba_r=.05, corona=.05, canto=.06,
    bulto=lambda x, z: .035 * math.exp(-(x / .10) ** 2) * (1 if z < -.3 else 0)))
def hueco(m, y0=.3, y1=3):                                   # abertura para la gente: (x, z)
    pol = redondear([(-.44 + m, -.42 + m), (.44 - m, -.42 + m), (.435 - m, .64 - m), (-.435 + m, .64 - m)], [.12 - m, .12 - m, .16 - m, .16 - m], 5); sal = []
    for a, c in zip(pol, pol[1:] + pol[:1]): n = max(1, round(math.dist(a, c) / .09)); sal += [(a[0] + (c[0] - a[0]) * k / n, a[1] + (c[1] - a[1]) * k / n) for k in range(n)]
    return sal
boca = Prisma("y", hueco(0), .4, 3)
gr = Prisma("z", [(x, .385 + .20 * (abs(x) / .33) ** 2 * .55) for x in [-.33 + .66 * i / 14 for i in range(15)]] + [(x, .505 + .02 * (abs(x) / .33) ** 2) for x in [.33 - .66 * i / 14 for i in range(15)]], -3, -.45)
b.panel(p, "pintura", fuera=[boca], espesor=.015)
# --- la sonrisa
calco(p, b, gr, "interior_negro", .003)
for i in range(9):
    x = -.27 + i * .0675; h = .505 - .010
    for arriba in (1, 0):
        y0 = (.505 + .02 * (abs(x) / .33) ** 2) if arriba else (.385 + .11 * (abs(x) / .33) ** 2); y1 = y0 + (-.052 if arriba else .045) * (1 - .45 * abs(x) / .33); dx = .029; xx = x + (0 if arriba else .033)
        if not arriba and i == 8 or (arriba and i == 6): continue                       # le falta uno
        q = [(xx - dx, y0), (xx + dx, y0), (xx, y1)]; q = q if area(q) > 0 else q[::-1]; calco(p, b, Prisma("z", q, -3, -.45), CR, .007)
# --- ojos-faro con cejas
for s, l in ((1, "d"), (-1, "i")):
    c0, n0 = b.punto_arriba(s * .24, -.80); d = V(s * .10, .22, -1).normalized(); c1 = c0 + V(0, .025, -.01)
    revolucion(p, c1, d, [(.05, -.12), (.092, -.05), (.102, 0), (.098, .012), (.088, .012)], "pintura", 24); faro_redondo(lu, c1 + d * .012, d, .086, hondo=.05, lente=pieza("lente_d" + l, c1 + d * .02)); marca("faro_" + l, c1 + d * .03)
    e = Y.cross(d).normalized(); arr = d.cross(e); barrido(p, [c1 - d * (.012 + .03 * abs(k)) + e * k * .085 + arr * (.098 + (.012 if k * s > 0 else -.035) * abs(k)) for k in (-1, -.5, 0, .5, 1)], .016, "interior_negro", 8)
# --- goma alrededor, con filetes cromados
an = lambda m, y: [V(x, y, z) for x, z in contorno(W + m, ZF - m, ZR + m, (.44 + m, .46 + m), (.40 + m, .36 + m), .05, .05, None, (10, 8, 14))]
barrido(p, an(.055, .20), .082, "goma", 12, cerrado=True, ovalo=(1, 1.15), giro_ref=Y)
for y in (.168, .232): barrido(p, an(.139, y), .008, color("3a3d42"), 5, cerrado=True)
barrido(p, an(.004, .355), .011, "cromo", 7, cerrado=True)
barrido(p, an(-.02, .125), .02, "metal_osc", 6, cerrado=True)
v = [p.vert(q) for q in an(-.02, .12)]; p.cara(v[::-1], "interior_negro")
def letrero(txt, s, alto, paso):                             # letra por letra, siguiendo la curva de la goma
    for k, l in enumerate(txt):
        x = (k - (len(txt) - 1) / 2) * paso * s; f = lambda x: max((q.z * s + (w.z - q.z) * s * (x - q.x) / (w.x - q.x) for q, w in zip(an(.1525, .20), an(.1525, .20)[1:] + an(.1525, .20)[:1]) if q.x != w.x and min(q.x, w.x) <= x <= max(q.x, w.x)), default=1) * s
        t = (V(x + .01, 0, f(x + .01)) - V(x - .01, 0, f(x - .01))).normalized() * s
        if l != " ": mallar_texto(p, l, V(x, .20, f(x)) + t.cross(Y) * .001, t, Y, alto, CR, .004)
letrero("HIT ME", -1, .085, .062); letrero("OOPS SORRY", 1, .075, .056)
# --- borde acolchado de la abertura
borde = [b.punto_arriba(x, z)[0] + V(0, .004, 0) for x, z in hueco(-.004)]; barrido(p, borde, .021, CR, 8, cerrado=True)
# --- dibujos de los costados: franja amarilla, estrellas y rayo
for s in (1, -1):
    lado = (0, 3) if s > 0 else (-3, 0)
    fr = [(-.95, .37), (-.2, .40), (.92, .37), (.95, .48), (.3, .455), (-.4, .50)]; fr = fr if area(fr) > 0 else fr[::-1]
    calco(p, b, Prisma("x", fr, *lado), "pintura2", .003)
    for z, y, r, g in ((-.46, .555, .085, .2), (-.62, .445, .05, .5), (.55, .61, .10, -.2), (.74, .50, .055, .3), (.34, .50, .045, 0)):
        calco(p, b, Prisma("x", [(z + a, y + c) for a, c in estrella(r, gira=g)], *lado), CR, .006); calco(p, b, Prisma("x", [(z + a, y + c) for a, c in estrella(r * .62, gira=g)], *lado), AZ, .008)
    q, n = b.punto_costado(.02, .445, s); disco(p, q + n * .003, n, .10, .012, CR, 28, bisel=.003); disco(p, q + n * .010, n, .086, .006, "interior_negro", 28); mallar_texto(p, "13", q + n * .0175, -Z * s, Y, .115, "pintura2", .004, fuente="RussoOne-Regular.ttf")
# --- estrella grande en el capó
E0 = [b.punto_arriba(*q)[0] + Y * .006 for q in [(a, -.66 - c) for a, c in estrella(.115)]]; cc = b.punto_arriba(0, -.66)[0] + Y * .018
for i in range(10): vs = [p.vert(cc), p.vert(E0[i]), p.vert(E0[(i + 1) % 10])]; vs = vs if (E0[i] - cc).cross(E0[(i + 1) % 10] - cc).y > 0 else vs[::-1]; p.cara(vs, "pintura2")

# ---------------------------------------------------------------- lamparitas de feria
cols = ("luz_giro", "luz_delantera", "sirena_roja", "sirena_azul")
def foquito(q, n, i, r=.017): disco(p, q + n * .003, n, r * 1.15, .008, "cromo", 10); bola(lu, q + n * r * .8, r, cols[i % 4], 8, 6)
for s in (1, -1):
    for k in range(13): z = -.66 + k * .115; q, n = b.punto_costado(z, .332, s); foquito(q + n * .012, n, k)
for k in range(1, 6): c0, n0 = b.punto_frente(-.42 + k * .14, .332, True); foquito(c0 + n0 * .01, n0, k)

# ---------------------------------------------------------------- cabina
PISO = .175
yb = lambda q: b.punto_arriba(*q)[0].y - .004
loft(it, [[V(x, yb((x, z)), z) for x, z in hueco(0)], [V(x, .34, z) for x, z in hueco(.012)], [V(x, PISO, z) for x, z in hueco(.02)]], "interior_negro", tapas=False)
loft(it, [[V(x, y, z) for x, z in hueco(.02)][::-1] for y in (PISO - .01, PISO)], "metal_osc")
# por adentro la bañera se ve del revés: segunda piel
loft(it, [[V(x, PISO, z) for x, z in hueco(.024)], [V(x, .34, z) for x, z in hueco(.016)], [V(x, yb((x, z)), z) for x, z in hueco(.004)]], "interior_negro", tapas=False)
for k in range(5): barra(it, V(0, PISO + .003, -.24 + k * .07), (.38, .004, .010), "goma")
H = V(.205, .47, .32)
banco(it, V(0, H.y, H.z), .84, AZ, respaldo=.44, inclinado=12, costuras=8, cabezas=0, altura_base=.01)
caja(it, V(0, .245, .30), (.41, .07, .27), "interior_negro", .02)
for s, k in ((-1, 1), (1, 2)): marca("asiento_%d" % k, V(s * H.x, H.y, H.z)); marca("asiento_%d_pie" % k, V(s * H.x, PISO, -.30))
barrido(it, codos([V(0, .36, .06), V(0, .52, .02), V(0, .52, .34), V(0, .44, .44)], .04), .022, "goma", 7, ovalo=(1.4, .5))     # correa del medio
# tablero acolchado
barrido(it, [V(-.41, .60, -.36), V(-.2, .64, -.38), V(.2, .64, -.38), V(.41, .60, -.36)], .05, CR, 10)
extruir(it, rect(-.36, -.10, .36, .05, .03), V(0, .55, -.345), X, V(0, .96, -.28), .02, "aluminio", .004)
nn = V(0, .28, .96); arr = V(0, .96, -.28); en = lambda x, y, d=.011: V(0, .55, -.345) + X * x + arr * y + nn * d
vp = V(-.205, .75, -.17); volante(vp, 38, .165, 3, mat=CR, mat_centro="pintura", gordo=.017); ej = V(0, math.sin(math.radians(38)), math.cos(math.radians(38))); tubo(it, vp - ej * .02, vp - ej * .26, .022, "cromo", 12, r2=.032)
extruir(PIEZAS["volante"], [(a, c) for a, c in estrella(.034)], vp + ej * .030, X, V(0, ej.z, -ej.y), .008, "pintura2")
extruir(it, rect(-.07, -.05, .07, .045, .01), en(.20, -.02), X, arr, .008, "pintura", .002); mallar_texto(it, "INSERT COIN", en(.20, .008, .0165), X, arr, .022, CR, .001, ancho_max=.12); caja(it, en(.20, -.035, .018), (.022, .003, .002), "interior_negro", 0, (X, arr, nn)); caja(it, en(.20, -.035, .015), (.032, .014, .003), "cromo", .002, (X, arr, nn))
reloj(it, en(.02, -.025, .012), nn, arr, .036, .97, 5, texto="OUCH")
disco(it, en(.31, -.02, .012), nn, .024, .012, "cromo", 16, bisel=.003); disco(it, en(.31, -.02, .022), nn, .017, .012, "sirena_roja", 14, bisel=.003); mallar_texto(it, "DO NOT", en(.31, .022, .0115), X, arr, .012, "interior_negro", .001)
caja(it, V(-.20, .25, -.34), (.05, .035, .010), "goma", .004, (X, V(0, .8, -.6), V(0, .6, .8))); tubo(it, V(-.20, .25, -.35), V(-.20, .19, -.39), .008, "metal", 6)
barrido(it, codos([V(.10, .64, -.325), V(.10, .69, -.28), V(.32, .69, -.28), V(.32, .64, -.325)], .03), .011, "cromo", 8)       # agarradera del acompañante

# ---------------------------------------------------------------- aletas de atrás con luces de cohete
for s, l in ((1, "d"), (-1, "i")):
    sec = lambda z, y0, y1, g: [V(s * .40 + x, y, z) for x, y in redondear([(-g, y0), (g, y0), (g * .7, y1), (-g * .7, y1)], g * .5, 2)]
    loft(p, [sec(z, y0, y1, g) for z, y0, y1, g in ((.98, .68, .955, .034), (.93, .68, .955, .038), (.75, .68, .87, .034), (.55, .60, .74, .022), (.44, .56, .62, .008))], "pintura2")
    for y in (.90, .80): c0 = V(s * .40, y, .982); revolucion(pieza("lente_t" + l, V(s * .40, .85, .98)), c0, Z, [(.028, 0), (.026, .02), (.010, .055), (0, .058)], "luz_trasera", 14); disco(p, c0, Z, .032, .01, "cromo", 14)

# ---------------------------------------------------------------- poste, resorte y chispero
P0 = V(0, .80, .80); yp = b.punto_arriba(0, .80)[0].y
revolucion(p, V(0, yp - .01, .80), Y, [(.085, 0), (.08, .02), (.045, .035), (.036, .09), (.026, .10)], "cromo", 20)
tubo(p, V(0, yp, .80), V(0, 2.32, .80), .017, "cromo", 12)
for k in range(9): a, c = V(0, 1.02 + k * .13, .80), V(0, 1.085 + k * .13, .80); barrido(p, [a, c], .0195, ("pintura", CR)[k % 2], 12)
resorte(p, V(0, 2.32, .80), V(0, 2.46, .80), .026, 6, .006, "metal", 5, 8); tubo(p, V(0, 2.30, .80), V(0, 2.48, .80), .009, "metal", 7)
disco(p, V(0, 2.32, .80), Y, .036, .02, "metal_osc", 14, bisel=.004)
lamina = bezier3(V(0, 2.46, .80), V(0, 2.56, .80), V(0, 2.68, .92), V(0, 2.70, 1.14), 10)
barrido(p, lamina, .028, "aluminio", 6, ovalo=(1, .16), giro_ref=X); barrido(p, [V(0, 2.695, 1.06), V(0, 2.712, 1.12), V(0, 2.70, 1.20)], .045, color("b06a2c"), 6, ovalo=(1, .2), giro_ref=X)
barrido(p, bezier3(V(.018, 1.9, .80), V(.09, 2.1, .84), V(.07, 2.5, .90), V(.01, 2.66, .98), 10), .006, "goma", 5)
# cartel redondo en el poste
for s in (1, -1): mallar_texto(p, "WRECK-O-RAMA", V(0, 1.42 + .0, .80 + s * .030), X * s, Y, .085, "pintura2", .004, ancho_max=.42)
extruir(p, redondear(rect(-.25, -.065, .25, .065), .05, 5), V(0, 1.42, .80), X, Y, .050, AZ, .006)
barrido(p, [V(x, 1.42 + y, .80) for x, y in redondear(rect(-.252, -.067, .252, .067), .05, 5)], .012, "cromo", 6, cerrado=True)
# banderines
for k, (y, c) in enumerate(((2.16, "pintura2"), (2.02, AZ))):
    for s in (1, -1): a = [V(s * .001, y, .82), V(s * .001, y - .10, .82), V(s * .001 + .02, y - .05, 1.02)]; vs = [p.vert(q) for q in a]; p.cara(vs if s > 0 else vs[::-1], c)

# ---------------------------------------------------------------- ruedas chicas y marcas
for z, n in ((-.60, "d"), (.62, "t")):
    tubo(p, V(-.30, .11, z), V(.30, .11, z), .014, "metal", 7); caja(p, V(0, .15, z), (.28, .025, .05), "metal_osc", .006)
    for s, l in ((1, "d"), (-1, "i")): rueda("rueda_%s%s" % (n, l), V(s * .33, .11, z), r=.11, ancho=.075, lado=s, llanta="maciza", r_llanta=.055, dibujo="liso", seg=16)
c0, n0 = b.punto_frente(0, .60, True); patente(p, c0 + n0 * .006, n0, "NO BRAKES", .30, .10); marca("tanque", V(.30, .52, ZR), Z)
q = V(0, .47, ZR); marca("humo_motor", V(0, .75, -.6), Y, Z)
for k, (q, h) in enumerate(((V(0, 0, -1.35), Z), (V(-.85, 0, 0), X), (V(.85, 0, 0), -X), (V(-.3, 0, 1.35), -Z)), 1): marca("trepar_%d" % k, q, h)
fin("chocador")
