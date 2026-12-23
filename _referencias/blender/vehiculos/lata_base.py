"""La LATA: el coche del pueblo (marca inventada, "Auto Lata"). Cuadrada, cuatro faros redondos y mucho cromo.
De aquí salen lata.py (sedán), lata_familiar.py, lata_cargada.py (portaequipajes) y patrullero.py (МИЛИЦИЯ)."""
from extras_autos import *
import medianos as M
from mathutils.bvhtree import BVHTree
import letras_rusas; letras_rusas.instalar(globals())
RUSO = "RussoOne-Regular.ttf"
CREMA, ROJO, OCRE = color("e6d9b8"), color("a8261c"), color("c98f2b")


def matricula(pz, centro, normal, texto, ancho=.40, alto=.105, fondo="e2ddcb", tinta="1c1c1e"):
    """Matrícula inventada: chapa clara con marco, tornillos y letras rusas."""
    n = Vector(normal).normalized(); ea = Y.cross(n).normalized(); eb = n.cross(ea); c = Vector(centro)
    extruir(pz, rect(-ancho / 2, -alto / 2, ancho / 2, alto / 2, .010), c, ea, eb, .006, color(tinta), .001)
    extruir(pz, rect(-ancho / 2 + .006, -alto / 2 + .006, ancho / 2 - .006, alto / 2 - .006, .006), c + n * .0012, ea, eb, .006, color(fondo))
    mallar_texto(pz, texto, c + n * .0045, ea, eb, alto * .56, color(tinta), .0012, fuente=RUSO, ancho_max=ancho * .84)
    for s in (-1, 1): disco(pz, c + n * .005 + ea * s * (ancho / 2 - .018), n, .005, .003, "metal", 8)


def emblema(pz, c, n, r=.045):
    """El escudo: una lata de conservas a medio abrir dentro de un aro, con su tapa levantada como una vela."""
    n = Vector(n).normalized(); ea = Y.cross(n).normalized(); eb = n.cross(ea).normalized(); c = Vector(c)
    disco(pz, c, n, r, .006, "cromo", 28, bisel=.0015); disco(pz, c + n * .0032, n, r * .84, .002, ROJO, 28)
    q = c + n * .005; k = r
    extruir(pz, rect(-.34 * k, -.52 * k, .34 * k, .18 * k, .08 * k), q, ea, eb, .004, "cromo", .001)
    for y in (-.36, -.18, 0): extruir(pz, rect(-.34 * k, y * k - .02 * k, .34 * k, y * k + .02 * k), q + n * .0022, ea, eb, .001, ROJO)
    extruir(pz, [(.30 * k, .20 * k), (-.26 * k, .30 * k), (-.12 * k, .62 * k), (.10 * k, .66 * k)], q, ea, eb, .004, "cromo", .001)


def tapete(it, x, cadera_y, cadera_z, dibujo, ancho=.40):
    """Alfombra tejida puesta sobre la butaca: se proyecta sobre el almohadón y el respaldo ya hechos."""
    b = BVHTree.FromPolygons(it.v, it.f); a = ancho / 2; nx, ny = 13, 16
    def tela(origen, eje, u, v, lu, lv, sale):
        P = {}
        for i in range(nx + 1):
            for j in range(ny + 1):
                o = origen + u * (lu * (2 * i / nx - 1)) + v * (lv * (2 * j / ny - 1)); h = b.ray_cast(o, eje, .6)
                if h[0]: P[i, j] = it.vert(h[0] - eje * sale)
        for i in range(nx):
            for j in range(ny):
                q = [P.get(k) for k in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))]
                if None in q: continue
                p0, p1, p2 = (it.v[k] for k in q[:3])
                it.cara(q if (p1 - p0).cross(p2 - p1).dot(eje) < 0 else q[::-1], dibujo(i, j))
        for i in range(nx):                                      # flecos en la punta
            if (i, 0) in P: p = it.v[P[i, 0]]; caja(it, p - v * .016 + u * .008, (.004, .003, .016) if abs(v.z) > .5 else (.004, .016, .003), CREMA, 0, pasos=1)
    it.trozo(); tela(V(x, cadera_y + .32, cadera_z - .15), V(0, -1, 0), X, V(0, 0, 1), a, .185, .010)
    it.trozo(); tela(V(x, cadera_y + .29, cadera_z - .32), V(0, 0, 1), X, V(0, 1, 0), a * .95, .225, .010)


def alfombra_dibujo(i, j):
    T = color("7c1f1a"); O = color("c49a3f"); N = color("26201f"); C = color("d9c9a0")
    if i in (0, 12) or j in (0, 15): return N
    if i in (1, 11) or j in (1, 14): return O
    d = abs(i - 6) + abs((j - 1) % 7 - 3)
    return C if d == 0 else N if d == 1 else O if d == 3 else T


def bola_de_flor(it, base):
    """La palanca con su bola transparente y la flor atrapada adentro, orgullo de cualquier conductor."""
    b = Vector(base); caja(it, b + Y * .005, (.055, .010, .065), "goma", .012)
    revolucion(it, b, V(0, 1, .08), [(.045, .01), (.032, .035), (.036, .045), (.020, .07), (.008, .085)], "goma", 14)
    q = b + V(0, .235, .035); barrido(it, bezier3(b + Y * .05, b + V(0, .12, 0), b + V(0, .16, .035), q, 6), .0065, "cromo", 8)
    c = q + Y * .026; bola(it, c, .029, color("e9b94a"), 18, 10); disco(it, q + Y * .002, Y, .014, .010, "cromo", 14)
    e = V(0, .82, .57).normalized(); u = X; w = e.cross(u).normalized()
    for k in range(6):
        t = math.pi * k / 3; p = c + e * .0265 + (u * math.cos(t) + w * math.sin(t)) * .012
        disco(it, p, (p - c).normalized(), .0068, .003, color("b3202c"), 9)
    disco(it, c + e * .0292, e, .0052, .003, color("f4ead0"), 10)
    for t in (.5, 2.6): p = c + e * .023 + (u * math.cos(t) + w * math.sin(t)) * .020; disco(it, p, (p - c).normalized(), .005, .002, color("3e6b32"), 6)


def lata(clave, familiar=False, matr="ЛОМ 13-07", milicia=False, tela="tela2"):
    empezar(); M.colores(*(("c99a2c", "274a86") if milicia else ("8fb0b5", "e6d9b8")))
    zr = 2.06; tr = lambda y0, y1: (rect(.53, y0, .775, y1, .010), [(rect(.60, y0, .675, y1), "luz_giro"), (rect(.4, y0, .60, y1), "luz_atras")], dict(costillas=3, mat_marco="cromo", marco=.011))
    cab = dict(n=(9, 5, 14), z_parabrisas=(-.80, -.34), y_bajo=.86, ancho=(.735, .605), canto=.045, corona=.026, comba_f=.06, comba_r=.045, rf=(.12, .10), rr=(.12, .10), panza=.008)
    if familiar: cab |= dict(z_luneta=(2.00, 1.74), techo=[(-.34, 1.375), (.3, 1.415), (1.1, 1.42), (1.74, 1.395)])
    else: cab |= dict(z_luneta=(1.44, 1.10), techo=[(-.34, 1.375), (.3, 1.41), (1.10, 1.375)])
    A = dict(
        cuerpo=dict(zf=-1.99, zr=zr, ancho=.81, hombro=[(-1.99, .812), (-.85, .866), (0, .88), (1.3, .885), (zr, .865)], bajo=[(-1.99, .29), (-1.5, .225), (1.5, .225), (zr, .30)],
            perfil=[(0, .055), (.14, .014), (.45, 0), (.72, .002), (.755, .013), (1, .030)], frente=[(0, .10), (.3, .035), (.55, .0), (.95, .0), (1, .02)], cola=[(0, .10), (.35, .02), (.6, 0), (1, .012)],
            ruedas=[(-1.27, .30, .345), (1.17, .30, .345)], aleta=.012, corona=.020, canto=.030, rf=(.09, .08), rr=(.09, .08), comba_f=.030, comba_r=.020, n=(10, 5, 22),
            costilla=lambda z, y: .008 * math.exp(-((y - .755) / .014) ** 2),
            bulto=lambda x, z: (.013 * math.exp(-((abs(x) - .30) / .05) ** 2) + .010 * math.exp(-(x / .16) ** 6)) * max(0, min(1, (-.80 - z) / .2)) * max(0, min(1, (z + 1.99) / .35))),
        cabina=cab, rueda=dict(r=.295, ancho=.165, llanta="clasica", seg=24), trocha=.695,
        puertas=[(-.64, .27), (.27, .99)], ventana_fija=(.99, 1.80) if familiar else (.955, 1.16), zocalo=.10, parante=.036,
        capo=(.775, -.83, .70, .69), cola="porton" if familiar else "baul", tapa_cola=(.44, .52, .50, .045) if familiar else (.70, .50, 1.50), luneta=(.11, .07, .05) if familiar else (.09, .07, .045),
        faros=[(circulo(.700, .640, .078, 28), dict(mat_marco="cromo", marco=.013)), (circulo(.520, .640, .078, 28), dict(mat_marco="cromo", marco=.013))],
        traseras=[tr(.60, .755) if not familiar else (rect(.60, .50, .775, .76, .010), [(rect(.5, .57, .9, .62), "luz_atras"), (rect(.5, .685, .9, .8), "luz_giro")], dict(costillas=4, mat_marco="cromo", marco=.011))],
        parrillas=[(rect(-.425, .565, .425, .720, .010), dict(tipo="h", n=9, mat="cromo", fondo=.05, marco=.016, grosor=.0045))],
        del_paragolpes=dict(y0=.375, y1=.475, z=-1.72, tipo="cromado", mat="cromo", sale=.045), tras_paragolpes=dict(y0=.375, y1=.475, z=1.78, tipo="cromado", mat="cromo", sale=.045),
        cadera=(.345, .555, .08), filas=[(.84, 3, "banco")], tablero=dict(tipo="clasico", mat="plastico", mat2="madera", relojes_=3), volante=dict(tipo="clasico", mat=color("e2d8bd"), gordo=.0095, r=.195, bocina_cromo=True, mat_centro="plastico"),
        tela=tela, tapiz_puerta=color("7a2f28") if not milicia else "cuero", cabezal=False, sin_palanca=True, patente=None, manijas="cromada", mat_espejo="cromo", espejos="clasico", espejo_z=.13, antena=False, motor="nafta", y_motor=.52, ancho_asiento=.47)
    R = auto(A); c, k, it, p = R.c, R.k, R.i, R.p
    # ---- cromo: moldura de la cintura, ceja de las ruedas, zócalo de goma
    linea(R, A, .600, "cromo", .016, .009, z0=-1.86, z1=1.90); linea(R, A, .345, "goma", .020, .010, z0=-.88, z1=.80)
    borde_ruedas(R, A, .010, "cromo", .006, .012)
    # máscara: marco cromado que abraza los cuatro faros y la parrilla
    f = Prisma("z", rect(-.795, .548, .795, .738, .012), -9, -1.90); dentro = Prisma("z", rect(-.783, .560, .783, .726, .010), -9, -1.90)
    c.panel(p, "cromo", [f], [dentro], corrido=.008, espesor=.014)
    for s in (-1, 1):
        q = Prisma("z", rect(*((.43, .562, .782, .724) if s > 0 else (-.782, .562, -.43, .724))), -9, -1.5)
        c.panel(p, "interior_negro", [q], [Prisma("z", circulo(s * x, .640, .080, 24), -9, -1.5) for x in (.52, .70)], corrido=.003, espesor=.004)
        o, n = c.punto_frente(s * .66, .515); extruir(p, rect(-.075, -.018, .075, .018, .008), o + n * .004, Y.cross(n).normalized(), Y, .014, "luz_giro", .003)
        # topes de goma de los paragolpes y chapita de goma del costado
        for z, nom in ((-1, "paragolpes_del"), (1, "paragolpes_tras")):
            o, n = c.punto_frente(s * .40, .43, z > 0); n = V(0, 0, z); caja(PIEZAS[nom], o + n * .085, (.022, .075, .022), "cromo", .010); caja(PIEZAS[nom], o + n * .109, (.013, .060, .006), "goma", .004)
    emblema(p, c.punto_frente(0, .643)[0] + V(0, 0, -.020), V(0, 0, -1), .050)
    # ---- nombre y calcomanías
    def cromado(pz, tx, x, y, alto, am): o, n = c.punto_frente(x, y, True); mallar_texto(pz, tx, o + n * .003, X, Y, alto, "cromo", .006, fuente=RUSO, ancho_max=am)
    yb = .70 if familiar else .795
    cromado(R.baul, "ЛАТА", -.33, yb, .045, .24); cromado(R.baul, "1300" if not familiar else "1300 UNIVERSAL", .33, yb, .028, .26)
    emblema(R.baul, *c.punto_frente(0, yb, True), .034)
    for s, l in LADOS: o, n = c.punto_costado(-.98, .70, s); mallar_texto(p, "НАРОДНАЯ", o + n * .003, Y.cross(n).normalized(), Y, .026, "cromo", .004, fuente=RUSO, ancho_max=.22)
    if not milicia:
        o, n = c.punto_frente(.0 if familiar else -.0, .515 if familiar else .535, True)
        o2, n2 = c.punto_frente(.42 if familiar else -.31, .52 if familiar else .53, True); extruir(R.baul if familiar else p, rect(-.115, -.026, .115, .026, .006), o2 + n2 * .003, X, Y, .003, color("e8dfc6"))
        mallar_texto(R.baul if familiar else p, "MY OTHER CAR\nIS A QUEUE", o2 + n2 * .005, X, Y, .038, ROJO, .001, fuente=RUSO, ancho_max=.20)
    # ---- matrículas
    d = PIEZAS["paragolpes_del"]; o, n = c.punto_frente(0, .425); n = V(0, 0, -1); matricula(d, o + n * .094, n * 1.0, matr, .36, .095)
    o, n = c.punto_frente(0, .655 if not familiar else .575, True); t = R.p if not familiar else R.baul; matricula(t, o + n * .008, n, matr, .38, .100)
    for s in (-1, 1): caja(t, o + n * .02 + V(s * .10, .068, 0), (.022, .010, .014), "cromo", .004); caja(t, o + n * .02 + V(s * .10, .057, 0), (.016, .002, .010), "luz_atras", 0, pasos=1)
    # ---- interior
    ch = V(.345, .555, .08)
    for s in (-1, 1): tapete(it, s * ch.x, ch.y, ch.z, alfombra_dibujo)
    piso = .335 if R.__dict__.get("piso") is None else R.piso
    bola_de_flor(it, V(0, piso + .075, ch.z - .32)); freno_mano(it, V(0, piso + .075, ch.z + .02))
    # espejo de adentro: banderín y dados no, que son de otro sistema: una lata colgada
    a_ = k.punto_frente(0, k.techo(-.34) - .10)[0]; m = a_ + V(0, -.065, .10); tubo(it, m, m - Y * .055, .0012, CREMA, 4)
    extruir(it, [(-.034, 0), (.034, 0), (.034, -.055), (0, -.085), (-.034, -.055)], m - Y * .055, X, Y, .002, ROJO); mallar_texto(it, "1-Е\nМЕСТО", m - Y * .083 + Z * .0015, X, Y, .030, color("e0b84a"), .0006, fuente=RUSO, ancho_max=.05)
    for i in range(7): tubo(it, m + V(-.030 + .010 * i, -.118 - .016 * (1 - abs(i - 3) / 3), 0), m + V(-.030 + .010 * i, -.140 - .016 * (1 - abs(i - 3) / 3), 0), .0014, color("e0b84a"), 4)
    # ventiladorcito de goma en el tablero y radio con su nombre
    tz = ch.z - .56; ty = c.hombro(-.80) + .035; q = V(.30, ty, tz - .10); revolucion(it, q, Y, [(.030, 0), (.028, .010), (.010, .016), (.007, .060)], "plastico", 14); h = q + Y * .078
    barrido(it, [h + V(math.cos(t) * .052, math.sin(t) * .052, .004) for t in [math.pi * i / 9 for i in range(18)]], .0028, "cromo", 5, cerrado=True); disco(it, h, Z, .013, .030, "plastico", 12)
    for i in range(3):
        t = 2.1 * i; u = V(math.cos(t), math.sin(t), 0); w = V(-math.sin(t), math.cos(t), .5).normalized(); extruir(it, [(.008, -.006), (.045, -.017), (.046, .012), (.008, .007)], h + Z * .010, u, w, .002, color("5f7a63"))
    if not milicia:
        # repisa: almohadón bordado y rollo de papel (tesoro nacional)
        yr = .895; zr_ = 1.17
        if not familiar:
            caja(it, V(0, yr - .012, zr_ + .03), (.60, .010, .15), "alfombra", .004, pasos=1); caja(it, V(-.26, yr + .055, zr_), (.13, .060, .035), color("5a2433"), .030, (X, V(0, 1, .3).normalized(), V(0, -.3, 1).normalized()), 3)
            for i in range(3): disco(it, V(.18 + .115 * i, yr + .045, zr_), Y, .050, .092, color("b9b2a2"), 18, r_int=.018)
    return R, A


def cerrar(clave, **k):
    menos_oxido(); terminar(clave, **k)


def atar(cg, YB, z, alto, x0=-.52, x1=.52, mat=color("c8b890")):
    barrido(cg, codos([V(x0, YB + .01, z), V(x0 + .08, YB + alto * .95, z), V(0, YB + alto, z), V(x1 - .08, YB + alto * .95, z), V(x1, YB + .01, z)], .05, 3), .006, mat, 5)


def portaequipajes(R, z0=-.16, z1=1.02):
    """Baca de caños con patas a la canaleta. Devuelve la altura donde apoya la carga."""
    k = R.k; rk = pieza("portaequipajes", V(0, k.techo(.4), .4), oxido=-.05); yt = lambda x, z: k.punto_arriba(x, z)[0].y; YB = max(yt(0, z) for z in (z0, .4, z1)) + .045
    for s in (-1, 1):
        x = s * .555
        for y in (YB, YB + .075): tubo(rk, V(x, y, z0), V(x, y, z1), .010, "metal", 8)
        for z in (z0 + .10, (z0 + z1) / 2, z1 - .10):
            tubo(rk, V(x, YB + .075, z), V(x, YB, z), .008, "metal", 6); g = k.punto_arriba(s * .585, z)[0]; tubo(rk, V(x, YB, z), g + V(0, .004, 0), .009, "metal", 6); caja(rk, g + V(0, .006, 0), (.022, .010, .030), "goma", .005, pasos=1)
    for y in (YB, YB + .075):
        for z in (z0, z1): tubo(rk, V(-.555, y, z), V(.555, y, z), .010, "metal", 8)
    for i in range(7): z = z0 + (z1 - z0) * (i + .5) / 7; caja(rk, V(0, YB, z), (.550, .008, .022), "madera", .003, pasos=1)
    return YB + .010
