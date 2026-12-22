"""33 · Bote de remos de madera, a tingladillo (tablas encimadas). y = 0 es la línea de flotación."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sueltas import *
empezar(); pintar("3f6f78", "e6dcc2")
MAD, MAD2, MAD3 = color("8a5f38"), color("a47646"), color("6b4526")
ZP, ZR = -1.95, 1.80
manga = curva([(ZP, .035), (-1.7, .24), (-1.35, .43), (-.8, .62), (0, .71), (.9, .68), (ZR, .53)])
fondo = curva([(ZP, .022), (-1.7, .07), (-1.35, .16), (-.8, .31), (0, .40), (.9, .40), (ZR, .33)])
borda = curva([(ZP, .72), (-1.2, .54), (-.4, .455), (.4, .44), (ZR, .53)])
quilla = curva([(ZP, .02), (-1.75, -.07), (-1.3, -.13), (-.5, -.165), (.6, -.165), (ZR, -.09)])
def P(z, s, d=0):
    """Costado del casco: s 0 (fondo) a 1 (borda), d = hacia afuera."""
    def q(s):
        b, a = fondo(z), manga(z); y0, y1 = quilla(z), borda(z)
        return V(b + (a - b) * max(0, s) ** .72, y0 + (y1 - y0) * max(0, s) ** 1.18, z - .16 * s * max(0, (-z - 1.2) / .75) ** 1.5 + .07 * s * max(0, z - 1.3) / .5)
    p = q(s); t = q(s + .02) - q(max(0, s - .02)); return p + V(t.y, -t.x, 0).normalized() * d
def x_en(z, y):
    """Medio ancho por dentro a esa altura."""
    a, b = 0, 1
    for _ in range(24):
        m = (a + b) / 2
        if P(z, m).y < y: a = m
        else: b = m
    return P(z, a).x
ZS = [ZP + (ZR - ZP) * (i / 26) ** 1.0 for i in range(27)]
c = pieza("carroceria")
# ---- tablas del casco
NT = 6
for k in range(NT):
    s0, s1 = k / NT, min(1, (k + 1) / NT + .035); c.trozo(); d, f = c.marca(); m = "pintura2" if k == NT - 1 else "pintura"
    dentro = (MAD, MAD2, MAD)[k % 3]; secs = []
    for z in ZS:
        sm = (s0 + s1) / 2
        secs.append([P(z, s0, .026), P(z, sm, .018), P(z, s1, .009), P(z, s1, -.003), P(z, sm, .004), P(z, s0, .010)])
    loft(c, secs, m, mats=[m, m, dentro, dentro, dentro, m]); c.copia_espejo(d, f)
# fondo, quilla, roda
loft(c, [[V(-fondo(z) - .02, quilla(z) - .012, z), V(0, quilla(z) - .03, z), V(fondo(z) + .02, quilla(z) - .012, z), V(fondo(z) + .015, quilla(z) + .015, z), V(-fondo(z) - .015, quilla(z) + .015, z)] for z in ZS], "pintura", mats=["pintura", "pintura", MAD, MAD, MAD])
loft(c, [[V(-.02, quilla(z) - .075 * min(1, (z - ZP) * 2), z), V(.02, quilla(z) - .075 * min(1, (z - ZP) * 2), z), V(.022, quilla(z) - .01, z), V(-.022, quilla(z) - .01, z)] for z in ZS[1:]], "pintura2")
roda = [P(ZP, s) for s in [i / 9 for i in range(10)]]
loft(c.trozo(), [[V(-.03, p.y, p.z + .06), V(-.022, p.y, p.z - .035), V(.022, p.y, p.z - .035), V(.03, p.y, p.z + .06)][::-1] for p in [V(0, quilla(ZP) - .03, ZP + .02)] + roda + [roda[-1] + V(0, .07, -.02)]], MAD3)
# espejo de popa con muesca
half = [P(ZR, i / 10) for i in range(11)]
pol = [(p.x + .02, p.y) for p in half] + [(.12, .515), (.055, .50), (.05, .44), (-.05, .44), (-.055, .50), (-.12, .515)] + [(-p.x - .02, p.y) for p in reversed(half)]
f0 = len(c.f); inc = V(0, 1, .07 / .62).normalized()
extruir(c.trozo(), pol, V(0, 0, ZR + .015), X, inc, .034, MAD2, .004)
for y in (.14, .33): caja(c, V(0, y, ZR + .033 + y * .113), (.47, .0015, .002), MAD3, .0005, pasos=1)
mallar_texto(c, "UNSINKABLE II", V(0, .245, ZR + .0345 + .245 * .113), X, inc, .115, "pintura2", .003, "Bungee-Regular.ttf", .80)
for s in (-1, 1): caja(c.trozo(), V(s * .27, .40, ZR - .05), (.10, .012, .06), MAD, .004); caja(c, V(s * .44, .46, ZR - .05), (.012, .05, .075), MAD3, .004)
# regalas: afuera, tapa y adentro; tornillos
for s in (-1, 1):
    pts = [P(z, 1) for z in ZS]; q = lambda p, dx, dy: V(s * max(0, p.x + dx), p.y + dy, p.z)
    d, f = c.marca()
    sec = lambda p, a, b, y0, y1: [V(p.x + a, p.y + y0, p.z), V(p.x + b, p.y + y0, p.z), V(p.x + b, p.y + y1, p.z), V(p.x + a, p.y + y1, p.z)]
    if s > 0:
        loft(c.trozo(), [sec(p, .008, .042, -.05, -.012) for p in pts], MAD3); loft(c.trozo(), [sec(p, -.035 * min(1, i / 3), .036, -.006, .016) for i, p in enumerate(pts)], MAD2); loft(c.trozo(), [sec(p, -.030, -.006, -.045, -.007) for p in pts[2:]], MAD)
        c.copia_espejo(d, f)
    for p in pts[2::2]: tornillo(c, q(p, .0, .015), Y, .006, "metal")
# buzarda (triángulo de proa) y argolla
z1 = -1.62; b1 = P(z1, 1)
extruir(c.trozo(), [(-b1.x, -P(z1, 1).z), (0, -(P(z1, 1).z + .10)), (b1.x, -P(z1, 1).z), (.03, 2.10), (-.03, 2.10)], V(0, .650 - 1.62 * .24, 0), X, V(0, .24, -1), .028, MAD2, .004)
# ---- cuadernas
for z in (-1.4, -1.05, -.7, -.35, 0, .35, .7, 1.05, 1.4):
    for s in (-1, 1):
        pts = [P(z, t, -.012) for t in [i / 9 for i in range(10)]]; pts = [V(p.x * s, p.y, p.z) for p in pts if p.y > -.02]
        barrido(c.trozo(), pts, .014, MAD3, 6, ovalo=(1.25, .8), giro_ref=Z)
# ---- piso: panel seco por encima del agua y tablas
zz = [-1.62 + i * (ZR - .02 + 1.62) / 20 for i in range(21)]
loft(c.trozo(), [[V(-x_en(z, .045) - .008, .03, z), V(x_en(z, .045) + .008, .03, z), V(x_en(z, .045) + .008, .042, z), V(-x_en(z, .045) - .008, .042, z)] for z in zz], MAD3)
for i in range(7):
    x0, x1 = -.455 + .13 * i, -.455 + .13 * i + .122; zt = [z for z in zz if -1.3 < z < 1.7]
    secs = []
    for z in zt:
        l = x_en(z, .06) - .015; a, b = max(-l, min(l, x0)), max(-l, min(l, x1))
        if b - a > .02: secs.append([V(a, .043, z), V(b, .043, z), V(b, .060, z), V(a, .060, z)])
    loft(c.trozo(), secs, (MAD2, MAD, "madera")[i % 3])
    for z in (-.75, .55): 
        if abs((x0 + x1) / 2) < x_en(z, .06) - .05: tornillo(c, V((x0 + x1) / 2, .060, z), Y, .006, "metal_osc")
# ---- bancos (con su puntal y sus codos)
def bancada(z, ancho, y=.33):
    w = min(x_en(z - ancho / 2, y), x_en(z + ancho / 2, y)) + .004
    for k in (-1, 1):
        zc = z + k * ancho / 4; wa, wb = x_en(zc - ancho / 4, y), x_en(zc + ancho / 4, y)
        extruir(c.trozo(), [(-wa, -(zc - ancho / 4 + .003)), (wa, -(zc - ancho / 4 + .003)), (wb, -(zc + ancho / 4 - .003)), (-wb, -(zc + ancho / 4 - .003))], V(0, y - .014, 0), X, -Z, .028, MAD2 if k > 0 else "madera", .005)
    for s in (-1, 1):
        caja(c.trozo(), V(s * (w - .03), y - .05, z), (.03, .022, ancho * .55), MAD3, .006)
        for k in (-1, 1): tornillo(c, V(s * (w - .06), y, z + k * ancho * .28), Y, .007, "metal")
    caja(c.trozo(), V(0, (y + .06) / 2 - .014, z), (.022, (y - .06) / 2 - .014, .05), MAD3, .006)
bancada(-1.25, .26); bancada(.20, .28); bancada(1.32, .36)
# almohadón náutico gastado en popa
cojin(c, V(0, .365, 1.32), (X, Y, Z), (.23, .032, .17), color("b5502c"), 3); caja(c, V(.225, .365, 1.32), (.02, .008, .05), color("d8d0b8"), .003)
# ---- horquillas
HZ = -.18; hx = P(HZ, 1).x + .004; hy = borda(HZ)
for s in (-1, 1):
    caja(c.trozo(), V(s * hx, hy + .024, HZ), (.036, .012, .10), MAD3, .006); disco(c, V(s * hx, hy + .038, HZ), Y, .022, .006, "metal", 14)
    b = V(s * hx, hy + .085, HZ); tubo(c, V(s * hx, hy + .03, HZ), b - Y * .036, .008, "metal", 8)
    barrido(c, [b + V(0, -.036 * math.cos(t) if abs(t) < 1.6 else .012 + .02 * (abs(t) - 1.6), .036 * math.sin(max(-1.6, min(1.6, t)))) for t in [-2.9 + 5.8 * i / 16 for i in range(17)]], .007, "metal", 7)
    # ---- remo: va de la mano (adentro) a la pala (afuera, tocando el agua)
    r = pieza("remo_d" if s > 0 else "remo_i", b); v0 = len(r.v)
    e = X * s; q = lambda x, y=0: b + e * x + Y * y
    barrido(r, [q(-.56), q(-.545), q(-.43), q(-.42)], [.014, .018, .017, .016], MAD3, 10)
    barrido(r.trozo(), [q(-.425), q(-.40), q(-.1), q(.5), q(1.05), q(1.18)], [.019, .024, .026, .024, .020, .019], MAD2, 12)
    revolucion(r.trozo(), q(-.10), e, [(.027, 0), (.031, .003), (.031, .19), (.027, .193)], "cuero", 12); revolucion(r, q(-.10), e, [(.030, -.001), (.043, .002), (.043, .02), (.030, .023)], "cuero", 14)
    pala = [(1.10, .020, .018), (1.20, .040, .017), (1.32, .068, .012), (1.50, .080, .008), (1.64, .078, .006), (1.67, .070, .005)]
    f1 = len(r.f); loft(r.trozo(), [superelipse(q(x), Y, Z, w, g, 2.6, 14) for x, w, g in pala], "pintura2"); loft(r, [superelipse(q(x), Y, Z, w + .001, g + .0012, 2.6, 14) for x, w, g in ((1.42, .0775, .010), (1.50, .080, .0085))], "pintura"); derecho(r, f1)
    r.mover(v0, giro(b, Z, -s * 17.5))
# ---- cosas sueltas
k = pieza("interior")
revolucion(k, V(.27, .062, .72), Y, [(.085, 0), (.105, .20), (.112, .205), (.112, .212), (.102, .212), (.083, .008), (0, .008)], "metal", 20)      # balde
barrido(k, [V(.27 + .108 * math.cos(t), .265 + .015 * math.sin(t), .72 + .10 * math.sin(t)) for t in [math.pi * i / 12 for i in range(13)]], .003, "metal", 5)
rollo(k, V(-.20, .058, .75), .12, 4)
k.trozo(); revolucion(k, V(.12, .062, -.78), Y, [(.05, 0), (.05, .13), (.047, .13), (.047, .02), (0, .02)], color("c8322a"), 18); revolucion(k, V(.12, .062, -.78), Y, [(.0506, .03), (.0506, .10)], color("ece2c8"), 18)   # lata para achicar
mallar_texto(k, "BEANS", V(.12, .127, -.727), X, Y, .028, color("8a1a14"), .001)
cuerda(k, bezier(V(0, .60, -2.12), V(.16, .72, -1.85), V(.13, .67, -1.72), 8) + bezier(V(.13, .67, -1.72), V(.16, .3, -1.62), V(.02, .10, -1.40), 8)[1:], .010)
barrido(c, [V(.035 * math.cos(t), .585 + .035 * math.sin(t), -2.105) for t in [math.tau * i / 14 for i in range(14)]], .006, "metal", 6, cerrado=True)
# parche del casco: tabla de otro color con clavos doblados
for z, s in ((.55, .55), (-1.0, .62)):
    p = P(z, s, .032); a = P(z + .1, s, .032) - P(z - .1, s, .032); n = (P(z, s + .1) - P(z, s - .1)).normalized(); lado = 1 if z > 0 else -1
    g = lambda v: V(v.x * lado, v.y, v.z); no = a.normalized().cross(n); no = no if no.x > 0 else -no
    caja(c.trozo(), g(p), (.15, .06, .008), MAD3 if z > 0 else color("b08a58"), .003, (g(a), g(n), g(no)), 1)
    for i in (-1, 1):
        for j in (-1, 1): tornillo(c, g(p + a.normalized() * .13 * i + n * .042 * j + no * .008), g(no), .008, "metal")
# farol de proa: linterna grande atada con cinta
L = pieza("luces"); lp = V(0, .745, -1.90)
revolucion(L, lp + Z * .02, -Z, [(.0, -.02), (.026, -.02), (.028, .10), (.045, .14), (.05, .18), (.047, .18)], color("e0a818"), 18)
revolucion(L, lp + Z * .02, -Z, [(.047, .178), (.02, .15), (0, .148)], "cromo", 18); revolucion(L, lp + Z * .02, -Z, [(.018, .149), (.012, .165), (0, .168)], "luz_delantera", 10); revolucion(L, lp + Z * .02, -Z, [(.047, .176), (0, .18)], "vidrio_claro", 18)
caja(L, lp + V(0, -.045, -.01), (.022, .025, .045), MAD3, .004)
for dz in (-.025, .015): revolucion(L.trozo(), lp + V(0, -.012, dz), Z, [(.033, 0), (.042, .001), (.043, .02), (.033, .021)], color("a9adb0"), 12)
# ---- marcas
marca("asiento_1", (0, .42, .20)); marca("asiento_2", (0, .485, 1.34)); marca("asiento_3", (0, .42, -1.27), (0, 0, 1))
for i, (x, z, m) in enumerate(((.74, .75, (-1, 0, 0)), (-.74, .75, (1, 0, 0)), (.68, -.75, (-1, 0, 0)), (-.68, -.75, (1, 0, 0)))): marca("trepar_%d" % (i + 1), (x, .45, z), m)
marca("faro_i", lp + V(-.01, 0, -.17)); marca("faro_d", lp + V(.01, 0, -.17))
hm = [V(s * (hx - .50), hy + .085 + .155, HZ) for s in (-1, 1)]
persona((0, .42, .20), (.13, .04, -.42), (.13, -.31, -.50), manos=hm); persona((0, .485, 1.34), (.12, .02, -.40), (.12, -.38, -.46)); persona((0, .42, -1.27), (.10, .04, -.40), (.09, -.31, -.46), mira=1)
terminar("bote", oxido=.2)
