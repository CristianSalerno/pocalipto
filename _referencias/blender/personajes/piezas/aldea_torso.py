"""LA ROPA DE LAS ALDEAS (se cuelga como el equipo): chalecos sin mangas, delantales, pechera de enterito y garrafas.
  chaleco   sale de RECORTAR la remera de cada cuerpo (sisas, escote y frente abierto), alisarla, aflojarla y ribetearla
  faldon    paño que cuelga de frente: rodea la panza y cae derecho hasta el muslo (delantales y pechera)
Uso: python3 aldea_torso.py [textura] [pieza...] [cuerpos...]"""
import functools, heapq
import equipo_comun as Q, cabeza_tela as _Te
Q.T = 1024; _Te.ruido.__kwdefaults__ = {"t": 1024}   # las letras necesitan más detalle que el resto del equipo
from equipo_comun import *
from equipo_torso import alturas, cp, _capa
from equipo_mochilas import cerrar, Z
PI = np.pi; _remera = {}; _br = {}; _capas = {}


# ---------------------------------------------------------------- mallas
def normales(v, t):
    f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); n = np.zeros_like(v)
    for k in range(3): np.add.at(n, t[:, k], f)
    return uni(n)


def vecinos(t, N):
    e = np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]); e = np.unique(np.sort(e, 1), axis=0); a = np.r_[e[:, 0], e[:, 1]]; b = np.r_[e[:, 1], e[:, 0]]; g = np.bincount(a, minlength=N)
    return lambda x: np.stack([np.bincount(a, x[b, j], N) for j in range(x.shape[1])], -1) / np.maximum(g, 1)[:, None]


def orilla(t):
    """aristas de borde, en el sentido de su triángulo"""
    e = np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]); k = np.sort(e, 1); _, i, c = np.unique(k, axis=0, return_index=True, return_counts=True); return e[i[c == 1]]


def limpiar(v, t, *x):
    t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]; u, i = np.unique(t, return_inverse=True); return (v[u], i.reshape(-1, 3)) + tuple(a[u] for a in x)


def cortar(v, t, W, f):
    """se queda con f > 0, con corte limpio"""
    V, X, Tt, hecho = list(v), list(W), [], {}; n = [len(v)]
    def en(a, b):
        k = (min(a, b), max(a, b))
        if k not in hecho: q = f[a] / (f[a] - f[b]); V.append(v[a] + (v[b] - v[a]) * q); X.append(W[a] + (W[b] - W[a]) * q); hecho[k] = len(V) - 1
        return hecho[k]
    for r in t:
        s = f[r] > 0; k = s.sum()
        if k == 3: Tt.append(tuple(r))
        elif k:
            j = int(np.argmax(s) if k == 1 else np.argmin(s)); a, b, c = r[j], r[(j + 1) % 3], r[(j + 2) % 3]
            if k == 1: Tt.append((a, en(a, b), en(a, c)))
            else: p, q = en(a, b), en(a, c); Tt += [(p, b, c), (p, c, q)]
    return limpiar(np.array(V), np.array(Tt), np.array(X))


def mayor(v, t, W):
    """solo el pedazo más grande (sin tiritas sueltas)"""
    g = np.arange(len(v))
    while True:
        m = g[t].min(1); h = g.copy(); [np.minimum.at(h, t[:, k], m) for k in range(3)]
        if (h == g).all(): break
        g = h
    q = g[t[:, 0]]; return limpiar(v, t[q == np.bincount(q).argmax()], W)


def ralear(v, t, meta):
    """menos triángulos por cuádricas de error (junta aristas), cuidando la orilla"""
    v = v.copy(); N = len(v); Qd = np.zeros((N, 4, 4)); f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); A = np.linalg.norm(f, axis=1); n = uni(f)
    def suma(i, n, p, w): h = np.concatenate([n, -(n * p).sum(-1, keepdims=True)], -1); np.add.at(Qd, i, h[:, :, None] * h[:, None] * np.asarray(w)[:, None, None])
    for k in range(3): suma(t[:, k], n, v[t[:, 0]], A)
    e = orilla(t); cara = {}; [cara.__setitem__((r[k], r[(k + 1) % 3]), i) for i, r in enumerate(t) for k in range(3)]; tg = uni(v[e[:, 1]] - v[e[:, 0]]); b = np.cross(tg, n[[cara[tuple(x)] for x in e]]); L = ((v[e[:, 1]] - v[e[:, 0]]) ** 2).sum(1) * 30
    for k in (0, 1): suma(e[:, k], b, v[e[:, 0]], L)
    enborde = set(e.ravel().tolist()); T_ = [list(map(int, r)) for r in t]; viva = [True] * len(T_); de = [set() for _ in range(N)]; [de[a].add(i) for i, r in enumerate(T_) for a in r]; ver = [0] * N; cola = []
    def poner(a, b):
        S = Qd[a] + Qd[b]; ba, bb = a in enborde, b in enborde; op = [v[a]] if ba and not bb else [v[b]] if bb and not ba else [(v[a] + v[b]) / 2, v[a], v[b]]
        c = [(float(np.r_[p, 1] @ S @ np.r_[p, 1]) + 1e-7 * float(((v[a] - v[b]) ** 2).sum()), j) for j, p in enumerate(op)]; m = min(c); heapq.heappush(cola, (m[0], a, b, ver[a], ver[b], tuple(op[m[1]])))
    for a, b in {(min(r[k], r[(k + 1) % 3]), max(r[k], r[(k + 1) % 3])) for r in T_ for k in range(3)}: poner(a, b)
    q = len(T_)
    while q > meta and cola:
        _, a, b, x, y, p = heapq.heappop(cola)
        if ver[a] != x or ver[b] != y: continue
        comun = de[a] & de[b]; va = {k for i in de[a] for k in T_[i]} - {a, b}; vb = {k for i in de[b] for k in T_[i]} - {a, b}
        if not comun or len(va & vb) != len(comun) or (len(comun) == 2 and a in enborde and b in enborde): continue
        p = np.array(p); mal = False
        for i in (de[a] | de[b]) - comun:
            r = T_[i]; o = [v[k] for k in r]; w = [p if k in (a, b) else v[k] for k in r]; n0, n1 = np.cross(o[1] - o[0], o[2] - o[0]), np.cross(w[1] - w[0], w[2] - w[0])
            if n0 @ n1 < .3 * np.linalg.norm(n0) * np.linalg.norm(n1) + 1e-14: mal = True; break
        if mal: continue
        v[a] = p; Qd[a] += Qd[b]
        if b in enborde: enborde.add(a)
        for i in comun: viva[i] = False; q -= 1; [de[k].discard(i) for k in T_[i]]
        for i in list(de[b]): T_[i] = [a if k == b else k for k in T_[i]]; de[a].add(i)
        de[b] = set(); ver[b] += 1; ver[a] += 1
        for k in {k for i in de[a] for k in T_[i]} - {a}: poner(min(a, k), max(a, k))
    return limpiar(v, np.array([r for r, s in zip(T_, viva) if s]))


def lazos(t):
    e = orilla(t); sig = {int(a): int(b) for a, b in e}; r = []
    while sig:
        a, b = sig.popitem(); l = [a]
        while b != a and b in sig: l.append(b); b = sig.pop(b)
        r.append(np.array(l))
    return [l for l in r if len(l) > 6]


# ---------------------------------------------------------------- telas
def remera(cu):
    """la remera de ese cuerpo, soldada y alisada: v, t, W (N x 12)"""
    if cu not in _remera:
        p, d = P.leer("torso_remera_" + cu); k = d["partes"][0]; v = p[k + "v"].astype(float); W = np.zeros((len(v), 12)); h, w = p[k + "huesos"].reshape(len(v), -1), p[k + "pesos"].reshape(len(v), -1); [np.add.at(W, (np.arange(len(v)), h[:, j]), w[:, j]) for j in range(h.shape[1])]
        _, i, j = np.unique(np.round(v / 2e-4).astype(int), axis=0, return_index=True, return_inverse=True); t = j.ravel()[p[k + "idx"].reshape(-1, 3)]; v, t, W = limpiar(v[i], t, W[i]); n = normales(v, t); b = np.unique(orilla(t)); fijo = np.ones(len(v)); fijo[b] = 0
        if (n[:, 2] * (v[:, 2] - v[:, 2].mean())).mean() < 0: t = t[:, ::-1]
        me = vecinos(t, len(v))
        for _ in range(14): v = v + .5 * (me(v) - v) * fijo[:, None]
        _remera[cu] = v, t, W
    return _remera[cu]


def holgura(c):
    """distancia de un punto a toda la ropa que puede haber debajo (piel, remera, camisa; el abrigo ya viene en c)"""
    if c.nombre not in _capas: v, n = _capa(c.nombre, "camisa"); _capas[c.nombre] = v, n, cKDTree(v)
    v, n, a = _capas[c.nombre]
    def f(p): d, m = c(p); _, i = a.query(p, 6); return np.minimum(d, ((p[:, None] - v[i]) * n[i]).sum(-1).max(1)), m
    return f


def cenido(c):
    """como holgura, pero a la remera tal cual es (c la mide ancha y los tiradores quedaban en el aire); con abrigo, c manda"""
    if c.abrigo: return holgura(c)
    q, k = P.leer("torso_remera_" + c.nombre); v = np.concatenate([q[x + "v"] for x in k["partes"]]).astype(float); n = np.concatenate([q[x + "n"] for x in k["partes"]]).astype(float); a = cKDTree(v)
    def f(p): _, m = c(p); _, i = a.query(p, 12); g = (n[i] * m[:, None]).sum(-1) > .3; d = ((p[:, None] - v[i]) * n[i]).sum(-1); return np.where(g.any(1), np.where(g, d, 0).sum(1) / np.maximum(g.sum(1), 1), .01), m
    return f


def aflojar(c, v, t, aire, vueltas=26):
    """hacia afuera hasta librar la ropa de abajo; solo cuentan las telas que miran para el mismo lado (ni forros ni mangas)"""
    holgura(c); q, m, _ = _capas[c.nombre]; P_, N_ = np.concatenate([q, c.v]), np.concatenate([m, c.n]); b, a = brazos(c.nombre); q = b[a.query(P_)[1]] < mezcla(.15, .60, suave(-.035, .005, P_[:, 1] - c.art["HombroDer"][1]));   # arriba del hombro cuenta todo; en la axila, nada de la manga
    P_, N_ = P_[q], N_[q]; ar = cKDTree(P_); me = vecinos(t, len(v)); v = v.copy(); n0 = normales(v, t); y0 = v[:, 1].copy(); fijo = suave(y0.min() + .16, y0.min() + .05, y0)
    for _ in range(4): n0 = uni(me(n0) + n0)
    for k in range(vueltas):
        n = uni(normales(v, t) + n0); r, i = ar.query(v, 24); ok = ((N_[i] * n[:, None]).sum(-1) > .55); h = ((P_[i] - v[:, None]) * n[:, None]).sum(-1); lat = np.sqrt(np.maximum(r ** 2 - h ** 2, 0)); ok &= (lat < .018) & (h < .07)
        s = np.clip(np.where(ok, h, -9).max(1) + aire, 0, .010)[:, None]; fin = k >= vueltas - 4
        if not fin: s = np.maximum(s, me(s) * .9)
        v += n * s; v += (.08 if fin else .30) * (me(v) - v); v[:, 1] += fijo * (y0 - v[:, 1])   # el ruedo no sube ni baja
    return v


def brazos(cu):
    """remera soldada con su peso de brazo ya alisado"""
    if cu not in _br:
        v, t, W = remera(cu); me = vecinos(t, len(v)); b = W[:, 4:8].sum(1, keepdims=True)
        for _ in range(6): b = b * .4 + me(b) * .6
        _br[cu] = b[:, 0], cKDTree(v)
    return _br[cu]


def sisa(v, t, b):
    """campo de corte: un óvalo limpio alrededor de donde nace cada manga (positivo = queda)"""
    e = np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]); e = e[(b[e[:, 0]] < .45) & (b[e[:, 1]] >= .45)]; f = np.full(len(v), 1.)
    for l in (1, -1):
        p = v[e].mean(1); p = p[p[:, 0] * l > 0]; q = p[:, 1:]; c = (q.max(0) + q.min(0)) / 2; r = (q.max(0) - q.min(0)) / 2 + .004; k = np.sqrt((((q - c) / r) ** 2).sum(1).max()); x0 = (p[:, 0] * l).min() - .025; f = np.minimum(f, np.maximum(np.sqrt((((v[:, 1:] - c) / (r * k)) ** 2).sum(1)) - 1, (x0 - v[:, 0] * l) * 12))
    return f


_corte, _lado = {}, {}   # _lado: qué triángulos son del frente
def base_chaleco(c, abre, escote, aire, cava=0.):
    """recorte de la remera (una vez por cuerpo, así el de abrigo tiene los mismos puntos)"""
    k = (c.nombre, abre, escote, cava)
    if k not in _corte:
        v, t, W = remera(c.nombre); e = c.e; a, h = alturas(c); b = brazos(c.nombre)[0]; v, t, W = cortar(v, t, W, sisa(v, t, b) - cava); v, t, W = mayor(v, t, W)
        zm = np.interp(v[:, 1], c.Y, c.zc); de = suave(-.005, -.05, v[:, 2] - zm); y = (v[:, 1] - a) / (h - a); an = (abre + escote * suave(.35, 1.05, y) + .012 * suave(.25, -.1, y)) * e
        v, t, W = cortar(v, t, W, np.abs(v[:, 0]) - an * de + (1 - de) * .1); v, t, W = cortar(v, t, W, np.maximum(h + .075 * e - v[:, 1], np.abs(v[:, 0]) - .074 * e)); v, t, W = mayor(v, t, W)
        x = np.abs(v[:, 0]) / e; s_ = suave(.10, .20, x); o = orilla(t); o = np.unique(o); ba = o[v[o, 1] < a + .15 * e]; at = v[ba, 2] > np.interp(v[ba, 1], c.Y, c.zc); yb = max(np.percentile(v[ba[~at], 1], 88), np.percentile(v[ba[at], 1], 60)) + .004   # ruedo derecho, apenas más bajo a los costados
        v, t, W = cortar(v, t, W, v[:, 1] - yb + .018 * e * s_); v, t, W = mayor(v, t, W)
        b = lazos(t); me = vecinos(t, len(v))   # orillas parejas
        for _ in range(12):
            for l in b: v[l] += .5 * ((v[np.roll(l, 1)] + v[np.roll(l, -1)]) / 2 - v[l])
        v0 = v; v, t = ralear(v, t, 1500); _, i = cKDTree(v0).query(v, 4); w = W[i, :12].mean(1); w[:, 4:8] *= .3   # el chaleco casi no sigue al brazo: si no, la sisa se sube encima
        b0 = Cuerpo(c.nombre); f = v[:, 2] - np.interp(v[:, 1], b0.Y, b0.zc) - .004; f[np.abs(f) < .002] = .002; A, B = cortar(v, t, w, f), cortar(v, t, w, -f)   # la costura del costado, derecha
        v = np.concatenate([A[0], B[0]]); w = np.concatenate([A[2], B[2]]); _lado[k] = np.arange(len(A[1]) + len(B[1])) >= len(A[1]); t = np.concatenate([A[1], B[1] + len(A[0])]); _, i, j = np.unique(np.round(v, 6), axis=0, return_index=True, return_inverse=True); v, w, t = v[i], w[i], j.ravel()[t]
        _corte[k] = v, t, w / w.sum(1, keepdims=True)
    v, t, W = _corte[k]; return aflojar(c, v, t, aire), t, W


def chaleco(c, abre=.034, escote=.034, aire=.0085, cava=0.):
    """cava: cuánto más grande se corta la sisa (así el borde apoya en el hombro y no en la manga)"""
    v, t, W = base_chaleco(c, abre, escote, aire, cava); v0 = _corte[(c.nombre, abre, escote, cava)][0]; n = normales(v, t); a, h = alturas(c); y0, y1 = v[:, 1].min(), v[:, 1].max(); ax = np.abs(v[:, 0]).max(); zm = np.interp(v[:, 1], c.Y, c.zc)
    # textura: de costado a costado por ángulo; en los hombros, derecho por x
    alto = suave(a + .28 * c.e, a + .42 * c.e, v[:, 1]); ps = []; fr = _lado[(c.nombre, abre, escote, cava)]
    for nom, q, s in (("frente", fr, 1), ("espalda", ~fr, -1)):
        u, i = np.unique(t[q], return_inverse=True); p = v[u]; th = np.arctan2(p[:, 0], -(p[:, 2] - zm[u]) * s); x = mezcla(th / (PI / 2) * .92, p[:, 0] / ax, alto[u]); xx = np.clip(.5 + .5 * s * x / 1.04, .004, .996); yy = np.clip((y1 - p[:, 1]) / (y1 - y0), .003, .997)
        ps.append(dict(v=p, n=n[u], uv=M.al_rect(np.stack([1 - xx, yy], -1), nom), tri=i.reshape(-1, 3), W=W[u]))
    # ribete doblado sobre cada orilla
    ar = cKDTree(v)
    for l in lazos(t):
        L = np.linalg.norm(np.diff(v0[np.r_[l, l[0]]], axis=0), axis=1).sum(); m = int(np.clip(L / .022, 16, 90)); C = repartir(v[np.r_[l, l[0]]], m + 1); N = repartir(n[np.r_[l, l[0]]], m + 1)
        for _ in range(3): C[:-1] += .4 * ((np.roll(C[:-1], 1, 0) + np.roll(C[:-1], -1, 0)) / 2 - C[:-1]); C[-1] = C[0]
        tg = uni(np.roll(C[:-1], -1, 0) - np.roll(C[:-1], 1, 0)); tg = np.r_[tg, tg[:1]]; N[-1] = N[0]; N = uni(N - tg * (N * tg).sum(1, keepdims=True)); B = np.cross(N, tg); j = ar.query(C + B * .012)[1]; j2 = ar.query(C - B * .012)[1]
        if (np.linalg.norm(v[j] - C - B * .012, axis=1).mean() > np.linalg.norm(v[j2] - C + B * .012, axis=1).mean()): B = -B
        w = .0095 * c.e ** .5; X = np.stack([C + B * w + N * .0030, C + B * w * .8 + N * .0085, C - B * .0022 + N * .0070, C - B * .0022 - N * .0045, C + B * w * .8 - N * .0065], 1); uu = np.linspace(0, max(1, round(L / .30)), m + 1) % 1.0001
        p = Te.malla(X, M.al_rect(np.stack([np.broadcast_to(np.linspace(.01, .99, 5)[None], X.shape[:2]), np.broadcast_to(np.abs((uu * 2) % 2 - 1)[:, None], X.shape[:2])], -1).reshape(-1, 2), "vivo").reshape(m + 1, 5, 2), ref=np.repeat((C + B * w * .5 - N * .002)[:, None], 5, 1))
        _, i = ar.query(p["v"], 3); p["W"] = W[i].mean(1); ps.append(p)
    return K.juntar(*[K.al_derecho({k: p[k] for k in ("v", "n", "uv", "tri", "W")}) for p in ps])


_piso = {}
def frente(c, y0, y1, n=40, aire=.012, caida=.30):
    """radio del contorno de adelante a cada altura: envolvente convexa de tronco, camisa y pantalón, y lo que cuelga cae derecho"""
    cu = c.nombre
    if cu not in _piso:
        J = []
        for q in ("piernas_jean_", "piernas_camuflado_"):
            try: p, d = P.leer(q + cu)
            except Exception: continue
            for k in d["partes"]: J.append(p[k + "v"])
        _piso[cu] = np.concatenate([_capa(cu, "camisa")[0]] + J)
    pts = np.concatenate([_piso[cu], c.v]); Y = np.linspace(y1, y0, n); TH = np.linspace(-1.75, 1.75, 61); R = np.zeros((n, 61)); D_ = np.stack([np.sin(TH), -np.cos(TH)], -1); zc = float(np.interp(alturas(c)[0] + .1, c.Y, c.zc))
    for i, y in enumerate(Y):
        p = pts[np.abs(pts[:, 1] - y) < .014][:, [0, 2]] - [0, zc]; h = ConvexHull(p); a, b = h.equations[:, :2], -h.equations[:, 2]; k = D_ @ a.T; R[i] = np.where(k > 1e-6, b / np.maximum(k, 1e-6), 9).min(1)
        if i: R[i] = np.maximum(R[i], R[i - 1] - caida * (Y[i - 1] - Y[i]))
    R = np.maximum(gaussian_filter(R, (1.2, 1.5), mode="nearest"), R - .002) + aire; I = RegularGridInterpolator((Y[::-1], TH), R[::-1], bounds_error=False, fill_value=None)
    def en(th, y, mas=0.): th, y = np.broadcast_arrays(th, y); r = I(np.stack([y, th], -1)) + mas; return np.stack([np.sin(th) * r, y, zc - np.cos(th) * r], -1)
    return en


def faldon(c, y0, y1, medio, uv, nu=21, nv=26, grueso=.005, aire=.012, en=None, vivo=None, vuela=0.):
    """medio(k) = medio ancho en metros a cada altura (k 0 abajo, 1 arriba)"""
    en = en or frente(c, y0, y1, aire=aire); k = np.linspace(0, 1, nv); s = np.linspace(-1, 1, nu); y = mezcla(y0, y1, k); TT = np.linspace(-1.7, 1.7, 69); th = np.zeros((nv, nu))
    for i in range(nv): L = en(TT, np.full(69, y[i])); q = np.r_[0, np.cumsum(np.linalg.norm(np.diff(L[:, [0, 2]], axis=0), axis=1))]; q -= q[34]; th[i] = np.interp(s * medio(k[i]), q, TT)
    X = en(th, np.broadcast_to(y[:, None], th.shape)); ond = np.sin(s[None] * 7 + 1) * .006 * suave(.4, 0, k)[:, None] * vuela; X[..., 2] -= ond; n = uni(np.cross(np.gradient(X, axis=1), np.gradient(X, axis=0))); o = np.stack([np.sin(th), 0 * th, -np.cos(th)], -1); n = n * np.sign((n * o).sum(-1, keepdims=True))
    uvs = M.al_rect(np.stack(np.broadcast_arrays(.5 - s[None] * .5, 1 - k[:, None]), -1).reshape(-1, 2), uv).reshape(nv, nu, 2); F = X + n * grueso; ps = [Te.malla(F, uvs, ref=F - n)]
    r = np.concatenate([[(i, 0) for i in range(nv)], [(nv - 1, j) for j in range(1, nu)], [(i, nu - 1) for i in range(nv - 2, -1, -1)], [(0, j) for j in range(nu - 2, -1, -1)]]); A, N = X[r[:, 0], r[:, 1]], n[r[:, 0], r[:, 1]]; ce = X[nv // 2, nu // 2]
    tg = uni(np.gradient(A, axis=0)); tg[0] = tg[-1] = uni(tg[1] + tg[-2]); B = uni(np.cross(N, tg)); B *= np.sign(((ce - A) * B).sum(1).mean()); w = .009 if vivo else .001
    G = np.stack([A + B * w + N * (grueso + .0004), A + B * w * .8 + N * (grueso + .002), A - B * .002 + N * (grueso + .002), A - B * .002 - N * .002, A + B * .012 - N * .002], 1); e = np.linspace(0, 1, len(r)); u5 = np.linspace(.02, .98, 5)
    ps.append(Te.malla(G, M.al_rect(np.stack(np.broadcast_arrays(u5[None], e[:, None]), -1).reshape(-1, 2), vivo or "canto").reshape(len(r), 5, 2), ref=np.repeat((A + B * w * .5)[:, None], 5, 1)))
    if vuela or y0 < alturas(c)[0] - .05: q = X - n * .001; ps.append(Te.malla(q, np.broadcast_to(np.array(M.al_rect(np.array([[.5, .5]]), "canto"))[0], (nv, nu, 2)).copy(), ref=q + n))
    return K.juntar(*ps), en


_tela = {}
def como_la_ropa(c, p, tieso=0.):
    """pesos copiados de la camisa que va debajo: si las dos telas se doblan igual, al agacharse la de abajo no asoma"""
    if c.nombre not in _tela:
        q, d = P.leer("torso_camisa_" + c.nombre); V, W = [], []
        for k in d["partes"]:
            v = q[k + "v"].astype(float); w = np.zeros((len(v), 12)); h, x = q[k + "huesos"].reshape(len(v), -1), q[k + "pesos"].reshape(len(v), -1)
            for j in range(h.shape[1]): np.add.at(w, (np.arange(len(v)), h[:, j]), x[:, j])
            g = w[:, 4:8].sum(1) < .5; V.append(v[g]); W.append(w[g])
        _tela[c.nombre] = cKDTree(np.concatenate(V)), np.concatenate(W)
    a, w = _tela[c.nombre]; d, i = a.query(p["v"], 10); k = 1 / (d + .012) ** 2; W = (w[i] * k[..., None]).sum(1); W[:, 3:8] = 0; W /= W.sum(1, keepdims=True); p["W"] = W * (1 - tieso) + W.mean(0) * tieso; return p


def pesos_frente(c, p, tieso=.25, pierna=.55, largo=.30, alto=0.):
    """el pecho sigue al tronco; la falda, a la cadera y un poco a cada muslo"""
    p = como_la_ropa(c, p, 0.); a = c.art["Cadera"][1]; v = p["v"]; b = suave(a + .06 + alto * .2, a - .10 + alto * 1.5, v[:, 1])[:, None]; F = np.zeros_like(p["W"]); g = (pierna * suave(a - .02 + alto, a - largo, v[:, 1])); d = suave(-.16, .16, v[:, 0]); F[:, 0] = 1 - g; F[:, 8] = g * (1 - d); F[:, 10] = g * d; p["W"] = p["W"] * (1 - b) + F * b; return p


def falda(c, p, abajo=()):
    """la falda contra las piernas: se prueban pasos y zancadas con el pantalón puesto y cada punto sigue al muslo SOLO lo justo para que
    no lo atraviese (con un número a ojo, o la pierna salía por delante o la falda se daba vuelta); lo que falte, se separa hacia delante"""
    a = c.art["Cadera"][1]; J = [np.array(c.art[x]) for x in ("MusloIzq", "MusloDer")]; V, N, H = [], [], []
    for q, k, x in [(*P.leer(o + c.nombre), x) for o in ("piernas_jean_", *abajo) for x in P.leer(o + c.nombre)[1]["partes"]]:   # (abajo: prendas que asoman bajo la falda y también suben con el muslo, como la camisa)
        v = q[x + "v"].astype(float); h, w = q[x + "huesos"].reshape(len(v), -1), q[x + "pesos"].reshape(len(v), -1)
        V.append(v); N.append(q[x + "n"]); H.append(np.stack([(w * ((h == l) | (h == l + 1))).sum(1) for l in (8, 10)], -1))
    V, N, H = [np.concatenate(x).astype(float) for x in (V, N, H)]; g = (N[:, 2] < .2) & (V[:, 1] > a - .55) & (V[:, 1] < a + .12); V, N, H = V[g], N[g], H[g]
    def girar(v, H, ang, n=None):
        r = v * (1 - H.sum(1, keepdims=True)); m = None if n is None else n * (1 - H.sum(1, keepdims=True))
        for l in (0, 1):
            co, se = np.cos(ang[l]), np.sin(ang[l]); R = np.array([[1, 0, 0], [0, co, -se], [0, se, co]]); r = r + H[:, l:l + 1] * ((v - J[l]) @ R.T + J[l])
            if n is not None: m = m + H[:, l:l + 1] * (n @ R.T)
        return r if n is None else (r, uni(m))
    s = 1. if girar(J[0][None] - [[0, .4, 0]], np.array([[1., 0]]), (.5, 0))[0, 2] < J[0][2] else -1.; pasos = []
    for x, y in ((.35, -.3), (.7, -.4), (1., -.5)):
        for z in ((x, y), (y, x)): z = (s * z[0], s * z[1]); r, m = girar(V, H, z, N); pasos.append((z, r, m, cKDTree(r)))
    ab = np.flatnonzero((p["v"][:, 1] < a + .045) & (p["v"][:, 2] < J[0][2] + .05)); f0 = p["v"][ab].astype(float); f = f0.copy(); b = suave(a + .045, a - .03, f0[:, 1]); d = suave(-.08, .08, f0[:, 0]); L = np.stack([1 - d, d], -1)
    if J[0][0] > 0: L = L[:, ::-1]
    _, ve = cKDTree(f0[:, :2]).query(f0[:, :2], 24); g = np.zeros(len(f0)); u = np.zeros(len(f0))
    for it in range(60):   # primero que siga; si no alcanza, que se separe
        toca = np.zeros(len(f0), bool)
        for z, r, m, ar in pasos: x = girar(f, L * g[:, None], z); _, i = ar.query(x, 6); toca |= ((x[:, None] - r[i]) * m[i]).sum(-1).mean(1) < .006
        g = np.clip(g + .05 * toca * b, 0, 1); g = np.minimum(.5 * g + .5 * g[ve].mean(1), b)
        if it > 25: u = np.clip(u + .0015 * toca, 0, .05)[ve].mean(1); f = f0 - np.array([0, 0, 1.]) * (u * b)[:, None]
    p["v"][ab] = f; W = p["W"][ab] * (1 - g[:, None]); W[:, [8, 10]] += L * g[:, None]; p["W"][ab] = W; return p


def tiras(c, en, y, x, uv, ancho, yb, xb, grueso=.003, aire=.011, junto=False):
    """del borde de arriba del paño, por el hombro, y en V hasta la espalda"""
    H = c.art["HombroDer"]; e = c.e; ps = []
    for l in (1, -1):
        TT = np.linspace(-1.2, 1.2, 97); L = en(TT, np.full(97, y)); a = L[np.argmin(np.abs(L[:, 0] - l * x))]; b = c.punto(PI - l * xb, yb, .012); zc = float(np.interp(H[1] - .05, c.Y, c.zc)); m = np.array([l * H[0] * .52, H[1] + .10 * e, zc]); m2 = np.array([l * H[0] * .50, H[1] - .03 * e, a[2] * .9]); m3 = np.array([l * H[0] * .42, H[1] - .03 * e, b[2]])
        f = cenido(c) if junto else holgura(c); C = repartir(np.stack([a, m2, m, m3, b]), 40); G = C.copy()
        for _ in range(260): C[1:-1] += .45 * ((C[:-2] + C[2:]) / 2 - C[1:-1]) + .012 * (G[1:-1] - C[1:-1]); d, n = f(C); q = np.clip(aire - d, 0, .02); q[0] = q[-1] = 0; C += n * q[:, None]; z = np.clip(d - aire, 0, .03) * .6; z[:5] = 0; z[-1] = 0; C -= n * z[:, None]
        C = repartir(C, 30); _, n = f(C); n = uni(gaussian_filter1d(n, 2.5, axis=0, mode="nearest")); ps.append(como_la_ropa(c, M.cinta(C, n, ancho * e ** .5, uv, grueso)))
    return ps


def cinto(c, y, uv, medio=.013, fuera=.010, en=None):
    """vuelta entera a la cintura, por encima del paño"""
    t = np.linspace(-PI, PI, 73); f = c.punto(t, y, fuera)
    if en is not None: g = en(np.clip(t, -1.7, 1.7), np.full(73, y), .004); k = suave(1.6, 1.15, np.abs(t))[:, None]; f = f * (1 - k) + g * k
    f[:, [0, 2]] = gaussian_filter1d(f[:-1][:, [0, 2]], 1.2, axis=0, mode="wrap")[np.r_[:72, 0]]; N = uni(np.stack([np.sin(t), 0 * t, -np.cos(t)], -1)); return pesos_frente(c, M.cinta(f, N, medio, uv, .003), .1, .2)


def delantal(c, ancho=1., tira="tira", arriba=.66, sube=0., cinta=.007, largo=.30, abajo=()):
    """arriba: ancho del peto en el borde (sobre el de la cintura); sube: metros que el peto trepa de más"""
    e = c.e; a, h = alturas(c); gordo = float(c.radio(np.array(PI / 2), np.array(a + .12 * e))) / .16; w = .150 * gordo ** .8 * ancho; y1 = h - .115 * e + sube; y0 = a - largo * e; yc = (a + .045 * e - y0) / (y1 - y0)
    med = lambda k: w * mezcla(1.06, 1.12, k / yc) if k < yc else w * mezcla(1.12, arriba, suave(yc, 1., k) ** .8)
    p, en = faldon(c, y0, y1, med, "frente", 21, 28, vivo="vivo", vuela=1.); f = [falda(c, pesos_frente(c, p, .25, 0.), abajo)]; f += tiras(c, en, y1 - .012 * e, w * (arriba - .06), tira, .0135, a + .05 * e, .10, aire=.0085); f.append(cinto(c, a + .05 * e, tira, .012, cinta, en))
    for l in (1, -1):   # moño de atrás
        o = c.punto(PI, a + .05 * e, .022); t = np.linspace(0, 2 * PI, 17); C = o + np.stack([l * (.034 - .034 * np.cos(t)), -.012 * (1 - np.cos(t)) + .018 * np.sin(t), .006 * np.sin(t / 2)], -1) * e; f.append(cp(c, M.cinta(C, np.tile(Z, (17, 1)), .007, tira, .002), 1.)); C = o + np.stack([l * np.linspace(0, .03, 9), -np.linspace(0, .15, 9), .004 + 0 * np.linspace(0, 1, 9)], -1) * e; C[:, 2] = np.maximum(C[:, 2], c.punto(PI, C[:, 1], .012)[:, 2]); f.append(cp(c, M.cinta(C, np.tile(Z, (9, 1)), .008, tira, .002), 1.))
    return K.juntar(*f)


def pechera(c):
    e = c.e; a, h = alturas(c); gordo = float(c.radio(np.array(PI / 2), np.array(a + .12 * e))) / .16; w = .125 * gordo ** .8; y1 = h - .135 * e; y0 = a - .01 * e
    p, en = faldon(c, y0, y1, lambda k: w * mezcla(1.55, .82, suave(0, .62, k)), "frente", 19, 18, .005, .011); f = [pesos_frente(c, p, .2, 0)]; xt = w * .66; f += tiras(c, en, y1 - .035 * e, xt, "tira_", .0165, a + .02 * e, .12, .004, aire=.005, junto=True); f.append(cinto(c, a + .012 * e, "cinto_", .021, .011, en))
    q, n = [], None; TT = np.linspace(-1.2, 1.2, 97); L = en(TT, np.full(97, y1 - .035 * e))
    for l in (1, -1):
        i = int(np.argmin(np.abs(L[:, 0] - l * xt))); n = np.array([np.sin(TT[i]), .05, -np.cos(TT[i])]); n = uni(n); f.append(cp(c, torno(L[i] + n * .010, n, [0, 1, 0], np.array([[.0155, -.004], [.0155, .002], [.0125, .004], [.004, .0035], [.001, .0035]]) * e, "boton", 14), 1.))
    p, *_ = faldon(c, a + .15 * e, a + .275 * e, lambda k: w * .52, "bolsillo", 9, 7, .004, .0165, None); f.append(cp(c, p, .4)); L = en(TT, np.full(97, a + .28 * e), .010)   # bolsillo y lapiceras
    for x, k, uv in ((.30, .030, "lapiz"), (.16, .038, "lapiz2")): i = int(np.argmin(np.abs(L[:, 0] - w * x))); o = L[i]; f.append(cp(c, tubo(np.stack([o - [0, .05 * e, 0], o + [0, k * e, 0]]), .0048 * e, uv, 7), 1.))
    return K.juntar(*f)


GAR = dict(tanque=(0, 0, .42, .62), oro=(.44, 0, .60, .25), correa=(.62, 0, .74, .80), acolchado=(.76, 0, .92, .80), goma=(.94, 0, 1, .90), placa=(0, .64, .42, 1), metal=(.44, .27, .60, .45), cinta=(.44, .47, .60, .98))
def camino_junto(c, b, lado):
    """arnés: del tanque al lomo del hombro y derecho por el pecho hasta meterse bajo el borde del delantal. No da la vuelta por la axila: ahí el brazo de un gordo toca el cuerpo y la correa se le subía encima"""
    H = c.art["HombroDer"]; e = b.e; hx = H[0]; y = b.y1 - .045 * e
    G = np.array([[.40 * b.a, y, b.espalda(y) + .006], [hx * .54, H[1] + .055 * e, H[2] + .045], [hx * .57, H[1] + .055 * e, H[2] - .03], [hx * .58, H[1] - .01, H[2] - .12], [hx * .56, H[1] - .11 * e, H[2] - .17], [hx * .52, H[1] - .23 * e, H[2] - .20]])
    def repartir(C, n): q = np.r_[0, np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]; return np.stack([np.interp(np.linspace(0, q[-1], n), q, C[:, j]) for j in range(3)], -1)
    d, n = c(G[-1:]); G[-1] += n[0] * (.002 - d[0]); C = repartir(G, 24)
    for m, vueltas, guia in ((24, 260, .04), (46, 260, .02), (90, 200, .01)):
        C = repartir(C, m); G0 = repartir(G, m)
        for r in range(vueltas):
            C[1:-1] += .45 * ((C[:-2] + C[2:]) / 2 - C[1:-1]) + np.array([1.5, .7, .7]) * guia * (G0[1:-1] - C[1:-1]); d, n = c(C); k = np.clip(M.AIRE + .007 - d, 0, .02); k[0] = k[-1] = 0; C += n * k[:, None]
    n = uni(gaussian_filter1d(c(C)[1], 5., axis=0, mode="nearest")); C[:, 0] *= lado; n[:, 0] *= lado; return C, n



def garrafas(c):
    b = Saco(c, a=.95, d=.35, y0=-.02, y1=.92, ex=6, arruga=0); e = b.e; r = .064 * e; H = .40 * e; f = []; ym = b.y(.46); zb = max(b.espalda(y) for y in np.linspace(b.y0, b.y1, 9)) + .012; zt = zb + .012 * e + r
    f.append(caja(np.array([0, ym, zb + .002]), np.array([.105 * e, H * .47, .007 * e]), "placa", None, .3))
    for l in (1, -1):
        p = np.array([l * (r + .004 * e), ym, zt]); s = np.linspace(0, PI / 2, 6); ab = np.stack([r * np.sin(s), -H / 2 - r * .55 * np.cos(s) + r * .1], -1); ar = np.stack([r * np.cos(s), H / 2 + r * .85 * np.sin(s) - r * .1], -1); ar[-1, 0] = .012 * e; ab[0, 0] = .001
        f.append(torno(p, [0, 1, 0], Z, np.concatenate([ab, ar]), "tanque", 22)); y = H / 2 + r * .72; f.append(torno(p, [0, 1, 0], Z, np.array([[.017, y / e], [.017, y / e + .030], [.021, y / e + .032], [.021, y / e + .052], [.012, y / e + .056], [.012, y / e + .072], [.001, y / e + .073]]) * e, "oro", 12))
        f.append(torno(p + np.array([0, y + .042 * e, 0]), [l, 0, 0], [0, 1, 0], np.array([[.001, .018], [.007, .018], [.007, .034], [.017, .035], [.017, .044], [.001, .045]]) * e, "metal", 10))
    for dy in (-.12, .10):   # dos correas que abrazan los dos tanques
        t = np.linspace(-PI / 2, PI / 2, 13); x = r + .004 * e; q = r + .003; D = np.concatenate([np.stack([x + q * np.cos(t), q * np.sin(t)], -1), np.stack([-x - q * np.cos(t), -q * np.sin(t)], -1)]); D = np.r_[D, D[:1]]; C = np.stack([D[:, 0], np.full(len(D), ym + dy * e), zt + D[:, 1]], -1); N = np.concatenate([np.stack([np.cos(t), 0 * t, np.sin(t)], -1), np.stack([-np.cos(t), 0 * t, -np.sin(t)], -1)]); N = np.r_[N, N[:1]]; f.append(M.cinta(C, N, .016 * e, "correa", .003)); f.append(caja(np.array([0, ym + dy * e, zt + r + .006]), np.array([.015, .020, .004]) * e, "oro", None, .3))
    y = ym + H / 2 + r * .72 + .062 * e
    def curva(G, n=26): G = np.array(G, float); q = np.linspace(0, 1, len(G)); from_ = np.linspace(0, 1, n); C = np.stack([np.interp(from_, q, G[:, j]) for j in range(3)], -1); return gaussian_filter1d(np.concatenate([np.repeat(C[:1] * 1, 0, 0), C]), 1.6, axis=0, mode="nearest")
    xt = r + .004 * e
    f.append(tubo(curva([[-xt, y, zt], [-xt, y + .05 * e, zt], [0, y + .085 * e, zt - .005], [xt, y + .05 * e, zt], [xt, y, zt]]), .0085 * e, "goma", 8))
    return cerrar(c, b, f, correas(c, b, pesos_saco(c, b), .024, .010, camino=camino_junto))


# ---------------------------------------------------------------- dibujos
CHA = dict(frente=(0, 0, .5, .88), espalda=(.5, 0, 1, .88), vivo=(0, .90, .06, 1))
DEL = dict(frente=(0, 0, .72, 1), tira=(.74, 0, .80, .95), vivo=(.82, 0, .86, .95), canto=(.88, 0, 1, .2))
PEC = dict(frente=(0, 0, .55, .55), bolsillo=(0, .57, .30, .85), tira=(.58, 0, .66, .95), cinto=(.68, 0, .76, .95), tira_=(.58, .03, .66, .90), cinto_=(.68, .03, .76, .90), canto=(.80, 0, 1, .2), boton=(.80, .22, 1, .42), lapiz=(.80, .45, .88, .6), lapiz2=(.90, .45, .98, .6))
AZUL, ROJO, BLANCO, ORO = "#1f2f63", "#b3262a", "#e9e4d6", "#e0b23c"


def bandera_t():
    l = Lienzo(61); g = np.random.default_rng(4); l.lona("frente", BLANCO, .5).lona("espalda", AZUL, .5).lona("vivo", ORO, .6)
    def fr(d, w, h, im):
        for k in range(12):
            if k % 2 == 0: d.rectangle([w * k / 22, 0, w * (k + 1) / 22, h], fill=ROJO)
        d.rectangle([w * .5, 0, w, h], fill=AZUL)
        for j in range(9):
            for i in range(5): d.polygon(estrella(w * (.55 + .10 * i + (.05 if j % 2 else 0)), h * (.04 + .115 * j), w * .032, g.uniform(-.3, .3)), fill=BLANCO)
    def es(d, w, h, im):
        for k in range(16): d.rectangle([w * k / 16, h * .66, w * (k + 1) / 16, h], fill=ROJO if k % 2 else BLANCO)
        d.rectangle([0, h * .635, w, h * .665], fill=ORO); d.polygon(estrella(w * .5, h * .39, w * .185), fill=ORO)
    l.dibujar("frente", fr, -.3).dibujar("espalda", es, -.3, alto=.6).pliegues("frente", 6, 2).pliegues("espalda", 7, 5).mugre("frente", .35, .7).mugre("espalda", .35, .7); l.guardar("pecho_chaleco_bandera")


def escoces(l, n, a, b, c, paso):
    i, xx, yy, w, h = l.r(n); f = lambda x: ((x / paso) % 1 < .5).astype(float); u, v = f(xx), f(yy); hi = ((xx + yy) % 4 < 2); q = np.where(u == v, u, hi * 1.)[..., None]; k = rgb(a) * q + rgb(b) * (1 - q); r = (np.minimum(np.abs((xx / paso + .25) % 1 - .5), np.abs((yy / paso + .25) % 1 - .5)) * paso < 1.6)[..., None]
    l.C[i] = (k * (1 - .75 * r) + rgb(c) * .75 * r) * (.84 + .18 * l.fino[i] + .35 * (l.mu[i] - .5))[..., None]


def bertha_t():
    l = Lienzo(62); [l.lona(n, "#8a1c1c", 1.2) for n in ("frente", "espalda")]; escoces(l, "frente", "#a8201f", "#1d1a1b", "#d8a63a", 62); escoces(l, "espalda", "#a8201f", "#1d1a1b", "#d8a63a", 62); l.lona("vivo", "#7a1a1a", 1)
    def es(d, w, h, im): d.rounded_rectangle([w * .285, h * .32, w * .715, h * .66], w * .03, fill=ORO); d.rounded_rectangle([w * .298, h * .33, w * .702, h * .65], w * .024, fill="#17161a"); texto(d, (w * .5, h * .415), "BIG", h * .115, ORO); texto(d, (w * .5, h * .565), "BERTHA", h * .078, ORO)
    l.dibujar("espalda", es, .07, alto=1.5).pliegues("frente", 6, 3).pliegues("espalda", 6, 8).mugre("frente", .4, .7).mugre("espalda", .4, .7); l.guardar("pecho_chaleco_bertha")


def bolsa(d, x0, y0, x1, y1, tono, s=.22):
    """bolsillo pintado con tapa y botón"""
    d.rounded_rectangle([x0, y0, x1, y1], 14, fill=tono, outline="#5e2408", width=7); m = y0 + (y1 - y0) * s; d.polygon([(x0 - 8, y0), (x1 + 8, y0), (x1 + 8, m), ((x0 + x1) / 2, m + 22), (x0 - 8, m)], fill=tono, outline="#5e2408"); d.line([(x0 - 8, m), ((x0 + x1) / 2, m + 22), (x1 + 8, m)], fill="#5e2408", width=8); q = (x0 + x1) / 2; d.ellipse([q - 11, m - 14, q + 11, m + 8], fill="#2a2018")


def caza_t():
    l = Lienzo(63); [l.lona(n, "#dd5a16", .8) for n in ("frente", "espalda", "vivo")]; l.lona("vivo", "#a83f0e", .8)
    def fr(d, w, h, im): [(bolsa(d, w * (x - .10), h * .66, w * (x + .10), h * .90, "#cf5213"), bolsa(d, w * (x - .085), h * .36, w * (x + .085), h * .52, "#cf5213", .3)) for x in (.27, .73)]; [d.rounded_rectangle([w * (.655 + .036 * k), h * .33, w * (.68 + .036 * k), h * .42], 8, fill="#a8231c" if k % 2 else "#c79a3a") for k in range(4)]
    def es(d, w, h, im): d.rectangle([w * .31, h * .30, w * .69, h * .60], fill="#efe9da", outline="#8d3a10", width=8); texto(d, (w * .5, h * .45), "07", h * .27, "#17161a"); d.rectangle([w * .16, h * .74, w * .84, h * .755], fill="#a83f0e")
    l.dibujar("frente", fr, .12, alto=2.).dibujar("espalda", es, .10, alto=1.).pliegues("frente", 5, 3).pliegues("espalda", 6, 8).mugre("frente", .4, .65).mugre("espalda", .4, .65); l.guardar("pecho_chaleco_caza")


def _manchas(l, n, cuantas, colores, sem):
    g = np.random.default_rng(sem)
    def f(d, w, h, im):
        for _ in range(cuantas):
            x, y, r = g.uniform(.08, .92) * w, g.uniform(.30, .97) * h, g.uniform(.008, .034) * w; co = colores[g.integers(len(colores))]; a = np.linspace(0, 2 * PI, 14); d.polygon([(x + np.cos(t) * r * q, y + np.sin(t) * r * q * .8) for t, q in zip(a, g.uniform(.75, 1.2, 14))], fill=co)
            for _ in range(3): q = r * g.uniform(.1, .25); u, v = x + g.normal(0, r * 1.6), y + g.normal(0, r * 1.6); d.ellipse([u - q, v - q, u + q, v + q], fill=co)
    l.dibujar(n, f, .30)


def wholestock_t():
    l = Lienzo(64); l.lona("frente", "#bb2226", .7).lona("canto", "#8c1a1d").lona("tira", ORO, .8).lona("vivo", ORO, .8)
    def f(d, w, h, im):
        d.polygon(estrella(w * .5, h * .088, w * .10), fill=ORO); texto(d, (w * .5, h * .215), "WHOLE", h * .108, BLANCO); texto(d, (w * .5, h * .33), "STOCK", h * .108, BLANCO); d.rounded_rectangle([w * .24, h * .60, w * .76, h * .80], 20, fill="#a31c20", outline=ORO, width=13)
        [d.polygon(estrella(w * x, h * y, w * .034), fill="#dd5a5c") for x, y in ((.12, .87), (.32, .92), (.52, .87), (.71, .93), (.89, .88))]
    l.dibujar("frente", f, .06, alto=.8).pliegues("frente", 7, 3).mugre("frente", .25, .8); l.guardar("pecho_delantal_wholestock")


def parrilla_t():
    l = Lienzo(65); l.lona("frente", "#e4ddcb", .7).lona("canto", "#b9b19c").lona("tira", "#d2cab4", .8).lona("vivo", "#d2cab4", .8)
    def f(d, w, h, im): texto(d, (w * .5, h * .085), "KISS THE", h * .078, "#b3262a"); texto(d, (w * .5, h * .200), "COOK", h * .128, "#b3262a"); d.rounded_rectangle([w * .22, h * .62, w * .78, h * .80], 20, fill="#d9d1bc", outline="#a49b84", width=8)
    l.dibujar("frente", f, .10, alto=.8); _manchas(l, "frente", 26, ["#8f3a14", "#a8521c", "#7a1f12", "#b9762c"], 3); l.pliegues("frente", 7, 9).mugre("frente", .55, .6, "#4a2f18"); l.guardar("pecho_delantal_parrilla")


def pechera_t():
    l = Lienzo(66); jean = "#2c4468"; [l.lona(n, jean, 1.6) for n in ("frente", "bolsillo", "tira", "cinto")]; l.lona("canto", "#22345a")
    for n, q in (("frente", "1111"), ("bolsillo", "1111"), ("tira", "1100"), ("cinto", "1100")): l.ribete(n, None, 7, q, .45, .34)
    i, xx, yy, w, h = l.r("frente"); l.C[i] *= (1 + .22 * np.exp(-(((xx / w - .5) / .28) ** 2 + ((yy / h - .45) / .33) ** 2)) * l.m2[i] * 2)[..., None]; l.mugre("frente", .3, .7).metal("boton", "#d8ab3a", .08, .35, .5).metal("lapiz", "#b3262a", 0, .4, 0.).metal("lapiz2", "#e0b23c", 0, .4, 0.); l.guardar("pecho_pechera")


def garrafas_t():
    l = Lienzo(67); l.metal("tanque", "#c9c6bc", .16, .42, .35, "#cfccc2", .16).metal("oro", "#b8892f", .12, .36, .8).metal("metal", "#a8231c", .1, .5, .1).metal("placa", "#4a4a46", .3, .5, .7).cuero("correa", "#6a3a1e", .6).cuero("acolchado", "#6a3a1e", .6).ribete("acolchado", "#4a2814", 5, "0011").cuero("cinta", "#54301a", .6).cuero("goma", "#1f1f22", .55)
    i, xx, yy, w, h = l.r("goma"); l.alt[i] += 2 * np.sin(yy * .9)
    for co in (rgb("#a8231c"),): i, xx, yy, w, h = l.r("tanque"); q = (np.abs(yy / h - .50) < .055)[..., None]; l.C[i] = np.where(q, co * (.8 + .3 * l.mu[i])[..., None], l.C[i]); q = (np.abs(xx / w - .5) < .055)[..., None]; l.C[i] = np.where(q, co * (.8 + .3 * l.mu[i])[..., None], l.C[i])
    l.mugre("tanque", .5, .75, "#5a3a22"); l.guardar("espalda_garrafas")


PIEZAS = {"pecho_chaleco_bandera": (CHA, chaleco, bandera_t, {"aire": .0085, "cava": .19}), "pecho_chaleco_bertha": (CHA, chaleco, bertha_t, {}), "pecho_chaleco_caza": (CHA, chaleco, caza_t, {}),
          "pecho_delantal_wholestock": (DEL, delantal, wholestock_t, {"ancho": 1.22, "arriba": .80, "largo": .23, "abajo": ("torso_camisa_",)}), "pecho_delantal_parrilla": (DEL, delantal, parrilla_t, {"ancho": 1.08, "arriba": .74, "cinta": -.003, "sube": .02, "largo": .23}), "pecho_pechera": (PEC, pechera, pechera_t, {}), "espalda_garrafas": (GAR, garrafas, garrafas_t, {})}
# los ajustes van a la función que arma la malla (correr solo los anota en la ficha)
if __name__ == "__main__": correr({k: (a, functools.partial(f, **d), t, {}) for k, (a, f, t, d) in PIEZAS.items()})
