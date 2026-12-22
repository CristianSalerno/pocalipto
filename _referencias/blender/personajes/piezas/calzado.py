"""Zapatillas y botas para los seis cuerpos.  python3 calzado.py [zapatillas|botas] [cuerpos...]
Una horma por pie: filas desde la suela hasta la boca, apoyadas en el pie envuelto. Rígido a la pantorrilla (el juego no dobla el tobillo)."""
from ropa_final import *
from scipy.spatial import ConvexHull

S = 512; NC = 33                                        # columnas alrededor (0 talón, por afuera, 16 punta, por adentro, 32 talón)
TIPOS = dict(zapatillas=dict(filas=9, cana=1, boca=.016, margen=.0075, punta=.013, suela=.023, vuelo=.0045, taco=0.), botas=dict(filas=9, cana=5, boca=.115, margen=.010, punta=.020, suela=.027, vuelo=.006, taco=.007))
CAJA = dict(capellada=(6, 206, 500, 300), suela=(6, 150, 500, 44), planta=(6, 4, 200, 136), cordon=(216, 8, 130, 24), lengua=(360, 4, 146, 136), forro=(216, 44, 130, 90))


def anillo(q, fuera):
    """Contorno (NC, 2) de una nube de puntos en planta: arranca en el talón, sale por +X, pasa por la punta."""
    h = q[ConvexHull(q).vertices]; c = h.mean(0); d = np.concatenate([h, h[:1]]); s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(d, axis=0), axis=1))]; t = np.linspace(0, s[-1], 401)[:-1]; o = np.stack([np.interp(t, s, d[:, k]) for k in (0, 1)], 1)
    for _ in range(3): o = nd.gaussian_filter1d(o, 6, axis=0, mode="wrap")
    tg = np.roll(o, -1, 0) - np.roll(o, 1, 0); n = np.c_[tg[:, 1], -tg[:, 0]]; n /= np.linalg.norm(n, axis=1, keepdims=True); n *= np.sign(((o - c) * n).sum(1).mean()); o = o + n * fuera
    ang = np.unwrap(np.arctan2(o[:, 0] - c[0], o[:, 1] - c[1])); o = o if ang[-1] > ang[0] else o[::-1]; o = np.roll(o, -np.argmax(o[:, 1] - .3 * abs(o[:, 0] - c[0])), 0); k = np.argmin(o[:, 1])
    r = []
    for tr in (o[:k + 1], np.concatenate([o[k:], o[:1]])): s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(tr, axis=0), axis=1))]; t = np.linspace(0, s[-1], NC // 2 + 1); r.append(np.stack([np.interp(t, s, tr[:, j]) for j in (0, 1)], 1))
    return np.concatenate([r[0], r[1][1:]])


def horma(m, tipo):
    """Pie derecho: dict con la grilla de la capellada (filas, NC, 3), contorno de la suela y normales."""
    T = TIPOS[tipo]; e = m.c["alto"] / 1.78; s = m.W[:, H["RodillaDer"]] > .5; v = m.v[s]; yt = m.art["TobilloDer"][1]; pie = v[v[:, 1] < .05]; g = m.cuerpo.g.copy(); X, Y, Z = m.cuerpo.ejes(); g[X < .02] = .1
    c = m.cuerpo.con(nd.gaussian_filter(cerrar(g, m.PASO, .035), 1.1)); base = anillo(pie[:, [0, 2]], T["margen"] + .001); ys = T["suela"] - .002; ya = yt + .016
    sec = lambda y: v[np.abs(v[:, 1] - y) < .013][:, [0, 2]]; tob = anillo(sec(ya), T["margen"] + .003); nf, nc = T["filas"], T["cana"]; ph = np.linspace(0, 2 * np.pi, NC)
    u = np.linspace(0, 1, nf)[:, None]; P0 = np.c_[base[:, 0], np.full(NC, ys), base[:, 1]]; yb = ya + (.010 * np.cos(2 * ph) + .004 * np.cos(ph) if tipo == "zapatillas" else 0 * ph); P2 = np.c_[tob[:, 0], yb, tob[:, 1]]; P1 = P0.copy(); P1[:, 1] = .056 - .006 * np.cos(ph)
    Q = ((1 - u) ** 2)[..., None] * P0 + (2 * u * (1 - u))[..., None] * P1 + (u ** 2)[..., None] * P2; punta = lambda q: T["punta"] * suave(-.09, -.17, q[..., 2] - m.art["TobilloDer"][2] - .0)
    for i in range(60):
        L = (np.roll(Q[:, :-1], 1, 1) + np.roll(Q[:, :-1], -1, 1)); L = np.concatenate([L, L[:, :1]], 1); q = Q.copy(); q[1:-1] += .5 * ((L[1:-1] + Q[2:] + Q[:-2]) / 4 - Q[1:-1]); d = c(q) - T["margen"] - punta(q); d = np.where(d < 0, d, d * .2); q -= c.grad(q) * d[..., None]; q[..., 1] = np.maximum(q[..., 1], ys); q[0], q[-1] = Q[0], Q[-1]; Q = q
    # filas parejas a lo largo de cada columna
    l = np.concatenate([np.zeros((1, NC)), np.cumsum(np.linalg.norm(np.diff(Q, axis=0), axis=2) + 1e-7, 0)]); l /= l[-1]
    Q = np.stack([np.stack([np.interp(np.linspace(0, 1, nf), l[:, j], Q[:, j, k]) for j in range(NC)], 1) for k in range(3)], -1)
    Q = np.concatenate([nd.gaussian_filter1d(Q[:, :-1], .6, axis=1, mode="wrap"), 0 * Q[:, :1]], 1); Q[:, -1] = Q[:, 0]
    if tipo == "botas":
        yc = min(yt + T["boca"] * e, m.art["RodillaDer"][1] * .62); cana = []
        for k in range(1, nc + 1): y = ya + (yc - ya) * k / nc; r = anillo(sec(y), T["margen"] + .003 + .006 * k / nc); f = .003 * np.sin(k * 2.4 + 3 * np.sin(ph)) * np.sin(ph) ** 2; cana.append(np.c_[r[:, 0], y + .008 * np.cos(ph) * (k == nc), r[:, 1]] + np.c_[np.sin(ph) * f, 0 * ph, np.cos(ph) * f])
        Q = np.concatenate([Q, np.stack(cana)]); G = Q.copy(); G[2:-1] = nd.gaussian_filter1d(Q, .8, axis=0, mode="nearest")[2:-1]; Q = G
        # fuelle: arrugas del cuero adelante del tobillo
        f = np.arange(len(Q))[:, None]; Q = Q + (normal_grilla(Q) * (.0022 * np.cos((f - 6) * np.pi) * np.exp(-((f - 7.5) / 2.2) ** 2) * suave(.6, 1, np.cos(ph - np.pi))[None])[..., None])
    return dict(Q=Q, base=base, ys=ys, campo=c, T=T, m=m, ph=ph)


def normal_grilla(Q):
    a = np.gradient(Q, axis=0); q = Q[:, :-1]; b = np.roll(q, -1, 1) - np.roll(q, 1, 1); b = np.concatenate([b, b[:, :1]], 1); n = unidad(np.cross(a, b)); c = Q.mean((0, 1)); s = np.sign(((Q - Q.mean(1, keepdims=True)) * n)[1:].sum(-1).mean()); return n * s


def tubo(o, L, r, W, lados=4, plano=.55, v0=0., v1=1.):
    """Cordón: tubo achatado por una línea. Devuelve nada; lo suma a la salida."""
    L = np.asarray(L, float); t = unidad(np.gradient(L, axis=0)); up = np.array([0, .8, -.6]); a = unidad(np.cross(t, up)); b = np.cross(a, t); an = np.linspace(0, 2 * np.pi, lados + 1); V = L[None] + np.cos(an)[:, None, None] * a * r + np.sin(an)[:, None, None] * b * r * plano; N_ = np.cos(an)[:, None, None] * a * plano + np.sin(an)[:, None, None] * b
    x, y, w, h = CAJA["cordon"]; s = np.linspace(0, 1, len(L)) * (v1 - v0) + v0; uv = np.stack(np.broadcast_arrays((x + s[None] * w) / S, (y + np.linspace(.1, .9, lados + 1)[:, None] * h) / S), -1); o.grilla(V, unidad(N_), uv, np.broadcast_to(W, V.shape[:2] + (12,)), .95)


def uv_caja(c, a, b): x, y, w, h = CAJA[c]; return np.stack(np.broadcast_arrays((x + a * w) / S, (y + b * h) / S), -1)


def sobre(h, f, c, alto=.0):
    """Punto de la capellada en fila y columna con decimales, levantado."""
    Q, N_ = h["Q"], h["N"]; co = np.stack([np.atleast_1d(np.asarray(f, float)), np.atleast_1d(np.asarray(c, float))]); r = lambda q: np.stack([nd.map_coordinates(q[..., k], co, order=1, mode="nearest") for k in range(3)], -1); return r(Q) + unidad(r(N_)) * np.reshape(alto, (-1, 1))


def zapato(h, tipo):
    o = Salida(); Q, T, m = h["Q"], h["T"], h["m"]; nf = len(Q); W = np.zeros(12); W[H["RodillaDer"]] = 1; w = lambda f, c: np.broadcast_to(W, (f, c, 12)); N_ = h["N"] = normal_grilla(Q); u = np.linspace(0, 1, NC); ph = h["ph"]; ys = h["ys"]
    fila = np.linspace(1, 0, nf)[:, None]; ao = np.ones((nf, NC)); ao[0] = .6; ao[1] = .85; o.grilla(Q, N_, uv_caja("capellada", u[None], fila), w(nf, NC), ao)
    # boca: canto acolchado y forro
    n, v = N_[-1], Q[-1]; up = np.array([0, 1., 0]); g = .005 if tipo == "zapatillas" else .004; ani = [v, v + up * g * .8 - n * g * .4, v - n * g * 1.4, Q[-2] - N_[-2] * (g * 1.6 + .002)]; o.grilla(np.stack(ani), np.stack([n, unidad(up + n * .3), unidad(up - n), -n]), np.concatenate([uv_caja("capellada", u[None], np.zeros((2, 1))), uv_caja("forro", u[None], np.array([[.1], [.9]]))]), w(4, NC), np.array([[1], [1], [.6], [.35]]))
    # suela: con vuelo, canto redondeado y piso
    b = h["base"]; cen = np.array([b[:, 0].mean(), b[:, 1].mean()]); tg = np.gradient(b, axis=0); nn = np.c_[-tg[:, 1], tg[:, 0]]; nn /= np.linalg.norm(nn, axis=1, keepdims=True) + 1e-9; nn *= np.sign(((b - cen) * nn).sum(1).mean()); nn[[0, -1]] = [0, 1]; d3 = np.c_[nn[:, 0], 0 * ph, nn[:, 1]]; B = np.c_[b[:, 0], 0 * ph, b[:, 1]]; f = T["vuelo"]
    punta = suave(.75, 1, -np.cos(ph)); sube = .006 * punta; talon = suave(.2, .7, np.cos(ph)); hy = ys + .004 + (.006 * talon + .004 * punta)
    an = [(-.009 - .022 * punta, hy - .001, up), (f * .8, hy, unidad(up + d3)), (f * 1.15, hy - .004, d3), (f * 1.2, .005 + sube, d3), (f * .6, 0. + sube, unidad(d3 - up)), (0., 0. + sube, -up)]; V = np.stack([B + d3 * np.reshape(k, (-1, 1)) + np.c_[0 * ph, np.broadcast_to(y, ph.shape), 0 * ph] for k, y, _ in an]); NN = np.stack([np.broadcast_to(q, (NC, 3)) for *_, q in an])
    o.grilla(V, NN, uv_caja("suela", u[None], np.array([0, .08, .2, .85, 1., 1.])[:, None]), w(6, NC), np.array([[.6], [1], [1], [.9], [.6], [.45]]))
    q = V[-1]; mit = NC // 2; pl = np.stack([q[:mit + 1], (q[:mit + 1] + q[::-1][:mit + 1]) / 2, q[::-1][:mit + 1]]); lo, hi = q.min(0), q.max(0); o.grilla(pl, np.broadcast_to(-up, pl.shape), uv_caja("planta", (pl[..., 2] - lo[2]) / (hi[2] - lo[2]), (pl[..., 0] - lo[0]) / (hi[0] - lo[0])), w(3, mit + 1), .5)
    # lengua y cordones, por el medio del empeine
    F0 = 3.8 if tipo == "zapatillas" else 4.; F1 = nf - 1.; c0 = NC // 2; med = lambda k: 2.3 + .5 * k
    a = np.linspace(F0 - .6, F1, 6); k = np.linspace(-1, 1, 5); le = np.stack([sobre(h, a, c0 + kk * (1.8 + .35 * np.linspace(0, 1, 6)), np.full(6, .0032 - .002 * abs(kk))) for kk in k], 1); fin = le[-1] + up * (.026 if tipo == "zapatillas" else .016) - np.array([0, 0, 1.]) * .008 * (1 - .5 * k[:, None] ** 2) - up * .006 * k[:, None] ** 2; le = np.concatenate([le, ((le[-1] + fin) / 2 + [0, 0, -.001])[None], fin[None]]); nl = unidad(np.cross(np.gradient(le, axis=0), np.gradient(le, axis=1))); nl *= np.sign((nl[..., 1] - nl[..., 2]).mean())
    o.grilla(le, nl, uv_caja("lengua", np.linspace(0, 1, 5)[None], np.linspace(1, 0, 8)[:, None]), w(8, 5), .85); o.grilla(le[-4:] - nl[-4:] * .006, -nl[-4:], uv_caja("lengua", np.linspace(0, 1, 5)[None], np.linspace(.4, 0, 4)[:, None]), w(4, 5), .4); o.grilla(np.stack([le[-1], le[-1] - nl[-1] * .006]), np.broadcast_to(up, (2, 5, 3)), uv_caja("lengua", np.linspace(0, 1, 5)[None], np.zeros((2, 1))), w(2, 5), .9)
    nl_ = 4 if tipo == "zapatillas" else 6; r = .0029 if tipo == "zapatillas" else .0031; fs = np.linspace(F0 + .1, F1 - .55, nl_); kk = np.array([-1, -.6, 0, .6, 1.])
    for i, f_ in enumerate(fs):
        an_ = 2.45 + .4 * i / nl_; paso = (fs[1] - fs[0]) * .8; s_ = 1 if i % 2 else -1; tubo(o, sobre(h, f_ + s_ * paso * .5 * kk, c0 + kk * an_, .0062 - .0045 * kk ** 4), r, W)
        if i < nl_ - 1: tubo(o, sobre(h, f_ + paso * .5 - s_ * paso * .5 * kk, c0 + kk * an_, .0085 - .0068 * kk ** 4), r, W)
    # moño flojo, con una punta que cuelga
    def pegar(L, menos):        # en las botas el moño va contra la caña: el puño del jogging lo tapa
        for _ in range(3): L = L + h["campo"].grad(L) * np.clip(TIPOS[tipo]["margen"] + .006 - h["campo"](L), menos, .03)[:, None]
        return L
    p = sobre(h, fs[-1] + .1, c0, .010)[0]; x_, z_ = np.array([1., 0, 0]), np.array([0, -.35, -.94]); t = np.linspace(0, 1, 7)
    for s_, la, ca in ((1, .036, .016), (-1, .030, .021)):
        a_ = np.sin(np.pi * t); l_ = np.sin(2 * np.pi * t); L = p + np.outer(a_ * la * s_, x_) + np.outer(-a_ ** 2 * ca, up) + np.outer(l_ * .008 + a_ * .006, z_ * -1 + up * .5) * 1.; L[:, 2] -= .003 + .006 * a_; L = L if tipo == "zapatillas" else pegar(L, -.05); tubo(o, L, r * .9, W, 3)
    for s_, la, ca in ((1, .024, .040), (-1, .030, .034)): t = np.linspace(0, 1, 5); L = p + np.outer(t ** .7 * la * s_, x_) + np.outer(-t * ca, up) + np.outer(t * (ca * .9), [0, 0, -1.]); L = pegar(L, .0 if tipo == "zapatillas" else -.05); tubo(o, L, r * .85, W, 3)
    botones(o, [p + [0, .001, -.003]], [unidad(np.array([0, .5, -.8]))], [W], .006, (CAJA["cordon"][0] + 60, CAJA["cordon"][1] + 12, 8), S, .005)
    return o


def par(n, tipo):
    m = Maniqui(n); h = horma(m, tipo); o = zapato(h, tipo); d = o.parte(); W = d["W"]; W2 = np.zeros_like(W); W2[:, H["RodillaIzq"]] = 1; k = len(d["v"]); I = {q: (d[q] * [-1, 1, 1] if q in ("v", "n") else d[q]) for q in d}; I["W"] = W2; I["tri"] = d["tri"][:, ::-1] + k; r = {q: np.concatenate([d[q], I[q]]) for q in d}
    s = m.W[:, H["RodillaDer"]] > .5; i = np.nonzero(s)[0]; b = h["Q"][-1]; _, j = cKDTree(m.v[i]).query(b, 3); g = float(m.col[i][j, 1].mean(1).max()) + .025
    col = dict(zapatillas=["#4f5f74", "#d9d2c0", "#b5533c"], botas=["#5b3f2b", "#2b2724", "#a08a5c"])[tipo]; P.guardar_prenda("pies_" + tipo, n, {"tela": r}, dict(colores=col, tapado=dict(pie=round(g, 3)))); np.savez(os.path.join(CACHE, f"pies_{tipo}_{n}.npz"), x=r["v"], t=r["tri"]); return n, r


if __name__ == "__main__":
    ar = sys.argv[1:]; foto = ar[ar.index("--foto") + 1] if "--foto" in ar else None; cu = [a for a in ar if a in P.CUERPOS] or P.CUERPOS
    for tipo in [a for a in ar if a in TIPOS] or list(TIPOS):
        R = [par(n, tipo) for n in cu]; print(tipo, "tri", [len(r["tri"]) for _, r in R], flush=True)
        if foto: hoja([[(r["v"] - [0, 0, 0], r["n"], r["tri"], np.array([.7, .68, .6]) * r["col"][r["tri"], :3].mean(1))] for _, r in R], foto.replace(".png", f"_{tipo}.png"), giros=(.5, -1.57, 2.6), alto=520, ancho=.50, y0=-.02, y1=.27)
