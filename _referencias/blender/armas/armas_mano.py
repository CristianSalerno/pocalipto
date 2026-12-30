from taller import *
# Armas de mano que se encuentran por ahí: cuchillos, espadas, hachas y cosas de la casa y del taller.
# Igual que armas_golpe.py: el origen es el centro de la palma, el mango va por Y y el filo hacia delante (-Z).
# Las de dos manos llevan la marca "mano_izq" donde apoya la izquierda.


def hoja(a, filas, mat="acero_claro", filo="acero_claro", bisel=.62):
    """Hoja de un solo filo: [(y, f_lomo, f_filo, medio_grosor)] de abajo a arriba."""
    secs = []
    for y, l, f, g in filas:
        m = l + (f - l) * bisel
        secs.append([P(l, y, g), P(m, y, g * .92), P(f, y, 0), P(m, y, -g * .92), P(l, y, -g)])
    N.loft(a, secs, mat, mats=[mat, filo, filo, mat, mat])


def remaches(a, ys, x, f=0.0, r=.0032, mat="laton"):
    for y in ys:
        tornillo(a, f, y, x, r, mat); tornillo(a, f, y, -x, r, mat)


def aro(a, y, r, alto, mat, seg=14, f=0.0):
    N.revolucion(a, P(f, y), ARRIBA, [(r * .8, 0), (r, .0015), (r, alto - .0015), (r * .8, alto)], mat, seg)


def cinta(a, y0, vueltas, r, mat="tela", paso=.016, rf=None, f=0.0):
    """Tela enrollada en el mango, bien pegada. r = medio ancho en X, rf = medio largo hacia delante."""
    rf = rf or r
    for k in range(vueltas):
        N.barrido(a, [P(f + rf * math.cos(w), y0 + k * paso + paso * .9 * w / math.tau, r * math.sin(w)) for w in [j * math.pi / 6 for j in range(13)]], .0030, mat, 6, ovalo=(paso * .52 / .0030, .6), giro_ref=(0, 1, 0))


def letrero(a, texto, f, y, x, alto, mat, largo=None):
    """Letras a lo largo de la hoja o del palo (se leen de abajo a arriba), en las dos caras."""
    for s in (1, -1):
        N.mallar_texto(a, texto, P(f, y, x * s), ARRIBA, Vector((0, 0, s)), alto, mat, .0008, ancho_max=largo)


def cuchillo():
    a = N.pieza("arma")
    mango(a, [(-.066, .004, .0085, .012), (-.060, .004, .0110, .0165), (-.035, .001, .0105, .0145), (0, 0, .0112, .0150), (.035, 0, .0100, .0130), (.056, .001, .0100, .0145)], "madera_y", 16)
    N.caja(a, P(.001, .0605), (.0090, .0055, .0150), "acero", .002)
    remaches(a, (-.042, -.004, .034), .0104)
    hoja(a, [(.064, -.013, .014, .0013), (.072, -.013, .026, .0013), (.120, -.013, .027, .0012), (.170, -.012, .024, .0011), (.205, -.009, .017, .0009), (.232, -.003, .008, .0006), (.246, .002, .003, .0002)])


def bayoneta():
    a = N.pieza("arma")
    mango(a, [(-.064, 0, .0115, .0165), (-.058, 0, .0135, .0185), (-.02, 0, .0125, .0160), (.02, 0, .0125, .0160), (.052, 0, .0130, .0175)], "baquelita", 16, 3.2)
    N.caja(a, P(0, -.070), (.0115, .0070, .0170), "acero_osc", .002)
    for k in range(5): N.caja(a, P(.0155, -.03 + .015 * k), (.0100, .0022, .0030), "acero_osc", .0008)
    remaches(a, (-.044, .040), .0128, mat="acero_claro")
    N.caja(a, P(.004, .058), (.0085, .0040, .0290), "acero_osc", .0015)
    N.barrido(a, [P(-.034 + .0125 * math.cos(w), .058, .0125 * math.sin(w)) for w in [k * math.pi / 8 for k in range(16)]], .0032, "acero_osc", 6, cerrado=True)
    hoja(a, [(.061, -.013, .015, .0021), (.175, -.013, .015, .0021), (.200, -.0085, .0145, .0019), (.225, -.0015, .0115, .0013), (.243, .0045, .0065, .0003)], "acero", bisel=.55)
    for s in (1, -1): N.caja(a, P(-.004, .120, s * .0021), (.0004, .050, .0028), "acero_osc", .0002)


def cuchilla():
    a = N.pieza("arma")
    mango(a, [(-.074, .002, .0100, .0125), (-.066, .002, .0135, .0175), (-.03, 0, .0125, .0150), (.02, 0, .0125, .0155), (.056, 0, .0115, .0140)], "madera_y", 16)
    aro(a, .050, .0160, .012, "laton")
    remaches(a, (-.045, .015), .0124)
    N.tubo(a, P(0, .055), P(-.002, .092), .0068, "acero", 10)
    hoja(a, [(.082, -.018, .060, .0024), (.086, -.022, .074, .0025), (.180, -.024, .080, .0025), (.262, -.024, .080, .0025), (.268, -.020, .074, .0024)], "acero", bisel=.80)
    for s in (1, -1): N.disco(a, P(-.006, .246, s * .0025), Vector((s, 0, 0)), .0075, .0008, "acero_osc", 14)
    letrero(a, "СТОЛОВАЯ №4", .022, .170, .0026, .017, "acero_osc", .125)


def sable():
    a = N.pieza("arma")                                       # shashka cosaca: sin guarda, pomo partido y borla
    mango(a, [(-.070, -.004, .0100, .0130), (-.040, 0, .0110, .0135), (0, .001, .0118, .0140), (.040, 0, .0110, .0135), (.070, 0, .0115, .0150)], "madera_y", 16)
    for k in range(6): aro(a, -.045 + .018 * k, .0148, .0030, "laton", f=.0003)
    N.revolucion(a, P(0, .068), ARRIBA, [(.012, 0), (.0175, .002), (.0175, .011), (.013, .014)], "laton", 16)
    N.barrido(a, [P(-.004, -.066), P(-.008, -.084), P(.002, -.104), P(.016, -.112)], [.0125, .0135, .0120, .0065], "laton", 12, ovalo=(.85, 1.15))
    N.barrido(a, [P(-.006, -.085), P(-.018, -.098), P(-.026, -.110)], [.0095, .0080, .0045], "laton", 10)
    N.barrido(a, [P(-.012, -.100), P(-.022, -.125), P(-.018, -.150)], .0018, "rojo", 6)
    N.revolucion(a, P(-.018, -.205), ARRIBA, [(0, 0), (.0105, .001), (.0085, .030), (.0060, .046), (.0075, .052), (.0040, .060), (0, .061)], "rojo", 12)
    filas = []
    for i in range(15):
        t = i / 14; y = .080 + .735 * t; c = .010 * t - .105 * t * t
        an = .0165 * (1 - .22 * t) * (1 if t < .88 else max(.04, ((1 - t) / .12) ** .55))
        filas.append((y, c - an, c + an - (0 if t < .88 else -.004), .0024 * (1 - .55 * t)))
    hoja(a, filas, "acero_claro", bisel=.58)
    for s in (1, -1):
        N.barrido(a, [P(.010 * t - .105 * t * t - .0065, .080 + .735 * t, s * .0024 * (1 - .55 * t)) for t in [k / 10 * .72 + .03 for k in range(11)]], .0016, "acero_osc", 5, ovalo=(.35, 1.2))


def espadon():
    a = N.pieza("arma")                                       # espada de bogatir, de utilería (pesa como si no lo fuera)
    mango(a, [(-.185, 0, .0125, .0135), (-.120, 0, .0145, .0155), (-.050, 0, .0132, .0142), (0, 0, .0142, .0152), (.072, 0, .0132, .0142)], "madera_y", 16)
    cinta(a, -.170, 15, .0140, color("5a1a14"), .0158)
    N.revolucion(a, P(0, -.212), ADELANTE, [(0, -.012), (.024, -.012), (.028, -.007), (.028, .007), (.024, .012), (0, .012)], "laton", 20)
    for s in (1, -1):
        est = [((.017 if k % 2 == 0 else .0072) * math.sin(k * math.pi / 5), -.212 + (.017 if k % 2 == 0 else .0072) * math.cos(k * math.pi / 5)) for k in range(10)]
        N.extruir(a, est, P(s * .0125, 0), Vector((-s, 0, 0)), ARRIBA, .0030, "rojo", .0006)
    N.barrido(a, [P(-.125, .100), P(-.075, .086), P(0, .082), P(.075, .086), P(.125, .100)], [.0100, .0085, .0110, .0085, .0100], "laton", 12, ovalo=(1, 1))
    for s in (1, -1): N.revolucion(a, P(s * .125, .100), ADELANTE * s, [(.006, -.004), (.0145, .002), (.0145, .010), (.008, .016), (0, .017)], "laton", 14)
    filas = [(.088, .0330, .0044), (.30, .0315, .0042), (.60, .0280, .0036), (.80, .0245, .0030), (.875, .0170, .0022), (.925, .0010, .0003)]
    N.loft(a, [[P(-w * .45, y, g), P(w * .45, y, g), P(w, y, 0), P(w * .45, y, -g), P(-w * .45, y, -g), P(-w, y, 0)] for y, w, g in filas], "acero", mats=["acero", "acero_claro", "acero_claro", "acero", "acero_claro", "acero_claro"])
    letrero(a, "БОГАТЫРЬ", 0, .275, .0044, .024, "laton", .26)
    N.marca("mano_izq", P(0, -.125))


def _cabeza_hacha(a, y, k, filo_y, atras, mat, largo):
    """Cabeza de hacha: y = centro, k = medio alto del ojo, filo_y = (abajo, arriba) del filo, largo = hasta dónde llega."""
    def corte(f, y0, y1, g): return [P(f, y0, -g), P(f, y0, g), P(f, y1, g), P(f, y1, -g)]
    b, t = filo_y
    N.loft(a, [corte(atras, y - k * .9, y + k * .9, .0125), corte(atras + .005, y - k, y + k, .0145), corte(.018, y - k, y + k, .0145),
               corte(largo * .55, y - k * 1.1, y + k * 1.05, .0080), corte(largo * .86, y + (b - y) * .85, y + (t - y) * .92, .0038)][::-1], mat)
    N.loft(a, [corte(largo * .845, y + (b - y) * .84, y + (t - y) * .915, .0040), corte(largo, b, t, .0003)][::-1], "acero_claro")


def hachuela():
    a = N.pieza("arma")
    mango(a, [(-.112, .012, .0110, .0130), (-.102, .010, .0140, .0195), (-.075, .003, .0125, .0160), (0, 0, .0125, .0155), (.10, .001, .0115, .0150), (.262, 0, .0115, .0160)], "madera_clara", 16)
    _cabeza_hacha(a, .228, .023, (.182, .262), -.030, "acero", .092)
    N.caja(a, P(0, .262), (.0018, .002, .012), "acero_claro", .0004)
    cinta(a, -.066, 6, .0122, "tela", .0165, .0156)
    N.barrido(a, [P(.010, -.098, .012), P(.030, -.115, .010), P(.028, -.140, .002), P(.012, -.128, -.008), P(.010, -.100, -.012)], .0018, "tela", 6)


def hacha_bombero():
    a = N.pieza("arma")
    mango(a, [(-.235, .016, .0120, .0140), (-.220, .013, .0155, .0215), (-.185, .004, .0135, .0175), (-.05, -.002, .0130, .0160), (.10, 0, .0130, .0165), (.30, .001, .0125, .0170), (.462, 0, .0130, .0185)], "madera_clara", 16)
    for y, h in ((.255, .024), (.300, .024)): N.loft(a, [N.superelipse(P(.001, y + q), DERECHA, ADELANTE, .0136, .0182, 2.4, 16) for q in (0, h)], "rojo")
    _cabeza_hacha(a, .425, .030, (.362, .484), -.030, "rojo", .135)
    # pico de atrás, curvado hacia abajo
    def corte(f, y, h, g): return [P(f, y - h, -g), P(f, y - h, g), P(f, y + h, g), P(f, y + h, -g)]
    N.loft(a, [corte(-.026, .425, .025, .0125), corte(-.065, .422, .015, .0085), corte(-.098, .414, .0085, .0055)], "rojo")
    N.loft(a, [corte(-.095, .4148, .0092, .0058), corte(-.138, .398, .0008, .0008)], "acero_claro")
    letrero(a, "01", .032, .425, .0125, .030, color("e6d9b8"))
    N.marca("mano_izq", P(.004, -.170))


def palanca():
    a = N.pieza("arma")
    eje = N.codos([P(0, -.165), P(0, .425), P(.004, .492), P(.070, .492), P(.098, .440)], .030, 7)
    N.barrido(a, eje, [.0100] * (len(eje) - 1) + [.0080], "rojo", 6)
    # uña partida arriba y cincel abajo
    for s in (1, -1):
        N.loft(a, [[P(.092 + f, .452 - y, s * .0060 + x) for f, x in ((.007, -.0050), (.007, .0050), (-.007, .0050), (-.007, -.0050))] for f, y in ((0, 0),)] +
                  [[P(.108 + f * .5, .420 + f * .2, s * .0085 + x) for f, x in ((.007, -.0045), (.007, .0045), (-.007, .0045), (-.007, -.0045))]] +
                  [[P(.122 + f * .1, .392, s * .0100 + x) for f, x in ((.007, -.0035), (.007, .0035), (-.007, .0035), (-.007, -.0035))]], "acero_claro")
    N.loft(a, [[P(-.012 + f, y, x) for f, x in ((-b, -w), (-b, w), (b, w), (b, -w))][::-1] for y, b, w in ((-.222, .0008, .0170), (-.190, .0045, .0140))] +
              [[P(f, -.155, x) for f, x in ((-.0088, -.0088), (-.0088, .0088), (.0088, .0088), (.0088, -.0088))][::-1]], "acero_claro")


def cabilla():
    a = N.pieza("arma")                                       # hierro de obra con un pedazo de hormigón pegado
    eje = [P(0, -.225), P(.003, -.10), P(0, 0), P(-.004, .15), P(.002, .30), P(.010, .43), P(.004, .52), P(-.010, .575)]
    N.barrido(a, eje, .0088, color("6e3f2a"), 10)
    for k in range(26):
        y = -.215 + k * .0135 + (.115 if k > 13 else 0)
        aro(a, y, .0108, .0050, color("6e3f2a"), 8, f=.002 if y > .3 else -.001)
    cinta(a, -.165, 5, .0100, "tela", .0165); cinta(a, -.040, 5, .0100, "tela", .0165)
    import random
    az = random.Random(7); secs = []
    for y, r in ((.355, .018), (.368, .040), (.400, .056), (.440, .061), (.480, .055), (.505, .042), (.518, .016)):
        secs.append([P(.007 + r * az.uniform(.80, 1.16) * math.sin(w), y + az.uniform(-.006, .006), r * az.uniform(.80, 1.16) * math.cos(w)) for w in [k * math.tau / 9 for k in range(9)]])
    N.loft(a, secs, color("8f8b82"))
    for f, y, x, r in ((.055, .43, .02, .011), (-.045, .46, .03, .012), (.02, .39, -.048, .010), (.03, .488, -.035, .009)):
        N.revolucion(a, P(f, y, x), Vector((.3, 1, .2)).normalized(), [(0, -r), (r * .8, -r * .5), (r, 0), (r * .7, r * .6), (0, r * .9)], color("b3aa98"), 6)
    N.barrido(a, [P(-.010, .500, .030), P(-.030, .545, .044), P(-.022, .575, .050)], .0040, color("6e3f2a"), 6)
    N.marca("mano_izq", P(.002, -.125))


def tabla():
    a = N.pieza("arma")
    def corte(y, w, g, d=0.0): return [P(-g, y - d, w), P(g, y - d, w), P(g, y + d, -w), P(-g, y + d, -w)]
    N.loft(a, [corte(-.150, .0170, .0105), corte(.070, .0175, .0110), corte(.115, .0440, .0115), corte(.440, .0445, .0115), corte(.500, .0435, .0110, .022)], "madera_clara")
    for k, (x, l) in enumerate(((.030, .045), (.012, .075), (-.010, .040), (-.026, .085), (-.036, .030))):      # punta astillada
        N.loft(a, [[P(-.009, .470, x + .008), P(.009, .470, x + .008), P(.009, .470, x - .008), P(-.009, .470, x - .008)], [P(-.001, .485 + l, x + .001), P(.001, .485 + l, x + .001), P(.001, .485 + l, x - .001), P(-.001, .485 + l, x - .001)]], "madera_clara")
    for k in range(9): N.caja(a, P(0, -.110 + .0175 * k), (.0125 + .0006 * (k % 2), .0090, .0188 + .0006 * (k % 2)), "tela", .0025)
    for x, y, dx, dy in ((.022, .405, .006, .010), (-.020, .420, -.008, .004), (.004, .355, .004, -.010), (-.026, .325, -.004, .012), (.028, .300, .010, .002), (-.004, .455, 0, .014)):
        N.tubo(a, P(-.012, y, x), P(.030, y + dy * .4, x + dx * .4), .0022, "acero", 6); N.tubo(a, P(.030, y + dy * .4, x + dx * .4), P(.056, y + dy, x + dx), .0022, "acero_claro", 6, r2=.0003)
        N.disco(a, P(-.0125, y, x), -ADELANTE, .0050, .0016, "acero", 8)


def sarten():
    a = N.pieza("arma")
    mango(a, [(-.080, 0, .0070, .0080), (-.072, 0, .0110, .0145), (-.03, 0, .0100, .0125), (.03, 0, .0100, .0125), (.072, 0, .0090, .0105)], "baquelita", 14)
    N.barrido(a, [P(0, .068), P(-.002, .110), P(-.006, .150)], [.0075, .0070, .0085], "acero", 8, ovalo=(1.4, .7))
    pf = [(0, .013), (.088, .013), (.110, -.022), (.1150, -.0245), (.1165, -.0205), (.0965, .0165), (.0915, .0200), (0, .0200)]
    N.revolucion(a, P(0, .258), ADELANTE, pf, "acero_osc", 30, ["acero_osc"] * 7)
    for r in (.078, .058): N.barrido(a, [P(.0200, .258 + r * math.cos(w), r * math.sin(w)) for w in [k * math.pi / 14 for k in range(28)]], .0014, "acero", 5, cerrado=True)
    for s in (1, -1): tornillo(a, -.004, .150, s * .006, .0035)
    # un huevo frito que nadie pudo despegar
    huevo = [(.034 * (1 + .22 * math.sin(3 * w + .6) + .10 * math.sin(5 * w)) * math.cos(w) + .012, .034 * (1 + .22 * math.sin(3 * w + .6) + .10 * math.sin(5 * w)) * math.sin(w) + .270) for w in [k * math.tau / 26 for k in range(26)]]
    N.extruir(a, huevo, P(.0115, 0), DERECHA, ARRIBA, .0030, color("efe9da"), .0010)
    N.revolucion(a, P(.0115, .272, .012), -ADELANTE, [(.0135, 0), (.0120, .005), (.0070, .008), (0, .009)], color("e0a020"), 14)


def maza():
    a = N.pieza("arma")
    mango(a, [(-.255, 0, .0120, .0130), (-.240, 0, .0160, .0185), (-.20, 0, .0140, .0160), (0, 0, .0135, .0155), (.25, 0, .0140, .0160), (.452, 0, .0145, .0170)], "madera_y", 16)
    N.caja(a, P(0, .410), (.030, .032, .036), "acero_osc", .006)
    for s in (1, -1):
        N.revolucion(a, P(0, .410), ADELANTE * s, [(.030, .030), (.0385, .044), (.0385, .076), (.0345, .084), (0, .085)], "acero_osc", 8, ["acero_osc", "acero_osc", "acero_claro", "acero_claro"])
    N.caja(a, P(0, .452), (.003, .003, .012), "acero_claro", .0005)
    N.revolucion(a, P(0, .345), ARRIBA, [(.0145, 0), (.0185, .002), (.0185, .028), (.0145, .030)], "goma", 14)
    letrero(a, "10 KG", 0, .410, .0300, .026, color("e6d9b8"), .055)
    N.marca("mano_izq", P(0, -.185))


def hockey():
    a = N.pieza("arma")
    N.caja(a, P(0, .235), (.0105, .515, .0150), "madera_clara", .003)
    N.caja(a, P(0, -.282), (.0125, .010, .0175), "tela", .003)
    cinta(a, -.262, 17, .0112, "tela", .0175, .0158)
    N.caja(a, P(0, .43), (.0108, .060, .0153), "rojo", .003); N.caja(a, P(0, .10), (.0108, .016, .0153), "rojo", .003)
    # pala: sale hacia delante, un poco abierta
    pts = [(0, .735, .0105, .0150), (.030, .772, .0085, .0260), (.080, .795, .0062, .0330), (.160, .806, .0050, .0350), (.235, .808, .0042, .0330), (.262, .806, .0030, .0230)]
    secs = []
    for k, (f, y, g, h) in enumerate(pts):
        t = Vector((.55, .83)) if k == 0 else Vector((1, .12)) if k > 1 else Vector((.85, .5)); t.normalize(); u = Vector((-t.y, t.x)); d = -.028 * max(0, (f - .05) / .21) ** 1.6
        secs.append([P(f + u.x * h, y + u.y * h, d + g), P(f + u.x * h, y + u.y * h, d - g), P(f - u.x * h, y - u.y * h, d - g), P(f - u.x * h, y - u.y * h, d + g)])
    N.loft(a, secs, "madera_clara")
    for f in (.110, .135, .160, .185, .210):
        d = -.028 * ((f - .05) / .21) ** 1.6; N.caja(a, P(f, .806 - (.002 if f < .14 else 0), d), (.0062, .0365, .0110), "goma", .002)
    letrero(a, "ЗАВОД №4", 0, .262, .0106, .019, "rojo", .20)
    N.marca("mano_izq", P(0, -.200))


def senal():
    a = N.pieza("arma")
    N.tubo(a, P(0, -.285), P(0, .800), .0145, "acero_claro", 14)
    N.revolucion(a, P(0, -.300), ARRIBA, [(0, 0), (.016, .001), (.024, .016), (.020, .034), (.0145, .040)], color("8f8b82"), 9)
    def octo(r): return [(r * math.cos(math.pi / 8 + k * math.pi / 4), .640 + r * math.sin(math.pi / 8 + k * math.pi / 4)) for k in range(8)]
    N.extruir(a, octo(.182), P(.0170, 0), DERECHA, ARRIBA, .0030, color("e8e2d2"), .0010)
    N.extruir(a, octo(.168), P(.0188, 0), DERECHA, ARRIBA, .0010, "rojo", .0003)
    N.extruir(a, octo(.176), P(.0150, 0), DERECHA, ARRIBA, .0012, "acero", .0004)
    N.mallar_texto(a, "СТОП", P(.0196, .640), Vector((-1, 0, 0)), ARRIBA, .098, color("e8e2d2"), .0010, ancho_max=.27)
    for y in (.560, .720):
        N.caja(a, P(-.002, y), (.024, .0085, .0165), "acero", .002)
        for s in (1, -1): N.disco(a, P(.0200, y + (.04 if y > .64 else -.04), s * .0), ADELANTE, .0060, .0030, "acero_claro", 8)
    cinta(a, -.235, 6, .0146, "tela", .0175); cinta(a, -.045, 6, .0146, "tela", .0175)
    N.marca("mano_izq", P(0, -.190))


def rodillo():
    a = N.pieza("arma")
    pf = [(0, -.066), (.0100, -.064), (.0155, -.052), (.0150, -.030), (.0165, 0), (.0150, .030), (.0115, .052), (.0100, .062), (.0100, .066), (.0290, .068), (.0325, .075), (.0325, .310), (.0290, .317), (.0100, .319), (.0100, .324), (.0135, .340), (.0160, .370), (.0150, .400), (.0090, .416), (0, .418)]
    N.revolucion(a, P(0, 0), ARRIBA, pf, "madera_clara", 20)
    for y in (.084, .296): N.revolucion(a, P(0, y), ARRIBA, [(.0322, 0), (.0330, .0006), (.0330, .0045), (.0322, .005)], "rojo", 20)
    for w, y, r in ((.4, .17, .013), (1.3, .23, .010), (2.7, .15, .012), (4.0, .21, .014), (5.2, .26, .010)):      # harina
        d = Vector((math.sin(w), 0, math.cos(w))); N.revolucion(a, Vector((0, y, 0)) + d * .0312, d, [(r, 0), (r * .6, .0016), (0, .0020)], color("ece6d8"), 9)


def sopapa():
    a = N.pieza("arma")
    mango(a, [(-.118, 0, .0060, .0060), (-.112, 0, .0125, .0125), (0, 0, .0128, .0128), (.30, 0, .0122, .0122), (.352, 0, .0135, .0135)], "madera_clara", 14, 2.0)
    pf = [(.0135, .318), (.0215, .322), (.0235, .345), (.0300, .358), (.0520, .372), (.0660, .400), (.0700, .432), (.0740, .438), (.0740, .447), (.0680, .449), (.0640, .444), (.0590, .408), (.0450, .384), (0, .372)]
    N.revolucion(a, P(0, 0), ARRIBA, pf, color("9c3a22"), 26)
    for y, r in ((.330, .0226), (.392, .0635)): N.barrido(a, [P(r * math.cos(w), y, r * math.sin(w)) for w in [k * math.pi / 12 for k in range(24)]], .0022, color("7d2c19"), 5, cerrado=True)
    N.revolucion(a, P(0, -.090), ARRIBA, [(.0126, 0), (.0132, .001), (.0132, .018), (.0126, .019)], "rojo", 14)
