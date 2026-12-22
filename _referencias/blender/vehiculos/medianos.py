"""Ayudas propias de los medianos (camioneta, fúnebre, patrullero, ambulancia, reparto): letreros pegados a la chapa, sirena, cajas…"""
from taller import *
import taller, nucleo

FUENTES = dict(ancha="RussoOne-Regular.ttf", gorda="Bungee-Regular.ttf", comic="Bangers.ttf", mano="PatrickHand-Regular.ttf")


def colores(pintura, pintura2):
    """Color de fábrica (el juego puede cambiarlo): solo toca el color de la tabla en memoria."""
    for n, h in (("pintura", pintura), ("pintura2", pintura2)):
        t = TABLA[IDX[n]]; TABLA[IDX[n]] = (t[0], h) + t[2:]


def pintar(pz, nuevo="pintura2", viejo="pintura", si=lambda p: True):
    """Cambia el material de las caras cuyo centro cumple 'si'."""
    for i, f in enumerate(pz.f):
        if pz.m[i] == viejo and si(sum((pz.v[k] for k in f), Vector()) / len(f)): pz.m[i] = nuevo


def borrar(pz, si, mats=None):
    """Saca las caras cuyo centro cumple 'si' (y, si se da, solo de esos materiales)."""
    q = [i for i, f in enumerate(pz.f) if not ((mats is None or pz.m[i] in mats) and si(sum((pz.v[k] for k in f), Vector()) / len(f)))]
    pz.n = {j: pz.n[i] for j, i in enumerate(q) if i in pz.n}
    pz.f, pz.m, pz.g = [pz.f[i] for i in q], [pz.m[i] for i in q], [pz.g[i] for i in q]
    usa = sorted({k for f in pz.f for k in f}); nue = {k: j for j, k in enumerate(usa)}
    pz.v = [pz.v[k] for k in usa]; pz.f = [tuple(nue[k] for k in f) for f in pz.f]


def rehacer(nombre, origen, padre=None, oxido=0.0):
    """Tira la pieza y la empieza de cero con otro origen."""
    PIEZAS.pop(nombre, None); return pieza(nombre, origen, padre, oxido=oxido)


def pegar(pz, sup, desde_v, lado=1, cara="lado", sale=.004):
    """Apoya sobre la chapa lo dibujado desde ese vértice, guardando su relieve. cara: "lado", "frente", "atras", "arriba"."""
    e = {"lado": X * lado, "frente": -Z, "atras": Z, "arriba": Y}[cara]
    m = min(p.dot(e) for p in pz.v[desde_v:])
    for i in range(desde_v, len(pz.v)):
        p = pz.v[i]; h = p.dot(e) - m
        q = sup.punto_costado(p.z, p.y, lado)[0] if cara == "lado" else sup.punto_arriba(p.x, p.z)[0] if cara == "arriba" else sup.punto_frente(p.x, p.y, cara == "atras")[0]
        pz.v[i] = q + e * (sale + h)


def letras(pz, texto, centro, ea, eb, alto, mat, fuente="ancha", ancho_max=None):
    """Como mallar_texto pero solo la cara de adelante: cuesta la cuarta parte (para lo que va pintado)."""
    import bpy
    cu = bpy.data.curves.new("t", "FONT"); cu.body = texto; cu.font = bpy.data.fonts.load(os.path.join(REPO, "assets", "fuentes", FUENTES.get(fuente, fuente)), check_existing=True)
    cu.resolution_u, cu.align_x, cu.align_y, cu.fill_mode = 1 if fuente != "mano" else 2, "CENTER", "CENTER", "FRONT"
    ob = bpy.data.objects.new("t", cu); bpy.context.scene.collection.objects.link(ob); bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    xs, ys = [v.co.x for v in me.vertices], [v.co.y for v in me.vertices]; esc = alto / (max(ys) - min(ys)); cx, cy = (max(xs) + min(xs)) / 2, (max(ys) + min(ys)) / 2
    ex = esc if ancho_max is None else min(esc, ancho_max / (max(xs) - min(xs))); ea, eb = Vector(ea).normalized(), Vector(eb).normalized(); n = ea.cross(eb)
    base = [pz.vert(Vector(centro) + (v.co.x - cx) * ex * ea + (v.co.y - cy) * esc * eb) for v in me.vertices]
    for f in me.polygons:
        q = [base[i] for i in f.vertices]; a, b, c_ = (pz.v[i] for i in q[:3]); pz.cara(q if (b - a).cross(c_ - b).dot(n) > 0 else q[::-1], mat)
    bpy.data.objects.remove(ob); bpy.data.curves.remove(cu); bpy.data.meshes.remove(me)


def letrero(pz, sup, texto, z, y, lado, alto, mat, fuente="ancha", ancho_max=None, cara="lado", grosor=.003, sale=.004):
    """Letras pegadas a la chapa. En los costados se leen siempre de izquierda a derecha."""
    d = len(pz.v); ea, eb, c = {"lado": (-Z * lado, Y, V(lado * 2, y, z)), "frente": (-X, Y, V(z, y, -9)), "atras": (X, Y, V(z, y, 9)), "arriba": (X, -Z, V(z, 5, y))}[cara]
    pz.trozo(); letras(pz, texto, c, ea, eb, alto, mat, fuente, ancho_max); pegar(pz, sup, d, lado, cara, sale)


def calco(pz, sup, pol, lado, mat, cara="lado", sale=.0025, paso=.12):
    """Banda o dibujo de color sobre la chapa, siguiendo la curva. pol en (z, y) para "lado", (x, y) "frente"/"atras", (x, z) "arriba"."""
    pr = {"lado": lambda: Prisma("x", pol, 0 if lado > 0 else -4, 4 if lado > 0 else 0), "frente": lambda: Prisma("z", pol, -9, 0),
          "atras": lambda: Prisma("z", pol, 0, 9), "arriba": lambda: Prisma("y", pol, 1, 9)}[cara]()
    sup.panel(pz, mat, [pr] if not isinstance(pr, list) else pr, corrido=sale, espesor=sale)


def estrella(cx, cy, r, puntas=5, dentro=.42, giro_=0):
    return [(cx + r * (1 if i % 2 == 0 else dentro) * math.sin(math.pi * i / puntas + giro_), cy + r * (1 if i % 2 == 0 else dentro) * math.cos(math.pi * i / puntas + giro_)) for i in range(puntas * 2)]


def barra_sirena(z, y, ancho=.62, fondo=.15, alto=.13, medio="aluminio", patas=None):
    """Barra de techo: base, dos cúpulas (roja del conductor, azul del acompañante) con reflectores adentro y parlante al medio."""
    pz = pieza("sirena", (0, y, z)); pz.trozo(); b = y + .035
    caja(pz, V(0, b, z), (ancho, .016, fondo), "metal_osc", .010)
    for s in (-1, 1):
        x = patas or ancho * .82; caja(pz, V(s * x, y + .008, z), (.05, .022, fondo * .7), "goma", .008)
        m = "sirena_azul" if s > 0 else "sirena_roja"; x0, x1 = .115, ancho - .008
        sec = lambda x, k: [V(s * x, b + .014 + max(0, q.y * alto * .5 * k + alto * .5 * k), z + q.x * fondo * .93 * (.75 + .25 * k)) for q in superelipse((0, 0, 0), X, Y, 1, 1, 3.6, 20)]
        secs = [sec(x0, .96), sec(x0 + .004, 1)] + [sec(x0 + (x1 - .07 - x0) * i / 4, 1) for i in range(1, 5)] + [sec(x1 - .03, .93), sec(x1 - .008, .78), sec(x1, .60)]
        loft(pz, secs if s > 0 else [list(reversed(q)) for q in secs], m)
        for i in range(6):                                     # nervios de la cúpula
            w = x0 + .02 + (x1 - .09 - x0) * i / 5; q = sec(w, 1.015)[:11]; barrido(pz, q[::2] , .0032, m, 3)
        for zz in (-1, 1): caja(pz, V(s * (x0 + x1) / 2, b + .020, z + zz * fondo * .93), ((x1 - x0) / 2, .008, .006), "cromo", .003, pasos=1)
    caja(pz, V(0, b + alto * .42, z), (.108, alto * .42, fondo * .86), medio, .015)
    for i in range(5): caja(pz, V(0, b + alto * (.2 + .13 * i), z - fondo * .87), (.085, .0045, .006), "interior_negro", .002, pasos=1)
    return pz


def reja(pz, x0, x1, y0, y1, z, paso=.075, r=.0032, marco=.014, mat="metal_osc"):
    """Reja metálica plana (en el plano XY)."""
    e = [V(x0, y0, z), V(x1, y0, z), V(x1, y1, z), V(x0, y1, z)]
    for a, b in zip(e, e[1:] + e[:1]): tubo(pz, a, b, marco, mat, 8)
    w, h = x1 - x0, y1 - y0
    for s in (1, -1):                                          # rombos
        n = int((w + h) / paso)
        for i in range(1, n):
            t = i * (w + h) / n; a = (min(t, w), max(0, t - w)); b = (max(0, t - h), min(t, h))
            f = lambda q: V(x0 + q[0] if s > 0 else x1 - q[0], y0 + q[1], z + s * r * .6)
            tubo(pz, f(a), f(b), r, mat, 3, False)


def bandeja(R, z, y, medio, mat="plastico", y_vidrio=None):
    """Tapa el hueco entre el tablero y el pie del parabrisas (si no, se ve el motor desde adentro). z, y = lomo del tablero."""
    n = 14; a, b = [], []; yv = y_vidrio or y - .02
    for i in range(n + 1):
        x = -medio + 2 * medio * i / n; q = R.k.punto_frente(x, yv)[0]
        a.append(V(x, y, z)); b.append(V(x, yv, min(q.z + .035, z)))
    a2, b2 = [p - Y * .02 for p in a], [p - Y * .02 for p in b]
    R.i.trozo(); loft(R.i, [a, b, b2, a2], mat, tapas=False, cerrado=False)


def varias(clave, *vistas):
    """Fotos de cerca: arma una hoja con cada (ojo, hacia, lente) sin tocar la foto principal."""
    import foto; foto.hoja(clave, .22, vistas=[(V(*o), V(*h), l) for o, h, l in vistas])


def fin(clave, *vistas, oxido=.22):
    """terminar(); con DETALLE=1 en el entorno saca las vistas de cerca en fotos/<clave>_cerca.jpg en vez de la hoja."""
    if os.environ.get("DETALLE"): terminar(clave, False); varias(clave + "_cerca", *vistas)
    else: terminar(clave, oxido=oxido)


def sellar(R, W, ruedas, hasta=.012, seg=14):
    """Cierra la rendija entre el pasarruedas y el guardabarros (desde adentro se veía la luz de afuera)."""
    R.p.trozo()
    for z, y, r in ruedas:
        for s in (-1, 1):
            a, b = [[V(s * x, y + (r + .009) * math.sin(t), z + (r + .009) * math.cos(t)) for t in [math.pi * (-.12 + 1.24 * i / seg) for i in range(seg + 1)]] for x in (W - .06, W - hasta)]
            loft(R.p, [a, b], "interior_negro", tapas=False, cerrado=False); loft(R.p, [b, a], "interior_negro", tapas=False, cerrado=False)
