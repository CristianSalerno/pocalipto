"""Remera, y musculosa para los seis cuerpos (la camisa está en ropa_camisa.py).  python3 ropa_torso.py [remera|musculosa] [cuerpos...] [--foto archivo]"""
from ropa_final import *
from scipy.spatial import ConvexHull

# talle: vuelo = ancho del paño contra la vuelta del cuerpo; largo = altura del dobladillo (parte del alto); manga = parte del brazo
REMERA = dict(neutro=dict(vuelo=1.08, bajo=.485, manga=.80), gordo=dict(vuelo=1.0, bajo=.495, manga=.98, boca=.82, hombro=.045), flaco=dict(vuelo=1.06, pecho=1.12, bajo=.465, manga=.88),
              enano=dict(vuelo=1.18, bajo=.32, manga=1.0), gorda=dict(vuelo=1.02, pecho=1.05, bajo=.485, manga=.98, boca=.82, hombro=.045), flaca=dict(vuelo=1.06, pecho=1.10, bajo=.46, manga=.88))
FB, CB, AB = 81, 57, 25       # filas y columnas de delantera/espalda; filas de la sisa
# musculosa: tira angosta (hombro negativo = más adentro que la articulación), cuello y sisa hondos
MUSCULOSA = dict(neutro=dict(vuelo=1.06, bajo=.495, hombro=-.012, sisa=-.015), gordo=dict(vuelo=.95, pecho=1.02, bajo=.515, hombro=-.01, sisa=.015), flaco=dict(vuelo=1.05, pecho=1.06, bajo=.47, hombro=-.030, sisa=-.005),
                 enano=dict(vuelo=1.12, bajo=.35, hombro=-.02, sisa=-.03), gorda=dict(vuelo=.97, pecho=1.02, bajo=.505, hombro=.0, sisa=-.005), flaca=dict(vuelo=1.05, pecho=1.05, bajo=.47, hombro=-.014, sisa=-.02))
# camisa: «cierre» = abierta (con musculosa o con piel), prendida, o tirante (solo agarran los botones)
CAMISA = dict(neutro=dict(vuelo=1.10, bajo=.475, manga=.86, cierre="musculosa", abre=.045), gordo=dict(vuelo=.93, bajo=.49, manga=.98, boca=.85, hombro=.045, cierre="tirante"), flaco=dict(vuelo=1.08, pecho=1.12, bajo=.455, manga=.92, cierre="piel", abre=.05),
              enano=dict(vuelo=1.16, bajo=.31, manga=1.0, cierre="prendida"), gorda=dict(vuelo=.95, pecho=1.02, bajo=.48, manga=.98, boca=.85, hombro=.045, cierre="tirante"), flaca=dict(vuelo=1.08, pecho=1.12, bajo=.45, manga=.90, cierre="prendida"))
CORTES = dict(musculosa=dict(cuello=(.092, .150, .060)), camisa=dict(cuello=(.080, .110, .016)))
FM = 25                        # filas de la manga (columnas = 2*AB-1)


def corte(campo, y):
    """Vuelta (envolvente) del cuerpo a una altura: perímetro, medio ancho, z adelante, z atrás."""
    X, Y, Z = campo.ejes(); j = int(round((y - Y[0]) / campo.paso)); a, b = np.nonzero(campo.g[:, j] < 0)
    q = np.c_[X[a], Z[b]]; h = q[ConvexHull(q).vertices]; return np.linalg.norm(h - np.roll(h, 1, 0), axis=1).sum(), np.abs(h[:, 0]).max(), h[:, 1].min(), h[:, 1].max()


def loma(m, campo, xs):
    """Altura y z del lomo del hombro en cada x."""
    X, Y, Z = campo.ejes(); G = campo.g; r = []
    for x in np.abs(xs):
        i = int(round((x - X[0]) / campo.paso)); d = (G[i] < 0) & (Y < m.art["Cuello"][1] - .012)[:, None] & (Z > m.art["HombroDer"][2] - .05)[None]; d = d if d.shape[0] == len(Y) else d; top = np.array([np.nonzero(c)[0].max() if c.any() else -1 for c in d.T]); k = top.max(); z = Z[np.nonzero(top >= k - 1)[0]].mean(); r.append((Y[k], z))
    return np.array(r).T


def con_pantalones(m, T):
    """El torso más todos los pantalones ya hechos: la remera cae por fuera de cualquiera de ellos."""
    g = T.g
    for tipo in ("short", "jean", "jogging"):
        f = os.path.join(CACHE, f"pant_{tipo}_{m.nombre}.npz")
        if os.path.exists(f):
            d = np.load(f); q = solido(m, d["x"], d["t"], m.torso_exacto).g - .009; g = np.minimum(g, q)
    return m.cuerpo.con(g)


def moldes_torso(m, t, cuello=(.088, .095, .022), hombro=.030, sisa=None, filas=FB):
    """Delantera y espalda. cuello: medio ancho, hondo adelante, hondo atrás. hombro: cuánto se cae la costura pasada la articulación."""
    T = con_pantalones(m, m.torso()); cuerpo = m.cuerpo; alto = m.c["alto"]; yh = m.art["HombroDer"][1]; xh = m.art["HombroDer"][0]; yc = m.art["Cuello"][1]
    alturas = np.linspace(alto * t["bajo"], yh - .10, 25); vueltas = np.array([corte(T, y)[0] for y in alturas]); ruedo = vueltas.max() / 4 * t["vuelo"]; medio = ruedo
    if t.get("pecho"):                       # entallada: bajo la axila sigue al pecho y recién se abre para librar la panza y el pantalón
        medio = max(corte(m.torso_exacto, y)[0] for y in np.linspace(yh - .26, yh - .14, 7)) / 4 * t["pecho"]
    ex = xh + t.get("hombro", hombro); nw = cuello[0]; u = np.linspace(-1, 1, CB); nc = 9; c0 = (CB - 1) // 2
    # columnas de arriba: hombro (nc de cada lado) y cuello
    xs = np.concatenate([np.linspace(-ex, -nw, nc), np.linspace(-nw, nw, CB - 2 * nc + 2)[1:-1], np.linspace(nw, ex, nc)])
    ly, lz = loma(m, cuerpo, np.clip(np.abs(xs), nw, xh + .005)); base = ly.max(); caida = np.where(np.abs(xs) > nw, base - ly, 0); caida = np.minimum(caida, .075) * 1.0
    prof = sisa or (.155 + .30 * medio * .5) + t.get("sisa", 0.); largo = base - alto * t["bajo"]; M = {}
    for lado, hondo in (("frente", cuello[1]), ("espalda", cuello[2])):
        cu = np.clip(np.abs(xs) / nw, 0, 1); arriba = caida + np.where(np.abs(xs) < nw, hondo * (1 - cu ** 2.4) ** .62, 0)
        bajo_sisa = caida[0] + prof
        extra = t.get("extra_" + lado, 0.); total = largo + extra
        fila = np.concatenate([np.linspace(0, bajo_sisa, AB), np.linspace(bajo_sisa, total, filas - AB + 1)[1:]]); pl = np.zeros((filas, CB, 2)); ini = np.zeros((filas, CB, 3))
        for i in range(filas):
            if i < AB:
                k = i / (AB - 1); y = arriba + (bajo_sisa - arriba) * k; w = ex + (medio - ex) * (k ** 3.0) - .012 * np.sin(np.pi * k) * (medio > ex); x = xs / ex * w * (1 - k) + (u * w) * k
            else: y = np.full(CB, fila[i]); w = medio + (ruedo - medio) * suave(bajo_sisa, base - alturas[vueltas.argmax()], fila[i]); x = u * w
            pl[i, :, 0] = x; pl[i, :, 1] = -y
            yy = base + .012 - y; gy, hw, z0, z1 = corte(T, min(max(float(yy.mean()), alto * .32), yh - .02)); s = suave(0, .16, y - caida); zm = (z0 + z1) / 2
            an = np.clip(x / max(w, 1e-6), -1, 1) * np.pi / 2; r = np.cos(an) ** .85; dz = ((zm - z0) if lado == "frente" else (z1 - zm)) + .03; an2 = 2 * (2 * w / np.pi) ** 2; dz = max(dz, np.sqrt(max(an2 - min(w, hw + .01) ** 2, 0)) if i >= AB - 1 else dz); sg = -1 if lado == "frente" else 1
            lim = hw + .010 if i >= AB - 1 else ex + (hw + .010 - ex) * suave(.25, 1, i / (AB - 1)); kk = suave(.5, 1, i / (AB - 1)); ini[i, :, 0] = x * min(1, lim / w) * (1 - kk) + min(lim, w) * np.sin(an) * kk; ini[i, :, 1] = yy; ini[i, :, 2] = lz * (1 - s) + (zm + sg * dz * r) * s
            if i < AB: ini[i, :, 2] += sg * .02 * np.sin(np.pi * min(1, i / 6)) * r
        M[lado] = Molde(lado, pl, ini, lado == "espalda")
    info = dict(medio=medio, prof=prof, base=base, ex=ex, nw=nw, xs=xs, caida=caida, T=T, largo=largo); return M, info


def molde_manga(m, t, info, pr, lado, filas=FM, boca=1.45):
    """pr: Prenda parcial de paños (para saber dónde cae la sisa). Columnas: abajo → adelante → hombro → atrás → abajo."""
    s = 1 if lado == "Der" else -1; f, e = pr["frente"], pr["espalda"]; c = -1 if s > 0 else 0
    bi = np.concatenate([f.inicio[AB - 1::-1, c], e.inicio[1:AB, c]]); bp = np.concatenate([f.plano[AB - 1::-1, c], e.plano[1:AB, c]])
    ar = np.r_[0, np.cumsum(np.linalg.norm(np.diff(np.concatenate([f.plano[AB - 1::-1, c], e.plano[1:AB, c] * [1, 1]]), axis=0), axis=1))]; ar /= ar[-1]
    vuelta = np.linalg.norm(np.diff(f.plano[AB - 1::-1, c], axis=0), axis=1).sum() + np.linalg.norm(np.diff(e.plano[:AB, c], axis=0), axis=1).sum()
    H0, C0 = m.art["Hombro" + lado], m.art["Codo" + lado]; d = C0 - H0; LB = np.linalg.norm(d); d = d / LB; L = LB * t["manga"] - (info["ex"] - abs(H0[0])) * .6
    copa = min(.075, info["prof"] * .30); n = len(ar); a = np.linspace(0, 1, n); campana = np.sin(np.pi * a) ** 1.6
    q = m.v[(m.W[:, H["Hombro" + lado]] > .5)]; q = q[np.abs((q - H0) @ d - LB * t["manga"] * .92) < .03]; q = q - np.outer((q - H0) @ d, d); hb = ConvexHull(q[:, [0, 2]]); rb = np.linalg.norm(np.diff(q[np.r_[hb.vertices, hb.vertices[0]]], axis=0), axis=1).sum()
    an0 = vuelta * .97; an1 = max(rb * boca * t.get("boca", 1.), rb + .035); pl = np.zeros((filas, n, 2)); ini = np.zeros((filas, n, 3))
    o = np.array([s, 0, 0.]) - d * (s * d[0]); o /= np.linalg.norm(o); z = np.array([0, 0, 1.])
    for i in range(filas):
        k = i / (filas - 1); an = an0 + (an1 - an0) * min(1, k * 1.25); y0 = copa * campana - copa; pl[i, :, 0] = (a - .5) * an; pl[i, :, 1] = y0 * (1 - k) - (L) * k
        ax = -pl[i, :, 1]; ph = 2 * np.pi * a; r = max(an / 2 / np.pi, rb / 2 / np.pi * 1.2); cen = H0 + d * (ax[:, None] + (info["ex"] - abs(H0[0])) * .3)
        p = cen + r * (-np.cos(ph)[:, None] * o - np.sin(ph)[:, None] * z); w = suave(0, .35, k); ini[i] = bi * (1 - w) + p * w
    return Molde("manga" + lado, pl, ini, s < 0)


def remera(n, T=REMERA, pasos=2600, corte_={}, mangas=True):
    t = T[n]; m = Maniqui(n); M, info = moldes_torso(m, t, **corte_); mm = [M["frente"], M["espalda"]] + [molde_manga(m, t, info, M, l) for l in ("Der", "Izq") if mangas]; p = Prenda(mm); nc = 9
    p.coser(p.id("frente", 0, slice(0, nc)), p.id("espalda", 0, slice(0, nc))); p.coser(p.id("frente", 0, slice(-nc, None)), p.id("espalda", 0, slice(-nc, None)))
    for c in (0, -1): p.coser(p.id("frente", slice(AB - 1, None), c), p.id("espalda", slice(AB - 1, None), c))
    for l, c in (("Der", -1), ("Izq", 0)) if mangas else ():
        q = "manga" + l; p.coser(p.id(q, 0), np.concatenate([p.id("frente", slice(AB - 1, None, -1), c), p.id("espalda", slice(1, AB), c)])); p.coser(p.id(q, slice(None), 0), p.id(q, slice(None), -1))
    p.armar(); N = p.N; esm = np.zeros(p.n, bool); esm[p.desde["mangaDer"] if mangas else p.n:] = 1
    # choques: 0 brazos contra el paño (hacia adentro puede ceder), 1 torso, 2 brazos contra la manga (manda la última)
    usa = np.stack([~esm, np.ones(p.n, bool), esm], 1); U = np.zeros((N, 3), bool); np.logical_or.at(U, p.w, usa)
    mar = np.tile([-.004, .005, .006], (p.n, 1)); alta = np.zeros(p.n, bool)
    for q in ("frente", "espalda"): alta[p.id(q, slice(0, AB - 6)).ravel()] = 1
    mar[alta, 0] = .005; MM = np.full((N, 3), -1.); np.maximum.at(MM, p.w, mar)
    # la costura del hombro se queda en el lomo: si no, en los flacos la remera se va para adelante
    fij = np.full((N, 3), 1e9); fu = np.zeros(N); h = p.w[np.r_[p.id("frente", 0, slice(0, nc)), p.id("frente", 0, slice(-nc, None))]]; fij[h] = p.x0[h]; fij[h, 1] = 1e9; fu[h] = .05
    p.simular([m.brazos, info["T"], m.brazos], MM, U, (fij, fu), pasos=pasos, dt=1 / 900., g=3.2, freno=.994, roce=.45); p.info, p.m_ = info, m; acomodar(p, m, info["T"]); return p


def pegar_sisa(p, m, lejos=.006, vueltas=14):
    """Sin mangas: arrima el borde de la sisa al cuerpo, para que no se abra ni cruce el brazo."""
    A = p.vecinos(); w = np.zeros(p.N); fi = np.interp(np.arange(FB), [0, 4, AB + 2, AB + 14], [.3, 1, 1, 0])
    for c in (np.arange(9), CB - 1 - np.arange(9)):
        for q in ("frente", "espalda"): i = p.w[p.id(q)[:, c]]; w[i] = np.maximum(w[i], fi[:, None] * np.linspace(1, .1, 9)[None])
    w = alisar(A, w, 3)[:, None]; w /= w.max(); x = p.x; C = m.torso_exacto
    for i in range(vueltas):
        d = np.clip(C(x) - lejos, 0, .02); x = x - C.grad(x) * d[:, None] * w * .5; x = x + .4 * w * (A @ x - x); d = np.clip(lejos * .8 - C(x), 0, .01); x = x + C.grad(x) * d[:, None] * (w > .02)
    p.x = x


def acomodar(p, m, T, vueltas=10):
    """Plancha la sisa y la manga (la simulación deja pellizcos chicos) y las aparta de la piel."""
    if "mangaDer" not in p.m: return pegar_sisa(p, m)
    A = p.vecinos(); w = np.zeros(p.N); man = np.zeros(p.N, bool)
    for l, c in (("Der", slice(-9, None)), ("Izq", slice(0, 9))):
        q = p.w[p.id("manga" + l)]; man[q.ravel()] = 1; w[q.ravel()] = .35; w[q[:9].ravel()] = .8
        for k in ("frente", "espalda"): w[p.w[p.id(k, slice(6, AB + 16), c)].ravel()] = .7
    w = alisar(A, w, 5)[:, None]; x = p.x
    for i in range(vueltas):
        x = x + .5 * w * (A @ x - x)
        d = np.clip(.009 - m.brazos(x), 0, .01) * man; x = x + m.brazos.grad(x) * d[:, None]
        d = np.clip(.005 - T(x), 0, .01) * ~man; x = x + T.grad(x) * d[:, None]
    p.x = x


# ------------------------------------------------------------------ terminación
S = 1024
NC = 9
_uv = {}


def uv_torso(tipo):
    """Molde del neutro: delantera y espalda lado a lado, mangas abajo. La misma para los seis."""
    if tipo not in _uv:
        m = Maniqui("neutro"); T = TIPOS[tipo]; M, info = moldes_torso(m, T["neutro"], **CORTES.get(tipo, {})); med = max(info["medio"], info["ex"]); alto = info["largo"]; k = 1000 / (4 * med + .03); r = {}
        for q, x in (("frente", 8 + med * k), ("espalda", 16 + 3 * med * k + .01 * k)): r[q] = np.stack([x + M[q].plano[..., 0] * k * (-1 if q == "frente" else 1), 10 - M[q].plano[..., 1] * k], -1) / S
        y = 10 + alto * k + 14
        if tipo != "musculosa":
            for q, x in (("Der", 200), ("Izq", 610)):
                a = molde_manga(m, T["neutro"], info, M, q); h = a.plano[..., 1]; kk = min(395 / np.ptp(a.plano[..., 0]), (S - 40 - y) / np.ptp(h)); r["manga" + q] = np.stack([x + 4 + a.plano[..., 0] * kk * (1 if q == "Izq" else -1), y + (h.max() - h) * kk], -1) / S
        r["y"] = y; r["k"] = k; _uv[tipo] = r
    return _uv[tipo]


def pesos_torso(p, m, mangas=True):
    W = pesos_de(m, p.x, m.brazo < .5, .035)
    if mangas:
        s_ = np.zeros(p.N); n_ = np.zeros(p.N)
        for l in ("Der", "Izq"):
            q = p.id("manga" + l); f = np.linspace(0, 1, q.shape[0]); val = np.repeat(suave(-.18, .22, f)[:, None], q.shape[1], 1); np.add.at(s_, p.w[q.ravel()], val.ravel()); np.add.at(n_, p.w[q.ravel()], 1); i = np.unique(p.w[q.ravel()])
            sel = (m.W[:, H["Hombro" + l]] + m.W[:, H["Codo" + l]]) > .12; W[i] = W[i] + (pesos_de(m, p.x[i], sel, .03) - W[i]) * (s_[i] / np.maximum(n_[i], 1))[:, None]
    return alisar(p.vecinos(), W, 8)


def vuelta_cuello(p, t):
    """Borde del cuello, cerrado, empezando atrás: ids soldados, y dirección hacia afuera de la tela."""
    a, b = NC - 1, CB - NC + 1; f = np.arange(a, b); q = np.concatenate([p.id("espalda", 0, slice((CB - 1) // 2, b)), p.id("frente", 0, f[::-1]), p.id("espalda", 0, slice(a, (CB + 1) // 2))]); w = p.w[q]; ok = np.r_[True, w[1:] != w[:-1]]; w = w[ok]
    return w


def ribete(t, w, ancho, caja, cerrado=True, alto=.0025, paso=1, encoger=.0, hacia=None, empuja=None, piso=.004):
    """Tira que sigue un borde: sale de la tela, con panza y vuelta para adentro."""
    p = t.p; w = w[::paso] if (len(w) - 1) % paso == 0 else np.r_[w[::paso], w[-1]]; v = p.x[w]; n = t.n[w]; modo = "wrap" if cerrado else "nearest"
    def al(q, s_): 
        if cerrado: r = nd.gaussian_filter1d(q[:-1], s_, axis=0, mode="wrap"); return np.r_[r, r[:1]]
        return nd.gaussian_filter1d(q, s_, axis=0, mode="nearest")
    n = unidad(al(n, 1.5)); tg = al(np.gradient(v, axis=0) if not cerrado else np.r_[(np.roll(v[:-1], -1, 0) - np.roll(v[:-1], 1, 0)), (v[1:2] - v[-2:-1])], 1.); d = unidad(np.cross(tg, n)); c = p.x[hacia[w]] if hacia is not None else None
    if c is not None: d *= np.sign(((v - c) * d).sum(1).mean())
    d = unidad(al(d, 1.5)); filas = [(-.0015, -.0005, n), (.0, alto, n * .9 - d * .3), (ancho * .55, alto * 1.25, n), (ancho, alto * .9, n + d * .7), (ancho + .001, -.001, d), (ancho * .4, -.0035, -n), (-.004, -.004, -n)]
    V, N_ = [], []
    for a, h, m_ in filas:
        q = v + d * a + n * h
        if h > -.003 or True:
            e = t.m.torso_exacto(q); mal = np.clip(piso * (1 if h > 0 else .3) - e, 0, .02); q = q + t.m.torso_exacto.grad(q) * mal[:, None]
        V.append(q); N_.append(unidad(m_))
    L = np.linspace(0, 1, len(w)); f = [0, .1, .5, .9, 1, .5, .1]; uv = np.stack([np.stack([(caja[0] + L * caja[2]) / S, np.full(len(w), (caja[1] + z * caja[3]) / S)], -1) for z in f]); ao = t.ao[w]
    t.out.grilla(np.stack(V), np.stack(N_), uv, np.stack([t.W[w]] * 7), np.stack([ao * k for k in (.65, .85, 1, 1, .8, .5, .4)])); return V


def vecino_adentro(p, moldes):
    """Para cada punto soldado del borde de arriba, el de dos filas más abajo."""
    r = np.arange(p.N)
    for q in moldes: r[p.w[p.id(q, 0)]] = p.w[p.id(q, 3)]
    return r


def tapado_torso(n, t, p, m, manga, abierto=False):
    a = m.art; y0, y1 = max(a["MusloDer"][1] - .08, .0), a["Cuello"][1]; bb = lambda y: float((y - y0) / (y1 - y0)); h = p.x[p.w[p.id("espalda", -1)]][:, 1].max() + .05
    if not abierto and "frente" in p.m: h = max(h, p.x[p.w[p.id("frente", -1)]][:, 1].max() + .05)
    r = {}
    if not abierto: r["tronco"] = [round(bb(h), 3), round(bb(y1 - t.get("ver", .16) * (m.c["alto"] / 1.75) ** .6), 3)]
    if not manga and not abierto:                # sin mangas: la piel se ve hasta el fondo de la sisa y del escote
        s_ = min(p.x[p.w[p.id(q, AB - 1)]][[0, -1], 1].min() for q in ("frente", "espalda")); r["tronco"][1] = round(bb(min(s_, p.x[p.w[p.id("frente", 0, (CB - 1) // 2)], 1]) - .09), 3)
    if manga: r["manga"] = round(max(min(cubre(m, p.x[p.w[p.id("manga" + l, -1)]], 0) for l in ("Der", "Izq")) - .05, .03), 3)
    return r


def terminar_remera(n, tipo, p, m):
    t_ = TIPOS[tipo][n]; mangas = tipo == "remera"; U = uv_torso(tipo); t = Tela(p, m, pesos_torso(p, m, mangas), U); o = t.out; y = U["y"]
    for q in ("frente", "espalda"): t.panel(q); t.borde(q, FB - 1, FB - 4, grueso=.004, hondo=.02)
    if mangas:
        for l in ("Der", "Izq"):
            q = "manga" + l; t.panel(q); t.borde(q, FM - 1, FM - 3, grueso=.004, hondo=.02)
            if n == "enano":
                a, b = np.meshgrid([FM - 7., FM - 5., FM - 3., FM - 1.], np.linspace(0, 2 * AB - 2, 25), indexing="ij"); t.parche(q, a, b, .008, (612, 984, 400, 34), S, lomo=.35)
    ve = vecino_adentro(p, ("frente", "espalda")); ribete(t, vuelta_cuello(p, t), .019 if mangas else .012, (8, 984, 590, 30), paso=1, hacia=ve)
    if not mangas:
        for l, c, c2 in (("Der", -1, -4), ("Izq", 0, 3)):
            w = p.w[np.concatenate([p.id("frente", slice(AB - 1, None, -1), c), p.id("espalda", slice(1, AB), c)])]; r = np.arange(p.N)
            for q in ("frente", "espalda"): r[p.w[p.id(q, slice(0, AB), c)]] = p.w[p.id(q, slice(0, AB), c2)]
            ribete(t, w, .010, (8, 940, 590, 30), cerrado=True, hacia=r, piso=.003)
    parte = o.parte(); dat = dict(colores=dict(remera=["#8f8a80", "#5d3a34", "#c9bfa8"], musculosa=["#d6cfbd", "#b9b09b", "#c9bfa8"])[tipo], tapado=tapado_torso(n, t_, p, m, t_["manga"] if mangas else 0))
    med = abs(U["frente"][AB - 1, -1, 0] - U["frente"][AB - 1, 0, 0]); cx = (U["frente"][AB - 1, -1, 0] + U["frente"][AB - 1, 0, 0]) / 2; an = med * .53; dat["estampa_caja"] = [round(float(q), 4) for q in (cx - an / 2, U["frente"][AB - 4, 0, 1] - (.0 if mangas else -.02), an, an * .75)]
    P.guardar_prenda("torso_" + tipo, n, {"tela": parte}, dat); return parte


TIPOS = dict(remera=REMERA, musculosa=MUSCULOSA, camisa=CAMISA)


def _uno(a):
    n, tipo = a; t0 = time.time(); p = remera(n, T=TIPOS[tipo], corte_=CORTES.get(tipo, {}), mangas=tipo != "musculosa"); q = terminar_remera(n, tipo, p, p.m_); print(n, tipo, "tri", len(q["tri"]), "vel %.4f" % p.vel, "t %.1f" % (time.time() - t0), flush=True); return n, q


def vista(R, foto, con="short", pose=None, color=(.75, .78, .82), **k):
    G = []
    for n, q in R:
        c = P.cuerpo(n); f = np.concatenate([c["tri"], c["manos"]]); pz = [(c["v"], c["W"], f, np.array([.85, .6, .45]), np.ones(len(c["v"])), c["n"])]; pz.append((q["v"], q["W"], q["tri"], np.array(color), q["col"][:, 0], q["n"]))
        if con:
            z, _ = P.leer(f"piernas_{con}_{n}"); W = np.zeros((len(z["tela_v"]), 12)); np.add.at(W, (np.arange(len(W))[:, None].repeat(4, 1), z["tela_huesos"]), z["tela_pesos"]); pz.append((z["tela_v"], W, z["tela_idx"], np.array([.55, .52, .4]), z["tela_col"][:, 0], z["tela_n"]))
        r = []
        for v, W, t, co, ao, nn in pz: v2 = posar(v, W, c["art"], pose) if pose else v; r.append((v2, normales(v2, t) if pose else nn, t, co * ao[t].mean(1)[:, None]))
        G.append(r)
    hoja(G, foto, **k)


if __name__ == "__main__":
    from multiprocessing import get_context
    ar = sys.argv[1:]; foto = ar[ar.index("--foto") + 1] if "--foto" in ar else None; cu = [a for a in ar if a in P.CUERPOS] or P.CUERPOS
    for tipo in [a for a in ar if a in TIPOS and a != "camisa"] or ["remera", "musculosa"]:
        with get_context("spawn").Pool(6) as pool: R = pool.map(_uno, [(c, tipo) for c in cu], 1)
        if foto: vista(R, foto, giros=(0, -1.57, 3.14), alto=560, ancho=.85, y0=.35, y1=1.6); vista(R, foto.replace(".png", "_andando.png"), pose=ANDAR, giros=(0, -1.0, 2.2), alto=560, ancho=.95, y0=.3, y1=1.6)
