"""Piezas comunes a todos los vehículos: ruedas, asientos, volante, tablero, faros, parrillas, paragolpes, espejos…
Coordenadas de Godot: -Z adelante, +Y arriba, +X derecha. El conductor va a la izquierda (x negativo)."""
import math, random
from mathutils import Vector, Matrix
from chapa import *

X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))


# ================================================================== RUEDAS
def rueda(nombre, centro, r=.31, ancho=.19, lado=1, llanta="acero", r_llanta=None, rayos=5, dibujo="calle", mat="metal", seg=28, padre=None):
    """Rueda completa, como pieza propia con el origen en el eje. lado=1 derecha, -1 izquierda (hacia dónde mira la llanta).
    llanta: "acero" (chapa con agujeros), "taza" (tapa plástica), "aleacion", "aleacion_doble", "clasica" (taza cromada),
    "utilitaria" (camión), "maciza" (carrito), "alambre" (rayos finos).  dibujo: "calle", "tacos", "liso"."""
    pz = pieza(nombre, centro, padre, oxido=.25); c = Vector(centro); e = X * lado
    R = r_llanta or r * .62; h = ancho / 2; fl = r - R
    # goma: flanco con panza, hombro y surcos
    b = min(.018, fl * .25)
    per = [(R - .004, -h * .72), (R + fl * .18, -h * .93), (R + fl * .5, -h * 1.0), (r - b * 1.1, -h * .93), (r - b * .25, -h * .82)]
    if dibujo == "calle":
        s, w = min(.007, fl * .12), h * .055
        for g in (-.46, 0, .46):
            per += [(r, h * g - w), (r - s, h * g - w * .6), (r - s, h * g + w * .6), (r, h * g + w)]
    else: per += [(r, -h * .4), (r, h * .4)]
    per += [(r - b * .25, h * .82), (r - b * 1.1, h * .93), (R + fl * .55, h * 1.0), (R + fl * .5, h * 1.015), (R + fl * .45, h * 1.0), (R + fl * .18, h * .93), (R - .004, h * .72)]
    revolucion(pz, c, e, per, "goma", seg)
    if dibujo == "tacos":
        n = int(2 * math.pi * r / .085)
        for i in range(n):
            a = 2 * math.pi * i / n; d = Vector((0, math.cos(a), math.sin(a))); t = X.cross(d)
            for s in (-1, 1):
                a2 = a + (math.pi / n if s > 0 else 0); d2 = Vector((0, math.cos(a2), math.sin(a2))); t2 = X.cross(d2)
                q = t2 * .9 + X * s * .45; q.normalize()
                caja(pz, c + d2 * (r + .002) + X * s * h * .5, (h * .46, .013, .018), "goma", .004, (X, d2, t2), 1, (.85, .7))
    # llanta: barril (se ve por dentro de los rayos) y labio
    m = mat; hf = h * .74
    pz.trozo()
    revolucion(pz, c, e, [(R - .012, h * .62), (R - .02, -h * .7), (R, -h * .74)], "metal_osc", seg)
    revolucion(pz, c, e, [(R, h * .7), (R + .006, hf + .006), (R - .002, hf + .009), (R - .012, h * .62)], m, seg)
    if llanta not in ("maciza", "alambre"):
        disco(pz, c - e * h * .15, e, R * .72, .012, "metal_osc", 20); revolucion(pz, c - e * h * .1, e, [(R * .3, 0), (R * .28, .05), (0, .052)], "metal_osc", 12)
    f = h * .5                                     # plano de la cara de la llanta
    if llanta in ("acero", "clasica"):
        k = R - .012
        revolucion(pz, c, e, [(k, h * .55), (k * .93, f * .7), (k * .84, f * .78), (k * .7, f * .85), (k * .55, f * 1.02), (k * .42, f * .92), (k * .3, f * .86), (k * .28, f * .95), (.0, f * .96)][::-1][::-1], m, seg)
        for i in range(12):
            a = 2 * math.pi * i / 12; d = Vector((0, math.cos(a), math.sin(a)))
            revolucion(pz, c + d * k * .78 + e * f * .83, e, [(k * .085, -.002), (0, .004)], "interior_negro", 8)
        if llanta == "clasica":
            revolucion(pz, c, e, [(k * .56, f * 1.0), (k * .54, f * 1.12), (k * .4, f * 1.45), (k * .2, f * 1.6), (0, f * 1.63)], "cromo", 24)
        else: _tuercas(pz, c, e, k * .4, f * .9, 5)
    elif llanta == "taza":
        k = R - .006
        revolucion(pz, c, e, [(k, hf), (k * .95, hf + .006), (k * .8, hf + .012), (k * .35, hf + .018), (0, hf + .02)], "plastico_claro" if mat == "metal" else mat, seg)
        for i in range(rayos * 2):
            a = 2 * math.pi * i / (rayos * 2); d = Vector((0, math.cos(a), math.sin(a))); t = e.cross(d)
            extruir(pz, redondear([(k * .48, -k * .05), (k * .84, -k * .11), (k * .84, k * .11), (k * .48, k * .05)], .012, 3), c + e * (hf + .0125), d, t, .008, "interior_negro")
        revolucion(pz, c, e, [(k * .2, hf + .018), (k * .19, hf + .026), (0, hf + .028)], "metal", 16)
    elif llanta.startswith("aleacion"):
        k = R - .014
        for i in range(rayos):
            for dd in ((-.17, .17) if llanta.endswith("doble") else (0,)):
                a = 2 * math.pi * i / rayos + dd; d = Vector((0, math.cos(a), math.sin(a))); t = e.cross(d); a0 = 2 * math.pi * i / rayos
                d0 = Vector((0, math.cos(a0), math.sin(a0)))
                w = (.055 if dd else .10) * (5 / rayos if not dd else 1)
                sec = []
                for u, x, ww, g in ((.14, 1.12, 1.25, .022), (.35, 1.1, 1.05, .022), (.62, 1.08, .85, .02), (.85, 1.14, .9, .02), (1.0, 1.3, 1.25, .018)):
                    dir_ = (d0 * (1 - u) + d * u).normalized() if dd else d
                    p = c + dir_ * k * u + e * f * x; W = k * w * ww * 2
                    sec.append([p - t * W - e * g, p + t * W - e * g, p + t * W * .72, p - t * W * .72])
                loft(pz, sec, m)
        revolucion(pz, c, e, [(k * .34, f * .7), (k * .33, f * 1.1), (k * .27, f * 1.2), (k * .16, f * 1.16), (k * .15, f * 1.24), (0, f * 1.26)], m, 20)
        _tuercas(pz, c, e, k * .235, f * 1.17, 5, .008)
    elif llanta == "utilitaria":
        k = R - .012
        revolucion(pz, c, e, [(k, h * .5), (k * .9, h * .1), (k * .72, h * .0), (k * .6, h * .02), (k * .55, h * .1), (k * .5, h * .12), (k * .42, h * .14), (k * .4, h * .7), (k * .34, h * .78), (0, h * .8)], m, seg)
        for i in range(8):
            a = 2 * math.pi * i / 8; d = Vector((0, math.cos(a), math.sin(a)))
            revolucion(pz, c + d * k * .77 + e * h * .02, e, [(k * .1, -.004), (0, .003)], "interior_negro", 10)
        _tuercas(pz, c, e, k * .5, h * .13, 10, .013)
    elif llanta == "maciza":
        revolucion(pz, c, e, [(R, h * .62), (R * .85, h * .5), (R * .4, h * .5), (R * .36, h * .8), (R * .15, h * .82), (0, h * .82)], m, seg)
        revolucion(pz, c, -e, [(R, h * .62), (R * .85, h * .5), (R * .4, h * .5), (R * .36, h * .8), (0, h * .82)], m, seg)
    elif llanta == "alambre":
        bj = min(.05, h + .02)
        disco(pz, c, X, .022, bj * 2, "metal", 14, bisel=.003); 
        for s in (-1, 1): disco(pz, c + X * s * bj * .8, X, .032, .004, "metal", 16)
        n = max(12, rayos * 4)
        for i in range(n):
            a = 2 * math.pi * i / n; s = 1 if i % 2 else -1; b = a + (.5 if i % 4 < 2 else -.5)
            tubo(pz, c + Vector((0, math.cos(a), math.sin(a))) * .028 + X * s * bj * .8, c + Vector((0, math.cos(b), math.sin(b))) * (R - .012), .0013, "metal", 4, False)
    return pz


def _tuercas(pz, c, e, r, x, n, t=.010):
    for i in range(n):
        a = 2 * math.pi * i / n + .3; revolucion(pz, c + Vector((0, math.cos(a), math.sin(a))) * r + e * x, e, [(t, -.004), (t, .008), (t * .6, .011), (0, .011)], "cromo", 6)


# ================================================================== ASIENTOS
def cojin(pz, centro, ejes, medio, mat, costuras=4, seg=24, pasos=9, cuadrado=5.0, panza=.12, laterales=.0, mat_lado=None):
    """Almohadón: a lo largo de ejes[2]; ejes[1] es el lado blando (hacia donde apoya la persona).
    costuras: canales a lo largo. laterales: cuánto suben los bordes (asiento envolvente)."""
    ex, ey, ez = [Vector(q).normalized() for q in ejes]; a, b, l = medio; c = Vector(centro)
    if ex.cross(ey).dot(ez) < 0: ex = -ex
    pz.trozo(); secs = []
    for i in range(pasos + 1):
        u = -1 + 2 * i / pasos; k = (1 - abs(u) ** 6 * .28) if abs(u) < .999 else .62
        u2 = math.copysign(1 - (1 - abs(u)) ** 1.5, u) if abs(u) > .5 else u * (1 - .5 ** 1.5) / .5
        s = []
        for p in superelipse((0, 0, 0), X, Y, 1, 1, cuadrado, seg):
            x, y = p.x, p.y
            up = max(0, y) ** .5 if y > 0 else 0
            q = 1 + (panza * (1 - x * x) * (1 - u * u) if y > 0 else 0) + laterales * up * abs(x) ** 5
            if costuras and y > .3:
                f = ((x * .5 + .5) * costuras); d = abs(f - round(f)) / costuras * 2 * a
                if .4 < round(f) < costuras - .4: q -= .13 * math.exp(-(d / .011) ** 2)
            s.append(c + ex * a * x * (k * .25 + .75) + ey * b * y * q * k + ez * l * u2)
        secs.append(s)
    loft(pz, secs, mat)


def asiento(pz, cadera, ancho=.50, mat="tela", mat2=None, respaldo=.60, inclinado=14, cabeza=True, laterales=.35, costuras=4, base=True, giro_y=0, altura_base=.20):
    """Butaca. cadera = punto donde queda la cadera de quien se sienta (unos 9 cm arriba del almohadón... apoyado).
    El almohadón va hacia -Z. mat2: color de los costados del respaldo."""
    v0, f0 = pz.marca(); h = Vector(cadera); a = ancho / 2; mat2 = mat2 or mat
    cojin(pz, h + V(0, -.135, -.14), (X, V(0, 1, -.12), V(0, .12, 1)), (a, .075, .27), mat, costuras, laterales=laterales)
    s, co = math.sin(math.radians(inclinado)), math.cos(math.radians(inclinado)); arr = V(0, co, s); ade = V(0, s, -co)
    b0 = h + V(0, -.10, .15)
    cojin(pz, b0 + arr * respaldo / 2 - ade * .0, (X, ade, arr), (a * .97, .062, respaldo / 2), mat, costuras, laterales=laterales * 1.3)
    # espalda dura
    caja(pz, b0 + arr * respaldo * .47 - ade * .055, (a * .86, .018, respaldo * .42), "plastico", .015, (X, -ade, -arr), 2)
    if cabeza:
        for sx in (-1, 1): tubo(pz, b0 + arr * (respaldo - .03) + X * sx * .06, b0 + arr * (respaldo + .09) + X * sx * .06 + ade * .01, .006, "cromo", 6)
        cojin(pz, b0 + arr * (respaldo + .13) + ade * .015, (X, ade, arr), (.135, .05, .085), mat, 0, 18, 8, 3.6)
    if base:
        for sx in (-1, 1): caja(pz, h + V(sx * a * .72, -.135 - altura_base * .5 - .03, -.12), (.02, altura_base * .5, .22), "plastico", .008)
        tubo(pz, h + V(-a * .6, -.23, -.40), h + V(a * .6, -.23, -.40), .008, "metal_osc", 6)
    if giro_y: pz.mover(v0, giro(h, Y, giro_y))


def banco(pz, cadera, ancho=1.15, mat="tela", respaldo=.55, inclinado=16, costuras=9, cabezas=2, altura_base=.2, plazas=None):
    """Asiento corrido (atrás, bus, camioneta vieja)."""
    h = Vector(cadera); a = ancho / 2
    cojin(pz, h + V(0, -.135, -.12), (X, V(0, 1, -.1), V(0, .1, 1)), (a, .08, .25), mat, costuras, 34)
    s, co = math.sin(math.radians(inclinado)), math.cos(math.radians(inclinado)); arr = V(0, co, s); ade = V(0, s, -co); b0 = h + V(0, -.10, .15)
    cojin(pz, b0 + arr * respaldo / 2, (X, ade, arr), (a * .98, .065, respaldo / 2), mat, costuras, 34)
    for i in range(cabezas):
        x = -a * .56 + a * 1.12 * i / max(1, cabezas - 1)
        cojin(pz, b0 + arr * (respaldo + .06) + X * x, (X, ade, arr), (.12, .045, .07), mat, 0, 16, 8, 3.6)
    caja(pz, h + V(0, -.2 - altura_base / 2, -.12), (a * .97, altura_base / 2, .22), "plastico", .01)


# ================================================================== PUESTO DE MANEJO
def volante(centro, inclinado=24, r=.185, tipo=3, mat="plastico", mat_centro="plastico", gordo=.0145, nombre="volante", padre=None, bocina_cromo=False):
    """Volante como pieza propia (gira sobre su +Y, que apunta al conductor). inclinado: grados desde la vertical.
    tipo: 2, 3 o 4 rayos; "clasico" (aro fino con media luna de bocina), "bus" (grande, casi horizontal)."""
    a = math.radians(inclinado); eje = V(0, math.sin(a), math.cos(a)).normalized(); arr = V(0, math.cos(a), -math.sin(a))
    pz = pieza(nombre, centro, padre, arriba=eje); c = Vector(centro)
    def P(ang, rr, prof=0): return c + X * math.sin(ang) * rr + arr * math.cos(ang) * rr - eje * prof
    n = 40
    barrido(pz, [P(2 * math.pi * i / n, r) for i in range(n)], [gordo * (1 + .07 * math.cos(2 * math.pi * i / n * 12)) for i in range(n)], mat, 9, cerrado=True)
    clas = tipo == "clasico"
    angs = {2: (100, 260), 3: (90, 180, 270), 4: (75, 135, 225, 285), "clasico": (90, 270), "bus": (90, 180, 270)}[tipo]
    for g in angs:
        g = math.radians(g); pr = .035
        barrido(pz, bezier(P(g, r * .97), P(g, r * .55, pr * .8), P(g, r * .2, pr), 7), [.008 if clas else .010] * 8, "cromo" if clas else "metal_osc", 6, ovalo=(1.0, 1.0) if clas else (1.9, .6), giro_ref=eje)
    rc = r * (.24 if clas else .36)
    if tipo in (2, 4):
        sec = lambda k, d: [c + X * p.x * k + arr * p.y * k - eje * d for p in superelipse((0, 0, 0), X, Y, r * .50, r * .30, 3.2, 28)]
        loft(pz, [sec(.8, .05), sec(1, .035), sec(1, .018), sec(.9, .008), sec(.55, .003)], mat_centro)
    else:
        revolucion(pz, c, eje, [(rc * .6, -.055), (rc, -.04), (rc, -.018), (rc * .88, -.008), (rc * .5, -.002), (0, 0)], mat_centro, 24)
    if clas or bocina_cromo:
        barrido(pz, [P(math.radians(100 + 160 * i / 16), r * .62, .018) for i in range(17)], .005, "cromo", 6)
        revolucion(pz, c, eje, [(rc * .5, -.004), (rc * .42, .004), (0, .006)], "cromo", 18)
    else: revolucion(pz, c, eje, [(.021, -.002), (.02, .001), (0, .0015)], "cromo", 16)
    return pz


def columna(pz, centro, inclinado=24, largo=.42, palancas=True):
    """Columna de dirección, palancas de luces/limpiaparabrisas y llave puesta."""
    a = math.radians(inclinado); eje = V(0, math.sin(a), math.cos(a)).normalized(); c = Vector(centro); arr = V(0, math.cos(a), -math.sin(a))
    s = lambda d, k: [c - eje * d + X * p.x * k + arr * p.y * k for p in superelipse((0, 0, 0), X, Y, .052, .058, 3, 16)]
    loft(pz, [s(.40, 1), s(.2, 1.05), s(.075, 1), s(.065, .85)], "plastico")
    tubo(pz, c - eje * .07, c - eje * .035, .02, "metal_osc", 10); tubo(pz, c - eje * .35, c - eje * largo * 1.6, .016, "metal_osc", 8)
    if palancas:
        for sx in (-1, 1):
            q = c - eje * .10 + X * sx * .05; w = q + X * sx * .135 + arr * .012 + eje * .015
            barrido(pz, [q, q.lerp(w, .5) - eje * .006, w], [.005, .006, .009], "plastico", 7, ovalo=(1, .8))
        q = c - eje * .15 + X * .05 - arr * .02
        tubo(pz, q, q + X * .014, .013, "cromo", 10); caja(pz, q + X * .03, (.014, .011, .0025), "cromo", .002)
        barrido(pz, [q + X * .04, q + X * .045 - Y * .03, q + X * .042 - Y * .055], .0015, "metal", 4); caja(pz, q + X * .042 - Y * .072, (.008, .014, .004), color("a03028"), .003)


def reloj(pz, centro, eje, arr, r, valor=.2, marcas=9, mat_aro="cromo", rojo=True, texto=None):
    """Un reloj del tablero: fondo negro, rayitas y aguja (dibujadas en 3D, se encienden de noche)."""
    c = Vector(centro); eje = Vector(eje).normalized(); arr = Vector(arr).normalized(); der = arr.cross(eje).normalized()
    revolucion(pz, c, eje, [(r * 1.1, -.004), (r * 1.09, .007), (r * 1.02, .009), (r, .002)], mat_aro, 26)
    revolucion(pz, c, eje, [(r, .002), (0, .002)], "interior_negro", 26)
    for i in range(marcas * 2 - 1):
        a = math.radians(-130 + 260 * i / (marcas * 2 - 2)); d = der * math.sin(a) + arr * math.cos(a); t = eje.cross(d); g = i % 2 == 0
        l = r * (.18 if g else .09); w = r * (.022 if g else .012); p = c + eje * .0032
        q = [p + d * (r * .93 - l) - t * w, p + d * (r * .93 - l) + t * w, p + d * r * .93 + t * w, p + d * r * .93 - t * w]
        pz.cara([pz.vert(k) for k in reversed(q)], "relojes", [eje] * 4)
    a = math.radians(-130 + 260 * valor); d = der * math.sin(a) + arr * math.cos(a); t = eje.cross(d); p = c + eje * .005
    pz.cara([pz.vert(k) for k in (p + d * r * .8 - t * r * .008, p + d * r * .8 + t * r * .008, p - d * r * .15 + t * r * .035, p - d * r * .15 - t * r * .035)], color("e0401c") if rojo else "relojes", [eje] * 4)
    revolucion(pz, c, eje, [(r * .1, .003), (r * .09, .008), (0, .009)], "plastico", 10)
    if texto: mallar_texto(pz, texto, c + eje * .0035 - arr * r * .42, der, arr, r * .2, "relojes", .0005)


def _dentro_tablero(perfil, y):
    """z más atrás (hacia el conductor) del perfil a esa altura."""
    zs = []
    for (z0, y0), (z1, y1) in zip(perfil, perfil[1:] + perfil[:1]):
        if (y0 - y) * (y1 - y) <= 0 and abs(y1 - y0) > 1e-6: zs.append(z0 + (z1 - z0) * (y - y0) / (y1 - y0))
    return max(zs) if zs else perfil[0][0]


def tablero(pz, z, y, ancho, tipo="noventa", x_conductor=-.36, mat="plastico", mat2=None, fondo=.42, alto=.30, radio=True, guantera=True, relojes_=2):
    """Tablero completo. z = borde que mira al conductor, y = altura del tope, ancho = medio ancho.
    tipo: "clasico" (chapa pintada y relojes redondos), "noventa" (plástico con capucha), "moderno" (pantalla).
    Devuelve el punto donde conviene poner el volante."""
    m2 = mat2 or mat; F, A = fondo, alto
    if tipo == "clasico":
        per = [(z - F, y - .05), (z - F, y - .11), (z - .06, y - A), (z - .02, y - A + .01), (z, y - A * .72), (z - .012, y - .05), (z - .0, y - .035), (z - .005, y - .012), (z - .04, y), (z - .16, y + .006)]
    elif tipo == "moderno":
        per = [(z - F, y - .06), (z - F, y - .12), (z - .12, y - A), (z - .06, y - A + .01), (z - .03, y - A * .6), (z - .02, y - A * .45), (z - .035, y - A * .36), (z - .01, y - A * .28), (z - .015, y - .03), (z - .06, y - .004), (z - .2, y + .004)]
    else:
        per = [(z - F, y - .06), (z - F, y - .12), (z - .10, y - A), (z - .05, y - A + .01), (z - .035, y - A * .75), (z - .045, y - A * .55), (z - .02, y - A * .45), (z - .008, y - .06), (z - .02, y - .015), (z - .07, y), (z - .2, y + .006)]
    per = redondear(per, .012, 2)
    if area(per) < 0: per = per[::-1]
    pz.trozo(); n = 12
    secs = []
    for i in range(n + 1):
        x = -ancho + 2 * ancho * i / n; k = (x / ancho) ** 4 * .05         # las puntas vienen hacia el conductor
        secs.append([V(x, b + (.0 if b < y - .1 else -.012 * (x / ancho) ** 2), a + k * (1 if a > z - .2 else 0)) for a, b in per])
    loft(pz, [list(reversed(s)) for s in secs] if False else secs, mat)
    cara = lambda x, yy, d=0: V(x, yy, _dentro_tablero(per, yy) + (x / ancho) ** 4 * .05 + d)
    xc = x_conductor; nor = V(0, .22, 1).normalized(); arr = V(0, 1, -.22).normalized()
    # capucha y relojes
    if tipo == "clasico":
        c = cara(xc, y - .11, .004)
        if mat2: extruir(pz, redondear([(-ancho * .93, -.055), (ancho * .93, -.055), (ancho * .93, .045), (-ancho * .93, .045)], .02), V(0, y - .12, cara(0, y - .12).z + .001), X, Y, .006, mat2, .002)
        for i in range(relojes_): reloj(pz, c + X * ((i - (relojes_ - 1) / 2) * .125), Z, Y, .050, .12 + .3 * i)
        for i in range(3): reloj(pz, cara(xc + .17 + .07 * i, y - .115, .004), Z, Y, .024, .3 + .2 * i, 4)
        tubo(pz, V(-ancho * .95, y - .175, cara(0, y - .175).z + .004), V(ancho * .95, y - .175, cara(0, y - .175).z + .004), .006, "cromo", 6)
    else:
        w, hh = (.205, .075) if relojes_ > 1 else (.12, .075)
        zc = z - .045; c = V(xc, y + .022, zc)
        # marco: arco con visera, abierto hacia el conductor
        def arco(k, zz, dy=0): return [V(xc + p.x * k, y - .035 + dy + max(-.055, p.y) * k, zz) for p in superelipse((0, 0, 0), X, Y, w, hh + .03, 3.2, 30)]
        loft(pz, [arco(.98, z - .22, -.02), arco(1.04, z - .10), arco(1.06, z + .012), arco(1.0, z + .016), arco(.96, z + .004), arco(.93, zc - .02)], mat, tapas=False)
        loft(pz, [arco(.94, zc - .021), arco(.94, zc - .02)], "interior_negro")
        cc = V(xc, y - .015, zc - .016)
        if tipo == "moderno":
            extruir(pz, rect(-.13, -.042, .13, .042, .012), cc, X, arr, .004, "interior_negro"); 
            mallar_texto(pz, "88", cc + nor * .003, X, arr, .045, "relojes", .0005)
            for i in range(9): extruir(pz, rect(-.006, -.004, .006, .004), cc + nor * .003 + X * (-.1 + i * .01) - arr * .03, X, arr, .0008, "relojes" if i < 6 else "plastico_claro")
        else:
            for i in range(relojes_): reloj(pz, cc + X * ((i - (relojes_ - 1) / 2) * .165), nor, arr, .062, .08 + .25 * i, 10, "plastico")
            if relojes_ > 1:
                for s in (-1, 1): reloj(pz, cc + arr * .03 * s, nor, arr, .022, .25 + .3 * (s > 0), 4, "plastico")
    # salidas de aire
    def rejilla(x, yy, a, b):
        p = cara(x, yy, .002)
        extruir(pz, rect(-a, -b, a, b, .008), p, X, Y, .010, "plastico", .003); extruir(pz, rect(-a * .88, -b * .78, a * .88, b * .78, .005), p + Z * .0045, X, Y, .003, "interior_negro")
        for i in range(4): caja(pz, p + V(0, -b * .55 + b * 1.1 * i / 3, .006), (a * .86, .0022, .005), "plastico", .001, (X, V(0, 1, .5), V(0, -.5, 1)), 1)
    if tipo != "clasico":
        rejilla(-ancho * .9, y - .085, .045, .03); rejilla(ancho * .9, y - .085, .045, .03)
        for s in (-1, 1): rejilla(.055 * s + .02, y - .075, .048, .028)
    # radio / pantalla / perillas
    if tipo == "moderno":
        p = V(.02, y + .055, z - .03); extruir(pz, rect(-.13, -.075, .13, .075, .012), p, X, arr, .014, "plastico", .003)
        extruir(pz, rect(-.12, -.066, .12, .066, .008), p + nor * .0075, X, arr, .001, "interior_negro")
        for i in range(5): tubo(pz, cara(-.06 + .04 * i, y - .15, 0), cara(-.06 + .04 * i, y - .15, .012), .012, "plastico_claro", 14)
    elif radio:
        yy = y - (.225 if tipo == "clasico" else .155); p = cara(.02, yy, .002)
        extruir(pz, rect(-.092, -.027, .092, .027, .004), p, X, Y, .014, "interior_negro", .002)
        extruir(pz, rect(-.045, -.010, .045, .012, .002), p + Z * .0075, X, Y, .001, "relojes")
        for s in (-1, 1): tubo(pz, p + X * s * .073, p + X * s * .073 + Z * .02, .012, "cromo" if tipo == "clasico" else "plastico_claro", 14)
        for i in range(6): caja(pz, p + V(-.04 + .016 * i, -.019, .009), (.006, .003, .003), "plastico_claro", .001, pasos=1)
        if tipo != "clasico":
            for i in range(3):
                q = cara(-.04 + .06 * i, y - .225, 0); tubo(pz, q, q + Z * .018, .019, "plastico_claro", 16); caja(pz, q + V(0, .008, .019), (.0016, .008, .0015), "relojes", .0005, pasos=1)
    if guantera:
        yy = y - A * .62; p = cara(ancho * .58, yy, .0); w = ancho * .30
        per2 = rect(-w, -.058, w, .058, .015)
        extruir(pz, per2, p, X, Y, .012, m2 if tipo != "clasico" else mat, .004)
        extruir(pz, agrandar(per2, .004), p - Z * .004, X, Y, .006, "interior_negro")
        caja(pz, p + V(0, .03, .008), (.022, .007, .004), "cromo" if tipo == "clasico" else "plastico", .002)
    return V(xc, y - .055, z + .155)


def pedales(pz, x, y, z, embrague=True):
    """x = centro del puesto; y = piso; z = pared del motor."""
    for i, (dx, w, h) in enumerate(((-.12, .028, .026), (-.02, .036, .026), (.09, .022, .055)) if embrague else ((-.03, .05, .03), (.09, .022, .055))):
        p = V(x + dx, y + .13, z + .16); n = V(0, .55, 1).normalized(); u = V(0, 1, -.55).normalized()
        barrido(pz, bezier(V(x + dx, y + .36, z + .05), V(x + dx, y + .22, z + .06), p - n * .012, 5), .007, "metal_osc", 6)
        extruir(pz, rect(-w, -h, w, h, .006), p, X, u, .012, "goma", .003)
        for k in range(3): caja(pz, p + n * .007 + u * (h * (-.5 + .5 * k)), (w * .8, .003, .002), "goma", .001, (X, u, n), 1)


def palanca_cambios(pz, base, alto=.24, automatica=False, inclina=-.03):
    b = Vector(base)
    if automatica:
        caja(pz, b + Y * .01, (.05, .012, .10), "plastico", .008); q = b + V(0, alto * .75, .02)
        tubo(pz, b, q, .007, "cromo", 8); caja(pz, q + Y * .02, (.02, .028, .028), "plastico", .012); return
    revolucion(pz, b, Y, [(.065, 0), (.055, .02), (.05, .03), (.038, .05), (.036, .058), (.024, .085), (.012, .1)], "cuero", 14)
    q = b + V(inclina, alto, .03); barrido(pz, bezier(b + Y * .08, b + V(0, alto * .6, .0), q, 5), .006, "cromo", 7); bola(pz, q + Y * .012, .024, "plastico", 14, 8, (1, 1.1, 1))


def freno_mano(pz, base):
    b = Vector(base); caja(pz, b + V(0, .015, 0), (.03, .02, .06), "plastico", .01)
    barrido(pz, [b + V(0, .02, .05), b + V(0, .05, -.06), b + V(0, .075, -.17)], [.011, .012, .015], "plastico", 8); tubo(pz, b + V(0, .075, -.17), b + V(0, .078, -.185), .007, "cromo", 8)


# ================================================================== LUCES Y FRENTE
def faro(pz, sup, prisma, dentro=(), lente=None, hondo=.055, focos=1, atras=False, mat_marco="plastico", marco=.008, giro_en=None):
    """Faro delantero (o trasero) en un hueco ya cortado con 'prisma' (eje z): cuenco cromado, foco y lente transparente.
    focos: cuántos focos redondos. lente: pieza aparte para la tapa (se rompe); si no, va en pz. giro_en = prisma de la luz de giro."""
    d = list(dentro)
    sup.panel(pz, "cromo", [prisma.mas(.002)] + d, corrido=-hondo, canto=False)
    if marco: sup.panel(pz, mat_marco, [prisma.mas(.004)] + d, [prisma.mas(-marco)], corrido=.001, espesor=hondo + .003)
    ps = prisma.pol; xs = [q[0] for q in ps]; ys = [q[1] for q in ps]; x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys); r = min((x1 - x0) / 2 / focos, (y1 - y0) / 2) * .72
    for i in range(focos):
        x = x0 + (x1 - x0) * (i + .5) / focos; p, n = sup.punto_frente(x, (y0 + y1) / 2, atras)
        q = p - n * hondo * .95
        e = Z if atras else -Z
        revolucion(pz, q, e, [(r, hondo * .55), (r * .8, hondo * .25), (r * .35, .004), (0, .002)][::-1][::-1], "cromo", 20)
        revolucion(pz, q, e, [(r * .42, 0), (r * .40, hondo * .5), (r * .25, hondo * .66), (0, hondo * .7)], "luz_delantera", 16)
    L = lente or pz
    if giro_en:
        sup.panel(L, "luz_giro", [giro_en] + d, corrido=-.003, canto=False)
        sup.panel(L, "vidrio_claro", [prisma.mas(.001)] + d, [giro_en], corrido=-.003, canto=False)
    else: sup.panel(L, "vidrio_claro", [prisma.mas(.001)] + d, corrido=-.003, canto=False)


def luz_trasera(pz, sup, prisma, partes=(), dentro=(), marco=.007, mat_marco="plastico", costillas=0):
    """Farol trasero: rojo entero + 'partes' [(prisma, material)] encima (luz_giro, luz_atras). costillas: rayas horizontales en relieve."""
    d = list(dentro)
    sup.panel(pz, mat_marco, [prisma.mas(.004)] + d, [prisma.mas(-marco)], corrido=.003, espesor=.03)
    sup.panel(pz, "luz_trasera", [prisma.mas(-marco * .5)] + d, [q for q, _ in partes], corrido=0, espesor=.012)
    for q, m in partes: sup.panel(pz, m, [q, prisma.mas(-marco * .5)] + d, corrido=.001, espesor=.012)
    ys = [q[1] for q in prisma.pol]
    for i in range(costillas):
        y = min(ys) + (max(ys) - min(ys)) * (i + 1) / (costillas + 1)
        sup.panel(pz, mat_marco, [prisma.mas(-marco), Prisma("z", rect(-3, y - .003, 3, y + .003), prisma.desde, prisma.hasta)] + d, corrido=.004, espesor=.01)


def faro_redondo(pz, centro, eje, r, aro="cromo", hondo=.05, lente=None):
    """Faro redondo suelto (carritos, clásicos, faros auxiliares) con carcasa por detrás."""
    c, e = Vector(centro), Vector(eje).normalized()
    revolucion(pz, c, e, [(0, -hondo * 1.7), (r * .5, -hondo * 1.5), (r * .92, -hondo * .7), (r * 1.06, -.01), (r * 1.1, .002), (r * 1.06, .011), (r, .008), (r * .96, -.004)], aro, 28)
    revolucion(pz, c, e, [(r * .96, -.004), (r * .7, -hondo * .55), (r * .3, -hondo * .85), (0, -hondo * .9)], "cromo", 24)
    revolucion(pz, c, e, [(r * .30, -hondo * .85), (r * .28, -hondo * .35), (0, -hondo * .25)], "luz_delantera", 14)
    revolucion(lente or pz, c, e, [(r * .98, .004), (r * .75, .013), (r * .4, .019), (0, .021)], "vidrio_claro", 24)


def parrilla(pz, sup, prisma, tipo="h", n=6, mat="plastico", fondo=.05, marco=.012, mat_marco=None, dentro=(), grosor=.006):
    """Parrilla en un hueco cortado con 'prisma' (eje z). tipo: "h" barras horizontales, "v" verticales, "malla", "nada"."""
    d = list(dentro); sup.panel(pz, "interior_negro", [prisma.mas(.002)] + d, corrido=-fondo, canto=False)
    if marco: sup.panel(pz, mat_marco or mat, [prisma.mas(.006)] + d, [prisma.mas(-marco)], corrido=.006, espesor=.03)
    xs = [q[0] for q in prisma.pol]; ys = [q[1] for q in prisma.pol]; x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
    if tipo in ("h", "malla"):
        for i in range(n):
            y = y0 + (y1 - y0) * (i + 1) / (n + 1); sup.panel(pz, mat, [prisma, Prisma("z", rect(x0 - .1, y - grosor, x1 + .1, y + grosor), prisma.desde, prisma.hasta)] + d, corrido=-.006, espesor=.025)
    if tipo in ("v", "malla"):
        k = n if tipo == "v" else int(n * (x1 - x0) / (y1 - y0))
        for i in range(k):
            x = x0 + (x1 - x0) * (i + 1) / (k + 1); sup.panel(pz, mat, [prisma, Prisma("z", rect(x - grosor, y0 - .1, x + grosor, y1 + .1), prisma.desde, prisma.hasta)] + d, corrido=-.008, espesor=.022)


def paragolpes(nombre, sup, y0, y1, z_corte, atras=False, mat="plastico", sale=.022, tipo="envolvente", fuera=(), espesor=.05, franja=None):
    """Paragolpes como pieza suelta. "envolvente": la misma forma del auto, corrida hacia fuera, entre y0 e y1 y hasta z_corte.
    "cromado": barra clásica. fuera: prismas (toma de aire, patente, antinieblas). franja=(y0, y1, material) moldura pegada."""
    zz = (z_corte, 9) if atras else (-9, z_corte); ym = (y0 + y1) / 2
    p0, _ = sup.punto_frente(0, ym, atras); pz = pieza(nombre, p0, oxido=.6 if tipo == "cromado" else .1)
    if tipo == "envolvente":
        corte = Prisma("x", rect(zz[0], y0, zz[1], y1), -3, 3)
        sup.panel(pz, mat, [corte], list(fuera), espesor=espesor, corrido=sale)
        if franja: sup.panel(pz, franja[2], [Prisma("x", rect(zz[0], franja[0], zz[1], franja[1]), -3, 3)], list(fuera), corrido=sale + .008, espesor=.012)
    else:
        pts = []
        ancho = max(v.x for v in sup.v) * .96
        for i in range(25):
            a = -1 + 2 * i / 24; x = ancho * math.sin(a * math.pi / 2); p, n = sup.punto_frente(x, ym, atras)
            pts.append(p + n * (sale + .03))
        lado = 1
        for s in (0, -1):
            q = sup.punto_costado(z_corte, ym, 1 if pts[s].x > 0 else -1); e = q[0] + q[1] * (sale + .02)
            pts = [e] + pts if s == 0 else pts + [e]
        barrido(pz, pts, (y1 - y0) / 2, mat, 12, ovalo=(1, .42), giro_ref=Y)
        for s in (-1, 1):
            p, n = sup.punto_frente(s * ancho * .42, ym, atras); caja(pz, p + n * (sale + .055), (.022, (y1 - y0) * .72, .018), mat, .012); tubo(pz, p - n * .08, p + n * (sale + .03), .018, "metal_osc", 8)
    return pz


def patente(pz, centro, normal, texto="ZOM 813", ancho=.36, alto=.12, mat="d8d4c0", letras="22336a"):
    n = Vector(normal).normalized(); ea = Y.cross(n).normalized(); eb = n.cross(ea)
    extruir(pz, rect(-ancho / 2, -alto / 2, ancho / 2, alto / 2, .012), Vector(centro), ea, eb, .006, color(mat), .002)
    mallar_texto(pz, texto, Vector(centro) + n * .003, ea, eb, alto * .62, color(letras), .002, ancho_max=ancho * .86)


# ================================================================== DETALLES DE AFUERA
def espejo(lado, sup, z, y, tam=(.085, .06), mat="pintura", tipo="moderno", padre=None):
    """Espejo lateral, pieza espejo_i / espejo_d. tipo "clasico": redondo cromado con varilla; "camion": alto con dos caños."""
    p, n = sup.punto_costado(z, y, lado); pz = pieza("espejo_d" if lado > 0 else "espejo_i", p, padre); s = lado; a, b = tam
    if tipo == "clasico":
        q = p + V(s * .10, .09, .0); barrido(pz, bezier(p, p + V(s * .05, .02, 0), q, 5), .005, "cromo", 6); disco(pz, p, n, .016, .008, "cromo", 12)
        revolucion(pz, q, V(-s * .15, 0, 1), [(0, -.03), (.03, -.026), (.055, -.01), (.056, .002), (.052, .004)], "cromo", 20); revolucion(pz, q, V(-s * .15, 0, 1), [(.052, .003), (0, .003)], "espejo", 20)
        return pz
    if tipo == "camion":
        q = p + V(s * .20, .02, -.02)
        for k in (-1, 1): barrido(pz, codos([p + Y * k * b * .8, q + Y * k * b * 1.12, q + Y * k * b * .5], .02, 3), .008, "metal_osc", 6)
        caja(pz, q, (a, b, .022), "plastico", .015); extruir(pz, rect(-a * .9, -b * .92, a * .9, b * .92, .012), q + Z * .0225, X, Y, .002, "espejo"); return pz
    q = p + V(s * (.05 + a), .035, -.0)
    loft(pz, [superelipse(p - n * .01, -Z * s, Y, .035, .022, 3, 14), superelipse(p + V(s * .05, .02, 0), -Z * s, Y, .024, .016, 3, 14), superelipse(q - X * s * a * .7 , -Z * s, Y, .022, .018, 3, 14)], "plastico")
    ej = V(-s * .12, 0, 1).normalized(); ex = Y.cross(ej)
    secs = [superelipse(q - ej * d, ex, Y, a * k, b * k, 3.4, 24) for d, k in ((.062, .30), (.055, .62), (.035, .9), (.0, 1.0), (-.018, 1.0), (-.022, .95), (-.014, .92))]
    loft(pz, secs, mat, tapas=False); pz.cara([pz.vert(v) for v in secs[0][::-1]], mat); loft(pz, [superelipse(q + ej * .013, ex, Y, a * .93, b * .93, 3.4, 24), superelipse(q + ej * .0135, ex, Y, a * .93, b * .93, 3.4, 24)], "espejo")
    return pz


def manija(pz, sup, z, y, lado, tipo="moderna", mat="plastico"):
    p, n = sup.punto_costado(z, y, lado); t = Z if lado > 0 else Z
    if tipo == "cromada":
        barrido(pz, [p + n * .002 - t * .075, p + n * .025 - t * .06, p + n * .03, p + n * .022 + t * .06], [.009, .010, .010, .007], "cromo", 8, ovalo=(1, .7)); disco(pz, p - t * .06, n, .017, .012, "cromo", 14, bisel=.003)
    else:
        u = n.cross(t).normalized(); 
        extruir(pz, rect(-.075, -.022, .075, .022, .018), p + n * .0015, t, u, .005, "interior_negro")
        caja(pz, p + n * .014 + u * .004, (.072, .011, .007), mat, .006, (t, u, n))
    disco(pz, p + t * .105 + n * .002, n, .009, .008, "cromo", 10)


def manija_dentro(pz, x, y, z, lado, manivela=True, apoyabrazos=True, parlante=True, mat="plastico", y_piso=.35):
    """Interior de la puerta: x = cara interna de la puerta (positivo), lado = 1/-1."""
    s = lado; e = -X * s
    if apoyabrazos:
        caja(pz, V(s * (x - .028), y, z), (.032, .022, .19), mat, .014); caja(pz, V(s * (x - .045), y + .024, z - .08), (.014, .004, .045), "interior_negro", .003)
    q = V(s * (x - .008), y + .13, z - .16); extruir(pz, rect(-.05, -.02, .05, .02, .012), q, Z * s, Y, .012, "interior_negro"); caja(pz, q + e * .010, (.005, .009, .036), "cromo", .004)
    if manivela:
        q = V(s * (x - .012), y - .06, z + .02 - .12); disco(pz, q, e, .024, .016, mat, 14, bisel=.004); w = q + e * .02 + V(0, -.05, .07)
        barrido(pz, [q + e * .012, q + e * .02 + V(0, -.025, .035), w], .007, "cromo", 6); tubo(pz, w, w + e * .028, .010, mat, 10)
    if parlante:
        q = V(s * (x - .005), y_piso + .14, z - .27); disco(pz, q, e, .075, .014, mat, 22, bisel=.004); disco(pz, q + e * .006, e, .058, .006, "interior_negro", 20)
        for k in (.02, .035, .05): revolucion(pz, q + e * .009, e, [(k + .003, 0), (k, .003), (k - .003, 0)], mat, 18)


def limpiaparabrisas(pz, sup_vidrio, z_base, y_base, xs=((-.55, -.05), (.05, .55)), atras=False):
    """Un brazo por par (x del pivote, x donde termina la goma), acostado sobre el vidrio."""
    for x0, x1 in xs:
        def P(x, y, d):
            p, n = sup_vidrio.punto_frente(x, y, atras); return p + n * d
        a, b = P(x0, y_base, .016), P(x0 + (x1 - x0) * .55, y_base + .045, .022); disco(pz, a, V(0, 1, -.6), .014, .02, "plastico", 10)
        tubo(pz, a, b, .005, "plastico", 6, r2=.004)
        g = [P(x0 + (x1 - x0) * (.12 + .88 * i / 6), y_base + .02 + .055 * i / 6, .011) for i in range(7)]; barrido(pz, g, .005, "goma", 5, ovalo=(.6, 1.2), giro_ref=Y)


def antena(pz, p, largo=.75, inclina=-.3):
    p = Vector(p); revolucion(pz, p, Y, [(.016, 0), (.012, .015), (.006, .03), (0, .035)], "plastico", 10); tubo(pz, p + Y * .02, p + V(0, largo * .95, -inclina * largo), .003, "metal", 5, r2=.0015)


def escape(pz, p, largo=1.6, r=.026):
    """p = punta del caño (atrás). Silenciador y caño por debajo."""
    p = Vector(p); revolucion(pz, p - Z * .05, Z, [(r, -.1), (r, .05), (r * .85, .05), (r * .82, -.05), (0, -.05)], "metal", 14)
    s = p + V(0, .02, -.36); loft(pz, [superelipse(s + Z * d, X, Y, .10 * k, .055 * k, 3, 16) for d, k in ((-.24, .4), (-.22, 1), (.18, 1), (.2, .4))], "metal")
    barrido(pz, codos([s - Z * .2, s - Z * .45 + V(-p.x * .7, .02, 0), s + V(-p.x * .7, .02, -largo)], .08), r * .85, "metal", 8)


def moldura(pz, sup, puntos, mat="plastico", alto=.02, sale=.006, lados=(-1, 1)):
    """Moldura pegada al costado siguiendo [(z, y), ...]."""
    f = curva([(z, y) for z, y in puntos]); z0, z1 = puntos[0][0], puntos[-1][0]; n = max(6, int((z1 - z0) / .12))
    for s in lados:
        pts = [(lambda q: q[0] + q[1] * sale * .3)(sup.punto_costado(z0 + (z1 - z0) * i / n, f(z0 + (z1 - z0) * i / n), s)) for i in range(n + 1)]
        barrido(pz, pts, alto, mat, 8, ovalo=(1, sale / alto), giro_ref=Y)


# ================================================================== MECÁNICA
def motor(pz, centro, tipo="nafta", ancho=.34, z_radiador=None, y_piso=None):
    """Lo que se ve cuando se abre o vuela el capó. centro = medio del bloque. tipo "nafta", "electrico"."""
    c = Vector(centro); a = ancho
    if tipo == "electrico":
        caja(pz, c, (a, .12, .22), "aluminio", .02); 
        for i in range(9): caja(pz, c + V(-a * .8 + a * 1.6 * i / 8, .125, 0), (.008, .012, .19), "aluminio", .003, pasos=1)
        for i in range(3): barrido(pz, bezier3(c + V(-.12 + .05 * i, .08, .2), c + V(-.12 + .05 * i, .16, .3), c + V(.2, .12, .34), c + V(.32, .02, .30 + .03 * i), 8), .014, color("e06a10"), 8)
        mallar_texto(pz, "HIGH VOLTAGE", c + V(0, .142, -.02), X, -Z, .05, color("e8b018"), .002, ancho_max=a * 1.3)
    else:
        caja(pz, c - Y * .06, (a * .8, .14, .20), "metal_osc", .02); caja(pz, c + Y * .09, (a * .72, .035, .12), "aluminio", .015)
        for i in range(4):
            x = -a * .5 + a * i / 3; tubo(pz, c + V(x, .12, 0), c + V(x, .145, 0), .014, "plastico", 8); barrido(pz, bezier3(c + V(x, .145, 0), c + V(x, .2, .05), c + V(a * .4, .18, .14), c + V(a * .7, .06, .16), 7), .005, color("8a1c18"), 5)
        disco(pz, c + V(-a * .1, .19, -.02), Y, .13, .06, "plastico", 26, bisel=.012); disco(pz, c + V(-a * .1, .225, -.02), Y, .02, .012, "cromo", 8)
        for i, (x, y, r) in enumerate(((-a * .85, -.02, .055), (-a * .85, -.17, .075), (-a * .85, .06, .035))): disco(pz, c + V(x, y, -.05 + .07 * (i == 2)), X, r, .03, "metal", 18, bisel=.004)
    b = c + V(a + .12, .0, -.02); caja(pz, b, (.085, .09, .12), "plastico", .008)
    for s, m in ((-1, "a02018"), (1, "20242c")):
        tubo(pz, b + V(0, .09, .07 * s), b + V(0, .11, .07 * s), .012, "metal", 8); barrido(pz, bezier(b + V(0, .108, .07 * s), b + V(-.05, .16, .06 * s), b + V(-.2, .02, .05 * s), 6), .008, color(m), 6)
    q = c + V(-a - .14, .02, .1); caja(pz, q, (.07, .08, .09), color("cfd2c4"), .02); tubo(pz, q + Y * .08, q + Y * .1, .022, color("2050a0"), 12)
    if z_radiador is not None:
        r = V(0, c.y - .04, z_radiador); caja(pz, r, (a * 1.15, .18, .025), "metal_osc", .006); caja(pz, r + Y * .185, (a * 1.2, .022, .035), "plastico", .008)
        disco(pz, r + Z * .05, Z, .15, .02, "plastico", 22); barrido(pz, bezier(r + V(-a * .8, .17, .02), r + V(-a * .7, .26, .1), c + V(-a * .4, .08, -.12), 6), .018, "goma", 8)


def pasarruedas(pz, z, y, r, ancho_max, prof=.24, mat="interior_negro", seg=14):
    """Medio cilindro negro dentro del guardabarros (los dos lados), para que no se vea a través."""
    for s in (-1, 1):
        a = [V(s * ancho_max, y + r * math.sin(t), z + r * math.cos(t)) for t in [math.pi * (-.12 + 1.24 * i / seg) for i in range(seg + 1)]]
        b = [V(s * (ancho_max - prof), p.y, p.z) for p in a]
        loft(pz, [a, b] if s > 0 else [b, a], mat, tapas=False, cerrado=False)
        i = [pz.vert(p) for p in b]; pz.cara(i if s < 0 else i[::-1], mat)
