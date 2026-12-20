# Complexiones de Guido como "formas" (shape keys -> blend shapes en Godot): Delgado y Fuerte.
# Un mismo campo de deformación del espacio se aplica a TODAS las piezas (piel, remera, short, mochila, cara...)
# así la ropa sigue al cuerpo. Qué campo toca a cada vértice (brazo, pierna o resto) sale de los pesos de los
# huesos, suavizados con los vecinos de las piezas de referencia (así las capas no se separan).
# Medidas en el espacio ya girado y escalado del juego (metros, z arriba, frente = +Y).
from mathutils import Vector, kdtree

YC = -0.02          # eje del tronco (frente/atrás)
YC_CABEZA = -0.01

# --- tablas (altura o tramo -> factor) ---
D = {
    # tronco: cuánto queda la panza hacia adelante, hacia atrás y a los costados
    "frente": [(0.66, 1.0), (0.74, 0.88), (0.84, 0.72), (0.92, 0.64), (1.00, 0.61), (1.10, 0.60), (1.20, 0.66),
               (1.30, 0.80), (1.40, 0.93), (1.50, 1.0)],
    "atras": [(0.66, 1.0), (0.78, 0.86), (0.88, 0.84), (0.98, 0.93), (1.06, 1.0)],
    "lados": [(0.66, 1.0), (0.78, 0.92), (0.90, 0.86), (1.00, 0.83), (1.15, 0.83), (1.30, 0.9), (1.42, 0.97),
              (1.50, 1.0)],
    # cuello y cara (cachetes, papada)
    "cara_lados": [(1.45, 1.0), (1.50, 0.87), (1.56, 0.84), (1.63, 0.85), (1.69, 0.93), (1.75, 1.0)],
    "cara_frente": [(1.47, 1.0), (1.52, 0.88), (1.57, 0.78), (1.605, 0.93), (1.625, 1.0)],
    # brazo: 0 hombro, 1 codo, 2 muñeca, 3 punta de la mano
    "brazo": [(0.0, 0.88), (0.5, 0.79), (1.0, 0.84), (1.5, 0.87), (1.9, 0.97), (2.0, 1.0)],
    # pierna: 0 cadera, 1 rodilla, 2 tobillo
    "pierna": [(0.0, 0.88), (0.4, 0.83), (0.9, 0.92), (1.0, 0.94), (1.5, 0.9), (1.85, 1.0)],
}
F = {
    "frente": [(0.75, 1.0), (0.90, 0.93), (1.05, 0.86), (1.18, 0.92), (1.30, 1.05), (1.40, 1.08), (1.50, 1.0)],
    "atras": [(1.0, 1.0)],
    "lados": [(0.80, 1.0), (0.95, 0.98), (1.05, 0.95), (1.20, 1.0), (1.32, 1.05), (1.42, 1.06), (1.52, 1.0)],
    "cara_lados": [(1.45, 1.0), (1.50, 1.10), (1.56, 1.08), (1.62, 1.0)],
    "cara_frente": [(1.0, 1.0)],
    "brazo": [(0.0, 1.10), (0.45, 1.19), (0.85, 1.12), (1.0, 1.08), (1.35, 1.13), (1.8, 1.04), (2.0, 1.0)],
    "pierna": [(0.0, 1.04), (0.4, 1.08), (0.9, 1.03), (1.0, 1.0), (1.35, 1.09), (1.85, 1.0)],
}


def tabla(t, x):
    if x <= t[0][0]:
        return t[0][1]
    for (a, fa), (b, fb) in zip(t, t[1:]):
        if x <= b:
            u = (x - a) / (b - a)
            u = u * u * (3 - 2 * u)
            return fa + (fb - fa) * u
    return t[-1][1]


def suave(a, b, x):
    u = max(0.0, min(1.0, (x - a) / (b - a)))
    return u * u * (3 - 2 * u)


def mas_cerca(p, linea):
    """Punto más cercano de una poli-línea y su tramo (0 = primer punto, 1 = segundo...)."""
    mejor = None
    for i, (a, b) in enumerate(zip(linea, linea[1:])):
        ab = b - a
        t = max(0.0, min(1.0, (p - a).dot(ab) / ab.length_squared))
        c = a + ab * t
        d = (p - c).length
        if mejor is None or d < mejor[0]:
            mejor = (d, c, i + t)
    return mejor[1], mejor[2]


def resto(p, T):
    q = p.copy()
    # tronco
    fy = tabla(T["frente"], p.z) if p.y > YC else tabla(T["atras"], p.z)
    fx = tabla(T["lados"], p.z)
    if p.z > 0.98:   # la mochila (detrás de la espalda) no se achica
        fx = 1 + (fx - 1) * suave(-0.21, -0.13, p.y)
    q.x = p.x * fx
    q.y = YC + (p.y - YC) * fy
    # cuello y cara (solo cerca del eje)
    w = 1 - suave(0.12, 0.18, abs(q.x))
    if w > 0:
        hx = 1 + (tabla(T["cara_lados"], q.z) - 1) * w
        q.x *= hx
        if q.y > YC_CABEZA:
            hy = 1 + (tabla(T["cara_frente"], q.z) - 1) * w
            q.y = YC_CABEZA + (q.y - YC_CABEZA) * hy
    return q


def radial(p, linea, t):
    c, s = mas_cerca(p, linea)
    return c + (p - c) * tabla(t, s)


def grupo_de(nombre):
    if nombre.startswith(("Hombro", "Codo")):
        return 0
    if nombre.startswith(("Muslo", "Rodilla")):
        return 1
    return 2


def mascaras_propias(o):
    res = []
    nombres = {g.index: g.name for g in o.vertex_groups}
    for v in o.data.vertices:
        m = [0.0, 0.0, 0.0]
        for g in v.groups:
            m[grupo_de(nombres[g.group])] += g.weight
        s = sum(m) or 1.0
        res.append([x / s for x in m])
    return res


def aplicar(partes, J, MUNECA, TOBILLO):
    brazos = {}
    piernas = {}
    for lado in ("Izq", "Der"):
        mano = MUNECA[lado] + (MUNECA[lado] - J["Codo" + lado]).normalized() * 0.17
        brazos[lado] = [J["Hombro" + lado], J["Codo" + lado], MUNECA[lado], mano]
        piernas[lado] = [J["Muslo" + lado], J["Rodilla" + lado], TOBILLO[lado]]
    # referencias: las piezas grandes con sus pesos
    REF = ["Cuerpo", "Remera", "Short", "Cara"]
    puntos, masc = [], []
    for n in REF:
        o = partes[n]
        mp = mascaras_propias(o)
        for v, m in zip(o.data.vertices, mp):
            puntos.append(v.co.copy())
            masc.append(m)
    kd = kdtree.KDTree(len(puntos))
    for i, p in enumerate(puntos):
        kd.insert(p, i)
    kd.balance()
    for nombre, o in partes.items():
        # máscara suavizada: promedio de los 10 vecinos de referencia
        ms = []
        for v in o.data.vertices:
            acc = [0.0, 0.0, 0.0]
            vec = kd.find_n(v.co, 10)
            for _, i, _ in vec:
                for k in range(3):
                    acc[k] += masc[i][k]
            s = sum(acc) or 1.0
            ms.append([x / s for x in acc])
        if o.data.shape_keys is None:
            o.shape_key_add(name="Basis", from_mix=False)
        for clave, T in (("Delgado", D), ("Fuerte", F)):
            sk = o.shape_key_add(name=clave, from_mix=False)
            for v, m in zip(o.data.vertices, ms):
                p = v.co
                lado = "Izq" if p.x < 0 else "Der"
                q = resto(p, T) * m[2]
                if m[0] > 0:
                    q += radial(p, brazos[lado], T["brazo"]) * m[0]
                if m[1] > 0:
                    q += radial(p, piernas[lado], T["pierna"]) * m[1]
                sk.data[v.index].co = q
        print("FORMAS", nombre)
