from taller import *


def comisaria():
    """Pistola de época: cachas de baquelita con estrella, corredera aparte."""
    a = N.pieza("arma")
    N.caja(a, P(.052, .034), (.0115, .0095, .078), "acero", .003)                         # armazón
    lado(a, [(-.034, .036), (.022, .036), (.016, -.058), (-.044, -.058)], .022, "acero", redondo=.006, bisel=.004)
    for s in (-1, 1):
        lado(a, [(-.030, .022), (.014, .022), (.010, -.052), (-.039, -.052)], .006, "baquelita", s * .0125, .0022, .008)
        est = [(-.013 + (.0095 if k % 2 == 0 else .0042) * math.sin(k * math.pi / 5), -.014 + (.0095 if k % 2 == 0 else .0042) * math.cos(k * math.pi / 5)) for k in range(10)]
        lado(a, est, .0016, "rojo", s * .0160, .0003)
        for y in (.012, -.044): tornillo(a, -.012 + y * .1, y, s * .0154)
    guardamonte(a, .020, .066, .027, .026)
    N.caja(a, P(-.028, -.061), (.0105, .004, .016), "acero_osc", .002)
    c = N.pieza("corredera", P(.05, .054), "arma")
    lado(c, [(-.036, .044), (.128, .044), (.128, .064), (.122, .070), (-.028, .070), (-.036, .062)], .0245, "acero", bisel=.0035)
    for s in (-1, 1):
        for k in range(8): N.caja(c, P(-.030 + k * .0042, .057, s * .0123), (.0009, .0095, .0011), "acero_osc", .0004)
    N.caja(c, P(.06, .0655, .0095), (.0035, .0045, .016), "acero_claro", .0008)              # ventana
    N.caja(c, P(.121, .0725), (.0016, .003, .005), "acero_osc", .0007)
    for s in (-1, 1): N.caja(c, P(-.027, .0725, s * .0042), (.0022, .003, .0035), "acero_osc", .0007)
    cano(a, .05, .136, .056, .0072, "acero_claro")
    m = N.pieza("martillo", P(-.032, .046), "arma")
    N.barrido(m, N.bezier(P(-.032, .044), P(-.041, .055), P(-.047, .062), 4), [.0035, .0035, .0036, .0042, .0046], "acero", 8)
    g = N.pieza("cargador", P(-.016, -.05), "arma")
    lado(g, [(-.022, .03), (.010, .03), (.004, -.063), (-.038, -.063)], .016, "acero_claro", bisel=.002)
    lado(g, [(-.042, -.061), (.012, -.061), (.012, -.068), (-.044, -.068)], .025, "baquelita", bisel=.002)
    gatillo("arma", .034, .028, .02)
    N.marca("boca", P(.137, .056)); N.marca("recamara", P(.05, .066, .012)); N.marca("mano_izq", P(-.004, -.004, -.02))


def revolver():
    a = N.pieza("arma")
    mango(a, [(-.066, -.030, .013, .021), (-.056, -.028, .0165, .024), (-.03, -.016, .0155, .019), (0, -.004, .0145, .0175), (.022, .002, .0125, .017), (.032, .004, .011, .018)], "madera_y", 16)
    for s in (-1, 1): tornillo(a, -.012, -.012, s * .0148, .004, "laton")
    N.barrido(a, [P(-.040, -.070), P(-.022, -.071)], .0035, "acero_claro", 8)
    N.barrido(a, [P(-.031, -.082 + .009 * math.cos(w), .009 * math.sin(w)) for w in [k * math.pi / 6 for k in range(12)]], .0016, "acero_claro", 6, cerrado=True)
    # armazón con el hueco del tambor
    lado(a, [(-.022, .026), (.032, .024), (.032, .078), (.012, .084), (-.012, .070), (-.022, .050)], .016, "acero", bisel=.003, redondo=.006)
    lado(a, [(.028, .020), (.092, .026), (.092, .036), (.028, .034)], .015, "acero", bisel=.0025)
    lado(a, [(.010, .078), (.096, .078), (.096, .086), (.012, .086)], .012, "acero", bisel=.002)
    lado(a, [(.078, .028), (.100, .034), (.100, .086), (.078, .086)], .017, "acero", bisel=.003, redondo=.004)
    cano(a, .095, .205, .071, .0088, "acero", r2=.0075, seg=16)
    N.revolucion(a, P(.104, .071), ADELANTE, [(.0088, -.006), (.0112, -.004), (.0112, .004), (.0088, .006)], "acero", 16)
    N.tubo(a, P(.095, .050), P(.168, .050), .0038, "acero_claro", 10)                       # varilla expulsora
    N.bola(a, P(.17, .050), .0055, "acero_claro", 10, 6)
    lado(a, [(.186, .078), (.202, .078), (.199, .089), (.190, .089)], .003, "acero", bisel=.0008)
    guardamonte(a, .012, .060, .024, .030)
    gatillo("arma", .032, .026, .022)
    t = N.pieza("tambor", P(.055, .053), "arma")
    N.revolucion(t, P(.055, .053), ADELANTE, [(0, -.0215), (.0185, -.0215), (.0198, -.020), (.0198, .018), (.0182, .0215), (0, .0215)], "acero", 28)
    for k in range(7):
        w = 2 * math.pi * k / 7; x, y = .0128 * math.sin(w), .0128 * math.cos(w)
        N.tubo(t, P(.0325, .053 + y, x), P(.0342, .053 + y, x), .0050, "laton", 10)
        N.tubo(t, P(.0764, .053 + y, x), P(.0769, .053 + y, x), .0040, "acero_osc", 10)
        w += math.pi / 7; x, y = .0196 * math.sin(w), .0196 * math.cos(w)
        N.tubo(t, P(.052, .053 + y, x), P(.0768, .053 + y, x), .0028, "acero_osc", 8)       # estrías
    m = N.pieza("martillo", P(-.010, .062), "arma")
    N.barrido(m, N.bezier3(P(-.006, .060), P(-.010, .078), P(-.018, .082), P(-.030, .083), 6), [.0045, .0045, .004, .0036, .0035, .004, .0045], "acero_claro", 8)
    N.marca("boca", P(.206, .071)); N.marca("recamara", P(.05, .05, .02)); N.marca("mano_izq", P(-.004, -.004, -.02))


def _culata(a, mat, base, atras, cae, muneca=(.0165, .021)):
    """Culata clásica de una pieza: sale de la muñeca (origen) hacia atrás."""
    w, h = muneca
    cuerpo(a, [(.060, base, .019, .024), (.035, base - .012, .0175, .022), (.010, base * .30, w, h), (-.020, -.004, w, h * 1.05), (-.055, -.010 - cae * .10, .0185, .028),
               (-.11, -.012 - cae * .3, .020, .037), (-.19, -.018 - cae * .6, .021, .046), (atras + .006, -.026 - cae, .021, .056)], mat, 18)
    cuerpo(a, [(atras + .006, -.026 - cae, .0205, .0565), (atras, -.0265 - cae, .0195, .0555)], "acero_osc", 18)
    for y in (.022, -.024): N.tubo(a, P(atras, -.026 - cae + y), P(atras - .001, -.026 - cae + y), .004, "acero_claro", 8)


def doscanos():
    a = N.pieza("arma")
    _culata(a, "madera_z", .050, -.29, .030)
    lado(a, [(.040, .034), (.135, .030), (.135, .046), (.100, .050), (.098, .078), (.060, .082), (.040, .066)], .042, "acero_claro", bisel=.004, redondo=.004)
    for s in (-1, 1):                                                                      # grabado y tornillos
        for k in range(3): N.barrido(a, [P(.055 + k * .012 + .006 * math.cos(w), .054 + .006 * math.sin(w), s * .0212) for w in [j * math.pi / 5 for j in range(10)]], .0006, "acero_osc", 4, cerrado=True)
        tornillo(a, .112, .039, s * .021, .005)
    N.barrido(a, N.bezier(P(.058, .082), P(.045, .088), P(.028, .080), 4), .004, "acero", 8, ovalo=(1.6, .7))  # palanca de apertura
    guardamonte(a, .022, .082, .034, .034, .0026)
    gatillo("arma", .042, .036, .024)
    N.barrido(a, N.bezier(P(.056, .036), P(.060, .025), P(.064, .012), 5), .0022, "acero_claro", 6, ovalo=(1, 1.7))
    for s in (-1, 1):                                                                       # perrillos
        N.barrido(a, N.bezier3(P(.062, .070, s * .012), P(.058, .090, s * .012), P(.048, .094, s * .013), P(.040, .100, s * .014), 5), [.004, .004, .0036, .0034, .0036, .0042], "acero", 8)
    c = N.pieza("canos", P(.128, .040), "arma")                                              # bascula aquí
    for s in (-1, 1):
        cano(c, .101, .60, .064, .0142, "acero", s * .0132, 18, .0118, .78)
        N.tubo(c, P(.1002, .064, s * .0132), P(.1012, .064, s * .0132), .0095, "laton", 12)
        N.tubo(c, P(.0998, .064, s * .0132), P(.1004, .064, s * .0132), .003, "cobre", 8)
    lado(c, [(.102, .066), (.598, .070), (.598, .077), (.102, .080)], .008, "acero", bisel=.0015)
    N.bola(c, P(.592, .079), .0028, "laton", 8, 6)
    lado(c, [(.101, .036), (.125, .032), (.16, .050), (.16, .060), (.101, .060)], .012, "acero_claro", bisel=.002)
    cuerpo(c, [(.142, .046, .021, .013), (.17, .044, .0235, .0165), (.26, .046, .024, .0165), (.31, .049, .021, .0125), (.325, .053, .015, .007)], "madera_z", 18)
    for k in range(5): N.caja(c, P(.19 + k * .012, .0295), (.012, .0012, .0018), "acero_osc", .0005)
    N.marca("boca", P(.601, .064)); N.marca("recamara", P(.10, .072)); N.marca("mano_izq", P(.225, .034))


def cerrojo():
    a = N.pieza("arma")
    _culata(a, "madera_z", .046, -.31, .024)
    cuerpo(a, [(.055, .046, .019, .024), (.10, .046, .021, .024), (.18, .047, .0205, .022), (.30, .052, .019, .019), (.45, .055, .0175, .017), (.60, .057, .016, .0155), (.625, .058, .013, .012)], "madera_z", 18)
    cuerpo(a, [(.22, .070, .0165, .010), (.30, .071, .016, .0095), (.44, .071, .015, .009)], "madera_z", 14)
    for f in (.30, .52): cuerpo(a, [(f, .0575, .0205, .0215), (f + .012, .0575, .0200, .0212)], "acero", 18)     # abrazaderas
    N.revolucion(a, P(0, .069), ADELANTE, [(0, .015), (.0135, .017), (.0150, .022), (.0150, .215), (.0125, .225), (0, .225)], "acero", 20)
    N.caja(a, P(.115, .078, .006), (.010, .008, .040), "acero_osc", .002)                  # ventana de expulsión
    cano(a, .22, .735, .068, .0105, "acero", seg=16, r2=.0078)
    lado(a, [(.105, .030), (.168, .028), (.162, -.006), (.112, .002)], .020, "acero", bisel=.003, redondo=.006)
    guardamonte(a, .030, .108, .028, .030, .0026)
    gatillo("arma", .048, .030, .024)
    lado(a, [(.236, .078), (.29, .078), (.284, .089), (.240, .086)], .012, "acero_osc", bisel=.0015)
    lado(a, [(.708, .074), (.728, .074), (.724, .092), (.717, .092)], .003, "acero_osc", bisel=.0008)
    N.barrido(a, [P(.722, .088 + .009 * math.cos(w), .009 * math.sin(w)) for w in [k * math.pi / 7 for k in range(14)]], .0011, "acero", 5, cerrado=True)
    N.tubo(a, P(.60, .046), P(.728, .052), .0028, "acero_claro", 8)                         # baqueta
    # correa de tela que cuelga
    N.barrido(a, N.bezier3(P(.51, .036), P(.38, -.05), P(.08, -.075), P(-.20, -.060), 16), .004, "tela", 6, ovalo=(.45, 2.6), giro_ref=(0, 1, 0))
    c = N.pieza("cerrojo", P(.05, .069), "arma")
    N.revolucion(c, P(0, .069), ADELANTE, [(0, -.028), (.0085, -.027), (.0115, -.022), (.0115, -.012), (.0080, -.008), (.0092, .010), (.0092, .150), (0, .152)], "acero_claro", 16)
    N.barrido(c, [P(.055, .069, .006), P(.055, .066, .030), P(.054, .060, .044)], [.0052, .0045, .0042], "acero_claro", 10)
    N.bola(c, P(.054, .057, .050), .0092, "acero_claro", 12, 8)
    N.marca("boca", P(.736, .068)); N.marca("recamara", P(.115, .082, .008)); N.marca("mano_izq", P(.275, .034))


def asalto():
    a = N.pieza("arma")
    mango(a, [(-.066, -.030, .0145, .021), (-.05, -.024, .0165, .0205), (-.01, -.008, .0155, .0185), (.03, .006, .0145, .020), (.044, .010, .013, .022)], "baquelita", 16)
    lado(a, [(-.075, .044), (.185, .044), (.185, .094), (-.06, .094), (-.075, .084)], .032, "acero", bisel=.0025)
    N.revolucion(a, P(-.062, .092), ADELANTE, [(0, 0), (.0135, .002), (.0155, .008), (.0155, .205), (.014, .21), (0, .21)], "acero", 20)       # tapa curva
    for k in range(5): N.revolucion(a, P(.0 + k * .02, .092), ADELANTE, [(.0154, -.002), (.0163, -.001), (.0163, .001), (.0154, .002)], "acero", 20)
    for s in (-1, 1):
        for f, y in ((-.05, .056), (.02, .054), (.165, .056), (.165, .082), (-.045, .082)): tornillo(a, f, y, s * .0160, .0028)
        lado(a, [(.075, .058), (.14, .058), (.14, .066), (.075, .066)], .002, "acero_osc", s * .0158, .0004)
    lado(a, [(-.028, .068), (.055, .080), (.055, .086), (-.028, .080)], .003, "acero_osc", .0175, .0008)     # selector
    N.caja(a, P(.085, .096, .013), (.005, .006, .030), "acero_osc", .001)
    guardamonte(a, .016, .078, .046, .030, .0024)
    gatillo("arma", .034, .046, .024)
    cuerpo(a, [(.188, .070, .020, .021), (.20, .069, .0235, .024), (.27, .070, .0245, .0235), (.335, .071, .021, .0195), (.345, .071, .018, .016)], "madera_z", 18)
    cuerpo(a, [(.195, .108, .0165, .012), (.21, .109, .018, .0135), (.32, .109, .0165, .012), (.33, .109, .014, .009)], "madera_z", 16)
    N.tubo(a, P(.33, .109), P(.395, .109), .0085, "acero", 14)
    N.barrido(a, [P(.385, .109), P(.402, .100), P(.41, .086)], [.009, .009, .010], "acero", 12)
    cano(a, .34, .555, .080, .0085, "acero", seg=16)
    N.revolucion(a, P(0, .080), ADELANTE, [(.0085, .528), (.0112, .530), (.0112, .556), (.0095, .558), (.0062, .558)], "acero_osc", 16)
    lado(a, [(.488, .080), (.512, .080), (.508, .118), (.492, .118)], .010, "acero", bisel=.0015)
    N.barrido(a, [P(.500, .122 + .009 * math.cos(w), .009 * math.sin(w)) for w in [math.pi * (.25 + 1.5 * k / 10) for k in range(11)]], .0013, "acero", 5)
    N.tubo(a, P(.500, .112), P(.500, .126), .0011, "acero", 6)
    N.tubo(a, P(.41, .064), P(.55, .064), .0022, "acero_claro", 8)
    lado(a, [(.150, .100), (.215, .106), (.215, .116), (.150, .120)], .016, "acero_osc", bisel=.0015)
    lado(a, [(.120, .112), (.185, .117), (.185, .121), (.120, .118)], .012, "acero_osc", bisel=.001)
    cuerpo(a, [(-.070, .068, .0155, .020), (-.10, .062, .0175, .023), (-.18, .046, .0195, .034), (-.275, .030, .0205, .048), (-.300, .025, .0205, .052)], "madera_z", 18)
    cuerpo(a, [(-.300, .025, .020, .0525), (-.306, .0245, .019, .0515)], "acero_osc", 18)
    c = N.pieza("cerrojo", P(.09, .092), "arma")
    N.caja(c, P(.085, .0965, .0135), (.0035, .0045, .029), "acero_claro", .001)
    N.barrido(c, [P(.108, .090, .014), P(.110, .091, .030), P(.107, .093, .038)], [.0042, .004, .0045], "acero_claro", 10)
    g = N.pieza("cargador", P(.105, .044), "arma")
    arco = [(math.radians(w)) for w in range(0, 43, 6)]                                     # curvo hacia delante
    secs = []
    for w in arco:
        cf, cy, R = .105 + .22, .050, .22
        ce = P(cf - R * math.cos(w), cy - R * math.sin(w)); t = P(math.sin(w), -math.cos(w)) - P(0, 0); r = P(math.cos(w), math.sin(w)) - P(0, 0)
        secs.append(N.superelipse(ce, r, DERECHA, .030, .0125, 7, 20))
    N.loft(g, secs, "acero")
    for s in (-1, 1):
        for q in (-.013, .0, .013):
            N.barrido(g, [P(.325 - (.22 + q) * math.cos(w), .050 - (.22 + q) * math.sin(w), s * .0124) for w in arco[1:]], .0016, "acero", 5)
    w = arco[-1]; ce = P(.325 - .22 * math.cos(w), .05 - .22 * math.sin(w))
    N.caja(g, ce, (.0145, .004, .0325), "acero_osc", .0015, (DERECHA, P(-math.sin(w), math.cos(w)) - P(0, 0), -(P(math.cos(w), math.sin(w)) - P(0, 0))))
    N.marca("boca", P(.560, .080)); N.marca("recamara", P(.085, .098, .016)); N.marca("mano_izq", P(.265, .050))


def tambor():
    a = N.pieza("arma")
    _culata(a, "madera_z", .048, -.27, .026)
    cuerpo(a, [(.055, .046, .019, .024), (.10, .044, .020, .021), (.128, .044, .020, .020)], "madera_z", 18)
    N.revolucion(a, P(0, .072), ADELANTE, [(0, -.022), (.014, -.020), (.0175, -.012), (.0175, .215), (.016, .22), (0, .22)], "acero", 20)
    N.caja(a, P(.10, .060), (.0165, .013, .115), "acero", .003)
    N.caja(a, P(.150, .088), (.006, .003, .020), "acero_osc", .001)
    # camisa perforada del cañón
    N.revolucion(a, P(0, .070), ADELANTE, [(.0165, .215), (.0175, .220), (.0175, .455), (.0150, .468), (.0085, .468)], "acero", 20)
    for k in range(5):
        for w in (math.pi / 2, -math.pi / 2, .55, -.55, math.pi - .55, math.pi + .55):
            d = Vector((math.sin(w), math.cos(w), 0)); f = .252 + k * .042
            N.barrido(a, [P(f - .011, .070) + d * .0172, P(f + .011, .070) + d * .0172], .0045, "acero_osc", 8, ovalo=(1, .28) , giro_ref=d.cross(ADELANTE))
    cano(a, .40, .482, .070, .0075, "acero_claro")
    lado(a, [(.440, .084), (.458, .084), (.454, .104), (.446, .104)], .003, "acero_osc", bisel=.0008)
    lado(a, [(.05, .086), (.082, .086), (.078, .102), (.055, .102)], .014, "acero_osc", bisel=.0015)
    guardamonte(a, .026, .092, .032, .032, .0026)
    gatillo("arma", .046, .034, .024)
    c = N.pieza("cerrojo", P(.10, .074), "arma")
    N.barrido(c, [P(.11, .074, .012), P(.11, .074, .030)], .0045, "acero_claro", 10); N.bola(c, P(.11, .074, .032), .0065, "acero_claro", 10, 7)
    g = N.pieza("cargador", P(.158, .040), "arma")
    N.revolucion(g, P(.158, -.022), ADELANTE, [(0, -.031), (.050, -.031), (.058, -.029), (.0745, -.027), (.0765, -.023), (.0765, .023), (.0745, .027), (.058, .029), (.050, .031), (0, .031)], "acero", 40)
    for s in (-1, 1):
        N.revolucion(g, P(.158 + s * .031, -.022), ADELANTE, [(0, -.003), (.011, -.003), (.013, 0), (.011, .003), (0, .003)], "acero_osc", 18)
        for k in range(6):
            w = k * math.pi / 3; d = Vector((math.sin(w), math.cos(w), 0))
            N.barrido(g, [P(.158 + s * .031, -.022) + d * .020, P(.158 + s * .0305, -.022) + d * .046], .0022, "acero", 6)
    N.caja(g, P(.158, .046), (.012, .012, .020), "acero", .002)
    N.marca("boca", P(.483, .070)); N.marca("recamara", P(.150, .092)); N.marca("mano_izq", P(.158, -.060))
