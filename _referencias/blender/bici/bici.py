# BICI ELÉCTRICA NUEVA (20/12/2026): se arma entera por código y se exporta para el juego.
#   /Applications/Blender.app/Contents/MacOS/Blender -b --python _referencias/blender/bici/bici.py -- <repo del juego>
# Hace DOS bicis con las mismas medidas (así la pose del ciclista vale para las dos):
#   "ebike"   eléctrica moderna: batería metida en el tubo inferior, motor en el pedalier, pantallita,
#             frenos de disco, horquilla con suspensión y ruedas gordas (3,5").
#   "clasica" bici normal sin motor: cuadro de tubos finos de acero, horquilla rígida, frenos de pinza
#             en la llanta, ruedas finas de paseo y parrilla atrás.
# Guarda assets/vehiculos/bici_hd/bici_ebike.glb, bici_clasica.glb y scripts/3d/bici_hd_datos.gd.
#
# Proporciones de una e-bike de montaña barata (rueda 27,5" con cubierta de 3"): distancia entre ejes 1,13 m,
# pedalier a 0,33 m del suelo, dirección inclinada 70°, tubo del sillín inclinado 73°, horquilla con
# suspensión, motor central en el pedalier, batería encima del tubo inferior, frenos de disco.
#
# Todas las medidas están en coordenadas de GODOT (metros): X a la derecha, Y arriba, la bici mira a -Z,
# el origen es el suelo debajo del pedalier. La función B() las pasa a Blender (Z arriba) al crear la malla.
#
# Piezas que se exportan (cada una es un objeto; el juego las cuelga de sus nodos):
#   cuadro      todo lo que no se mueve (origen = suelo)
#   direccion   horquilla, potencia, manillar, guardabarros y faro (gira con el manillar; origen = suelo)
#   rueda_tras / rueda_del   ruedas (origen = su eje)
#   biela_izq / biela_der    bielas apuntando hacia abajo (origen = pedalier). La derecha lleva el plato.
#   pedal_izq / pedal_der    pedales (origen = su eje)
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

REPO = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else os.getcwd()

# ------------------------------------------------------------------ medidas (Godot)
EJE_TRAS = Vector((0, 0.36, 0.55))
EJE_DEL = Vector((0, 0.36, -0.58))
PEDALIER = Vector((0, 0.33, 0.0))
R_RUEDA = 0.36           # radio con la cubierta (igual en las dos)
MODELO = "ebike"         # lo cambia main(): "ebike" o "clasica"
R_LLANTA = 0.282         # radio exterior de la llanta (ebike; la clásica la tiene más grande)
ANCHO_CUB = 0.088        # cubierta de 3,5" (ebike; la clásica 1,75")
ANCHO_GUARDA = 0.053     # medio ancho del guardabarros


def EBIKE():
    return MODELO == "ebike"
ANG_DIR = math.radians(20.0)   # dirección: 20° respecto a la vertical (70° respecto al suelo)
AVANCE_HORQ = 0.045      # la horquilla adelanta el eje 4,5 cm respecto al eje de dirección
ANG_SILLIN = math.radians(73.0)
LARGO_BIELA = 0.17
PEDAL_X = 0.16

D_DIR = Vector((0, math.cos(ANG_DIR), math.sin(ANG_DIR)))          # eje de dirección, hacia arriba
N_DIR = Vector((0, math.sin(ANG_DIR), -math.cos(ANG_DIR)))         # perpendicular, hacia delante
Z_DIR = -N_DIR                                                    # Z local del manillar (hacia atrás)
Q_DIR = EJE_DEL - AVANCE_HORQ * N_DIR                              # el eje de dirección a la altura del eje


def H(s):
    """Punto del eje de dirección a s metros (medidos desde la altura del eje delantero)."""
    return Q_DIR + s * D_DIR


def PATA(s, x):
    """Punto de la pata de la horquilla (paralela al eje de dirección, pasa por el eje delantero)."""
    return EJE_DEL + s * D_DIR + Vector((x, 0, 0))


D_SILLIN = Vector((0, math.sin(ANG_SILLIN), math.cos(ANG_SILLIN)))


def ST(l):
    """Punto del tubo del sillín a l metros del pedalier."""
    return PEDALIER + l * D_SILLIN


O_MANILLAR = H(0.68)     # el manillar gira alrededor de este punto (arriba del tubo de dirección)


def LOCAL_MAN(v):
    """Coordenadas locales del manillar (X, eje de dirección, Z hacia atrás) -> Godot."""
    return O_MANILLAR + v.x * Vector((1, 0, 0)) + v.y * D_DIR + v.z * Z_DIR


PUNO_LOCAL = Vector((0.30, 0.077, -0.07))     # centro del puño derecho, en coordenadas del manillar
FARO_LOCAL = Vector((0.0, -0.005, -0.15))
SILLIN = Vector((0, 0.975, 0.215))            # parte de arriba del sillín, en el medio


def B(v):
    """Godot -> Blender (el exportador glTF lo devuelve a Godot tal cual)."""
    return Vector((v[0], -v[2], v[1]))


# ------------------------------------------------------------------ acumulador de mallas por pieza
PIEZAS = {}
MATERIALES = ["pintura", "metal", "metal_osc", "goma", "goma_lateral", "plastico", "cuero", "cadena", "disco",
              "faro_lente", "piloto", "pantalla", "led", "reflector"]


class Pieza:
    def __init__(self, nombre, origen):
        self.nombre = nombre
        self.origen = Vector(origen)
        self.v = []
        self.f = []
        self.m = []

    def vert(self, p):
        self.v.append(Vector(p) - self.origen)
        return len(self.v) - 1

    def cara(self, idx, mat):
        self.f.append(tuple(idx))
        self.m.append(MATERIALES.index(mat))


def pieza(nombre, origen=(0, 0, 0)):
    if nombre not in PIEZAS:
        PIEZAS[nombre] = Pieza(nombre, origen)
    return PIEZAS[nombre]


def marco_perp(t):
    """Dos vectores perpendiculares a t (para hacer círculos alrededor de un tubo)."""
    t = t.normalized()
    ref = Vector((1, 0, 0)) if abs(t.x) < 0.9 else Vector((0, 1, 0))
    a = t.cross(ref).normalized()
    b = t.cross(a).normalized()
    return a, b


def barrido(pz, puntos, radios, mat, seg=12, tapas=True, ovalo=None, giro_ref=None):
    """Tubo que sigue una línea de puntos (marcos que no se retuercen). radios: uno o uno por punto.
    ovalo: (escala_a, escala_b) para tubos ovalados. giro_ref: vector que marca hacia dónde va 'a'."""
    n = len(puntos)
    if not isinstance(radios, (list, tuple)):
        radios = [radios] * n
    tans = []
    for i in range(n):
        if i == 0:
            t = puntos[1] - puntos[0]
        elif i == n - 1:
            t = puntos[-1] - puntos[-2]
        else:
            t = (puntos[i + 1] - puntos[i]).normalized() + (puntos[i] - puntos[i - 1]).normalized()
        tans.append(t.normalized())
    if giro_ref is not None:
        a = (giro_ref - giro_ref.dot(tans[0]) * tans[0]).normalized()
    else:
        a, _ = marco_perp(tans[0])
    anillos = []
    for i in range(n):
        t = tans[i]
        a = (a - a.dot(t) * t).normalized()
        b = t.cross(a).normalized()
        sa, sb = ovalo if ovalo else (1.0, 1.0)
        anillo = []
        for k in range(seg):
            ang = 2 * math.pi * k / seg
            p = puntos[i] + radios[i] * (math.cos(ang) * a * sa + math.sin(ang) * b * sb)
            anillo.append(pz.vert(p))
        anillos.append(anillo)
    for i in range(n - 1):
        for k in range(seg):
            k2 = (k + 1) % seg
            pz.cara([anillos[i][k], anillos[i][k2], anillos[i + 1][k2], anillos[i + 1][k]], mat)
    if tapas:
        for extremo, signo in ((0, -1), (n - 1, 1)):
            # vértices propios: borde duro en la tapa
            c = puntos[extremo]
            idx = []
            for k in range(seg):
                idx.append(pz.vert(pz.v[anillos[extremo][k]] + pz.origen))
            centro = pz.vert(c)
            for k in range(seg):
                k2 = (k + 1) % seg
                if signo > 0:
                    pz.cara([idx[k], idx[k2], centro], mat)
                else:
                    pz.cara([idx[k2], idx[k], centro], mat)


def tubo(pz, a, b, r, mat, seg=12, tapas=True, r2=None, ovalo=None, giro_ref=None):
    barrido(pz, [Vector(a), Vector(b)], [r, r if r2 is None else r2], mat, seg, tapas, ovalo, giro_ref)


def bezier(p0, p1, p2, pasos=8):
    return [(1 - t) ** 2 * p0 + 2 * (1 - t) * t * p1 + t * t * p2 for t in [i / pasos for i in range(pasos + 1)]]


def bezier3(p0, p1, p2, p3, pasos=10):
    out = []
    for i in range(pasos + 1):
        t = i / pasos
        out.append((1 - t) ** 3 * p0 + 3 * (1 - t) ** 2 * t * p1 + 3 * (1 - t) * t * t * p2 + t ** 3 * p3)
    return out


def revolucion(pz, centro, eje, perfil, mat, seg=32, desde=0.0, hasta=2 * math.pi, cerrar=True, mats=None):
    """Gira un perfil [(radio, desplazamiento a lo largo del eje), ...] alrededor de 'eje'.
    mats: material por tramo del perfil (si no, 'mat' para todo)."""
    eje = Vector(eje).normalized()
    a, b = marco_perp(eje)
    completo = cerrar and abs(hasta - desde - 2 * math.pi) < 1e-6
    pasos = seg if completo else seg + 1
    anillos = []
    for j in range(pasos):
        ang = desde + (hasta - desde) * j / seg
        d = math.cos(ang) * a + math.sin(ang) * b
        anillos.append([pz.vert(Vector(centro) + r * d + x * eje) for (r, x) in perfil])
    for j in range(seg):
        j2 = (j + 1) % pasos if completo else j + 1
        for i in range(len(perfil) - 1):
            m = mats[i] if mats else mat
            pz.cara([anillos[j][i], anillos[j][i + 1], anillos[j2][i + 1], anillos[j2][i]], m)


def caja(pz, centro, ejes, medio, mat, bisel=0.0):
    """Caja orientada (ejes = 3 vectores unitarios, medio = medias medidas). bisel: chaflán en las aristas."""
    c = Vector(centro)
    ex, ey, ez = [Vector(e).normalized() for e in ejes]
    hx, hy, hz = medio
    if bisel <= 0:
        vs = {}
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    vs[(sx, sy, sz)] = c + sx * hx * ex + sy * hy * ey + sz * hz * ez
        caras = [((1, -1, -1), (1, 1, -1), (1, 1, 1), (1, -1, 1)), ((-1, -1, 1), (-1, 1, 1), (-1, 1, -1), (-1, -1, -1)),
                 ((-1, 1, -1), (-1, 1, 1), (1, 1, 1), (1, 1, -1)), ((-1, -1, 1), (-1, -1, -1), (1, -1, -1), (1, -1, 1)),
                 ((-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)), ((1, -1, -1), (-1, -1, -1), (-1, 1, -1), (1, 1, -1))]
        for cr in caras:
            pz.cara([pz.vert(vs[k]) for k in cr], mat)
        return
    # caja con chaflán: un bmesh cubo biselado
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=2.0)
    bmesh.ops.bevel(bm, geom=list(bm.edges) + list(bm.verts)[:0], offset=bisel, segments=2, affect="EDGES",
                    profile=0.5)
    # escala al tamaño (el bisel se hizo en el cubo de 2: hay que corregir proporciones)
    for v in bm.verts:
        x, y, z = v.co
        # los vértices biselados quedan a menos de 1: se estiran manteniendo el bisel de 'bisel' metros
        def ajusta(k, h):
            s = 1 if k >= 0 else -1
            ak = abs(k)
            return s * (h - (1 - ak)) if ak > 1 - bisel - 1e-6 else k * (h - bisel) / (1 - bisel)
        v.co = Vector((ajusta(x, hx), ajusta(y, hy), ajusta(z, hz)))
    for f in bm.faces:
        idx = [pz.vert(c + v.co.x * ex + v.co.y * ey + v.co.z * ez) for v in f.verts]
        pz.cara(idx, mat)
    bm.free()


def disco(pz, centro, eje, r, grosor, mat, seg=24, r_int=0.0):
    perfil = [(r_int, -grosor / 2), (r, -grosor / 2), (r, grosor / 2), (r_int, grosor / 2)]
    if r_int <= 0:
        perfil = [(0.0, -grosor / 2), (r, -grosor / 2), (r, grosor / 2), (0.0, grosor / 2)]
    else:
        perfil.append(perfil[0])
    revolucion(pz, centro, eje, perfil, mat, seg)


def bola(pz, centro, r, mat, seg=10):
    perfil = [(r * math.sin(math.pi * i / 6), -r * math.cos(math.pi * i / 6)) for i in range(7)]
    revolucion(pz, centro, (0, 1, 0), perfil, mat, seg)


def loft(pz, secciones, mat, tapas=True):
    """Une secciones (listas de puntos con la misma cantidad) en una superficie cerrada."""
    anillos = [[pz.vert(p) for p in sec] for sec in secciones]
    k = len(secciones[0])
    for i in range(len(anillos) - 1):
        for j in range(k):
            j2 = (j + 1) % k
            pz.cara([anillos[i][j], anillos[i][j2], anillos[i + 1][j2], anillos[i + 1][j]], mat)
    if tapas:
        for extremo, signo in ((0, -1), (len(anillos) - 1, 1)):
            sec = secciones[extremo]
            c = sum(sec, Vector()) / len(sec)
            idx = [pz.vert(p) for p in sec]
            ci = pz.vert(c)
            for j in range(k):
                j2 = (j + 1) % k
                pz.cara([idx[j], idx[j2], ci] if signo > 0 else [idx[j2], idx[j], ci], mat)


def superelipse(centro, ea, eb, ra, rb, n=4.0, seg=16):
    pts = []
    for i in range(seg):
        t = 2 * math.pi * i / seg
        c, s = math.cos(t), math.sin(t)
        x = math.copysign(abs(c) ** (2 / n), c) * ra
        y = math.copysign(abs(s) ** (2 / n), s) * rb
        pts.append(centro + x * ea + y * eb)
    return pts


# ================================================================== RUEDAS
def rueda(nombre, eje_pos, trasera):
    pz = pieza(nombre, eje_pos)
    X = Vector((1, 0, 0))
    c = eje_pos
    # Cubierta: perfil redondeado, con banda de rodadura oscura y flancos color canela (más visible de noche)
    w = ANCHO_CUB / 2
    r0 = R_LLANTA - 0.006
    alto_taco = 0.0045 if EBIKE() else 0.0022

    def sup(a):
        """Punto del perfil de la cubierta (radio, x) para a entre -pi/2 (flanco izq.) y pi/2 (flanco der.)."""
        rr = r0 + (R_RUEDA - alto_taco - r0) * (0.5 + 0.5 * math.cos(a)) ** 0.55
        return rr, w * math.sin(a)
    perfil = [sup(-math.pi / 2 + math.pi * i / 14) for i in range(15)]
    mats = ["goma_lateral" if (i < 4 or i >= 10) else "goma" for i in range(14)]
    revolucion(pz, c, X, perfil, "goma", seg=48, mats=mats)
    # Tacos: bloques bajos pegados a la banda (filas de los hombros y del centro, alternadas)
    n_tacos = 40
    for i in range(n_tacos):
        ang = 2 * math.pi * i / n_tacos
        radial = Vector((0, math.cos(ang), math.sin(ang)))
        tang = Vector((0, -math.sin(ang), math.cos(ang)))
        filas = [(-0.85, 0.0075, 0.011), (0.85, 0.0075, 0.011)] if i % 2 == 0 else [(-0.3, 0.008, 0.009), (0.3, 0.008, 0.009)]
        if not EBIKE():  # cubierta de paseo: dibujo bajito y fino
            filas = [(-0.5, 0.004, 0.012), (0.5, 0.004, 0.012)] if i % 2 == 0 else [(0.0, 0.004, 0.012)]
        for (a, hx, ht) in filas:
            rr, xx = sup(a)
            r2, x2 = sup(a + 0.01)
            # normal del perfil en ese punto (en el plano radial-x)
            dr, dx = r2 - rr, x2 - xx
            nr, nx = dx, -dr
            l = math.hypot(nr, nx)
            nr, nx = nr / l, nx / l
            if nr < 0:
                nr, nx = -nr, -nx
            normal = radial * nr + X * nx
            lateral = X * nr - radial * nx
            centro = c + radial * rr + X * xx + normal * (alto_taco * 0.5 - 0.001)
            caja(pz, centro, (lateral, normal, tang), (hx, alto_taco * 0.5 + 0.001, ht), "goma")
    # Llanta: perfil en U de aluminio con un canal
    perfil_ll = [(R_LLANTA - 0.03, -0.018), (R_LLANTA - 0.002, -0.022), (R_LLANTA, -0.02), (R_LLANTA - 0.012, -0.012),
                 (R_LLANTA - 0.012, 0.012), (R_LLANTA, 0.02), (R_LLANTA - 0.002, 0.022), (R_LLANTA - 0.03, 0.018),
                 (R_LLANTA - 0.03, -0.018)]
    if not EBIKE():
        perfil_ll = [(r, x * 0.6) for (r, x) in perfil_ll]
    revolucion(pz, c, X, perfil_ll, "metal", seg=48)
    # Buje (y en la trasera, el piñón)
    perfil_buje = [(0.008, -0.07), (0.016, -0.07), (0.016, -0.045), (0.034, -0.04), (0.034, -0.034), (0.017, -0.03),
                   (0.015, 0.0), (0.017, 0.03), (0.034, 0.034), (0.034, 0.04), (0.016, 0.045), (0.016, 0.07), (0.008, 0.07)]
    revolucion(pz, c, X, perfil_buje, "metal_osc", seg=16)
    # Radios: 32, cruzados (cada uno sale del ala del buje tangente y llega a la llanta)
    n_r = 32
    for i in range(n_r):
        lado = 1 if i % 2 == 0 else -1
        ang_l = 2 * math.pi * i / n_r
        sentido = 1 if (i // 2) % 2 == 0 else -1
        ang_b = ang_l + sentido * 0.55
        p_buje = c + X * (lado * 0.037) + 0.03 * Vector((0, math.cos(ang_b), math.sin(ang_b)))
        p_llanta = c + X * (lado * 0.004) + (R_LLANTA - 0.026) * Vector((0, math.cos(ang_l), math.sin(ang_l)))
        tubo(pz, p_buje, p_llanta, 0.0019, "metal", seg=4, tapas=False)
    # Válvula
    ang = 0.3
    rv = Vector((0, math.cos(ang), math.sin(ang)))
    tubo(pz, c + rv * (R_LLANTA - 0.03), c + rv * (R_LLANTA - 0.055), 0.004, "metal", seg=6)
    if not EBIKE():
        # la clásica frena en la llanta: una franja de frenado brillante a cada lado
        for sx in (-1, 1):
            revolucion(pz, c, X, [(R_LLANTA - 0.012, sx * 0.0225), (R_LLANTA - 0.002, sx * 0.0225)], "disco", seg=48)
    # Disco de freno a la izquierda (con agujeros simulados por la forma de estrella)
    xd = -0.052 if not trasera else -0.058
    if EBIKE():
        revolucion(pz, c + X * xd, X, [(0.062, -0.001), (0.08, -0.001), (0.08, 0.001), (0.062, 0.001), (0.062, -0.001)],
               "disco", seg=40)
        for i in range(5):  # araña del disco hasta el buje
            a1 = 2 * math.pi * i / 5
            d1 = Vector((0, math.cos(a1), math.sin(a1)))
            caja(pz, c + X * xd + d1 * 0.042, (X, d1, X.cross(d1)), (0.0015, 0.022, 0.006), "disco")
        disco(pz, c + X * xd, X, 0.024, 0.004, "metal_osc", seg=12, r_int=0.012)
    if trasera:
        # Piñones (cassette) a la derecha: 6 coronas escalonadas en una sola pieza
        prof = [(0.016, 0.04)]
        for i in range(6):
            r = 0.05 - i * 0.0055
            x = 0.04 + i * 0.0045
            prof += [(r, x), (r, x + 0.0022), (r - 0.006, x + 0.0024)]
        prof.append((0.016, prof[-1][1]))
        revolucion(pz, c, X, prof, "metal", seg=24)
    # Eje y tuercas (giran con la rueda; son redondas, no se nota)
    tubo(pz, c + X * -0.082, c + X * 0.082, 0.006, "metal", seg=8)
    for s in (-1, 1):
        disco(pz, c + X * (s * 0.078), X, 0.009, 0.006, "metal", seg=6)
    return pz


# ================================================================== CUADRO
def cuadro():
    pz = pieza("cuadro")
    # Tubo de dirección (con las cazoletas arriba y abajo)
    tubo(pz, H(0.415), H(0.645), 0.025, "pintura", seg=16)
    tubo(pz, H(0.405), H(0.42), 0.029, "metal_osc", seg=16)
    tubo(pz, H(0.64), H(0.655), 0.028, "metal_osc", seg=16)
    cm = PEDALIER + Vector((0, -0.012, -0.03))
    if not EBIKE():
        return cuadro_clasica(pz)
    # Carcasa del motor central (alrededor del pedalier)
    perfil_m = [(0.0, -0.055), (0.06, -0.055), (0.072, -0.048), (0.075, -0.035), (0.075, 0.035), (0.072, 0.048),
                (0.06, 0.055), (0.0, 0.055)]
    revolucion(pz, cm, (1, 0, 0), perfil_m, "metal_osc", seg=28)
    # tapa del lado izquierdo con tornillos
    for i in range(6):
        a = 2 * math.pi * i / 6 + 0.3
        p = cm + Vector((-0.056, 0.055 * math.cos(a), 0.055 * math.sin(a)))
        disco(pz, p, (1, 0, 0), 0.0055, 0.004, "metal", seg=6)
    # el motor sube hacia el tubo inferior (lóbulo)
    caja(pz, PEDALIER + Vector((0, 0.04, -0.085)), (Vector((1, 0, 0)), Vector((0, 0.8, -0.6)), Vector((0, 0.6, 0.8))),
         (0.045, 0.05, 0.045), "metal_osc", bisel=0.015)
    # Eje del pedalier (une las dos bielas a través del motor)
    tubo(pz, PEDALIER + Vector((-0.095, 0, 0)), PEDALIER + Vector((0.095, 0, 0)), 0.011, "metal_osc", seg=10)
    # Tubo inferior (ovalado, gordo: lleva la batería encima)
    di_a = PEDALIER + Vector((0, 0.07, -0.1))
    di_b = H(0.5)
    eje_di = (di_b - di_a).normalized()
    arriba_di = Vector((1, 0, 0)).cross(eje_di).normalized()      # perpendicular al tubo, hacia arriba
    if arriba_di.y < 0:
        arriba_di = -arriba_di
    # tubo gordo y ovalado: la batería va METIDA dentro (se ve la tapa por debajo)
    tubo(pz, di_a, di_b + eje_di * 0.01, 0.045, "pintura", seg=20, ovalo=(1.0, 0.86), giro_ref=arriba_di)
    # Tubo superior (algo curvo, baja hacia el sillín)
    ts_a = H(0.6)
    ts_b = ST(0.47)
    medio = (ts_a + ts_b) / 2 + Vector((0, 0.025, 0))
    barrido(pz, bezier(ts_a, medio, ts_b, 8), 0.019, "pintura", seg=14)
    # Tubo del sillín
    tubo(pz, PEDALIER + D_SILLIN * 0.03, ST(0.5), 0.0175, "pintura", seg=14)
    # Abrazadera del sillín con su palanca
    tubo(pz, ST(0.485), ST(0.515), 0.021, "metal_osc", seg=14)
    palanca_a = ST(0.5) + Vector((0.022, 0, 0))
    tubo(pz, palanca_a, palanca_a + Vector((0.008, -0.01, 0.055)), 0.004, "metal_osc", seg=6)
    # Tija del sillín
    tubo(pz, ST(0.45), ST(0.605), 0.0138, "metal", seg=12)
    # Unión de las vainas y los tirantes (soldaduras: un anillo más gordo)
    tubo(pz, ST(0.415), ST(0.445), 0.021, "pintura", seg=14)
    # Vainas (abajo) y tirantes (arriba), uno por lado, hasta las punteras del eje trasero
    punt = {}
    for s in (-1, 1):
        p_eje = EJE_TRAS + Vector((s * 0.068, 0, 0))
        punt[s] = p_eje
        va = PEDALIER + Vector((s * 0.03, 0.01, 0.045))
        vm = (va + p_eje) / 2 + Vector((s * 0.022, -0.005, 0))
        barrido(pz, bezier(va, vm, p_eje + Vector((0, -0.004, -0.02)), 8), [0.016, 0.015, 0.014, 0.0135, 0.013, 0.0125, 0.012, 0.0115, 0.011],
                "pintura", seg=10)
        ta = ST(0.43) + Vector((s * 0.012, 0, 0.01))
        tm = (ta + p_eje) / 2 + Vector((s * 0.03, 0.01, 0))
        barrido(pz, bezier(ta, tm, p_eje + Vector((0, 0.018, -0.012)), 8), 0.0115, "pintura", seg=10)
        # Puntera (la chapa donde va el eje)
        caja(pz, p_eje + Vector((0, 0.006, -0.008)), (Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))),
             (0.005, 0.03, 0.03), "pintura", bisel=0.006)
    # Puente entre los tirantes (encima de la rueda) + soporte del guardabarros
    d_t = (ST(0.43) - EJE_TRAS).normalized()
    p_puente = EJE_TRAS + d_t * 0.43
    ancho_t = 0.05
    tubo(pz, p_puente + Vector((-ancho_t, 0, 0)), p_puente + Vector((ancho_t, 0, 0)), 0.008, "pintura", seg=8)
    rad = (p_puente - EJE_TRAS).normalized()
    tubo(pz, p_puente, EJE_TRAS + rad * 0.386, 0.006, "metal_osc", seg=8)
    # Puente entre las vainas
    p_pv = PEDALIER + Vector((0, 0.005, 0.2))
    tubo(pz, p_pv + Vector((-0.045, 0, 0)), p_pv + Vector((0.045, 0, 0)), 0.008, "pintura", seg=8)
    # Batería integrada: la tapa de plástico asoma por debajo del tubo, con su cerradura en el costado,
    # el enchufe de carga con tapita y 4 leds de carga encima del tubo, cerca del pedalier
    largo = (di_b - di_a).length
    lado_b = Vector((1, 0, 0))
    secs = []
    t0, t1 = 0.16, 0.84
    for i in range(9):
        t = t0 + (t1 - t0) * i / 8
        ext = 1.0 if 0 < i < 8 else 0.8
        centro = di_a + eje_di * (largo * t) - arriba_di * 0.024
        secs.append(superelipse(centro, lado_b, arriba_di, 0.036 * ext, 0.024 * ext, n=3.0, seg=16))
    loft(pz, secs, "plastico")
    # costura entre el tubo y la batería (una línea fina más oscura a cada lado)
    for sx in (-1, 1):
        tubo(pz, di_a + eje_di * (largo * (t0 + 0.02)) + lado_b * sx * 0.0425 - arriba_di * 0.012,
             di_a + eje_di * (largo * (t1 - 0.02)) + lado_b * sx * 0.0425 - arriba_di * 0.012, 0.0022, "metal_osc", seg=5)
    p_cerr = di_a + eje_di * (largo * 0.26) + lado_b * 0.046 - arriba_di * 0.01
    disco(pz, p_cerr, (1, 0, 0), 0.008, 0.005, "metal", seg=10)
    p_carga = di_a + eje_di * (largo * 0.7) + lado_b * 0.045
    disco(pz, p_carga, (1, 0, 0), 0.011, 0.006, "goma", seg=12)
    for i in range(4):
        p_led = di_a + eje_di * (largo * (0.2 + i * 0.028)) + arriba_di * (0.045 * 0.86 + 0.001)
        caja(pz, p_led, (lado_b, arriba_di, eje_di), (0.005, 0.0018, 0.0035), "led")
    # Motor: cable que sale del motor y se mete en el tubo inferior
    barrido(pz, bezier(cm + Vector((0.03, 0.05, -0.05)), cm + Vector((0.05, 0.09, -0.1)), di_a + eje_di * 0.09 + Vector((0.03, 0, 0)), 6),
            0.0045, "plastico", seg=6)
    # Cables por fuera, pegados a las vainas: freno trasero (izquierda) y cambio (derecha)
    for s, final in ((-1, None), (1, None)):
        va = PEDALIER + Vector((s * 0.045, 0.03, 0.05))
        p_eje = punt[s]
        pts = bezier(va, (va + p_eje) / 2 + Vector((s * 0.024, 0.014, 0)), p_eje + Vector((s * 0.008, 0.03, -0.05)), 8)
        barrido(pz, pts, 0.003, "plastico", seg=5)
    # Pinza de freno trasera (en el tirante izquierdo)
    a_cal = 2.15
    d_cal = Vector((0, math.cos(a_cal - math.pi / 2), -math.sin(a_cal - math.pi / 2)))
    d_cal = Vector((0, 0.72, -0.69)).normalized()
    p_cal = EJE_TRAS + d_cal * 0.08 + Vector((-0.066, 0, 0))
    tg = Vector((1, 0, 0)).cross(d_cal).normalized()
    caja(pz, p_cal, (Vector((1, 0, 0)), d_cal, tg), (0.014, 0.014, 0.026), "metal_osc", bisel=0.005)
    caja(pz, p_cal + d_cal * 0.018 + Vector((-0.002, 0, 0)), (Vector((1, 0, 0)), d_cal, tg), (0.004, 0.012, 0.02), "metal_osc")
    # Patilla (pata de cabra) recogida a lo largo de la vaina izquierda
    pa = PEDALIER + Vector((-0.05, -0.01, 0.07))
    pb = pa + Vector((-0.03, 0.02, 0.24))
    tubo(pz, pa, pb, 0.008, "metal_osc", seg=8)
    caja(pz, pb, (Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))), (0.012, 0.004, 0.02), "metal_osc")
    disco(pz, pa, (1, 0, 0), 0.014, 0.012, "metal_osc", seg=10)
    transmision(pz, punt)
    # Portaluz trasero... (el piloto va en el guardabarros: ver guardabarros_tras)
    guardabarros(pz, EJE_TRAS, -50, 118, atras=True)
    # Soportes del guardabarros trasero: varillas desde el borde hasta las punteras
    for s in (-1, 1):
        a = math.radians(98)
        borde = EJE_TRAS + Vector((s * (ANCHO_GUARDA - 0.003), 0.384 * math.cos(a), 0.384 * math.sin(a)))
        tubo(pz, borde, punt[s] + Vector((s * 0.008, 0.012, 0.012)), 0.0032, "metal", seg=6)
    # Piloto trasero (rojo) en la cola del guardabarros
    a = math.radians(102)
    pp = EJE_TRAS + Vector((0, 0.394 * math.cos(a), 0.394 * math.sin(a)))
    rad = Vector((0, math.cos(a), math.sin(a)))
    tg = Vector((1, 0, 0)).cross(rad)
    caja(pz, pp, (Vector((1, 0, 0)), rad, tg), (0.03, 0.012, 0.016), "plastico", bisel=0.004)
    caja(pz, pp + rad * 0.005 + tg * 0.0, (Vector((1, 0, 0)), rad, tg), (0.026, 0.009, 0.0175), "piloto")
    return pz


def cuadro_clasica(pz):
    """Cuadro de la bici clásica: rombo de tubos finos de acero, caja del pedalier normal, parrilla atrás."""
    X = Vector((1, 0, 0))
    # Caja del pedalier y eje
    tubo(pz, PEDALIER + Vector((-0.036, 0, 0)), PEDALIER + Vector((0.036, 0, 0)), 0.021, "pintura", seg=14)
    tubo(pz, PEDALIER + Vector((-0.095, 0, 0)), PEDALIER + Vector((0.095, 0, 0)), 0.011, "metal_osc", seg=10)
    # Tubo inferior, superior (recto, casi horizontal) y del sillín
    tubo(pz, PEDALIER + Vector((0, 0.006, -0.012)), H(0.47), 0.0185, "pintura", seg=14)
    tubo(pz, H(0.6), ST(0.5), 0.0165, "pintura", seg=14)
    tubo(pz, PEDALIER + D_SILLIN * 0.01, ST(0.52), 0.0165, "pintura", seg=14)
    # Racores: los manguitos de las uniones (más gordos, como en las bicis de acero de antes)
    for a, b in ((H(0.44), H(0.5)), (H(0.57), H(0.63)), (ST(0.47), ST(0.53))):
        tubo(pz, a, b, 0.0255 if a.z < -0.2 else 0.0195, "pintura", seg=14)
    tubo(pz, ST(0.505), ST(0.53), 0.02, "metal", seg=12)  # abrazadera del sillín
    tubo(pz, ST(0.5), ST(0.605), 0.0125, "metal", seg=12)  # tija
    # Vainas y tirantes
    punt = {}
    for s in (-1, 1):
        p_eje = EJE_TRAS + Vector((s * 0.065, 0, 0))
        punt[s] = p_eje
        va = PEDALIER + Vector((s * 0.02, 0.0, 0.015))
        vm = (va + p_eje) / 2 + Vector((s * 0.025, 0, 0))
        barrido(pz, bezier(va, vm, p_eje + Vector((0, -0.004, -0.02)), 8), 0.0105, "pintura", seg=10)
        ta = ST(0.49) + Vector((s * 0.01, 0, 0.012))
        tm = (ta + p_eje) / 2 + Vector((s * 0.028, 0, 0))
        barrido(pz, bezier(ta, tm, p_eje + Vector((0, 0.018, -0.012)), 8), 0.0085, "pintura", seg=10)
        caja(pz, p_eje + Vector((0, 0.006, -0.008)), (X, Vector((0, 1, 0)), Vector((0, 0, 1))), (0.004, 0.026, 0.026), "pintura", bisel=0.005)
    d_t = (ST(0.49) - EJE_TRAS).normalized()
    p_puente = EJE_TRAS + d_t * 0.43
    tubo(pz, p_puente + Vector((-0.04, 0, 0)), p_puente + Vector((0.04, 0, 0)), 0.007, "pintura", seg=8)
    p_pv = PEDALIER + Vector((0, 0.003, 0.18))
    tubo(pz, p_pv + Vector((-0.038, 0, 0)), p_pv + Vector((0.038, 0, 0)), 0.007, "pintura", seg=8)
    # Freno trasero de pinza: cuelga del puente de los tirantes y abraza la llanta
    rad = (p_puente - EJE_TRAS).normalized()
    tg = X.cross(rad).normalized()
    cuerpo = p_puente - rad * 0.012
    caja(pz, cuerpo, (X, rad, tg), (0.03, 0.008, 0.008), "metal", bisel=0.003)
    for sx in (-1, 1):
        brazo = [cuerpo + X * sx * 0.028, EJE_TRAS + rad * (R_LLANTA + 0.03) + X * sx * 0.03, EJE_TRAS + rad * (R_LLANTA - 0.006) + X * sx * 0.026]
        barrido(pz, brazo, 0.0045, "metal", seg=6)
        caja(pz, EJE_TRAS + rad * (R_LLANTA - 0.006) + X * sx * 0.022, (X, rad, tg), (0.003, 0.006, 0.016), "goma")
    # Cable del freno trasero por encima del tubo superior
    barrido(pz, bezier(H(0.6) + Vector((0.0, 0.03, 0.02)), (H(0.6) + ST(0.5)) / 2 + Vector((0, 0.03, 0)), ST(0.5) + Vector((0.0, 0.025, 0.015)), 8), 0.0028, "plastico", seg=5)
    barrido(pz, bezier(ST(0.5) + Vector((0.0, 0.025, 0.015)), ST(0.5) + Vector((0.0, 0.03, 0.12)), cuerpo + Vector((0, 0.02, 0)), 6), 0.0028, "plastico", seg=5)
    # Cable del cambio por la vaina derecha
    pts = bezier(PEDALIER + Vector((0.03, 0.018, 0.04)), (PEDALIER + punt[1]) / 2 + Vector((0.03, 0.018, 0)), punt[1] + Vector((0.01, 0.03, -0.05)), 8)
    barrido(pz, pts, 0.0028, "plastico", seg=5)
    # Pata de cabra
    pa = PEDALIER + Vector((-0.035, -0.008, 0.06))
    pb = pa + Vector((-0.035, 0.02, 0.24))
    tubo(pz, pa, pb, 0.007, "metal", seg=8)
    caja(pz, pb, (X, Vector((0, 1, 0)), Vector((0, 0, 1))), (0.011, 0.004, 0.018), "metal")
    disco(pz, pa, (1, 0, 0), 0.013, 0.01, "metal", seg=10)
    transmision(pz, punt)
    guardabarros(pz, EJE_TRAS, -50, 118, atras=True)
    for s in (-1, 1):
        a = math.radians(98)
        borde = EJE_TRAS + Vector((s * (ANCHO_GUARDA - 0.003), 0.384 * math.cos(a), 0.384 * math.sin(a)))
        tubo(pz, borde, punt[s] + Vector((s * 0.008, 0.012, 0.012)), 0.003, "metal", seg=6)
    tubo(pz, p_puente, EJE_TRAS + rad * 0.386, 0.005, "metal", seg=8)
    # Parrilla: plataforma encima del guardabarros, patas a las punteras y tirantes a los tirantes del cuadro
    yp = 0.795
    z0, z1 = 0.37, 0.71
    for sx in (-1, 1):
        tubo(pz, Vector((sx * 0.06, yp, z0)), Vector((sx * 0.06, yp, z1)), 0.005, "metal", seg=8)
        barrido(pz, bezier(punt[sx] + Vector((sx * 0.01, 0.02, 0.01)), Vector((sx * 0.07, 0.6, 0.66)), Vector((sx * 0.06, yp, z1)), 6), 0.0045, "metal", seg=6)
        sujeta = ST(0.49) + (punt[sx] - ST(0.49)) * 0.3 + Vector((sx * 0.02, 0, 0))
        tubo(pz, Vector((sx * 0.06, yp, z0)), sujeta, 0.0035, "metal", seg=6)
    for z in (z0, (z0 + z1) / 2, z1):
        tubo(pz, Vector((-0.06, yp, z)), Vector((0.06, yp, z)), 0.0045, "metal", seg=8)
    tubo(pz, Vector((0, yp, z0)), Vector((0, yp, z1)), 0.004, "metal", seg=6)
    # Piloto trasero en la parrilla y catadióptrico
    caja(pz, Vector((0, yp - 0.01, z1 + 0.012)), (X, Vector((0, 1, 0)), Vector((0, 0, 1))), (0.032, 0.014, 0.008), "plastico", bisel=0.003)
    caja(pz, Vector((0, yp - 0.01, z1 + 0.019)), (X, Vector((0, 1, 0)), Vector((0, 0, 1))), (0.028, 0.011, 0.002), "piloto")
    return pz


def transmision(pz, punt):
    """Cambio trasero con sus roldanas y la cadena (igual en las dos bicis)."""
    pd = punt[1] + Vector((0.012, -0.012, 0.008))
    caja(pz, pd + Vector((0.01, -0.02, -0.01)), (Vector((1, 0, 0)), Vector((0, 0.9, 0.4)), Vector((0, -0.4, 0.9))),
         (0.008, 0.026, 0.011), "metal_osc", bisel=0.004)
    jockey1 = EJE_TRAS + Vector((0.06, -0.075, 0.012))
    jockey2 = EJE_TRAS + Vector((0.06, -0.135, -0.03))
    for j in (jockey1, jockey2):
        disco(pz, j, (1, 0, 0), 0.016, 0.006, "metal_osc", seg=12)
    for s in (-1, 1):
        caja(pz, (jockey1 + jockey2) / 2 + Vector((s * 0.006, 0, 0)),
             (Vector((1, 0, 0)), (jockey1 - jockey2).normalized(), Vector((1, 0, 0)).cross((jockey1 - jockey2).normalized())),
             (0.0012, 0.045, 0.014), "metal")
    xc = 0.072
    r_plato, r_pin = 0.088, 0.048

    def P(c, r, a):
        return Vector((xc, c.y + r * math.cos(a), c.z + r * math.sin(a)))
    cadena = []
    cadena += [P(EJE_TRAS, r_pin, a) for a in [math.radians(x) for x in range(-5, 100, 15)]]
    cadena += [P(jockey1, 0.018, a) for a in [math.radians(x) for x in range(0, 200, 40)]]
    cadena += [P(jockey2, 0.018, a) for a in [math.radians(x) for x in range(20, -170, -40)]]
    cadena += [P(PEDALIER, r_plato, a) for a in [math.radians(x) for x in range(175, 360, 12)]]
    cadena.append(cadena[0])
    barrido(pz, cadena, 0.0042, "cadena", seg=4, tapas=False, ovalo=(0.8, 1.3), giro_ref=Vector((1, 0, 0)))



def guardabarros(pz, c, desde, hasta, atras):
    """Guardabarros en arco con sección en U. Ángulos en grados desde arriba hacia atrás (atras=True)
    o hacia delante."""
    r = 0.384
    ancho = ANCHO_GUARDA
    sign = 1 if atras else -1
    secs = []
    n = 22
    for i in range(n + 1):
        ang = math.radians(desde + (hasta - desde) * i / n)
        rad = Vector((0, math.cos(ang), sign * math.sin(ang)))
        sec = []
        perfil = [(-ancho, -0.012), (-ancho * 0.8, 0.0), (-ancho * 0.4, 0.007), (0.0, 0.009), (ancho * 0.4, 0.007),
                  (ancho * 0.8, 0.0), (ancho, -0.012)]
        for (x, h) in perfil:
            sec.append(c + Vector((x, 0, 0)) + rad * (r + h))
        # grosor: vuelta por dentro
        for (x, h) in reversed(perfil):
            sec.append(c + Vector((x * 0.97, 0, 0)) + rad * (r + h - 0.003))
        secs.append(sec)
    loft(pz, secs, "pintura", tapas=True)


# ================================================================== DIRECCIÓN (gira con el manillar)
def direccion():
    pz = pieza("direccion")
    X = Vector((1, 0, 0))
    # Tubo de la horquilla dentro del de dirección + arandelas encima
    tubo(pz, H(0.40), H(0.66), 0.0165, "metal_osc", seg=12)
    tubo(pz, H(0.655), H(0.672), 0.019, "metal_osc", seg=12)
    if EBIKE():
        # Corona: une el tubo de la horquilla con las dos barras
        centro_cor = (H(0.395) + PATA(0.395, 0)) / 2
        caja(pz, centro_cor, (X, D_DIR, N_DIR), (0.098, 0.018, 0.04), "metal_osc", bisel=0.012)
        for s in (-1, 1):
            # barras (finas, brillantes) y botellas (gruesas, abajo, pintadas)
            tubo(pz, PATA(0.41, s * 0.075), PATA(0.17, s * 0.075), 0.0165, "metal", seg=12)
            tubo(pz, PATA(0.235, s * 0.075), PATA(-0.012, s * 0.075), 0.0215, "metal_osc", seg=12, r2=0.017)
            disco(pz, PATA(0.235, s * 0.075), D_DIR, 0.0235, 0.012, "plastico", seg=12)   # retén de goma
            # puntera de la horquilla con el eje
            caja(pz, PATA(-0.005, s * 0.078), (X, D_DIR, N_DIR), (0.006, 0.02, 0.016), "metal_osc", bisel=0.005)
        # arco de la horquilla por detrás, une las dos botellas (por encima de la rueda, de lado a lado)
        a1, a2 = PATA(0.215, -0.075), PATA(0.215, 0.075)
        medio = PATA(0.43, 0) - N_DIR * 0.055
        barrido(pz, bezier(a1 - N_DIR * 0.012, medio, a2 - N_DIR * 0.012, 10), 0.011, "metal_osc", seg=10)
        # Pinza del freno delantero (en la botella izquierda, por detrás)
        d_cal = (D_DIR * 0.45 - N_DIR * 0.9).normalized()
        p_cal = EJE_DEL + d_cal * 0.08 + Vector((-0.06, 0, 0))
        tg = X.cross(d_cal).normalized()
        caja(pz, p_cal, (X, d_cal, tg), (0.014, 0.014, 0.026), "metal_osc", bisel=0.005)
        tubo(pz, p_cal + Vector((-0.008, 0, 0)), PATA(0.07, -0.075), 0.007, "metal_osc", seg=8)
    else:
        # Horquilla rígida de acero: corona chica y dos patas que se curvan hacia delante hasta el eje
        centro_cor = H(0.39)
        caja(pz, centro_cor, (X, D_DIR, N_DIR), (0.05, 0.012, 0.02), "pintura", bisel=0.008)
        for sx in (-1, 1):
            arriba = H(0.385) + X * sx * 0.042
            medio = H(0.18) + X * sx * 0.046 + N_DIR * 0.012
            abajo = EJE_DEL + X * sx * 0.048 + D_DIR * 0.006
            barrido(pz, bezier(arriba, medio, abajo, 10), [0.0135, 0.013, 0.0125, 0.012, 0.0115, 0.011, 0.0105, 0.01, 0.0095, 0.009, 0.0085],
                    "pintura", seg=10)
            caja(pz, EJE_DEL + X * sx * 0.05, (X, D_DIR, N_DIR), (0.004, 0.016, 0.013), "pintura", bisel=0.004)
        # Freno de pinza delantero: cuelga de la corona por delante y abraza la llanta
        frente = centro_cor + N_DIR * 0.028
        caja(pz, frente, (X, D_DIR, N_DIR), (0.03, 0.008, 0.008), "metal", bisel=0.003)
        rad = (frente - EJE_DEL).normalized()
        tg = X.cross(rad).normalized()
        for sx in (-1, 1):
            brazo = [frente + X * sx * 0.028, EJE_DEL + rad * (R_LLANTA + 0.03) + X * sx * 0.03, EJE_DEL + rad * (R_LLANTA - 0.006) + X * sx * 0.026]
            barrido(pz, brazo, 0.0045, "metal", seg=6)
            caja(pz, EJE_DEL + rad * (R_LLANTA - 0.006) + X * sx * 0.022, (X, rad, tg), (0.003, 0.006, 0.016), "goma")
        p_cal = frente + D_DIR * 0.02
    # Potencia: abrazadera al tubo, cuerpo y abrazadera del manillar
    tubo(pz, LOCAL_MAN(Vector((0, -0.03, 0))), LOCAL_MAN(Vector((0, 0.012, 0))), 0.021, "metal_osc", seg=14)
    p_abr = LOCAL_MAN(Vector((0, 0.035, -0.09)))
    barrido(pz, [LOCAL_MAN(Vector((0, -0.008, -0.005))), LOCAL_MAN(Vector((0, 0.012, -0.05))), p_abr], [0.017, 0.016, 0.015],
            "metal_osc", seg=12)
    tubo(pz, p_abr + Vector((-0.024, 0, 0)), p_abr + Vector((0.024, 0, 0)), 0.02, "metal_osc", seg=14)
    caja(pz, LOCAL_MAN(Vector((0, 0.0, 0.016))), (X, D_DIR, Z_DIR), (0.008, 0.012, 0.004), "metal")  # tornillos
    # Manillar elevado (riser) con retroceso hacia el ciclista
    puno_w = LOCAL_MAN(PUNO_LOCAL)
    pts = []
    for s in (-1, 1):
        lado = [p_abr + Vector((s * 0.02, 0, 0)), p_abr + Vector((s * 0.07, 0.002, 0.002)),
                p_abr + Vector((s * 0.13, 0.024, 0.012)), Vector((s * 0.2, puno_w.y - 0.002, puno_w.z - 0.012)),
                Vector((s * 0.24, puno_w.y, puno_w.z - 0.004)), Vector((s * 0.37, puno_w.y + 0.002, puno_w.z + 0.012))]
        if s < 0:
            pts = list(reversed(lado))
        else:
            pts += lado
    barrido(pz, pts, 0.0112, "metal_osc", seg=10)
    eje_puno = (Vector((0.37, puno_w.y + 0.002, puno_w.z + 0.012)) - Vector((0.24, puno_w.y, puno_w.z - 0.004))).normalized()
    for s in (-1, 1):
        e = Vector((s * eje_puno.x, eje_puno.y, eje_puno.z))
        cpuno = Vector((s * puno_w.x, puno_w.y, puno_w.z)) + e * 0.0
        # puño de goma con estrías
        prof = []
        for i in range(9):
            x = -0.065 + 0.13 * i / 8
            prof.append((0.0175 + (0.0015 if i % 2 else 0.0), x))
        prof = [(0.0, -0.068), (0.019, -0.068)] + prof + [(0.02, 0.068), (0.0, 0.068)]
        revolucion(pz, cpuno, e, prof, "goma", seg=12)
        # maneta de freno: abrazadera y palanca por delante del puño
        p_abr_f = cpuno - e * 0.088
        tubo(pz, p_abr_f - e * 0.012, p_abr_f + e * 0.012, 0.018, "metal_osc", seg=10)
        caja(pz, p_abr_f + Vector((0, 0.008, -0.026)), (e, Vector((0, 1, 0)), Vector((0, 0, 1))), (0.014, 0.012, 0.016),
             "metal_osc", bisel=0.004)
        palanca = [p_abr_f + Vector((0, 0.006, -0.04)), cpuno + Vector((0, 0.0, -0.045)) - e * 0.01, cpuno + Vector((0, -0.006, -0.04)) + e * 0.045]
        barrido(pz, palanca, [0.0065, 0.0055, 0.005], "metal", seg=6)
        # latiguillo de freno: de la maneta baja delante del tubo de dirección
        if s < 0 and not EBIKE():
            # freno delantero de la clásica: baja en curva hasta la pinza de la corona
            pts_c = bezier3(p_abr_f + Vector((0, 0.02, -0.03)), p_abr_f + Vector((0.02, 0.0, -0.16)),
                            H(0.6) + N_DIR * 0.12 + Vector((-0.03, 0, 0)), p_cal + D_DIR * 0.01, 12)
        elif s < 0:
            # freno delantero: baja en curva por delante del tubo y sigue la pata izquierda hasta la pinza
            pts_c = bezier3(p_abr_f + Vector((0, 0.02, -0.03)), p_abr_f + Vector((0.02, 0.0, -0.16)),
                            PATA(0.55, -0.1) + N_DIR * 0.03, PATA(0.4, -0.094) - N_DIR * 0.004, 12)
            pts_c += [PATA(0.4 - 0.05 * k, -0.094) - N_DIR * 0.004 for k in range(1, 4)]
            pts_c += bezier(PATA(0.25, -0.096), PATA(0.15, -0.1) - N_DIR * 0.02, p_cal + Vector((-0.008, 0.012, 0.0)), 5)[1:]
        else:
            # freno trasero: baja y se mete en el cuadro por el costado del tubo de dirección
            pts_c = bezier3(p_abr_f + Vector((0, 0.02, -0.03)), p_abr_f + Vector((-0.02, 0.0, -0.16)),
                            H(0.62) + N_DIR * 0.08 + Vector((0.05, 0, 0)), H(0.56) + Vector((0.026, 0, 0)), 12)
        barrido(pz, pts_c, 0.0032, "plastico", seg=5)
        # cable del cambio (derecha) y del acelerador (izquierda), más cortos
    # timbre a la derecha, mando del motor y pantalla a la izquierda (solo la eléctrica)
    disco(pz, Vector((0.12, puno_w.y + 0.012, puno_w.z - 0.012)), (0, 1, 0), 0.019, 0.016, "metal", seg=14)
    if EBIKE():
        mandos_ebike(pz, puno_w, p_abr)
    # Faro: soporte desde la abrazadera de la potencia hacia delante y abajo
    p_faro = LOCAL_MAN(FARO_LOCAL)
    tubo(pz, p_abr + Vector((0, -0.016, -0.006)), p_faro + Vector((0, 0.022, 0.012)), 0.005, "metal_osc", seg=6)
    adelante = Vector((0, -0.12, -1)).normalized()
    revolucion(pz, p_faro, adelante, [(0.0, -0.035), (0.016, -0.035), (0.026, -0.022), (0.029, 0.0), (0.03, 0.012),
                                      (0.027, 0.014)], "plastico", seg=16)
    revolucion(pz, p_faro, adelante, [(0.027, 0.014), (0.0, 0.017)], "faro_lente", seg=16)
    caja(pz, p_faro + Vector((0, 0.03, 0.005)), (X, Vector((0, 1, 0)), Vector((0, 0, 1))), (0.008, 0.006, 0.012), "plastico")
    # Reflector blanco delante (en la corona)
    caja(pz, centro_cor - N_DIR * 0.0 + Vector((0, 0.0, -0.045)) + D_DIR * 0.0, (X, D_DIR, N_DIR), (0.018, 0.012, 0.004), "reflector")
    # Guardabarros delantero (con soportes a la puntera)
    guardabarros(pz, EJE_DEL, -38, 80, atras=False)
    for s in (-1, 1):
        a = math.radians(55)
        borde = EJE_DEL + Vector((s * (ANCHO_GUARDA - 0.003), 0.384 * math.cos(a), -0.384 * math.sin(a)))
        tubo(pz, borde, EJE_DEL + Vector((s * (0.084 if EBIKE() else 0.056), 0.005, -0.01)), 0.0032, "metal", seg=6)
    # el guardabarros va atornillado debajo de la corona
    top = EJE_DEL + Vector((0, 0.384, 0))
    tubo(pz, top + Vector((0, 0.006, 0)), centro_cor - D_DIR * 0.012, 0.006, "metal_osc", seg=8)
    # Eje delantero (no gira: la rueda lleva el suyo, esto es el cierre rápido)
    p = EJE_DEL + Vector((-0.09, 0, 0))
    tubo(pz, p, p + Vector((-0.006, 0.0, 0.0)), 0.011, "metal", seg=8)
    tubo(pz, p + Vector((-0.004, 0, 0)), p + Vector((-0.006, -0.01, 0.055)), 0.004, "metal", seg=6)
    return pz


def mandos_ebike(pz, puno_w, p_abr):
    """Mando del motor (izquierda) y pantallita sobre la potencia."""
    X = Vector((1, 0, 0))
    caja(pz, Vector((-0.16, puno_w.y + 0.006, puno_w.z - 0.004)), (X, Vector((0, 1, 0)), Vector((0, 0, 1))), (0.016, 0.014, 0.018),
         "plastico", bisel=0.005)
    for i in range(2):
        caja(pz, Vector((-0.16 + (i - 0.5) * 0.012, puno_w.y + 0.021, puno_w.z - 0.004)), (X, Vector((0, 1, 0)), Vector((0, 0, 1))),
             (0.004, 0.002, 0.005), "metal")
    # pantalla: sobre la potencia, inclinada hacia el ciclista
    p_pant = p_abr + Vector((-0.045, 0.03, 0.0))
    inc = Vector((0, 0.8, 0.6)).normalized()
    caja(pz, p_pant, (X, inc, Vector((0, -0.6, 0.8))), (0.03, 0.008, 0.022), "plastico", bisel=0.005)
    caja(pz, p_pant + inc * 0.0075, (X, inc, Vector((0, -0.6, 0.8))), (0.022, 0.002, 0.015), "pantalla")
    tubo(pz, p_pant - inc * 0.005, p_abr + Vector((-0.045, 0, 0)), 0.006, "plastico", seg=6)


# ================================================================== BIELAS Y PEDALES
def bielas():
    X = Vector((1, 0, 0))
    for nombre, s in (("biela_izq", -1), ("biela_der", 1)):
        pz = pieza(nombre, PEDALIER)
        x0 = s * 0.088
        x1 = s * 0.104
        a = PEDALIER + Vector((x0, 0, 0))
        b = PEDALIER + Vector((x1, -LARGO_BIELA, 0))
        eje_b = (b - a).normalized()
        caja(pz, (a + b) / 2, (X, eje_b, X.cross(eje_b)), (0.008, LARGO_BIELA / 2 + 0.012, 0.012), "metal_osc", bisel=0.006)
        disco(pz, a + Vector((s * 0.004, 0, 0)), X, 0.016, 0.016, "metal_osc", seg=12)
        disco(pz, b + Vector((s * 0.002, 0, 0)), X, 0.012, 0.016, "metal_osc", seg=10)
        # eje del pedal (sale de la biela hasta el pedal)
        tubo(pz, b, PEDALIER + Vector((s * (PEDAL_X - 0.035), -LARGO_BIELA, 0)), 0.006, "metal", seg=8)
        if s > 0:
            # Plato con dientes y su araña
            c = PEDALIER + Vector((0.072, 0, 0))
            n = 38
            r_out, r_in = 0.092, 0.084
            pts_ext = []
            for i in range(n * 2):
                ang = 2 * math.pi * i / (n * 2)
                r = r_out if i % 2 == 0 else r_in
                pts_ext.append((ang, r))
            secs = []
            for x in (-0.002, 0.002):
                anillo = [c + Vector((x, r * math.cos(ang), r * math.sin(ang))) for (ang, r) in pts_ext]
                secs.append(anillo)
            # cara exterior e interior del aro dentado
            r_aro = 0.068
            for x in (-0.002, 0.002):
                pass
            # aro: une borde dentado con el círculo interior en cada cara
            for x in (-0.002, 0.002):
                ext = [pz.vert(c + Vector((x, r * math.cos(ang), r * math.sin(ang)))) for (ang, r) in pts_ext]
                inn = [pz.vert(c + Vector((x, r_aro * math.cos(ang), r_aro * math.sin(ang)))) for (ang, r) in pts_ext]
                for i in range(len(ext)):
                    j = (i + 1) % len(ext)
                    if x > 0:
                        pz.cara([ext[i], ext[j], inn[j], inn[i]], "metal")
                    else:
                        pz.cara([ext[j], ext[i], inn[i], inn[j]], "metal")
            # canto de los dientes
            e0 = [pz.vert(p) for p in secs[0]]
            e1 = [pz.vert(p) for p in secs[1]]
            for i in range(len(e0)):
                j = (i + 1) % len(e0)
                pz.cara([e0[i], e0[j], e1[j], e1[i]], "metal")
            revolucion(pz, c, X, [(r_aro, 0.002), (r_aro, -0.002)], "metal", seg=n * 2)
            # araña: 5 brazos del eje al plato
            for i in range(5):
                ang = 2 * math.pi * i / 5 + math.pi
                d = Vector((0, math.cos(ang), math.sin(ang)))
                caja(pz, PEDALIER + Vector((0.08, 0, 0)) + d * 0.042, (X, d, X.cross(d)), (0.004, 0.032, 0.007), "metal_osc", bisel=0.002)
                disco(pz, c + d * 0.073 + Vector((0.003, 0, 0)), X, 0.005, 0.005, "metal", seg=6)
            # protector de cadena (aro de plástico por fuera del plato)
            revolucion(pz, c + Vector((0.008, 0, 0)), X, [(0.094, -0.0015), (0.1, 0.0), (0.094, 0.0015), (0.09, 0.0), (0.094, -0.0015)],
                       "plastico", seg=40)

    for nombre, s in (("pedal_izq", -1), ("pedal_der", 1)):
        centro = PEDALIER + Vector((s * PEDAL_X, -LARGO_BIELA, 0))
        pz = pieza(nombre, centro)
        # pedal de plataforma: marco de aluminio con pinchos y un eje en el medio
        caja(pz, centro, (X, Vector((0, 1, 0)), Vector((0, 0, 1))), (0.042, 0.009, 0.042), "plastico", bisel=0.006)
        for zz in (-0.036, 0.036):
            caja(pz, centro + Vector((0, 0, zz)), (X, Vector((0, 1, 0)), Vector((0, 0, 1))), (0.046, 0.011, 0.006), "metal_osc", bisel=0.002)
        tubo(pz, centro + Vector((-0.044, 0, 0)), centro + Vector((0.044, 0, 0)), 0.009, "metal_osc", seg=8)
        for xx in (-0.03, 0.0, 0.03):
            for zz in (-0.036, 0.036):
                for yy in (-0.013, 0.013):
                    caja(pz, centro + Vector((xx, yy, zz)), (X, Vector((0, 1, 0)), Vector((0, 0, 1))), (0.002, 0.003, 0.002), "metal")
        # reflectores naranjas delante y detrás
        for zz in (-0.043, 0.043):
            caja(pz, centro + Vector((0, 0, zz)), (X, Vector((0, 1, 0)), Vector((0, 0, 1))), (0.02, 0.005, 0.002), "reflector")


# ================================================================== SILLÍN (va en el cuadro)
def sillin():
    pz = pieza("cuadro")
    X = Vector((1, 0, 0))
    # Perfil: de la punta (delante) a la cola (atrás). (z relativo, medio ancho, alto, desplazamiento vertical)
    filas = [(-0.13, 0.022, 0.016, -0.006), (-0.11, 0.03, 0.022, -0.002), (-0.07, 0.04, 0.026, 0.0), (-0.03, 0.06, 0.028, 0.0),
             (0.0, 0.075, 0.03, 0.001), (0.04, 0.088, 0.032, 0.002), (0.08, 0.092, 0.033, 0.003), (0.11, 0.086, 0.03, 0.002),
             (0.13, 0.065, 0.024, -0.002)]
    secs = []
    for (z, w, h, dy) in filas:
        centro = SILLIN + Vector((0, -h * 0.55 + dy, z + 0.01))
        secs.append(superelipse(centro, X, Vector((0, 1, 0)), w, h * 0.55, n=3.0, seg=18))
    loft(pz, secs, "cuero")
    # costura (una franja más clara) y base de plástico debajo
    secs_b = []
    for (z, w, h, dy) in filas[1:-1]:
        centro = SILLIN + Vector((0, -h * 1.05 + dy, z + 0.01))
        secs_b.append(superelipse(centro, X, Vector((0, 1, 0)), w * 0.88, 0.006, n=2.5, seg=12))
    loft(pz, secs_b, "plastico")
    # carriles: dos varillas desde la punta a la cola, pasando por la abrazadera de la tija
    abr = ST(0.605)
    for s in (-1, 1):
        pts = [SILLIN + Vector((s * 0.018, -0.032, -0.105)), Vector((s * 0.022, abr.y + 0.022, abr.z - 0.04)),
               Vector((s * 0.022, abr.y + 0.022, abr.z + 0.05)), SILLIN + Vector((s * 0.05, -0.035, 0.11))]
        barrido(pz, pts, 0.0035, "metal", seg=6)
    caja(pz, abr + Vector((0, 0.014, 0)), (X, Vector((0, 1, 0)), Vector((0, 0, 1))), (0.028, 0.012, 0.02), "metal_osc", bisel=0.004)
    tubo(pz, abr, abr + Vector((0, 0.01, 0)), 0.016, "metal_osc", seg=12)


# ================================================================== ARMAR Y EXPORTAR
def limpiar():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def crear_materiales():
    colores = {
        "pintura": (0.33, 0.35, 0.18, 1), "metal": (0.6, 0.6, 0.6, 1), "metal_osc": (0.2, 0.2, 0.21, 1),
        "goma": (0.13, 0.13, 0.12, 1), "goma_lateral": (0.45, 0.32, 0.2, 1), "plastico": (0.15, 0.15, 0.15, 1),
        "cuero": (0.24, 0.19, 0.15, 1), "cadena": (0.3, 0.28, 0.26, 1), "disco": (0.7, 0.7, 0.7, 1),
        "faro_lente": (1, 0.97, 0.85, 1), "piloto": (0.7, 0.05, 0.04, 1), "pantalla": (0.08, 0.14, 0.12, 1),
        "led": (0.2, 0.9, 0.3, 1), "reflector": (0.9, 0.55, 0.1, 1),
    }
    mats = {}
    for nombre in MATERIALES:
        m = bpy.data.materials.new(nombre)
        m.diffuse_color = colores[nombre]
        m.use_nodes = True
        bsdf = m.node_tree.nodes.get("Principled BSDF")
        if bsdf:
            bsdf.inputs["Base Color"].default_value = colores[nombre]
        mats[nombre] = m
    return mats


def construir_objeto(pz, mats):
    me = bpy.data.meshes.new(pz.nombre)
    me.from_pydata([B(v) for v in pz.v], [], pz.f)
    for m in MATERIALES:
        me.materials.append(mats[m])
    for i, p in enumerate(me.polygons):
        p.material_index = pz.m[i]
        p.use_smooth = True
    me.validate(clean_customdata=False)
    # juntar vértices repetidos solo dentro de cada trozo no hace falta: los bordes duros son vértices aparte
    # bordes duros por ángulo (> 50°)
    bm = bmesh.new()
    bm.from_mesh(me)
    for e in bm.edges:
        if len(e.link_faces) == 2:
            a = e.link_faces[0].normal.angle(e.link_faces[1].normal, 0)
            if a > math.radians(50):
                e.smooth = False
    bm.to_mesh(me)
    bm.free()
    # quitar materiales que la pieza no usa
    usados = sorted(set(pz.m))
    ob = bpy.data.objects.new(pz.nombre, me)
    ob.location = B(pz.origen)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def armar(modelo):
    """Arma y exporta un modelo. Devuelve los triángulos."""
    global MODELO, R_LLANTA, ANCHO_CUB, ANCHO_GUARDA
    MODELO = modelo
    R_LLANTA, ANCHO_CUB, ANCHO_GUARDA = (0.282, 0.088, 0.053) if modelo == "ebike" else (0.305, 0.046, 0.034)
    PIEZAS.clear()
    limpiar()
    mats = crear_materiales()
    rueda("rueda_tras", EJE_TRAS, True)
    rueda("rueda_del", EJE_DEL, False)
    cuadro()
    sillin()
    direccion()
    bielas()
    total = 0
    for pz in PIEZAS.values():
        ob = construir_objeto(pz, mats)
        tri = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        total += tri
        print("%s: pieza %-11s %6d triángulos" % (modelo, pz.nombre, tri))
    print("%s: TOTAL %d triángulos" % (modelo, total))
    destino = os.path.join(REPO, "assets", "vehiculos", "bici_hd")
    os.makedirs(destino, exist_ok=True)
    glb = os.path.join(destino, "bici_%s.glb" % modelo)
    bpy.ops.export_scene.gltf(filepath=glb, export_format="GLB", use_selection=False, export_apply=True,
                              export_yup=True, export_materials="EXPORT")
    print("guardado", glb)
    return total


def main():
    total = max(armar("ebike"), armar("clasica"))
    # Medidas para el juego
    def g(v):
        return "Vector3(%.4f, %.4f, %.4f)" % (v.x, v.y, v.z)
    datos = [
        "extends RefCounted",
        "## MEDIDAS DE LA BICI NUEVA (las escribe _referencias/blender/bici/bici.py: no tocar a mano).",
        "## Coordenadas de la bici: X derecha, Y arriba, mira a -Z, origen en el suelo debajo del pedalier.",
        "",
        "const EJE_TRAS := " + g(EJE_TRAS),
        "const EJE_DEL := " + g(EJE_DEL),
        "const PEDALIER := " + g(PEDALIER),
        "## Punto de giro del manillar (arriba del tubo de dirección) y su inclinación (radianes, hacia atrás)",
        "const ORIGEN_MANILLAR := " + g(O_MANILLAR),
        "const ANGULO_DIRECCION := %.5f" % ANG_DIR,
        "## Centro del puño derecho en coordenadas del manillar (el izquierdo: x negativa)",
        "const PUNO := " + g(PUNO_LOCAL),
        "## Faro en coordenadas del manillar",
        "const FARO := " + g(FARO_LOCAL),
        "## Pedal derecho en coordenadas de su biela (el izquierdo: x negativa)",
        "const PEDAL := " + g(Vector((PEDAL_X, -LARGO_BIELA, 0))),
        "const SILLIN := " + g(SILLIN),
        "## Triángulos del modelo más pesado de los dos",
        "const TRIANGULOS := %d" % total,
        "",
    ]
    with open(os.path.join(REPO, "scripts", "3d", "bici_hd_datos.gd"), "w") as f:
        f.write("\n".join(datos))


main()
