from taller import *
# Cuerpo a cuerpo: el mango va por Y, la cabeza arriba (+Y) y el filo hacia delante (-Z).


def hoz():
    a = N.pieza("arma")
    mango(a, [(-.075, 0, .011, .013), (-.070, 0, .0155, .018), (-.05, 0, .0135, .016), (0, 0, .0150, .0175), (.05, 0, .0130, .0145), (.066, 0, .0145, .016)], "madera_y", 16)
    N.tubo(a, P(0, .062), P(0, .080), .0135, "acero", 14, r2=.010)
    N.barrido(a, [P(0, .078), P(-.004, .10), P(-.016, .135), P(-.021, .170), P(-.020, .196)], [.0060, .0055, .0050, .0045, .003], "acero", 10)
    # hoja: media luna que nace atrás, sube y vuelve hacia delante
    fuera, dentro = [], []
    for i in range(23):
        t = i / 22; w = math.radians(200 - 215 * t); R = .125
        ancho = .026 * (1 - t) ** .55 * (.55 + .45 * min(1, t * 6)) + .0008
        cx, cy = .095, .235
        fuera.append((cx + R * math.cos(w) * 1.02, cy + R * math.sin(w))); dentro.append((cx + (R - ancho) * math.cos(w) * 1.02, cy + (R - ancho) * math.sin(w)))
    secs = []
    for (f1, y1), (f2, y2) in zip(fuera, dentro):
        m = ((f1 * .35 + f2 * .65), (y1 * .35 + y2 * .65))
        secs.append([P(f1, y1, -.0016), P(m[0], m[1], -.0014), P(f2, y2, 0), P(m[0], m[1], .0014), P(f1, y1, .0016)])
    N.loft(a, secs, "acero", mats=["acero", "acero_claro", "acero_claro", "acero", "acero"])


def martillo():
    a = N.pieza("arma")
    mango(a, [(-.115, 0, .012, .015), (-.10, 0, .0145, .018), (-.04, 0, .0125, .0155), (.06, 0, .0115, .0145), (.16, 0, .0110, .0135), (.232, 0, .0120, .015)], "madera_y", 16)
    N.caja(a, P(0, .235), (.0035, .002, .010), "acero_claro", .0005)
    N.caja(a, P(0, .205), (.019, .021, .026), "acero", .005)
    N.revolucion(a, P(0, .205), ADELANTE, [(.016, .022), (.0165, .034), (.0225, .040), (.0235, .046), (.0235, .068), (.0215, .072), (0, .0725)], "acero", 8, ["acero", "acero", "acero", "acero_claro", "acero_claro", "acero_claro"])
    N.loft(a, [[P(-.024, .188, -.017), P(-.024, .188, .017), P(-.024, .222, .017), P(-.024, .222, -.017)][::-1], [P(-.082, .198, -.019), P(-.082, .198, .019), P(-.082, .203, .019), P(-.082, .203, -.019)][::-1]], "acero")
    N.revolucion(a, P(0, 0), ARRIBA, [(.0138, .02), (.0152, .021), (.0150, .030), (.0136, .031)], "rojo", 16)


def llave():
    a = N.pieza("arma")
    lado(a, [(-.012, -.13), (.012, -.13), (.0145, -.11), (.011, -.07), (.011, .13), (.016, .17), (-.016, .17), (-.011, .13), (-.011, -.07), (-.0145, -.11)], .012, "acero_claro", bisel=.003)
    lado(a, [(-.0045, -.09), (.0045, -.09), (.0045, .12), (-.0045, .12)], .0128, "rojo", bisel=.0005)
    lado(a, [(-.018, .160), (.020, .160), (.034, .180), (.030, .192), (-.004, .196), (-.006, .222), (.006, .236), (-.012, .246), (-.030, .226), (-.034, .195)], .017, "acero_claro", bisel=.003, redondo=.004)
    lado(a, [(.000, .1965), (.040, .190), (.046, .204), (.036, .226), (.026, .222), (.016, .2075), (.002, .2095)], .014, "acero", bisel=.002)
    N.revolucion(a, P(.010, .183), ADELANTE, [(0, -.011), (.0075, -.010), (.0075, .010), (0, .011)], "acero_claro", 12)
    N.revolucion(a, P(0, -.118), DERECHA, [(0, -.0064), (.0055, -.0064), (.0055, .0064), (0, .0064)], "acero_osc", 14)


def zapador():
    a = N.pieza("arma")
    mango(a, [(-.115, 0, .008, .008), (-.108, 0, .0165, .0165), (-.09, 0, .0185, .0185), (-.07, 0, .0140, .0140), (0, 0, .0145, .0145), (.13, 0, .0140, .0140), (.20, 0, .0125, .0125)], "madera_y", 16)
    N.tubo(a, P(0, .12), P(0, .215), .0158, "acero", 16, r2=.014)
    for y in (.135, .175): tornillo(a, 0, y, .0152, .0035); tornillo(a, 0, y, -.0152, .0035)
    # hoja plana mirando de lado: la cara va en X-Y; el canto afilado abajo de todo
    pol = [(-.072, .215), (.072, .215), (.078, .23), (.076, .335), (.045, .378), (0, .392), (-.045, .378), (-.076, .335), (-.078, .23)]
    rej = []
    for h, k in ((-.0014, 1), (.0014, 1)):
        rej.append([Vector((x, y, h + .010 * (1 - (x / .078) ** 2) - .004)) for x, y in pol])
    N.loft(a, rej, "verde")
    N.barrido(a, [Vector((x, y, .010 * (1 - (x / .078) ** 2) - .004)) for x, y in pol[2:9]], .0019, "acero_claro", 6)
    N.barrido(a, [P(-.009, .20), P(-.010, .26), P(-.006, .32)], [.012, .008, .002], "verde", 8, ovalo=(1, .8))


def hacha():
    a = N.pieza("arma")
    mango(a, [(-.19, .018, .011, .013), (-.178, .014, .0145, .021), (-.15, .006, .0130, .0175), (-.05, -.003, .0125, .0155), (.05, -.002, .0125, .0160), (.20, .002, .0120, .0165), (.345, 0, .0125, .019)], "madera_y", 16)
    N.revolucion(a, P(0, .24), ARRIBA, [(.0150, 0), (.0185, .002), (.0185, .030), (.0150, .032)], "rojo", 14)
    # cabeza: cuña con barba
    def corte(f, y0, y1, g): return [P(f, y0, -g), P(f, y0, g), P(f, y1, g), P(f, y1, -g)]
    N.loft(a, [corte(-.040, .292, .334, .0145), corte(-.034, .289, .337, .0165), corte(.022, .289, .337, .0165), corte(.050, .286, .340, .0095), corte(.088, .272, .348, .0048), corte(.112, .254, .354, .0022), corte(.120, .247, .357, .0002)][::-1], "acero",
           )
    N.loft(a, [corte(.100, .2628, .3515, .0037), corte(.121, .2465, .3575, .0002)][::-1], "acero_claro")
    N.caja(a, P(0, .345), (.002, .002, .014), "acero_claro", .0004)


def cano_():
    a = N.pieza("arma")
    N.tubo(a, P(0, -.14), P(0, .40), .0145, "acero", 16)
    N.revolucion(a, P(0, .385), ARRIBA, [(.0145, 0), (.0195, .002), (.0195, .030), (.0145, .032)], "laton", 8)
    N.barrido(a, N.codos([P(0, .41), P(0, .455), P(.055, .455)], .030, 6), .0165, "acero", 16)
    N.revolucion(a, P(0, .455), ADELANTE, [(.0165, .040), (.0215, .042), (.0215, .060), (.0165, .062), (.0120, .062), (.0120, .03)], "acero", 16)
    N.revolucion(a, P(0, .10), ARRIBA, [(.0146, 0), (.0152, .001), (.0152, .05), (.0146, .051)], "rojo", 16)
    for k in range(7): N.barrido(a, [P(.0150 * math.cos(w), -.075 + k * .018 + .003 * w, .0150 * math.sin(w)) for w in [j * math.pi / 6 for j in range(13)]], .0045, "tela", 6, ovalo=(.5, 1.9))


def balalaika():
    a = N.pieza("arma")
    # se agarra del mástil: la caja triangular queda arriba (+Y) y pega con el canto
    N.caja(a, P(0, .03), (.0125, .185, .0095), "madera_y", .003)
    N.caja(a, P(.0105, .045), (.0135, .20, .0022), "acero_osc", .001)
    for k in range(13): N.caja(a, P(.0132, -.13 + .026 * k), (.0130, .0006, .0008), "laton", .0002)
    lado(a, [(-.020, -.215), (.004, -.215), (.010, -.150), (-.010, -.150)], .036, "madera_y", bisel=.003)
    for s in (-1, 1):
        for y in (-.200, -.176): N.tubo(a, P(-.006, y, s * .017), P(-.006, y, s * .036), .0028, "acero_claro", 8); N.caja(a, P(-.006, y, s * .038), (.003, .0045, .0065), "baquelita", .001)
    def tri(f, e): # triángulo ancho arriba
        return [P(f, .185 - .01 * e, -.018 * e), P(f, .185 - .01 * e, .018 * e), P(f, .445 * (.6 + .4 * e) if e < 1 else .445, .165 * e), P(f, .458 if e >= 1 else .44 * (.6 + .4 * e) + .012, .15 * e), P(f, .458 if e >= 1 else .44 * (.6 + .4 * e) + .012, -.15 * e), P(f, .445 * (.6 + .4 * e) if e < 1 else .445, -.165 * e)]
    def ani(f, m): c = Vector((0, .34, 0)); return [P(f, 0) + Vector((p.x * m, .34 + (p.y - .34) * m, 0)) for p in [Vector(q) for q in tri(0, 1)]]
    N.loft(a, [ani(-.052, .55), ani(-.046, .74), ani(-.022, .97), ani(.008, 1.0)], "madera_y")
    N.loft(a, [ani(.0078, 1.012), ani(.0125, 1.012), ani(.0135, .985)], "madera_clara")
    # ribete, boca con flor pintada y puente
    b = ani(.0132, .93); N.barrido(a, b, .0011, "rojo", 5, cerrado=True)
    N.revolucion(a, P(.0136, .315), ADELANTE, [(0, -.001), (.019, -.001), (.019, .0006), (0, .0007)], "acero_osc", 20)
    N.barrido(a, [P(.0138, .315 + .021 * math.cos(w), .021 * math.sin(w)) for w in [k * math.pi / 10 for k in range(20)]], .0014, "rojo", 5, cerrado=True)
    for s in (-1, 1):
        for k in range(6):
            w = k * math.pi / 3; N.disco(a, P(.0140, .405 + .0105 * math.cos(w), s * .085 + .0105 * math.sin(w)), ADELANTE, .0062, .0009, "rojo", 10)
        N.disco(a, P(.0144, .405, s * .085), ADELANTE, .0055, .0012, color("d9a62e"), 10)
        for k in (-1, 1): N.barrido(a, N.bezier(P(.0140, .395, s * .085), P(.0140, .380, s * (.085 - k * .012)), P(.0140, .372, s * (.085 - k * .026)), 5), .0018, "verde", 5)
    N.caja(a, P(.0175, .385), (.030, .0022, .004), "baquelita", .001)
    for x in (-.007, 0, .007): N.tubo(a, P(.0165, -.150, x), P(.0215, .385, x * 1.5), .0005, "acero_claro", 4); N.tubo(a, P(.0215, .385, x * 1.5), P(.014, .456, x * 1.5), .0005, "acero_claro", 4)


def botella():
    a = N.pieza("arma")
    pf = [(0, -.120), (.030, -.120), (.0345, -.115), (.0345, .040), (.031, .058), (.016, .085), (.0135, .10), (.0130, .125), (.0155, .127), (.0155, .137), (.0125, .138)]
    N.revolucion(a, P(0, 0), ARRIBA, pf, "vidrio", 24)
    N.revolucion(a, P(0, 0), ARRIBA, [(0, -.114), (.0315, -.114), (.0315, .012), (0, .012)], color("b8862f"), 20)       # mezcla
    N.revolucion(a, P(0, 0), ARRIBA, [(.0348, -.078), (.0352, -.077), (.0352, .012), (.0348, .013)], color("e6d9b8"), 24)
    N.revolucion(a, P(0, 0), ARRIBA, [(.0353, -.012), (.0355, -.011), (.0355, .010), (.0353, .011)], color("a8261c"), 24)
    N.mallar_texto(a, "НАРОД", P(.0350, -.030), Vector((-1, 0, 0)), ARRIBA, .013, color("a8261c"), .002)
    N.mallar_texto(a, "VODKA PUEBLO", P(.0350, -.052), Vector((-1, 0, 0)), ARRIBA, .0052, color("26282c"), .001)
    t = N.pieza("trapo", P(0, .13), "arma")
    N.barrido(t, [P(0, .06), P(.002, .10), P(0, .137), P(.004, .150), P(.018, .163), P(.034, .152), P(.042, .128)], [.008, .010, .0115, .015, .016, .014, .007], "tela", 9, ovalo=(1, .7))
    N.marca("llama", P(.030, .165))


def balas_pistola():
    a = N.pieza("arma")
    N.caja(a, P(0, .016), (.034, .016, .024), "carton", .0015)
    N.caja(a, P(.0243, .016), (.028, .011, .0004), color("a8261c"), .0001)
    N.mallar_texto(a, "ПАТРОНЫ", P(.0246, .016), Vector((-1, 0, 0)), ARRIBA, .008, color("e6d9b8"), .001, ancho_max=.05)
    for i in range(6):
        for j in range(4): _bala(a, Vector((-.026 + i * .0104, .030, -.0155 + j * .0104)), ARRIBA, .0042, .006, .007)
    _bala(a, Vector((.05, .0045, .006)), Vector((.4, 0, 1)), .0045, .018, .010); _bala(a, Vector((.046, .0045, -.018)), Vector((-1, 0, .3)), .0045, .018, .010)


def _bala(a, c, eje, r, casq, punta, mat="laton", mpunta="cobre"):
    N.revolucion(a, c, eje, [(0, 0), (r * 1.05, 0), (r * 1.05, .0012), (r * .9, .0016), (r, .0022), (r, casq), (r * .88, casq + .0004), (r * .8, casq + punta * .45), (r * .45, casq + punta * .85), (0, casq + punta)], mat, 12,
                 [mat] * 5 + [mpunta] * 4)


def cartuchos():
    a = N.pieza("arma")
    N.caja(a, P(0, .022), (.040, .022, .030), "carton", .0015)
    N.caja(a, P(.0303, .022), (.034, .015, .0004), color("4d5f45"), .0001)
    N.mallar_texto(a, "ДРОБЬ", P(.0306, .022), Vector((-1, 0, 0)), ARRIBA, .012, color("e6d9b8"), .001, ancho_max=.055)
    def uno(c, e): N.revolucion(a, c, e, [(0, 0), (.0098, 0), (.0098, .0015), (.0088, .002), (.0088, .016), (.0085, .0162), (.0085, .055), (.0070, .058), (0, .0575)], "laton", 16, ["laton"] * 4 + ["rojo"] * 4)
    for i in range(4):
        for j in range(3): N.revolucion(a, Vector((-.029 + i * .0193, .043, -.0195 + j * .0195)), ARRIBA, [(0, 0), (.0092, 0), (.0092, .0035), (.0085, .0042), (0, .0044)], "laton", 14)
    uno(Vector((.062, .009, .03)), Vector((-.25, 0, -1))); uno(Vector((.052, .009, .045)), Vector((-1, 0, .15)))


def balas_fusil():
    a = N.pieza("arma")                                                                    # dos peines de cinco
    for q, (z, g) in enumerate(((0, 0), (.032, .25))):
        for i in range(5):
            e = Vector((math.sin(g), 0, -math.cos(g))); d = Vector((math.cos(g), 0, math.sin(g)))
            _bala(a, Vector((0, .0065, z + .02)) + d * (-.024 + i * .0121) , e, .0056, .040, .024)
        N.caja(a, Vector((0, .0065, z + .0225)), (.033, .0072, .0022), "acero_claro", .001, (Vector((math.cos(g), 0, math.sin(g))), ARRIBA, Vector((-math.sin(g), 0, math.cos(g)))))
