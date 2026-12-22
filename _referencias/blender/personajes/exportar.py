"""De los cuerpos esculpidos a las mallas del juego.
  python3 exportar.py <carpeta de hacer_piel.py> [cuerpos...]      cuerpo, cabeza, ojos y brazo ajustado
  python3 exportar.py <carpeta> --caras [cuerpos...]               además las otras caras para cada cuerpo
Deja <cuerpo>_{cuerpo,cabeza,brazo_Izq,brazo_Der}.{json,bin} en salida/ (ver comun/formato.py)."""
import sys, os, time, json
A = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [os.path.join(A, "comun"), os.path.join(A, "cuerpos")]
import numpy as np
from scipy.spatial import cKDTree
from malla_base import HUESOS, normales
import formato, cuerpos

BRAZO = os.path.join(A, "salida", "brazo")
# El brazo con dedos del juego (brazos_guido.glb), lado derecho: codo, muñeca y punto de agarre
CODO0 = np.array((.3996, 1.188, .0216)); MUNECA0 = np.array((.4482, .9288, -.0108)); L0 = np.linalg.norm(MUNECA0 - CODO0)
EJE = (MUNECA0 - CODO0) / L0
AGARRE = np.array((.4619, .8556, -.0199))
CORTE = .058          # metros desde el codo: hasta acá llega la piel del cuerpo
TAPADO = .016         # y desde acá empieza la del brazo, un pelo más adentro
DELGADO = dict(flaco=1., flaca=1., gorda=.3, neutro=.45, gordo=0., enano=0.)


def suave(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def cuatro(W):
    """Los cuatro huesos que más pesan en cada vértice."""
    i = np.argsort(-W, 1, kind="stable")[:, :4]; w = np.take_along_axis(W, i, 1); w[w < .01] = 0
    i[w == 0] = 0
    return i, w / w.sum(1, keepdims=True)


def base_de(e):
    """Dos ejes perpendiculares al antebrazo."""
    x = np.cross(e, (0, 0, 1.)); x /= np.linalg.norm(x); return x, np.cross(e, x)


def cilindro(p, c, e):
    x, y = base_de(e); d = p - c
    return d @ e, d @ x, d @ y


def muestras(v, tri, n=6):
    """Puntos repartidos dentro de los triángulos (las mallas ralas no tienen vértices en todos lados)."""
    g = [(i / n, j / n, 1 - (i + j) / n) for i in range(n + 1) for j in range(n + 1 - i)]
    return np.concatenate([v[tri[:, 0]] * a + v[tri[:, 1]] * b + v[tri[:, 2]] * c for a, b, c in g])


class Tubo:
    """Contorno del antebrazo a lo largo de s: centro y radio según el ángulo, suavizados."""
    ORDEN = 5

    def __init__(self, p, c, e, s0, s1, paso=.004):
        s, x, y = cilindro(p, c, e); self.s = np.arange(s0, s1 + paso / 2, paso); C = []; F = []
        for a in self.s:
            m = np.abs(s - a) < max(paso, np.sort(np.abs(s - a))[60]); X, Y = x[m], y[m]
            ang = np.linspace(-np.pi, np.pi, 49)[:-1]; cx, cy = X.mean(), Y.mean()
            for _ in range(6):
                t = np.arctan2(Y - cy, X - cx); r = np.hypot(X - cx, Y - cy); o = np.argsort(t)
                R = np.interp(ang, t[o], r[o], period=2 * np.pi)
                cx += (R * np.cos(ang)).mean() * 1.; cy += (R * np.sin(ang)).mean() * 1.
            t = np.arctan2(Y - cy, X - cx); r = np.hypot(X - cx, Y - cy)
            B = self._base(t); w = 1.
            F.append(np.linalg.solve(B.T @ B + np.eye(B.shape[1]) * 1e-3 * len(t), B.T @ r)); C.append((cx, cy))
        def alisar(q):
            q = np.array(q)
            for _ in range(3): z = np.concatenate([q[:1], q, q[-1:]]); q = (z[:-2] + 2 * z[1:-1] + z[2:]) / 4
            return q
        self.C = alisar(C); self.F = alisar(F)

    def _base(self, t):
        return np.stack([np.ones_like(t)] + [f(k * t) for k in range(1, self.ORDEN + 1) for f in (np.cos, np.sin)], 1)

    def centro(self, s): return np.stack([np.interp(s, self.s, self.C[:, k]) for k in (0, 1)], 1)

    def radio(self, s, t):
        F = np.stack([np.interp(s, self.s, self.F[:, k]) for k in range(self.F.shape[1])], 1)
        return (F * self._base(t)).sum(1)


def normales_soldadas(v, tri):
    """Normales suaves aunque la malla tenga vértices repetidos en las costuras."""
    _, u = np.unique(np.round(v, 5), axis=0, return_inverse=True); u = u.ravel()
    f = np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]]); n = np.zeros((u.max() + 1, 3))
    for k in range(3): np.add.at(n, u[tri[:, k]], f)
    n = n[u]; return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)


def leer(lado, s, c, forma=(-1, 3), tipo=np.float32):
    return np.fromfile(os.path.join(BRAZO, f"brazo_{lado}_{s}_{c}.bin"), tipo).reshape(forma)


def piel_del_brazo(v, nor, tri, cv, cuv, ct, ctri, s, L, color, foto):
    """El antebrazo usa la misma hoja de piel que el cuerpo (poros, vello, relieve) y se funde con la mano pintada.
    Cada triángulo se queda en un solo pedazo de la hoja; donde cambia de pedazo se repite el vértice."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    n = len(cv); e = ctri[:, [0, 1, 1, 2, 2, 0]].reshape(-1, 2)
    trozo = connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (n, n)), False)[1][ctri[:, 0]]
    a, b, c = (cv[ctri[:, k]] for k in range(3)); cen = (a + b + c) / 3
    ab, ac = b - a, c - a; d00, d01, d11 = (ab * ab).sum(1), (ab * ac).sum(1), (ac * ac).sum(1); den = np.maximum(d00 * d11 - d01 ** 2, 1e-16)

    def pegar(q, sel, k=12):
        """El triángulo de sel más cercano a cada punto y sus pesos (pueden salirse un poco: es el borde del pedazo)."""
        k = min(k, len(sel)); j = sel[cKDTree(cen[sel]).query(q, k)[1].reshape(len(q), k)]
        w = q[:, None] - a[j]; d20, d21 = (w * ab[j]).sum(2), (w * ac[j]).sum(2)
        y = (d11[j] * d20 - d01[j] * d21) / den[j]; z = (d00[j] * d21 - d01[j] * d20) / den[j]
        B = np.stack([1 - y - z, y, z], 2); D = np.clip(B, 0, 1); D /= D.sum(2, keepdims=True)
        r = np.linalg.norm(q[:, None] - (D[..., None] * cv[ctri[j]]).sum(2), axis=2); m = r.argmin(1); f = np.arange(len(q))
        return j[f, m], np.clip(B[f, m], -1.5, 2.5)

    todos = np.arange(len(ctri)); suyo = trozo[pegar(v[tri].mean(1), todos)[0]]
    # triángulos sueltos de otro pedazo: que sigan a sus vecinos
    clave = (tri.astype(np.int64) + suyo[:, None].astype(np.int64) * 10 ** 6).ravel()
    u, inv = np.unique(clave, return_inverse=True); orig = (u % 10 ** 6).astype(int); cual = u // 10 ** 6
    uv = np.zeros((len(u), 2)); tan = np.zeros((len(u), 4))
    for t in np.unique(cual):
        m = cual == t; j, B = pegar(v[orig[m]], todos[trozo == t]); B = B[..., None]
        uv[m] = (cuv[ctri[j]] * B).sum(1); tan[m] = ct[ctri[j]].mean(1)
    N = nor[orig]; T = tan[:, :3] - N * (tan[:, :3] * N).sum(1, keepdims=True); T /= np.maximum(np.linalg.norm(T, axis=1, keepdims=True), 1e-9)
    # la mano pintada toma el tono del cuerpo, medido cerca de la muñeca
    h, w = foto.shape[:2]; m = (s[orig] > .45 * L) & (s[orig] < .85 * L); q = (uv[m] % 1 * (w - 1, h - 1)).astype(int)
    px = foto[q[:, 1], q[:, 0]] / 255.; lineal = np.where(px <= .04045, px / 12.92, ((px + .055) / 1.055) ** 2.4)
    k = np.median(lineal, 0) / np.median(color[orig[m], :3], 0); col = color[orig].copy(); col[:, :3] = np.clip(col[:, :3] * k, 0, 1)
    col[:, 3] = 1 - suave(.80 * L, 1.0 * L, s[orig])
    return dict(orig0=orig, uv0=uv, t0=np.concatenate([T, np.where(tan[:, 3:] < 0, -1., 1.)], 1), col0=col), inv.reshape(-1, 3), k


def brazo(nombre, lado, C, ante, fina, nor_f, de_brazo, hoja):
    """La piel del brazo toma el contorno del antebrazo de este cuerpo; la mano queda como está."""
    esp = np.array((-1., 1, 1)) if lado == "Izq" else np.ones(3)
    E, e = CODO0 * esp, EJE * esp; k = .5 + .5 * ante / L0; L = k * L0; d = DELGADO.get(nombre, 0)
    partes = {}; n = 0
    while os.path.exists(os.path.join(BRAZO, f"brazo_{lado}_{n}_v.bin")):
        v = leer(lado, n, "v"); v = v + (leer(lado, n, "f_Delgado") - v) * d
        partes[n] = [C + (v - E) * k, leer(lado, n, "n"), leer(lado, n, "i", (-1, 3), np.int32)]; n += 1
    p, _, tri = partes[0]
    TA = Tubo(muestras(p, tri[(np.abs((p[tri] - C) @ e - L * .4) < L * .8).any(1)], 12), C, e, -.03, L * 1.1)
    cerca = de_brazo & (np.linalg.norm(fina - (C + e * ante * .5), axis=1) < ante * .75)
    TB = Tubo(fina[cerca], C, e, -.02, ante * .97)
    x, y = base_de(e); arbol = cKDTree(fina[cerca]); nf = nor_f[cerca]; sal = {}
    for q, (p, nor, idx) in partes.items():
        s, a, b = cilindro(p, C, e); ca = TA.centro(s); t = np.arctan2(b - ca[:, 1], a - ca[:, 0])
        sb = np.where(s < .06, s, .06 + (s - .06) * (ante - .06) / (L - .06))
        f = suave(.70 * L, 1.02 * L, s)
        razon = TB.radio(sb, t) / TA.radio(s, t); razon = razon + (1 - razon) * f
        if q == 0: razon -= (1 - f) * (.0011 * (1 - suave(CORTE, CORTE + .03, s))) / TA.radio(s, t)
        cn = TB.centro(sb) + (ca - TB.centro(sb)) * f[:, None]
        r = np.stack([a, b], 1) - ca; r = cn + r * razon[:, None]
        quieto = s > 1.02 * L
        nuevo = np.where(quieto[:, None], p, C + s[:, None] * e + r[:, :1] * x + r[:, 1:] * y)
        if q == 0:
            # bien pegado a la piel del cuerpo en la unión: se corrige con la malla fina de verdad
            sn = (nuevo - C) @ e; m = sn < .10
            d1, j = arbol.query(nuevo[m], 4); w = 1 / (d1 + 1e-4); w /= w.sum(1, keepdims=True)
            nb = (nf[j] * w[..., None]).sum(1); pb = (fina[cerca][j] * w[..., None]).sum(1)
            nb /= np.linalg.norm(nb, axis=1, keepdims=True)
            falta = ((pb - nuevo[m]) * nb).sum(1) - .0009
            g = 1 - suave(CORTE, .10, sn[m]); nuevo[m] += nb * (np.clip(falta, -.004, .004) * g)[:, None]
        cambio = normales_soldadas(nuevo, idx) - normales_soldadas(p, idx); nn = nor + cambio
        if q == 0:
            nn[m] = nn[m] + (nb - nn[m]) * (1 - suave(CORTE + .005, .10, sn[m]))[:, None]
            quedan = ~((nuevo[idx] - C) @ e < TAPADO).all(1); idx = idx[quedan]
        nn[quieto] = nor[quieto]; nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9)
        if q == 0:
            extra, idx, tono = piel_del_brazo(nuevo, nn, idx, *hoja[:4], (nuevo - C) @ e, L, leer(lado, 0, "c", (-1, 4)), hoja[4])
            nuevo, nn = nuevo[extra["orig0"]], nn[extra["orig0"]]; sal.update(extra)
        # se guarda sin la escala: el juego pone el brazo entero en el codo con escala k
        sal[f"v{q}"] = E + (nuevo - C) / k; sal[f"n{q}"] = nn; sal[f"i{q}"] = idx
    if nombre: print("   brazo", lado, "k", round(k, 3), "tono mano", np.round(tono, 2), "vértices", len(sal["orig0"]))
    formato.guardar(f"{nombre}_brazo_{lado}", "brazo", sal, dict(k=k, partes=len(partes)))
    return k


def medidas_de_ropa(v, W, art):
    """Por vértice: cuánto va por el brazo, la pierna y el tronco (0..1). La ropa las usa para tapar la piel."""
    c = np.zeros((len(v), 4)); c[:, 3] = 1
    for lado in ("Izq", "Der"):
        H, C, M = (art[a + lado] for a in ("Hombro", "Codo", "Muneca"))
        b = C - H; t = ((v - H) @ b) / (b @ b); an = M - C; u = ((v - C) @ an) / (an @ an)
        w = W[:, HUESOS.index("Hombro" + lado)] + W[:, HUESOS.index("Codo" + lado)]
        q = np.where(u > 0, .5 + .5 * np.clip(u, 0, 1), .5 * np.clip(t, .01, 1)); c[:, 0] = np.where(w > .5, q, c[:, 0])
        H, R, T = (art[a + lado] for a in ("Muslo", "Rodilla", "Tobillo"))
        y = v[:, 1]; q = np.where(y > R[1], .5 * np.clip((H[1] - y) / (H[1] - R[1]), .01, 1), .5 + .4 * np.clip((R[1] - y) / (R[1] - T[1]), 0, 1))
        q = np.where(y < T[1], .9 + .1 * np.clip(1 - y / T[1], 0, 1), q)
        w = W[:, HUESOS.index("Muslo" + lado)] + W[:, HUESOS.index("Rodilla" + lado)]; c[:, 1] = np.where(w > .5, q, c[:, 1])
    y0, y1 = art["Muslo" + "Der"][1] - .08, art["Cuello"][1]
    c[:, 2] = np.where((c[:, 0] == 0) & (c[:, 1] == 0), np.clip((v[:, 1] - y0) / (y1 - y0), .004, 1), 0)
    return c


def cuerpo(n, sal, caras=False):
    t0 = time.time(); d = dict(np.load(os.path.join(sal, n + "_piel.npz"))); f = np.load(os.path.join(sal, n + ".npz"))
    art = {k[4:]: d[k] for k in d if k.startswith("art_")}; v = f["v"]; q = f["q"]
    tri_f = np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]]); nor = normales_soldadas(v, tri_f)
    if (nor[:, 1][v[:, 1] > v[:, 1].max() - .01]).mean() < 0: nor = -nor
    W = d["W"].copy(); H = HUESOS.index
    eje = {}
    for lado in ("Izq", "Der"):   # pasado el codo todo es antebrazo: si no, la unión con el brazo se abre al doblar
        e = EJE * (np.array((-1., 1, 1)) if lado == "Izq" else 1); s = (v - art["Codo" + lado]) @ e; eje[lado] = s
        m = suave(.008, .036, s) * (W[:, H("Codo" + lado)] + W[:, H("Hombro" + lado)] > .5)
        W *= (1 - m)[:, None]; W[:, H("Codo" + lado)] += m
    W /= W.sum(1, keepdims=True)
    o = d["cuerpo_orig"]; tri = d["cuerpo_tri"]; fuera = np.zeros(len(o), bool)
    for lado in eje: fuera |= (eje[lado][o] > CORTE) & (W[o, H("Codo" + lado)] >= .5)
    con = ~fuera[tri].all(1); hi, hw = cuatro(W[o])
    partes = dict(v=d["cuerpo_v"], n=d["cuerpo_n"], t=d["cuerpo_t"], uv=d["cuerpo_uv"], col=medidas_de_ropa(v[o], W[o], art),
                  huesos=hi, pesos=hw, idx=tri[con], idx_manos=tri[~con])
    datos = dict(art=art, alto=v[:, 1].max(), ante=np.linalg.norm(art["MunecaDer"] - art["CodoDer"]))
    from PIL import Image
    foto = np.asarray(Image.open(os.path.join(sal, "texturas", n + "_cuerpo_color.png")).convert("RGB"))
    hoja = (d["cuerpo_v"], d["cuerpo_uv"], d["cuerpo_t"], tri, foto)
    datos["k_brazo"] = [brazo(n, lado, art["Codo" + lado], datos["ante"], v, nor, W[:, H("Codo" + lado)] + W[:, H("Hombro" + lado)] > .5, hoja) for lado in ("Izq", "Der")][0]
    formato.guardar(n + "_cuerpo", "cuerpo", partes, datos)
    # cabeza: piel + ojos, con la diferencia de cada cara
    o = d["cabeza_orig"]; hi, hw = cuatro(W[o]); ov = d["ojo_v"]; on = np.zeros_like(ov); ouv = np.zeros((len(ov), 2)); c_ojos = []
    for s in (slice(0, len(ov) // 2), slice(len(ov) // 2, None)):
        c = (ov[s].min(0) + ov[s].max(0)) / 2; x = ov[s] - c; r = np.linalg.norm(x, axis=1).max(); on[s] = x / np.linalg.norm(x, axis=1, keepdims=True)
        ouv[s] = np.stack([x[:, 0] / r * .5 + .5, -x[:, 1] / r * .5 + .5], 1); c_ojos.append(c)
    oq = d["ojo_q"]; ot = np.concatenate([oq[:, [0, 1, 2]], oq[:, [0, 2, 3]]]); ot = ot[(ot[:, 0] != ot[:, 1]) & (ot[:, 1] != ot[:, 2]) & (ot[:, 0] != ot[:, 2])]
    partes = dict(v=d["cabeza_v"], n=d["cabeza_n"], t=d["cabeza_t"], uv=d["cabeza_uv"], huesos=hi, pesos=hw, idx=d["cabeza_tri"],
                  ojo_v=ov, ojo_n=on, ojo_uv=ouv, ojo_idx=ot)
    lista = []
    if caras:
        borde = np.intersect1d(o, d["cuerpo_orig"]); dist = cKDTree(v[borde]).query(v[o])[0]; m = suave(.004, .035, dist)[:, None]
        for c in cuerpos.ROSTROS:
            b = cuerpos.TODOS[n](c); lista.append(c)
            partes["cara_" + c] = (b.v[o] - v[o]) * m; partes["cara_ojo_" + c] = cuerpos.ojos(b)[0] - ov
            nue = d["cabeza_v"] + partes["cara_" + c]; nn = d["cabeza_n"] + normales_soldadas(nue, d["cabeza_tri"]) - normales_soldadas(d["cabeza_v"], d["cabeza_tri"])
            partes["cara_n_" + c] = nn / np.linalg.norm(nn, axis=1, keepdims=True)
            print("   cara", n, c, "máx mm", round(np.abs(partes["cara_" + c]).max() * 1000, 1), flush=True)
    formato.guardar(n + "_cabeza", "cabeza", partes, dict(caras=lista, ojos=c_ojos, cabeza=art["Cabeza"]))
    print(n, round(time.time() - t0, 1), "s", "cuerpo", len(d["cuerpo_v"]), "tri", con.sum(), "manos", (~con).sum(), flush=True)


if __name__ == "__main__":
    a = [x for x in sys.argv[1:] if not x.startswith("--")]
    for n in a[1:] or cuerpos.TODOS: cuerpo(n, a[0], "--caras" in sys.argv)
