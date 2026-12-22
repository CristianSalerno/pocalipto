"""9 · Tractorcito cortacésped a nafta: GRIM MOWER. Cuchillas que giran, bolsa de pasto (con una bota adentro) y un enano de jardín de mascarón."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tontos import *
empezar(); tono("pintura", "c4311f"); tono("pintura2", "2a2c30")
AM = color("f0c020"); BL = color("f2ecdc")
RD, RT, ZD, ZT = .175, .255, -.60, .60
p = pieza("carroceria", oxido=.12); it = pieza("interior", oxido=.15); lu = pieza("luces")
med = dict(n=(8, 5, 14), niveles=(0, .07, .2, .4, .6, .8, 1))

# ---------------------------------------------------------------- bastidor y eje de adelante (viga que hamaca)
for s in (-1, 1): caja(p, V(s * .13, .37, -.02), (.022, .045, .86), "metal_osc", .008)
caja(p, V(0, .37, -.80), (.15, .045, .02), "metal_osc", .008); caja(p, V(0, .33, ZT), (.20, .10, .13), "metal_osc", .02)       # caja trasera
tubo(p, V(-.40, RT, ZT), V(.40, RT, ZT), .026, "metal_osc", 10)
barrido(p, [V(-.30, .24, ZD), V(-.17, .30, ZD), V(0, .315, ZD), V(.17, .30, ZD), V(.30, .24, ZD)], .028, "metal_osc", 8, ovalo=(1, 1.3))
disco(p, V(0, .315, ZD - .03), -Z, .03, .02, "metal", 12, bisel=.004)
for s, l in ((1, "d"), (-1, "i")):
    tubo(p, V(s * .30, .17, ZD), V(s * .30, .32, ZD), .017, "metal", 10); disco(p, V(s * .30, .325, ZD), Y, .02, .012, "metal", 10)
    tubo(p, V(s * .28, RD, ZD), V(s * .42, RD, ZD), .014, "metal", 8); barrido(p, [V(s * .30, .21, ZD), V(s * .27, .21, ZD + .09), V(s * .05, .25, ZD + .13)], .008, "metal", 6)
    rueda("rueda_d" + l, V(s * .365, RD, ZD), r=RD - .012, ancho=.13, lado=s, llanta="maciza", r_llanta=.085, dibujo="tacos", mat="pintura2", seg=18)
    rueda("rueda_t" + l, V(s * .395, RT, ZT), r=RT - .016, ancho=.22, lado=s, llanta="maciza", r_llanta=.13, dibujo="tacos", mat="pintura2", seg=20)

# ---------------------------------------------------------------- capó (se levanta) con parrilla y faros
ca = cuerpo(dict(med, zf=-.95, zr=-.24, ancho=.235, hombro=[(-.95, .655), (-.80, .70), (-.5, .755), (-.24, .79)], bajo=[(-.95, .42), (-.6, .46), (-.24, .47)], perfil=[(0, .02), (.3, .004), (.6, 0), (1, .012)],
    frente=[(0, .02), (.3, 0), (.7, .015), (1, .05)], cola=[(0, 0), (1, .0)], rf=(.11, .10), rr=(.07, .06), comba_f=.035, comba_r=0, corona=.03, canto=.045, bulto=lambda x, z: .016 * math.exp(-(x / .07) ** 4)))
par = Prisma("z", redondear([(-.15, .455), (.15, .455), (.165, .595), (-.165, .595)], .02), -3, -.80); vent = [Prisma("x", redondear([(z, .53), (z + .035, .53), (z + .055, .66), (z + .02, .66)], .008), -3, 3) for z in (-.66, -.59, -.52, -.45, -.38)]
k = pieza("capo", V(0, .47, -.90), oxido=.12); ca.panel(k, "pintura", fuera=[par] + vent, espesor=.012)
parrilla(k, ca, par, tipo="h", n=6, fondo=.03, marco=.010, mat="pintura2")
calco(k, ca, Prisma("x", redondear([(-.80, .675), (-.28, .695), (-.28, .74), (-.80, .705)], .008), 0, 3), AM); calco(k, ca, Prisma("x", redondear([(-.80, .675), (-.28, .695), (-.28, .74), (-.80, .705)], .008), -3, 0), AM)
for s in (1, -1):
    q, n = ca.punto_costado(-.53, .702, s); d = V(0, .035, .52).normalized() * -s; e = n.cross(d); e = e if e.y > 0 else -e
    mallar_texto(k, "GRIM MOWER", q + n * .004, d if d.cross(e).dot(n) > 0 else -d, e, .030, "interior_negro", .002, ancho_max=.42)
    for zz in (-.86, -.33): q, n = ca.punto_costado(zz, .56, s); tornillos(k, [q], n, .008)
for s, l in ((1, "d"), (-1, "i")):
    c0, n0 = ca.punto_frente(s * .115, .645); faro_redondo(lu, c0 + n0 * .004, (n0 + V(0, -.25, -.4)).normalized(), .042, hondo=.035, lente=pieza("lente_d" + l, c0)); marca("faro_" + l, c0)
# motor que asoma por abajo del capó y escape con parrillita
caja(p, V(0, .47, -.56), (.17, .07, .22), "metal_osc", .015)
caja(p, V(0, .58, -.55), (.15, .06, .20), "interior_negro", .02); disco(p, V(0, .64, -.52), Y, .11, .04, "metal_osc", 18, bisel=.01)
for i in range(6): barra(p, V(0, .56 + i * .016, -.55), (.17, .003, .17), "aluminio")
for i in range(7): caja(p, V(.19, .47, -.70 + i * .028), (.035, .055, .004), "aluminio", 0)
caja(p, V(.225, .47, -.615), (.010, .035, .07), "metal", .005); tubo(p, V(-.17, .47, -.60), V(-.215, .47, -.60), .036, "metal_osc", 14); mallar_texto(p, "OIL?", V(-.2155, .47, -.60), Z, Y, .02, BL, .002)
barrido(p, codos([V(.20, .43, -.72), V(.27, .42, -.72), V(.27, .42, -.80)], .03), .017, "oxido", 8); barrido(p, [V(.27, .42, -.79), V(.27, .42, -.80), V(.27, .42, -.93), V(.27, .42, -.94)], [.025, .045, .045, .025], "metal_osc", 14)
barrido(p, codos([V(.27, .42, -.935), V(.27, .42, -.985), V(.31, .39, -1.0)], .02), .014, "oxido", 8); marca("escape", V(.31, .39, -1.0), V(1, -.2, -.6)); marca("humo_motor", V(0, .72, -.6), Y, Z)
barrido(p, codos([V(-.25, .42, -.70), V(-.25, .42, -1.0), V(.18, .42, -1.0), V(.18, .42, -.78)], .06), .015, "pintura2", 8); caja(p, V(-.19, .42, -.72), (.07, .015, .015), "pintura2", .004); caja(p, V(.17, .42, -.79), (.015, .015, .02), "pintura2", .004)

# ---------------------------------------------------------------- torre del volante
tz = [V(0, 0, 0)]
loft(p, [[V(x, y, z) for x, z in reversed(redondear([(-a, z0), (a, z0), (a * .85, z1), (-a * .85, z1)], .03, 3))] for y, a, z0, z1 in ((.40, .21, -.26, -.12), (.62, .215, -.265, -.13), (.83, .22, -.27, -.11), (.885, .20, -.25, -.09), (.90, .17, -.22, -.10))], "pintura2")
ej = V(0, math.sin(math.radians(52)), math.cos(math.radians(52))); vp = V(0, 1.03, -.02); volante(vp, 52, .165, 3); tubo(it, vp - ej * .02, vp - ej * .24, .022, "plastico", 12, r2=.034)
frente = -.108
reloj(it, V(-.115, .80, frente + .012), V(0, .5, 1), Y, .036, .3, 5, texto="GRASS")
caja(it, V(.115, .80, frente + .006), (.04, .055, .006), "plastico", .004); tubo(it, V(.115, .79, frente + .01), V(.115, .83, frente + .07), .006, "cromo", 6); bola(it, V(.115, .833, frente + .073), .014, AM, 10, 6)
mallar_texto(it, "FAST", V(.115, .845, frente + .0125), X, Y, .012, BL, .001); mallar_texto(it, "ALSO SLOW", V(.115, .755, frente + .0125), X, Y, .011, BL, .001, ancho_max=.07)
tubo(it, V(0, .70, frente), V(0, .70, frente + .02), .014, "cromo", 12); caja(it, V(0, .70, frente + .028), (.004, .014, .010), "cromo", .002)
extruir(it, rect(-.09, -.028, .09, .028, .006), V(0, .60, frente + .008), X, Y, .005, AM, .001); mallar_texto(it, "KEEP TOES INSIDE", V(0, .60, frente + .0115), X, Y, .022, "interior_negro", .001, ancho_max=.16)

# ---------------------------------------------------------------- estribos
for s in (-1, 1):
    loft(p, [[V(s * x, y, z) for x, y in redondear([(.12, .335), (.43, .335), (.45, .36), (.12, .36)], .006, 1)] for z in (.30, -.27)], "pintura2")
    for i in range(8): barra(it, V(s * .30, .363, -.21 + i * .055), (.11, .004, .010), "goma")
for s in (-1, 1): tubo(it, V(s * .20, .42, -.16), V(s * .27, .46, -.17), .007, "metal", 6); caja(it, V(s * .29, .47, -.172), (.045, .032, .007), "goma", .005, (X, V(0, .8, -.6), V(0, .6, .8)))

# ---------------------------------------------------------------- guardabarros traseros y asiento
arco = Prisma("x", circulo(ZT, RT, .305), -3, 3)
t = cuerpo(dict(med, zf=.20, zr=1.0, ancho=.51, hombro=[(.20, .575), (.45, .615), (.8, .615), (1.0, .585)], bajo=[(.20, .335), (1.0, .36)], perfil=[(0, .035), (.4, .005), (.7, 0), (1, .02)], frente=[(0, 0), (1, .06)], cola=[(0, .05), (.4, 0), (1, .04)],
    rf=(.14, .12), rr=(.16, .14), comba_f=.02, comba_r=.03, corona=.012, canto=.05, ruedas=[(ZT, RT, .305)], aleta=.02))
t.panel(p, "pintura", fuera=[arco], espesor=.014); pasarruedas(p, ZT, RT, .312, .505, .27)
for s in (-1, 1):
    calco(p, t, Prisma("x", [(.2, .535), (1.05, .535), (1.05, .555), (.2, .555)], *((0, 3) if s > 0 else (-3, 0))), AM, fuera=[arco])
    c0, n0 = t.punto_frente(s * .36, .49, True); l = "d" if s > 0 else "i"; disco(pieza("lente_t" + l, c0), c0 + n0 * .010, n0, .034, .016, "luz_trasera", 20, bisel=.005); disco(lu, c0 + n0 * .003, n0, .041, .01, "cromo", 20, bisel=.003)
H = V(0, .80, .42)
caja(it, V(0, .625, .42), (.17, .025, .17), "metal_osc", .01)
for s in (-1, 1): resorte(it, V(s * .12, .635, .50), V(s * .12, .70, .50), .026, 3, .006, "metal", 5, 8); tubo(it, V(s * .12, .635, .28), V(s * .12, .70, .28), .012, "metal", 6)
asiento(it, H, .50, AM, "interior_negro", respaldo=.42, inclinado=12, cabeza=False, laterales=.5, costuras=4, base=False)
marca("asiento_1", H); marca("asiento_1_pie", V(0, .37, -.10))
# palanca de altura de corte (derecha) y posavasos con lata (izquierda)
caja(p, V(.36, .635, .33), (.022, .012, .09), "pintura2", .004); tubo(p, V(.36, .63, .33), V(.37, .86, .27), .008, "cromo", 8); barrido(p, [V(.369, .84, .275), V(.373, .92, .254)], .016, "goma", 10)
mallar_texto(p, "HAIRCUT", V(.41, .634, .33), Z, -X, .022, BL, .002, ancho_max=.12); mallar_texto(p, "DECAPITATE", V(.44, .632, .33), Z, -X, .022, BL, .002, ancho_max=.12)
revolucion(p, V(-.39, .63, .30), Y, [(.036, 0), (.042, .004), (.045, .05), (.040, .05), (.038, .01), (0, .01)], "pintura2", 16)
revolucion(p, V(-.39, .642, .30), Y, [(0, 0), (.028, .002), (.032, .012), (.032, .10), (.026, .113), (.026, .117), (.023, .113), (0, .113)], AM, 16, mats=["aluminio", "aluminio", color("2d6db0"), "aluminio", "aluminio", "aluminio", "aluminio"])

# ---------------------------------------------------------------- plataforma de corte
ZC, YA = .0, .115
pl = lambda y, m, sube=0: [V(x, y, z) for x, z in reversed(redondear([(-.50 + m, -.21 + m), (-.28, -.31 + m), (.28, -.31 + m), (.50 - m, -.21 + m), (.50 - m, .21 - m), (.28, .29 - m), (-.28, .29 - m), (-.50 + m, .21 - m)], .07, 4))]
loft(p, [pl(y, m) for y, m in ((.055, -.004), (.066, -.010), (.072, 0), (.17, .004), (.20, .018), (.212, .05), (.212, .12), (.225, .14), (.225, .20))], "pintura", tapas=False); loft(p, [pl(.225, .20), pl(.226, .2001)], "pintura")
loft(p, [pl(y, m) for y, m in ((.195, .02), (.06, .006))], "interior_negro", tapas=False)
for s in (-1, 1):
    disco(p, V(s * .24, .245, ZC), Y, .075, .035, "metal_osc", 20, bisel=.008); disco(p, V(s * .24, .268, ZC), Y, .02, .015, "metal", 8)
    for z in (-.22, .20): barrido(p, [V(s * .20, .225, z), V(s * .17, .30, z * .9), V(s * .14, .35, z * .9)], .010, "metal", 6)
    disco(p, V(s * .47, .075, -.27), X, .055, .035, "goma", 16, bisel=.01); caja(p, V(s * .47, .115, -.25), (.006, .05, .02), "metal", .003)
barrido(p, [V(-.24, .262, .075), V(.24, .262, .075), V(.315, .262, ZC), V(.24, .262, -.075), V(-.24, .262, -.075), V(-.315, .262, ZC)], .007, "goma", 5, cerrado=True)
# boca de descarga: tapa de plástico que tira el pasto
S = lambda x, y, a, h: [V(x, y - h, ZC - a), V(x, y - h, ZC + a), V(x, y + h * .4, ZC + a), V(x, y + h, ZC + a * .8), V(x, y + h, ZC - a * .8), V(x, y + h * .4, ZC - a)]
loft(p, [S(.46, .14, .14, .06), S(.56, .135, .165, .06), S(.68, .10, .19, .045)], "plastico", tapas=False); loft(p, [q[::-1] for q in (S(.46, .14, .133, .053), S(.56, .135, .158, .053), S(.68, .10, .183, .038))], "interior_negro", tapas=False)
for i in range(34):                                                                 # pastito pegado
    a = i * 2.4; r = .02 + .13 * ((i * 7) % 11) / 11; q = V(.655 + .05 * math.cos(a), .065 + .055 * ((i * 5) % 7) / 7, ZC + r * math.sin(a) * 1.1); d = V(.06, .01 + .02 * math.sin(i), .03 * math.cos(i * 1.7)); u = V(0, .004, .003)
    c = color(("5f8f2c", "44721f", "7ba63a")[i % 3]); vs = [p.vert(q - d * .6 - u), p.vert(q - d * .6 + u), p.vert(q + d)]; p.cara(vs, c); p.cara(vs[::-1], c)
mallar_texto(p, "FACE NOT GO HERE", V(-.5005, .125, 0), Z, Y, .040, AM, .002, ancho_max=.34)

# ---------------------------------------------------------------- cuchillas (giran en Y)
c0 = V(0, YA, ZC - .01); q = pieza("cuchillas", c0, oxido=.3); disco(q, c0 + Y * .012, Y, .055, .03, "metal_osc", 18, bisel=.006); disco(q, c0 - Y * .008, Y, .022, .018, "metal", 6)
for g in (0, 90):
    M = giro(c0, Y, g); v = len(q.v)
    for s in (-1, 1):
        sc = lambda r, a, b, sube: [c0 + V(s * r, sube, -a * s), c0 + V(s * r, 0, b * s), c0 + V(s * r, .007, b * s), c0 + V(s * r, sube + .007, -a * s)]
        loft(q, [sc(.03, .032, .032, 0), sc(.14, .030, .030, 0), sc(.20, .034, .030, .012), sc(.255, .036, .020, .022)], "metal"); caja(q, c0 + V(s * .20, .0035, s * .032), (.055, .003, .008), "cromo", 0)
    q.mover(v, M)

# ---------------------------------------------------------------- bolsa de pasto atrás
B = lambda z, a, y0, y1, r=.07: [V(x, y, z) for x, y in redondear(rect(-a, y0, a, y1), r, 4)]
loft(p, [B(z, a, y0, y1) for z, a, y0, y1 in ((1.50, .30, .42, .84), (1.485, .36, .37, .89), (1.40, .39, .34, .915), (1.22, .40, .33, .925), (1.10, .39, .35, .92), (1.045, .385, .37, .915))], color("2f5a34"))
barrido(p, [V(q.x, q.y, 1.05) for q in B(0, .392, .365, .92)], .013, "metal_osc", 7, cerrado=True)
caja(p, V(0, .94, 1.25), (.36, .022, .22), "plastico", .015)
for s in (-1, 1): barrido(p, codos([V(s * .16, .40, .86), V(s * .16, .42, 1.02), V(s * .16, .90, 1.03)], .04), .013, "metal_osc", 7)
mallar_texto(p, "GRASS", V(0, .68, 1.505), X, Y, .13, BL, .004, ancho_max=.44); mallar_texto(p, "(MOSTLY)", V(0, .54, 1.505), X, Y, .06, BL, .004)
barrido(p, codos([V(-.10, .955, 1.36), V(-.10, 1.0, 1.36), V(.10, 1.0, 1.36), V(.10, .955, 1.36)], .02), .009, "goma", 6)
# la bota que quedó adentro
b0 = V(.22, .94, 1.20); bo = color("5a3a22")
bt = lambda y, a, z0, z1: [b0 + V(x + y * .25, y, z) for x, z in reversed(redondear(rect(-a, z0, a, z1), .03, 3))]
loft(p, [bt(0, .045, -.05, .05), bt(.10, .044, -.05, .05), bt(.17, .046, -.055, .06), bt(.215, .046, -.13, .06), bt(.25, .044, -.165, .06), bt(.262, .046, -.17, .063)], bo); loft(p, [bt(.262, .049, -.175, .066), bt(.285, .049, -.175, .066)], "goma")
for i in range(6): barra(p, b0 + V(.29 * .25, .288, -.145 + i * .038), (.040, .004, .009), "goma")
barrido(p, [b0 + V(math.cos(a) * .052 + .02, .035 + .0, math.sin(a) * .058) for a in [2 * math.pi * i / 10 for i in range(10)]], .016, color("d8d2c0"), 6, cerrado=True)

# ---------------------------------------------------------------- enano de jardín, atado al capó con cinta
e0, en = ca.punto_arriba(0, -.80); e0 = e0 - Y * .004
R = lambda pf, m, ms=None, d=(0, 0, 0), s=16: revolucion(k, e0 + V(*d), Y, pf, m, s, mats=ms)
R([(0, 0), (.040, 0), (.044, .01), (.046, .05), (.040, .085), (.024, .105), (0, .108)], color("2f5fae")); barrido(k, [e0 + V(.0455 * math.cos(a), .045, .0455 * math.sin(a)) for a in [2 * math.pi * i / 14 for i in range(14)]], .006, "interior_negro", 5, cerrado=True); caja(k, e0 + V(0, .045, -.051), (.010, .008, .002), AM, .001)
bola(k, e0 + V(0, .118, 0), .034, color("e2a884"), 14, 10); bola(k, e0 + V(0, .118, -.036), .012, color("d98a68"), 10, 7)
barrido(k, [e0 + V(0, .118, -.020), e0 + V(0, .10, -.032), e0 + V(0, .07, -.044), e0 + V(0, .040, -.050)], [.026, .030, .022, .004], BL, 10, ovalo=(1, .7))
for s in (-1, 1):
    bola(k, e0 + V(s * .013, .131, -.029), .0075, color("ffffff"), 8, 6); bola(k, e0 + V(s * .011, .131, -.0355), .0035, "interior_negro", 6, 5); barrido(k, [e0 + V(s * .005, .139, -.034), e0 + V(s * .024, .147, -.028)], .0035, BL, 5)
    barrido(k, [e0 + V(s * .036, .085, 0), e0 + V(s * .062, .066, -.012), e0 + V(s * .050, .055, -.040)], .012, color("2f5fae"), 7); bola(k, e0 + V(s * .048, .055, -.046), .012, color("e2a884"), 8, 6)
barrido(k, [e0 + V(0, .138, .002), e0 + V(0, .15, .002), e0 + V(0, .195, .010), e0 + V(.006, .235, .026), e0 + V(.012, .25, .046)], [.040, .036, .022, .010, .003], color("c8281e"), 14)
q = e0 + V(.048, .03, -.05); tubo(k, q, q + V(0, .13, -.01), .0035, "madera", 6); caja(k, q + V(0, .128, -.010), (.022, .003, .003), "metal", 0)                            # rastrillo
for i in range(5): barra(k, q + V(-.018 + i * .009, .137, -.010), (.0012, .010, .0012), "metal")
barrido(k, [ca.punto_arriba(x, -.80 + .0)[0] + Y * .005 for x in (-.16, -.11, -.06)] + [e0 + V(-.050, .024, -.02), e0 + V(-.03, .026, -.045), e0 + V(0, .026, -.054), e0 + V(.03, .026, -.045), e0 + V(.050, .024, -.02)] + [ca.punto_arriba(x, -.80)[0] + Y * .005 for x in (.06, .11, .16)], .004, "aluminio", 6, ovalo=(1, 3), giro_ref=Y)

# bidón y marcas
q, n = t.punto_costado(.93, .50, -1); disco(p, q + n * .008, n, .036, .02, "cromo", 18, bisel=.005); mallar_texto(p, "GAS", q + n * .019, Z, Y, .02, "interior_negro", .002); marca("tanque", q, -X); marca("acople", V(0, .40, 1.55), Z)
for i, (q, h) in enumerate(((V(0, 0, -1.15), Z), (V(-.70, 0, .05), X), (V(.80, 0, .10), -X), (V(-.65, 0, .95), X)), 1): marca("trepar_%d" % i, q, h)
fin("cortadora")
